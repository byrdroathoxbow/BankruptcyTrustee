# BankruptcyTrustee

A multi-signature wallet smart contract for bankruptcy proceedings requiring trustee and court approval. Built on the Stacks blockchain using Clarity smart contract language.

## Overview

BankruptcyTrustee is a secure, transparent smart contract designed to manage bankruptcy estate funds with dual authorization requirements. The contract ensures that all fund disbursements require approval from both a designated bankruptcy trustee and a court official, providing robust oversight and preventing unauthorized transactions.

## Features

- **Dual Authorization System**: All disbursements require approval from both trustee and court
- **Proposal-Based Disbursements**: Structured proposal system for transparent fund management
- **Time-Locked Proposals**: Automatic proposal expiry to prevent stale authorizations (default: 144 blocks / ~24 hours)
- **Deposit Tracking**: Individual deposit tracking for all contributors
- **Emergency Withdrawal**: Owner-only emergency withdrawal function for critical situations
- **Balance Verification**: Built-in checks to prevent over-disbursement
- **Immutable Audit Trail**: All proposals and approvals permanently recorded on-chain

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Default Proposal Expiry**: 144 blocks (approximately 24 hours)
- **Contract Type**: Multi-signature wallet

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Only contract owner can perform this action |
| u101 | err-not-trustee | Caller is not the designated trustee |
| u102 | err-not-court | Caller is not the designated court official |
| u103 | err-invalid-proposal | Proposal does not exist |
| u104 | err-already-approved | Proposal already approved by this party |
| u105 | err-not-approved | Proposal not fully approved |
| u106 | err-already-executed | Proposal already executed |
| u107 | err-insufficient-funds | Insufficient contract balance |
| u108 | err-proposal-expired | Proposal has expired |
| u109 | err-invalid-amount | Invalid amount (must be greater than 0) |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- Node.js (v16 or higher)
- npm or yarn

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd BankruptcyTrustee
```

2. Navigate to the contract directory:
```bash
cd BankruptcyTrustee_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
npm test
```

5. Run tests with coverage:
```bash
npm run test:report
```

## Usage Examples

### Setting Up the Contract

After deployment, the contract owner must designate the trustee and court officials:

```clarity
;; Set the trustee
(contract-call? .BankruptcyTrustee set-trustee 'ST1TRUSTEE_ADDRESS)

;; Set the court official
(contract-call? .BankruptcyTrustee set-court 'ST1COURT_ADDRESS)
```

### Depositing Funds

Any principal can deposit STX into the bankruptcy estate:

```clarity
;; Deposit 1000 STX (in microSTX)
(contract-call? .BankruptcyTrustee deposit u1000000000)
```

### Creating a Disbursement Proposal

Either the trustee or court can create a proposal:

```clarity
;; Create proposal to disburse 500 STX to creditor
(contract-call? .BankruptcyTrustee create-proposal
  'ST1CREDITOR_ADDRESS
  u500000000
  "Payment to Creditor #1234")
```

### Approving a Proposal

Both trustee and court must approve:

```clarity
;; Trustee approves proposal 0
(contract-call? .BankruptcyTrustee trustee-approve u0)

;; Court approves proposal 0
(contract-call? .BankruptcyTrustee court-approve u0)
```

### Executing an Approved Proposal

Once both parties have approved, either can execute:

```clarity
;; Execute proposal 0
(contract-call? .BankruptcyTrustee execute-proposal u0)
```

## Contract Functions Documentation

### Administrative Functions

#### `set-trustee`
**Access**: Owner only
**Parameters**: `new-trustee: principal`
**Returns**: `(response bool uint)`
**Description**: Designates the bankruptcy trustee who can create and approve proposals.

#### `set-court`
**Access**: Owner only
**Parameters**: `new-court: principal`
**Returns**: `(response bool uint)`
**Description**: Designates the court official who can create and approve proposals.

#### `set-proposal-expiry`
**Access**: Owner only
**Parameters**: `blocks: uint`
**Returns**: `(response bool uint)`
**Description**: Sets the number of blocks before proposals expire.

### Deposit Functions

#### `deposit`
**Access**: Public
**Parameters**: `amount: uint`
**Returns**: `(response uint uint)`
**Description**: Deposits STX into the bankruptcy estate. Tracks individual deposits.

### Proposal Functions

#### `create-proposal`
**Access**: Trustee or Court only
**Parameters**:
- `recipient: principal` - Address to receive funds
- `amount: uint` - Amount in microSTX
- `memo: (string-ascii 256)` - Description of the disbursement

**Returns**: `(response uint uint)` - Returns proposal ID
**Description**: Creates a new disbursement proposal. Automatically approved by the creator.

#### `trustee-approve`
**Access**: Trustee only
**Parameters**: `proposal-id: uint`
**Returns**: `(response bool uint)`
**Description**: Trustee approves a proposal. Cannot approve twice or after execution.

#### `court-approve`
**Access**: Court only
**Parameters**: `proposal-id: uint`
**Returns**: `(response bool uint)`
**Description**: Court approves a proposal. Cannot approve twice or after execution.

#### `execute-proposal`
**Access**: Trustee or Court
**Parameters**: `proposal-id: uint`
**Returns**: `(response bool uint)`
**Description**: Executes a fully approved proposal, transferring funds to the recipient.

### Emergency Functions

#### `emergency-withdraw`
**Access**: Owner only
**Parameters**:
- `recipient: principal` - Address to receive funds
- `amount: uint` - Amount in microSTX

**Returns**: `(response bool uint)`
**Description**: Emergency withdrawal function bypassing approval process. Use only in critical situations.

### Read-Only Functions

#### `get-trustee`
**Returns**: `(response principal uint)`
**Description**: Returns the current trustee address.

#### `get-court`
**Returns**: `(response principal uint)`
**Description**: Returns the current court official address.

#### `get-proposal`
**Parameters**: `proposal-id: uint`
**Returns**: `(response (optional proposal) uint)`
**Description**: Returns all details of a specific proposal.

#### `get-balance`
**Returns**: `(response uint uint)`
**Description**: Returns the current STX balance held by the contract.

#### `get-deposit`
**Parameters**: `depositor: principal`
**Returns**: `(response uint uint)`
**Description**: Returns the total amount deposited by a specific principal.

#### `get-proposal-nonce`
**Returns**: `(response uint uint)`
**Description**: Returns the next proposal ID to be created.

#### `is-proposal-approved`
**Parameters**: `proposal-id: uint`
**Returns**: `(response bool uint)`
**Description**: Returns true if both trustee and court have approved the proposal.

## Deployment Guide

### Local Development (Clarinet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .BankruptcyTrustee ...)
```

### Testnet Deployment

1. Configure your Clarinet.toml for testnet deployment

2. Deploy using Clarinet:
```bash
clarinet deployments apply --testnet
```

3. Set trustee and court addresses immediately after deployment

### Mainnet Deployment

1. Thoroughly test on testnet first

2. Audit the contract code

3. Configure mainnet deployment in Clarinet.toml

4. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

5. Immediately set trustee and court addresses

6. Verify contract on Stacks explorer

## Security Notes

### Security Features

- **Multi-signature Protection**: Requires dual authorization for all disbursements
- **Time-based Expiry**: Prevents execution of stale proposals
- **Balance Verification**: Prevents overdraft attempts
- **Non-reentrant Design**: Safe against reentrancy attacks
- **Immutable Execution**: Executed proposals cannot be executed again

### Best Practices

1. **Set Trustees Immediately**: After deployment, immediately set trustee and court addresses
2. **Secure Key Management**: Trustee and court should use hardware wallets or secure key management
3. **Verify Proposals Carefully**: Always verify recipient address and amount before approval
4. **Monitor Expiry Times**: Track proposal expiry to avoid time-sensitive delays
5. **Emergency Use Only**: Use emergency-withdraw only in critical situations
6. **Regular Audits**: Periodically review all proposals and contract balance
7. **Test Thoroughly**: Always test on testnet before mainnet deployment

### Known Limitations

- **No Proposal Cancellation**: Once created, proposals cannot be cancelled, only allowed to expire
- **Fixed Approval Process**: Always requires both trustee and court approval
- **Owner Privileges**: Contract owner retains emergency withdrawal capability
- **No Partial Execution**: Proposals must be executed in full or not at all

## Testing

The project uses Vitest and Clarinet SDK for testing:

```bash
# Run all tests
npm test

# Run tests with coverage and cost analysis
npm run test:report

# Watch mode for continuous testing
npm run test:watch
```

## Project Structure

```
BankruptcyTrustee/
├── README.md
└── BankruptcyTrustee_contract/
    ├── contracts/
    │   └── BankruptcyTrustee.clar
    ├── tests/
    ├── package.json
    ├── tsconfig.json
    └── .vscode/
```

## License

ISC

## Contributing

Contributions are welcome. Please ensure all tests pass and follow Clarity best practices.

## Support

For issues, questions, or contributions, please open an issue in the repository.

## Changelog

### Version 1.0.0
- Initial release
- Multi-signature approval system
- Proposal-based disbursement
- Time-locked proposals
- Deposit tracking
- Emergency withdrawal function
