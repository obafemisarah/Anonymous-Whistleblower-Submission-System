;; Anonymous Whistleblower Submission System
;; A secure platform for anonymous reporting with evidence management and rewards

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_INVALID_STATUS (err u102))
(define-constant ERR_ALREADY_EXISTS (err u103))
(define-constant ERR_INVALID_CATEGORY (err u104))
(define-constant ERR_ALREADY_VERIFIED (err u105))
(define-constant ERR_INSUFFICIENT_FUNDS (err u106))
(define-constant ERR_INVALID_SEVERITY (err u107))
(define-constant ERR_CASE_CLOSED (err u108))
(define-constant ERR_INVALID_AMOUNT (err u109))
(define-constant ERR_INVALID_INPUT (err u110))

;; Status constants
(define-constant STATUS_SUBMITTED u1)
(define-constant STATUS_UNDER_REVIEW u2)
(define-constant STATUS_INVESTIGATING u3)
(define-constant STATUS_VERIFIED u4)
(define-constant STATUS_RESOLVED u5)
(define-constant STATUS_DISMISSED u6)

;; Severity levels
(define-constant SEVERITY_LOW u1)
(define-constant SEVERITY_MEDIUM u2)
(define-constant SEVERITY_HIGH u3)
(define-constant SEVERITY_CRITICAL u4)

;; Data Variables
(define-data-var report-counter uint u0)
(define-data-var total-rewards-paid uint u0)
(define-data-var reward-pool uint u0)
(define-data-var admin-count uint u1)

;; Data Maps
(define-map reports
    uint
    {
        anonymous-id: (buff 32),
        category: (string-ascii 50),
        severity: uint,
        evidence-hash: (buff 64),
        submission-time: uint,
        status: uint,
        assigned-investigator: (optional principal),
        reward-amount: uint,
        is-reward-claimed: bool,
        resolution-notes: (optional (string-utf8 500))
    }
)

(define-map report-metadata
    uint
    {
        update-count: uint,
        last-updated: uint,
        verifier: (optional principal)
    }
)

(define-map admins principal bool)

(define-map investigators principal 
    {
        active-cases: uint,
        resolved-cases: uint,
        reputation-score: uint
    }
)

(define-map anonymous-claims
    (buff 32)
    {
        report-id: uint,
        claim-key: (buff 32)
    }
)

(define-map category-stats
    (string-ascii 50)
    {
        total-reports: uint,
        verified-reports: uint,
        total-rewards: uint
    }
)

;; Private Functions
(define-private (is-admin (user principal))
    (default-to false (map-get? admins user))
)

(define-private (is-valid-status (status uint))
    (and (>= status STATUS_SUBMITTED) (<= status STATUS_DISMISSED))
)

(define-private (is-valid-severity (severity uint))
    (and (>= severity SEVERITY_LOW) (<= severity SEVERITY_CRITICAL))
)

(define-private (calculate-reward (severity uint))
    (if (is-eq severity SEVERITY_CRITICAL)
        u10000000
        (if (is-eq severity SEVERITY_HIGH)
            u5000000
            (if (is-eq severity SEVERITY_MEDIUM)
                u2000000
                u1000000)))
)

(define-private (update-category-stats (category (string-ascii 50)) (verified bool) (reward uint))
    (let ((stats (default-to 
            {total-reports: u0, verified-reports: u0, total-rewards: u0}
            (map-get? category-stats category))))
        (map-set category-stats category
            {
                total-reports: (+ (get total-reports stats) u1),
                verified-reports: (if verified (+ (get verified-reports stats) u1) (get verified-reports stats)),
                total-rewards: (+ (get total-rewards stats) reward)
            }
        )
    )
)

;; Public Functions - Initialization
(define-public (initialize)
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (map-set admins CONTRACT_OWNER true)
        (ok true)
    )
)

