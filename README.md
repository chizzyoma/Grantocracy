# Grantocracy Smart Contract

A decentralized research grant governance system built on the Stacks blockchain using Clarity smart contracts. Grantocracy enables transparent, democratic management of research funding through peer review, faculty voting, and automated fund distribution.

## Overview

Grantocracy revolutionizes academic research funding by implementing a blockchain-based governance system where:
- Faculty members can propose research initiatives
- Peers conduct reviews through voting
- Funding decisions are made democratically
- Grant distribution is automated and transparent

## Features

### Core Functionality
- **Research Proposal Submission**: Faculty can propose studies with detailed abstracts and funding requests
- **Peer Review System**: Democratic review process with weighted voting based on academic credentials
- **Automated Funding**: Smart contract automatically distributes approved grants
- **Voting Rights Management**: Flexible system for allocating and delegating academic voting power
- **Batch Operations**: Efficient bulk processing for reviews and approvals

### Security Features
- Faculty access controls
- Single review per scholar per initiative
- Time-bound review periods
- Overflow protection for financial operations
- Input validation and sanitization

## Smart Contract Structure

### Data Variables
- `total-research-votes`: Total voting power in the system (initially 1,000,000)
- `research-initiative-count`: Counter for tracking proposal IDs

### Key Data Maps
- `faculty-votes`: Maps faculty principals to their voting power
- `research-initiatives`: Stores all research proposals with metadata
- `peer-review-records`: Tracks which scholars have reviewed which initiatives

## Function Reference

### Read-Only Functions

#### `check-faculty-voting-power`
```clarity
(check-faculty-voting-power (scholar principal))
```
Returns the voting power of a specified faculty member.

#### `retrieve-research-initiative`
```clarity
(retrieve-research-initiative (initiative-id uint))
```
Fetches complete details of a research initiative by ID.

#### `has-scholar-reviewed`
```clarity
(has-scholar-reviewed (initiative-id uint) (scholar principal))
```
Checks if a scholar has already reviewed a specific initiative.

### Public Functions

#### `propose-research-initiative`
```clarity
(propose-research-initiative 
  (study-title (string-ascii 50)) 
  (research-abstract (string-utf8 500)) 
  (grant-request uint) 
  (funding-recipient principal))
```
Submit a new research proposal for peer review.

**Requirements:**
- Caller must have at least 1 voting power
- Grant amount must be between 1 and 1,000,000,000 STX
- Valid study title and abstract
- Valid funding recipient

#### `conduct-peer-review`
```clarity
(conduct-peer-review (initiative-id uint) (support-research bool))
```
Cast a peer review vote on a research initiative.

**Requirements:**
- Review period must still be active
- Scholar hasn't already reviewed this initiative
- Scholar must have voting power > 0

#### `approve-research-funding`
```clarity
(approve-research-funding (initiative-id uint))
```
Finalize funding for approved research initiatives.

**Requirements:**
- Review period must be concluded
- Initiative not already funded
- Academic support must exceed opposition

#### `deposit-academic-funds`
```clarity
(deposit-academic-funds (amount uint))
```
Deposit STX tokens into the contract for grant funding.

#### `allocate-voting-rights`
```clarity
(allocate-voting-rights (amount uint) (faculty-member principal))
```
Allocate voting power to faculty members (contract-only function).

#### `delegate-voting-rights`
```clarity
(delegate-voting-rights (amount uint) (colleague principal))
```
Transfer voting power from one faculty member to another.

### Batch Operations

#### `batch-approve-research`
```clarity
(batch-approve-research (initiative-ids (list 10 uint)))
```
Approve multiple research initiatives in a single transaction.

#### `faculty-mass-review`
```clarity
(faculty-mass-review (review-list (list 10 {initiative-id: uint, support-research: bool})))
```
Submit multiple peer reviews in a single transaction.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | `ERR_FACULTY_ACCESS_DENIED` | Insufficient permissions for operation |
| 101 | `ERR_SCHOLAR_ALREADY_REVIEWED` | Scholar has already reviewed this initiative |
| 102 | `ERR_REVIEW_PERIOD_CONCLUDED` | Review deadline has passed |
| 103 | `ERR_INVALID_GRANT_AMOUNT` | Grant amount is invalid or out of range |
| 104 | `ERR_INSUFFICIENT_VOTING_POWER` | Not enough voting power for operation |
| 105 | `ERR_RESEARCH_INITIATIVE_MISSING` | Research initiative not found |
| 106 | `ERR_STUDY_ALREADY_FUNDED` | Initiative has already been funded |
| 107 | `ERR_CORRUPTED_RESEARCH_DATA` | Invalid or corrupted research data |
| 108 | `ERR_INVALID_RESEARCHER_ID` | Invalid researcher principal |
| 109 | `ERR_ACADEMIC_BATCH_ERROR` | Error in batch operation |

## Workflow

### 1. Research Proposal
```clarity
(propose-research-initiative 
  "Machine Learning in Climate Science" 
  "Investigating ML applications for climate prediction models..." 
  u500000000 
  'SP1ABCD...)
```

### 2. Peer Review Process
Faculty members review and vote:
```clarity
(conduct-peer-review u1 true)  ;; Support the research
(conduct-peer-review u1 false) ;; Oppose the research
```

### 3. Funding Decision
After review period (1440 blocks ≈ 10 days):
```clarity
(approve-research-funding u1)
```

## Configuration

### Review Period
- Default: 1440 blocks (approximately 10 days)
- Set automatically when initiative is proposed

### Grant Limits
- Minimum: 1 STX
- Maximum: 1,000,000,000 STX

### Voting Power
- Initial total supply: 1,000,000 votes
- Distributed to qualified faculty members
- Transferable between faculty

## Security Considerations

### Access Control
- Only faculty with voting power can propose initiatives
- Scholars can only review initiatives once
- Contract-only functions for system administration

### Input Validation
- Study titles limited to 50 ASCII characters
- Research abstracts limited to 500 UTF-8 characters
- Grant amounts bounded to prevent overflow
- Principal validation to prevent system addresses

### Time-Based Security
- Review deadlines prevent indefinite voting periods
- Block height used for deterministic timing

## Deployment Instructions

1. Deploy the contract to Stacks blockchain
2. Initialize faculty voting rights using `allocate-voting-rights`
3. Fund the contract using `deposit-academic-funds`
4. Faculty can begin proposing research initiatives

## Example Usage

```clarity
;; Allocate voting rights to faculty
(allocate-voting-rights u1000 'SP1FACULTY1...)
(allocate-voting-rights u500 'SP1FACULTY2...)

;; Deposit funds for grants
(deposit-academic-funds u10000000000)

;; Propose research
(propose-research-initiative 
  "Blockchain in Healthcare" 
  "Exploring secure patient data management using blockchain technology for improved privacy and interoperability in medical systems."
  u750000000
  'SP1RESEARCHER...)

;; Conduct peer review
(conduct-peer-review u1 true)

;; Approve funding (after review period)
(approve-research-funding u1)
```

## Development

### Prerequisites
- Stacks blockchain development environment
- Clarity CLI for testing and deployment
- STX tokens for transaction fees

### Testing
Test all functions with various scenarios including:
- Edge cases for grant amounts
- Time-based review deadline scenarios
- Access control validation
- Batch operation limits

## Contributing

When contributing to Grantocracy:
1. Ensure all new functions include proper access controls
2. Add comprehensive error handling
3. Update documentation for any new features
4. Test edge cases thoroughly
5. Follow Clarity best practices for gas optimization


