;; EduChain - Decentralized Educational Content Marketplace
;; Manages educational content metadata, access control, and learning lifecycle

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-AMOUNT (err u101))
(define-constant ERR-ALREADY-EXISTS (err u105))
(define-constant ERR-NOT-FOUND (err u106))
(define-constant ERR-INVALID-INPUT (err u107))
(define-constant ERR-COURSE-NOT-FOUND (err u200))
(define-constant ERR-COURSE-NOT-AVAILABLE (err u202))
(define-constant ERR-ENROLLMENT-DENIED (err u203))
(define-constant ERR-INVALID-COURSE-TYPE (err u205))
(define-constant ERR-INSTRUCTOR-NOT-VERIFIED (err u300))
(define-constant ERR-INSUFFICIENT-FUNDS (err u400))

;; Constants
(define-constant CONTRACT-ADMIN tx-sender)
(define-constant MAX-COURSE-TITLE-LENGTH u200)
(define-constant MAX-COURSE-DESCRIPTION-LENGTH u1000)
(define-constant MAX-COURSE-TAGS u10)
(define-constant MIN-COURSE-PRICE u1000000) ;; 0.001 STX minimum (in microSTX)
(define-constant MAX-COURSE-PRICE u1000000000000) ;; 1,000,000 STX maximum (in microSTX)

;; Educational content types
(define-constant COURSE-TYPE-TUTORIAL u1)
(define-constant COURSE-TYPE-WORKSHOP u2)
(define-constant COURSE-TYPE-LECTURE u3)
(define-constant COURSE-TYPE-MASTERCLASS u4)
(define-constant COURSE-TYPE-CERTIFICATION u5)
(define-constant COURSE-TYPE-BOOTCAMP u6)

;; Data structures
(define-map educational-courses uint {
  instructor: principal,
  course-title: (string-utf8 200),
  course-description: (string-utf8 1000),
  course-type: uint,
  enrollment-fee: uint,
  payment-currency: (string-ascii 10),
  course-materials-hash: (string-ascii 64), ;; IPFS hash or similar
  preview-materials-hash: (optional (string-ascii 64)),
  course-tags: (list 10 (string-ascii 30)),
  course-created-at: uint,
  course-updated-at: uint,
  is-available: bool,
  total-enrollments: uint,
  total-earnings: uint,
  enrollment-duration: (optional uint), ;; Duration in blocks, none for lifetime access
  course-rating: uint, ;; Average rating * 100 (for 2 decimal precision)
  total-reviews: uint
})

(define-map student-enrollments {course-id: uint, student: principal} {
  enrolled-at: uint,
  enrollment-expires: (optional uint),
  student-rating: (optional uint)
})

(define-map course-feedback {course-id: uint, student: principal} {
  rating-score: uint,
  feedback-text: (string-utf8 500),
  feedback-created-at: uint
})

;; Data variables
(define-data-var next-course-id uint u1)
(define-data-var marketplace-fee-bps uint u250) ;; 2.5% marketplace fee
(define-data-var total-courses uint u0)
(define-data-var instructor-registry-contract (optional principal) none)
(define-data-var payment-gateway-contract (optional principal) none)

;; Events tracking
(define-map course-activity-log uint {
  activity-type: (string-ascii 20),
  course-id: uint,
  participant: principal,
  timestamp: uint,
  activity-data: (optional (string-utf8 200))
})
(define-data-var next-activity-id uint u0)

;; Private functions
(define-private (log-course-activity (activity-type (string-ascii 20)) (course-id uint) (participant principal) (activity-data (optional (string-utf8 200))))
  (let ((activity-id (var-get next-activity-id)))
    (map-set course-activity-log activity-id {
      activity-type: activity-type,
      course-id: course-id,
      participant: participant,
      timestamp: block-height,
      activity-data: activity-data
    })
    (var-set next-activity-id (+ activity-id u1))
    activity-id))

(define-private (is-valid-course-type (course-type uint))
  (and (>= course-type COURSE-TYPE-TUTORIAL) (<= course-type COURSE-TYPE-BOOTCAMP)))

