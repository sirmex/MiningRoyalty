# MiningRoyalty

A secure multi-signature wallet smart contract for managing mining royalty payments on the Stacks blockchain. This contract enforces a 2-of-2 approval mechanism requiring both landowner and mining company authorization before any funds can be withdrawn.

## Overview

MiningRoyalty provides a trustless escrow solution for mining operations where royalty payments need to be managed collaboratively between landowners and mining companies. The contract ensures that neither party can unilaterally access funds, promoting transparency and mutual accountability in mining royalty distributions.

## Features

- **Multi-Signature Security**: Requires approval from both the landowner and mining company before executing any withdrawal
- **Transparent Withdrawal Process**: All withdrawal requests are tracked on-chain with unique identifiers
- **Flexible Deposits**: Any party can deposit STX tokens into the royalty wallet once initialized
- **Immutable Party Assignment**: Landowner and mining company principals are set during initialization and cannot be changed
- **Withdrawal Tracking**: Each withdrawal request maintains its approval status and execution state
- **Balance Verification**: Automatic checks ensure sufficient funds exist before executing withdrawals
- **Read-Only Queries**: Multiple view functions for checking contract state, balances, and withdrawal status

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Consensus Mechanism**: 2-of-2 Multi-Signature
- **Token Standard**: STX (native Stacks token)

## Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment and interaction

## Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd MiningRoyalty
```

2. Navigate to the contract directory:
```bash
cd MiningRoyalty_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the contract compiles:
```bash
clarinet check
```

## Project Structure

```
MiningRoyalty/
├── MiningRoyalty_contract/
│   ├── contracts/
│   │   └── MiningRoyalty.clar       # Main contract file
│   ├── settings/
│   │   ├── Devnet.toml              # Development network settings
│   │   ├── Testnet.toml             # Testnet configuration
│   │   └── Mainnet.toml             # Mainnet configuration
│   ├── Clarinet.toml                # Project configuration
│   └── package.json                 # Node.js dependencies
└── README.md                        # This file
```

## Usage Examples

### Initializing the Contract

The contract owner must initialize the contract with the landowner and mining company principals:

```clarity
(contract-call? .MiningRoyalty initialize
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; landowner
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG  ;; mining company
)
```

### Depositing Funds

Anyone can deposit STX into the contract after initialization:

```clarity
(contract-call? .MiningRoyalty deposit u1000000)  ;; Deposit 1 STX (1,000,000 micro-STX)
```

### Creating a Withdrawal Request

Either the landowner or mining company can create a withdrawal request:

```clarity
(contract-call? .MiningRoyalty create-withdrawal
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; recipient
    u500000                                      ;; amount (0.5 STX)
)
;; Returns: (ok u0)  ;; withdrawal-id
```

### Approving a Withdrawal

Both parties must approve the withdrawal:

```clarity
;; Landowner approves
(contract-call? .MiningRoyalty approve-withdrawal u0)

;; Mining company approves
(contract-call? .MiningRoyalty approve-withdrawal u0)
```

### Executing a Withdrawal

Once both parties have approved, anyone can execute the withdrawal:

```clarity
(contract-call? .MiningRoyalty execute-withdrawal u0)
```

### Querying Contract State

```clarity
;; Check contract balance
(contract-call? .MiningRoyalty get-balance)

;; Get withdrawal request details
(contract-call? .MiningRoyalty get-withdrawal-request u0)

;; Check if withdrawal is fully approved
(contract-call? .MiningRoyalty is-withdrawal-approved u0)

;; Get current withdrawal nonce
(contract-call? .MiningRoyalty get-withdrawal-nonce)

;; Get landowner address
(contract-call? .MiningRoyalty get-landowner)

;; Get mining company address
(contract-call? .MiningRoyalty get-mining-company)
```

## Contract Functions Documentation

### Public Functions

#### `initialize`
Initializes the contract with landowner and mining company principals.
- **Parameters**:
  - `landowner-principal` (principal): The landowner's address
  - `company-principal` (principal): The mining company's address
- **Authorization**: Contract owner only
- **Returns**: `(ok true)` on success
- **Errors**:
  - `err-owner-only (u100)`: Caller is not the contract owner
  - `err-already-initialized (u106)`: Contract already initialized
  - `err-invalid-parties (u108)`: Landowner and company cannot be the same

#### `deposit`
Deposits STX tokens into the royalty wallet.
- **Parameters**:
  - `amount` (uint): Amount in micro-STX to deposit
- **Authorization**: Any user (after initialization)
- **Returns**: `(ok true)` on success
- **Errors**:
  - `err-not-initialized (u107)`: Contract not initialized
  - `err-invalid-amount (u104)`: Amount must be greater than 0

#### `create-withdrawal`
Creates a new withdrawal request.
- **Parameters**:
  - `recipient` (principal): Address to receive the funds
  - `amount` (uint): Amount in micro-STX to withdraw
- **Authorization**: Landowner or mining company only
- **Returns**: `(ok withdrawal-id)` - The ID of the created withdrawal request
- **Errors**:
  - `err-not-initialized (u107)`: Contract not initialized
  - `err-invalid-amount (u104)`: Amount must be greater than 0
  - `err-not-authorized (u101)`: Caller is not landowner or company
- **Note**: The creator automatically approves the withdrawal

#### `approve-withdrawal`
Approves a pending withdrawal request.
- **Parameters**:
  - `withdrawal-id` (uint): The ID of the withdrawal to approve
- **Authorization**: Landowner or mining company only
- **Returns**: `(ok true)` on success
- **Errors**:
  - `err-not-initialized (u107)`: Contract not initialized
  - `err-withdrawal-not-found (u109)`: Invalid withdrawal ID
  - `err-already-executed (u110)`: Withdrawal already executed
  - `err-already-approved (u102)`: Party already approved this withdrawal
  - `err-not-authorized (u101)`: Caller is not landowner or company

