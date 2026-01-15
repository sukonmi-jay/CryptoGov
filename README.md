# CryptoGov

Token-weighted governance protocol for DeFi and blockchain networks enabling community-driven parameter decisions and protocol evolution voting.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage Examples](#usage-examples)
- [Contract Functions](#contract-functions)
- [Deployment Guide](#deployment-guide)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

CryptoGov is a Clarity smart contract deployed on the Stacks blockchain that implements a comprehensive governance system for decentralized protocols. The contract enables token holders to participate in protocol governance through a weighted voting mechanism where voting power is proportional to token holdings.

The protocol supports the complete governance lifecycle: token distribution, proposal creation, voting, vote delegation, proposal finalization, and execution of passed proposals to update protocol parameters.

## Features

### Token-Weighted Voting
- Voting power directly proportional to governance token holdings
- Built-in fungible token (`governance-token`) for governance participation
- Automatic voting power tracking and updates on token transfers

### Vote Delegation
- Token holders can delegate their voting power to trusted representatives
- Delegated power automatically transfers to the delegate's voting weight
- Delegation can be changed at any time

### Proposal Lifecycle Management
- Create proposals with titles, descriptions, and parameter change specifications
- Time-bounded voting periods (default: ~24 hours / 144 blocks)
- Minimum token threshold required to create proposals (default: 100 tokens)
- Automatic status tracking: Active, Passed, Rejected, Executed

### Quorum-Based Decision Making
- Configurable quorum threshold for proposal validity (default: 1000 tokens)
- Proposals must meet quorum and have majority support to pass
- Protection against low-participation governance attacks

### Protocol Parameter Management
- On-chain storage of protocol parameters
- Automated execution of passed proposals
- Transparent parameter change history

### Administrative Controls
- Owner-configurable governance parameters
- Adjustable quorum threshold, voting period, and minimum proposal tokens

## Technical Specifications

| Specification | Value |
|--------------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Version | 1.0.0 |
| Token Standard | SIP-010 Compatible (Fungible Token) |
| Default Voting Period | 144 blocks (~24 hours) |
| Default Quorum | 1000 tokens |
| Default Min Proposal Tokens | 100 tokens |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller is not authorized for this action |
| u101 | ERR-PROPOSAL-NOT-FOUND | Specified proposal does not exist |
| u102 | ERR-PROPOSAL-EXPIRED | Voting period has ended |
| u103 | ERR-PROPOSAL-NOT-ACTIVE | Proposal is not in active status |
| u104 | ERR-ALREADY-VOTED | Caller has already voted on this proposal |
| u105 | ERR-INSUFFICIENT-TOKENS | Insufficient token balance for action |
| u106 | ERR-PROPOSAL-STILL-ACTIVE | Cannot finalize while voting is ongoing |
| u107 | ERR-ALREADY-EXECUTED | Proposal has already been executed |
| u108 | ERR-QUORUM-NOT-MET | Proposal did not meet quorum threshold |
| u109 | ERR-INVALID-PARAMETER | Invalid parameter value provided |
| u110 | ERR-PROPOSAL-NOT-PASSED | Proposal did not pass voting |
| u111 | ERR-ZERO-AMOUNT | Amount must be greater than zero |

### Proposal Statuses

| Status | Value | Description |
|--------|-------|-------------|
| Active | u1 | Proposal is open for voting |
| Passed | u2 | Proposal passed but not yet executed |
| Rejected | u3 | Proposal failed to pass |
| Executed | u4 | Proposal passed and changes applied |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:

```bash
git clone https://github.com/your-org/CryptoGov.git
cd CryptoGov
```

2. Install dependencies:

```bash
cd CryptoGov_contract
npm install
```

3. Verify the installation:

```bash
clarinet check
```

### Running Tests

Execute the test suite using Vitest:

```bash
npm test
```

Or run tests with Clarinet directly:

```bash
clarinet test
```

## Usage Examples

### Minting Governance Tokens

Only the contract owner can mint tokens. This is typically done during initial distribution:

```clarity
;; Mint 1000 tokens to a recipient
(contract-call? .CryptoGov mint u1000 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Transferring Tokens

Token holders can transfer tokens to other addresses:

```clarity
;; Transfer 100 tokens to another address
(contract-call? .CryptoGov transfer u100 tx-sender 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

### Delegating Votes

Delegate your voting power to a trusted representative:

```clarity
;; Delegate voting power to another address
(contract-call? .CryptoGov delegate-votes 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

### Creating a Proposal

Token holders with sufficient balance can create proposals:

```clarity
;; Create a proposal to change a protocol parameter
(contract-call? .CryptoGov create-proposal
    "Increase Reward Rate"
    "This proposal increases the staking reward rate from 5% to 7% to incentivize long-term holders."
    "reward-rate"
    u700)
```

### Voting on a Proposal

Cast your vote on an active proposal:

```clarity
;; Vote in favor of proposal #1
(contract-call? .CryptoGov vote u1 true)

;; Vote against proposal #1
(contract-call? .CryptoGov vote u1 false)
```

### Finalizing a Proposal

After the voting period ends, anyone can finalize the proposal:

```clarity
;; Finalize proposal #1
(contract-call? .CryptoGov finalize-proposal u1)
```

### Executing a Passed Proposal

Execute a proposal that has passed to apply the parameter change:

```clarity
;; Execute proposal #1
(contract-call? .CryptoGov execute-proposal u1)
```

### Querying Governance State

```clarity
;; Get proposal details
(contract-call? .CryptoGov get-proposal u1)

;; Get your token balance
(contract-call? .CryptoGov get-balance tx-sender)

;; Get your voting power (includes delegated power)
(contract-call? .CryptoGov get-voting-power tx-sender)

;; Get current governance settings
(contract-call? .CryptoGov get-governance-settings)

;; Check if a proposal is still active
(contract-call? .CryptoGov is-proposal-active u1)
```

## Contract Functions

### Public Functions

#### Token Management

| Function | Parameters | Description |
|----------|------------|-------------|
| `mint` | `amount: uint`, `recipient: principal` | Mint new governance tokens (owner only) |
| `transfer` | `amount: uint`, `sender: principal`, `recipient: principal` | Transfer tokens between accounts |
| `delegate-votes` | `delegate-to: principal` | Delegate voting power to another address |

#### Governance

| Function | Parameters | Description |
|----------|------------|-------------|
| `create-proposal` | `title: string-ascii(100)`, `description: string-ascii(500)`, `parameter-key: string-ascii(50)`, `parameter-value: uint` | Create a new governance proposal |
| `vote` | `proposal-id: uint`, `support: bool` | Cast a vote on an active proposal |
| `finalize-proposal` | `proposal-id: uint` | Finalize a proposal after voting ends |
| `execute-proposal` | `proposal-id: uint` | Execute a passed proposal |

#### Administration

| Function | Parameters | Description |
|----------|------------|-------------|
| `set-governance-parameter` | `param: string-ascii(20)`, `value: uint` | Update governance settings (owner only). Valid params: "quorum", "voting-period", "min-tokens" |

### Read-Only Functions

| Function | Parameters | Returns | Description |
|----------|------------|---------|-------------|
| `get-proposal` | `proposal-id: uint` | `optional proposal` | Get proposal details |
| `get-vote` | `proposal-id: uint`, `voter: principal` | `optional vote` | Get vote details for a voter |
| `get-balance` | `account: principal` | `uint` | Get token balance |
| `get-voting-power` | `account: principal` | `uint` | Get effective voting power |
| `get-delegate` | `account: principal` | `principal` | Get delegate address |
| `get-protocol-parameter` | `key: string-ascii(50)` | `optional uint` | Get protocol parameter value |
| `get-governance-settings` | none | `tuple` | Get all governance settings |
| `get-total-supply` | none | `uint` | Get total token supply |
| `get-proposal-count` | none | `uint` | Get total number of proposals |
| `is-proposal-active` | `proposal-id: uint` | `bool` | Check if proposal is active |
| `get-ft-balance` | `account: principal` | `uint` | Get fungible token balance (standard interface) |

## Deployment Guide

### Local Development (Devnet)

1. Start the Clarinet console:

```bash
cd CryptoGov_contract
clarinet console
```

2. The contract will be automatically deployed. Test functions interactively:

```clarity
(contract-call? .CryptoGov mint u10000 tx-sender)
(contract-call? .CryptoGov get-balance tx-sender)
```

### Testnet Deployment

1. Configure your deployment settings in `settings/Testnet.toml`

2. Ensure you have testnet STX for deployment fees

3. Deploy using Clarinet:

```bash
clarinet deployments apply -p deployments/testnet.yaml
```

### Mainnet Deployment

1. Configure mainnet deployment in `settings/Mainnet.toml`

2. Ensure sufficient STX for deployment and contract operations

3. Deploy using Clarinet:

```bash
clarinet deployments apply -p deployments/mainnet.yaml
```

4. Verify the contract on the Stacks Explorer

### Post-Deployment Steps

1. **Initial Token Distribution**: Mint governance tokens to initial stakeholders
2. **Set Parameters**: Configure quorum, voting period, and minimum proposal tokens as needed
3. **Verify Contract**: Confirm deployment on Stacks Explorer
4. **Document Contract Address**: Record the deployed contract address for frontend integration

## Security Notes

### Access Control

- **Owner Privileges**: Only the contract owner (deployer) can mint tokens and modify governance parameters. Ensure the owner address is secured appropriately.
- **Transfer Authorization**: Token transfers require `tx-sender` to match the sender parameter, preventing unauthorized transfers.

### Voting Security

- **Single Vote Per Proposal**: Each address can only vote once per proposal, preventing vote manipulation.
- **Voting Power Snapshot**: Voting power is calculated at the time of voting, not at proposal creation.
- **Time-Bounded Voting**: Proposals have strict start and end blocks to prevent indefinite voting.

### Proposal Safety

- **Minimum Token Requirement**: Prevents spam proposals by requiring minimum token holdings.
- **Quorum Requirement**: Ensures sufficient participation before proposals can pass.
- **Execution Separation**: Passed proposals must be explicitly executed, allowing time for review.

### Known Considerations

- **Flash Loan Attacks**: While voting power is token-based, the current implementation calculates voting power at vote time. Consider implementing checkpoint mechanisms for high-value governance decisions.
- **Delegation Risks**: Delegated voting power transfers all voting rights to the delegate. Token holders should carefully choose delegates.
- **Parameter Validation**: The `set-governance-parameter` function accepts any positive value. Extreme values could impact governance functionality.

### Recommendations

1. **Multi-Sig Ownership**: Consider deploying with a multi-signature wallet as the owner for critical decisions.
2. **Timelocks**: For high-stakes parameter changes, consider implementing timelock delays between passing and execution.
3. **Emergency Procedures**: Establish off-chain procedures for handling critical vulnerabilities.
4. **Audit**: Before mainnet deployment, conduct a professional security audit.

## Project Structure

```
CryptoGov/
├── CryptoGov_contract/
│   ├── contracts/
│   │   └── CryptoGov.clar      # Main governance contract
│   ├── tests/                   # Test files
│   ├── settings/                # Deployment configurations
│   ├── Clarinet.toml           # Clarinet configuration
│   ├── package.json            # Node.js dependencies
│   ├── tsconfig.json           # TypeScript configuration
│   └── vitest.config.js        # Vitest test configuration
├── .gitignore
└── README.md
```

## License

This project is open source. See the repository for license details.

## Contributing

Contributions are welcome. Please ensure all changes pass existing tests and include appropriate test coverage for new functionality.

## Support

For questions, issues, or feature requests, please open an issue in the repository.
