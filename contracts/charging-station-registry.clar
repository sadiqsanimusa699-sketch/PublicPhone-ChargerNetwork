;; charging-station-registry.clar

;; Track charging port locations with availability, cable types, and power output specifications



;; Constants

(define-constant contract-owner tx-sender)

(define-constant err-owner-only (err u100))

(define-constant err-not-found (err u101))

(define-constant err-already-exists (err u102))

(define-constant err-invalid-data (err u103))

(define-constant err-unauthorized (err u104))

(define-constant err-station-inactive (err u105))

(define-constant err-no-available-ports (err u106))



;; Data Variables

(define-data-var station-counter uint u0)

(define-data-var total-ports uint u0)

(define-data-var available-ports uint u0)



;; Station Status Constants

(define-constant status-active u1)

(define-constant status-maintenance u2)

(define-constant status-inactive u3)



;; Data Maps

(define-map stations

  uint

  {

    owner: principal,

    latitude: int,

    longitude: int,

    address: (string-ascii 200),

    port-count: uint,

    available-count: uint,

    cable-types: (string-ascii 100),

    power-output: uint,

    status: uint,

    created-at: uint,

    last-updated: uint,

    total-charges: uint,

    verified: bool

  }

)



(define-map station-owners

  principal

  (list 50 uint)

)



(define-map port-usage

  { station-id: uint, port-number: uint }

  {

    in-use: bool,

    user: (optional principal),

    start-time: (optional uint),

    cable-type: (string-ascii 20)

  }

)



(define-map station-ratings

  uint

  {

    total-rating: uint,

    rating-count: uint,

    average-rating: uint

  }

)



;; Read-only functions

(define-read-only (get-station (station-id uint))

  (map-get? stations station-id)

)



(define-read-only (get-station-count)

  (ok (var-get station-counter))

)



(define-read-only (get-total-ports)

  (ok (var-get total-ports))

)



(define-read-only (get-available-ports)

  (ok (var-get available-ports))

)



(define-read-only (get-owner-stations (owner principal))

  (ok (default-to (list) (map-get? station-owners owner)))

)



(define-read-only (get-port-status (station-id uint) (port-number uint))

  (map-get? port-usage { station-id: station-id, port-number: port-number })

)



(define-read-only (get-station-rating (station-id uint))

  (map-get? station-ratings station-id)

)



(define-read-only (is-station-available (station-id uint))

  (match (map-get? stations station-id)

    station (ok (and 

      (is-eq (get status station) status-active)

      (> (get available-count station) u0)

    ))

    (err err-not-found)

  )

)



(define-read-only (get-station-utilization (station-id uint))

  (match (map-get? stations station-id)

    station 

      (let (

        (total (get port-count station))

        (available (get available-count station))

        (in-use (- total available))

      )

      (ok {

        total: total,

        in-use: in-use,

        available: available,

        utilization-percent: (/ (* in-use u100) total)

      })

    )

    (err err-not-found)

  )

)



;; Public functions

(define-public (register-station 

  (latitude int)

  (longitude int)

  (address (string-ascii 200))

  (port-count uint)

  (cable-types (string-ascii 100))

  (power-output uint)

)

  (let (

    (station-id (+ (var-get station-counter) u1))

    (current-stations (default-to (list) (map-get? station-owners tx-sender)))

  )

    (asserts! (> port-count u0) (err err-invalid-data))

    (asserts! (> power-output u0) (err err-invalid-data))

    

    (map-set stations station-id {

      owner: tx-sender,

      latitude: latitude,

      longitude: longitude,

      address: address,

      port-count: port-count,

      available-count: port-count,

      cable-types: cable-types,

      power-output: power-output,

      status: status-active,

      created-at: stacks-block-height,

      last-updated: stacks-block-height,

      total-charges: u0,

      verified: false

    })

    

    (map-set station-owners tx-sender (unwrap-panic (as-max-len? (append current-stations station-id) u50)))

    

    (var-set station-counter station-id)

    (var-set total-ports (+ (var-get total-ports) port-count))

    (var-set available-ports (+ (var-get available-ports) port-count))

    

    (ok station-id)

  )

)



