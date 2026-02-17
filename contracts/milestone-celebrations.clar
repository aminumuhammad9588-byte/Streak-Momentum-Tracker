;; Milestone Celebrations Contract
;; Manages achievement milestones and celebration triggers
;; Rewards users at 7, 30, and 90-day streak marks

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-claimed (err u202))
(define-constant err-not-eligible (err u203))
(define-constant err-invalid-milestone (err u204))
(define-constant err-unauthorized (err u205))

;; Milestone thresholds
(define-constant milestone-bronze u7)   ;; 7 days
(define-constant milestone-silver u30)  ;; 30 days
(define-constant milestone-gold u90)    ;; 90 days

;; Reward amounts (in micro-units)
(define-constant reward-bronze u100)
(define-constant reward-silver u500)
(define-constant reward-gold u1500)

;; Data Variables
(define-data-var total-milestones-reached uint u0)
(define-data-var total-rewards-distributed uint u0)
(define-data-var bronze-achievers uint u0)
(define-data-var silver-achievers uint u0)
(define-data-var gold-achievers uint u0)

;; Data Maps

;; User milestone achievements
(define-map user-milestones
  { user: principal }
  {
    bronze-achieved: bool,
    bronze-date: uint,
    silver-achieved: bool,
    silver-date: uint,
    gold-achieved: bool,
    gold-date: uint,
    total-milestones: uint,
    last-milestone: uint
  }
)

;; Milestone claim history
(define-map milestone-claims
  { user: principal, milestone-type: (string-ascii 20) }
  {
    claimed: bool,
    claim-date: uint,
    streak-at-claim: uint,
    reward-amount: uint
  }
)

;; Celebration events log
(define-map celebration-events
  { user: principal, event-id: uint }
  {
    event-type: (string-ascii 20),
    timestamp: uint,
    streak-count: uint,
    message: (string-ascii 100),
    is-special: bool
  }
)

;; User achievement stats
(define-map achievement-stats
  { user: principal }
  {
    total-celebrations: uint,
    total-rewards: uint,
    first-milestone-date: uint,
    latest-milestone-date: uint,
    achievement-score: uint
  }
)

;; Leaderboard tracking
(define-map leaderboard-entries
  { user: principal }
  {
    rank: uint,
    total-score: uint,
    milestones-count: uint,
    last-updated: uint
  }
)

;; Read-only functions

;; Get user's milestone achievements
(define-read-only (get-milestones (user principal))
  (ok (default-to
    {
      bronze-achieved: false,
      bronze-date: u0,
      silver-achieved: false,
      silver-date: u0,
      gold-achieved: false,
      gold-date: u0,
      total-milestones: u0,
      last-milestone: u0
    }
    (map-get? user-milestones { user: user })
  ))
)

;; Get milestone claim status
(define-read-only (get-claim-status (user principal) (milestone-type (string-ascii 20)))
  (ok (map-get? milestone-claims { user: user, milestone-type: milestone-type }))
)

;; Get achievement statistics
(define-read-only (get-achievement-stats (user principal))
  (ok (default-to
    {
      total-celebrations: u0,
      total-rewards: u0,
      first-milestone-date: u0,
      latest-milestone-date: u0,
      achievement-score: u0
    }
    (map-get? achievement-stats { user: user })
  ))
)

;; Get celebration event
(define-read-only (get-celebration-event (user principal) (event-id uint))
  (ok (map-get? celebration-events { user: user, event-id: event-id }))
)

;; Get leaderboard entry
(define-read-only (get-leaderboard-entry (user principal))
  (ok (default-to
    {
      rank: u0,
      total-score: u0,
      milestones-count: u0,
      last-updated: u0
    }
    (map-get? leaderboard-entries { user: user })
  ))
)

;; Get platform milestone statistics
(define-read-only (get-platform-milestone-stats)
  (ok {
    total-milestones: (var-get total-milestones-reached),
    total-rewards: (var-get total-rewards-distributed),
    bronze-achievers: (var-get bronze-achievers),
    silver-achievers: (var-get silver-achievers),
    gold-achievers: (var-get gold-achievers)
  })
)

;; Check if milestone is reached
(define-read-only (check-milestone-reached (user principal) (streak-count uint))
  (let (
    (milestones (default-to
      {
        bronze-achieved: false,
        bronze-date: u0,
        silver-achieved: false,
        silver-date: u0,
        gold-achieved: false,
        gold-date: u0,
        total-milestones: u0,
        last-milestone: u0
      }
      (map-get? user-milestones { user: user })
    ))
  )
    (ok {
      can-claim-bronze: (and (>= streak-count milestone-bronze) (not (get bronze-achieved milestones))),
      can-claim-silver: (and (>= streak-count milestone-silver) (not (get silver-achieved milestones))),
      can-claim-gold: (and (>= streak-count milestone-gold) (not (get gold-achieved milestones)))
    })
  )
)

