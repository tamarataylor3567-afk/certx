;; CertX - Blockchain Certificate Verification System
;; A tamper-proof academic credential management system

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-unauthorized (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-institution-not-found (err u103))
(define-constant err-institution-not-authorized (err u104))
(define-constant err-already-revoked (err u105))
(define-constant err-invalid-data (err u106))
(define-constant err-not-issuer (err u107))

;; Data Variables
(define-data-var certificate-nonce uint u0)
(define-data-var institution-nonce uint u0)

;; Data Maps

;; Certificate storage with comprehensive metadata
(define-map certificates
  { certificate-id: uint }
  {
    student-address: principal,
    student-id: uint,
    degree-type: (string-ascii 100),
    major: (string-ascii 100),
    institution-name: (string-ascii 200),
    issuer: principal,
    issue-date: uint,
    graduation-date: uint,
    gpa: (optional uint),
    honors: (optional (string-ascii 50)),
    certificate-hash: (string-ascii 64),
    metadata: (string-ascii 500)
  }
)

;; Track certificate status (active or revoked)
(define-map certificate-status
  { certificate-id: uint }
  {
    is-active: bool,
    revoked-date: (optional uint),
    revoked-by: (optional principal),
    revocation-reason: (optional (string-ascii 200))
  }
)

;; Institution registry
(define-map institutions
  { institution-id: uint }
  {
    institution-address: principal,
    institution-name: (string-ascii 200),
    institution-code: (string-ascii 20),
    authorized: bool,
    registration-date: uint,
    country: (string-ascii 50),
    website: (string-ascii 100)
  }
)

;; Map institution address to ID for quick lookups
(define-map institution-address-to-id
  { institution-address: principal }
  { institution-id: uint }
)

;; Track certificates by student for easy lookup
(define-map student-certificates
  { student-address: principal, index: uint }
  { certificate-id: uint }
)

;; Count of certificates per student
(define-map student-certificate-count
  { student-address: principal }
  { count: uint }
)

;; Track certificates by institution
(define-map institution-issued-certificates
  { institution-id: uint, index: uint }
  { certificate-id: uint }
)

;; Count of certificates per institution
(define-map institution-certificate-count
  { institution-id: uint }
  { count: uint }
)

;; Private Functions

