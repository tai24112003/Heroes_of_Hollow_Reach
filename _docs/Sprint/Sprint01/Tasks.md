# Sprint 01 — Task Board

> **Board Status:** NOT STARTED
> **Gate:** All Sprint 00 mandatory fixes (FIX-01 through FIX-07) must be DONE before any task in this sprint begins.

---

## BLOCKED — Pre-Sprint Prerequisites

Resolve in Sprint 00 Tasks.md before proceeding.

| ID | Title | Rule | Sprint 00 Ref |
|---|---|---|---|
| FIX-01 | Create ServerConfig.luau | ARCH-04, SC-TB01 | Sprint 00 Tasks.md |
| FIX-02 | Replace GetHeroCount RemoteFunction | NET-01, F-20 | Sprint 00 Tasks.md |
| FIX-03 | Fix SpawnerService per-player state | ARCH-10 | Sprint 00 Tasks.md |
| FIX-04 | Fix DEP-03 V-2 SpawnerService → GoalService | DEP-03 | Sprint 00 Tasks.md |
| FIX-05 | Fix DEP-03 V-3 CombatService → MoodService | DEP-03 | Sprint 00 Tasks.md |
| FIX-06 | Fix DEP-03 V-1 SpawnerService → FameService | DEP-03 | Sprint 00 Tasks.md |
| FIX-07 | Declare ProfileStore dependency | DEP-07 | Sprint 00 Tasks.md |

---

## TODO

Implement in dependency order. Do not start T01-005 (SpawnerService) or T01-007 (EconomyService) until their blockers are resolved.

---

### T01-001 — DataService

| Field | Value |
|---|---|
| **Priority** | Critical |
| **Status** | TODO |

Implement DataService with ProfileStore integration, session locking, schema migration (v1), BindToClose, and auto-save timer at `AUTO_SAVE_INTERVAL_S`.

**Read first:** `_docs/API/DataService.md`, `_docs/Engineering/CodeGenerationGuide.md § F-07`, `_docs/ADR/ADR-007-Defensive-Persistence.md`

---

### T01-002 — StateReplicator

| Field | Value |
|---|---|
| **Priority** | Critical |
| **Status** | TODO |

Implement StateReplicator: dirty-set per player, flush at `REPLICATE_HZ`, `HeroBatchUpdate` RemoteEvent payload. Only replicate fields the client needs to render: id, hp, state, x, z, moodBand.

**Read first:** `_docs/API/StateReplicator.md`, `_docs/ADR/ADR-008-Batched-Replication.md`

---

### T01-003 — SimulationService

| Field | Value |
|---|---|
| **Priority** | Critical |
| **Status** | TODO |

Implement master tick loop with bucket scheduling. `BUCKET_COUNT` buckets advancing at `SIM_HZ`. Per-player hero iteration. `debug.profilebegin`/`debug.profileend` on tick body.

**Read first:** `_docs/API/SimulationService.md`, `_docs/Architecture/SimulationLoop.md`, `_docs/ADR/ADR-005-Simulation-Tick.md`

---

### T01-004 — HeroService

| Field | Value |
|---|---|
| **Priority** | Critical |
| **Status** | TODO |

Implement 6-state FSM (Resting/Shopping/Travelling/Hunting/Retreating/Hospitalized), ZoneScore algorithm, zone selection with Brave modifier, XP/leveling, HP regen, stuck detection with per-state timeouts.

**Read first:** `_docs/API/HeroService.md`, `_docs/ADR/ADR-006-Hero-FSM.md`, `_docs/Data/Hero.md`, `_docs/Engineering/CodeGenerationGuide.md`

---

### T01-005 — CombatService

| Field | Value |
|---|---|
| **Priority** | Critical |
| **Status** | TODO |
| **Blocked by** | FIX-05 must be applied first |

Implement effective stats calculation, combat step resolution (damage formula, crit, hit), hospitalize flow via `HeroService.transition()`, durability wear per hunt. Fire `HeroKilledMonster`, `HeroDefeated`, `RareDropFound` events.

**Read first:** `_docs/API/CombatService.md`, `_docs/Standards/ArchitectureRules.md` OWN-01 (hospitalize must call HeroService.transition)

