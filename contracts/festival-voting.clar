;; Music Festival Voting Passes
;; A decentralized platform for fans to vote on artists using tokenized voting passes

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-pass (err u103))
(define-constant err-already-voted (err u104))
(define-constant err-round-not-active (err u105))
(define-constant err-invalid-round (err u106))
(define-constant err-artist-not-found (err u107))
(define-constant err-invalid-power (err u108))
(define-constant err-transfer-failed (err u109))
(define-constant err-round-ended (err u110))
(define-constant err-round-not-started (err u111))
(define-constant err-artist-inactive (err u112))

;; Data Variables
(define-data-var pass-id-nonce uint u0)
(define-data-var artist-id-nonce uint u0)
(define-data-var round-id-nonce uint u0)
(define-data-var total-passes-issued uint u0)
(define-data-var total-artists-registered uint u0)
(define-data-var total-rounds-created uint u0)

;; Data Maps

;; Voting Pass Storage
(define-map voting-passes
  { pass-id: uint }
  {
    holder: principal,
    voting-power: uint,
    issued-at-block: uint,
    is-active: bool
  }
)

;; Pass ownership lookup
(define-map pass-ownership
  { holder: principal, pass-id: uint }
  { owned: bool }
)

;; Artist Registry
(define-map artists
  { artist-id: uint }
  {
    name: (string-ascii 50),
    genre: (string-ascii 30),
    registered-at: uint,
    is-active: bool
  }
)

;; Voting Rounds
(define-map voting-rounds
  { round-id: uint }
  {
    name: (string-ascii 50),
    start-block: uint,
    end-block: uint,
    is-active: bool,
    total-votes-cast: uint
  }
)

;; Vote Records (pass-id + round-id -> artist-id)
(define-map votes
  { pass-id: uint, round-id: uint }
  {
    artist-id: uint,
    voted-at-block: uint,
    voting-power-used: uint
  }
)

;; Artist vote tallies per round
(define-map artist-votes
  { artist-id: uint, round-id: uint }
  { total-votes: uint }
)

;; Pass voting history counter
(define-map pass-vote-count
  { pass-id: uint }
  { total-votes: uint }
)

;; Artist name to ID lookup
(define-map artist-name-lookup
  { name: (string-ascii 50) }
  { artist-id: uint }
)

;; Private Functions

;; Check if caller is contract owner
(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

;; Check if round is currently active
(define-private (is-round-active (round-id uint))
  (match (map-get? voting-rounds { round-id: round-id })
    round-data
      (and
        (get is-active round-data)
        (>= stacks-block-height (get start-block round-data))
        (<= stacks-block-height (get end-block round-data))
      )
    false
  )
)

;; Check if pass holder has already voted in a round
(define-private (has-voted (pass-id uint) (round-id uint))
  (is-some (map-get? votes { pass-id: pass-id, round-id: round-id }))
)

;; Get or initialize artist vote count for a round
(define-private (get-artist-vote-count (artist-id uint) (round-id uint))
  (default-to
    u0
    (get total-votes (map-get? artist-votes { artist-id: artist-id, round-id: round-id }))
  )
)

;; Public Functions

;; Issue a new voting pass to a fan
(define-public (issue-voting-pass (recipient principal) (voting-power uint))
  (let
    (
      (new-pass-id (+ (var-get pass-id-nonce) u1))
    )
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (> voting-power u0) err-invalid-power)
    
    (map-set voting-passes
      { pass-id: new-pass-id }
      {
        holder: recipient,
        voting-power: voting-power,
        issued-at-block: stacks-block-height,
        is-active: true
      }
    )
    
    (map-set pass-ownership
      { holder: recipient, pass-id: new-pass-id }
      { owned: true }
    )
    
    (var-set pass-id-nonce new-pass-id)
    (var-set total-passes-issued (+ (var-get total-passes-issued) u1))
    
    (ok new-pass-id)
  )
)