(define-private (is-valid-enrollment-fee (enrollment-fee uint))
  (and (>= enrollment-fee MIN-COURSE-PRICE) (<= enrollment-fee MAX-COURSE-PRICE)))

(define-private (calculate-marketplace-fee (amount uint))
  (/ (* amount (var-get marketplace-fee-bps)) u10000))

;; Read-only functions
(define-read-only (get-course-details (course-id uint))
  (map-get? educational-courses course-id))

(define-read-only (get-student-enrollment (course-id uint) (student principal))
  (map-get? student-enrollments {course-id: course-id, student: student}))

(define-read-only (is-student-enrolled (course-id uint) (student principal))
  (match (map-get? student-enrollments {course-id: course-id, student: student})
    enrollment (match (get enrollment-expires enrollment)
      expires (> expires block-height)
      true) ;; Lifetime access
    false))

(define-read-only (get-total-courses-count)
  (var-get total-courses))

(define-read-only (get-next-course-id)
  (var-get next-course-id))

(define-read-only (get-marketplace-fee-rate)
  (var-get marketplace-fee-bps))

(define-read-only (get-course-feedback (course-id uint) (student principal))
  (map-get? course-feedback {course-id: course-id, student: student}))

(define-read-only (is-course-available (course-id uint))
  (match (map-get? educational-courses course-id)
    course-data (get is-available course-data)
    false))

;; Simple instructor verification (to be enhanced when registry is integrated)
(define-read-only (is-instructor-verified (instructor principal))
  ;; For now, any principal can be an instructor - will be updated when registry is linked
  true)

;; Admin functions to set contract dependencies
(define-public (set-instructor-registry (registry-contract principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-ADMIN) ERR-NOT-AUTHORIZED)
    (var-set instructor-registry-contract (some registry-contract))
    (ok true)))

(define-public (set-payment-gateway (gateway-contract principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-ADMIN) ERR-NOT-AUTHORIZED)
    (var-set payment-gateway-contract (some gateway-contract))
    (ok true)))

;; Public functions
(define-public (create-course 
    (course-title (string-utf8 200))
    (course-description (string-utf8 1000))
    (course-type uint)
    (enrollment-fee uint)
    (course-materials-hash (string-ascii 64))
    (preview-materials-hash (optional (string-ascii 64)))
    (course-tags (list 10 (string-ascii 30)))
    (enrollment-duration (optional uint)))
  (let ((course-id (var-get next-course-id))
        (instructor tx-sender))
    
    ;; Simple instructor validation (can be enhanced later)
    (asserts! (is-instructor-verified instructor) ERR-INSTRUCTOR-NOT-VERIFIED)
    
    ;; Validate inputs
    (asserts! (> (len course-title) u0) ERR-INVALID-INPUT)
    (asserts! (<= (len course-title) MAX-COURSE-TITLE-LENGTH) ERR-INVALID-INPUT)
    (asserts! (<= (len course-description) MAX-COURSE-DESCRIPTION-LENGTH) ERR-INVALID-INPUT)
    (asserts! (is-valid-course-type course-type) ERR-INVALID-COURSE-TYPE)
    (asserts! (is-valid-enrollment-fee enrollment-fee) ERR-INVALID-AMOUNT)
    (asserts! (> (len course-materials-hash) u0) ERR-INVALID-INPUT)
    (asserts! (<= (len course-tags) MAX-COURSE-TAGS) ERR-INVALID-INPUT)
    
    ;; Create course record
    (map-set educational-courses course-id {
      instructor: instructor,
      course-title: course-title,
      course-description: course-description,
      course-type: course-type,
      enrollment-fee: enrollment-fee,
      payment-currency: "STX",
      course-materials-hash: course-materials-hash,
      preview-materials-hash: preview-materials-hash,
      course-tags: course-tags,
      course-created-at: block-height,
      course-updated-at: block-height,
      is-available: true,
      total-enrollments: u0,
      total-earnings: u0,
      enrollment-duration: enrollment-duration,
      course-rating: u0,
      total-reviews: u0
    })
    
    ;; Update counters
    (var-set next-course-id (+ course-id u1))
    (var-set total-courses (+ (var-get total-courses) u1))
    
    ;; Log activity
    (log-course-activity "COURSE_CREATED" course-id instructor (some course-title))
    
    (ok course-id)))

