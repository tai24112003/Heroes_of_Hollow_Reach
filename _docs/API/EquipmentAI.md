# EquipmentAI — API Contract

> **Layer:** 2 (Utility) | **Init Phase:** N/A (stateless) | **Authority:** Server

---

## Purpose

EquipmentAI is a stateless scoring and decision module — NOT a service. It owns the Equipment Score formula, the Need Score formula, the Value Ratio gate, and the buy decision logic. It has no `.init()`, no per-player state, and no EventBus subscriptions.

**Responsibilities:**
- Calculate Equipment Score for items (raw and condition-scaled)
- Evaluate whether a hero wants to buy a specific item (Need Score + Value Gate)
- Apply wealth, personality, mood, trait, and fame modifiers to buy decisions
- Provide the Value Ratio anti-exploit gate

**Ownership:** Score formulas, buy decision logic. Owns no mutable state.

**Dependencies:** Types (L0), Config (L1 — EQUIP_WEIGHTS, BUY_THRESHOLD, MIN_VALUE_RATIO, FAME_BUY_K), Data/Items (L3).

**Initialization:** None. Stateless module — `require()` returns the function table immediately.

**Architectural note:** EquipmentAI lives in `ServerScriptService/Services/` for developer proximity but is architecturally Layer 2 (Utility). It is the only exception to the `*Service` naming convention. See ArchitectureRules SVC-01.

---

## Public API

---

### `EquipmentAI.rawScore(itemId: string): number`

**Purpose:** Calculate the raw Equipment Score for an item template (always at condition 1.0). Used for shop item comparison and Value Ratio.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| itemId | string | The item template ID from Data/Items |

**Return type:** `number` — raw equipment score.

**Possible errors:** Returns 0 if itemId not found in Items table. Warns.

**Side effects:** None. Pure function.

**Authority:** Server only (items data is server-side).

**Thread safety:** Pure, stateless — safe to call from any context.

**Performance:** O(1). Four multiplications + additions.

**Example usage:**
```lua
local score = EquipmentAI.rawScore("iron_sword")
-- score = ATK*1.0 + DEF*0.8 + CRIT*1.5 + HP*0.1
```

---

### `EquipmentAI.score(itemId: string, condition: number?): number`

**Purpose:** Calculate Equipment Score scaled by condition. Shop items use condition 1.0 (default); equipped items use their current condition.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| itemId | string | The item template ID |
| condition | number? | Condition multiplier (0.0 to 1.0). Defaults to 1.0 |

**Return type:** `number` — condition-scaled equipment score.

**Possible errors:** Returns 0 if itemId not found.

**Side effects:** None. Pure function.

**Authority:** Server only.

**Thread safety:** Pure, stateless.

**Performance:** O(1).

**Example usage:**
```lua
local shopScore = EquipmentAI.score("iron_sword") -- condition 1.0
local wornScore = EquipmentAI.score("iron_sword", 0.7) -- worn
```

---

### `EquipmentAI.scoreInstance(inst: ItemInstance?): number`

**Purpose:** Calculate Equipment Score for an equipped item instance, using its current condition. Returns 0 for nil (empty slot).

**Parameters:**
| Name | Type | Description |
|---|---|---|
| inst | ItemInstance? | The equipped item instance, or nil for empty slot |

**Return type:** `number` — condition-scaled score, or 0 for nil.

**Side effects:** None. Pure function.

**Authority:** Server only.

**Thread safety:** Pure, stateless.

**Performance:** O(1).

**Example usage:**
```lua
local currentScore = EquipmentAI.scoreInstance(hero.equipment.weapon)
```

---

### `EquipmentAI.wantsToBuy(hero: Hero, item: ShopItem): boolean`

**Purpose:** The master buy decision. Checks Value Ratio gate, calculates Need Score with all modifiers, compares against BUY_THRESHOLD, and verifies affordability.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| hero | Hero | The hero considering the purchase |
| item | ShopItem | The shop item with `{ id, slot, price, stats }` |

**Return type:** `boolean` — true if hero decides to buy.

**Possible errors:** Returns false for unknown item slots. Returns false if item.price <= 0.

**Side effects:** None. Pure decision — does not execute the purchase.

**Authority:** Server only.

**Thread safety:** Pure, stateless.

**Performance:** O(1). Called during Shopping state for each shop item — may be called multiple times per hero per shopping pass.

**Example usage:**
```lua
for _, item in EconomyService.getShopStock(player) do
    if EquipmentAI.wantsToBuy(hero, item) then
        EconomyService.buyItem(player, hero, item)
        break
    end
end
```

