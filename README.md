# 🌾 Agricultural Crop Insurance and Yield Verification System

[![Stacks](https://img.shields.io/badge/Stacks-Blockchain-662D91?style=for-the-badge&logo=blockstack)](https://stacks.co)
[![Clarity](https://img.shields.io/badge/Clarity-Smart%20Contracts-FF6B6B?style=for-the-badge)](https://clarity-lang.org)
[![sBTC](https://img.shields.io/badge/sBTC-Settlement-F7931A?style=for-the-badge&logo=bitcoin)](https://github.com/stacks-network/sbtc)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg?style=for-the-badge)](https://opensource.org/licenses/MIT)

> **Parametric crop insurance powered by blockchain technology, delivering automated payouts when weather conditions cross predefined thresholds.**

A revolutionary AgriTech solution that combines parametric insurance with blockchain technology to provide fast, transparent, and automated crop insurance. Built on the Stacks blockchain with Clarity smart contracts and sBTC settlement, this system eliminates traditional loss assessments and provides instant liquidity to farmers when needed most.

<!-- Add project banner/hero image here -->
![Project Banner](docs/images/banner.png)

---

## 🚀 Tech Stack

<div align="center">

| **Blockchain** | **Smart Contracts** | **Settlement** | **Testing** | **Frontend** |
|:--------------:|:------------------:|:--------------:|:-----------:|:------------:|
| ![Stacks](https://img.shields.io/badge/Stacks-662D91?style=for-the-badge&logo=blockstack&logoColor=white) | ![Clarity](https://img.shields.io/badge/Clarity-FF6B6B?style=for-the-badge&logoColor=white) | ![sBTC](https://img.shields.io/badge/sBTC-F7931A?style=for-the-badge&logo=bitcoin&logoColor=white) | ![Vitest](https://img.shields.io/badge/Vitest-6E9F18?style=for-the-badge&logo=vitest&logoColor=white) | ![TypeScript](https://img.shields.io/badge/TypeScript-3178C6?style=for-the-badge&logo=typescript&logoColor=white) |

</div>

### Additional Technologies
- **Oracle Integration**: Weather and satellite data providers
- **Settlement Assets**: sBTC, USD-pegged stablecoins
- **Development**: Clarinet SDK, Stacks.js
- **Monitoring**: Real-time dashboards and analytics

---

## ✨ Features

- ✅ **Parametric Insurance** - No loss assessments, only weather-based triggers
- ✅ **Automated Payouts** - 95% of eligible events settled within 1 hour
- ✅ **Blockchain Transparency** - All policies and payouts on-chain and auditable
- ✅ **Fast Settlement** - sBTC and stablecoin settlement options
- ✅ **Multi-Coverage Types** - Drought, flood, heat stress, and yield verification
- ✅ **Oracle Integration** - Trusted weather and satellite data feeds
- ✅ **Group Policies** - Support for cooperatives and aggregators
- ✅ **Regulatory Compliant** - Built with compliance frameworks in mind
- ✅ **Low Administrative Costs** - 40-60% lower expenses vs traditional insurance
- ✅ **Real-time Monitoring** - Live dashboard for trigger tracking

---

## 🏗️ Installation

### Prerequisites

- [Node.js](https://nodejs.org/) (v18 or higher)
- [Clarinet](https://github.com/hirosystems/clarinet) (latest version)
- [Git](https://git-scm.com/)

### Setup Development Environment

1. **Clone the repository**
   ```bash
   git clone https://github.com/your-username/Agricultural-Crop-Insurance-and-Yield-Verification-System.git
   cd Agricultural-Crop-Insurance-and-Yield-Verification-System
   ```

2. **Install dependencies**
   ```bash
   npm install
   ```

3. **Initialize Clarinet (if needed)**
   ```bash
   clarinet new . --force
   ```

4. **Verify installation**
   ```bash
   clarinet check
   npm test
   ```

### Environment Configuration

Create environment configuration files for different networks:

```bash
# Copy example environment files
cp .env.example .env.local
cp settings/Devnet.toml.example settings/Devnet.toml
```

---

## 🚀 Usage

### Running Tests

Execute the comprehensive test suite:

```bash
# Run all tests
npm test

# Run tests with coverage report
npm run test:report

# Watch mode for development
npm run test:watch

# Check smart contracts
clarinet check
```

### Development Workflow

1. **Start local development environment**
   ```bash
   clarinet integrate
   ```

2. **Deploy contracts to devnet**
   ```bash
   clarinet deploy --devnet
   ```

3. **Interact with contracts**
   ```bash
   clarinet console
   ```

### Example Policy Creation

```clarity
;; Example: Create a drought protection policy
(contract-call? .policy-factory create-policy
  {
    farmer: tx-sender,
    crop-type: "corn",
    coverage-amount: u10000,
    premium: u500,
    trigger-rainfall-mm: u50,
    coverage-start: u1712016000,
    coverage-end: u1719878400
  }
)
```

<!-- Add usage screenshots/GIFs here -->
![Policy Creation Flow](docs/images/policy-creation-flow.gif)
![Dashboard Screenshot](docs/images/dashboard-screenshot.png)

---

## 📖 Documentation

For comprehensive product specifications and technical details, refer to the **[Product Requirements Document (PRD)](./project%20scope)**.

### Key Documentation Sections:
- **[Architecture Overview](docs/architecture.md)** - System design and component interaction
- **[Smart Contract API](docs/smart-contracts.md)** - Contract interfaces and functions
- **[Oracle Integration](docs/oracles.md)** - Weather data and trigger mechanisms
- **[Settlement Guide](docs/settlement.md)** - Payout processes and asset handling
- **[Testing Guide](docs/testing.md)** - Comprehensive testing strategies

---

## 🏛️ Project Structure

```
Agricultural-Crop-Insurance-and-Yield-Verification-System/
├── contracts/                 # Clarity smart contracts
│   ├── policy-factory.clar   # Policy creation and management
│   ├── oracle-bridge.clar    # Oracle data integration
│   ├── payout-engine.clar    # Automated payout logic
│   └── capital-vault.clar    # Fund management
├── tests/                    # Test suites
│   ├── unit/                # Unit tests
│   ├── integration/         # Integration tests
│   └── property/            # Property-based tests
├── settings/                # Network configurations
│   ├── Devnet.toml          # Development network
│   ├── Testnet.toml         # Test network
│   └── Mainnet.toml         # Production network
├── docs/                    # Documentation
├── scripts/                 # Deployment and utility scripts
└── frontend/                # User interface (planned)
```

---

## 🤝 Contributing

We welcome contributions from the community! Please read our [Contributing Guidelines](CONTRIBUTING.md) before submitting pull requests.

### Development Process

1. **Fork the repository**
2. **Create a feature branch**
   ```bash
   git checkout -b feature/amazing-feature
   ```
3. **Make your changes**
4. **Run tests**
   ```bash
   npm test
   clarinet check
   ```
5. **Commit your changes**
   ```bash
   git commit -m 'Add some amazing feature'
   ```
6. **Push to the branch**
   ```bash
   git push origin feature/amazing-feature
   ```
7. **Open a Pull Request**

### Code Standards
- Follow [Clarity coding conventions](https://book.clarity-lang.org/ch02-02-coding-conventions.html)
- Write comprehensive tests for new features
- Update documentation for API changes
- Ensure all CI checks pass

### Bug Reports & Feature Requests
- Use [GitHub Issues](https://github.com/your-username/Agricultural-Crop-Insurance-and-Yield-Verification-System/issues) for bug reports
- Include detailed reproduction steps
- Provide system information and error logs

---

## 🎯 Roadmap

### Phase 0 - Sandbox (4-6 weeks) ✅
- [x] Contract MVP on testnet
- [x] Oracle dry runs
- [x] Basic pricing calibration
- [x] Farmer app prototype

### Phase 1 - Pilot (8-12 weeks) 🚧
- [ ] Stable contracts v1
- [ ] Bilingual farmer application
- [ ] Aggregator onboarding
- [ ] Real payout testing
- **Target**: 500-1,000 policies across 2 zones

### Phase 2 - Scale-Up (Next Season) 📋
- [ ] Capital vault tranching
- [ ] Reinsurer integration
- [ ] Multi-metric templates
- [ ] Governance module
- **Target**: 10,000+ policies, 3+ crops

---

## 🏆 Key Performance Indicators

| Metric | Target | Status |
|--------|---------|---------|
| **Payout Speed** | 95% within 1 hour | 🎯 In Development |
| **Administrative Efficiency** | 40-60% cost reduction | 🎯 In Development |
| **Coverage Reach** | 10,000 policies (Season 1) | 📈 Planning |
| **Basis Risk** | ≤15% historical mismatch | 🎯 In Development |
| **Capital Efficiency** | ≥70% utilization | 📊 Modeling |
| **User Satisfaction** | ≥80% renewal intent | 📋 Future Metric |

---

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

```
MIT License

Copyright (c) 2025 Agricultural Crop Insurance System Contributors

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.
```

---

## 📞 Contact & Support

<div align="center">

[![GitHub](https://img.shields.io/badge/GitHub-Repository-181717?style=for-the-badge&logo=github)](https://github.com/your-username/Agricultural-Crop-Insurance-and-Yield-Verification-System)
[![Discord](https://img.shields.io/badge/Discord-Community-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/your-discord)
[![Twitter](https://img.shields.io/badge/Twitter-Updates-1DA1F2?style=for-the-badge&logo=twitter&logoColor=white)](https://twitter.com/your-twitter)
[![Documentation](https://img.shields.io/badge/Docs-GitBook-3884FF?style=for-the-badge&logo=gitbook&logoColor=white)](https://docs.your-project.com)

</div>

### Get Help

- 📖 **Documentation**: [docs.your-project.com](https://docs.your-project.com)
- 💬 **Community Discord**: [Join our Discord](https://discord.gg/your-discord)
- 🐛 **Bug Reports**: [GitHub Issues](https://github.com/your-username/Agricultural-Crop-Insurance-and-Yield-Verification-System/issues)
- 📧 **Email**: [contact@your-project.com](mailto:contact@your-project.com)

### Project Maintainer

**officialandytyler** - Project Owner  
- GitHub: [@officialandytyler](https://github.com/officialandytyler)
- Email: [andy@your-project.com](mailto:andy@your-project.com)

---

<div align="center">

**Built with ❤️ for farmers worldwide**

*Empowering agricultural communities through blockchain technology and parametric insurance*

![Agriculture](https://img.shields.io/badge/Made%20for-Agriculture-228B22?style=for-the-badge&logo=leaf&logoColor=white)
![Blockchain](https://img.shields.io/badge/Powered%20by-Blockchain-662D91?style=for-the-badge&logo=blockstack&logoColor=white)

[⬆ Back to Top](#-agricultural-crop-insurance-and-yield-verification-system)

</div>
