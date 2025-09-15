;; product-tracer
;; Tracks product journey through the supply chain, records authenticity certificates, and manages batch information with immutable provenance records from origin to delivery.

(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u1))
(define-constant ERR_INVALID_PARAMS (err u2))
(define-constant ERR_NOT_FOUND (err u3))
(define-constant ERR_ALREADY_EXISTS (err u4))

;; Data maps and variables
(define-map product-records
    { product-id: (string-ascii 64) }
    { 
        batch-id: (string-ascii 32),
        origin: (string-utf8 128),
        destination: (string-utf8 128),
        status: (string-ascii 32),
        owner: principal,
        created-at: uint,
        updated-at: uint
    }
)

(define-map authenticity-certificates
    { cert-id: (string-ascii 64) }
    {
        product-id: (string-ascii 64),
        issuer: principal,
        verified: bool,
        issued-at: uint
    }
)

(define-data-var total-products uint u0)
(define-data-var total-certificates uint u0)

;; Public functions
(define-public (register-product (product-id (string-ascii 64)) (batch-id (string-ascii 32)) (origin (string-utf8 128)))
    (let (
        (caller tx-sender)
        (current-block block-height)
    )
        (asserts! (> (len product-id) u0) ERR_INVALID_PARAMS)
        (asserts! (> (len batch-id) u0) ERR_INVALID_PARAMS)
        (asserts! (is-none (map-get? product-records { product-id: product-id })) ERR_ALREADY_EXISTS)
        
        (map-set product-records
            { product-id: product-id }
            {
                batch-id: batch-id,
                origin: origin,
                destination: u"",
                status: "registered",
                owner: caller,
                created-at: current-block,
                updated-at: current-block
            }
        )
        
        (var-set total-products (+ (var-get total-products) u1))
        (ok true)
    )
)

(define-public (update-product-status (product-id (string-ascii 64)) (new-status (string-ascii 32)) (destination (string-utf8 128)))
    (let (
        (caller tx-sender)
        (existing-record (map-get? product-records { product-id: product-id }))
        (current-block block-height)
    )
        (asserts! (is-some existing-record) ERR_NOT_FOUND)
        (asserts! (is-eq caller (get owner (unwrap-panic existing-record))) ERR_NOT_AUTHORIZED)
        
        (map-set product-records
            { product-id: product-id }
            (merge (unwrap-panic existing-record) {
                status: new-status,
                destination: destination,
                updated-at: current-block
            })
        )
        
        (ok true)
    )
)

(define-public (issue-certificate (cert-id (string-ascii 64)) (product-id (string-ascii 64)))
    (let (
        (caller tx-sender)
        (current-block block-height)
    )
        (asserts! (> (len cert-id) u0) ERR_INVALID_PARAMS)
        (asserts! (is-some (map-get? product-records { product-id: product-id })) ERR_NOT_FOUND)
        (asserts! (is-none (map-get? authenticity-certificates { cert-id: cert-id })) ERR_ALREADY_EXISTS)
        
        (map-set authenticity-certificates
            { cert-id: cert-id }
            {
                product-id: product-id,
                issuer: caller,
                verified: true,
                issued-at: current-block
            }
        )
        
        (var-set total-certificates (+ (var-get total-certificates) u1))
        (ok true)
    )
)

;; Read-only functions
(define-read-only (get-product-record (product-id (string-ascii 64)))
    (map-get? product-records { product-id: product-id })
)

(define-read-only (get-certificate (cert-id (string-ascii 64)))
    (map-get? authenticity-certificates { cert-id: cert-id })
)

(define-read-only (get-contract-stats)
    {
        total-products: (var-get total-products),
        total-certificates: (var-get total-certificates),
        owner: CONTRACT_OWNER
    }
)
