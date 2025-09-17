;; Enhanced Inventory Management System Smart Contract
;; A robust supply chain management solution with comprehensive stock tracking,
;; supplier relationship management, automated threshold monitoring, and detailed
;; transaction logging for complete inventory visibility and control

;; Contract ownership and access control constants
(define-constant contract-administrator tx-sender)

;; Error constants
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-RESOURCE-NOT-FOUND (err u101))
(define-constant ERR-INSUFFICIENT-INVENTORY (err u102))
(define-constant ERR-INVALID-QUANTITY-VALUE (err u103))
(define-constant ERR-DUPLICATE-ITEM-EXISTS (err u104))
(define-constant ERR-SUPPLIER-DOES-NOT-EXIST (err u105))
(define-constant ERR-INVALID-PRICE-VALUE (err u106))
(define-constant ERR-INVALID-THRESHOLD-VALUE (err u107))
(define-constant ERR-INVALID-NAME-FORMAT (err u108))
(define-constant ERR-INVALID-DESCRIPTION-FORMAT (err u109))
(define-constant ERR-IDENTICAL-ITEM-TRANSFER (err u110))
(define-constant ERR-INVALID-PRINCIPAL-ADDRESS (err u111))

;; Auto-incrementing identifier variables
(define-data-var next-available-item-identifier uint u1)
(define-data-var next-available-supplier-identifier uint u1)
(define-data-var next-available-transaction-identifier uint u1)

;; Core inventory item storage structure
(define-map inventory-items-registry
    { item-identifier: uint }
    {
        product-name: (string-ascii 50),
        product-description: (string-ascii 200),
        current-stock-quantity: uint,
        minimum-stock-threshold: uint,
        price-per-unit: uint,
        associated-supplier-id: uint,
        item-creation-timestamp: uint,
        last-modification-timestamp: uint
    }
)

;; Supplier information storage structure
(define-map registered-suppliers-database
    { supplier-identifier: uint }
    {
        supplier-company-name: (string-ascii 100),
        supplier-contact-information: (string-ascii 100),
        supplier-active-status: bool,
        supplier-registration-timestamp: uint
    }
)

;; Transaction history storage structure
(define-map inventory-transaction-history
    { transaction-identifier: uint }
    {
        related-item-id: uint,
        operation-type: (string-ascii 10),
        quantity-affected: uint,
        operation-timestamp: uint,
        operation-executor: principal
    }
)

;; User permission management storage
(define-map system-authorized-users-list principal bool)

;; Access control validation functions
(define-private (verify-user-authorization (requesting-user principal))
    (or 
        (is-eq requesting-user contract-administrator)
        (default-to false (map-get? system-authorized-users-list requesting-user))
    )
)

(define-private (validate-principal-address (user-principal principal))
    (not (is-eq user-principal 'SP000000000000000000002Q6VF78))
)

;; User authorization management functions
(define-public (grant-user-system-access (target-user principal))
    (begin
        (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-principal-address target-user) ERR-INVALID-PRINCIPAL-ADDRESS)
        (ok (map-set system-authorized-users-list target-user true))
    )
)

(define-public (revoke-user-system-access (target-user principal))
    (begin
        (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-principal-address target-user) ERR-INVALID-PRINCIPAL-ADDRESS)
        (ok (map-delete system-authorized-users-list target-user))
    )
)

;; String validation helper functions
(define-private (validate-string-constraints (input-string (string-ascii 200)) (minimum-length uint) (maximum-length uint))
    (and (>= (len input-string) minimum-length) (<= (len input-string) maximum-length))
)

(define-private (validate-supplier-company-name (company-name (string-ascii 100)))
    (validate-string-constraints company-name u1 u100)
)

(define-private (validate-supplier-contact-details (contact-info (string-ascii 100)))
    (validate-string-constraints contact-info u1 u100)
)

(define-private (validate-item-product-name (product-name (string-ascii 50)))
    (validate-string-constraints product-name u1 u50)
)

(define-private (validate-item-product-description (product-description (string-ascii 200)))
    (validate-string-constraints product-description u1 u200)
)

;; Numerical validation helper functions
(define-private (validate-positive-number (numeric-value uint))
    (> numeric-value u0)
)

(define-private (validate-non-negative-number (numeric-value uint))
    (>= numeric-value u0)
)

