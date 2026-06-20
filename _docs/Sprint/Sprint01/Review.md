# Sprint 01 — Review

> **Final Sprint Decision:** NOT STARTED
> This file is a template. Complete after Sprint 01 Tasks.md reaches 100% DONE.

---

## Architecture Review

### Rules to Verify

Complete this section after implementation. Check each service against its API contract and the rules listed.

| Service | Key Rules | API Contract | Status |
|---|---|---|---|
| DataService | SVC-02, SVC-04, PERF-03 | `_docs/API/DataService.md` | — |
| StateReplicator | NET-02, NET-03, PERF-05 | `_docs/API/StateReplicator.md` | — |
| SimulationService | PERF-01, PERF-02, SVC-01 | `_docs/API/SimulationService.md` | — |
| HeroService | SVC-02, ARCH-10, OWN-01 | `_docs/API/HeroService.md` | — |
| SpawnerService | ARCH-10, DEP-03, SVC-03 | `_docs/API/SpawnerService.md` | — |
| CombatService | DEP-03, OWN-01 | `_docs/API/CombatService.md` | — |
| EquipmentAI | SVC-01 (stateless) | `_docs/API/EquipmentAI.md` | — |
| EconomyService | OWN-02, ARCH-04 | `_docs/API/EconomyService.md` | — |
| TownService | ARCH-10 | `_docs/API/TownService.md` | — |
| CraftingService | SVC-02 | `_docs/API/CraftingService.md` | — |
| EventLogService | PERF-08, EVT-06 | `_docs/API/EventLogService.md` | — |
| Init.server.luau | Phase order, no circular requires | `_docs/Architecture/InitializationOrder.md` | — |

### FIX Verification

Confirm each pre-sprint fix was correctly applied before reviewing Sprint 01 code.

| FIX | Description | Verified |
|---|---|---|
| FIX-01 | ServerConfig.luau exists with all security-sensitive constants | — |
| FIX-02 | GetHeroCount RemoteFunction replaced with push RemoteEvent | — |
| FIX-03 | SpawnerService uses `{ [Player]: ... }` keyed state | — |
| FIX-04 | GoalService subscribes to HeroArrived — not called by SpawnerService | — |
| FIX-05 | MoodService.apply() removed from CombatService.hospitalize() | — |
| FIX-06 | SpawnerService.init() accepts injected getFameFn callback | — |
| FIX-07 | wally.toml declares ProfileStore or vendored file present | — |

---

## Code Review

### Checklist Reference

Full checklist: `_docs/Quality/CodeReviewChecklist.md` (83 items, 15 sections)

Key items for Sprint 01:

- [ ] Every `.luau` file opens with `--!strict`
- [ ] No `any` in public function signatures
- [ ] All public functions match API contract signatures exactly — no added parameters, no renames
- [ ] Per-player state is keyed by `Player` in every service that holds mutable state
- [ ] No L4 service requires an L5 module
- [ ] EventBus.fire() called with `(eventName: string, payload: table)` — no variadic calls
- [ ] `pcall` around all EventBus subscribers
- [ ] `debug.profilebegin`/`debug.profileend` present in SimulationService tick body
- [ ] DataService BindToClose handler present
- [ ] No RemoteFunctions for gameplay paths
- [ ] StateReplicator payload contains only: id, hp, state, x, z, moodBand

---

## Performance Notes

### Targets (from README.md)

| Target | Threshold | Verified |
|---|---|---|
| Server tick duration | < 4ms at 30 heroes (PC-CPU01) | — |
| HeroBatchUpdate payload | < 2 KB at 30 heroes (PC-REP02) | — |
| S→C bandwidth | < 15 KB/s (PC-NET01) | — |
| Profile load time | < 500ms | — |

Measure using `debug.profilebegin`/`debug.profileend` in Studio Microprofiler. Record peak values from Stage 0 integration test.

---

## Security Notes

- [ ] All security-sensitive constants are in ServerScriptService (not replicated) after FIX-01
- [ ] No RemoteFunction exposed to client (FIX-02)
- [ ] DataService validates incoming data at system boundary before writing to ProfileStore
- [ ] No player-supplied values used in arithmetic without bounds checking

---

## Regression Notes

### Checklist Reference

Full regression checklist: `_docs/Quality/RegressionChecklist.md`

Key regression check groups for Stage 0:

- [ ] RG-H01–H12: Hero FSM transitions (all 6 states reachable, no stuck heroes after 60 seconds)
- [ ] RG-C01–C10: Combat resolution (damage formula, crit, hospitalize, durability decay)
- [ ] RG-E01–E12: Economy flow (gold earned → shop purchase → gold removed, auto-repair fires)

---

## Issues Found

_Complete after implementation and Stage 0 test._

---

## Approved Changes

_Complete after implementation and Stage 0 test._

---

## Deferred Changes

_Complete after implementation and Stage 0 test._

---

## Final Sprint Decision

**NOT STARTED**

Allowed decisions: APPROVED / APPROVED WITH CHANGES / REJECTED

Do not fill this in until:
1. All T01 tasks are DONE
2. Stage 0 integration test (T01-014) passes
3. All architecture rules and performance targets verified above