---

### T01-006 — EquipmentAI

| Field | Value |
|---|---|
| **Priority** | High |
| **Status** | TODO |

Implement equipment score, need score, value ratio, buy decision. Stateless module — no `.init()`, no per-player state. Lives in Services/ by proximity convention (SVC-01 note).

**Read first:** `_docs/API/EquipmentAI.md`

---

### T01-007 — EconomyService

| Field | Value |
|---|---|
| **Priority** | High |
| **Status** | TODO |
| **Blocked by** | FIX-01 (ServerConfig.luau must exist — BUY_THRESHOLD, MIN_VALUE_RATIO live there) |

Implement gold transactions (addGold, removeGold), shop stock and restock, purchase validation (fair price band), auto-repair, fire `ItemSold`, `GoldEarned` events.

**Read first:** `_docs/API/EconomyService.md`

---

### T01-008 — TownService

| Field | Value |
|---|---|
| **Priority** | High |
| **Status** | TODO |

Implement building level tracking, hero cap calculation (`BASE_HERO_CAP + level * HERO_CAP_PER_LEVEL`), zone unlock by town level, building upgrade flow. Fire `BuildingUpgraded` event.

**Read first:** `_docs/API/TownService.md`

---

### T01-009 — SpawnerService

| Field | Value |
|---|---|
| **Priority** | High |
| **Status** | TODO |
| **Blocked by** | FIX-03 (per-player state), FIX-04 (remove GoalService call), FIX-06 (inject FameFn) |

Implement hero arrival timer at `SPAWN_CHECK_INTERVAL_S`, cap check via TownService, hero creation (random class/traits/personality), fire `HeroArrived` event.

**Read first:** `_docs/API/SpawnerService.md`

---

### T01-010 — CraftingService

| Field | Value |
|---|---|
| **Priority** | Medium |
| **Status** | TODO |

Implement craft queue, recipe validation, workshop tier check, crafting timer. Fire `CraftCompleted` event.

**Read first:** `_docs/API/CraftingService.md`

---

### T01-011 — EventLogService (Basic)

| Field | Value |
|---|---|
| **Priority** | Medium |
| **Status** | TODO |

Implement EventBus subscriptions for all 10 core events. Create typed log entries. Cap at `MAX_LOG_ENTRIES` — protect Legendary entries from pruning. No category filter yet (Sprint 02).

**Read first:** `_docs/API/EventLogService.md`, `_docs/Standards/ArchitectureRules.md` PERF-08

---

### T01-012 — Init.server.luau (5-Phase Boot)

| Field | Value |
|---|---|
| **Priority** | High |
| **Status** | TODO |

Implement the 5-phase server initialization script. Phase 1 (Data) → Phase 2 (Infrastructure) → Phase 3 (Core Services) → Phase 4 (Depth Services) → Phase 5 (Simulation start). Handle `PlayerAdded` / `PlayerRemoving` with DataService lifecycle.

**Read first:** `_docs/Architecture/InitializationOrder.md`

---

### T01-013 — Static Data Population

| Field | Value |
|---|---|
| **Priority** | High |
| **Status** | TODO |

Populate `Items.lua` (5+ starter items across weapon/armor/accessory for all 3 classes), `Zones.lua` (3+ T1 zones with monster templates and gold ranges), `Classes.lua` (Warrior/Archer/Mage base stats), `Monsters.lua` (5+ T1 monsters).

**Read first:** `_docs/Engineering/FeatureImplementationOrder.md § F-04`, `_docs/Data/Enums.md`

---

### T01-014 — Stage 0 Integration Test

| Field | Value |
|---|---|
| **Priority** | High |
| **Status** | TODO |
| **Blocked by** | All other T01 tasks must be DONE |

Spawn 10+ heroes in Studio. Observe the full loop. Verify: rookies pick T1 zones, combat resolves correctly, gold flows (monsters → heroes → shop → player), hospital recovery works, gear condition decreases, stuck detection fires.

**Reference:** `_docs/Sprint/Sprint01/README.md` Acceptance Criteria, `_docs/Quality/RegressionChecklist.md` RG-H01–H12, RG-C01–C10, RG-E01–E12
