;; title: music_festival_vendor_registry
;; version: 1.0.0
;; summary: Smart contract for Music Festival Vendor Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-REGISTERED u409)
(define-constant ERR-INVALID-INPUT u400)
(define-constant ERR-FESTIVAL-NOT-FOUND u405)

(define-data-var festival-owner principal tx-sender)
(define-data-var vendor-count uint u0)

(define-map vendors
  { vendor-id: uint }
  {
    name: (string-ascii 100),
    category: (string-ascii 50),
    contact: (string-ascii 100),
    approval-status: (string-ascii 20),
    registered-at: uint,
    owner: principal
  }
)

(define-map vendor-by-owner
  { owner: principal }
  { vendor-id: uint }
)

(define-map festivals
  { festival-id: uint }
  {
    name: (string-ascii 100),
    date: uint,
    location: (string-ascii 100),
    organizer: principal,
    vendor-limit: uint
  }
)

(define-map festival-vendors
  { festival-id: uint, vendor-id: uint }
  { status: (string-ascii 20) }
)

(define-data-var festival-count uint u0)

(define-public (register-vendor (name (string-ascii 100)) (category (string-ascii 50)) (contact (string-ascii 100)))
  (let
    (
      (vendor-id (+ (var-get vendor-count) u1))
      (caller tx-sender)
    )
    (match (map-get? vendor-by-owner { owner: caller })
      existing-vendor (err ERR-ALREADY-REGISTERED)
      (begin
        (map-set vendors
          { vendor-id: vendor-id }
          {
            name: name,
            category: category,
            contact: contact,
            approval-status: "pending",
            registered-at: burn-block-height,
            owner: caller
          }
        )
        (map-set vendor-by-owner
          { owner: caller }
          { vendor-id: vendor-id }
        )
        (var-set vendor-count vendor-id)
        (ok vendor-id)
      )
    )
  )
)

(define-public (approve-vendor (vendor-id uint))
  (if (is-eq tx-sender (var-get festival-owner))
    (match (map-get? vendors { vendor-id: vendor-id })
      vendor-data
        (begin
          (map-set vendors
            { vendor-id: vendor-id }
            (merge vendor-data { approval-status: "approved" })
          )
          (ok true)
        )
      (err ERR-NOT-FOUND)
    )
    (err ERR-UNAUTHORIZED)
  )
)

(define-public (reject-vendor (vendor-id uint))
  (if (is-eq tx-sender (var-get festival-owner))
    (match (map-get? vendors { vendor-id: vendor-id })
      vendor-data
        (begin
          (map-set vendors
            { vendor-id: vendor-id }
            (merge vendor-data { approval-status: "rejected" })
          )
          (ok true)
        )
      (err ERR-NOT-FOUND)
    )
    (err ERR-UNAUTHORIZED)
  )
)

(define-public (add-vendor-to-festival (festival-id uint) (vendor-id uint))
  (if (is-eq tx-sender (var-get festival-owner))
    (match (map-get? festivals { festival-id: festival-id })
      festival-data
        (match (map-get? vendors { vendor-id: vendor-id })
          vendor-data
            (begin
              (map-set festival-vendors
                { festival-id: festival-id, vendor-id: vendor-id }
                { status: "registered" }
              )
              (ok true)
            )
          (err ERR-NOT-FOUND)
        )
      (err ERR-FESTIVAL-NOT-FOUND)
    )
    (err ERR-UNAUTHORIZED)
  )
)

(define-public (create-festival (name (string-ascii 100)) (location (string-ascii 100)) (date uint) (vendor-limit uint))
  (let
    (
      (festival-id (+ (var-get festival-count) u1))
      (caller tx-sender)
    )
    (begin
      (map-set festivals
        { festival-id: festival-id }
        {
          name: name,
          date: date,
          location: location,
          organizer: caller,
          vendor-limit: vendor-limit
        }
      )
      (var-set festival-count festival-id)
      (ok festival-id)
    )
  )
)

(define-read-only (get-vendor (vendor-id uint))
  (map-get? vendors { vendor-id: vendor-id })
)

(define-read-only (get-festival (festival-id uint))
  (map-get? festivals { festival-id: festival-id })
)

(define-read-only (get-festival-vendor-status (festival-id uint) (vendor-id uint))
  (map-get? festival-vendors { festival-id: festival-id, vendor-id: vendor-id })
)
