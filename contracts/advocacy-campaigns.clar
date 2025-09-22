;; title: advocacy-campaigns
;; version: 1.0.0
;; summary: Coordinate advocacy campaigns for health policy changes
;; description: Smart contract for managing health advocacy campaigns, stakeholders, and policy tracking

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u300))
(define-constant ERR_NOT_FOUND (err u301))
(define-constant ERR_INVALID_INPUT (err u302))
(define-constant ERR_ALREADY_EXISTS (err u303))
(define-constant ERR_CAMPAIGN_ENDED (err u304))
(define-constant ERR_INSUFFICIENT_SUPPORT (err u305))
(define-constant MIN_CAMPAIGN_DURATION u1000) ;; blocks
(define-constant MIN_SUPPORT_THRESHOLD u3) ;; minimum supporters needed

;; data vars
(define-data-var next-campaign-id uint u1)
(define-data-var next-policy-id uint u1)
(define-data-var total-campaigns uint u0)
(define-data-var total-active-campaigns uint u0)

;; data maps
;; Health advocacy campaigns
(define-map campaigns
    uint ;; campaign-id
    {
        title: (string-ascii 100),
        description: (string-ascii 500),
        policy-focus: (string-ascii 100),
        target-audience: (string-ascii 100),
        creator: principal,
        start-height: uint,
        end-height: uint,
        status: (string-ascii 20), ;; "active", "completed", "cancelled"
        funding-goal: uint,
        funding-raised: uint,
        supporters-count: uint,
        milestones-completed: uint,
        total-milestones: uint
    }
)

;; Campaign milestones
(define-map campaign-milestones
    {campaign-id: uint, milestone-id: uint}
    {
        description: (string-ascii 200),
        target-date: uint,
        completion-date: uint,
        status: (string-ascii 20), ;; "pending", "completed", "overdue"
        evidence: (string-ascii 200),
        verified: bool
    }
)

;; Policy issues tracking
(define-map policy-issues
    uint ;; policy-id
    {
        title: (string-ascii 100),
        description: (string-ascii 500),
        category: (string-ascii 50), ;; "healthcare", "public-health", "mental-health", etc.
        priority-level: uint, ;; 1-5 scale
        current-status: (string-ascii 50),
        affected-population: uint,
        evidence-strength: uint, ;; 1-5 scale
        policy-maker-contact: (string-ascii 100),
        related-campaigns: (list 10 uint)
    }
)

;; Stakeholder engagement
(define-map stakeholders
    principal
    {
        role: (string-ascii 50), ;; "advocate", "volunteer", "expert", "organization"
        campaigns-supported: (list 20 uint),
        contributions: uint, ;; total contributions in microSTX
        expertise-areas: (list 5 (string-ascii 50)),
        reputation-score: uint, ;; 0-100
        last-activity: uint
    }
)

;; Campaign support tracking
(define-map campaign-support
    {campaign-id: uint, supporter: principal}
    {
        support-type: (string-ascii 20), ;; "financial", "volunteer", "expertise"
        amount-contributed: uint,
        time-contributed: uint, ;; hours
        skills-offered: (list 3 (string-ascii 50)),
        join-date: uint,
        active-status: bool
    }
)

;; Resource allocation
(define-map campaign-resources
    uint ;; campaign-id
    {
        budget-allocated: uint,
        budget-spent: uint,
        volunteer-hours: uint,
        materials-produced: uint,
        events-organized: uint,
        media-coverage: uint
    }
)

;; Policy maker engagement
(define-map policy-maker-interactions
    {campaign-id: uint, interaction-id: uint}
    {
        policy-maker: (string-ascii 100),
        interaction-type: (string-ascii 50), ;; "meeting", "letter", "petition", "hearing"
        date: uint,
        outcome: (string-ascii 200),
        follow-up-required: bool,
        impact-level: uint ;; 1-5 scale
    }
)

;; Campaign performance metrics
(define-map campaign-metrics
    uint ;; campaign-id
    {
        reach: uint, ;; people reached
        engagement-rate: uint, ;; percentage
        media-mentions: uint,
        policy-meetings: uint,
        petition-signatures: uint,
        success-indicators: uint ;; composite score
    }
)