;; Check if caller is contract owner
(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

;; Check if institution is authorized
(define-private (is-institution-authorized (institution-address principal))
  (match (map-get? institution-address-to-id { institution-address: institution-address })
    institution-data
      (match (map-get? institutions { institution-id: (get institution-id institution-data) })
        institution-info (get authorized institution-info)
        false
      )
    false
  )
)

;; Get institution ID from address
(define-private (get-institution-id-by-address (institution-address principal))
  (match (map-get? institution-address-to-id { institution-address: institution-address })
    institution-data (some (get institution-id institution-data))
    none
  )
)

;; Increment student certificate count
(define-private (increment-student-cert-count (student-address principal))
  (let
    (
      (current-count (default-to u0 (get count (map-get? student-certificate-count { student-address: student-address }))))
    )
    (map-set student-certificate-count
      { student-address: student-address }
      { count: (+ current-count u1) }
    )
    current-count
  )
)

;; Increment institution certificate count
(define-private (increment-institution-cert-count (institution-id uint))
  (let
    (
      (current-count (default-to u0 (get count (map-get? institution-certificate-count { institution-id: institution-id }))))
    )
    (map-set institution-certificate-count
      { institution-id: institution-id }
      { count: (+ current-count u1) }
    )
    current-count
  )
)

;; Validate certificate data
(define-private (is-valid-certificate-data 
  (student-id uint)
  (degree-type (string-ascii 100))
  (major (string-ascii 100))
  (institution-name (string-ascii 200))
  (graduation-date uint))
  (and
    (> student-id u0)
    (> (len degree-type) u0)
    (> (len major) u0)
    (> (len institution-name) u0)
    (> graduation-date u0)
  )
)

;; Public Functions

;; Add a new authorized institution
(define-public (add-institution 
  (institution-address principal)
  (institution-name (string-ascii 200))
  (institution-code (string-ascii 20))
  (country (string-ascii 50))
  (website (string-ascii 100)))
  (begin
    (asserts! (is-contract-owner) err-unauthorized)
    (asserts! (is-none (map-get? institution-address-to-id { institution-address: institution-address })) err-already-exists)
    
    (let
      (
        (new-institution-id (+ (var-get institution-nonce) u1))
      )
      (map-set institutions
        { institution-id: new-institution-id }
        {
          institution-address: institution-address,
          institution-name: institution-name,
          institution-code: institution-code,
          authorized: true,
          registration-date: stacks-block-height,
          country: country,
          website: website
        }
      )
      (map-set institution-address-to-id
        { institution-address: institution-address }
        { institution-id: new-institution-id }
      )
      (var-set institution-nonce new-institution-id)
      (ok new-institution-id)
    )
  )
)

;; Remove institution authorization
(define-public (remove-institution (institution-address principal))
  (begin
    (asserts! (is-contract-owner) err-unauthorized)
    
    (match (get-institution-id-by-address institution-address)
      institution-id
        (begin
          (match (map-get? institutions { institution-id: institution-id })
            institution-data
              (begin
                (map-set institutions
                  { institution-id: institution-id }
                  (merge institution-data { authorized: false })
                )
                (ok true)
              )
            err-institution-not-found
          )
        )
      err-institution-not-found
    )
  )
)

;; Issue a new certificate
(define-public (issue-certificate
  (student-address principal)
  (student-id uint)
  (degree-type (string-ascii 100))
  (major (string-ascii 100))
  (institution-name (string-ascii 200))
  (graduation-date uint)
  (gpa (optional uint))
  (honors (optional (string-ascii 50)))
  (certificate-hash (string-ascii 64))
  (metadata (string-ascii 500)))
  (begin
    (asserts! (is-institution-authorized tx-sender) err-institution-not-authorized)
    (asserts! (is-valid-certificate-data student-id degree-type major institution-name graduation-date) err-invalid-data)
    
    (let
      (
        (new-cert-id (+ (var-get certificate-nonce) u1))
        (student-index (increment-student-cert-count student-address))
        (institution-id (unwrap! (get-institution-id-by-address tx-sender) err-institution-not-found))
        (institution-index (increment-institution-cert-count institution-id))
      )
      ;; Store certificate
      (map-set certificates
        { certificate-id: new-cert-id }
        {
          student-address: student-address,
          student-id: student-id,
          degree-type: degree-type,
          major: major,
          institution-name: institution-name,
          issuer: tx-sender,
          issue-date: stacks-block-height,
          graduation-date: graduation-date,
          gpa: gpa,
          honors: honors,
          certificate-hash: certificate-hash,
          metadata: metadata
        }
      )
      
      ;; Set certificate as active
      (map-set certificate-status
        { certificate-id: new-cert-id }
        {
          is-active: true,
          revoked-date: none,
          revoked-by: none,
          revocation-reason: none
        }
      )
      
      ;; Index by student
      (map-set student-certificates
        { student-address: student-address, index: student-index }
        { certificate-id: new-cert-id }
      )
      
      ;; Index by institution
      (map-set institution-issued-certificates
        { institution-id: institution-id, index: institution-index }
        { certificate-id: new-cert-id }
      )
      
      (var-set certificate-nonce new-cert-id)
      (ok new-cert-id)
    )
  )
)

;; Revoke a certificate
(define-public (revoke-certificate 
  (certificate-id uint)
  (revocation-reason (string-ascii 200)))
  (begin
    (match (map-get? certificates { certificate-id: certificate-id })
      certificate-data
        (begin
          (asserts! (is-eq tx-sender (get issuer certificate-data)) err-not-issuer)
          
          (match (map-get? certificate-status { certificate-id: certificate-id })
            status-data
              (begin
                (asserts! (get is-active status-data) err-already-revoked)
                
                (map-set certificate-status
                  { certificate-id: certificate-id }
                  {
                    is-active: false,
                    revoked-date: (some stacks-block-height),
                    revoked-by: (some tx-sender),
                    revocation-reason: (some revocation-reason)
                  }
                )
                (ok true)
              )
            err-not-found
          )
        )
      err-not-found
    )
  )
)

;; Update certificate metadata (only by issuer)
(define-public (update-certificate-metadata
  (certificate-id uint)
  (new-metadata (string-ascii 500)))
  (begin
    (match (map-get? certificates { certificate-id: certificate-id })
      certificate-data
        (begin
          (asserts! (is-eq tx-sender (get issuer certificate-data)) err-not-issuer)
          
          (map-set certificates
            { certificate-id: certificate-id }
            (merge certificate-data { metadata: new-metadata })
          )
          (ok true)
        )
      err-not-found
    )
  )
)

;; Read-only Functions

;; Get certificate details
(define-read-only (get-certificate (certificate-id uint))
  (map-get? certificates { certificate-id: certificate-id })
)

;; Get certificate status
(define-read-only (get-certificate-status (certificate-id uint))
  (map-get? certificate-status { certificate-id: certificate-id })
)

;; Verify if certificate is valid and active
(define-read-only (is-certificate-valid (certificate-id uint))
  (match (map-get? certificate-status { certificate-id: certificate-id })
    status-data (ok (get is-active status-data))
    err-not-found
  )
)

;; Verify certificate with full details
(define-read-only (verify-certificate (certificate-id uint))
  (match (map-get? certificates { certificate-id: certificate-id })
    certificate-data
      (match (map-get? certificate-status { certificate-id: certificate-id })
        status-data
          (ok {
            certificate: certificate-data,
            status: status-data
          })
        err-not-found
      )
    err-not-found
  )
)

;; Get institution details
(define-read-only (get-institution (institution-id uint))
  (map-get? institutions { institution-id: institution-id })
)

;; Get institution by address
(define-read-only (get-institution-by-address (institution-address principal))
  (match (get-institution-id-by-address institution-address)
    institution-id (map-get? institutions { institution-id: institution-id })
    none
  )
)

;; Get student certificate by index
(define-read-only (get-student-certificate-at-index (student-address principal) (index uint))
  (map-get? student-certificates { student-address: student-address, index: index })
)

;; Get student certificate count
(define-read-only (get-student-certificate-count (student-address principal))
  (default-to u0 (get count (map-get? student-certificate-count { student-address: student-address })))
)

;; Get institution certificate by index
(define-read-only (get-institution-certificate-at-index (institution-id uint) (index uint))
  (map-get? institution-issued-certificates { institution-id: institution-id, index: index })
)

;; Get institution certificate count
(define-read-only (get-institution-certificate-count (institution-id uint))
  (default-to u0 (get count (map-get? institution-certificate-count { institution-id: institution-id })))
)

;; Get total certificate count
(define-read-only (get-total-certificate-count)
  (ok (var-get certificate-nonce))
)

;; Get total institution count
(define-read-only (get-total-institution-count)
  (ok (var-get institution-nonce))
)

;; Check if address is an authorized institution
(define-read-only (is-authorized-institution (institution-address principal))
  (ok (is-institution-authorized institution-address))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; title: certx
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

