;; title: sports_equipment_rental_registry
;; version: 1.0.0
;; summary: Smart contract for Sports Equipment Rental Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ITEM-UNAVAILABLE u402)
(define-constant ERR-INVALID-RENTAL u403)
(define-constant ERR-ALREADY-EXISTS u405)

(define-data-var total-equipment uint u0)
(define-data-var total-rentals uint u0)

(define-map equipment
  { equipment-id: uint }
  {
    name: (string-ascii 100),
    owner: principal,
    daily-rate: uint,
    available: bool,
    created-at: uint
  }
)

(define-map rentals
  { rental-id: uint }
  {
    equipment-id: uint,
    renter: principal,
    rental-start: uint,
    rental-end: uint,
    total-cost: uint,
    returned: bool
  }
)

(define-map user-rentals
  { renter: principal }
  { rental-ids: (list 100 uint) }
)

(define-public (register-equipment (name (string-ascii 100)) (daily-rate uint))
  (let
    (
      (equipment-id (+ (var-get total-equipment) u1))
    )
    (if (> daily-rate u0)
      (begin
        (map-set equipment
          { equipment-id: equipment-id }
          {
            name: name,
            owner: tx-sender,
            daily-rate: daily-rate,
            available: true,
            created-at: burn-block-height
          }
        )
        (var-set total-equipment equipment-id)
        (ok equipment-id)
      )
      (err ERR-INVALID-RENTAL)
    )
  )
)

(define-public (rent-equipment (equipment-id uint) (days uint))
  (let
    (
      (equip (map-get? equipment { equipment-id: equipment-id }))
      (rental-id (+ (var-get total-rentals) u1))
      (daily-rate (default-to u0 (get daily-rate equip)))
      (total-cost (* daily-rate days))
    )
    (match equip
      item-data
      (if (get available item-data)
        (begin
          (map-set rentals
            { rental-id: rental-id }
            {
              equipment-id: equipment-id,
              renter: tx-sender,
              rental-start: burn-block-height,
              rental-end: (+ burn-block-height (* days u144)),
              total-cost: total-cost,
              returned: false
            }
          )
          (map-set equipment
            { equipment-id: equipment-id }
            (merge item-data { available: false })
          )
          (var-set total-rentals rental-id)
          (ok rental-id)
        )
        (err ERR-ITEM-UNAVAILABLE)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (return-equipment (rental-id uint))
  (let
    (
      (rental (map-get? rentals { rental-id: rental-id }))
      (equipment-id (default-to u0 (get equipment-id rental)))
      (equip (map-get? equipment { equipment-id: equipment-id }))
    )
    (match rental
      rental-data
      (if (and
            (is-eq (get renter rental-data) tx-sender)
            (not (get returned rental-data))
          )
        (begin
          (map-set rentals
            { rental-id: rental-id }
            (merge rental-data { returned: true })
          )
          (map-set equipment
            { equipment-id: equipment-id }
            (merge (default-to
              { name: "default", owner: tx-sender, daily-rate: u0, available: false, created-at: u0 }
              equip
            ) { available: true })
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (get-equipment (equipment-id uint))
  (map-get? equipment { equipment-id: equipment-id })
)

(define-read-only (get-rental (rental-id uint))
  (map-get? rentals { rental-id: rental-id })
)

(define-read-only (get-equipment-availability (equipment-id uint))
  (let
    (
      (equip (map-get? equipment { equipment-id: equipment-id }))
    )
    (match equip
      item-data
      (ok (get available item-data))
      (err ERR-NOT-FOUND)
    )
  )
)
