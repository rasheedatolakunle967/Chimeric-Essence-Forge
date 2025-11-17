;; Chimeric Essence Forge Contract
;; A robust contract for creating and managing ethereal essences with tether backing

;; Constants
(define-constant FORGE_SOVEREIGN tx-sender)
(define-constant ERR_FORBIDDEN_RITE (err u100))
(define-constant ERR_INADEQUATE_TETHER (err u101))
(define-constant ERR_NEXUS_ABSENT (err u102))
(define-constant ERR_MALFORMED_QUANTITY (err u103))
(define-constant ERR_DISSOLUTION_BOUNDARY (err u104))
(define-constant ERR_AUGUR_MALFUNCTION (err u105))
(define-constant ERR_ESSENCE_UNKNOWN (err u106))
;; Added new error constants for input validation
(define-constant ERR_MALFORMED_PARAMETER (err u107))
(define-constant ERR_VOID_INSCRIPTION (err u108))

;; Minimum tether proportion (150%)
(define-constant MIN_TETHER_PROPORTION u150)
(define-constant DISSOLUTION_PROPORTION u120)
(define-constant EXACTITUDE u100)

;; Data Variables
(define-data-var forge-dormant bool false)
(define-data-var aggregate-ethereal-circulation uint u0)
(define-data-var dissolution-tribute uint u10) ;; 10%

;; Data Maps
(define-map ethereal-essences 
  { essence-sigil: uint }
  { 
    designation: (string-ascii 32),
    rune: (string-ascii 10),
    valuation: uint,
    aggregate-circulation: uint,
    manifested: bool
  }
)

(define-map custodian-nexuses
  { custodian: principal, essence-sigil: uint }
  {
    tether-magnitude: uint,
    ethereal-magnitude: uint,
    chronicle-mark: uint
  }
)

(define-map essence-repositories
  { custodian: principal, essence-sigil: uint }
  { repository: uint }
)

(define-map sanctioned-augurs principal bool)
(define-map essence-enumeration uint uint)

;; Initialize essence enumeration
(map-set essence-enumeration u0 u0)

;; Read-only functions
(define-read-only (retrieve-essence-schema (essence-sigil uint))
  (map-get? ethereal-essences { essence-sigil: essence-sigil })
)

(define-read-only (retrieve-custodian-nexus (custodian principal) (essence-sigil uint))
  (map-get? custodian-nexuses { custodian: custodian, essence-sigil: essence-sigil })
)

(define-read-only (retrieve-repository (custodian principal) (essence-sigil uint))
  (default-to u0 (get repository (map-get? essence-repositories { custodian: custodian, essence-sigil: essence-sigil })))
)

(define-read-only (compute-tether-proportion (tether uint) (ethereal uint) (valuation uint))
  (if (is-eq ethereal u0)
    u0
    (/ (* tether EXACTITUDE) (* ethereal valuation))
  )
)

(define-read-only (is-nexus-dissolvable (custodian principal) (essence-sigil uint))
  (match (retrieve-custodian-nexus custodian essence-sigil)
    nexus
    (match (retrieve-essence-schema essence-sigil)
      essence
      (let ((proportion (compute-tether-proportion 
                     (get tether-magnitude nexus)
                     (get ethereal-magnitude nexus)
                     (get valuation essence))))
        (< proportion DISSOLUTION_PROPORTION))
      false)
    false)
)

(define-read-only (retrieve-forge-chronicles)
  {
    aggregate-circulation: (var-get aggregate-ethereal-circulation),
    dormant: (var-get forge-dormant),
    dissolution-tribute: (var-get dissolution-tribute)
  }
)

;; Private functions
(define-private (is-sanctioned-augur (augur principal))
  (default-to false (map-get? sanctioned-augurs augur))
)

(define-private (revise-essence-repository (custodian principal) (essence-sigil uint) (magnitude uint))
  (map-set essence-repositories 
    { custodian: custodian, essence-sigil: essence-sigil }
    { repository: magnitude }
  )
)

;; Added input validation helper functions
(define-private (is-legitimate-inscription (inscription (string-ascii 32)))
  (> (len inscription) u0)
)

(define-private (is-legitimate-rune (inscription (string-ascii 10)))
  (> (len inscription) u0)
)

