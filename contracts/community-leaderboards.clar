(define-constant ERR_UNAUTHORIZED (err u300))
(define-constant ERR_NOT_FOUND (err u301))
(define-constant ERR_ACHIEVEMENT_EXISTS (err u302))

(define-map leaderboards
  { period: (string-ascii 20), rank: uint }
  {
    user: principal,
    score: uint,
    achievement-count: uint,
    last-updated: uint
  }
)

(define-map achievements
  { achievement-id: uint }
  {
    name: (string-ascii 30),
    description: (string-ascii 100),
    criteria-type: (string-ascii 20),
    criteria-value: uint,
    bonus-multiplier: uint,
    rarity-tier: uint
  }
)

(define-map user-achievements
  { user: principal, achievement-id: uint }
  {
    unlocked-at: uint,
    current-progress: uint,
    is-unlocked: bool
  }
)

(define-data-var achievement-counter uint u0)

(define-private (initialize-achievements)
  (begin
    (map-set achievements { achievement-id: u1 }
      { name: "Event Enthusiast", description: "Attend 10 events", criteria-type: "total-events", criteria-value: u10, bonus-multiplier: u110, rarity-tier: u1 })
    (map-set achievements { achievement-id: u2 }
      { name: "Streak Master", description: "Achieve 7-day streak", criteria-type: "max-streak", criteria-value: u7, bonus-multiplier: u115, rarity-tier: u2 })
    (map-set achievements { achievement-id: u3 }
      { name: "Community Legend", description: "Attend 50 events", criteria-type: "total-events", criteria-value: u50, bonus-multiplier: u125, rarity-tier: u3 })
    (var-set achievement-counter u3)
  )
)

(define-public (update-leaderboard (period (string-ascii 20)) (user principal) (score uint) (achievement-count uint))
  (let ((current-rank (get-user-rank period user))
        (leaderboard-size (get-leaderboard-size period)))
    (map-set leaderboards
      { period: period, rank: (if (is-eq current-rank u0) (+ leaderboard-size u1) current-rank) }
      {
        user: user,
        score: score,
        achievement-count: achievement-count,
        last-updated: stacks-block-height
      }
    )
    (ok true)
  )
)

(define-public (check-and-unlock-achievement (user principal) (total-events uint) (max-streak uint))
  (let ((achievement-1-status (default-to { unlocked-at: u0, current-progress: u0, is-unlocked: false }
          (map-get? user-achievements { user: user, achievement-id: u1 })))
        (achievement-2-status (default-to { unlocked-at: u0, current-progress: u0, is-unlocked: false }
          (map-get? user-achievements { user: user, achievement-id: u2 })))
        (achievement-3-status (default-to { unlocked-at: u0, current-progress: u0, is-unlocked: false }
          (map-get? user-achievements { user: user, achievement-id: u3 }))))
    
    (if (and (>= total-events u10) (not (get is-unlocked achievement-1-status)))
      (map-set user-achievements { user: user, achievement-id: u1 }
        { unlocked-at: stacks-block-height, current-progress: total-events, is-unlocked: true })
      true)
    
    (if (and (>= max-streak u7) (not (get is-unlocked achievement-2-status)))
      (map-set user-achievements { user: user, achievement-id: u2 }
        { unlocked-at: stacks-block-height, current-progress: max-streak, is-unlocked: true })
      true)
    
    (if (and (>= total-events u50) (not (get is-unlocked achievement-3-status)))
      (map-set user-achievements { user: user, achievement-id: u3 }
        { unlocked-at: stacks-block-height, current-progress: total-events, is-unlocked: true })
      true)
    
    (ok true)
  )
)

(define-read-only (get-leaderboard-rank (period (string-ascii 20)) (rank uint))
  (map-get? leaderboards { period: period, rank: rank })
)

(define-read-only (get-user-rank (period (string-ascii 20)) (user principal))
  (get found-rank (fold find-user-rank (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10) { period: period, target-user: user, found-rank: u0 }))
)

(define-private (find-user-rank (rank uint) (context { period: (string-ascii 20), target-user: principal, found-rank: uint }))
  (if (> (get found-rank context) u0)
    context
    (let ((rank-data (map-get? leaderboards { period: (get period context), rank: rank })))
      (if (and (is-some rank-data) (is-eq (get user (unwrap-panic rank-data)) (get target-user context)))
        (merge context { found-rank: rank })
        context)))
)

(define-read-only (get-leaderboard-size (period (string-ascii 20)))
  (get count (fold count-entries (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10) { period: period, count: u0 }))
)

(define-private (count-entries (rank uint) (context { period: (string-ascii 20), count: uint }))
  (let ((entry (map-get? leaderboards { period: (get period context), rank: rank })))
    (if (is-some entry)
      (merge context { count: (+ (get count context) u1) })
      context))
)

(define-read-only (get-achievement (achievement-id uint))
  (map-get? achievements { achievement-id: achievement-id })
)

(define-read-only (get-user-achievement (user principal) (achievement-id uint))
  (map-get? user-achievements { user: user, achievement-id: achievement-id })
)

(initialize-achievements)