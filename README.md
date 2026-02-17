# UnionChain

A decentralized voting system for labor unions built on the Stacks blockchain, featuring member-weighted voting, multiple concurrent elections, and oracle-based vote tabulation for transparency and security.

## Overview

UnionChain is a Clarity smart contract that enables transparent and secure union elections on the blockchain. The protocol supports weighted voting based on member seniority or representation, multiple simultaneous elections, and a decentralized oracle system for vote counting that ensures tamper-proof results.

## Features

- **Member-Weighted Voting**: Each union member can have a custom voting weight based on seniority, representation, or other criteria
- **Multiple Elections**: Support for concurrent elections with customizable titles, descriptions, and choices
- **Time-Bound Voting Periods**: Elections run for a specified number of blocks with automatic start and end enforcement
- **Oracle-Based Tabulation**: Decentralized oracles count votes off-chain and submit results on-chain for verification
- **Member Management**: Contract owner can register, update weights, and deactivate members
- **Vote Privacy**: Individual votes are recorded on-chain but tabulation is performed by trusted oracles
- **Duplicate Vote Prevention**: Built-in checks prevent members from voting multiple times in the same election
- **Flexible Choice System**: Support for up to 10 choices per election

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity v3
- **Contract Version**: 1.0.0
- **Maximum Choices per Election**: 10
- **Title Length**: Up to 100 ASCII characters
- **Description Length**: Up to 500 ASCII characters
- **Choice Label Length**: Up to 50 ASCII characters per choice

### Data Structures

#### Elections
Stores election metadata including title, description, creator, block range, voting choices, and status.

#### Members
Registry of union members with voting weight, active status, and join timestamp.

#### Votes
Records individual votes with choice index, vote weight, and block height for audit purposes.

#### Vote Tallies
Stores aggregated vote counts per choice, updated by authorized oracles.

