;; Tourism Rewards Platform - Main Contract
;; A decentralized tourism booking system with loyalty rewards

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-params (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-booking-not-active (err u106))
(define-constant err-already-checked-in (err u107))
(define-constant err-not-checked-in (err u108))
(define-constant err-invalid-status (err u109))
(define-constant err-insufficient-tokens (err u110))
(define-constant err-listing-unavailable (err u111))
(define-constant err-invalid-dates (err u112))

;; Reward rate: 5% of booking value as loyalty tokens
(define-constant reward-rate u5)
(define-constant reward-divisor u100)

;; Data Variables
(define-data-var listing-id-nonce uint u0)
(define-data-var booking-id-nonce uint u0)
(define-data-var total-loyalty-tokens-issued uint u0)
(define-data-var platform-fee-percentage uint u2) ;; 2% platform fee

;; Data Maps

;; Provider Registry
(define-map providers
  principal
  {
    business-name: (string-ascii 100),
    registration-block: uint,
    total-bookings: uint,
    total-earnings: uint,
    reputation-score: uint,
    active: bool
  }
)

;; Traveler Registry
(define-map travelers
  principal
  {
    registration-block: uint,
    total-stays: uint,
    total-spent: uint,
    loyalty-tokens: uint
  }
)

;; Accommodation Listings
(define-map listings
  uint
  {
    provider: principal,
    title: (string-ascii 100),
    location: (string-ascii 100),
    description: (string-ascii 500),
    price-per-night: uint,
    max-guests: uint,
    available: bool,
    total-bookings: uint,
    created-block: uint
  }
)

;; Bookings
(define-map bookings
  uint
  {
    listing-id: uint,
    traveler: principal,
    provider: principal,
    check-in-date: uint,
    check-out-date: uint,
    number-of-nights: uint,
    number-of-guests: uint,
    total-price: uint,
    loyalty-tokens-used: uint,
    status: (string-ascii 20),
    created-block: uint,
    checked-in-block: (optional uint),
    checked-out-block: (optional uint),
    reward-tokens-earned: uint
  }
)

;; Provider Earnings Tracking
(define-map provider-earnings
  { provider: principal, listing-id: uint }
  {
    total-revenue: uint,
    booking-count: uint
  }
)

;; Listing Availability Calendar
(define-map listing-bookings
  { listing-id: uint, date: uint }
  { booked: bool, booking-id: uint }
)

;; Read-Only Functions

(define-read-only (get-provider (provider-principal principal))
  (map-get? providers provider-principal)
)

(define-read-only (get-traveler (traveler-principal principal))
  (map-get? travelers traveler-principal)
)

(define-read-only (get-listing (listing-id uint))
  (map-get? listings listing-id)
)

(define-read-only (get-booking (booking-id uint))
  (map-get? bookings booking-id)
)

(define-read-only (get-loyalty-balance (traveler-principal principal))
  (match (map-get? travelers traveler-principal)
    traveler (ok (get loyalty-tokens traveler))
    (ok u0)
  )
)

(define-read-only (get-provider-earnings (provider-principal principal) (listing-id uint))
  (map-get? provider-earnings { provider: provider-principal, listing-id: listing-id })
)

(define-read-only (calculate-reward-tokens (booking-amount uint))
  (/ (* booking-amount reward-rate) reward-divisor)
)

(define-read-only (get-platform-fee-percentage)
  (ok (var-get platform-fee-percentage))
)

(define-read-only (get-total-loyalty-tokens-issued)
  (ok (var-get total-loyalty-tokens-issued))
)

(define-read-only (get-listing-id-nonce)
  (ok (var-get listing-id-nonce))
)

(define-read-only (get-booking-id-nonce)
  (ok (var-get booking-id-nonce))
)

(define-read-only (check-date-booked (listing-id uint) (date uint))
  (match (map-get? listing-bookings { listing-id: listing-id, date: date })
    booking-entry (get booked booking-entry)
    false
  )
)

;; Private Helper Functions


(define-private (calculate-platform-fee (amount uint))
  (/ (* amount (var-get platform-fee-percentage)) u100)
)

(define-private (calculate-provider-payout (amount uint))
  (- amount (calculate-platform-fee amount))
)

;; Public Functions

;; Provider Registration
(define-public (register-provider (business-name (string-ascii 100)))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? providers caller)) err-already-exists)
    (ok (map-set providers caller
      {
        business-name: business-name,
        registration-block: stacks-block-height,
        total-bookings: u0,
        total-earnings: u0,
        reputation-score: u100,
        active: true
      }
    ))
  )
)

