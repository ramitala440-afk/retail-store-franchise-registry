;; title: retail_store_franchise_registry
;; version: 1.0.0
;; summary: Smart contract for Retail Store Franchise Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u403)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

(define-data-var contract-owner principal tx-sender)
(define-data-var total-franchises uint u0)

(define-map franchises
  { franchise-id: uint }
  {
    name: (string-ascii 100),
    owner: principal,
    location: (string-ascii 150),
    created-at: uint,
    status: (string-ascii 20),
    revenue-usd: uint
  }
)

(define-map franchise-addresses
  { address: principal }
  { franchise-id: uint }
)

(define-map compliance-records
  { franchise-id: uint }
  {
    inspection-date: uint,
    inspection-status: (string-ascii 20),
    violations: uint
  }
)

(define-public (register-franchise (name (string-ascii 100)) (location (string-ascii 150)) (revenue uint))
  (let ((franchise-id (+ (var-get total-franchises) u1)))
    (if (> (len name) u0)
      (begin
        (map-set franchises
          { franchise-id: franchise-id }
          {
            name: name,
            owner: tx-sender,
            location: location,
            created-at: burn-block-height,
            status: "active",
            revenue-usd: revenue
          }
        )
        (map-set franchise-addresses
          { address: tx-sender }
          { franchise-id: franchise-id }
        )
        (var-set total-franchises franchise-id)
        (ok franchise-id)
      )
      (err ERR-INVALID-INPUT)
    )
  )
)

(define-public (update-franchise-status (franchise-id uint) (new-status (string-ascii 20)))
  (let ((franchise (map-get? franchises { franchise-id: franchise-id })))
    (match franchise
      franchise-data
      (if (is-eq (get owner franchise-data) tx-sender)
        (begin
          (map-set franchises
            { franchise-id: franchise-id }
            (merge franchise-data { status: new-status })
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (record-inspection (franchise-id uint) (status (string-ascii 20)) (violations uint))
  (if (is-eq tx-sender (var-get contract-owner))
    (let ((franchise (map-get? franchises { franchise-id: franchise-id })))
      (match franchise
        franchise-data
        (begin
          (map-set compliance-records
            { franchise-id: franchise-id }
            {
              inspection-date: burn-block-height,
              inspection-status: status,
              violations: violations
            }
          )
          (ok true)
        )
        (err ERR-NOT-FOUND)
      )
    )
    (err ERR-UNAUTHORIZED)
  )
)

(define-public (update-revenue (franchise-id uint) (new-revenue uint))
  (let ((franchise (map-get? franchises { franchise-id: franchise-id })))
    (match franchise
      franchise-data
      (if (is-eq (get owner franchise-data) tx-sender)
        (begin
          (map-set franchises
            { franchise-id: franchise-id }
            (merge franchise-data { revenue-usd: new-revenue })
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (get-franchise (franchise-id uint))
  (map-get? franchises { franchise-id: franchise-id })
)

(define-read-only (get-compliance-record (franchise-id uint))
  (map-get? compliance-records { franchise-id: franchise-id })
)

(define-read-only (get-franchises-count)
  (ok (var-get total-franchises))
)
