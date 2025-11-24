# BridgeDAO

A decentralized governance system for managing cross-chain liquidity bridge parameters on the Stacks blockchain. Token holders collectively govern bridge configuration through weighted voting based on tokenized governance assets.

## Overview

BridgeDAO enables decentralized governance of a cross-chain liquidity bridge by allowing governance token holders to propose and vote on parameter changes. The system implements a transparent, on-chain voting mechanism where voting power is proportional to token holdings, ensuring fair representation across all stakeholders.

## Features

- **Governance Token System**: SIP-010 compliant fungible token for voting rights
- **Proposal Creation**: Token holders can create proposals to modify bridge parameters
- **Weighted Voting**: Voting power proportional to governance token holdings
- **Quorum and Approval Thresholds**: Ensures sufficient participation and consensus
- **Automated Execution**: Approved proposals are executed on-chain
- **Emergency Controls**: Owner-controlled pause mechanism for security events
- **Transparent Tracking**: All votes and proposals stored on-chain
- **Parameter Management**: Governs min/max bridge amounts, fees, and emergency status

## Technical Specifications

### Blockchain Platform
- **Blockchain**: Stacks
- **Language**: Clarity
- **Token Standard**: SIP-010 Fungible Token

### Governance Parameters

| Parameter | Value | Description |
|-----------|-------|-------------|
| Voting Period | 1,440 blocks | Approximately 10 days (assuming 10-minute blocks) |
| Quorum Threshold | 1,000 basis points (10%) | Minimum participation required for valid proposal |
| Approval Threshold | 5,000 basis points (50%) | Minimum approval percentage for proposal to pass |

### Bridge Parameters (Governable)

| Parameter | Default Value | Description |
|-----------|---------------|-------------|
| Min Bridge Amount | 1,000,000 microSTX | Minimum amount per bridge transaction (1 STX) |
| Max Bridge Amount | 1,000,000,000,000 microSTX | Maximum amount per bridge transaction (1M STX) |
| Bridge Fee | 30 basis points | Transaction fee percentage (0.3%) |
| Emergency Pause | false | Bridge operational status |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- Node.js v16 or higher
- npm or yarn package manager

### Setup

1. Clone the repository:
```bash
git clone https://github.com/yourusername/BridgeDAO.git
cd BridgeDAO
```

2. Install dependencies:
```bash
cd BridgeDAO_contract
npm install
```

3. Verify installation:
```bash
clarinet --version
```

## Usage Examples

### 1. Minting Governance Tokens

Only the contract owner can mint initial governance tokens:

```clarity
(contract-call? .BridgeDAO mint-governance-tokens 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 u1000000)
```

### 2. Transferring Governance Tokens

Token holders can transfer their governance tokens:

```clarity
(contract-call? .BridgeDAO transfer-tokens u100000 tx-sender 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### 3. Creating a Proposal

Any token holder can create a proposal to change bridge parameters:

```clarity
(contract-call? .BridgeDAO create-proposal
    "Reduce min bridge amount"
    "Lower minimum bridge amount to 0.5 STX to improve accessibility"
    "min-bridge-amount"
    u500000)
