# 🏥 Health Data Consent Registry

A blockchain-based smart contract system that empowers patients to control and manage access to their health records through transparent, secure consent management.

## 🌟 Features

- 👤 **Patient Registration**: Secure patient profile management
- 🏥 **Healthcare Provider Verification**: Verified provider network
- 📋 **Consent Management**: Grant, revoke, and extend access permissions
- 🔍 **Access Tracking**: Complete audit trail of data access
- ⏰ **Time-based Permissions**: Automatic consent expiration
- 🔒 **Secure Access Control**: Blockchain-enforced permissions

## 🚀 Getting Started

### Prerequisites

- Clarinet CLI installed
- Stacks wallet for testing

### Installation

```bash
clarinet new health-consent-registry
cd health-consent-registry
```

Copy the contract code into `contracts/health-consent-registry.clar`

### Testing

```bash
clarinet console
```

## 📖 Usage Guide

### For Patients 👨‍⚕️

#### 1. Register as a Patient
```clarity
(contract-call? .health-consent-registry register-patient "John Doe" "john@email.com" "+1234567890")
```

#### 2. Grant Consent to Healthcare Provider
```clarity
(contract-call? .health-consent-registry grant-consent 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 "blood-test" u1000 "Annual checkup")
```

#### 3. Revoke Consent
```clarity
(contract-call? .health-consent-registry revoke-consent 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 "blood-test")
```

#### 4. Extend Consent Duration
```clarity
(contract-call? .health-consent-registry extend-consent 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 "blood-test" u500)
```

### For Healthcare Providers 🏥

#### 1. Register as Healthcare Provider
```clarity
(contract-call? .health-consent-registry register-healthcare-provider "City Hospital" "LIC123456" "Cardiology")
```

#### 2. Access Patient Health Records
```clarity
(contract-call? .health-consent-registry access-health-record 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 "blood-test" "Treatment planning")
```

### Read-Only Functions 📊

#### Check Consent Status
```clarity
(contract-call? .health-consent-registry get-consent-status 'PATIENT_ADDRESS 'PROVIDER_ADDRESS "record-type")
```

#### Verify Consent Validity
```clarity
(contract-call? .health-consent-registry is-consent-valid 'PATIENT_ADDRESS 'PROVIDER_ADDRESS "record-type")
```

#### Get Access Logs
```clarity
(contract-call? .health-consent-registry get-access-log u1)
```

## 🔧 Contract Functions

### Public Functions
- `register-patient` - Register a new patient
- `register-healthcare-provider` - Register a healthcare provider
- `verify-healthcare-provider` - Verify provider (owner only)
- `grant-consent` - Grant access permission
- `revoke-consent` - Revoke access permission
- `extend-consent` - Extend consent duration
- `access-health-record` - Access patient records (providers only)

### Read-Only Functions
- `get-patient-info` - Get patient details
- `get-provider-info` - Get provider details
- `get-consent-status` - Check consent information
- `is-consent-valid` - Validate active consent
- `get-access-log` - Retrieve access history

## 🛡️ Security Features

- ✅ **Identity Verification**: Only verified providers can access records
- ✅ **Time-bound Access**: Automatic consent expiration
- ✅ **Audit Trail**: Complete access logging
- ✅ **Patient Control**: Patients maintain full control over their data
- ✅ **Revocation Rights**: Instant consent revocation capability

## 📋 Record Types

Common health record types supported:
- `blood-test`
- `x-ray`
- `mri-scan`
- `prescription`
- `medical-history`
- `lab-results`
- `diagnosis`

## 🔍 Error Codes

- `u100` - Unauthorized access
- `u101` - Record not found
- `u102` - Record already exists
- `u103` - Invalid duration
- `u104` - Consent expired
- `u105` - Invalid patient

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch
3. Commit your changes
4. Push to the branch
5. Create a Pull Request

## 📄 License

This project is licensed under the MIT License.

## 🆘 Support

For support and questions, please open an issue in the repository.

---

*Empowering patients with blockchain-based health data control* 🚀
```

**Git Commit Message:**
```
feat: implement health data consent registry MVP with patient control and provider verification
```

**GitHub Pull Request Title:**
```
🏥 Add Health Data Consent Registry MVP - Blockchain-based Patient Data Control
```

**GitHub Pull Request Description:**
```
## 🎯 Overview
This PR introduces a comprehensive Health Data Consent Registry smart contract that enables patients to control access to their health records through blockchain technology.

## ✨ What's Added
- **Patient Registration System** - Secure patient profile management
- **Healthcare Provider Network** - Verified provider registration and verification
- **Consent Management** - Grant, revoke, and extend data access permissions
- **Access Control** - Time-bound, purpose-specific data access
- **Audit Trail** - Complete logging of all data access events
- **Security Features** - Multi-layer authorization and validation

## 🔧 Key Features
- Time-based consent expiration
- Granular record type permissions
- Real-time consent revocation
- Provider verification system
- Comprehensive access logging
- Patient-controlled data sovereignty

## 📋 Contract Functions
- 7 public functions for core operations
- 8 read-only functions for data queries
- Robust error handling with descriptive codes
- Clean, minimal implementation focused on MVP functionality

## 🧪 Testing
Ready for Clarinet testing with comprehensive function coverage and realistic healthcare use cases.

This implementation provides a solid foundation for blockchain-based health data management while maintaining simplicity and security.
