;; Beneficiary Verification Contract
;; Manages beneficiary verification and aid distribution tracking

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u400))
(define-constant ERR-BENEFICIARY-NOT-FOUND (err u401))
(define-constant ERR-BENEFICIARY-ALREADY-EXISTS (err u402))
(define-constant ERR-INVALID-INPUT (err u403))
(define-constant ERR-DUPLICATE-AID (err u404))
(define-constant ERR-VERIFICATION-PENDING (err u405))
(define-constant ERR-VERIFICATION-FAILED (err u406))

;; Data Variables
(define-data-var next-beneficiary-id uint u1)
(define-data-var next-aid-record-id uint u1)
(define-data-var total-verified-beneficiaries uint u0)

;; Data Maps
(define-map beneficiaries
  { beneficiary-id: uint }
  {
    identity-hash: (buff 32),
    name: (string-ascii 100),
    contact-info: (string-ascii 200),
    location: (string-ascii 100),
    household-size: uint,
    vulnerability-score: uint,
    verification-status: (string-ascii 20),
    eligibility-status: (string-ascii 20),
    needs-assessment: (string-ascii 500),
    verified-by: (optional principal),
    registered-at: uint,
    verified-at: (optional uint),
    last-aid-received: (optional uint)
  }
)

(define-map aid-distribution-records
  { aid-record-id: uint }
  {
    beneficiary-id: uint,
    aid-type: (string-ascii 50),
    quantity: uint,
    distribution-center: uint,
    distributed-by: principal,
    distribution-date: uint,
    value-estimate: uint,
    notes: (string-ascii 300)
  }
)

(define-map beneficiary-aid-history
  { beneficiary-id: uint, aid-type: (string-ascii 50) }
  {
    total-received: uint,
    last-received-date: uint,
    total-value: uint,
    distribution-count: uint
  }
)

(define-map duplicate-prevention
  { identity-hash: (buff 32) }
  {
    beneficiary-id: uint,
    verification-attempts: uint,
    last-attempt: uint,
    flagged: bool
  }
)

(define-map authorized-verifiers
  { verifier: principal }
  { authorized: bool, authorized-at: uint }
)

(define-map household-members
  { beneficiary-id: uint, member-index: uint }
  {
    name: (string-ascii 100),
    age: uint,
    relationship: (string-ascii 50),
    special-needs: (string-ascii 200)
  }
)

(define-map eligibility-criteria
  { criteria-id: uint }
  {
    name: (string-ascii 100),
    description: (string-ascii 300),
    min-vulnerability-score: uint,
    max-household-income: uint,
    required-documentation: (string-ascii 200),
    active: bool
  }
)

;; Authorization Functions
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (is-authorized-verifier)
  (default-to false (get authorized (map-get? authorized-verifiers { verifier: tx-sender })))
)

;; Admin Functions
(define-public (authorize-verifier (verifier principal))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (ok (map-set authorized-verifiers
      { verifier: verifier }
      { authorized: true, authorized-at: block-height }
    ))
  )
)

(define-public (revoke-verifier (verifier principal))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (ok (map-delete authorized-verifiers { verifier: verifier }))
  )
)

;; Beneficiary Management Functions
(define-public (register-beneficiary
  (identity-hash (buff 32))
  (name (string-ascii 100))
  (contact-info (string-ascii 200))
  (location (string-ascii 100))
  (household-size uint)
  (needs-assessment (string-ascii 500))
)
  (let
    (
      (beneficiary-id (var-get next-beneficiary-id))
      (existing-duplicate (map-get? duplicate-prevention { identity-hash: identity-hash }))
    )
    (begin
      (asserts! (> (len name) u0) ERR-INVALID-INPUT)
      (asserts! (> household-size u0) ERR-INVALID-INPUT)
      (asserts! (is-none existing-duplicate) ERR-BENEFICIARY-ALREADY-EXISTS)

      ;; Calculate initial vulnerability score based on household size and needs
      (let ((vulnerability-score (+ (* household-size u10) u50)))

        ;; Register the beneficiary
        (map-set beneficiaries
          { beneficiary-id: beneficiary-id }
          {
            identity-hash: identity-hash,
            name: name,
            contact-info: contact-info,
            location: location,
            household-size: household-size,
            vulnerability-score: vulnerability-score,
            verification-status: "pending",
            eligibility-status: "under-review",
            needs-assessment: needs-assessment,
            verified-by: none,
            registered-at: block-height,
            verified-at: none,
            last-aid-received: none
          }
        )

        ;; Set up duplicate prevention
        (map-set duplicate-prevention
          { identity-hash: identity-hash }
          {
            beneficiary-id: beneficiary-id,
            verification-attempts: u1,
            last-attempt: block-height,
            flagged: false
          }
        )

        ;; Update counters
        (var-set next-beneficiary-id (+ beneficiary-id u1))

        (ok beneficiary-id)
      )
    )
  )
)

