;; title: field_hockey_league_registry
;; version: 1.0.0
;; summary: Smart contract for Field Hockey League Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u403)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

(define-data-var league-counter uint u0)
(define-data-var team-counter uint u0)

(define-map leagues
  { league-id: uint }
  {
    name: (string-ascii 100),
    owner: principal,
    created-at: uint,
    total-teams: uint,
    season: uint
  }
)

(define-map teams
  { team-id: uint }
  {
    name: (string-ascii 100),
    league-id: uint,
    coach: principal,
    wins: uint,
    losses: uint,
    created-at: uint
  }
)

(define-map league-membership
  { league-id: uint, team-id: uint }
  { joined-at: uint }
)

(define-read-only (get-league (league-id uint))
  (map-get? leagues { league-id: league-id })
)

(define-read-only (get-team (team-id uint))
  (map-get? teams { team-id: team-id })
)

(define-read-only (get-team-record (team-id uint))
  (match (map-get? teams { team-id: team-id })
    team (ok { wins: (get wins team), losses: (get losses team) })
    (err ERR-NOT-FOUND)
  )
)

(define-public (create-league (name (string-ascii 100)) (season uint))
  (let (
    (league-id (var-get league-counter))
  )
    (begin
      (map-set leagues
        { league-id: league-id }
        {
          name: name,
          owner: tx-sender,
          created-at: burn-block-height,
          total-teams: u0,
          season: season
        }
      )
      (var-set league-counter (+ league-id u1))
      (ok league-id)
    )
  )
)

(define-public (register-team (team-name (string-ascii 100)) (league-id uint) (coach principal))
  (match (map-get? leagues { league-id: league-id })
    league
      (let (
        (team-id (var-get team-counter))
      )
        (begin
          (map-set teams
            { team-id: team-id }
            {
              name: team-name,
              league-id: league-id,
              coach: coach,
              wins: u0,
              losses: u0,
              created-at: burn-block-height
            }
          )
          (map-set league-membership
            { league-id: league-id, team-id: team-id }
            { joined-at: burn-block-height }
          )
          (var-set team-counter (+ team-id u1))
          (ok team-id)
        )
      )
    (err ERR-NOT-FOUND)
  )
)

(define-public (record-game-result (team-id uint) (opponent-id uint) (won bool))
  (match (map-get? teams { team-id: team-id })
    team
      (let (
        (new-wins (if won (+ (get wins team) u1) (get wins team)))
        (new-losses (if won (get losses team) (+ (get losses team) u1)))
      )
        (begin
          (map-set teams
            { team-id: team-id }
            (merge team { wins: new-wins, losses: new-losses })
          )
          (ok true)
        )
      )
    (err ERR-NOT-FOUND)
  )
)

(define-public (update-team-coach (team-id uint) (new-coach principal))
  (match (map-get? teams { team-id: team-id })
    team
      (if (is-eq (get coach team) tx-sender)
        (begin
          (map-set teams
            { team-id: team-id }
            (merge team { coach: new-coach })
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
    (err ERR-NOT-FOUND)
  )
)

(define-public (close-league (league-id uint))
  (match (map-get? leagues { league-id: league-id })
    league
      (if (is-eq (get owner league) tx-sender)
        (ok true)
        (err ERR-UNAUTHORIZED)
      )
    (err ERR-NOT-FOUND)
  )
)
