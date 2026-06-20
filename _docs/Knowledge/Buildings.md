# Knowledge: Buildings

> Quick reference for developers working on building features. Read time: ~2 minutes.

---

## Overview

Buildings are the player's primary tool. They produce gear, shelter heroes, and generate income. Each building type serves a specific function in the economic loop.

---

## Important Concepts

| Building | Function | Revenue |
|---|---|---|
| Weaponsmith | Crafts weapons | Indirect (via shop sales) |
| Armorer | Crafts armor & shields | Indirect (via shop sales) |
| Alchemy Lab | Brews potions | Indirect (via shop sales) |
| General Shop | Sells items to heroes | Direct item sales |
| Inn / Tavern | Heroes rest & socialize | Rent income |
| Market Stall | Buys loot from heroes | Cheap material acquisition |
| Hospital | Heals defeated heroes | Recovery fee |
| Repair Bench | Restores gear durability | Repair fees |

---

## Key Gameplay Rules

- Buildings upgrade through tiers, gated by town level and gold.
- Higher tiers = better recipes, more output, lower craft times.
- Town upgrades can gate zone access (Tier 3 requires town upgrade + Elite rank).
- `HeroCap = TownLevel x 5` — building upgrades raise town level.
- Repair Bench upgrades reduce `repairDiscount()`, lowering hero repair fees.
- Hospital upgrades reduce recovery time.

---

## Dependencies

| This system depends on | For |
|---|---|
| EconomyService | Gold transactions |
| CraftingService | Recipe processing |
| HeroService | Hero cap, building usage |
| TownService | Town level, upgrade gates |

---

## Files to Read Before Editing

1. `Knowledge/Buildings.md` (this file)
2. `GDD/08_Buildings.md` — full building design
3. `GDD/09_Crafting.md` — crafting flow
4. `GDD/07_Economy.md` — revenue/expense context

---

## Common Mistakes

- Forgetting that Repair Bench upgrades affect `repairDiscount()` in EconomyService.
- Not gating building upgrades behind town level.
- Adding buildings without considering their economic impact on the gold flow.

---

## Future Expansion

- Mood facilities (gardens, statues) for town-wide morale
- New building types as town levels up
- Building placement/layout system
