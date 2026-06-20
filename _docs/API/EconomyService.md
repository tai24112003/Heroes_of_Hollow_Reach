# EconomyService — API Contract

> **Layer:** 4 (Core) | **Init Phase:** 3 | **Authority:** Server

---

## Purpose

EconomyService owns all gold flow, the shop system, item pricing, repair fees, and player income tracking. It is the sole authority on gold mutations (except CombatService gold grants on monster kills — see CombatService.md).

**Responsibilities:**
- Manage player gold balance
- Manage shop stock (available items, quantities, prices)
- Execute item purchases (gold transfer, stock decrement, equipment assignment)
- Calculate and execute auto-repair fees when heroes return to town
- Apply legacy repair relief for prestige heroes
- Track player income for UI display
- Validate player-set prices on shop items

**Ownership:** Player gold, hero gold (spending), shop stock, shop prices, repair fees, player income tracking.

**Dependencies:** Types (L0), Config (L1 — MIN_VALUE_RATIO, WEAR_PER_HUNT), Data/Items (L3), TownService (L4 — repairDiscount, building tiers), EquipmentAI (L2 — score comparison), FameService (L5 — shopDiscount, read-only), EventBus (L6).

**Initialization:** Phase 3. Loads shop state and gold balances from DataService-provided profile data.

---

## Public API

---

### `EconomyService.init(player: Player, savedEconomy: EconomyState): ()`

**Purpose:** Initialize per-player economy state from saved data.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player |
| savedEconomy | EconomyState | `{ gold: number, shopStock: { ShopItem }, prices: { [string]: number } }` |

**Return type:** `()` (void)

**Side effects:** Populates internal economy state for this player.

**Authority:** Server only.

**Performance:** O(S) where S = shop stock size.

---

### `EconomyService.getGold(player: Player): number`

**Purpose:** Return the player's current gold balance.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player |

**Return type:** `number`

**Side effects:** None.

**Authority:** Server only.

**Performance:** O(1).

---

### `EconomyService.addGold(player: Player, amount: number, reason: string): ()`

**Purpose:** Add gold to the player's balance (shop income from hero purchases).

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player |
| amount | number | Gold to add (must be > 0) |
| reason | string | Audit trail: "sale", "repair_fee", etc. |

**Return type:** `()` (void)

**Possible errors:** Warns if amount <= 0.

**Side effects:** Modifies player gold. Fires EconomyUpdate to client.

**Authority:** Server only.

**Performance:** O(1).

---

### `EconomyService.getShopStock(player: Player): { ShopItem }`

**Purpose:** Return the current shop inventory for a player.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player |

**Return type:** `{ ShopItem }` — array of available items with prices and quantities.

**Side effects:** None. Returns read-only view.

**Authority:** Server only.

**Performance:** O(1).

---

### `EconomyService.buyItem(player: Player, hero: Hero, item: ShopItem): boolean`

**Purpose:** Execute a purchase: validate affordability + stock, transfer gold from hero to player, decrement stock, create ItemInstance, equip on hero.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player who owns the shop |
| hero | Hero | The hero buying the item |
| item | ShopItem | The item being purchased |

**Return type:** `boolean` — true if purchase succeeded.

**Possible errors:** Returns false if hero can't afford, item out of stock, or item not in shop. Warns on failure.

**Side effects:** Deducts hero.gold, increments player gold, decrements shop stock, creates ItemInstance(condition=1.0) in hero.equipment[slot], fires ItemSold event.

**Authority:** Server only.

**Thread safety:** Not concurrent-safe for the same hero (called within tick).

**Performance:** O(1).

**Example usage:**
```lua
if EquipmentAI.wantsToBuy(hero, item) then
    EconomyService.buyItem(player, hero, item)
end
```

---

### `EconomyService.setPrice(player: Player, itemId: string, price: number): boolean`

**Purpose:** Allow the player to set custom prices on shop items. Validates bounds.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The shop owner |
| itemId | string | The item to reprice |
| price | number | The new price (must be > 0, <= MAX_ITEM_PRICE) |

**Return type:** `boolean` — true if price was set.

**Possible errors:** Returns false for invalid price or unknown item. Silent return (client-facing remote).

**Side effects:** Updates shop price for this item. Fires EconomyUpdate to client.

**Authority:** Server only (RemoteEvent handler — all args validated).

**Performance:** O(1).

---

### `EconomyService.autoRepair(player: Player, hero: Hero): ()`

**Purpose:** Auto-repair all of a hero's equipment when returning to town. Charges a repair fee based on condition deficit and item value, modified by town repair discount and legacy relief.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The shop owner (receives repair fee income) |
| hero | Hero | The hero whose equipment needs repair |

**Return type:** `()` (void)

**Possible errors:** None. If hero can't afford full repair, pays what they can; condition stays below 1.0.

