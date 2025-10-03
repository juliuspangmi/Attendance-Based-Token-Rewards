(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_PARAMS (err u103))
(define-constant ERR_ALREADY_ATTENDED (err u104))
(define-constant ERR_EVENT_ENDED (err u105))
(define-constant ERR_INSUFFICIENT_BALANCE (err u106))

(define-map events
  { event-id: uint } 
  {
    name: (string-ascii 50),
    description: (string-ascii 200),
    start-block: uint,
    end-block: uint,
    reward-per-attendance: uint,
    bonus-streak-reward: uint,
    creator: principal,
    total-attendees: uint,
    is-active: bool
  }
)

(define-map attendance
  { event-id: uint, attendee: principal }
  {
    attended-at: uint,
    consecutive-streak: uint,
    total-events-attended: uint
  }
)

(define-map user-stats
  { user: principal }
  {
    total-attended: uint,
    current-streak: uint,
    longest-streak: uint,
    total-rewards: uint,
    last-attended-event: uint
  }
)

(define-map event-attendees
  { event-id: uint, attendee: principal }
  { attended: bool }
)

(define-data-var event-counter uint u0)
(define-data-var total-rewards-distributed uint u0)

(define-fungible-token attendance-token)

(define-public (create-event (name (string-ascii 50)) (description (string-ascii 200)) (duration-blocks uint) (reward-per-attendance uint) (bonus-streak-reward uint))
  (let ((event-id (+ (var-get event-counter) u1))
        (start-block stacks-block-height)
        (end-block (+ stacks-block-height duration-blocks)))
    (asserts! (> duration-blocks u0) ERR_INVALID_PARAMS)
    (asserts! (> reward-per-attendance u0) ERR_INVALID_PARAMS)
    (map-set events
      { event-id: event-id }
      {
        name: name,
        description: description,
        start-block: start-block,
        end-block: end-block,
        reward-per-attendance: reward-per-attendance,
        bonus-streak-reward: bonus-streak-reward,
        creator: tx-sender,
        total-attendees: u0,
        is-active: true
      }
    )
    (var-set event-counter event-id)
    (ok event-id)
  )
)

(define-public (attend-event (event-id uint))
  (let ((event-data (unwrap! (map-get? events { event-id: event-id }) ERR_NOT_FOUND))
        (current-block stacks-block-height)
        (user-data (default-to
          { total-attended: u0, current-streak: u0, longest-streak: u0, total-rewards: u0, last-attended-event: u0 }
          (map-get? user-stats { user: tx-sender })))
        (already-attended (default-to false (get attended (map-get? event-attendees { event-id: event-id, attendee: tx-sender })))))
    (asserts! (get is-active event-data) ERR_EVENT_ENDED)
    (asserts! (>= current-block (get start-block event-data)) ERR_INVALID_PARAMS)
    (asserts! (<= current-block (get end-block event-data)) ERR_EVENT_ENDED)
    (asserts! (not already-attended) ERR_ALREADY_ATTENDED)
    
    (let ((new-streak (if (is-eq (get last-attended-event user-data) (- event-id u1))
                         (+ (get current-streak user-data) u1)
                         u1))
          (base-reward (get reward-per-attendance event-data))
          (streak-bonus (if (>= new-streak u3) (get bonus-streak-reward event-data) u0))
          (total-reward (+ base-reward streak-bonus)))
      
      (map-set event-attendees
        { event-id: event-id, attendee: tx-sender }
        { attended: true }
      )
      
      (map-set attendance
        { event-id: event-id, attendee: tx-sender }
        {
          attended-at: current-block,
          consecutive-streak: new-streak,
          total-events-attended: (+ (get total-attended user-data) u1)
        }
      )
      
      (map-set user-stats
        { user: tx-sender }
        {
          total-attended: (+ (get total-attended user-data) u1),
          current-streak: new-streak,
          longest-streak: (if (> new-streak (get longest-streak user-data)) new-streak (get longest-streak user-data)),
          total-rewards: (+ (get total-rewards user-data) total-reward),
          last-attended-event: event-id
        }
      )
      
      (map-set events
        { event-id: event-id }
        (merge event-data { total-attendees: (+ (get total-attendees event-data) u1) })
      )
      
      (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) total-reward))
      
      (try! (ft-mint? attendance-token total-reward tx-sender))
      (ok total-reward)
    )
  )
)

(define-public (end-event (event-id uint))
  (let ((event-data (unwrap! (map-get? events { event-id: event-id }) ERR_NOT_FOUND)))
    (asserts! (is-eq tx-sender (get creator event-data)) ERR_UNAUTHORIZED)
    (asserts! (get is-active event-data) ERR_NOT_FOUND)
    
    (map-set events
      { event-id: event-id }
      (merge event-data { is-active: false })
    )
    (ok true)
  )
)

(define-public (transfer-tokens (amount uint) (recipient principal))
  (let ((sender-balance (ft-get-balance attendance-token tx-sender)))
    (asserts! (>= sender-balance amount) ERR_INSUFFICIENT_BALANCE)
    (try! (ft-transfer? attendance-token amount tx-sender recipient))
    (ok true)
  )
)

(define-read-only (get-event (event-id uint))
  (map-get? events { event-id: event-id })
)

(define-read-only (get-attendance (event-id uint) (attendee principal))
  (map-get? attendance { event-id: event-id, attendee: attendee })
)

(define-read-only (get-user-stats (user principal))
  (map-get? user-stats { user: user })
)

(define-read-only (get-user-balance (user principal))
  (ok (ft-get-balance attendance-token user))
)

(define-read-only (get-total-events)
  (ok (var-get event-counter))
)

(define-read-only (get-total-rewards-distributed)
  (ok (var-get total-rewards-distributed))
)

(define-read-only (has-attended (event-id uint) (attendee principal))
  (default-to false (get attended (map-get? event-attendees { event-id: event-id, attendee: attendee })))
)

(define-read-only (get-active-events)
  (ok (var-get event-counter))
)
