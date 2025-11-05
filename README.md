# Agri-Input-Credit

## Overview

Agri-Input-Credit is a blockchain-based seasonal input financing system designed for smallholder farmers. The platform provides credit lines tied to agricultural seasons with harvest-linked repayment schedules, enabling farmers to access the inputs they need while managing repayment around their crop cycles.

## Problem Statement

Smallholder farmers face significant challenges accessing timely credit for agricultural inputs (seeds, fertilizers, equipment). Traditional lending often requires:
- Rigid repayment schedules that don't align with harvest cycles
- Collateral that farmers don't possess
- Complex application processes with high rejection rates
- High interest rates that reduce profitability

These barriers prevent farmers from investing in quality inputs, limiting productivity and income potential.

## Solution

This smart contract system provides:

- **Seasonal Credit Lines**: Flexible credit tied to specific growing seasons
- **Harvest-Linked Repayment**: Payment schedules aligned with crop harvest milestones
- **Collateral Escrow**: Secure management of produce receipts and guarantee funds
- **Transparent Terms**: Blockchain-based agreement tracking
- **Automated Enforcement**: Smart contract-driven drawdowns and repayments

## Architecture

The system consists of two primary smart contracts:

### 1. Credit Line (`credit-line.clar`)

Manages the entire lifecycle of agricultural credit facilities:

- **Credit Application & Approval**: Farmers apply for seasonal credit lines
- **Drawdown Management**: Controlled fund disbursement tied to season milestones
- **Repayment Scheduling**: Flexible schedules aligned with harvest periods
- **Season Tracking**: Monitor planting, growing, and harvest phases
- **Interest Calculation**: Fair interest based on season duration and amount
- **Default Management**: Handle missed payments and penalties

### 2. Collateral Escrow (`collateral-escrow.clar`)

Handles secure management of collateral and guarantees:

- **Produce Receipt Management**: Store commitments for future harvest delivery
- **Guarantee Fund Escrow**: Hold security deposits from guarantors
- **Release Mechanisms**: Automatic release upon successful repayment
- **Default Claims**: Process collateral liquidation for defaulted loans
- **Multi-Party Support**: Manage farmers, lenders, and guarantors
- **Audit Trail**: Complete transparency in collateral handling

## Key Features

### For Farmers
- Access working capital for agricultural inputs
- Repayment schedules that match cash flow from harvests
- Lower barriers to entry with produce-backed collateral
- Transparent terms and automated processing
- Build credit history for future seasons

### For Lenders
- Reduced default risk through season-aligned repayment
- Collateral management with blockchain transparency
- Automated payment collection and enforcement
- Data-driven risk assessment capabilities
- Access to agricultural lending market

### For Guarantors
- Support local farmers with guarantee funds
- Transparent collateral management
- Automated release of guarantees upon repayment
- Earn fees for providing guarantees

## Technical Specifications

- **Blockchain**: Stacks (Bitcoin Layer 2)
- **Smart Contract Language**: Clarity
- **Credit Terms**: Customizable per season and farmer
- **Collateral Types**: Produce receipts, cash guarantees
- **Season Phases**: Planting, Growing, Harvesting, Off-Season

## Use Cases

### 1. Seed and Fertilizer Financing
A farmer needs $500 for seeds and fertilizer at planting time. They draw down 60% at planting, 40% at mid-season, and repay after harvest with a 15% interest rate over 6 months.

### 2. Equipment Rental
A cooperative needs funds for tractor rental during planting season. They secure the credit with guaranteed future produce delivery and community guarantee funds.

### 3. Multi-Season Credit
An established farmer with good repayment history accesses larger credit lines across multiple seasons, building a sustainable relationship with lenders.

## Credit Lifecycle

