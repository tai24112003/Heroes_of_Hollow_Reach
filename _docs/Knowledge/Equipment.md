# Knowledge: Equipment

> Quick reference for developers working on equipment features. Read time: ~3 minutes.

---

## Overview

Equipment is the primary lever players use to strengthen heroes. Items are scored, priced, and evaluated by hero AI through three formulas: Equipment Score (how good?), Need Score (should I buy?), and Value Ratio (is it worth the price?).

---

## Important Concepts

| Concept | Summary |
|---|---|
| Equipment Score | ATK x1.0 + DEF x0.8 + CRIT x1.5 + HP x0.1 |
| Need Score | (ShopScore - EquippedScore) x personality x mood x trait x wealth |
| Value Ratio | EquipScore / Price — must be >= MIN_VALUE_RATIO |
| Condition | 0.0 to 1.0 — affects both score and combat stats |
| ItemInstance | Per-slot instance with itemId + condition (not a template) |
| Rarity Tiers | Common → Uncommon → Rare → Epic → Legendary |

---

## Key Gameplay Rules

- Shop items are always pristine (condition 1.0).
- Equipped items use current condition for scoring AND combat.
- Heroes compare pristine shop items against worn equipped items.
- BUY if: NeedScore > BUY_THRESHOLD AND ValueRatio >= MIN_VALUE_RATIO AND gold >= price.
- Gear loses WEAR_PER_HUNT (1%) condition per hunt.
- repairFee = baseValue x (1 - condition) x repairDiscount.
- Equipment slots: weapon, armor, accessory.

---

## Dependencies

| This system depends on | For |
|---|---|
| Items data (Data/Items.lua) | Item templates, stats, baseValue |
| HeroService | Hero stats, personality, mood, wealth |
| EconomyService | Transactions, repair fees |
| CombatService | Effective stats scaling |
| Config.lua | EQUIP_WEIGHTS, BUY_THRESHOLD, MIN_VALUE_RATIO |

---

## Public APIs (Server)

| Function | Purpose |
|---|---|
| `EquipmentAI.rawScore(itemId)` | Full-condition score |
| `EquipmentAI.score(itemId, condition)` | Condition-scaled score |
| `EquipmentAI.scoreInstance(inst)` | Score an equipped ItemInstance |
| `EquipmentAI.wantsToBuy(hero, item)` | Full buy decision |

---

## Files to Read Before Editing

1. `Knowledge/Equipment.md` (this file)
2. `GDD/06_Equipment.md` — full design with worked examples
3. `TDD/06_EquipmentAI.md` — implementation code
4. `TDD/03_DataModel.md` — ItemInstance type

---

## Common Mistakes

- Using rawScore for equipped items — misses condition scaling; use scoreInstance.
- Forgetting the Value Ratio check — heroes buy absurdly priced items.
- Not creating a new ItemInstance (condition 1.0) on purchase — reusing templates shares state.
- Hard-coding equipment weights instead of reading EQUIP_WEIGHTS from Config.

---

## Future Expansion

- Option A durability (point-based, post-MVP)
- Set bonuses for matched equipment
- Enchanting/upgrading system
- Accessory effects
