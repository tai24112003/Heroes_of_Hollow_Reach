# Milestone Breakdown

> Every system converted into milestones with deliverables, definition of done, and rollback strategy.

---

## M1 — Foundations

> **Goal:** A Roblox project that loads without errors, has all types/config/data, can save and load a player profile, and has EventBus infrastructure ready.

### Deliverables

| # | Deliverable | Feature Ref |
|---|---|---|
| 1 | `default.project.json` (Rojo) | F-01 |
| 2 | `ReplicatedStorage/Shared/Types.lua` — all 19 types, 14 enums | F-02 |
| 3 | `ReplicatedStorage/Shared/Config.lua` + `ServerScriptService/ServerConfig.lua` | F-03 |
| 4 | `Data/Items.lua`, `Data/Zones.lua`, `Data/Monsters.lua`, `Data/Classes.lua`, `Data/Traits.lua`, `Data/Goals.lua`, `Data/Dungeons.lua` | F-04 |
| 5 | `ReplicatedStorage/Util/EventBus.lua` (Signal-based) | F-05 |
| 6 | `ReplicatedStorage/Remotes/` — all RemoteEvent definitions | F-06 |
| 7 | `ServerScriptService/Services/DataService.lua` | F-07 |

### Definition of Done

- [ ] `rojo serve` syncs to Studio without errors
- [ ] `require(Types)` returns all types; Luau strict mode passes
- [ ] `require(Config)` returns frozen table with all 35 constants
- [ ] All 7 Data modules return non-empty frozen tables
- [ ] EventBus.fire() calls all subscribers; pcall wraps each
- [ ] DataService creates profile from template for new player
- [ ] DataService saves and loads profile correctly (round-trip test)
- [ ] BindToClose saves all active profiles
- [ ] Session locking prevents dual-edit

### Required Tests

- Round-trip save/load: create profile → save → load → verify all fields match
- BindToClose: simulate shutdown → verify all profiles saved
- EventBus: fire with 3 subscribers, 1 throws → other 2 still execute
- Schema migration: load v0 profile → verify migrated to v1

### Performance Targets

- Data module load: < 10ms total
- Profile load: < 500ms (DataStore latency)
- Profile save: < 500ms

### Estimated Size

~860 lines of code across 12+ files.

### Rollback Strategy

If DataService has critical bugs, revert to in-memory-only profiles (no persistence) for testing. All other M1 deliverables are independent.

---

## M2 — Core Loop (Sprint 01)

> **Goal:** Heroes spawn, choose zones, hunt monsters, earn gold, return to town, buy gear. The event log gives them identity. This is the Stage 0 success test.

### Deliverables

| # | Deliverable | Feature Ref |
|---|---|---|
| 1 | `TownService.lua` | F-08 |
| 2 | `HeroService.lua` — FSM, generation, tick, chooseZone, checkStuck | F-09 |
| 3 | `CombatService.lua` — effectiveStats, resolveStep, hospitalize, applyWear | F-10 |
| 4 | `EconomyService.lua` — shop, transactions, repairs | F-11 |
| 5 | `SpawnerService.lua` — arrivals, cap | F-12 |
| 6 | `SimulationService.lua` — master tick, bucketing | F-13 |
| 7 | `EquipmentAI.lua` — score, wantsToBuy, wealthMod | F-14 |
| 8 | `StateReplicator.lua` — dirty set, batched flush | F-15 |

### Definition of Done

- [ ] Heroes spawn at interval up to heroCap
- [ ] Heroes choose zones using ZoneScore (rookies pick T1, not T3)
- [ ] Combat resolves with correct gold/XP rewards
- [ ] Heroes retreat at low HP
- [ ] Defeated heroes enter Hospital and recover after timer
- [ ] Heroes buy gear using NeedScore + ValueRatio gate
- [ ] Overpriced items are refused
- [ ] Gear condition decreases per hunt (WEAR_PER_HUNT)
- [ ] Repair fees charged on return to town
- [ ] StateReplicator sends batched updates at REPLICATE_HZ
- [ ] Stuck detection recovers blocked heroes
- [ ] Gold flows: monsters → heroes → shop → player

