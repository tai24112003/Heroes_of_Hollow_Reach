# Context Loading Guide

> For every common task, this document specifies exactly which documents must be loaded. Never load unnecessary documents — context budget is limited.

---

## How to Use This Guide

1. Identify your task from the list below.
2. Load documents in the listed order (priority descending).
3. Do NOT load documents not listed for your task.
4. If your task is not listed, start with the **General Implementation** recipe and add task-specific documents.

---

## Task: Implement HeroService

| Priority | Document | Why |
|---|---|---|
| P0 | `_docs/AI/AGENTS.md` | Universal rules |
| P0 | `_docs/API/HeroService.md` | Function contracts |
| P0 | `_docs/Data/Hero.md` | Hero type fields |
| P0 | `_docs/Data/Enums.md` | HeroState, HeroClass, HeroRank, Personality, WealthClass |
| P0 | `_docs/Engineering/CodeGenerationGuide.md` § F-09 | HeroService-specific instructions |
| P1 | `_docs/API/EventBus.md` | ReachedLegendary event |
| P1 | `_docs/Data/Config.md` | RETREAT_HP_PCT, STUCK_THRESHOLD_TICKS, BUCKET_COUNT |
| P1 | `_docs/Architecture/SimulationLoop.md` | How tick calls HeroService |
| P1 | `_docs/ADR/ADR-006-Hero-FSM.md` | Why 6-state FSM |
| P2 | `_docs/Quality/DefinitionOfDone.md` § M2 | Completion criteria |

**Do NOT load:** CombatService API, EconomyService API, Depth service APIs, GDD documents, Client layer docs.

---

## Task: Implement CombatService

| Priority | Document | Why |
|---|---|---|
| P0 | `_docs/AI/AGENTS.md` | Universal rules |
| P0 | `_docs/API/CombatService.md` | Function contracts |
| P0 | `_docs/Data/Hero.md` | HeroStats fields |
| P0 | `_docs/Data/Monster.md` | MonsterTemplate fields |
| P0 | `_docs/Engineering/CodeGenerationGuide.md` § F-10 | CombatService-specific instructions |
| P1 | `_docs/API/EventBus.md` | HeroKilledMonster, HeroDefeated, RareDropFound |
| P1 | `_docs/Data/Config.md` | WEAR_PER_HUNT, CRIT_DAMAGE_MULT, HOSPITAL_BASE_TICKS |
| P1 | `_docs/API/HeroService.md` | hospitalize(), transition() interface |
| P2 | `_docs/Quality/DefinitionOfDone.md` § M2 | Completion criteria |

**Do NOT load:** EconomyService API, Depth service APIs, Networking docs, Client layer docs.

---

## Task: Implement EconomyService

| Priority | Document | Why |
|---|---|---|
| P0 | `_docs/AI/AGENTS.md` | Universal rules |
| P0 | `_docs/API/EconomyService.md` | Function contracts |
| P0 | `_docs/Data/ItemInstance.md` | ItemInstance fields |
| P0 | `_docs/Data/ShopItem.md` | ShopItem fields (if separate from ItemInstance) |
| P0 | `_docs/Engineering/CodeGenerationGuide.md` § F-11 | EconomyService instructions |
| P1 | `_docs/API/EventBus.md` | ItemSold, GoldEarned events |
| P1 | `_docs/API/EquipmentAI.md` | wantsToBuy(), scoreInstance() |
| P1 | `_docs/Data/Config.md` | REPAIR_COST_MULT, REPAIR_THRESHOLD, MIN_VALUE_RATIO |
| P1 | `_docs/Architecture/DataFlow.md` § Gold Flow | Gold cycle |
| P2 | `_docs/Quality/DefinitionOfDone.md` § M2 | Completion criteria |

**Do NOT load:** CombatService API, Depth service APIs, Client layer docs.

---

## Task: Fix Combat Bug

| Priority | Document | Why |
|---|---|---|
| P0 | `_docs/API/CombatService.md` | Expected behavior |
| P0 | `_docs/Data/Hero.md` | HeroStats fields |
| P0 | `_docs/Data/Monster.md` | MonsterTemplate fields |
| P1 | `_docs/Data/Config.md` | Combat-related constants |
| P1 | `_docs/API/EventBus.md` | Combat events |
| P1 | `_docs/Quality/RegressionChecklist.md` § 2 | Combat regression tests |
| P2 | `_docs/ADR/ADR-006-Hero-FSM.md` | If bug involves state transitions |

**Do NOT load:** AGENTS.md (already internalized), ArchitectureRules (already internalized), non-combat APIs.

---

## Task: Add New Building

| Priority | Document | Why |
|---|---|---|
| P0 | `_docs/AI/AGENTS.md` | Universal rules — especially AG-S01 (no inventing mechanics) |
| P0 | `_docs/API/TownService.md` | upgradeBuilding, getBuildingLevel |
| P0 | `_docs/Data/Building.md` | Building type fields (if exists) |
| P1 | `_docs/Data/Config.md` | Building-related constants |
| P1 | `_docs/Architecture/ServiceResponsibilities.md` | TownService ownership |
| P2 | `_docs/Quality/DefinitionOfDone.md` | Completion criteria |

**Note:** Adding a new building is a GAME DESIGN decision. AI must STOP and ask the human for the building's design before implementing. AG-S01 applies.

---

## Task: Balance Economy

| Priority | Document | Why |
|---|---|---|
| P0 | `_docs/AI/AGENTS.md` | Universal rules — especially AG-S13 (balance changes need approval) |
| P0 | `_docs/Data/Config.md` | ALL economy constants |
| P0 | `_docs/Architecture/DataFlow.md` § Gold Flow | Gold sources and sinks |
| P1 | `_docs/API/EconomyService.md` | Transaction functions |
| P1 | `_docs/API/CombatService.md` | Gold reward calculation |
| P1 | `_docs/API/EquipmentAI.md` | ValueRatio, EquipScore |
| P2 | `_docs/ADR/ADR-009-Config-Driven-Design.md` | Config split rationale |

