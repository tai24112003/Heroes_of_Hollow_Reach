# Config — Data Schema

> All tunable constants with types, defaults, ranges, and ownership.

---

## Purpose

Config defines every tunable constant used by the game's systems. Constants are split into two files per ArchitectureRules.md ARCH-04:
- **Client-safe:** `ReplicatedStorage/Shared/Config.lua` — values the client may see.
- **Server-only:** `ServerScriptService/ServerConfig.lua` — values the client must never see.

Config values are NOT persisted per-player. They are authored in code, shared across all players, and changed only via code updates.

**Source:** `_docs/TDD/13_ConfigSystem.md`, `_docs/Standards/ArchitectureRules.md` (ARCH-04)

---

## Ownership

| Owner | Scope |
|---|---|
| Config module (L1) | Read-only constants. No service owns Config — all services read from it |

---

## Simulation Constants

| Constant | Type | Default | Range | Unit | Location | Used By | Source |
|---|---|---|---|---|---|---|---|
| SIM_HZ | number | 2 | 1–10 | ticks/sec | Server | SimulationService | TDD/13 |
| HERO_HZ | number | 1 | 0.5–4 | hero-ticks/sec | Server | SimulationService (bucketed) | TDD/13 |
| REPLICATE_HZ | number | 8 | 4–30 | flushes/sec | Server | StateReplicator | TDD/13 |
| BUCKET_COUNT | integer | 4 | 2–8 | buckets | Server | SimulationService | TDD/13 |

---

## Hero Constants

| Constant | Type | Default | Range | Unit | Location | Used By | Source |
|---|---|---|---|---|---|---|---|
| BASE_HERO_CAP | integer | 5 | 3–10 | heroes | Shared | TownService, SpawnerService | TDD/13 |
| HERO_CAP_PER_LEVEL | integer | 2 | 1–5 | heroes/level | Shared | TownService | TDD/13 |
| MAX_LEVEL | integer | 50 | 20–100 | level | Shared | HeroService | GDD/12 |
| HP_REGEN_RATE | number | 5 | 1–20 | hp/tick | Server | HeroService | TDD/13 |
| STUCK_TIMEOUT_S | number | 120 | 30–300 | seconds | Server | HeroService.checkStuck | TDD/13 |
| STATE_TIMEOUTS | table | (per-state) | — | seconds | Server | HeroService.checkStuck | TDD/13 |

### STATE_TIMEOUTS (Proposed Defaults)

> **PROPOSAL:** TDD/13 marks STATE_TIMEOUTS as "per-state s" without specifying defaults. These are reasonable proposals based on gameplay flow.

| State | Proposed Timeout | Justification |
|---|---|---|
| Resting | 30s | Heroes shouldn't idle indefinitely |
| Shopping | 20s | Quick browse, then move on |
| Travelling | 60s | Travel to distant zones |
| Hunting | 120s | Extended combat sessions |
| Retreating | 30s | Quick return |
| Hospitalized | Varies (HOSPITAL_BASE_TIME) | Timer-based, not stuck detection |

---

## Combat Constants

| Constant | Type | Default | Range | Unit | Location | Used By | Source |
|---|---|---|---|---|---|---|---|
| WEAR_PER_HUNT | number | 0.05 | 0.01–0.20 | condition/hunt | Server | CombatService.applyWear | TDD/13 |
| HOSPITAL_BASE_TIME | number | 30 | 10–120 | seconds | Shared | CombatService.hospitalize | TDD/13 |
| DANGER_K | number | 0.5 | 0.1–2.0 | multiplier | Server | HeroService.chooseZone | TDD/13 |
| CRIT_DAMAGE_MULT | number | 2.0 | 1.5–3.0 | multiplier | Server | CombatService.resolveStep | TDD/13 |

---

## Equipment & Economy Constants

| Constant | Type | Default | Range | Unit | Location | Used By | Source |
|---|---|---|---|---|---|---|---|
| BUY_THRESHOLD | number | 1.2 | 1.0–2.0 | score ratio | Server | EquipmentAI.wantsToBuy | TDD/13 |
| MIN_VALUE_RATIO | number | 0.04 | 0.01–0.10 | score/gold | Server | EquipmentAI.wantsToBuy | TDD/13 |
| REPAIR_THRESHOLD | number | 0.3 | 0.1–0.5 | condition | Server | EconomyService.autoRepair | TDD/13 |
| REPAIR_COST_MULT | number | 0.25 | 0.1–0.5 | × baseValue | Server | EconomyService.autoRepair | TDD/13 |
| LEGACY_REPAIR_RELIEF_MULT | number | 0.5 | 0.1–1.0 | multiplier | Server | EconomyService.legacyRepairRelief | TDD/13 |
| RESTOCK_INTERVAL_S | number | 300 | 60–600 | seconds | Server | EconomyService | TDD/13 |

---

## Mood & Relationship Constants

