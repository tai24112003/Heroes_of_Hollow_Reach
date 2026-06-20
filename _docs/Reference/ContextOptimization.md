# Context Optimization Guide

This document helps you choose which files to load for AI-assisted development, minimizing context usage while maximizing relevance.

---

## Document Sizes

### Very Small (1–2 pages, < 2 KB)

| Document | Estimated Size |
|---|---|
| Knowledge/Buildings.md | ~1.5 KB |
| Knowledge/Crafting.md | ~1.2 KB |
| Knowledge/World.md | ~1.5 KB |
| Knowledge/Saving.md | ~1.5 KB |
| Knowledge/Networking.md | ~1.5 KB |
| Knowledge/Party.md | ~1.5 KB |
| Knowledge/Fame.md | ~1.2 KB |
| Knowledge/Goals.md | ~1.5 KB |
| Knowledge/Prestige.md | ~1.2 KB |
| Knowledge/UI.md | ~1.2 KB |
| TDD/02_EventBus.md | ~1.5 KB |
| TDD/09_EventLogService.md | ~1.2 KB |
| TDD/15_Monetization.md | ~1.0 KB |

### Small (3–5 pages, 2–5 KB)

| Document | Estimated Size |
|---|---|
| Knowledge/Hero.md | ~3.5 KB |
| Knowledge/Combat.md | ~2.5 KB |
| Knowledge/Economy.md | ~2.5 KB |
| Knowledge/Equipment.md | ~2.5 KB |
| GDD/01_GameVision.md | ~2.0 KB |
| GDD/02_CoreGameplayLoop.md | ~2.5 KB |
| GDD/05_Combat.md | ~2.5 KB |
| GDD/07_Economy.md | ~2.0 KB |
| GDD/08_Buildings.md | ~2.0 KB |
| GDD/09_Crafting.md | ~2.0 KB |
| GDD/10_World.md | ~2.0 KB |
| GDD/12_Progression.md | ~2.5 KB |
| GDD/13_Relationships.md | ~2.5 KB |
| GDD/14_FameReputation.md | ~2.5 KB |
| TDD/03_DataModel.md | ~2.5 KB |
| TDD/07_PartyService.md | ~3.0 KB |
| TDD/08_MoodRelationships.md | ~2.5 KB |
| TDD/11_SaveService.md | ~3.0 KB |
| TDD/14_Performance.md | ~2.5 KB |
| All Architecture files | ~2-4 KB each |
| All Sprint files | ~3-4 KB each |

### Medium (5–10 pages, 5–10 KB)

| Document | Estimated Size |
|---|---|
| GDD/03_HeroSystem.md | ~6.0 KB |
| GDD/04_ZoneSelectionAI.md | ~5.5 KB |
| GDD/11_Dungeons.md | ~3.5 KB |
| GDD/15_HeroGoals.md | ~5.0 KB |
| GDD/16_UI.md | ~3.5 KB |
| GDD/17_Endgame.md | ~5.5 KB |
| GDD/18_Scope.md | ~3.0 KB |
| TDD/01_ProjectArchitecture.md | ~3.0 KB |
| TDD/04_HeroService.md | ~6.0 KB |
| TDD/05_CombatService.md | ~5.0 KB |
| TDD/06_EquipmentAI.md | ~4.5 KB |
| TDD/10_FameGoalsPrestige.md | ~5.5 KB |
| TDD/12_NetworkArchitecture.md | ~4.5 KB |
| TDD/13_ConfigSystem.md | ~4.0 KB |
| TDD/16_BuildOrder.md | ~3.5 KB |

### Large (10–20 pages, 10+ KB)

| Document | Estimated Size |
|---|---|
| GDD/06_Equipment.md | ~10.0 KB |

---

## Recommended Loading Groups

### For a quick feature check (~5 KB)
Load: 1 Knowledge file only

### For implementing a feature (~15-25 KB)
Load: 1 Knowledge + 1 GDD + 1 TDD file

### For cross-system work (~30-40 KB)
Load: Sprint context + relevant Knowledge files + Architecture diagram

### For architecture decisions (~20 KB)
Load: Architecture files + relevant TDD files

---

## Context Budget Examples

| Task | Files to Load | Total ~KB |
|---|---|---|
| Fix a combat bug | Knowledge/Combat.md + TDD/05_CombatService.md | ~7.5 KB |
| Implement goals | Knowledge/Goals.md + GDD/15_HeroGoals.md + TDD/10_FameGoalsPrestige.md | ~12 KB |
| Tune economy | Knowledge/Economy.md + Knowledge/Equipment.md + TDD/13_ConfigSystem.md | ~9 KB |
| Full Sprint 01 | Sprint01/README.md + 4 Knowledge files + 3 TDD files | ~35 KB |
| Understand architecture | All Architecture files | ~25 KB |

---

## Rules of Thumb

1. **Always start with the Knowledge file** — it's the cheapest way to get oriented.
2. **Load GDD only when you need design rationale** — the "why" behind decisions.
3. **Load TDD only when you need implementation detail** — the "how" of code.
4. **Architecture files are for cross-system understanding** — load when touching multiple services.
5. **Sprint context includes everything** — use it when starting a full sprint of work.
6. **Never load the original monolithic GDD/TDD** — use the split versions instead.

---

## Comparison: Before vs. After

| Scenario | Before (Monolithic) | After (Modular) |
|---|---|---|
| Fix a combat bug | Load entire GDD (30KB) + TDD (30KB) = **60 KB** | Knowledge/Combat + TDD/CombatService = **~7.5 KB** |
| Implement goals | Load entire GDD + TDD = **60 KB** | 3 focused files = **~12 KB** |
| Tune economy | Load entire GDD + TDD = **60 KB** | 3 focused files = **~9 KB** |
| **Context savings** | — | **75-87% reduction** |
