# Core Gameplay Loop

The game runs two interlocking loops. The Hero Loop is fully autonomous. The Player Loop is where the human acts. They feed each other continuously.

---

## The Hero Loop (Autonomous)

1. **Rest & Restock** — recovers HP, heals, re-buys consumables.
2. **Shop** — evaluates shop items via Need Score (see [06_Equipment](06_Equipment.md)) and the price Value Ratio.
3. **Depart** — picks the highest Zone Score zone for its level, personality, and mood (see [04_ZoneSelectionAI](04_ZoneSelectionAI.md)).
4. **Hunt** — auto-fights monsters, earns gold and loot, wears gear, pursues goals (see [15_HeroGoals](15_HeroGoals.md)).
5. **Return or Fall** — retreats when low, or is hospitalized if defeated (see [03_HeroSystem](03_HeroSystem.md)).
6. **React** — outcomes adjust mood, bonds, fame, goal progress; an event may be logged. Repeat.

---

## The Player Loop (Active)

1. **Observe** — read the event log, hero stats, moods, goals, and shop demand.
2. **Craft** — produce gear, potions, and materials at workshops (see [09_Crafting](09_Crafting.md)).
3. **Price & Stock** — set shop inventory and prices within what heroes will pay (see [06_Equipment](06_Equipment.md)).
4. **Invest** — upgrade buildings, unlock recipes, expand the town (see [08_Buildings](08_Buildings.md)).
5. **Influence** — assign zones, gift gear, build mood facilities (never direct control).

---

## The Economic Flywheel

| Step | What Happens | Feeds Into |
|---|---|---|
| 1. Player crafts gear | Workshops turn materials into sellable items | Shop inventory |
| 2. Heroes buy | Heroes buy upgrades they score as worth the price | Player gold + hero power |
| 3. Heroes hunt | Stronger gear = deeper zones, more loot | Loot + materials + XP |
| 4. Heroes return richer | Gold and rare drops re-enter the town | Hero spending power |
| 5. Player reinvests | Profit funds upgrades & recipes | Better gear (back to step 1) |

### The Balance That Makes or Breaks the Game

If gear is too cheap, the player starves. If it's too expensive, heroes refuse it (see [06_Equipment — Value Ratio](06_Equipment.md)), stay weak, and stop spending. Durability and hospital fees act as gold sinks so wealth never snowballs. Every number in the Equipment, Economy, and Combat documents exists to keep this tension tunable.

---

## Related Documents

- **Required Reading Before Editing:** [01_GameVision](01_GameVision.md)
- **Frequently Used Together:** [06_Equipment](06_Equipment.md), [07_Economy](07_Economy.md), [03_HeroSystem](03_HeroSystem.md)
- **Never Edit Without Reading:** [01_GameVision](01_GameVision.md)
