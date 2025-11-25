# CarbonBridge

A decentralized smart contract system for cross-chain carbon credit transfers built on the Stacks blockchain using Clarity.

## Overview

CarbonBridge enables secure and transparent bridging of carbon credits between different blockchain networks. The contract implements a validator-based consensus mechanism to ensure the integrity of cross-chain transfers, allowing users to lock carbon credits on Stacks and mint them on other chains, or receive credits from other chains onto Stacks.

## Features

- **Cross-Chain Carbon Credit Transfers**: Lock carbon credits on Stacks and bridge them to supported blockchain networks
- **Fungible Token Implementation**: Built-in carbon credit token following the SIP-010 fungible token standard
- **Validator Consensus System**: Multi-signature validation mechanism requiring minimum validator confirmations
- **Bidirectional Bridging**: Support for both outgoing (lock) and incoming (unlock/mint) transfers
- **Chain Management**: Dynamic addition and removal of supported destination chains
- **Transfer Tracking**: Comprehensive tracking of all bridge transfers with unique identifiers
- **Security Controls**: Owner-only administrative functions and validator-gated operations
- **Balance Verification**: Real-time tracking of locked and bridged token amounts

## Technical Specifications

### Contract Details

- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Token Standard**: SIP-010 Fungible Token

### Key Components

- **Fungible Token**: `carbon-credit` - Native token for representing carbon credits
- **Validators**: Authorized principals who can confirm cross-chain transfers
- **Supported Chains**: Configurable list of destination blockchains
- **Transfer Records**: Persistent storage of all bridge transactions
- **Consensus Mechanism**: Configurable minimum validator requirements (default: 2)

### Data Structures

#### Bridge Transfers
```clarity
{
  sender: principal,
  amount: uint,
  destination-chain: (string-ascii 32),
  destination-address: (string-ascii 128),
  status: (string-ascii 16),
  timestamp: uint
}
```

#### Incoming Transfers
```clarity
{
  recipient: principal,
  amount: uint,
  source-chain: (string-ascii 32),
  completed: bool,
  timestamp: uint
}
```

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment and interaction

### Setup

1. Clone the repository:
```bash
git clone https://github.com/yourusername/CarbonBridge.git
cd CarbonBridge
```

2. Install dependencies:
```bash
cd CarbonBridge_contract
npm install
```

3. Verify the contract:
```bash
clarinet check
```

4. Run tests:
```bash
npm test
```

## Usage Examples

### Initialize the Contract

```clarity
;; Initialize with 1,000,000 carbon credits
(contract-call? .CarbonBridge initialize u1000000)
```

### Add Validators

```clarity
;; Add a validator principal
(contract-call? .CarbonBridge add-validator 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
(contract-call? .CarbonBridge add-validator 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

### Add Supported Chains

```clarity
;; Add Ethereum as a supported destination chain
(contract-call? .CarbonBridge add-supported-chain "ethereum")

;; Add Polygon as a supported destination chain
(contract-call? .CarbonBridge add-supported-chain "polygon")
```

### Bridge Carbon Credits to Another Chain

```clarity
;; Lock 100 carbon credits and bridge to Ethereum
(contract-call? .CarbonBridge lock-and-bridge
  u100
  "ethereum"
  "0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb")
```

### Validator Confirms Outgoing Transfer

```clarity
;; Validator confirms transfer with ID 0
(contract-call? .CarbonBridge confirm-outgoing-transfer u0)
```

### Process Incoming Transfer from Another Chain

```clarity
;; Process incoming transfer from Ethereum
(contract-call? .CarbonBridge process-incoming-transfer
  "0xabc123def456..." ;; External transaction hash
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM ;; Recipient
  u100 ;; Amount
  "ethereum") ;; Source chain
