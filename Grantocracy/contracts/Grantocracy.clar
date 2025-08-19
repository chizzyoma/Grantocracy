;; Project: Grantocracy Smart Contract
;; Description: Decentralized research-grant governance for proposing studies, peer review, voting, and funding approvals on Stacks (Clarity).

;; Define error constants
(define-constant ERR_FACULTY_ACCESS_DENIED (err u100)) 
(define-constant ERR_SCHOLAR_ALREADY_REVIEWED (err u101)) 
(define-constant ERR_REVIEW_PERIOD_CONCLUDED (err u102)) 
(define-constant ERR_INVALID_GRANT_AMOUNT (err u103)) 
(define-constant ERR_INSUFFICIENT_VOTING_POWER (err u104)) 
(define-constant ERR_RESEARCH_INITIATIVE_MISSING (err u105)) 
(define-constant ERR_STUDY_ALREADY_FUNDED (err u106)) 
(define-constant ERR_CORRUPTED_RESEARCH_DATA (err u107)) 
(define-constant ERR_INVALID_RESEARCHER_ID (err u108)) 
(define-constant ERR_ACADEMIC_BATCH_ERROR (err u109)) 

;; Define data variables
(define-data-var total-research-votes uint u1000000) ;; Total research voting rights
(define-data-var research-initiative-count uint u0)  ;; Counter for research initiative IDs

;; Define data maps
(define-map faculty-votes principal uint) ;; Research voting rights per faculty
(define-map research-initiatives 
  uint 
  {
    principal-investigator: principal,
    study-title: (string-ascii 50),
    research-abstract: (string-utf8 500),
    grant-request: uint,
    funding-recipient: principal,
    academic-support: uint,
    scholarly-opposition: uint,
    review-deadline: uint,
    funded: bool
  }
)
(define-map peer-review-records {initiative-id: uint, reviewer: principal} bool)

;; Read-only functions

(define-read-only (check-faculty-voting-power (scholar principal))
  (default-to u0 (map-get? faculty-votes scholar))
)

(define-read-only (retrieve-research-initiative (initiative-id uint))
  (map-get? research-initiatives initiative-id)
)

(define-read-only (has-scholar-reviewed (initiative-id uint) (scholar principal))
  (default-to false (map-get? peer-review-records {initiative-id: initiative-id, reviewer: scholar}))
)