;; Traveler Registration
(define-public (register-traveler)
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? travelers caller)) err-already-exists)
    (ok (map-set travelers caller
      {
        registration-block: stacks-block-height,
        total-stays: u0,
        total-spent: u0,
        loyalty-tokens: u0
      }
    ))
  )
)

;; Create Listing
(define-public (create-listing
    (title (string-ascii 100))
    (location (string-ascii 100))
    (description (string-ascii 500))
    (price-per-night uint)
    (max-guests uint)
  )
  (let
    (
      (caller tx-sender)
      (new-listing-id (+ (var-get listing-id-nonce) u1))
    )
    (asserts! (is-some (map-get? providers caller)) err-unauthorized)
    (asserts! (> price-per-night u0) err-invalid-params)
    (asserts! (> max-guests u0) err-invalid-params)
    
    (map-set listings new-listing-id
      {
        provider: caller,
        title: title,
        location: location,
        description: description,
        price-per-night: price-per-night,
        max-guests: max-guests,
        available: true,
        total-bookings: u0,
        created-block: stacks-block-height
      }
    )
    
    (var-set listing-id-nonce new-listing-id)
    (ok new-listing-id)
  )
)

;; Update Listing Availability
(define-public (update-listing-availability (listing-id uint) (available bool))
  (let
    (
      (caller tx-sender)
      (listing (unwrap! (map-get? listings listing-id) err-not-found))
    )
    (asserts! (is-eq caller (get provider listing)) err-unauthorized)
    
    (ok (map-set listings listing-id
      (merge listing { available: available })
    ))
  )
)

;; Create Booking
(define-public (create-booking
    (listing-id uint)
    (check-in-date uint)
    (check-out-date uint)
    (number-of-guests uint)
    (loyalty-tokens-to-use uint)
  )
  (let
    (
      (caller tx-sender)
      (listing (unwrap! (map-get? listings listing-id) err-not-found))
      (traveler-data (unwrap! (map-get? travelers caller) err-unauthorized))
      (new-booking-id (+ (var-get booking-id-nonce) u1))
      (number-of-nights (- check-out-date check-in-date))
      (base-price (* (get price-per-night listing) number-of-nights))
      (token-discount (if (<= loyalty-tokens-to-use (get loyalty-tokens traveler-data)) 
                         loyalty-tokens-to-use 
                         (get loyalty-tokens traveler-data)))
      (final-price (if (>= base-price token-discount) (- base-price token-discount) u0))
    )
    (asserts! (get available listing) err-listing-unavailable)
    (asserts! (> check-out-date check-in-date) err-invalid-dates)
    (asserts! (<= number-of-guests (get max-guests listing)) err-invalid-params)
    (asserts! (<= token-discount (get loyalty-tokens traveler-data)) err-insufficient-tokens)
    
    ;; Transfer payment from traveler to contract (escrow)
    (try! (stx-transfer? final-price caller (as-contract tx-sender)))
    
    ;; Deduct loyalty tokens if used
    (if (> token-discount u0)
      (map-set travelers caller
        (merge traveler-data
          { loyalty-tokens: (- (get loyalty-tokens traveler-data) token-discount) }
        )
      )
      true
    )
    
    ;; Create booking record
    (map-set bookings new-booking-id
      {
        listing-id: listing-id,
        traveler: caller,
        provider: (get provider listing),
        check-in-date: check-in-date,
        check-out-date: check-out-date,
        number-of-nights: number-of-nights,
        number-of-guests: number-of-guests,
        total-price: final-price,
        loyalty-tokens-used: token-discount,
        status: "confirmed",
        created-block: stacks-block-height,
        checked-in-block: none,
        checked-out-block: none,
        reward-tokens-earned: u0
      }
    )
    
    ;; Update listing booking count
    (map-set listings listing-id
      (merge listing { total-bookings: (+ (get total-bookings listing) u1) })
    )
    
    (var-set booking-id-nonce new-booking-id)
    (ok new-booking-id)
  )
)

;; Check-in
(define-public (check-in (booking-id uint))
  (let
    (
      (caller tx-sender)
      (booking (unwrap! (map-get? bookings booking-id) err-not-found))
    )
    (asserts! (is-eq caller (get provider booking)) err-unauthorized)
    (asserts! (is-eq (get status booking) "confirmed") err-invalid-status)
    (asserts! (is-none (get checked-in-block booking)) err-already-checked-in)
    
    (ok (map-set bookings booking-id
      (merge booking
        {
          status: "checked-in",
          checked-in-block: (some stacks-block-height)
        }
      )
    ))
  )
)

