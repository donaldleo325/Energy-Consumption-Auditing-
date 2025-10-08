;; Energy Consumption Auditing - Transparent Utility Usage and Billing
;; Smart contract for tracking and auditing energy consumption

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-data (err u104))
(define-constant err-payment-failed (err u105))
(define-constant err-already-paid (err u106))

;; Data Variables
(define-data-var meter-count uint u0)
(define-data-var reading-count uint u0)
(define-data-var utility-rate uint u50) ;; Rate per kWh in micro-STX

;; Data Maps
(define-map energy-meters
  { meter-id: uint }
  {
    owner: principal,
    location: (string-ascii 100),
    meter-type: (string-ascii 20),
    installation-date: uint,
    is-active: bool,
    total-consumption: uint,
    last-reading: uint
  }
)

(define-map consumption-readings
  { reading-id: uint }
  {
    meter-id: uint,
    reading-date: uint,
    consumption-kwh: uint,
    recorded-by: principal,
    billing-amount: uint,
    is-paid: bool,
    payment-date: (optional uint)
  }
)

(define-map meter-owners
  { owner: principal }
  { meter-ids: (list 20 uint) }
)

(define-map monthly-bills
  { meter-id: uint, month: uint, year: uint }
  {
    total-consumption: uint,
    total-amount: uint,
    is-paid: bool
  }
)

;; Authorized utility providers
(define-map utility-providers
  { provider: principal }
  { is-authorized: bool }
)

;; Read-only functions
(define-read-only (get-meter (meter-id uint))
  (map-get? energy-meters { meter-id: meter-id })
)

(define-read-only (get-reading (reading-id uint))
  (map-get? consumption-readings { reading-id: reading-id })
)

(define-read-only (get-utility-rate)
  (ok (var-get utility-rate))
)

(define-read-only (get-owner-meters (owner principal))
  (map-get? meter-owners { owner: owner })
)

(define-read-only (get-monthly-bill (meter-id uint) (month uint) (year uint))
  (map-get? monthly-bills { meter-id: meter-id, month: month, year: year })
)

(define-read-only (is-authorized-provider (provider principal))
  (default-to false (get is-authorized 
    (map-get? utility-providers { provider: provider })))
)

;; Public functions

;; Register a new energy meter
(define-public (register-meter (location (string-ascii 100)) (meter-type (string-ascii 20)))
  (let
    (
      (new-meter-id (+ (var-get meter-count) u1))
      (owner-data (default-to { meter-ids: (list) } 
        (map-get? meter-owners { owner: tx-sender })))
    )
    (map-set energy-meters
      { meter-id: new-meter-id }
      {
        owner: tx-sender,
        location: location,
        meter-type: meter-type,
        installation-date: stacks-block-height,
        is-active: true,
        total-consumption: u0,
        last-reading: u0
      }
    )
    
    (map-set meter-owners
      { owner: tx-sender }
      { meter-ids: (unwrap-panic (as-max-len? 
        (append (get meter-ids owner-data) new-meter-id) u20)) }
    )
    
    (var-set meter-count new-meter-id)
    (ok new-meter-id)
  )
)

;; Record consumption reading (authorized providers only)
(define-public (record-reading (meter-id uint) (consumption-kwh uint))
  (let
    (
      (meter (unwrap! (get-meter meter-id) err-not-found))
      (new-reading-id (+ (var-get reading-count) u1))
      (billing-amount (* consumption-kwh (var-get utility-rate)))
    )
    (asserts! (or (is-eq tx-sender contract-owner) 
                  (is-authorized-provider tx-sender)) err-unauthorized)
    (asserts! (get is-active meter) err-unauthorized)
    (asserts! (> consumption-kwh u0) err-invalid-data)
    
    (map-set consumption-readings
      { reading-id: new-reading-id }
      {
        meter-id: meter-id,
        reading-date: stacks-block-height,
        consumption-kwh: consumption-kwh,
        recorded-by: tx-sender,
        billing-amount: billing-amount,
        is-paid: false,
        payment-date: none
      }
    )
    
    (map-set energy-meters
      { meter-id: meter-id }
      (merge meter {
        total-consumption: (+ (get total-consumption meter) consumption-kwh),
        last-reading: consumption-kwh
      })
    )
    
    (var-set reading-count new-reading-id)
    (ok { reading-id: new-reading-id, amount-due: billing-amount })
  )
)

;; Pay utility bill
(define-public (pay-bill (reading-id uint))
  (let
    (
      (reading (unwrap! (get-reading reading-id) err-not-found))
      (meter (unwrap! (get-meter (get meter-id reading)) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner meter)) err-unauthorized)
    (asserts! (not (get is-paid reading)) err-already-paid)
    
    ;; Transfer payment to contract owner (utility company)
    (try! (stx-transfer? (get billing-amount reading) tx-sender contract-owner))
    
    (map-set consumption-readings
      { reading-id: reading-id }
      (merge reading {
        is-paid: true,
        payment-date: (some stacks-block-height)
      })
    )
    
    (ok (get billing-amount reading))
  )
)

;; Update utility rate (owner only)
(define-public (update-utility-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-rate u0) err-invalid-data)
    (var-set utility-rate new-rate)
    (ok true)
  )
)

;; Authorize utility provider (owner only)
(define-public (authorize-provider (provider principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set utility-providers { provider: provider } { is-authorized: true })
    (ok true)
  )
)

;; Revoke provider authorization (owner only)
(define-public (revoke-provider (provider principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set utility-providers { provider: provider } { is-authorized: false })
    (ok true)
  )
)

;; Toggle meter status (owner only)
(define-public (toggle-meter-status (meter-id uint))
  (let
    (
      (meter (unwrap! (get-meter meter-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner meter)) err-unauthorized)
    
    (map-set energy-meters
      { meter-id: meter-id }
      (merge meter { is-active: (not (get is-active meter)) })
    )
    (ok true)
  )
)