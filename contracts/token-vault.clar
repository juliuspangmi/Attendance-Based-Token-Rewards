(define-constant ERR_INVALID_AMOUNT (err u400))
(define-constant ERR_VAULT_NOT_FOUND (err u401))
(define-constant ERR_VAULT_LOCKED (err u402))
(define-constant ERR_INSUFFICIENT_BALANCE (err u403))
(define-constant ERR_INVALID_LOCK_PERIOD (err u404))

(define-fungible-token attendance-token)

(define-map vaults
  { vault-id: uint }
  {
    owner: principal,
    amount-locked: uint,
    lock-started: uint,
    lock-duration: uint,
    unlock-block: uint,
    multiplier-percent: uint,
    is-active: bool
  }
)

(define-map user-vault-ids
  { user: principal }
  { vault-ids: (list 10 uint), vault-count: uint }
)

(define-data-var vault-counter uint u0)
(define-data-var total-locked uint u0)

(define-constant LOCK_30_DAYS u4320)
(define-constant LOCK_90_DAYS u12960)
(define-constant LOCK_180_DAYS u25920)

(define-public (create-vault (amount uint) (lock-duration uint))
  (let ((vault-id (+ (var-get vault-counter) u1))
        (current-block stacks-block-height)
        (multiplier (get-multiplier lock-duration))
        (user-balance (ft-get-balance attendance-token tx-sender)))
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (>= user-balance amount) ERR_INSUFFICIENT_BALANCE)
    (asserts! (> multiplier u0) ERR_INVALID_LOCK_PERIOD)
    (try! (ft-transfer? attendance-token amount tx-sender (as-contract tx-sender)))
    (map-set vaults
      { vault-id: vault-id }
      {
        owner: tx-sender,
        amount-locked: amount,
        lock-started: current-block,
        lock-duration: lock-duration,
        unlock-block: (+ current-block lock-duration),
        multiplier-percent: multiplier,
        is-active: true
      }
    )
    (var-set vault-counter vault-id)
    (var-set total-locked (+ (var-get total-locked) amount))
    (ok vault-id)
  )
)

(define-public (unlock-vault (vault-id uint))
  (let ((vault-data (unwrap! (map-get? vaults { vault-id: vault-id }) ERR_VAULT_NOT_FOUND))
        (current-block stacks-block-height))
    (asserts! (is-eq tx-sender (get owner vault-data)) ERR_VAULT_NOT_FOUND)
    (asserts! (get is-active vault-data) ERR_VAULT_NOT_FOUND)
    (asserts! (>= current-block (get unlock-block vault-data)) ERR_VAULT_LOCKED)
    (let ((base-amount (get amount-locked vault-data))
          (bonus (/ (* base-amount (get multiplier-percent vault-data)) u100))
          (total-payout (+ base-amount bonus)))
      (try! (as-contract (ft-transfer? attendance-token base-amount tx-sender (get owner vault-data))))
      (try! (ft-mint? attendance-token bonus (get owner vault-data)))
      (map-set vaults { vault-id: vault-id } (merge vault-data { is-active: false }))
      (var-set total-locked (- (var-get total-locked) base-amount))
      (ok total-payout)
    )
  )
)

(define-private (get-multiplier (lock-duration uint))
  (if (is-eq lock-duration LOCK_30_DAYS) u5
    (if (is-eq lock-duration LOCK_90_DAYS) u15
      (if (is-eq lock-duration LOCK_180_DAYS) u30 u0)))
)

(define-read-only (get-vault (vault-id uint))
  (map-get? vaults { vault-id: vault-id })
)

(define-read-only (get-total-locked)
  (ok (var-get total-locked))
)

(define-read-only (calculate-unlock-reward (vault-id uint))
  (match (map-get? vaults { vault-id: vault-id })
    vault-data (let ((base-amount (get amount-locked vault-data))
                     (bonus (/ (* base-amount (get multiplier-percent vault-data)) u100)))
                 (ok (+ base-amount bonus)))
    ERR_VAULT_NOT_FOUND)
)
