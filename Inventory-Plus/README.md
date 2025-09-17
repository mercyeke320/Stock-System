# Enhanced Inventory Management System Smart Contract

A robust supply chain management solution built on the Stacks blockchain, providing comprehensive stock tracking, supplier relationship management, automated threshold monitoring, and detailed transaction logging for complete inventory visibility and control.

## Overview

This smart contract provides a decentralized inventory management system that allows businesses to track their inventory items, manage supplier relationships, and maintain comprehensive transaction histories. The system includes role-based access control, automated threshold monitoring, and batch operations for efficient inventory management.

## Features

### Core Functionality
- **Inventory Item Management**: Create, update, and track inventory items with detailed metadata
- **Supplier Management**: Register and manage supplier information and relationships
- **Stock Level Operations**: Add, remove, and transfer stock between items
- **Transaction History**: Comprehensive logging of all inventory operations
- **Threshold Monitoring**: Automated low-stock alerts and monitoring
- **Access Control**: Role-based permissions with administrator and authorized user levels

### Advanced Features
- **Batch Operations**: Update multiple item thresholds simultaneously
- **Stock Transfers**: Move inventory between different items
- **Emergency Controls**: Administrator-only emergency inventory adjustments
- **Value Calculations**: Automatic inventory value calculations
- **Data Validation**: Comprehensive input validation and error handling

## Contract Structure

### Data Maps
- `inventory-items-registry`: Stores all inventory item information
- `registered-suppliers-database`: Maintains supplier records
- `inventory-transaction-history`: Logs all inventory transactions
- `system-authorized-users-list`: Manages user permissions

### Key Variables
- `next-available-item-identifier`: Auto-incrementing item IDs
- `next-available-supplier-identifier`: Auto-incrementing supplier IDs
- `next-available-transaction-identifier`: Auto-incrementing transaction IDs

## Installation & Deployment

### Prerequisites
- Stacks CLI installed
- Clarinet development environment
- STX tokens for deployment

### Deployment Steps
1. Clone the repository
2. Install dependencies using Clarinet
3. Test the contract locally
4. Deploy to Stacks testnet/mainnet

```bash
# Test locally
clarinet test

# Deploy to testnet
clarinet deploy --testnet

# Deploy to mainnet
clarinet deploy --mainnet
```

## Usage

### Initial Setup

1. **Deploy the Contract**: The deploying address automatically becomes the contract administrator
2. **Grant User Access**: Administrator can authorize additional users
3. **Register Suppliers**: Add supplier information before creating inventory items
4. **Create Inventory Items**: Begin tracking your inventory

### Basic Workflow

```clarity
;; 1. Register a supplier
(contract-call? .inventory-system register-new-supplier "Supplier ABC" "contact@supplier.com")

;; 2. Create an inventory item
(contract-call? .inventory-system create-new-inventory-item 
    "Product Name" 
    "Product Description" 
    u100    ;; Initial stock
    u10     ;; Minimum threshold
    u1500   ;; Price per unit
    u1      ;; Supplier ID
)

;; 3. Add stock
(contract-call? .inventory-system increase-item-stock-level u1 u50)

;; 4. Remove stock
(contract-call? .inventory-system decrease-item-stock-level u1 u25)
```

## API Reference

### Supplier Management

#### `register-new-supplier`
Registers a new supplier in the system.
- **Parameters**: `company-name` (string-ascii 100), `contact-information` (string-ascii 100)
- **Returns**: `(response uint uint)` - Supplier ID on success
- **Access**: Authorized users only

#### `modify-supplier-information`
Updates existing supplier information.
- **Parameters**: `supplier-id` (uint), `company-name` (string-ascii 100), `contact-information` (string-ascii 100), `active-status` (bool)
- **Returns**: `(response bool uint)`
- **Access**: Authorized users only

#### `retrieve-supplier-details`
Gets supplier information by ID.
- **Parameters**: `supplier-id` (uint)
- **Returns**: Supplier details or none
- **Access**: Read-only (public)

### Inventory Management

#### `create-new-inventory-item`
Creates a new inventory item with initial stock.
- **Parameters**: 
  - `product-name` (string-ascii 50)
  - `product-description` (string-ascii 200)
  - `starting-stock-quantity` (uint)
  - `minimum-stock-alert-threshold` (uint)
  - `cost-per-unit` (uint)
  - `supplier-id` (uint)
- **Returns**: `(response uint uint)` - Item ID on success
- **Access**: Authorized users only