;; Transfer voting pass to another user
(define-public (transfer-pass (pass-id uint) (new-holder principal))
  (let
    (
      (pass-data (unwrap! (map-get? voting-passes { pass-id: pass-id }) err-not-found))
      (current-holder (get holder pass-data))
    )
    (asserts! (is-eq tx-sender current-holder) err-owner-only)
    (asserts! (get is-active pass-data) err-invalid-pass)
    
    (map-delete pass-ownership { holder: current-holder, pass-id: pass-id })
    
    (map-set pass-ownership
      { holder: new-holder, pass-id: pass-id }
      { owned: true }
    )
    
    (map-set voting-passes
      { pass-id: pass-id }
      (merge pass-data { holder: new-holder })
    )
    
    (ok true)
  )
)

;; Register a new artist for voting
(define-public (register-artist (name (string-ascii 50)) (genre (string-ascii 30)))
  (let
    (
      (new-artist-id (+ (var-get artist-id-nonce) u1))
    )
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (is-none (map-get? artist-name-lookup { name: name })) err-already-exists)
    
    (map-set artists
      { artist-id: new-artist-id }
      {
        name: name,
        genre: genre,
        registered-at: stacks-block-height,
        is-active: true
      }
    )
    
    (map-set artist-name-lookup
      { name: name }
      { artist-id: new-artist-id }
    )
    
    (var-set artist-id-nonce new-artist-id)
    (var-set total-artists-registered (+ (var-get total-artists-registered) u1))
    
    (ok new-artist-id)
  )
)

;; Toggle artist active status
(define-public (toggle-artist-status (artist-id uint))
  (let
    (
      (artist-data (unwrap! (map-get? artists { artist-id: artist-id }) err-artist-not-found))
    )
    (asserts! (is-contract-owner) err-owner-only)
    
    (map-set artists
      { artist-id: artist-id }
      (merge artist-data { is-active: (not (get is-active artist-data)) })
    )
    
    (ok true)
  )
)

;; Create a new voting round
(define-public (create-voting-round (name (string-ascii 50)) (start-block uint) (end-block uint))
  (let
    (
      (new-round-id (+ (var-get round-id-nonce) u1))
    )
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (< start-block end-block) err-invalid-round)
    (asserts! (> end-block stacks-block-height) err-invalid-round)
    
    (map-set voting-rounds
      { round-id: new-round-id }
      {
        name: name,
        start-block: start-block,
        end-block: end-block,
        is-active: true,
        total-votes-cast: u0
      }
    )
    
    (var-set round-id-nonce new-round-id)
    (var-set total-rounds-created (+ (var-get total-rounds-created) u1))
    
    (ok new-round-id)
  )
)

;; Close a voting round early
(define-public (close-voting-round (round-id uint))
  (let
    (
      (round-data (unwrap! (map-get? voting-rounds { round-id: round-id }) err-invalid-round))
    )
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (get is-active round-data) err-round-ended)
    
    (map-set voting-rounds
      { round-id: round-id }
      (merge round-data { is-active: false })
    )
    
    (ok true)
  )
)

;; Cast a vote for an artist in a specific round
(define-public (cast-vote (pass-id uint) (artist-id uint) (round-id uint))
  (let
    (
      (pass-data (unwrap! (map-get? voting-passes { pass-id: pass-id }) err-invalid-pass))
      (artist-data (unwrap! (map-get? artists { artist-id: artist-id }) err-artist-not-found))
      (round-data (unwrap! (map-get? voting-rounds { round-id: round-id }) err-invalid-round))
      (current-votes (get-artist-vote-count artist-id round-id))
      (power (get voting-power pass-data))
    )
    (asserts! (is-eq tx-sender (get holder pass-data)) err-owner-only)
    (asserts! (get is-active pass-data) err-invalid-pass)
    (asserts! (get is-active artist-data) err-artist-inactive)
    (asserts! (is-round-active round-id) err-round-not-active)
    (asserts! (not (has-voted pass-id round-id)) err-already-voted)
    
    (map-set votes
      { pass-id: pass-id, round-id: round-id }
      {
        artist-id: artist-id,
        voted-at-block: stacks-block-height,
        voting-power-used: power
      }
    )
    
    (map-set artist-votes
      { artist-id: artist-id, round-id: round-id }
      { total-votes: (+ current-votes power) }
    )
    
    (map-set voting-rounds
      { round-id: round-id }
      (merge round-data { total-votes-cast: (+ (get total-votes-cast round-data) u1) })
    )
    
    (map-set pass-vote-count
      { pass-id: pass-id }
      { total-votes: (+ (default-to u0 (get total-votes (map-get? pass-vote-count { pass-id: pass-id }))) u1) }
    )
    
    (ok true)
  )
)

