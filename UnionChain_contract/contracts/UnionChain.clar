;; title: UnionChain
;; version: 1.0.0
;; summary: Union election protocol with member-weighted voting and decentralized tabulation oracles
;; description: A decentralized voting system for labor unions that supports member-weighted votes,
;;              multiple elections, and oracle-based vote tabulation for transparency and security.

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ELECTION-NOT-FOUND (err u101))
(define-constant ERR-ELECTION-ENDED (err u102))
(define-constant ERR-ELECTION-NOT-ENDED (err u103))
(define-constant ERR-ALREADY-VOTED (err u104))
(define-constant ERR-NOT-MEMBER (err u105))
(define-constant ERR-INVALID-CHOICE (err u106))
(define-constant ERR-NOT-ORACLE (err u107))
(define-constant ERR-ALREADY-TABULATED (err u108))
(define-constant ERR-INVALID-WEIGHT (err u109))

;; Contract owner
(define-data-var contract-owner principal tx-sender)

;; Election counter
(define-data-var election-nonce uint u0)

;; Data structures
(define-map elections
    { election-id: uint }
    {
        title: (string-ascii 100),
        description: (string-ascii 500),
        creator: principal,
        start-block: uint,
        end-block: uint,
        choices: (list 10 (string-ascii 50)),
        is-active: bool,
        tabulated: bool
    }
)

;; Member registry with voting weights
(define-map members
    { member: principal }
    {
        weight: uint,
        is-active: bool,
        joined-at: uint
    }
)

;; Vote records
(define-map votes
    { election-id: uint, voter: principal }
    {
        choice-index: uint,
        vote-weight: uint,
        stacks-block-height: uint
    }
)

;; Vote tallies (updated by oracles)
(define-map vote-tallies
    { election-id: uint, choice-index: uint }
    { total-weight: uint }
)

;; Oracle registry
(define-map oracles
    { oracle: principal }
    { is-active: bool, tabulations-completed: uint }
)

;; Private functions

(define-private (is-contract-owner)
    (is-eq tx-sender (var-get contract-owner))
)

;; Public functions - Member Management

(define-public (register-member (member principal) (weight uint))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (> weight u0) ERR-INVALID-WEIGHT)
        (ok (map-set members
            { member: member }
            {
                weight: weight,
                is-active: true,
                joined-at: stacks-block-height
            }
        ))
    )
)

(define-public (update-member-weight (member principal) (new-weight uint))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (> new-weight u0) ERR-INVALID-WEIGHT)
        (match (map-get? members { member: member })
            member-data (ok (map-set members
                { member: member }
                (merge member-data { weight: new-weight })
            ))
            ERR-NOT-MEMBER
        )
    )
)

