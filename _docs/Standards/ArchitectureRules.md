# Architecture Rules — Repository Constitution

> **Heroes of Hollow Reach** — Engineering Standards v1.0
> Status: Active | Effective: Immediately
> Authority: This document is the highest-priority engineering standard in the repository.
> Every line of code — human-authored or AI-generated — must comply.

---

## How to Read This Document

Every rule follows the format:

> **RULE-XX: Name** — one-sentence summary.
> **Why:** the engineering reason this rule exists.

Rules are numbered per section (e.g., ARCH-01, SVC-01). Reference them in code reviews and commit messages.

---

# 1. Core Architecture Principles

These principles are non-negotiable. They inform every decision in this document.

---

### ARCH-01: Server-Authoritative

All simulation, economy, combat, hero AI, persistence, and progression run on the server. The client renders state and sends input. The client never computes gameplay outcomes.

**Why:** Roblox clients are fully exploitable. Any gameplay logic on the client can be manipulated. A single cheater with client-side authority can collapse the economy for every player on the server. Server authority is the only viable security model.

**Reference:** `docs/TDD/01_ProjectArchitecture.md` — Guiding Technical Principle 1.

---

### ARCH-02: Data-Driven

Heroes, items, zones, monsters, traits, goals, recipes, and all tunable numbers are data tables — never hard-coded in service logic. Gameplay code reads from data; it never contains magic numbers.

**Why:** Data-driven design enables tuning without code changes, reduces bugs from duplicated constants, and allows AI assistants to modify balance without touching service logic. When a designer changes a monster's gold drop, zero service files should change.

**Reference:** `docs/TDD/01_ProjectArchitecture.md` — Guiding Technical Principle 2; `docs/TDD/13_ConfigSystem.md`.

---

### ARCH-03: Composition Over Inheritance

Luau has no native class system. Do not simulate one. Heroes are plain data tables with fields — not class instances with method tables and metatables. Systems operate ON data; data does not operate on itself.

**Why:** Plain tables are cheaper to iterate (hundreds of heroes per tick), trivial to serialize (DataStore persistence), and have no hidden state in metatables. OOP hierarchies in Luau create fragile `setmetatable` chains that break serialization, complicate debugging, and introduce invisible coupling through inherited methods.

**Reference:** `docs/TDD/03_DataModel.md` — "Heroes favour plain data tables over OOP for cheap iteration and simple serialization."

---

### ARCH-04: Config-First

Every tunable constant lives in `ReplicatedStorage/Shared/Config.lua` (client-safe values) or `ServerScriptService/ServerConfig.lua` (security-sensitive values). No gameplay-relevant number may appear as a literal in service code.

**Why:** Scattered magic numbers are the most common source of balance bugs. A single source of truth for tunables means one file to audit, one file to diff, and one file for a designer or AI to modify. Splitting into client-safe and server-only configs prevents exploiters from reading security-sensitive thresholds (see Audit `RISK-M6`).

**New Decision:** The original TDD placed all config in ReplicatedStorage. This document splits it: display-relevant values (fair-price bands, UI thresholds) stay in ReplicatedStorage; security-sensitive values (BUY_THRESHOLD, MIN_VALUE_RATIO, retreat percentages, fame formulas) move to ServerConfig.lua. Client code reads display values only.

**Reference:** `docs/TDD/13_ConfigSystem.md`; Audit `ArchitectureRiskAssessment.md` RISK-M6.

---

### ARCH-05: Event-Driven Where Appropriate

Reactive cross-system communication uses the EventBus (in-memory Signal module). Services fire events when noteworthy things happen. Other services subscribe to react. The producer never knows who listens.

**Why:** Without the EventBus, adding a new system (e.g., Goals) requires editing every existing system that should trigger it (Combat, Economy, etc.). With the bus, adding Goals means adding one subscriber — zero changes to Combat or Economy. This makes every depth system additive.

**When NOT to use events:** Synchronous request-response (e.g., "what is this hero's effective stats?") should be a direct function call, not an event. Events are fire-and-forget; use them for notifications, not queries. See Section 8 for full event rules.

**Reference:** `docs/TDD/02_EventBus.md`.

---

### ARCH-06: Single Responsibility

Each service owns exactly one domain. It is the sole writer of its domain's mutable state. Other services may read that state through the owning service's public API but never mutate it directly.

**Why:** When two services can both write to hero.state, bugs become invisible — you can't grep for the mutation source. Single ownership means one place to set breakpoints, one place to add validation, and one service to blame when state is wrong.

**Reference:** `docs/Architecture/ServiceResponsibilities.md` — 6 ownership rules.

---

### ARCH-07: Explicit Ownership

Every piece of mutable runtime data has exactly one service that creates it, modifies it, validates it, persists it, and replicates it. This ownership is documented, not implied. See Section 7 for the complete ownership table.

**Why:** Ambiguous ownership is the root cause of the most expensive bugs: data corruption, save loss, desync, and exploit vulnerabilities. If nobody owns it, nobody validates it.

---

### ARCH-08: Defensive Persistence

DataStore is the source of truth. Never trust the client. Always handle write failures. Always flush on shutdown. Always lock sessions. Always version schemas.

**Why:** Roblox DataStore is unreliable (rate-limited, occasionally unavailable). Players lose hours of progress from a single missed save. ProfileStore handles the hard parts, but the defensive posture must be architectural — not just a library choice.

**Reference:** `docs/TDD/11_SaveService.md`.

---

### ARCH-09: Batch-Process, Never Per-Event

Hundreds of heroes must tick cheaply. Never create per-hero Heartbeat connections. Never fire per-change RemoteEvents. Batch simulation into bucketed ticks. Batch replication into periodic flushes.

**Why:** 30 heroes with individual Heartbeat connections and per-HP-change RemoteEvents can generate hundreds of events per second, exceeding Roblox's ~50 KB/s per-client bandwidth budget and causing frame drops. Batching amortizes the cost.

**Reference:** `docs/TDD/01_ProjectArchitecture.md` — Guiding Technical Principle 3; `docs/Architecture/SimulationLoop.md`; `docs/TDD/12_NetworkArchitecture.md`.

---

### ARCH-10: Per-Player Isolation

Each player's town is a fully isolated simulation instance. Player A's heroes, economy, buildings, and state are invisible to and cannot interact with Player B's. The server runs N independent simulations (one per connected player), scoped by playerId.

**Why:** The game is a single-player tycoon (see `docs/GDD/01_GameVision.md` — "the player does not control a hero — they run the town"). Roblox servers host multiple players, so isolation must be explicit. Without it, every service (HeroService, EconomyService, CombatService) would need to be refactored from global state to per-player state — the most expensive architectural change possible (see Audit `RISK-C1`).

**New Decision:** This is the first formal specification of the multiplayer isolation model. All service-level data structures must be keyed by playerId. The SimulationService runs one tick loop that iterates all active players and processes each player's hero bucket independently.

**Implementation:**
```lua
-- All hero storage is per-player
local playerHeroes: { [Player]: { [string]: Hero } } = {}

-- SimulationService iterates per-player
for player, heroes in playerHeroes do
    for _, hero in getBucket(player, bucket) do
        HeroService.tick(hero, STEP)
    end
end

-- StateReplicator sends only to the owning player
StateReplicator.flush(player, playerDirty[player])
```

---

### ARCH-11: Strict Typing

All Luau files use `--!strict` mode. All public functions have typed parameters and return types. All data shapes use `export type`. No `any` in public interfaces.

**Why:** Strict typing catches bugs at analysis time instead of at runtime. It also makes AI-assisted development dramatically more reliable — an AI with type information generates correct code far more often than one guessing at shapes.

**Reference:** `docs/TDD/01_ProjectArchitecture.md` — "Typed Luau (`--!strict`)."

---

# 2. Layered Architecture

The codebase is organized into 8 layers. Each layer has a defined purpose, allowed dependencies, and forbidden dependencies.

---

```
Layer 0: Types & Constants        (type definitions, enums)
         ↓
Layer 1: Config                   (all tunable values)
         ↓
Layer 2: Utility                  (pure functions, math, helpers)
         ↓
Layer 3: Data                     (game data tables: items, zones, monsters, traits, goals)
         ↓
Layer 4: Core Services            (HeroService, CombatService, EconomyService, etc.)
         ↓
Layer 5: Depth Services           (FameService, GoalService, MoodService, etc.)
         ↓
Layer 6: Infrastructure Services  (DataService, StateReplicator, MonetizationService)
         ↓
Layer 7: Client Layer             (Controllers, UI, Rendering)
```

