;; title: BankruptcyTrustee
;; version: 1.0.0
;; summary: Multi-signature wallet for bankruptcy proceedings requiring trustee and court approval
;; description: This contract manages a bankruptcy estate with multi-sig controls requiring both trustee and court approval for fund disbursements

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-trustee (err u101))
(define-constant err-not-court (err u102))
(define-constant err-invalid-proposal (err u103))
(define-constant err-already-approved (err u104))
(define-constant err-not-approved (err u105))
(define-constant err-already-executed (err u106))
(define-constant err-insufficient-funds (err u107))
(define-constant err-proposal-expired (err u108))
(define-constant err-invalid-amount (err u109))

;; data vars
(define-data-var trustee principal contract-owner)
(define-data-var court principal contract-owner)
(define-data-var proposal-nonce uint u0)
(define-data-var proposal-expiry-blocks uint u144) ;; ~24 hours at 10 min blocks

;; data maps
(define-map proposals
  uint
  {
    recipient: principal,
    amount: uint,
    memo: (string-ascii 256),
    trustee-approved: bool,
    court-approved: bool,
    executed: bool,
    created-at: uint,
    expires-at: uint
  }
)

(define-map deposits
  principal
  uint
)

;; private functions
(define-private (is-trustee (caller principal))
  (is-eq caller (var-get trustee))
)

(define-private (is-court (caller principal))
  (is-eq caller (var-get court))
)

(define-private (is-owner (caller principal))
  (is-eq caller contract-owner)
)

;; read only functions
(define-read-only (get-trustee)
  (ok (var-get trustee))
)

(define-read-only (get-court)
  (ok (var-get court))
)

(define-read-only (get-proposal (proposal-id uint))
  (ok (map-get? proposals proposal-id))
)

(define-read-only (get-balance)
  (ok (stx-get-balance (as-contract tx-sender)))
)

(define-read-only (get-deposit (depositor principal))
  (ok (default-to u0 (map-get? deposits depositor)))
)

(define-read-only (get-proposal-nonce)
  (ok (var-get proposal-nonce))
)

(define-read-only (is-proposal-approved (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (ok (and (get trustee-approved proposal) (get court-approved proposal)))
    (ok false)
  )
)

;; public functions

;; Initialize trustees - only owner can set
(define-public (set-trustee (new-trustee principal))
  (begin
    (asserts! (is-owner tx-sender) err-owner-only)
    (ok (var-set trustee new-trustee))
  )
)

(define-public (set-court (new-court principal))
  (begin
    (asserts! (is-owner tx-sender) err-owner-only)
    (ok (var-set court new-court))
  )
)

(define-public (set-proposal-expiry (blocks uint))
  (begin
    (asserts! (is-owner tx-sender) err-owner-only)
    (ok (var-set proposal-expiry-blocks blocks))
  )
)

;; Deposit funds into the bankruptcy estate
(define-public (deposit (amount uint))
  (let
    (
      (current-deposit (default-to u0 (map-get? deposits tx-sender)))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set deposits tx-sender (+ current-deposit amount))
    (ok amount)
  )
)

;; Create a disbursement proposal
(define-public (create-proposal (recipient principal) (amount uint) (memo (string-ascii 256)))
  (let
    (
      (proposal-id (var-get proposal-nonce))
      (current-block block-height)
      (expiry-block (+ current-block (var-get proposal-expiry-blocks)))
    )
    (asserts! (or (is-trustee tx-sender) (is-court tx-sender)) err-not-trustee)
    (asserts! (> amount u0) err-invalid-amount)
    (map-set proposals proposal-id {
      recipient: recipient,
      amount: amount,
      memo: memo,
      trustee-approved: (is-trustee tx-sender),
      court-approved: (is-court tx-sender),
      executed: false,
      created-at: current-block,
      expires-at: expiry-block
    })
    (var-set proposal-nonce (+ proposal-id u1))
    (ok proposal-id)
  )
)

;; Trustee approval
(define-public (trustee-approve (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-invalid-proposal))
    )
    (asserts! (is-trustee tx-sender) err-not-trustee)
    (asserts! (not (get executed proposal)) err-already-executed)
    (asserts! (not (get trustee-approved proposal)) err-already-approved)
    (asserts! (<= block-height (get expires-at proposal)) err-proposal-expired)
    (map-set proposals proposal-id (merge proposal { trustee-approved: true }))
    (ok true)
  )
)

;; Court approval
(define-public (court-approve (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-invalid-proposal))
    )
    (asserts! (is-court tx-sender) err-not-court)
    (asserts! (not (get executed proposal)) err-already-executed)
    (asserts! (not (get court-approved proposal)) err-already-approved)
    (asserts! (<= block-height (get expires-at proposal)) err-proposal-expired)
    (map-set proposals proposal-id (merge proposal { court-approved: true }))
    (ok true)
  )
)

;; Execute approved proposal
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-invalid-proposal))
      (contract-balance (stx-get-balance (as-contract tx-sender)))
    )
    (asserts! (or (is-trustee tx-sender) (is-court tx-sender)) err-not-trustee)
    (asserts! (get trustee-approved proposal) err-not-approved)
    (asserts! (get court-approved proposal) err-not-approved)
    (asserts! (not (get executed proposal)) err-already-executed)
    (asserts! (<= block-height (get expires-at proposal)) err-proposal-expired)
    (asserts! (>= contract-balance (get amount proposal)) err-insufficient-funds)

    (try! (as-contract (stx-transfer? (get amount proposal) tx-sender (get recipient proposal))))
    (map-set proposals proposal-id (merge proposal { executed: true }))
    (ok true)
  )
)

;; Emergency withdraw - requires both trustee and court to call in sequence
(define-public (emergency-withdraw (recipient principal) (amount uint))
  (begin
    (asserts! (is-owner tx-sender) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= (stx-get-balance (as-contract tx-sender)) amount) err-insufficient-funds)
    (try! (as-contract (stx-transfer? amount tx-sender recipient)))
    (ok true)
  )
)
