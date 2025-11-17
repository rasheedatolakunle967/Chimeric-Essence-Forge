# Chimeric Essence Forge Smart Contract

## Overview

The Chimeric Essence Forge is a sophisticated Clarity smart contract that enables the creation and management of over-collateralized synthetic assets (ethereal essences) on the Stacks blockchain. Users can mint synthetic assets by locking STX as collateral (tether), with automated liquidation mechanisms to maintain system solvency.

## Core Concepts

### Ethereal Essences
Synthetic assets that represent real-world or abstract values. Each essence has:
- **Designation**: Full name (up to 32 characters)
- **Rune**: Symbol/ticker (up to 10 characters)
- **Valuation**: Current price provided by sanctioned augurs (oracles)
- **Aggregate Circulation**: Total minted supply

### Tether (Collateral)
STX tokens locked to back the minted ethereal essences. The system requires minimum collateralization to ensure solvency.

### Custodian Nexus (Position)
A user's active position containing:
- Locked tether amount (STX)
- Minted ethereal essence amount
- Last update timestamp

## Key Features

### 1. Collateralization Requirements
- **Minimum Tether Proportion**: 150% (users must lock $1.50 worth of STX for every $1.00 of minted essence)
- **Dissolution Boundary**: 120% (positions below this ratio can be liquidated)
- **Dissolution Tribute**: 10% penalty paid to liquidators

### 2. Role-Based Access Control
- **Forge Sovereign**: Contract owner with administrative privileges
- **Sanctioned Augurs**: Oracle addresses authorized to update asset prices
- **Custodians**: Regular users who can create and manage nexuses

## Main Functions

### Administrative Functions

#### `forge-ethereal-essence`
```clarity
(forge-ethereal-essence (designation (string-ascii 32)) (rune (string-ascii 10)) (primordial-valuation uint))
```
Creates a new synthetic asset. Only callable by the Forge Sovereign.
- **Parameters**: Asset name, symbol, and initial price
- **Returns**: New essence sigil (ID)

#### `consecrate-augur`
```clarity
(consecrate-augur (augur principal))
```
Authorizes an oracle address to update asset prices.

#### `invoke-dormancy` / `revoke-dormancy`
Emergency pause/unpause functionality for the entire contract.

### Oracle Functions

#### `revise-valuation`
```clarity
(revise-valuation (essence-sigil uint) (revised-valuation uint))
```
Updates the price of an ethereal essence. Only callable by sanctioned augurs.

### User Functions

#### `initiate-nexus`
```clarity
(initiate-nexus (essence-sigil uint) (tether-magnitude uint) (ethereal-magnitude uint))
```
Opens a new collateralized position to mint synthetic assets.
- Transfers STX collateral to the contract
- Mints the requested amount of ethereal essence
- Must maintain minimum 150% collateralization ratio

#### `terminate-nexus`
```clarity
(terminate-nexus (essence-sigil uint))
```
Closes a position and returns all collateral to the user.
- Burns the minted synthetic assets
- Returns locked STX to the user

#### `amplify-tether`
```clarity
(amplify-tether (essence-sigil uint) (magnitude uint))
```
Adds additional collateral to an existing position to improve the collateralization ratio.

#### `dissolve-nexus`
```clarity
(dissolve-nexus (custodian principal) (essence-sigil uint))
```
Liquidates an undercollateralized position (below 120%).
- Liquidator receives 10% of collateral as tribute
- Remaining 90% is returned to the position owner
- Position is closed and synthetic assets are burned

## Read-Only Functions

### `retrieve-essence-schema`
Get detailed information about a specific ethereal essence.

### `retrieve-custodian-nexus`
View a user's position details for a specific essence.

### `retrieve-repository`
Check a user's balance of a specific ethereal essence.

### `compute-tether-proportion`
Calculate the collateralization ratio given collateral, synthetic amount, and price.

### `is-nexus-dissolvable`
Check if a position is eligible for liquidation.

### `retrieve-forge-chronicles`
Get overall contract statistics (total supply, pause status, liquidation penalty).

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR_FORBIDDEN_RITE | Unauthorized access |
| u101 | ERR_INADEQUATE_TETHER | Insufficient collateral ratio |
| u102 | ERR_NEXUS_ABSENT | Position not found |
| u103 | ERR_MALFORMED_QUANTITY | Invalid amount (zero or negative) |
| u104 | ERR_DISSOLUTION_BOUNDARY | Position not liquidatable |
| u105 | ERR_AUGUR_MALFUNCTION | Oracle operation failed |
| u106 | ERR_ESSENCE_UNKNOWN | Asset ID doesn't exist |
| u107 | ERR_MALFORMED_PARAMETER | Invalid input parameter |
| u108 | ERR_VOID_INSCRIPTION | Empty string provided |

## Security Features

1. **Input Validation**: All functions validate inputs including string lengths, principal addresses, and asset existence
2. **Collateralization Enforcement**: System prevents under-collateralized positions from being created
3. **Automated Liquidations**: Anyone can liquidate risky positions to protect system solvency
4. **Emergency Pause**: Owner can halt all position operations in case of emergencies
5. **Oracle Authorization**: Only whitelisted addresses can update prices

## Usage Example

```clarity
;; 1. Forge Sovereign creates a new essence
(contract-call? .chimeric-forge forge-ethereal-essence "Synthetic Gold" "sGOLD" u180000)
;; Returns: (ok u1) - essence-sigil 1

;; 2. Sovereign authorizes an oracle
(contract-call? .chimeric-forge consecrate-augur 'SP2ABC...)

;; 3. Oracle updates price
(contract-call? .chimeric-forge revise-valuation u1 u185000)

;; 4. User opens a position
;; Lock 300 STX to mint 1 sGOLD (at price 185000)
;; Ratio: (300 * 100) / (1 * 185000) = 162% ✓
(contract-call? .chimeric-forge initiate-nexus u1 u300000000 u1000000)

;; 5. Add more collateral if needed
(contract-call? .chimeric-forge amplify-tether u1 u50000000)

;; 6. Close position when desired
(contract-call? .chimeric-forge terminate-nexus u1)
```

## Risk Considerations

- **Price Oracle Dependency**: System relies on trusted oracles for accurate pricing
- **Liquidation Risk**: Positions can be liquidated if collateral value drops
- **Smart Contract Risk**: As with all smart contracts, bugs or vulnerabilities may exist
- **STX Price Volatility**: Collateral value fluctuates with STX market price

## Development & Testing

Before deploying to mainnet:
1. Thoroughly test all functions in Clarinet
2. Verify oracle integration and price update mechanisms
3. Simulate liquidation scenarios under various market conditions
4. Audit collateralization ratio calculations
5. Test emergency pause functionality
