# Initialization Order

> Complete startup, runtime, and shutdown sequences for server and client.

---

## Server Initialization

### Phase 1 — Module Loading (Immediate, on require)

No init() calls. Modules return their tables on `require()`.

| Step | Module | Action | Timing |
|---|---|---|---|
| 1.1 | Enums | `table.freeze()` all enum tables | Instant |
| 1.2 | Types.lua | Export type definitions | Instant |
| 1.3 | Config.lua | `table.freeze()` tunables table | Instant |
| 1.4 | ServerConfig.lua | `table.freeze()` server-only tunables | Instant |
| 1.5 | Data/Classes.lua | Return frozen class template table | Instant |
| 1.6 | Data/Traits.lua | Return frozen trait modifier table | Instant |
| 1.7 | Data/Items.lua | Return frozen item template table | Instant |
| 1.8 | Data/Monsters.lua | Return frozen monster template table | Instant |
| 1.9 | Data/Zones.lua | Return frozen zone template table | Instant |
| 1.10 | Data/Goals.lua | Return frozen goal template table | Instant |
| 1.11 | Data/Dungeons.lua | Return frozen dungeon template table | Instant |
| 1.12 | Signal | Third-party module loads | Instant |
| 1.13 | Promise | Third-party module loads | Instant |
| 1.14 | EquipmentAI | Reads Config weights; ready for score calls | Instant |

**Validation:** All Data modules should assert their tables are non-empty on load. A missing or empty Zones table means the game cannot function.

**Failure mode:** If any Phase 1 module errors on require, the server script halts. This is correct — the game cannot run without data.

---

### Phase 2 — Infrastructure Init

Services create their internal data structures but do NOT start timers or process data.

| Step | Service | Action | Dependencies |
|---|---|---|---|
| 2.1 | EventBus.init() | Create Signal instances for all 13 documented events | Signal module |
| 2.2 | DataService.init() | Connect to ProfileStore; prepare session lock manager; register BindToClose | Config, ProfileStore |
| 2.3 | StateReplicator.init() | Create per-player dirty set tracking; do NOT start flush timer yet | Config |
| 2.4 | MonetizationService.init() | Register `MarketplaceService.ProcessReceipt` callback | Config, DataService |

**Failure mode:** If DataService cannot connect to ProfileStore, log error and enter degraded mode (no persistence). All other Phase 2 services can init without DataService.

---

### Phase 3 — Core Service Init

Services load player-independent state and register their APIs. Player-specific state is loaded later in the Player Join Flow.

| Step | Service | Action | Dependencies |
|---|---|---|---|
| 3.1 | TownService.init() | Register town APIs; prepare building upgrade logic | Config, Data |
| 3.2 | HeroService.init() | Register FSM transition table; prepare hero generation logic; register tick handler | Config, Data, EquipmentAI, TownService |
| 3.3 | CombatService.init() | Register combat resolution; prepare effectiveStats cache | Config, Data, HeroService, EquipmentAI |
| 3.4 | EconomyService.init() | Register transaction APIs; prepare shop management | Config, Data, TownService, EquipmentAI |
| 3.5 | CraftingService.init() | Register crafting APIs; prepare queue management | Config, Data, TownService, EconomyService |
| 3.6 | SpawnerService.init() | Register arrival logic; do NOT start spawn timer yet | Config, HeroService, TownService |

**Order within Phase 3:** TownService must init before HeroService (hero cap depends on town level). HeroService must init before CombatService (combat reads hero data). TownService must init before EconomyService (repair discount). EconomyService must init before CraftingService (material costs).

---

### Phase 4 — Depth Service Init

All depth services subscribe to EventBus events. Order within this phase does not matter — they are all bus subscribers, and no events are firing yet.

| Step | Service | Action | Dependencies |
|---|---|---|---|
| 4.1 | MoodService.init() | Subscribe to HeroKilledMonster, HeroDefeated, ItemSold, GoalCompleted | Config, HeroService, EventBus |
| 4.2 | RelationshipService.init() | Subscribe to combat/social events | Config, HeroService, EventBus |
| 4.3 | FameService.init() | Subscribe to BossKilled, RareDropFound, GoalCompleted, DungeonCleared, ReachedLegendary | Config, HeroService, EventBus |
| 4.4 | GoalService.init() | Subscribe to HeroKilledMonster, GoldEarned, BossKilled, DungeonCleared | Config, Data/Goals, HeroService, EventBus |
| 4.5 | EventLogService.init() | Subscribe to all 13 events; prepare log buffer | Config, EventBus, StateReplicator |
| 4.6 | PartyService.init() | Register party management APIs | Config, Data/Dungeons, HeroService, CombatService, EventBus |
| 4.7 | PrestigeService.init() | Register prestige APIs | Config, TownService, HeroService, DataService, EventBus |

---

### Phase 5 — Simulation Start

Timers and loops begin. The game is now live.

| Step | Service | Action | Dependencies |
|---|---|---|---|
| 5.1 | SimulationService.start() | Connect to RunService.Heartbeat; begin master tick loop | HeroService |
| 5.2 | SpawnerService.start() | Begin arrival timer (SPAWN_CHECK_INTERVAL_S) | HeroService, TownService |
| 5.3 | StateReplicator.start() | Begin flush timer (1/REPLICATE_HZ interval) | HeroService, Remotes |

**Critical:** Phase 5 must not begin until all Phase 3 and 4 services have completed init. Starting the simulation with uninitialized services will cause nil access errors.

