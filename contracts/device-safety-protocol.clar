;; device-safety-protocol.clar

;; Monitor electrical safety, prevent data theft, and coordinate damaged equipment removal



;; Constants

(define-constant contract-owner tx-sender)

(define-constant err-owner-only (err u200))

(define-constant err-not-found (err u201))

(define-constant err-already-exists (err u202))

(define-constant err-invalid-data (err u203))

(define-constant err-unauthorized (err u204))

(define-constant err-not-verified (err u205))

(define-constant err-already-resolved (err u206))



;; Severity Levels

(define-constant severity-low u1)

(define-constant severity-medium u2)

(define-constant severity-high u3)

(define-constant severity-critical u4)



;; Safety Status

(define-constant safety-safe u1)

(define-constant safety-warning u2)

(define-constant safety-unsafe u3)

(define-constant safety-critical u4)



;; Incident Status

(define-constant status-reported u1)

(define-constant status-investigating u2)

(define-constant status-confirmed u3)

(define-constant status-resolved u4)

(define-constant status-dismissed u5)



;; Data Variables

(define-data-var incident-counter uint u0)

(define-data-var inspector-counter uint u0)

(define-data-var total-incidents uint u0)

(define-data-var resolved-incidents uint u0)



;; Data Maps

(define-map station-safety

  uint

  {

    safety-status: uint,

    voltage-stable: bool,

    current-limited: bool,

    ground-fault-protected: bool,

    data-blocking: bool,

    last-inspection: uint,

    inspection-count: uint,

    incident-count: uint,

    safety-score: uint

  }

)



(define-map safety-incidents

  uint

  {

    station-id: uint,

    reporter: principal,

    severity: uint,

    description: (string-ascii 500),

    status: uint,

    reported-at: uint,

    verified: bool,

    verifier: (optional principal),

    resolution: (optional (string-ascii 500)),

    resolved-at: (optional uint)

  }

)



(define-map incident-reports-by-station

  uint

  (list 100 uint)

)



(define-map inspectors

  principal

  {

    certified: bool,

    certification-date: uint,

    inspections-completed: uint,

    reputation-score: uint

  }

)



(define-map equipment-status

  { station-id: uint, equipment-type: (string-ascii 50) }

  {

    functional: bool,

    last-checked: uint,

    replacement-needed: bool,

    notes: (string-ascii 200)

  }

)



(define-map station-alerts

  uint

  (list 50 { alert-type: (string-ascii 50), timestamp: uint, active: bool })

)



;; Read-only functions

(define-read-only (get-station-safety (station-id uint))

  (map-get? station-safety station-id)

)



(define-read-only (get-incident (incident-id uint))

  (map-get? safety-incidents incident-id)

)



(define-read-only (get-station-incidents (station-id uint))

  (ok (default-to (list) (map-get? incident-reports-by-station station-id)))

)



(define-read-only (get-inspector (inspector principal))

  (map-get? inspectors inspector)

)



(define-read-only (get-equipment-status (station-id uint) (equipment-type (string-ascii 50)))

  (map-get? equipment-status { station-id: station-id, equipment-type: equipment-type })

)



(define-read-only (get-station-alerts (station-id uint))

  (ok (default-to (list) (map-get? station-alerts station-id)))

)



(define-read-only (get-total-incidents)

  (ok (var-get total-incidents))

)



(define-read-only (get-resolved-incidents)

  (ok (var-get resolved-incidents))

)



(define-read-only (is-station-safe (station-id uint))

  (match (map-get? station-safety station-id)

    safety (ok (is-eq (get safety-status safety) safety-safe))

    (ok true)

  )

)



(define-read-only (get-safety-score (station-id uint))

  (match (map-get? station-safety station-id)

    safety (ok (get safety-score safety))

    (ok u0)

  )

)



;; Public functions

(define-public (initialize-station-safety (station-id uint))

  (begin

    (asserts! (is-none (map-get? station-safety station-id)) (err err-already-exists))

    

    (map-set station-safety station-id {

      safety-status: safety-safe,

      voltage-stable: true,

      current-limited: true,

      ground-fault-protected: true,

      data-blocking: true,

      last-inspection: stacks-block-height,

      inspection-count: u0,

      incident-count: u0,

      safety-score: u100

    })

    

    (ok true)

  )

)



(define-public (report-incident

  (station-id uint)

  (severity uint)

  (description (string-ascii 500))

)

  (let (

    (incident-id (+ (var-get incident-counter) u1))

    (current-incidents (default-to (list) (map-get? incident-reports-by-station station-id)))

    (station-safety-data (default-to 

      { 

        safety-status: safety-safe,

        voltage-stable: true,

        current-limited: true,

        ground-fault-protected: true,

        data-blocking: true,

        last-inspection: u0,

        inspection-count: u0,

        incident-count: u0,

        safety-score: u100

      }

      (map-get? station-safety station-id)

    ))

  )

    (asserts! (and (>= severity severity-low) (<= severity severity-critical)) (err err-invalid-data))

    

    (map-set safety-incidents incident-id {

      station-id: station-id,

      reporter: tx-sender,

      severity: severity,

      description: description,

      status: status-reported,

      reported-at: stacks-block-height,

      verified: false,

      verifier: none,

      resolution: none,

      resolved-at: none

    })

    

    (map-set incident-reports-by-station station-id 

      (unwrap-panic (as-max-len? (append current-incidents incident-id) u100))

    )

    

    (map-set station-safety station-id (merge station-safety-data {

      incident-count: (+ (get incident-count station-safety-data) u1),

      safety-status: (if (>= severity severity-high) safety-unsafe (get safety-status station-safety-data))

    }))

    

    (var-set incident-counter incident-id)

    (var-set total-incidents (+ (var-get total-incidents) u1))

    

    (ok incident-id)

  )

)