### Required Tests

- Spawn 10+ heroes; verify full loop runs for 5 minutes without errors
- L1 hero picks T1 zone, not T2/T3
- Set price above ValueRatio threshold → heroes refuse
- Hero reaches 0 HP → hospitalized → recovers → resumes
- Gear at 50% condition → effectiveStats reduced
- Verify gold conservation: gold entering system = gold in system + gold spent

### Performance Targets

- 30 heroes ticking at SIM_HZ without frame drops (< 4ms per tick budget)
- StateReplicator batch: < 2 KB per flush at 30 heroes
- Zero table allocations in hot tick loop

### Estimated Size

~2,600 lines of code across 8 service files.

### Rollback Strategy

If HeroService FSM has critical bugs, disable SpawnerService (no new heroes) and debug with manually-spawned test heroes. If CombatService balance is broken, adjust monster stats in Data/Monsters rather than changing service code.

---

## M3 — Depth Systems (Sprint 02)

> **Goal:** Heroes become characters with mood, relationships, goals, and fame. Attachment multipliers make the loop meaningful.

### Deliverables

| # | Deliverable | Feature Ref |
|---|---|---|
| 1 | `MoodService.lua` | F-16 |
| 2 | `RelationshipService.lua` | F-17 |
| 3 | `GoalService.lua` | F-18 |
| 4 | `FameService.lua` | F-19 |
| 5 | `EventLogService.lua` (categories, filtering) | F-20 |

### Definition of Done

- [ ] Mood affects buying (Happy heroes spend more, Miserable barely shop)
- [ ] Mood affects zone choice via moodFactor in ZoneScore
- [ ] Wealth classes visibly change spending patterns
- [ ] Friends form from shared zone presence
- [ ] Relationships capped at MAX_RELATIONSHIPS (8)
- [ ] Goals assigned on arrival, progress on matching events
- [ ] Goal completion fires GoalCompleted → mood boost + fame gain
- [ ] Fame accumulates from documented event sources
- [ ] Shop discounts scale with hero fame (clamped)
- [ ] Event log entries have correct categories
- [ ] Legendary log entries are protected from pruning

### Required Tests

- Set mood to 0 → verify moodFactor = 0.5
- Force two heroes into same zone 10 ticks → verify relationship created
- Complete a goal → verify GoalCompleted event fires → mood increases
- Fill log to 200 + add Legendary → verify Legendary survives pruning
- Max fame to 1000 → verify discount is clamped (not free items)

### Performance Targets

- MoodService: O(1) per mood change
- RelationshipService: O(R) where R = relationship count per hero (max 8)
- GoalService: O(G) where G = goals per hero (max 3)
- EventLogService: O(1) per push, O(N) for pruning (amortized)

### Estimated Size

~980 lines of code across 5 service files.

### Rollback Strategy

All depth services are additive — they subscribe to EventBus events. Disabling any depth service requires only commenting out its init() call. The core loop continues unaffected.

---

## M4 — Advanced Systems

> **Goal:** Crafting, dungeons, prestige, and monetization. The endgame takes shape.

### Deliverables

| # | Deliverable | Feature Ref |
|---|---|---|
| 1 | `CraftingService.lua` | F-21 |
| 2 | `PartyService.lua` | F-22 |
| 3 | `PrestigeService.lua` | F-23 |
| 4 | `MonetizationService.lua` | F-24 |

### Definition of Done

- [ ] Crafting queue accepts recipes; completion adds items to shop
- [ ] Parties form from eligible Legendary heroes
- [ ] Dungeon rooms progress; boss fight resolves
- [ ] Rewards distributed per split rules
- [ ] Prestige checks town level requirement
- [ ] Prestige resets correctly; legacy data preserved
- [ ] ProcessReceipt is idempotent
- [ ] GamePass ownership verified server-side