;; private functions
(define-private (is-campaign-active (campaign-id uint))
    (let (
        (campaign-data (map-get? campaigns campaign-id))
    )
    (match campaign-data
        campaign (and 
                    (is-eq (get status campaign) "active")
                    (> (get end-height campaign) block-height)
                )
        false))
)

(define-private (is-campaign-creator-or-owner (campaign-id uint) (user principal))
    (let (
        (campaign-data (unwrap! (map-get? campaigns campaign-id) false))
    )
    (or (is-eq user CONTRACT_OWNER)
        (is-eq user (get creator campaign-data))))
)

(define-private (calculate-campaign-progress (campaign-id uint))
    (let (
        (campaign-data (unwrap! (map-get? campaigns campaign-id) u0))
        (completed-milestones (get milestones-completed campaign-data))
        (total-milestones (get total-milestones campaign-data))
    )
    (if (> total-milestones u0)
        (/ (* completed-milestones u100) total-milestones)
        u0))
)

(define-private (update-stakeholder-reputation (stakeholder principal) (points uint))
    (let (
        (current-data (default-to {role: "advocate", campaigns-supported: (list), contributions: u0, expertise-areas: (list), reputation-score: u0, last-activity: u0}
                                 (map-get? stakeholders stakeholder)))
        (new-score (if (> (+ (get reputation-score current-data) points) u100)
                      u100
                      (+ (get reputation-score current-data) points)))
    )
    (map-set stakeholders stakeholder 
            (merge current-data {reputation-score: new-score, last-activity: block-height}))
    )
)

;; public functions

;; Create a new advocacy campaign
(define-public (create-campaign
    (title (string-ascii 100))
    (description (string-ascii 500))
    (policy-focus (string-ascii 100))
    (target-audience (string-ascii 100))
    (duration-blocks uint)
    (funding-goal uint)
    (total-milestones uint)
)
    (let (
        (campaign-id (var-get next-campaign-id))
    )
        (asserts! (>= duration-blocks MIN_CAMPAIGN_DURATION) ERR_INVALID_INPUT)
        (asserts! (> total-milestones u0) ERR_INVALID_INPUT)
        (asserts! (> funding-goal u0) ERR_INVALID_INPUT)
        
        ;; Create campaign
        (map-set campaigns campaign-id {
            title: title,
            description: description,
            policy-focus: policy-focus,
            target-audience: target-audience,
            creator: tx-sender,
            start-height: block-height,
            end-height: (+ block-height duration-blocks),
            status: "active",
            funding-goal: funding-goal,
            funding-raised: u0,
            supporters-count: u0,
            milestones-completed: u0,
            total-milestones: total-milestones
        })
        
        ;; Initialize resources tracking
        (map-set campaign-resources campaign-id {
            budget-allocated: funding-goal,
            budget-spent: u0,
            volunteer-hours: u0,
            materials-produced: u0,
            events-organized: u0,
            media-coverage: u0
        })
        
        ;; Initialize metrics
        (map-set campaign-metrics campaign-id {
            reach: u0,
            engagement-rate: u0,
            media-mentions: u0,
            policy-meetings: u0,
            petition-signatures: u0,
            success-indicators: u0
        })
        
        ;; Update counters
        (var-set next-campaign-id (+ campaign-id u1))
        (var-set total-campaigns (+ (var-get total-campaigns) u1))
        (var-set total-active-campaigns (+ (var-get total-active-campaigns) u1))
        
        (ok campaign-id)
    )
)

