# Decentralized Voting System

A transparent and secure voting platform built on Stacks blockchain that enables organizations and communities to conduct tamper-proof elections. Features voter registration, proposal creation, anonymous voting with verifiable results, and multi-signature governance for election administration.

## 🌟 Features

- **Transparent Elections**: All voting processes are recorded on-chain for complete transparency
- **Voter Registration**: Secure voter registration with eligibility verification
- **Anonymous Voting**: Privacy-preserving voting mechanism using commitment-reveal schemes
- **Proposal Management**: Create and manage voting proposals with deadlines
- **Multi-signature Governance**: Admin controls require multiple signatures for security
- **Verifiable Results**: Cryptographically verifiable election results with audit trails
- **Double-voting Prevention**: Robust mechanisms to prevent duplicate votes

## 🏗️ Architecture

The system consists of two main smart contracts:

### Election Manager Contract (`election-manager.clar`)
- Handles election creation and configuration
- Manages voter registration and verification
- Controls voting periods and deadlines
- Tracks proposal submissions
- Enforces voting rules and eligibility requirements
- Implements multi-signature admin controls

### Vote Counter Contract (`vote-counter.clar`)
- Processes anonymous vote submissions
- Implements commitment-reveal voting schemes
- Maintains secure vote tallies with cryptographic verification
- Prevents double voting through nullifier tracking
- Publishes verifiable election results
- Maintains comprehensive audit trails

## 🚀 Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0+
- [Node.js](https://nodejs.org/) v16+
- [Git](https://git-scm.com/)

### Installation

1. Clone the repository:
```bash
git clone https://github.com/debiridominica/decentralized-voting-system.git
cd decentralized-voting-system
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run tests:
```bash
npm test
```

### Local Development

Start a local development environment:

```bash
clarinet console
```

Deploy contracts to devnet:
```bash
clarinet deployments apply --devnet
```

## 📋 Smart Contract Functions

### Election Manager

#### Public Functions
- `create-election(title, description, end-block)` - Create a new election
- `register-voter(voter-address)` - Register an eligible voter
- `submit-proposal(election-id, proposal-title, proposal-description)` - Submit a voting proposal
- `update-election-status(election-id, new-status)` - Update election status (admin only)

#### Read-Only Functions
- `get-election-info(election-id)` - Get election details
- `get-voter-registration(election-id, voter-address)` - Check voter registration status
- `is-election-active(election-id)` - Check if election is currently active

### Vote Counter

#### Public Functions
- `commit-vote(election-id, vote-commitment)` - Submit encrypted vote commitment
- `reveal-vote(election-id, vote, nonce)` - Reveal vote during reveal phase
- `finalize-results(election-id)` - Finalize and publish election results

#### Read-Only Functions
- `get-vote-count(election-id, option)` - Get current vote count for an option
- `get-election-results(election-id)` - Get final election results
- `verify-vote-integrity(election-id)` - Verify election integrity

## 🔒 Security Features

- **Multi-signature Admin Controls**: Critical functions require multiple admin signatures
- **Commitment-Reveal Voting**: Prevents vote buying and coercion
- **Nullifier Tracking**: Prevents double voting attempts
- **Time-locked Phases**: Separate commit and reveal phases for security
- **Cryptographic Verification**: All votes are cryptographically verifiable

## 🧪 Testing

Run the comprehensive test suite:

```bash
# Run all tests
npm test

# Run specific test files
npm test -- election-manager.test.ts
npm test -- vote-counter.test.ts

# Run tests with coverage
npm run test:coverage
```

## 🌐 Deployment

### Testnet Deployment

1. Update your deployment configuration in `settings/Testnet.toml`
2. Deploy to testnet:
```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Update your deployment configuration in `settings/Mainnet.toml`
2. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

## 📖 Usage Examples

### Creating an Election

```clarity
(contract-call? .election-manager create-election 
  u"Community Governance Vote" 
  u"Vote on proposed community improvements" 
  u1000) ;; End block number
```

### Registering a Voter

```clarity
(contract-call? .election-manager register-voter 'SP1ABC123...)
```

### Submitting a Vote

```clarity
;; Commit phase
(contract-call? .vote-counter commit-vote u1 0x12345...)

;; Reveal phase (after commit phase ends)
(contract-call? .vote-counter reveal-vote u1 u0 u12345)
```

## 🤝 Contributing

We welcome contributions! Please see our [Contributing Guidelines](CONTRIBUTING.md) for details.

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- Built with [Clarity](https://clarity-lang.org/) smart contract language
- Powered by [Stacks](https://stacks.co/) blockchain
- Development tooling by [Clarinet](https://github.com/hirosystems/clarinet)

## 📞 Support

- GitHub Issues: [Create an issue](https://github.com/debiridominica/decentralized-voting-system/issues)
- Documentation: [Clarity Language Reference](https://docs.stacks.co/clarity)
- Community: [Stacks Discord](https://discord.gg/stacks)

---

**⚠️ Security Notice**: This project is for educational and development purposes. Always conduct thorough security audits before deploying to mainnet with real value.