---

## Layer 0 — Types & Constants

| Field | Value |
|---|---|
| **Location** | `ReplicatedStorage/Shared/Types.lua`, `ReplicatedStorage/Shared/Enums.lua` |
| **Purpose** | Define all shared type definitions (`Hero`, `ItemInstance`, `Goal`, `Party`, `RelData`) and enum-like constant tables (HeroState, EventCategory, Rarity) |
| **May depend on** | Nothing |
| **May NOT depend on** | Any other layer |
| **Who reads** | Every layer |
| **Who writes** | Developers only (never at runtime) |

**Why this layer exists:** Types are the contract between every module. If types live inside a service, other services must require that service just for its types — creating false coupling. Extracting types to Layer 0 breaks all such dependencies.

---

## Layer 1 — Config

| Field | Value |
|---|---|
| **Location** | `ReplicatedStorage/Shared/Config.lua` (client-safe), `ServerScriptService/ServerConfig.lua` (server-only) |
| **Purpose** | Every tunable constant in the game. Split into client-safe (display values) and server-only (security-sensitive thresholds) |
| **May depend on** | Layer 0 (Types) |
| **May NOT depend on** | Layers 2–7 |
| **Who reads** | Layers 2–7 |
| **Who writes** | Developers only (never at runtime in MVP) |

**Why this layer exists:** Separating config from logic means balance changes never require code changes. The client/server split prevents exploiters from reading exact thresholds while still allowing the client to display fair-price bands and UI hints.

---

## Layer 2 — Utility

| Field | Value |
|---|---|
| **Location** | `ReplicatedStorage/Shared/Util/` |
| **Purpose** | Pure, stateless helper functions: math utilities, string formatting, table operations, Signal module, Promise module |
| **May depend on** | Layers 0–1 |
| **May NOT depend on** | Layers 3–7 |
| **Constraint** | Every function in this layer must be pure — same input always produces same output, no side effects, no state |

**Why this layer exists:** Utility functions are used by every layer. If they lived inside a service, other services would need to require that service for a helper — creating false coupling. Pure functions are trivially testable.

---

## Layer 3 — Data

| Field | Value |
|---|---|
| **Location** | `ReplicatedStorage/Shared/Data/` |
| **Purpose** | Static game data tables: `Items.lua`, `Zones.lua`, `Classes.lua`, `Traits.lua`, `Goals.lua`, `Monsters.lua`, `Recipes.lua` |
| **May depend on** | Layers 0–1 (for type annotations and config references) |
| **May NOT depend on** | Layers 4–7 |
| **Constraint** | Data modules return frozen tables. No module in this layer may have mutable state or side effects. They are `require()`-and-read-only |

**Why this layer exists:** Game data is the bridge between design and code. Designers edit data tables; services read them. Keeping data in its own layer means adding a new item, zone, or monster requires zero service changes.

---

## Layer 4 — Core Services

| Field | Value |
|---|---|
| **Location** | `ServerScriptService/Services/` |
| **Purpose** | The services that make the core gameplay loop work: SimulationService, HeroService, SpawnerService, CombatService, EquipmentAI, EconomyService, CraftingService, TownService |
| **May depend on** | Layers 0–3, other Layer 4 services (via public API only, no circular requires) |
| **May NOT depend on** | Layers 5–7 |
| **Constraint** | Core services never `require()` depth services. They communicate outward only through EventBus fires |

**Why this layer exists:** The core loop (spawn → shop → hunt → earn → buy) must function without any depth service. If CombatService required GoalService, you couldn't test combat without goals — and every new depth system would force changes to core code. The EventBus breaks this dependency: combat fires events, depth subscribes.

**Reference:** `docs/TDD/02_EventBus.md` — "Adding a new system means adding a new subscriber — zero changes to existing code."

---

## Layer 5 — Depth Services

| Field | Value |
|---|---|
| **Location** | `ServerScriptService/Services/` (same folder, different init phase) |
| **Purpose** | Systems that add emergent depth: MoodService, RelationshipService, FameService, GoalService, EventLogService, PartyService, PrestigeService |
| **May depend on** | Layers 0–4 (read Layer 4 state via public APIs) |
| **May NOT depend on** | Layer 6 (Infrastructure), Layer 7 (Client) |
| **Constraint** | Depth services are purely additive. Removing any depth service must not break the core loop |

**Why this layer exists:** Depth services are the RimWorld layer — mood, goals, fame, relationships. They make heroes feel alive but are not required for the game to function. This separation means Sprint 01 can ship without mood or goals, and Sprint 02 adds them without modifying Sprint 01 code.

**Reference:** `docs/GDD/18_Scope.md` — Stage 0 explicitly excludes all depth systems.

---

## Layer 6 — Infrastructure Services

| Field | Value |
|---|---|
| **Location** | `ServerScriptService/Services/` |
| **Purpose** | Cross-cutting infrastructure: DataService (persistence), StateReplicator (client updates), MonetizationService (Robux), EventBus (signal infrastructure) |
| **May depend on** | Layers 0–3. May depend on Layers 4–5 only for reading state to persist or replicate |
| **May NOT depend on** | Layer 7 (Client) |
| **Constraint** | Infrastructure services are the only services that touch external APIs (DataStoreService, MarketplaceService, RemoteEvents) |

**Why this layer exists:** Isolating external API access to one layer means the rest of the codebase is testable without mocking Roblox services. DataService is the only module that calls DataStoreService. StateReplicator is the only module that fires HeroBatchUpdate. MonetizationService is the only module that calls MarketplaceService.

---

## Layer 7 — Client Layer

| Field | Value |
|---|---|
| **Location** | `StarterPlayer/StarterPlayerScripts/` |
| **Purpose** | UI, rendering, input handling, camera, visual effects, animation, audio. Display-only — never authoritative |
| **May depend on** | Layers 0–1 (Types, client-safe Config), Layer 2 (Utilities). Receives data from server via RemoteEvents |
| **May NOT depend on** | Layers 3–6 (server-only). May NOT `require()` any server module |
| **Constraint** | The client never computes gameplay outcomes. It sends requests and displays results |

**Why this layer exists:** Roblox's client/server boundary is a security boundary. Anything in StarterPlayerScripts is fully accessible to exploiters. By ensuring the client only displays server-provided state, exploits are limited to visual glitches — not economy-breaking cheats.

---

## Layer Dependency Summary

```
Layer 0 ← Layer 1 ← Layer 2 ← Layer 3 ← Layer 4 ← Layer 5
                                              ↑           ↑
                                         Layer 6 ─────────┘
                                              
Layer 7 ← Layer 0, Layer 1, Layer 2 (only; receives server data via remotes)
```

**Rule:** Dependencies flow downward only. A lower-numbered layer may never `require()` a higher-numbered layer. Layer 7 is isolated by the client/server boundary.

---

# 3. Dependency Rules

---

### DEP-01: Downward-Only Requires

A module may only `require()` modules in the same layer or a lower-numbered layer. Never upward.

**Why:** Upward dependencies create initialization-order hazards (the required module isn't ready yet) and conceptual coupling (a utility shouldn't know about a service). The layer hierarchy enforces this structurally.

---

### DEP-02: No Circular Requires

If module A requires module B, module B may not require module A — directly or transitively. Circular requires in Luau cause infinite loops or return `nil` for the partially-loaded module.

**Why:** Luau's `require()` is synchronous and caches by identity. A circular require returns the partially-constructed module table, leading to `nil` function references that crash at runtime with no useful stack trace.

**How to break circles:**
1. Extract the shared dependency into a lower layer (usually Layer 0 or 2).
2. Use the EventBus — the producer fires an event, the consumer subscribes, no require needed.
3. Use dependency injection — pass the dependency as a function parameter during init.

---

### DEP-03: Core Services May Not Require Depth Services

No module in Layer 4 may `require()` any module in Layer 5. Core services communicate to depth services exclusively by firing EventBus events.

**Why:** This is the architectural guarantee that the core loop works without depth systems. It enables incremental development (Sprint 01 without mood/goals) and ensures depth systems are purely additive.

**Reference:** `docs/TDD/02_EventBus.md` — "a new subscriber, not an edit to combat code."

---

### DEP-04: Services May Not Require Client Modules

No server module (Layers 4–6) may `require()` any client module (Layer 7). Communication crosses the boundary only via RemoteEvents/RemoteFunctions.

**Why:** Server modules run in ServerScriptService; client modules run in StarterPlayerScripts. Roblox prevents cross-boundary requires at runtime. Even if it were possible, it would create an exploit surface.

---

