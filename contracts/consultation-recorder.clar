;; Title: consultation-recorder
;; Summary: Secure telemedicine platform with encrypted consultations and integrated health record management
;; Version: 1.0.0

;; Constants for error handling
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PATIENT-NOT-FOUND (err u101))
(define-constant ERR-PROVIDER-NOT-FOUND (err u102))
(define-constant ERR-CONSULTATION-NOT-FOUND (err u103))
(define-constant ERR-INVALID-CONSENT (err u104))
(define-constant ERR-PROVIDER-NOT-LICENSED (err u105))
(define-constant ERR-RECORD-ALREADY-EXISTS (err u106))
(define-constant ERR-INVALID-ACCESS-LEVEL (err u107))
(define-constant ERR-PRESCRIPTION-INVALID (err u108))
(define-constant ERR-INSURANCE-NOT-VERIFIED (err u109))
(define-constant ERR-CONSULTATION-EXPIRED (err u110))

;; Contract owner and system administrators
(define-constant CONTRACT-OWNER tx-sender)
(define-constant HIPAA-COMPLIANCE-REQUIRED true)

;; Consultation types
(define-constant CONSULTATION-GENERAL u1)
(define-constant CONSULTATION-SPECIALIST u2)
(define-constant CONSULTATION-EMERGENCY u3)
(define-constant CONSULTATION-MENTAL-HEALTH u4)
(define-constant CONSULTATION-PRESCRIPTION-REFILL u5)
(define-constant CONSULTATION-FOLLOW-UP u6)

;; Provider types
(define-constant PROVIDER-PHYSICIAN u1)
(define-constant PROVIDER-NURSE-PRACTITIONER u2)
(define-constant PROVIDER-PHYSICIAN-ASSISTANT u3)
(define-constant PROVIDER-THERAPIST u4)
(define-constant PROVIDER-PSYCHIATRIST u5)
(define-constant PROVIDER-SPECIALIST u6)

;; Access levels for medical records
(define-constant ACCESS-PATIENT-FULL u1)
(define-constant ACCESS-PROVIDER-AUTHORIZED u2)
(define-constant ACCESS-EMERGENCY u3)
(define-constant ACCESS-INSURANCE-LIMITED u4)
(define-constant ACCESS-RESEARCH-ANONYMIZED u5)

;; Data maps for patient management
(define-map patients
  { patient-id: principal }
  {
    first-name: (string-ascii 50),
    last-name: (string-ascii 50),
    date-of-birth: uint,
    gender: (string-ascii 10),
    phone: (string-ascii 20),
    email: (string-ascii 100),
    emergency-contact: (string-ascii 200),
    insurance-provider: (string-ascii 100),
    insurance-id: (string-ascii 50),
    consent-for-telehealth: bool,
    privacy-preferences: uint,
    created-at: uint,
    last-updated: uint
  }
)

;; Healthcare provider credentials and information
(define-map providers
  { provider-id: principal }
  {
    first-name: (string-ascii 50),
    last-name: (string-ascii 50),
    provider-type: uint,
    license-number: (string-ascii 50),
    license-state: (string-ascii 2),
    license-expiry: uint,
    specialty: (string-ascii 100),
    institution: (string-ascii 200),
    phone: (string-ascii 20),
    email: (string-ascii 100),
    is-verified: bool,
    verification-date: uint,
    malpractice-insurance: bool,
    rating: uint,
    total-consultations: uint,
    created-at: uint
  }
)

;; Consultation records with encryption and consent tracking
(define-map consultations
  { consultation-id: uint }
  {
    patient-id: principal,
    provider-id: principal,
    consultation-type: uint,
    start-time: uint,
    duration: uint,
    consultation-notes-hash: (string-ascii 64), ;; Encrypted notes hash
    diagnosis-codes: (string-ascii 200),
    treatment-plan-hash: (string-ascii 64),
    prescription-issued: bool,
    prescription-details-hash: (string-ascii 64),
    follow-up-required: bool,
    follow-up-date: uint,
    patient-consent-verified: bool,
    insurance-claim-submitted: bool,
    consultation-fee: uint,
    status: (string-ascii 20),
    created-at: uint,
    last-modified: uint
  }
)

