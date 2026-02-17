# Streak-Momentum-Tracker

**Gamifies consistency without toxic all-or-nothing pressure**

## Overview

Streak-Momentum-Tracker is a Clarity smart contract system designed to help users build and maintain positive habits through gamification. Unlike traditional streak trackers that penalize a single missed day, this system implements a forgiveness buffer and milestone celebration mechanism to encourage sustainable habit formation.

## Core Philosophy

Traditional streak tracking can create anxiety and discourage users when they miss a single day. Streak-Momentum-Tracker takes a more compassionate approach by:

- **Forgiving occasional lapses**: Users get 2 recovery days per month without breaking their streak
- **Celebrating progress**: Automatic rewards trigger at meaningful milestones (7, 30, 90 days)
- **Building momentum**: Focus on overall consistency rather than perfection

## Features

### Forgiveness Buffer Contract
The forgiveness-buffer contract manages the recovery day system:
- Each user receives 2 recovery days per month
- Recovery days reset on the first of each month
- Streaks remain intact when using recovery days
- Transparent tracking of buffer usage

### Milestone Celebrations Contract
The milestone-celebrations contract handles achievement rewards:
- Automatic milestone detection at 7, 30, and 90-day marks
- On-chain celebration triggers
- Achievement history tracking
- Extensible reward system

## Smart Contract Architecture

The system consists of two independent Clarity smart contracts:

1. **forgiveness-buffer.clar**: Manages streak tracking with recovery day logic
2. **milestone-celebrations.clar**: Handles milestone detection and reward triggers

Both contracts are designed to be simple, gas-efficient, and easy to audit.

## Technical Specifications

- **Language**: Clarity
- **Blockchain**: Stacks
- **Development Tool**: Clarinet
- **Contract Count**: 2

## Usage

### Recording Activity
Users check in daily by calling the check-in function. The contract automatically:
- Updates streak count
- Manages recovery day allocation
- Checks for milestone achievements

### Viewing Progress
Users can query:
- Current streak length
- Remaining recovery days
- Milestone achievements
- Historical data

## Development Setup

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Git

### Installation
```bash
# Clone the repository
git clone <repository-url>
cd Streak-Momentum-Tracker

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Project Structure
```
Streak-Momentum-Tracker/
├── contracts/
│   ├── forgiveness-buffer.clar
│   └── milestone-celebrations.clar
├── tests/
│   ├── forgiveness-buffer.test.ts
│   └── milestone-celebrations.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Contract Functions

### Forgiveness Buffer
- `check-in`: Record daily activity
- `use-recovery-day`: Manually apply a recovery day
- `get-streak`: View current streak
- `get-recovery-days`: Check remaining recovery days

### Milestone Celebrations
- `record-milestone`: Log achievement
- `get-milestones`: View all achievements
- `check-milestone-reached`: Verify milestone completion

## Security Considerations

- All user data is stored on-chain
- Principal-based access control
- No admin functions or centralized control
- Immutable once deployed

## Future Enhancements

- Social features (friend streaks)
- Custom milestone definitions
- NFT rewards for achievements
- Multi-habit tracking

## Contributing

Contributions are welcome! Please follow these guidelines:
1. Fork the repository
2. Create a feature branch
3. Write tests for new features
4. Ensure `clarinet check` passes
5. Submit a pull request

## License

MIT License

## Support

For questions or issues, please open a GitHub issue or contact the maintainers.

---

**Built with ❤️ using Clarity and Clarinet**
