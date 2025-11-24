;; title: BridgeDAO
;; version: 1.0.0
;; summary: A governance pool for managing cross-chain liquidity bridge parameters
;; description: Token holders govern bridge parameters through weighted voting based on tokenized governance assets

;; traits
;;

;; token definitions
;; SIP-010 compliant fungible token for governance
(define-fungible-token bridge-governance-token)

;; constants
;;
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-AUTHORIZED (err u101))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u102))
(define-constant ERR-PROPOSAL-EXPIRED (err u103))
(define-constant ERR-PROPOSAL-STILL-ACTIVE (err u104))
(define-constant ERR-ALREADY-VOTED (err u105))
(define-constant ERR-INSUFFICIENT-BALANCE (err u106))
(define-constant ERR-INVALID-PARAMETER (err u107))
(define-constant ERR-PROPOSAL-NOT-PASSED (err u108))
(define-constant ERR-ALREADY-EXECUTED (err u109))

;; Proposal voting period (in blocks)
(define-constant VOTING-PERIOD u1440) ;; ~10 days (assuming 10 min blocks)

;; Minimum quorum percentage (basis points, 1000 = 10%)
(define-constant QUORUM-THRESHOLD u1000)

;; Minimum approval percentage (basis points, 5000 = 50%)
(define-constant APPROVAL-THRESHOLD u5000)

;; data vars
;;
(define-data-var proposal-count uint u0)
(define-data-var total-supply uint u0)

;; Bridge parameters
(define-data-var min-bridge-amount uint u1000000) ;; 1 STX in microSTX
(define-data-var max-bridge-amount uint u1000000000000) ;; 1M STX
(define-data-var bridge-fee-basis-points uint u30) ;; 0.3%
(define-data-var emergency-pause bool false)

;; data maps
;;

;; Store proposal details
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 50),
        description: (string-ascii 255),
        parameter-type: (string-ascii 30),
        new-value: uint,
        start-block: uint,
        end-block: uint,
        votes-for: uint,
        votes-against: uint,
        executed: bool
    }
)

;; Track who has voted on each proposal
(define-map votes
    {proposal-id: uint, voter: principal}
    {vote: bool, amount: uint}
)

;; Track governance token balances
(define-map token-balances
    principal
    uint
)

;; public functions
;;

;; Initialize governance tokens (only owner)
(define-public (mint-governance-tokens (recipient principal) (amount uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (try! (ft-mint? bridge-governance-token amount recipient))
        (map-set token-balances recipient
            (+ (get-token-balance recipient) amount))
        (var-set total-supply (+ (var-get total-supply) amount))
        (ok true)
    )
)

;; Transfer governance tokens
(define-public (transfer-tokens (amount uint) (sender principal) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender sender) ERR-NOT-AUTHORIZED)
        (asserts! (>= (get-token-balance sender) amount) ERR-INSUFFICIENT-BALANCE)
        (try! (ft-transfer? bridge-governance-token amount sender recipient))
        (map-set token-balances sender
            (- (get-token-balance sender) amount))
        (map-set token-balances recipient
            (+ (get-token-balance recipient) amount))
        (ok true)
    )
)

