;; title: DwellingChain
;; version: 1.0.0
;; summary: Multi-unit dwelling coordination protocol for occupant participation
;; description: Token-stratified voting and pooled operational fund deployment for facility administration

;; traits
;;

;; token definitions
;; SIP-010 fungible token for governance voting power
(define-fungible-token dwelling-token)

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-member (err u101))
(define-constant err-already-member (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-proposal-not-found (err u104))
(define-constant err-voting-closed (err u105))
(define-constant err-already-voted (err u106))
(define-constant err-proposal-not-passed (err u107))
(define-constant err-proposal-already-executed (err u108))
(define-constant err-insufficient-funds (err u109))
(define-constant err-invalid-amount (err u110))
(define-constant err-voting-still-active (err u111))

;; Voting period in blocks (approximately 1 week at 10 min/block)
(define-constant voting-period u1008)

;; Minimum quorum percentage (30%)
(define-constant quorum-percentage u30)

;; data vars
;;
(define-data-var proposal-nonce uint u0)
(define-data-var operational-fund uint u0)

;; data maps
;;
;; Track dwelling members and their unit allocations
(define-map members
    principal
    {
        units: uint,
        joined-at: uint,
        active: bool
    }
)

;; Track proposals
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        amount: uint,
        recipient: principal,
        created-at: uint,
        ends-at: uint,
        executed: bool,
        votes-for: uint,
        votes-against: uint
    }
)

;; Track individual votes
(define-map votes
    {proposal-id: uint, voter: principal}
    {vote: bool, weight: uint}
)

;; public functions
;;

;; Initialize member with dwelling tokens based on unit count
(define-public (register-member (member principal) (units uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-none (map-get? members member)) err-already-member)
        (asserts! (> units u0) err-invalid-amount)

        (try! (ft-mint? dwelling-token units member))
        (map-set members member {
            units: units,
            joined-at: stacks-block-height,
            active: true
        })
        (ok true)
    )
)

;; Add additional units to existing member
(define-public (add-units (member principal) (additional-units uint))
    (let
        (
            (current-member (unwrap! (map-get? members member) err-not-member))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> additional-units u0) err-invalid-amount)

        (try! (ft-mint? dwelling-token additional-units member))
        (map-set members member (merge current-member {
            units: (+ (get units current-member) additional-units)
        }))
        (ok true)
    )
)

;; Contribute to operational fund
(define-public (contribute-to-fund (amount uint))
    (begin
        (asserts! (is-some (map-get? members tx-sender)) err-not-member)
        (asserts! (> amount u0) err-invalid-amount)

        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (var-set operational-fund (+ (var-get operational-fund) amount))
        (ok true)
    )
)

;; Create a proposal for fund deployment
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (amount uint)
    (recipient principal))
    (let
        (
            (proposal-id (var-get proposal-nonce))
            (member-data (unwrap! (map-get? members tx-sender) err-not-member))
        )
        (asserts! (get active member-data) err-not-member)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (<= amount (var-get operational-fund)) err-insufficient-funds)

        (map-set proposals proposal-id {
            proposer: tx-sender,
            title: title,
            description: description,
            amount: amount,
            recipient: recipient,
            created-at: stacks-block-height,
            ends-at: (+ stacks-block-height voting-period),
            executed: false,
            votes-for: u0,
            votes-against: u0
        })

        (var-set proposal-nonce (+ proposal-id u1))
        (ok proposal-id)
    )
)

;; Vote on a proposal (true = for, false = against)
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
            (member-data (unwrap! (map-get? members tx-sender) err-not-member))
            (voting-power (get units member-data))
        )
        (asserts! (get active member-data) err-not-member)
        (asserts! (<= stacks-block-height (get ends-at proposal)) err-voting-closed)
        (asserts! (is-none (map-get? votes {proposal-id: proposal-id, voter: tx-sender})) err-already-voted)

        ;; Record the vote
        (map-set votes {proposal-id: proposal-id, voter: tx-sender} {
            vote: vote-for,
            weight: voting-power
        })

        ;; Update proposal vote counts
        (map-set proposals proposal-id (merge proposal {
            votes-for: (if vote-for
                (+ (get votes-for proposal) voting-power)
                (get votes-for proposal)),
            votes-against: (if vote-for
                (get votes-against proposal)
                (+ (get votes-against proposal) voting-power))
        }))

        (ok true)
    )
)

;; Execute a passed proposal
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
            (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
            (total-supply (ft-get-supply dwelling-token))
        )
        (asserts! (> stacks-block-height (get ends-at proposal)) err-voting-still-active)
        (asserts! (not (get executed proposal)) err-proposal-already-executed)

        ;; Check quorum
        (asserts! (>= (* total-votes u100) (* total-supply quorum-percentage)) err-proposal-not-passed)

        ;; Check if proposal passed
        (asserts! (> (get votes-for proposal) (get votes-against proposal)) err-proposal-not-passed)

        ;; Transfer funds
        (try! (as-contract (stx-transfer? (get amount proposal) tx-sender (get recipient proposal))))

        ;; Update operational fund
        (var-set operational-fund (- (var-get operational-fund) (get amount proposal)))

        ;; Mark as executed
        (map-set proposals proposal-id (merge proposal {executed: true}))

        (ok true)
    )
)

;; Deactivate a member (owner only)
(define-public (deactivate-member (member principal))
    (let
        (
            (member-data (unwrap! (map-get? members member) err-not-member))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)

        (map-set members member (merge member-data {active: false}))
        (ok true)
    )
)

;; Reactivate a member (owner only)
(define-public (reactivate-member (member principal))
    (let
        (
            (member-data (unwrap! (map-get? members member) err-not-member))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)

        (map-set members member (merge member-data {active: true}))
        (ok true)
    )
)

;; read only functions
;;

;; Get member information
(define-read-only (get-member (member principal))
    (map-get? members member)
)

;; Get member voting power
(define-read-only (get-voting-power (member principal))
    (match (map-get? members member)
        member-data (ok (get units member-data))
        err-not-member
    )
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get vote details
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes {proposal-id: proposal-id, voter: voter})
)

;; Get operational fund balance
(define-read-only (get-operational-fund)
    (ok (var-get operational-fund))
)

;; Get total token supply (total voting power)
(define-read-only (get-total-voting-power)
    (ok (ft-get-supply dwelling-token))
)

;; Check if proposal has reached quorum
(define-read-only (has-quorum (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
            (let
                (
                    (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
                    (total-supply (ft-get-supply dwelling-token))
                )
                (ok (>= (* total-votes u100) (* total-supply quorum-percentage)))
            )
        err-proposal-not-found
    )
)

;; Check if proposal has passed
(define-read-only (has-passed (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
            (ok (> (get votes-for proposal) (get votes-against proposal)))
        err-proposal-not-found
    )
)

;; Get proposal status
(define-read-only (get-proposal-status (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
            (ok {
                is-active: (<= stacks-block-height (get ends-at proposal)),
                is-executed: (get executed proposal),
                votes-for: (get votes-for proposal),
                votes-against: (get votes-against proposal),
                total-votes: (+ (get votes-for proposal) (get votes-against proposal))
            })
        err-proposal-not-found
    )
)

;; private functions
;;
