# Missing Documentation Inventory

> Documents that should exist before production. Listed by priority with purpose, dependencies, and estimated implementation impact.
> **Constraint:** This document identifies gaps only. It does NOT create the missing documents.

---

## Priority Legend

| Priority | Meaning | When Needed |
|---|---|---|
| **P0 — Blocker** | Cannot ship without this | Before Sprint 00 ends |
| **P1 — Critical** | Must exist before production | Before Sprint 01 ends |
| **P2 — Important** | Should exist before beta | Before Stage 1 |
| **P3 — Nice-to-have** | Improves quality significantly | Before Stage 2 |
| **P4 — Polish** | Professional completeness | Before public launch |

---

## P0 — Blockers (Before Sprint 00)

### 1. CLAUDE.md (AI Instruction File)

| Field | Detail |
|---|---|
| **Purpose** | Root-level AI configuration file telling Claude Code, Cursor, Copilot, or any AI assistant how to work in this repository: coding conventions, Luau style rules, file structure constraints, testing expectations, what NOT to modify |
| **Priority** | P0 — Blocker |
| **Dependencies** | `docs/TDD/01_ProjectArchitecture.md`, `docs/Architecture/FolderResponsibilities.md` |
| **Implementation Impact** | Every AI coding session without this file risks violating project conventions. Creates the foundation for all AI-assisted development |
| **Estimated Size** | ~3 KB |
| **Location** | Repository root: `CLAUDE.md` |

### 2. TestingStrategy.md

| Field | Detail |
|---|---|
| **Purpose** | Specify the testing framework (TestEZ recommended for Roblox/Luau), test file naming conventions, test directory structure, unit test requirements per service, integration test plan, mock strategy, CI pipeline expectations |
| **Priority** | P0 — Blocker |
| **Dependencies** | `docs/TDD/01_ProjectArchitecture.md`, `docs/Architecture/FolderResponsibilities.md` |
| **Implementation Impact** | Without this, no tests exist. The economic balance system (Equipment Score, Need Score, Value Ratio) requires numeric validation. Zone Score edge cases need automated verification. Every service built without tests accumulates invisible technical debt |
| **Estimated Size** | ~5 KB |
| **Location** | `docs/TDD/17_TestingStrategy.md` |

### 3. DataDictionary.md

