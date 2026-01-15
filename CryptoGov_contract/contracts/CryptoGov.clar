;; title: CryptoGov
;; version: 1.0.0
;; summary: Token-weighted governance protocol for DeFi and blockchain networks
;; description: Enables community-driven parameter decisions and protocol evolution voting
;;              through a token-weighted voting mechanism where voting power is proportional
;;              to token holdings.

;; traits
;;

;; token definitions
(define-fungible-token governance-token)

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-PROPOSAL-EXPIRED (err u102))
(define-constant ERR-PROPOSAL-NOT-ACTIVE (err u103))
(define-constant ERR-ALREADY-VOTED (err u104))
(define-constant ERR-INSUFFICIENT-TOKENS (err u105))
(define-constant ERR-PROPOSAL-STILL-ACTIVE (err u106))
(define-constant ERR-ALREADY-EXECUTED (err u107))
(define-constant ERR-QUORUM-NOT-MET (err u108))
(define-constant ERR-INVALID-PARAMETER (err u109))
(define-constant ERR-PROPOSAL-NOT-PASSED (err u110))
(define-constant ERR-ZERO-AMOUNT (err u111))

;; Proposal status constants
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-PASSED u2)
(define-constant STATUS-REJECTED u3)
(define-constant STATUS-EXECUTED u4)

;; data vars
(define-data-var proposal-count uint u0)
(define-data-var quorum-threshold uint u1000) ;; Minimum votes required (in tokens)
(define-data-var voting-period uint u144) ;; ~24 hours in blocks (assuming ~10min blocks)
(define-data-var min-proposal-tokens uint u100) ;; Minimum tokens to create proposal
(define-data-var total-supply uint u0)

;; data maps
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        parameter-key: (string-ascii 50),
        parameter-value: uint,
        start-block: uint,
        end-block: uint,
        votes-for: uint,
        votes-against: uint,
        status: uint,
        executed: bool
    }
)

(define-map votes
    { proposal-id: uint, voter: principal }
    { amount: uint, support: bool }
)

(define-map token-balances
    principal
    uint
)

(define-map protocol-parameters
    (string-ascii 50)
    uint
)

(define-map delegates
    principal
    principal
)

(define-map voting-power
    principal
    uint
)

;; private functions

;; Get the voting power for a principal (own tokens + delegated)
(define-private (get-effective-voting-power (account principal))
    (default-to u0 (map-get? voting-power account))
)

;; Update voting power when tokens are transferred or delegated
(define-private (update-voting-power (account principal) (amount uint) (add bool))
    (let
        (
            (current-power (get-effective-voting-power account))
            (delegate (default-to account (map-get? delegates account)))
        )
        (if add
            (map-set voting-power delegate (+ (get-effective-voting-power delegate) amount))
            (map-set voting-power delegate (- (get-effective-voting-power delegate) amount))
        )
    )
)

;; public functions

;; Mint governance tokens (only contract owner)
(define-public (mint (amount uint) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (> amount u0) ERR-ZERO-AMOUNT)
        (try! (ft-mint? governance-token amount recipient))
        (map-set token-balances recipient
            (+ (default-to u0 (map-get? token-balances recipient)) amount))
        (map-set voting-power recipient
            (+ (get-effective-voting-power recipient) amount))
        (var-set total-supply (+ (var-get total-supply) amount))
        (ok true)
    )
)

;; Transfer tokens between accounts
(define-public (transfer (amount uint) (sender principal) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender sender) ERR-NOT-AUTHORIZED)
        (asserts! (> amount u0) ERR-ZERO-AMOUNT)
        (asserts! (>= (default-to u0 (map-get? token-balances sender)) amount) ERR-INSUFFICIENT-TOKENS)
        (try! (ft-transfer? governance-token amount sender recipient))
        ;; Update balances
        (map-set token-balances sender
            (- (default-to u0 (map-get? token-balances sender)) amount))
        (map-set token-balances recipient
            (+ (default-to u0 (map-get? token-balances recipient)) amount))
        ;; Update voting power
        (map-set voting-power sender
            (- (get-effective-voting-power sender) amount))
        (map-set voting-power recipient
            (+ (get-effective-voting-power recipient) amount))
        (ok true)
    )
)

;; Delegate voting power to another address
(define-public (delegate-votes (delegate-to principal))
    (let
        (
            (caller-balance (default-to u0 (map-get? token-balances tx-sender)))
            (current-delegate (default-to tx-sender (map-get? delegates tx-sender)))
        )
        ;; Remove voting power from current delegate
        (map-set voting-power current-delegate
            (- (get-effective-voting-power current-delegate) caller-balance))
        ;; Add voting power to new delegate
        (map-set voting-power delegate-to
            (+ (get-effective-voting-power delegate-to) caller-balance))
        ;; Set new delegate
        (map-set delegates tx-sender delegate-to)
        (ok true)
    )
)

