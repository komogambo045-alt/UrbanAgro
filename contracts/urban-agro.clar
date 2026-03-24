;; UrbanAgro - Blockchain Community Farming Network
;; A decentralized urban agriculture management system for community farming

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-INVALID-INPUT (err u102))
(define-constant ERR-ALREADY-EXISTS (err u103))
(define-constant ERR-INSUFFICIENT-PERMISSIONS (err u104))
(define-constant ERR-PLOT-OCCUPIED (err u105))
(define-constant ERR-CROP-NOT-READY (err u106))
(define-constant ERR-INVALID-ROLE (err u107))

;; Member roles
(define-constant ROLE-MEMBER u1)
(define-constant ROLE-MANAGER u2)
(define-constant ROLE-ADMIN u3)

;; Crop growth stages
(define-constant STAGE-PLANTED u1)
(define-constant STAGE-GROWING u2)
(define-constant STAGE-FLOWERING u3)
(define-constant STAGE-MATURE u4)
(define-constant STAGE-HARVESTED u5)

;; Plot status types
(define-constant STATUS-AVAILABLE u1)
(define-constant STATUS-OCCUPIED u2)
(define-constant STATUS-MAINTENANCE u3)
(define-constant STATUS-INACTIVE u4)

;; Data Variables
(define-data-var next-plot-id uint u1)
(define-data-var next-crop-id uint u1)
(define-data-var next-resource-id uint u1)
(define-data-var total-plots uint u0)
(define-data-var total-members uint u0)
(define-data-var total-harvests uint u0)

;; Data Maps

;; Plot information
(define-map plots
  { plot-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    size-sqm: uint,
    soil-type: (string-ascii 50),
    location-x: uint,
    location-y: uint,
    status: uint,
    irrigation: bool,
    created-at: uint,
    productivity-score: uint,
    total-harvests: uint
  }
)

;; Active crops on plots
(define-map plot-crops
  { plot-id: uint }
  { current-crop-id: uint }
)

;; Crop tracking
(define-map crops
  { crop-id: uint }
  {
    plot-id: uint,
    owner: principal,
    crop-type: (string-ascii 50),
    planted-at: uint,
    expected-harvest-days: uint,
    current-stage: uint,
    health-score: uint,
    estimated-yield-kg: uint,
    actual-yield-kg: uint,
    harvested-at: uint,
    notes: (string-ascii 200)
  }
)

;; Community members
(define-map members
  { member: principal }
  {
    role: uint,
    joined-at: uint,
    plots-managed: uint,
    total-harvests: uint,
    participation-score: uint,
    reputation: uint
  }
)

;; Resource sharing
(define-map shared-resources
  { resource-id: uint }
  {
    owner: principal,
    resource-type: (string-ascii 50),
    description: (string-ascii 200),
    quantity: uint,
    unit: (string-ascii 20),
    available: bool,
    shared-at: uint
  }
)

;; Plot assignments to members
(define-map plot-assignments
  { plot-id: uint, member: principal }
  {
    assigned-at: uint,
    role: uint,
    active: bool
  }
)

;; Harvest records
(define-map harvest-records
  { harvest-id: uint }
  {
    plot-id: uint,
    crop-id: uint,
    harvester: principal,
    harvest-date: uint,
    yield-kg: uint,
    quality-score: uint,
    distributed: bool
  }
)

;; Private Functions

;; Check if caller is contract owner
(define-private (is-contract-owner (caller principal))
  (is-eq caller CONTRACT-OWNER)
)

;; Check if member has sufficient role
(define-private (has-role (member principal) (required-role uint))
  (match (map-get? members { member: member })
    member-data (>= (get role member-data) required-role)
    false
  )
)

;; Check if plot exists
(define-private (plot-exists (plot-id uint))
  (is-some (map-get? plots { plot-id: plot-id }))
)

;; Check if crop exists
(define-private (crop-exists (crop-id uint))
  (is-some (map-get? crops { crop-id: crop-id }))
)

;; Calculate productivity score based on harvests and plot size
(define-private (calculate-productivity-score (total-yield uint) (plot-size uint) (num-harvests uint))
  (if (and (> plot-size u0) (> num-harvests u0))
    (/ (* total-yield u100) (* plot-size num-harvests))
    u0
  )
)

;; Get current block height as timestamp
(define-private (get-current-time)
  stacks-block-height
)

;; Public Functions

;; Register a new community member
(define-public (register-member)
  (let
    (
      (caller tx-sender)
      (current-time (get-current-time))
    )
    (if (is-some (map-get? members { member: caller }))
      ERR-ALREADY-EXISTS
      (begin
        (map-set members 
          { member: caller }
          {
            role: ROLE-MEMBER,
            joined-at: current-time,
            plots-managed: u0,
            total-harvests: u0,
            participation-score: u100,
            reputation: u50
          }
        )
        (var-set total-members (+ (var-get total-members) u1))
        (ok true)
      )
    )
  )
)

