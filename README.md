# Disaster Relief Supply Chain Coordination System

A comprehensive blockchain-based system for coordinating disaster relief efforts using Clarity smart contracts on the Stacks blockchain.

## Overview

This system provides a decentralized platform for managing disaster relief operations through five interconnected smart contracts that handle different aspects of emergency response coordination.

## System Components

### 1. Supply Inventory Contract (`supply-inventory.clar`)
- Tracks emergency supplies and their availability
- Manages inventory levels across multiple locations
- Records supply donations and distributions
- Provides real-time availability status

### 2. Distribution Center Contract (`distribution-center.clar`)
- Coordinates distribution center operations
- Manages center capacity and operational status
- Tracks supply routing and logistics
- Handles center registration and management

### 3. Volunteer Coordination Contract (`volunteer-coordination.clar`)
- Manages volunteer registration and verification
- Assigns tasks and tracks completion
- Records volunteer hours and contributions
- Coordinates volunteer deployment across centers

### 4. Beneficiary Verification Contract (`beneficiary-verification.clar`)
- Verifies beneficiary eligibility and identity
- Prevents duplicate aid distribution
- Tracks aid received by each beneficiary
- Manages beneficiary registration process

### 5. Impact Measurement Contract (`impact-measurement.clar`)
- Tracks recovery progress and impact metrics
- Records aid distribution effectiveness
- Measures community recovery indicators
- Generates impact reports and analytics

## Key Features

- **Transparency**: All operations recorded on blockchain for full accountability
- **Efficiency**: Automated coordination reduces manual overhead
- **Security**: Cryptographic verification prevents fraud and duplicate aid
- **Scalability**: Modular design allows system expansion
- **Real-time Tracking**: Live updates on supplies, volunteers, and distribution

## Data Types

### Supply Item
- Supply ID (unique identifier)
- Item type and category
- Quantity available/distributed
- Location and expiration date
- Priority level

### Distribution Center
- Center ID and location coordinates
- Operational capacity and status
- Assigned supplies and volunteers
- Service area coverage

### Volunteer
- Volunteer ID and verification status
- Skills and availability
- Task assignments and completion history
- Hours contributed

### Beneficiary
- Beneficiary ID and verification status
- Household size and needs assessment
- Aid received history
- Location and contact information

### Impact Metrics
- Distribution efficiency rates
- Coverage area statistics
- Recovery progress indicators
- Resource utilization metrics

## Usage Workflow

1. **Setup Phase**
    - Register distribution centers
    - Initialize supply inventory
    - Register and verify volunteers

2. **Emergency Response**
    - Log incoming supply donations
    - Verify and register beneficiaries
    - Assign volunteers to distribution tasks
    - Coordinate supply distribution

3. **Monitoring Phase**
    - Track distribution progress
    - Measure impact and effectiveness
    - Generate reports and analytics
    - Adjust operations based on data

## Security Considerations

- All contracts use principal-based access control
- Critical operations require proper authorization
- Input validation prevents malicious data entry
- Immutable records ensure audit trail integrity

## Testing

The system includes comprehensive tests using Vitest to verify:
- Contract functionality and edge cases
- Data integrity and validation
- Access control and security measures
- Integration between contract components

## Deployment

1. Install dependencies: `npm install`
2. Run tests: `npm test`
3. Deploy contracts using Clarinet: `clarinet deploy`
4. Initialize system with admin functions

## Contributing

This system is designed for disaster relief coordination. Contributions should focus on improving efficiency, security, and usability for emergency response scenarios.
