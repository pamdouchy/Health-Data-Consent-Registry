(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_DURATION (err u103))
(define-constant ERR_CONSENT_EXPIRED (err u104))
(define-constant ERR_INVALID_PATIENT (err u105))
(define-constant ERR_EMERGENCY_UNAUTHORIZED (err u106))
(define-constant ERR_EMERGENCY_CONTACT_EXISTS (err u107))
(define-constant ERR_EMERGENCY_CONTACT_NOT_FOUND (err u108))

(define-constant ERR_INSUFFICIENT_DATA (err u112))

(define-constant ERR_TEMPLATE_NOT_FOUND (err u109))
(define-constant ERR_TEMPLATE_EXISTS (err u110))
(define-constant ERR_INVALID_TEMPLATE (err u111))

(define-constant ERR_DELEGATION_EXISTS (err u113))
(define-constant ERR_DELEGATION_NOT_FOUND (err u114))
(define-constant ERR_DELEGATION_EXPIRED (err u115))
(define-constant ERR_NOT_DELEGATE (err u116))

(define-constant ERR_AUTO_RENEWAL_NOT_ENABLED (err u117))
(define-constant ERR_RENEWAL_LIMIT_REACHED (err u118))
(define-constant ERR_TOO_EARLY_TO_RENEW (err u119))

(define-map patients
  { patient: principal }
  {
    name: (string-ascii 100),
    email: (string-ascii 100),
    phone: (string-ascii 20),
    registered-at: uint,
    active: bool
  }
)

(define-map healthcare-providers
  { provider: principal }
  {
    name: (string-ascii 100),
    license-number: (string-ascii 50),
    specialty: (string-ascii 100),
    verified: bool,
    registered-at: uint
  }
)

(define-map consent-records
  { patient: principal, provider: principal, record-type: (string-ascii 50) }
  {
    granted-at: uint,
    expires-at: uint,
    purpose: (string-ascii 200),
    active: bool,
    access-count: uint,
    last-accessed: uint
  }
)

(define-map access-logs
  { log-id: uint }
  {
    patient: principal,
    provider: principal,
    record-type: (string-ascii 50),
    accessed-at: uint,
    purpose: (string-ascii 200)
  }
)

(define-data-var next-log-id uint u1)

(define-public (register-patient (name (string-ascii 100)) (email (string-ascii 100)) (phone (string-ascii 20)))
  (let ((patient tx-sender))
    (asserts! (is-none (map-get? patients { patient: patient })) ERR_ALREADY_EXISTS)
    (map-set patients
      { patient: patient }
      {
        name: name,
        email: email,
        phone: phone,
        registered-at: stacks-block-height,
        active: true
      }
    )
    (ok patient)
  )
)

(define-public (register-healthcare-provider (name (string-ascii 100)) (license-number (string-ascii 50)) (specialty (string-ascii 100)))
  (let ((provider tx-sender))
    (asserts! (is-none (map-get? healthcare-providers { provider: provider })) ERR_ALREADY_EXISTS)
    (map-set healthcare-providers
      { provider: provider }
      {
        name: name,
        license-number: license-number,
        specialty: specialty,
        verified: false,
        registered-at: stacks-block-height
      }
    )
    (ok provider)
  )
)

(define-public (verify-healthcare-provider (provider principal))
  (let ((provider-data (unwrap! (map-get? healthcare-providers { provider: provider }) ERR_NOT_FOUND)))
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (map-set healthcare-providers
      { provider: provider }
      (merge provider-data { verified: true })
    )
    (ok true)
  )
)

(define-public (grant-consent (provider principal) (record-type (string-ascii 50)) (duration-blocks uint) (purpose (string-ascii 200)))
  (let (
    (patient tx-sender)
    (expires-at (+ stacks-block-height duration-blocks))
    (provider-data (unwrap! (map-get? healthcare-providers { provider: provider }) ERR_NOT_FOUND))
  )
    (asserts! (is-some (map-get? patients { patient: patient })) ERR_INVALID_PATIENT)
    (asserts! (get verified provider-data) ERR_UNAUTHORIZED)
    (asserts! (> duration-blocks u0) ERR_INVALID_DURATION)
    (map-set consent-records
      { patient: patient, provider: provider, record-type: record-type }
      {
        granted-at: stacks-block-height,
        expires-at: expires-at,
        purpose: purpose,
        active: true,
        access-count: u0,
        last-accessed: u0
      }
    )
    (ok true)
  )
)