(define-public (verify-incident (incident-id uint) (is-valid bool))

  (let (

    (incident (unwrap! (map-get? safety-incidents incident-id) (err err-not-found)))

    (inspector-data (default-to 

      { certified: false, certification-date: u0, inspections-completed: u0, reputation-score: u0 }

      (map-get? inspectors tx-sender)

    ))

  )

    (asserts! (get certified inspector-data) (err err-unauthorized))

    (asserts! (not (get verified incident)) (err err-already-exists))

    

    (map-set safety-incidents incident-id (merge incident {

      verified: true,

      verifier: (some tx-sender),

      status: (if is-valid status-confirmed status-dismissed)

    }))

    

    (map-set inspectors tx-sender (merge inspector-data {

      inspections-completed: (+ (get inspections-completed inspector-data) u1)

    }))

    

    (ok true)

  )

)



(define-public (resolve-incident (incident-id uint) (resolution (string-ascii 500)))

  (let (

    (incident (unwrap! (map-get? safety-incidents incident-id) (err err-not-found)))

  )

    (asserts! (get verified incident) (err err-not-verified))

    (asserts! (is-eq (get status incident) status-confirmed) (err err-invalid-data))

    (asserts! (not (is-eq (get status incident) status-resolved)) (err err-already-resolved))

    

    (map-set safety-incidents incident-id (merge incident {

      status: status-resolved,

      resolution: (some resolution),

      resolved-at: (some stacks-block-height)

    }))

    

    (var-set resolved-incidents (+ (var-get resolved-incidents) u1))

    

    (ok true)

  )

)



(define-public (conduct-inspection

  (station-id uint)

  (voltage-stable bool)

  (current-limited bool)

  (ground-fault-protected bool)

  (data-blocking bool)

)

  (let (

    (safety-data (default-to 

      { 

        safety-status: safety-safe,

        voltage-stable: true,

        current-limited: true,

        ground-fault-protected: true,

        data-blocking: true,

        last-inspection: u0,

        inspection-count: u0,

        incident-count: u0,

        safety-score: u100

      }

      (map-get? station-safety station-id)

    ))

    (inspector-data (default-to 

      { certified: false, certification-date: u0, inspections-completed: u0, reputation-score: u0 }

      (map-get? inspectors tx-sender)

    ))

    (safety-checks-passed (+ 

      (if voltage-stable u25 u0)

      (if current-limited u25 u0)

      (if ground-fault-protected u25 u0)

      (if data-blocking u25 u0)

    ))

    (new-safety-status (if (>= safety-checks-passed u75)

      safety-safe

      (if (>= safety-checks-passed u50)

        safety-warning

        safety-unsafe

      )

    ))

  )

    (asserts! (get certified inspector-data) (err err-unauthorized))

    

    (map-set station-safety station-id (merge safety-data {

      safety-status: new-safety-status,

      voltage-stable: voltage-stable,

      current-limited: current-limited,

      ground-fault-protected: ground-fault-protected,

      data-blocking: data-blocking,

      last-inspection: stacks-block-height,

      inspection-count: (+ (get inspection-count safety-data) u1),

      safety-score: safety-checks-passed

    }))

    

    (map-set inspectors tx-sender (merge inspector-data {

      inspections-completed: (+ (get inspections-completed inspector-data) u1),

      reputation-score: (+ (get reputation-score inspector-data) u10)

    }))

    

    (ok true)

  )

)



(define-public (certify-inspector (inspector principal))

  (begin

    (asserts! (is-eq tx-sender contract-owner) (err err-owner-only))

    

    (map-set inspectors inspector {

      certified: true,

      certification-date: stacks-block-height,

      inspections-completed: u0,

      reputation-score: u100

    })

    

    (var-set inspector-counter (+ (var-get inspector-counter) u1))

    

    (ok true)

  )

)



(define-public (update-equipment-status

  (station-id uint)

  (equipment-type (string-ascii 50))

  (functional bool)

  (replacement-needed bool)

  (notes (string-ascii 200))

)

  (let (

    (inspector-data (default-to 

      { certified: false, certification-date: u0, inspections-completed: u0, reputation-score: u0 }

      (map-get? inspectors tx-sender)

    ))

  )

    (asserts! (get certified inspector-data) (err err-unauthorized))

    

    (map-set equipment-status

      { station-id: station-id, equipment-type: equipment-type }

      {

        functional: functional,

        last-checked: stacks-block-height,

        replacement-needed: replacement-needed,

        notes: notes

      }

    )

    

    (ok true)

  )

)



(define-public (add-safety-alert

  (station-id uint)

  (alert-type (string-ascii 50))

)

  (let (

    (current-alerts (default-to (list) (map-get? station-alerts station-id)))

    (new-alert { alert-type: alert-type, timestamp: stacks-block-height, active: true })

  )

    (map-set station-alerts station-id

      (unwrap-panic (as-max-len? (append current-alerts new-alert) u50))

    )

    

    (ok true)

  )

)



(define-public (revoke-inspector (inspector principal))

  (let (

    (inspector-data (unwrap! (map-get? inspectors inspector) (err err-not-found)))

  )

    (asserts! (is-eq tx-sender contract-owner) (err err-owner-only))

    

    (map-set inspectors inspector (merge inspector-data {

      certified: false

    }))

    

    (ok true)

  )

)



;; title: device-safety-protocol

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



