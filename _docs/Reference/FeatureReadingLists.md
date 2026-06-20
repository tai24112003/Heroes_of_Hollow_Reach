# Feature Reading Lists

For every major feature, this list tells you exactly which documents to load. Load ONLY the listed files to minimize AI context usage.

---

## Hero AI

| Priority | Document | Why |
|---|---|---|
| 1 | Knowledge/Hero.md | Quick reference |
| 2 | GDD/03_HeroSystem.md | Design spec |
| 3 | TDD/04_HeroService.md | Implementation |
| 4 | Architecture/SimulationLoop.md | Tick architecture |

---

## Zone Selection

| Priority | Document | Why |
|---|---|---|
| 1 | Knowledge/Hero.md | Hero context |
| 2 | Knowledge/World.md | Zone context |
| 3 | GDD/04_ZoneSelectionAI.md | Algorithm design |
| 4 | TDD/04_HeroService.md | chooseZone() code |

---

## Combat

| Priority | Document | Why |
|---|---|---|
| 1 | Knowledge/Combat.md | Quick reference |
| 2 | Knowledge/Hero.md | Hero data context |
| 3 | GDD/05_Combat.md | Reward tables |
| 4 | TDD/05_CombatService.md | Implementation |
| 5 | Architecture/DataFlow.md | Event flow |

---

## Equipment & Buying

| Priority | Document | Why |
|---|---|---|
| 1 | Knowledge/Equipment.md | Quick reference |
| 2 | GDD/06_Equipment.md | Formulas, worked examples |
| 3 | TDD/06_EquipmentAI.md | Buy decision code |
| 4 | TDD/13_ConfigSystem.md | Tunable values |

---

## Economy

| Priority | Document | Why |
|---|---|---|
| 1 | Knowledge/Economy.md | Quick reference |
| 2 | GDD/07_Economy.md | Money flow design |
| 3 | GDD/06_Equipment.md | Value Ratio, pricing |
| 4 | TDD/05_CombatService.md | Repair/wear code |
| 5 | TDD/06_EquipmentAI.md | Buy decision |

---

## Crafting

| Priority | Document | Why |
|---|---|---|
| 1 | Knowledge/Crafting.md | Quick reference |
| 2 | Knowledge/Equipment.md | Item context |
| 3 | GDD/09_Crafting.md | Crafting design |
| 4 | GDD/08_Buildings.md | Workshop buildings |

---

## Buildings & Town

| Priority | Document | Why |
|---|---|---|
| 1 | Knowledge/Buildings.md | Quick reference |
| 2 | GDD/08_Buildings.md | Building design |
| 3 | GDD/07_Economy.md | Revenue context |

---

## Dungeons & Parties

| Priority | Document | Why |
|---|---|---|
| 1 | Knowledge/Party.md | Quick reference |
| 2 | GDD/11_Dungeons.md | Dungeon design |
| 3 | TDD/07_PartyService.md | Implementation |
| 4 | Knowledge/Combat.md | Combat context |

---

## Fame

| Priority | Document | Why |
|---|---|---|
| 1 | Knowledge/Fame.md | Quick reference |
| 2 | GDD/14_FameReputation.md | Fame design |
| 3 | TDD/10_FameGoalsPrestige.md | FameService code |

---

## Hero Goals

| Priority | Document | Why |
|---|---|---|
| 1 | Knowledge/Goals.md | Quick reference |
| 2 | GDD/15_HeroGoals.md | Goal design |
| 3 | TDD/10_FameGoalsPrestige.md | GoalService code |
| 4 | TDD/02_EventBus.md | Event integration |

---

## Prestige / Endgame

| Priority | Document | Why |
|---|---|---|
| 1 | Knowledge/Prestige.md | Quick reference |
| 2 | GDD/17_Endgame.md | Prestige design |
| 3 | TDD/10_FameGoalsPrestige.md | PrestigeService code |
| 4 | TDD/11_SaveService.md | Soft reset persistence |

---

## Relationships

| Priority | Document | Why |
|---|---|---|
| 1 | Knowledge/Hero.md | Hero context |
| 2 | GDD/13_Relationships.md | Relationship design |
| 3 | TDD/08_MoodRelationships.md | Implementation |

---

## Save System

| Priority | Document | Why |
|---|---|---|
| 1 | Knowledge/Saving.md | Quick reference |
| 2 | TDD/11_SaveService.md | Full spec |
| 3 | TDD/03_DataModel.md | Data shapes |

---

## Networking

| Priority | Document | Why |
|---|---|---|
| 1 | Knowledge/Networking.md | Quick reference |
| 2 | TDD/12_NetworkArchitecture.md | Full spec |
| 3 | Architecture/Networking.md | Diagrams |

---

## UI

| Priority | Document | Why |
|---|---|---|
| 1 | Knowledge/UI.md | Quick reference |
| 2 | GDD/16_UI.md | Screen design |
| 3 | TDD/12_NetworkArchitecture.md | Data source |