;; Support a campaign
(define-public (support-campaign
    (campaign-id uint)
    (support-type (string-ascii 20))
    (amount-contributed uint)
    (time-contributed uint)
    (skills-offered (list 3 (string-ascii 50)))
)
    (let (
        (campaign-data (unwrap! (map-get? campaigns campaign-id) ERR_NOT_FOUND))
        (support-key {campaign-id: campaign-id, supporter: tx-sender})
        (existing-support (map-get? campaign-support support-key))
    )
        (asserts! (is-campaign-active campaign-id) ERR_CAMPAIGN_ENDED)
        
        ;; Record or update support
        (map-set campaign-support support-key {
            support-type: support-type,
            amount-contributed: amount-contributed,
            time-contributed: time-contributed,
            skills-offered: skills-offered,
            join-date: (if (is-some existing-support) 
                          (get join-date (unwrap-panic existing-support))
                          block-height),
            active-status: true
        })
        
        ;; Update campaign totals if new supporter
        (if (is-none existing-support)
            (map-set campaigns campaign-id 
                    (merge campaign-data {supporters-count: (+ (get supporters-count campaign-data) u1),
                                        funding-raised: (+ (get funding-raised campaign-data) amount-contributed)}))
            (map-set campaigns campaign-id 
                    (merge campaign-data {funding-raised: (+ (get funding-raised campaign-data) amount-contributed)})))
        
        ;; Update stakeholder data
        (let (
            (current-stakeholder (default-to {role: "advocate", campaigns-supported: (list), contributions: u0, expertise-areas: (list), reputation-score: u0, last-activity: u0}
                                           (map-get? stakeholders tx-sender)))
            (updated-campaigns (unwrap! (as-max-len? (append (get campaigns-supported current-stakeholder) campaign-id) u20) ERR_INVALID_INPUT))
        )
        (map-set stakeholders tx-sender {
            role: (get role current-stakeholder),
            campaigns-supported: updated-campaigns,
            contributions: (+ (get contributions current-stakeholder) amount-contributed),
            expertise-areas: (get expertise-areas current-stakeholder),
            reputation-score: (get reputation-score current-stakeholder),
            last-activity: block-height
        }))
        
        ;; Update reputation
        (update-stakeholder-reputation tx-sender u5)
        
        (ok true)
    )
)

;; Add campaign milestone
(define-public (add-campaign-milestone
    (campaign-id uint)
    (milestone-id uint)
    (description (string-ascii 200))
    (target-date uint)
)
    (let (
        (milestone-key {campaign-id: campaign-id, milestone-id: milestone-id})
    )
        (asserts! (is-campaign-creator-or-owner campaign-id tx-sender) ERR_UNAUTHORIZED)
        (asserts! (is-campaign-active campaign-id) ERR_CAMPAIGN_ENDED)
        (asserts! (is-none (map-get? campaign-milestones milestone-key)) ERR_ALREADY_EXISTS)
        
        (map-set campaign-milestones milestone-key {
            description: description,
            target-date: target-date,
            completion-date: u0,
            status: "pending",
            evidence: "",
            verified: false
        })
        
        (ok true)
    )
)

;; Complete campaign milestone
(define-public (complete-milestone
    (campaign-id uint)
    (milestone-id uint)
    (evidence (string-ascii 200))
)
    (let (
        (milestone-key {campaign-id: campaign-id, milestone-id: milestone-id})
        (milestone-data (unwrap! (map-get? campaign-milestones milestone-key) ERR_NOT_FOUND))
        (campaign-data (unwrap! (map-get? campaigns campaign-id) ERR_NOT_FOUND))
    )
        (asserts! (is-campaign-creator-or-owner campaign-id tx-sender) ERR_UNAUTHORIZED)
        (asserts! (is-eq (get status milestone-data) "pending") ERR_INVALID_INPUT)
        
        ;; Update milestone
        (map-set campaign-milestones milestone-key 
                (merge milestone-data {
                    completion-date: block-height,
                    status: "completed",
                    evidence: evidence,
                    verified: false
                }))
        
        ;; Update campaign milestones count
        (map-set campaigns campaign-id 
                (merge campaign-data {milestones-completed: (+ (get milestones-completed campaign-data) u1)}))
        
        ;; Update creator reputation
        (update-stakeholder-reputation tx-sender u10)
        
        (ok true)
    )
)

