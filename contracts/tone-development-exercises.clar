;; Tone Development Exercises Contract
;; Creates exercises targeting harmonic deficiencies and tracks progress

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-data (err u202))
(define-constant err-unauthorized (err u203))
(define-constant err-already-exists (err u204))

;; Exercise types
(define-constant exercise-type-long-tone u1)
(define-constant exercise-type-voicing u2)
(define-constant exercise-type-articulation u3)
(define-constant exercise-type-dynamic u4)
(define-constant exercise-type-formant u5)

;; Data variables
(define-data-var exercise-counter uint u0)
(define-data-var practice-session-counter uint u0)
(define-data-var progress-record-counter uint u0)

;; Exercise templates
(define-map exercises
  { exercise-id: uint }
  {
    creator: principal,
    exercise-name: (string-ascii 100),
    exercise-type: uint,
    target-frequency: uint,
    target-harmonic: uint,
    duration-minutes: uint,
    difficulty-level: uint,
    air-speed-target: uint,
    pressure-target: uint,
    created-at: uint
  }
)

;; Practice sessions
(define-map practice-sessions
  { session-id: uint }
  {
    user: principal,
    exercise-id: uint,
    session-date: uint,
    duration-actual: uint,
    tone-quality-score: uint,
    consistency-score: uint,
    air-speed-avg: uint,
    pressure-avg: uint,
    harmonic-accuracy: uint
  }
)

;; Progress tracking over time
(define-map progress-records
  { record-id: uint }
  {
    user: principal,
    metric-type: (string-ascii 30),
    baseline-value: uint,
    current-value: uint,
    target-value: uint,
    improvement-percentage: uint,
    last-updated: uint
  }
)

;; Harmonic deficiency targets
(define-map harmonic-targets
  { user: principal, harmonic-number: uint }
  {
    current-amplitude: uint,
    target-amplitude: uint,
    exercises-assigned: uint,
    sessions-completed: uint
  }
)

;; User exercise assignments
(define-map user-exercises
  { user: principal, exercise-index: uint }
  { exercise-id: uint, assigned-date: uint, completed: bool }
)

(define-map user-exercise-counts
  { user: principal }
  { count: uint }
)

;; Read-only functions

(define-read-only (get-exercise (exercise-id uint))
  (map-get? exercises { exercise-id: exercise-id })
)

(define-read-only (get-practice-session (session-id uint))
  (map-get? practice-sessions { session-id: session-id })
)

(define-read-only (get-progress-record (record-id uint))
  (map-get? progress-records { record-id: record-id })
)

(define-read-only (get-harmonic-target (user principal) (harmonic-num uint))
  (map-get? harmonic-targets { user: user, harmonic-number: harmonic-num })
)

(define-read-only (get-exercise-counter)
  (ok (var-get exercise-counter))
)

(define-read-only (get-session-counter)
  (ok (var-get practice-session-counter))
)

(define-read-only (get-user-exercise-count (user principal))
  (ok (default-to u0 (get count (map-get? user-exercise-counts { user: user }))))
)

(define-read-only (get-user-exercise (user principal) (index uint))
  (ok (map-get? user-exercises { user: user, exercise-index: index }))
)

;; Public functions

(define-public (create-exercise
    (name (string-ascii 100))
    (ex-type uint)
    (target-freq uint)
    (target-harm uint)
    (duration uint)
    (difficulty uint)
    (air-speed uint)
    (pressure uint)
  )
  (let
    (
      (new-id (+ (var-get exercise-counter) u1))
    )
    (asserts! (<= ex-type exercise-type-formant) err-invalid-data)
    (asserts! (>= ex-type exercise-type-long-tone) err-invalid-data)
    (asserts! (> duration u0) err-invalid-data)
    (asserts! (<= difficulty u10) err-invalid-data)
    
    (map-set exercises
      { exercise-id: new-id }
      {
        creator: tx-sender,
        exercise-name: name,
        exercise-type: ex-type,
        target-frequency: target-freq,
        target-harmonic: target-harm,
        duration-minutes: duration,
        difficulty-level: difficulty,
        air-speed-target: air-speed,
        pressure-target: pressure,
        created-at: stacks-block-height
      }
    )
    
    (var-set exercise-counter new-id)
    (ok new-id)
  )
)

