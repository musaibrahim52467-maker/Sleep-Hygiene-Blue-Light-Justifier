;; doomscroll-latency-smoother
;; Reduces the guilt ping spikes when TikTok says 'you've been scrolling for a while'

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-unauthorized (err u202))
(define-constant err-invalid-duration (err u203))
(define-constant err-session-active (err u204))
(define-constant err-session-not-active (err u205))
(define-constant err-invalid-platform (err u206))

;; Guilt thresholds (in seconds)
(define-constant low-guilt-threshold u600)    ;; 10 minutes
(define-constant medium-guilt-threshold u1800) ;; 30 minutes
(define-constant high-guilt-threshold u3600)   ;; 60 minutes

;; Smoothing factor (percentage to reduce guilt)
(define-constant guilt-smoothing-factor u30)

;; Data Variables
(define-data-var session-nonce uint u0)
(define-data-var total-sessions uint u0)
(define-data-var total-scroll-time uint u0)
(define-data-var global-guilt-average uint u50)

;; Data Maps
(define-map scroll-sessions
  { session-id: uint }
  {
    user: principal,
    platform: (string-ascii 50),
    start-time: uint,
    end-time: uint,
    duration: uint,
    raw-guilt-score: uint,
    smoothed-guilt-score: uint,
    status: (string-ascii 20),
    warnings-received: uint,
    created-at: uint
  }
)

(define-map active-sessions
  { user: principal }
  { session-id: uint, is-active: bool }
)

(define-map user-scroll-data
  { user: principal }
  {
    total-sessions: uint,
    total-duration: uint,
    average-session-length: uint,
    total-guilt-accumulated: uint,
    total-guilt-smoothed: uint,
    guilt-reduction-percentage: uint,
    last-session-time: uint,
    longest-session: uint
  }
)

(define-map platform-statistics
  { platform: (string-ascii 50) }
  {
    total-users: uint,
    total-sessions: uint,
    total-duration: uint,
    average-guilt: uint
  }
)

;; Private Functions

(define-private (calculate-raw-guilt (duration uint))
  (if (<= duration low-guilt-threshold)
    u10
    (if (<= duration medium-guilt-threshold)
      u40
      (if (<= duration high-guilt-threshold)
        u70
        u100
      )
    )
  )
)

(define-private (smooth-guilt (raw-guilt uint))
  (let
    (
      (reduction (/ (* raw-guilt guilt-smoothing-factor) u100))
    )
    (if (>= raw-guilt reduction)
      (- raw-guilt reduction)
      u0
    )
  )
)

(define-private (calculate-warnings (duration uint))
  (/ duration low-guilt-threshold)
)

(define-private (update-platform-stats (platform (string-ascii 50)) (duration uint) (guilt uint))
  (let
    (
      (current-stats (default-to
        { total-users: u0, total-sessions: u0, total-duration: u0, average-guilt: u0 }
        (map-get? platform-statistics { platform: platform })
      ))
    )
    (map-set platform-statistics
      { platform: platform }
      {
        total-users: (get total-users current-stats),
        total-sessions: (+ (get total-sessions current-stats) u1),
        total-duration: (+ (get total-duration current-stats) duration),
        average-guilt: (/ (+ (* (get average-guilt current-stats) (get total-sessions current-stats)) guilt) 
                          (+ (get total-sessions current-stats) u1))
      }
    )
  )
)

;; Read-only Functions

(define-read-only (get-session (session-id uint))
  (ok (map-get? scroll-sessions { session-id: session-id }))
)

(define-read-only (get-active-session (user principal))
  (ok (map-get? active-sessions { user: user }))
)

(define-read-only (get-user-scroll-data (user principal))
  (ok (map-get? user-scroll-data { user: user }))
)

(define-read-only (get-platform-statistics (platform (string-ascii 50)))
  (ok (map-get? platform-statistics { platform: platform }))
)

(define-read-only (get-session-nonce)
  (ok (var-get session-nonce))
)

(define-read-only (get-total-sessions)
  (ok (var-get total-sessions))
)

(define-read-only (get-total-scroll-time)
  (ok (var-get total-scroll-time))
)

(define-read-only (get-global-guilt-average)
  (ok (var-get global-guilt-average))
)

(define-read-only (calculate-guilt-for-duration (duration uint))
  (let
    (
      (raw-guilt (calculate-raw-guilt duration))
    )
    (ok {
      raw: raw-guilt,
      smoothed: (smooth-guilt raw-guilt),
      reduction: (- raw-guilt (smooth-guilt raw-guilt))
    })
  )
)

(define-read-only (estimate-warnings (duration uint))
  (ok (calculate-warnings duration))
)

;; Public Functions