**Decision flow:**
1. If consumable → delegate to `wantsConsumable()`
2. Value Ratio gate: `rawScore(item.id) / item.price < MIN_VALUE_RATIO` → reject
3. Upgrade check: `rawScore(item.id) - scoreInstance(equipped)` → must be positive
4. Need Score: `upgrade * personalityMod * moodMod * traitMod * wealthMod * (1 + fame * FAME_BUY_K)`
5. Final: `need > BUY_THRESHOLD AND hero.gold >= item.price`

---

### `EquipmentAI.wealthMod(wealth: string): number`

**Purpose:** Return the spending modifier for a hero's wealth personality.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| wealth | string | "Frugal", "Normal", or "Spender" |

**Return type:** `number` — 0.8, 1.0, or 1.2 respectively. Defaults to 1.0 for unknown values.

**Side effects:** None. Pure lookup.

**Authority:** Server only.

**Performance:** O(1).

---

### `EquipmentAI.wantsConsumable(hero: Hero, item: ShopItem): boolean`

**Purpose:** Decide whether a hero wants to buy a consumable item (potions, scrolls). Separate from equipment logic because consumables don't compete with equipped items.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| hero | Hero | The hero considering the consumable |
| item | ShopItem | The consumable item |

**Return type:** `boolean`

**Possible errors:** Returns false for non-consumable items.

**Side effects:** None. Pure decision.

**Authority:** Server only.

**Performance:** O(1).

---

## Private API

### `_personalityMod(hero: Hero, slot: string): number`
Personality-driven slot preference (e.g., aggressive heroes favor weapon upgrades). Private because the modifier mapping is an internal tunable.

### `_moodMod(mood: number): number`
Maps mood value to buying modifier using mood bands. Private because the band thresholds are internal.

### `_traitMod(hero: Hero, item: ShopItem): number`
Applies trait-specific item preferences (e.g., Lucky heroes value CRIT items). Private because trait-to-item mappings are internal.

---

## Events Published

None. EquipmentAI is a pure decision module — it does not fire events. The service that acts on the decision (EconomyService) fires the relevant events.

---

## Events Consumed

None. Stateless utility — not event-driven.

---

## Data Ownership

**Owns:** Nothing. Stateless.

**May read:** Hero data (stats, equipment, gold, mood, fame, traits, personality, wealth), Items data (L3), Config tunables.

**Must never mutate:** Any data. EquipmentAI only computes scores and decisions — it never modifies hero tables, equipment, gold, or shop state.

---

## Dependencies

**Depends on:** Types (L0), Config (L1), Data/Items (L3).

**Forbidden:** No service dependencies. EquipmentAI must remain a pure utility callable by any Layer 4+ service without creating coupling. No EventBus subscriptions.

**Circular risk:** None. EquipmentAI is a leaf dependency.

---

## Error Handling

| Failure Mode | Recovery |
|---|---|
| Unknown itemId in rawScore | Return 0, warn |
| item.price = 0 in Value Ratio | Guard: math.max(1, item.price) to avoid division by zero |
| NaN in Need Score | Check result ~= result; return false (don't buy) |
| Unknown wealth string | Default to 1.0 modifier |
| Unknown personality | Default to 1.0 modifier |

**Logging:** `warn("[EquipmentAI]")` prefix.

**Assertions:** None. All inputs should be gracefully handled since EquipmentAI is called with hero data that may have edge-case values.

---

## Testing

**Unit tests:**
- rawScore calculates correctly with known stats and weights
- score applies condition multiplier correctly
- scoreInstance returns 0 for nil
- wantsToBuy rejects when Value Ratio below threshold
- wantsToBuy rejects when item is not an upgrade
- wantsToBuy rejects when hero can't afford
- wantsToBuy accepts when all gates pass
- wealthMod returns correct values for each wealth type
- wealthMod defaults to 1.0 for unknown strings

**Integration tests:**
- Shopping cycle: hero evaluates multiple items and buys the best one
- Value Ratio prevents purchase of grossly overpriced items
- Fame modifier increases buying threshold

**Edge cases:**
- Item with all zero stats (score = 0)
- Hero with no equipment (all nil slots — everything is an upgrade)
- Hero with gold = 0 (can't afford anything)
- Item price = 0 (division by zero in Value Ratio)
- Mood = 0 (Miserable — modifier = 0.5)
- Fame = 1000 (maximum fame boost)

**Stress tests:**
- 30 heroes evaluating 20 shop items each — 600 wantsToBuy calls per shopping pass

---

## Performance Notes

**Complexity:** All functions O(1). wantsToBuy involves ~10 multiplications.

**Hot path:** wantsToBuy is called during Shopping state for each hero × each shop item. Must be allocation-free.

**Memory:** Zero persistent memory. Stateless.

**Optimization:** Pre-compute rawScore for all shop items once when stock changes (scores don't change until stock rotates). Cache in EconomyService.
