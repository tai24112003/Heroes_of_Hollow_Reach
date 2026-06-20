# Sprint 02 — Review

> **Final Sprint Decision:** NOT STARTED
> This file is a template. Complete after Sprint 02 Tasks.md reaches 100% DONE.

---

## Architecture Review

### Rules to Verify

Complete this section after implementation. Depth services must only communicate with L4 via EventBus subscriptions — never called directly by L4.

| Service | Key Rules | API Contract | Status |
|---|---|---|---|
| MoodService | DEP-03 (subscribe only), ARCH-10, PERF-04 | `_docs/API/MoodService.md` | — |
| RelationshipService | DEP-03 (subscribe only), ARCH-10, PERF-07 | `_docs/API/RelationshipService.md` | — |
| FameService | DEP-03 (subscribe only), ARCH-10 | `_docs/API/FameService.md` | — |
| GoalService | DEP-03 (subscribe only), ARCH-10 | `_docs/API/GoalService.md` | — |
| EventLogService (categories) | PERF-08, EVT-06 | `_docs/API/EventLogService.md` | — |
| EquipmentAI (mods) | Stateless, SVC-01 | `_docs/API/EquipmentAI.md` | — |

### Additive Constraint Verification

ADR-013 requires depth services to be purely additive. Verify:

- [ ] Disabling MoodService → core loop runs without errors
- [ ] Disabling RelationshipService → core loop runs without errors
- [ ] Disabling FameService → core loop runs without errors
- [ ] Disabling GoalService → core loop runs without errors
- [ ] No L4 service has a hard require on any L5 module introduced this sprint

---

## Code Review

### Checklist Reference

Full checklist: `_docs/Quality/CodeReviewChecklist.md` (83 items, 15 sections)

Key items specific to Sprint 02:

- [ ] Every `.luau` file opens with `--!strict`
- [ ] No `any` in public function signatures
- [ ] All depth services subscribe via `EventBus:on()` — never expose callbacks for L4 to call
- [ ] `MAX_RELATIONSHIPS` cap enforced — prune weakest affinity, never grow unbounded
- [ ] `MAX_LOG_ENTRIES` cap enforced — Legendary entries excluded from pruning
- [ ] MoodService per-tick decay does not allocate per call (no closures in hot path)
- [ ] FameService `getDiscount()` clamped to minimum price floor — cannot produce negative prices
- [ ] GoalService `Goals.lua` — each template has all required fields (id, name, targetCount, validClasses, validTraits, rewardMood, rewardFame, eventTrigger)
- [ ] SpawnerService fame integration uses injected callback pattern from FIX-06 — no new FameService require

---

## Performance Notes

### Targets (from README.md)

| Target | Threshold | Verified |
|---|---|---|
| Depth services per-tick overhead | < 1ms per player per tick (PC-DEP01) | — |
| Additive constraint | Removing any depth service leaves tick < 4ms budget | — |

Measure using Studio Microprofiler. Compare tick duration with depth services enabled vs disabled. Delta must stay under 1ms per player.

---

## Security Notes

- [ ] MoodService and GoalService do not expose data to client beyond what StateReplicator already replicates
- [ ] FameService shop discount is calculated server-side — client receives the final price, not the discount factor
- [ ] No new RemoteFunction introduced this sprint

---

## Regression Notes

### Checklist Reference

Full regression checklist: `_docs/Quality/RegressionChecklist.md`

Key regression check groups for Stage 1:

- [ ] RG-MD01–MD06: Mood system (band transitions, shopping modifiers, decay, event triggers)
- [ ] RG-R01–R06: Relationship system (friend/rival formation, affinity bounds, MAX_RELATIONSHIPS cap)
- [ ] RG-GL01–GL05: Goal system (initial assignment, progress tracking, completion flow, new goal roll)
- [ ] RG-FM01–FM04: Fame system (addFame, discount clamping, visitor rate, quest unlock threshold)

### Core Loop Regression (non-regression from Sprint 01)

- [ ] RG-H01–H12 still pass with depth services active
- [ ] RG-C01–C10 still pass with depth services active
- [ ] RG-E01–E12 still pass with depth services active

---

## Issues Found

_Complete after implementation and Stage 1 test._

---

## Approved Changes

_Complete after implementation and Stage 1 test._

---

## Deferred Changes

_Complete after implementation and Stage 1 test._

---

## Final Sprint Decision

**NOT STARTED**

Allowed decisions: APPROVED / APPROVED WITH CHANGES / REJECTED

Do not fill this in until:
1. All T02 tasks are DONE
2. Stage 1 integration test (T02-009) passes
3. Additive constraint verified (core loop survives with any single depth service disabled)
4. All architecture rules and performance targets verified above