| Constant | Type | Default | Range | Unit | Location | Used By | Source |
|---|---|---|---|---|---|---|---|
| MOOD_KILL_BONUS | integer | 2 | 1–5 | mood points | Server | MoodService | TDD/08 |
| MOOD_DEFEAT_PENALTY | integer | -15 | -30– -5 | mood points | Server | MoodService | TDD/08 |
| MOOD_SALE_BONUS | integer | 3 | 1–10 | mood points | Server | MoodService | TDD/08 |
| MOOD_GOAL_BONUS | integer | 10 | 5–20 | mood points | Server | MoodService | TDD/08 |
| MOOD_DECAY_RATE | number | -1 | -5– -0.1 | mood/tick | Server | MoodService.tickDecay | TDD/08 |
| MAX_RELATIONSHIPS | integer | 8 | 4–16 | relationships/hero | Server | RelationshipService | PERF-07 |

---

## Spawner Constants

| Constant | Type | Default | Range | Unit | Location | Used By | Source |
|---|---|---|---|---|---|---|---|
| SPAWN_CHECK_INTERVAL_S | number | 30 | 10–120 | seconds | Server | SpawnerService | TDD/13 |
| ARRIVAL_FAME_K | number | tune | — | multiplier | Server | SpawnerService.tryArrival | TDD/13 |

> **NOTE:** `ARRIVAL_FAME_K` is marked "tune" in TDD/13 with no default specified. This must be determined during playtesting.

---

## Fame Constants

| Constant | Type | Default | Range | Unit | Location | Used By | Source |
|---|---|---|---|---|---|---|---|
| FAME_DISCOUNT_K | number | tune | — | multiplier | Server | FameService.shopDiscount | TDD/10 |
| FAME_VISITOR_K | number | tune | — | multiplier | Server | FameService.visitorRate | TDD/10 |
| FAME_QUEST_MIN | integer | tune | — | fame points | Server | FameService.unlocksQuestsFor | TDD/10 |
| DUNGEON_FAME | integer | tune | — | fame points | Server | FameService (on DungeonCleared) | TDD/10 |

> **NOTE:** All Fame constants are marked "tune" with no defaults. These require playtesting to determine appropriate values.

---

## Prestige Constants

| Constant | Type | Default | Range | Unit | Location | Used By | Source |
|---|---|---|---|---|---|---|---|
| PRESTIGE_MIN_TOWN_LEVEL | integer | 8 | 5–10 | town level | Server | PrestigeService.canPrestige | TDD/10 |
| LP_PER_HERO_LEVEL | number | 1 | 0.5–5 | LP/level | Server | PrestigeService.legacyPoints | TDD/10 |

---

## Event Log Constants

| Constant | Type | Default | Range | Unit | Location | Used By | Source |
|---|---|---|---|---|---|---|---|
| MAX_LOG_ENTRIES | integer | 200 | 100–500 | entries | Server | EventLogService | PERF-08 |

---

## Persistence Constants

| Constant | Type | Default | Range | Unit | Location | Used By | Source |
|---|---|---|---|---|---|---|---|
| AUTO_SAVE_INTERVAL_S | number | 60 | 30–300 | seconds | Server | DataService | TDD/11 |
| CURRENT_SCHEMA_VERSION | integer | 1 | ≥ 1 | version | Server | DataService | TDD/11 |

---

## Party & Dungeon Constants

| Constant | Type | Default | Range | Unit | Location | Used By | Source |
|---|---|---|---|---|---|---|---|
| PARTY_SIZE_MVP | integer | 3 | 2–5 | heroes | Server | PartyService | GDD/11 |
| DUNGEON_TICK_INTERVAL | number | 5 | 2–15 | seconds | Server | PartyService.tickRoom | TDD/07 |

---

## Town Constants

| Constant | Type | Default | Range | Unit | Location | Used By | Source |
|---|---|---|---|---|---|---|---|
| MAX_TOWN_LEVEL | integer | 10 | 5–20 | level | Shared | TownService | GDD/08 |
| MAX_BUILDING_LEVEL | integer | 5 | 3–10 | level | Shared | TownService | GDD/08 |

---

## "Tune" Constants Summary

The following constants are documented as needing playtesting to determine defaults:

| Constant | Service | Impact |
|---|---|---|
| ARRIVAL_FAME_K | SpawnerService | How much fame affects hero arrival rate |
| FAME_DISCOUNT_K | FameService | How much fame reduces shop prices |
| FAME_VISITOR_K | FameService | How much fame increases visitor rate |
| FAME_QUEST_MIN | FameService | Minimum fame to unlock special quests |
| DUNGEON_FAME | FameService | Fame awarded for clearing a dungeon |
| STATE_TIMEOUTS (per-state) | HeroService | When to detect heroes as stuck |

---

## Implementation Notes

1. All Config constants are `table.freeze()`-ed at module scope.
2. Constants are accessed as `Config.CONSTANT_NAME` — never modified at runtime.
3. Client-safe constants go in `ReplicatedStorage/Shared/Config.lua`.
4. Server-only constants go in `ServerScriptService/ServerConfig.lua`.
5. "tune" constants should be given conservative initial defaults and adjusted via playtesting.
