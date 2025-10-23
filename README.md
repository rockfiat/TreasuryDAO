# TreasuryDAO

A decentralized autonomous organization (DAO) smart contract for treasury management on the Stacks blockchain. TreasuryDAO enables community-governed fund allocation through a democratic voting system where members can propose, vote on, and execute treasury fund distributions.

## Overview

TreasuryDAO provides a secure and transparent mechanism for managing shared funds through collective decision-making. Members with voting power can create proposals to allocate treasury funds to specific recipients, and the community votes to approve or reject these proposals. The contract enforces strict quorum and approval thresholds to ensure legitimate proposals are executed.

## Features

- **Democratic Governance**: Community-driven decision making through weighted voting
- **Proposal Management**: Create, vote on, and execute fund allocation proposals
- **Voting Power System**: Flexible member registration with customizable voting weights
- **Treasury Management**: Secure deposit and withdrawal of STX tokens
- **Quorum Requirements**: 50% participation threshold ensures broad community engagement
- **Approval Threshold**: 60% approval rate required for proposal passage
- **Time-Bounded Voting**: 24-hour voting periods (144 blocks) for timely decisions
- **Proposal Cancellation**: Proposers can cancel their own proposals before execution
- **Transparency**: Read-only functions for checking balances, proposals, and voting status

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Clarity Version**: 3
- **Epoch**: Latest

### Voting Parameters