;; Medical prescriptions with pharmacy integration
(define-map prescriptions
  { prescription-id: uint }
  {
    consultation-id: uint,
    patient-id: principal,
    provider-id: principal,
    medication-name: (string-ascii 100),
    dosage: (string-ascii 50),
    frequency: (string-ascii 50),
    duration: (string-ascii 50),
    quantity: uint,
    refills-allowed: uint,
    pharmacy-id: (string-ascii 100),
    prescription-date: uint,
    expiry-date: uint,
    is-filled: bool,
    filled-date: uint,
    controlled-substance: bool,
    created-at: uint
  }
)

;; Patient health records with access control
(define-map health-records
  { patient-id: principal, record-type: (string-ascii 50) }
  {
    record-data-hash: (string-ascii 64),
    provider-id: principal,
    record-date: uint,
    access-level: uint,
    encryption-key-hash: (string-ascii 64),
    last-accessed: uint,
    access-count: uint,
    is-active: bool
  }
)

;; Insurance verification and claims
(define-map insurance-claims
  { claim-id: uint }
  {
    consultation-id: uint,
    patient-id: principal,
    provider-id: principal,
    insurance-provider: (string-ascii 100),
    claim-amount: uint,
    claim-status: (string-ascii 20),
    submission-date: uint,
    processing-date: uint,
    approval-date: uint,
    payment-amount: uint,
    denial-reason: (string-ascii 200)
  }
)

;; Access logs for compliance and audit trails
(define-map access-logs
  { log-id: uint }
  {
    accessor-id: principal,
    patient-id: principal,
    access-type: (string-ascii 50),
    record-accessed: (string-ascii 100),
    access-reason: (string-ascii 200),
    access-time: uint,
    ip-address-hash: (string-ascii 64),
    access-granted: bool
  }
)

;; Counters for unique identifiers
(define-data-var consultation-counter uint u0)
(define-data-var prescription-counter uint u0)
(define-data-var claim-counter uint u0)
(define-data-var log-counter uint u0)

;; Patient registration and management
(define-public (register-patient
  (first-name (string-ascii 50))
  (last-name (string-ascii 50))
  (date-of-birth uint)
  (gender (string-ascii 10))
  (phone (string-ascii 20))
  (email (string-ascii 100))
  (emergency-contact (string-ascii 200))
  (insurance-provider (string-ascii 100))
  (insurance-id (string-ascii 50))
)
  (begin
    (asserts! (is-none (map-get? patients { patient-id: tx-sender })) ERR-RECORD-ALREADY-EXISTS)
    
    (ok (map-set patients
      { patient-id: tx-sender }
      {
        first-name: first-name,
        last-name: last-name,
        date-of-birth: date-of-birth,
        gender: gender,
        phone: phone,
        email: email,
        emergency-contact: emergency-contact,
        insurance-provider: insurance-provider,
        insurance-id: insurance-id,
        consent-for-telehealth: true,
        privacy-preferences: ACCESS-PATIENT-FULL,
        created-at: stacks-block-height,
        last-updated: stacks-block-height
      }
    ))
  )
)

