;; title: Trustless-Multi-Party-Logistics
;; version: 1.0.0
;; summary: A trustless escrow system for multi-party logistics operations
;; description: Smart contract managing payments and milestones for shipments involving multiple logistics parties

(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_SHIPMENT_NOT_FOUND (err u101))
(define-constant ERR_INSUFFICIENT_FUNDS (err u102))
(define-constant ERR_INVALID_MILESTONE (err u103))
(define-constant ERR_ALREADY_COMPLETED (err u104))
(define-constant ERR_INVALID_PARTY (err u105))
(define-constant ERR_MILESTONE_NOT_READY (err u106))
(define-constant ERR_EMERGENCY_ACTIVE (err u107))
(define-constant ERR_DISPUTE_EXISTS (err u108))
(define-constant ERR_NO_DISPUTE (err u109))
(define-constant ERR_NOT_ARBITER (err u110))

(define-constant MILESTONE_PICKUP u1)
(define-constant MILESTONE_LOADED_TRUCK u2)
(define-constant MILESTONE_PORT_ARRIVAL u3)
(define-constant MILESTONE_SHIP_LOADED u4)
(define-constant MILESTONE_SHIP_DEPARTED u5)
(define-constant MILESTONE_DESTINATION_PORT u6)
(define-constant MILESTONE_WAREHOUSE_RECEIVED u7)
(define-constant MILESTONE_DELIVERED u8)

(define-constant PARTY_SHIPPER u1)
(define-constant PARTY_TRUCKER u2)
(define-constant PARTY_FREIGHT u3)
(define-constant PARTY_WAREHOUSE u4)

(define-data-var shipment-counter uint u0)

(define-map disputes uint {
  raised-by: principal,
  raised-at: uint,
  reason: (string-utf8 256),
  is-resolved: bool,
  resolution: (string-utf8 256)
})

(define-map arbiters principal bool)

(define-map shipments uint {
  shipper: principal,
  trucker: principal,
  freight-company: principal,
  warehouse: principal,
  total-amount: uint,
  current-milestone: uint,
  completed-milestones: (list 10 uint),
  is-emergency: bool,
  created-at: uint,
  last-update: uint,
  gps-coordinates: {lat: int, lng: int}
})

(define-map milestone-payments uint {
  pickup: uint,
  loaded-truck: uint,
  port-arrival: uint,
  ship-loaded: uint,
  ship-departed: uint,
  destination-port: uint,
  warehouse-received: uint,
  delivered: uint
})

(define-map balances {shipment-id: uint, party: uint} uint)

(define-map party-authorizations uint {
  trucker-auth: principal,
  freight-auth: principal,
  warehouse-auth: principal
})

(define-private (is-valid-party (party uint))
  (and (>= party PARTY_SHIPPER) (<= party PARTY_WAREHOUSE))
)

(define-private (is-milestone-completed (shipment-id uint) (milestone uint))
  (let ((shipment (unwrap! (map-get? shipments shipment-id) false)))
    (is-some (index-of (get completed-milestones shipment) milestone))
  )
)

(define-private (get-party-principal (shipment-id uint) (party uint))
  (let ((shipment (unwrap! (map-get? shipments shipment-id) none)))
    (if (is-eq party PARTY_SHIPPER)
        (some (get shipper shipment))
        (if (is-eq party PARTY_TRUCKER)
            (some (get trucker shipment))
            (if (is-eq party PARTY_FREIGHT)
                (some (get freight-company shipment))
                (if (is-eq party PARTY_WAREHOUSE)
                    (some (get warehouse shipment))
                    none
                )
            )
        )
    )
  )
)

