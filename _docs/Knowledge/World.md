# Knowledge: World & Zones

> Quick reference for developers working on zones and world progression. Read time: ~2 minutes.

---

## Overview

The world is a set of tiered hunting zones. Heroes choose zones using the Zone Score algorithm. Higher tiers offer better rewards but require higher hero rank and town progression.

---

## Important Concepts

| Tier | Example | Gate | Monster Gold | Loot Chance |
|---|---|---|---|---|
| T1 | Greenwood Fields | From start | 5-15 | 15-20% |
| T2 | Shadow Marsh | Veteran rank | 25-40 | 30% |
| T3 | Emberpeak Caves | Town upgrade + Elite | 60-90 | 35% |
| Dungeon | The Sunken Vault | Party required | 300-600 | Guaranteed rare |
| Raid | The Reach Wyrm | Legendary + max town | 1500-3000 | Guaranteed epic |

---

## Key Gameplay Rules

- Each zone defines: power, rewardValue, monster table, tier, unlock requirements.
- Zone Score = RewardValue x PersonalityBias x MoodFactor x Confidence - DangerPenalty.
- Zone power of 0 must be guarded: `math.max(1, zone.power)` prevents division by zero.
- Zones are scored ONCE per town departure, not per tick.
- Locked zones are excluded from scoring entirely.

---

## Dependencies

| This system depends on | For |
|---|---|
| Data/Zones.lua | Zone definitions |
| HeroService | Zone Score calculation |
| TownService | Zone unlock gates |
| Progression system | Rank-based gates |

---

## Files to Read Before Editing

1. `Knowledge/World.md` (this file)
2. `GDD/10_World.md` — zone design
3. `GDD/04_ZoneSelectionAI.md` — Zone Score algorithm
4. `TDD/04_HeroService.md` — chooseZone() code

---

## Common Mistakes

- Setting zone.power to 0 — causes NaN in Zone Score calculation.
- Not defining rewardValue — Zone Score becomes 0 for the zone.
- Adding zones without setting proper unlock gates.

---

## Future Expansion

- New zone tiers beyond T3
- Zone events (weather, invasions)
- Dynamic zone difficulty scaling
