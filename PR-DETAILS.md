## Overview

This PR introduces the `tax-manager` smart contract, a comprehensive solution for freelancers to manage their tax obligations on the blockchain. The contract provides automated tracking of income, expenses, quarterly tax calculations, and compliance monitoring.

## Features Implemented

### Core Functionality

**Freelancer Registration**
- Register with estimated tax rate (1-50%)
- Automatic profile initialization
- Account activation status

**Income Tracking**
- Record income with source and category
- Automatic total income aggregation
- Tax year association
- Unique income ID generation

**Expense Management**
- Log expenses with detailed categorization
- Deductible vs non-deductible tracking
- Automatic expense aggregation for deductibles
- Comprehensive expense descriptions

**Quarterly Tax Calculations**
- Calculate estimated quarterly payments (Q1-Q4)
- Based on net income and tax rate
- Store payment obligations
- Track payment deadlines by quarter

**Payment Processing**
- Record quarterly tax payments
- Verify payment sufficiency
- Prevent duplicate payments
- Maintain payment history

### Read-Only Functions

- `get-total-income`: Retrieve total income for a tax year
- `get-total-expenses`: Get total deductible expenses
- `get-net-income`: Calculate net taxable income
- `get-freelancer-info`: Access user profile
- `get-income-record`: Fetch specific income entry
- `get-expense-record`: Retrieve specific expense entry
- `get-quarterly-payment`: Check payment status
- `generate-tax-summary`: Comprehensive tax overview
- `check-compliance`: Verify quarterly payment compliance
- `get-counters`: View transaction counters

### Administrative Functions

- `update-tax-rate`: Modify estimated tax rate
- `deactivate-account`: Disable account access

## Technical Details

### Contract Statistics
- **Lines of Code**: 367
- **Public Functions**: 8
- **Read-Only Functions**: 10
- **Error Codes**: 9
- **Data Maps**: 4

### Data Structures

**Freelancer Profile**
```clarity
{
    tax-rate: uint,
    registration-block: uint,
    total-income: uint,
    total-expenses: uint,
    active: bool
}
```

**Income Record**
```clarity
{
    amount: uint,
    source: (string-ascii 50),
    category: (string-ascii 30),
    block-height: uint,
    tax-year: uint
}
```

**Expense Record**
```clarity
{
    amount: uint,
    category: (string-ascii 30),
    description: (string-ascii 100),
    deductible: bool,
    block-height: uint,
    tax-year: uint
}
```

**Quarterly Payment**
```clarity
{
    estimated-amount: uint,
    paid-amount: uint,
    payment-block: uint,
    is-paid: bool
}
```

### Security Features

- Authorization checks for all state-changing operations
- Amount validation to prevent zero or negative entries
- Tax rate bounds (1-50%)
- Quarter validation (1-4)
- Year validation (≥2024)
- Double-payment prevention
- Minimum payment enforcement
- Account activation status verification

### Tax Calculation Logic

The contract calculates taxes using:
1. Net income = Total income - Deductible expenses
2. Annual tax = Net income × Tax rate / 100
3. Quarterly tax = Annual tax / 4

### Error Handling

- `ERR-UNAUTHORIZED (u1000)`: Unauthorized access
- `ERR-INVALID-AMOUNT (u1001)`: Invalid amount value
- `ERR-INVALID-QUARTER (u1002)`: Quarter not 1-4
- `ERR-ALREADY-REGISTERED (u1003)`: User already registered
- `ERR-NOT-REGISTERED (u1004)`: User not found
- `ERR-INVALID-TAX-RATE (u1005)`: Tax rate out of range
- `ERR-PAYMENT-ALREADY-MADE (u1006)`: Duplicate payment
- `ERR-INSUFFICIENT-PAYMENT (u1007)`: Payment too low
- `ERR-INVALID-YEAR (u1008)`: Invalid tax year

## Testing Considerations

The contract should be tested for:
- Freelancer registration flows
- Income and expense recording accuracy
- Quarterly tax calculation correctness
- Payment processing logic
- Compliance checking across multiple quarters
- Edge cases (zero balances, maximum values)
- Authorization and access control
- Error condition handling

## Usage Example

```clarity
;; Register as freelancer with 25% tax rate
(contract-call? .tax-manager register-freelancer u25)

;; Record $5000 income
(contract-call? .tax-manager record-income u5000 "Client A" "Consulting")

;; Record $500 deductible expense
(contract-call? .tax-manager record-expense u500 "Software" "Adobe CC" true)

;; Calculate Q1 2025 taxes
(contract-call? .tax-manager calculate-quarterly-tax u1 u2025)

;; Make Q1 payment
(contract-call? .tax-manager make-quarterly-payment u1 u2025 u281)

;; Generate tax summary
(contract-call? .tax-manager generate-tax-summary tx-sender)

;; Check compliance status
(contract-call? .tax-manager check-compliance tx-sender u2025)
```

## Deployment Notes

- Contract passes `clarinet check` with minor warnings about unchecked string inputs (acceptable for user-provided text)
- No external dependencies or trait requirements
- Gas-efficient data structures
- Suitable for testnet and mainnet deployment

## Future Enhancements

- Multi-year tax comparison analytics
- Automatic deadline notifications
- Integration with external tax form generators
- State tax calculation support
- Audit trail export functionality
- Tax bracket optimization suggestions