(define-public (update-station-status (station-id uint) (new-status uint))

  (let (

    (station (unwrap! (map-get? stations station-id) (err err-not-found)))

  )

    (asserts! (is-eq (get owner station) tx-sender) (err err-unauthorized))

    (asserts! (or (is-eq new-status status-active) 

                  (or (is-eq new-status status-maintenance) 

                      (is-eq new-status status-inactive))) 

              (err err-invalid-data))

    

    (map-set stations station-id (merge station {

      status: new-status,

      last-updated: stacks-block-height

    }))

    

    (ok true)

  )

)



(define-public (start-charging (station-id uint) (port-number uint) (cable-type (string-ascii 20)))

  (let (

    (station (unwrap! (map-get? stations station-id) (err err-not-found)))

    (port (default-to 

      { in-use: false, user: none, start-time: none, cable-type: "" }

      (map-get? port-usage { station-id: station-id, port-number: port-number })

    ))

  )

    (asserts! (is-eq (get status station) status-active) (err err-station-inactive))

    (asserts! (<= port-number (get port-count station)) (err err-invalid-data))

    (asserts! (not (get in-use port)) (err err-no-available-ports))

    (asserts! (> (get available-count station) u0) (err err-no-available-ports))

    

    (map-set port-usage

      { station-id: station-id, port-number: port-number }

      {

        in-use: true,

        user: (some tx-sender),

        start-time: (some stacks-block-height),

        cable-type: cable-type

      }

    )

    

    (map-set stations station-id (merge station {

      available-count: (- (get available-count station) u1),

      total-charges: (+ (get total-charges station) u1),

      last-updated: stacks-block-height

    }))

    

    (var-set available-ports (- (var-get available-ports) u1))

    

    (ok true)

  )

)



(define-public (stop-charging (station-id uint) (port-number uint))

  (let (

    (station (unwrap! (map-get? stations station-id) (err err-not-found)))

    (port (unwrap! (map-get? port-usage { station-id: station-id, port-number: port-number }) (err err-not-found)))

  )

    (asserts! (get in-use port) (err err-invalid-data))

    (asserts! (is-eq (some tx-sender) (get user port)) (err err-unauthorized))

    

    (map-set port-usage

      { station-id: station-id, port-number: port-number }

      {

        in-use: false,

        user: none,

        start-time: none,

        cable-type: ""

      }

    )

    

    (map-set stations station-id (merge station {

      available-count: (+ (get available-count station) u1),

      last-updated: stacks-block-height

    }))

    

    (var-set available-ports (+ (var-get available-ports) u1))

    

    (ok true)

  )

)



(define-public (rate-station (station-id uint) (rating uint))

  (let (

    (station (unwrap! (map-get? stations station-id) (err err-not-found)))

    (current-rating (default-to 

      { total-rating: u0, rating-count: u0, average-rating: u0 }

      (map-get? station-ratings station-id)

    ))

    (new-total (+ (get total-rating current-rating) rating))

    (new-count (+ (get rating-count current-rating) u1))

  )

    (asserts! (and (>= rating u1) (<= rating u5)) (err err-invalid-data))

    

    (map-set station-ratings station-id {

      total-rating: new-total,

      rating-count: new-count,

      average-rating: (/ new-total new-count)

    })

    

    (ok true)

  )

)



(define-public (verify-station (station-id uint))

  (let (

    (station (unwrap! (map-get? stations station-id) (err err-not-found)))

  )

    (asserts! (is-eq tx-sender contract-owner) (err err-owner-only))

    

    (map-set stations station-id (merge station {

      verified: true,

      last-updated: stacks-block-height

    }))

    

    (ok true)

  )

)



(define-public (update-station-info

  (station-id uint)

  (address (string-ascii 200))

  (cable-types (string-ascii 100))

  (power-output uint)

)

  (let (

    (station (unwrap! (map-get? stations station-id) (err err-not-found)))

  )

    (asserts! (is-eq (get owner station) tx-sender) (err err-unauthorized))

    (asserts! (> power-output u0) (err err-invalid-data))

    

    (map-set stations station-id (merge station {

      address: address,

      cable-types: cable-types,

      power-output: power-output,

      last-updated: stacks-block-height

    }))

    

    (ok true)

  )

)



;; title: charging-station-registry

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



