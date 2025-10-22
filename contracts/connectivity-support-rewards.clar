;; connectivity-support-rewards.clar

;; Token incentives for hosts providing charging access, maintenance volunteers, and sustainability sponsors



;; Constants

(define-constant contract-owner tx-sender)

(define-constant err-owner-only (err u400))

(define-constant err-not-found (err u401))

(define-constant err-already-exists (err u402))

(define-constant err-invalid-data (err u403))

(define-constant err-unauthorized (err u404))

(define-constant err-insufficient-balance (err u405))

(define-constant err-already-claimed (err u406))

(define-constant err-not-eligible (err u407))



;; Reward Types

(define-constant reward-host u1)

(define-constant reward-maintenance u2)

(define-constant reward-sponsor u3)

(define-constant reward-user-loyalty u4)

(define-constant reward-renewable u5)



;; Tier Levels

(define-constant tier-bronze u1)

(define-constant tier-silver u2)

(define-constant tier-gold u3)

(define-constant tier-platinum u4)

(define-constant tier-diamond u5)



;; Reward Amounts (in micro-tokens)

(define-constant host-reward-base u1000000)

(define-constant maintenance-reward-base u500000)

(define-constant sponsor-reward-base u2000000)

(define-constant loyalty-reward-base u100000)

(define-constant renewable-bonus u250000)



;; Data Variables

(define-data-var total-rewards-distributed uint u0)

(define-data-var total-participants uint u0)

(define-data-var reward-pool uint u10000000000)

(define-data-var min-maintenance-tasks uint u5)



;; Data Maps

(define-map participant-profile

  principal

  {

    role: uint,

    tier: uint,

    total-earned: uint,

    tasks-completed: uint,

    stations-hosted: uint,

    last-claim: uint,

    reputation-score: uint,

    active: bool

  }

)



(define-map host-rewards

  { host: principal, station-id: uint }

  {

    monthly-reward: uint,

    total-claimed: uint,

    uptime-percentage: uint,

    quality-score: uint,

    last-claim-period: uint,

    eligible: bool

  }

)



(define-map maintenance-tasks

  uint

  {

    volunteer: principal,

    station-id: uint,

    task-type: (string-ascii 100),

    completed-at: uint,

    verified: bool,

    reward-amount: uint,

    claimed: bool

  }

)



(define-map task-counter

  principal

  uint

)



(define-map sponsor-contributions

  { sponsor: principal, contribution-id: uint }

  {

    amount: uint,

    station-id: (optional uint),

    contribution-type: (string-ascii 50),

    timestamp: uint,

    reward-multiplier: uint,

    matched: bool

  }

)



(define-map sponsor-contribution-counter

  principal

  uint

)



(define-map user-loyalty

  principal

  {

    charges-count: uint,

    renewable-charges: uint,

    total-kwh: uint,

    loyalty-points: uint,

    tier: uint,

    last-reward: uint

  }

)



(define-map reward-claims

  { participant: principal, claim-id: uint }

  {

    reward-type: uint,

    amount: uint,

    claimed-at: uint,

    reference-id: uint

  }

)



(define-map participant-claim-counter

  principal

  uint

)



(define-map tier-benefits

  uint

  {

    multiplier: uint,

    bonus-percentage: uint,

    priority-support: bool,

    special-access: bool

  }

)



;; Read-only functions

(define-read-only (get-participant-profile (participant principal))

  (map-get? participant-profile participant)

)



(define-read-only (get-host-rewards (host principal) (station-id uint))

  (map-get? host-rewards { host: host, station-id: station-id })

)



(define-read-only (get-maintenance-task (task-id uint))

  (map-get? maintenance-tasks task-id)

)



(define-read-only (get-sponsor-contribution (sponsor principal) (contribution-id uint))

  (map-get? sponsor-contributions { sponsor: sponsor, contribution-id: contribution-id })

)



(define-read-only (get-user-loyalty (user principal))

  (map-get? user-loyalty user)

)



(define-read-only (get-reward-pool)

  (ok (var-get reward-pool))

)



(define-read-only (get-total-rewards-distributed)

  (ok (var-get total-rewards-distributed))

)



(define-read-only (get-tier-benefits (tier uint))

  (map-get? tier-benefits tier)

)



(define-read-only (calculate-host-reward (uptime-percentage uint) (quality-score uint))

  (let (

    (base-reward host-reward-base)

    (uptime-bonus (/ (* base-reward uptime-percentage) u100))

    (quality-bonus (/ (* base-reward quality-score) u100))

  )

    (ok (+ base-reward (+ uptime-bonus quality-bonus)))

  )

)



(define-read-only (get-participant-tier (participant principal))

  (match (map-get? participant-profile participant)

    profile (ok (get tier profile))

    (ok tier-bronze)

  )

)



