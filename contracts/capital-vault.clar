;; CapitalVault - Agricultural Crop Insurance Capital Management
;; Manages underwriting capital, liquidity provider deposits, and automated payouts
;; Supports multi-tranche risk allocation and sBTC settlement

;; =================================================================
;; CONSTANTS & ERROR CODES
;; =================================================================

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u1000))
(define-constant ERR-INSUFFICIENT-FUNDS (err u1001))
(define-constant ERR-INVALID-AMOUNT (err u1002))
(define-constant ERR-VAULT-PAUSED (err u1003))
(define-constant ERR-TRANCHE-NOT-FOUND (err u1004))
(define-constant ERR-UTILIZATION-EXCEEDED (err u1005))
(define-constant ERR-MINIMUM-DEPOSIT-NOT-MET (err u1006))
(define-constant ERR-WITHDRAWAL-LOCKUP (err u1007))
(define-constant ERR-INVALID-TRANCHE (err u1008))

;; Minimum deposit amounts (in microSTX)
(define-constant MIN-SENIOR-DEPOSIT u1000000)  ;; 1 STX minimum
(define-constant MIN-MEZZ-DEPOSIT u500000)     ;; 0.5 STX minimum  
(define-constant MIN-JUNIOR-DEPOSIT u100000)   ;; 0.1 STX minimum

;; Maximum utilization ratios (basis points)
(define-constant MAX-SENIOR-UTILIZATION u7000)  ;; 70%
(define-constant MAX-MEZZ-UTILIZATION u8000)    ;; 80%
(define-constant MAX-JUNIOR-UTILIZATION u9000)  ;; 90%

;; Lockup periods (blocks)
(define-constant SENIOR-LOCKUP u1440)    ;; ~10 days
(define-constant MEZZ-LOCKUP u2880)      ;; ~20 days
(define-constant JUNIOR-LOCKUP u4320)    ;; ~30 days

;; =================================================================
;; DATA STRUCTURES
;; =================================================================

;; Tranche definitions
(define-constant TRANCHE-SENIOR u1)
(define-constant TRANCHE-MEZZ u2)
(define-constant TRANCHE-JUNIOR u3)

;; Vault state management
(define-data-var vault-paused bool false)
(define-data-var total-vault-balance uint u0)
(define-data-var total-committed-capital uint u0)

;; Tranche information
(define-map tranche-info
  { tranche-id: uint }
  {
    total-deposits: uint,
    total-withdrawals: uint,
    current-balance: uint,
    utilization-ratio: uint,
    max-utilization: uint,
    min-deposit: uint,
    lockup-period: uint
  }
)

;; Liquidity provider positions
(define-map liquidity-positions
  { provider: principal, tranche-id: uint }
  {
    deposit-amount: uint,
    deposit-block: uint,
    premium-earned: uint,
    last-interaction: uint
  }
)

;; Policy capital allocations
(define-map policy-allocations
  { policy-id: uint }
  {
    allocated-amount: uint,
    tranche-distribution: (list 3 { tranche-id: uint, amount: uint }),
    allocation-block: uint,
    status: (string-ascii 10)
  }
)

;; Active policies tracking
(define-data-var active-policies-count uint u0)
(define-map active-policies uint bool)

;; =================================================================
;; INITIALIZATION
;; =================================================================

;; Initialize tranche configurations
(map-set tranche-info
  { tranche-id: TRANCHE-SENIOR }
  {
    total-deposits: u0,
    total-withdrawals: u0,
    current-balance: u0,
    utilization-ratio: u0,
    max-utilization: MAX-SENIOR-UTILIZATION,
    min-deposit: MIN-SENIOR-DEPOSIT,
    lockup-period: SENIOR-LOCKUP
  }
)

(map-set tranche-info
  { tranche-id: TRANCHE-MEZZ }
  {
    total-deposits: u0,
    total-withdrawals: u0,
    current-balance: u0,
    utilization-ratio: u0,
    max-utilization: MAX-MEZZ-UTILIZATION,
    min-deposit: MIN-MEZZ-DEPOSIT,
    lockup-period: MEZZ-LOCKUP
  }
)