;; Register policy issue
(define-public (register-policy-issue
    (title (string-ascii 100))
    (description (string-ascii 500))
    (category (string-ascii 50))
    (priority-level uint)
    (affected-population uint)
    (evidence-strength uint)
    (policy-maker-contact (string-ascii 100))
)
    (let (
        (policy-id (var-get next-policy-id))
    )
        (asserts! (and (>= priority-level u1) (<= priority-level u5)) ERR_INVALID_INPUT)
        (asserts! (and (>= evidence-strength u1) (<= evidence-strength u5)) ERR_INVALID_INPUT)
        
        (map-set policy-issues policy-id {
            title: title,
            description: description,
            category: category,
            priority-level: priority-level,
            current-status: "identified",
            affected-population: affected-population,
            evidence-strength: evidence-strength,
            policy-maker-contact: policy-maker-contact,
            related-campaigns: (list)
        })
        
        (var-set next-policy-id (+ policy-id u1))
        (ok policy-id)
    )
)

;; Update campaign status
(define-public (update-campaign-status
    (campaign-id uint)
    (new-status (string-ascii 20))
)
    (let (
        (campaign-data (unwrap! (map-get? campaigns campaign-id) ERR_NOT_FOUND))
    )
        (asserts! (is-campaign-creator-or-owner campaign-id tx-sender) ERR_UNAUTHORIZED)
        
        (map-set campaigns campaign-id (merge campaign-data {status: new-status}))
        
        ;; Update active campaigns counter
        (if (is-eq new-status "completed")
            (var-set total-active-campaigns (- (var-get total-active-campaigns) u1))
            false)
        
        (ok true)
    )
)

;; Record policy maker interaction
(define-public (record-policy-interaction
    (campaign-id uint)
    (interaction-id uint)
    (policy-maker (string-ascii 100))
    (interaction-type (string-ascii 50))
    (outcome (string-ascii 200))
    (follow-up-required bool)
    (impact-level uint)
)
    (let (
        (interaction-key {campaign-id: campaign-id, interaction-id: interaction-id})
    )
        (asserts! (is-campaign-creator-or-owner campaign-id tx-sender) ERR_UNAUTHORIZED)
        (asserts! (and (>= impact-level u1) (<= impact-level u5)) ERR_INVALID_INPUT)
        
        (map-set policy-maker-interactions interaction-key {
            policy-maker: policy-maker,
            interaction-type: interaction-type,
            date: block-height,
            outcome: outcome,
            follow-up-required: follow-up-required,
            impact-level: impact-level
        })
        
        ;; Update campaign metrics
        (let (
            (metrics-data (default-to {reach: u0, engagement-rate: u0, media-mentions: u0, policy-meetings: u0, petition-signatures: u0, success-indicators: u0}
                                     (map-get? campaign-metrics campaign-id)))
        )
        (map-set campaign-metrics campaign-id 
                (merge metrics-data {policy-meetings: (+ (get policy-meetings metrics-data) u1)})))
        
        (ok true)
    )
)

;; read only functions

(define-read-only (get-campaign (campaign-id uint))
    (map-get? campaigns campaign-id)
)

(define-read-only (get-campaign-milestone (campaign-id uint) (milestone-id uint))
    (map-get? campaign-milestones {campaign-id: campaign-id, milestone-id: milestone-id})
)

(define-read-only (get-policy-issue (policy-id uint))
    (map-get? policy-issues policy-id)
)

(define-read-only (get-stakeholder (stakeholder principal))
    (map-get? stakeholders stakeholder)
)

(define-read-only (get-campaign-support (campaign-id uint) (supporter principal))
    (map-get? campaign-support {campaign-id: campaign-id, supporter: supporter})
)

(define-read-only (get-campaign-resources (campaign-id uint))
    (map-get? campaign-resources campaign-id)
)

(define-read-only (get-campaign-metrics (campaign-id uint))
    (map-get? campaign-metrics campaign-id)
)

(define-read-only (get-policy-interaction (campaign-id uint) (interaction-id uint))
    (map-get? policy-maker-interactions {campaign-id: campaign-id, interaction-id: interaction-id})
)

(define-read-only (get-total-campaigns)
    (var-get total-campaigns)
)

(define-read-only (get-total-active-campaigns)
    (var-get total-active-campaigns)
)

(define-read-only (get-campaign-progress (campaign-id uint))
    (calculate-campaign-progress campaign-id)
)

(define-read-only (is-campaign-active-check (campaign-id uint))
    (is-campaign-active campaign-id)
)