### Required Tests

- Queue a craft; advance time; verify item appears in shop
- Form a 3-hero party; complete dungeon; verify gold split and XP awards
- Prestige at eligible town level; verify heroes reset; verify LP earned
- Call ProcessReceipt twice with same receipt → verify single grant

### Performance Targets

- CraftingService.tickCrafts: O(Q) where Q = queue size (max ~10)
- PartyService.tickRoom: O(P×M) where P = party members, M = monsters (small)

### Estimated Size

~1,100 lines across 4 service files.

### Rollback Strategy

Each service is independent. CraftingService, PartyService, PrestigeService, and MonetizationService can each be disabled independently without affecting the core loop or depth systems.

---

## M5 — Client Layer

> **Goal:** Visual interface for the game. Player can see heroes, interact with shops, read the event log, and manage their town.

### Deliverables

| # | Deliverable | Feature Ref |
|---|---|---|
| 1 | `UIController.lua` | F-25 |
| 2 | `TownRenderer.lua` | F-26 |
| 3 | `Screens/HeroRoster.lua` | F-27 |
| 4 | `Screens/HeroDetail.lua` | F-27 |
| 5 | `Screens/CraftingShop.lua` | F-27 |
| 6 | `Screens/WorldMap.lua` | F-27 |
| 7 | `Screens/EventLog.lua` | F-27 |

### Definition of Done

- [ ] HeroBatchUpdate renders hero movement and state changes
- [ ] EconomyUpdate populates gold display and shop stock
- [ ] EventLog displays filterable entries by category
- [ ] Player can set item prices via UI
- [ ] Player can queue crafts via UI
- [ ] Player can upgrade buildings via UI
- [ ] Mobile touch targets are ≥ 44px
- [ ] UI performs at 60 FPS with 30 heroes visible

### Required Tests

- Join game → verify initial state renders (heroes, gold, shop)
- Buy an item via shop UI → verify gold deducted, hero equips
- Filter event log by "Combat" → verify only combat entries shown
- Upgrade building → verify level increments in UI

### Performance Targets

- TownRenderer: ≤ 30 hero models; interpolation between 8 Hz batches
- UI update: < 2ms per EconomyUpdate
- Memory: < 50 MB client-side

### Estimated Size

~1,900 lines across 7+ client files.

### Rollback Strategy

Client is display-only. All gameplay continues server-side without any client. Revert to console-based debugging (print statements) if UI has critical issues.

---

## M6 — Polish & Launch Prep

> **Goal:** Performance optimization, security hardening, playtesting, bug fixes.

### Deliverables

| # | Deliverable |
|---|---|
| 1 | CLAUDE.md at repository root |
| 2 | .luaurc with strict mode |
| 3 | All "tune" constants given tested defaults |
| 4 | Remote validation for all client-initiated actions |
| 5 | Rate limiting on SetItemPrice, QueueCraft, UpgradeBuilding |
| 6 | MicroProfiler labels on hot paths |
| 7 | Save profile size verified < 100 KB |

### Definition of Done

- [ ] All "tune" constants have playtested defaults
- [ ] Every RemoteEvent validates type, range, and ownership
- [ ] No exploit allows gold/item/stat manipulation
- [ ] Profile size at 30 heroes < 100 KB
- [ ] 30-hero server runs at < 4ms tick budget
- [ ] 50 concurrent players on one server (future target)

### Estimated Size

~500 lines of hardening/optimization code.

---

## Milestone Dependency Chain

```
M1 (Foundations)
 ↓
M2 (Core Loop)
 ↓
M3 (Depth)      M5 (Client) — can start after M2
 ↓
M4 (Advanced)
 ↓
M6 (Polish) — after M3, M4, M5
```

M5 (Client) can begin in parallel with M3 once M2 is complete. M4 depends on M3 (prestige needs depth systems). M6 is the final milestone after all features are implemented.
