# Knowledge: Crafting

> Quick reference for developers working on crafting. Read time: ~2 minutes.

---

## Overview

Crafting converts monster loot (raw materials) into sellable gear and consumables. It is the production side of the economic loop: Materials → Workshop → Shop → Heroes.

---

## Important Concepts

| Concept | Summary |
|---|---|
| Crafting Flow | Materials → Recipe + Time + Gold → Finished Item → Shop |
| Workshops | Weaponsmith, Armorer, Alchemy Lab |
| Recipe Unlocks | Gated by town level and building tier |
| Rarity Tiers | Common → Uncommon → Rare → Epic → Legendary |
| Craft Queue | Items take time; higher-tier buildings craft faster |

---

## Key Gameplay Rules

- Higher-tier recipes require rarer materials from deeper zones.
- Recipe unlock costs are a player gold sink.
- Workshop upgrades reduce craft time and unlock new recipes.
- Finished items go to General Shop where heroes buy them.
- Pricing is the player's decision (within Value Ratio limits).

---

## Dependencies

| This system depends on | For |
|---|---|
| Data/Items.lua | Recipe definitions |
| TownService | Building tiers, recipe gates |
| EconomyService | Material costs, gold transactions |
| CombatService | Material source (monster drops) |

---

## Files to Read Before Editing

1. `Knowledge/Crafting.md` (this file)
2. `GDD/09_Crafting.md` — crafting design
3. `GDD/08_Buildings.md` — workshop buildings

---

## Common Mistakes

- Not gating recipes behind building tier.
- Forgetting craft time — items should not be instant.
- Making high-tier items too cheap to craft.

---

## Future Expansion

- Deeper recipe trees per workshop
- Material refinement chain
- Auto-craft queues
