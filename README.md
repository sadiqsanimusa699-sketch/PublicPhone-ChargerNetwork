# PublicPhone-ChargerNetwork

A decentralized blockchain-based infrastructure for managing public phone charging stations with a focus on device safety, energy efficiency, and community engagement.

## Overview

PublicPhone-ChargerNetwork is a comprehensive smart contract system built on the Stacks blockchain using Clarity. It provides a trustless, transparent platform for deploying, managing, and incentivizing public phone charging infrastructure while ensuring user device safety and promoting sustainable energy practices.

## Problem Statement

Public phone charging stations are increasingly vital in urban environments, but they face several challenges:

- **Safety Concerns**: Risk of data theft, malware injection, and electrical hazards at unmonitored charging stations
- **Availability Issues**: Difficulty finding available charging ports when needed
- **Sustainability**: Lack of visibility into energy consumption and renewable energy usage
- **Maintenance**: Insufficient incentives for station hosts and maintenance volunteers
- **Trust**: No transparent system to verify station safety and reliability

## Solution

Our blockchain-based solution addresses these challenges through four interconnected smart contracts that create a transparent, incentivized ecosystem for public charging infrastructure.

## Core Features

### 1. Charging Station Registry
- **Location Tracking**: Geographic coordinates and address information for all charging stations
- **Real-time Availability**: Track which ports are in use and which are available
- **Technical Specifications**: Cable types (USB-C, Lightning, Micro-USB), power output (5W, 10W, 15W+)
- **Station Management**: Register new stations, update specifications, and manage operational status

### 2. Device Safety Protocol
- **Electrical Safety Monitoring**: Track voltage stability, current limits, and ground fault protection
- **Data Protection**: Verify data-blocking cables and charge-only configurations
- **Incident Reporting**: Community-driven safety incident reporting and verification
- **Equipment Management**: Coordinate removal and replacement of damaged or compromised equipment

### 3. Energy Usage Tracker
- **Power Consumption Analytics**: Monitor kilowatt-hour usage per station and across the network
- **Renewable Energy Integration**: Track and verify renewable energy sources (solar, wind, grid-green)
- **Optimization Engine**: Data-driven recommendations for optimal station placement
- **Carbon Footprint**: Calculate and display environmental impact metrics

### 4. Connectivity Support Rewards
- **Host Incentives**: Token rewards for property owners providing charging station space
- **Maintenance Volunteers**: Compensation for community members maintaining stations
- **Sustainability Sponsors**: Recognition and benefits for organizations funding renewable energy
- **Usage Rewards**: User loyalty programs and credits for eco-friendly charging behavior

## Smart Contract Architecture

The system consists of four independent smart contracts, each handling a specific domain:

```
charging-station-registry.clar
├── Station registration and metadata
├── Availability management
└── Technical specifications

device-safety-protocol.clar
├── Safety monitoring and alerts
├── Incident reporting and verification
└── Equipment status management

energy-usage-tracker.clar
├── Power consumption tracking
├── Renewable energy verification
└── Placement optimization

connectivity-support-rewards.clar
├── Token distribution logic
├── Reward calculation algorithms
└── Incentive management
```

## Use Cases

### For Cities & Municipalities
- Deploy smart charging infrastructure as a public service
- Monitor usage patterns for urban planning
- Promote sustainable transportation and connectivity
- Reduce electronic waste through proper equipment management

### For Businesses & Property Owners
- Generate passive income by hosting charging stations
- Attract foot traffic to commercial locations
- Demonstrate corporate social responsibility
- Receive verified sustainability credentials

### For Users
- Quickly locate available charging stations
- Charge devices safely without data theft risk
- Earn rewards for using renewable-powered stations
- Contribute to community safety through incident reporting

### For Maintenance Volunteers
- Earn tokens for station upkeep and repairs
- Build reputation through verified maintenance work
- Access training and certification programs
- Connect with local community initiatives

## Technical Stack

- **Blockchain**: Stacks (Bitcoin Layer)
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Token Standard**: SIP-010 Fungible Token (for rewards)
- **Data Types**: Maps for efficient storage, tuples for complex data structures

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts
- Stacks wallet for testnet/mainnet deployment

### Installation

1. Clone the repository:
```bash
git clone https://github.com/sadiqsanimusa699-sketch/PublicPhone-ChargerNetwork.git
cd PublicPhone-ChargerNetwork
```

2. Check contract syntax:
```bash
clarinet check
```

3. Run tests:
```bash
npm test
```

### Deployment

Deploy to Stacks testnet:
```bash
clarinet deploy --testnet
```

Deploy to Stacks mainnet:
```bash
clarinet deploy --mainnet
```

## Contract Interactions

### Register a Charging Station
```clarity
(contract-call? .charging-station-registry register-station
  {
    latitude: 40742051,
    longitude: -73989344,
    address: "Times Square, NYC",
    port-count: u4,
    cable-types: (list "USB-C" "Lightning"),
    power-output: u15
  }
)
```

### Report a Safety Incident
```clarity
(contract-call? .device-safety-protocol report-incident
  station-id
  u2 ;; severity level
  "Exposed wiring detected"
)
```

### Track Energy Usage
```clarity
(contract-call? .energy-usage-tracker log-usage
  station-id
  u350 ;; kilowatt-hours
  "solar" ;; renewable source
)
```

### Claim Rewards
```clarity
(contract-call? .connectivity-support-rewards claim-host-reward
  station-id
)
```

## Governance

The system can incorporate community governance for:
- Safety threshold adjustments
- Reward distribution rates
- New feature proposals
- Station verification standards

## Security Considerations

- All contracts are non-upgradeable by default for maximum decentralization
- Principal-based access control for critical functions
- Input validation on all public functions
- Emergency pause mechanisms for safety-critical operations

## Roadmap

**Phase 1** (Current)
- Core contract development
- Testing and auditing
- Testnet deployment

**Phase 2** (Q1 2026)
- Mainnet launch
- Integration with mapping APIs
- Mobile app development

**Phase 3** (Q2 2026)
- Cross-chain bridge for multi-chain rewards
- IoT sensor integration for real-time monitoring
- Machine learning for optimal placement

**Phase 4** (Q3 2026)
- Governance token launch
- DAO formation
- Global expansion partnerships

## Contributing

We welcome contributions! Please see [CONTRIBUTING.md](CONTRIBUTING.md) for guidelines.

## License

MIT License - see [LICENSE](LICENSE) for details

## Contact

- **GitHub**: [@sadiqsanimusa699-sketch](https://github.com/sadiqsanimusa699-sketch)
- **Project Link**: [https://github.com/sadiqsanimusa699-sketch/PublicPhone-ChargerNetwork](https://github.com/sadiqsanimusa699-sketch/PublicPhone-ChargerNetwork)

## Acknowledgments

- Stacks Foundation for blockchain infrastructure
- Clarity language development team
- Open-source community contributors
- Urban planning experts and sustainability advocates

---

**Built with ❤️ for a more connected and sustainable world**
