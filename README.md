A decentralized voting platform where fans use tokenized passes to vote for artists they want to see perform at music festivals. Each pass represents voting power, and festival organizers can create voting rounds, register artists, and tally results transparently on-chain.

## Overview

This smart contract system allows festival organizers to issue voting passes as tokens to fans. Pass holders can cast votes for their favorite artists across multiple voting rounds. The system ensures fairness through transparent vote counting and prevents double-voting within the same round.

## Core Features

### Pass Management
- Festival organizers issue voting passes to fans
- Each pass has a unique ID and voting power multiplier
- Passes can be transferred between users
- Pass holders can check their voting power

### Artist Registration
- Organizers register artists for festival consideration
- Each artist has a unique profile with name and genre
- Artists can be activated or deactivated for voting rounds

### Voting Rounds
- Multiple voting rounds can be created for different festivals/stages
- Each round has a start block, end block, and voting window
- Rounds can be in different states: pending, active, or completed
- Vote tallying happens after rounds close

### Voting Mechanism
- Pass holders vote for artists within active rounds
- Voting power determines the weight of each vote
- One vote per pass per round to prevent manipulation
- Real-time vote tracking for transparency

### Results & Analytics
- Query total votes for any artist in a round
- Get top voted artists for festival lineup decisions
- Check voting participation rates
- View pass holder voting history

## Technical Details

**Data Types:**
- Voting passes stored as NFT-like tokens with power multipliers
- Artists tracked with unique IDs and metadata
- Voting rounds managed with temporal constraints
- Vote records map passes to artists within rounds

**Access Control:**
- Only contract owner can issue passes and create rounds
- Only pass holders can vote
- Public read access for results and statistics

**Vote Validation:**
- Checks round is active (within block range)
- Verifies pass ownership before voting
- Prevents duplicate votes in same round
- Validates artist is registered and active

## Usage

1. **Setup**: Organizer deploys contract and issues voting passes to fans
2. **Artist Registration**: Organizer registers artists eligible for voting
3. **Create Round**: Organizer creates voting round with time parameters
4. **Vote**: Pass holders cast votes for preferred artists
5. **Results**: After round closes, tally votes to determine lineup

## Security Features

- Owner-only administrative functions
- Pass ownership verification before voting
- Temporal constraints prevent premature/late voting
- Immutable vote records ensure auditability
- No double-voting within rounds

## Benefits

- **Transparency**: All votes recorded on blockchain
- **Fairness**: Equal voting power per pass (or weighted by tier)
- **Engagement**: Fans directly influence festival lineup
- **Verifiable**: Results cannot be manipulated
- **Decentralized**: No central authority controls voting

## Use Cases

- Festival lineup selection
- Stage time slot voting
- Artist encore requests
- Multiple venue voting
- VIP vs general admission weighted voting