(define-public (start-session (platform (string-ascii 50)))
  (let
    (
      (session-id (var-get session-nonce))
      (current-time stacks-block-height)
      (existing-session (map-get? active-sessions { user: tx-sender }))
    )
    (asserts! (is-none existing-session) err-session-active)
    
    (map-set scroll-sessions
      { session-id: session-id }
      {
        user: tx-sender,
        platform: platform,
        start-time: current-time,
        end-time: u0,
        duration: u0,
        raw-guilt-score: u0,
        smoothed-guilt-score: u0,
        status: "active",
        warnings-received: u0,
        created-at: current-time
      }
    )
    
    (map-set active-sessions
      { user: tx-sender }
      { session-id: session-id, is-active: true }
    )
    
    (var-set session-nonce (+ session-id u1))
    
    (ok session-id)
  )
)

(define-public (end-session (session-id uint))
  (let
    (
      (session (unwrap! (map-get? scroll-sessions { session-id: session-id }) err-not-found))
      (current-time stacks-block-height)
      (active-session (unwrap! (map-get? active-sessions { user: tx-sender }) err-session-not-active))
    )
    (asserts! (is-eq (get user session) tx-sender) err-unauthorized)
    (asserts! (is-eq (get session-id active-session) session-id) err-unauthorized)
    (asserts! (is-eq (get status session) "active") err-session-not-active)
    
    (let
      (
        (duration (- current-time (get start-time session)))
        (raw-guilt (calculate-raw-guilt duration))
        (smoothed-guilt (smooth-guilt raw-guilt))
        (warnings (calculate-warnings duration))
      )
      (asserts! (> duration u0) err-invalid-duration)
      
      (map-set scroll-sessions
        { session-id: session-id }
        (merge session {
          end-time: current-time,
          duration: duration,
          raw-guilt-score: raw-guilt,
          smoothed-guilt-score: smoothed-guilt,
          status: "completed",
          warnings-received: warnings
        })
      )
      
      (map-delete active-sessions { user: tx-sender })
      
      (let
        (
          (user-data (default-to
            { total-sessions: u0, total-duration: u0, average-session-length: u0, 
              total-guilt-accumulated: u0, total-guilt-smoothed: u0, guilt-reduction-percentage: u0,
              last-session-time: u0, longest-session: u0 }
            (map-get? user-scroll-data { user: tx-sender })
          ))
        )
        (map-set user-scroll-data
          { user: tx-sender }
          {
            total-sessions: (+ (get total-sessions user-data) u1),
            total-duration: (+ (get total-duration user-data) duration),
            average-session-length: (/ (+ (get total-duration user-data) duration) (+ (get total-sessions user-data) u1)),
            total-guilt-accumulated: (+ (get total-guilt-accumulated user-data) raw-guilt),
            total-guilt-smoothed: (+ (get total-guilt-smoothed user-data) smoothed-guilt),
            guilt-reduction-percentage: (if (> (+ (get total-guilt-accumulated user-data) raw-guilt) u0)
              (/ (* (- (+ (get total-guilt-accumulated user-data) raw-guilt) 
                       (+ (get total-guilt-smoothed user-data) smoothed-guilt)) u100)
                 (+ (get total-guilt-accumulated user-data) raw-guilt))
              u0
            ),
            last-session-time: current-time,
            longest-session: (if (> duration (get longest-session user-data)) duration (get longest-session user-data))
          }
        )
      )
      
      (update-platform-stats (get platform session) duration raw-guilt)
      (var-set total-sessions (+ (var-get total-sessions) u1))
      (var-set total-scroll-time (+ (var-get total-scroll-time) duration))
      
      (ok {
        duration: duration,
        raw-guilt: raw-guilt,
        smoothed-guilt: smoothed-guilt,
        guilt-reduction: (- raw-guilt smoothed-guilt),
        warnings: warnings
      })
    )
  )
)

(define-public (cancel-session (session-id uint))
  (let
    (
      (session (unwrap! (map-get? scroll-sessions { session-id: session-id }) err-not-found))
      (active-session (unwrap! (map-get? active-sessions { user: tx-sender }) err-session-not-active))
    )
    (asserts! (is-eq (get user session) tx-sender) err-unauthorized)
    (asserts! (is-eq (get session-id active-session) session-id) err-unauthorized)
    
    (map-set scroll-sessions
      { session-id: session-id }
      (merge session { status: "cancelled" })
    )
    
    (map-delete active-sessions { user: tx-sender })
    
    (ok true)
  )
)

(define-public (add-warning-to-active-session)
  (let
    (
      (active-session (unwrap! (map-get? active-sessions { user: tx-sender }) err-session-not-active))
      (session-id (get session-id active-session))
      (session (unwrap! (map-get? scroll-sessions { session-id: session-id }) err-not-found))
    )
    (asserts! (is-eq (get user session) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status session) "active") err-session-not-active)
    
    (map-set scroll-sessions
      { session-id: session-id }
      (merge session { warnings-received: (+ (get warnings-received session) u1) })
    )
    
    (ok true)
  )
)

;; title: doomscroll-latency-smoother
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

