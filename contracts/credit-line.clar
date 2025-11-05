;; credit-line.clar
;; Drawdown/repayment schedule tied to season milestones for agricultural input financing

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-unauthorized (err u101))
(define-constant err-not-found (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-insufficient-credit (err u105))
(define-constant err-invalid-status (err u106))
(define-constant err-milestone-not-reached (err u107))
(define-constant err-payment-overdue (err u108))

;; Season phases
(define-constant phase-application u0)
(define-constant phase-planting u1)
(define-constant phase-growing u2)
(define-constant phase-harvest u3)
(define-constant phase-repayment u4)
(define-constant phase-closed u5)

;; Credit line status
(define-constant status-pending u0)
(define-constant status-approved u1)
(define-constant status-active u2)
(define-constant status-defaulted u3)
(define-constant status-completed u4)

;; Data Variables
(define-data-var next-credit-id uint u1)
(define-data-var total-credits-issued uint u0)
(define-data-var total-amount-disbursed uint u0)
(define-data-var total-amount-repaid uint u0)
(define-data-var contract-paused bool false)

;; Data Maps

;; Credit line details
(define-map credit-lines
  { credit-id: uint }
  {
    farmer: principal,
    lender: principal,
    credit-limit: uint,
    amount-drawn: uint,
    amount-repaid: uint,
    interest-rate: uint, ;; basis points (e.g., 1500 = 15%)
    season-start: uint,
    season-end: uint,
    current-phase: uint,
    status: uint,
    created-at: uint
  }
)

;; Drawdown schedule tied to milestones
(define-map drawdown-schedule
  { credit-id: uint, milestone: uint }
  {
    max-amount: uint,
    drawn-amount: uint,
    phase-required: uint,
    timestamp: uint
  }
)

;; Repayment schedule
(define-map repayment-schedule
  { credit-id: uint, payment-number: uint }
  {
    due-amount: uint,
    paid-amount: uint,
    due-date: uint,
    paid-date: uint,
    is-paid: bool
  }
)

;; Track farmer credit history
(define-map farmer-history
  { farmer: principal }
  {
    total-credits: uint,
    successful-repayments: uint,
    defaults: uint,
    total-borrowed: uint,
    total-repaid: uint
  }
)

;; Lender authorization
(define-map authorized-lenders
  { lender: principal }
  { active: bool }
)

;; Authorization Functions

(define-read-only (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-read-only (is-authorized-lender (lender principal))
  (default-to false (get active (map-get? authorized-lenders { lender: lender })))
)

;; Public Functions - Lender Management

(define-public (add-lender (lender principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (map-set authorized-lenders { lender: lender } { active: true })
    (ok true)
  )
)

(define-public (remove-lender (lender principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (map-set authorized-lenders { lender: lender } { active: false })
    (ok true)
  )
)

;; Public Functions - Credit Application

(define-public (apply-for-credit
  (credit-limit uint)
  (interest-rate uint)
  (season-start uint)
  (season-end uint))
  (let
    (
      (credit-id (var-get next-credit-id))
      (farmer tx-sender)
    )
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (asserts! (> credit-limit u0) err-invalid-amount)
    (asserts! (> season-end season-start) err-invalid-amount)
    
    (map-set credit-lines
      { credit-id: credit-id }
      {
        farmer: farmer,
        lender: contract-owner,
        credit-limit: credit-limit,
        amount-drawn: u0,
        amount-repaid: u0,
        interest-rate: interest-rate,
        season-start: season-start,
        season-end: season-end,
        current-phase: phase-application,
        status: status-pending,
        created-at: burn-block-height
      }
    )
    
    (var-set next-credit-id (+ credit-id u1))
    (ok credit-id)
  )
)

;; Approve credit application
(define-public (approve-credit (credit-id uint))
  (let
    (
      (credit (unwrap! (map-get? credit-lines { credit-id: credit-id }) err-not-found))
    )
    (asserts! (is-authorized-lender tx-sender) err-unauthorized)
    (asserts! (is-eq (get status credit) status-pending) err-invalid-status)
    
    (map-set credit-lines
      { credit-id: credit-id }
      (merge credit {
        lender: tx-sender,
        status: status-approved,
        current-phase: phase-planting
      })
    )
    
    (var-set total-credits-issued (+ (var-get total-credits-issued) u1))
    (ok true)
  )
)

;; Public Functions - Drawdown Management

(define-public (drawdown
  (credit-id uint)
  (amount uint)
  (milestone uint))
  (let
    (
      (credit (unwrap! (map-get? credit-lines { credit-id: credit-id }) err-not-found))
      (schedule (default-to
        { max-amount: u0, drawn-amount: u0, phase-required: u0, timestamp: u0 }
        (map-get? drawdown-schedule { credit-id: credit-id, milestone: milestone })))
      (new-total-drawn (+ (get amount-drawn credit) amount))
    )
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (asserts! (is-eq tx-sender (get farmer credit)) err-unauthorized)
    (asserts! (or (is-eq (get status credit) status-approved)
                  (is-eq (get status credit) status-active)) err-invalid-status)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= new-total-drawn (get credit-limit credit)) err-insufficient-credit)
    (asserts! (>= (get current-phase credit) (get phase-required schedule)) err-milestone-not-reached)
    
    ;; Update credit line
    (map-set credit-lines
      { credit-id: credit-id }
      (merge credit {
        amount-drawn: new-total-drawn,
        status: status-active
      })
    )
    
    ;; Update drawdown schedule
    (map-set drawdown-schedule
      { credit-id: credit-id, milestone: milestone }
      (merge schedule {
        drawn-amount: (+ (get drawn-amount schedule) amount),
        timestamp: burn-block-height
      })
    )
    
    (var-set total-amount-disbursed (+ (var-get total-amount-disbursed) amount))
    (ok amount)
  )
)

;; Set drawdown milestone
(define-public (set-drawdown-milestone
  (credit-id uint)
  (milestone uint)
  (max-amount uint)
  (phase-required uint))
  (let
    (
      (credit (unwrap! (map-get? credit-lines { credit-id: credit-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get lender credit)) err-unauthorized)
    (asserts! (is-eq (get status credit) status-approved) err-invalid-status)
    
    (map-set drawdown-schedule
      { credit-id: credit-id, milestone: milestone }
      {
        max-amount: max-amount,
        drawn-amount: u0,
        phase-required: phase-required,
        timestamp: u0
      }
    )
    (ok true)
  )
)

;; Public Functions - Season Progress

(define-public (advance-phase (credit-id uint))
  (let
    (
      (credit (unwrap! (map-get? credit-lines { credit-id: credit-id }) err-not-found))
      (current (get current-phase credit))
    )
    (asserts! (or (is-eq tx-sender (get farmer credit))
                  (is-eq tx-sender (get lender credit))) err-unauthorized)
    (asserts! (< current phase-closed) err-invalid-status)
    
    (map-set credit-lines
      { credit-id: credit-id }
      (merge credit { current-phase: (+ current u1) })
    )
    (ok (+ current u1))
  )
)

;; Public Functions - Repayment

(define-public (make-repayment
  (credit-id uint)
  (amount uint)
  (payment-number uint))
  (let
    (
      (credit (unwrap! (map-get? credit-lines { credit-id: credit-id }) err-not-found))
      (payment (default-to
        { due-amount: u0, paid-amount: u0, due-date: u0, paid-date: u0, is-paid: false }
        (map-get? repayment-schedule { credit-id: credit-id, payment-number: payment-number })))
      (new-total-repaid (+ (get amount-repaid credit) amount))
    )
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (asserts! (is-eq tx-sender (get farmer credit)) err-unauthorized)
    (asserts! (is-eq (get status credit) status-active) err-invalid-status)
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Update credit line
    (map-set credit-lines
      { credit-id: credit-id }
      (merge credit { amount-repaid: new-total-repaid })
    )
    
    ;; Update repayment schedule
    (map-set repayment-schedule
      { credit-id: credit-id, payment-number: payment-number }
      (merge payment {
        paid-amount: (+ (get paid-amount payment) amount),
        paid-date: burn-block-height,
        is-paid: (>= (+ (get paid-amount payment) amount) (get due-amount payment))
      })
    )
    
    (var-set total-amount-repaid (+ (var-get total-amount-repaid) amount))
    (ok new-total-repaid)
  )
)

;; Set repayment schedule
(define-public (set-repayment-schedule
  (credit-id uint)
  (payment-number uint)
  (due-amount uint)
  (due-date uint))
  (let
    (
      (credit (unwrap! (map-get? credit-lines { credit-id: credit-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get lender credit)) err-unauthorized)
    
    (map-set repayment-schedule
      { credit-id: credit-id, payment-number: payment-number }
      {
        due-amount: due-amount,
        paid-amount: u0,
        due-date: due-date,
        paid-date: u0,
        is-paid: false
      }
    )
    (ok true)
  )
)

;; Close credit line
(define-public (close-credit-line (credit-id uint))
  (let
    (
      (credit (unwrap! (map-get? credit-lines { credit-id: credit-id }) err-not-found))
      (outstanding (- (get amount-drawn credit) (get amount-repaid credit)))
    )
    (asserts! (or (is-eq tx-sender (get farmer credit))
                  (is-eq tx-sender (get lender credit))) err-unauthorized)
    (asserts! (is-eq outstanding u0) err-invalid-status)
    
    (map-set credit-lines
      { credit-id: credit-id }
      (merge credit {
        status: status-completed,
        current-phase: phase-closed
      })
    )
    
    ;; Update farmer history
    (match (map-get? farmer-history { farmer: (get farmer credit) })
      existing
        (map-set farmer-history
          { farmer: (get farmer credit) }
          (merge existing {
            successful-repayments: (+ (get successful-repayments existing) u1)
          })
        )
      (map-set farmer-history
        { farmer: (get farmer credit) }
        {
          total-credits: u1,
          successful-repayments: u1,
          defaults: u0,
          total-borrowed: (get amount-drawn credit),
          total-repaid: (get amount-repaid credit)
        }
      )
    )
    
    (ok true)
  )
)

;; Mark default
(define-public (mark-default (credit-id uint))
  (let
    (
      (credit (unwrap! (map-get? credit-lines { credit-id: credit-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get lender credit)) err-unauthorized)
    (asserts! (is-eq (get status credit) status-active) err-invalid-status)
    
    (map-set credit-lines
      { credit-id: credit-id }
      (merge credit { status: status-defaulted })
    )
    
    ;; Update farmer history
    (match (map-get? farmer-history { farmer: (get farmer credit) })
      existing
        (map-set farmer-history
          { farmer: (get farmer credit) }
          (merge existing {
            defaults: (+ (get defaults existing) u1)
          })
        )
      (map-set farmer-history
        { farmer: (get farmer credit) }
        {
          total-credits: u1,
          successful-repayments: u0,
          defaults: u1,
          total-borrowed: (get amount-drawn credit),
          total-repaid: (get amount-repaid credit)
        }
      )
    )
    
    (ok true)
  )
)

;; Toggle contract pause
(define-public (toggle-pause)
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (var-set contract-paused (not (var-get contract-paused)))
    (ok (var-get contract-paused))
  )
)

;; Read-only Functions

(define-read-only (get-credit-details (credit-id uint))
  (ok (map-get? credit-lines { credit-id: credit-id }))
)

(define-read-only (get-outstanding-balance (credit-id uint))
  (match (map-get? credit-lines { credit-id: credit-id })
    credit
      (ok (- (get amount-drawn credit) (get amount-repaid credit)))
    (err err-not-found)
  )
)

(define-read-only (calculate-interest (credit-id uint))
  (match (map-get? credit-lines { credit-id: credit-id })
    credit
      (let
        (
          (principal-amount (get amount-drawn credit))
          (rate (get interest-rate credit))
        )
        (ok (/ (* principal-amount rate) u10000))
      )
    (err err-not-found)
  )
)

(define-read-only (get-drawdown-details (credit-id uint) (milestone uint))
  (ok (map-get? drawdown-schedule { credit-id: credit-id, milestone: milestone }))
)

(define-read-only (get-repayment-details (credit-id uint) (payment-number uint))
  (ok (map-get? repayment-schedule { credit-id: credit-id, payment-number: payment-number }))
)

(define-read-only (get-farmer-history (farmer principal))
  (ok (map-get? farmer-history { farmer: farmer }))
)

(define-read-only (get-contract-stats)
  (ok {
    total-credits-issued: (var-get total-credits-issued),
    total-amount-disbursed: (var-get total-amount-disbursed),
    total-amount-repaid: (var-get total-amount-repaid),
    paused: (var-get contract-paused)
  })
)

;; title: credit-line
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

