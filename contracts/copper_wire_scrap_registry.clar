;; title: copper_wire_scrap_registry
;; version: 1.0.0
;; summary: Smart contract for Copper Wire Scrap Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-WEIGHT u400)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INACTIVE u503)

(define-data-var contract-owner principal tx-sender)
(define-data-var total-scrap-entries uint u0)
(define-data-var total-weight-kg uint u0)

(define-map scrap-entries
  { entry-id: uint }
  {
    owner: principal,
    weight-kg: uint,
    purity-percentage: uint,
    location: (string-ascii 100),
    created-at: uint,
    is-active: bool
  }
)

(define-map entry-by-owner
  { owner: principal, index: uint }
  { entry-id: uint }
)

(define-map owner-entry-count
  { owner: principal }
  { count: uint }
)

(define-read-only (get-scrap-entry (entry-id uint))
  (map-get? scrap-entries { entry-id: entry-id })
)

(define-read-only (get-owner-entry-count (owner principal))
  (default-to { count: u0 } (map-get? owner-entry-count { owner: owner }))
)

(define-read-only (get-total-registry-stats)
  {
    total-entries: (var-get total-scrap-entries),
    total-weight-kg: (var-get total-weight-kg),
    contract-owner: (var-get contract-owner)
  }
)

(define-public (register-scrap-entry
  (weight-kg uint)
  (purity-percentage uint)
  (location (string-ascii 100))
)
  (let
    (
      (entry-id (+ (var-get total-scrap-entries) u1))
      (current-count (get count (get-owner-entry-count tx-sender)))
    )
    (asserts! (> weight-kg u0) (err ERR-INVALID-WEIGHT))
    (asserts! (<= purity-percentage u100) (err ERR-INVALID-WEIGHT))
    
    (map-set scrap-entries
      { entry-id: entry-id }
      {
        owner: tx-sender,
        weight-kg: weight-kg,
        purity-percentage: purity-percentage,
        location: location,
        created-at: burn-block-height,
        is-active: true
      }
    )
    
    (map-set entry-by-owner
      { owner: tx-sender, index: current-count }
      { entry-id: entry-id }
    )
    
    (map-set owner-entry-count
      { owner: tx-sender }
      { count: (+ current-count u1) }
    )
    
    (var-set total-scrap-entries entry-id)
    (var-set total-weight-kg (+ (var-get total-weight-kg) weight-kg))
    
    (ok entry-id)
  )
)

(define-public (update-entry-status (entry-id uint) (is-active bool))
  (let
    (
      (entry (unwrap! (map-get? scrap-entries { entry-id: entry-id }) (err ERR-NOT-FOUND)))
    )
    (asserts! (is-eq (get owner entry) tx-sender) (err ERR-UNAUTHORIZED))
    
    (map-set scrap-entries
      { entry-id: entry-id }
      (merge entry { is-active: is-active })
    )
    
    (ok true)
  )
)

(define-public (verify-entry (entry-id uint))
  (let
    (
      (entry (unwrap! (map-get? scrap-entries { entry-id: entry-id }) (err ERR-NOT-FOUND)))
    )
    (asserts! (is-eq tx-sender (var-get contract-owner)) (err ERR-UNAUTHORIZED))
    (asserts! (get is-active entry) (err ERR-INACTIVE))
    
    (map-set scrap-entries
      { entry-id: entry-id }
      (merge entry { created-at: burn-block-height })
    )
    
    (ok true)
  )
)

(define-public (transfer-entry-ownership (entry-id uint) (new-owner principal))
  (let
    (
      (entry (unwrap! (map-get? scrap-entries { entry-id: entry-id }) (err ERR-NOT-FOUND)))
    )
    (asserts! (is-eq (get owner entry) tx-sender) (err ERR-UNAUTHORIZED))
    
    (map-set scrap-entries
      { entry-id: entry-id }
      (merge entry { owner: new-owner })
    )
    
    (ok true)
  )
)
