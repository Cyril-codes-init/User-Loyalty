;; User Loyalty Points and Rewards Platform
;; A decentralized platform for managing user loyalty points, reward catalogs, and redemption tracking with administrative controls

;; Error Constants
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-INSUFFICIENT-BALANCE (err u101))
(define-constant ERR-INVALID-AMOUNT (err u102))
(define-constant ERR-REWARD-NOT-FOUND (err u103))
(define-constant ERR-REWARD-UNAVAILABLE (err u104))
(define-constant ERR-USER-NOT-FOUND (err u105))
(define-constant ERR-INVALID-PRINCIPAL (err u106))
(define-constant ERR-INVALID-REWARD-ID (err u107))

;; Contract Configuration
(define-constant contract-owner tx-sender)
(define-constant zero-address 'SP000000000000000000002Q6VF78)

;; State Variables
(define-data-var total-points-distributed uint u0)
(define-data-var next-available-reward-id uint u1)

;; User Point Management
(define-map user-point-balances principal uint)

;; User Activity Tracking
(define-map user-activity-records principal {
    total-earned: uint,
    total-spent: uint,
    rewards-redeemed: uint,
    last-activity: uint
})

;; Administrative Access Control
(define-map authorized-administrators principal bool)

;; Reward Catalog Management
(define-map available-rewards uint {
    name: (string-ascii 50),
    description: (string-ascii 200),
    cost: uint,
    available-quantity: uint,
    is-active: bool,
    created-by: principal
})

;; Transaction History
(define-map reward-redemption-log {user: principal, reward-id: uint, height: uint} {
    points-spent: uint,
    timestamp: uint
})

;; Input Validation Helpers
(define-private (is-valid-principal (address principal))
    (not (is-eq address zero-address))
)

(define-private (is-valid-reward-id (reward-id uint))
    (< reward-id (var-get next-available-reward-id))
)

;; Administrative Authorization Check
(define-private (is-authorized-admin (user principal))
    (default-to false (map-get? authorized-administrators user))
)

;; Retrieve User Point Balance with Default
(define-private (get-user-points-or-default (user principal))
    (default-to u0 (map-get? user-point-balances user))
)

;; Record User Activity and Update Statistics
(define-private (record-user-activity (user principal) (earned uint) (spent uint))
    (let ((existing-stats (default-to 
            {total-earned: u0, total-spent: u0, rewards-redeemed: u0, last-activity: u0}
            (map-get? user-activity-records user))))
        (map-set user-activity-records user {
            total-earned: (+ (get total-earned existing-stats) earned),
            total-spent: (+ (get total-spent existing-stats) spent),
            rewards-redeemed: (get rewards-redeemed existing-stats),
            last-activity: stacks-block-height
        })
    )
)

;; Initialize Contract and Set Owner as Admin
(define-public (setup-contract)
    (begin
        (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (map-set authorized-administrators contract-owner true)
        (ok true)
    )
)

;; Grant Administrative Privileges
(define-public (grant-admin-access (new-admin principal))
    (begin
        (asserts! (or (is-eq tx-sender contract-owner) (is-authorized-admin tx-sender)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-valid-principal new-admin) ERR-INVALID-PRINCIPAL)
        (map-set authorized-administrators new-admin true)
        (ok true)
    )
)

;; Revoke Administrative Privileges
(define-public (revoke-admin-access (admin principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (not (is-eq admin contract-owner)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-valid-principal admin) ERR-INVALID-PRINCIPAL)
        (map-delete authorized-administrators admin)
        (ok true)
    )
)

;; Distribute Points to User Account
(define-public (distribute-points-to-user (recipient principal) (amount uint))
    (begin
        (asserts! (is-authorized-admin tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (is-valid-principal recipient) ERR-INVALID-PRINCIPAL)
        
        (let ((current-balance (get-user-points-or-default recipient)))
            (map-set user-point-balances recipient (+ current-balance amount))
            (var-set total-points-distributed (+ (var-get total-points-distributed) amount))
            (record-user-activity recipient amount u0)
            (print {
                action: "points-awarded",
                recipient: recipient,
                amount: amount,
                new-balance: (+ current-balance amount)
            })
            (ok amount)
        )
    )
)

;; Withdraw Points from User Account
(define-public (withdraw-points-from-user (user principal) (amount uint))
    (begin
        (asserts! (is-authorized-admin tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (is-valid-principal user) ERR-INVALID-PRINCIPAL)
        
        (let ((current-balance (get-user-points-or-default user)))
            (asserts! (>= current-balance amount) ERR-INSUFFICIENT-BALANCE)
            (map-set user-point-balances user (- current-balance amount))
            (record-user-activity user u0 amount)
            (print {
                action: "points-deducted",
                user: user,
                amount: amount,
                new-balance: (- current-balance amount)
            })
            (ok amount)
        )
    )
)

;; Register New Reward in Catalog
(define-public (register-new-reward (name (string-ascii 50)) (description (string-ascii 200)) (cost uint) (quantity uint))
    (begin
        (asserts! (is-authorized-admin tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (> cost u0) ERR-INVALID-AMOUNT)
        (asserts! (> quantity u0) ERR-INVALID-AMOUNT)
        (asserts! (> (len name) u0) ERR-INVALID-AMOUNT)
        (asserts! (> (len description) u0) ERR-INVALID-AMOUNT)
        
        (let ((reward-id (var-get next-available-reward-id)))
            (map-set available-rewards reward-id {
                name: name,
                description: description,
                cost: cost,
                available-quantity: quantity,
                is-active: true,
                created-by: tx-sender
            })
            (var-set next-available-reward-id (+ reward-id u1))
            (print {
                action: "reward-created",
                reward-id: reward-id,
                name: name,
                cost: cost,
                quantity: quantity
            })
            (ok reward-id)
        )
    )
)

;; Modify Reward Availability Status
(define-public (modify-reward-availability (reward-id uint) (is-active bool))
    (begin
        (asserts! (is-authorized-admin tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-valid-reward-id reward-id) ERR-INVALID-REWARD-ID)
        
        (match (map-get? available-rewards reward-id)
            reward-data (begin
                (map-set available-rewards reward-id (merge reward-data {is-active: is-active}))
                (ok true)
            )
            ERR-REWARD-NOT-FOUND
        )
    )
)

;; Claim Reward Using Points
(define-public (claim-reward-with-points (reward-id uint))
    (begin
        (asserts! (is-valid-reward-id reward-id) ERR-INVALID-REWARD-ID)
        (let ((user-balance (get-user-points-or-default tx-sender)))
            (match (map-get? available-rewards reward-id)
                reward-data (begin
                    (asserts! (get is-active reward-data) ERR-REWARD-UNAVAILABLE)
                    (asserts! (> (get available-quantity reward-data) u0) ERR-REWARD-UNAVAILABLE)
                    (asserts! (>= user-balance (get cost reward-data)) ERR-INSUFFICIENT-BALANCE)
                    
                    (map-set user-point-balances tx-sender (- user-balance (get cost reward-data)))
                    
                    (map-set available-rewards reward-id (merge reward-data {
                        available-quantity: (- (get available-quantity reward-data) u1)
                    }))
                    
                    (let ((existing-stats (default-to 
                            {total-earned: u0, total-spent: u0, rewards-redeemed: u0, last-activity: u0}
                            (map-get? user-activity-records tx-sender))))
                        (map-set user-activity-records tx-sender (merge existing-stats {
                            total-spent: (+ (get total-spent existing-stats) (get cost reward-data)),
                            rewards-redeemed: (+ (get rewards-redeemed existing-stats) u1),
                            last-activity: stacks-block-height
                        }))
                    )
                    
                    (map-set reward-redemption-log 
                        {user: tx-sender, reward-id: reward-id, height: stacks-block-height}
                        {points-spent: (get cost reward-data), timestamp: stacks-block-height}
                    )
                    
                    (print {
                        action: "reward-redeemed",
                        user: tx-sender,
                        reward-id: reward-id,
                        reward-name: (get name reward-data),
                        points-spent: (get cost reward-data),
                        new-balance: (- user-balance (get cost reward-data))
                    })
                    
                    (ok reward-id)
                )
                ERR-REWARD-NOT-FOUND
            )
        )
    )
)

;; Send Points to Another User
(define-public (send-points-to-user (recipient principal) (amount uint))
    (begin
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (not (is-eq tx-sender recipient)) ERR-INVALID-AMOUNT)
        (asserts! (is-valid-principal recipient) ERR-INVALID-PRINCIPAL)
        
        (let ((sender-balance (get-user-points-or-default tx-sender)))
            (asserts! (>= sender-balance amount) ERR-INSUFFICIENT-BALANCE)
            
            (let ((recipient-balance (get-user-points-or-default recipient)))
                (map-set user-point-balances tx-sender (- sender-balance amount))
                (map-set user-point-balances recipient (+ recipient-balance amount))
                
                (record-user-activity tx-sender u0 amount)
                (record-user-activity recipient amount u0)
                
                (print {
                    action: "points-transferred",
                    from: tx-sender,
                    to: recipient,
                    amount: amount
                })
                
                (ok amount)
            )
        )
    )
)

;; Fetch User Point Balance
(define-read-only (fetch-user-point-balance (user principal))
    (ok (get-user-points-or-default user))
)

;; Fetch User Activity Summary
(define-read-only (fetch-user-activity-summary (user principal))
    (ok (map-get? user-activity-records user))
)

;; Fetch Reward Details
(define-read-only (fetch-reward-details (reward-id uint))
    (ok (map-get? available-rewards reward-id))
)

;; Fetch Total Points Distributed
(define-read-only (fetch-total-points-distributed)
    (ok (var-get total-points-distributed))
)

;; Verify Admin Status
(define-read-only (verify-admin-status (user principal))
    (ok (is-authorized-admin user))
)

;; Fetch Redemption Record
(define-read-only (fetch-redemption-record (user principal) (reward-id uint) (height uint))
    (ok (map-get? reward-redemption-log {user: user, reward-id: reward-id, height: stacks-block-height}))
)

;; Fetch Next Reward Identifier
(define-read-only (fetch-next-reward-identifier)
    (ok (var-get next-available-reward-id))
)