(define-public (deactivate-member (member principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (match (map-get? members { member: member })
            member-data (ok (map-set members
                { member: member }
                (merge member-data { is-active: false })
            ))
            ERR-NOT-MEMBER
        )
    )
)

;; Public functions - Oracle Management

(define-public (register-oracle (oracle principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (ok (map-set oracles
            { oracle: oracle }
            { is-active: true, tabulations-completed: u0 }
        ))
    )
)

(define-public (deactivate-oracle (oracle principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (match (map-get? oracles { oracle: oracle })
            oracle-data (ok (map-set oracles
                { oracle: oracle }
                (merge oracle-data { is-active: false })
            ))
            ERR-NOT-ORACLE
        )
    )
)

;; Public functions - Election Management

(define-public (create-election
    (title (string-ascii 100))
    (description (string-ascii 500))
    (duration-blocks uint)
    (choices (list 10 (string-ascii 50)))
)
    (let
        (
            (election-id (+ (var-get election-nonce) u1))
            (start-block stacks-block-height)
            (end-block (+ stacks-block-height duration-blocks))
        )
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (map-set elections
            { election-id: election-id }
            {
                title: title,
                description: description,
                creator: tx-sender,
                start-block: start-block,
                end-block: end-block,
                choices: choices,
                is-active: true,
                tabulated: false
            }
        )
        (var-set election-nonce election-id)
        (ok election-id)
    )
)

(define-public (close-election (election-id uint))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (match (map-get? elections { election-id: election-id })
            election (ok (map-set elections
                { election-id: election-id }
                (merge election { is-active: false })
            ))
            ERR-ELECTION-NOT-FOUND
        )
    )
)

;; Public functions - Voting

(define-public (cast-vote (election-id uint) (choice-index uint))
    (let
        (
            (election (unwrap! (map-get? elections { election-id: election-id }) ERR-ELECTION-NOT-FOUND))
            (member-data (unwrap! (map-get? members { member: tx-sender }) ERR-NOT-MEMBER))
            (vote-weight (get weight member-data))
        )
        ;; Validate election is active
        (asserts! (get is-active election) ERR-ELECTION-ENDED)
        (asserts! (< stacks-block-height (get end-block election)) ERR-ELECTION-ENDED)
        (asserts! (>= stacks-block-height (get start-block election)) ERR-ELECTION-NOT-FOUND)

        ;; Validate member
        (asserts! (get is-active member-data) ERR-NOT-MEMBER)

        ;; Check if already voted
        (asserts! (is-none (map-get? votes { election-id: election-id, voter: tx-sender })) ERR-ALREADY-VOTED)

        ;; Validate choice
        (asserts! (< choice-index (len (get choices election))) ERR-INVALID-CHOICE)

        ;; Record vote
        (map-set votes
            { election-id: election-id, voter: tx-sender }
            {
                choice-index: choice-index,
                vote-weight: vote-weight,
                stacks-block-height: stacks-block-height
            }
        )
        (ok true)
    )
)

;; Public functions - Oracle Tabulation

(define-public (tabulate-votes (election-id uint) (choice-index uint) (total-weight uint))
    (let
        (
            (election (unwrap! (map-get? elections { election-id: election-id }) ERR-ELECTION-NOT-FOUND))
            (oracle-data (unwrap! (map-get? oracles { oracle: tx-sender }) ERR-NOT-ORACLE))
        )
        ;; Validate oracle
        (asserts! (get is-active oracle-data) ERR-NOT-ORACLE)

        ;; Validate election has ended
        (asserts! (>= stacks-block-height (get end-block election)) ERR-ELECTION-NOT-ENDED)

        ;; Record tabulation
        (map-set vote-tallies
            { election-id: election-id, choice-index: choice-index }
            { total-weight: total-weight }
        )

        ;; Update oracle stats
        (map-set oracles
            { oracle: tx-sender }
            (merge oracle-data { tabulations-completed: (+ (get tabulations-completed oracle-data) u1) })
        )

        (ok true)
    )
)

(define-public (mark-election-tabulated (election-id uint))
    (let
        (
            (election (unwrap! (map-get? elections { election-id: election-id }) ERR-ELECTION-NOT-FOUND))
            (oracle-data (unwrap! (map-get? oracles { oracle: tx-sender }) ERR-NOT-ORACLE))
        )
        ;; Validate oracle
        (asserts! (get is-active oracle-data) ERR-NOT-ORACLE)

        ;; Validate election has ended
        (asserts! (>= stacks-block-height (get end-block election)) ERR-ELECTION-NOT-ENDED)

        ;; Mark as tabulated
        (map-set elections
            { election-id: election-id }
            (merge election { tabulated: true })
        )

        (ok true)
    )
)

;; Read-only functions

(define-read-only (get-election (election-id uint))
    (map-get? elections { election-id: election-id })
)

(define-read-only (get-member (member principal))
    (map-get? members { member: member })
)

(define-read-only (get-vote (election-id uint) (voter principal))
    (map-get? votes { election-id: election-id, voter: voter })
)

(define-read-only (get-vote-tally (election-id uint) (choice-index uint))
    (map-get? vote-tallies { election-id: election-id, choice-index: choice-index })
)

(define-read-only (get-oracle (oracle principal))
    (map-get? oracles { oracle: oracle })
)

(define-read-only (get-election-count)
    (ok (var-get election-nonce))
)

(define-read-only (is-member-active (member principal))
    (match (map-get? members { member: member })
        member-data (ok (get is-active member-data))
        (ok false)
    )
)

(define-read-only (is-oracle-active (oracle principal))
    (match (map-get? oracles { oracle: oracle })
        oracle-data (ok (get is-active oracle-data))
        (ok false)
    )
)

(define-read-only (has-voted (election-id uint) (voter principal))
    (is-some (map-get? votes { election-id: election-id, voter: voter }))
)

(define-read-only (get-contract-owner)
    (ok (var-get contract-owner))
)
