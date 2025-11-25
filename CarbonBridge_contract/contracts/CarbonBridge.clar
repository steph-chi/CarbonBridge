;; title: CarbonBridge
;; version: 1.0.0
;; summary: Enables cross-chain carbon credit transfers between different blockchain networks
;; description: This contract manages the bridging of carbon credits across chains,
;; allowing users to lock credits on Stacks and mint them on other chains, or vice versa.

;; traits
;;

;; token definitions
;; Define the fungible token for carbon credits
(define-fungible-token carbon-credit)

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-validator (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-transfer-exists (err u104))
(define-constant err-transfer-not-found (err u105))
(define-constant err-transfer-already-completed (err u106))
(define-constant err-invalid-chain (err u107))
(define-constant err-validator-exists (err u108))
(define-constant err-validator-not-found (err u109))

;; data vars
;;
(define-data-var total-locked uint u0)
(define-data-var total-bridged uint u0)
(define-data-var transfer-nonce uint u0)
(define-data-var min-validators-required uint u2)

;; data maps
;;
;; Track validators who can confirm cross-chain transfers
(define-map validators principal bool)

;; Track supported destination chains
(define-map supported-chains (string-ascii 32) bool)

;; Track bridge transfers: transfer-id -> transfer details
(define-map bridge-transfers
  uint
  {
    sender: principal,
    amount: uint,
    destination-chain: (string-ascii 32),
    destination-address: (string-ascii 128),
    status: (string-ascii 16),
    timestamp: uint
  }
)

;; Track validator confirmations for transfers
(define-map transfer-confirmations
  { transfer-id: uint, validator: principal }
  bool
)

;; Track confirmation counts per transfer
(define-map confirmation-counts uint uint)

;; Track incoming transfers from other chains
(define-map incoming-transfers
  (string-ascii 128) ;; external-tx-hash
  {
    recipient: principal,
    amount: uint,
    source-chain: (string-ascii 32),
    completed: bool,
    timestamp: uint
  }
)

;; public functions
;;

;; Initialize the contract with initial supply
(define-public (initialize (initial-supply uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (try! (ft-mint? carbon-credit initial-supply tx-sender))
    (ok true)
  )
)

;; Add a validator
(define-public (add-validator (validator principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? validators validator)) err-validator-exists)
    (ok (map-set validators validator true))
  )
)

;; Remove a validator
(define-public (remove-validator (validator principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-some (map-get? validators validator)) err-validator-not-found)
    (ok (map-delete validators validator))
  )
)

;; Add a supported chain
(define-public (add-supported-chain (chain-name (string-ascii 32)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set supported-chains chain-name true))
  )
)

;; Update minimum validators required
(define-public (set-min-validators (min-count uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-set min-validators-required min-count))
  )
)

;; Lock credits to bridge them to another chain
(define-public (lock-and-bridge
  (amount uint)
  (destination-chain (string-ascii 32))
  (destination-address (string-ascii 128))
)
  (let
    (
      (current-nonce (var-get transfer-nonce))
      (sender tx-sender)
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-chain-supported destination-chain) err-invalid-chain)

    ;; Lock the tokens by transferring to contract
    (try! (ft-transfer? carbon-credit amount sender (as-contract tx-sender)))

    ;; Update total locked
    (var-set total-locked (+ (var-get total-locked) amount))

    ;; Create bridge transfer record
    (map-set bridge-transfers current-nonce
      {
        sender: sender,
        amount: amount,
        destination-chain: destination-chain,
        destination-address: destination-address,
        status: "pending",
        timestamp: stacks-block-height
      }
    )

    ;; Initialize confirmation count
    (map-set confirmation-counts current-nonce u0)

    ;; Increment nonce
    (var-set transfer-nonce (+ current-nonce u1))

    (ok current-nonce)
  )
)