(define-public (revoke-consent (provider principal) (record-type (string-ascii 50)))
  (let (
    (patient tx-sender)
    (consent-key { patient: patient, provider: provider, record-type: record-type })
    (consent-data (unwrap! (map-get? consent-records consent-key) ERR_NOT_FOUND))
  )
    (map-set consent-records
      consent-key
      (merge consent-data { active: false })
    )
    (ok true)
  )
)

(define-public (access-health-record (patient principal) (record-type (string-ascii 50)) (access-purpose (string-ascii 200)))
  (let (
    (provider tx-sender)
    (consent-key { patient: patient, provider: provider, record-type: record-type })
    (consent-data (unwrap! (map-get? consent-records consent-key) ERR_NOT_FOUND))
    (log-id (var-get next-log-id))
  )
    (asserts! (get active consent-data) ERR_UNAUTHORIZED)
    (asserts! (< stacks-block-height (get expires-at consent-data)) ERR_CONSENT_EXPIRED)
    (map-set consent-records
      consent-key
      (merge consent-data {
        access-count: (+ (get access-count consent-data) u1),
        last-accessed: stacks-block-height
      })
    )
    (map-set access-logs
      { log-id: log-id }
      {
        patient: patient,
        provider: provider,
        record-type: record-type,
        accessed-at: stacks-block-height,
        purpose: access-purpose
      }
    )
    (var-set next-log-id (+ log-id u1))
    (ok log-id)
  )
)

(define-public (extend-consent (provider principal) (record-type (string-ascii 50)) (additional-blocks uint))
  (let (
    (patient tx-sender)
    (consent-key { patient: patient, provider: provider, record-type: record-type })
    (consent-data (unwrap! (map-get? consent-records consent-key) ERR_NOT_FOUND))
  )
    (asserts! (get active consent-data) ERR_UNAUTHORIZED)
    (asserts! (> additional-blocks u0) ERR_INVALID_DURATION)
    (map-set consent-records
      consent-key
      (merge consent-data {
        expires-at: (+ (get expires-at consent-data) additional-blocks)
      })
    )
    (ok true)
  )
)

(define-read-only (get-patient-info (patient principal))
  (map-get? patients { patient: patient })
)

(define-read-only (get-provider-info (provider principal))
  (map-get? healthcare-providers { provider: provider })
)

(define-read-only (get-consent-status (patient principal) (provider principal) (record-type (string-ascii 50)))
  (let ((consent-data (map-get? consent-records { patient: patient, provider: provider, record-type: record-type })))
    (match consent-data
      consent-info
      (some {
        active: (get active consent-info),
        expires-at: (get expires-at consent-info),
        expired: (>= stacks-block-height (get expires-at consent-info)),
        access-count: (get access-count consent-info),
        last-accessed: (get last-accessed consent-info),
        purpose: (get purpose consent-info)
      })
      none
    )
  )
)

(define-read-only (get-patient-consents (patient principal))
  (ok patient)
)

(define-read-only (get-provider-access-rights (provider principal))
  (ok provider)
)

(define-read-only (get-access-log (log-id uint))
  (map-get? access-logs { log-id: log-id })
)

(define-read-only (is-consent-valid (patient principal) (provider principal) (record-type (string-ascii 50)))
  (let ((consent-data (map-get? consent-records { patient: patient, provider: provider, record-type: record-type })))
    (match consent-data
      consent-info
      (and
        (get active consent-info)
        (< stacks-block-height (get expires-at consent-info))
      )
      false
    )
  )
)

(define-read-only (get-contract-info)
  {
    owner: CONTRACT_OWNER,
    current-block: stacks-block-height,
    next-log-id: (var-get next-log-id)
  }
)

(define-map emergency-contacts
  { patient: principal, emergency-contact: principal }
  {
    contact-name: (string-ascii 100),
    relationship: (string-ascii 50),
    authorized-at: uint,
    active: bool,
    last-used: uint,
    usage-count: uint
  }
)

(define-map emergency-access-logs
  { log-id: uint }
  {
    patient: principal,
    emergency-contact: principal,
    provider: principal,
    record-type: (string-ascii 50),
    accessed-at: uint,
    justification: (string-ascii 200)
  }
)

(define-data-var next-emergency-log-id uint u1)

