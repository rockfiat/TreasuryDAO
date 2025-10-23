;; title: TreasuryDAO
;; version: 1.0.0
;; summary: Treasury management protocol with allocation voting logic
;; description: A DAO contract that allows members to propose fund allocations and vote on them

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-PROPOSAL-EXPIRED (err u102))
(define-constant ERR-PROPOSAL-ACTIVE (err u103))
(define-constant ERR-ALREADY-VOTED (err u104))
(define-constant ERR-INSUFFICIENT-FUNDS (err u105))
(define-constant ERR-PROPOSAL-NOT-PASSED (err u106))
(define-constant ERR-ALREADY-EXECUTED (err u107))
(define-constant ERR-INVALID-AMOUNT (err u108))
(define-constant ERR-PROPOSAL-NOT-EXPIRED (err u109))

;; Voting parameters
(define-constant VOTING-PERIOD u144) ;; ~24 hours in blocks (assuming 10 min blocks)
(define-constant QUORUM-THRESHOLD u50) ;; 50% quorum required
(define-constant APPROVAL-THRESHOLD u60) ;; 60% approval required

;; data vars
;;
(define-data-var proposal-count uint u0)
(define-data-var total-voting-power uint u0)

;; data maps
;;
;; Proposal structure
(define-map proposals
    uint
    {
        proposer: principal,
        recipient: principal,
        amount: uint,
        title: (string-ascii 256),
        description: (string-utf8 1024),
        start-block: uint,
        end-block: uint,
        yes-votes: uint,
        no-votes: uint,
        executed: bool,
        passed: bool
    }
)

;; Track votes by proposal and voter
(define-map votes
    {proposal-id: uint, voter: principal}
    {vote: bool, weight: uint}
)

;; Member voting power (can be based on tokens held or membership status)
(define-map voting-power
    principal
    uint
)

;; public functions
;;

;; Register a member with voting power
(define-public (register-member (member principal) (power uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (> power u0) ERR-INVALID-AMOUNT)
        (let
            (
                (current-power (default-to u0 (map-get? voting-power member)))
            )
            (map-set voting-power member power)
            (var-set total-voting-power (+ (- (var-get total-voting-power) current-power) power))
            (ok true)
        )
    )
)

;; Deposit STX to the treasury
(define-public (deposit (amount uint))
    (begin
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (ok amount)
    )
)

;; Create a new allocation proposal
(define-public (create-proposal
    (recipient principal)
    (amount uint)
    (title (string-ascii 256))
    (description (string-utf8 1024)))
    (let
        (
            (proposal-id (+ (var-get proposal-count) u1))
            (start-block stacks-block-height)
            (end-block (+ stacks-block-height VOTING-PERIOD))
        )
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (> (default-to u0 (map-get? voting-power tx-sender)) u0) ERR-NOT-AUTHORIZED)

        (map-set proposals proposal-id
            {
                proposer: tx-sender,
                recipient: recipient,
                amount: amount,
                title: title,
                description: description,
                start-block: start-block,
                end-block: end-block,
                yes-votes: u0,
                no-votes: u0,
                executed: false,
                passed: false
            }
        )
        (var-set proposal-count proposal-id)
        (ok proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote (proposal-id uint) (vote-yes bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (voter-power (unwrap! (map-get? voting-power tx-sender) ERR-NOT-AUTHORIZED))
            (vote-key {proposal-id: proposal-id, voter: tx-sender})
        )
        ;; Check proposal is active
        (asserts! (>= stacks-block-height (get start-block proposal)) ERR-PROPOSAL-ACTIVE)
        (asserts! (<= stacks-block-height (get end-block proposal)) ERR-PROPOSAL-EXPIRED)

        ;; Check hasn't voted already
        (asserts! (is-none (map-get? votes vote-key)) ERR-ALREADY-VOTED)

        ;; Record vote
        (map-set votes vote-key {vote: vote-yes, weight: voter-power})

        ;; Update proposal vote counts
        (if vote-yes
            (map-set proposals proposal-id
                (merge proposal {yes-votes: (+ (get yes-votes proposal) voter-power)})
            )
            (map-set proposals proposal-id
                (merge proposal {no-votes: (+ (get no-votes proposal) voter-power)})
            )
        )
        (ok true)
    )
)

;; Execute a passed proposal
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (total-votes (+ (get yes-votes proposal) (get no-votes proposal)))
            (total-power (var-get total-voting-power))
        )
        ;; Check proposal has ended
        (asserts! (> stacks-block-height (get end-block proposal)) ERR-PROPOSAL-ACTIVE)

        ;; Check not already executed
        (asserts! (not (get executed proposal)) ERR-ALREADY-EXECUTED)

        ;; Check quorum met (50% of voting power participated)
        (asserts! (>= (* total-votes u100) (* total-power QUORUM-THRESHOLD)) ERR-PROPOSAL-NOT-PASSED)

        ;; Check approval threshold met (60% of votes are yes)
        (asserts! (>= (* (get yes-votes proposal) u100) (* total-votes APPROVAL-THRESHOLD)) ERR-PROPOSAL-NOT-PASSED)

        ;; Check treasury has sufficient funds
        (asserts! (>= (stx-get-balance (as-contract tx-sender)) (get amount proposal)) ERR-INSUFFICIENT-FUNDS)

        ;; Transfer funds to recipient
        (try! (as-contract (stx-transfer? (get amount proposal) tx-sender (get recipient proposal))))

        ;; Mark as executed and passed
        (map-set proposals proposal-id
            (merge proposal {executed: true, passed: true})
        )
        (ok true)
    )
)

;; Cancel a proposal (only by proposer if not yet executed)
(define-public (cancel-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender (get proposer proposal)) ERR-NOT-AUTHORIZED)
        (asserts! (not (get executed proposal)) ERR-ALREADY-EXECUTED)
        (asserts! (<= stacks-block-height (get end-block proposal)) ERR-PROPOSAL-EXPIRED)

        ;; Mark as executed (cancelled) but not passed
        (map-set proposals proposal-id
            (merge proposal {executed: true, passed: false})
        )
        (ok true)
    )
)

;; read only functions
;;

;; Get treasury balance
(define-read-only (get-treasury-balance)
    (ok (stx-get-balance (as-contract tx-sender)))
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (ok (map-get? proposals proposal-id))
)

;; Get vote details for a specific voter on a proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (ok (map-get? votes {proposal-id: proposal-id, voter: voter}))
)

;; Get voting power for a member
(define-read-only (get-voting-power (member principal))
    (ok (default-to u0 (map-get? voting-power member)))
)

;; Get total voting power
(define-read-only (get-total-voting-power)
    (ok (var-get total-voting-power))
)

;; Get proposal count
(define-read-only (get-proposal-count)
    (ok (var-get proposal-count))
)

;; Check if proposal has passed (after voting period)
(define-read-only (check-proposal-status (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (total-votes (+ (get yes-votes proposal) (get no-votes proposal)))
            (total-power (var-get total-voting-power))
        )
        (ok {
            quorum-met: (>= (* total-votes u100) (* total-power QUORUM-THRESHOLD)),
            approval-met: (>= (* (get yes-votes proposal) u100) (* total-votes APPROVAL-THRESHOLD)),
            ended: (> stacks-block-height (get end-block proposal)),
            executed: (get executed proposal)
        })
    )
)

;; private functions
;;
