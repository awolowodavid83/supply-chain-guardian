;; supplier-validator
;; Verifies supplier credentials and certifications, monitors compliance with quality and environmental standards, and manages reputation scoring based on performance history.

(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u1))
(define-constant ERR_INVALID_PARAMS (err u2))
(define-constant ERR_NOT_FOUND (err u3))
(define-constant ERR_ALREADY_EXISTS (err u4))

;; Data maps
(define-map supplier-profiles
    { supplier-id: principal }
    {
        name: (string-utf8 64),
        credentials: (string-utf8 256),
        reputation-score: uint,
        compliance-status: bool,
        registered-at: uint,
        updated-at: uint
    }
)

(define-map compliance-records
    { record-id: (string-ascii 64) }
    {
        supplier-id: principal,
        standard-type: (string-ascii 32),
        status: bool,
        auditor: principal,
        audit-date: uint
    }
)

(define-data-var total-suppliers uint u0)
(define-data-var total-audits uint u0)

;; Public functions
(define-public (register-supplier (supplier-id principal) (name (string-utf8 64)) (credentials (string-utf8 256)))
    (let (
        (current-block block-height)
    )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        (asserts! (> (len name) u0) ERR_INVALID_PARAMS)
        (asserts! (is-none (map-get? supplier-profiles { supplier-id: supplier-id })) ERR_ALREADY_EXISTS)
        
        (map-set supplier-profiles
            { supplier-id: supplier-id }
            {
                name: name,
                credentials: credentials,
                reputation-score: u50,
                compliance-status: false,
                registered-at: current-block,
                updated-at: current-block
            }
        )
        
        (var-set total-suppliers (+ (var-get total-suppliers) u1))
        (ok true)
    )
)

(define-public (update-reputation-score (supplier-id principal) (new-score uint))
    (let (
        (existing-profile (map-get? supplier-profiles { supplier-id: supplier-id }))
        (current-block block-height)
    )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        (asserts! (is-some existing-profile) ERR_NOT_FOUND)
        (asserts! (<= new-score u100) ERR_INVALID_PARAMS)
        
        (map-set supplier-profiles
            { supplier-id: supplier-id }
            (merge (unwrap-panic existing-profile) {
                reputation-score: new-score,
                updated-at: current-block
            })
        )
        
        (ok true)
    )
)

(define-public (record-compliance-audit (record-id (string-ascii 64)) (supplier-id principal) (standard-type (string-ascii 32)) (status bool))
    (let (
        (current-block block-height)
    )
        (asserts! (> (len record-id) u0) ERR_INVALID_PARAMS)
        (asserts! (is-some (map-get? supplier-profiles { supplier-id: supplier-id })) ERR_NOT_FOUND)
        (asserts! (is-none (map-get? compliance-records { record-id: record-id })) ERR_ALREADY_EXISTS)
        
        (map-set compliance-records
            { record-id: record-id }
            {
                supplier-id: supplier-id,
                standard-type: standard-type,
                status: status,
                auditor: tx-sender,
                audit-date: current-block
            }
        )
        
        (var-set total-audits (+ (var-get total-audits) u1))
        (ok true)
    )
)

;; Read-only functions
(define-read-only (get-supplier-profile (supplier-id principal))
    (map-get? supplier-profiles { supplier-id: supplier-id })
)

(define-read-only (get-compliance-record (record-id (string-ascii 64)))
    (map-get? compliance-records { record-id: record-id })
)

(define-read-only (get-contract-stats)
    {
        total-suppliers: (var-get total-suppliers),
        total-audits: (var-get total-audits),
        owner: CONTRACT_OWNER
    }
)
