;; melatonin-maybe-later
;; Sets reminders to take melatonin exactly 10 minutes after it's useful

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-time (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-invalid-status (err u105))
(define-constant err-reminder-expired (err u106))

;; Delay constant: 10 minutes in seconds
(define-constant melatonin-delay u600)

;; Optimal window: 30-60 minutes before sleep
(define-constant optimal-window-start u1800)
(define-constant optimal-window-end u3600)

;; Data Variables
(define-data-var reminder-nonce uint u0)
(define-data-var total-reminders uint u0)
(define-data-var total-missed-optimal uint u0)

;; Data Maps
(define-map reminders
  { reminder-id: uint }
  {
    user: principal,
    scheduled-time: uint,
    optimal-time: uint,
    actual-delay: uint,
    status: (string-ascii 20),
    created-at: uint,
    updated-at: uint,
    notes: (string-utf8 256)
  }
)

(define-map user-reminders
  { user: principal }
  { reminder-ids: (list 100 uint), count: uint }
)

(define-map user-statistics
  { user: principal }
  {
    total-created: uint,
    total-completed: uint,
    total-missed: uint,
    total-deleted: uint,
    average-delay: uint,
    last-reminder-time: uint
  }
)

;; Private Functions

(define-private (calculate-scheduled-time (optimal-time uint))
  (+ optimal-time melatonin-delay)
)

(define-private (is-time-in-optimal-window (time-before-sleep uint))
  (and
    (>= time-before-sleep optimal-window-start)
    (<= time-before-sleep optimal-window-end)
  )
)

(define-private (update-user-stats (user principal) (stat-type (string-ascii 20)))
  (let
    (
      (current-stats (default-to
        { total-created: u0, total-completed: u0, total-missed: u0, total-deleted: u0, average-delay: u0, last-reminder-time: u0 }
        (map-get? user-statistics { user: user })
      ))
    )
    (map-set user-statistics
      { user: user }
      (if (is-eq stat-type "created")
        (merge current-stats { total-created: (+ (get total-created current-stats) u1) })
        (if (is-eq stat-type "completed")
          (merge current-stats { total-completed: (+ (get total-completed current-stats) u1) })
          (if (is-eq stat-type "missed")
            (merge current-stats { total-missed: (+ (get total-missed current-stats) u1) })
            (if (is-eq stat-type "deleted")
              (merge current-stats { total-deleted: (+ (get total-deleted current-stats) u1) })
              current-stats
            )
          )
        )
      )
    )
  )
)

;; Read-only Functions

(define-read-only (get-reminder (reminder-id uint))
  (ok (map-get? reminders { reminder-id: reminder-id }))
)

(define-read-only (get-user-reminders (user principal))
  (ok (map-get? user-reminders { user: user }))
)

(define-read-only (get-user-statistics (user principal))
  (ok (map-get? user-statistics { user: user }))
)

(define-read-only (get-reminder-nonce)
  (ok (var-get reminder-nonce))
)

(define-read-only (get-total-reminders)
  (ok (var-get total-reminders))
)

(define-read-only (get-total-missed-optimal)
  (ok (var-get total-missed-optimal))
)

(define-read-only (calculate-delay-from-optimal (optimal-time uint))
  (ok melatonin-delay)
)

(define-read-only (check-reminder-status (reminder-id uint))
  (let
    (
      (reminder (unwrap! (map-get? reminders { reminder-id: reminder-id }) err-not-found))
    )
    (ok (get status reminder))
  )
)

(define-read-only (is-reminder-overdue (reminder-id uint) (current-time uint))
  (let
    (
      (reminder (unwrap! (map-get? reminders { reminder-id: reminder-id }) err-not-found))
      (scheduled-time (get scheduled-time reminder))
    )
    (ok (> current-time scheduled-time))
  )
)

;; Public Functions

