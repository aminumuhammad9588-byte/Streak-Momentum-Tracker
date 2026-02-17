;; Forgiveness Buffer Contract
;; Manages streak tracking with recovery day system
;; Allows users to maintain streaks with 2 recovery days per month

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-initialized (err u101))
(define-constant err-already-checked-in (err u102))
(define-constant err-no-recovery-days (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-streak-broken (err u106))

;; Recovery days allocation per month
(define-constant recovery-days-per-month u2)

;; Maximum streak count (prevents overflow)
(define-constant max-streak u10000)

;; Data Variables
(define-data-var total-users uint u0)
(define-data-var total-check-ins uint u0)

;; Data Maps
;; User streak data
(define-map user-streaks
  { user: principal }
  {
    current-streak: uint,
    longest-streak: uint,
    last-check-in: uint,
    total-check-ins: uint,
    streak-start-date: uint,
    is-active: bool
  }
)

;; Recovery days tracking
(define-map recovery-days
  { user: principal, month: uint, year: uint }
  {
    days-remaining: uint,
    days-used: uint,
    last-reset: uint
  }
)

;; Check-in history for verification
(define-map check-in-history
  { user: principal, stacks-block-height: uint }
  {
    timestamp: uint,
    streak-count: uint,
    used-recovery: bool
  }
)

;; User activity statistics
(define-map user-stats
  { user: principal }
  {
    total-recovery-used: uint,
    total-streaks-broken: uint,
    account-created: uint,
    last-activity: uint
  }
)

;; Read-only functions

;; Get user's current streak information
(define-read-only (get-streak (user principal))
  (ok (default-to 
    { current-streak: u0, longest-streak: u0, last-check-in: u0, 
      total-check-ins: u0, streak-start-date: u0, is-active: false }
    (map-get? user-streaks { user: user })
  ))
)

;; Get recovery days for specific month/year
(define-read-only (get-recovery-days-at (user principal) (month uint) (year uint))
  (ok (default-to
    { days-remaining: recovery-days-per-month, days-used: u0, last-reset: u0 }
    (map-get? recovery-days { user: user, month: month, year: year })
  ))
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (ok (default-to
    { total-recovery-used: u0, total-streaks-broken: u0, 
      account-created: u0, last-activity: u0 }
    (map-get? user-stats { user: user })
  ))
)

;; Get check-in history for specific block
(define-read-only (get-check-in-record (user principal) (height uint))
  (ok (map-get? check-in-history { user: user, stacks-block-height: height }))
)

;; Get total platform statistics
(define-read-only (get-platform-stats)
  (ok {
    total-users: (var-get total-users),
    total-check-ins: (var-get total-check-ins)
  })
)

;; Helper function to calculate month from block height
(define-read-only (get-month (height uint))
  ;; Simplified: assume ~4320 blocks per month (144 blocks/day * 30 days)
  (/ height u4320)
)

;; Helper function to calculate year from block height
(define-read-only (get-year (height uint))
  ;; Simplified: assume ~52560 blocks per year (144 blocks/day * 365 days)
  (/ height u52560)
)

;; Check if recovery data exists for given month/year
(define-read-only (has-recovery-data (user principal) (month uint) (year uint))
  (ok (is-some (map-get? recovery-days { user: user, month: month, year: year })))
)

;; Public functions

;; Initialize user account
(define-public (initialize-user)
  (let (
    (user tx-sender)
    (existing-user (map-get? user-streaks { user: user }))
  )
    (if (is-some existing-user)
      (err err-already-checked-in)
      (begin
        (map-set user-streaks
          { user: user }
          {
            current-streak: u0,
            longest-streak: u0,
            last-check-in: u0,
            total-check-ins: u0,
            streak-start-date: stacks-block-height,
            is-active: true
          }
        )
        (map-set user-stats
          { user: user }
          {
            total-recovery-used: u0,
            total-streaks-broken: u0,
            account-created: stacks-block-height,
            last-activity: stacks-block-height
          }
        )
        (var-set total-users (+ (var-get total-users) u1))
        (ok true)
      )
    )
  )
)

;; Daily check-in function
(define-public (check-in)
  (let (
    (user tx-sender)
    (streak-data (unwrap! (map-get? user-streaks { user: user }) err-not-initialized))
    (last-check (get last-check-in streak-data))
    (current-streak (get current-streak streak-data))
    (blocks-per-day u144)
  )
    ;; Verify user hasn't checked in today
    (asserts! (> (- stacks-block-height last-check) blocks-per-day) err-already-checked-in)
    
    (let (
      (is-consecutive (and (> last-check u0) (<= (- stacks-block-height last-check) (* blocks-per-day u2))))
      (new-streak (if is-consecutive (+ current-streak u1) u1))
    )
      ;; Update streak data
      (map-set user-streaks
        { user: user }
        (merge streak-data {
          current-streak: new-streak,
          longest-streak: (if (> new-streak (get longest-streak streak-data)) 
                             new-streak 
                             (get longest-streak streak-data)),
          last-check-in: stacks-block-height,
          total-check-ins: (+ (get total-check-ins streak-data) u1)
        })
      )
      
      ;; Record check-in history
      (map-set check-in-history
        { user: user, stacks-block-height: stacks-block-height }
        {
          timestamp: stacks-block-height,
          streak-count: new-streak,
          used-recovery: false
        }
      )
      
      ;; Update stats
      (var-set total-check-ins (+ (var-get total-check-ins) u1))
      
      (ok new-streak)
    )
  )
)

;; Use recovery day to maintain streak
(define-public (use-recovery-day)
  (let (
    (user tx-sender)
    (current-month (get-month stacks-block-height))
    (current-year (get-year stacks-block-height))
    (recovery-data (unwrap! (map-get? recovery-days 
      { user: user, month: current-month, year: current-year }) 
      err-no-recovery-days))
  )
    ;; Check if recovery days available
    (asserts! (> (get days-remaining recovery-data) u0) err-no-recovery-days)
    
    ;; Update recovery days
    (map-set recovery-days
      { user: user, month: current-month, year: current-year }
      (merge recovery-data {
        days-remaining: (- (get days-remaining recovery-data) u1),
        days-used: (+ (get days-used recovery-data) u1)
      })
    )
    
    ;; Update user stats
    (let (
      (stats (unwrap! (map-get? user-stats { user: user }) err-not-initialized))
    )
      (map-set user-stats
        { user: user }
        (merge stats {
          total-recovery-used: (+ (get total-recovery-used stats) u1),
          last-activity: stacks-block-height
        })
      )
    )
    
    (ok true)
  )
)

;; Reset recovery days for new month
(define-public (reset-recovery-days)
  (let (
    (user tx-sender)
    (current-month (get-month stacks-block-height))
    (current-year (get-year stacks-block-height))
  )
    (map-set recovery-days
      { user: user, month: current-month, year: current-year }
      {
        days-remaining: recovery-days-per-month,
        days-used: u0,
        last-reset: stacks-block-height
      }
    )
    (ok true)
  )
)

;; title: forgiveness-buffer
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