(map-set tranche-info
  { tranche-id: TRANCHE-JUNIOR }
  {
    total-deposits: u0,
    total-withdrawals: u0,
    current-balance: u0,
    utilization-ratio: u0,
    max-utilization: MAX-JUNIOR-UTILIZATION,
    min-deposit: MIN-JUNIOR-DEPOSIT,
    lockup-period: JUNIOR-LOCKUP
  }
)

;; =================================================================
;; READ-ONLY FUNCTIONS
;; =================================================================

;; Get vault overview
(define-read-only (get-vault-stats)
  {
    total-balance: (var-get total-vault-balance),
    committed-capital: (var-get total-committed-capital),
    available-capital: (- (var-get total-vault-balance) (var-get total-committed-capital)),
    active-policies: (var-get active-policies-count),
    is-paused: (var-get vault-paused)
  }
)

;; Get tranche information
(define-read-only (get-tranche-info (tranche-id uint))
  (map-get? tranche-info { tranche-id: tranche-id })
)

;; Get liquidity provider position
(define-read-only (get-liquidity-position (provider principal) (tranche-id uint))
  (map-get? liquidity-positions { provider: provider, tranche-id: tranche-id })
)

;; Get policy allocation details
(define-read-only (get-policy-allocation (policy-id uint))
  (map-get? policy-allocations { policy-id: policy-id })
)

;; Calculate available capacity for new policies
(define-read-only (get-available-capacity)
  (let ((total-balance (var-get total-vault-balance))
        (committed (var-get total-committed-capital)))
    (if (>= total-balance committed)
      (- total-balance committed)
      u0
    )
  )
)

;; Check if withdrawal is allowed (past lockup period)
(define-read-only (can-withdraw (provider principal) (tranche-id uint))
  (match (map-get? liquidity-positions { provider: provider, tranche-id: tranche-id })
    position 
    (match (map-get? tranche-info { tranche-id: tranche-id })
      tranche
      (>= stacks-block-height (+ (get deposit-block position) (get lockup-period tranche)))
      false
    )
    false
  )
)

;; =================================================================
;; LIQUIDITY PROVIDER FUNCTIONS
;; =================================================================

;; Deposit liquidity into a specific tranche
(define-public (deposit-liquidity (tranche-id uint) (amount uint))
  (let ((tranche (unwrap! (map-get? tranche-info { tranche-id: tranche-id }) ERR-TRANCHE-NOT-FOUND))
        (existing-position (default-to 
          { deposit-amount: u0, deposit-block: u0, premium-earned: u0, last-interaction: u0 }
          (map-get? liquidity-positions { provider: tx-sender, tranche-id: tranche-id }))))
    
    ;; Check vault not paused
    (asserts! (not (var-get vault-paused)) ERR-VAULT-PAUSED)
    
    ;; Validate amount meets minimum
    (asserts! (>= amount (get min-deposit tranche)) ERR-MINIMUM-DEPOSIT-NOT-MET)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update position
    (map-set liquidity-positions
      { provider: tx-sender, tranche-id: tranche-id }
      {
        deposit-amount: (+ (get deposit-amount existing-position) amount),
        deposit-block: stacks-block-height,
        premium-earned: (get premium-earned existing-position),
        last-interaction: stacks-block-height
      }
    )
    
    ;; Update tranche info
    (map-set tranche-info
      { tranche-id: tranche-id }
      (merge tranche {
        total-deposits: (+ (get total-deposits tranche) amount),
        current-balance: (+ (get current-balance tranche) amount)
      })
    )
    
    ;; Update total vault balance
    (var-set total-vault-balance (+ (var-get total-vault-balance) amount))
    
    (print {
      event: "liquidity-deposited",
      provider: tx-sender,
      tranche-id: tranche-id,
      amount: amount,
      block: stacks-block-height
    })
    
    (ok amount)
  )
)