;; Validators confirm outgoing transfers
(define-public (confirm-outgoing-transfer (transfer-id uint))
  (let
    (
      (transfer-data (unwrap! (map-get? bridge-transfers transfer-id) err-transfer-not-found))
      (current-confirmations (default-to u0 (map-get? confirmation-counts transfer-id)))
      (validator tx-sender)
    )
    (asserts! (is-validator validator) err-not-validator)
    (asserts! (is-eq (get status transfer-data) "pending") err-transfer-already-completed)

    ;; Record validator confirmation
    (map-set transfer-confirmations { transfer-id: transfer-id, validator: validator } true)

    ;; Update confirmation count
    (let ((new-count (+ current-confirmations u1)))
      (map-set confirmation-counts transfer-id new-count)

      ;; If we have enough confirmations, mark as completed
      (if (>= new-count (var-get min-validators-required))
        (begin
          (map-set bridge-transfers transfer-id (merge transfer-data { status: "completed" }))
          (var-set total-bridged (+ (var-get total-bridged) (get amount transfer-data)))
          (ok { completed: true, confirmations: new-count })
        )
        (ok { completed: false, confirmations: new-count })
      )
    )
  )
)

;; Process incoming transfer from another chain
(define-public (process-incoming-transfer
  (external-tx-hash (string-ascii 128))
  (recipient principal)
  (amount uint)
  (source-chain (string-ascii 32))
)
  (let
    (
      (validator tx-sender)
      (existing-transfer (map-get? incoming-transfers external-tx-hash))
    )
    (asserts! (is-validator validator) err-not-validator)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-chain-supported source-chain) err-invalid-chain)

    ;; Check if transfer already exists
    (match existing-transfer
      transfer-data
        (begin
          (asserts! (not (get completed transfer-data)) err-transfer-already-completed)
          ;; Unlock/mint tokens to recipient
          (try! (as-contract (ft-transfer? carbon-credit amount tx-sender recipient)))

          ;; Mark as completed
          (map-set incoming-transfers external-tx-hash (merge transfer-data { completed: true }))

          ;; Update total locked (decrease)
          (var-set total-locked (- (var-get total-locked) amount))

          (ok true)
        )
      ;; First validator reporting this transfer
      (begin
        (map-set incoming-transfers external-tx-hash
          {
            recipient: recipient,
            amount: amount,
            source-chain: source-chain,
            completed: false,
            timestamp: stacks-block-height
          }
        )
        (ok false)
      )
    )
  )
)

;; Mint new carbon credits (admin only)
(define-public (mint (amount uint) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)
    (try! (ft-mint? carbon-credit amount recipient))
    (ok true)
  )
)

;; Transfer carbon credits
(define-public (transfer (amount uint) (sender principal) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender sender) err-owner-only)
    (try! (ft-transfer? carbon-credit amount sender recipient))
    (ok true)
  )
)

;; read only functions
;;

;; Check if an address is a validator
(define-read-only (is-validator (address principal))
  (default-to false (map-get? validators address))
)

;; Check if a chain is supported
(define-read-only (is-chain-supported (chain-name (string-ascii 32)))
  (default-to false (map-get? supported-chains chain-name))
)

;; Get transfer details
(define-read-only (get-transfer (transfer-id uint))
  (map-get? bridge-transfers transfer-id)
)

;; Get confirmation count for a transfer
(define-read-only (get-confirmation-count (transfer-id uint))
  (default-to u0 (map-get? confirmation-counts transfer-id))
)

;; Get incoming transfer details
(define-read-only (get-incoming-transfer (external-tx-hash (string-ascii 128)))
  (map-get? incoming-transfers external-tx-hash)
)

;; Get total locked amount
(define-read-only (get-total-locked)
  (var-get total-locked)
)

;; Get total bridged amount
(define-read-only (get-total-bridged)
  (var-get total-bridged)
)

;; Get current transfer nonce
(define-read-only (get-transfer-nonce)
  (var-get transfer-nonce)
)

;; Get minimum validators required
(define-read-only (get-min-validators-required)
  (var-get min-validators-required)
)

;; Get balance of an address
(define-read-only (get-balance (address principal))
  (ok (ft-get-balance carbon-credit address))
)

;; Get total supply
(define-read-only (get-total-supply)
  (ok (ft-get-supply carbon-credit))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  contract-owner
)

;; Check if validator has confirmed a transfer
(define-read-only (has-validator-confirmed (transfer-id uint) (validator principal))
  (default-to false (map-get? transfer-confirmations { transfer-id: transfer-id, validator: validator }))
)

;; private functions
;;