;; Calculate achievement score
(define-read-only (calculate-score (bronze bool) (silver bool) (gold bool))
  (ok (+
    (if bronze reward-bronze u0)
    (if silver reward-silver u0)
    (if gold reward-gold u0)
  ))
)

;; Public functions

;; Record milestone achievement
(define-public (record-milestone (milestone-type (string-ascii 20)) (streak-count uint))
  (let (
    (user tx-sender)
    (milestones (default-to
      {
        bronze-achieved: false,
        bronze-date: u0,
        silver-achieved: false,
        silver-date: u0,
        gold-achieved: false,
        gold-date: u0,
        total-milestones: u0,
        last-milestone: u0
      }
      (map-get? user-milestones { user: user })
    ))
  )
    (if (is-eq milestone-type "bronze")
      (begin
        (asserts! (>= streak-count milestone-bronze) err-not-eligible)
        (asserts! (not (get bronze-achieved milestones)) err-already-claimed)
        (map-set user-milestones
          { user: user }
          (merge milestones {
            bronze-achieved: true,
            bronze-date: stacks-block-height,
            total-milestones: (+ (get total-milestones milestones) u1),
            last-milestone: stacks-block-height
          })
        )
        (var-set bronze-achievers (+ (var-get bronze-achievers) u1))
        (ok true)
      )
      (if (is-eq milestone-type "silver")
        (begin
          (asserts! (>= streak-count milestone-silver) err-not-eligible)
          (asserts! (not (get silver-achieved milestones)) err-already-claimed)
          (map-set user-milestones
            { user: user }
            (merge milestones {
              silver-achieved: true,
              silver-date: stacks-block-height,
              total-milestones: (+ (get total-milestones milestones) u1),
              last-milestone: stacks-block-height
            })
          )
          (var-set silver-achievers (+ (var-get silver-achievers) u1))
          (ok true)
        )
        (if (is-eq milestone-type "gold")
          (begin
            (asserts! (>= streak-count milestone-gold) err-not-eligible)
            (asserts! (not (get gold-achieved milestones)) err-already-claimed)
            (map-set user-milestones
              { user: user }
              (merge milestones {
                gold-achieved: true,
                gold-date: stacks-block-height,
                total-milestones: (+ (get total-milestones milestones) u1),
                last-milestone: stacks-block-height
              })
            )
            (var-set gold-achievers (+ (var-get gold-achievers) u1))
            (ok true)
          )
          err-invalid-milestone
        )
      )
    )
  )
)

;; Claim milestone reward
(define-public (claim-milestone-reward (milestone-type (string-ascii 20)) (streak-count uint))
  (let (
    (user tx-sender)
    (existing-claim (map-get? milestone-claims { user: user, milestone-type: milestone-type }))
  )
    (asserts! (is-none existing-claim) err-already-claimed)
    
    (let (
      (reward-amount (if (is-eq milestone-type "bronze")
        reward-bronze
        (if (is-eq milestone-type "silver")
          reward-silver
          (if (is-eq milestone-type "gold")
            reward-gold
            u0
          )
        )
      ))
    )
      ;; Record claim
      (map-set milestone-claims
        { user: user, milestone-type: milestone-type }
        {
          claimed: true,
          claim-date: stacks-block-height,
          streak-at-claim: streak-count,
          reward-amount: reward-amount
        }
      )
      
      ;; Update achievement stats
      (let (
        (stats (default-to
          {
            total-celebrations: u0,
            total-rewards: u0,
            first-milestone-date: stacks-block-height,
            latest-milestone-date: u0,
            achievement-score: u0
          }
          (map-get? achievement-stats { user: user })
        ))
      )
        (map-set achievement-stats
          { user: user }
          (merge stats {
            total-celebrations: (+ (get total-celebrations stats) u1),
            total-rewards: (+ (get total-rewards stats) reward-amount),
            latest-milestone-date: stacks-block-height,
            achievement-score: (+ (get achievement-score stats) reward-amount)
          })
        )
      )
      
      ;; Update global stats
      (var-set total-milestones-reached (+ (var-get total-milestones-reached) u1))
      (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) reward-amount))
      
      (ok reward-amount)
    )
  )
)

;; Create celebration event
(define-public (create-celebration (event-id uint) (event-type (string-ascii 20)) (streak-count uint) (message (string-ascii 100)))
  (let (
    (user tx-sender)
  )
    (map-set celebration-events
      { user: user, event-id: event-id }
      {
        event-type: event-type,
        timestamp: stacks-block-height,
        streak-count: streak-count,
        message: message,
        is-special: (>= streak-count milestone-gold)
      }
    )
    (ok true)
  )
)

;; Update leaderboard
(define-public (update-leaderboard (rank uint) (score uint) (milestone-count uint))
  (let (
    (user tx-sender)
  )
    (map-set leaderboard-entries
      { user: user }
      {
        rank: rank,
        total-score: score,
        milestones-count: milestone-count,
        last-updated: stacks-block-height
      }
    )
    (ok true)
  )
)

;; title: milestone-celebrations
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

