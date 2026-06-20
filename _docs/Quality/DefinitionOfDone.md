# Definition of Done

> Mandatory completion criteria for every feature. A feature is NOT done until every applicable item is checked.

---

## Universal Definition of Done (Applies to ALL Features)

Every feature, regardless of milestone, must satisfy these requirements before it can be marked complete.

### Documentation

- [ ] **DOD-D1:** The API contract in `_docs/API/{Service}.md` exists and matches the implementation exactly (function names, parameters, return types, error cases)
- [ ] **DOD-D2:** The data schemas in `_docs/Data/` are consistent with the implementation (field names, types, defaults)
- [ ] **DOD-D3:** Any new EventBus events are added to `_docs/API/EventBus.md` with producer, payload shape, and subscriber list
- [ ] **DOD-D4:** Any new Config constants are added to `_docs/Data/Config.md` with default value and category

### API Compliance

- [ ] **DOD-A1:** Every public function matches the contract signature in `_docs/API/{Service}.md` — name, parameters, return type
- [ ] **DOD-A2:** Every public function validates its inputs (type, range, ownership)
- [ ] **DOD-A3:** No public function exposes or returns mutable internal state
- [ ] **DOD-A4:** Service has `.init(player)`, `.save(player)`, `.cleanup(player)` lifecycle functions where applicable
- [ ] **DOD-A5:** All return values documented in the API contract are actually returned (no undocumented nil returns)

### Data Compliance

- [ ] **DOD-T1:** All types used match `Types.lua` definitions (`export type`)
- [ ] **DOD-T2:** All enum values are PascalCase strings from the frozen Enums module
- [ ] **DOD-T3:** All IDs are strings, not numbers
- [ ] **DOD-T4:** Persistent timestamps use `os.time()`. Runtime timestamps use `os.clock()`
- [ ] **DOD-T5:** Currency values are non-negative integers
- [ ] **DOD-T6:** No `any` type in public function signatures

### Testing

- [ ] **DOD-X1:** All public API functions have at least one test verifying correct behavior
- [ ] **DOD-X2:** Invalid input test: every public function rejects bad types, out-of-range values, and nil where required
- [ ] **DOD-X3:** EventBus events fire with correct payload shape (verified against catalog)
- [ ] **DOD-X4:** Persistent fields survive a save → load round-trip without data loss or type change
- [ ] **DOD-X5:** Edge cases tested: zero, max, empty table, nil optional, NaN where arithmetic is involved

### Performance

- [ ] **DOD-P1:** No `{}` table constructors inside tick-frequency code paths
- [ ] **DOD-P2:** No `string.format()` or string concatenation in tick-frequency code paths
- [ ] **DOD-P3:** No `Instance.new()` in tick-frequency code paths
- [ ] **DOD-P4:** Caps enforced: MAX_RELATIONSHIPS (8), MAX_LOG_ENTRIES (200), hero cap per player
- [ ] **DOD-P5:** Complexity documented: O(?) for every function called per tick

### Logging

- [ ] **DOD-L1:** Service prefix in all `warn()` calls: `warn("[ServiceName] ...")`
- [ ] **DOD-L2:** Every error path has a `warn()` that identifies the failure and includes relevant IDs
- [ ] **DOD-L3:** No `print()` calls in production code (use `warn()` for diagnostics)
- [ ] **DOD-L4:** No logging inside hot tick paths unless guarded by a debug flag

### Validation

- [ ] **DOD-V1:** Every division operation guards against zero: `math.max(1, denominator)`
- [ ] **DOD-V2:** Every decision-feeding calculation checks for NaN: `if x ~= x then`
- [ ] **DOD-V3:** Every DataStore operation is wrapped in `pcall`
- [ ] **DOD-V4:** EventBus subscriber bodies do NOT need explicit pcall (EventBus handles it), but internal async operations within subscribers do

### Comments

- [ ] **DOD-C1:** File starts with `--!strict`
- [ ] **DOD-C2:** No comments explaining WHAT the code does (well-named identifiers suffice)
- [ ] **DOD-C3:** Comments exist ONLY where the WHY is non-obvious: hidden constraints, subtle invariants, workarounds
- [ ] **DOD-C4:** No TODO/FIXME left without a linked issue or documented plan