```

### Transfer Carbon Credits

```clarity
;; Transfer 50 credits to another user
(contract-call? .CarbonBridge transfer
  u50
  tx-sender
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

### Query Functions

```clarity
;; Check balance
(contract-call? .CarbonBridge get-balance 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get transfer details
(contract-call? .CarbonBridge get-transfer u0)

;; Check total locked amount
(contract-call? .CarbonBridge get-total-locked)

;; Check if address is validator
(contract-call? .CarbonBridge is-validator 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Check confirmation count
(contract-call? .CarbonBridge get-confirmation-count u0)
```

## Contract Functions Documentation

### Administrative Functions

#### `initialize`
```clarity
(define-public (initialize (initial-supply uint)))
```
Initializes the contract with an initial supply of carbon credits. Can only be called by the contract owner.

**Parameters:**
- `initial-supply`: Amount of carbon credits to mint initially

**Returns:** `(response bool uint)`

#### `add-validator`
```clarity
(define-public (add-validator (validator principal)))
```
Adds a new validator who can confirm cross-chain transfers.

**Parameters:**
- `validator`: Principal address of the validator

**Returns:** `(response bool uint)`

**Errors:**
- `err-owner-only` (u100): Caller is not the contract owner
- `err-validator-exists` (u108): Validator already exists

#### `remove-validator`
```clarity
(define-public (remove-validator (validator principal)))
```
Removes an existing validator from the system.

**Parameters:**
- `validator`: Principal address of the validator to remove

**Returns:** `(response bool uint)`

#### `add-supported-chain`
```clarity
(define-public (add-supported-chain (chain-name (string-ascii 32))))
```
Adds a blockchain to the list of supported destination chains.

**Parameters:**
- `chain-name`: Name of the blockchain (e.g., "ethereum", "polygon")

**Returns:** `(response bool uint)`

#### `set-min-validators`
```clarity
(define-public (set-min-validators (min-count uint)))
```
Updates the minimum number of validators required to confirm a transfer.

**Parameters:**
- `min-count`: Minimum number of validator confirmations required

**Returns:** `(response bool uint)`

#### `mint`
```clarity
(define-public (mint (amount uint) (recipient principal)))
```
Mints new carbon credits. Only callable by contract owner.

**Parameters:**
- `amount`: Number of credits to mint
- `recipient`: Address to receive the minted credits

**Returns:** `(response bool uint)`

### Bridge Functions

#### `lock-and-bridge`
```clarity
(define-public (lock-and-bridge
  (amount uint)
  (destination-chain (string-ascii 32))
  (destination-address (string-ascii 128))))
```
Locks carbon credits and initiates a bridge transfer to another chain.

**Parameters:**
- `amount`: Number of credits to bridge
- `destination-chain`: Target blockchain name
- `destination-address`: Recipient address on destination chain

**Returns:** `(response uint uint)` - Transfer ID on success

**Errors:**
- `err-invalid-amount` (u103): Amount must be greater than 0
- `err-invalid-chain` (u107): Chain is not supported

#### `confirm-outgoing-transfer`
```clarity
(define-public (confirm-outgoing-transfer (transfer-id uint)))
```
Allows validators to confirm an outgoing bridge transfer. When minimum confirmations are reached, the transfer is marked as completed.

**Parameters:**
- `transfer-id`: Unique identifier of the transfer

**Returns:** `(response {completed: bool, confirmations: uint} uint)`

**Errors:**
- `err-not-validator` (u101): Caller is not an authorized validator
- `err-transfer-not-found` (u105): Transfer ID does not exist
- `err-transfer-already-completed` (u106): Transfer already completed

#### `process-incoming-transfer`
```clarity
(define-public (process-incoming-transfer
  (external-tx-hash (string-ascii 128))
  (recipient principal)
  (amount uint)
  (source-chain (string-ascii 32))))
```
Processes an incoming transfer from another chain. Unlocks/mints credits to the recipient.

**Parameters:**
- `external-tx-hash`: Transaction hash from the source chain
- `recipient`: Stacks address to receive credits
- `amount`: Number of credits to transfer
- `source-chain`: Name of the source blockchain

**Returns:** `(response bool uint)`

**Errors:**
- `err-not-validator` (u101): Caller is not an authorized validator
- `err-invalid-amount` (u103): Amount must be greater than 0
- `err-invalid-chain` (u107): Chain is not supported
- `err-transfer-already-completed` (u106): Transfer already processed

### Token Functions

#### `transfer`
```clarity
(define-public (transfer (amount uint) (sender principal) (recipient principal)))
```
Transfers carbon credits between addresses on Stacks.

**Parameters:**
- `amount`: Number of credits to transfer
- `sender`: Address sending the credits (must be tx-sender)
- `recipient`: Address receiving the credits

**Returns:** `(response bool uint)`

### Read-Only Functions

#### `is-validator`
```clarity
(define-read-only (is-validator (address principal)))
```
Checks if an address is an authorized validator.

#### `is-chain-supported`
```clarity
(define-read-only (is-chain-supported (chain-name (string-ascii 32))))
```
Checks if a blockchain is supported for bridging.

#### `get-transfer`
```clarity
(define-read-only (get-transfer (transfer-id uint)))
```
Retrieves details of a bridge transfer.

#### `get-confirmation-count`
```clarity
(define-read-only (get-confirmation-count (transfer-id uint)))
```
Gets the number of validator confirmations for a transfer.

#### `get-incoming-transfer`
```clarity
(define-read-only (get-incoming-transfer (external-tx-hash (string-ascii 128))))
```
Retrieves details of an incoming transfer from another chain.

#### `get-total-locked`
```clarity
(define-read-only (get-total-locked))
```
Returns the total amount of carbon credits currently locked in the contract.

#### `get-total-bridged`
```clarity
(define-read-only (get-total-bridged))
```
Returns the total amount of carbon credits successfully bridged.

#### `get-transfer-nonce`
```clarity
(define-read-only (get-transfer-nonce))
```
Returns the current transfer nonce (next transfer ID).

#### `get-min-validators-required`
```clarity
(define-read-only (get-min-validators-required))
```
Returns the minimum number of validators required for confirmation.

#### `get-balance`
```clarity
(define-read-only (get-balance (address principal)))
```
Returns the carbon credit balance of an address.

#### `get-total-supply`
```clarity
(define-read-only (get-total-supply))
```
Returns the total supply of carbon credits.

#### `get-contract-owner`
```clarity
(define-read-only (get-contract-owner))
```
Returns the contract owner's principal.

#### `has-validator-confirmed`
```clarity
(define-read-only (has-validator-confirmed (transfer-id uint) (validator principal)))
```
Checks if a specific validator has confirmed a transfer.

## Deployment Guide

### Local Development (Testnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .CarbonBridge initialize u1000000)
```

3. Configure validators and chains as shown in the usage examples.

### Mainnet Deployment

1. Prepare your deployment script with the contract and initialization parameters.

2. Use Clarinet to deploy:
```bash
clarinet deployment generate --mainnet
clarinet deployment apply --mainnet
```

3. Post-deployment setup:
   - Add trusted validators
   - Configure supported chains
   - Set appropriate minimum validator count
   - Verify contract functionality with test transactions

### Recommended Initial Configuration

```clarity
;; Initialize with initial supply
(contract-call? .CarbonBridge initialize u10000000)

;; Add at least 3 validators for security
(contract-call? .CarbonBridge add-validator 'VALIDATOR-ADDRESS-1)
(contract-call? .CarbonBridge add-validator 'VALIDATOR-ADDRESS-2)
(contract-call? .CarbonBridge add-validator 'VALIDATOR-ADDRESS-3)

;; Set minimum validators to 2 (or higher for increased security)
(contract-call? .CarbonBridge set-min-validators u2)

;; Add supported chains
(contract-call? .CarbonBridge add-supported-chain "ethereum")
(contract-call? .CarbonBridge add-supported-chain "polygon")
(contract-call? .CarbonBridge add-supported-chain "binance-smart-chain")
```

## Security Considerations

### Access Control

- **Owner-Only Functions**: `initialize`, `add-validator`, `remove-validator`, `add-supported-chain`, `set-min-validators`, and `mint` can only be called by the contract owner.
- **Validator-Only Functions**: `confirm-outgoing-transfer` and `process-incoming-transfer` require validator authorization.

### Consensus Mechanism

- Outgoing transfers require confirmation from multiple validators before being marked as completed.
- The minimum validator requirement is configurable but defaults to 2.
- Each validator can only confirm a transfer once.

### Best Practices

1. **Validator Selection**: Choose reputable and independent validators to prevent collusion.
2. **Minimum Validators**: Set an appropriate minimum validator count based on your security requirements (recommended: 2-3 for testnet, 3-5 for mainnet).
3. **Chain Verification**: Only add well-established blockchains as supported chains.
4. **Regular Audits**: Monitor validator activity and transfer patterns for anomalies.
5. **Transfer Monitoring**: Track all bridge transfers and validate them against destination chain records.

### Known Limitations

- The contract does not automatically verify transactions on destination chains; this requires off-chain validator infrastructure.
- Once credits are locked, they can only be unlocked through the incoming transfer process.
- The contract owner has significant control; consider implementing a DAO or multi-sig for production use.
- Transfer confirmations are irreversible once the minimum threshold is reached.

### Error Codes

- `u100` - Owner-only function called by non-owner
- `u101` - Operation requires validator privileges
- `u102` - Insufficient token balance
- `u103` - Invalid amount (must be > 0)
- `u104` - Transfer already exists
- `u105` - Transfer not found
- `u106` - Transfer already completed
- `u107` - Chain not supported
- `u108` - Validator already exists
- `u109` - Validator not found

## Testing

Run the test suite:

```bash
npm test
```

Run tests with coverage report:

```bash
npm run test:report
```

Watch mode for continuous testing:

```bash
npm run test:watch
```

## Project Structure

```
CarbonBridge/
├── CarbonBridge_contract/
│   ├── contracts/
│   │   └── CarbonBridge.clar       # Main smart contract
│   ├── tests/                       # Test files
│   ├── package.json                 # Node.js dependencies
│   └── tsconfig.json               # TypeScript configuration
└── README.md                        # This file
```

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/your-feature`)
3. Write tests for your changes
4. Ensure all tests pass (`npm test`)
5. Commit your changes (`git commit -am 'Add new feature'`)
6. Push to the branch (`git push origin feature/your-feature`)
7. Create a Pull Request

## License

ISC

## Support

For questions, issues, or feature requests, please open an issue on the GitHub repository.

## Acknowledgments

Built with:
- [Stacks Blockchain](https://www.stacks.co/)
- [Clarity Language](https://clarity-lang.org/)
- [Clarinet](https://github.com/hirosystems/clarinet)

---

**Note**: This is a smart contract for managing carbon credit transfers. Always conduct thorough security audits before deploying to mainnet with real assets.
