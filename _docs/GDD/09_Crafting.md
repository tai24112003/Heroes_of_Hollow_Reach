# Crafting System

Crafting is how the player converts raw materials (from monster loot) into sellable gear and consumables. It is the primary production loop that feeds the shop economy.

---

## Crafting Buildings

| Building | Produces | Key Decisions |
|---|---|---|
| Weaponsmith | Weapons (swords, bows, staves) | Recipe selection, queue management |
| Armorer | Armor & shields | Material allocation, tier management |
| Alchemy Lab | Potions & consumables | Keep heroes supplied for hunts |

---

## Crafting Flow

1. **Acquire materials** — heroes bring back loot from hunts; player buys at Market Stall.
2. **Select recipe** — choose what to craft from unlocked recipes at the appropriate workshop.
3. **Queue crafting** — items take time to produce; higher-tier buildings craft faster.
4. **Stock the shop** — finished items go to the General Shop for heroes to buy.
5. **Set prices** — within the fair-price band so heroes actually purchase (see [06_Equipment — Value Ratio](06_Equipment.md)).

---

## Recipe Unlocks

- Recipes unlock as the town levels up and buildings are upgraded.
- Higher-tier recipes require rarer materials from deeper zones.
- Recipe unlock costs are a player gold sink.

---

## Material Flow

```
Monster Drops  -->  Market Stall (buy cheap)  -->  Workshop  -->  Shop (sell to heroes)
                                                      |
                                              Recipe + Time + Gold
```

---

## Equipment Rarity Tiers

Crafted and dropped items follow the same rarity system:

- **Common** — basic stats, cheap materials
- **Uncommon** — moderate stats
- **Rare** — strong stats, requires T2+ materials
- **Epic** — powerful, requires T3+ materials and special recipes
- **Legendary** — best-in-slot, rare materials and high-tier workshops

---

## Related Documents

- **Required Reading Before Editing:** [08_Buildings](08_Buildings.md), [06_Equipment](06_Equipment.md)
- **Frequently Used Together:** [07_Economy](07_Economy.md), [05_Combat](05_Combat.md)
- **Never Edit Without Reading:** [06_Equipment](06_Equipment.md)
