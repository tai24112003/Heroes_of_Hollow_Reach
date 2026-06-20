# Migration Plan

## Source Documents

| Original File | Size | Status |
|---|---|---|
| _docs/GDD_Heroes_of_Hollow_Reach.md | ~30 KB | Split into 18 GDD files |
| _docs/TDD_Heroes_of_Hollow_Reach.md | ~30 KB | Split into 16 TDD files |
| _docs/DESIGN_1_Zone_Selection_AI.md | ~5 KB | Merged into GDD/04_ZoneSelectionAI.md |
| _docs/DESIGN_2_Item_Pricing_and_Market_Rules.md | ~5 KB | Merged into GDD/06_Equipment.md |
| _docs/DESIGN_3_Hero_Goals_System.md | ~4 KB | Merged into GDD/15_HeroGoals.md |
| _docs/DESIGN_4_Prestige_Endgame_System.md | ~5 KB | Merged into GDD/17_Endgame.md |

---

## Complete Documentation Tree

```
docs/
├── GDD/                              (18 files — game design, split by domain)
│   ├── 01_GameVision.md              — High concept, genre, pillars, audience
│   ├── 02_CoreGameplayLoop.md        — Hero loop, player loop, economic flywheel
│   ├── 03_HeroSystem.md             — Hero AI, traits, personality, wealth, spawning, defeat
│   ├── 04_ZoneSelectionAI.md        — Zone Score formula + companion doc content
│   ├── 05_Combat.md                 — Monster rewards, combat philosophy, outcomes
│   ├── 06_Equipment.md             — Scoring, buying, durability, pricing + companion doc
│   ├── 07_Economy.md               — Money flows, gold sinks, anti-exploit
│   ├── 08_Buildings.md             — Building types, town development
│   ├── 09_Crafting.md              — Crafting flow, recipes, materials
│   ├── 10_World.md                 — Zone tiers, progression gates
│   ├── 11_Dungeons.md              — Party system, reward distribution
│   ├── 12_Progression.md           — Classes, stats, skills, ranks
│   ├── 13_Relationships.md         — Friend/Rival, formation, effects
│   ├── 14_FameReputation.md        — Fame sources, active effects, town fame
│   ├── 15_HeroGoals.md             — Goal templates, progress + companion doc
│   ├── 16_UI.md                    — Screens, event log categories, feedback
│   ├── 17_Endgame.md               — Prestige, Legacy Points + companion doc
│   └── 18_Scope.md                 — MVP ladder (Stage 0/1/2)
│
├── TDD/                              (16 files — technical implementation, split by service)
│   ├── 01_ProjectArchitecture.md    — Purpose, tech stack, guiding principles
│   ├── 02_EventBus.md              — Event bus, decoupling, bus event table
│   ├── 03_DataModel.md             — Hero, ItemInstance, Goal, Party types
│   ├── 04_HeroService.md           — FSM, stuck detection, master tick, spawner, zone AI
│   ├── 05_CombatService.md         — Effective stats, combat, hospitalize, durability
│   ├── 06_EquipmentAI.md           — Scoring, buy decision, transaction flow
│   ├── 07_PartyService.md          — Party formation, AI, reward distribution
│   ├── 08_MoodRelationships.md     — Mood bands, relationship affinity
│   ├── 09_EventLogService.md       — Typed story categories
│   ├── 10_FameGoalsPrestige.md     — Fame, goals, prestige services
│   ├── 11_SaveService.md           — DataService, ProfileStore, persistence rules
│   ├── 12_NetworkArchitecture.md   — StateReplicator, remote surface, security
│   ├── 13_ConfigSystem.md          — Complete tunables table
│   ├── 14_Performance.md           — Tick frequency, risks & mitigations
│   ├── 15_Monetization.md          — MarketplaceService, passes
│   └── 16_BuildOrder.md            — Implementation phases, folder structure
│
├── Knowledge/                         (14 files — condensed developer references)
│   ├── Hero.md                      — Hero system quick reference
│   ├── Combat.md                    — Combat quick reference
│   ├── Economy.md                   — Economy quick reference
│   ├── Equipment.md                 — Equipment quick reference
│   ├── Buildings.md                 — Buildings quick reference
│   ├── World.md                     — Zones quick reference
│   ├── Crafting.md                  — Crafting quick reference
│   ├── UI.md                        — UI quick reference
│   ├── Saving.md                    — Persistence quick reference
│   ├── Networking.md                — Networking quick reference
│   ├── Party.md                     — Party/dungeon quick reference
│   ├── Fame.md                      — Fame quick reference
│   ├── Goals.md                     — Goals quick reference
│   └── Prestige.md                  — Prestige quick reference
│
├── Architecture/                      (8 files — system diagrams with Mermaid)
│   ├── SystemDependencyGraph.md     — Service dependency diagram
│   ├── GameplayFlow.md              — Hero lifecycle, economic flywheel
│   ├── DataFlow.md                  — Gold flow, event bus flow, persistence
│   ├── ServiceResponsibilities.md   — What each service owns
│   ├── FolderResponsibilities.md    — Project folder structure
│   ├── Networking.md                — Client/server boundary diagram
│   ├── InitializationOrder.md       — Boot sequence diagram
│   └── SimulationLoop.md           — Master tick, bucketing, per-tick flow
│
├── Sprint/                            (3 sprints — operational sprint management)
│   ├── Sprint00/                    — README.md, Tasks.md, Review.md, PR-001-TechStackProposal.md
│   ├── Sprint01/                    — README.md, Tasks.md, Review.md
│   └── Sprint02/                    — README.md, Tasks.md, Review.md
│
└── Reference/                         (3 files — meta-documentation)
    ├── FeatureReadingLists.md       — Per-feature document lists
    ├── ContextOptimization.md       — Document sizes, loading recommendations
    └── MigrationPlan.md            — This file
```