(define-public (assign-exercise-to-user
    (exercise-id uint)
    (target-user principal)
  )
  (let
    (
      (exercise (unwrap! (get-exercise exercise-id) err-not-found))
      (user-count (default-to u0 (get count (map-get? user-exercise-counts { user: target-user }))))
    )
    (map-set user-exercises
      { user: target-user, exercise-index: user-count }
      { exercise-id: exercise-id, assigned-date: stacks-block-height, completed: false }
    )
    
    (map-set user-exercise-counts
      { user: target-user }
      { count: (+ user-count u1) }
    )
    
    (ok true)
  )
)

(define-public (log-practice-session
    (exercise-id uint)
    (duration uint)
    (tone-score uint)
    (consistency uint)
    (air-speed uint)
    (pressure uint)
    (harmonic-acc uint)
  )
  (let
    (
      (new-session-id (+ (var-get practice-session-counter) u1))
      (exercise (unwrap! (get-exercise exercise-id) err-not-found))
    )
    (asserts! (<= tone-score u100) err-invalid-data)
    (asserts! (<= consistency u100) err-invalid-data)
    (asserts! (<= harmonic-acc u100) err-invalid-data)
    
    (map-set practice-sessions
      { session-id: new-session-id }
      {
        user: tx-sender,
        exercise-id: exercise-id,
        session-date: stacks-block-height,
        duration-actual: duration,
        tone-quality-score: tone-score,
        consistency-score: consistency,
        air-speed-avg: air-speed,
        pressure-avg: pressure,
        harmonic-accuracy: harmonic-acc
      }
    )
    
    (var-set practice-session-counter new-session-id)
    (ok new-session-id)
  )
)

(define-public (set-harmonic-target
    (harmonic-num uint)
    (current-amp uint)
    (target-amp uint)
  )
  (begin
    (asserts! (> harmonic-num u0) err-invalid-data)
    (asserts! (<= harmonic-num u20) err-invalid-data)
    
    (map-set harmonic-targets
      { user: tx-sender, harmonic-number: harmonic-num }
      {
        current-amplitude: current-amp,
        target-amplitude: target-amp,
        exercises-assigned: u0,
        sessions-completed: u0
      }
    )
    (ok true)
  )
)

(define-public (update-harmonic-progress
    (harmonic-num uint)
    (new-amplitude uint)
  )
  (let
    (
      (target (unwrap! (get-harmonic-target tx-sender harmonic-num) err-not-found))
    )
    (map-set harmonic-targets
      { user: tx-sender, harmonic-number: harmonic-num }
      (merge target { 
        current-amplitude: new-amplitude,
        sessions-completed: (+ (get sessions-completed target) u1)
      })
    )
    (ok true)
  )
)

(define-public (create-progress-record
    (metric (string-ascii 30))
    (baseline uint)
    (current uint)
    (target uint)
  )
  (let
    (
      (new-record-id (+ (var-get progress-record-counter) u1))
      (improvement (if (> baseline u0)
                      (/ (* (if (> current baseline) 
                               (- current baseline) 
                               u0) u100) baseline)
                      u0))
    )
    (map-set progress-records
      { record-id: new-record-id }
      {
        user: tx-sender,
        metric-type: metric,
        baseline-value: baseline,
        current-value: current,
        target-value: target,
        improvement-percentage: improvement,
        last-updated: stacks-block-height
      }
    )
    
    (var-set progress-record-counter new-record-id)
    (ok new-record-id)
  )
)

(define-public (update-progress-record
    (record-id uint)
    (new-current uint)
  )
  (let
    (
      (record (unwrap! (get-progress-record record-id) err-not-found))
      (baseline (get baseline-value record))
      (improvement (if (> baseline u0)
                      (/ (* (if (> new-current baseline) 
                               (- new-current baseline) 
                               u0) u100) baseline)
                      u0))
    )
    (asserts! (is-eq (get user record) tx-sender) err-unauthorized)
    
    (map-set progress-records
      { record-id: record-id }
      (merge record {
        current-value: new-current,
        improvement-percentage: improvement,
        last-updated: stacks-block-height
      })
    )
    (ok true)
  )
)

(define-public (calculate-consistency-score
    (session1-score uint)
    (session2-score uint)
    (session3-score uint)
  )
  (let
    (
      (avg-score (/ (+ session1-score (+ session2-score session3-score)) u3))
      (max-deviation (if (> session1-score avg-score)
                        (- session1-score avg-score)
                        (- avg-score session1-score)))
    )
    (ok { average: avg-score, deviation: max-deviation })
  )
)


;; title: tone-development-exercises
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