;; Provider registration and credential verification
(define-public (register-provider
  (first-name (string-ascii 50))
  (last-name (string-ascii 50))
  (provider-type uint)
  (license-number (string-ascii 50))
  (license-state (string-ascii 2))
  (license-expiry uint)
  (specialty (string-ascii 100))
  (institution (string-ascii 200))
  (phone (string-ascii 20))
  (email (string-ascii 100))
)
  (begin
    (asserts! (is-none (map-get? providers { provider-id: tx-sender })) ERR-RECORD-ALREADY-EXISTS)
    (asserts! (> license-expiry stacks-block-height) ERR-PROVIDER-NOT-LICENSED)
    
    (ok (map-set providers
      { provider-id: tx-sender }
      {
        first-name: first-name,
        last-name: last-name,
        provider-type: provider-type,
        license-number: license-number,
        license-state: license-state,
        license-expiry: license-expiry,
        specialty: specialty,
        institution: institution,
        phone: phone,
        email: email,
        is-verified: false, ;; Requires admin verification
        verification-date: u0,
        malpractice-insurance: false, ;; Requires verification
        rating: u0,
        total-consultations: u0,
        created-at: stacks-block-height
      }
    ))
  )
)

;; Core consultation recording function
(define-public (record-consultation
  (patient-id principal)
  (consultation-type uint)
  (duration uint)
  (consultation-notes-hash (string-ascii 64))
  (diagnosis-codes (string-ascii 200))
  (treatment-plan-hash (string-ascii 64))
  (prescription-issued bool)
  (prescription-details-hash (string-ascii 64))
  (follow-up-required bool)
  (follow-up-date uint)
  (consultation-fee uint)
)
  (let
    (
      (consultation-id (+ (var-get consultation-counter) u1))
      (patient-data (unwrap! (map-get? patients { patient-id: patient-id }) ERR-PATIENT-NOT-FOUND))
      (provider-data (unwrap! (map-get? providers { provider-id: tx-sender }) ERR-PROVIDER-NOT-FOUND))
    )
    (begin
      ;; Verify provider is licensed and verified
      (asserts! (get is-verified provider-data) ERR-PROVIDER-NOT-LICENSED)
      (asserts! (> (get license-expiry provider-data) stacks-block-height) ERR-PROVIDER-NOT-LICENSED)
      ;; Verify patient consent for telehealth
      (asserts! (get consent-for-telehealth patient-data) ERR-INVALID-CONSENT)
      ;; Validate consultation type
      (asserts! (is-valid-consultation-type consultation-type) ERR-CONSULTATION-NOT-FOUND)
      
      ;; Create consultation record
      (map-set consultations
        { consultation-id: consultation-id }
        {
          patient-id: patient-id,
          provider-id: tx-sender,
          consultation-type: consultation-type,
          start-time: stacks-block-height,
          duration: duration,
          consultation-notes-hash: consultation-notes-hash,
          diagnosis-codes: diagnosis-codes,
          treatment-plan-hash: treatment-plan-hash,
          prescription-issued: prescription-issued,
          prescription-details-hash: prescription-details-hash,
          follow-up-required: follow-up-required,
          follow-up-date: follow-up-date,
          patient-consent-verified: true,
          insurance-claim-submitted: false,
          consultation-fee: consultation-fee,
          status: "completed",
          created-at: stacks-block-height,
          last-modified: stacks-block-height
        }
      )
      
      ;; Update provider consultation count
      (update-provider-stats tx-sender)
      
      ;; Log access for compliance
      (log-record-access tx-sender patient-id "consultation-record" "medical-consultation")
      
      ;; Increment consultation counter
      (var-set consultation-counter consultation-id)
      
      (ok consultation-id)
    )
  )
)