(define-public (update-course 
    (course-id uint)
    (course-title (string-utf8 200))
    (course-description (string-utf8 1000))
    (enrollment-fee uint)
    (course-tags (list 10 (string-ascii 30)))
    (is-available bool))
  (let ((instructor tx-sender))
    (match (map-get? educational-courses course-id)
      course-data (begin
        ;; Verify ownership
        (asserts! (is-eq instructor (get instructor course-data)) ERR-NOT-AUTHORIZED)
        
        ;; Validate inputs
        (asserts! (> (len course-title) u0) ERR-INVALID-INPUT)
        (asserts! (<= (len course-title) MAX-COURSE-TITLE-LENGTH) ERR-INVALID-INPUT)
        (asserts! (<= (len course-description) MAX-COURSE-DESCRIPTION-LENGTH) ERR-INVALID-INPUT)
        (asserts! (is-valid-enrollment-fee enrollment-fee) ERR-INVALID-AMOUNT)
        (asserts! (<= (len course-tags) MAX-COURSE-TAGS) ERR-INVALID-INPUT)
        
        ;; Update course
        (map-set educational-courses course-id (merge course-data {
          course-title: course-title,
          course-description: course-description,
          enrollment-fee: enrollment-fee,
          course-tags: course-tags,
          course-updated-at: block-height,
          is-available: is-available
        }))
        
        (log-course-activity "COURSE_UPDATED" course-id instructor none)
        (ok true))
      ERR-COURSE-NOT-FOUND)))

(define-public (enroll-in-course (course-id uint))
  (let ((student tx-sender))
    (match (map-get? educational-courses course-id)
      course-data (begin
        ;; Validate course is available
        (asserts! (get is-available course-data) ERR-COURSE-NOT-AVAILABLE)
        
        ;; Check if student already enrolled
        (asserts! (not (is-student-enrolled course-id student)) ERR-ALREADY-EXISTS)
        
        ;; Calculate fees
        (let ((enrollment-fee (get enrollment-fee course-data))
              (instructor (get instructor course-data))
              (marketplace-fee (calculate-marketplace-fee enrollment-fee))
              (instructor-amount (- enrollment-fee marketplace-fee)))
          
          ;; Process native STX payment - student pays enrollment fee
          (try! (stx-transfer? enrollment-fee student (as-contract tx-sender)))
          
          ;; Transfer instructor amount from contract to instructor
          (try! (as-contract (stx-transfer? instructor-amount tx-sender instructor)))
          
          ;; Grant enrollment
          (let ((enrollment-expires (match (get enrollment-duration course-data)
                                  duration (some (+ block-height duration))
                                  none)))
            (map-set student-enrollments {course-id: course-id, student: student} {
              enrolled-at: block-height,
              enrollment-expires: enrollment-expires,
              student-rating: none
            }))
          
          ;; Update course stats
          (map-set educational-courses course-id (merge course-data {
            total-enrollments: (+ (get total-enrollments course-data) u1),
            total-earnings: (+ (get total-earnings course-data) enrollment-fee)
          }))
          
          ;; Log activity
          (log-course-activity "STUDENT_ENROLLED" course-id student none)
          (ok true)))
      ERR-COURSE-NOT-FOUND)))

