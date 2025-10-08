Energy Consumption Auditing Smart Contract
A transparent blockchain-based smart contract for tracking energy consumption, managing utility billing, and ensuring audit transparency on the Stacks blockchain.
Overview
This smart contract provides a decentralized solution for energy meter registration, consumption tracking, and utility billing. It enables transparent energy usage monitoring while maintaining secure payment processing between consumers and utility providers.
Features

Energy Meter Registration: Users can register their energy meters on the blockchain
Consumption Tracking: Authorized providers record consumption readings
Automated Billing: Automatic billing calculation based on consumption and utility rates
Payment Processing: Secure on-chain payment settlement
Authorization System: Role-based access control for utility providers
Audit Trail: Immutable record of all energy consumption and payments
Multi-Meter Support: Users can manage up to 20 meters per account

Contract Components
Data Structures
Energy Meters

Meter ID (unique identifier)
Owner principal
Location and type
Installation date
Active status
Total consumption history
Last reading value

Consumption Readings

Reading ID
Associated meter ID
Reading date (block height)
Consumption in kWh
Recording provider
Billing amount
Payment status
Payment date

Key Functions
Read-Only Functions
clarity(get-meter (meter-id uint))
Retrieves meter details by ID.
clarity(get-reading (reading-id uint))
Retrieves consumption reading details.
clarity(get-utility-rate)
Returns the current utility rate per kWh.
clarity(get-owner-meters (owner principal))
Lists all meters owned by a principal.
clarity(get-monthly-bill (meter-id uint) (month uint) (year uint))
Retrieves monthly billing information.
clarity(is-authorized-provider (provider principal))
Checks if a provider is authorized to record readings.
Public Functions
For Consumers:
clarity(register-meter (location (string-ascii 100)) (meter-type (string-ascii 20)))
Registers a new energy meter. Returns the new meter ID.
clarity(pay-bill (reading-id uint))
Pays a utility bill for a specific reading. Transfers STX to the contract owner.
clarity(toggle-meter-status (meter-id uint))
Activates or deactivates a meter (meter owner only).
For Utility Providers:
clarity(record-reading (meter-id uint) (consumption-kwh uint))
Records a consumption reading for an active meter. Returns reading ID and amount due.
For Contract Owner:
clarity(update-utility-rate (new-rate uint))
Updates the utility rate (in micro-STX per kWh).
clarity(authorize-provider (provider principal))
Authorizes a utility provider to record readings.
clarity(revoke-provider (provider principal))
Revokes provider authorization.
Usage Examples
1. Register an Energy Meter
clarity(contract-call? .energy-audit register-meter "123 Main St, Apt 4B" "residential")
2. Record Consumption (Authorized Provider)
clarity(contract-call? .energy-audit record-reading u1 u150)
;; Records 150 kWh for meter #1
3. Pay a Bill
clarity(contract-call? .energy-audit pay-bill u1)
;; Pays the bill for reading #1
4. Check Your Meters
clarity(contract-call? .energy-audit get-owner-meters tx-sender)
Error Codes

u100 - Owner only operation
u101 - Resource not found
u102 - Unauthorized access
u103 - Resource already exists
u104 - Invalid data provided
u105 - Payment failed
u106 - Bill already paid

Initial Configuration

Default Utility Rate: 50 micro-STX per kWh
Contract Owner: Deployment principal
Maximum Meters per User: 20

Security Features

Authorization Control: Only authorized providers can record readings
Owner Verification: Payment and meter operations require owner authentication
Double Payment Prevention: Bills cannot be paid twice
Active Meter Check: Readings only accepted for active meters
Data Validation: Consumption values must be positive

Benefits

Transparency: All consumption and billing data stored on-chain
Immutability: Historical records cannot be altered
Automation: Automatic billing calculation
Trust: Cryptographic verification of all transactions
Accessibility: Users can audit their consumption anytime
Decentralization: No single point of failure

Deployment
Deploy this contract to the Stacks blockchain using Clarinet or the Stacks CLI:
bashclarinet contract publish energy-audit
Future Enhancements

Time-of-use pricing tiers
Renewable energy credits tracking
Automated payment scheduling
Multi-currency support
Energy efficiency analytics
Dispute resolution mechanism

License
This smart contract is provided as-is for utility management purposes.
Support
For questions or issues, please refer to the Stacks documentation at docs.stacks.coRetryClaude does not have the ability to run the code it generates yet.Claude can make mistakes. Please double-check responses. Sonnet 4.5