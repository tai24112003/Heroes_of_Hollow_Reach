# Knowledge: Prestige & Endgame

> Quick reference for developers working on prestige. Read time: ~2 minutes.

---

## Overview

Prestige is an optional soft reset at Rank S that grants Legacy Points (LP) for permanent bonuses. It converts the endgame wall into a faster, stronger replay loop. Always optional — players who prefer continuous building never have to reset.

---

## Important Concepts

| Concept | Summary |
|---|---|
| Rank S Gate | Max town + Legendary hero + boss kill + Fame threshold |
| Legacy Points | LP = TownFame x K + heroes x LP + bosses x LP + tier x LP |
| Legacy Upgrades | 7 upgrades across 3 tiers (Coffers, Network, Craft, Heroes, Hall, Renowned, Eternal) |
| Hall of Legends | Keep ONE hero across prestige (most important upgrade) |
| Repair Relief | Legacy hero pays town-scaled repair fees (near-free at L1, full by L10) |
| Soft Reset | Clears town/roster/economy; preserves LP + upgrades + cosmetics |

---

## Key Rules

- LP stored in a NEVER-RESET section of the profile.
- `hero.isLegacy = true` flags a preserved hero for repair relief.
- Legacy repair relief: `TownService.level() / LEGACY_REPAIR_FULL_LEVEL`, clamped to [LEGACY_REPAIR_MIN, 1.0].
- Without repair relief, endgame gear bankrupts a reset town.
- Show projected LP before committing to prestige.
- Stage 2 feature — do NOT build until core game and endgame exist.

---

## Files to Read Before Editing

1. `Knowledge/Prestige.md` (this file)
2. `GDD/17_Endgame.md` — prestige design
3. `TDD/10_FameGoalsPrestige.md` — PrestigeService code
4. `TDD/11_SaveService.md` — soft reset persistence

---

## Common Mistakes

- Resetting Legacy data during prestige — permanent progress lost.
- Not setting `isLegacy = true` on preserved hero — repair relief doesn't apply.
- Forgetting repair relief entirely — legendary gear becomes a liability after reset.
- Making prestige mandatory — violates "always optional" principle.