;; Check-out and Complete Booking
(define-public (check-out (booking-id uint))
  (let
    (
      (caller tx-sender)
      (booking (unwrap! (map-get? bookings booking-id) err-not-found))
      (provider (get provider booking))
      (traveler (get traveler booking))
      (total-price (get total-price booking))
      (reward-tokens (calculate-reward-tokens total-price))
      (platform-fee (calculate-platform-fee total-price))
      (provider-payout (calculate-provider-payout total-price))
      (traveler-data (unwrap! (map-get? travelers traveler) err-not-found))
      (provider-data (unwrap! (map-get? providers provider) err-not-found))
      (listing-id (get listing-id booking))
      (earnings-key { provider: provider, listing-id: listing-id })
      (current-earnings (default-to
        { total-revenue: u0, booking-count: u0 }
        (map-get? provider-earnings earnings-key)
      ))
    )
    (asserts! (is-eq caller provider) err-unauthorized)
    (asserts! (is-eq (get status booking) "checked-in") err-not-checked-in)
    (asserts! (is-none (get checked-out-block booking)) err-invalid-status)
    
    ;; Transfer payment from escrow to provider
    (try! (as-contract (stx-transfer? provider-payout tx-sender provider)))
    
    ;; Award loyalty tokens to traveler
    (map-set travelers traveler
      (merge traveler-data
        {
          total-stays: (+ (get total-stays traveler-data) u1),
          total-spent: (+ (get total-spent traveler-data) total-price),
          loyalty-tokens: (+ (get loyalty-tokens traveler-data) reward-tokens)
        }
      )
    )
    
    ;; Update provider stats
    (map-set providers provider
      (merge provider-data
        {
          total-bookings: (+ (get total-bookings provider-data) u1),
          total-earnings: (+ (get total-earnings provider-data) provider-payout)
        }
      )
    )
    
    ;; Update provider earnings per listing
    (map-set provider-earnings earnings-key
      {
        total-revenue: (+ (get total-revenue current-earnings) provider-payout),
        booking-count: (+ (get booking-count current-earnings) u1)
      }
    )
    
    ;; Update booking status
    (map-set bookings booking-id
      (merge booking
        {
          status: "completed",
          checked-out-block: (some stacks-block-height),
          reward-tokens-earned: reward-tokens
        }
      )
    )
    
    ;; Update total loyalty tokens issued
    (var-set total-loyalty-tokens-issued
      (+ (var-get total-loyalty-tokens-issued) reward-tokens)
    )
    
    (ok true)
  )
)

;; Cancel Booking
(define-public (cancel-booking (booking-id uint))
  (let
    (
      (caller tx-sender)
      (booking (unwrap! (map-get? bookings booking-id) err-not-found))
      (traveler (get traveler booking))
      (total-price (get total-price booking))
      (tokens-used (get loyalty-tokens-used booking))
      (traveler-data (unwrap! (map-get? travelers traveler) err-not-found))
    )
    (asserts! (is-eq caller traveler) err-unauthorized)
    (asserts! (is-eq (get status booking) "confirmed") err-invalid-status)
    
    ;; Refund payment from escrow to traveler
    (try! (as-contract (stx-transfer? total-price tx-sender traveler)))
    
    ;; Refund loyalty tokens if used
    (if (> tokens-used u0)
      (map-set travelers traveler
        (merge traveler-data
          { loyalty-tokens: (+ (get loyalty-tokens traveler-data) tokens-used) }
        )
      )
      true
    )
    
    ;; Update booking status
    (map-set bookings booking-id
      (merge booking { status: "cancelled" })
    )
    
    (ok true)
  )
)

;; Update Listing Price
(define-public (update-listing-price (listing-id uint) (new-price uint))
  (let
    (
      (caller tx-sender)
      (listing (unwrap! (map-get? listings listing-id) err-not-found))
    )
    (asserts! (is-eq caller (get provider listing)) err-unauthorized)
    (asserts! (> new-price u0) err-invalid-params)
    
    (ok (map-set listings listing-id
      (merge listing { price-per-night: new-price })
    ))
  )
)

;; Admin: Update Platform Fee (Owner Only)
(define-public (set-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u10) err-invalid-params) ;; Max 10% fee
    (ok (var-set platform-fee-percentage new-fee))
  )
)

;; Admin: Withdraw Platform Fees (Owner Only)
(define-public (withdraw-platform-fees (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (as-contract (stx-transfer? amount tx-sender contract-owner))
  )
)

;; title: tourism-booking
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