```

Valid parameter types:
- `min-bridge-amount`: Minimum bridge transaction amount
- `max-bridge-amount`: Maximum bridge transaction amount
- `bridge-fee-bps`: Bridge fee in basis points
- `emergency-pause`: Emergency pause status (u1 for true, u0 for false)

### 4. Voting on a Proposal

Token holders vote with their full balance at time of voting:

```clarity
;; Vote in favor (true) or against (false)
(contract-call? .BridgeDAO vote u1 true)
```

### 5. Executing a Proposal

After the voting period ends, anyone can execute a passed proposal:

```clarity
(contract-call? .BridgeDAO execute-proposal u1)
```

### 6. Querying Proposal Status

Check if a proposal has passed and its execution status:

```clarity
(contract-call? .BridgeDAO check-proposal-status u1)
```

### 7. Viewing Bridge Parameters

Retrieve current bridge configuration:

```clarity
(contract-call? .BridgeDAO get-bridge-parameters)
```

## Contract Functions Documentation

### Public Functions

#### mint-governance-tokens
```clarity
(mint-governance-tokens (recipient principal) (amount uint))
```
Mints new governance tokens to a recipient. Only callable by contract owner.

**Parameters:**
- `recipient`: Principal address to receive tokens
- `amount`: Number of tokens to mint

**Returns:** `(ok true)` on success

**Errors:**
- `ERR-OWNER-ONLY (u100)`: Caller is not the contract owner

#### transfer-tokens
```clarity
(transfer-tokens (amount uint) (sender principal) (recipient principal))
```
Transfers governance tokens between accounts.

**Parameters:**
- `amount`: Number of tokens to transfer
- `sender`: Principal sending tokens (must be tx-sender)
- `recipient`: Principal receiving tokens

**Returns:** `(ok true)` on success

**Errors:**
- `ERR-NOT-AUTHORIZED (u101)`: Sender is not tx-sender
- `ERR-INSUFFICIENT-BALANCE (u106)`: Insufficient token balance

#### create-proposal
```clarity
(create-proposal (title (string-ascii 50)) (description (string-ascii 255)) (parameter-type (string-ascii 30)) (new-value uint))
```
Creates a new governance proposal.

**Parameters:**
- `title`: Proposal title (max 50 characters)
- `description`: Proposal description (max 255 characters)
- `parameter-type`: Parameter to modify (see valid types above)
- `new-value`: New value for the parameter

**Returns:** `(ok proposal-id)` with the new proposal ID

**Errors:**
- `ERR-INSUFFICIENT-BALANCE (u106)`: Proposer has no governance tokens
- `ERR-INVALID-PARAMETER (u107)`: Invalid parameter type

#### vote
```clarity
(vote (proposal-id uint) (support bool))
```
Casts a vote on an active proposal.

**Parameters:**
- `proposal-id`: ID of the proposal to vote on
- `support`: true for yes, false for no

**Returns:** `(ok true)` on success

**Errors:**
- `ERR-PROPOSAL-NOT-FOUND (u102)`: Proposal does not exist
- `ERR-PROPOSAL-EXPIRED (u103)`: Voting period has ended
- `ERR-ALREADY-VOTED (u105)`: Voter has already voted on this proposal
- `ERR-INSUFFICIENT-BALANCE (u106)`: Voter has no governance tokens

#### execute-proposal
```clarity
(execute-proposal (proposal-id uint))
```
Executes a passed proposal after voting period ends.

**Parameters:**
- `proposal-id`: ID of the proposal to execute

**Returns:** `(ok true)` on success

**Errors:**
- `ERR-PROPOSAL-NOT-FOUND (u102)`: Proposal does not exist
- `ERR-PROPOSAL-STILL-ACTIVE (u104)`: Voting period not yet ended
- `ERR-PROPOSAL-NOT-PASSED (u108)`: Proposal did not meet quorum or approval threshold
- `ERR-ALREADY-EXECUTED (u109)`: Proposal already executed

#### emergency-pause-bridge
```clarity
(emergency-pause-bridge)
```
Immediately pauses the bridge. Only callable by contract owner.

**Returns:** `(ok true)` on success

**Errors:**
- `ERR-OWNER-ONLY (u100)`: Caller is not the contract owner

#### emergency-unpause-bridge
```clarity
(emergency-unpause-bridge)
```
Unpauses the bridge. Only callable by contract owner.

**Returns:** `(ok true)` on success

**Errors:**
- `ERR-OWNER-ONLY (u100)`: Caller is not the contract owner

### Read-Only Functions

#### get-token-balance
```clarity
(get-token-balance (account principal))
```
Returns the governance token balance for an account.

#### get-total-supply
```clarity
(get-total-supply)
```
Returns the total supply of governance tokens.

#### get-proposal
```clarity
(get-proposal (proposal-id uint))
```
Returns complete details of a specific proposal.

#### get-vote
```clarity
(get-vote (proposal-id uint) (voter principal))
```
Returns voting details for a specific voter on a proposal.

#### get-proposal-count
```clarity
(get-proposal-count)
```
Returns the total number of proposals created.

#### get-bridge-parameters
```clarity
(get-bridge-parameters)
```
Returns current bridge parameter values.

#### check-proposal-status
```clarity
(check-proposal-status (proposal-id uint))
```
Returns detailed status including whether proposal is active, quorum met, approved, and executed.

## Deployment Guide

### Local Development Deployment

1. Start a local Clarinet console:
```bash
cd BridgeDAO_contract
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .BridgeDAO mint-governance-tokens tx-sender u10000000)
```

### Testnet Deployment

1. Configure your testnet account in `Clarinet.toml`

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

3. Verify deployment:
```bash
clarinet contract check BridgeDAO
```

### Mainnet Deployment

1. Ensure thorough testing on testnet

2. Configure mainnet settings in `Clarinet.toml`

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Initialize governance tokens:
```bash
# Use Stacks CLI or web interface to call mint-governance-tokens
```

## Testing

Run the test suite:

```bash
cd BridgeDAO_contract
npm test
```

Run tests with coverage:

```bash
npm run test:report
```

Watch mode for development:

```bash
npm run test:watch
```

## Security Notes

### Governance Considerations

1. **Initial Token Distribution**: The contract owner has exclusive minting rights. Ensure fair and transparent initial distribution to prevent centralization.

2. **Voting Power Snapshot**: Votes are weighted by token balance at the time of voting, not at proposal creation. Users can acquire tokens after a proposal is created to influence the vote.

3. **Quorum Requirements**: The 10% quorum threshold ensures proposals have meaningful participation but may need adjustment based on token distribution.

4. **Single Vote Per Address**: Each address can only vote once per proposal. Users cannot change their vote after casting it.

### Parameter Change Risks

1. **Min/Max Bridge Amounts**: Extreme values could render the bridge unusable or expose it to economic attacks.

2. **Fee Changes**: Setting fees too high may discourage usage; too low may not cover operational costs.

3. **Emergency Pause**: While the owner can pause the bridge, only governance can unpause it through proposals (unless owner uses emergency-unpause-bridge).

### Best Practices

1. **Token Custody**: Governance token holders should use secure wallet solutions and consider multi-signature setups for large holdings.

2. **Proposal Review**: Allow sufficient time for community review before voting on proposals. The 10-day voting period provides this window.

3. **Execution Timing**: Proposals can be executed immediately after passing. Consider the impact of parameter changes on in-flight transactions.

4. **Owner Key Management**: The contract owner key has significant privileges (minting, emergency controls). Use hardware wallets and consider transferring ownership to a multi-sig or DAO structure.

5. **Monitoring**: Implement off-chain monitoring for proposal creation, voting activity, and parameter changes.

### Known Limitations

1. **No Vote Delegation**: Token holders must vote directly; there is no delegation mechanism.

2. **No Proposal Cancellation**: Proposals cannot be cancelled once created.

3. **Fixed Voting Period**: The voting period is hardcoded to 1,440 blocks and cannot be changed per proposal.

4. **No Token Lock**: Tokens used for voting are not locked and can be transferred during the voting period.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-OWNER-ONLY | Action restricted to contract owner |
| u101 | ERR-NOT-AUTHORIZED | Sender not authorized for this action |
| u102 | ERR-PROPOSAL-NOT-FOUND | Proposal ID does not exist |
| u103 | ERR-PROPOSAL-EXPIRED | Voting period has ended |
| u104 | ERR-PROPOSAL-STILL-ACTIVE | Voting period still in progress |
| u105 | ERR-ALREADY-VOTED | Voter has already cast vote |
| u106 | ERR-INSUFFICIENT-BALANCE | Insufficient token balance |
| u107 | ERR-INVALID-PARAMETER | Invalid parameter type specified |
| u108 | ERR-PROPOSAL-NOT-PASSED | Proposal failed quorum or approval threshold |
| u109 | ERR-ALREADY-EXECUTED | Proposal already executed |

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with a clear description

## License

This project is licensed under the ISC License.

## Support

For questions, issues, or discussions:
- Open an issue on GitHub
- Join the community discussion forum
- Review the Clarity documentation at https://docs.stacks.co/clarity

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contract language. Special thanks to the Stacks community and Hiro Systems for development tools and infrastructure.