---

## Why Each Layer Exists

| Layer | Purpose | When to Use |
|---|---|---|
| **GDD/** | Complete game design — the "what" and "why" | When you need design rationale or rules |
| **TDD/** | Technical implementation — the "how" | When you need code structure or algorithms |
| **Knowledge/** | Condensed quick-reference — the "cheat sheet" | Always load first; often sufficient alone |
| **Architecture/** | System diagrams — the "big picture" | When touching multiple systems |
| **Sprint/** | Sprint context — the "what to do now" | When starting a development sprint |
| **Reference/** | Meta-docs — the "how to use docs" | When planning what to read |

---

## How This Reduces AI Context Usage

### Before (Monolithic)
- Any feature → load 60+ KB of GDD + TDD
- Most of the content is irrelevant to the current task
- AI context fills with unrelated systems
- Expensive and slow

### After (Modular)
- Any feature → load 7-25 KB of focused files
- Every loaded line is relevant
- AI context stays focused on the task
- **75-87% context reduction** for typical tasks

---

## Information Preservation

| Check | Status |
|---|---|
| All GDD sections mapped to new files | Complete |
| All TDD sections mapped to new files | Complete |
| All 4 companion docs merged into relevant GDD files | Complete |
| All formulas preserved | Complete |
| All code examples preserved | Complete |
| All tables preserved | Complete |
| All tunables in Config reference | Complete |
| All cross-references added | Complete |
| No gameplay redesigned | Verified |
| No technical details simplified | Verified |

---

## Recommended Reading Order for New Developers

1. `GDD/01_GameVision.md` — understand the game
2. `GDD/02_CoreGameplayLoop.md` — understand the loop
3. `Architecture/GameplayFlow.md` — see the flow visually
4. `Architecture/SystemDependencyGraph.md` — see how systems connect
5. `GDD/18_Scope.md` — understand the build plan
6. Then: Knowledge files for the specific feature you're working on
