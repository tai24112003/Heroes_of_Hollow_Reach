# Heroes of Hollow Reach

> A Roblox town-management hero-sim RPG — 90% Evil Hunter Tycoon + 10% RimWorld.

---

## What Is This Game?

You manage a small medieval town. Heroes arrive autonomously — they shop at your stores, hunt in the wilderness, earn gold, and bring it back. You don't control heroes directly. You **influence** them: craft and price gear, upgrade buildings, unlock zones, and watch emergent stories unfold.

**Core Loop:** Observe → Craft → Price → Invest → Influence → Observe

**What Makes It Interesting:** Heroes have personality, mood, relationships, goals, and fame. A Brave Warrior who befriends a Cautious Mage creates different stories than two Aggressive Archers competing for the same zone. The event log captures these moments.

---

## Architecture Overview

- **Platform:** Roblox (Luau), `--!strict` typed
- **Architecture:** Server-authoritative, data-driven, event-driven
- **No OOP:** Heroes are plain data tables, not class instances
- **Simulation:** Batched tick loop at configurable Hz with hero bucketing
- **Persistence:** ProfileStore with session locking, single key per player
- **Replication:** StateReplicator batches dirty heroes at 8 Hz
- **Decoupling:** EventBus (Signal module) decouples core from depth services

### Layer Model

```
Layer 0  Types & Constants     (Enums, Types.lua)
Layer 1  Configuration         (Config.lua, ServerConfig.lua)
Layer 2  Utilities             (Signal, Promise, EquipmentAI)
Layer 3  Static Data           (Data/Items, Data/Zones, Data/Monsters, etc.)
Layer 4  Core Services         (HeroService, CombatService, EconomyService, etc.)
Layer 5  Depth Services        (MoodService, FameService, GoalService, etc.)
Layer 6  Infrastructure        (EventBus, DataService, StateReplicator)
Layer 7  Network Surface       (RemoteEvents)
Layer 8  Client                (UIController, TownRenderer, Screens)
```

**Rule:** Dependencies flow downward only. Layer 4 never calls Layer 5.

---

## Folder Layout

```
NewGame/
├── _docs/                          ← All project documentation
│   ├── GDD/                        ← Game Design (18 files) — WHAT the game does
│   ├── TDD/                        ← Technical Design (16 files) — HOW to build it
│   ├── Architecture/               ← System diagrams (8 files) — how systems connect
│   ├── Standards/                   ← Engineering rules (1 file) — non-negotiable laws
│   ├── API/                        ← Service contracts (20 files) — public interfaces
│   ├── Data/                       ← Data dictionary (16 files) — type schemas
│   ├── Audit/                      ← Health reports (5 files) — known gaps/risks
│   ├── Sprint/                     ← Sprint management (3 sprints, 3 files each) — task boards and reviews
│   ├── Engineering/                ← Implementation blueprint (8 files) — execution plan
│   └── Reference/                  ← Reading lists, context optimization
│
├── ReplicatedStorage/              ← Shared code (client + server)
│   └── Shared/
│       ├── Types.lua               ← All type definitions (--!strict)
│       ├── Config.lua              ← Client-safe tunables
│       ├── Data/                   ← Static game data (items, zones, etc.)
│       ├── Remotes/                ← RemoteEvent definitions
│       └── Util/                   ← Shared utilities
│
├── ServerScriptService/            ← Server-only code
│   ├── ServerConfig.lua            ← Security-sensitive tunables
│   └── Services/                   ← All 17 game services
│
└── StarterPlayer/                  ← Client code
    └── StarterPlayerScripts/
        ├── UIController.lua
        ├── TownRenderer.lua
        └── Screens/                ← UI screen modules
```

---

## How to Begin

### Prerequisites

1. **Rojo** — file sync tool for Roblox
2. **Roblox Studio** — development environment
3. **ProfileStore** — DataStore wrapper module (obtain separately)
4. **Signal** — event module (e.g., GoodSignal)
5. **Promise** — async utility module

