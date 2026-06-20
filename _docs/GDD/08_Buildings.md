# Buildings & Town Development

Buildings are the player's primary tool. They produce gear, shelter heroes, and generate income. Upgrading them unlocks better recipes and raises capacity.

---

## Building Types

| Building | Function | Player Action |
|---|---|---|
| Weaponsmith | Crafts weapons | Choose recipes, queue crafting |
| Armorer | Crafts armor & shields | Manage materials and tiers |
| Alchemy Lab | Brews potions & consumables | Keep heroes supplied |
| General Shop | Sells items to heroes | Set inventory and pricing (see [06_Equipment](06_Equipment.md)) |
| Inn / Tavern | Heroes rest & socialize | Upgrade for mood & recovery (rent income) |
| Market Stall | Buys raw loot from heroes | Acquire materials cheaply |
| Hospital | Heals defeated heroes | Upgrade to cut recovery time (see [03_HeroSystem](03_HeroSystem.md)) |
| Repair Bench | Restores gear durability | Heroes auto-pay repair fees (see [06_Equipment](06_Equipment.md)) |

---

## Town Development

- **Upgrade buildings** to higher tiers (better recipes, more output, lower craft times).
- **Unlock new building types** and crafting trees as the town levels up.
- **Raise the hero cap** — more residents = more economy and more stories.
  - `HeroCap = TownLevel x 5`
- **Build mood facilities** (gardens, statues, taverns) that lift town-wide morale (see [06_Equipment — Mood Bands](06_Equipment.md)).

---

## Building Upgrade Path

Each building progresses through tiers, gated by town level and gold:
- Higher tiers unlock better recipes and reduce craft times.
- Building upgrades are a major gold sink for the player.
- Some buildings gate zone access (e.g., certain town upgrades required for Tier 3 zones).

---

## Revenue Streams from Buildings

| Building | Revenue Source |
|---|---|
| General Shop | Item sales to heroes |
| Inn / Tavern | Rent / rest fees |
| Repair Bench | Repair fees from returning heroes |
| Hospital | Recovery fee (gold to speed healing) |
| Market Stall | Indirect — cheap materials for crafting |

---

## Related Documents

- **Required Reading Before Editing:** [07_Economy](07_Economy.md)
- **Frequently Used Together:** [09_Crafting](09_Crafting.md), [06_Equipment](06_Equipment.md)
- **Never Edit Without Reading:** [07_Economy](07_Economy.md)