;; Create a new proposal to change bridge parameters
(define-public (create-proposal
    (title (string-ascii 50))
    (description (string-ascii 255))
    (parameter-type (string-ascii 30))
    (new-value uint))
    (let
        (
            (proposal-id (+ (var-get proposal-count) u1))
            (start-block stacks-block-height)
            (end-block (+ stacks-block-height VOTING-PERIOD))
        )
        ;; Ensure proposer has governance tokens
        (asserts! (> (get-token-balance tx-sender) u0) ERR-INSUFFICIENT-BALANCE)

        ;; Validate parameter type
        (asserts! (or
            (is-eq parameter-type "min-bridge-amount")
            (is-eq parameter-type "max-bridge-amount")
            (is-eq parameter-type "bridge-fee-bps")
            (is-eq parameter-type "emergency-pause"))
            ERR-INVALID-PARAMETER)

        ;; Store proposal
        (map-set proposals proposal-id {
            proposer: tx-sender,
            title: title,
            description: description,
            parameter-type: parameter-type,
            new-value: new-value,
            start-block: start-block,
            end-block: end-block,
            votes-for: u0,
            votes-against: u0,
            executed: false
        })

        (var-set proposal-count proposal-id)
        (ok proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote (proposal-id uint) (support bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (voter-balance (get-token-balance tx-sender))
        )
        ;; Check voter has tokens
        (asserts! (> voter-balance u0) ERR-INSUFFICIENT-BALANCE)

        ;; Check proposal is active
        (asserts! (>= stacks-block-height (get start-block proposal)) ERR-PROPOSAL-NOT-FOUND)
        (asserts! (<= stacks-block-height (get end-block proposal)) ERR-PROPOSAL-EXPIRED)

        ;; Check voter hasn't already voted
        (asserts! (is-none (map-get? votes {proposal-id: proposal-id, voter: tx-sender}))
            ERR-ALREADY-VOTED)

        ;; Record vote
        (map-set votes {proposal-id: proposal-id, voter: tx-sender}
            {vote: support, amount: voter-balance})

        ;; Update proposal vote counts
        (if support
            (map-set proposals proposal-id
                (merge proposal {votes-for: (+ (get votes-for proposal) voter-balance)}))
            (map-set proposals proposal-id
                (merge proposal {votes-against: (+ (get votes-against proposal) voter-balance)}))
        )

        (ok true)
    )
)

;; Execute a passed proposal
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
            (total-tokens (var-get total-supply))
        )
        ;; Check proposal voting period has ended
        (asserts! (> stacks-block-height (get end-block proposal)) ERR-PROPOSAL-STILL-ACTIVE)

        ;; Check not already executed
        (asserts! (not (get executed proposal)) ERR-ALREADY-EXECUTED)

        ;; Check quorum (minimum participation)
        (asserts! (>= (* total-votes u10000) (* total-tokens QUORUM-THRESHOLD))
            ERR-PROPOSAL-NOT-PASSED)

        ;; Check approval threshold
        (asserts! (>= (* (get votes-for proposal) u10000) (* total-votes APPROVAL-THRESHOLD))
            ERR-PROPOSAL-NOT-PASSED)

        ;; Execute parameter change
        (try! (apply-parameter-change
            (get parameter-type proposal)
            (get new-value proposal)))

        ;; Mark as executed
        (map-set proposals proposal-id (merge proposal {executed: true}))

        (ok true)
    )
)

;; Emergency pause (owner only)
(define-public (emergency-pause-bridge)
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (var-set emergency-pause true)
        (ok true)
    )
)

;; Emergency unpause (owner only)
(define-public (emergency-unpause-bridge)
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (var-set emergency-pause false)
        (ok true)
    )
)

;; read only functions
;;

;; Get token balance
(define-read-only (get-token-balance (account principal))
    (default-to u0 (map-get? token-balances account))
)

;; Get total supply
(define-read-only (get-total-supply)
    (ok (var-get total-supply))
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (ok (map-get? proposals proposal-id))
)

;; Get vote details
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (ok (map-get? votes {proposal-id: proposal-id, voter: voter}))
)

;; Get current proposal count
(define-read-only (get-proposal-count)
    (ok (var-get proposal-count))
)

;; Get bridge parameters
(define-read-only (get-bridge-parameters)
    (ok {
        min-bridge-amount: (var-get min-bridge-amount),
        max-bridge-amount: (var-get max-bridge-amount),
        bridge-fee-basis-points: (var-get bridge-fee-basis-points),
        emergency-pause: (var-get emergency-pause)
    })
)

;; Check if proposal passed
(define-read-only (check-proposal-status (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
            (total-tokens (var-get total-supply))
        )
        (ok {
            proposal-id: proposal-id,
            active: (<= stacks-block-height (get end-block proposal)),
            quorum-met: (>= (* total-votes u10000) (* total-tokens QUORUM-THRESHOLD)),
            approved: (>= (* (get votes-for proposal) u10000) (* total-votes APPROVAL-THRESHOLD)),
            executed: (get executed proposal)
        })
    )
)

;; private functions
;;

;; Apply parameter change based on type
(define-private (apply-parameter-change (parameter-type (string-ascii 30)) (new-value uint))
    (begin
        (asserts! (or
            (is-eq parameter-type "min-bridge-amount")
            (is-eq parameter-type "max-bridge-amount")
            (is-eq parameter-type "bridge-fee-bps")
            (is-eq parameter-type "emergency-pause"))
            ERR-INVALID-PARAMETER)

        (if (is-eq parameter-type "min-bridge-amount")
            (ok (var-set min-bridge-amount new-value))
            (if (is-eq parameter-type "max-bridge-amount")
                (ok (var-set max-bridge-amount new-value))
                (if (is-eq parameter-type "bridge-fee-bps")
                    (ok (var-set bridge-fee-basis-points new-value))
                    (ok (var-set emergency-pause (if (is-eq new-value u1) true false)))
                )
            )
        )
    )
)
