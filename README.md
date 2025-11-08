# Sleep-Hygiene-Blue-Light-Justifier

> Proves that watching 'one more episode' helps circadian research.

## Overview

The Sleep-Hygiene-Blue-Light-Justifier is a blockchain-based smart contract system built on the Stacks blockchain using Clarity. This project provides a decentralized solution for tracking and managing sleep hygiene behaviors, specifically focusing on the humorous yet relatable struggle between maintaining healthy sleep patterns and modern digital habits.

## Project Description

This system consists of two interconnected smart contracts that work together to gamify and track sleep-related behaviors:

### Contracts

#### 1. melatonin-maybe-later
A smart contract that manages melatonin reminder scheduling with a twist—it sets reminders to take melatonin exactly 10 minutes after it would have been most effective. This contract features:
- Reminder creation and management
- Time-based scheduling logic
- User-specific reminder tracking
- Reminder status monitoring

#### 2. doomscroll-latency-smoother
A contract designed to reduce the guilt ping spikes when social media platforms warn about excessive scrolling time. This contract provides:
- Scroll session tracking
- Guilt metric calculation and smoothing
- Session duration monitoring
- User behavior analytics

## Architecture

### Technology Stack
- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Version Control**: Git

### Key Features
- Decentralized reminder management
- Transparent behavior tracking
- Immutable record keeping
- User privacy through blockchain addresses
- Gas-efficient operations

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Git

### Installation

```bash
# Clone the repository
git clone https://github.com/musaibrahim52467-maker/Sleep-Hygiene-Blue-Light-Justifier.git

# Navigate to project directory
cd Sleep-Hygiene-Blue-Light-Justifier

# Install dependencies
npm install
```

### Development

```bash
# Check contract syntax
clarinet check

# Run tests
clarinet test

# Open Clarinet console
clarinet console
```

## Contract Details

### melatonin-maybe-later

**Purpose**: Manages delayed melatonin reminders with humor-driven timing logic.

**Key Functions**:
- `create-reminder`: Schedule a new melatonin reminder
- `check-reminder-status`: View reminder status
- `update-reminder`: Modify existing reminders
- `delete-reminder`: Remove scheduled reminders

### doomscroll-latency-smoother

**Purpose**: Tracks and smooths out guilt metrics associated with extended scrolling sessions.

**Key Functions**:
- `start-session`: Begin tracking a scroll session
- `end-session`: Complete and record session data
- `calculate-guilt-metric`: Compute guilt levels based on duration
- `get-smoothed-guilt`: Retrieve adjusted guilt readings

## Use Cases

1. **Personal Sleep Tracking**: Monitor your own sleep hygiene habits on-chain
2. **Research Data**: Aggregate anonymous sleep behavior data for research
3. **Gamification**: Turn sleep habits into blockchain-based achievements
4. **Accountability**: Transparent tracking with peer accountability features

## Testing

The project includes comprehensive test suites for both contracts:

```bash
# Run all tests
clarinet test

# Run specific contract tests
clarinet test tests/melatonin-maybe-later_test.ts
clarinet test tests/doomscroll-latency-smoother_test.ts
```

## Deployment

### Testnet Deployment

```bash
# Deploy to testnet
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

```bash
# Deploy to mainnet
clarinet deployments generate --mainnet
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

## Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## Security Considerations

- All contracts have been checked with `clarinet check`
- Input validation on all public functions
- Proper access controls for user-specific data
- Gas optimization for efficient execution

## License

MIT License - feel free to use this project for your own sleep hygiene tracking needs!

## Acknowledgments

- Built with Clarinet by Hiro
- Inspired by the universal struggle with sleep hygiene
- Dedicated to night owls everywhere

## Contact

For questions, issues, or suggestions, please open an issue on GitHub or reach out to the maintainer.

---

*Remember: This is a humorous project, but good sleep hygiene is no joke! Please consult healthcare professionals for actual sleep advice.*
