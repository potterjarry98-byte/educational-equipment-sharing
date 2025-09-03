;; Educational Equipment Sharing Smart Contract
;; A resource management platform for schools to share expensive equipment

;; Define constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-EQUIPMENT-NOT-FOUND (err u101))
(define-constant ERR-EQUIPMENT-UNAVAILABLE (err u102))
(define-constant ERR-INVALID-DURATION (err u103))
(define-constant ERR-RESERVATION-NOT-FOUND (err u104))
(define-constant ERR-EQUIPMENT-ALREADY-EXISTS (err u105))
(define-constant ERR-INVALID-SCHOOL (err u106))

;; Define data structures
(define-map equipment
  { equipment-id: uint }
  {
    name: (string-ascii 100),
    category: (string-ascii 50),
    owner-school: principal,
    description: (string-ascii 500),
    is-available: bool,
    daily-rate: uint
  }
)

(define-map reservations
  { reservation-id: uint }
  {
    equipment-id: uint,
    borrower-school: principal,
    start-block: uint,
    end-block: uint,
    status: (string-ascii 20),
    total-cost: uint
  }
)

(define-map school-registry
  { school-address: principal }
  {
    school-name: (string-ascii 100),
    is-verified: bool
  }
)

;; Define data variables
(define-data-var next-equipment-id uint u1)
(define-data-var next-reservation-id uint u1)
(define-data-var contract-owner principal tx-sender)

;; Register a school in the system
(define-public (register-school (school-name (string-ascii 100)))
  (begin
    (map-set school-registry
      { school-address: tx-sender }
      {
        school-name: school-name,
        is-verified: true
      }
    )
    (ok true)
  )
)

;; Add equipment to the sharing platform
(define-public (add-equipment 
    (name (string-ascii 100))
    (category (string-ascii 50))
    (description (string-ascii 500))
    (daily-rate uint)
  )
  (let
    (
      (equipment-id (var-get next-equipment-id))
      (school (unwrap! (map-get? school-registry { school-address: tx-sender }) ERR-INVALID-SCHOOL))
    )
    (begin
      (asserts! (get is-verified school) ERR-NOT-AUTHORIZED)
      (map-set equipment
        { equipment-id: equipment-id }
        {
          name: name,
          category: category,
          owner-school: tx-sender,
          description: description,
          is-available: true,
          daily-rate: daily-rate
        }
      )
      (var-set next-equipment-id (+ equipment-id u1))
      (ok equipment-id)
    )
  )
)

;; Reserve equipment for a specific duration
(define-public (reserve-equipment 
    (equipment-id uint)
    (duration-days uint)
  )
  (let
    (
      (equipment-data (unwrap! (map-get? equipment { equipment-id: equipment-id }) ERR-EQUIPMENT-NOT-FOUND))
      (reservation-id (var-get next-reservation-id))
      (start-block stacks-block-height)
      (end-block (+ stacks-block-height (* duration-days u144))) ;; Assuming ~144 blocks per day
      (total-cost (* (get daily-rate equipment-data) duration-days))
      (school (unwrap! (map-get? school-registry { school-address: tx-sender }) ERR-INVALID-SCHOOL))
    )
    (begin
      (asserts! (get is-verified school) ERR-NOT-AUTHORIZED)
      (asserts! (get is-available equipment-data) ERR-EQUIPMENT-UNAVAILABLE)
      (asserts! (> duration-days u0) ERR-INVALID-DURATION)
      (asserts! (<= duration-days u30) ERR-INVALID-DURATION) ;; Max 30 days
      
      ;; Mark equipment as unavailable
      (map-set equipment
        { equipment-id: equipment-id }
        (merge equipment-data { is-available: false })
      )
      
      ;; Create reservation
      (map-set reservations
        { reservation-id: reservation-id }
        {
          equipment-id: equipment-id,
          borrower-school: tx-sender,
          start-block: start-block,
          end-block: end-block,
          status: "active",
          total-cost: total-cost
        }
      )
      
      (var-set next-reservation-id (+ reservation-id u1))
      (ok reservation-id)
    )
  )
)

;; Return equipment and mark as available
(define-public (return-equipment (reservation-id uint))
  (let
    (
      (reservation (unwrap! (map-get? reservations { reservation-id: reservation-id }) ERR-RESERVATION-NOT-FOUND))
      (equipment-data (unwrap! (map-get? equipment { equipment-id: (get equipment-id reservation) }) ERR-EQUIPMENT-NOT-FOUND))
    )
    (begin
      (asserts! (is-eq (get borrower-school reservation) tx-sender) ERR-NOT-AUTHORIZED)
      (asserts! (is-eq (get status reservation) "active") ERR-RESERVATION-NOT-FOUND)
      
      ;; Update reservation status
      (map-set reservations
        { reservation-id: reservation-id }
        (merge reservation { status: "returned" })
      )
      
      ;; Mark equipment as available
      (map-set equipment
        { equipment-id: (get equipment-id reservation) }
        (merge equipment-data { is-available: true })
      )
      
      (ok true)
    )
  )
)

;; Get equipment details
(define-read-only (get-equipment (equipment-id uint))
  (map-get? equipment { equipment-id: equipment-id })
)

;; Get reservation details
(define-read-only (get-reservation (reservation-id uint))
  (map-get? reservations { reservation-id: reservation-id })
)

;; Get school information
(define-read-only (get-school-info (school-address principal))
  (map-get? school-registry { school-address: school-address })
)

;; Check if equipment is available
(define-read-only (is-equipment-available (equipment-id uint))
  (match (map-get? equipment { equipment-id: equipment-id })
    equipment-data (ok (get is-available equipment-data))
    ERR-EQUIPMENT-NOT-FOUND
  )
)

;; Get next equipment ID
(define-read-only (get-next-equipment-id)
  (var-get next-equipment-id)
)

;; Get next reservation ID
(define-read-only (get-next-reservation-id)
  (var-get next-reservation-id)
)


;; title: equipment-sharing
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