;; Create a new proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (parameter-key (string-ascii 50))
    (parameter-value uint))
    (let
        (
            (proposer-balance (default-to u0 (map-get? token-balances tx-sender)))
            (proposal-id (+ (var-get proposal-count) u1))
            (start stacks-block-height)
            (end (+ stacks-block-height (var-get voting-period)))
        )
        ;; Check proposer has enough tokens
        (asserts! (>= proposer-balance (var-get min-proposal-tokens)) ERR-INSUFFICIENT-TOKENS)
        ;; Create the proposal
        (map-set proposals proposal-id
            {
                proposer: tx-sender,
                title: title,
                description: description,
                parameter-key: parameter-key,
                parameter-value: parameter-value,
                start-block: start,
                end-block: end,
                votes-for: u0,
                votes-against: u0,
                status: STATUS-ACTIVE,
                executed: false
            }
        )
        (var-set proposal-count proposal-id)
        (ok proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote (proposal-id uint) (support bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (voter-power (get-effective-voting-power tx-sender))
            (existing-vote (map-get? votes { proposal-id: proposal-id, voter: tx-sender }))
        )
        ;; Validate proposal is active
        (asserts! (is-eq (get status proposal) STATUS-ACTIVE) ERR-PROPOSAL-NOT-ACTIVE)
        (asserts! (<= stacks-block-height (get end-block proposal)) ERR-PROPOSAL-EXPIRED)
        ;; Check voter has voting power
        (asserts! (> voter-power u0) ERR-INSUFFICIENT-TOKENS)
        ;; Check hasn't already voted
        (asserts! (is-none existing-vote) ERR-ALREADY-VOTED)
        ;; Record the vote
        (map-set votes
            { proposal-id: proposal-id, voter: tx-sender }
            { amount: voter-power, support: support }
        )
        ;; Update proposal vote counts
        (if support
            (map-set proposals proposal-id
                (merge proposal { votes-for: (+ (get votes-for proposal) voter-power) }))
            (map-set proposals proposal-id
                (merge proposal { votes-against: (+ (get votes-against proposal) voter-power) }))
        )
        (ok true)
    )
)

;; Finalize a proposal after voting period ends
(define-public (finalize-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
        )
        ;; Check proposal is still active
        (asserts! (is-eq (get status proposal) STATUS-ACTIVE) ERR-PROPOSAL-NOT-ACTIVE)
        ;; Check voting period has ended
        (asserts! (> stacks-block-height (get end-block proposal)) ERR-PROPOSAL-STILL-ACTIVE)
        ;; Determine outcome
        (if (and
                (>= total-votes (var-get quorum-threshold))
                (> (get votes-for proposal) (get votes-against proposal)))
            ;; Proposal passed
            (begin
                (map-set proposals proposal-id
                    (merge proposal { status: STATUS-PASSED }))
                (ok STATUS-PASSED)
            )
            ;; Proposal rejected
            (begin
                (map-set proposals proposal-id
                    (merge proposal { status: STATUS-REJECTED }))
                (ok STATUS-REJECTED)
            )
        )
    )
)

;; Execute a passed proposal
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        )
        ;; Check proposal passed
        (asserts! (is-eq (get status proposal) STATUS-PASSED) ERR-PROPOSAL-NOT-PASSED)
        ;; Check not already executed
        (asserts! (not (get executed proposal)) ERR-ALREADY-EXECUTED)
        ;; Execute: Update the protocol parameter
        (map-set protocol-parameters
            (get parameter-key proposal)
            (get parameter-value proposal))
        ;; Mark as executed
        (map-set proposals proposal-id
            (merge proposal { status: STATUS-EXECUTED, executed: true }))
        (ok true)
    )
)

;; Admin function to update governance parameters
(define-public (set-governance-parameter (param (string-ascii 20)) (value uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (> value u0) ERR-INVALID-PARAMETER)
        (if (is-eq param "quorum")
            (var-set quorum-threshold value)
            (if (is-eq param "voting-period")
                (var-set voting-period value)
                (if (is-eq param "min-tokens")
                    (var-set min-proposal-tokens value)
                    false
                )
            )
        )
        (ok true)
    )
)

;; read only functions

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get vote details for a specific voter on a proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get token balance for an account
(define-read-only (get-balance (account principal))
    (default-to u0 (map-get? token-balances account))
)

;; Get voting power for an account
(define-read-only (get-voting-power (account principal))
    (get-effective-voting-power account)
)

;; Get delegate for an account
(define-read-only (get-delegate (account principal))
    (default-to account (map-get? delegates account))
)

;; Get protocol parameter value
(define-read-only (get-protocol-parameter (key (string-ascii 50)))
    (map-get? protocol-parameters key)
)

;; Get governance settings
(define-read-only (get-governance-settings)
    {
        quorum-threshold: (var-get quorum-threshold),
        voting-period: (var-get voting-period),
        min-proposal-tokens: (var-get min-proposal-tokens),
        total-supply: (var-get total-supply),
        proposal-count: (var-get proposal-count)
    }
)

;; Get total token supply
(define-read-only (get-total-supply)
    (var-get total-supply)
)

;; Get proposal count
(define-read-only (get-proposal-count)
    (var-get proposal-count)
)

;; Check if proposal is active
(define-read-only (is-proposal-active (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (and
            (is-eq (get status proposal) STATUS-ACTIVE)
            (<= stacks-block-height (get end-block proposal)))
        false
    )
)

;; Get fungible token balance (standard interface)
(define-read-only (get-ft-balance (account principal))
    (ft-get-balance governance-token account)
)
