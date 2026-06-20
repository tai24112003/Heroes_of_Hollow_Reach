# Knowledge: Fame & Reputation

> Quick reference for developers working on fame features. Read time: ~2 minutes.

---

## Overview

Fame (0-1000) tracks a hero's legendary status. It actively affects gameplay: shop discounts, visitor attraction, quest unlocks, and recruit quality. Town Fame (sum of all heroes) gates prestige content.

---

## Important Concepts

| Source | Fame Gained |
|---|---|
| Boss kill | +100 |
| Rare/epic drop | +25 |
| Legendary rank | +250 |
| Dungeon clear | +60 |
| Goal completed | +40 |

| Effect | Mechanism |
|---|---|
| Shop discounts | `1 - fame x FAME_DISCOUNT_K`, floored at MIN_PRICE_MULTIPLIER |
| Visitors | Famous heroes draw transient buyers |
| Quests | High fame unlocks special commissions |
| Recruit quality | Town Fame raises arrival quality |
| Prestige gate | Town Fame threshold for Rank S |

---

## Key Rules

- Fame clamped to 0-1000.
- Discount floor: MIN_PRICE_MULTIPLIER (0.5) — items are NEVER free.
- Without the floor, fame 1000 could make Value Ratio infinite → economy collapse.
- Town Fame = sum of all hero Fame values.
- Fame is a pure event-bus subscriber — cheap, additive.

---

## Files to Read Before Editing

1. `Knowledge/Fame.md` (this file)
2. `GDD/14_FameReputation.md` — fame design
3. `TDD/10_FameGoalsPrestige.md` — FameService code

---

## Common Mistakes

- Removing MIN_PRICE_MULTIPLIER floor — makes items free at max fame.
- Not firing fame events from CombatService/PartyService — fame stops accumulating.
- Adding fame sources without considering the 1000 cap and economy effects.