;; Read-only Functions

;; Get voting pass details
(define-read-only (get-pass-info (pass-id uint))
  (map-get? voting-passes { pass-id: pass-id })
)

;; Get artist information
(define-read-only (get-artist-info (artist-id uint))
  (map-get? artists { artist-id: artist-id })
)

;; Get artist ID by name
(define-read-only (get-artist-by-name (name (string-ascii 50)))
  (map-get? artist-name-lookup { name: name })
)

;; Get voting round details
(define-read-only (get-round-info (round-id uint))
  (map-get? voting-rounds { round-id: round-id })
)

;; Check if a pass has voted in a round
(define-read-only (check-vote-status (pass-id uint) (round-id uint))
  (map-get? votes { pass-id: pass-id, round-id: round-id })
)

;; Get total votes for an artist in a round
(define-read-only (get-artist-votes (artist-id uint) (round-id uint))
  (ok (get-artist-vote-count artist-id round-id))
)

;; Check if user owns a specific pass
(define-read-only (owns-pass (holder principal) (pass-id uint))
  (default-to
    false
    (get owned (map-get? pass-ownership { holder: holder, pass-id: pass-id }))
  )
)

;; Get total votes cast by a pass
(define-read-only (get-pass-vote-history (pass-id uint))
  (default-to
    u0
    (get total-votes (map-get? pass-vote-count { pass-id: pass-id }))
  )
)

;; Get current pass ID nonce
(define-read-only (get-current-pass-nonce)
  (ok (var-get pass-id-nonce))
)

;; Get current artist ID nonce
(define-read-only (get-current-artist-nonce)
  (ok (var-get artist-id-nonce))
)

;; Get current round ID nonce
(define-read-only (get-current-round-nonce)
  (ok (var-get round-id-nonce))
)

;; Get total statistics
(define-read-only (get-contract-stats)
  (ok {
    total-passes: (var-get total-passes-issued),
    total-artists: (var-get total-artists-registered),
    total-rounds: (var-get total-rounds-created)
  })
)

;; Check if round is active (public read-only wrapper)
(define-read-only (check-round-active (round-id uint))
  (ok (is-round-active round-id))
)

;; Get pass holder
(define-read-only (get-pass-holder (pass-id uint))
  (match (map-get? voting-passes { pass-id: pass-id })
    pass-data (ok (get holder pass-data))
    err-not-found
  )
)

;; Get voting power for a pass
(define-read-only (get-voting-power (pass-id uint))
  (match (map-get? voting-passes { pass-id: pass-id })
    pass-data (ok (get voting-power pass-data))
    err-not-found
  )
)

;; Check if artist is active
(define-read-only (is-artist-active (artist-id uint))
  (match (map-get? artists { artist-id: artist-id })
    artist-data (ok (get is-active artist-data))
    err-artist-not-found
  )
)

;; Get round time window
(define-read-only (get-round-timeframe (round-id uint))
  (match (map-get? voting-rounds { round-id: round-id })
    round-data (ok {
      start: (get start-block round-data),
      end: (get end-block round-data),
      active: (get is-active round-data)
    })
    err-invalid-round
  )
)

;; title: festival-voting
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