**STOP CONDITION:** Economy balancing changes Config constants. This requires human approval (AG-S13). Present analysis, do NOT modify values without explicit approval.

---

## Task: Create UI

| Priority | Document | Why |
|---|---|---|
| P0 | `_docs/AI/AGENTS.md` | Universal rules — ARCH-01 (client never authoritative) |
| P0 | `_docs/Architecture/Networking.md` | Client/server boundary |
| P0 | `_docs/API/StateReplicator.md` | HeroBatchUpdate, EconomyUpdate, EventLogEntry payloads |
| P1 | `_docs/Architecture/FolderResponsibilities.md` | StarterPlayerScripts structure |
| P1 | `_docs/Data/Config.md` | Client-safe display constants |
| P1 | `_docs/ADR/ADR-014-RemoteEvent-Only-Networking.md` | 3 C→S, 3 S→C remotes |
| P2 | `_docs/Quality/DefinitionOfDone.md` § M5 | Client targets (60 FPS, < 50 MB) |

**Do NOT load:** Server service APIs (except StateReplicator), ServerConfig, Data schemas for server-only types.

---

## Task: Optimize Networking

| Priority | Document | Why |
|---|---|---|
| P0 | `_docs/Architecture/Networking.md` | Full networking architecture |
| P0 | `_docs/API/StateReplicator.md` | Dirty-set, flush, payload fields |
| P0 | `_docs/ADR/ADR-008-Batched-Replication.md` | Batching rationale |
| P0 | `_docs/ADR/ADR-014-RemoteEvent-Only-Networking.md` | RemoteEvent-only model |
| P1 | `_docs/Quality/PerformanceChecklist.md` § 3, 4 | Replication + traffic budgets |
| P1 | `_docs/Data/Config.md` | REPLICATE_HZ |
| P1 | `_docs/Standards/ArchitectureRules.md` § NET | NET-01 through NET-06 |

**Do NOT load:** Service APIs (except StateReplicator), Data schemas, GDD/TDD docs.

---

## Task: Implement DataService

| Priority | Document | Why |
|---|---|---|
| P0 | `_docs/AI/AGENTS.md` | Universal rules |
| P0 | `_docs/API/DataService.md` | Function contracts |
| P0 | `_docs/Data/SaveProfile.md` | Profile template and schema |
| P0 | `_docs/Engineering/CodeGenerationGuide.md` § F-07 | DataService-specific instructions |
| P1 | `_docs/ADR/ADR-007-Defensive-Persistence.md` | Why ProfileStore, session locking |
| P1 | `_docs/Data/Config.md` | AUTO_SAVE_INTERVAL_S, SCHEMA_VERSION |
| P1 | `_docs/Architecture/InitializationOrder.md` | Phase 3 init |
| P2 | `_docs/Quality/SecurityChecklist.md` § 8 | Persistence security |

**Do NOT load:** Combat, Economy, Hero APIs. DataService is infrastructure — it saves whatever profile data exists.

---

## Task: Implement Depth Service (Mood/Relationship/Goal/Fame/EventLog)

| Priority | Document | Why |
|---|---|---|
| P0 | `_docs/AI/AGENTS.md` | Universal rules |
| P0 | `_docs/API/{DepthService}.md` | Function contracts |
| P0 | `_docs/API/EventBus.md` | Events this service subscribes to |
| P0 | `_docs/Engineering/CodeGenerationGuide.md` § Depth Services | Common pattern |
| P1 | `_docs/Data/{RelevantType}.md` | Type fields |
| P1 | `_docs/Data/Config.md` | Relevant constants |
| P1 | `_docs/ADR/ADR-013-Core-Depth-Split.md` | Why depth is separate |
| P2 | `_docs/Quality/RegressionChecklist.md` § relevant section | Regression tests |

**Key rule:** Depth services subscribe to EventBus events. They NEVER directly call core services. If you need core data, read it via the core service's public read-only API.

---

## Task: Implement SimulationService

| Priority | Document | Why |
|---|---|---|
| P0 | `_docs/AI/AGENTS.md` | Universal rules |
| P0 | `_docs/API/SimulationService.md` | Function contracts |
| P0 | `_docs/Architecture/SimulationLoop.md` | Master tick, bucketing, accumulator |
| P0 | `_docs/ADR/ADR-005-Simulation-Tick.md` | Why bucketed fixed-timestep |
| P1 | `_docs/Data/Config.md` | SIM_HZ, HERO_HZ, BUCKET_COUNT |
| P1 | `_docs/API/HeroService.md` | tick() interface |
| P1 | `_docs/API/StateReplicator.md` | flush() interface |
| P2 | `_docs/Quality/PerformanceChecklist.md` § 1, 6 | CPU and Heartbeat budget |

---

## Task: General Implementation (Fallback)

| Priority | Document | Why |
|---|---|---|
| P0 | `_docs/AI/AGENTS.md` | Universal rules |
| P0 | `_docs/Standards/ArchitectureRules.md` | 88 rules + 22 forbidden patterns |
| P0 | `_docs/API/{TargetService}.md` | Function contracts |
| P0 | `_docs/Data/{UsedTypes}.md` | Field definitions |
| P1 | `_docs/Engineering/CodeGenerationGuide.md` | Per-feature guide |
| P1 | `_docs/API/EventBus.md` | Events produced/consumed |
| P1 | `_docs/Architecture/FolderResponsibilities.md` | Where files go |
| P2 | `_docs/Quality/DefinitionOfDone.md` | Completion criteria |
