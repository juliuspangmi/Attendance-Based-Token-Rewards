(define-constant ERR_UNAUTHORIZED (err u500))
(define-constant ERR_GUARDIAN_EXISTS (err u501))
(define-constant ERR_MAX_GUARDIANS (err u502))
(define-constant ERR_GUARDIAN_NOT_FOUND (err u503))
(define-constant ERR_RECOVERY_ACTIVE (err u504))
(define-constant ERR_NO_RECOVERY (err u505))
(define-constant ERR_TIMELOCK_ACTIVE (err u506))
(define-constant ERR_ALREADY_APPROVED (err u507))
(define-constant ERR_INSUFFICIENT_APPROVALS (err u508))

(define-constant RECOVERY_DELAY u144)
(define-constant MAX_GUARDIANS u3)
(define-constant MIN_APPROVALS u2)

(define-map guardians
  { owner: principal, guardian: principal }
  { 
    added-at: uint,
    is-active: bool
  }
)

(define-map guardian-count
  { owner: principal }
  { count: uint }
)

(define-map recovery-requests
  { owner: principal }
  {
    vault-id: uint,
    new-owner: principal,
    requested-at: uint,
    executable-at: uint,
    approval-count: uint,
    is-active: bool
  }
)

(define-map recovery-approvals
  { owner: principal, guardian: principal }
  { approved: bool }
)

(define-public (add-guardian (guardian principal))
  (let ((current-count (default-to u0 (get count (map-get? guardian-count { owner: tx-sender })))))
    (asserts! (not (is-eq guardian tx-sender)) ERR_UNAUTHORIZED)
    (asserts! (< current-count MAX_GUARDIANS) ERR_MAX_GUARDIANS)
    (asserts! (is-none (map-get? guardians { owner: tx-sender, guardian: guardian })) ERR_GUARDIAN_EXISTS)
    (map-set guardians
      { owner: tx-sender, guardian: guardian }
      { added-at: stacks-block-height, is-active: true })
    (map-set guardian-count { owner: tx-sender } { count: (+ current-count u1) })
    (ok true)
  )
)

(define-public (remove-guardian (guardian principal))
  (let ((guardian-data (unwrap! (map-get? guardians { owner: tx-sender, guardian: guardian }) ERR_GUARDIAN_NOT_FOUND))
        (current-count (default-to u0 (get count (map-get? guardian-count { owner: tx-sender })))))
    (asserts! (get is-active guardian-data) ERR_GUARDIAN_NOT_FOUND)
    (map-set guardians
      { owner: tx-sender, guardian: guardian }
      (merge guardian-data { is-active: false }))
    (map-set guardian-count { owner: tx-sender } { count: (- current-count u1) })
    (ok true)
  )
)

(define-public (propose-recovery (owner principal) (vault-id uint) (new-owner principal))
  (let ((guardian-data (unwrap! (map-get? guardians { owner: owner, guardian: tx-sender }) ERR_UNAUTHORIZED))
        (existing-recovery (map-get? recovery-requests { owner: owner }))
        (current-block stacks-block-height))
    (asserts! (get is-active guardian-data) ERR_UNAUTHORIZED)
    (asserts! (is-none existing-recovery) ERR_RECOVERY_ACTIVE)
    (map-set recovery-requests
      { owner: owner }
      {
        vault-id: vault-id,
        new-owner: new-owner,
        requested-at: current-block,
        executable-at: (+ current-block RECOVERY_DELAY),
        approval-count: u0,
        is-active: true
      })
    (ok true)
  )
)

(define-public (approve-recovery (owner principal))
  (let ((guardian-data (unwrap! (map-get? guardians { owner: owner, guardian: tx-sender }) ERR_UNAUTHORIZED))
        (recovery-data (unwrap! (map-get? recovery-requests { owner: owner }) ERR_NO_RECOVERY))
        (already-approved (default-to false (get approved (map-get? recovery-approvals { owner: owner, guardian: tx-sender })))))
    (asserts! (get is-active guardian-data) ERR_UNAUTHORIZED)
    (asserts! (get is-active recovery-data) ERR_NO_RECOVERY)
    (asserts! (not already-approved) ERR_ALREADY_APPROVED)
    (map-set recovery-approvals
      { owner: owner, guardian: tx-sender }
      { approved: true })
    (map-set recovery-requests
      { owner: owner }
      (merge recovery-data { approval-count: (+ (get approval-count recovery-data) u1) }))
    (ok true)
  )
)

(define-public (execute-recovery (owner principal))
  (let ((recovery-data (unwrap! (map-get? recovery-requests { owner: owner }) ERR_NO_RECOVERY))
        (current-block stacks-block-height))
    (asserts! (get is-active recovery-data) ERR_NO_RECOVERY)
    (asserts! (>= current-block (get executable-at recovery-data)) ERR_TIMELOCK_ACTIVE)
    (asserts! (>= (get approval-count recovery-data) MIN_APPROVALS) ERR_INSUFFICIENT_APPROVALS)
    (map-set recovery-requests
      { owner: owner }
      (merge recovery-data { is-active: false }))
    (ok (get new-owner recovery-data))
  )
)

(define-public (cancel-recovery)
  (let ((recovery-data (unwrap! (map-get? recovery-requests { owner: tx-sender }) ERR_NO_RECOVERY)))
    (asserts! (get is-active recovery-data) ERR_NO_RECOVERY)
    (map-set recovery-requests
      { owner: tx-sender }
      (merge recovery-data { is-active: false }))
    (ok true)
  )
)

(define-read-only (get-guardian (owner principal) (guardian principal))
  (map-get? guardians { owner: owner, guardian: guardian })
)

(define-read-only (get-guardian-count (owner principal))
  (ok (default-to u0 (get count (map-get? guardian-count { owner: owner }))))
)

(define-read-only (get-recovery-request (owner principal))
  (map-get? recovery-requests { owner: owner })
)

(define-read-only (has-approved (owner principal) (guardian principal))
  (default-to false (get approved (map-get? recovery-approvals { owner: owner, guardian: guardian })))
)