;; Helper function to validate researcher
(define-private (is-qualified-researcher (researcher principal))
  (and
    (not (is-eq researcher 'SP000000000000000000002Q6VF78))
    (not (is-eq researcher (as-contract tx-sender)))
  )
)

;; Public functions

(define-public (propose-research-initiative (study-title (string-ascii 50)) (research-abstract (string-utf8 500)) (grant-request uint) (funding-recipient principal))
  (let
    (
      (initiative-id (+ (var-get research-initiative-count) u1))
      (principal-investigator tx-sender)
    )
    (asserts! (>= (check-faculty-voting-power principal-investigator) u1) ERR_FACULTY_ACCESS_DENIED)
    (asserts! (> grant-request u0) ERR_INVALID_GRANT_AMOUNT)
    (asserts! (<= grant-request u1000000000) ERR_INVALID_GRANT_AMOUNT)
    (asserts! (is-some (as-max-len? study-title u50)) ERR_CORRUPTED_RESEARCH_DATA)
    (asserts! (is-some (as-max-len? research-abstract u500)) ERR_CORRUPTED_RESEARCH_DATA)
    (asserts! (is-qualified-researcher funding-recipient) ERR_INVALID_RESEARCHER_ID)
    (map-set research-initiatives initiative-id
      {
        principal-investigator: principal-investigator,
        study-title: study-title,
        research-abstract: research-abstract,
        grant-request: grant-request,
        funding-recipient: funding-recipient,
        academic-support: u0,
        scholarly-opposition: u0,
        review-deadline: (+ stacks-block-height u1440),
        funded: false
      }
    )
    (var-set research-initiative-count initiative-id)
    (ok initiative-id)
  )
)

(define-public (conduct-peer-review (initiative-id uint) (support-research bool))
  (let
    (
      (reviewing-scholar tx-sender)
      (initiative (unwrap! (retrieve-research-initiative initiative-id) ERR_RESEARCH_INITIATIVE_MISSING))
      (reviewer-voting-power (check-faculty-voting-power reviewing-scholar))
    )
    (asserts! (< stacks-block-height (get review-deadline initiative)) ERR_REVIEW_PERIOD_CONCLUDED)
    (asserts! (not (has-scholar-reviewed initiative-id reviewing-scholar)) ERR_SCHOLAR_ALREADY_REVIEWED)
    (asserts! (> reviewer-voting-power u0) ERR_FACULTY_ACCESS_DENIED)
    
    (map-set peer-review-records {initiative-id: initiative-id, reviewer: reviewing-scholar} true)
    
    (if support-research
      (map-set research-initiatives initiative-id 
        (merge initiative {academic-support: (+ (get academic-support initiative) reviewer-voting-power)}))
      (map-set research-initiatives initiative-id 
        (merge initiative {scholarly-opposition: (+ (get scholarly-opposition initiative) reviewer-voting-power)}))
    )
    (ok true)
  )
)

(define-public (approve-research-funding (initiative-id uint))
  (let
    (
      (initiative (unwrap! (retrieve-research-initiative initiative-id) ERR_RESEARCH_INITIATIVE_MISSING))
    )
    (asserts! (>= stacks-block-height (get review-deadline initiative)) ERR_REVIEW_PERIOD_CONCLUDED)
    (asserts! (not (get funded initiative)) ERR_STUDY_ALREADY_FUNDED)
    (asserts! (> (get academic-support initiative) (get scholarly-opposition initiative)) ERR_FACULTY_ACCESS_DENIED)
    
    (map-set research-initiatives initiative-id (merge initiative {funded: true}))
    
    (as-contract (stx-transfer? (get grant-request initiative) tx-sender (get funding-recipient initiative)))
  )
)

(define-public (deposit-academic-funds (amount uint))
  (let
    (
      (fund-contributor tx-sender)
    )
    (asserts! (> amount u0) ERR_INVALID_GRANT_AMOUNT)
    (asserts! (<= amount u1000000000) ERR_INVALID_GRANT_AMOUNT)
    (try! (stx-transfer? amount fund-contributor (as-contract tx-sender)))
    (ok true)
  )
)

(define-public (allocate-voting-rights (amount uint) (faculty-member principal))
  (let
    (
      (current-votes (check-faculty-voting-power faculty-member))
      (enhanced-votes (+ current-votes amount))
      (expanded-total-votes (+ (var-get total-research-votes) amount))
    )
    (asserts! (is-eq tx-sender (as-contract tx-sender)) ERR_FACULTY_ACCESS_DENIED)
    (asserts! (> amount u0) ERR_INVALID_GRANT_AMOUNT)
    (asserts! (<= amount u1000000000) ERR_INVALID_GRANT_AMOUNT)
    (asserts! (>= enhanced-votes current-votes) ERR_INVALID_GRANT_AMOUNT)
    (asserts! (>= expanded-total-votes (var-get total-research-votes)) ERR_INVALID_GRANT_AMOUNT)
    (asserts! (is-qualified-researcher faculty-member) ERR_INVALID_RESEARCHER_ID)
    
    (var-set total-research-votes expanded-total-votes)
    (map-set faculty-votes faculty-member enhanced-votes)
    (ok true)
  )
)

(define-public (delegate-voting-rights (amount uint) (colleague principal))
  (let
    (
      (delegating-faculty tx-sender)
      (delegator-votes (check-faculty-voting-power delegating-faculty))
      (colleague-votes (check-faculty-voting-power colleague))
      (updated-colleague-votes (+ colleague-votes amount))
    )
    (asserts! (> amount u0) ERR_INVALID_GRANT_AMOUNT)
    (asserts! (<= amount u1000000000) ERR_INVALID_GRANT_AMOUNT)
    (asserts! (<= amount delegator-votes) ERR_INSUFFICIENT_VOTING_POWER)
    (asserts! (>= updated-colleague-votes colleague-votes) ERR_INVALID_GRANT_AMOUNT)
    (asserts! (is-qualified-researcher colleague) ERR_INVALID_RESEARCHER_ID)
    
    (map-set faculty-votes delegating-faculty (- delegator-votes amount))
    (map-set faculty-votes colleague updated-colleague-votes)
    (ok true)
  )
)

(define-public (batch-approve-research (initiative-ids (list 10 uint)))
  (let
    (
      (approval-results (map approve-research-funding initiative-ids))
    )
    (asserts! (is-eq (len approval-results) (len initiative-ids)) ERR_ACADEMIC_BATCH_ERROR)
    (ok true)
  )
)

(define-public (faculty-mass-review (review-list (list 10 {initiative-id: uint, support-research: bool})))
  (let
    (
      (review-results (map execute-peer-review review-list))
    )
    (asserts! (is-eq (len review-results) (len review-list)) ERR_ACADEMIC_BATCH_ERROR)
    (ok true)
  )
)

(define-private (execute-peer-review (review-data {initiative-id: uint, support-research: bool}))
  (conduct-peer-review (get initiative-id review-data) (get support-research review-data))
)