### Profiling

- [ ] **DOD-F1:** Services called per tick have `debug.profilebegin()` / `debug.profileend()` labels on the entry function (MicroProfiler support)
- [ ] **DOD-F2:** Tick budget verified: service's per-tick contribution measurable and within allocation

### Review

- [ ] **DOD-R1:** Code passes the CodeReviewChecklist (see `Quality/CodeReviewChecklist.md`)
- [ ] **DOD-R2:** Code passes the SecurityChecklist (see `Quality/SecurityChecklist.md`)
- [ ] **DOD-R3:** Code passes the PerformanceChecklist (see `Quality/PerformanceChecklist.md`)
- [ ] **DOD-R4:** No known violations of `_docs/Standards/ArchitectureRules.md` remain

---

## Per-Milestone Definition of Done

### M1 — Foundations

All Universal DoD items above, plus:

| # | Requirement | Verification |
|---|---|---|
| M1-1 | `rojo serve` syncs to Studio without errors | Run `rojo serve`, open Studio, confirm no errors in Output |
| M1-2 | `require(Types)` returns all 19 types | Script: require and verify each export type exists |
| M1-3 | All 14 enums are frozen with PascalCase values | Script: iterate enums, verify `table.isfrozen()`, check casing |
| M1-4 | `require(Config)` returns frozen table with all 35 constants | Script: verify each constant exists and is non-nil |
| M1-5 | 6 "tune" constants have provisional defaults (not 0 or nil) | Inspect Config — no constant is 0, nil, or "tune" |
| M1-6 | All 7 Data modules return non-empty frozen tables | Script: require each, verify ≥ 1 entry, verify frozen |
| M1-7 | EventBus fire/on/off work with pcall isolation | Test: fire with 3 subscribers, 1 throws → other 2 execute |
| M1-8 | DataService round-trip: template → save → load → verify | Automated test comparing saved vs loaded profile |
| M1-9 | BindToClose saves all active profiles | Simulate shutdown, verify profile persistence |
| M1-10 | Session locking prevents dual-edit | Join same profile from two contexts, verify rejection |
| M1-11 | Data module load < 10ms total | MicroProfiler measurement |
| M1-12 | Profile load/save < 500ms each | Timer measurement across 5 trials |

### M2 — Core Loop

All Universal DoD items, plus:

| # | Requirement | Verification |
|---|---|---|
| M2-1 | Heroes spawn at interval up to heroCap | Run 5 min, verify hero count ≤ heroCap |
| M2-2 | ZoneScore: rookies pick T1, not T3 | Spawn L1 hero, log chooseZone result |
| M2-3 | Combat awards correct gold/XP | Log resolveStep output, verify against monster data |
| M2-4 | Heroes retreat at low HP (not 0) | Monitor hero HP, verify retreat before death |
| M2-5 | Defeated heroes hospitalize and recover | Force defeat, verify hospital timer, verify Resting after |
| M2-6 | EquipmentAI refuses overpriced items | Set price above ValueRatio, verify no purchase |
| M2-7 | Gear condition decreases per hunt | Log condition before/after hunt, verify WEAR_PER_HUNT decrement |
| M2-8 | Repair fees charged correctly | Verify gold deduction matches REPAIR_COST_MULT × baseValue |
| M2-9 | StateReplicator batches at REPLICATE_HZ | Count HeroBatchUpdate fires per second |
| M2-10 | Stuck detection recovers blocked heroes | Force hero into stuck state, verify recovery |
| M2-11 | Gold conservation: in = out + held | Sum all gold sources and sinks over 5 min, verify balance |
| M2-12 | 30 heroes tick at < 4ms per tick budget | MicroProfiler under load |
| M2-13 | StateReplicator batch < 2 KB at 30 heroes | Measure serialized payload size |
| M2-14 | Zero table allocations in tick loop | MicroProfiler GC analysis |

### M3 — Depth Systems

All Universal DoD items, plus:

| # | Requirement | Verification |
|---|---|---|
| M3-1 | Mood affects ZoneScore via moodFactor | Set mood to extremes, verify chooseZone selects differently |
| M3-2 | Happy heroes spend more, Miserable barely shop | Set mood, observe purchase frequency delta |
| M3-3 | Relationships form from shared zone presence | Place 2 heroes in same zone, verify relationship after 10 ticks |
| M3-4 | Relationship count ≤ MAX_RELATIONSHIPS | Give hero 10 zone-mates, verify pruning at 8 |
| M3-5 | Goals assigned on arrival, progress on events | Spawn hero, verify 1–3 goals; kill matching monster, verify progress |
| M3-6 | GoalCompleted fires correctly | Complete a goal, verify event payload matches catalog |
| M3-7 | Fame accumulates from all documented sources | Trigger each fame-granting event, verify fame increases |
| M3-8 | Shop discount scales with fame (clamped) | Set fame to max, verify discount doesn't exceed clamp |
| M3-9 | EventLog categories correct | Trigger all event types, verify category assignment |
| M3-10 | Legendary log entries survive pruning at cap | Fill log to 200 + 1 Legendary, push 10 more, verify Legendary survives |
| M3-11 | All depth services removable without breaking core | Comment out each init(), verify M2 acceptance still passes |

### M4 — Advanced Systems

All Universal DoD items, plus:

| # | Requirement | Verification |
|---|---|---|
| M4-1 | Crafting queue accepts valid recipes | Queue a craft, verify CraftEntry created |
| M4-2 | Craft completion adds item to shop stock | Advance time past duration, verify shop inventory |
| M4-3 | Party forms from Legendary heroes | Ensure 3 Legendary heroes, verify party creation |
| M4-4 | Dungeon rooms progress correctly | Step through rooms, verify room counter increments |
| M4-5 | Boss fight resolves with correct rewards | Kill boss, verify gold split (even), XP (full each), loot (per survivor roll) |
| M4-6 | Prestige checks town level ≥ PRESTIGE_MIN_TOWN_LEVEL | Attempt prestige below level, verify rejection |
| M4-7 | Prestige resets heroes/town/economy, preserves legacy | Execute prestige, verify reset and legacy preservation |
| M4-8 | ProcessReceipt is idempotent | Call twice with same receipt, verify single grant |
| M4-9 | GamePass ownership verified server-side | Mock MarketplaceService, verify server check |

### M5 — Client Layer

All Universal DoD items, plus:

| # | Requirement | Verification |
|---|---|---|
| M5-1 | HeroBatchUpdate renders hero positions and states | Join, observe hero models moving and changing visual state |
| M5-2 | EconomyUpdate populates gold display and shop | Buy an item, verify UI updates |
| M5-3 | EventLog displays filterable entries | Filter by "Combat," verify only combat entries shown |
| M5-4 | SetItemPrice remote works from UI | Set a price via UI, verify server-side update |
| M5-5 | QueueCraft remote works from UI | Queue a craft via UI, verify craft queue |
| M5-6 | UpgradeBuilding remote works from UI | Upgrade a building via UI, verify level increment |
| M5-7 | Mobile touch targets ≥ 44px | Inspect all interactive elements |
| M5-8 | 60 FPS with 30 visible heroes | FPS counter under load |
| M5-9 | Client memory < 50 MB | Memory profiler |

### M6 — Polish

All Universal DoD items, plus:

| # | Requirement | Verification |
|---|---|---|
| M6-1 | All "tune" constants have playtested defaults | Review Config — no "tune" or placeholder values |
| M6-2 | Every C→S RemoteEvent validates type, range, ownership | Send bad data to each remote, verify silent rejection |
| M6-3 | Rate limiting active on all C→S remotes | Spam each remote, verify throttling |
| M6-4 | No exploit allows gold/item/stat manipulation | Penetration test: attempt common exploits |
| M6-5 | Profile size at 30 heroes < 100 KB | Serialize profile, measure byte count |
| M6-6 | MicroProfiler labels on SimulationService.tick, HeroService.tick, CombatService.resolveStep | Open MicroProfiler, verify labels visible |
| M6-7 | CLAUDE.md exists at repository root | Verify file exists and contains project-specific AI instructions |
