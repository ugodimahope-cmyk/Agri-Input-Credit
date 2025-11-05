;; collateral-escrow.clar
;; Escrow for produce receipts and guarantee funds supporting agricultural credit

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-unauthorized (err u201))
(define-constant err-not-found (err u202))
(define-constant err-already-exists (err u203))
(define-constant err-invalid-amount (err u204))
(define-constant err-insufficient-collateral (err u205))
(define-constant err-invalid-status (err u206))
(define-constant err-already-released (err u207))
(define-constant err-already-claimed (err u208))

;; Collateral types
(define-constant type-produce-receipt u1)
(define-constant type-cash-guarantee u2)
(define-constant type-asset-guarantee u3)

;; Collateral status
(define-constant status-active u1)
(define-constant status-released u2)
(define-constant status-claimed u3)
(define-constant status-partial-release u4)

;; Data Variables
(define-data-var next-collateral-id uint u1)
(define-data-var total-collateral-value uint u0)
(define-data-var total-guarantees-held uint u0)
(define-data-var contract-paused bool false)

;; Data Maps

;; Collateral registry
(define-map collateral-registry
  { collateral-id: uint }
  {
    credit-id: uint,
    depositor: principal,
    beneficiary: principal,
    collateral-type: uint,
    collateral-value: uint,
    current-value: uint,
    status: uint,
    deposited-at: uint,
    released-at: uint,
    description: (string-ascii 256)
  }
)

;; Produce receipts (future harvest commitments)
(define-map produce-receipts
  { receipt-id: uint }
  {
    collateral-id: uint,
    farmer: principal,
    crop-type: (string-ascii 64),
    estimated-quantity: uint,
    estimated-value: uint,
    harvest-date: uint,
    verified: bool,
    verifier: (optional principal)
  }
)

;; Cash guarantees
(define-map cash-guarantees
  { guarantee-id: uint }
  {
    collateral-id: uint,
    guarantor: principal,
    amount: uint,
    locked: bool,
    release-date: uint
  }
)

;; Track collateral by credit
(define-map credit-collateral-mapping
  { credit-id: uint }
  {
    total-collateral-value: uint,
    collateral-ids: (list 10 uint),
    collateral-count: uint
  }
)

;; Guarantor tracking
(define-map guarantor-registry
  { guarantor: principal }
  {
    total-guaranteed: uint,
    active-guarantees: uint,
    successful-releases: uint,
    claimed-defaults: uint
  }
)

;; Authorization Functions

