# Repository Map

> Complete navigation guide to every folder and document group in Heroes of Hollow Reach.

---

## Top-Level Structure

```
NewGame/
├── _docs/                    ← All project documentation (no source code exists yet)
│   ├── GDD/                  ← Game Design Documents (18 files)
│   ├── TDD/                  ← Technical Design Documents (16 files)
│   ├── Knowledge/            ← Condensed AI-friendly references
│   ├── Architecture/         ← System diagrams and structural rules (8 files)
│   ├── Standards/            ← Engineering constitution (1 file)
│   ├── API/                  ← Service API contracts (20 files)
│   ├── Data/                 ← Canonical data dictionary (16 files)
│   ├── Audit/                ← Project health reports (5 files)
│   ├── Sprint/               ← Sprint context documents (3 files)
│   ├── Engineering/          ← Implementation blueprint (this directory)
│   └── Reference/            ← Reading lists, context optimization
```

---

## Document Groups

### GDD/ — Game Design Documents (18 files)

**Purpose:** Defines WHAT the game does. Gameplay mechanics, player experience, systems design. Written from a designer's perspective.

| File | Covers |
|---|---|
| 01_GameVision.md | Elevator pitch, genre (90% Evil Hunter Tycoon + 10% RimWorld), target audience |
| 02_CoreGameplayLoop.md | Observe → Craft → Price → Invest → Influence loop |
| 03_HeroSystem.md | Traits, Personality, Wealth, spawning, defeat/recovery |
| 04_ZoneSelectionAI.md | ZoneScore formula, personality bias, danger penalty |
| 05_Combat.md | Combat resolution, monster rewards by tier, outcomes |
| 06_Equipment.md | EquipScore, NeedScore, ValueRatio, mood bands, durability |
| 07_Economy.md | Gold flow, three sinks, inflation prevention |
| 08_Buildings.md | 8 building types, revenue model, upgrade effects |
| 09_Crafting.md | Recipe system, material sourcing, queue mechanics |
| 10_World.md | Zone tiers (T1–T3 + Dungeon + Raid), zone properties |
| 11_Dungeons.md | Party structure, room progression, reward distribution |
| 12_Progression.md | 5 classes, ranks, stat growth, level curve |
| 13_Relationships.md | Friend/Rival bonds, social mechanics |
| 14_FameReputation.md | Fame system, active effects (discounts, visitors) |
| 15_HeroGoals.md | Personal objectives, completion rewards |
| 16_UI.md | Screen descriptions, mobile-first |
| 17_Endgame.md | Prestige, legacy points, endgame loops |
| 18_Scope.md | MVP definition, stages, success tests |

**Read when:** Understanding a gameplay system for the first time. Settling a design question.

---

### TDD/ — Technical Design Documents (16 files)

**Purpose:** Defines HOW systems are built. Luau code blueprints, algorithms, data shapes. Written from an engineer's perspective.

| File | Covers |
|---|---|
| 01_ProjectArchitecture.md | Guiding principles, server authority, data-driven, Rojo |
| 02_EventBus.md | Signal module, 6 base events, design rules |
| 03_DataModel.md | Hero, ItemInstance, Goal, Party Luau types |
| 04_HeroService.md | FSM, transition(), chooseZone(), tick(), checkStuck() |
| 05_CombatService.md | effectiveStats(), resolveStep(), hospitalize(), applyWear() |
| 06_EquipmentAI.md | rawScore/score/scoreInstance, wantsToBuy, wealthMod() |
| 07_PartyService.md | tryForm, tickRoom, complete, reward distribution |
| 08_MoodRelationships.md | Mood bands, events, decay, sparse relationship map |
| 09_EventLogService.md | Categories, push(), pruning, MAX_LOG_ENTRIES |
| 10_FameGoalsPrestige.md | FameService, GoalService, PrestigeService code |
| 11_SaveService.md | ProfileStore, session locking, BindToClose, auto-save |
| 12_NetworkArchitecture.md | StateReplicator, remote surface, security checklist |
| 13_ConfigSystem.md | All tunables with defaults, tune markers |
| 14_Performance.md | Budget targets, bucketing, optimization rules |
| 15_Monetization.md | MarketplaceService, passes, ProcessReceipt |
| 16_BuildOrder.md | 8-phase implementation sequence |

**Read when:** Implementing a service. Writing actual Luau code. Debugging algorithms.

---

### Architecture/ — System Diagrams (8 files)

**Purpose:** Visual and structural view of how systems connect. Mermaid diagrams, dependency graphs, data flow.

| File | Covers |
|---|---|
| SystemDependencyGraph.md | Service dependency arrows, layer hierarchy |
| GameplayFlow.md | Hero FSM state diagram, economic flywheel |
| DataFlow.md | Gold flow, EventBus flow, client/server flow, persistence flow |
| ServiceResponsibilities.md | Ownership table, 6 ownership rules |
| FolderResponsibilities.md | File tree, folder rules, data file responsibilities |
| Networking.md | Client/server boundary, replication strategy, security model |
| InitializationOrder.md | 5-phase boot sequence, player join flow |
| SimulationLoop.md | Master tick, bucketing, HeroService.tick() flowchart |

**Read when:** Understanding how systems connect. Adding a new service. Debugging initialization.

---

### Standards/ — Engineering Constitution (1 file)

**Purpose:** Non-negotiable engineering rules. Every line of code must comply.

| File | Covers |
|---|---|
| ArchitectureRules.md | 88 rules, 22 forbidden patterns, 16 sections. The highest-priority document |