(define-private (is-legitimate-custodian (addr principal))
  (not (is-eq addr 'SP000000000000000000002Q6VF78))
)

(define-private (essence-manifested (essence-sigil uint))
  (is-some (map-get? ethereal-essences { essence-sigil: essence-sigil }))
)

;; Public functions
(define-public (forge-ethereal-essence (designation (string-ascii 32)) (rune (string-ascii 10)) (primordial-valuation uint))
  (let ((present-sigil (+ (default-to u0 (map-get? essence-enumeration u0)) u1)))
    (asserts! (is-eq tx-sender FORGE_SOVEREIGN) ERR_FORBIDDEN_RITE)
    (asserts! (> primordial-valuation u0) ERR_MALFORMED_QUANTITY)
    ;; Added input validation for designation and rune
    (asserts! (is-legitimate-inscription designation) ERR_VOID_INSCRIPTION)
    (asserts! (is-legitimate-rune rune) ERR_VOID_INSCRIPTION)
    
    (map-set ethereal-essences
      { essence-sigil: present-sigil }
      {
        designation: designation,
        rune: rune,
        valuation: primordial-valuation,
        aggregate-circulation: u0,
        manifested: true
      }
    )
    (map-set essence-enumeration u0 present-sigil)
    (ok present-sigil)
  )
)

(define-public (consecrate-augur (augur principal))
  (begin
    (asserts! (is-eq tx-sender FORGE_SOVEREIGN) ERR_FORBIDDEN_RITE)
    ;; Added input validation for augur principal
    (asserts! (is-legitimate-custodian augur) ERR_MALFORMED_PARAMETER)
    (map-set sanctioned-augurs augur true)
    (ok true)
  )
)

(define-public (revise-valuation (essence-sigil uint) (revised-valuation uint))
  (begin
    (asserts! (is-sanctioned-augur tx-sender) ERR_FORBIDDEN_RITE)
    (asserts! (> revised-valuation u0) ERR_MALFORMED_QUANTITY)
    ;; Added essence existence validation
    (asserts! (essence-manifested essence-sigil) ERR_ESSENCE_UNKNOWN)
    
    (match (retrieve-essence-schema essence-sigil)
      essence
      (begin
        (map-set ethereal-essences
          { essence-sigil: essence-sigil }
          (merge essence { valuation: revised-valuation })
        )
        (ok true))
      ERR_ESSENCE_UNKNOWN)
  )
)

(define-public (initiate-nexus (essence-sigil uint) (tether-magnitude uint) (ethereal-magnitude uint))
  (begin
    (asserts! (not (var-get forge-dormant)) ERR_FORBIDDEN_RITE)
    (asserts! (and (> tether-magnitude u0) (> ethereal-magnitude u0)) ERR_MALFORMED_QUANTITY)
    ;; Added essence existence validation
    (asserts! (essence-manifested essence-sigil) ERR_ESSENCE_UNKNOWN)
    
    (let ((essence (unwrap! (retrieve-essence-schema essence-sigil) ERR_ESSENCE_UNKNOWN)))
      (asserts! (get manifested essence) ERR_ESSENCE_UNKNOWN)
      
      (let ((proportion (compute-tether-proportion tether-magnitude ethereal-magnitude (get valuation essence))))
        (asserts! (>= proportion MIN_TETHER_PROPORTION) ERR_INADEQUATE_TETHER)
        
        ;; Transfer tether (assuming STX as tether)
        (try! (stx-transfer? tether-magnitude tx-sender (as-contract tx-sender)))
        
        ;; Update nexus
        (map-set custodian-nexuses
          { custodian: tx-sender, essence-sigil: essence-sigil }
          {
            tether-magnitude: tether-magnitude,
            ethereal-magnitude: ethereal-magnitude,
            chronicle-mark: block-height
          }
        )
        
        ;; Update repositories
        (revise-essence-repository tx-sender essence-sigil ethereal-magnitude)
        
        ;; Update aggregate circulation
        (map-set ethereal-essences
          { essence-sigil: essence-sigil }
          (merge essence { aggregate-circulation: (+ (get aggregate-circulation essence) ethereal-magnitude) })
        )
        (var-set aggregate-ethereal-circulation (+ (var-get aggregate-ethereal-circulation) ethereal-magnitude))
        
        (ok true)
      )
    )
  )
)

(define-public (terminate-nexus (essence-sigil uint))
  (begin
    ;; Added essence existence validation
    (asserts! (essence-manifested essence-sigil) ERR_ESSENCE_UNKNOWN)
    
    (let ((nexus (unwrap! (retrieve-custodian-nexus tx-sender essence-sigil) ERR_NEXUS_ABSENT))
          (essence (unwrap! (retrieve-essence-schema essence-sigil) ERR_ESSENCE_UNKNOWN)))
      
      ;; Return tether
      (try! (as-contract (stx-transfer? (get tether-magnitude nexus) tx-sender tx-sender)))
      
      ;; Update repositories and circulation
      (revise-essence-repository tx-sender essence-sigil u0)
      (map-delete custodian-nexuses { custodian: tx-sender, essence-sigil: essence-sigil })
      
      (map-set ethereal-essences
        { essence-sigil: essence-sigil }
        (merge essence { aggregate-circulation: (- (get aggregate-circulation essence) (get ethereal-magnitude nexus)) })
      )
      (var-set aggregate-ethereal-circulation (- (var-get aggregate-ethereal-circulation) (get ethereal-magnitude nexus)))
      
      (ok true)
    )
  )
)

(define-public (dissolve-nexus (custodian principal) (essence-sigil uint))
  (begin
    ;; Added input validation for custodian and essence-sigil
    (asserts! (is-legitimate-custodian custodian) ERR_MALFORMED_PARAMETER)
    (asserts! (essence-manifested essence-sigil) ERR_ESSENCE_UNKNOWN)
    
    (let ((nexus (unwrap! (retrieve-custodian-nexus custodian essence-sigil) ERR_NEXUS_ABSENT))
          (essence (unwrap! (retrieve-essence-schema essence-sigil) ERR_ESSENCE_UNKNOWN)))
      
      (asserts! (is-nexus-dissolvable custodian essence-sigil) ERR_DISSOLUTION_BOUNDARY)
      
      (let ((tribute-magnitude (/ (* (get tether-magnitude nexus) (var-get dissolution-tribute)) u100))
            (residual-tether (- (get tether-magnitude nexus) tribute-magnitude)))
        
        ;; Transfer tribute to dissolver
        (try! (as-contract (stx-transfer? tribute-magnitude tx-sender tx-sender)))
        
        ;; Return residual tether to custodian
        (try! (as-contract (stx-transfer? residual-tether tx-sender custodian)))
        
        ;; Clear nexus
        (map-delete custodian-nexuses { custodian: custodian, essence-sigil: essence-sigil })
        (revise-essence-repository custodian essence-sigil u0)
        
        ;; Update circulation
        (map-set ethereal-essences
          { essence-sigil: essence-sigil }
          (merge essence { aggregate-circulation: (- (get aggregate-circulation essence) (get ethereal-magnitude nexus)) })
        )
        (var-set aggregate-ethereal-circulation (- (var-get aggregate-ethereal-circulation) (get ethereal-magnitude nexus)))
        
        (ok true)
      )
    )
  )
)

(define-public (amplify-tether (essence-sigil uint) (magnitude uint))
  (begin
    (asserts! (> magnitude u0) ERR_MALFORMED_QUANTITY)
    ;; Added essence existence validation
    (asserts! (essence-manifested essence-sigil) ERR_ESSENCE_UNKNOWN)
    
    (let ((nexus (unwrap! (retrieve-custodian-nexus tx-sender essence-sigil) ERR_NEXUS_ABSENT)))
      (try! (stx-transfer? magnitude tx-sender (as-contract tx-sender)))
      
      (map-set custodian-nexuses
        { custodian: tx-sender, essence-sigil: essence-sigil }
        (merge nexus { 
          tether-magnitude: (+ (get tether-magnitude nexus) magnitude),
          chronicle-mark: block-height
        })
      )
      (ok true)
    )
  )
)

(define-public (invoke-dormancy)
  (begin
    (asserts! (is-eq tx-sender FORGE_SOVEREIGN) ERR_FORBIDDEN_RITE)
    (var-set forge-dormant true)
    (ok true)
  )
)

(define-public (revoke-dormancy)
  (begin
    (asserts! (is-eq tx-sender FORGE_SOVEREIGN) ERR_FORBIDDEN_RITE)
    (var-set forge-dormant false)
    (ok true)
  )
)