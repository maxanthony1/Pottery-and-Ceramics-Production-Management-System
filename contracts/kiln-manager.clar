;; Kiln Management Contract
;; Manages kiln firing schedules, temperature monitoring, and capacity tracking

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-INVALID-INPUT (err u102))
(define-constant ERR-ALREADY-EXISTS (err u103))
(define-constant ERR-KILN-BUSY (err u104))
(define-constant ERR-INSUFFICIENT-FUNDS (err u105))

;; Data Variables
(define-data-var next-kiln-id uint u1)
(define-data-var next-firing-id uint u1)

;; Data Maps
(define-map kilns uint {
  owner: principal,
  name: (string-ascii 50),
  max-temperature: uint,
  capacity: uint,
  status: (string-ascii 20),
  created-at: uint
})

(define-map firings uint {
  kiln-id: uint,
  owner: principal,
  temperature: uint,
  duration: uint,
  description: (string-ascii 200),
  status: (string-ascii 20),
  start-time: (optional uint),
  end-time: (optional uint),
  cost: uint,
  created-at: uint
})

(define-map temperature-logs uint {
  firing-id: uint,
  timestamp: uint,
  temperature: uint,
  recorded-by: principal
})

(define-map kiln-operators uint principal)

;; Private Functions
(define-private (is-kiln-owner (kiln-id uint) (user principal))
  (match (map-get? kilns kiln-id)
    kiln (is-eq (get owner kiln) user)
    false))

(define-private (is-firing-owner (firing-id uint) (user principal))
  (match (map-get? firings firing-id)
    firing (is-eq (get owner firing) user)
    false))

(define-private (is-valid-temperature (temp uint))
  (and (> temp u0) (<= temp u1400)))

(define-private (is-valid-duration (duration uint))
  (and (> duration u0) (<= duration u72)))

;; Public Functions

;; Register a new kiln
(define-public (register-kiln (name (string-ascii 50)) (max-temp uint) (capacity uint))
  (let ((kiln-id (var-get next-kiln-id)))
    (asserts! (> (len name) u0) ERR-INVALID-INPUT)
    (asserts! (is-valid-temperature max-temp) ERR-INVALID-INPUT)
    (asserts! (> capacity u0) ERR-INVALID-INPUT)

    (map-set kilns kiln-id {
      owner: tx-sender,
      name: name,
      max-temperature: max-temp,
      capacity: capacity,
      status: "available",
      created-at: block-height
    })

    (var-set next-kiln-id (+ kiln-id u1))
    (ok kiln-id)))

;; Schedule a firing session
(define-public (schedule-firing (kiln-id uint) (temperature uint) (duration uint) (description (string-ascii 200)))
  (let ((firing-id (var-get next-firing-id))
        (kiln (unwrap! (map-get? kilns kiln-id) ERR-NOT-FOUND)))

    (asserts! (is-valid-temperature temperature) ERR-INVALID-INPUT)
    (asserts! (is-valid-duration duration) ERR-INVALID-INPUT)
    (asserts! (<= temperature (get max-temperature kiln)) ERR-INVALID-INPUT)
    (asserts! (is-eq (get status kiln) "available") ERR-KILN-BUSY)

    (let ((cost (calculate-firing-cost temperature duration)))
      (map-set firings firing-id {
        kiln-id: kiln-id,
        owner: tx-sender,
        temperature: temperature,
        duration: duration,
        description: description,
        status: "scheduled",
        start-time: none,
        end-time: none,
        cost: cost,
        created-at: block-height
      })

      (map-set kilns kiln-id (merge kiln { status: "scheduled" }))
      (var-set next-firing-id (+ firing-id u1))
      (ok firing-id))))

;; Start a firing session
(define-public (start-firing (firing-id uint))
  (let ((firing (unwrap! (map-get? firings firing-id) ERR-NOT-FOUND)))
    (asserts! (is-firing-owner firing-id tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status firing) "scheduled") ERR-INVALID-INPUT)

    (let ((kiln-id (get kiln-id firing))
          (kiln (unwrap! (map-get? kilns kiln-id) ERR-NOT-FOUND)))

      (map-set firings firing-id (merge firing {
        status: "firing",
        start-time: (some block-height)
      }))

      (map-set kilns kiln-id (merge kiln { status: "firing" }))
      (ok true))))