(define-public (verify-beneficiary (beneficiary-id uint) (verification-decision bool))
  (let
    (
      (beneficiary-data (unwrap! (map-get? beneficiaries { beneficiary-id: beneficiary-id }) ERR-BENEFICIARY-NOT-FOUND))
    )
    (begin
      (asserts! (is-authorized-verifier) ERR-NOT-AUTHORIZED)
      (asserts! (is-eq (get verification-status beneficiary-data) "pending") ERR-INVALID-INPUT)

      (if verification-decision
        (begin
          ;; Approve verification
          (map-set beneficiaries
            { beneficiary-id: beneficiary-id }
            (merge beneficiary-data {
              verification-status: "verified",
              eligibility-status: "eligible",
              verified-by: (some tx-sender),
              verified-at: (some block-height)
            })
          )

          ;; Update verified beneficiaries count
          (var-set total-verified-beneficiaries (+ (var-get total-verified-beneficiaries) u1))

          (ok true)
        )
        (begin
          ;; Reject verification
          (map-set beneficiaries
            { beneficiary-id: beneficiary-id }
            (merge beneficiary-data {
              verification-status: "rejected",
              eligibility-status: "ineligible",
              verified-by: (some tx-sender),
              verified-at: (some block-height)
            })
          )

          (ok false)
        )
      )
    )
  )
)

(define-public (distribute-aid
  (beneficiary-id uint)
  (aid-type (string-ascii 50))
  (quantity uint)
  (distribution-center uint)
  (value-estimate uint)
  (notes (string-ascii 300))
)
  (let
    (
      (beneficiary-data (unwrap! (map-get? beneficiaries { beneficiary-id: beneficiary-id }) ERR-BENEFICIARY-NOT-FOUND))
      (aid-record-id (var-get next-aid-record-id))
      (current-aid-history (default-to
        { total-received: u0, last-received-date: u0, total-value: u0, distribution-count: u0 }
        (map-get? beneficiary-aid-history { beneficiary-id: beneficiary-id, aid-type: aid-type })
      ))
    )
    (begin
      (asserts! (is-authorized-verifier) ERR-NOT-AUTHORIZED)
      (asserts! (is-eq (get verification-status beneficiary-data) "verified") ERR-VERIFICATION-PENDING)
      (asserts! (is-eq (get eligibility-status beneficiary-data) "eligible") ERR-VERIFICATION-FAILED)
      (asserts! (> quantity u0) ERR-INVALID-INPUT)

      ;; Check for duplicate aid (same type within 24 hours)
      (asserts! (or
        (is-eq (get last-received-date current-aid-history) u0)
        (> block-height (+ (get last-received-date current-aid-history) u144))
      ) ERR-DUPLICATE-AID)

      ;; Record aid distribution
      (map-set aid-distribution-records
        { aid-record-id: aid-record-id }
        {
          beneficiary-id: beneficiary-id,
          aid-type: aid-type,
          quantity: quantity,
          distribution-center: distribution-center,
          distributed-by: tx-sender,
          distribution-date: block-height,
          value-estimate: value-estimate,
          notes: notes
        }
      )

      ;; Update aid history
      (map-set beneficiary-aid-history
        { beneficiary-id: beneficiary-id, aid-type: aid-type }
        {
          total-received: (+ (get total-received current-aid-history) quantity),
          last-received-date: block-height,
          total-value: (+ (get total-value current-aid-history) value-estimate),
          distribution-count: (+ (get distribution-count current-aid-history) u1)
        }
      )

      ;; Update beneficiary last aid received
      (map-set beneficiaries
        { beneficiary-id: beneficiary-id }
        (merge beneficiary-data { last-aid-received: (some block-height) })
      )

      ;; Update counters
      (var-set next-aid-record-id (+ aid-record-id u1))

      (ok aid-record-id)
    )
  )
)

