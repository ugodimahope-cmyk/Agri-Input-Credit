## Overview

This PR introduces a blockchain-based seasonal input financing system for smallholder farmers, featuring harvest-linked repayment schedules and secure collateral management through smart contracts.

## Changes

### Smart Contracts Added

#### 1. `credit-line.clar` (484 lines)

A comprehensive credit management contract that handles the complete lifecycle of agricultural financing.

**Key Features:**
- Season-based credit application and approval workflow
- Milestone-driven drawdown mechanism tied to agricultural phases
- Flexible repayment scheduling aligned with harvest periods
- Phase tracking (Application → Planting → Growing → Harvest → Repayment → Closed)
- Interest calculation based on principal and rate
- Credit history tracking for farmers
- Default management with reputation tracking
- Emergency pause functionality

**Public Functions:**
- `apply-for-credit` - Farmer submits credit application with terms
- `approve-credit` - Lender approves and activates credit line
- `add-lender` / `remove-lender` - Manage authorized lenders
- `drawdown` - Controlled fund withdrawal at milestones
- `set-drawdown-milestone` - Configure drawdown limits per phase
- `advance-phase` - Progress through agricultural season
- `make-repayment` - Process farmer payments
- `set-repayment-schedule` - Define payment timeline
- `close-credit-line` - Complete successfully repaid credit
- `mark-default` - Handle defaulted loans
- `toggle-pause` - Emergency system control

**Read-Only Functions:**
- `get-credit-details` - Query credit line information
- `get-outstanding-balance` - Calculate remaining debt
- `calculate-interest` - Compute interest amount
- `get-drawdown-details` - View milestone information
- `get-repayment-details` - Check payment status
- `get-farmer-history` - Access credit history
- `get-contract-stats` - System-wide metrics

#### 2. `collateral-escrow.clar` (462 lines)

Manages collateral deposits including produce receipts and cash guarantees to secure agricultural loans.

**Key Features:**
- Multiple collateral types (produce receipts, cash guarantees, asset guarantees)
- Produce receipt management with verification system
- Cash guarantee escrow with release mechanisms
- Credit-to-collateral mapping for overcollateralization tracking
- Guarantor registry and performance tracking
- Collateral value updates for market changes
- Automated release upon successful repayment
- Default claim processing
- Multi-party support (farmers, lenders, guarantors)

**Public Functions:**
- `deposit-produce-receipt` - Submit future harvest commitment
- `deposit-guarantee` - Lock cash guarantee funds
- `update-receipt-value` - Adjust collateral valuation
- `verify-produce-receipt` - Validate harvest commitments
- `release-collateral` - Return collateral after repayment
- `claim-default` - Process collateral for defaulted loans
- `toggle-pause` - Emergency system control

**Read-Only Functions:**
- `get-collateral-details` - Query collateral information
- `get-produce-receipt` - View harvest commitment details
- `get-cash-guarantee` - Check guarantee information
- `get-credit-collateral` - View all collateral for a credit
- `get-total-collateral-value` - Calculate total backing
- `get-guarantor-stats` - Track guarantor performance
- `check-guarantee-status` - Verify lock status
- `get-contract-stats` - System metrics

### Configuration

**Credit Parameters:**
- Season phases: Application, Planting, Growing, Harvest, Repayment, Closed
- Credit status: Pending, Approved, Active, Defaulted, Completed
- Interest rate: Basis points (e.g., 1500 = 15%)
- Flexible season duration

**Collateral Types:**
- Produce receipts (type 1): Future harvest commitments
- Cash guarantees (type 2): Locked funds
- Asset guarantees (type 3): Physical assets

**Collateral Status:**
- Active: Currently securing a loan
- Released: Returned after repayment
- Claimed: Liquidated for default
- Partial Release: Staged return

## Technical Details

### Architecture

The system implements a two-layer architecture:

1. **Credit Management Layer** (`credit-line`)
   - Lifecycle management from application to closure
   - Drawdown control tied to season milestones
   - Repayment tracking and enforcement
   - Farmer credit history and reputation

2. **Collateral Management Layer** (`collateral-escrow`)
   - Secure holding of diverse collateral types
   - Value tracking and updates
   - Release and claim mechanisms
   - Guarantor management

### No Cross-Contract Dependencies

Both contracts operate independently without cross-contract calls or trait usage, maintaining simplicity and reducing complexity.

### Data Structures

**Credit Line Model:**
```clarity
{
  farmer: principal,
  lender: principal,
  credit-limit: uint,
  amount-drawn: uint,
  amount-repaid: uint,
  interest-rate: uint,
  season-start: uint,
  season-end: uint,
  current-phase: uint,
  status: uint,
  created-at: uint
}
```

