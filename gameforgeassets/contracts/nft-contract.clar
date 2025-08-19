;; ========================================
;; Semi-Fungible Game Assets Contract
;; ERC-1155 style tokens for gaming items and currencies
;; ========================================

;; Define fungible tokens for game currencies
(define-fungible-token game-gold)
(define-fungible-token game-silver)
(define-fungible-token game-gems)

;; Data variables
(define-data-var contract-owner principal tx-sender)
(define-data-var next-asset-type uint u1)
(define-data-var game-active bool true)

;; Asset balances (semi-fungible approach)
(define-map asset-balances
  { owner: principal, asset-type: uint }
  { balance: uint }
)

;; Asset metadata and properties
(define-map asset-metadata
  { asset-type: uint }
  {
    name: (string-ascii 64),
    description: (string-ascii 256),
    rarity: uint, ;; 1=common, 2=uncommon, 3=rare, 4=epic, 5=legendary
    category: (string-ascii 32), ;; weapon, armor, consumable, etc.
    game-stats: {
      attack: uint,
      defense: uint,
      speed: uint,
      durability: uint,
      magic: uint
    },
    max-supply: (optional uint),
    current-supply: uint,
    tradeable: bool,
    created-at: uint,
    creator: principal
  }
)

;; Asset crafting recipes
(define-map crafting-recipes
  { recipe-id: uint }
  {
    result-asset: uint,
    result-amount: uint,
    required-assets: (list 5 { asset-type: uint, amount: uint }),
    gold-cost: uint,
    level-requirement: uint,
    is-active: bool
  }
)

;; Player data
(define-map player-data
  { player: principal }
  {
    level: uint,
    experience: uint,
    gold-earned: uint,
    items-crafted: uint,
    last-login: uint,
    total-playtime: uint
  }
)

;; Asset trading system
(define-map asset-trades
  { trade-id: uint }
  {
    seller: principal,
    asset-type: uint,
    amount: uint,
    price-per-unit: uint,
    total-price: uint,
    currency-type: (string-ascii 16), ;; "STX", "GOLD", "SILVER", "GEMS"
    is-active: bool,
    created-at: uint,
    expires-at: (optional uint)
  }
)

(define-data-var trade-counter uint u0)
(define-data-var recipe-counter uint u0)

;; Asset enhancement system
(define-map enhanced-assets
  { owner: principal, asset-type: uint, instance-id: uint }
  {
    enhancement-level: uint,
    bonus-stats: {
      attack: uint,
      defense: uint,
      speed: uint,
      durability: uint,
      magic: uint
    },
    enhanced-at: uint
  }
)

(define-data-var enhancement-counter uint u0)

;; Constants
(define-constant ERR-NOT-AUTHORIZED (err u401))
(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-INSUFFICIENT-BALANCE (err u400))
(define-constant ERR-INVALID-AMOUNT (err u402))
(define-constant ERR-GAME-INACTIVE (err u403))
(define-constant ERR-INSUFFICIENT-LEVEL (err u405))
(define-constant ERR-NOT-TRADEABLE (err u406))
(define-constant ERR-INVALID-RECIPE (err u407))

;; Administrative functions
(define-public (set-game-state (active bool))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (var-set game-active active)
    (ok active)
  )
)

;; Create new asset type
(define-public (create-asset-type 
    (name (string-ascii 64)) 
    (description (string-ascii 256)) 
    (rarity uint) 
    (category (string-ascii 32))
    (attack uint) (defense uint) (speed uint) (durability uint) (magic uint)
    (max-supply (optional uint))
    (tradeable bool))
  (let ((asset-type (var-get next-asset-type)))
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (<= rarity u5) ERR-INVALID-AMOUNT)
    
    (map-set asset-metadata
      { asset-type: asset-type }
      {
        name: name,
        description: description,
        rarity: rarity,
        category: category,
        game-stats: {
          attack: attack,
          defense: defense,
          speed: speed,
          durability: durability,
          magic: magic
        },
        max-supply: max-supply,
        current-supply: u0,
        tradeable: tradeable,
        created-at: block-height,
        creator: tx-sender
      }
    )
    
    (var-set next-asset-type (+ asset-type u1))
    (ok asset-type)
  )
)