| Parameter | Value | Description |
|-----------|-------|-------------|
| Voting Period | 144 blocks (~24 hours) | Duration for voting on proposals |
| Quorum Threshold | 50% | Minimum participation required |
| Approval Threshold | 60% | Minimum approval rate for passage |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks necessary permissions |
| u101 | ERR-PROPOSAL-NOT-FOUND | Proposal ID does not exist |
| u102 | ERR-PROPOSAL-EXPIRED | Voting period has ended |
| u103 | ERR-PROPOSAL-ACTIVE | Proposal voting is still ongoing |
| u104 | ERR-ALREADY-VOTED | Member has already cast vote |
| u105 | ERR-INSUFFICIENT-FUNDS | Treasury lacks required funds |
| u106 | ERR-PROPOSAL-NOT-PASSED | Proposal did not meet thresholds |
| u107 | ERR-ALREADY-EXECUTED | Proposal has been executed |
| u108 | ERR-INVALID-AMOUNT | Amount must be greater than zero |
| u109 | ERR-PROPOSAL-NOT-EXPIRED | Proposal is still active |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- [Node.js](https://nodejs.org/) v14.0.0 or higher (optional, for testing)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd TreasuryDAO
```

2. Navigate to the contract directory:
```bash
cd TreasuryDAO_contract
```

3. Verify the installation:
```bash
clarinet check
```

4. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Registering Members

Only the contract owner can register members with voting power:

```clarity
;; Register a member with 100 voting power
(contract-call? .TreasuryDAO register-member 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u100)
```

### Depositing to Treasury

Any user can deposit STX to the treasury:

```clarity
;; Deposit 1000 micro-STX to the treasury
(contract-call? .TreasuryDAO deposit u1000)
```

### Creating a Proposal

Members with voting power can create allocation proposals:

```clarity
;; Create a proposal to allocate 500 micro-STX
(contract-call? .TreasuryDAO create-proposal
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG  ;; recipient
    u500                                           ;; amount
    "Development Grant"                            ;; title
    u"Fund development of new DAO features")       ;; description
```

### Voting on Proposals

Members vote on active proposals:

```clarity
;; Vote yes on proposal #1
(contract-call? .TreasuryDAO vote u1 true)

;; Vote no on proposal #1
(contract-call? .TreasuryDAO vote u1 false)
```

### Executing Proposals

After the voting period ends, anyone can execute passed proposals:

```clarity
;; Execute proposal #1 (if it passed)
(contract-call? .TreasuryDAO execute-proposal u1)
```

### Canceling Proposals

Proposers can cancel their own proposals before execution:

```clarity
;; Cancel proposal #1 (only by proposer)
(contract-call? .TreasuryDAO cancel-proposal u1)
```

### Querying Contract State

Read-only functions allow checking contract state:

```clarity
;; Check treasury balance
(contract-call? .TreasuryDAO get-treasury-balance)

;; Get proposal details
(contract-call? .TreasuryDAO get-proposal u1)

;; Check voting power of a member
(contract-call? .TreasuryDAO get-voting-power 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get total voting power
(contract-call? .TreasuryDAO get-total-voting-power)

;; Get proposal count
(contract-call? .TreasuryDAO get-proposal-count)

;; Check if a member voted on a proposal
(contract-call? .TreasuryDAO get-vote u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Check proposal status (quorum, approval, etc.)
(contract-call? .TreasuryDAO check-proposal-status u1)
```

## Contract Functions Documentation

### Public Functions

#### `register-member`
```clarity
(define-public (register-member (member principal) (power uint)))
```
Registers a member with specified voting power. Only callable by contract owner.

**Parameters:**
- `member`: Principal address of the member
- `power`: Voting power weight (must be > 0)

**Returns:** `(ok true)` on success

**Access:** Contract owner only

---

#### `deposit`
```clarity
(define-public (deposit (amount uint)))
```
Deposits STX tokens into the treasury.

**Parameters:**
- `amount`: Amount of micro-STX to deposit (must be > 0)

**Returns:** `(ok amount)` on success

**Access:** Anyone

---

#### `create-proposal`
```clarity
(define-public (create-proposal
    (recipient principal)
    (amount uint)
    (title (string-ascii 256))
    (description (string-utf8 1024))))
```
Creates a new fund allocation proposal.

**Parameters:**
- `recipient`: Principal address to receive funds
- `amount`: Amount of micro-STX to allocate (must be > 0)
- `title`: Proposal title (max 256 characters)
- `description`: Proposal description (max 1024 characters)

**Returns:** `(ok proposal-id)` on success

**Access:** Members with voting power only

---

#### `vote`
```clarity
(define-public (vote (proposal-id uint) (vote-yes bool)))
```
Casts a vote on an active proposal.

**Parameters:**
- `proposal-id`: ID of the proposal to vote on
- `vote-yes`: true for yes vote, false for no vote

**Returns:** `(ok true)` on success

**Access:** Members with voting power only

**Constraints:**
- Proposal must be active (within voting period)
- Member must not have already voted
- Member must have voting power

---

#### `execute-proposal`
```clarity
(define-public (execute-proposal (proposal-id uint)))
```
Executes a passed proposal after the voting period ends.

**Parameters:**
- `proposal-id`: ID of the proposal to execute

**Returns:** `(ok true)` on success

**Access:** Anyone

**Requirements:**
- Voting period must have ended
- Quorum threshold (50%) must be met
- Approval threshold (60%) must be met
- Treasury must have sufficient funds
- Proposal must not already be executed

---

#### `cancel-proposal`
```clarity
(define-public (cancel-proposal (proposal-id uint)))
```
Cancels a proposal before execution.

**Parameters:**
- `proposal-id`: ID of the proposal to cancel

**Returns:** `(ok true)` on success

**Access:** Proposer only

**Constraints:**
- Proposal must not be executed
- Voting period must still be active

---

### Read-Only Functions

#### `get-treasury-balance`
Returns the current STX balance of the treasury.

**Returns:** `(ok uint)` - Treasury balance in micro-STX

---

#### `get-proposal`
Returns details of a specific proposal.

**Parameters:**
- `proposal-id`: ID of the proposal

**Returns:** `(ok (optional proposal-data))` - Proposal details or none

---

#### `get-vote`
Returns vote details for a specific voter on a proposal.

**Parameters:**
- `proposal-id`: ID of the proposal
- `voter`: Principal address of the voter

**Returns:** `(ok (optional vote-data))` - Vote details or none

---

#### `get-voting-power`
Returns the voting power of a member.

**Parameters:**
- `member`: Principal address of the member

**Returns:** `(ok uint)` - Voting power weight

---

#### `get-total-voting-power`
Returns the total voting power of all members.

**Returns:** `(ok uint)` - Total voting power

---

#### `get-proposal-count`
Returns the total number of proposals created.

**Returns:** `(ok uint)` - Proposal count

---

#### `check-proposal-status`
Checks the current status of a proposal including quorum and approval.

**Parameters:**
- `proposal-id`: ID of the proposal

**Returns:** `(ok status-object)` containing:
- `quorum-met`: boolean - Whether quorum threshold is met
- `approval-met`: boolean - Whether approval threshold is met
- `ended`: boolean - Whether voting period has ended
- `executed`: boolean - Whether proposal has been executed

---

## Deployment Guide

### Devnet Deployment

1. Configure your devnet settings in `TreasuryDAO_contract/settings/Devnet.toml`

2. Start a local devnet:
```bash
clarinet integrate
```

3. Deploy the contract:
```bash
clarinet deploy --devnet
```

### Testnet Deployment

1. Configure your testnet settings in `TreasuryDAO_contract/settings/Testnet.toml`

2. Ensure you have testnet STX tokens in your deployer address

3. Deploy to testnet:
```bash
clarinet deploy --testnet
```

4. Verify deployment on [Stacks Explorer (Testnet)](https://explorer.hiro.so/?chain=testnet)

### Mainnet Deployment

1. Configure your mainnet settings in `TreasuryDAO_contract/settings/Mainnet.toml`

2. IMPORTANT: Conduct thorough testing on testnet before mainnet deployment

3. Ensure you have sufficient STX tokens for deployment fees

4. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

5. Verify deployment on [Stacks Explorer](https://explorer.hiro.so/)

### Post-Deployment Steps

1. **Register Initial Members**: Call `register-member` to add founding members with voting power

2. **Seed Treasury**: Deposit initial funds using the `deposit` function

3. **Document Contract Address**: Save the deployed contract address for frontend integration

4. **Set Up Monitoring**: Implement monitoring for proposal creation and execution events

## Security Considerations

### Access Control
- **Owner Privileges**: Only the contract owner can register members. Ensure the deployer address is properly secured
- **Member Verification**: All proposal creation and voting requires registered voting power
- **Proposer Rights**: Only proposers can cancel their own proposals

### Voting Integrity
- **No Double Voting**: The contract prevents members from voting multiple times on the same proposal
- **Time Constraints**: Voting periods are strictly enforced to prevent manipulation
- **Weighted Voting**: Votes are weighted by member voting power for fair representation

### Financial Safety
- **Balance Checks**: Proposals cannot execute if treasury has insufficient funds
- **No Reentrancy**: STX transfers use Clarity's built-in `stx-transfer?` which prevents reentrancy
- **Amount Validation**: All amounts must be greater than zero

### Governance Safeguards
- **Quorum Requirement**: 50% participation ensures broad community engagement
- **Supermajority Approval**: 60% approval rate prevents simple majority attacks
- **Execution Prevention**: Proposals cannot be executed twice

### Recommendations

1. **Multi-Sig Owner**: Consider using a multi-signature wallet for the contract owner address
2. **Gradual Power Distribution**: Start with lower voting power allocations and increase gradually
3. **Regular Audits**: Monitor proposal patterns and voting behavior for anomalies
4. **Member Vetting**: Establish a process for verifying member legitimacy before registration
5. **Treasury Limits**: Consider implementing per-proposal limits to prevent treasury drainage
6. **Emergency Procedures**: Document procedures for handling edge cases or disputes

### Known Limitations

- **No Vote Changes**: Members cannot change their vote after casting
- **Fixed Parameters**: Quorum and approval thresholds are hardcoded and cannot be changed without redeployment
- **Owner Centralization**: Member registration is centralized to the contract owner
- **No Vote Delegation**: Members must vote directly; delegation is not supported

## Testing

Run the test suite (if available):

```bash
cd TreasuryDAO_contract
clarinet test
```

For manual testing in the Clarinet console:

```bash
clarinet console
```

Then interact with the contract using the function examples provided in the Usage section.

## Project Structure

```
TreasuryDAO/
├── README.md
└── TreasuryDAO_contract/
    ├── Clarinet.toml           # Project configuration
    ├── contracts/
    │   └── TreasuryDAO.clar    # Main DAO contract
    ├── settings/
    │   ├── Devnet.toml         # Devnet deployment settings
    │   ├── Testnet.toml        # Testnet deployment settings
    │   └── Mainnet.toml        # Mainnet deployment settings
    └── tests/                  # Test files (if available)
```

## Contributing

Contributions are welcome! Please ensure all tests pass and follow Clarity best practices.

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Submit a pull request

## License

Please refer to the repository license file for licensing information.

## Support

For issues, questions, or contributions, please open an issue in the project repository.

---

**Disclaimer**: This smart contract handles financial assets. Always conduct thorough testing and security audits before deploying to mainnet. Use at your own risk.