(define-public (rate-course (course-id uint) (rating-score uint) (feedback-text (string-utf8 500)))
  (let ((student tx-sender))
    ;; Validate rating
    (asserts! (and (>= rating-score u1) (<= rating-score u5)) ERR-INVALID-INPUT)
    
    ;; Check if student is enrolled
    (asserts! (is-student-enrolled course-id student) ERR-ENROLLMENT-DENIED)
    
    ;; Check if feedback already exists
    (match (map-get? course-feedback {course-id: course-id, student: student})
      existing-feedback ERR-ALREADY-EXISTS
      (begin
        ;; Create feedback
        (map-set course-feedback {course-id: course-id, student: student} {
          rating-score: rating-score,
          feedback-text: feedback-text,
          feedback-created-at: block-height
        })
        
        ;; Update enrollment record with rating
        (match (map-get? student-enrollments {course-id: course-id, student: student})
          enrollment-data (map-set student-enrollments {course-id: course-id, student: student}
                              (merge enrollment-data { student-rating: (some rating-score) }))
          false)
        
        ;; Update course rating
        (match (map-get? educational-courses course-id)
          course-data (let ((current-rating (get course-rating course-data))
                            (total-reviews (get total-reviews course-data))
                            (total-rating-points (+ (* current-rating total-reviews) (* rating-score u100)))
                            (new-review-count (+ total-reviews u1))
                            (new-average-rating (/ total-rating-points new-review-count)))
            (map-set educational-courses course-id (merge course-data {
              course-rating: new-average-rating,
              total-reviews: new-review-count
            }))
            
            (log-course-activity "COURSE_RATED" course-id student none)
            (ok true))
          ERR-COURSE-NOT-FOUND)))))

(define-public (deactivate-course (course-id uint))
  (let ((instructor tx-sender))
    (match (map-get? educational-courses course-id)
      course-data (begin
        (asserts! (is-eq instructor (get instructor course-data)) ERR-NOT-AUTHORIZED)
        (map-set educational-courses course-id (merge course-data { 
          is-available: false,
          course-updated-at: block-height 
        }))
        (log-course-activity "COURSE_DEACTIVATED" course-id instructor none)
        (ok true))
      ERR-COURSE-NOT-FOUND)))

(define-public (reactivate-course (course-id uint))
  (let ((instructor tx-sender))
    (match (map-get? educational-courses course-id)
      course-data (begin
        (asserts! (is-eq instructor (get instructor course-data)) ERR-NOT-AUTHORIZED)
        (map-set educational-courses course-id (merge course-data { 
          is-available: true,
          course-updated-at: block-height 
        }))
        (log-course-activity "COURSE_REACTIVATED" course-id instructor none)
        (ok true))
      ERR-COURSE-NOT-FOUND)))

;; Admin functions
(define-public (set-marketplace-fee (new-fee-bps uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-ADMIN) ERR-NOT-AUTHORIZED)
    (asserts! (<= new-fee-bps u1000) ERR-INVALID-AMOUNT) ;; Max 10%
    (var-set marketplace-fee-bps new-fee-bps)
    (ok true)))

(define-public (emergency-deactivate-course (course-id uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-ADMIN) ERR-NOT-AUTHORIZED)
    ;; Validate input
    (asserts! (> course-id u0) ERR-INVALID-INPUT)
    (match (map-get? educational-courses course-id)
      course-data (begin
        (map-set educational-courses course-id (merge course-data { 
          is-available: false,
          course-updated-at: block-height 
        }))
        (log-course-activity "EMERGENCY_DEACTIVE" course-id CONTRACT-ADMIN none)
        (ok true))
      ERR-COURSE-NOT-FOUND)))

;; Withdraw marketplace fees (STX accumulated in contract)
(define-public (withdraw-marketplace-fees (amount uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-ADMIN) ERR-NOT-AUTHORIZED)
    ;; Validate amount
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (<= amount (stx-get-balance (as-contract tx-sender))) ERR-INSUFFICIENT-FUNDS)
    (try! (as-contract (stx-transfer? amount tx-sender CONTRACT-ADMIN)))
    (ok true)))

;; Helper functions for other contracts
(define-read-only (get-course-instructor (course-id uint))
  (match (map-get? educational-courses course-id)
    course-data (some (get instructor course-data))
    none))

(define-read-only (get-course-enrollment-fee (course-id uint))
  (match (map-get? educational-courses course-id)
    course-data (some (get enrollment-fee course-data))
    none))

;; Get contract balance (for admin to check available fees)
(define-read-only (get-contract-balance)
  (stx-get-balance (as-contract tx-sender)))