#### Oracles
Registry of authorized tabulation oracles with activity status and performance metrics.

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) v18+ - For running tests
- [Stacks Wallet](https://www.hiro.so/wallet) - For contract deployment and interaction

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd UnionChain
```

2. Navigate to the contract directory:
```bash
cd UnionChain_contract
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

### 1. Register a Union Member

Only the contract owner can register members with their voting weight:

```clarity
(contract-call? .UnionChain register-member 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u100)
```

### 2. Update Member Voting Weight

Adjust a member's voting weight (e.g., after seniority change):

```clarity
(contract-call? .UnionChain update-member-weight 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u150)
```

### 3. Register a Tabulation Oracle

Authorize an oracle to count and submit vote results:

```clarity
(contract-call? .UnionChain register-oracle 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

### 4. Create an Election

Create a new election that runs for 144 blocks (approximately 24 hours):

```clarity
(contract-call? .UnionChain create-election
    "Contract Ratification Vote"
    "Vote on the proposed 2026 collective bargaining agreement terms including wages, benefits, and working conditions."
    u144
    (list "Approve Contract" "Reject Contract" "Abstain")
)
```

### 5. Cast a Vote

Members vote by specifying the election ID and their choice index (0-based):

```clarity
(contract-call? .UnionChain cast-vote u1 u0)
```

### 6. Tabulate Votes (Oracle Function)

After the election ends, oracles submit vote tallies for each choice:

```clarity
(contract-call? .UnionChain tabulate-votes u1 u0 u3450)
(contract-call? .UnionChain tabulate-votes u1 u1 u1200)
(contract-call? .UnionChain tabulate-votes u1 u2 u350)
```

### 7. Mark Election as Tabulated

Oracle marks the election as fully tabulated after all results are submitted:

```clarity
(contract-call? .UnionChain mark-election-tabulated u1)
```

### 8. Query Election Results

Read-only function to view election details:

```clarity
(contract-call? .UnionChain get-election u1)
```

### 9. Check Vote Tally

View the total weight for a specific choice:

```clarity
(contract-call? .UnionChain get-vote-tally u1 u0)
```

### 10. Verify Member Vote

Check if a member has voted in an election:

```clarity
(contract-call? .UnionChain has-voted u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions Documentation

### Public Functions

#### Member Management

**register-member**
```clarity
(define-public (register-member (member principal) (weight uint)))
```
Registers a new union member with specified voting weight. Only callable by contract owner.
- **Parameters**: member address, voting weight (must be > 0)
- **Returns**: (ok bool) on success
- **Errors**: ERR-NOT-AUTHORIZED, ERR-INVALID-WEIGHT

**update-member-weight**
```clarity
(define-public (update-member-weight (member principal) (new-weight uint)))
```
Updates an existing member's voting weight. Only callable by contract owner.
- **Parameters**: member address, new weight (must be > 0)
- **Returns**: (ok bool) on success
- **Errors**: ERR-NOT-AUTHORIZED, ERR-NOT-MEMBER, ERR-INVALID-WEIGHT

**deactivate-member**
```clarity
(define-public (deactivate-member (member principal)))
```
Deactivates a member, preventing them from voting in future elections. Only callable by contract owner.
- **Parameters**: member address
- **Returns**: (ok bool) on success
- **Errors**: ERR-NOT-AUTHORIZED, ERR-NOT-MEMBER

#### Oracle Management

**register-oracle**
```clarity
(define-public (register-oracle (oracle principal)))
```
Registers a new tabulation oracle. Only callable by contract owner.
- **Parameters**: oracle address
- **Returns**: (ok bool) on success
- **Errors**: ERR-NOT-AUTHORIZED

**deactivate-oracle**
```clarity
(define-public (deactivate-oracle (oracle principal)))
```
Deactivates an oracle. Only callable by contract owner.
- **Parameters**: oracle address
- **Returns**: (ok bool) on success
- **Errors**: ERR-NOT-AUTHORIZED, ERR-NOT-ORACLE

#### Election Management

**create-election**
```clarity
(define-public (create-election
    (title (string-ascii 100))
    (description (string-ascii 500))
    (duration-blocks uint)
    (choices (list 10 (string-ascii 50)))))
```
Creates a new election. Only callable by contract owner.
- **Parameters**: title, description, duration in blocks, list of choices
- **Returns**: (ok uint) election ID on success
- **Errors**: ERR-NOT-AUTHORIZED

**close-election**
```clarity
(define-public (close-election (election-id uint)))
```
Manually closes an election before its end block. Only callable by contract owner.
- **Parameters**: election ID
- **Returns**: (ok bool) on success
- **Errors**: ERR-NOT-AUTHORIZED, ERR-ELECTION-NOT-FOUND

#### Voting

**cast-vote**
```clarity
(define-public (cast-vote (election-id uint) (choice-index uint)))
```
Allows an active member to cast a weighted vote in an active election.
- **Parameters**: election ID, choice index (0-based)
- **Returns**: (ok bool) on success
- **Errors**: ERR-ELECTION-NOT-FOUND, ERR-NOT-MEMBER, ERR-ELECTION-ENDED, ERR-ALREADY-VOTED, ERR-INVALID-CHOICE

#### Oracle Tabulation

**tabulate-votes**
```clarity
(define-public (tabulate-votes (election-id uint) (choice-index uint) (total-weight uint)))
```
Allows an authorized oracle to submit vote tallies after an election ends.
- **Parameters**: election ID, choice index, total weight for that choice
- **Returns**: (ok bool) on success
- **Errors**: ERR-NOT-ORACLE, ERR-ELECTION-NOT-FOUND, ERR-ELECTION-NOT-ENDED

**mark-election-tabulated**
```clarity
(define-public (mark-election-tabulated (election-id uint)))
```
Marks an election as fully tabulated. Only callable by authorized oracles.
- **Parameters**: election ID
- **Returns**: (ok bool) on success
- **Errors**: ERR-NOT-ORACLE, ERR-ELECTION-NOT-FOUND, ERR-ELECTION-NOT-ENDED

### Read-Only Functions

**get-election**
```clarity
(define-read-only (get-election (election-id uint)))
```
Retrieves all election data for a given election ID.

**get-member**
```clarity
(define-read-only (get-member (member principal)))
```
Retrieves member data including weight and status.

**get-vote**
```clarity
(define-read-only (get-vote (election-id uint) (voter principal)))
```
Retrieves a specific vote record.

**get-vote-tally**
```clarity
(define-read-only (get-vote-tally (election-id uint) (choice-index uint)))
```
Retrieves the total weight for a specific choice in an election.

**get-oracle**
```clarity
(define-read-only (get-oracle (oracle principal)))
```
Retrieves oracle data including status and tabulation count.

**get-election-count**
```clarity
(define-read-only (get-election-count))
```
Returns the total number of elections created.

**is-member-active**
```clarity
(define-read-only (is-member-active (member principal)))
```
Checks if a member is currently active.

**is-oracle-active**
```clarity
(define-read-only (is-oracle-active (oracle principal)))
```
Checks if an oracle is currently active.

**has-voted**
```clarity
(define-read-only (has-voted (election-id uint) (voter principal)))
```
Checks if a specific member has voted in an election.

**get-contract-owner**
```clarity
(define-read-only (get-contract-owner))
```
Returns the contract owner's principal.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller is not authorized for this action |
| u101 | ERR-ELECTION-NOT-FOUND | Election ID does not exist |
| u102 | ERR-ELECTION-ENDED | Election has already ended or is not active |
| u103 | ERR-ELECTION-NOT-ENDED | Election is still active |
| u104 | ERR-ALREADY-VOTED | Member has already voted in this election |
| u105 | ERR-NOT-MEMBER | Address is not a registered member |
| u106 | ERR-INVALID-CHOICE | Choice index is out of range |
| u107 | ERR-NOT-ORACLE | Address is not a registered oracle |
| u108 | ERR-ALREADY-TABULATED | Election has already been tabulated |
| u109 | ERR-INVALID-WEIGHT | Voting weight must be greater than 0 |

## Deployment Guide

### Testnet Deployment

1. Configure your Clarinet.toml with testnet settings
2. Ensure you have testnet STX in your wallet
3. Deploy the contract:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p testnet
```

### Mainnet Deployment

1. Audit the contract thoroughly
2. Configure mainnet deployment settings
3. Deploy using:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply -p mainnet
```

### Post-Deployment Steps

1. Verify contract deployment on the Stacks explorer
2. Register initial union members with `register-member`
3. Register trusted oracles with `register-oracle`
4. Create your first election with `create-election`
5. Monitor election activity through read-only functions

## Security Notes

### Access Control

- **Contract Owner**: Has exclusive rights to create elections, register members/oracles, and update member weights. The owner should be a multi-sig wallet or DAO for production use.
- **Members**: Can only vote once per election during the active voting period.
- **Oracles**: Can only tabulate votes after elections end. Should be trusted community members or automated services.

### Best Practices

1. **Owner Security**: Transfer contract ownership to a multi-signature wallet or DAO governance contract to prevent single points of failure.

2. **Oracle Selection**: Choose multiple independent oracles to cross-verify vote counts and detect discrepancies.

3. **Member Weight Management**: Establish clear policies for assigning and updating member voting weights. Document the rationale for weight assignments.

4. **Election Duration**: Set appropriate election durations considering network block times (approximately 10 minutes per block on Stacks).

5. **Vote Privacy**: While votes are recorded on-chain, consider implementing additional privacy layers for sensitive elections.

6. **Testing**: Thoroughly test all election scenarios on testnet before mainnet deployment.

7. **Audit Trail**: All votes include block height timestamps for complete auditability.

### Known Limitations

- Election choices are limited to 10 per election
- Once a vote is cast, it cannot be changed
- Vote tallies rely on oracle honesty (consider implementing oracle consensus mechanisms)
- Contract owner has significant privileges (should be managed by governance)
- No built-in mechanism for oracle dispute resolution

### Recommendations for Production Use

- Implement a DAO or multi-sig for contract owner functions
- Deploy oracle consensus mechanisms to verify tabulation accuracy
- Add event logging for critical state changes
- Implement emergency pause functionality
- Consider adding vote delegation features
- Add metadata storage for detailed election information
- Implement quorum requirements for election validity

## License

ISC

## Contributing

Contributions are welcome. Please ensure all tests pass before submitting pull requests.

## Support

For issues and questions, please open an issue in the repository.