;; Mint assets to player
(define-public (mint-asset (recipient principal) (asset-type uint) (amount uint))
  (let (
    (metadata (unwrap! (map-get? asset-metadata { asset-type: asset-type }) ERR-NOT-FOUND))
    (current-balance (default-to u0 
      (get balance (map-get? asset-balances { owner: recipient, asset-type: asset-type }))
    ))
    (current-supply (get current-supply metadata))
  )
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (var-get game-active) ERR-GAME-INACTIVE)
    
    ;; Check max supply if set
    (match (get max-supply metadata)
      max-supply (asserts! (<= (+ current-supply amount) max-supply) ERR-INVALID-AMOUNT)
      true
    )
    
    ;; Update balances
    (map-set asset-balances
      { owner: recipient, asset-type: asset-type }
      { balance: (+ current-balance amount) }
    )
    
    ;; Update supply
    (map-set asset-metadata
      { asset-type: asset-type }
      (merge metadata { current-supply: (+ current-supply amount) })
    )
    
    (ok amount)
  )
)

;; Transfer assets between players
(define-public (transfer-asset (recipient principal) (asset-type uint) (amount uint))
  (let (
    (metadata (unwrap! (map-get? asset-metadata { asset-type: asset-type }) ERR-NOT-FOUND))
    (sender-balance (default-to u0 
      (get balance (map-get? asset-balances { owner: tx-sender, asset-type: asset-type }))
    ))
    (recipient-balance (default-to u0 
      (get balance (map-get? asset-balances { owner: recipient, asset-type: asset-type }))
    ))
  )
    (asserts! (get tradeable metadata) ERR-NOT-TRADEABLE)
    (asserts! (>= sender-balance amount) ERR-INSUFFICIENT-BALANCE)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (var-get game-active) ERR-GAME-INACTIVE)
    
    ;; Update sender balance
    (map-set asset-balances
      { owner: tx-sender, asset-type: asset-type }
      { balance: (- sender-balance amount) }
    )
    
    ;; Update recipient balance
    (map-set asset-balances
      { owner: recipient, asset-type: asset-type }
      { balance: (+ recipient-balance amount) }
    )
    
    (ok amount)
  )
)

;; Create crafting recipe
(define-public (create-recipe 
    (result-asset uint) 
    (result-amount uint)
    (required-assets (list 5 { asset-type: uint, amount: uint }))
    (gold-cost uint)
    (level-requirement uint))
  (let ((recipe-id (+ (var-get recipe-counter) u1)))
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (is-some (map-get? asset-metadata { asset-type: result-asset })) ERR-NOT-FOUND)
    
    (map-set crafting-recipes
      { recipe-id: recipe-id }
      {
        result-asset: result-asset,
        result-amount: result-amount,
        required-assets: required-assets,
        gold-cost: gold-cost,
        level-requirement: level-requirement,
        is-active: true
      }
    )
    
    (var-set recipe-counter recipe-id)
    (ok recipe-id)
  )
)

;; Craft item using recipe
(define-public (craft-item (recipe-id uint))
  (let (
    (recipe (unwrap! (map-get? crafting-recipes { recipe-id: recipe-id }) ERR-NOT-FOUND))
    (player (default-to 
      { level: u1, experience: u0, gold-earned: u0, items-crafted: u0, last-login: u0, total-playtime: u0 }
      (map-get? player-data { player: tx-sender })
    ))
    (gold-balance (ft-get-balance game-gold tx-sender))
  )
    (asserts! (get is-active recipe) ERR-INVALID-RECIPE)
    (asserts! (>= (get level player) (get level-requirement recipe)) ERR-INSUFFICIENT-LEVEL)
    (asserts! (>= gold-balance (get gold-cost recipe)) ERR-INSUFFICIENT-BALANCE)
    
    ;; Check and consume required assets
    (try! (consume-crafting-materials (get required-assets recipe)))
    
    ;; Consume gold
    (if (> (get gold-cost recipe) u0)
      (try! (ft-burn? game-gold (get gold-cost recipe) tx-sender))
      true
    )
    
    ;; Give result asset
    (try! (mint-asset tx-sender (get result-asset recipe) (get result-amount recipe)))
    
    ;; Update player stats
    (map-set player-data
      { player: tx-sender }
      (merge player { items-crafted: (+ (get items-crafted player) u1) })
    )
    
    (ok (get result-asset recipe))
  )
)

;; Helper function to consume crafting materials
(define-private (consume-crafting-materials (materials (list 5 { asset-type: uint, amount: uint })))
  (fold check-and-consume-material materials (ok true))
)