;; Admin Management
(define-public (add-admin (new-admin principal))
    (begin
        (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
        (asserts! (is-none (map-get? admins new-admin)) ERR_ALREADY_EXISTS)
        (map-set admins new-admin true)
        (var-set admin-count (+ (var-get admin-count) u1))
        (ok true)
    )
)

(define-public (remove-admin (admin principal))
    (begin
        (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
        (asserts! (not (is-eq admin CONTRACT_OWNER)) ERR_UNAUTHORIZED)
        (map-delete admins admin)
        (var-set admin-count (- (var-get admin-count) u1))
        (ok true)
    )
)

;; Report Submission
(define-public (submit-report 
    (anonymous-id (buff 32))
    (category (string-ascii 50))
    (severity uint)
    (evidence-hash (buff 64))
    (claim-key (buff 32)))
    (let (
        (report-id (+ (var-get report-counter) u1))
        (validated-severity (if (is-valid-severity severity) severity u0))
        (reward (calculate-reward validated-severity)))
        (asserts! (is-valid-severity severity) ERR_INVALID_SEVERITY)
        (asserts! (is-none (map-get? anonymous-claims anonymous-id)) ERR_ALREADY_EXISTS)
        (asserts! (> (len anonymous-id) u0) ERR_INVALID_INPUT)
        (asserts! (> (len category) u0) ERR_INVALID_INPUT)
        (asserts! (> (len evidence-hash) u0) ERR_INVALID_INPUT)
        (asserts! (> (len claim-key) u0) ERR_INVALID_INPUT)
        (map-set reports report-id
            {
                anonymous-id: anonymous-id,
                category: category,
                severity: validated-severity,
                evidence-hash: evidence-hash,
                submission-time: block-height,
                status: STATUS_SUBMITTED,
                assigned-investigator: none,
                reward-amount: reward,
                is-reward-claimed: false,
                resolution-notes: none
            }
        )
        (map-set report-metadata report-id
            {
                update-count: u0,
                last-updated: block-height,
                verifier: none
            }
        )
        (map-set anonymous-claims anonymous-id
            {
                report-id: report-id,
                claim-key: claim-key
            }
        )
        (update-category-stats category false u0)
        (var-set report-counter report-id)
        (ok report-id)
    )
)

;; Case Management
(define-public (assign-investigator (report-id uint) (investigator principal))
    (let (
        (report (unwrap! (map-get? reports report-id) ERR_NOT_FOUND))
        (validated-report-id (if (> report-id u0) report-id u0)))
        (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
        (asserts! (> report-id u0) ERR_INVALID_INPUT)
        (asserts! (is-eq (get status report) STATUS_SUBMITTED) ERR_INVALID_STATUS)
        (map-set reports validated-report-id (merge report 
            {
                assigned-investigator: (some investigator),
                status: STATUS_UNDER_REVIEW
            }
        ))
        (let ((inv-data (default-to 
                {active-cases: u0, resolved-cases: u0, reputation-score: u0}
                (map-get? investigators investigator))))
            (map-set investigators investigator
                (merge inv-data {active-cases: (+ (get active-cases inv-data) u1)}))
        )
        (ok true)
    )
)

(define-public (update-status (report-id uint) (new-status uint))
    (let (
        (report (unwrap! (map-get? reports report-id) ERR_NOT_FOUND))
        (metadata (unwrap! (map-get? report-metadata report-id) ERR_NOT_FOUND))
        (validated-status (if (is-valid-status new-status) new-status u0))
        (validated-report-id (if (> report-id u0) report-id u0)))
        (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
        (asserts! (is-valid-status new-status) ERR_INVALID_STATUS)
        (asserts! (> report-id u0) ERR_INVALID_INPUT)
        (map-set reports validated-report-id (merge report {status: validated-status}))
        (map-set report-metadata validated-report-id 
            (merge metadata 
                {
                    update-count: (+ (get update-count metadata) u1),
                    last-updated: block-height
                }
            )
        )
        (ok true)
    )
)

(define-public (verify-report (report-id uint) (notes (string-utf8 500)))
    (let (
        (report (unwrap! (map-get? reports report-id) ERR_NOT_FOUND))
        (metadata (unwrap! (map-get? report-metadata report-id) ERR_NOT_FOUND)))
        (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
        (asserts! (not (is-eq (get status report) STATUS_VERIFIED)) ERR_ALREADY_VERIFIED)
        (map-set reports report-id 
            (merge report 
                {
                    status: STATUS_VERIFIED,
                    resolution-notes: (some notes)
                }
            )
        )
        (map-set report-metadata report-id (merge metadata {verifier: (some tx-sender)}))
        (update-category-stats (get category report) true (get reward-amount report))
        (ok true)
    )
)

;; Reward Management
(define-public (fund-reward-pool (amount uint))
    (let ((validated-amount (if (> amount u0) amount u0)))
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (try! (stx-transfer? validated-amount tx-sender (as-contract tx-sender)))
        (var-set reward-pool (+ (var-get reward-pool) validated-amount))
        (ok true)
    )
)

(define-public (claim-reward (report-id uint) (claim-key (buff 32)))
    (let (
        (report (unwrap! (map-get? reports report-id) ERR_NOT_FOUND))
        (claim-data (unwrap! (map-get? anonymous-claims (get anonymous-id report)) ERR_NOT_FOUND)))
        (asserts! (> (len claim-key) u0) ERR_INVALID_INPUT)
        (asserts! (is-eq (get claim-key claim-data) claim-key) ERR_UNAUTHORIZED)
        (asserts! (is-eq (get status report) STATUS_VERIFIED) ERR_INVALID_STATUS)
        (asserts! (not (get is-reward-claimed report)) ERR_ALREADY_VERIFIED)
        (asserts! (>= (var-get reward-pool) (get reward-amount report)) ERR_INSUFFICIENT_FUNDS)
        (try! (as-contract (stx-transfer? (get reward-amount report) tx-sender tx-sender)))
        (map-set reports report-id (merge report {is-reward-claimed: true}))
        (var-set reward-pool (- (var-get reward-pool) (get reward-amount report)))
        (var-set total-rewards-paid (+ (var-get total-rewards-paid) (get reward-amount report)))
        (ok (get reward-amount report))
    )
)

;; Read-only Functions
(define-read-only (get-report (report-id uint))
    (ok (map-get? reports report-id))
)

(define-read-only (get-report-metadata (report-id uint))
    (ok (map-get? report-metadata report-id))
)

(define-read-only (get-investigator-stats (investigator principal))
    (ok (map-get? investigators investigator))
)

(define-read-only (get-category-stats (category (string-ascii 50)))
    (ok (map-get? category-stats category))
)

(define-read-only (get-contract-stats)
    (ok {
        total-reports: (var-get report-counter),
        total-rewards-paid: (var-get total-rewards-paid),
        reward-pool: (var-get reward-pool),
        admin-count: (var-get admin-count)
    })
)

(define-read-only (check-admin (user principal))
    (ok (is-admin user))
)

(define-read-only (get-reward-amount (severity uint))
    (ok (calculate-reward severity))
)