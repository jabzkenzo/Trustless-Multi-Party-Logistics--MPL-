# 🚛 Trustless Multi-Party Logistics (MPL)

A smart contract system for managing trustless escrow payments across multiple logistics parties in shipping operations.

## 📋 Overview

This Clarity smart contract enables **automatic payment release** based on verifiable milestones in multi-party logistics operations. Perfect for shipments involving shippers, truckers, freight companies, and warehouses.

## 🌟 Features

- **🔒 Trustless Escrow**: Funds held securely until milestones are completed
- **📍 GPS Tracking**: Location verification for milestone completion  
- **💰 Automatic Payments**: Instant payment release upon milestone verification
- **🚨 Emergency Controls**: Shipper can halt and recover funds if needed
- **👥 Multi-Party Support**: Shipper, Trucker, Freight Company, Warehouse
- **📊 Real-time Tracking**: Monitor shipment progress and location

## 🎯 How It Works

### Parties Involved
1. **🏭 Shipper** - Initiates shipment and provides funding
2. **🚚 Trucker** - Handles ground transportation  
3. **🚢 Freight Company** - Manages sea/air freight
4. **🏪 Warehouse** - Final delivery and storage

### Payment Milestones
1. **📦 Pickup** - Goods collected from shipper
2. **🚛 Loaded on Truck** - Cargo secured for transport
3. **🏃 Port Arrival** - Truck reaches shipping port
4. **⚓ Ship Loaded** - Cargo loaded onto vessel
5. **🛳️ Ship Departed** - Vessel leaves port
6. **🏝️ Destination Port** - Vessel arrives at destination
7. **📥 Warehouse Received** - Goods received at warehouse
8. **✅ Delivered** - Final delivery completed

## 🚀 Usage

### Creating a New Shipment

```clarity
(contract-call? .trustless-multi-party-logistics create-shipment
  'ST1TRUCKER123...     ;; trucker address
  'ST1FREIGHT456...     ;; freight company address  
  'ST1WAREHOUSE789...   ;; warehouse address
  u1000000             ;; pickup payment (µSTX)
  u2000000             ;; truck loading payment
  u1500000             ;; port arrival payment
  u3000000             ;; ship loading payment
  u2500000             ;; ship departure payment
  u2000000             ;; destination port payment
  u1500000             ;; warehouse received payment
  u4500000             ;; final delivery payment
)
```

### Completing Milestones

```clarity
(contract-call? .trustless-multi-party-logistics complete-milestone
  u1              ;; shipment ID
  u2              ;; milestone (LOADED_TRUCK)
  40750000        ;; latitude (GPS coordinates)
  -73980000       ;; longitude
)
```

### Emergency Controls

```clarity
;; Halt shipment (shipper only)
(contract-call? .trustless-multi-party-logistics emergency-halt u1)

;; Release remaining funds (shipper only, after halt)
(contract-call? .trustless-multi-party-logistics emergency-release u1)
```

### Updating GPS Location

```clarity
(contract-call? .trustless-multi-party-logistics update-gps-location
  u1              ;; shipment ID
  40750000        ;; new latitude
  -73980000       ;; new longitude
)
```

## 🔍 Read-Only Functions

### Get Shipment Details
```clarity
(contract-call? .trustless-multi-party-logistics get-shipment u1)
```

### Check Current Balance
```clarity
(contract-call? .trustless-multi-party-logistics get-shipment-balance u1)
```

### Get GPS Location
```clarity
(contract-call? .trustless-multi-party-logistics get-gps-location u1)
```

### Check Completion Status
```clarity
(contract-call? .trustless-multi-party-logistics is-shipment-completed u1)
```

## 💡 Example Workflow

1. **🏭 Shipper creates shipment** with all party addresses and milestone payments
2. **📦 Shipper confirms pickup** → First payment released to shipper
3. **🚚 Trucker loads cargo** → Payment released to trucker  
4. **🚛 Trucker reaches port** → Additional payment to trucker
5. **🚢 Freight company loads ship** → Payment to freight company
6. **⚓ Ship departs** → Additional freight payment
7. **🏝️ Ship arrives at destination** → Final freight payment
8. **🏪 Warehouse receives goods** → Payment to warehouse
9. **✅ Final delivery** → Remaining payment to warehouse

## 🛡️ Security Features

- **Authorization Checks**: Only authorized parties can complete their milestones
- **Sequential Milestones**: Milestones must be completed in order
- **Emergency Halt**: Shipper can stop shipment and recover funds
- **GPS Verification**: Location tracking for milestone validation
- **Duplicate Protection**: Prevents double-completion of milestones

## 🏗️ Development

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet)
- Stacks Wallet for testing

### Testing
```bash
clarinet check
clarinet test
```

### Deployment
```bash
clarinet deploy --testnet
```

## 📄 Error Codes

| Code | Error | Description |
|------|-------|-------------|
| 100 | NOT_AUTHORIZED | Caller not authorized for action |
| 101 | SHIPMENT_NOT_FOUND | Shipment ID doesn't exist |
| 102 | INSUFFICIENT_FUNDS | Not enough funds provided |
| 103 | INVALID_MILESTONE | Invalid milestone number |
| 104 | ALREADY_COMPLETED | Milestone already completed |
| 105 | INVALID_PARTY | Invalid party type |
| 106 | MILESTONE_NOT_READY | Previous milestone not completed |
| 107 | EMERGENCY_ACTIVE | Shipment in emergency halt |

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## 📜 License

This project is licensed under the MIT License.

## 🔗 Links

- [Stacks Documentation](https://docs.stacks.co/)
- [Clarity Language Reference](https://docs.stacks.co/clarity/)
- [Clarinet Documentation](https://github.com/hirosystems/clarinet)

---

Built with ❤️ for trustless logistics operations on Stacks blockchain
