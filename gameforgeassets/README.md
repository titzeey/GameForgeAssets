# Semi-Fungible Game Assets Contract

A **Clarity smart contract** that implements a flexible system for managing **semi-fungible game assets**. It combines elements of **ERC-1155 style tokens**, fungible currencies, crafting, trading, and player progression for blockchain-based games.

---

## 🚀 Features

* **Multi-currency support**

  * Native fungible tokens: `GOLD`, `SILVER`, `GEMS`

* **Semi-fungible assets**

  * Unique asset types (weapons, armor, consumables, etc.)
  * Metadata includes rarity, stats, tradeability, and supply limits

* **Crafting system**

  * Recipes to combine assets and currency into new items
  * Level requirements and gold costs enforced

* **Enhancement system**

  * Upgrade assets into stronger versions with bonus stats
  * Instance-based enhanced assets

* **Player progression**

  * Tracks level, experience, gold earned, crafted items, and playtime
  * Automatic leveling (exp → levels)

* **Trading system (WIP)**

  * Map structure for posting trades (`asset-trades`)
  * Ready to be extended for in-game marketplaces

* **Admin controls**

  * Pause/unpause game
  * Create asset types
  * Mint assets and currencies

---

## 📦 Contract Structure

### **Data Variables**

* `contract-owner` – admin principal
* `next-asset-type` – counter for new assets
* `game-active` – flag to pause/resume gameplay
* `trade-counter`, `recipe-counter`, `enhancement-counter` – internal counters

### **Core Maps**

* `asset-balances` – player balances of semi-fungible assets
* `asset-metadata` – details and stats for each asset type
* `crafting-recipes` – recipes for crafting items
* `player-data` – tracks player progression
* `asset-trades` – (future) marketplace trades
* `enhanced-assets` – enhanced asset instances

---

## ⚡ Key Public Functions

### Admin

* `set-game-state(active)` → pause/unpause the game
* `create-asset-type(...)` → define new assets with metadata
* `mint-asset(recipient, asset-type, amount)` → issue new items
* `mint-currency(recipient, currency, amount)` → mint GOLD/SILVER/GEMS

### Player

* `transfer-asset(recipient, asset-type, amount)` → trade items with others
* `craft-item(recipe-id)` → craft items via recipes
* `enhance-asset(asset-type, enhancement-type)` → upgrade items
* `gain-experience(amount)` → gain EXP (admin-controlled, for quest/reward integration)

### Read-only

* `get-asset-balance(owner, asset-type)`
* `get-asset-metadata(asset-type)`
* `get-player-data(player)`
* `get-recipe(recipe-id)`
* `get-enhanced-asset(owner, asset-type, instance-id)`
* `get-game-info()`

---

## 🛡️ Error Codes

* `u400` → insufficient balance
* `u401` → not authorized
* `u402` → invalid amount
* `u403` → game inactive
* `u404` → not found
* `u405` → insufficient level
* `u406` → asset not tradeable
* `u407` → invalid recipe

---

## 🔮 Example Workflow

1. **Admin** creates a new asset type (e.g., *Iron Sword*).
2. **Admin** mints assets and distributes them to players.
3. Players **craft** advanced items using recipes (e.g., *Iron Sword + Gems → Magic Sword*).
4. Players **enhance** items, creating unique, instance-based versions.
5. Player stats update automatically (EXP, crafted items, etc.).

---

## 🛠️ Development & Deployment

* Written in **Clarity** for Stacks blockchain.
* Deploy via `clarinet deploy` or direct blockchain interaction.
* Extend with:

  * Full **marketplace** implementation (`asset-trades`)
  * Custom **quest/reward** logic for XP and currency distribution
  * Governance mechanics for decentralized admin control
