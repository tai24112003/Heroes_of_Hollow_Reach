# Sprint 02 — First Depth

> **Status:** NOT STARTED
> **Milestone:** M3 — Depth Systems
> **Stage:** Stage 1

---

## Sprint Goal

Add the systems that turn heroes from units into characters: Mood with spending modifiers, Wealth Classes, Friend/Rival relationships, Hero Goals, and active Fame effects. These are the attachment multipliers — the "RimWorld layer."

---

## Milestone

M3 — Depth Systems

**Reference:** `_docs/Engineering/MilestoneBreakdown.md § M3`

---

## Dependencies

- Sprint 01 COMPLETE
- Stage 0 success test PASSED ("Is it satisfying to watch heroes spawn...?")
- EventBus operational: `HeroKilledMonster`, `HeroDefeated`, `BossKilled`, `ItemSold`, `GoldEarned` all firing correctly
- CombatService, EconomyService, HeroService stable (these are now locked from modification)

---

## Scope

**In scope:**
- MoodService (full band modifiers: shopping enthusiasm, zone choice, decay tick)
- Wealth classes (Frugal/Normal/Spender, wealthMod in EquipmentAI)
- RelationshipService (friend/rival formation, affinity tracking, MAX_RELATIONSHIPS cap)
- GoalService (goal templates, weighted assignment by class/traits, progress from events, completion)
- FameService (active effects: shop discounts, visitor rate, quest unlocks, recruit quality)
- EventLogService categories (Combat, Relationship, Economy, Town, Rare, Legendary) and client filters
- Goals.lua data module (goal templates)
- EquipmentAI wealthMod and moodFactor integration
- SpawnerService fame-based recruit quality (injected callback, per FIX-06 pattern)

**Out of scope:**
- Dungeons, parties, bosses
- Hero classes 4–5 (Cleric, Rogue)
- Prestige / Legacy Points
- Hardcore permadeath
- Deeper crafting trees
- Lovers/family relationship tiers
- Full client UI for depth systems (placeholder only)

---

## Deliverables

| Deliverable | Feature Ref | Reference |
|---|---|---|
| MoodService (bands, modifiers, decay) | F-18 | `_docs/API/MoodService.md` |
| RelationshipService (friend/rival, affinity) | F-19 | `_docs/API/RelationshipService.md` |
| FameService (active effects, town fame) | F-20 | `_docs/API/FameService.md` |
| GoalService (templates, progress, completion) | F-21 | `_docs/API/GoalService.md` |
| EventLogService categories + filters | F-22 | `_docs/API/EventLogService.md` |
| Goals.lua data population | F-04 ext | `_docs/GDD/15_HeroGoals.md` |
| EquipmentAI wealthMod + moodFactor | — | `_docs/API/EquipmentAI.md` |
| SpawnerService fame integration | — | `_docs/API/SpawnerService.md` |

---

## Definition of Done Reference

`_docs/Quality/DefinitionOfDone.md § M3`

**Key constraint:** Depth systems add < 1ms to per-player tick. Each depth service is purely additive — removing any one must not break the core loop (ADR-013).

---

## Related Engineering Documents

- `_docs/Engineering/FeatureImplementationOrder.md` — F-18 through F-22
- `_docs/Engineering/MilestoneBreakdown.md` — M3 acceptance criteria
- `_docs/ADR/ADR-013-Core-Depth-Split.md` — why depth is additive and EventBus-driven
- `_docs/ADR/ADR-004-EventBus-Decoupling.md` — depth services subscribe, never get called directly
- `_docs/Engineering/CodeGenerationGuide.md` — per-service implementation guides
- `_docs/AI/AGENTS.md` — implementation rules (read before each service)
