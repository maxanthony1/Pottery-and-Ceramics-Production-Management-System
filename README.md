# Pottery and Ceramics Production Management System

A comprehensive blockchain-based system for managing pottery and ceramics production workflows using Clarity smart contracts.

## Overview

This system provides a decentralized platform for pottery studios and ceramic artists to manage their entire production lifecycle, from kiln scheduling to gallery sales. Built on the Stacks blockchain using Clarity smart contracts.

## Core Features

### 1. Kiln Management (`kiln-manager.clar`)
- Schedule kiln firing sessions with temperature profiles
- Monitor firing progress and temperature logs
- Track kiln capacity and availability
- Manage firing costs and energy consumption

### 2. Glaze Formulation (`glaze-formulation.clar`)
- Store and version glaze recipes and formulations
- Document firing techniques and temperature requirements
- Share formulations with other artists (with permissions)
- Track glaze inventory and material costs

### 3. Order Management (`order-manager.clar`)
- Handle custom pottery orders with transparent pricing
- Track order status from creation to completion
- Manage customer communications and specifications
- Calculate pricing based on materials, time, and complexity

### 4. Artist Collaboration (`artist-collaboration.clar`)
- Enable technique sharing between artists
- Manage collaborative projects and revenue sharing
- Track artist contributions and skill development
- Facilitate mentorship and learning programs

### 5. Gallery Sales (`gallery-sales.clar`)
- Coordinate with galleries for representation
- Track sales, commissions, and revenue distribution
- Manage exhibition schedules and artwork placement
- Handle consignment agreements and payments

## Smart Contract Architecture

Each contract operates independently without cross-contract calls, ensuring modularity and security. The system uses native Clarity data types and functions throughout.

### Data Types
- `uint`: For IDs, quantities, temperatures, and prices
- `principal`: For user addresses and contract ownership
- `(string-ascii)`: For names, descriptions, and metadata
- `(optional)`: For nullable values and safe data retrieval
- `(response)`: For error handling and transaction results

### Error Handling
All contracts implement comprehensive error codes for different failure scenarios:
- `ERR-NOT-AUTHORIZED`: Unauthorized access attempts
- `ERR-NOT-FOUND`: Resource doesn't exist
- `ERR-INVALID-INPUT`: Invalid parameters provided
- `ERR-ALREADY-EXISTS`: Duplicate resource creation
- `ERR-INSUFFICIENT-FUNDS`: Payment-related failures

## Installation and Setup

### Prerequisites
- Clarinet CLI installed
- Node.js and npm for testing
- Stacks wallet for contract deployment

### Local Development
\`\`\`bash
# Clone the repository
git clone <repository-url>
cd pottery-ceramics-system

# Install dependencies
npm install

# Run tests
npm test

# Start local Clarinet console
clarinet console
\`\`\`

### Testing
The system includes comprehensive tests using Vitest:
\`\`\`bash
npm run test:kiln
npm run test:glaze
npm run test:orders
npm run test:collaboration
npm run test:gallery
\`\`\`

## Usage Examples

### Scheduling a Kiln Firing
```clarity
(contract-call? .kiln-manager schedule-firing 
  u1200 ;; temperature in celsius
  u8    ;; duration in hours
  "Bisque firing for earthenware pieces")