| Field | Detail |
|---|---|
| **Purpose** | Define every field in Types.lua (Hero, ItemInstance, Goal, Party, RelData) with data types, valid ranges, default values, validation constraints, and nullability. Currently `docs/TDD/03_DataModel.md` shows the shapes but not the constraints |
| **Priority** | P0 — Blocker |
| **Dependencies** | `docs/TDD/03_DataModel.md` |
| **Implementation Impact** | Without explicit constraints, implementers will guess at valid ranges (e.g., what's the max level? What happens at mood exactly 0? Can fame exceed 1000?). Data corruption bugs are the hardest to fix |
| **Estimated Size** | ~4 KB |
| **Location** | `docs/TDD/03B_DataDictionary.md` or append to `docs/TDD/03_DataModel.md` |

---

## P1 — Critical (Before Sprint 01)

### 4. ErrorHandlingStrategy.md

| Field | Detail |
|---|---|
| **Purpose** | Define error recovery patterns for: DataStore failures, EventBus subscriber exceptions, combat edge cases (NaN, division by zero), service initialization failures, network disconnection |
| **Priority** | P1 — Critical |
| **Dependencies** | `docs/TDD/01_ProjectArchitecture.md`, `docs/TDD/11_SaveService.md` |
| **Implementation Impact** | Without this, each developer invents their own error handling. DataStore failures in particular can cause data loss if not handled uniformly. The Zone Score already warns about division by zero (`docs/GDD/04_ZoneSelectionAI.md`) but no general strategy exists |
| **Estimated Size** | ~4 KB |
| **Location** | `docs/TDD/18_ErrorHandling.md` |

### 5. MultiplayerArchitecture.md

| Field | Detail |
|---|---|
| **Purpose** | Answer the fundamental question: how do multiple players on the same Roblox server interact? Options: (A) fully isolated instances, (B) shared world with separate towns, (C) cooperative towns. Must define: server allocation, player isolation, visibility rules, shared vs. private state |
| **Priority** | P1 — Critical |
| **Dependencies** | `docs/TDD/12_NetworkArchitecture.md`, `docs/TDD/01_ProjectArchitecture.md` |
| **Implementation Impact** | Every networking and replication decision depends on this. The current StateReplicator code implies single-player isolation (`FireClient(player, batch)`) but this is never explicitly designed. Getting this wrong after Sprint 01 requires a major rewrite |
| **Estimated Size** | ~5 KB |
| **Location** | `docs/Architecture/MultiplayerArchitecture.md` or `docs/TDD/12B_MultiplayerModel.md` |

### 6. MonsterDataSpecification.md

| Field | Detail |
|---|---|
| **Purpose** | Full monster data specification: every monster type with exact stats (HP, ATK, DEF, SPD), drop tables with probabilities, gold ranges, XP values, zone assignments, elite variants. Currently `docs/GDD/05_Combat.md` has a sample table with 5 monsters but no complete spec |
| **Priority** | P1 — Critical |
| **Dependencies** | `docs/GDD/05_Combat.md`, `docs/GDD/10_World.md` |
| **Implementation Impact** | Cannot implement `Data/Zones.lua` monster tables without this. Combat balance depends entirely on these numbers. Zone Score tuning requires known RewardValue per zone |
| **Estimated Size** | ~6 KB |
| **Location** | `docs/GDD/05B_MonsterDatabase.md` or `docs/Data/MonsterSpec.md` |

### 7. ItemDataSpecification.md

| Field | Detail |
|---|---|
| **Purpose** | Full item specification: every item with stats (ATK, DEF, CRIT, HP), baseValue, rarity tier, required materials, crafting time, recipe unlock requirements, slot assignment. Currently no item list exists beyond the formula |
| **Priority** | P1 — Critical |
| **Dependencies** | `docs/GDD/06_Equipment.md`, `docs/GDD/09_Crafting.md` |
| **Implementation Impact** | Cannot implement `Data/Items.lua` without this. The entire Equipment Score and Value Ratio system is defined but has no items to evaluate. Crafting recipes need source items |
| **Estimated Size** | ~8 KB |
| **Location** | `docs/GDD/06B_ItemDatabase.md` or `docs/Data/ItemSpec.md` |

### 8. ZoneDataSpecification.md

| Field | Detail |
|---|---|
| **Purpose** | Full zone specification: every zone with power rating, rewardValue, monster table composition, unlock requirements, tier classification. Currently `docs/GDD/10_World.md` describes tiers abstractly but doesn't define specific zones |
| **Priority** | P1 — Critical |
| **Dependencies** | `docs/GDD/10_World.md`, `docs/GDD/04_ZoneSelectionAI.md`, MonsterDataSpecification |
| **Implementation Impact** | Cannot implement `Data/Zones.lua` without this. Zone Score worked examples use placeholder values (power 800, rewardValue 120). Real tuning requires real zone data |
| **Estimated Size** | ~5 KB |
| **Location** | `docs/GDD/10B_ZoneDatabase.md` or `docs/Data/ZoneSpec.md` |

---

## P2 — Important (Before Stage 1)

### 9. ClassBalanceSpecification.md

| Field | Detail |
|---|---|
| **Purpose** | Per-class base stats, stat growth curves, starting equipment, skill trees/lists, class-specific modifiers. Currently `docs/GDD/12_Progression.md` lists 5 classes with one-line descriptions but no numeric specs |
| **Priority** | P2 — Important |
| **Dependencies** | `docs/GDD/12_Progression.md`, `docs/GDD/05_Combat.md` |
| **Implementation Impact** | Cannot implement `Data/Classes.lua` without knowing Warrior base ATK vs. Mage base ATK. Class balance affects every system: combat, zone selection, equipment buying, party roles |
| **Estimated Size** | ~5 KB |
| **Location** | `docs/GDD/12B_ClassDatabase.md` |

### 10. SkillSystemDesign.md

| Field | Detail |
|---|---|
| **Purpose** | Define the skill system: skill types (active/passive), skill effects on combat resolution, skill points economy, upgrade costs, class-specific skill trees. Currently skills are mentioned ("auto-used active/passive abilities" in `docs/GDD/12_Progression.md`) but never designed |
| **Priority** | P2 — Important |
| **Dependencies** | `docs/GDD/12_Progression.md`, `docs/TDD/05_CombatService.md` |
| **Implementation Impact** | The `skillMod(hero)` function is called in CombatService.resolveStep() but has no specification. Without this, combat resolution is incomplete. Skills interact with Equipment Score via CRIT and potentially new stats |
| **Estimated Size** | ~6 KB |
| **Location** | `docs/GDD/12C_SkillSystem.md` |

### 11. UISpecification.md

| Field | Detail |
|---|---|
| **Purpose** | Wireframes or detailed mockups for each screen (Town View, Hero Roster, Hero Detail, Crafting/Shops, World Map, Event Log). Screen flow diagram. Mobile touch targets. Data binding specifications. Currently `docs/GDD/16_UI.md` lists screens and content but provides no visual spec |
| **Priority** | P2 — Important |
| **Dependencies** | `docs/GDD/16_UI.md`, `docs/TDD/12_NetworkArchitecture.md` |
| **Implementation Impact** | Cannot build the client layer (Sprint 01 Phase 6) without screen designs. Mobile-first requirement (`docs/GDD/16_UI.md`) requires touch-optimized layouts that need planning |
| **Estimated Size** | ~8 KB |
| **Location** | `docs/GDD/16B_UIWireframes.md` |

### 12. TraitBalanceSpecification.md

| Field | Detail |
|---|---|
| **Purpose** | Complete trait and personality numeric specs: exact multipliers, probability weights for trait rolling, maximum traits per hero, trait rarity tiers, trait interaction rules. Currently `docs/GDD/03_HeroSystem.md` lists 5 traits with example values noting "Numbers above are starting values to tune" |
| **Priority** | P2 — Important |
| **Dependencies** | `docs/GDD/03_HeroSystem.md`, `docs/TDD/04_HeroService.md` |
| **Implementation Impact** | Cannot implement `Data/Traits.lua` without final numbers. Trait values affect Zone Score, Equipment buying, combat, and mood — a single untuned trait cascades through every system |
| **Estimated Size** | ~4 KB |
| **Location** | `docs/GDD/03B_TraitDatabase.md` |

### 13. EventCatalog.md

| Field | Detail |
|---|---|
| **Purpose** | Complete catalog of every EventBus event: name, producer service, payload shape, all subscriber services, fire conditions. Currently `docs/TDD/02_EventBus.md` lists 6 events but code examples use at least 4 more (RareDropFound, GoldEarned, HeroArrived, ReachedLegendary) |
| **Priority** | P2 — Important |
| **Dependencies** | `docs/TDD/02_EventBus.md`, all TDD service files |
| **Implementation Impact** | Incomplete event catalog causes broken subscriber wiring. GoalService progress hooks depend on events that aren't documented. New services can't discover available events |
| **Estimated Size** | ~3 KB |
| **Location** | `docs/TDD/02B_EventCatalog.md` |

---

## P3 — Nice-to-have (Before Stage 2)

### 14. DungeonDesignSpecification.md

| Field | Detail |
|---|---|
| **Purpose** | Full dungeon specifications: room count, room monster compositions, boss stats, difficulty scaling, entry requirements, specific dungeon instances (e.g., "The Sunken Vault"). Currently `docs/GDD/11_Dungeons.md` describes the framework but no specific dungeons |
| **Priority** | P3 |
| **Dependencies** | `docs/GDD/11_Dungeons.md`, MonsterDataSpecification, ZoneDataSpecification |
| **Implementation Impact** | Cannot implement specific dungeons without this. Party balance testing requires known dungeon difficulty |
| **Estimated Size** | ~6 KB |
| **Location** | `docs/GDD/11B_DungeonDatabase.md` |

### 15. ArtDirectionGuide.md

| Field | Detail |
|---|---|
| **Purpose** | Visual style guide: color palette, character art style, building aesthetic, zone visual themes, UI color scheme, animation principles, Roblox-specific visual constraints |
| **Priority** | P3 |
| **Dependencies** | `docs/GDD/01_GameVision.md` |
| **Implementation Impact** | Without visual direction, art assets will be inconsistent. Roblox's rendering constraints require planning |
| **Estimated Size** | ~4 KB |
| **Location** | `docs/GDD/19_ArtDirection.md` |

### 16. SoundDesign.md

| Field | Detail |
|---|---|
| **Purpose** | Audio specification: ambient sounds per zone, UI sound effects, combat audio, event notification sounds, music loops, Roblox audio API usage |
| **Priority** | P3 |
| **Dependencies** | `docs/GDD/01_GameVision.md`, `docs/GDD/10_World.md` |
| **Implementation Impact** | Audio is a significant polish factor for player retention. Roblox audio has specific licensing constraints |
| **Estimated Size** | ~3 KB |
| **Location** | `docs/GDD/20_SoundDesign.md` |

### 17. AnalyticsSpecification.md

| Field | Detail |
|---|---|
| **Purpose** | Define tracked metrics: economy health indicators (gold velocity, inflation rate, purchase frequency), player engagement (session length, return rate), hero lifecycle metrics, funnel analysis points |
| **Priority** | P3 |
| **Dependencies** | `docs/GDD/07_Economy.md`, `docs/TDD/15_Monetization.md` |
| **Implementation Impact** | Without analytics, tuning decisions are blind. The economy balance ("if gold balances climb without limit" — `docs/GDD/07_Economy.md`) requires runtime monitoring |
| **Estimated Size** | ~4 KB |
| **Location** | `docs/TDD/19_Analytics.md` |

### 18. LocalizationStrategy.md

| Field | Detail |
|---|---|
| **Purpose** | Define localization approach: string externalization, supported languages, event log text templating, UI text pipeline, Roblox localization API usage |
| **Priority** | P3 |
| **Dependencies** | `docs/GDD/16_UI.md`, `docs/TDD/09_EventLogService.md` |
| **Implementation Impact** | Roblox has a global audience. Event log entries use `string.format` with English templates — localization requires early planning or expensive retrofitting |
| **Estimated Size** | ~3 KB |
| **Location** | `docs/TDD/20_Localization.md` |

---

## P4 — Polish (Before Launch)

### 19. DeploymentRunbook.md

| Field | Detail |
|---|---|
| **Purpose** | Production deployment procedures: Rojo sync workflow, Studio publish steps, DataStore migration process, rollback procedures, live-ops commands |
| **Priority** | P4 |
| **Dependencies** | `docs/TDD/01_ProjectArchitecture.md` |
| **Implementation Impact** | Without deployment documentation, each publish is ad-hoc and risky |
| **Estimated Size** | ~3 KB |
| **Location** | `docs/Operations/DeploymentRunbook.md` |

### 20. SecurityAuditChecklist.md

| Field | Detail |
|---|---|
| **Purpose** | Comprehensive security checklist: all remote validation rules, DataStore access patterns, exploit vectors and mitigations, rate-limit configurations, penetration test procedures |
| **Priority** | P4 |
| **Dependencies** | `docs/TDD/12_NetworkArchitecture.md`, `docs/TDD/15_Monetization.md` |
| **Implementation Impact** | Roblox games are heavily targeted by exploiters. The security checklist in `docs/TDD/12_NetworkArchitecture.md` is good but needs expansion for every remote and data flow |
| **Estimated Size** | ~4 KB |
| **Location** | `docs/TDD/21_SecurityChecklist.md` |

### 21. PerformanceBenchmarks.md

| Field | Detail |
|---|---|
| **Purpose** | Target performance metrics: max hero count per server, target frame time, DataStore operation budget, network bandwidth targets, MicroProfiler label specifications |
| **Priority** | P4 |
| **Dependencies** | `docs/TDD/14_Performance.md` |
| **Implementation Impact** | Without quantified targets, "good enough" is undefined. The 50 KB/s bandwidth budget is documented but no CPU/memory targets exist |
| **Estimated Size** | ~3 KB |
| **Location** | `docs/TDD/14B_PerformanceBenchmarks.md` |

### 22. OnboardingGuide.md

| Field | Detail |
|---|---|
| **Purpose** | New developer onboarding: environment setup (Rojo, Studio, Signal/Promise), codebase walkthrough, first-task recommendations, coding standards, PR process |
| **Priority** | P4 |
| **Dependencies** | All Architecture files |
| **Implementation Impact** | Any new contributor (human or AI) needs orientation. The recommended reading order in `docs/Reference/MigrationPlan.md` is a start but doesn't cover tooling setup |
| **Estimated Size** | ~4 KB |
| **Location** | `docs/Reference/OnboardingGuide.md` |

---

## Summary

| Priority | Count | Category |
|---|---|---|
| P0 — Blocker | 3 | AI config, testing, data constraints |
| P1 — Critical | 5 | Error handling, multiplayer, game data specs |
| P2 — Important | 5 | Class balance, skills, UI, traits, events |
| P3 — Nice-to-have | 5 | Dungeons, art, sound, analytics, localization |
| P4 — Polish | 4 | Deployment, security, performance, onboarding |
| **Total** | **22** | |