(define-private (is-authorized-for-milestone (shipment-id uint) (milestone uint) (caller principal))
  (let ((shipment (unwrap! (map-get? shipments shipment-id) false)))
    (if (is-eq milestone MILESTONE_PICKUP)
        (is-eq caller (get shipper shipment))
        (if (or (is-eq milestone MILESTONE_LOADED_TRUCK) 
                (is-eq milestone MILESTONE_PORT_ARRIVAL))
            (is-eq caller (get trucker shipment))
            (if (or (is-eq milestone MILESTONE_SHIP_LOADED)
                    (is-eq milestone MILESTONE_SHIP_DEPARTED)
                    (is-eq milestone MILESTONE_DESTINATION_PORT))
                (is-eq caller (get freight-company shipment))
                (if (or (is-eq milestone MILESTONE_WAREHOUSE_RECEIVED)
                        (is-eq milestone MILESTONE_DELIVERED))
                    (is-eq caller (get warehouse shipment))
                    false
                )
            )
        )
    )
  )
)

(define-private (calculate-payment-amount (shipment-id uint) (milestone uint))
  (let ((payments (unwrap! (map-get? milestone-payments shipment-id) u0)))
    (if (is-eq milestone MILESTONE_PICKUP)
        (get pickup payments)
        (if (is-eq milestone MILESTONE_LOADED_TRUCK)
            (get loaded-truck payments)
            (if (is-eq milestone MILESTONE_PORT_ARRIVAL)
                (get port-arrival payments)
                (if (is-eq milestone MILESTONE_SHIP_LOADED)
                    (get ship-loaded payments)
                    (if (is-eq milestone MILESTONE_SHIP_DEPARTED)
                        (get ship-departed payments)
                        (if (is-eq milestone MILESTONE_DESTINATION_PORT)
                            (get destination-port payments)
                            (if (is-eq milestone MILESTONE_WAREHOUSE_RECEIVED)
                                (get warehouse-received payments)
                                (if (is-eq milestone MILESTONE_DELIVERED)
                                    (get delivered payments)
                                    u0
                                )
                            )
                        )
                    )
                )
            )
        )
    )
  )
)

(define-public (create-shipment 
  (trucker principal) 
  (freight-company principal) 
  (warehouse principal)
  (pickup-payment uint)
  (truck-payment uint)
  (port-payment uint)
  (ship-loaded-payment uint)
  (ship-departed-payment uint)
  (destination-payment uint)
  (warehouse-payment uint)
  (delivery-payment uint))
  (let ((shipment-id (+ (var-get shipment-counter) u1))
        (total-payment (+ (+ (+ pickup-payment truck-payment) (+ port-payment ship-loaded-payment))
                         (+ (+ ship-departed-payment destination-payment) (+ warehouse-payment delivery-payment)))))
    (asserts! (> total-payment u0) ERR_INSUFFICIENT_FUNDS)
    (try! (stx-transfer? total-payment tx-sender (as-contract tx-sender)))
    
    (map-set shipments shipment-id {
      shipper: tx-sender,
      trucker: trucker,
      freight-company: freight-company,
      warehouse: warehouse,
      total-amount: total-payment,
      current-milestone: u0,
      completed-milestones: (list),
      is-emergency: false,
      created-at: stacks-block-height,
      last-update: stacks-block-height,
      gps-coordinates: {lat: 0, lng: 0}
    })
    
    (map-set milestone-payments shipment-id {
      pickup: pickup-payment,
      loaded-truck: truck-payment,
      port-arrival: port-payment,
      ship-loaded: ship-loaded-payment,
      ship-departed: ship-departed-payment,
      destination-port: destination-payment,
      warehouse-received: warehouse-payment,
      delivered: delivery-payment
    })
    
    (var-set shipment-counter shipment-id)
    (ok shipment-id)
  )
)

