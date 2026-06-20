# Economy

The economy is the backbone of Heroes of Hollow Reach. All gold enters through monster kills and exits through gear purchases, repair fees, and hospital costs. The player's job is to capture hero gold through smart crafting and pricing.

---

## Money In / Money Out (Player Perspective)

| Player Income | Player Expense |
|---|---|
| Item sales to heroes (core revenue) | Buying/refining raw materials |
| Inn & facility rent/fees | Building construction & upgrades |
| Repair-bench fees | Recipe unlock costs |
| Buying loot cheap, refining, reselling | Hospital & recruitment costs |

---

## Gold Flow: Where It Comes From

All hero wealth originates from monster loot. See [05_Combat](05_Combat.md) for the exact reward tables by zone tier.

**Flow summary:**
1. Monsters drop gold and loot when killed.
2. Heroes accumulate gold and spend it at shops.
3. Player earns gold from hero purchases, repair fees, and facility rent.
4. Player spends gold on buildings, recipes, materials, and recruitment.

---

## The Three Gold Sinks

These keep inflation in check by draining hero gold at a rate proportional to their power.

| Sink | When Gold Drains | Tuning Lever | Details |
|---|---|---|---|
| Gear purchases | Heroes buy upgrades | BUY_THRESHOLD, prices | [06_Equipment](06_Equipment.md) |
| Repair fees | Heroes return from hunts | WEAR_PER_HUNT, baseValue | [06_Equipment — Durability](06_Equipment.md) |
| Hospital fees | Heroes are defeated | RECOVER cost, zone tier | [03_HeroSystem — Defeat](03_HeroSystem.md) |

### Balance Target

Across a typical hunting cycle, a hero should spend most of what it earns:
- Roughly one meaningful upgrade per few hunts — not one per kill.
- Steady small repair fees after every hunt.
- Occasional hospital bill on defeat.

If gold balances climb without limit, raise wear or lower drop ranges in [05_Combat](05_Combat.md).

---

## Anti-Exploit Measures

| Exploit | Prevention |
|---|---|
| Player sets absurd prices | Value Ratio rejects overpriced items (see [06_Equipment](06_Equipment.md)) |
| Heroes get infinitely rich | Durability repair fees scale with gear value |
| Player hoards cheap loot | Heroes generate demand naturally through the Need Score |
| Fame discount reaches 100% | MIN_PRICE_MULTIPLIER floor (see [14_FameReputation](14_FameReputation.md)) |

---

## Why the Economic Balance Matters

> If gear is too cheap, the player starves. If it's too expensive, heroes refuse it, stay weak, and stop spending.

This is the core tension the player navigates. Every economy tunable exists to keep this tension interesting without the simulation collapsing.

---

## Related Documents

- **Required Reading Before Editing:** [06_Equipment](06_Equipment.md), [05_Combat](05_Combat.md)
- **Frequently Used Together:** [08_Buildings](08_Buildings.md), [09_Crafting](09_Crafting.md)
- **Never Edit Without Reading:** [06_Equipment](06_Equipment.md), [05_Combat](05_Combat.md)
