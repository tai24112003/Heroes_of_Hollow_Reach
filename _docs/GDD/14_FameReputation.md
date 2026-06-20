# Fame & Reputation

> v2.0 Fame was mostly a number. It now touches multiple systems, so a hero's legend has real gameplay weight.

---

## Hero Fame (0–1000)

| Fame Source | Fame Gained |
|---|---|
| Boss kill | +100 |
| Rare/epic drop | +25 |
| Reaching Legendary rank | +250 |
| Dungeon clear | +60 |
| Completing a hero goal | +40 (see [15_HeroGoals](15_HeroGoals.md)) |

---

## What Fame Now Does

| Effect | How it works |
|---|---|
| Hero popularity | Famous heroes draw town visitors who spend at shops |
| Special quests | High-fame heroes unlock unique commissions & events |
| Shop discounts | Famous heroes negotiate small discounts (and still buy more overall) |
| Recruit quality | High Town Fame attracts stronger, rarer arrivals (see [03_HeroSystem — Spawning](03_HeroSystem.md)) |
| Town reputation | Town Fame = sum of hero Fame; gates prestige content (see [17_Endgame](17_Endgame.md)) |

---

## Why Active Fame Is Worth It

By wiring Fame into visitors, quests, discounts, and recruiting, a famous hero visibly changes the town around them — turning a lucky rookie into "the famous one" and giving players a reason to chase legends. It reuses events you already fire, so the cost is low.

---

## Fame Discount Floor

The discount multiplies the price a hero pays. Without a floor, a high-fame hero could reach a 0x (free) price, which would make every Value Ratio infinite and let heroes take any item regardless of cost — collapsing the economy.

**MIN_PRICE_MULTIPLIER (0.5 is a safe start)** caps the best discount at 50% off, so fame is a perk, never an exploit.

---

## Town Fame

Town Fame = sum of all hero Fame values.

Town Fame affects:
- Hero arrival chance (higher = more frequent arrivals)
- Recruit quality (higher = stronger starting heroes)
- Prestige gating (Town Fame threshold required for Rank S)
- Visitor rate (famous towns attract more transient buyers)

---

## Related Documents

- **Required Reading Before Editing:** [03_HeroSystem](03_HeroSystem.md), [06_Equipment](06_Equipment.md)
- **Frequently Used Together:** [15_HeroGoals](15_HeroGoals.md), [17_Endgame](17_Endgame.md), [07_Economy](07_Economy.md)
- **Never Edit Without Reading:** [06_Equipment](06_Equipment.md)