(define-public (complete-milestone (shipment-id uint) (milestone uint) (lat int) (lng int))
  (let ((shipment (unwrap! (map-get? shipments shipment-id) ERR_SHIPMENT_NOT_FOUND))
        (payment-amount (calculate-payment-amount shipment-id milestone)))
    
    (asserts! (not (get is-emergency shipment)) ERR_EMERGENCY_ACTIVE)
    (asserts! (is-valid-party milestone) ERR_INVALID_MILESTONE)
    (asserts! (is-authorized-for-milestone shipment-id milestone tx-sender) ERR_NOT_AUTHORIZED)
    (asserts! (not (is-milestone-completed shipment-id milestone)) ERR_ALREADY_COMPLETED)
    (asserts! (or (is-eq milestone MILESTONE_PICKUP) 
                  (is-milestone-completed shipment-id (- milestone u1))) ERR_MILESTONE_NOT_READY)
    
    (let ((updated-milestones (unwrap! (as-max-len? (append (get completed-milestones shipment) milestone) u10) ERR_INVALID_MILESTONE))
          (recipient (unwrap! (get-party-principal shipment-id 
                               (if (or (is-eq milestone MILESTONE_PICKUP) (is-eq milestone MILESTONE_DELIVERED)) 
                                   PARTY_SHIPPER
                                   (if (or (is-eq milestone MILESTONE_LOADED_TRUCK) (is-eq milestone MILESTONE_PORT_ARRIVAL))
                                       PARTY_TRUCKER
                                       (if (or (is-eq milestone MILESTONE_SHIP_LOADED) (is-eq milestone MILESTONE_SHIP_DEPARTED) (is-eq milestone MILESTONE_DESTINATION_PORT))
                                           PARTY_FREIGHT
                                           PARTY_WAREHOUSE)))) ERR_INVALID_PARTY)))
      
      (map-set shipments shipment-id (merge shipment {
        current-milestone: milestone,
        completed-milestones: updated-milestones,
        last-update: stacks-block-height,
        gps-coordinates: {lat: lat, lng: lng}
      }))
      
      (if (> payment-amount u0)
          (try! (as-contract (stx-transfer? payment-amount tx-sender recipient)))
          true)
      
      (ok milestone)
    )
  )
)

(define-public (emergency-halt (shipment-id uint))
  (let ((shipment (unwrap! (map-get? shipments shipment-id) ERR_SHIPMENT_NOT_FOUND)))
    (asserts! (is-eq tx-sender (get shipper shipment)) ERR_NOT_AUTHORIZED)
    (asserts! (not (get is-emergency shipment)) ERR_EMERGENCY_ACTIVE)
    
    (map-set shipments shipment-id (merge shipment {
      is-emergency: true,
      last-update: stacks-block-height
    }))
    
    (ok true)
  )
)

(define-public (emergency-release (shipment-id uint))
  (let ((shipment (unwrap! (map-get? shipments shipment-id) ERR_SHIPMENT_NOT_FOUND)))
    (asserts! (is-eq tx-sender (get shipper shipment)) ERR_NOT_AUTHORIZED)
    (asserts! (get is-emergency shipment) ERR_NOT_AUTHORIZED)
    
    (let ((remaining-balance (get-shipment-balance shipment-id)))
      (if (> remaining-balance u0)
          (try! (as-contract (stx-transfer? remaining-balance tx-sender (get shipper shipment))))
          true)
      
      (map-delete shipments shipment-id)
      (map-delete milestone-payments shipment-id)
      (ok remaining-balance)
    )
  )
)

(define-public (update-gps-location (shipment-id uint) (lat int) (lng int))
  (let ((shipment (unwrap! (map-get? shipments shipment-id) ERR_SHIPMENT_NOT_FOUND)))
    (asserts! (or (is-eq tx-sender (get trucker shipment))
                  (is-eq tx-sender (get freight-company shipment))) ERR_NOT_AUTHORIZED)
    (asserts! (not (get is-emergency shipment)) ERR_EMERGENCY_ACTIVE)
    
    (map-set shipments shipment-id (merge shipment {
      gps-coordinates: {lat: lat, lng: lng},
      last-update: stacks-block-height
    }))
    
    (ok true)
  )
)

(define-read-only (get-shipment (shipment-id uint))
  (map-get? shipments shipment-id)
)