(define-public (add-emergency-contact (emergency-contact principal) (contact-name (string-ascii 100)) (relationship (string-ascii 50)))
  (let ((patient tx-sender))
    (asserts! (is-some (map-get? patients { patient: patient })) ERR_INVALID_PATIENT)
    (asserts! (is-none (map-get? emergency-contacts { patient: patient, emergency-contact: emergency-contact })) ERR_EMERGENCY_CONTACT_EXISTS)
    (map-set emergency-contacts
      { patient: patient, emergency-contact: emergency-contact }
      {
        contact-name: contact-name,
        relationship: relationship,
        authorized-at: stacks-block-height,
        active: true,
        last-used: u0,
        usage-count: u0
      }
    )
    (ok emergency-contact)
  )
)

(define-public (remove-emergency-contact (emergency-contact principal))
  (let (
    (patient tx-sender)
    (contact-key { patient: patient, emergency-contact: emergency-contact })
    (contact-data (unwrap! (map-get? emergency-contacts contact-key) ERR_EMERGENCY_CONTACT_NOT_FOUND))
  )
    (map-set emergency-contacts
      contact-key
      (merge contact-data { active: false })
    )
    (ok true)
  )
)

(define-public (emergency-access-health-record (patient principal) (provider principal) (record-type (string-ascii 50)) (justification (string-ascii 200)))
  (let (
    (emergency-contact tx-sender)
    (contact-key { patient: patient, emergency-contact: emergency-contact })
    (contact-data (unwrap! (map-get? emergency-contacts contact-key) ERR_EMERGENCY_CONTACT_NOT_FOUND))
    (provider-data (unwrap! (map-get? healthcare-providers { provider: provider }) ERR_NOT_FOUND))
    (emergency-log-id (var-get next-emergency-log-id))
  )
    (asserts! (get active contact-data) ERR_EMERGENCY_UNAUTHORIZED)
    (asserts! (get verified provider-data) ERR_UNAUTHORIZED)
    (map-set emergency-contacts
      contact-key
      (merge contact-data {
        last-used: stacks-block-height,
        usage-count: (+ (get usage-count contact-data) u1)
      })
    )
    (map-set emergency-access-logs
      { log-id: emergency-log-id }
      {
        patient: patient,
        emergency-contact: emergency-contact,
        provider: provider,
        record-type: record-type,
        accessed-at: stacks-block-height,
        justification: justification
      }
    )
    (var-set next-emergency-log-id (+ emergency-log-id u1))
    (ok emergency-log-id)
  )
)

(define-read-only (get-emergency-contact-info (patient principal) (emergency-contact principal))
  (map-get? emergency-contacts { patient: patient, emergency-contact: emergency-contact })
)

(define-read-only (get-emergency-access-log (log-id uint))
  (map-get? emergency-access-logs { log-id: log-id })
)

(define-read-only (is-emergency-contact-active (patient principal) (emergency-contact principal))
  (let ((contact-data (map-get? emergency-contacts { patient: patient, emergency-contact: emergency-contact })))
    (match contact-data
      contact-info (get active contact-info)
      false
    )
  )
)


(define-map consent-templates
  { patient: principal, template-id: uint }
  {
    template-name: (string-ascii 100),
    record-type: (string-ascii 50),
    default-duration: uint,
    default-purpose: (string-ascii 200),
    created-at: uint,
    active: bool,
    usage-count: uint
  }
)

(define-data-var next-template-id uint u1)

(define-public (create-consent-template 
  (template-name (string-ascii 100)) 
  (record-type (string-ascii 50)) 
  (default-duration uint) 
  (default-purpose (string-ascii 200)))
  (let (
    (patient tx-sender)
    (template-id (var-get next-template-id))
  )
    (asserts! (is-some (map-get? patients { patient: patient })) ERR_INVALID_PATIENT)
    (asserts! (> default-duration u0) ERR_INVALID_DURATION)
    (map-set consent-templates
      { patient: patient, template-id: template-id }
      {
        template-name: template-name,
        record-type: record-type,
        default-duration: default-duration,
        default-purpose: default-purpose,
        created-at: stacks-block-height,
        active: true,
        usage-count: u0
      }
    )
    (var-set next-template-id (+ template-id u1))
    (ok template-id)
  )
)

