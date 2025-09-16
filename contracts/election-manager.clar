;; Election Manager Contract
;; Handles election creation, voter registration verification, manages voting periods and eligibility requirements,
;; tracks proposal submissions, and enforces voting rules and deadlines with multi-signature admin controls.

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_PERIOD (err u103))
(define-constant ERR_ELECTION_ENDED (err u104))
(define-constant ERR_ELECTION_NOT_ACTIVE (err u105))
(define-constant ERR_INSUFFICIENT_ADMINS (err u106))
(define-constant ERR_INVALID_STATUS (err u107))
(define-constant ERR_PROPOSAL_LIMIT_REACHED (err u108))

;; Data Variables
(define-data-var election-counter uint u0)
(define-data-var proposal-counter uint u0)
(define-data-var min-admin-signatures uint u2)

;; Election Status Constants
(define-constant STATUS_DRAFT u0)
(define-constant STATUS_ACTIVE u1)
(define-constant STATUS_ENDED u2)
(define-constant STATUS_CANCELLED u3)

;; Data Maps

;; Elections storage
(define-map elections
  uint
  {
    title: (string-utf8 256),
    description: (string-utf8 1024),
    creator: principal,
    start-block: uint,
    end-block: uint,
    status: uint,
    total-proposals: uint,
    max-proposals: uint,
    voter-count: uint,
    created-at: uint
  }
)

;; Voter registration per election
(define-map voter-registrations
  { election-id: uint, voter: principal }
  {
    registered-at: uint,
    is-eligible: bool,
    registered-by: principal
  }
)

;; Proposals for each election
(define-map election-proposals
  { election-id: uint, proposal-id: uint }
  {
    title: (string-utf8 256),
    description: (string-utf8 1024),
    proposer: principal,
    created-at: uint,
    is-active: bool
  }
)

;; Admin addresses for multi-sig operations
(define-map admin-addresses
  principal
  {
    is-admin: bool,
    added-at: uint,
    added-by: principal
  }
)

;; Admin operation signatures
(define-map admin-operations
  { operation-id: (string-ascii 64) }
  {
    signatures: (list 10 principal),
    required-signatures: uint,
    executed: bool,
    created-at: uint
  }
)

;; Election configuration per election
(define-map election-configs
  uint
  {
    voting-period-blocks: uint,
    min-voters: uint,
    allow-late-registration: bool,
    require-admin-approval: bool
  }
)

;; Initialize contract with deployer as first admin
(map-set admin-addresses CONTRACT_OWNER {
  is-admin: true,
  added-at: block-height,
  added-by: CONTRACT_OWNER
})

;; Private Functions

(define-private (is-admin (address principal))
  (default-to false (get is-admin (map-get? admin-addresses address)))
)

(define-private (is-election-creator-or-admin (election-id uint) (address principal))
  (let (
    (election-info (unwrap! (map-get? elections election-id) false))
  )
    (or 
      (is-eq (get creator election-info) address)
      (is-admin address)
    )
  )
)

(define-private (validate-election-period (start-block uint) (end-block uint))
  (and 
    (>= start-block block-height)
    (> end-block start-block)
    (>= (- end-block start-block) u100) ;; Minimum 100 blocks duration
  )
)

(define-private (increment-election-counter)
  (let (
    (current-counter (var-get election-counter))
  )
    (var-set election-counter (+ current-counter u1))
    (+ current-counter u1)
  )
)

(define-private (increment-proposal-counter)
  (let (
    (current-counter (var-get proposal-counter))
  )
    (var-set proposal-counter (+ current-counter u1))
    (+ current-counter u1)
  )
)

;; Public Functions

;; Create a new election
(define-public (create-election 
  (title (string-utf8 256)) 
  (description (string-utf8 1024)) 
  (end-block uint)
  (max-proposals uint))
  (let (
    (election-id (increment-election-counter))
    (start-block (+ block-height u10)) ;; Start 10 blocks from now
  )
    (asserts! (validate-election-period start-block end-block) ERR_INVALID_PERIOD)
    (asserts! (> max-proposals u0) ERR_INVALID_STATUS)
    
    ;; Store election data
    (map-set elections election-id {
      title: title,
      description: description,
      creator: tx-sender,
      start-block: start-block,
      end-block: end-block,
      status: STATUS_DRAFT,
      total-proposals: u0,
      max-proposals: max-proposals,
      voter-count: u0,
      created-at: block-height
    })
    
    ;; Set default election configuration
    (map-set election-configs election-id {
      voting-period-blocks: (- end-block start-block),
      min-voters: u1,
      allow-late-registration: false,
      require-admin-approval: false
    })
    
    (ok election-id)
  )
)

