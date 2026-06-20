# Knowledge: Hero System

> Quick reference for developers working on hero-related features. Read time: ~4 minutes.

---

## Overview

Heroes are autonomous agents that the player never directly controls. They run a state machine (Rest → Shop → Travel → Hunt → Return), make their own decisions about what to buy and where to hunt, and generate emergent stories through traits, personality, mood, goals, and relationships.

---

## Important Concepts

| Concept | Summary |
|---|---|
| State Machine | 6 states: Resting, Shopping, Travelling, Hunting, Retreating, Hospitalized |
| Traits | Fixed permanent modifiers (Brave, Lucky, Greedy, Genius, Lazy) |
| Personality | Behavioural bias (Aggressive, Cautious, Explorer, Competitive) |
| Wealth Class | Spending disposition: Frugal (x0.8), Normal (x1.0), Spender (x1.2) |
| Mood | 0-100 value affecting buying and zone choice. Decays toward 50 |
| Fame | 0-1000 score affecting discounts, visitors, quests, recruit quality |
| Goals | 1-2 personal ambitions with progress tracking |

---

## Key Gameplay Rules

- Heroes NEVER take direct orders — player influence is indirect (gear, buildings, pricing).
- `HeroCap = TownLevel x 5` — hard limit on hero population.
- New heroes arrive every 10 min (20% base chance, boosted by Town Fame).
- Defeated heroes go to Hospital, NOT permadeath (MVP).
- Hospitalized mood hit: -12. Recovery scales with zone tier.
- MVP heroes do NOT quit the town (leaving is post-MVP).

---

## Dependencies

| This system depends on | For |
|---|---|
| Zone Selection AI | Deciding where to hunt |
| EquipmentAI | Deciding what to buy |
| CombatService | Resolving hunts |
| EconomyService | Gold transactions, repair fees |
| GoalService | Progress tracking |
| FameService | Fame effects |

---

## Public APIs (Server)

| Function | Purpose |
|---|---|
| `HeroService.transition(hero, state)` | Change state (stamps timer) |
| `HeroService.chooseZone(hero)` | Zone Score selection |
| `HeroService.tick(hero, dt)` | Per-tick update |
| `HeroService.checkStuck(hero)` | Failsafe watchdog |
| `HeroService.generate(params)` | Create new hero |
| `HeroService.get(id)` | Fetch hero by id |
| `HeroService.returnToTown(hero)` | Force teleport to town |
| `SpawnerService.tryArrival()` | Attempt hero spawn |

---

## Configuration (Config.lua)

| Key | Default | Purpose |
|---|---|---|
| HERO_CAP_PER_LEVEL | 5 | Heroes per town level |
| ARRIVAL_INTERVAL | 600s | Spawn check interval |
| ARRIVAL_BASE | 0.20 | Base spawn chance |
| STATE_TIMEOUTS | per-state | Stuck failsafe limits |
| RETREAT_PCT_DEFAULT | 0.30 | HP flee threshold |
| RETREAT_PCT_BRAVE | 0.15 | Brave trait override |

---

## Related Systems

- **Zone AI** → determines hunt destination
- **Equipment** → determines buying behavior
- **Combat** → resolves hunting outcomes
- **Mood** → affects spending and zone choice
- **Goals** → personal ambitions and story arcs
- **Fame** → reputation effects

---

## Files to Read Before Editing

1. `Knowledge/Hero.md` (this file)
2. `GDD/03_HeroSystem.md` — full design spec
3. `TDD/04_HeroService.md` — implementation details
4. `TDD/03_DataModel.md` — Hero data shape

---

## Common Mistakes

- Forgetting to call `HeroService.transition()` — bypassing it skips the timer stamp and breaks stuck detection.
- Adding a new state without adding it to STATE_TIMEOUTS (except Hospitalized which is intentionally excluded).
- Sending hero data to the client directly instead of through StateReplicator.
- Hard-coding values instead of reading from Config.lua.

---

## Future Expansion

- Classes 4-5 (Cleric, Rogue) in Stage 2
- Lovers/Family relationships (post-MVP)
- Hero quitting on sustained Miserable mood (post-MVP)
- Hardcore permadeath mode (opt-in, post-MVP)