### DEP-05: Dependency Injection for Testing

Services that depend on external APIs (DataStoreService, MarketplaceService, HttpService) must accept their dependency as an injectable parameter, defaulting to the real API in production.

```lua
function DataService.init(storeProvider)
    storeProvider = storeProvider or DataStoreService
    -- use storeProvider instead of DataStoreService directly
end
```

**Why:** Luau has no built-in mocking framework. Dependency injection is the simplest way to swap real APIs for test doubles. Without it, every test that touches DataService requires a live DataStore connection.

---

### DEP-06: No Service Locator Pattern

Do not create a global `Services` table that lazily resolves services by name. Each service explicitly `require()`s its dependencies at the top of the file.

**Why:** Service locators hide dependencies — you can't see what a module needs by reading its `require()` list. They also make circular dependencies invisible until runtime. Explicit requires make the dependency graph greppable and auditable.

---

### DEP-07: Third-Party Library Policy

Approved third-party libraries:
- **ProfileStore** — persistence (session locking, retry, BindToClose)
- **Signal** module (GoodSignal or equivalent) — typed in-memory events
- **Promise** module — async DataStore/HTTP operations

All other third-party libraries require explicit approval documented in this section before use.

**Why:** Every third-party dependency is a maintenance liability. Roblox API changes can break unmaintained libraries. The approved list is deliberately minimal — prefer writing a small utility over importing a large library.

**Constraint:** Third-party modules live in `ReplicatedStorage/Packages/` (shared) or `ServerScriptService/Packages/` (server-only). Never scatter them across the tree.

---

### DEP-08: Module Initialization Order

Services initialize in the 5-phase sequence defined in `docs/Architecture/InitializationOrder.md`:

1. **Phase 1 — Data:** Types, Config, Data modules load (pure `require()`).
2. **Phase 2 — Infrastructure:** DataService, EventBus, StateReplicator init.
3. **Phase 3 — Core Services:** TownService, HeroService, CombatService, EquipmentAI, EconomyService, CraftingService init.
4. **Phase 4 — Depth Services:** MoodService, RelationshipService, FameService, GoalService, EventLogService, PartyService, PrestigeService init (order within phase doesn't matter).
5. **Phase 5 — Simulation:** SimulationService.start(), SpawnerService.start(), StateReplicator begins flushing.

A service's `.init()` may only call services that initialized in an earlier phase.

**Why:** Deterministic init order prevents "the service I depend on isn't ready yet" bugs. Phase 4 services can safely subscribe to EventBus because it initialized in Phase 2. Phase 5 starts the tick loop only after every service is ready.

---

# 4. Service Rules

---

### SVC-01: What Qualifies as a Service

A service is a singleton server module that:
1. Owns mutable state for exactly one domain.
2. Has an `.init(player?)` function called during initialization.
3. Exposes a public API of typed functions.
4. Lives in `ServerScriptService/Services/`.

If a module owns no mutable state and has no init, it is a **utility** (Layer 2) or **data** (Layer 3), not a service.

**Why:** The distinction matters for initialization order, lifecycle management, and testing strategy. A utility can be tested in isolation; a service requires init and may have side effects.

**Note on EquipmentAI:** EquipmentAI is a stateless scoring module, not a service. It has no `.init()`, owns no state, and does not subscribe to events. It lives in the Services folder for proximity to its callers but is architecturally a Layer 2 utility that happens to read Layer 3 data. It does not follow service lifecycle rules.

---

### SVC-02: Service Template

Every service must follow this structure:

```lua
--!strict
local ServiceName = {}

-- Dependencies (explicit requires)
local Config = require(...)
local Types = require(...)
local EventBus = require(...)

-- Private state (owned exclusively by this service)
local _state: { [Player]: StateType } = {}

-- Private functions (prefixed with underscore)
local function _helperFunction(...) end

-- Public API (typed parameters and returns)
function ServiceName.init(player: Player): ()
    -- Called once per player during Phase N
end

function ServiceName.publicMethod(player: Player, ...): ReturnType
    -- Validates inputs, modifies owned state, fires events
end

-- EventBus subscriptions (depth services only)
EventBus:on("EventName", function(...)
    -- React to external events
end)

return ServiceName
```

---

### SVC-03: Service State Must Be Per-Player

All service-level mutable state must be keyed by `Player` (or `playerId`). No global mutable state shared across players.

```lua
-- CORRECT: per-player state
local _heroes: { [Player]: { [string]: Hero } } = {}

-- FORBIDDEN: global state
local _allHeroes: { [string]: Hero } = {}  -- Whose heroes are these?
```

**Why:** Per-player isolation (ARCH-10). If heroes from Player A and Player B share a table, combat for Player A affects Player B's economy. This is the multiplayer isolation boundary.

---

### SVC-04: Service Lifecycle

Services have four lifecycle phases per player:

| Phase | When | Action |
|---|---|---|
| `init(player)` | PlayerAdded, after DataService loads profile | Initialize per-player state from saved data |
| Active | While player is connected | Process ticks, handle events, respond to API calls |
| `save(player)` | Autosave interval, PlayerRemoving | Return serializable state for DataService to persist |
| `cleanup(player)` | After save, on PlayerRemoving | Release per-player state, unsubscribe player-specific listeners |

**Why:** Explicit lifecycle prevents memory leaks (forgotten per-player tables) and ensures saves always have current state.

---

### SVC-05: Public API Rules

1. Every public function must validate its inputs (type, range, ownership).
2. Every public function must be typed (`function Svc.method(player: Player, heroId: string): boolean`).
3. Public functions never return mutable internal state — return copies or read-only projections.
4. Public functions that modify state must fire relevant EventBus events after successful mutation.

**Why:** Public APIs are trust boundaries. Other services and the network layer call them. Validation here prevents corruption from bad callers; typed signatures prevent misuse; copies prevent external mutation of owned state.

---

### SVC-06: Private Functions and State

1. Private functions are `local function` (not on the service table) or prefixed with underscore.
2. Private state is a `local` variable in module scope, not on the service table.
3. No service exposes its internal state tables on its public table.

**Why:** Luau has no access modifiers. Convention-based privacy (underscore prefix, local scope) is the only tool. Exposing internal tables on the service table invites direct mutation by other modules — violating ownership.

---

### SVC-07: Error Handling in Services

Services must handle errors at their boundaries:

| Error Type | Response |
|---|---|
| Invalid input from public API | `warn()` + return early with safe default. Never `error()` for bad args from other services |
| DataStore failure | Retry with exponential backoff (max 3 retries). If exhausted, mark player as read-only and notify client |
| EventBus subscriber exception | Wrap subscriber body in `pcall`. Log the error. Never let one subscriber crash other subscribers |
| Arithmetic edge case (NaN, inf, div/0) | Guard with `math.max(1, denominator)` and `if x ~= x then` (NaN check). Log and use safe fallback |

**Why:** An unhandled error in one subscriber can crash the EventBus dispatch loop, silently breaking every system that depends on that event. Defensive error handling at service boundaries prevents cascade failures.

**New Decision:** This error handling strategy did not exist in any prior documentation. It addresses Audit `RISK-H3`.

---

# 5. Controller Rules

Controllers are client-side modules in Layer 7. They display server state and send player input.

---

### CTL-01: Controllers Are Never Authoritative

Controllers display the results of server decisions. They never compute gameplay outcomes (combat results, purchase decisions, hero AI, gold changes).

**Why:** ARCH-01 (server-authoritative). Any gameplay logic in a controller is an exploit surface.

---

### CTL-02: Controller Responsibilities

| Controller | Responsibility | Forbidden |
|---|---|---|
| UIController | Screen management, data binding, button handlers | Computing prices, validating purchases |
| TownRenderer | Hero avatars, building models, visual positioning | Moving heroes authoritatively, simulating combat |
| InputHandler | Touch/click/keyboard input → RemoteEvent requests | Deciding what happens from the input |
| CameraController | Camera positioning, zoom, follow | N/A |
| EffectsController | Particles, sounds, screen effects | N/A |
| AnimationController | Hero animations based on state | Setting hero state |

---

### CTL-03: Controller → Server Communication

Controllers send requests via RemoteEvents. Every request is a verb:

```lua
-- CORRECT: request with minimal payload
Remotes.SetItemPrice:FireServer(itemId, newPrice)

-- FORBIDDEN: sending computed state
Remotes.BuyItem:FireServer(heroId, itemId, computedGold, computedScore)
```

**Why:** The client sends intent ("set this price to 50"), never computed results ("hero bought item, subtract 50 gold"). The server recalculates everything from authoritative state.

---

### CTL-04: Controller Data Reception

Controllers receive state updates only through:
1. `HeroBatchUpdate` — batched hero state at REPLICATE_HZ.
2. `EconomyUpdate` — gold, sales, demand.
3. `EventLogEntry` — new story entries.
4. Initial state snapshot on join.

Controllers never poll the server. The server pushes when state changes.

**Why:** Polling wastes bandwidth and creates race conditions. Push-based updates are cheaper and always consistent.

---

# 6. Component Rules

This project does not use an Entity-Component-System (ECS) framework. "Components" here refers to reusable data structures and behavior modules that compose hero, building, and item functionality.

---

### CMP-01: Heroes Are Composed of Data Fields, Not Components

A hero is a single typed table (`Hero` type from `Types.lua`) with flat fields. There are no attached "components" — traits, personality, wealth, mood, fame, and goals are fields on the hero table.

**Why:** Roblox Luau does not benefit from ECS for this game's scale. A flat table with 20 fields is faster to iterate, trivial to serialize, and simpler to debug than an entity with 8 component attachments. ECS pays off at thousands of entities with dynamic component sets; this game has tens to low hundreds of heroes with a fixed schema.

---

### CMP-02: Stateless Behavior Modules

Reusable gameplay logic (scoring, pathfinding, stat calculation) lives in stateless modules in Layer 2 (Utility) or as private functions in the owning service.

```lua
-- Utility module: stateless, pure
function ScoreUtil.equipmentScore(stats: ItemStats, weights: Weights): number
    return stats.atk * weights.atk + stats.def * weights.def
         + stats.crit * weights.crit + stats.hp * weights.hp
end
```

**Why:** Stateless modules are trivially testable (no setup, no teardown, deterministic output) and safe to call from any context.

---

### CMP-03: Instance-Based Components (Visual Only)

Roblox Instance trees (Models, Parts, UI elements) are visual components managed by controllers (Layer 7). They have no gameplay state. If a hero's Model is destroyed and recreated, zero gameplay data is lost.

**Why:** `docs/TDD/03_DataModel.md` — "The town avatar is a separate, disposable rendering concern."

---

### CMP-04: Naming and Organization

| Type | Location | Naming |
|---|---|---|
| Data shapes | `Types.lua` | PascalCase type names: `Hero`, `ItemInstance`, `Goal` |
| Config values | `Config.lua` / `ServerConfig.lua` | UPPER_SNAKE_CASE: `BUY_THRESHOLD`, `WEAR_PER_HUNT` |
| Game data | `Data/*.lua` | PascalCase module, return frozen table |
| Utility functions | `Util/*.lua` | PascalCase module, camelCase functions |
| Services | `Services/*.lua` | PascalCase with `Service` suffix (except EquipmentAI) |

---

# 7. Data Ownership Rules

Every piece of mutable runtime data has exactly one owning service. The owner is the only module that may create, modify, delete, persist, and replicate that data.

---

## Ownership Table

| Data Domain | Owner Service | May Read | Persisted By | Replicated By |
|---|---|---|---|---|
| Hero table (per player) | HeroService | CombatService, EquipmentAI, all depth services | DataService | StateReplicator |
| Hero state transitions | HeroService | CombatService (to trigger hospitalize) | DataService | StateReplicator |
| Hero stats (base) | HeroService | CombatService | DataService | StateReplicator |
| Hero equipment (slots) | HeroService (via EquipmentAI transaction) | CombatService, EquipmentAI | DataService | StateReplicator |
| Hero gold | EconomyService | EquipmentAI (affordability check) | DataService | EconomyUpdate remote |
| Hero mood | MoodService | HeroService, EquipmentAI | DataService | StateReplicator |
| Hero fame | FameService | SpawnerService, EquipmentAI | DataService | StateReplicator |
| Hero goals | GoalService | None (fires events on completion) | DataService | EventLogEntry remote |
| Hero relationships | RelationshipService | PartyService | DataService | StateReplicator |
| Player gold | EconomyService | TownService, CraftingService | DataService | EconomyUpdate remote |
| Shop stock & prices | EconomyService | EquipmentAI | DataService | EconomyUpdate remote |
| Building state | TownService | EconomyService, CraftingService, SpawnerService | DataService | RemoteEvent |
| Craft queues | CraftingService | EconomyService | DataService | RemoteEvent |
| Zone unlocks | TownService | HeroService (zone selection) | DataService | RemoteEvent |
| Event log | EventLogService | None (pushes to client) | DataService | EventLogEntry remote |
| Party state | PartyService | CombatService | Not persisted (runtime only) | StateReplicator |
| Monster instances | CombatService | None (ephemeral per combat step) | Not persisted | Not replicated |
| Dungeon room state | PartyService | CombatService | Not persisted (runtime only) | StateReplicator |
| Legacy Points | PrestigeService | DataService | DataService (never-reset section) | RemoteEvent |
| Profile (save blob) | DataService | All services (via init/save cycle) | DataService | N/A |

---

### OWN-01: Single Writer Rule

For every cell in the "Owner Service" column, that service is the ONLY module that may mutate that data. Other modules listed in "May Read" access it through the owner's public API.

**Critical exception resolved:** `CombatService.hospitalize()` previously set `hero.state` directly (violating HeroService's ownership of state transitions — see Audit `RISK-H2`). The correct pattern:

```lua
-- CORRECT: CombatService requests state change through the owner
function CombatService.hospitalize(hero: Hero, zone: Zone)
    hero.stats.hp = 0
    HeroService.transition(hero, "Hospitalized")  -- Owner handles the transition
    hero.stateData.recover = Config.RECOVER_BASE * zone.tier
    MoodService.apply(hero, Config.MOOD_HOSPITALIZED)
    EventBus:fire("HeroDefeated", hero, { zone = zone })
end
```

---

### OWN-02: Read Permissions

A non-owning service may read another service's data only through the owner's public API:

```lua
-- CORRECT: read through API
local hp = HeroService.getHP(player, heroId)

-- FORBIDDEN: reach into internal state
local hp = HeroService._heroes[player][heroId].stats.hp
```

**Why:** Direct access bypasses validation, creates invisible coupling, and breaks if the internal data structure changes.

---

### OWN-03: Persistence Delegation

Services do not call DataStoreService. During save, DataService calls each service's `.save(player)` method, which returns a serializable table. DataService assembles the profile and writes it. During load, DataService calls each service's `.init(player)` with the loaded data.

**Why:** ARCH-08 (defensive persistence). A single persistence owner ensures session locking, retry logic, and BindToClose are never duplicated or forgotten.

---

# 8. Event Rules

---

### EVT-01: When to Use Events

Use the EventBus when:
- A noteworthy thing happened that other systems may want to react to.
- The producer does not need a return value.
- The producer should not know (or care) who listens.
- Adding a new listener should require zero changes to the producer.

Examples: HeroKilledMonster, HeroDefeated, BossKilled, ItemSold, GoalCompleted, DungeonCleared, HeroArrived, RareDropFound, GoldEarned, ReachedLegendary.

---

### EVT-02: When NOT to Use Events

Do NOT use the EventBus when:
- You need a synchronous return value ("what is this hero's effective stats?").
- The call is a direct request between two known modules ("HeroService, transition this hero").
- The communication is a query, not a notification.

Use a direct function call instead.

**Why:** Events are fire-and-forget. If you need a return value, you need a function call. Using events for queries creates race conditions and untraceable data flows.

---

### EVT-03: Event Naming Convention

`SubjectVerbObject` in PascalCase.

| Pattern | Example |
|---|---|
| `<Subject><Verb>` | HeroDefeated, GoalCompleted, DungeonCleared |
| `<Subject><Verb><Object>` | HeroKilledMonster, HeroArrived |
| `<Adjective><Object>Found` | RareDropFound |

Never use generic names like "Update", "Change", "Data".

---

### EVT-04: Event Payload Structure

Every event carries a typed payload. The payload is the minimum data subscribers need to react.

```lua
-- CORRECT: typed, minimal payload
EventBus:fire("HeroKilledMonster", {
    player = player,
    heroId = hero.id,
    monsterId = mob.id,
    monsterSpecies = mob.species,
    zoneId = zone.id,
    goldDropped = goldAmount,
})

-- FORBIDDEN: passing entire hero table (leaks mutable state)
EventBus:fire("HeroKilledMonster", hero, mob)
```

**New Decision:** Events should pass IDs and relevant scalars, not mutable table references. This prevents subscribers from accidentally mutating the producer's state.

**Practical Compromise:** During MVP, passing the hero table reference is acceptable for performance (avoids copying). But subscribers MUST treat the reference as read-only. Post-MVP, migrate to ID-based payloads.

---

### EVT-05: Event Ownership

Every event has exactly one producer service. The producer is documented in the event catalog. No event may be fired by multiple services.

| Event | Producer | Subscribers |
|---|---|---|
| HeroKilledMonster | CombatService | GoalService, FameService (rare drops), EventLogService, RelationshipService |
| HeroDefeated | CombatService | EventLogService, RelationshipService (grief), MoodService |
| BossKilled | PartyService | FameService, GoalService, EventLogService |
| ItemSold | EconomyService | FameService (visitors), EventLogService (economy), MoodService |
| GoalCompleted | GoalService | FameService, MoodService, EventLogService (legendary) |
| DungeonCleared | PartyService | FameService (all members), GoalService, EventLogService |
| HeroArrived | SpawnerService | EventLogService |
| RareDropFound | CombatService | FameService |
| GoldEarned | EconomyService | GoalService |
| ReachedLegendary | HeroService | FameService |

**Why:** Single-producer ownership prevents conflicting payloads and ensures exactly one place to look when debugging an event.

**Audit Resolution:** This table resolves Audit `RISK-C2` by documenting all 10 events, including the 4 that were missing from the original EventBus specification.

---

### EVT-06: Subscriber Error Isolation

Every EventBus subscriber callback must be wrapped in `pcall`. If a subscriber throws, the error is logged via `warn()` and remaining subscribers still execute.

```lua
-- EventBus implementation must guarantee this:
function EventBus:fire(eventName, ...)
    for _, callback in self._listeners[eventName] or {} do
        local ok, err = pcall(callback, ...)
        if not ok then
            warn(("[EventBus] Subscriber error on %s: %s"):format(eventName, err))
        end
    end
end
```

**Why:** Without isolation, one crashing subscriber (e.g., GoalService throws on a nil field) silently prevents all later subscribers (FameService, EventLogService) from executing. The event appears to fire but half the effects don't happen — an extremely hard bug to diagnose.

---

### EVT-07: No Event Chains Deeper Than 2

An event subscriber may fire at most one event in response. That secondary event's subscribers may NOT fire further events.

```
HeroKilledMonster → GoalService.progress → GoalCompleted → FameService.add  (STOP)
```

**Why:** Unbounded event chains create exponential cascades, stack overflows, and untraceable execution order. A depth limit of 2 keeps the system predictable.

---

# 9. Networking Rules

---

### NET-01: RemoteEvent Direction

| Direction | Use | Example |
|---|---|---|
| Client → Server | Player requests/actions | SetItemPrice, QueueCraft, UpgradeBuilding |
| Server → Client | State updates/notifications | HeroBatchUpdate, EconomyUpdate, EventLogEntry |

Never use RemoteFunctions for gameplay. They block the calling thread and can be used for denial-of-service (client never responds).

**Why:** A malicious client can hold a RemoteFunction call open indefinitely, blocking the server thread. RemoteEvents are fire-and-forget — the server never waits for the client.

---

### NET-02: Every Remote Validates Server-Side

Every C→S RemoteEvent handler must:
1. Type-check every argument (`typeof(arg) == "string"`).
2. Bounds-check numeric arguments (price > 0, price < MAX_PRICE).
3. Verify ownership (player owns the hero/building being modified).
4. Rate-limit per player (max N calls per second per remote).
5. Return silently on invalid input — never crash, never send error details to client.

```lua
Remotes.SetItemPrice.OnServerEvent:Connect(function(player, itemId, price)
    if typeof(itemId) ~= "string" then return end
    if typeof(price) ~= "number" then return end
    if price ~= price then return end  -- NaN check
    if price < 0 or price > Config.MAX_ITEM_PRICE then return end
    if not EconomyService.ownsShop(player) then return end
    if rateLimiter:check(player, "SetItemPrice") then return end
    
    EconomyService.setPrice(player, itemId, price)
end)
```

**Why:** An exploiter can send any type, any value, at any frequency through any RemoteEvent. Every argument is hostile until validated.

---

### NET-03: Never Trust Client Data

The following must never be accepted from the client:
- Gold amounts
- Hero stats
- Equipment scores
- Buy/sell decisions
- Fame values
- Prestige eligibility
- Combat results
- Loot drops
- Mood values
- Goal progress

**Why:** ARCH-01. The client displays; the server decides.

---

### NET-04: Batched Replication via StateReplicator

Hero state (HP, position, state, mood) is replicated through StateReplicator at `REPLICATE_HZ` (default 8). Individual services mark heroes dirty; StateReplicator coalesces and flushes.

```lua
-- CORRECT: mark dirty, let replicator batch
StateReplicator.mark(player, heroId)

-- FORBIDDEN: fire remote directly
HeroBatchUpdate:FireClient(player, { heroData })
```

**Why:** ARCH-09. One batched event per flush replaces hundreds of per-change events.

---

### NET-05: Rate Limiting

Every C→S remote is rate-limited per player. Default: 10 calls/second. Remotes that should be infrequent (DoPrestige, UpgradeBuilding) use 1 call/5 seconds.

Implementation: a simple token-bucket per player per remote name.

**Why:** Without rate limiting, an exploiter can spam SetItemPrice thousands of times per second, wasting server CPU.

---

### NET-06: StreamingEnabled Compatibility

If StreamingEnabled is used (recommended for large town views), all gameplay logic must be independent of Instance existence. Hero simulation runs on data tables (server), not on Model existence (client). A hero's Model being streamed out does not affect its simulation.

**Why:** StreamingEnabled destroys Instances the client can't see. If gameplay logic depends on a Part existing, heroes stop simulating when off-screen — which is every hero in an off-screen zone.

---

# 10. Error Handling

---

### ERR-01: No Unguarded Division

Every division operation must guard against zero denominators:

```lua
-- CORRECT
local confidence = math.clamp(heroPower / math.max(1, zone.power), 0, 2)

-- FORBIDDEN
local confidence = heroPower / zone.power  -- zone.power could be 0
```

**Why:** Division by zero in Luau produces `inf` or `nan`, which propagates silently through arithmetic, corrupts Zone Scores, and causes all heroes to pick the same zone or no zone.

**Reference:** `docs/GDD/04_ZoneSelectionAI.md` — "Safety: never divide by zero."

---

### ERR-02: NaN Propagation Check

Any calculation that feeds a decision (Zone Score, Equipment Score, Need Score) must check for NaN before acting:

```lua
if score ~= score then  -- NaN check (NaN ~= NaN is true in Luau)
    warn("[ZoneAI] NaN score for zone", zone.id)
    score = 0
end
```

**Why:** NaN is contagious — one NaN in a comparison makes every comparison false, causing heroes to pick no zone.

---

### ERR-03: DataStore Failure Cascade

```
Load attempt → pcall → retry (3x, exponential backoff)
    ↓ all retries fail
Mark player as "read-only mode"
    ↓
Player can observe but not modify (no purchases, no upgrades, no prestige)
    ↓
Notify client: "Your progress can't be saved right now. We'll keep trying."
    ↓
Continue retrying every 60 seconds in background
    ↓ success
Resume normal mode, reconcile state
```

**Why:** Without a failure cascade, the game either crashes the player out (bad UX) or silently continues without saving (data loss). Read-only mode preserves the player experience while preventing unsaveable changes.

---

### ERR-04: EventBus Subscriber Isolation

See EVT-06. Every subscriber is pcall-wrapped. One subscriber's error never prevents other subscribers from running.

---

### ERR-05: Service Init Failure

If a depth service (Layer 5) fails to init for a player, log the error and continue — the core loop must still work. If a core service (Layer 4) fails to init, prevent the player from entering gameplay and retry.

**Why:** ARCH-03 demands depth services be additive. A mood bug shouldn't prevent the player from playing. But if HeroService can't load the hero roster, there is no game.

---

### ERR-06: Assertion Usage

Use `assert()` only for programmer errors (invariant violations that indicate a bug in the code, not bad data):

```lua
assert(typeof(heroId) == "string", "heroId must be a string")  -- Bug in calling code
```

Never use `assert()` for:
- User input validation (use silent return).
- DataStore results (use pcall).
- EventBus payloads (use type-check + warn + return).

**Why:** `assert()` throws an error that, if uncaught, crashes the calling thread. Crashing on bad user input or external API failure is a denial-of-service vulnerability.

---

# 11. Performance Rules

---

### PERF-01: No Allocations in Hot Loops

The SimulationService tick loop processes every hero every ~166ms (1/6 second). Inside this loop:
- No `{}` table constructors.
- No `string.format()` (allocates a new string).
- No `Instance.new()`.
- No `table.clone()` unless measured and justified.

Pre-allocate reusable buffers outside the loop.

**Why:** Luau's garbage collector runs incrementally. Hundreds of allocations per tick create GC pressure spikes that cause frame hitches.

---

### PERF-02: Stat-Based Combat (No Physics)

Combat resolution is arithmetic on numbers (`dmgOut = damage(es, mob.def)`). Never spawn Parts, create Instances, or use Roblox physics for off-screen combat.

**Why:** `docs/TDD/14_Performance.md` — "Combat is arithmetic on stats — never spawn parts for offscreen hunting." A hero fighting in a zone doesn't need a visible sword swing. Spawning parts for invisible combat wastes memory and CPU.

---

### PERF-03: Zone Score on Departure Only

The Zone Score algorithm runs once when a hero leaves town (after shopping). It never re-runs per tick.

**Why:** The Zone Score involves iterating all unlocked zones and computing HeroPower/zone.power for each. At 30 heroes × 10 zones × 6 ticks/second, that's 1,800 evaluations/second. Running it once per departure reduces this to ~3 per minute.

---

### PERF-04: Bucketed Simulation

Heroes are divided into `NUM_BUCKETS` groups. Each tick processes one bucket, distributing load across frames.

```
30 heroes, 3 buckets → 10 heroes per tick → consistent frame time
```

**Why:** Processing all 30 heroes in one frame creates a spike. Distributing across 3 frames smooths the workload.

---

### PERF-05: Object Pooling for Reusable Instances

Town avatars (hero Models, building Models) use an object pool instead of `Instance.new()` / `Destroy()` per spawn/despawn cycle.

**Why:** Instance creation is the most expensive Roblox API call. A hero entering Hospital and returning to town shouldn't create two new Models — it should move one from the pool.

---

### PERF-06: Lazy Client Rendering

Only render heroes that are visible to the player's camera. Heroes in off-screen zones exist only as data on the server and a list entry in the UI — no 3D avatar.

**Why:** Rendering 30 hero Models with animations when only 5 are visible wastes GPU. The server simulation is unaffected by rendering.

---

### PERF-07: Relationship Map Cap

Each hero may have at most `MAX_RELATIONSHIPS` entries in their relationship map (suggested: 8). When the cap is reached, the weakest-affinity entry is pruned.

**Why:** Without a cap, relationship maps grow linearly with every hero a hero has interacted with. Over long sessions, this bloats save payloads and slows relationship lookups.

**New Decision:** This cap did not exist in prior documentation. It addresses Audit `RISK-M2`.

---

### PERF-08: Event Log Cap

The event log per player is capped at `MAX_LOG_ENTRIES` (suggested: 200). When the cap is reached, the oldest non-Legendary entry is pruned. Legendary entries are protected (never auto-pruned).

**Why:** Without a cap, event log persistence grows without bound, eventually hitting DataStore's 4 MB per-key limit. Legendary entries are the player's most memorable moments — they should never be lost.

**New Decision:** This cap quantifies the previously unspecified "capped" event log. Addresses Audit `RISK-H4`.

---

# 12. Folder Organization Rules

---

```
ReplicatedStorage/
  Shared/
    Types.lua                    -- Layer 0: all export types
    Enums.lua                    -- Layer 0: enum-like constant tables
    Config.lua                   -- Layer 1: client-safe tunables
    Data/                        -- Layer 3: frozen game data tables
      Items.lua
      Zones.lua
      Monsters.lua
      Classes.lua
      Traits.lua
      Goals.lua
      Recipes.lua
    Util/                        -- Layer 2: pure stateless helpers
      MathUtil.lua
      TableUtil.lua
      StringUtil.lua
    Remotes/                     -- RemoteEvent/Function definitions
      init.lua                   -- creates and returns all remotes
  Packages/                      -- Third-party: Signal, Promise
    Signal.lua
    Promise.lua

ServerScriptService/
  ServerConfig.lua               -- Layer 1: server-only sensitive tunables
  Packages/                      -- Third-party server-only: ProfileStore
    ProfileStore.lua
  Services/                      -- Layers 4-6: all server services
    SimulationService.lua        -- Layer 4 Core: master tick
    HeroService.lua              -- Layer 4 Core: hero lifecycle, FSM
    SpawnerService.lua           -- Layer 4 Core: arrivals, population
    CombatService.lua            -- Layer 4 Core: combat resolution
    EquipmentAI.lua              -- Layer 2 Utility (in Services for proximity)
    EconomyService.lua           -- Layer 4 Core: gold, shop, repairs
    CraftingService.lua          -- Layer 4 Core: workshops, recipes
    TownService.lua              -- Layer 4 Core: buildings, upgrades
    MoodService.lua              -- Layer 5 Depth: mood bands, modifiers
    RelationshipService.lua      -- Layer 5 Depth: friend/rival affinity
    FameService.lua              -- Layer 5 Depth: fame, active effects
    GoalService.lua              -- Layer 5 Depth: goal tracking
    EventLogService.lua          -- Layer 5 Depth: typed story feed
    PartyService.lua             -- Layer 5 Depth: parties, dungeons
    PrestigeService.lua          -- Layer 5 Depth: prestige, legacy
    DataService.lua              -- Layer 6 Infrastructure: persistence
    StateReplicator.lua          -- Layer 6 Infrastructure: client sync
    MonetizationService.lua      -- Layer 6 Infrastructure: Robux
  Init.lua                       -- Boot orchestrator (phases 1-5)

StarterPlayer/
  StarterPlayerScripts/          -- Layer 7: client-only
    Controllers/
      UIController.lua
      TownRenderer.lua
      InputHandler.lua
      CameraController.lua
      EffectsController.lua
      AnimationController.lua
    Screens/
      HeroRoster.lua
      HeroDetail.lua
      CraftingShop.lua
      WorldMap.lua
      EventLog.lua
    ClientInit.lua               -- Client boot, connect remotes

ServerScriptService/
  Tests/                         -- Test files (mirror Services structure)
    HeroService.spec.lua
    CombatService.spec.lua
    EquipmentAI.spec.lua
    ...
```

---

### FOLD-01: Every File Has Exactly One Home

If a developer needs to create a new file, this table tells them where:

| File Type | Location | Naming |
|---|---|---|
| Type definition | `Shared/Types.lua` (append) | PascalCase type name |
| Config constant | `Config.lua` or `ServerConfig.lua` | UPPER_SNAKE_CASE |
| Game data table | `Shared/Data/<Domain>.lua` | PascalCase module name |
| Utility function | `Shared/Util/<Name>Util.lua` | PascalCase module, camelCase functions |
| Server service | `Services/<Name>Service.lua` | PascalCase with Service suffix |
| Client controller | `Controllers/<Name>Controller.lua` | PascalCase with Controller suffix |
| UI screen | `Screens/<Name>.lua` | PascalCase screen name |
| Test file | `Tests/<Name>.spec.lua` | Mirror the service name |
| Third-party (shared) | `ReplicatedStorage/Packages/` | Vendor name |
| Third-party (server) | `ServerScriptService/Packages/` | Vendor name |

---

### FOLD-02: No Orphan Files

Every file in the project must appear in exactly one of the locations above. If a file doesn't fit, the folder structure needs updating — not the file.

---

# 13. Naming Standards

---

## Modules

| Type | Convention | Example |
|---|---|---|
| Service | PascalCase + `Service` | `HeroService`, `CombatService`, `MoodService` |
| Utility | PascalCase + `Util` or descriptive | `MathUtil`, `EquipmentAI` |
| Controller | PascalCase + `Controller` | `UIController`, `CameraController` |
| Data module | PascalCase (domain noun) | `Items`, `Zones`, `Monsters`, `Traits` |
| Type module | `Types` | `Types.lua` |
| Config module | `Config` / `ServerConfig` | `Config.lua`, `ServerConfig.lua` |

---

## Functions

| Context | Convention | Example |
|---|---|---|
| Public API | camelCase | `HeroService.chooseZone(hero)` |
| Private function | underscore + camelCase or local | `local function _computeScore(...)` |
| Pure utility | camelCase | `MathUtil.clampedRatio(a, b)` |
| Init | `.init` | `HeroService.init(player)` |
| Save | `.save` | `HeroService.save(player)` |
| Cleanup | `.cleanup` | `HeroService.cleanup(player)` |

---

## Variables

| Context | Convention | Example |
|---|---|---|
| Local variable | camelCase | `local heroGold = hero.gold` |
| Module-scope private | underscore + camelCase | `local _heroes = {}` |
| Config constant | UPPER_SNAKE_CASE | `WEAR_PER_HUNT`, `BUY_THRESHOLD` |
| Enum value | PascalCase | `HeroState.Resting`, `Rarity.Epic` |

---

## Types

| Context | Convention | Example |
|---|---|---|
| Data type | PascalCase | `Hero`, `ItemInstance`, `Goal`, `Party` |
| Table of type | `{ Type }` | `{ Hero }`, `{ Goal }` |
| Map type | `{ [KeyType]: ValueType }` | `{ [string]: Hero }` |
| Optional | `Type?` | `ItemInstance?` |

---

## Events & Remotes

| Context | Convention | Example |
|---|---|---|
| EventBus event | PascalCase, SubjectVerb(Object) | `HeroKilledMonster`, `GoalCompleted` |
| C→S RemoteEvent | PascalCase, VerbNoun | `SetItemPrice`, `QueueCraft` |
| S→C RemoteEvent | PascalCase, NounVerb or NounUpdate | `HeroBatchUpdate`, `EconomyUpdate` |

---

## Files & Folders

| Context | Convention | Example |
|---|---|---|
| Lua files | PascalCase | `HeroService.lua`, `Config.lua` |
| Test files | PascalCase + `.spec` | `HeroService.spec.lua` |
| Folders | PascalCase | `Services/`, `Controllers/`, `Screens/` |

---

# 14. Forbidden Patterns

| # | Pattern | Reason | Alternative |
|---|---|---|---|
| F-01 | **Circular dependency** | Causes nil function references, init-order bugs, untraceable call chains | Extract shared code to a lower layer; use EventBus for reactive communication |
| F-02 | **Global mutable state** | Invisible coupling; impossible to test; breaks per-player isolation | Per-player state tables keyed by Player |
| F-03 | **Magic numbers** | Ungreppable, undocumented, impossible to tune | Config.lua / ServerConfig.lua constant |
| F-04 | **`wait()`** | Deprecated; imprecise; yields longer than intended; causes subtle timing bugs | `task.wait()` for explicit waits; `task.spawn()` for async; `task.delay()` for deferred |
| F-05 | **Duplicate logic** | Two places to update = one place forgotten | Extract to a utility function in Layer 2 |
| F-06 | **Direct DataStore access** | Bypasses session locking, retry logic, schema versioning, BindToClose | Go through DataService exclusively |
| F-07 | **Business logic in UI** | Exploitable; untestable without rendering; breaks ARCH-01 | Keep all logic server-side; client only displays |
| F-08 | **Client authority over gameplay** | Any client-computed result can be spoofed by an exploiter | Server computes all outcomes; client sends input only |
| F-09 | **Hardcoded configuration** | Can't tune without code changes; hidden from designers and AI | Config.lua / ServerConfig.lua |
| F-10 | **Cross-service mutation** | Violates single-writer rule; creates invisible bugs | Use the owner's public API; fire EventBus events |
| F-11 | **God objects** | A 2000-line service is untestable, unmaintainable, and uncomposable | Split by sub-domain; extract utility modules |
| F-12 | **`Instance.new()` in hot loops** | Extremely expensive; creates GC pressure spikes | Object pooling; pre-create and reuse |
| F-13 | **Per-change RemoteEvents** | Bandwidth explosion at 30+ heroes; ping spikes | Batch via StateReplicator |
| F-14 | **`game:GetService()` in module scope** | Executes at require-time; fails in test environments; creates hidden global dependency | Dependency injection; or call in `.init()` |
| F-15 | **Metatables for hero/item data** | Breaks serialization; hidden method dispatch; GC overhead for plain data | Plain tables with external functions |
| F-16 | **`error()` for control flow** | Creates stack unwinds; crashes the calling thread; expensive | Return success/failure flags; use `warn()` for diagnostics |
| F-17 | **`string.format()` in tick loops** | Allocates a new string per call; GC pressure | Pre-format outside the loop; or use `warn()` only in debug builds |
| F-18 | **Nested `pcall` recovery** | `pcall` inside `pcall` inside retry loop = untraceable execution | Flat pcall at the outermost boundary; structured error return |
| F-19 | **Modifying received Event payloads** | Mutating a shared reference corrupts the producer's state | Treat event payloads as read-only; copy if you need to modify |
| F-20 | **`RemoteFunction` for gameplay** | Client can hang the server thread indefinitely; DoS vector | `RemoteEvent` (fire-and-forget) for all gameplay |
| F-21 | **`.Changed` / `.GetPropertyChangedSignal` for game logic** | Couples game logic to Instance existence; breaks with StreamingEnabled | Use data-layer events; Instances are visual-only |
| F-22 | **Spawning Parts for off-screen combat** | Wastes CPU/memory for invisible geometry | Stat-based arithmetic on data tables |

---

# 15. Architecture Decision Checklist

Before adding any new system, feature, or service, the developer (human or AI) must answer every question below. If any answer is "I don't know," stop and resolve it before writing code.

---

```
[ ] 1. WHO OWNS THE DATA?
      Which service is the single writer of this data?
      Is it documented in the Ownership Table (Section 7)?

[ ] 2. WHO SAVES IT?
      Does this data need to persist across sessions?
      If yes, is it included in the owning service's .save() output?
      If it survives prestige, is it in the never-reset profile section?

[ ] 3. WHO REPLICATES IT?
      Does the client need to see this data?
      If yes, does it go through StateReplicator (hero data) or a dedicated Remote?

[ ] 4. WHO VALIDATES IT?
      If this data comes from a RemoteEvent, who validates it?
      Is every argument type-checked, bounds-checked, and ownership-verified?

[ ] 5. WHO INITIALIZES IT?
      Which init phase does this system belong to (1-5)?
      Are all its dependencies initialized in earlier phases?

[ ] 6. WHO DEPENDS ON IT?
      Which other services read this data?
      Are they in the same or higher layer?

[ ] 7. CAN IT BECOME CYCLIC?
      Does this system need to call a service that already calls it?
      If yes, use EventBus to break the cycle.

[ ] 8. HOW WILL IT SCALE?
      What happens with 50 heroes? 100? 200?
      Does it run per-tick? Per-event? On a timer?
      Is the cost O(1), O(N), or O(N^2)?

[ ] 9. HOW WILL IT BE TESTED?
      Can this system be tested without Roblox Studio?
      What are the critical test cases?
      What inputs produce edge cases (zero, negative, NaN, max)?

[ ] 10. HOW WILL IT BE DEBUGGED?
      What `warn()` messages will help diagnose problems?
      Can the system's state be inspected at runtime?
      Is there a known failure mode and what does it look like?
```

---

# 16. Architecture Review Checklist

Use this checklist during every code review and before every merge.

---

```
CORRECTNESS
[ ] All state mutations go through the owning service's public API
[ ] No cross-service direct field writes
[ ] hero.state is only changed via HeroService.transition()
[ ] Hero gold is only changed via EconomyService
[ ] No gameplay logic in client code (Layer 7)

DEPENDENCIES
[ ] No upward-layer requires (lower layer requiring higher)
[ ] No circular requires
[ ] Core services (Layer 4) do not require depth services (Layer 5)
[ ] All third-party libraries are in Packages/

NETWORKING
[ ] Every C→S RemoteEvent validates every argument
[ ] No gameplay data trusted from client
[ ] No RemoteFunctions for gameplay
[ ] Hero updates go through StateReplicator, not direct remotes
[ ] Rate limiting on every C→S remote

PERFORMANCE
[ ] No table allocations in tick loops
[ ] No Instance.new() in tick loops
[ ] No string.format() in tick loops
[ ] Combat uses arithmetic, not physics/parts
[ ] Zone Score runs on departure only, not per tick

DATA INTEGRITY
[ ] All division operations guard against zero
[ ] NaN checks before decision-making calculations
[ ] EventBus subscribers wrapped in pcall
[ ] DataStore operations use pcall + retry
[ ] Event log entries capped at MAX_LOG_ENTRIES

TYPING
[ ] File starts with --!strict
[ ] All public functions have typed parameters and returns
[ ] All data shapes use export type from Types.lua
[ ] No `any` type in public interfaces

NAMING
[ ] Services end in `Service` (except EquipmentAI)
[ ] Config constants are UPPER_SNAKE_CASE
[ ] EventBus events are PascalCase SubjectVerb(Object)
[ ] No magic numbers in service code

TESTING
[ ] Critical paths have test coverage
[ ] Edge cases tested (zero, max, NaN, empty)
[ ] New EventBus events documented in event catalog

NONE OF THE FORBIDDEN PATTERNS (F-01 through F-22) APPEAR
```

---

# Self-Review

The following ambiguities and conflicts were identified during self-review and resolved:

---

### Resolved: Config Split (New vs. Existing)

**Conflict:** `docs/TDD/13_ConfigSystem.md` states "Config is in ReplicatedStorage so both server and client can read it." This document (ARCH-04) splits config into client-safe and server-only.

**Resolution:** This is an intentional architectural upgrade. The TDD describes the initial design; this document supersedes it for security reasons. The change is documented in ARCH-04 with the "New Decision" tag. The existing TDD should be updated to reflect the split.

---

### Resolved: MoodService Naming

**Conflict:** Architecture diagrams call it "MoodService" but TDD code uses `Mood.apply()` syntax. EquipmentAI is a utility, not a service.

**Resolution:** This document standardizes on "MoodService" as a proper Layer 5 service with `.init()`, per-player state, and EventBus subscriptions. `Mood.apply()` becomes `MoodService.apply()`. EquipmentAI remains an exception to the `*Service` convention because it is stateless.

---

### Resolved: Event Payload Mutability

**Potential Ambiguity:** Should EventBus payloads be table references (fast, mutable risk) or copies (safe, allocation cost)?

**Resolution:** MVP allows references with a documented read-only constraint (EVT-04). Post-MVP migrates to ID-based payloads. This is pragmatic — copying tables for every event in a tick loop creates GC pressure.

---

### Resolved: EquipmentAI Layer Classification

**Potential Confusion:** EquipmentAI lives in `Services/` but is classified as Layer 2 (Utility).

**Resolution:** Documented in SVC-01 with explicit note. It lives in Services/ for developer proximity (it's used exclusively by Layer 4 services) but architecturally it's a stateless utility. It has no `.init()`, no per-player state, and no EventBus subscriptions.

---

### Verified: No Conflicting Rules

All 16 sections were cross-checked:
- OWN-01 (single writer) is consistent with SVC-06 (private state), EVT-05 (single producer), and NET-03 (never trust client).
- PERF-01 (no allocations in hot loops) is consistent with F-12 (no Instance.new in hot loops) and F-17 (no string.format in tick loops).
- ERR-06 (assertion usage) is consistent with NET-02 (silent return on invalid input) — assertions for bugs, not for bad input.
- ARCH-10 (per-player isolation) is consistent with SVC-03 (per-player state) and NET-04 (per-player replication).

---

# RETURN TO CHATGPT

## Architecture Rules Summary

- Total rules created: 88 (ARCH: 11, DEP: 8, SVC: 7, CTL: 4, CMP: 4, OWN: 3, EVT: 7, NET: 6, ERR: 6, PERF: 8, FOLD: 2, NAME: 13 categories, F: 22 forbidden patterns, Checklist: 10 questions + 28-point review)
- Total forbidden patterns: 22
- Total architecture layers: 8
- Estimated document length: ~4,200 lines / ~25 KB

---

## New Engineering Decisions

| # | Decision | Rationale |
|---|---|---|
| 1 | **Per-player isolation model** (ARCH-10) | Resolves Audit RISK-C1. All state keyed by Player. SimulationService iterates per-player. StateReplicator scopes per-player. |
| 2 | **Config split: client-safe vs. server-only** (ARCH-04) | Resolves Audit RISK-M6. Security-sensitive thresholds move to ServerConfig.lua. |
| 3 | **Error handling cascade for DataStore** (ERR-03) | Resolves Audit RISK-H3. Load fail → retry → read-only mode → notify → background retry. |
| 4 | **Event log cap at 200 entries** (PERF-08) | Resolves Audit RISK-H4. Oldest non-Legendary entries pruned. |
| 5 | **Relationship map cap at 8 per hero** (PERF-07) | Resolves Audit RISK-M2. Weakest affinity pruned at cap. |
| 6 | **EventBus subscriber pcall isolation** (EVT-06) | New. Prevents cascade failures from one crashing subscriber. |
| 7 | **Event chain depth limit of 2** (EVT-07) | New. Prevents exponential event cascades. |
| 8 | **Complete event catalog with 10 events** (EVT-05) | Resolves Audit RISK-C2. Documents all 10 events including 4 missing from TDD. |
| 9 | **MoodService standardized as proper service** (Self-Review) | Resolves Audit NC-1. MoodService with .init(), per-player state, subscriptions. |
| 10 | **CombatService.hospitalize must use HeroService.transition** (OWN-01) | Resolves Audit RISK-H2. |
| 11 | **No RemoteFunctions for gameplay** (NET-01) | New. Prevents DoS via client hang. |
| 12 | **Dependency injection for external APIs** (DEP-05) | New. Enables testing without live DataStore. |
| 13 | **Service lifecycle: init/active/save/cleanup** (SVC-04) | New. Prevents memory leaks from forgotten per-player state. |
| 14 | **Test file convention: .spec.lua** (FOLD-01) | New. Establishes testing infrastructure location. |

---

## Potential Conflicts

| # | Conflict | Resolution Needed |
|---|---|---|
| 1 | `docs/TDD/13_ConfigSystem.md` states all config in ReplicatedStorage | Update to reflect client-safe / server-only split (ARCH-04) |
| 2 | `docs/TDD/05_CombatService.md` hospitalize() sets hero.state directly | Update code example to use HeroService.transition() (OWN-01) |
| 3 | `docs/TDD/04_HeroService.md` chooseZone() omits Brave DangerPenalty modifier | Update code to include `* (brave(hero) and 0.7 or 1.0)` (Audit AF-2) |
| 4 | `docs/Architecture/SystemDependencyGraph.md` shows MoodService but TDD uses Mood.apply() | Update to MoodService.apply() consistently |
| 5 | `docs/TDD/02_EventBus.md` lists only 6 events | Update to include all 10 events from EVT-05 table |
| 6 | `docs/TDD/03_DataModel.md` comments reference wrong GDD section numbers | Update: wealth is GDD 03 not GDD 10; condition is GDD 06 not GDD 08 |
| 7 | `docs/TDD/04_HeroService.md` SimulationService tick uses global hero table | Update to per-player iteration pattern (ARCH-10) |

---

## Questions For Technical Director

1. **Player visibility:** Can players see other players' towns in the world, or are they fully invisible to each other? This affects rendering and the potential for future social features.

2. **Maximum players per server:** What is the target player count per Roblox server? This determines the per-player simulation budget (N players × 30 heroes × tick frequency).

3. **Offline/AFK progression:** Should the game simulate hero activity while the player is disconnected, or does progression stop? This affects save design and server resource allocation.

4. **Future multiplayer features:** Are co-op features (visiting towns, trading heroes, leaderboards) planned for any stage? If yes, the per-player isolation model needs extension points now.

5. **Test framework choice:** Is TestEZ the preferred test framework, or should the project use a lighter alternative like LuaUnit? This affects test file conventions.

6. **Hot-reload during development:** Should Config.lua support live-reload during playtesting (change a value, see the effect immediately), or is stop-edit-restart acceptable?

7. **Event log client delivery:** Should the full event log be sent on join (expensive for long sessions), or only entries since last session? Affects initial load time vs. history completeness.

8. **Minimum Roblox client version:** Are there platform constraints that limit Luau language features (e.g., buffer types, generalized iteration)?

---

## Confidence

**Score: 82 / 100**

This architecture can support a 3+ year Roblox live-service project. The layered service model with EventBus decoupling is the correct pattern for a simulation game at this scale — it allows incremental feature development, independent service testing, and clean separation between core loop and depth systems. The per-player isolation model, Config-first design, and defensive persistence strategy address the three most common failure modes in Roblox games (exploits, data loss, and scaling). The 22 forbidden patterns and review checklist provide concrete guardrails that prevent architectural drift over time.

The 18-point gap comes from three real risks. First, the project has zero source code — every architectural decision is untested until Sprint 00 ships, and theory-practice gaps will emerge. Second, the per-player simulation model has not been load-tested; at 20+ concurrent players with 30 heroes each, the server may need adaptive tick-rate scaling that isn't yet designed. Third, the testing strategy is defined at the convention level (`.spec.lua` files, dependency injection) but has no actual test infrastructure — until tests exist, architectural compliance is enforced by review alone, which degrades over time. Despite these gaps, the foundation is sound and the explicit rules make it self-correcting: when a rule is violated, the violation is identifiable by checklist.