;; Update member role (admin only)
(define-public (update-member-role (member principal) (new-role uint))
  (let
    (
      (caller tx-sender)
    )
    (if (not (or (is-contract-owner caller) (has-role caller ROLE-ADMIN)))
      ERR-UNAUTHORIZED
      (if (and (>= new-role ROLE-MEMBER) (<= new-role ROLE-ADMIN))
        (match (map-get? members { member: member })
          member-data
          (begin
            (map-set members
              { member: member }
              (merge member-data { role: new-role })
            )
            (ok true)
          )
          ERR-NOT-FOUND
        )
        ERR-INVALID-ROLE
      )
    )
  )
)

;; Register a new farming plot
(define-public (register-plot (name (string-ascii 100)) (size-sqm uint) (soil-type (string-ascii 50)) (location-x uint) (location-y uint) (irrigation bool))
  (let
    (
      (caller tx-sender)
      (plot-id (var-get next-plot-id))
      (current-time (get-current-time))
    )
    (if (not (is-some (map-get? members { member: caller })))
      ERR-UNAUTHORIZED
      (if (and (> size-sqm u0) (> (len name) u0))
        (begin
          (map-set plots
            { plot-id: plot-id }
            {
              owner: caller,
              name: name,
              size-sqm: size-sqm,
              soil-type: soil-type,
              location-x: location-x,
              location-y: location-y,
              status: STATUS-AVAILABLE,
              irrigation: irrigation,
              created-at: current-time,
              productivity-score: u0,
              total-harvests: u0
            }
          )
          (var-set next-plot-id (+ plot-id u1))
          (var-set total-plots (+ (var-get total-plots) u1))
          ;; Update member's plot count
          (match (map-get? members { member: caller })
            member-data
            (map-set members
              { member: caller }
              (merge member-data { plots-managed: (+ (get plots-managed member-data) u1) })
            )
            false
          )
          (ok plot-id)
        )
        ERR-INVALID-INPUT
      )
    )
  )
)

;; Update plot status
(define-public (update-plot-status (plot-id uint) (new-status uint))
  (let
    (
      (caller tx-sender)
    )
    (match (map-get? plots { plot-id: plot-id })
      plot-data
      (if (or (is-eq caller (get owner plot-data)) (has-role caller ROLE-MANAGER))
        (if (and (>= new-status STATUS-AVAILABLE) (<= new-status STATUS-INACTIVE))
          (begin
            (map-set plots
              { plot-id: plot-id }
              (merge plot-data { status: new-status })
            )
            (ok true)
          )
          ERR-INVALID-INPUT
        )
        ERR-UNAUTHORIZED
      )
      ERR-NOT-FOUND
    )
  )
)

;; Plant a crop on a plot
(define-public (plant-crop (plot-id uint) (crop-type (string-ascii 50)) (expected-harvest-days uint) (estimated-yield-kg uint))
  (let
    (
      (caller tx-sender)
      (crop-id (var-get next-crop-id))
      (current-time (get-current-time))
    )
    (match (map-get? plots { plot-id: plot-id })
      plot-data
      (if (and 
            (or (is-eq caller (get owner plot-data)) (has-role caller ROLE-MANAGER))
            (is-eq (get status plot-data) STATUS-AVAILABLE)
            (> expected-harvest-days u0)
            (> (len crop-type) u0)
          )
        (begin
          ;; Create crop record
          (map-set crops
            { crop-id: crop-id }
            {
              plot-id: plot-id,
              owner: caller,
              crop-type: crop-type,
              planted-at: current-time,
              expected-harvest-days: expected-harvest-days,
              current-stage: STAGE-PLANTED,
              health-score: u100,
              estimated-yield-kg: estimated-yield-kg,
              actual-yield-kg: u0,
              harvested-at: u0,
              notes: ""
            }
          )
          ;; Update plot to occupied status
          (map-set plots
            { plot-id: plot-id }
            (merge plot-data { status: STATUS-OCCUPIED })
          )
          ;; Link crop to plot
          (map-set plot-crops
            { plot-id: plot-id }
            { current-crop-id: crop-id }
          )
          (var-set next-crop-id (+ crop-id u1))
          (ok crop-id)
        )
        (if (not (is-eq (get status plot-data) STATUS-AVAILABLE))
          ERR-PLOT-OCCUPIED
          ERR-UNAUTHORIZED
        )
      )
      ERR-NOT-FOUND
    )
  )
)

;; Update crop growth stage and health
(define-public (update-crop-status (crop-id uint) (new-stage uint) (health-score uint) (notes (string-ascii 200)))
  (let
    (
      (caller tx-sender)
    )
    (match (map-get? crops { crop-id: crop-id })
      crop-data
      (if (and
            (or (is-eq caller (get owner crop-data)) (has-role caller ROLE-MANAGER))
            (>= new-stage STAGE-PLANTED)
            (<= new-stage STAGE-HARVESTED)
            (<= health-score u100)
          )
        (begin
          (map-set crops
            { crop-id: crop-id }
            (merge crop-data {
              current-stage: new-stage,
              health-score: health-score,
              notes: notes
            })
          )
          (ok true)
        )
        ERR-INVALID-INPUT
      )
      ERR-NOT-FOUND
    )
  )
)

