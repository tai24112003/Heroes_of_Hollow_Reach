# Feature Implementation Order

> Every feature in dependency-safe order with complexity, effort, risk, and acceptance criteria.

---

## Effort Scale

| Label | Meaning | Lines of Code (est.) |
|---|---|---|
| XS | Trivial | < 50 |
| S | Small | 50–150 |
| M | Medium | 150–400 |
| L | Large | 400–800 |
| XL | Very Large | 800+ |

## Risk Scale

| Label | Meaning |
|---|---|
| Low | Well-specified; no unknowns |
| Medium | Some tuning needed; minor spec gaps |
| High | Significant unknowns; may need redesign |

---

## Phase 1 — Foundations

### F-01: Rojo Project Structure

| Field | Value |
|---|---|
| **Dependencies** | None |
| **Complexity** | XS |
| **Effort** | XS (~30 lines JSON) |
| **Risk** | Low |
| **Services** | None |
| **Milestone** | M1 |
| **Acceptance** | `default.project.json` exists; `rojo serve` connects to Studio; folder tree matches Architecture/FolderResponsibilities.md |

### F-02: Types & Enums Module

| Field | Value |
|---|---|
| **Dependencies** | F-01 |
| **Complexity** | S |
| **Effort** | S (~120 lines) |
| **Risk** | Low |
| **Services** | None (shared module) |
| **Milestone** | M1 |
| **Acceptance** | All 19 types exported with `--!strict`; all 14 enums frozen; Luau type checker passes with zero errors |

### F-03: Config Module

| Field | Value |
|---|---|
| **Dependencies** | F-02 |
| **Complexity** | S |
| **Effort** | S (~100 lines) |
| **Risk** | Medium — 6 "tune" constants have no defaults |
| **Services** | None (shared module) |
| **Milestone** | M1 |
| **Acceptance** | All 35 documented constants present with defaults; table frozen; client-safe and server-only split per ARCH-04 |

### F-04: Static Data Modules