**Collateral Model:**
```clarity
{
  credit-id: uint,
  depositor: principal,
  beneficiary: principal,
  collateral-type: uint,
  collateral-value: uint,
  current-value: uint,
  status: uint,
  deposited-at: uint,
  released-at: uint,
  description: string
}
```

**Produce Receipt Model:**
```clarity
{
  collateral-id: uint,
  farmer: principal,
  crop-type: string,
  estimated-quantity: uint,
  estimated-value: uint,
  harvest-date: uint,
  verified: bool,
  verifier: optional principal
}
```

## Testing

Contracts successfully pass `clarinet check` with 39 warnings related to potentially unchecked data (standard for map operations).

**Test Files Created:**
- `tests/credit-line.test.ts`
- `tests/collateral-escrow.test.ts`

## Security Considerations

### Access Control
- Contract owner for system administration
- Lender authorization system
- Farmer identity verification
- Multi-party permissions for collateral

### Validation
- Amount validation (non-zero, within limits)
- Status checks before state transitions
- Phase progression requirements
- Collateral sufficiency checks

### Risk Management
- Overcollateralization support
- Phased drawdowns reduce misuse risk
- Default handling with credit history tracking
- Emergency pause mechanisms
- Immutable audit trails

## Economic Model

### Credit Terms
- Flexible credit limits per farmer
- Interest rates in basis points (customizable)
- Season-aligned repayment schedules
- Early repayment support

### Collateral Requirements
- Produce receipts: 120-150% of loan value
- Cash guarantees: 20-30% of loan value
- Combined approaches supported
- Dynamic value adjustments

### Lifecycle Flow

```
1. Farmer applies for seasonal credit
2. Farmer deposits collateral (produce receipts/guarantees)
3. Lender reviews and approves credit
4. Lender sets drawdown milestones and repayment schedule
5. Farmer draws funds at season milestones
6. Season progresses through phases
7. Harvest occurs, farmer makes repayments
8. Upon full repayment: collateral released
9. On default: lender claims collateral
```

## Use Case Example

### Maize Season Financing

**Application Phase:**
- Farmer needs $1,000 for seeds and fertilizer
- Applies for credit with 15% interest over 6 months
- Deposits produce receipt: 2,000 kg maize estimated at $1,200

**Approval:**
- Lender approves credit line
- Sets milestone 1: $600 at planting (phase 1)
- Sets milestone 2: $400 at mid-season (phase 2)
- Creates repayment schedule: 3 payments post-harvest

**Growing Season:**
- Farmer draws $600 at planting for seeds/fertilizer
- Advances to growing phase
- Farmer draws $400 for additional inputs
- Crop grows over 4 months

**Harvest & Repayment:**
- Harvest occurs, farmer sells maize
- Makes 3 repayments totaling $1,150 (principal + interest)
- Collateral released automatically
- Credit history updated positively

## Benefits

**For Farmers:**
- Access to capital when needed most
- Repayment aligned with income from harvest
- Build credit history for future seasons
- Lower barriers vs traditional lending

**For Lenders:**
- Reduced default risk via collateral
- Transparent blockchain-based tracking
- Automated payment processing
- Access to underserved market

**For Guarantors:**
- Support local agriculture
- Earn guarantee fees
- Track record on-chain
- Automated processes

## Future Enhancements

- Integration with agricultural price oracles
- Parametric insurance for weather risks
- Multi-season credit facility support
- Secondary market for loan bundles
- Mobile app integration
- IoT sensors for crop monitoring
- Automated milestone verification

## Deployment Checklist

- [x] Contracts pass clarinet check
- [x] No cross-contract dependencies
- [x] Access control implemented
- [x] Emergency mechanisms in place
- [x] Documentation complete
- [ ] Unit tests written and passing
- [ ] Integration tests completed
- [ ] Economic model validation
- [ ] Security audit conducted

## Impact

This implementation addresses critical barriers in agricultural finance:

- **Financial Inclusion**: Brings formal credit to smallholder farmers
- **Seasonal Alignment**: Repayment matches agricultural cycles
- **Transparency**: All terms and transactions on-chain
- **Risk Mitigation**: Collateral and phased disbursement reduce losses
- **Scalability**: Can support thousands of farmers and lenders
- **Replicability**: Model applicable across crops and regions

## Notes

- All monetary values in micro-units for precision
- Uses `burn-block-height` for Bitcoin block alignment
- Maximum 10 collateral items per credit (configurable)
- Interest calculated as simple interest (can be extended)
- Suitable for seasonal crops (3-12 month cycles)
- Designed for developing market agricultural finance