```
1. Application → Farmer requests seasonal credit with terms
2. Approval → Lender reviews and approves with conditions
3. Collateral → Farmer deposits produce receipts/guarantees
4. Drawdown → Funds released at season milestones
5. Growing Season → Credit utilized for inputs
6. Harvest → Crop sold, repayment begins
7. Repayment → Payments made according to schedule
8. Completion → Collateral released, credit line closes
```

## Getting Started

### Prerequisites

- Clarinet CLI installed
- Node.js and npm
- Basic understanding of Clarity smart contracts

### Installation

```bash
# Clone the repository
git clone https://github.com/ugodimahope-cmyk/Agri-Input-Credit.git

# Navigate to project directory
cd Agri-Input-Credit

# Install dependencies
npm install

# Run contract checks
clarinet check

# Run tests
npm test
```

## Development

### Project Structure

```
Agri-Input-Credit/
├── contracts/
│   ├── credit-line.clar
│   └── collateral-escrow.clar
├── tests/
│   ├── credit-line.test.ts
│   └── collateral-escrow.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

### Testing

```bash
# Run all tests
clarinet test

# Check contract syntax
clarinet check

# Run in console mode
clarinet console
```

## Smart Contract Functions

### Credit Line Contract

**Public Functions:**
- `apply-for-credit` - Submit credit application
- `approve-credit` - Lender approves credit line
- `drawdown` - Farmer withdraws funds
- `make-repayment` - Process repayment
- `mark-milestone` - Update season progress
- `close-credit-line` - Finalize completed credit

**Read-Only Functions:**
- `get-credit-details` - Query credit line information
- `get-outstanding-balance` - Check remaining debt
- `calculate-interest` - Compute current interest
- `get-repayment-schedule` - View payment timeline

### Collateral Escrow Contract

**Public Functions:**
- `deposit-produce-receipt` - Submit harvest commitment
- `deposit-guarantee` - Add guarantee funds
- `release-collateral` - Return upon repayment
- `claim-default` - Process defaulted collateral
- `update-receipt-value` - Adjust collateral value

**Read-Only Functions:**
- `get-collateral-details` - Query collateral information
- `get-total-collateral-value` - Calculate total backing
- `check-guarantee-status` - Verify guarantee state

## Economic Model

### Interest Rates
- Base rate: 12-18% annually (competitive for agricultural lending)
- Season-adjusted: Rates vary by crop type and risk
- Early repayment discount: 5% reduction for early completion

### Collateral Requirements
- Produce receipts: 120-150% of loan value
- Cash guarantees: 20-30% of loan value
- Combined: Flexible based on risk assessment

### Fee Structure
- Application fee: 1% of credit line
- Drawdown fee: 0.5% per withdrawal
- Late payment penalty: 2% monthly
- Guarantee fee: 3-5% to guarantors

## Risk Management

- **Overcollateralization**: Minimum 120% coverage
- **Phased Drawdowns**: Reduce risk of fund misuse
- **Season Milestones**: Payments tied to actual progress
- **Default Handling**: Automated collateral liquidation
- **Reputation System**: Track farmer payment history

## Roadmap

- **Phase 1**: Core credit and collateral contracts (Current)
- **Phase 2**: Integration with agricultural market prices
- **Phase 3**: Parametric insurance integration for weather risks
- **Phase 4**: Mobile app for farmer access
- **Phase 5**: Multi-crop support with specialized terms
- **Phase 6**: Secondary market for loan bundles

## Security Considerations

- Input validation on all transactions
- Access control for lender/farmer roles
- Secure collateral management
- Immutable repayment records
- Emergency pause mechanisms

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with clear description

## License

MIT License - See LICENSE file for details

## Support

For questions, issues, or contributions:
- Open an issue on GitHub
- Contact: ugodimahope-cmyk

## Acknowledgments

Built with Clarinet and deployed on Stacks blockchain. This project aims to improve financial inclusion for smallholder farmers through blockchain technology.

---

**Note**: This is a development project. Always test thoroughly before deploying to production environments. Ensure compliance with local lending and agricultural regulations.
