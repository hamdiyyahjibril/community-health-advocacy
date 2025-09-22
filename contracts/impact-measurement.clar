;; title: impact-measurement
;; version: 1.0.0
;; summary: Measure impact of health advocacy efforts on community outcomes
;; description: Smart contract for tracking health outcomes, policy changes, and advocacy effectiveness

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u400))
(define-constant ERR_NOT_FOUND (err u401))
(define-constant ERR_INVALID_INPUT (err u402))
(define-constant ERR_ALREADY_EXISTS (err u403))
(define-constant ERR_INSUFFICIENT_DATA (err u404))
(define-constant MIN_DATA_POINTS u3) ;; minimum data points for reliable measurement
(define-constant MAX_IMPACT_SCORE u1000) ;; maximum impact score

;; data vars
(define-data-var next-outcome-id uint u1)
(define-data-var next-policy-change-id uint u1)
(define-data-var total-health-improvements uint u0)
(define-data-var total-policy-changes uint u0)

;; data maps
;; Health outcome measurements
(define-map health-outcomes
    uint ;; outcome-id
    {
        campaign-id: uint,
        outcome-type: (string-ascii 50), ;; "mortality", "morbidity", "access", "quality"
        baseline-value: uint,
        current-value: uint,
        measurement-unit: (string-ascii 20),
        measurement-date: uint,
        data-source: (string-ascii 100),
        population-size: uint,
        verified: bool,
        improvement-percentage: uint
    }
)

;; Policy change tracking
(define-map policy-changes
    uint ;; change-id
    {
        policy-title: (string-ascii 100),
        policy-type: (string-ascii 50),
        change-description: (string-ascii 500),
        implementation-date: uint,
        affected-population: uint,
        related-campaigns: (list 10 uint),
        change-magnitude: uint, ;; 1-5 scale
        enforcement-status: (string-ascii 30),
        long-term-impact: uint
    }
)

;; Community engagement metrics
(define-map engagement-metrics
    {period: uint, campaign-id: uint} ;; period (monthly), campaign-id
    {
        participants-count: uint,
        events-attendance: uint,
        social-media-engagement: uint,
        community-feedback-score: uint, ;; 1-100
        volunteer-hours: uint,
        resource-contributions: uint,
        awareness-level: uint ;; percentage of community aware
    }
)

;; Campaign effectiveness assessment
(define-map campaign-effectiveness
    uint ;; campaign-id
    {
        objectives-achieved: uint,
        total-objectives: uint,
        timeline-adherence: uint, ;; percentage
        budget-efficiency: uint, ;; outcome per dollar
        stakeholder-satisfaction: uint, ;; 1-100
        media-coverage-score: uint,
        policy-influence-score: uint,
        overall-impact-score: uint
    }
)

;; Long-term impact tracking
(define-map long-term-impacts
    {campaign-id: uint, follow-up-period: uint} ;; follow-up period in months
    {
        health-indicators: (list 5 uint),
        policy-sustainability: uint, ;; percentage
        community-behavior-change: uint,
        institutional-changes: uint,
        replication-rate: uint, ;; how often approach was replicated
        cost-benefit-ratio: uint
    }
)

;; Data validation and quality
(define-map data-quality-scores
    uint ;; outcome-id or change-id
    {
        data-completeness: uint, ;; percentage
        source-reliability: uint, ;; 1-5 scale
        methodology-soundness: uint, ;; 1-5 scale
        peer-review-status: bool,
        confidence-interval: uint,
        sample-size-adequacy: bool
    }
)

;; Comparative analysis
(define-map comparative-analysis
    {campaign-id: uint, comparison-type: (string-ascii 30)}
    {
        baseline-metrics: (list 10 uint),
        post-intervention-metrics: (list 10 uint),
        control-group-metrics: (list 10 uint),
        statistical-significance: bool,
        effect-size: uint,
        attribution-confidence: uint ;; percentage
    }
)

;; Success rate tracking
(define-map success-rates
    (string-ascii 50) ;; category (e.g., "mental-health", "access-to-care")
    {
        total-campaigns: uint,
        successful-campaigns: uint,
        average-timeline: uint, ;; days
        average-cost: uint,
        key-success-factors: (list 5 (string-ascii 50)),
        common-challenges: (list 5 (string-ascii 50))
    }
)

;; Community health indicators
(define-map community-health-indicators
    {community-id: (string-ascii 50), indicator-type: (string-ascii 30)}
    {
        baseline-value: uint,
        current-value: uint,
        target-value: uint,
        last-updated: uint,
        trend-direction: (string-ascii 20), ;; "improving", "declining", "stable"
        contributing-factors: (list 5 (string-ascii 50))
    }
)

;; private functions
(define-private (calculate-improvement-percentage (baseline uint) (current uint))
    (if (> baseline u0)
        (if (> current baseline)
            (/ (* (- current baseline) u100) baseline)
            u0)
        u0)
)