;; Harvest a crop
(define-public (harvest-crop (crop-id uint) (actual-yield-kg uint) (quality-score uint))
  (let
    (
      (caller tx-sender)
      (current-time (get-current-time))
      (harvest-id (var-get total-harvests))
    )
    (match (map-get? crops { crop-id: crop-id })
      crop-data
      (if (and
            (or (is-eq caller (get owner crop-data)) (has-role caller ROLE-MANAGER))
            (>= (get current-stage crop-data) STAGE-MATURE)
            (<= quality-score u100)
          )
        (let
          (
            (plot-id (get plot-id crop-data))
          )
          (begin
            ;; Update crop with harvest data
            (map-set crops
              { crop-id: crop-id }
              (merge crop-data {
                current-stage: STAGE-HARVESTED,
                actual-yield-kg: actual-yield-kg,
                harvested-at: current-time
              })
            )
            ;; Create harvest record
            (map-set harvest-records
              { harvest-id: harvest-id }
              {
                plot-id: plot-id,
                crop-id: crop-id,
                harvester: caller,
                harvest-date: current-time,
                yield-kg: actual-yield-kg,
                quality-score: quality-score,
                distributed: false
              }
            )
            ;; Update plot status back to available
            (match (map-get? plots { plot-id: plot-id })
              plot-data
              (let
                (
                  (new-harvest-count (+ (get total-harvests plot-data) u1))
                  (total-yield (+ actual-yield-kg u0)) ;; In a real implementation, sum all harvests
                  (productivity (calculate-productivity-score total-yield (get size-sqm plot-data) new-harvest-count))
                )
                (map-set plots
                  { plot-id: plot-id }
                  (merge plot-data {
                    status: STATUS-AVAILABLE,
                    total-harvests: new-harvest-count,
                    productivity-score: productivity
                  })
                )
              )
              false
            )
            ;; Update member harvest count
            (match (map-get? members { member: caller })
              member-data
              (map-set members
                { member: caller }
                (merge member-data {
                  total-harvests: (+ (get total-harvests member-data) u1),
                  participation-score: (+ (get participation-score member-data) u10)
                })
              )
              false
            )
            ;; Remove current crop from plot
            (map-delete plot-crops { plot-id: plot-id })
            (var-set total-harvests (+ (var-get total-harvests) u1))
            (ok harvest-id)
          )
        )
        ERR-CROP-NOT-READY
      )
      ERR-NOT-FOUND
    )
  )
)

;; Share a resource with the community
(define-public (share-resource (resource-type (string-ascii 50)) (description (string-ascii 200)) (quantity uint) (unit (string-ascii 20)))
  (let
    (
      (caller tx-sender)
      (resource-id (var-get next-resource-id))
      (current-time (get-current-time))
    )
    (if (and (is-some (map-get? members { member: caller })) (> quantity u0) (> (len resource-type) u0))
      (begin
        (map-set shared-resources
          { resource-id: resource-id }
          {
            owner: caller,
            resource-type: resource-type,
            description: description,
            quantity: quantity,
            unit: unit,
            available: true,
            shared-at: current-time
          }
        )
        (var-set next-resource-id (+ resource-id u1))
        ;; Increase member's participation score
        (match (map-get? members { member: caller })
          member-data
          (map-set members
            { member: caller }
            (merge member-data {
              participation-score: (+ (get participation-score member-data) u5),
              reputation: (+ (get reputation member-data) u2)
            })
          )
          false
        )
        (ok resource-id)
      )
      ERR-UNAUTHORIZED
    )
  )
)

;; Read-only Functions

;; Get plot information
(define-read-only (get-plot-info (plot-id uint))
  (map-get? plots { plot-id: plot-id })
)

;; Get crop information
(define-read-only (get-crop-info (crop-id uint))
  (map-get? crops { crop-id: crop-id })
)

;; Get member information
(define-read-only (get-member-info (member principal))
  (map-get? members { member: member })
)

;; Get current crop on plot
(define-read-only (get-plot-current-crop (plot-id uint))
  (map-get? plot-crops { plot-id: plot-id })
)

;; Get shared resource information
(define-read-only (get-resource-info (resource-id uint))
  (map-get? shared-resources { resource-id: resource-id })
)

;; Get harvest record
(define-read-only (get-harvest-info (harvest-id uint))
  (map-get? harvest-records { harvest-id: harvest-id })
)

;; Get community statistics
(define-read-only (get-community-stats)
  {
    total-plots: (var-get total-plots),
    total-members: (var-get total-members),
    total-harvests: (var-get total-harvests),
    next-plot-id: (var-get next-plot-id),
    next-crop-id: (var-get next-crop-id)
  }
)

;; Calculate plot productivity score
(define-read-only (get-plot-productivity (plot-id uint))
  (match (map-get? plots { plot-id: plot-id })
    plot-data (ok (get productivity-score plot-data))
    ERR-NOT-FOUND
  )
)

