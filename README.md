# DwellingChain

A multi-unit dwelling coordination protocol built on the Stacks blockchain that enables occupant participation in facility administration through token-stratified voting and pooled operational fund deployment.

## Overview

DwellingChain is a decentralized governance system designed for residential buildings, apartment complexes, and other multi-unit dwellings. It provides a transparent, blockchain-based solution for managing operational funds, proposing improvements, and voting on facility decisions based on unit ownership.

## Features

- **Token-Based Governance**: Each dwelling unit is represented by fungible tokens that grant voting power proportional to unit ownership
- **Democratic Voting System**: Token-stratified voting mechanism where voting power correlates with unit allocation
- **Operational Fund Management**: Pooled treasury system for collecting and deploying funds for building operations and improvements
- **Proposal System**: Members can create proposals for fund deployment with detailed descriptions and recipient specifications
- **Quorum Requirements**: Built-in quorum threshold (30%) ensures adequate participation before proposals can be executed
- **Time-Bound Voting**: Voting periods of approximately 1 week (1008 blocks) provide sufficient time for member participation
- **Member Management**: Administrative controls for registering, activating, and deactivating members
- **Transparent Record-Keeping**: All proposals, votes, and fund movements are recorded on-chain for full transparency

## Technical Specifications

**Blockchain**: Stacks
**Language**: Clarity
**Contract Version**: 1.0.0
**Token Standard**: SIP-010 Fungible Token

### Key Parameters

- **Voting Period**: 1008 blocks (approximately 1 week at 10 minutes per block)
- **Quorum Percentage**: 30% of total voting power must participate
- **Token Symbol**: dwelling-token

### Data Structures

**Members Map**:
- `units`: Number of units owned (voting power)
- `joined-at`: Block height when member joined
- `active`: Boolean status flag

**Proposals Map**:
- `proposer`: Principal address of proposal creator
- `title`: String (max 100 characters)
- `description`: String (max 500 characters)
- `amount`: STX amount to be deployed
- `recipient`: Principal address to receive funds
- `created-at`: Proposal creation block height
- `ends-at`: Voting deadline block height
- `executed`: Execution status boolean
- `votes-for`: Total voting power supporting proposal
- `votes-against`: Total voting power opposing proposal