(define-public (apply-consent-template (template-id uint) (provider principal))
  (let (
    (patient tx-sender)
    (template-key { patient: patient, template-id: template-id })
    (template-data (unwrap! (map-get? consent-templates template-key) ERR_TEMPLATE_NOT_FOUND))
    (provider-data (unwrap! (map-get? healthcare-providers { provider: provider }) ERR_NOT_FOUND))
  )
    (asserts! (get active template-data) ERR_INVALID_TEMPLATE)
    (asserts! (get verified provider-data) ERR_UNAUTHORIZED)
    (map-set consent-records
      { patient: patient, provider: provider, record-type: (get record-type template-data) }
      {
        granted-at: stacks-block-height,
        expires-at: (+ stacks-block-height (get default-duration template-data)),
        purpose: (get default-purpose template-data),
        active: true,
        access-count: u0,
        last-accessed: u0
      }
    )
    (map-set consent-templates
      template-key
      (merge template-data { usage-count: (+ (get usage-count template-data) u1) })
    )
    (ok true)
  )
)

(define-public (deactivate-consent-template (template-id uint))
  (let (
    (patient tx-sender)
    (template-key { patient: patient, template-id: template-id })
    (template-data (unwrap! (map-get? consent-templates template-key) ERR_TEMPLATE_NOT_FOUND))
  )
    (map-set consent-templates
      template-key
      (merge template-data { active: false })
    )
    (ok true)
  )
)

(define-read-only (get-consent-template (patient principal) (template-id uint))
  (map-get? consent-templates { patient: patient, template-id: template-id })
)


(define-map usage-analytics
  { provider: principal, record-type: (string-ascii 50) }
  {
    total-accesses: uint,
    unique-patients: uint,
    last-updated: uint,
    access-frequency-score: uint
  }
)

(define-map patient-usage-summary
  { patient: principal }
  {
    total-consents-granted: uint,
    total-data-accesses: uint,
    active-consents: uint,
    providers-count: uint,
    last-activity: uint
  }
)

(define-public (update-usage-analytics (patient principal) (provider principal) (record-type (string-ascii 50)))
  (let (
    (analytics-key { provider: provider, record-type: record-type })
    (current-analytics (default-to 
      { total-accesses: u0, unique-patients: u0, last-updated: u0, access-frequency-score: u0 }
      (map-get? usage-analytics analytics-key)))
    (patient-summary-key { patient: patient })
    (current-summary (default-to 
      { total-consents-granted: u0, total-data-accesses: u0, active-consents: u0, providers-count: u0, last-activity: u0 }
      (map-get? patient-usage-summary patient-summary-key)))
    (blocks-since-last (- stacks-block-height (get last-updated current-analytics)))
    (frequency-score (if (> blocks-since-last u0) (/ u1440 blocks-since-last) u1440))
  )
    (map-set usage-analytics
      analytics-key
      {
        total-accesses: (+ (get total-accesses current-analytics) u1),
        unique-patients: (get unique-patients current-analytics),
        last-updated: stacks-block-height,
        access-frequency-score: frequency-score
      }
    )
    (map-set patient-usage-summary
      patient-summary-key
      {
        total-consents-granted: (get total-consents-granted current-summary),
        total-data-accesses: (+ (get total-data-accesses current-summary) u1),
        active-consents: (get active-consents current-summary),
        providers-count: (get providers-count current-summary),
        last-activity: stacks-block-height
      }
    )
    (ok true)
  )
)

(define-read-only (get-provider-usage-stats (provider principal) (record-type (string-ascii 50)))
  (let ((analytics (map-get? usage-analytics { provider: provider, record-type: record-type })))
    (match analytics
      stats (if (>= (get total-accesses stats) u5) (some stats) none)
      none
    )
  )
)

(define-read-only (get-patient-data-usage-summary (patient principal))
  (map-get? patient-usage-summary { patient: patient })
)

(define-read-only (get-system-usage-metrics)
  {
    total-registered-patients: u0,
    total-verified-providers: u0,
    avg-consent-duration: u1440,
    data-access-trend: "stable"
  }
)


(define-map delegations
  { patient: principal, delegate: principal }
  {
    delegate-name: (string-ascii 100),
    authorized-at: uint,
    expires-at: uint,
    can-grant: bool,
    can-revoke: bool,
    can-extend: bool,
    active: bool,
    actions-taken: uint
  }
)

(define-map delegation-action-logs
  { log-id: uint }
  {
    patient: principal,
    delegate: principal,
    action-type: (string-ascii 20),
    target-provider: principal,
    record-type: (string-ascii 50),
    performed-at: uint
  }
)

(define-data-var next-delegation-log-id uint u1)

