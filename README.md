
## Overview

The Tourism Rewards Platform creates a trustless ecosystem where:
- Travelers book tourism services directly on-chain
- Service providers list their accommodations and experiences
- Verified stays automatically trigger loyalty token rewards
- Tokens can be redeemed for discounts on future bookings
- All transactions are transparent and immutable

## Core Features

### Booking Management
- List accommodations with pricing, capacity, and availability
- Book stays with automatic payment handling
- Check-in and check-out verification
- Cancellation policies with refund mechanics

### Loyalty Rewards System
- Earn tokens upon completing verified stays
- Token accumulation based on booking value
- Redemption mechanism for discounts
- Provider incentives for high-quality service

### Service Provider Tools
- Register as verified provider
- Manage multiple listings
- Set dynamic pricing
- Track earnings and bookings

### Traveler Features
- Browse available accommodations
- Make secure bookings with STX payments
- Track loyalty token balance
- Redeem rewards for future stays

## Smart Contract Architecture

The system uses a single, comprehensive contract that manages:
- User registrations (travelers and providers)
- Accommodation listings and metadata
- Booking lifecycle (creation, confirmation, completion)
- Loyalty token distribution and redemption
- Payment processing and escrow

## Technical Specifications

- **Language**: Clarity
- **Blockchain**: Stacks
- **Token Standard**: Internal loyalty tokens
- **Payment Currency**: STX (microSTX)

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing

### Installation

```bash
clarinet check
clarinet test
```

### Usage Examples

1. **Register as Provider**
   - Call `register-provider` with business details
   
2. **List Accommodation**
   - Use `create-listing` with location, pricing, capacity
   
3. **Book a Stay**
   - Call `create-booking` with listing ID and dates
   
4. **Complete Stay & Earn Rewards**
   - Provider confirms check-in and check-out
   - Loyalty tokens auto-credited to traveler

5. **Redeem Rewards**
   - Apply tokens as discount on next booking

## Security Features

- Escrow system for payment protection
- Multi-step verification for stay completion
- Provider reputation tracking
- Emergency cancellation mechanisms
- Immutable booking records

## Future Enhancements

- Multi-currency support
- Rating and review system
- Dynamic reward multipliers
- Seasonal pricing automation
- Integration with external verification oracles

## License

MIT License

## Support

For questions or issues, please refer to the documentation in the `/docs` directory.
