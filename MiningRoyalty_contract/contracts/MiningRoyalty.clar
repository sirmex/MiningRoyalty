;; title: MiningRoyalty
;; version: 1.0.0
;; summary: Multi-signature wallet for mining royalties requiring landowner and mining company approval
;; description: This contract manages mining royalty payments with a 2-of-2 multi-sig requirement
;;              between the landowner and mining company. Both parties must approve withdrawals.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-already-approved (err u102))
(define-constant err-not-approved (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-insufficient-balance (err u105))
(define-constant err-already-initialized (err u106))
(define-constant err-not-initialized (err u107))
(define-constant err-invalid-parties (err u108))
(define-constant err-withdrawal-not-found (err u109))
(define-constant err-already-executed (err u110))

;; data vars
(define-data-var landowner (optional principal) none)
(define-data-var mining-company (optional principal) none)
(define-data-var initialized bool false)
(define-data-var withdrawal-nonce uint u0)

;; data maps
;; Track withdrawal requests
(define-map withdrawal-requests
    uint
    {
        recipient: principal,
        amount: uint,
        landowner-approved: bool,
        company-approved: bool,
        executed: bool,
        created-at: uint
    }
)

;; public functions

;; Initialize the contract with landowner and mining company principals
(define-public (initialize (landowner-principal principal) (company-principal principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (not (var-get initialized)) err-already-initialized)
        (asserts! (not (is-eq landowner-principal company-principal)) err-invalid-parties)

        (var-set landowner (some landowner-principal))
        (var-set mining-company (some company-principal))
        (var-set initialized true)

        (ok true)
    )
)

;; Deposit STX into the royalty wallet
(define-public (deposit (amount uint))
    (begin
        (asserts! (var-get initialized) err-not-initialized)
        (asserts! (> amount u0) err-invalid-amount)

        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (ok true)
    )
)

;; Create a withdrawal request
(define-public (create-withdrawal (recipient principal) (amount uint))
    (let
        (
            (current-nonce (var-get withdrawal-nonce))
            (sender tx-sender)
        )
        (asserts! (var-get initialized) err-not-initialized)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (or
            (is-eq (some sender) (var-get landowner))
            (is-eq (some sender) (var-get mining-company))
        ) err-not-authorized)

        ;; Create the withdrawal request
        (map-set withdrawal-requests current-nonce {
            recipient: recipient,
            amount: amount,
            landowner-approved: (is-eq (some sender) (var-get landowner)),
            company-approved: (is-eq (some sender) (var-get mining-company)),
            executed: false,
            created-at: stacks-block-height
        })

        (var-set withdrawal-nonce (+ current-nonce u1))
        (ok current-nonce)
    )
)

;; Approve a withdrawal request
(define-public (approve-withdrawal (withdrawal-id uint))
    (let
        (
            (withdrawal (unwrap! (map-get? withdrawal-requests withdrawal-id) err-withdrawal-not-found))
            (sender tx-sender)
        )
        (asserts! (var-get initialized) err-not-initialized)
        (asserts! (not (get executed withdrawal)) err-already-executed)

        ;; Check if sender is landowner
        (if (is-eq (some sender) (var-get landowner))
            (begin
                (asserts! (not (get landowner-approved withdrawal)) err-already-approved)
                (map-set withdrawal-requests withdrawal-id
                    (merge withdrawal { landowner-approved: true })
                )
                (ok true)
            )
            ;; Check if sender is mining company
            (if (is-eq (some sender) (var-get mining-company))
                (begin
                    (asserts! (not (get company-approved withdrawal)) err-already-approved)
                    (map-set withdrawal-requests withdrawal-id
                        (merge withdrawal { company-approved: true })
                    )
                    (ok true)
                )
                err-not-authorized
            )
        )
    )
)

;; Execute an approved withdrawal
(define-public (execute-withdrawal (withdrawal-id uint))
    (let
        (
            (withdrawal (unwrap! (map-get? withdrawal-requests withdrawal-id) err-withdrawal-not-found))
            (contract-balance (stx-get-balance (as-contract tx-sender)))
        )
        (asserts! (var-get initialized) err-not-initialized)
        (asserts! (not (get executed withdrawal)) err-already-executed)
        (asserts! (get landowner-approved withdrawal) err-not-approved)
        (asserts! (get company-approved withdrawal) err-not-approved)
        (asserts! (>= contract-balance (get amount withdrawal)) err-insufficient-balance)

        ;; Mark as executed
        (map-set withdrawal-requests withdrawal-id
            (merge withdrawal { executed: true })
        )

        ;; Transfer the funds
        (try! (as-contract (stx-transfer? (get amount withdrawal) tx-sender (get recipient withdrawal))))
        (ok true)
    )
)

;; read only functions

;; Get the current balance of the contract
(define-read-only (get-balance)
    (ok (stx-get-balance (as-contract tx-sender)))
)

;; Get landowner principal
(define-read-only (get-landowner)
    (ok (var-get landowner))
)

;; Get mining company principal
(define-read-only (get-mining-company)
    (ok (var-get mining-company))
)

;; Get initialization status
(define-read-only (get-initialized)
    (ok (var-get initialized))
)

;; Get withdrawal request details
(define-read-only (get-withdrawal-request (withdrawal-id uint))
    (ok (map-get? withdrawal-requests withdrawal-id))
)

;; Get current withdrawal nonce
(define-read-only (get-withdrawal-nonce)
    (ok (var-get withdrawal-nonce))
)

;; Check if a withdrawal is fully approved
(define-read-only (is-withdrawal-approved (withdrawal-id uint))
    (match (map-get? withdrawal-requests withdrawal-id)
        withdrawal (ok (and
            (get landowner-approved withdrawal)
            (get company-approved withdrawal)
            (not (get executed withdrawal))
        ))
        (ok false)
    )
)