(define-public (create-delegation (delegate principal) (delegate-name (string-ascii 100)) (duration-blocks uint) (can-grant bool) (can-revoke bool) (can-extend bool))
  (let (
    (patient tx-sender)
    (expires-at (+ stacks-block-height duration-blocks))
  )
    (asserts! (is-some (map-get? patients { patient: patient })) ERR_INVALID_PATIENT)
    (asserts! (is-none (map-get? delegations { patient: patient, delegate: delegate })) ERR_DELEGATION_EXISTS)
    (asserts! (> duration-blocks u0) ERR_INVALID_DURATION)
    (map-set delegations
      { patient: patient, delegate: delegate }
      {
        delegate-name: delegate-name,
        authorized-at: stacks-block-height,
        expires-at: expires-at,
        can-grant: can-grant,
        can-revoke: can-revoke,
        can-extend: can-extend,
        active: true,
        actions-taken: u0
      }
    )
    (ok delegate)
  )
)

(define-public (revoke-delegation (delegate principal))
  (let (
    (patient tx-sender)
    (delegation-key { patient: patient, delegate: delegate })
    (delegation-data (unwrap! (map-get? delegations delegation-key) ERR_DELEGATION_NOT_FOUND))
  )
    (map-set delegations delegation-key (merge delegation-data { active: false }))
    (ok true)
  )
)

(define-public (delegated-grant-consent (patient principal) (provider principal) (record-type (string-ascii 50)) (duration-blocks uint) (purpose (string-ascii 200)))
  (let (
    (delegate tx-sender)
    (delegation-key { patient: patient, delegate: delegate })
    (delegation-data (unwrap! (map-get? delegations delegation-key) ERR_DELEGATION_NOT_FOUND))
    (expires-at (+ stacks-block-height duration-blocks))
    (provider-data (unwrap! (map-get? healthcare-providers { provider: provider }) ERR_NOT_FOUND))
    (delegation-log-id (var-get next-delegation-log-id))
  )
    (asserts! (get active delegation-data) ERR_NOT_DELEGATE)
    (asserts! (< stacks-block-height (get expires-at delegation-data)) ERR_DELEGATION_EXPIRED)
    (asserts! (get can-grant delegation-data) ERR_UNAUTHORIZED)
    (asserts! (get verified provider-data) ERR_UNAUTHORIZED)
    (asserts! (> duration-blocks u0) ERR_INVALID_DURATION)
    (map-set consent-records
      { patient: patient, provider: provider, record-type: record-type }
      {
        granted-at: stacks-block-height,
        expires-at: expires-at,
        purpose: purpose,
        active: true,
        access-count: u0,
        last-accessed: u0
      }
    )
    (map-set delegations delegation-key (merge delegation-data { actions-taken: (+ (get actions-taken delegation-data) u1) }))
    (map-set delegation-action-logs
      { log-id: delegation-log-id }
      {
        patient: patient,
        delegate: delegate,
        action-type: "grant",
        target-provider: provider,
        record-type: record-type,
        performed-at: stacks-block-height
      }
    )
    (var-set next-delegation-log-id (+ delegation-log-id u1))
    (ok true)
  )
)

(define-read-only (get-delegation-info (patient principal) (delegate principal))
  (map-get? delegations { patient: patient, delegate: delegate })
)

(define-read-only (get-delegation-action-log (log-id uint))
  (map-get? delegation-action-logs { log-id: log-id })
)

(define-read-only (is-active-delegate (patient principal) (delegate principal))
  (let ((delegation-data (map-get? delegations { patient: patient, delegate: delegate })))
    (match delegation-data
      delegation-info (and (get active delegation-info) (< stacks-block-height (get expires-at delegation-info)))
      false
    )
  )
)

(define-map auto-renewal-settings
  { patient: principal, provider: principal, record-type: (string-ascii 50) }
  {
    enabled: bool,
    renewal-duration: uint,
    max-renewals: uint,
    renewals-used: uint,
    threshold-blocks: uint,
    last-renewed-at: uint,
    configured-at: uint
  }
)

(define-map expiration-notifications
  { provider: principal, patient: principal, record-type: (string-ascii 50) }
  {
    subscribed: bool,
    notification-threshold: uint,
    subscribed-at: uint,
    last-notified: uint
  }
)