;; Entity existence validation functions
(define-private (verify-supplier-exists (supplier-id uint))
    (and 
        (> supplier-id u0)
        (< supplier-id (var-get next-available-supplier-identifier))
        (is-some (map-get? registered-suppliers-database { supplier-identifier: supplier-id }))
    )
)

(define-private (verify-inventory-item-exists (item-id uint))
    (and 
        (> item-id u0)
        (< item-id (var-get next-available-item-identifier))
        (is-some (map-get? inventory-items-registry { item-identifier: item-id }))
    )
)

;; Supplier management operations
(define-public (register-new-supplier (company-name (string-ascii 100)) (contact-information (string-ascii 100)))
    (let ((new-supplier-id (var-get next-available-supplier-identifier)))
        (asserts! (verify-user-authorization tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-supplier-company-name company-name) ERR-INVALID-NAME-FORMAT)
        (asserts! (validate-supplier-contact-details contact-information) ERR-INVALID-NAME-FORMAT)
        (map-set registered-suppliers-database 
            { supplier-identifier: new-supplier-id }
            {
                supplier-company-name: company-name,
                supplier-contact-information: contact-information,
                supplier-active-status: true,
                supplier-registration-timestamp: block-height
            }
        )
        (var-set next-available-supplier-identifier (+ new-supplier-id u1))
        (ok new-supplier-id)
    )
)

