# Sprint 01 — Prove the Loop

> **Status:** NOT STARTED
> **Milestone:** M2 — Core Loop
> **Stage:** Stage 0

---

## Sprint Goal

Build the core gameplay loop: heroes spawn, choose zones, hunt monsters, earn gold, return to town, buy gear. This is the Stage 0 success test — "Is it satisfying to watch heroes spawn, choose sensible zones, earn gold, and buy your gear — with the log giving them identity?"

If yes: proceed to Sprint 02. If no: fix the loop first.

---

## Milestone

M2 — Core Loop

**Reference:** `_docs/Engineering/MilestoneBreakdown.md § M2`

---

## Dependencies

- Sprint 00 COMPLETE
- FIX-01 through FIX-07 ALL RESOLVED (see `_docs/Sprint/Sprint00/Tasks.md`)
- At least 2 T1 zones in Zones.lua
- At least 3–4 starter items in Items.lua
- Warrior, Archer, Mage defined in Classes.lua

---

## Scope

**In scope:**
- SimulationService (master tick, bucket scheduling)
- HeroService (FSM, state transitions, zone selection, stuck detection)
- SpawnerService (arrivals, hero cap)
- CombatService (effective stats, combat resolution, hospitalize, durability wear)
- EquipmentAI (equipment score, need score, value ratio, buy decision)
- EconomyService (transactions, repairs, one shop)
- TownService (buildings, zone unlocks, hero cap)
- CraftingService (basic)
- DataService (if not already complete from Sprint 00)
- StateReplicator (batched hero updates)
- Basic EventLogService (unfiltered log)
- Init.server.luau (5-phase boot orchestrator)
- Static data population (Items, Zones, Monsters, Classes)

**Out of scope:**
- Mood system
- Wealth classes (all heroes are Normal)
- Relationships (none)
- Goals, Fame, Prestige (none)
- Dungeons, parties (none)
- Multiple workshops or recipe trees
- Event log categories and filters
- Full client UI (basic placeholder only)

---

## Deliverables

| Deliverable | Feature Ref | Reference |
|---|---|---|
| DataService with ProfileStore | F-07 | `_docs/API/DataService.md` |
| StateReplicator (dirty-set/flush) | F-08 | `_docs/API/StateReplicator.md` |
| SimulationService (bucketed tick) | F-09 | `_docs/API/SimulationService.md` |
| HeroService (FSM, ZoneScore, stuck) | F-10 | `_docs/API/HeroService.md` |
| SpawnerService (arrivals, cap) | F-11 | `_docs/API/SpawnerService.md` |
| CombatService (stat-based) | F-12 | `_docs/API/CombatService.md` |
| EquipmentAI (scoring, buy decision) | F-13 | `_docs/API/EquipmentAI.md` |
| EconomyService (gold, shop, repairs) | F-14 | `_docs/API/EconomyService.md` |
| TownService (buildings, upgrades) | F-15 | `_docs/API/TownService.md` |
| CraftingService (basic) | F-16 | `_docs/API/CraftingService.md` |
| EventLogService (basic, unfiltered) | F-17 | `_docs/API/EventLogService.md` |
| Init.server.luau (5-phase boot) | — | `_docs/Architecture/InitializationOrder.md` |
| Static data (Items, Zones, Monsters, Classes) | F-04 | `_docs/Engineering/FeatureImplementationOrder.md` |

---

## Definition of Done Reference

`_docs/Quality/DefinitionOfDone.md § M2`

**Key performance targets:**
- Tick < 4ms at 30 heroes (PC-CPU01)
- HeroBatchUpdate payload < 2 KB at 30 heroes (PC-REP02)
- S→C bandwidth < 15 KB/s (PC-NET01)
- Profile load < 500ms

---

## Related Engineering Documents

- `_docs/Engineering/FeatureImplementationOrder.md` — F-04, F-07 through F-17
- `_docs/Engineering/MilestoneBreakdown.md` — M2 acceptance criteria and performance targets
- `_docs/Architecture/SimulationLoop.md` — tick architecture and bucket scheduling
- `_docs/Architecture/InitializationOrder.md` — 5-phase boot sequence
- `_docs/Engineering/CodeGenerationGuide.md` — per-service implementation guides
- `_docs/AI/AGENTS.md` — implementation rules (mandatory reading before each service)
- `_docs/ADR/ADR-005-Simulation-Tick.md` — why bucketed simulation
- `_docs/ADR/ADR-006-Hero-FSM.md` — why 6-state FSM
- `_docs/ADR/ADR-007-Defensive-Persistence.md` — why ProfileStore
- `_docs/ADR/ADR-008-Batched-Replication.md` — why StateReplicator dirty-set model
