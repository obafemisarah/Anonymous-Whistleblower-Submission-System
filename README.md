# Anonymous Whistleblower Submission System

A secure, blockchain-based platform for anonymous reporting with evidence management and automated rewards built on the Stacks blockchain using Clarity smart contracts.

## 🎯 Overview

This smart contract enables individuals to submit whistleblower reports anonymously while maintaining the ability to claim rewards if their reports are verified. The system protects whistleblower identities while ensuring accountability and proper investigation workflows.

## ✨ Key Features

### 🔐 Complete Anonymity
- Reports submitted using anonymous IDs (32-byte buffers)
- No personal information stored on-chain
- Secure claim keys for reward collection
- Privacy-preserving reward distribution

### 💰 Severity-Based Rewards
- **Critical**: 10 STX (10,000,000 micro-STX)
- **High**: 5 STX (5,000,000 micro-STX)
- **Medium**: 2 STX (2,000,000 micro-STX)
- **Low**: 1 STX (1,000,000 micro-STX)

### 📊 Case Management
- Six-stage status workflow:
  - `Submitted` → `Under Review` → `Investigating` → `Verified` → `Resolved/Dismissed`
- Admin-controlled investigator assignments
- Comprehensive case tracking and metadata
- Resolution notes for transparency

### 👥 Role-Based Access Control
- **Contract Owner**: Initial admin with full privileges
- **Admins**: Manage investigators, verify reports, update status
- **Investigators**: Assigned to cases, tracked performance metrics
- **Anonymous Reporters**: Submit reports and claim rewards

## 🚀 Getting Started

### Prerequisites
- Stacks wallet (Hiro Wallet or Leather)
- STX tokens for transaction fees
- Clarity CLI for local testing (optional)

### Deployment

1. Deploy the contract to Stacks blockchain
2. Initialize the contract:
```clarity
(contract-call? .whistleblower-system initialize)
```

3. Fund the reward pool:
```clarity
(contract-call? .whistleblower-system fund-reward-pool u50000000) ;; 50 STX
```

## 📖 Usage Guide

### For Whistleblowers

#### 1. Submit a Report
```clarity
(contract-call? .whistleblower-system submit-report
    0x1234...  ;; anonymous-id (32 bytes)
    "financial-fraud"  ;; category
    u4  ;; severity (CRITICAL)
    0xabcd...  ;; evidence-hash (64 bytes)
    0x9876...  ;; claim-key (32 bytes)
)
```

**Important**: Save your `anonymous-id` and `claim-key` securely - you'll need them to claim rewards!

#### 2. Claim Your Reward
Once your report is verified:
```clarity
(contract-call? .whistleblower-system claim-reward
    u1  ;; report-id
    0x9876...  ;; claim-key
)
```

### For Administrators

#### 1. Add New Admins
```clarity
(contract-call? .whistleblower-system add-admin 'ST1ADMIN...)
```

#### 2. Assign Investigator
```clarity
(contract-call? .whistleblower-system assign-investigator
    u1  ;; report-id
    'ST1INVESTIGATOR...
)
```

#### 3. Update Case Status
```clarity
(contract-call? .whistleblower-system update-status
    u1  ;; report-id
    u3  ;; STATUS_INVESTIGATING
)
```

#### 4. Verify Report
```clarity
(contract-call? .whistleblower-system verify-report
    u1  ;; report-id
    u"Investigation confirmed fraud. Evidence authenticated."
)
```

## 📚 Read-Only Functions

### Check Report Details
```clarity
(contract-call? .whistleblower-system get-report u1)
```

### Get Contract Statistics
```clarity
(contract-call? .whistleblower-system get-contract-stats)
```

Returns:
- Total reports submitted
- Total rewards paid
- Current reward pool balance
- Number of admins

### Get Category Statistics
```clarity
(contract-call? .whistleblower-system get-category-stats "financial-fraud")
```

### Check Investigator Performance
```clarity
(contract-call? .whistleblower-system get-investigator-stats 'ST1INVESTIGATOR...)
```

## 🔒 Security Features

1. **Input Validation**: All user inputs are validated before processing
2. **Authorization Checks**: Role-based access control on sensitive functions
3. **Status Validation**: Prevents invalid status transitions
4. **Duplicate Prevention**: Blocks duplicate anonymous IDs
5. **Secure Rewards**: Claim keys prevent unauthorized reward collection
6. **Fund Security**: Checks pool balance before reward distribution

## ⚠️ Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR_UNAUTHORIZED | Caller lacks required permissions |
| u101 | ERR_NOT_FOUND | Report or data not found |
| u102 | ERR_INVALID_STATUS | Invalid status transition |
| u103 | ERR_ALREADY_EXISTS | Duplicate submission detected |
| u104 | ERR_INVALID_CATEGORY | Invalid category provided |
| u105 | ERR_ALREADY_VERIFIED | Report already verified/claimed |
| u106 | ERR_INSUFFICIENT_FUNDS | Reward pool lacks sufficient funds |
| u107 | ERR_INVALID_SEVERITY | Invalid severity level |
| u108 | ERR_CASE_CLOSED | Operation on closed case |
| u109 | ERR_INVALID_AMOUNT | Invalid amount specified |
| u110 | ERR_INVALID_INPUT | Invalid input data |

## 🎯 Use Cases

- **Corporate Fraud**: Report financial misconduct anonymously
- **Environmental Violations**: Submit evidence of environmental crimes
- **Safety Violations**: Report workplace safety issues
- **Data Breaches**: Alert organizations to security vulnerabilities
- **Regulatory Compliance**: Report regulatory violations
- **Ethical Violations**: Submit evidence of ethical misconduct

## 📈 Analytics & Tracking

The contract provides comprehensive analytics:
- **Per-Category Stats**: Track reports and rewards by category
- **Investigator Metrics**: Monitor case loads and resolution rates
- **Contract Stats**: Overall platform performance
- **Report Metadata**: Update history and verification details

## 🛠️ Development

### Testing
```bash
clarinet test
```

### Check Contract
```bash
clarinet check
```

### Console Testing
```bash
clarinet console
```

## 📝 Best Practices

1. **For Reporters**:
   - Use strong, unique anonymous IDs
   - Store claim keys securely offline
   - Provide detailed, verifiable evidence hashes
   - Choose appropriate severity levels

2. **For Administrators**:
   - Fund the reward pool adequately
   - Assign investigators promptly
   - Document resolution notes thoroughly
   - Verify reports only with solid evidence

3. **For Investigators**:
   - Track cases diligently
   - Maintain confidentiality
   - Document findings comprehensively

## 🤝 Contributing

This is a production-ready smart contract. For modifications:
1. Test thoroughly with Clarinet
2. Validate all edge cases
3. Ensure backward compatibility
4. Update documentation