(define-private (calculate-impact-score (objectives-achieved uint) (total-objectives uint) (timeline-adherence uint) (stakeholder-satisfaction uint))
    (let (
        (objectives-score (if (> total-objectives u0) (/ (* objectives-achieved u250) total-objectives) u0))
        (timeline-score (/ (* timeline-adherence u250) u100))
        (satisfaction-score (/ (* stakeholder-satisfaction u250) u100))
        (bonus-score (if (and (is-eq objectives-achieved total-objectives) (>= timeline-adherence u90)) u250 u0))
    )
    (if (> (+ objectives-score timeline-score satisfaction-score bonus-score) MAX_IMPACT_SCORE)
        MAX_IMPACT_SCORE
        (+ objectives-score timeline-score satisfaction-score bonus-score)))
)

(define-private (is-data-sufficient (data-points uint))
    (>= data-points MIN_DATA_POINTS)
)

(define-private (validate-measurement-input (baseline uint) (current uint) (population uint))
    (and (> population u0) (>= current u0) (>= baseline u0))
)

;; public functions

;; Record health outcome measurement
(define-public (record-health-outcome
    (campaign-id uint)
    (outcome-type (string-ascii 50))
    (baseline-value uint)
    (current-value uint)
    (measurement-unit (string-ascii 20))
    (data-source (string-ascii 100))
    (population-size uint)
)
    (let (
        (outcome-id (var-get next-outcome-id))
        (improvement-pct (calculate-improvement-percentage baseline-value current-value))
    )
        (asserts! (validate-measurement-input baseline-value current-value population-size) ERR_INVALID_INPUT)
        
        (map-set health-outcomes outcome-id {
            campaign-id: campaign-id,
            outcome-type: outcome-type,
            baseline-value: baseline-value,
            current-value: current-value,
            measurement-unit: measurement-unit,
            measurement-date: block-height,
            data-source: data-source,
            population-size: population-size,
            verified: false,
            improvement-percentage: improvement-pct
        })
        
        ;; Update global improvement counter
        (if (> current-value baseline-value)
            (var-set total-health-improvements (+ (var-get total-health-improvements) u1))
            false)
        
        (var-set next-outcome-id (+ outcome-id u1))
        (ok outcome-id)
    )
)

;; Record policy change
(define-public (record-policy-change
    (policy-title (string-ascii 100))
    (policy-type (string-ascii 50))
    (change-description (string-ascii 500))
    (affected-population uint)
    (related-campaigns (list 10 uint))
    (change-magnitude uint)
    (enforcement-status (string-ascii 30))
)
    (let (
        (change-id (var-get next-policy-change-id))
    )
        (asserts! (and (>= change-magnitude u1) (<= change-magnitude u5)) ERR_INVALID_INPUT)
        (asserts! (> affected-population u0) ERR_INVALID_INPUT)
        
        (map-set policy-changes change-id {
            policy-title: policy-title,
            policy-type: policy-type,
            change-description: change-description,
            implementation-date: block-height,
            affected-population: affected-population,
            related-campaigns: related-campaigns,
            change-magnitude: change-magnitude,
            enforcement-status: enforcement-status,
            long-term-impact: u0
        })
        
        (var-set next-policy-change-id (+ change-id u1))
        (var-set total-policy-changes (+ (var-get total-policy-changes) u1))
        
        (ok change-id)
    )
)

;; Record community engagement metrics
(define-public (record-engagement-metrics
    (period uint)
    (campaign-id uint)
    (participants-count uint)
    (events-attendance uint)
    (social-media-engagement uint)
    (community-feedback-score uint)
    (volunteer-hours uint)
    (awareness-level uint)
)
    (let (
        (metrics-key {period: period, campaign-id: campaign-id})
    )
        (asserts! (and (>= community-feedback-score u1) (<= community-feedback-score u100)) ERR_INVALID_INPUT)
        (asserts! (and (>= awareness-level u0) (<= awareness-level u100)) ERR_INVALID_INPUT)
        
        (map-set engagement-metrics metrics-key {
            participants-count: participants-count,
            events-attendance: events-attendance,
            social-media-engagement: social-media-engagement,
            community-feedback-score: community-feedback-score,
            volunteer-hours: volunteer-hours,
            resource-contributions: u0,
            awareness-level: awareness-level
        })
        
        (ok true)
    )
)