(define-public (create-reminder (optimal-time uint) (notes (string-utf8 256)))
  (let
    (
      (reminder-id (var-get reminder-nonce))
      (scheduled-time (calculate-scheduled-time optimal-time))
      (current-time stacks-block-height)
    )
    (asserts! (> optimal-time current-time) err-invalid-time)
    
    (map-set reminders
      { reminder-id: reminder-id }
      {
        user: tx-sender,
        scheduled-time: scheduled-time,
        optimal-time: optimal-time,
        actual-delay: melatonin-delay,
        status: "pending",
        created-at: current-time,
        updated-at: current-time,
        notes: notes
      }
    )
    
    (let
      (
        (user-data (default-to
          { reminder-ids: (list), count: u0 }
          (map-get? user-reminders { user: tx-sender })
        ))
      )
      (map-set user-reminders
        { user: tx-sender }
        {
          reminder-ids: (unwrap-panic (as-max-len? (append (get reminder-ids user-data) reminder-id) u100)),
          count: (+ (get count user-data) u1)
        }
      )
    )
    
    (var-set reminder-nonce (+ reminder-id u1))
    (var-set total-reminders (+ (var-get total-reminders) u1))
    (update-user-stats tx-sender "created")
    
    (ok reminder-id)
  )
)

(define-public (update-reminder-status (reminder-id uint) (new-status (string-ascii 20)))
  (let
    (
      (reminder (unwrap! (map-get? reminders { reminder-id: reminder-id }) err-not-found))
      (current-time stacks-block-height)
    )
    (asserts! (is-eq (get user reminder) tx-sender) err-unauthorized)
    (asserts! (or (is-eq new-status "completed") (is-eq new-status "missed") (is-eq new-status "pending")) err-invalid-status)
    
    (map-set reminders
      { reminder-id: reminder-id }
      (merge reminder { status: new-status, updated-at: current-time })
    )
    
    (if (is-eq new-status "completed")
      (update-user-stats tx-sender "completed")
      (if (is-eq new-status "missed")
        (begin
          (update-user-stats tx-sender "missed")
          (var-set total-missed-optimal (+ (var-get total-missed-optimal) u1))
        )
        true
      )
    )
    
    (ok true)
  )
)

(define-public (delete-reminder (reminder-id uint))
  (let
    (
      (reminder (unwrap! (map-get? reminders { reminder-id: reminder-id }) err-not-found))
    )
    (asserts! (is-eq (get user reminder) tx-sender) err-unauthorized)
    
    (map-delete reminders { reminder-id: reminder-id })
    (update-user-stats tx-sender "deleted")
    
    (ok true)
  )
)

(define-public (update-reminder-notes (reminder-id uint) (new-notes (string-utf8 256)))
  (let
    (
      (reminder (unwrap! (map-get? reminders { reminder-id: reminder-id }) err-not-found))
      (current-time stacks-block-height)
    )
    (asserts! (is-eq (get user reminder) tx-sender) err-unauthorized)
    
    (map-set reminders
      { reminder-id: reminder-id }
      (merge reminder { notes: new-notes, updated-at: current-time })
    )
    
    (ok true)
  )
)

(define-public (reschedule-reminder (reminder-id uint) (new-optimal-time uint))
  (let
    (
      (reminder (unwrap! (map-get? reminders { reminder-id: reminder-id }) err-not-found))
      (new-scheduled-time (calculate-scheduled-time new-optimal-time))
      (current-time stacks-block-height)
    )
    (asserts! (is-eq (get user reminder) tx-sender) err-unauthorized)
    (asserts! (> new-optimal-time current-time) err-invalid-time)
    
    (map-set reminders
      { reminder-id: reminder-id }
      (merge reminder {
        scheduled-time: new-scheduled-time,
        optimal-time: new-optimal-time,
        updated-at: current-time,
        status: "pending"
      })
    )
    
    (ok true)
  )
)

;; title: melatonin-maybe-later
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

