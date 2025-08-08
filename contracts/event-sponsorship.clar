(define-constant ERR_UNAUTHORIZED (err u200))
(define-constant ERR_NOT_FOUND (err u201))
(define-constant ERR_INVALID_AMOUNT (err u202))
(define-constant ERR_EVENT_INACTIVE (err u203))
(define-constant ERR_INSUFFICIENT_FUNDS (err u204))

(define-map event-sponsors
  { event-id: uint, sponsor: principal }
  {
    amount-contributed: uint,
    contribution-block: uint,
    rewards-earned: uint
  }
)

(define-map sponsor-reputation
  { sponsor: principal }
  {
    total-sponsored: uint,
    events-sponsored: uint,
    reputation-score: uint,
    total-rewards-earned: uint
  }
)

(define-map event-funding
  { event-id: uint }
  {
    total-fund: uint,
    target-fund: uint,
    sponsor-count: uint,
    is-funded: bool
  }
)

(define-data-var total-sponsored-amount uint u0)

(define-fungible-token attendance-token)

(define-public (sponsor-event (event-id uint) (amount uint))
  (let ((sponsor-data (default-to
          { total-sponsored: u0, events-sponsored: u0, reputation-score: u0, total-rewards-earned: u0 }
          (map-get? sponsor-reputation { sponsor: tx-sender })))
        (existing-contribution (default-to
          { amount-contributed: u0, contribution-block: u0, rewards-earned: u0 }
          (map-get? event-sponsors { event-id: event-id, sponsor: tx-sender })))
        (funding-data (default-to
          { total-fund: u0, target-fund: u1000, sponsor-count: u0, is-funded: false }
          (map-get? event-funding { event-id: event-id }))))
    
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (>= (ft-get-balance attendance-token tx-sender) amount) ERR_INSUFFICIENT_FUNDS)
    
    (try! (ft-transfer? attendance-token amount tx-sender (as-contract tx-sender)))
    
    (let ((new-contribution (+ (get amount-contributed existing-contribution) amount))
          (is-new-sponsor (is-eq (get amount-contributed existing-contribution) u0)))
      
      (map-set event-sponsors
        { event-id: event-id, sponsor: tx-sender }
        {
          amount-contributed: new-contribution,
          contribution-block: stacks-block-height,
          rewards-earned: (get rewards-earned existing-contribution)
        }
      )
      
      (map-set sponsor-reputation
        { sponsor: tx-sender }
        {
          total-sponsored: (+ (get total-sponsored sponsor-data) amount),
          events-sponsored: (if is-new-sponsor (+ (get events-sponsored sponsor-data) u1) (get events-sponsored sponsor-data)),
          reputation-score: (+ (get reputation-score sponsor-data) (/ amount u10)),
          total-rewards-earned: (get total-rewards-earned sponsor-data)
        }
      )
      
      (map-set event-funding
        { event-id: event-id }
        {
          total-fund: (+ (get total-fund funding-data) amount),
          target-fund: (get target-fund funding-data),
          sponsor-count: (if is-new-sponsor (+ (get sponsor-count funding-data) u1) (get sponsor-count funding-data)),
          is-funded: (>= (+ (get total-fund funding-data) amount) (get target-fund funding-data))
        }
      )
      
      (var-set total-sponsored-amount (+ (var-get total-sponsored-amount) amount))
      (ok amount)
    )
  )
)

(define-public (distribute-sponsor-rewards (event-id uint) (total-attendance uint))
  (let ((funding-data (unwrap! (map-get? event-funding { event-id: event-id }) ERR_NOT_FOUND)))
    (asserts! (> total-attendance u0) ERR_INVALID_AMOUNT)
    (asserts! (> (get total-fund funding-data) u0) ERR_INVALID_AMOUNT)
    
    (let ((reward-pool (/ (get total-fund funding-data) u5))
          (attendance-multiplier (if (>= total-attendance u10) u3 (if (>= total-attendance u5) u2 u1))))
      (ok (* reward-pool attendance-multiplier))
    )
  )
)

(define-read-only (get-sponsor-contribution (event-id uint) (sponsor principal))
  (map-get? event-sponsors { event-id: event-id, sponsor: sponsor })
)

(define-read-only (get-sponsor-reputation (sponsor principal))
  (map-get? sponsor-reputation { sponsor: sponsor })
)

(define-read-only (get-event-funding (event-id uint))
  (map-get? event-funding { event-id: event-id })
)

(define-read-only (get-total-sponsored)
  (ok (var-get total-sponsored-amount))
)