#### `modify-inventory-item-details`
Updates inventory item information (excluding stock quantity).
- **Parameters**: Item ID and updated details
- **Returns**: `(response bool uint)`
- **Access**: Authorized users only

#### `retrieve-inventory-item-details`
Gets complete inventory item information.
- **Parameters**: `item-id` (uint)
- **Returns**: Item details or none
- **Access**: Read-only (public)

### Stock Operations

#### `increase-item-stock-level`
Adds stock to an existing inventory item.
- **Parameters**: `item-id` (uint), `quantity-to-add` (uint)
- **Returns**: `(response bool uint)`
- **Access**: Authorized users only

#### `decrease-item-stock-level`
Removes stock from an inventory item.
- **Parameters**: `item-id` (uint), `quantity-to-remove` (uint)
- **Returns**: `(response bool uint)`
- **Access**: Authorized users only

#### `transfer-stock-between-items`
Transfers stock from one item to another.
- **Parameters**: `source-item-id` (uint), `destination-item-id` (uint), `transfer-quantity` (uint)
- **Returns**: `(response bool uint)`
- **Access**: Authorized users only

### Access Control

#### `grant-user-system-access`
Grants inventory system access to a user.
- **Parameters**: `target-user` (principal)
- **Returns**: `(response bool uint)`
- **Access**: Administrator only

#### `revoke-user-system-access`
Removes user access to the inventory system.
- **Parameters**: `target-user` (principal)
- **Returns**: `(response bool uint)`
- **Access**: Administrator only

### Analysis Functions

#### `check-if-item-below-minimum-threshold`
Checks if an item is below its minimum stock threshold.
- **Parameters**: `item-id` (uint)
- **Returns**: `bool`
- **Access**: Read-only (public)

#### `get-current-stock-level`
Returns the current stock level for an item.
- **Parameters**: `item-id` (uint)
- **Returns**: `(optional uint)`
- **Access**: Read-only (public)

#### `calculate-total-item-inventory-value`
Calculates the total value of an inventory item.
- **Parameters**: `item-id` (uint)
- **Returns**: `(optional uint)`
- **Access**: Read-only (public)

### Batch Operations

#### `update-multiple-item-thresholds`
Updates minimum stock thresholds for multiple items at once.
- **Parameters**: List of threshold updates (max 10 items)
- **Returns**: `(response (list 10 bool) uint)`
- **Access**: Authorized users only

### Emergency Functions

#### `emergency-inventory-adjustment`
Allows administrator to directly set inventory levels (emergency use only).
- **Parameters**: `item-id` (uint), `corrected-stock-quantity` (uint)
- **Returns**: `(response bool uint)`
- **Access**: Administrator only

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | ERR-UNAUTHORIZED-ACCESS | User lacks required permissions |
| 101 | ERR-RESOURCE-NOT-FOUND | Requested item/supplier not found |
| 102 | ERR-INSUFFICIENT-INVENTORY | Not enough stock for operation |
| 103 | ERR-INVALID-QUANTITY-VALUE | Invalid quantity provided |
| 104 | ERR-DUPLICATE-ITEM-EXISTS | Item already exists |
| 105 | ERR-SUPPLIER-DOES-NOT-EXIST | Referenced supplier not found |
| 106 | ERR-INVALID-PRICE-VALUE | Invalid price value |
| 107 | ERR-INVALID-THRESHOLD-VALUE | Invalid threshold value |
| 108 | ERR-INVALID-NAME-FORMAT | Invalid name format |
| 109 | ERR-INVALID-DESCRIPTION-FORMAT | Invalid description format |
| 110 | ERR-IDENTICAL-ITEM-TRANSFER | Cannot transfer to same item |
| 111 | ERR-INVALID-PRINCIPAL-ADDRESS | Invalid principal address |

## Security

### Access Control
- **Administrator Role**: Full system control, assigned to contract deployer
- **Authorized Users**: Limited inventory operations, granted by administrator
- **Public Read Access**: Anyone can read inventory data and perform analysis

### Input Validation
- String length validation for names and descriptions
- Numerical validation for quantities, prices, and thresholds
- Principal address validation
- Existence checks for referenced entities

### Transaction Logging
All inventory operations are automatically logged with:
- Transaction ID and timestamp
- Operation type (in/out/adjust)
- Affected quantities
- Executing user principal

## Best Practices

### For Administrators
- Regularly review user permissions
- Monitor transaction logs for unusual activity
- Use emergency functions sparingly
- Maintain backup of critical supplier information

### For Users
- Validate input data before transactions
- Monitor inventory thresholds regularly
- Use batch operations for efficiency
- Keep supplier information up to date