(define-public (configure-auto-renewal 
  (provider principal) 
  (record-type (string-ascii 50)) 
  (renewal-duration uint) 
  (max-renewals uint) 
  (threshold-blocks uint))
  (let (
    (patient tx-sender)
    (renewal-key { patient: patient, provider: provider, record-type: record-type })
  )
    (asserts! (is-some (map-get? consent-records { patient: patient, provider: provider, record-type: record-type })) ERR_NOT_FOUND)
    (asserts! (> renewal-duration u0) ERR_INVALID_DURATION)
    (asserts! (> max-renewals u0) ERR_INVALID_DURATION)
    (map-set auto-renewal-settings
      renewal-key
      {
        enabled: true,
        renewal-duration: renewal-duration,
        max-renewals: max-renewals,
        renewals-used: u0,
        threshold-blocks: threshold-blocks,
        last-renewed-at: u0,
        configured-at: stacks-block-height
      }
    )
    (ok true)
  )
)

(define-public (execute-auto-renewal (patient principal) (provider principal) (record-type (string-ascii 50)))
  (let (
    (renewal-key { patient: patient, provider: provider, record-type: record-type })
    (renewal-settings (unwrap! (map-get? auto-renewal-settings renewal-key) ERR_AUTO_RENEWAL_NOT_ENABLED))
    (consent-key { patient: patient, provider: provider, record-type: record-type })
    (consent-data (unwrap! (map-get? consent-records consent-key) ERR_NOT_FOUND))
    (blocks-until-expiration (- (get expires-at consent-data) stacks-block-height))
  )
    (asserts! (get enabled renewal-settings) ERR_AUTO_RENEWAL_NOT_ENABLED)
    (asserts! (< (get renewals-used renewal-settings) (get max-renewals renewal-settings)) ERR_RENEWAL_LIMIT_REACHED)
    (asserts! (<= blocks-until-expiration (get threshold-blocks renewal-settings)) ERR_TOO_EARLY_TO_RENEW)
    (asserts! (get active consent-data) ERR_UNAUTHORIZED)
    (map-set consent-records
      consent-key
      (merge consent-data {
        expires-at: (+ (get expires-at consent-data) (get renewal-duration renewal-settings))
      })
    )
    (map-set auto-renewal-settings
      renewal-key
      (merge renewal-settings {
        renewals-used: (+ (get renewals-used renewal-settings) u1),
        last-renewed-at: stacks-block-height
      })
    )
    (ok true)
  )
)

(define-public (disable-auto-renewal (provider principal) (record-type (string-ascii 50)))
  (let (
    (patient tx-sender)
    (renewal-key { patient: patient, provider: provider, record-type: record-type })
    (renewal-settings (unwrap! (map-get? auto-renewal-settings renewal-key) ERR_AUTO_RENEWAL_NOT_ENABLED))
  )
    (map-set auto-renewal-settings
      renewal-key
      (merge renewal-settings { enabled: false })
    )
    (ok true)
  )
)

(define-public (subscribe-expiration-notification (patient principal) (record-type (string-ascii 50)) (notification-threshold uint))
  (let (
    (provider tx-sender)
    (notification-key { provider: provider, patient: patient, record-type: record-type })
  )
    (asserts! (is-some (map-get? consent-records { patient: patient, provider: provider, record-type: record-type })) ERR_NOT_FOUND)
    (map-set expiration-notifications
      notification-key
      {
        subscribed: true,
        notification-threshold: notification-threshold,
        subscribed-at: stacks-block-height,
        last-notified: u0
      }
    )
    (ok true)
  )
)

(define-read-only (check-renewal-eligibility (patient principal) (provider principal) (record-type (string-ascii 50)))
  (let (
    (renewal-settings (map-get? auto-renewal-settings { patient: patient, provider: provider, record-type: record-type }))
    (consent-data (map-get? consent-records { patient: patient, provider: provider, record-type: record-type }))
  )
    (match renewal-settings
      settings
      (match consent-data
        consent
        (let ((blocks-until-expiration (- (get expires-at consent) stacks-block-height)))
          (some {
            eligible: (and 
              (get enabled settings)
              (< (get renewals-used settings) (get max-renewals settings))
              (<= blocks-until-expiration (get threshold-blocks settings))
              (get active consent)
            ),
            blocks-remaining: blocks-until-expiration,
            renewals-remaining: (- (get max-renewals settings) (get renewals-used settings))
          })
        )
        none
      )
      none
    )
  )
)

(define-read-only (get-auto-renewal-settings (patient principal) (provider principal) (record-type (string-ascii 50)))
  (map-get? auto-renewal-settings { patient: patient, provider: provider, record-type: record-type })
)

(define-read-only (get-notification-subscription (provider principal) (patient principal) (record-type (string-ascii 50)))
  (map-get? expiration-notifications { provider: provider, patient: patient, record-type: record-type })
)