**Read when:** Before writing ANY code. During code review. When uncertain about a design decision.

---

### API/ — Service API Contracts (20 files)

**Purpose:** The approved public interface for every service. 140 public APIs, 55 private APIs, 13 events.

| File | Covers |
|---|---|
| One file per service (18) | Function signatures, parameters, returns, errors, side effects, examples |
| EventBus.md | 13-event catalog with typed payloads and producer/consumer mapping |
| CrossValidation.md | Dependency/ownership/event coverage validation, 5 violations documented |

**Read when:** Implementing a service. Calling another service. Wiring EventBus subscribers.

---

### Data/ — Canonical Data Dictionary (16 files)

**Purpose:** Single source of truth for every data structure. Types, fields, validation, persistence.

| File | Covers |
|---|---|
| DataDictionary.md | Global naming, typing, serialization conventions |
| Hero.md | Hero type, HeroStats, HeroStateData (20+ fields) |
| Enums.md | 14 enums, 60 values |
| ItemInstance.md | ItemInstance + ItemTemplate (proposal) |
| Goal.md | Goal type, type patterns |
| Party.md | Party type (runtime-only) |
| Relationship.md | RelData (formalized — was never defined) |
| Zone.md | ZoneTemplate (proposal) |
| Monster.md | MonsterTemplate, LootEntry (proposal) |
| Building.md | BuildingState (proposal) |
| Dungeon.md | DungeonTemplate, DungeonRoom (proposal) |
| LogEntry.md | LogEntry (proposal) |
| ShopItem.md | ShopItem, CraftEntry (proposals) |
| SaveProfile.md | Complete profile schema, ProfileStore template, LegacyData |
| Config.md | 35 config constants with types/defaults/ranges |
| CrossValidation.md | Schema consistency validation, proposals summary |

**Read when:** Defining a type. Validating data. Building persistence. Understanding field constraints.

---

### Audit/ — Project Health Reports (5 files)

**Purpose:** Assessment of documentation quality, risks, gaps, and AI readiness.

| File | Covers |
|---|---|
| ProjectHealthReport.md | Overall documentation health assessment |
| MissingDocumentation.md | 22 missing documents by priority (P0–P4) |
| ArchitectureRiskAssessment.md | Technical risks and mitigations |
| ConsistencyReport.md | Cross-document consistency issues |
| AIReadiness.md | AI-assisted development readiness: 78/100 |

**Read when:** Planning what to build next. Understanding known risks.

---

### Sprint/ — Sprint Management (3 sprints)

**Purpose:** Per-sprint operational management: goals, task boards, and review records.

| Directory | Sprint | Focus |
|---|---|---|
| Sprint00/ | Foundations | Rojo, Types, Config, Data modules, DataService, EventBus |
| Sprint01/ | Core Loop | SimulationService, HeroService, CombatService, EconomyService, SpawnerService |
| Sprint02/ | First Depth | MoodService, RelationshipService, GoalService, FameService |

Each directory contains: `README.md` (goal, scope, deliverables), `Tasks.md` (task board), `Review.md` (architecture and code review).

**Read when:** Starting a sprint. Understanding scope boundaries. Knowing what NOT to implement.

---

## Recommended Reading Order

### For a New Engineer (Complete Onboarding)

```
1.  GDD/01_GameVision.md                  ← What is this game?
2.  GDD/02_CoreGameplayLoop.md            ← How does it play?
3.  GDD/18_Scope.md                       ← What's MVP vs later?
4.  Standards/ArchitectureRules.md        ← Engineering law (skim sections)
5.  Architecture/FolderResponsibilities.md ← Where does code go?
6.  Architecture/InitializationOrder.md   ← Boot sequence
7.  Architecture/SimulationLoop.md        ← How the tick works
8.  Data/DataDictionary.md                ← Naming/typing conventions
9.  Data/Hero.md                          ← The central entity
10. Data/Enums.md                         ← All enum values
```

### For Implementing a Specific Service

```
1. API/{ServiceName}.md                   ← The contract you must satisfy
2. Data/{RelevantTypes}.md                ← Types you'll work with
3. TDD/{ServiceTDD}.md                    ← Algorithm blueprints
4. GDD/{GameplaySystem}.md               ← Why the system exists
5. Standards/ArchitectureRules.md         ← Rules you must follow
6. Sprint/{N}/README.md                  ← What's in scope
```

### For Understanding the Full Architecture

```
1. Architecture/SystemDependencyGraph.md  ← Who depends on whom
2. Architecture/DataFlow.md               ← How data moves
3. Architecture/ServiceResponsibilities.md ← Who owns what
4. Architecture/Networking.md             ← Client/server boundary
5. API/CrossValidation.md                ← Known violations
```

---

## Cross-References Between Groups

| From | To | Relationship |
|---|---|---|
| Sprint/ | GDD/, TDD/ | Sprint contexts reference specific GDD/TDD files as required reading |
| API/ | Data/ | API contracts reference data types by name |
| API/ | Standards/ | API contracts comply with ArchitectureRules |
| Data/ | API/ | Data schemas are validated against API contracts |
| TDD/ | GDD/ | TDD implements GDD-described mechanics |
| Architecture/ | TDD/ | Architecture diagrams visualize TDD-described systems |
| Audit/ | All | Audit reports assess all other document groups |
| Engineering/ | All | Implementation blueprint synthesizes all groups into an execution plan |