;; Public functions

(define-public (register-participant (role uint))

  (begin

    (asserts! (is-none (map-get? participant-profile tx-sender)) (err err-already-exists))

    (asserts! (and (>= role reward-host) (<= role reward-renewable)) (err err-invalid-data))

    

    (map-set participant-profile tx-sender {

      role: role,

      tier: tier-bronze,

      total-earned: u0,

      tasks-completed: u0,

      stations-hosted: u0,

      last-claim: u0,

      reputation-score: u100,

      active: true

    })

    

    (var-set total-participants (+ (var-get total-participants) u1))

    

    (ok true)

  )

)



(define-public (register-host-station

  (station-id uint)

  (uptime-percentage uint)

  (quality-score uint)

)

  (let (

    (profile (unwrap! (map-get? participant-profile tx-sender) (err err-not-found)))

  )

    (asserts! (is-eq (get role profile) reward-host) (err err-unauthorized))

    (asserts! (<= uptime-percentage u100) (err err-invalid-data))

    (asserts! (<= quality-score u100) (err err-invalid-data))

    

    (map-set host-rewards

      { host: tx-sender, station-id: station-id }

      {

        monthly-reward: host-reward-base,

        total-claimed: u0,

        uptime-percentage: uptime-percentage,

        quality-score: quality-score,

        last-claim-period: u0,

        eligible: true

      }

    )

    

    (map-set participant-profile tx-sender (merge profile {

      stations-hosted: (+ (get stations-hosted profile) u1)

    }))

    

    (ok true)

  )

)



(define-public (claim-host-reward (station-id uint) (current-period uint))

  (let (

    (profile (unwrap! (map-get? participant-profile tx-sender) (err err-not-found)))

    (host-data (unwrap! (map-get? host-rewards { host: tx-sender, station-id: station-id }) (err err-not-found)))

    (tier-data (default-to 

      { multiplier: u100, bonus-percentage: u0, priority-support: false, special-access: false }

      (map-get? tier-benefits (get tier profile))

    ))

    (base-reward (unwrap! (calculate-host-reward 

      (get uptime-percentage host-data) 

      (get quality-score host-data)

    ) (err err-invalid-data)))

    (tier-bonus (/ (* base-reward (get bonus-percentage tier-data)) u100))

    (final-reward (+ base-reward tier-bonus))

  )

    (asserts! (get eligible host-data) (err err-not-eligible))

    (asserts! (not (is-eq current-period (get last-claim-period host-data))) (err err-already-claimed))

    (asserts! (>= (var-get reward-pool) final-reward) (err err-insufficient-balance))

    

    (map-set host-rewards

      { host: tx-sender, station-id: station-id }

      (merge host-data {

        total-claimed: (+ (get total-claimed host-data) final-reward),

        last-claim-period: current-period

      })

    )

    

    (map-set participant-profile tx-sender (merge profile {

      total-earned: (+ (get total-earned profile) final-reward),

      last-claim: stacks-block-height

    }))

    

    (var-set reward-pool (- (var-get reward-pool) final-reward))

    (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) final-reward))

    

    (ok final-reward)

  )

)



(define-public (submit-maintenance-task

  (station-id uint)

  (task-type (string-ascii 100))

)

  (let (

    (profile (unwrap! (map-get? participant-profile tx-sender) (err err-not-found)))

    (task-count (default-to u0 (map-get? task-counter tx-sender)))

    (task-id (+ task-count u1))

  )

    (map-set maintenance-tasks task-id {

      volunteer: tx-sender,

      station-id: station-id,

      task-type: task-type,

      completed-at: stacks-block-height,

      verified: false,

      reward-amount: maintenance-reward-base,

      claimed: false

    })

    

    (map-set task-counter tx-sender task-id)

    

    (map-set participant-profile tx-sender (merge profile {

      tasks-completed: (+ (get tasks-completed profile) u1)

    }))

    

    (ok task-id)

  )

)



(define-public (verify-maintenance-task (task-id uint) (approved bool))

  (let (

    (task (unwrap! (map-get? maintenance-tasks task-id) (err err-not-found)))

  )

    (asserts! (is-eq tx-sender contract-owner) (err err-owner-only))

    (asserts! (not (get verified task)) (err err-already-exists))

    

    (map-set maintenance-tasks task-id (merge task {

      verified: approved

    }))

    

    (ok true)

  )

)



