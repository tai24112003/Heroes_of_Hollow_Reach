# Knowledge: Economy

> Quick reference for developers working on economy features. Read time: ~3 minutes.

---

## Overview

The economy is a closed loop: gold enters through monster kills, flows through hero purchasing, and exits through three sinks (gear purchases, repair fees, hospital fees). The player captures gold by crafting and selling gear at profitable-but-fair prices.

---

## Important Concepts

| Concept | Summary |
|---|---|
| Gold Source | Monster drops only — no other gold generation |
| Three Sinks | Gear purchases, repair fees, hospital fees |
| Value Ratio | EquipScore / Price — heroes refuse if < MIN_VALUE_RATIO (0.04) |
| Fair-Price Band | UI shows [FairPriceMax x 0.4, FairPriceMax x 0.8] |
| Wealth Classes | Frugal/Normal/Spender modify buying threshold |
| Fame Discount | Clamped to MIN_PRICE_MULTIPLIER (0.5) — never free |

---

## Key Gameplay Rules

- If gear is too cheap → player starves. Too expensive → heroes refuse, stay weak, stop spending.
- A hero should spend most of what it earns per hunting cycle.
- Repair fees scale with item baseValue — legendary gear costs more to maintain.
- If hero can't pay repair, gear condition stays low → stats scale down → natural soft cap.
- Player income sources: shop sales, inn rent, repair fees, hospital fees.
- Player expenses: materials, buildings, recipes, recruitment.

---

## Dependencies

| This system depends on | For |
|---|---|
| CombatService | Gold generation (monster drops) |
| EquipmentAI | Buy decisions, Value Ratio |
| HeroService | Hero gold, wealth class |
| TownService | Building upgrades, repair discount |
| FameService | Fame discount on prices |

---

## Public APIs (Server)

| Function | Purpose |
|---|---|
| `EconomyService.autoRepair(hero)` | Apply repair fees on return |
| `EconomyService.legacyRepairRelief(hero)` | Scale fees for Hall-of-Legends heroes |
| `PlayerEconomy.addIncome(amount)` | Track player earnings |

---

## Configuration (Config.lua)

| Key | Default | Purpose |
|---|---|---|
| BUY_THRESHOLD | 3.0 | How freely heroes buy |
| MIN_VALUE_RATIO | 0.04 | Rip-off rejection |
| WEAR_PER_HUNT | 0.01 | Repair fee driver |
| MIN_PRICE_MULTIPLIER | 0.5 | Fame discount floor |

---

## Files to Read Before Editing

1. `Knowledge/Economy.md` (this file)
2. `GDD/07_Economy.md` — money flow design
3. `GDD/06_Equipment.md` — Value Ratio, durability, pricing
4. `TDD/06_EquipmentAI.md` — buy decision code
5. `TDD/05_CombatService.md` — repair/wear code

---

## Common Mistakes

- Adding a new gold source outside monster drops — breaks inflation control.
- Forgetting MIN_PRICE_MULTIPLIER — fame discount can make items free, collapsing Value Ratio.
- Not scaling repair fees by item baseValue — makes legendary gear maintenance too cheap.
- Sending price/gold data to client as authoritative — security vulnerability.

---

## Future Expansion

- Option A durability (point-based) post-MVP
- Market dynamics (supply/demand pricing)
- Trade between heroes