**Votes Map**:
- `proposal-id`: Reference to proposal
- `voter`: Principal address of voter
- `vote`: Boolean (true = for, false = against)
- `weight`: Voting power used

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Stacks CLI](https://docs.stacks.co/references/stacks-cli) - For deployment to Stacks blockchain
- Node.js and npm (for testing)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd DwellingChain
```

2. Install dependencies:
```bash
cd DwellingChain_contract
npm install
```

3. Verify contract integrity:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

## Usage Examples

### Registering Members

The contract owner registers members with their unit allocations:

```clarity
;; Register a member with 2 units
(contract-call? .DwellingChain register-member 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u2)
```

### Contributing to Operational Fund

Members contribute STX to the operational fund:

```clarity
;; Contribute 1000 microSTX to the fund
(contract-call? .DwellingChain contribute-to-fund u1000000)
```

### Creating Proposals

Active members can create proposals for fund deployment:

```clarity
;; Create a proposal for roof repair
(contract-call? .DwellingChain create-proposal
    "Roof Repair Project"
    "Replace damaged shingles on north wing and repair water damage. Contractor quote: 5000 STX"
    u5000000000
    'ST2PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Voting on Proposals

Members vote using their token-weighted voting power:

```clarity
;; Vote in favor of proposal ID 0
(contract-call? .DwellingChain vote-on-proposal u0 true)

;; Vote against proposal ID 0
(contract-call? .DwellingChain vote-on-proposal u0 false)
```

### Executing Proposals

After voting period ends and quorum is met, proposals can be executed:

```clarity
;; Execute proposal ID 0
(contract-call? .DwellingChain execute-proposal u0)
```

### Querying Information

Read-only functions provide access to contract state:

```clarity
;; Get member details
(contract-call? .DwellingChain get-member 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get voting power
(contract-call? .DwellingChain get-voting-power 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get proposal details
(contract-call? .DwellingChain get-proposal u0)

;; Check operational fund balance
(contract-call? .DwellingChain get-operational-fund)

;; Check if proposal reached quorum
(contract-call? .DwellingChain has-quorum u0)

;; Check if proposal passed
(contract-call? .DwellingChain has-passed u0)

;; Get detailed proposal status
(contract-call? .DwellingChain get-proposal-status u0)
```

## Contract Functions Documentation

### Public Functions

#### register-member
```clarity
(register-member (member principal) (units uint))
```
**Access**: Contract owner only
**Description**: Registers a new member and mints dwelling tokens based on unit count
**Errors**:
- `err-owner-only (u100)`: Caller is not contract owner
- `err-already-member (u102)`: Member already registered
- `err-invalid-amount (u110)`: Units must be greater than zero

#### add-units
```clarity
(add-units (member principal) (additional-units uint))
```
**Access**: Contract owner only
**Description**: Adds additional units to an existing member's allocation
**Errors**:
- `err-owner-only (u100)`: Caller is not contract owner
- `err-not-member (u101)`: Member not found
- `err-invalid-amount (u110)`: Additional units must be greater than zero

#### contribute-to-fund
```clarity
(contribute-to-fund (amount uint))
```
**Access**: Members only
**Description**: Allows members to contribute STX to the operational fund
**Errors**:
- `err-not-member (u101)`: Caller is not a registered member
- `err-invalid-amount (u110)`: Amount must be greater than zero

#### create-proposal
```clarity
(create-proposal (title (string-ascii 100)) (description (string-ascii 500)) (amount uint) (recipient principal))
```
**Access**: Active members only
**Description**: Creates a new proposal for fund deployment
**Returns**: Proposal ID
**Errors**:
- `err-not-member (u101)`: Caller is not an active member
- `err-invalid-amount (u110)`: Amount must be greater than zero
- `err-insufficient-funds (u109)`: Requested amount exceeds operational fund balance

#### vote-on-proposal
```clarity
(vote-on-proposal (proposal-id uint) (vote-for bool))
```
**Access**: Active members only
**Description**: Casts a vote on an active proposal with weight based on member's units
**Parameters**:
- `vote-for`: true for supporting, false for opposing
**Errors**:
- `err-not-member (u101)`: Caller is not an active member
- `err-proposal-not-found (u104)`: Proposal does not exist
- `err-voting-closed (u105)`: Voting period has ended
- `err-already-voted (u106)`: Member has already voted on this proposal

#### execute-proposal
```clarity
(execute-proposal (proposal-id uint))
```
**Access**: Any address (after voting period)
**Description**: Executes a passed proposal if quorum is met and majority voted in favor
**Errors**:
- `err-proposal-not-found (u104)`: Proposal does not exist
- `err-voting-still-active (u111)`: Voting period has not ended
- `err-proposal-already-executed (u108)`: Proposal was already executed
- `err-proposal-not-passed (u107)`: Quorum not met or majority voted against

#### deactivate-member
```clarity
(deactivate-member (member principal))
```
**Access**: Contract owner only
**Description**: Deactivates a member, preventing them from voting or creating proposals
**Errors**:
- `err-owner-only (u100)`: Caller is not contract owner
- `err-not-member (u101)`: Member not found

#### reactivate-member
```clarity
(reactivate-member (member principal))
```
**Access**: Contract owner only
**Description**: Reactivates a previously deactivated member
**Errors**:
- `err-owner-only (u100)`: Caller is not contract owner
- `err-not-member (u101)`: Member not found

### Read-Only Functions

#### get-member
```clarity
(get-member (member principal))
```
**Returns**: Member data (units, joined-at, active) or none

#### get-voting-power
```clarity
(get-voting-power (member principal))
```
**Returns**: Number of units (voting power) for member

#### get-proposal
```clarity
(get-proposal (proposal-id uint))
```
**Returns**: Full proposal data or none

#### get-vote
```clarity
(get-vote (proposal-id uint) (voter principal))
```
**Returns**: Vote data (vote, weight) or none

#### get-operational-fund
```clarity
(get-operational-fund)
```
**Returns**: Current operational fund balance in microSTX

#### get-total-voting-power
```clarity
(get-total-voting-power)
```
**Returns**: Total supply of dwelling tokens (total voting power across all members)

#### has-quorum
```clarity
(has-quorum (proposal-id uint))
```
**Returns**: Boolean indicating whether proposal has reached 30% quorum

#### has-passed
```clarity
(has-passed (proposal-id uint))
```
**Returns**: Boolean indicating whether votes-for exceeds votes-against

#### get-proposal-status
```clarity
(get-proposal-status (proposal-id uint))
```
**Returns**: Comprehensive status object containing:
- `is-active`: Whether voting is still open
- `is-executed`: Whether proposal has been executed
- `votes-for`: Total voting power supporting
- `votes-against`: Total voting power opposing
- `total-votes`: Sum of all votes cast

## Deployment Guide

### Local Development (Clarinet)

1. Test the contract locally:
```bash
clarinet console
```

2. In the console, deploy and interact with the contract:
```clarity
(contract-call? .DwellingChain register-member tx-sender u1)
```

### Testnet Deployment

1. Configure your testnet settings in `Clarinet.toml`

2. Deploy to testnet:
```bash
clarinet deployments apply --testnet
```

3. Verify deployment on [Stacks Explorer](https://explorer.stacks.co/?chain=testnet)

### Mainnet Deployment

1. Ensure thorough testing on testnet

2. Update deployment configuration for mainnet

3. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

4. Initialize contract by registering initial members:
```bash
stacks-cli contract-call <contract-address> DwellingChain register-member <member-address> <units>
```

## Security Considerations

### Access Control

- **Owner Privileges**: Only the contract owner (deployer) can register members, add units, and manage member status
- **Member Restrictions**: Only active members can contribute funds, create proposals, and vote
- **Voting Integrity**: Each member can vote only once per proposal with weight equal to their unit allocation

### Financial Safety

- **Fund Protection**: Operational funds are held by the contract and can only be released through executed proposals
- **Quorum Requirement**: 30% minimum participation prevents small groups from unilaterally deploying funds
- **Amount Validation**: Proposals cannot request more than the available operational fund balance
- **Time Locks**: Voting periods prevent rushed decisions and ensure adequate deliberation time

### Governance Risks

- **Majority Control**: Members with more units have proportionally more voting power, which could lead to concentration of control
- **Quorum Threshold**: The 30% quorum might be difficult to achieve in buildings with low participation
- **No Vote Changes**: Once cast, votes cannot be changed or withdrawn
- **Permanent Token Supply**: Tokens can only be minted, not burned, maintaining a permanent record of historical allocations

### Best Practices

1. **Regular Audits**: Periodically review member list and operational fund balance
2. **Clear Proposals**: Provide detailed descriptions and justifications for all proposals
3. **Timely Execution**: Execute passed proposals promptly to maintain member trust
4. **Member Communication**: Coordinate off-chain communication to ensure members are aware of active proposals
5. **Gradual Adoption**: Start with small fund amounts and simple proposals to build confidence in the system

### Known Limitations

- No mechanism for removing or burning tokens once minted
- No emergency stop or pause functionality
- No time-weighted voting or delegation features
- Deactivated members retain their tokens but cannot participate
- No automatic proposal execution (requires manual transaction)

## Error Codes Reference

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-member | Caller is not a registered or active member |
| u102 | err-already-member | Member already exists in the system |
| u103 | err-insufficient-balance | Insufficient token balance |
| u104 | err-proposal-not-found | Proposal ID does not exist |
| u105 | err-voting-closed | Voting period has ended |
| u106 | err-already-voted | Member has already voted on this proposal |
| u107 | err-proposal-not-passed | Proposal did not meet quorum or majority requirements |
| u108 | err-proposal-already-executed | Proposal has already been executed |
| u109 | err-insufficient-funds | Operational fund has insufficient balance |
| u110 | err-invalid-amount | Amount must be greater than zero |
| u111 | err-voting-still-active | Voting period has not yet ended |

## Contributing

Contributions are welcome. Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with a clear description

## License

This project is provided as-is for educational and operational purposes. Review your local regulations regarding blockchain-based governance systems before deployment.

## Support

For issues, questions, or feature requests, please open an issue in the repository.

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contract language, enabling Bitcoin-secured decentralized governance for multi-unit dwellings.
