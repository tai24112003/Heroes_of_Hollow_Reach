# Knowledge: Combat

> Quick reference for developers working on combat features. Read time: ~3 minutes.

---

## Overview

Combat is fully autonomous and server-side. Heroes auto-fight monsters using stat-based math — no physics, no parts spawned for offscreen fights. Combat drives the economy: all gold enters the system through monster kills.

---

## Important Concepts

| Concept | Summary |
|---|---|
| Effective Stats | Base stats + gear bonuses scaled by item condition |
| Condition Scaling | Worn gear fights worse (stats x condition) |
| Monster Rewards | Gold, loot, XP defined per monster type and zone tier |
| Retreat | Hero flees at HP < 30% (Brave: 15%) |
| Hospitalize | HP = 0 → Hospital, not death. Recovery = RECOVER_BASE x zone.tier |

---

## Key Gameplay Rules

- Combat runs as arithmetic on stats — never spawn parts for offscreen hunting.
- All combat is server-authoritative. Client only displays results.
- Monster rewards are the ONLY source of new gold in the economy.
- A hero should afford ~1 meaningful upgrade per few hunts, not per kill.
- Elites drop x3 gold and x4 XP with 60% loot chance.

---

## Dependencies

| This system depends on | For |
|---|---|
| HeroService | Hero state, stats, equipment |
| EquipmentAI | Effective score (condition-scaled) |
| EconomyService | Repair fees on return |
| EventBus | HeroKilledMonster, HeroDefeated events |
| GoalService | Kill-count progress |
| FameService | Boss kill fame |

---

## Public APIs (Server)

| Function | Purpose |
|---|---|
| `CombatService.effectiveStats(hero)` | Condition-scaled stats |
| `CombatService.resolveStep(hero, dt)` | One combat tick |
| `CombatService.hospitalize(hero, zone)` | Defeat handling |
| `CombatService.applyWear(hero)` | Reduce gear condition post-hunt |

---

## Configuration (Config.lua)

| Key | Default | Purpose |
|---|---|---|
| WEAR_PER_HUNT | 0.01 | Condition lost per hunt |
| RECOVER_BASE | 60s x tier | Hospital recovery time |
| MOOD_HOSPITALIZED | -12 | Defeat mood hit |
| RETREAT_PCT_DEFAULT | 0.30 | Flee threshold |

---

## Files to Read Before Editing

1. `Knowledge/Combat.md` (this file)
2. `GDD/05_Combat.md` — reward tables and design
3. `TDD/05_CombatService.md` — implementation code
4. `TDD/03_DataModel.md` — Hero and ItemInstance types

---

## Common Mistakes

- Using `hero.stats` directly instead of `CombatService.effectiveStats(hero)` — misses gear condition scaling.
- Forgetting to fire EventBus events after kills/defeats — breaks goals, fame, and event log.
- Spawning 3D parts for offscreen combat — causes performance problems.
- Adding gold sources outside of monster drops — breaks the economy model.

---

## Future Expansion

- Dungeon room-by-room combat (via PartyService)
- Raid boss multi-phase combat
- Skill effects in combat resolution
- Hardcore permadeath mode
