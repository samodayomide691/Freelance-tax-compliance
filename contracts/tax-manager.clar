;; Freelance Tax Manager Smart Contract
;; This contract manages income tracking, expense management, and quarterly tax calculations for freelancers

;; Error constants
(define-constant ERR-UNAUTHORIZED (err u1000))
(define-constant ERR-INVALID-AMOUNT (err u1001))
(define-constant ERR-INVALID-QUARTER (err u1002))
(define-constant ERR-ALREADY-REGISTERED (err u1003))
(define-constant ERR-NOT-REGISTERED (err u1004))
(define-constant ERR-INVALID-TAX-RATE (err u1005))
(define-constant ERR-PAYMENT-ALREADY-MADE (err u1006))
(define-constant ERR-INSUFFICIENT-PAYMENT (err u1007))
(define-constant ERR-INVALID-YEAR (err u1008))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Data structures
(define-map freelancers
    { user: principal }
    {
        tax-rate: uint,
        registration-block: uint,
        total-income: uint,
        total-expenses: uint,
        active: bool
    }
)

(define-map income-records
    { user: principal, income-id: uint }
    {
        amount: uint,
        source: (string-ascii 50),
        category: (string-ascii 30),
        block-height: uint,
        tax-year: uint
    }
)

(define-map expense-records
    { user: principal, expense-id: uint }
    {
        amount: uint,
        category: (string-ascii 30),
        description: (string-ascii 100),
        deductible: bool,
        block-height: uint,
        tax-year: uint
    }
)

(define-map quarterly-payments
    { user: principal, year: uint, quarter: uint }
    {
        estimated-amount: uint,
        paid-amount: uint,
        payment-block: uint,
        is-paid: bool
    }
)

;; Counter variables
(define-data-var income-counter uint u0)
(define-data-var expense-counter uint u0)

;; Helper functions
(define-private (is-valid-quarter (quarter uint))
    (and (>= quarter u1) (<= quarter u4))
)

(define-private (is-valid-tax-rate (rate uint))
    (and (>= rate u1) (<= rate u50))
)

(define-private (get-current-year)
    ;; Simplified year calculation based on block height
    ;; In production, this would use proper timestamp conversion
    (+ u2024 (/ block-height u52560)) ;; Approximately blocks per year
)

(define-private (calculate-tax (income uint) (expenses uint) (rate uint))
    (let ((taxable-income (if (> income expenses) (- income expenses) u0)))
        (/ (* taxable-income rate) u100)
    )
)

;; Public functions

;; Register a new freelancer with their estimated tax rate
(define-public (register-freelancer (tax-rate uint))
    (let ((caller tx-sender))
        (asserts! (is-valid-tax-rate tax-rate) ERR-INVALID-TAX-RATE)
        (asserts! (is-none (map-get? freelancers { user: caller })) ERR-ALREADY-REGISTERED)
        
        (map-set freelancers
            { user: caller }
            {
                tax-rate: tax-rate,
                registration-block: block-height,
                total-income: u0,
                total-expenses: u0,
                active: true
            }
        )
        (ok true)
    )
)

;; Record income for a freelancer
(define-public (record-income (amount uint) (source (string-ascii 50)) (category (string-ascii 30)))
    (let (
        (caller tx-sender)
        (income-id (+ (var-get income-counter) u1))
        (current-year (get-current-year))
        (freelancer-info (unwrap! (map-get? freelancers { user: caller }) ERR-NOT-REGISTERED))
    )
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (get active freelancer-info) ERR-UNAUTHORIZED)
        
        ;; Record the income
        (map-set income-records
            { user: caller, income-id: income-id }
            {
                amount: amount,
                source: source,
                category: category,
                block-height: block-height,
                tax-year: current-year
            }
        )
        
        ;; Update total income
        (map-set freelancers
            { user: caller }
            (merge freelancer-info { total-income: (+ (get total-income freelancer-info) amount) })
        )
        
        (var-set income-counter income-id)
        (ok income-id)
    )
)

;; Record expense for a freelancer
(define-public (record-expense (amount uint) (category (string-ascii 30)) (description (string-ascii 100)) (deductible bool))
    (let (
        (caller tx-sender)
        (expense-id (+ (var-get expense-counter) u1))
        (current-year (get-current-year))
        (freelancer-info (unwrap! (map-get? freelancers { user: caller }) ERR-NOT-REGISTERED))
    )
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (get active freelancer-info) ERR-UNAUTHORIZED)
        
        ;; Record the expense
        (map-set expense-records
            { user: caller, expense-id: expense-id }
            {
                amount: amount,
                category: category,
                description: description,
                deductible: deductible,
                block-height: block-height,
                tax-year: current-year
            }
        )
        
        ;; Update total expenses if deductible
        (if deductible
            (map-set freelancers
                { user: caller }
                (merge freelancer-info { total-expenses: (+ (get total-expenses freelancer-info) amount) })
            )
            true
        )
        
        (var-set expense-counter expense-id)
        (ok expense-id)
    )
)

;; Calculate quarterly tax based on current income and expenses
(define-public (calculate-quarterly-tax (quarter uint) (year uint))
    (let (
        (caller tx-sender)
        (freelancer-info (unwrap! (map-get? freelancers { user: caller }) ERR-NOT-REGISTERED))
        (total-income (get total-income freelancer-info))
        (total-expenses (get total-expenses freelancer-info))
        (tax-rate (get tax-rate freelancer-info))
        (quarterly-tax (/ (calculate-tax total-income total-expenses tax-rate) u4))
    )
        (asserts! (is-valid-quarter quarter) ERR-INVALID-QUARTER)
        (asserts! (>= year u2024) ERR-INVALID-YEAR)
        (asserts! (get active freelancer-info) ERR-UNAUTHORIZED)
        
        ;; Store quarterly tax calculation
        (map-set quarterly-payments
            { user: caller, year: year, quarter: quarter }
            {
                estimated-amount: quarterly-tax,
                paid-amount: u0,
                payment-block: u0,
                is-paid: false
            }
        )
        
        (ok quarterly-tax)
    )
)