(define-private (check-and-consume-material 
    (material { asset-type: uint, amount: uint }) 
    (previous-result (response bool uint)))
  (match previous-result
    success (let (
      (current-balance (default-to u0 
        (get balance (map-get? asset-balances { owner: tx-sender, asset-type: (get asset-type material) }))
      ))
    )
      (if (>= current-balance (get amount material))
        (begin
          (map-set asset-balances
            { owner: tx-sender, asset-type: (get asset-type material) }
            { balance: (- current-balance (get amount material)) }
          )
          (ok true)
        )
        ERR-INSUFFICIENT-BALANCE
      )
    )
    error (err error)
  )
)

;; Enhance asset
(define-public (enhance-asset (asset-type uint) (enhancement-type (string-ascii 16)))
  (let (
    (current-balance (default-to u0 
      (get balance (map-get? asset-balances { owner: tx-sender, asset-type: asset-type }))
    ))
    (enhancement-id (+ (var-get enhancement-counter) u1))
    (gold-cost u1000) ;; Fixed cost for enhancement
  )
    (asserts! (>= current-balance u1) ERR-INSUFFICIENT-BALANCE)
    (asserts! (>= (ft-get-balance game-gold tx-sender) gold-cost) ERR-INSUFFICIENT-BALANCE)
    
    ;; Consume one asset and gold
    (map-set asset-balances
      { owner: tx-sender, asset-type: asset-type }
      { balance: (- current-balance u1) }
    )
    (try! (ft-burn? game-gold gold-cost tx-sender))
    
    ;; Create enhanced version
    (map-set enhanced-assets
      { owner: tx-sender, asset-type: asset-type, instance-id: enhancement-id }
      {
        enhancement-level: u1,
        bonus-stats: {
          attack: (if (is-eq enhancement-type "attack") u10 u0),
          defense: (if (is-eq enhancement-type "defense") u10 u0),
          speed: (if (is-eq enhancement-type "speed") u10 u0),
          durability: (if (is-eq enhancement-type "durability") u10 u0),
          magic: (if (is-eq enhancement-type "magic") u10 u0)
        },
        enhanced-at: block-height
      }
    )
    
    (var-set enhancement-counter enhancement-id)
    (ok enhancement-id)
  )
)

;; Currency management
(define-public (mint-currency (recipient principal) (currency (string-ascii 16)) (amount uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    
    (if (is-eq currency "GOLD")
      (ft-mint? game-gold amount recipient)
      (if (is-eq currency "SILVER")
        (ft-mint? game-silver amount recipient)
        (if (is-eq currency "GEMS")
          (ft-mint? game-gems amount recipient)
          ERR-NOT-FOUND
        )
      )
    )
  )
)

;; Player experience and leveling
(define-public (gain-experience (amount uint))
  (let (
    (player (default-to 
      { level: u1, experience: u0, gold-earned: u0, items-crafted: u0, last-login: block-height, total-playtime: u0 }
      (map-get? player-data { player: tx-sender })
    ))
    (new-exp (+ (get experience player) amount))
    (new-level (+ (get level player) (/ new-exp u1000))) ;; Level up every 1000 exp
  )
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    
    (map-set player-data
      { player: tx-sender }
      (merge player { 
        experience: (mod new-exp u1000),
        level: new-level,
        last-login: block-height 
      })
    )
    (ok new-level)
  )
)

;; Read-only functions
(define-read-only (get-asset-balance (owner principal) (asset-type uint))
  (default-to u0 
    (get balance (map-get? asset-balances { owner: owner, asset-type: asset-type }))
  )
)

(define-read-only (get-asset-metadata (asset-type uint))
  (map-get? asset-metadata { asset-type: asset-type })
)

(define-read-only (get-player-data (player principal))
  (map-get? player-data { player: player })
)

(define-read-only (get-recipe (recipe-id uint))
  (map-get? crafting-recipes { recipe-id: recipe-id })
)

(define-read-only (get-enhanced-asset (owner principal) (asset-type uint) (instance-id uint))
  (map-get? enhanced-assets { owner: owner, asset-type: asset-type, instance-id: instance-id })
)

(define-read-only (get-game-info)
  {
    active: (var-get game-active),
    total-asset-types: (- (var-get next-asset-type) u1),
    total-recipes: (var-get recipe-counter),
    owner: (var-get contract-owner)
  }
)