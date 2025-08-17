import { describe, expect, it, beforeEach } from "vitest";
import { Cl } from "@stacks/transactions";

const accounts = simnet.getAccounts();
const deployer = accounts.get("deployer")!;
const wallet1 = accounts.get("wallet_1")!;
const wallet2 = accounts.get("wallet_2")!;
const wallet3 = accounts.get("wallet_3")!;

/*
  Comprehensive test suite for the CapitalVault contract
  Tests all major functionality including liquidity management,
  policy capital allocation, and payout execution.
*/

describe("CapitalVault Contract Tests", () => {
  beforeEach(() => {
    // Reset simnet state before each test
    simnet.setEpoch("3.0");
  });

  describe("Initialization", () => {
    it("should initialize with correct tranche configurations", () => {
      // Test senior tranche
      const seniorTranche = simnet.callReadOnlyFn(
        "capital-vault",
        "get-tranche-info",
        [Cl.uint(1)],
        deployer
      );
      
      expect(seniorTranche.result).toBeSome(
        Cl.tuple({
          "total-deposits": Cl.uint(0),
          "total-withdrawals": Cl.uint(0),
          "current-balance": Cl.uint(0),
          "utilization-ratio": Cl.uint(0),
          "max-utilization": Cl.uint(7000), // 70%
          "min-deposit": Cl.uint(1000000), // 1 STX
          "lockup-period": Cl.uint(1440)   // ~10 days
        })
      );

      // Test mezzanine tranche
      const mezzTranche = simnet.callReadOnlyFn(
        "capital-vault",
        "get-tranche-info",
        [Cl.uint(2)],
        deployer
      );
      
      expect(mezzTranche.result).toBeSome(
        Cl.tuple({
          "total-deposits": Cl.uint(0),
          "total-withdrawals": Cl.uint(0),
          "current-balance": Cl.uint(0),
          "utilization-ratio": Cl.uint(0),
          "max-utilization": Cl.uint(8000), // 80%
          "min-deposit": Cl.uint(500000),   // 0.5 STX
          "lockup-period": Cl.uint(2880)    // ~20 days
        })
      );

      // Test junior tranche
      const juniorTranche = simnet.callReadOnlyFn(
        "capital-vault",
        "get-tranche-info",
        [Cl.uint(3)],
        deployer
      );
      
      expect(juniorTranche.result).toBeSome(
        Cl.tuple({
          "total-deposits": Cl.uint(0),
          "total-withdrawals": Cl.uint(0),
          "current-balance": Cl.uint(0),
          "utilization-ratio": Cl.uint(0),
          "max-utilization": Cl.uint(9000), // 90%
          "min-deposit": Cl.uint(100000),   // 0.1 STX
          "lockup-period": Cl.uint(4320)    // ~30 days
        })
      );
    });

    it("should initialize with empty vault stats", () => {
      const vaultStats = simnet.callReadOnlyFn(
        "capital-vault",
        "get-vault-stats",
        [],
        deployer
      );
      
      expect(vaultStats.result).toStrictEqual(
        Cl.tuple({
          "total-balance": Cl.uint(0),
          "committed-capital": Cl.uint(0),
          "available-capital": Cl.uint(0),
          "active-policies": Cl.uint(0),
          "is-paused": Cl.bool(false)
        })
      );
    });
  });

  describe("Liquidity Provider Operations", () => {
    describe("Deposit Liquidity", () => {
      it("should allow valid deposits to senior tranche", () => {
        const depositAmount = 2000000; // 2 STX
        
        const result = simnet.callPublicFn(
          "capital-vault",
          "deposit-liquidity",
          [Cl.uint(1), Cl.uint(depositAmount)],
          wallet1
        );
        
        expect(result.result).toBeOk(Cl.uint(depositAmount));
        
        // Check position was created
        const position = simnet.callReadOnlyFn(
          "capital-vault",
          "get-liquidity-position",
          [Cl.principal(wallet1), Cl.uint(1)],
          deployer
        );
        
        expect(position.result).toBeSome(
          Cl.tuple({
            "deposit-amount": Cl.uint(depositAmount),
            "deposit-block": Cl.uint(simnet.blockHeight),
            "premium-earned": Cl.uint(0),
            "last-interaction": Cl.uint(simnet.blockHeight)
          })
        );
        
        // Check tranche info updated
        const tranche = simnet.callReadOnlyFn(
          "capital-vault",
          "get-tranche-info",
          [Cl.uint(1)],
          deployer
        );
        
        expect(tranche.result).toBeSome(
          Cl.tuple({
            "total-deposits": Cl.uint(depositAmount),
            "total-withdrawals": Cl.uint(0),
            "current-balance": Cl.uint(depositAmount),
            "utilization-ratio": Cl.uint(0),
            "max-utilization": Cl.uint(7000),
            "min-deposit": Cl.uint(1000000),
            "lockup-period": Cl.uint(1440)
          })
        );
      });

      it("should reject deposits below minimum amount", () => {
        const depositAmount = 500000; // 0.5 STX (below 1 STX minimum for senior)
        
        const result = simnet.callPublicFn(
          "capital-vault",
          "deposit-liquidity",
          [Cl.uint(1), Cl.uint(depositAmount)],
          wallet1
        );
        
        expect(result.result).toBeErr(Cl.uint(1006)); // ERR-MINIMUM-DEPOSIT-NOT-MET
      });

      it("should reject deposits when vault is paused", () => {
        // Pause vault
        simnet.callPublicFn(
          "capital-vault",
          "set-vault-paused",
          [Cl.bool(true)],
          deployer
        );
        
        const depositAmount = 2000000; // 2 STX
        
        const result = simnet.callPublicFn(
          "capital-vault",
          "deposit-liquidity",
          [Cl.uint(1), Cl.uint(depositAmount)],
          wallet1
        );
        
        expect(result.result).toBeErr(Cl.uint(1003)); // ERR-VAULT-PAUSED
      });

      it("should allow deposits to multiple tranches", () => {
        // Deposit to senior tranche
        const seniorDeposit = 2000000; // 2 STX
        simnet.callPublicFn(
          "capital-vault",
          "deposit-liquidity",
          [Cl.uint(1), Cl.uint(seniorDeposit)],
          wallet1
        );

        // Deposit to mezzanine tranche
        const mezzDeposit = 1000000; // 1 STX
        simnet.callPublicFn(
          "capital-vault",
          "deposit-liquidity",
          [Cl.uint(2), Cl.uint(mezzDeposit)],
          wallet1
        );

        // Deposit to junior tranche
        const juniorDeposit = 500000; // 0.5 STX
        simnet.callPublicFn(
          "capital-vault",
          "deposit-liquidity",
          [Cl.uint(3), Cl.uint(juniorDeposit)],
          wallet1
        );

        // Check vault stats show total deposits
        const vaultStats = simnet.callReadOnlyFn(
          "capital-vault",
          "get-vault-stats",
          [],
          deployer
        );
        
        const totalExpected = seniorDeposit + mezzDeposit + juniorDeposit;
        expect(vaultStats.result).toStrictEqual(
          Cl.tuple({
            "total-balance": Cl.uint(totalExpected),
            "committed-capital": Cl.uint(0),
            "available-capital": Cl.uint(totalExpected),
            "active-policies": Cl.uint(0),
            "is-paused": Cl.bool(false)
          })
        );
      });
    });

    describe("Withdraw Liquidity", () => {
      beforeEach(() => {
        // Setup initial deposits
        simnet.callPublicFn(
          "capital-vault",
          "deposit-liquidity",
          [Cl.uint(1), Cl.uint(2000000)], // 2 STX to senior
          wallet1
        );
        
        simnet.callPublicFn(
          "capital-vault",
          "deposit-liquidity",
          [Cl.uint(2), Cl.uint(1000000)], // 1 STX to mezz
          wallet2
        );
      });

      it("should reject withdrawal during lockup period", () => {
        const withdrawAmount = 1000000; // 1 STX
        
        const result = simnet.callPublicFn(
          "capital-vault",
          "withdraw-liquidity",
          [Cl.uint(1), Cl.uint(withdrawAmount)],
          wallet1
        );
        
        expect(result.result).toBeErr(Cl.uint(1007)); // ERR-WITHDRAWAL-LOCKUP
      });

      it("should reject withdrawal of more than deposited", () => {
        // Fast forward past lockup
        simnet.mineEmptyBlocks(1441);
        
        const withdrawAmount = 3000000; // 3 STX (more than 2 STX deposited)
        
        const result = simnet.callPublicFn(
          "capital-vault",
          "withdraw-liquidity",
          [Cl.uint(1), Cl.uint(withdrawAmount)],
          wallet1
        );
        
        expect(result.result).toBeErr(Cl.uint(1001)); // ERR-INSUFFICIENT-FUNDS
      });
    });
  });

  describe("Policy Capital Allocation", () => {
    beforeEach(() => {
      // Setup liquidity across all tranches
      simnet.callPublicFn(
        "capital-vault",
        "deposit-liquidity",
        [Cl.uint(1), Cl.uint(10000000)], // 10 STX to senior
        wallet1
      );
      
      simnet.callPublicFn(
        "capital-vault",
        "deposit-liquidity",
        [Cl.uint(2), Cl.uint(5000000)], // 5 STX to mezz
        wallet2
      );
      
      simnet.callPublicFn(
        "capital-vault",
        "deposit-liquidity",
        [Cl.uint(3), Cl.uint(2000000)], // 2 STX to junior
        wallet3
      );
    });

    it("should successfully allocate capital for a policy", () => {
      const policyId = 1;
      const requiredAmount = 5000000; // 5 STX
      
      const result = simnet.callPublicFn(
        "capital-vault",
        "allocate-policy-capital",
        [Cl.uint(policyId), Cl.uint(requiredAmount)],
        deployer
      );
      
      expect(result.result).toBeOk(Cl.uint(requiredAmount));
      
      // Check allocation was recorded
      const allocation = simnet.callReadOnlyFn(
        "capital-vault",
        "get-policy-allocation",
        [Cl.uint(policyId)],
        deployer
      );
      
      expect(allocation.result).toBeSome(
        Cl.tuple({
          "allocated-amount": Cl.uint(requiredAmount),
          "tranche-distribution": Cl.list([
            Cl.tuple({ "tranche-id": Cl.uint(1), "amount": Cl.uint(5000000) }),
            Cl.tuple({ "tranche-id": Cl.uint(2), "amount": Cl.uint(0) }),
            Cl.tuple({ "tranche-id": Cl.uint(3), "amount": Cl.uint(0) })
          ]),
          "allocation-block": Cl.uint(simnet.blockHeight),
          "status": Cl.stringAscii("active")
        })
      );
    });

    it("should reject allocation when insufficient funds", () => {
      const policyId = 1;
      const requiredAmount = 20000000; // 20 STX (more than available)
      
      const result = simnet.callPublicFn(
        "capital-vault",
        "allocate-policy-capital",
        [Cl.uint(policyId), Cl.uint(requiredAmount)],
        deployer
      );
      
      expect(result.result).toBeErr(Cl.uint(1001)); // ERR-INSUFFICIENT-FUNDS
    });

    it("should reject duplicate policy allocation", () => {
      const policyId = 1;
      const requiredAmount = 5000000; // 5 STX
      
      // First allocation
      simnet.callPublicFn(
        "capital-vault",
        "allocate-policy-capital",
        [Cl.uint(policyId), Cl.uint(requiredAmount)],
        deployer
      );
      
      // Second allocation (should fail)
      const result = simnet.callPublicFn(
        "capital-vault",
        "allocate-policy-capital",
        [Cl.uint(policyId), Cl.uint(requiredAmount)],
        deployer
      );
      
      expect(result.result).toBeErr(Cl.uint(1000)); // ERR-UNAUTHORIZED
    });
  });

  describe("Admin Functions", () => {
    it("should allow owner to pause/unpause vault", () => {
      // Pause vault
      const pauseResult = simnet.callPublicFn(
        "capital-vault",
        "set-vault-paused",
        [Cl.bool(true)],
        deployer
      );
      
      expect(pauseResult.result).toBeOk(Cl.bool(true));
      
      // Check vault is paused
      const vaultStats = simnet.callReadOnlyFn(
        "capital-vault",
        "get-vault-stats",
        [],
        deployer
      );
      
      expect(vaultStats.result).toStrictEqual(
        Cl.tuple({
          "total-balance": Cl.uint(0),
          "committed-capital": Cl.uint(0),
          "available-capital": Cl.uint(0),
          "active-policies": Cl.uint(0),
          "is-paused": Cl.bool(true)
        })
      );
      
      // Unpause vault
      const unpauseResult = simnet.callPublicFn(
        "capital-vault",
        "set-vault-paused",
        [Cl.bool(false)],
        deployer
      );
      
      expect(unpauseResult.result).toBeOk(Cl.bool(false));
    });

    it("should reject pause from non-owner", () => {
      const result = simnet.callPublicFn(
        "capital-vault",
        "set-vault-paused",
        [Cl.bool(true)],
        wallet1
      );
      
      expect(result.result).toBeErr(Cl.uint(1000)); // ERR-UNAUTHORIZED
    });

    it("should allow premium collection", () => {
      const policyId = 1;
      const premiumAmount = 1000000; // 1 STX
      
      const result = simnet.callPublicFn(
        "capital-vault",
        "collect-premium",
        [Cl.uint(policyId), Cl.uint(premiumAmount)],
        deployer
      );
      
      expect(result.result).toBeOk(Cl.uint(premiumAmount));
      
      // Check vault balance increased
      const vaultStats = simnet.callReadOnlyFn(
        "capital-vault",
        "get-vault-stats",
        [],
        deployer
      );
      
      expect(vaultStats.result).toStrictEqual(
        Cl.tuple({
          "total-balance": Cl.uint(premiumAmount),
          "committed-capital": Cl.uint(0),
          "available-capital": Cl.uint(premiumAmount),
          "active-policies": Cl.uint(0),
          "is-paused": Cl.bool(false)
        })
      );
    });
  });

  describe("Read-Only Functions", () => {
    beforeEach(() => {
      // Setup some test data
      simnet.callPublicFn(
        "capital-vault",
        "deposit-liquidity",
        [Cl.uint(1), Cl.uint(5000000)],
        wallet1
      );
    });

    it("should correctly calculate available capacity", () => {
      const capacity = simnet.callReadOnlyFn(
        "capital-vault",
        "get-available-capacity",
        [],
        deployer
      );
      
      expect(capacity.result).toBeUint(5000000); // All 5 STX available
    });

    it("should correctly check withdrawal eligibility", () => {
      // Should not be able to withdraw during lockup
      const canWithdrawDuringLockup = simnet.callReadOnlyFn(
        "capital-vault",
        "can-withdraw",
        [Cl.principal(wallet1), Cl.uint(1)],
        deployer
      );
      
      expect(canWithdrawDuringLockup.result).toBeBool(false);
      
      // Fast forward past lockup
      simnet.mineEmptyBlocks(1441);
      
      const canWithdrawAfterLockup = simnet.callReadOnlyFn(
        "capital-vault",
        "can-withdraw",
        [Cl.principal(wallet1), Cl.uint(1)],
        deployer
      );
      
      expect(canWithdrawAfterLockup.result).toBeBool(true);
    });
  });
});