;; Prescription management
(define-public (issue-prescription
  (consultation-id uint)
  (medication-name (string-ascii 100))
  (dosage (string-ascii 50))
  (frequency (string-ascii 50))
  (duration (string-ascii 50))
  (quantity uint)
  (refills-allowed uint)
  (pharmacy-id (string-ascii 100))
  (expiry-date uint)
  (controlled-substance bool)
)
  (let
    (
      (prescription-id (+ (var-get prescription-counter) u1))
      (consultation-data (unwrap! (map-get? consultations { consultation-id: consultation-id }) ERR-CONSULTATION-NOT-FOUND))
    )
    (begin
      ;; Verify provider is authorized for this consultation
      (asserts! (is-eq (get provider-id consultation-data) tx-sender) ERR-NOT-AUTHORIZED)
      ;; Verify prescription was indicated in consultation
      (asserts! (get prescription-issued consultation-data) ERR-PRESCRIPTION-INVALID)
      
      ;; Create prescription record
      (map-set prescriptions
        { prescription-id: prescription-id }
        {
          consultation-id: consultation-id,
          patient-id: (get patient-id consultation-data),
          provider-id: tx-sender,
          medication-name: medication-name,
          dosage: dosage,
          frequency: frequency,
          duration: duration,
          quantity: quantity,
          refills-allowed: refills-allowed,
          pharmacy-id: pharmacy-id,
          prescription-date: stacks-block-height,
          expiry-date: expiry-date,
          is-filled: false,
          filled-date: u0,
          controlled-substance: controlled-substance,
          created-at: stacks-block-height
        }
      )
      
      ;; Log prescription issuance
      (log-record-access tx-sender (get patient-id consultation-data) "prescription-issue" "medication-prescription")
      
      (var-set prescription-counter prescription-id)
      (ok prescription-id)
    )
  )
)

;; Helper functions
(define-private (is-valid-consultation-type (consultation-type uint))
  (or
    (is-eq consultation-type CONSULTATION-GENERAL)
    (is-eq consultation-type CONSULTATION-SPECIALIST)
    (is-eq consultation-type CONSULTATION-EMERGENCY)
    (is-eq consultation-type CONSULTATION-MENTAL-HEALTH)
    (is-eq consultation-type CONSULTATION-PRESCRIPTION-REFILL)
    (is-eq consultation-type CONSULTATION-FOLLOW-UP)
  )
)

(define-private (update-provider-stats (provider-id principal))
  (match (map-get? providers { provider-id: provider-id })
    provider-data
    (map-set providers
      { provider-id: provider-id }
      (merge provider-data { total-consultations: (+ (get total-consultations provider-data) u1) })
    )
    false
  )
)

(define-private (log-record-access (accessor-id principal) (patient-id principal) (access-type (string-ascii 50)) (access-reason (string-ascii 200)))
  (let
    (
      (log-id (+ (var-get log-counter) u1))
    )
    (begin
      (map-set access-logs
        { log-id: log-id }
        {
          accessor-id: accessor-id,
          patient-id: patient-id,
          access-type: access-type,
          record-accessed: "consultation-system",
          access-reason: access-reason,
          access-time: stacks-block-height,
          ip-address-hash: "encrypted-ip-hash",
          access-granted: true
        }
      )
      (var-set log-counter log-id)
      true
    )
  )
)

;; Administrative functions
(define-public (verify-provider (provider-id principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (match (map-get? providers { provider-id: provider-id })
      provider-data
      (ok (map-set providers
        { provider-id: provider-id }
        (merge provider-data {
          is-verified: true,
          verification-date: stacks-block-height,
          malpractice-insurance: true
        })
      ))
      ERR-PROVIDER-NOT-FOUND
    )
  )
)

;; Read-only functions
(define-read-only (get-patient (patient-id principal))
  (map-get? patients { patient-id: patient-id })
)

(define-read-only (get-provider (provider-id principal))
  (map-get? providers { provider-id: provider-id })
)

(define-read-only (get-consultation (consultation-id uint))
  (map-get? consultations { consultation-id: consultation-id })
)

(define-read-only (get-prescription (prescription-id uint))
  (map-get? prescriptions { prescription-id: prescription-id })
)

(define-read-only (get-patient-records (patient-id principal) (record-type (string-ascii 50)))
  (map-get? health-records { patient-id: patient-id, record-type: record-type })
)

(define-read-only (is-provider-verified (provider-id principal))
  (match (map-get? providers { provider-id: provider-id })
    provider-data (get is-verified provider-data)
    false
  )
)

(define-read-only (get-consultation-count)
  (var-get consultation-counter)
)

(define-read-only (get-prescription-count)
  (var-get prescription-counter)
)