#### `execute-withdrawal`
Executes a fully approved withdrawal request.
- **Parameters**:
  - `withdrawal-id` (uint): The ID of the withdrawal to execute
- **Authorization**: Any user (once fully approved)
- **Returns**: `(ok true)` on success
- **Errors**:
  - `err-not-initialized (u107)`: Contract not initialized
  - `err-withdrawal-not-found (u109)`: Invalid withdrawal ID
  - `err-already-executed (u110)`: Withdrawal already executed
  - `err-not-approved (u103)`: Missing required approvals
  - `err-insufficient-balance (u105)`: Contract has insufficient funds

### Read-Only Functions

#### `get-balance`
Returns the current STX balance of the contract.
- **Returns**: `(ok uint)` - Balance in micro-STX

#### `get-landowner`
Returns the landowner's principal.
- **Returns**: `(ok (optional principal))`

#### `get-mining-company`
Returns the mining company's principal.
- **Returns**: `(ok (optional principal))`

#### `get-initialized`
Returns whether the contract has been initialized.
- **Returns**: `(ok bool)`

#### `get-withdrawal-request`
Returns the details of a withdrawal request.
- **Parameters**:
  - `withdrawal-id` (uint): The withdrawal ID to query
- **Returns**: `(ok (optional {...}))` - Withdrawal details or none

#### `get-withdrawal-nonce`
Returns the current withdrawal nonce (total number of withdrawal requests created).
- **Returns**: `(ok uint)`

#### `is-withdrawal-approved`
Checks if a withdrawal request is fully approved and ready for execution.
- **Parameters**:
  - `withdrawal-id` (uint): The withdrawal ID to check
- **Returns**: `(ok bool)` - True if both parties approved and not yet executed

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `MiningRoyalty_contract/settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet integrate
```

3. Or deploy manually using the Stacks CLI:
```bash
stx deploy_contract MiningRoyalty contracts/MiningRoyalty.clar --testnet
```

### Mainnet Deployment

1. Review and update `MiningRoyalty_contract/settings/Mainnet.toml`

2. Ensure thorough testing on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
stx deploy_contract MiningRoyalty contracts/MiningRoyalty.clar --mainnet
```

4. Initialize the contract immediately after deployment:
```bash
stx call_contract_func <contract-address> MiningRoyalty initialize \
    <landowner-principal> <company-principal> --mainnet
```

## Testing

Run the Clarinet test suite:

```bash
clarinet test
```

For interactive testing in the Clarinet console:

```bash
clarinet console
```

## Security Considerations

### Key Security Features

1. **Immutable Parties**: Once initialized, the landowner and mining company addresses cannot be changed, preventing unauthorized party substitution.

2. **Dual Authorization**: All withdrawals require explicit approval from both parties, eliminating single-point-of-failure risks.

3. **Balance Verification**: The contract verifies sufficient balance exists before executing withdrawals, preventing overdraft attempts.

4. **Execution Protection**: Withdrawals can only be executed once, and re-execution attempts are blocked.

5. **Authorization Checks**: Each function validates the caller's authorization before performing state changes.

### Best Practices

- **Initialize Immediately**: Initialize the contract immediately after deployment to prevent unauthorized initialization.
- **Verify Addresses**: Double-check landowner and mining company addresses during initialization as they cannot be changed.
- **Monitor Withdrawals**: Both parties should monitor all withdrawal requests and only approve legitimate ones.
- **Regular Audits**: Periodically review the contract balance and withdrawal history.
- **Test Thoroughly**: Test all workflows on testnet with real-world scenarios before mainnet deployment.

### Known Limitations

- **No Party Replacement**: If a party loses access to their private key, funds cannot be withdrawn (consider implementing a time-locked recovery mechanism for production use).
- **No Withdrawal Cancellation**: Once created, withdrawal requests cannot be deleted or cancelled, only denied execution by withholding approval.
- **No Spending Limits**: The contract does not enforce maximum withdrawal amounts (consider adding spending limits for production use).

## Error Codes Reference

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Only contract owner can call this function |
| u101 | err-not-authorized | Caller is not authorized (not landowner or company) |
| u102 | err-already-approved | Party has already approved this withdrawal |
| u103 | err-not-approved | Withdrawal lacks required approvals |
| u104 | err-invalid-amount | Amount must be greater than zero |
| u105 | err-insufficient-balance | Contract has insufficient STX balance |
| u106 | err-already-initialized | Contract already initialized |
| u107 | err-not-initialized | Contract must be initialized first |
| u108 | err-invalid-parties | Landowner and company must be different |
| u109 | err-withdrawal-not-found | Withdrawal ID does not exist |
| u110 | err-already-executed | Withdrawal already executed |

## Workflow Diagram

```
1. Contract Deployment
         |
2. Initialize (set landowner & company)
         |
3. Deposit Funds
         |
4. Create Withdrawal Request (by either party)
         |
5. First Approval (creator auto-approves)
         |
6. Second Approval (other party approves)
         |
7. Execute Withdrawal (anyone can execute)
         |
8. Funds Transferred to Recipient
```

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with a clear description

## License

This project is provided as-is for educational and commercial use. Please review and audit the code thoroughly before deploying to mainnet with real funds.

## Support

For questions, issues, or feature requests, please open an issue in the repository.

## Changelog

### Version 1.0.0
- Initial release
- Multi-signature wallet implementation
- 2-of-2 approval mechanism
- STX deposit and withdrawal functionality
- Comprehensive read-only query functions