| Field | Value |
|---|---|
| **Dependencies** | F-02 |
| **Complexity** | M |
| **Effort** | M (~300 lines across 7 files) |
| **Risk** | High — item/monster/zone content not authored yet (MissingDocumentation #6, #7, #8) |
| **Services** | None (data modules) |
| **Milestone** | M1 |
| **Blocking** | Every gameplay service depends on data existence |
| **Acceptance** | Items.lua has ≥ 5 starter items; Zones.lua has ≥ 3 T1 zones; Monsters.lua has ≥ 5 T1 monsters; Classes.lua has Warrior/Archer/Mage stats; all tables frozen and typed |

### F-05: EventBus Infrastructure

| Field | Value |
|---|---|
| **Dependencies** | Signal module (third-party) |
| **Complexity** | S |
| **Effort** | S (~80 lines) |
| **Risk** | Low |
| **Services** | EventBus (L6) |
| **Milestone** | M1 |
| **Acceptance** | fire/on/off work; pcall wraps subscribers; 13 event signals created; subscriber error does not crash dispatch |

### F-06: RemoteEvent Definitions

| Field | Value |
|---|---|
| **Dependencies** | F-01 |
| **Complexity** | XS |
| **Effort** | XS (~30 lines) |
| **Risk** | Low |
| **Services** | None (infrastructure) |
| **Milestone** | M1 |
| **Acceptance** | HeroBatchUpdate, EconomyUpdate, EventLogEntry, SetItemPrice, QueueCraft, UpgradeBuilding RemoteEvents exist in ReplicatedStorage/Remotes |

### F-07: DataService

| Field | Value |
|---|---|
| **Dependencies** | F-02, F-03, ProfileStore (third-party) |
| **Complexity** | L |
| **Effort** | L (~500 lines) |
| **Risk** | Medium — ProfileStore API, session locking edge cases |
| **Services** | DataService (L6) |
| **Milestone** | M1 |
| **Acceptance** | Load creates profile from template; save writes to DataStore; session locking prevents dual-edit; BindToClose saves all profiles; schema migration runs on version mismatch |

---

## Phase 2 — Core Simulation

### F-08: TownService

| Field | Value |
|---|---|
| **Dependencies** | F-02, F-03, F-04, F-07 |
| **Complexity** | M |
| **Effort** | M (~200 lines) |
| **Risk** | Low |
| **Services** | TownService (L4) |
| **Milestone** | M2 |
| **Acceptance** | Town level loads from profile; heroCap = BASE + level × PER_LEVEL; getBuildingTier returns correct level; upgradeBuilding validates cost and fires BuildingUpgraded |

### F-09: HeroService (FSM + Generation)

| Field | Value |
|---|---|
| **Dependencies** | F-02, F-03, F-04, F-08 |
| **Complexity** | XL |
| **Effort** | XL (~800 lines) |
| **Risk** | Medium — FSM has 6 states × multiple transitions; chooseZone tuning |
| **Services** | HeroService (L4) |
| **Milestone** | M2 |
| **Acceptance** | Heroes generate with correct class stats/traits/personality/wealth; FSM transitions follow documented rules; chooseZone uses ZoneScore formula; tick processes one hero correctly; checkStuck detects and recovers stuck heroes |

### F-10: CombatService

| Field | Value |
|---|---|
| **Dependencies** | F-09, F-04 (Monsters, Items), F-14 (EquipmentAI) |
| **Complexity** | L |
| **Effort** | L (~400 lines) |
| **Risk** | Medium — damage formula balance; edge cases (NaN, zero DEF) |
| **Services** | CombatService (L4) |
| **Milestone** | M2 |
| **Acceptance** | effectiveStats includes equipment bonuses; resolveStep deals damage both ways; hero wins → gold/xp/loot awarded, HeroKilledMonster fired; hero loses → hospitalize called, HeroDefeated fired; applyWear reduces condition by WEAR_PER_HUNT |

### F-11: EconomyService

| Field | Value |
|---|---|
| **Dependencies** | F-08, F-14, F-04 (Items) |
| **Complexity** | L |
| **Effort** | L (~450 lines) |
| **Risk** | Medium — shop pricing, restock timing, gold flow balance |
| **Services** | EconomyService (L4) |
| **Milestone** | M2 |
| **Acceptance** | Shop generates stock from building-level-appropriate items; buyItem validates gold, deducts, equips, fires ItemSold; autoRepair charges REPAIR_COST_MULT × baseValue; gold balance never goes negative; EconomyUpdate fires to client |

### F-12: SpawnerService

| Field | Value |
|---|---|
| **Dependencies** | F-09, F-08 |
| **Complexity** | M |
| **Effort** | M (~200 lines) |
| **Risk** | Low |
| **Services** | SpawnerService (L4) |
| **Milestone** | M2 |
| **Acceptance** | Heroes arrive at SPAWN_CHECK_INTERVAL_S; arrival stops at heroCap; class/traits/personality rolled correctly; HeroArrived event fired |

### F-13: SimulationService

| Field | Value |
|---|---|
| **Dependencies** | F-09 |
| **Complexity** | M |
| **Effort** | M (~150 lines) |
| **Risk** | Low — well-documented tick architecture |
| **Services** | SimulationService (L4) |
| **Milestone** | M2 |
| **Acceptance** | Heartbeat accumulator fires at SIM_HZ; heroes bucketed into BUCKET_COUNT groups; each tick processes one bucket; start/stop/pause/resume work |

### F-14: EquipmentAI

| Field | Value |
|---|---|
| **Dependencies** | F-03, F-04 (Items) |
| **Complexity** | M |
| **Effort** | M (~200 lines) |
| **Risk** | Low — formulas are fully specified |
| **Services** | EquipmentAI (L2) |
| **Milestone** | M2 |
| **Acceptance** | rawScore matches formula: ATK×1.0 + DEF×0.8 + CRIT×1.5 + HP×0.1; wantsToBuy returns true only when score ratio > BUY_THRESHOLD AND valueRatio > MIN_VALUE_RATIO; wealthMod returns correct multiplier per wealth class |

### F-15: StateReplicator

| Field | Value |
|---|---|
| **Dependencies** | F-09, F-06 |
| **Complexity** | M |
| **Effort** | M (~200 lines) |
| **Risk** | Low |
| **Services** | StateReplicator (L6) |
| **Milestone** | M2 |
| **Acceptance** | mark() adds to dirty set (idempotent); flush sends only dirty heroes; batch contains only UI fields (id, hp, state, x, z, moodBand); flush clears dirty set; REPLICATE_HZ rate is maintained |

---

## Phase 3 — Depth Systems

### F-16: MoodService

| Field | Value |
|---|---|
| **Dependencies** | F-09, F-05 |
| **Complexity** | M |
| **Effort** | M (~180 lines) |
| **Risk** | Medium — mood feedback loop tuning |
| **Services** | MoodService (L5) |
| **Milestone** | M3 |
| **Acceptance** | Mood changes on kill (+2), defeat (-15), sale (+3), goal completion (+10); mood clamped 0–100; moodFactor returns correct band multiplier; tickDecay reduces mood over time |

### F-17: RelationshipService

| Field | Value |
|---|---|
| **Dependencies** | F-09, F-05 |
| **Complexity** | M |
| **Effort** | M (~200 lines) |
| **Risk** | Medium — RelData was never formally defined; score mechanics are proposals |
| **Services** | RelationshipService (L5) |
| **Milestone** | M3 |
| **Acceptance** | Shared zone presence increases score; MAX_RELATIONSHIPS (8) enforced; weakest pruned when cap exceeded; bidirectional invariant maintained; cleanup removes entries for removed heroes |

### F-18: GoalService

| Field | Value |
|---|---|
| **Dependencies** | F-09, F-04 (Goals), F-05 |
| **Complexity** | M |
| **Effort** | M (~250 lines) |
| **Risk** | Low — well-specified progress matching |
| **Services** | GoalService (L5) |
| **Milestone** | M3 |
| **Acceptance** | Goals assigned on hero arrival (up to 3); progress increments on matching events (KillType:wolf matches wolf kills); completion fires GoalCompleted; new goal assigned after completion |

### F-19: FameService

| Field | Value |
|---|---|
| **Dependencies** | F-09, F-05 |
| **Complexity** | M |
| **Effort** | M (~200 lines) |
| **Risk** | Medium — 4 "tune" constants with no defaults |
| **Services** | FameService (L5) |
| **Milestone** | M3 |
| **Acceptance** | Fame accumulates from subscribed events; shopDiscount returns value based on fame; visitorRate affects SpawnerService arrival chance; fame clamped at 1000 |

### F-20: EventLogService

| Field | Value |
|---|---|
| **Dependencies** | F-05, F-15 |
| **Complexity** | M |
| **Effort** | M (~150 lines) |
| **Risk** | Low |
| **Services** | EventLogService (L5) |
| **Milestone** | M3 |
| **Acceptance** | push() creates LogEntry with correct category; log pruned at MAX_LOG_ENTRIES (200); Legendary entries protected from pruning; entries replicated to client via StateReplicator |

---

## Phase 4 — Advanced Systems

### F-21: CraftingService

| Field | Value |
|---|---|
| **Dependencies** | F-08, F-11 |
| **Complexity** | M |
| **Effort** | M (~250 lines) |
| **Risk** | Low |
| **Services** | CraftingService (L4) |
| **Milestone** | M4 |
| **Acceptance** | queueCraft validates recipe, deducts materials, creates CraftEntry; tickCrafts checks completion; completed crafts add items to shop stock; CraftCompleted event fired |

### F-22: PartyService

| Field | Value |
|---|---|
| **Dependencies** | F-09, F-10, F-04 (Dungeons) |
| **Complexity** | L |
| **Effort** | L (~400 lines) |
| **Risk** | Medium — dungeon data not authored; party AI tuning |
| **Services** | PartyService (L5) |
| **Milestone** | M4 |
| **Acceptance** | tryForm finds eligible Legendary heroes; party progresses through rooms; boss fight resolves correctly; rewards distributed per split rules (gold split, XP full, loot per-survivor); BossKilled and DungeonCleared events fired |

### F-23: PrestigeService

| Field | Value |
|---|---|
| **Dependencies** | F-08, F-09, F-07 |
| **Complexity** | M |
| **Effort** | M (~250 lines) |
| **Risk** | Medium — legacy bonus balance |
| **Services** | PrestigeService (L5) |
| **Milestone** | M4 |
| **Acceptance** | canPrestige checks town level ≥ PRESTIGE_MIN_TOWN_LEVEL; prestige resets heroes/town/economy; legacy.totalLP incremented; one hero kept; legacy bonuses applied to new heroes; PrestigeCompleted event fired |

### F-24: MonetizationService

| Field | Value |
|---|---|
| **Dependencies** | F-07 |
| **Complexity** | M |
| **Effort** | M (~200 lines) |
| **Risk** | Low — well-documented Roblox API |
| **Services** | MonetizationService (L6) |
| **Milestone** | M4 |
| **Acceptance** | ProcessReceipt is idempotent; hasPass verifies server-side; getExtraHeroSlots returns correct count; receipt processed → product granted → PurchaseGranted returned |

---

## Phase 5 — Client Layer

### F-25: UIController

| Field | Value |
|---|---|
| **Dependencies** | F-06, F-02, F-03 |
| **Complexity** | L |
| **Effort** | L (~500 lines) |
| **Risk** | Medium — mobile UI layout, touch targets |
| **Services** | Client-side controller |
| **Milestone** | M5 |
| **Acceptance** | Receives EconomyUpdate and EventLogEntry remotes; routes data to screen modules; sends player actions (SetItemPrice, QueueCraft, UpgradeBuilding) via RemoteEvents |

### F-26: TownRenderer

| Field | Value |
|---|---|
| **Dependencies** | F-06, F-02 |
| **Complexity** | L |
| **Effort** | L (~400 lines) |
| **Risk** | Medium — visual performance with 30 heroes |
| **Services** | Client-side renderer |
| **Milestone** | M5 |
| **Acceptance** | Receives HeroBatchUpdate; creates/updates hero visuals; interpolates between batch updates; only renders visible heroes; hero state shown visually (hunting, resting, etc.) |

### F-27: Screen Modules

| Field | Value |
|---|---|
| **Dependencies** | F-25 |
| **Complexity** | XL |
| **Effort** | XL (~1000+ lines across 5 screens) |
| **Risk** | High — UI spec not detailed (MissingDocumentation #11) |
| **Services** | Client-side UI |
| **Milestone** | M5 |
| **Acceptance** | HeroRoster shows all heroes with stats; HeroDetail shows equipment/goals/relationships; CraftingShop shows recipes and queue; WorldMap shows zones; EventLog shows filterable entries |

---

## Summary

| Phase | Features | Total Effort | Blocking |
|---|---|---|---|
| Phase 1 — Foundations | F-01 through F-07 (7 features) | ~860 lines | Blocks everything |
| Phase 2 — Core Simulation | F-08 through F-15 (8 features) | ~2,600 lines | Blocks depth and client |
| Phase 3 — Depth Systems | F-16 through F-20 (5 features) | ~980 lines | Blocks prestige |
| Phase 4 — Advanced Systems | F-21 through F-24 (4 features) | ~1,100 lines | Independent of client |
| Phase 5 — Client Layer | F-25 through F-27 (3 features) | ~1,900 lines | Requires Phase 2 |
| **Total** | **27 features** | **~7,440 lines** | |
