# User Loyalty Points and Rewards Platform

A decentralized platform for managing user loyalty points, reward catalogs, and redemption tracking with administrative controls on the Stacks blockchain.

## Overview

This smart contract implements a comprehensive loyalty points system that allows administrators to distribute points to users, manage a reward catalog, and track redemption history. Users can earn points, redeem them for rewards, and transfer points to other users.

## Features

- Point distribution and management system
- Reward catalog with availability tracking
- User activity history and statistics
- Point transfer between users
- Role-based access control for administrators
- Transaction logging and audit trails
- Input validation and security checks

## Contract Architecture

### State Variables

- `total-points-distributed`: Tracks the cumulative points distributed across all users
- `next-available-reward-id`: Auto-incrementing identifier for rewards

### Data Maps

- `user-point-balances`: Maps user principals to their current point balances
- `user-activity-records`: Tracks user statistics including total earned, spent, and rewards redeemed
- `authorized-administrators`: Role-based access control mapping
- `available-rewards`: Reward catalog with details and availability status
- `reward-redemption-log`: Historical record of all reward redemptions

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-UNAUTHORIZED-ACCESS | Caller lacks required permissions |
| u101 | ERR-INSUFFICIENT-BALANCE | User has insufficient points |
| u102 | ERR-INVALID-AMOUNT | Invalid amount parameter provided |
| u103 | ERR-REWARD-NOT-FOUND | Specified reward does not exist |
| u104 | ERR-REWARD-UNAVAILABLE | Reward is inactive or out of stock |
| u105 | ERR-USER-NOT-FOUND | User record not found |
| u106 | ERR-INVALID-PRINCIPAL | Invalid principal address provided |
| u107 | ERR-INVALID-REWARD-ID | Reward ID is invalid or out of range |

## Public Functions

### Administrative Functions

#### setup-contract

Initializes the contract and sets the deployer as the primary administrator.

```clarity
(setup-contract)
```

Returns: `(ok true)`

Requirements: Must be called by contract owner

#### grant-admin-access

Grants administrative privileges to a new principal.

```clarity
(grant-admin-access (new-admin principal))
```

Parameters:
- `new-admin`: Principal to grant admin access

Returns: `(ok true)`

Requirements: Caller must be contract owner or existing admin

#### revoke-admin-access

Revokes administrative privileges from a principal.

```clarity
(revoke-admin-access (admin principal))
```

Parameters:
- `admin`: Principal to revoke admin access from

Returns: `(ok true)`

Requirements: Caller must be contract owner; cannot revoke owner's access

#### distribute-points-to-user

Awards points to a user account.

```clarity
(distribute-points-to-user (recipient principal) (amount uint))
```

Parameters:
- `recipient`: User principal receiving points
- `amount`: Number of points to distribute

Returns: `(ok amount)`

Requirements: Caller must be an admin; amount must be greater than zero

#### withdraw-points-from-user

Deducts points from a user account.

```clarity
(withdraw-points-from-user (user principal) (amount uint))
```

Parameters:
- `user`: User principal to deduct points from
- `amount`: Number of points to deduct

Returns: `(ok amount)`

Requirements: Caller must be an admin; user must have sufficient balance

#### register-new-reward

Creates a new reward in the catalog.

```clarity
(register-new-reward (name (string-ascii 50)) (description (string-ascii 200)) (cost uint) (quantity uint))
```

Parameters:
- `name`: Reward name (max 50 characters)
- `description`: Reward description (max 200 characters)
- `cost`: Point cost for redemption
- `quantity`: Available quantity

Returns: `(ok reward-id)`

Requirements: Caller must be an admin; all parameters must be valid

#### modify-reward-availability

Updates the active status of a reward.

```clarity
(modify-reward-availability (reward-id uint) (is-active bool))
```

Parameters:
- `reward-id`: ID of the reward to modify
- `is-active`: New availability status

Returns: `(ok true)`

Requirements: Caller must be an admin; reward must exist

### User Functions

#### claim-reward-with-points

Allows a user to redeem a reward using their points.

```clarity
(claim-reward-with-points (reward-id uint))
```

Parameters:
- `reward-id`: ID of the reward to claim

Returns: `(ok reward-id)`

Requirements: Reward must be active and available; user must have sufficient points

#### send-points-to-user

Transfers points from the caller to another user.

```clarity
(send-points-to-user (recipient principal) (amount uint))
```

Parameters:
- `recipient`: User receiving the points
- `amount`: Number of points to transfer

Returns: `(ok amount)`

Requirements: Sender must have sufficient balance; cannot send to self

## Read-Only Functions

#### fetch-user-point-balance

Retrieves the current point balance for a user.

```clarity
(fetch-user-point-balance (user principal))
```

Returns: `(ok uint)` - User's current point balance

#### fetch-user-activity-summary

Retrieves activity statistics for a user.

```clarity
(fetch-user-activity-summary (user principal))
```

Returns: `(ok (optional {...}))` - User activity record or none

#### fetch-reward-details

Retrieves detailed information about a reward.

```clarity
(fetch-reward-details (reward-id uint))
```

Returns: `(ok (optional {...}))` - Reward details or none

#### fetch-total-points-distributed

Retrieves the total points distributed system-wide.

```clarity
(fetch-total-points-distributed)
```

Returns: `(ok uint)` - Total points distributed

#### verify-admin-status

Checks if a principal has administrative privileges.

```clarity
(verify-admin-status (user principal))
```

Returns: `(ok bool)` - Admin status

#### fetch-redemption-record

Retrieves a specific redemption record.

```clarity
(fetch-redemption-record (user principal) (reward-id uint) (height uint))
```

Returns: `(ok (optional {...}))` - Redemption record or none

#### fetch-next-reward-identifier

Retrieves the next available reward ID.

```clarity
(fetch-next-reward-identifier)
```

Returns: `(ok uint)` - Next reward ID

## Security Features

### Input Validation

All public functions implement input validation through helper functions:
- `is-valid-principal`: Validates principal addresses against zero address
- `is-valid-reward-id`: Ensures reward IDs are within valid range

### Access Control

Administrative functions are protected by authorization checks:
- Contract owner has permanent admin status
- Additional admins can be granted/revoked by owner or existing admins
- Owner cannot have admin status revoked

### Balance Checks

All point operations verify sufficient balances before execution to prevent negative balances or unauthorized point creation.