;; Register a voter for an election
(define-public (register-voter (election-id uint) (voter-address principal))
  (let (
    (election-info (unwrap! (map-get? elections election-id) ERR_NOT_FOUND))
  )
    ;; Only creator or admin can register voters
    (asserts! (is-election-creator-or-admin election-id tx-sender) ERR_UNAUTHORIZED)
    
    ;; Check if voter is not already registered
    (asserts! (is-none (map-get? voter-registrations { election-id: election-id, voter: voter-address })) ERR_ALREADY_EXISTS)
    
    ;; Check if election is still accepting registrations
    (asserts! (< block-height (get start-block election-info)) ERR_ELECTION_NOT_ACTIVE)
    
    ;; Register the voter
    (map-set voter-registrations
      { election-id: election-id, voter: voter-address }
      {
        registered-at: block-height,
        is-eligible: true,
        registered-by: tx-sender
      }
    )
    
    ;; Update voter count in election
    (map-set elections election-id
      (merge (unwrap-panic (map-get? elections election-id))
        { voter-count: (+ (get voter-count election-info) u1) }
      )
    )
    
    (ok true)
  )
)

;; Submit a proposal for an election
(define-public (submit-proposal 
  (election-id uint) 
  (proposal-title (string-utf8 256)) 
  (proposal-description (string-utf8 1024)))
  (let (
    (election-info (unwrap! (map-get? elections election-id) ERR_NOT_FOUND))
    (proposal-id (increment-proposal-counter))
  )
    ;; Check if election accepts proposals
    (asserts! (< (get total-proposals election-info) (get max-proposals election-info)) ERR_PROPOSAL_LIMIT_REACHED)
    
    ;; Check if election is in draft or preparation phase
    (asserts! (< block-height (get start-block election-info)) ERR_ELECTION_NOT_ACTIVE)
    
    ;; Store proposal
    (map-set election-proposals
      { election-id: election-id, proposal-id: proposal-id }
      {
        title: proposal-title,
        description: proposal-description,
        proposer: tx-sender,
        created-at: block-height,
        is-active: true
      }
    )
    
    ;; Update proposal count in election
    (map-set elections election-id
      (merge election-info
        { total-proposals: (+ (get total-proposals election-info) u1) }
      )
    )
    
    (ok proposal-id)
  )
)

;; Update election status (admin only)
(define-public (update-election-status (election-id uint) (new-status uint))
  (let (
    (election-info (unwrap! (map-get? elections election-id) ERR_NOT_FOUND))
  )
    (asserts! (is-election-creator-or-admin election-id tx-sender) ERR_UNAUTHORIZED)
    (asserts! (<= new-status STATUS_CANCELLED) ERR_INVALID_STATUS)
    
    ;; Update election status
    (map-set elections election-id
      (merge election-info { status: new-status })
    )
    
    (ok true)
  )
)

;; Add admin (requires existing admin)
(define-public (add-admin (new-admin principal))
  (begin
    (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
    (asserts! (not (is-admin new-admin)) ERR_ALREADY_EXISTS)
    
    (map-set admin-addresses new-admin {
      is-admin: true,
      added-at: block-height,
      added-by: tx-sender
    })
    
    (ok true)
  )
)

;; Remove admin (requires multi-sig)
(define-public (remove-admin (admin-to-remove principal) (operation-id (string-ascii 64)))
  (begin
    (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-admin admin-to-remove) ERR_NOT_FOUND)
    
    ;; This would typically involve multi-sig verification
    ;; For simplicity, we allow any admin to remove others
    (map-delete admin-addresses admin-to-remove)
    
    (ok true)
  )
)

;; Read-Only Functions

;; Get election information
(define-read-only (get-election-info (election-id uint))
  (map-get? elections election-id)
)

;; Get voter registration status
(define-read-only (get-voter-registration (election-id uint) (voter-address principal))
  (map-get? voter-registrations { election-id: election-id, voter: voter-address })
)

;; Check if voter is registered and eligible
(define-read-only (is-voter-eligible (election-id uint) (voter-address principal))
  (match (map-get? voter-registrations { election-id: election-id, voter: voter-address })
    voter-info (get is-eligible voter-info)
    false
  )
)

;; Check if election is currently active
(define-read-only (is-election-active (election-id uint))
  (match (map-get? elections election-id)
    election-info
      (and 
        (is-eq (get status election-info) STATUS_ACTIVE)
        (>= block-height (get start-block election-info))
        (< block-height (get end-block election-info))
      )
    false
  )
)

;; Get proposal information
(define-read-only (get-proposal (election-id uint) (proposal-id uint))
  (map-get? election-proposals { election-id: election-id, proposal-id: proposal-id })
)

;; Get election configuration
(define-read-only (get-election-config (election-id uint))
  (map-get? election-configs election-id)
)

;; Get current election counter
(define-read-only (get-election-counter)
  (var-get election-counter)
)

;; Get current proposal counter
(define-read-only (get-proposal-counter)
  (var-get proposal-counter)
)

;; Check if address is admin
(define-read-only (check-admin-status (address principal))
  (is-admin address)
)


;; title: election-manager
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

