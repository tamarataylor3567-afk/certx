## Overview

CertX is a tamper-proof academic credential verification system built on the Stacks blockchain using Clarity smart contracts. The system enables educational institutions to issue verifiable certificates that cannot be forged or altered, while allowing employers and other institutions to easily verify the authenticity of academic credentials.

## Features

### Core Functionality
- **Certificate Issuance**: Authorized institutions can issue digital certificates with comprehensive metadata
- **Certificate Verification**: Anyone can verify the authenticity of a certificate using its unique ID
- **Certificate Revocation**: Institutions can revoke certificates if necessary (e.g., fraud detected)
- **Institution Management**: Contract owner can add/remove authorized issuing institutions
- **Student Records**: Track all certificates issued to a specific student
- **Institution Records**: Track all certificates issued by a specific institution
- **Certificate Updates**: Institutions can update certificate metadata (while maintaining immutability of core data)

### Security Features
- Only authorized institutions can issue certificates
- Only the issuing institution can revoke their own certificates
- Owner-only functions for institution management
- Comprehensive validation and error handling
- Immutable certificate storage on blockchain

## Smart Contract Structure

### Data Structures

1. **Certificates**: Core certificate data including student info, degree details, and issuance date
2. **Institutions**: Authorized institutions with name and verification status
3. **Certificate Status**: Active/revoked status tracking
4. **Indexes**: Efficient lookups for student and institution records

### Key Functions

#### Public Functions
- `issue-certificate`: Issue a new academic certificate
- `revoke-certificate`: Revoke an existing certificate
- `verify-certificate`: Check if a certificate is valid and active
- `update-certificate-metadata`: Update certificate information
- `add-institution`: Register a new authorized institution
- `remove-institution`: Remove an institution's authorization

#### Read-Only Functions
- `get-certificate`: Retrieve full certificate details
- `get-institution`: Get institution information
- `is-certificate-valid`: Check certificate validity
- `get-student-certificates`: List all certificates for a student
- `get-institution-certificates`: List all certificates from an institution
- `get-certificate-count`: Get total certificates issued

## Usage

### For Educational Institutions

1. Get authorized by the contract owner
2. Issue certificates for graduates:
```clarity
(contract-call? .certx issue-certificate 
  tx-sender 
  u12345 
  "Bachelor of Science" 
  "Computer Science" 
  "Harvard University" 
  u20230515)
```

### For Verification

Employers or other parties can verify certificates:
```clarity
(contract-call? .certx verify-certificate u1)
```

### For Students

Students can check their certificates:
```clarity
(contract-call? .certx get-student-certificates 'ST1STUDENT...)
```

## Project Structure

```
certx/
├── contracts/
│   └── certx.clar          # Main certificate verification contract
├── tests/
│   └── certx_test.ts       # Test suite
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/
│   ├── pr-description.md
│   ├── pr-title.txt
│   └── commit-message.txt
├── Clarinet.toml
├── package.json
└── README.md
```

## Development

### Prerequisites
- Clarinet CLI installed
- Node.js for running tests

### Commands

Check contract syntax:
```bash
clarinet check
```

Run tests:
```bash
clarinet test
```

## Error Codes

- `u100`: Unauthorized - caller not authorized for action
- `u101`: Certificate not found
- `u102`: Certificate already exists
- `u103`: Institution not found
- `u104`: Institution not authorized
- `u105`: Certificate already revoked
- `u106`: Invalid certificate data
- `u107`: Cannot revoke certificate (not issuer)

## License

MIT License

## Contributing

Contributions are welcome! Please ensure all tests pass before submitting pull requests.