;; Complete a firing session
(define-public (complete-firing (firing-id uint))
  (let ((firing (unwrap! (map-get? firings firing-id) ERR-NOT-FOUND)))
    (asserts! (is-firing-owner firing-id tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status firing) "firing") ERR-INVALID-INPUT)

    (let ((kiln-id (get kiln-id firing))
          (kiln (unwrap! (map-get? kilns kiln-id) ERR-NOT-FOUND)))

      (map-set firings firing-id (merge firing {
        status: "completed",
        end-time: (some block-height)
      }))

      (map-set kilns kiln-id (merge kiln { status: "available" }))
      (ok true))))

;; Cancel a firing session
(define-public (cancel-firing (firing-id uint))
  (let ((firing (unwrap! (map-get? firings firing-id) ERR-NOT-FOUND)))
    (asserts! (is-firing-owner firing-id tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status firing) "scheduled") ERR-INVALID-INPUT)

    (let ((kiln-id (get kiln-id firing))
          (kiln (unwrap! (map-get? kilns kiln-id) ERR-NOT-FOUND)))

      (map-set firings firing-id (merge firing { status: "cancelled" }))
      (map-set kilns kiln-id (merge kiln { status: "available" }))
      (ok true))))

;; Log temperature reading
(define-public (log-temperature (firing-id uint) (temperature uint))
  (let ((firing (unwrap! (map-get? firings firing-id) ERR-NOT-FOUND)))
    (asserts! (is-firing-owner firing-id tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status firing) "firing") ERR-INVALID-INPUT)
    (asserts! (is-valid-temperature temperature) ERR-INVALID-INPUT)

    (map-set temperature-logs block-height {
      firing-id: firing-id,
      timestamp: block-height,
      temperature: temperature,
      recorded-by: tx-sender
    })
    (ok true)))

;; Update kiln status
(define-public (update-kiln-status (kiln-id uint) (new-status (string-ascii 20)))
  (let ((kiln (unwrap! (map-get? kilns kiln-id) ERR-NOT-FOUND)))
    (asserts! (is-kiln-owner kiln-id tx-sender) ERR-NOT-AUTHORIZED)

    (map-set kilns kiln-id (merge kiln { status: new-status }))
    (ok true)))

;; Calculate firing cost based on temperature and duration
(define-private (calculate-firing-cost (temperature uint) (duration uint))
  (let ((base-cost u1000000)
        (temp-multiplier (/ temperature u100))
        (duration-multiplier duration))
    (* base-cost (* temp-multiplier duration-multiplier))))

;; Read-only Functions

;; Get kiln details
(define-read-only (get-kiln (kiln-id uint))
  (map-get? kilns kiln-id))

;; Get firing details
(define-read-only (get-firing (firing-id uint))
  (map-get? firings firing-id))

;; Get temperature log
(define-read-only (get-temperature-log (timestamp uint))
  (map-get? temperature-logs timestamp))

;; Get available kilns
(define-read-only (get-available-kilns)
  (ok "Use off-chain indexing to query available kilns"))

;; Get firing cost estimate
(define-read-only (estimate-firing-cost (temperature uint) (duration uint))
  (begin
    (asserts! (is-valid-temperature temperature) ERR-INVALID-INPUT)
    (asserts! (is-valid-duration duration) ERR-INVALID-INPUT)
    (ok (calculate-firing-cost temperature duration))))

;; Get kiln utilization stats
(define-read-only (get-kiln-stats (kiln-id uint))
  (match (map-get? kilns kiln-id)
    kiln (ok {
      kiln-id: kiln-id,
      owner: (get owner kiln),
      name: (get name kiln),
      status: (get status kiln),
      max-temperature: (get max-temperature kiln),
      capacity: (get capacity kiln)
    })
    ERR-NOT-FOUND))

;; Check if user owns kiln
(define-read-only (is-kiln-owner-check (kiln-id uint) (user principal))
  (is-kiln-owner kiln-id user))

;; Check if user owns firing
(define-read-only (is-firing-owner-check (firing-id uint) (user principal))
  (is-firing-owner firing-id user))

;; Get next available IDs
(define-read-only (get-next-kiln-id)
  (var-get next-kiln-id))

(define-read-only (get-next-firing-id)
  (var-get next-firing-id))