(define-read-only (get-milestone-payments (shipment-id uint))
  (map-get? milestone-payments shipment-id)
)

(define-read-only (get-shipment-balance (shipment-id uint))
  (match (map-get? shipments shipment-id)
    shipment
      (let ((completed-milestones (get completed-milestones shipment))
            (payments (unwrap-panic (map-get? milestone-payments shipment-id)))
            (paid-amount (fold + (map calculate-milestone-payment completed-milestones) u0)))
        (- (get total-amount shipment) paid-amount))
    u0
  )
)

(define-private (calculate-milestone-payment (milestone uint))
  (calculate-payment-amount u1 milestone)
)

(define-read-only (is-shipment-completed (shipment-id uint))
  (match (map-get? shipments shipment-id)
    shipment (is-milestone-completed shipment-id MILESTONE_DELIVERED)
    false
  )
)

(define-read-only (get-current-milestone (shipment-id uint))
  (match (map-get? shipments shipment-id)
    shipment (some (get current-milestone shipment))
    none
  )
)

(define-read-only (get-gps-location (shipment-id uint))
  (match (map-get? shipments shipment-id)
    shipment (some (get gps-coordinates shipment))
    none
  )
)

(define-read-only (get-shipment-parties (shipment-id uint))
  (match (map-get? shipments shipment-id)
    shipment (some {
      shipper: (get shipper shipment),
      trucker: (get trucker shipment),
      freight: (get freight-company shipment),
      warehouse: (get warehouse shipment)
    })
    none
  )
)

(define-public (register-arbiter (arbiter principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (map-set arbiters arbiter true)
    (ok true)
  )
)

(define-public (remove-arbiter (arbiter principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (map-delete arbiters arbiter)
    (ok true)
  )
)

(define-private (is-party-in-shipment (shipment-id uint) (party principal))
  (match (map-get? shipments shipment-id)
    shipment
      (or (is-eq party (get shipper shipment))
          (is-eq party (get trucker shipment))
          (is-eq party (get freight-company shipment))
          (is-eq party (get warehouse shipment)))
    false
  )
)

(define-public (raise-dispute (shipment-id uint) (reason (string-utf8 256)))
  (let ((shipment (unwrap! (map-get? shipments shipment-id) ERR_SHIPMENT_NOT_FOUND))
        (existing-dispute (map-get? disputes shipment-id)))
    
    (asserts! (is-party-in-shipment shipment-id tx-sender) ERR_NOT_AUTHORIZED)
    (asserts! (is-none existing-dispute) ERR_DISPUTE_EXISTS)
    
    (map-set disputes shipment-id {
      raised-by: tx-sender,
      raised-at: stacks-block-height,
      reason: reason,
      is-resolved: false,
      resolution: u""
    })
    
    (ok true)
  )
)

(define-public (resolve-dispute (shipment-id uint) (resolution (string-utf8 256)) (refund-to-shipper bool))
  (let ((dispute (unwrap! (map-get? disputes shipment-id) ERR_NO_DISPUTE))
        (shipment (unwrap! (map-get? shipments shipment-id) ERR_SHIPMENT_NOT_FOUND))
        (is-arbiter (default-to false (map-get? arbiters tx-sender))))
    
    (asserts! is-arbiter ERR_NOT_ARBITER)
    (asserts! (not (get is-resolved dispute)) ERR_ALREADY_COMPLETED)
    
    (map-set disputes shipment-id (merge dispute {
      is-resolved: true,
      resolution: resolution
    }))
    
    (if refund-to-shipper
        (let ((balance (get-shipment-balance shipment-id)))
          (if (> balance u0)
              (try! (as-contract (stx-transfer? balance tx-sender (get shipper shipment))))
              true))
        true)
    
    (ok true)
  )
)

(define-read-only (get-dispute (shipment-id uint))
  (map-get? disputes shipment-id)
)

(define-read-only (is-arbiter (address principal))
  (default-to false (map-get? arbiters address))
)