(define-public (claim-maintenance-reward (task-id uint))

  (let (

    (task (unwrap! (map-get? maintenance-tasks task-id) (err err-not-found)))

    (profile (unwrap! (map-get? participant-profile tx-sender) (err err-not-found)))

    (reward-amount (get reward-amount task))

  )

    (asserts! (is-eq (get volunteer task) tx-sender) (err err-unauthorized))

    (asserts! (get verified task) (err err-not-eligible))

    (asserts! (not (get claimed task)) (err err-already-claimed))

    (asserts! (>= (var-get reward-pool) reward-amount) (err err-insufficient-balance))

    

    (map-set maintenance-tasks task-id (merge task {

      claimed: true

    }))

    

    (map-set participant-profile tx-sender (merge profile {

      total-earned: (+ (get total-earned profile) reward-amount),

      last-claim: stacks-block-height

    }))

    

    (var-set reward-pool (- (var-get reward-pool) reward-amount))

    (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) reward-amount))

    

    (ok reward-amount)

  )

)



(define-public (register-sponsor-contribution

  (amount uint)

  (station-id (optional uint))

  (contribution-type (string-ascii 50))

)

  (let (

    (profile (unwrap! (map-get? participant-profile tx-sender) (err err-not-found)))

    (contribution-count (default-to u0 (map-get? sponsor-contribution-counter tx-sender)))

    (contribution-id (+ contribution-count u1))

    (reward-multiplier (if (>= amount u5000000) u3 (if (>= amount u1000000) u2 u1)))

  )

    (asserts! (> amount u0) (err err-invalid-data))

    

    (map-set sponsor-contributions

      { sponsor: tx-sender, contribution-id: contribution-id }

      {

        amount: amount,

        station-id: station-id,

        contribution-type: contribution-type,

        timestamp: stacks-block-height,

        reward-multiplier: reward-multiplier,

        matched: false

      }

    )

    

    (map-set sponsor-contribution-counter tx-sender contribution-id)

    

    (let (

      (sponsor-reward (* sponsor-reward-base reward-multiplier))

    )

      (map-set participant-profile tx-sender (merge profile {

        total-earned: (+ (get total-earned profile) sponsor-reward)

      }))

      

      (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) sponsor-reward))

    )

    

    (ok contribution-id)

  )

)



(define-public (track-user-charge (renewable bool) (kwh uint))

  (let (

    (loyalty-data (default-to 

      { charges-count: u0, renewable-charges: u0, total-kwh: u0, loyalty-points: u0, tier: tier-bronze, last-reward: u0 }

      (map-get? user-loyalty tx-sender)

    ))

    (new-charges (+ (get charges-count loyalty-data) u1))

    (new-renewable (if renewable (+ (get renewable-charges loyalty-data) u1) (get renewable-charges loyalty-data)))

    (new-kwh (+ (get total-kwh loyalty-data) kwh))

    (points-earned (if renewable u20 u10))

    (new-points (+ (get loyalty-points loyalty-data) points-earned))

    (new-tier (if (>= new-points u1000) tier-platinum

              (if (>= new-points u500) tier-gold

              (if (>= new-points u200) tier-silver tier-bronze))))

  )

    (map-set user-loyalty tx-sender {

      charges-count: new-charges,

      renewable-charges: new-renewable,

      total-kwh: new-kwh,

      loyalty-points: new-points,

      tier: new-tier,

      last-reward: stacks-block-height

    })

    

    (ok new-points)

  )

)



(define-public (upgrade-participant-tier (participant principal) (new-tier uint))

  (let (

    (profile (unwrap! (map-get? participant-profile participant) (err err-not-found)))

  )

    (asserts! (is-eq tx-sender contract-owner) (err err-owner-only))

    (asserts! (and (>= new-tier tier-bronze) (<= new-tier tier-diamond)) (err err-invalid-data))

    (asserts! (> new-tier (get tier profile)) (err err-invalid-data))

    

    (map-set participant-profile participant (merge profile {

      tier: new-tier

    }))

    

    (ok true)

  )

)



(define-public (fund-reward-pool (amount uint))

  (begin

    (asserts! (is-eq tx-sender contract-owner) (err err-owner-only))

    (asserts! (> amount u0) (err err-invalid-data))

    

    (var-set reward-pool (+ (var-get reward-pool) amount))

    

    (ok true)

  )

)



(define-public (initialize-tier-benefits)

  (begin

    (asserts! (is-eq tx-sender contract-owner) (err err-owner-only))

    

    (map-set tier-benefits tier-bronze { multiplier: u100, bonus-percentage: u0, priority-support: false, special-access: false })

    (map-set tier-benefits tier-silver { multiplier: u110, bonus-percentage: u10, priority-support: false, special-access: false })

    (map-set tier-benefits tier-gold { multiplier: u125, bonus-percentage: u25, priority-support: true, special-access: false })

    (map-set tier-benefits tier-platinum { multiplier: u150, bonus-percentage: u50, priority-support: true, special-access: true })

    (map-set tier-benefits tier-diamond { multiplier: u200, bonus-percentage: u100, priority-support: true, special-access: true })

    

    (ok true)

  )

)



;; title: connectivity-support-rewards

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