**Side effects:** Restores equipment condition to 1.0 (or partial if can't afford). Deducts hero.gold. Adds repair fee to player gold via addGold.

**Authority:** Server only.

**Thread safety:** Called during FSM transition — single-threaded.

**Performance:** O(E) where E = equipment slots (3).

**Example usage:**
```lua
-- Called by HeroService when hero arrives in town after Retreating
EconomyService.autoRepair(player, hero)
```

---

### `EconomyService.legacyRepairRelief(hero: Hero): number`

**Purpose:** Calculate repair cost multiplier for legacy (prestige) heroes. Lower-level towns pay less to maintain endgame gear.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| hero | Hero | The hero (checks isLegacy flag) |

**Return type:** `number` — multiplier between LEGACY_REPAIR_MIN (0.1) and 1.0. Returns 1.0 for non-legacy heroes.

**Side effects:** None. Pure calculation.

**Authority:** Server only.

**Performance:** O(1).

---

### `EconomyService.ownsShop(player: Player): boolean`

**Purpose:** Verify that a player has an active shop (used for RemoteEvent validation).

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player to check |

**Return type:** `boolean`

**Side effects:** None.

**Authority:** Server only.

**Performance:** O(1).

---

### `EconomyService.save(player: Player): EconomyState`

**Purpose:** Return serializable economy state for DataService persistence.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player |

**Return type:** `EconomyState` — `{ gold: number, shopStock: { ShopItem }, prices: { [string]: number } }`

**Side effects:** None.

**Authority:** Server only.

---

### `EconomyService.cleanup(player: Player): ()`

**Purpose:** Release per-player economy state on disconnect.

**Side effects:** Clears internal economy tables for this player.

**Authority:** Server only.

---

## Private API

### `_calculateRepairFee(hero: Hero, discount: number, relief: number): number`
Computes total repair cost across all equipment slots. Private because the fee formula is an internal concern.

### `_restockShop(player: Player): ()`
Refreshes shop inventory based on town level and crafting output. Private because restock logic is an internal economy cycle.

### `_applyFameDiscount(hero: Hero, price: number): number`
Applies the fame-based price discount via FameService.shopDiscount(). Private because discount application is internal to purchase flow.

---

## Events Published

| Event | Payload | When Fired | Subscribers |
|---|---|---|---|
| ItemSold | `{ player: Player, heroId: string, itemId: string, price: number, slot: string }` | After a successful purchase | FameService (visitors), EventLogService (economy), MoodService (small positive bump) |
| GoldEarned | `{ player: Player, heroId: string, amount: number, source: string }` | After gold is added to player balance | GoalService (earn-gold goals) |

---

## Events Consumed

None. EconomyService is called directly by other services during the tick (autoRepair by HeroService, buyItem by Shopping flow). It does not subscribe to EventBus events.

---

## Data Ownership

**Owns (sole writer):**
- Player gold balance
- Hero gold spending (deductions during purchases/repairs)
- Shop stock (items, quantities)
- Shop prices (player-set and default)
- Repair fee calculations
- Player income tracking

**May read:** Config tunables, Items data (L3), TownService.repairDiscount(), TownService.level(), FameService.shopDiscount(), hero equipment state.

**Must never mutate:** Hero state (owned by HeroService), hero base stats, hero equipment directly (assigns equipment through the purchase flow), building state (TownService), fame values, mood values.

---

## Dependencies

**Depends on:** Types (L0), Config (L1), Data/Items (L3), TownService (L4), EquipmentAI (L2), FameService (L5 — read-only shopDiscount), EventBus (L6).

**Forbidden:** CombatService (no reason to access). HeroService (no direct dependency — called BY HeroService during tick). No client modules.

**Circular risk:** None. EconomyService is called by HeroService but does not call HeroService.

---

## Error Handling

| Failure Mode | Recovery |
|---|---|
| Hero can't afford repair | Partial repair — pay what they can, condition stays < 1.0 |
| Invalid price from SetItemPrice remote | Silent return (remote validation) |
| Shop stock empty | Heroes skip Shopping state (nothing to buy) |
| Division by zero in Value Ratio | Handled by EquipmentAI, not EconomyService |

**Logging:** `warn("[EconomyService]")` prefix.

---

## Testing

**Unit tests:**
- buyItem deducts hero gold correctly
- buyItem adds player gold correctly
- buyItem decrements stock
- buyItem rejects when hero can't afford
- buyItem rejects when out of stock
- autoRepair restores condition to 1.0
- autoRepair charges correct fee with discount
- legacyRepairRelief returns 1.0 for non-legacy heroes
- legacyRepairRelief scales with town level for legacy heroes
- setPrice validates bounds

**Integration tests:**
- Full purchase flow: wantsToBuy → buyItem → ItemSold event → fame/mood subscribers react
- Repair cycle: hunt → wear → retreat → autoRepair → condition restored

**Edge cases:**
- Hero with 0 gold (can't buy or repair)
- All shop items at price 0
- Hero with all empty equipment slots (no repair cost)
- Legacy hero at town level 1 (maximum repair relief)
- Shop with 0 stock (nothing available)

**Stress tests:**
- 30 heroes shopping simultaneously — buyItem must handle concurrent stock decrements correctly

---

## Performance Notes

**Complexity:** O(1) for most operations. O(E) for autoRepair (E = 3 equipment slots).

**Hot path:** buyItem and autoRepair are called during Shopping/Retreating states. Not as hot as combat but should avoid allocations.

**Memory:** Per-player shop stock tables. At 20 items per shop × 20 players = 400 item entries. Negligible.

**Optimization:** Cache rawScores for shop items (only changes on restock).