;; Withdraw liquidity from a tranche (subject to lockup and availability)
(define-public (withdraw-liquidity (tranche-id uint) (amount uint))
  (let ((position (unwrap! (map-get? liquidity-positions { provider: tx-sender, tranche-id: tranche-id }) ERR-INSUFFICIENT-FUNDS))
        (tranche (unwrap! (map-get? tranche-info { tranche-id: tranche-id }) ERR-TRANCHE-NOT-FOUND)))
    
    ;; Check vault not paused
    (asserts! (not (var-get vault-paused)) ERR-VAULT-PAUSED)
    
    ;; Check lockup period
    (asserts! (can-withdraw tx-sender tranche-id) ERR-WITHDRAWAL-LOCKUP)
    
    ;; Check sufficient balance
    (asserts! (>= (get deposit-amount position) amount) ERR-INSUFFICIENT-FUNDS)
    
    ;; Check tranche has sufficient liquidity
    (asserts! (>= (get current-balance tranche) amount) ERR-INSUFFICIENT-FUNDS)
    
    ;; Transfer STX back to provider
    (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
    
    ;; Update position
    (if (is-eq (get deposit-amount position) amount)
      ;; Remove position if fully withdrawn
      (map-delete liquidity-positions { provider: tx-sender, tranche-id: tranche-id })
      ;; Update position with remaining amount
      (map-set liquidity-positions
        { provider: tx-sender, tranche-id: tranche-id }
        (merge position {
          deposit-amount: (- (get deposit-amount position) amount),
          last-interaction: stacks-block-height
        })
      )
    )
    
    ;; Update tranche info
    (map-set tranche-info
      { tranche-id: tranche-id }
      (merge tranche {
        total-withdrawals: (+ (get total-withdrawals tranche) amount),
        current-balance: (- (get current-balance tranche) amount)
      })
    )
    
    ;; Update total vault balance
    (var-set total-vault-balance (- (var-get total-vault-balance) amount))
    
    (print {
      event: "liquidity-withdrawn",
      provider: tx-sender,
      tranche-id: tranche-id,
      amount: amount,
      block: stacks-block-height
    })
    
    (ok amount)
  )
)

;; =================================================================
;; POLICY CAPITAL ALLOCATION FUNCTIONS
;; =================================================================

;; Allocate capital for a new policy (called by PolicyFactory)
(define-public (allocate-policy-capital (policy-id uint) (required-amount uint))
  (let ((available (get-available-capacity)))
    
    ;; Check vault not paused
    (asserts! (not (var-get vault-paused)) ERR-VAULT-PAUSED)
    
    ;; Check sufficient available capital
    (asserts! (>= available required-amount) ERR-INSUFFICIENT-FUNDS)
    
    ;; Check policy not already allocated
    (asserts! (is-none (map-get? policy-allocations { policy-id: policy-id })) ERR-UNAUTHORIZED)
    
    ;; Calculate tranche distribution (simplified waterfall)
    (let ((senior-allocation (if (<= required-amount (get-tranche-available-capacity TRANCHE-SENIOR))
                                required-amount
                                (get-tranche-available-capacity TRANCHE-SENIOR)))
          (remaining-after-senior (- required-amount senior-allocation))
          (mezz-allocation (if (<= remaining-after-senior (get-tranche-available-capacity TRANCHE-MEZZ))
                             remaining-after-senior
                             (get-tranche-available-capacity TRANCHE-MEZZ)))
          (remaining-after-mezz (- remaining-after-senior mezz-allocation))
          (junior-allocation (if (<= remaining-after-mezz (get-tranche-available-capacity TRANCHE-JUNIOR))
                               remaining-after-mezz
                               (get-tranche-available-capacity TRANCHE-JUNIOR))))
      
      ;; Ensure full allocation possible
      (asserts! (is-eq required-amount (+ senior-allocation mezz-allocation junior-allocation)) ERR-INSUFFICIENT-FUNDS)
      
      ;; Record allocation
      (map-set policy-allocations
        { policy-id: policy-id }
        {
          allocated-amount: required-amount,
          tranche-distribution: (list 
            { tranche-id: TRANCHE-SENIOR, amount: senior-allocation }
            { tranche-id: TRANCHE-MEZZ, amount: mezz-allocation }
            { tranche-id: TRANCHE-JUNIOR, amount: junior-allocation }
          ),
          allocation-block: stacks-block-height,
          status: "active"
        }
      )
      
      ;; Update committed capital
      (var-set total-committed-capital (+ (var-get total-committed-capital) required-amount))
      (map-set active-policies policy-id true)
      (var-set active-policies-count (+ (var-get active-policies-count) u1))
      
      (print {
        event: "capital-allocated",
        policy-id: policy-id,
        amount: required-amount,
        distribution: { senior: senior-allocation, mezz: mezz-allocation, junior: junior-allocation },
        block: stacks-block-height
      })
      
      (ok required-amount)
    )
  )
)

;; Execute payout for triggered policy
(define-public (execute-payout (policy-id uint) (payout-amount uint) (beneficiary principal))
  (let ((allocation (unwrap! (map-get? policy-allocations { policy-id: policy-id }) ERR-UNAUTHORIZED)))
    
    ;; Check policy is active
    (asserts! (is-eq (get status allocation) "active") ERR-UNAUTHORIZED)
    
    ;; Check payout doesn't exceed allocation
    (asserts! (<= payout-amount (get allocated-amount allocation)) ERR-INVALID-AMOUNT)
    
    ;; Transfer payout to beneficiary
    (try! (as-contract (stx-transfer? payout-amount tx-sender beneficiary)))
    
    ;; Update policy status
    (map-set policy-allocations
      { policy-id: policy-id }
      (merge allocation { status: "paid" })
    )
    
    ;; Update vault balances
    (var-set total-vault-balance (- (var-get total-vault-balance) payout-amount))
    (var-set total-committed-capital (- (var-get total-committed-capital) (get allocated-amount allocation)))
    
    ;; Remove from active policies
    (map-delete active-policies policy-id)
    (var-set active-policies-count (- (var-get active-policies-count) u1))
    
    (print {
      event: "payout-executed",
      policy-id: policy-id,
      beneficiary: beneficiary,
      payout-amount: payout-amount,
      block: stacks-block-height
    })
    
    (ok payout-amount)
  )
)

;; Release capital for expired policy (no payout)
(define-public (release-policy-capital (policy-id uint))
  (let ((allocation (unwrap! (map-get? policy-allocations { policy-id: policy-id }) ERR-UNAUTHORIZED)))
    
    ;; Check policy is active
    (asserts! (is-eq (get status allocation) "active") ERR-UNAUTHORIZED)
    
    ;; Update policy status
    (map-set policy-allocations
      { policy-id: policy-id }
      (merge allocation { status: "expired" })
    )
    
    ;; Release committed capital
    (var-set total-committed-capital (- (var-get total-committed-capital) (get allocated-amount allocation)))
    
    ;; Remove from active policies
    (map-delete active-policies policy-id)
    (var-set active-policies-count (- (var-get active-policies-count) u1))
    
    (print {
      event: "capital-released",
      policy-id: policy-id,
      amount: (get allocated-amount allocation),
      block: stacks-block-height
    })
    
    (ok (get allocated-amount allocation))
  )
)

;; =================================================================
;; INTERNAL HELPER FUNCTIONS
;; =================================================================

;; Calculate available capacity for a specific tranche
(define-private (get-tranche-available-capacity (tranche-id uint))
  (match (map-get? tranche-info { tranche-id: tranche-id })
    tranche
    (let ((max-capacity (/ (* (get current-balance tranche) (get max-utilization tranche)) u10000)))
      (if (> max-capacity (get current-balance tranche))
        (get current-balance tranche)
        max-capacity
      )
    )
    u0
  )
)

;; =================================================================
;; ADMIN FUNCTIONS
;; =================================================================

;; Emergency pause/unpause vault
(define-public (set-vault-paused (paused bool))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (var-set vault-paused paused)
    (print { event: "vault-pause-toggled", paused: paused, block: stacks-block-height })
    (ok paused)
  )
)

;; Collect premium for liquidity providers (called by PolicyFactory)
(define-public (collect-premium (policy-id uint) (premium-amount uint))
  (begin
    ;; For now, just add to vault balance
    ;; In production, this would distribute to tranches based on allocation
    (var-set total-vault-balance (+ (var-get total-vault-balance) premium-amount))
    
    (print {
      event: "premium-collected",
      policy-id: policy-id,
      amount: premium-amount,
      block: stacks-block-height
    })
    
    (ok premium-amount)
  )
)