(define-public (modify-supplier-information (supplier-id uint) (company-name (string-ascii 100)) (contact-information (string-ascii 100)) (active-status bool))
    (let ((existing-supplier-data (map-get? registered-suppliers-database { supplier-identifier: supplier-id })))
        (asserts! (verify-user-authorization tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (verify-supplier-exists supplier-id) ERR-SUPPLIER-DOES-NOT-EXIST)
        (asserts! (validate-supplier-company-name company-name) ERR-INVALID-NAME-FORMAT)
        (asserts! (validate-supplier-contact-details contact-information) ERR-INVALID-NAME-FORMAT)
        (map-set registered-suppliers-database 
            { supplier-identifier: supplier-id }
            {
                supplier-company-name: company-name,
                supplier-contact-information: contact-information,
                supplier-active-status: active-status,
                supplier-registration-timestamp: (get supplier-registration-timestamp (unwrap-panic existing-supplier-data))
            }
        )
        (ok true)
    )
)

(define-read-only (retrieve-supplier-details (supplier-id uint))
    (map-get? registered-suppliers-database { supplier-identifier: supplier-id })
)

;; Inventory item management operations
(define-public (create-new-inventory-item 
    (product-name (string-ascii 50)) 
    (product-description (string-ascii 200)) 
    (starting-stock-quantity uint) 
    (minimum-stock-alert-threshold uint) 
    (cost-per-unit uint) 
    (supplier-id uint)
)
    (let ((new-item-id (var-get next-available-item-identifier)))
        (asserts! (verify-user-authorization tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-item-product-name product-name) ERR-INVALID-NAME-FORMAT)
        (asserts! (validate-item-product-description product-description) ERR-INVALID-DESCRIPTION-FORMAT)
        (asserts! (validate-non-negative-number starting-stock-quantity) ERR-INVALID-QUANTITY-VALUE)
        (asserts! (validate-non-negative-number minimum-stock-alert-threshold) ERR-INVALID-THRESHOLD-VALUE)
        (asserts! (validate-positive-number cost-per-unit) ERR-INVALID-PRICE-VALUE)
        (asserts! (verify-supplier-exists supplier-id) ERR-SUPPLIER-DOES-NOT-EXIST)
        
        (map-set inventory-items-registry 
            { item-identifier: new-item-id }
            {
                product-name: product-name,
                product-description: product-description,
                current-stock-quantity: starting-stock-quantity,
                minimum-stock-threshold: minimum-stock-alert-threshold,
                price-per-unit: cost-per-unit,
                associated-supplier-id: supplier-id,
                item-creation-timestamp: block-height,
                last-modification-timestamp: block-height
            }
        )
        
        (if (> starting-stock-quantity u0)
            (create-transaction-record new-item-id "in" starting-stock-quantity)
            true
        )
        
        (var-set next-available-item-identifier (+ new-item-id u1))
        (ok new-item-id)
    )
)

(define-public (modify-inventory-item-details 
    (item-id uint) 
    (product-name (string-ascii 50)) 
    (product-description (string-ascii 200)) 
    (minimum-stock-alert-threshold uint) 
    (cost-per-unit uint)
)
    (let ((existing-item-data (map-get? inventory-items-registry { item-identifier: item-id })))
        (asserts! (verify-user-authorization tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (verify-inventory-item-exists item-id) ERR-RESOURCE-NOT-FOUND)
        (asserts! (validate-item-product-name product-name) ERR-INVALID-NAME-FORMAT)
        (asserts! (validate-item-product-description product-description) ERR-INVALID-DESCRIPTION-FORMAT)
        (asserts! (validate-non-negative-number minimum-stock-alert-threshold) ERR-INVALID-THRESHOLD-VALUE)
        (asserts! (validate-positive-number cost-per-unit) ERR-INVALID-PRICE-VALUE)
        
        (let ((current-item-data (unwrap-panic existing-item-data)))
            (map-set inventory-items-registry 
                { item-identifier: item-id }
                {
                    product-name: product-name,
                    product-description: product-description,
                    current-stock-quantity: (get current-stock-quantity current-item-data),
                    minimum-stock-threshold: minimum-stock-alert-threshold,
                    price-per-unit: cost-per-unit,
                    associated-supplier-id: (get associated-supplier-id current-item-data),
                    item-creation-timestamp: (get item-creation-timestamp current-item-data),
                    last-modification-timestamp: block-height
                }
            )
        )
        (ok true)
    )
)

(define-read-only (retrieve-inventory-item-details (item-id uint))
    (map-get? inventory-items-registry { item-identifier: item-id })
)

;; Stock level management operations
(define-public (increase-item-stock-level (item-id uint) (quantity-to-add uint))
    (let ((existing-item-data (map-get? inventory-items-registry { item-identifier: item-id })))
        (asserts! (verify-user-authorization tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (verify-inventory-item-exists item-id) ERR-RESOURCE-NOT-FOUND)
        (asserts! (validate-positive-number quantity-to-add) ERR-INVALID-QUANTITY-VALUE)
        
        (let ((current-item-data (unwrap-panic existing-item-data)))
            (map-set inventory-items-registry 
                { item-identifier: item-id }
                (merge current-item-data {
                    current-stock-quantity: (+ (get current-stock-quantity current-item-data) quantity-to-add),
                    last-modification-timestamp: block-height
                })
            )
            (create-transaction-record item-id "in" quantity-to-add)
        )
        (ok true)
    )
)

(define-public (decrease-item-stock-level (item-id uint) (quantity-to-remove uint))
    (let ((existing-item-data (map-get? inventory-items-registry { item-identifier: item-id })))
        (asserts! (verify-user-authorization tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (verify-inventory-item-exists item-id) ERR-RESOURCE-NOT-FOUND)
        (asserts! (validate-positive-number quantity-to-remove) ERR-INVALID-QUANTITY-VALUE)
        
        (let ((current-item-data (unwrap-panic existing-item-data)))
            (asserts! (>= (get current-stock-quantity current-item-data) quantity-to-remove) ERR-INSUFFICIENT-INVENTORY)
            (map-set inventory-items-registry 
                { item-identifier: item-id }
                (merge current-item-data {
                    current-stock-quantity: (- (get current-stock-quantity current-item-data) quantity-to-remove),
                    last-modification-timestamp: block-height
                })
            )
            (create-transaction-record item-id "out" quantity-to-remove)
        )
        (ok true)
    )
)

(define-public (transfer-stock-between-items (source-item-id uint) (destination-item-id uint) (transfer-quantity uint))
    (let (
        (source-item-data (map-get? inventory-items-registry { item-identifier: source-item-id }))
        (destination-item-data (map-get? inventory-items-registry { item-identifier: destination-item-id }))
    )
        (asserts! (verify-user-authorization tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (verify-inventory-item-exists source-item-id) ERR-RESOURCE-NOT-FOUND)
        (asserts! (verify-inventory-item-exists destination-item-id) ERR-RESOURCE-NOT-FOUND)
        (asserts! (validate-positive-number transfer-quantity) ERR-INVALID-QUANTITY-VALUE)
        (asserts! (not (is-eq source-item-id destination-item-id)) ERR-IDENTICAL-ITEM-TRANSFER)
        
        (let (
            (current-source-data (unwrap-panic source-item-data))
            (current-destination-data (unwrap-panic destination-item-data))
        )
            (asserts! (>= (get current-stock-quantity current-source-data) transfer-quantity) ERR-INSUFFICIENT-INVENTORY)
            
            (map-set inventory-items-registry 
                { item-identifier: source-item-id }
                (merge current-source-data {
                    current-stock-quantity: (- (get current-stock-quantity current-source-data) transfer-quantity),
                    last-modification-timestamp: block-height
                })
            )
            
            (map-set inventory-items-registry 
                { item-identifier: destination-item-id }
                (merge current-destination-data {
                    current-stock-quantity: (+ (get current-stock-quantity current-destination-data) transfer-quantity),
                    last-modification-timestamp: block-height
                })
            )
            
            (create-transaction-record source-item-id "out" transfer-quantity)
            (create-transaction-record destination-item-id "in" transfer-quantity)
        )
        (ok true)
    )
)

;; Transaction logging functionality
(define-private (create-transaction-record (item-id uint) (operation-type (string-ascii 10)) (affected-quantity uint))
    (let ((new-transaction-id (var-get next-available-transaction-identifier)))
        (map-set inventory-transaction-history
            { transaction-identifier: new-transaction-id }
            {
                related-item-id: item-id,
                operation-type: operation-type,
                quantity-affected: affected-quantity,
                operation-timestamp: block-height,
                operation-executor: tx-sender
            }
        )
        (var-set next-available-transaction-identifier (+ new-transaction-id u1))
        true
    )
)

(define-read-only (retrieve-transaction-details (transaction-id uint))
    (map-get? inventory-transaction-history { transaction-identifier: transaction-id })
)

;; Inventory analysis and monitoring functions
(define-read-only (check-if-item-below-minimum-threshold (item-id uint))
    (match (map-get? inventory-items-registry { item-identifier: item-id })
        item-data (< (get current-stock-quantity item-data) (get minimum-stock-threshold item-data))
        false
    )
)

(define-read-only (get-current-stock-level (item-id uint))
    (match (map-get? inventory-items-registry { item-identifier: item-id })
        item-data (some (get current-stock-quantity item-data))
        none
    )
)

(define-read-only (calculate-total-item-inventory-value (item-id uint))
    (match (map-get? inventory-items-registry { item-identifier: item-id })
        item-data (some (* (get current-stock-quantity item-data) (get price-per-unit item-data)))
        none
    )
)

;; System information retrieval functions
(define-read-only (get-next-item-identifier)
    (var-get next-available-item-identifier)
)

(define-read-only (get-next-supplier-identifier)
    (var-get next-available-supplier-identifier)
)

(define-read-only (get-next-transaction-identifier)
    (var-get next-available-transaction-identifier)
)

(define-read-only (check-user-authorization-status (user-principal principal))
    (verify-user-authorization user-principal)
)

;; Batch operations for efficiency
(define-public (update-multiple-item-thresholds (threshold-updates (list 10 { item-identifier: uint, minimum-stock-threshold: uint })))
    (begin
        (asserts! (verify-user-authorization tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (ok (map process-single-threshold-update threshold-updates))
    )
)

(define-private (process-single-threshold-update (threshold-update { item-identifier: uint, minimum-stock-threshold: uint }))
    (let ((target-item-id (get item-identifier threshold-update))
          (new-threshold (get minimum-stock-threshold threshold-update))
          (existing-item-data (map-get? inventory-items-registry { item-identifier: target-item-id })))
        (if (and (verify-inventory-item-exists target-item-id) (validate-non-negative-number new-threshold) (is-some existing-item-data))
            (let ((current-item-data (unwrap-panic existing-item-data)))
                (map-set inventory-items-registry 
                    { item-identifier: target-item-id }
                    (merge current-item-data {
                        minimum-stock-threshold: new-threshold,
                        last-modification-timestamp: block-height
                    })
                )
                true
            )
            false
        )
    )
)

;; Emergency administrative functions
(define-public (emergency-inventory-adjustment (item-id uint) (corrected-stock-quantity uint))
    (let ((existing-item-data (map-get? inventory-items-registry { item-identifier: item-id })))
        (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (verify-inventory-item-exists item-id) ERR-RESOURCE-NOT-FOUND)
        (asserts! (validate-non-negative-number corrected-stock-quantity) ERR-INVALID-QUANTITY-VALUE)
        
        (let ((current-item-data (unwrap-panic existing-item-data)))
            (map-set inventory-items-registry 
                { item-identifier: item-id }
                (merge current-item-data {
                    current-stock-quantity: corrected-stock-quantity,
                    last-modification-timestamp: block-height
                })
            )
            (create-transaction-record item-id "adjust" corrected-stock-quantity)
        )
        (ok true)
    )
)