;; Make quarterly tax payment
(define-public (make-quarterly-payment (quarter uint) (year uint) (amount uint))
    (let (
        (caller tx-sender)
        (payment-key { user: caller, year: year, quarter: quarter })
        (payment-info (unwrap! (map-get? quarterly-payments payment-key) ERR-NOT-REGISTERED))
    )
        (asserts! (is-valid-quarter quarter) ERR-INVALID-QUARTER)
        (asserts! (>= year u2024) ERR-INVALID-YEAR)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (not (get is-paid payment-info)) ERR-PAYMENT-ALREADY-MADE)
        (asserts! (>= amount (get estimated-amount payment-info)) ERR-INSUFFICIENT-PAYMENT)
        
        ;; Update payment record
        (map-set quarterly-payments
            payment-key
            (merge payment-info {
                paid-amount: amount,
                payment-block: block-height,
                is-paid: true
            })
        )
        
        (ok true)
    )
)

;; Get total income for a user in a specific year
(define-read-only (get-total-income (user principal) (year uint))
    (match (map-get? freelancers { user: user })
        freelancer-info (ok (get total-income freelancer-info))
        ERR-NOT-REGISTERED
    )
)

;; Get total deductible expenses for a user in a specific year
(define-read-only (get-total-expenses (user principal) (year uint))
    (match (map-get? freelancers { user: user })
        freelancer-info (ok (get total-expenses freelancer-info))
        ERR-NOT-REGISTERED
    )
)

;; Get net income (income - expenses)
(define-read-only (get-net-income (user principal))
    (match (map-get? freelancers { user: user })
        freelancer-info 
        (let (
            (total-income (get total-income freelancer-info))
            (total-expenses (get total-expenses freelancer-info))
        )
            (ok (if (> total-income total-expenses) (- total-income total-expenses) u0))
        )
        ERR-NOT-REGISTERED
    )
)

;; Get freelancer profile information
(define-read-only (get-freelancer-info (user principal))
    (ok (map-get? freelancers { user: user }))
)

;; Get specific income record
(define-read-only (get-income-record (user principal) (income-id uint))
    (ok (map-get? income-records { user: user, income-id: income-id }))
)

;; Get specific expense record
(define-read-only (get-expense-record (user principal) (expense-id uint))
    (ok (map-get? expense-records { user: user, expense-id: expense-id }))
)

;; Get quarterly payment information
(define-read-only (get-quarterly-payment (user principal) (year uint) (quarter uint))
    (ok (map-get? quarterly-payments { user: user, year: year, quarter: quarter }))
)

;; Generate tax summary for a user
(define-read-only (generate-tax-summary (user principal))
    (match (map-get? freelancers { user: user })
        freelancer-info
        (let (
            (total-income (get total-income freelancer-info))
            (total-expenses (get total-expenses freelancer-info))
            (tax-rate (get tax-rate freelancer-info))
            (net-income (if (> total-income total-expenses) (- total-income total-expenses) u0))
            (estimated-tax (calculate-tax total-income total-expenses tax-rate))
        )
            (ok {
                total-income: total-income,
                total-expenses: total-expenses,
                net-income: net-income,
                tax-rate: tax-rate,
                estimated-annual-tax: estimated-tax,
                estimated-quarterly-tax: (/ estimated-tax u4)
            })
        )
        ERR-NOT-REGISTERED
    )
)

;; Check compliance status for a user
(define-read-only (check-compliance (user principal) (year uint))
    (let (
        (q1-payment (map-get? quarterly-payments { user: user, year: year, quarter: u1 }))
        (q2-payment (map-get? quarterly-payments { user: user, year: year, quarter: u2 }))
        (q3-payment (map-get? quarterly-payments { user: user, year: year, quarter: u3 }))
        (q4-payment (map-get? quarterly-payments { user: user, year: year, quarter: u4 }))
    )
        (ok {
            q1-compliant: (match q1-payment payment (get is-paid payment) false),
            q2-compliant: (match q2-payment payment (get is-paid payment) false),
            q3-compliant: (match q3-payment payment (get is-paid payment) false),
            q4-compliant: (match q4-payment payment (get is-paid payment) false)
        })
    )
)

;; Update tax rate (only by the freelancer themselves)
(define-public (update-tax-rate (new-rate uint))
    (let (
        (caller tx-sender)
        (freelancer-info (unwrap! (map-get? freelancers { user: caller }) ERR-NOT-REGISTERED))
    )
        (asserts! (is-valid-tax-rate new-rate) ERR-INVALID-TAX-RATE)
        (asserts! (get active freelancer-info) ERR-UNAUTHORIZED)
        
        (map-set freelancers
            { user: caller }
            (merge freelancer-info { tax-rate: new-rate })
        )
        (ok true)
    )
)

;; Deactivate freelancer account
(define-public (deactivate-account)
    (let (
        (caller tx-sender)
        (freelancer-info (unwrap! (map-get? freelancers { user: caller }) ERR-NOT-REGISTERED))
    )
        (map-set freelancers
            { user: caller }
            (merge freelancer-info { active: false })
        )
        (ok true)
    )
)

;; Get current counters (for debugging)
(define-read-only (get-counters)
    (ok {
        income-counter: (var-get income-counter),
        expense-counter: (var-get expense-counter)
    })
)


;; title: tax-manager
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