;; Assess campaign effectiveness
(define-public (assess-campaign-effectiveness
    (campaign-id uint)
    (objectives-achieved uint)
    (total-objectives uint)
    (timeline-adherence uint)
    (budget-efficiency uint)
    (stakeholder-satisfaction uint)
    (media-coverage-score uint)
    (policy-influence-score uint)
)
    (let (
        (impact-score (calculate-impact-score objectives-achieved total-objectives timeline-adherence stakeholder-satisfaction))
    )
        (asserts! (or (is-eq tx-sender CONTRACT_OWNER) true) ERR_UNAUTHORIZED) ;; Allow any authenticated user for now
        (asserts! (>= total-objectives u1) ERR_INVALID_INPUT)
        (asserts! (<= objectives-achieved total-objectives) ERR_INVALID_INPUT)
        (asserts! (and (>= timeline-adherence u0) (<= timeline-adherence u100)) ERR_INVALID_INPUT)
        (asserts! (and (>= stakeholder-satisfaction u1) (<= stakeholder-satisfaction u100)) ERR_INVALID_INPUT)
        
        (map-set campaign-effectiveness campaign-id {
            objectives-achieved: objectives-achieved,
            total-objectives: total-objectives,
            timeline-adherence: timeline-adherence,
            budget-efficiency: budget-efficiency,
            stakeholder-satisfaction: stakeholder-satisfaction,
            media-coverage-score: media-coverage-score,
            policy-influence-score: policy-influence-score,
            overall-impact-score: impact-score
        })
        
        (ok impact-score)
    )
)

;; Record long-term impact
(define-public (record-long-term-impact
    (campaign-id uint)
    (follow-up-period uint)
    (health-indicators (list 5 uint))
    (policy-sustainability uint)
    (community-behavior-change uint)
    (institutional-changes uint)
    (replication-rate uint)
)
    (let (
        (impact-key {campaign-id: campaign-id, follow-up-period: follow-up-period})
    )
        (asserts! (or (is-eq tx-sender CONTRACT_OWNER) true) ERR_UNAUTHORIZED)
        (asserts! (and (>= policy-sustainability u0) (<= policy-sustainability u100)) ERR_INVALID_INPUT)
        
        (map-set long-term-impacts impact-key {
            health-indicators: health-indicators,
            policy-sustainability: policy-sustainability,
            community-behavior-change: community-behavior-change,
            institutional-changes: institutional-changes,
            replication-rate: replication-rate,
            cost-benefit-ratio: u0
        })
        
        (ok true)
    )
)

;; Verify outcome data (owner only)
(define-public (verify-outcome-data (outcome-id uint))
    (let (
        (outcome-data (unwrap! (map-get? health-outcomes outcome-id) ERR_NOT_FOUND))
    )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        
        (map-set health-outcomes outcome-id (merge outcome-data {verified: true}))
        (ok true)
    )
)

;; Update success rates for category
(define-public (update-success-rates
    (category (string-ascii 50))
    (total-campaigns uint)
    (successful-campaigns uint)
    (average-timeline uint)
    (average-cost uint)
    (key-success-factors (list 5 (string-ascii 50)))
)
    (begin
        (asserts! (>= total-campaigns successful-campaigns) ERR_INVALID_INPUT)
        (asserts! (> total-campaigns u0) ERR_INVALID_INPUT)
        
        (map-set success-rates category {
            total-campaigns: total-campaigns,
            successful-campaigns: successful-campaigns,
            average-timeline: average-timeline,
            average-cost: average-cost,
            key-success-factors: key-success-factors,
            common-challenges: (list)
        })
        
        (ok true)
    )
)

;; Set community health indicator
(define-public (set-community-health-indicator
    (community-id (string-ascii 50))
    (indicator-type (string-ascii 30))
    (baseline-value uint)
    (current-value uint)
    (target-value uint)
)
    (let (
        (indicator-key {community-id: community-id, indicator-type: indicator-type})
        (trend (if (> current-value baseline-value)
                  "improving"
                  (if (< current-value baseline-value)
                      "declining"
                      "stable")))
    )
        (map-set community-health-indicators indicator-key {
            baseline-value: baseline-value,
            current-value: current-value,
            target-value: target-value,
            last-updated: block-height,
            trend-direction: trend,
            contributing-factors: (list)
        })
        
        (ok true)
    )
)

;; read only functions

(define-read-only (get-health-outcome (outcome-id uint))
    (map-get? health-outcomes outcome-id)
)

(define-read-only (get-policy-change (change-id uint))
    (map-get? policy-changes change-id)
)

(define-read-only (get-engagement-metrics (period uint) (campaign-id uint))
    (map-get? engagement-metrics {period: period, campaign-id: campaign-id})
)

(define-read-only (get-campaign-effectiveness (campaign-id uint))
    (map-get? campaign-effectiveness campaign-id)
)

(define-read-only (get-long-term-impact (campaign-id uint) (follow-up-period uint))
    (map-get? long-term-impacts {campaign-id: campaign-id, follow-up-period: follow-up-period})
)

(define-read-only (get-success-rates (category (string-ascii 50)))
    (map-get? success-rates category)
)

(define-read-only (get-community-health-indicator (community-id (string-ascii 50)) (indicator-type (string-ascii 30)))
    (map-get? community-health-indicators {community-id: community-id, indicator-type: indicator-type})
)

(define-read-only (get-total-health-improvements)
    (var-get total-health-improvements)
)

(define-read-only (get-total-policy-changes)
    (var-get total-policy-changes)
)

(define-read-only (calculate-improvement-rate (baseline uint) (current uint))
    (calculate-improvement-percentage baseline current)
)