### First Steps

1. Clone this repository
2. Read the Required Reading below
3. Start with Milestone M1 (Foundations) — see `_docs/Engineering/MilestoneBreakdown.md`
4. Follow the implementation order in `_docs/Engineering/FeatureImplementationOrder.md`

---

## Required Reading

### Essential (Read Before Any Code)

| Priority | Document | Why |
|---|---|---|
| 1 | `_docs/GDD/01_GameVision.md` | Understand what you're building |
| 2 | `_docs/GDD/02_CoreGameplayLoop.md` | Understand how it plays |
| 3 | `_docs/Standards/ArchitectureRules.md` | The engineering law — every rule you must follow |
| 4 | `_docs/Engineering/DependencyGraph.md` | What depends on what |
| 5 | `_docs/Engineering/CodeGenerationGuide.md` | How to write code for this project |

### Per-Task (Read Before Implementing a Specific Feature)

| Implementing | Read |
|---|---|
| Types/Enums | `Data/DataDictionary.md`, `Data/Hero.md`, `Data/Enums.md` |
| DataService | `API/DataService.md`, `Data/SaveProfile.md`, `TDD/11_SaveService.md` |
| HeroService | `API/HeroService.md`, `Data/Hero.md`, `TDD/04_HeroService.md`, `Architecture/SimulationLoop.md` |
| CombatService | `API/CombatService.md`, `Data/Monster.md`, `TDD/05_CombatService.md` |
| EconomyService | `API/EconomyService.md`, `Data/ShopItem.md`, `Data/ItemInstance.md` |
| Any Depth Service | `API/{Service}.md`, relevant TDD, `API/EventBus.md` (event catalog) |
| Client/UI | `GDD/16_UI.md`, `Architecture/Networking.md`, `TDD/12_NetworkArchitecture.md` |

---

## Development Workflow

### Implementation Cycle

```
1. Read the API contract for the service
2. Read the data schemas for types involved
3. Read the TDD for algorithm blueprints
4. Implement the public API exactly as contracted
5. Subscribe to documented EventBus events
6. Test against Sprint acceptance criteria
7. Review against CodeGenerationGuide checklist
```

### Key Rules

- **Never modify another service's data directly** — call its public API
- **Never fire RemoteEvents for hero visuals** — call `StateReplicator.mark()`
- **Never access DataStore directly** — only DataService touches DataStore
- **Never hard-code tunable values** — read from Config
- **Never use metatables or OOP** — plain tables only

### Sprint Scope

Before implementing, check the Sprint context file to see:
- What files you MAY modify
- What files you must NOT modify
- What features are in scope vs. out of scope
- Acceptance criteria you must satisfy

---

## Key Systems at a Glance

| System | What It Does | Key Formula |
|---|---|---|
| **Hero FSM** | 6-state behavior loop | Resting→Shopping→Travelling→Hunting→Retreating→Hospitalized |
| **Zone Selection** | Heroes choose where to hunt | `ZoneScore = RewardValue × PersonalityBias × MoodFactor × Confidence − DangerPenalty` |
| **Equipment AI** | Heroes decide what to buy | `EquipScore = ATK×1.0 + DEF×0.8 + CRIT×1.5 + HP×0.1`; buy if ratio > BUY_THRESHOLD AND valueRatio > MIN_VALUE_RATIO |
| **Economy** | Gold flow through the system | Monsters → Heroes → Shops → Player. Three sinks: gear, repairs, hospital |
| **EventBus** | Decouples services | 13 events, fire-and-forget, pcall-wrapped subscribers |
| **Simulation** | Drives all hero behavior | Heartbeat → accumulator → bucket rotation → HeroService.tick() |

---

## Documentation Map

For a visual guide to all documentation with reading order recommendations, see `_docs/Engineering/RepositoryMap.md`.

For the complete implementation plan with milestones, features, and dependencies, see `_docs/Engineering/MilestoneBreakdown.md`.