---

## Player Join Flow

Triggered by `Players.PlayerAdded`. Runs after server initialization is complete.

```
1. DataService.loadProfile(player)
   ├── Acquire session lock
   ├── Load from ProfileStore (or create from template)
   ├── Apply schema migrations if schemaVersion < CURRENT
   └── Return profile table

2. Distribute state to services (sequential):
   ├── TownService: load town level, buildings
   ├── HeroService: load hero roster, set all to Resting
   ├── EconomyService: load gold, shop stock
   ├── CraftingService: load craft queue
   ├── MoodService: (heroes already have mood in their data)
   ├── RelationshipService: (heroes already have relationships)
   ├── FameService: load town fame
   ├── GoalService: (heroes already have goals)
   ├── EventLogService: load event log
   ├── PrestigeService: load legacy data
   └── MonetizationService: verify owned passes

3. StateReplicator.flush(player)
   └── Send full initial state snapshot to client

4. SimulationService registers player's heroes for ticking

5. SpawnerService begins checking this player's arrival eligibility
```

**Failure mode:** If DataService.loadProfile fails (DataStore outage), the player cannot join the game. Display an error screen and retry. Do NOT create a temporary in-memory profile — that risks data loss when the real profile loads later.

---

## Client Initialization

Triggered when the player's LocalScript runs in StarterPlayerScripts.

```
1. Require shared modules:
   ├── Types.lua (from ReplicatedStorage/Shared)
   ├── Config.lua (client-safe values only)
   └── Enums (from Types)

2. Connect RemoteEvent listeners:
   ├── HeroBatchUpdate → TownRenderer.onBatch()
   ├── EconomyUpdate → UIController.onEconomy()
   └── EventLogEntry → UIController.onLogEntry()

3. Connect RemoteFunction listeners:
   └── (For any client-initiated requests like QueueCraft, SetItemPrice)

4. Wait for initial state:
   └── First HeroBatchUpdate and EconomyUpdate arrive from StateReplicator.flush()

5. Initialize UI:
   ├── TownRenderer: create hero visuals, position from batch data
   ├── UIController: populate gold display, shop stock, event log
   └── Screen modules: ready for player interaction
```

**Failure mode:** If initial state never arrives (server lag), client shows a loading screen. Timeout after 15s and display reconnect prompt.

---

## Shutdown Sequence

Triggered by `game:BindToClose()`. Roblox gives 30 seconds before force-kill.

```
1. SimulationService.stop()
   └── Disconnect Heartbeat; stop all ticking

2. SpawnerService.stop()
   └── Cancel arrival timer

3. StateReplicator.stop()
   └── Final flush to all connected clients; stop flush timer

4. For each connected player:
   ├── Collect state from all services (heroes, economy, town, etc.)
   ├── DataService.saveProfile(player)
   │   ├── Serialize all persistent data
   │   ├── Write to ProfileStore
   │   └── Release session lock
   └── Log save success/failure

5. DataService.cleanup()
   └── Final ProfileStore cleanup
```

**Critical timing:** All saves must complete within Roblox's 30-second BindToClose window. At 10 players × 100KB profiles × DataStore write latency, budget ~2 seconds per save. Use `Promise.all()` to save all players in parallel.

---

## Player Leave Flow

Triggered by `Players.PlayerRemoving`.

```
1. SimulationService: stop ticking this player's heroes

2. SpawnerService: stop checking this player's arrivals

3. StateReplicator.stop(player): clear dirty set

4. Collect state from all services:
   ├── HeroService.save(player) → hero data
   ├── EconomyService.save(player) → gold, shop stock
   ├── TownService.save(player) → town level, buildings
   ├── CraftingService.save(player) → craft queue
   ├── EventLogService.save(player) → event log
   ├── SpawnerService.save(player) → spawner state
   └── FameService/GoalService/etc.: data is embedded in hero tables

5. DataService.saveProfile(player)
   ├── Write to ProfileStore
   └── Release session lock

6. All services.cleanup(player): clear runtime state for this player
```

---

## Hot Reload Considerations

Roblox does not support hot-reloading server scripts in production. However, during development with Rojo:

| Scenario | Behavior | Risk |
|---|---|---|
| Data file changed (Items.lua, Zones.lua) | Rojo syncs; module re-requires get new data | Low — data is read-only |
| Service file changed | Rojo syncs; but running services are NOT restarted | **High — stale code runs until server restart** |
| Config changed | Rojo syncs; services read Config on next access | Medium — cached values may be stale |
| Types.lua changed | Rojo syncs; existing hero tables are NOT revalidated | **High — type mismatch possible** |

**Rule:** During development, restart the test server after changing any service or type file. Data-only changes (items, zones, monsters) can be tested with `require(script:Clone())` patterns but this is fragile.

---

## Initialization Cycle Check

No initialization cycle exists:

| Phase | Can Call | Cannot Call |
|---|---|---|
| Phase 1 | Nothing (pure data) | Any service |
| Phase 2 | Phase 1 modules | Phase 3, 4, 5 services |
| Phase 3 | Phase 1, 2 modules + same-phase services (if already init'd) | Phase 4, 5 services |
| Phase 4 | Phase 1, 2, 3 modules/services | Phase 5 |
| Phase 5 | All (everything is init'd) | — |

**Verified:** The init order in this document matches the dependency graph in DependencyGraph.md. No service calls a dependency that hasn't completed init.