(define-public (add-household-member
  (beneficiary-id uint)
  (member-name (string-ascii 100))
  (age uint)
  (relationship (string-ascii 50))
  (special-needs (string-ascii 200))
)
  (let
    (
      (beneficiary-data (unwrap! (map-get? beneficiaries { beneficiary-id: beneficiary-id }) ERR-BENEFICIARY-NOT-FOUND))
      (member-index (get household-size beneficiary-data))
    )
    (begin
      (asserts! (is-authorized-verifier) ERR-NOT-AUTHORIZED)
      (asserts! (> (len member-name) u0) ERR-INVALID-INPUT)
      (asserts! (< member-index u20) ERR-INVALID-INPUT) ;; Max 20 household members

      ;; Add household member
      (map-set household-members
        { beneficiary-id: beneficiary-id, member-index: member-index }
        {
          name: member-name,
          age: age,
          relationship: relationship,
          special-needs: special-needs
        }
      )

      ;; Update household size and vulnerability score
      (let ((new-household-size (+ (get household-size beneficiary-data) u1)))
        (map-set beneficiaries
          { beneficiary-id: beneficiary-id }
          (merge beneficiary-data {
            household-size: new-household-size,
            vulnerability-score: (+ (get vulnerability-score beneficiary-data) u10)
          })
        )
      )

      (ok true)
    )
  )
)

(define-public (flag-for-review (beneficiary-id uint) (reason (string-ascii 200)))
  (let
    (
      (beneficiary-data (unwrap! (map-get? beneficiaries { beneficiary-id: beneficiary-id }) ERR-BENEFICIARY-NOT-FOUND))
      (identity-hash (get identity-hash beneficiary-data))
      (duplicate-data (unwrap! (map-get? duplicate-prevention { identity-hash: identity-hash }) ERR-BENEFICIARY-NOT-FOUND))
    )
    (begin
      (asserts! (is-authorized-verifier) ERR-NOT-AUTHORIZED)

      ;; Flag for review
      (map-set duplicate-prevention
        { identity-hash: identity-hash }
        (merge duplicate-data { flagged: true })
      )

      ;; Update beneficiary status
      (map-set beneficiaries
        { beneficiary-id: beneficiary-id }
        (merge beneficiary-data { eligibility-status: "under-review" })
      )

      (ok true)
    )
  )
)

;; Read-only Functions
(define-read-only (get-beneficiary (beneficiary-id uint))
  (map-get? beneficiaries { beneficiary-id: beneficiary-id })
)

(define-read-only (get-aid-record (aid-record-id uint))
  (map-get? aid-distribution-records { aid-record-id: aid-record-id })
)

(define-read-only (get-beneficiary-aid-history (beneficiary-id uint) (aid-type (string-ascii 50)))
  (map-get? beneficiary-aid-history { beneficiary-id: beneficiary-id, aid-type: aid-type })
)

(define-read-only (get-household-member (beneficiary-id uint) (member-index uint))
  (map-get? household-members { beneficiary-id: beneficiary-id, member-index: member-index })
)

(define-read-only (is-beneficiary-eligible (beneficiary-id uint))
  (match (map-get? beneficiaries { beneficiary-id: beneficiary-id })
    beneficiary-data
    (and
      (is-eq (get verification-status beneficiary-data) "verified")
      (is-eq (get eligibility-status beneficiary-data) "eligible")
    )
    false
  )
)

(define-read-only (check-duplicate-prevention (identity-hash (buff 32)))
  (map-get? duplicate-prevention { identity-hash: identity-hash })
)

(define-read-only (get-beneficiary-summary (beneficiary-id uint))
  (match (map-get? beneficiaries { beneficiary-id: beneficiary-id })
    beneficiary-data
    (some {
      beneficiary-id: beneficiary-id,
      name: (get name beneficiary-data),
      household-size: (get household-size beneficiary-data),
      vulnerability-score: (get vulnerability-score beneficiary-data),
      verification-status: (get verification-status beneficiary-data),
      eligibility-status: (get eligibility-status beneficiary-data),
      last-aid-received: (get last-aid-received beneficiary-data)
    })
    none
  )
)

(define-read-only (get-total-beneficiaries)
  (- (var-get next-beneficiary-id) u1)
)

(define-read-only (get-verified-beneficiaries-count)
  (var-get total-verified-beneficiaries)
)

(define-read-only (get-total-aid-records)
  (- (var-get next-aid-record-id) u1)
)

(define-read-only (is-verifier-authorized (verifier principal))
  (default-to false (get authorized (map-get? authorized-verifiers { verifier: verifier })))
)
