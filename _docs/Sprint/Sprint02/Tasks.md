# Sprint 02 — Task Board

> **Board Status:** NOT STARTED
> **Gate:** Sprint 01 must be COMPLETE and Stage 0 success test must PASS before any task in this sprint begins.

---

## TODO

Depth services are purely additive. Implement in any order within this sprint. Each can be tested independently.

---

### T02-001 — MoodService

| Field | Value |
|---|---|
| **Priority** | High |
| **Status** | TODO |

Implement mood bands (Happy/Content/Low/Miserable), `getMoodFactor()`, `adjustMood()`, per-tick decay. Subscribe to `HeroDefeated` (penalty), `ItemSold` (bonus), `GoalCompleted` (bonus). Mood affects `wantsToBuy()` and ZoneScore via EquipmentAI/HeroService hooks.

**Read first:** `_docs/API/MoodService.md`, `_docs/Data/Enums.md § MoodBand`, `_docs/Standards/ArchitectureRules.md` DEP-03 (subscribe via EventBus, never called directly by L4)

---

### T02-002 — RelationshipService

| Field | Value |
|---|---|
| **Priority** | High |
| **Status** | TODO |

Implement shared-zone detection, friend/rival formation from repeated shared activity, affinity delta per tick. Enforce `MAX_RELATIONSHIPS` cap — prune weakest affinity entry when exceeded.

**Read first:** `_docs/API/RelationshipService.md`, `_docs/Standards/ArchitectureRules.md` PERF-07

---

### T02-003 — FameService

| Field | Value |
|---|---|
| **Priority** | High |
| **Status** | TODO |

Implement `addFame()`, `getDiscount()` (clamped to minimum price floor), `townFame()`, `visitorRate()`, `unlocksQuestsFor()`. Subscribe to: `HeroKilledMonster`, `RareDropFound`, `GoalCompleted`, `DungeonCleared`, `ReachedLegendary`.

**Read first:** `_docs/API/FameService.md`

---

### T02-004 — GoalService

| Field | Value |
|---|---|
| **Priority** | High |
| **Status** | TODO |

Implement goal template assignment weighted by hero class and traits, progress tracking from events, completion flow (mood boost + fame gain + log entry + new goal roll). Subscribe to: `HeroArrived` (assignInitial — this is the fix for FIX-04), `HeroKilledMonster`, `GoldEarned`, `DungeonCleared`, `BossKilled`.

**Read first:** `_docs/API/GoalService.md`, `_docs/Data/` (Goal type)

---

### T02-005 — Goals.lua Data Population

| Field | Value |
|---|---|
| **Priority** | High |
| **Status** | TODO |
| **Blocked by** | T02-004 (know required goal template fields first) |

Populate `Data/Goals.lua` with initial goal templates covering all three classes and key traits. Each template needs: id, name, description, targetCount, validClasses, validTraits, rewardMood, rewardFame, eventTrigger.

**Read first:** `_docs/GDD/15_HeroGoals.md`

---

### T02-006 — EventLogService Categories

| Field | Value |
|---|---|
| **Priority** | Medium |
| **Status** | TODO |

Add `EventCategory` field to log entries (Combat/Relationship/Economy/Town/Rare/Legendary). Protect Legendary entries from pruning. Push category filter options to client via `EventLogEntry` remote.

**Read first:** `_docs/API/EventLogService.md`, `_docs/Data/Enums.md § EventCategory`

---

### T02-007 — EquipmentAI Wealth and Mood Modifiers

| Field | Value |
|---|---|
| **Priority** | Medium |
| **Status** | TODO |

Add `wealthMod()` to `wantsToBuy()`: Frugal (×0.7), Normal (×1.0), Spender (×1.4) multipliers on BUY_THRESHOLD. Add `moodFactor()` read from MoodService to adjust shopping frequency.

**Read first:** `_docs/API/EquipmentAI.md`, `_docs/Data/Enums.md § WealthClass`

---

### T02-008 — SpawnerService Fame Integration

| Field | Value |
|---|---|
| **Priority** | Medium |
| **Status** | TODO |

Wire the injected `getFameFn` callback (added in FIX-06) to influence recruit quality weighting in `tryArrival`. Higher town fame → higher chance of better class/trait combinations.

**Read first:** `_docs/API/SpawnerService.md`

---

### T02-009 — Stage 1 Integration Test

| Field | Value |
|---|---|
| **Priority** | High |
| **Status** | TODO |
| **Blocked by** | All other T02 tasks must be DONE |

Verify depth systems are purely additive: disable MoodService → core loop still runs without errors. Verify: mood Miserable heroes barely shop, friends give mood boosts when in same zone, goal completion fires mood + fame + Legendary log entry, famous heroes get shop discounts.

**Reference:** `_docs/Sprint/Sprint02/README.md` Acceptance Criteria, `_docs/Quality/RegressionChecklist.md` RG-MD01–MD06, RG-R01–R06, RG-GL01–GL05, RG-FM01–FM04