(define-read-only (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

;; Public Functions - Collateral Deposit

(define-public (deposit-produce-receipt
  (credit-id uint)
  (beneficiary principal)
  (crop-type (string-ascii 64))
  (estimated-quantity uint)
  (estimated-value uint)
  (harvest-date uint)
  (description (string-ascii 256)))
  (let
    (
      (collateral-id (var-get next-collateral-id))
      (receipt-id collateral-id)
    )
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (asserts! (> estimated-value u0) err-invalid-amount)
    
    ;; Create collateral entry
    (map-set collateral-registry
      { collateral-id: collateral-id }
      {
        credit-id: credit-id,
        depositor: tx-sender,
        beneficiary: beneficiary,
        collateral-type: type-produce-receipt,
        collateral-value: estimated-value,
        current-value: estimated-value,
        status: status-active,
        deposited-at: burn-block-height,
        released-at: u0,
        description: description
      }
    )
    
    ;; Create produce receipt
    (map-set produce-receipts
      { receipt-id: receipt-id }
      {
        collateral-id: collateral-id,
        farmer: tx-sender,
        crop-type: crop-type,
        estimated-quantity: estimated-quantity,
        estimated-value: estimated-value,
        harvest-date: harvest-date,
        verified: false,
        verifier: none
      }
    )
    
    ;; Update credit collateral mapping
    (match (map-get? credit-collateral-mapping { credit-id: credit-id })
      existing
        (map-set credit-collateral-mapping
          { credit-id: credit-id }
          {
            total-collateral-value: (+ (get total-collateral-value existing) estimated-value),
            collateral-ids: (unwrap-panic (as-max-len? (append (get collateral-ids existing) collateral-id) u10)),
            collateral-count: (+ (get collateral-count existing) u1)
          }
        )
      (map-set credit-collateral-mapping
        { credit-id: credit-id }
        {
          total-collateral-value: estimated-value,
          collateral-ids: (list collateral-id),
          collateral-count: u1
        }
      )
    )
    
    (var-set next-collateral-id (+ collateral-id u1))
    (var-set total-collateral-value (+ (var-get total-collateral-value) estimated-value))
    (ok collateral-id)
  )
)

(define-public (deposit-guarantee
  (credit-id uint)
  (beneficiary principal)
  (amount uint)
  (release-date uint)
  (description (string-ascii 256)))
  (let
    (
      (collateral-id (var-get next-collateral-id))
      (guarantee-id collateral-id)
    )
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Create collateral entry
    (map-set collateral-registry
      { collateral-id: collateral-id }
      {
        credit-id: credit-id,
        depositor: tx-sender,
        beneficiary: beneficiary,
        collateral-type: type-cash-guarantee,
        collateral-value: amount,
        current-value: amount,
        status: status-active,
        deposited-at: burn-block-height,
        released-at: u0,
        description: description
      }
    )
    
    ;; Create guarantee entry
    (map-set cash-guarantees
      { guarantee-id: guarantee-id }
      {
        collateral-id: collateral-id,
        guarantor: tx-sender,
        amount: amount,
        locked: true,
        release-date: release-date
      }
    )
    
    ;; Update credit collateral mapping
    (match (map-get? credit-collateral-mapping { credit-id: credit-id })
      existing
        (map-set credit-collateral-mapping
          { credit-id: credit-id }
          {
            total-collateral-value: (+ (get total-collateral-value existing) amount),
            collateral-ids: (unwrap-panic (as-max-len? (append (get collateral-ids existing) collateral-id) u10)),
            collateral-count: (+ (get collateral-count existing) u1)
          }
        )
      (map-set credit-collateral-mapping
        { credit-id: credit-id }
        {
          total-collateral-value: amount,
          collateral-ids: (list collateral-id),
          collateral-count: u1
        }
      )
    )
    
    ;; Update guarantor tracking
    (match (map-get? guarantor-registry { guarantor: tx-sender })
      existing
        (map-set guarantor-registry
          { guarantor: tx-sender }
          {
            total-guaranteed: (+ (get total-guaranteed existing) amount),
            active-guarantees: (+ (get active-guarantees existing) u1),
            successful-releases: (get successful-releases existing),
            claimed-defaults: (get claimed-defaults existing)
          }
        )
      (map-set guarantor-registry
        { guarantor: tx-sender }
        {
          total-guaranteed: amount,
          active-guarantees: u1,
          successful-releases: u0,
          claimed-defaults: u0
        }
      )
    )
    
    (var-set next-collateral-id (+ collateral-id u1))
    (var-set total-collateral-value (+ (var-get total-collateral-value) amount))
    (var-set total-guarantees-held (+ (var-get total-guarantees-held) amount))
    (ok collateral-id)
  )
)

;; Public Functions - Collateral Management

(define-public (update-receipt-value
  (collateral-id uint)
  (new-value uint))
  (let
    (
      (collateral (unwrap! (map-get? collateral-registry { collateral-id: collateral-id }) err-not-found))
      (old-value (get current-value collateral))
    )
    (asserts! (or (is-eq tx-sender (get depositor collateral))
                  (is-contract-owner)) err-unauthorized)
    (asserts! (is-eq (get collateral-type collateral) type-produce-receipt) err-invalid-status)
    (asserts! (is-eq (get status collateral) status-active) err-invalid-status)
    
    (map-set collateral-registry
      { collateral-id: collateral-id }
      (merge collateral { current-value: new-value })
    )
    
    ;; Update total collateral value
    (if (> new-value old-value)
      (var-set total-collateral-value (+ (var-get total-collateral-value) (- new-value old-value)))
      (var-set total-collateral-value (- (var-get total-collateral-value) (- old-value new-value)))
    )
    
    (ok new-value)
  )
)

(define-public (verify-produce-receipt
  (receipt-id uint))
  (let
    (
      (receipt (unwrap! (map-get? produce-receipts { receipt-id: receipt-id }) err-not-found))
    )
    (asserts! (is-contract-owner) err-owner-only)
    
    (map-set produce-receipts
      { receipt-id: receipt-id }
      (merge receipt {
        verified: true,
        verifier: (some tx-sender)
      })
    )
    (ok true)
  )
)

;; Public Functions - Release

(define-public (release-collateral (collateral-id uint))
  (let
    (
      (collateral (unwrap! (map-get? collateral-registry { collateral-id: collateral-id }) err-not-found))
    )
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (asserts! (is-eq tx-sender (get beneficiary collateral)) err-unauthorized)
    (asserts! (is-eq (get status collateral) status-active) err-already-released)
    
    (map-set collateral-registry
      { collateral-id: collateral-id }
      (merge collateral {
        status: status-released,
        released-at: burn-block-height
      })
    )
    
    ;; Update guarantor stats if cash guarantee
    (if (is-eq (get collateral-type collateral) type-cash-guarantee)
      (match (map-get? guarantor-registry { guarantor: (get depositor collateral) })
        guarantor-data
          (map-set guarantor-registry
            { guarantor: (get depositor collateral) }
            (merge guarantor-data {
              active-guarantees: (- (get active-guarantees guarantor-data) u1),
              successful-releases: (+ (get successful-releases guarantor-data) u1)
            })
          )
        true
      )
      true
    )
    
    (var-set total-collateral-value (- (var-get total-collateral-value) (get current-value collateral)))
    (ok true)
  )
)

;; Public Functions - Default Claims

(define-public (claim-default (collateral-id uint))
  (let
    (
      (collateral (unwrap! (map-get? collateral-registry { collateral-id: collateral-id }) err-not-found))
    )
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (asserts! (is-eq tx-sender (get beneficiary collateral)) err-unauthorized)
    (asserts! (is-eq (get status collateral) status-active) err-already-claimed)
    
    (map-set collateral-registry
      { collateral-id: collateral-id }
      (merge collateral {
        status: status-claimed,
        released-at: burn-block-height
      })
    )
    
    ;; Update guarantor stats if cash guarantee
    (if (is-eq (get collateral-type collateral) type-cash-guarantee)
      (match (map-get? guarantor-registry { guarantor: (get depositor collateral) })
        guarantor-data
          (map-set guarantor-registry
            { guarantor: (get depositor collateral) }
            (merge guarantor-data {
              active-guarantees: (- (get active-guarantees guarantor-data) u1),
              claimed-defaults: (+ (get claimed-defaults guarantor-data) u1)
            })
          )
        true
      )
      true
    )
    
    (var-set total-collateral-value (- (var-get total-collateral-value) (get current-value collateral)))
    (var-set total-guarantees-held (if (is-eq (get collateral-type collateral) type-cash-guarantee)
      (- (var-get total-guarantees-held) (get current-value collateral))
      (var-get total-guarantees-held)))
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

(define-read-only (get-collateral-details (collateral-id uint))
  (ok (map-get? collateral-registry { collateral-id: collateral-id }))
)

(define-read-only (get-produce-receipt (receipt-id uint))
  (ok (map-get? produce-receipts { receipt-id: receipt-id }))
)

(define-read-only (get-cash-guarantee (guarantee-id uint))
  (ok (map-get? cash-guarantees { guarantee-id: guarantee-id }))
)

(define-read-only (get-credit-collateral (credit-id uint))
  (ok (map-get? credit-collateral-mapping { credit-id: credit-id }))
)

(define-read-only (get-total-collateral-value (credit-id uint))
  (match (map-get? credit-collateral-mapping { credit-id: credit-id })
    mapping
      (ok (get total-collateral-value mapping))
    (ok u0)
  )
)

(define-read-only (get-guarantor-stats (guarantor principal))
  (ok (map-get? guarantor-registry { guarantor: guarantor }))
)

(define-read-only (check-guarantee-status (guarantee-id uint))
  (match (map-get? cash-guarantees { guarantee-id: guarantee-id })
    guarantee
      (ok (get locked guarantee))
    (ok false)
  )
)

(define-read-only (get-contract-stats)
  (ok {
    total-collateral-value: (var-get total-collateral-value),
    total-guarantees-held: (var-get total-guarantees-held),
    paused: (var-get contract-paused)
  })
)

;; title: collateral-escrow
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

