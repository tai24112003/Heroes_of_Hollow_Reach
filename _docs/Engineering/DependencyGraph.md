# Dependency Graph

> Every implementation dependency in strict order. No module may require or call a module above it.

---

## Master Dependency Chain

```
Layer 0 — Types & Constants
    PrimitiveTypes (Luau built-ins)
    ↓
    Enums (HeroState, Personality, Trait, etc.)
    ↓
    Types.lua (Hero, ItemInstance, Goal, Party, RelData)

Layer 1 — Configuration
    ↓
    Config.lua (all tunables, client-safe)
    ServerConfig.lua (security-sensitive tunables)

Layer 2 — Utilities
    ↓
    Signal (third-party event module)
    Promise (third-party async module)
    EquipmentAI (stateless score functions)

Layer 3 — Static Data
    ↓
    Data/Items.lua (item templates)
    Data/Zones.lua (zone templates, monster tables)
    Data/Monsters.lua (monster templates)
    Data/Classes.lua (class base stats)
    Data/Traits.lua (trait/personality modifiers)
    Data/Goals.lua (goal templates)
    Data/Dungeons.lua (dungeon templates)

Layer 4 — Core Services
    ↓
    TownService (reads Config, Data)
    HeroService (reads Config, Data, EquipmentAI, TownService)
    CombatService (reads Config, Data, HeroService, EquipmentAI)
    EconomyService (reads Config, Data, TownService, EquipmentAI)
    CraftingService (reads Config, Data, TownService, EconomyService)
    SpawnerService (reads Config, HeroService, TownService)
    SimulationService (reads Config, drives HeroService)

Layer 5 — Depth Services
    ↓
    MoodService (reads HeroService, subscribes EventBus)
    RelationshipService (reads HeroService, subscribes EventBus)
    FameService (reads HeroService, subscribes EventBus)
    GoalService (reads HeroService, MoodService, subscribes EventBus)
    EventLogService (subscribes EventBus)
    PartyService (reads HeroService, CombatService, FameService)
    PrestigeService (reads TownService, HeroService, DataService)

Layer 6 — Infrastructure
    ↓
    EventBus (Signal-based, no gameplay dependencies)
    DataService (ProfileStore, sole DataStore accessor)
    StateReplicator (reads HeroService, fires RemoteEvents)
    MonetizationService (MarketplaceService, DataService)

Layer 7 — Network Surface
    ↓
    RemoteEvent definitions (ReplicatedStorage/Remotes/)

Layer 8 — Client
    ↓
    UIController (receives RemoteEvents, renders state)
    TownRenderer (receives HeroBatchUpdate, renders heroes)
    Screen modules (HeroRoster, HeroDetail, CraftingShop, WorldMap, EventLog)
```

---

## Dependency Table (Per Module)

### Layer 0 — Types & Constants

| Module | Depends On | Why |
|---|---|---|
| Enums | Nothing | Frozen string tables, zero dependencies |
| Types.lua | Enums | Type definitions reference enum values for validation |

### Layer 1 — Configuration

| Module | Depends On | Why |
|---|---|---|
| Config.lua | Types (for annotation) | Config constants are typed; references enum values |
| ServerConfig.lua | Types | Same as Config but server-only constants |

### Layer 2 — Utilities

| Module | Depends On | Why |
|---|---|---|
| Signal | Nothing | Third-party module, self-contained |
| Promise | Nothing | Third-party module, self-contained |
| EquipmentAI | Config, Data/Items | Score formulas read BUY_THRESHOLD, MIN_VALUE_RATIO, item stats |

### Layer 3 — Static Data

| Module | Depends On | Why |
|---|---|---|
| Data/Items | Types | Item templates conform to ItemTemplate type |
| Data/Zones | Types | Zone templates conform to ZoneTemplate type |
| Data/Monsters | Types | Monster templates conform to MonsterTemplate type |
| Data/Classes | Types | Class definitions reference HeroClass enum |
| Data/Traits | Types | Trait tables reference Trait, Personality enums |
| Data/Goals | Types | Goal templates conform to Goal type pattern |
| Data/Dungeons | Types, Data/Monsters | Dungeon templates reference monster IDs |

### Layer 4 — Core Services

| Module | Depends On | Why |
|---|---|---|
| TownService | Config, Data, Types | Reads building unlock requirements, hero cap formula |
| HeroService | Config, Data, Types, EquipmentAI, TownService | FSM uses Config timeouts; chooseZone reads Zones; shopping calls EquipmentAI; heroCap from TownService |
| CombatService | Config, Data, Types, HeroService, EquipmentAI | effectiveStats reads equipment via EquipmentAI.scoreInstance; resolveStep reads hero stats; fires EventBus events |
| EconomyService | Config, Data, Types, TownService, EquipmentAI | Shop pricing uses TownService.repairDiscount; item evaluation uses EquipmentAI |
| CraftingService | Config, Data, Types, TownService, EconomyService | Recipe unlocks depend on building tier; material costs deducted via EconomyService |
| SpawnerService | Config, Types, HeroService, TownService | Checks heroCap via TownService; generates heroes via HeroService |
| SimulationService | Config, HeroService | Drives the master tick loop; calls HeroService.tick per bucket |

### Layer 5 — Depth Services

| Module | Depends On | Why |
|---|---|---|
| MoodService | Config, HeroService, EventBus | Subscribes to HeroKilledMonster, HeroDefeated, ItemSold, GoalCompleted; reads hero mood |
| RelationshipService | Config, HeroService, EventBus | Subscribes to combat events; reads hero state for social ticks |
| FameService | Config, HeroService, EventBus | Subscribes to BossKilled, RareDropFound, GoalCompleted, etc.; reads hero fame |
| GoalService | Config, Data/Goals, HeroService, MoodService, EventBus | Subscribes to HeroKilledMonster, GoldEarned, BossKilled, DungeonCleared; progress matching needs goal templates |
| EventLogService | Config, EventBus, StateReplicator | Subscribes to all 13 events; pushes entries; replicates via StateReplicator |
| PartyService | Config, Data/Dungeons, HeroService, CombatService, FameService | Party combat uses CombatService.resolveAgainst; dungeon data from Data/Dungeons; fame for eligibility |
| PrestigeService | Config, TownService, HeroService, DataService | Checks town level; resets hero data; writes legacy to profile |

### Layer 6 — Infrastructure

| Module | Depends On | Why |
|---|---|---|
| EventBus | Signal | Built on Signal module for event dispatch |
| DataService | Config, ProfileStore (external) | Sole DataStore accessor; session locking; schema migration |
| StateReplicator | Config, HeroService, Remotes | Reads hero data for serialization; fires RemoteEvents at REPLICATE_HZ |
| MonetizationService | Config, DataService, MarketplaceService (Roblox) | Verifies passes; processes receipts; persists via DataService |

### Layer 8 — Client

| Module | Depends On | Why |
|---|---|---|
| UIController | Remotes, Config (client-safe), Types | Receives EconomyUpdate, EventLogEntry; reads display config |
| TownRenderer | Remotes, Types | Receives HeroBatchUpdate; renders hero positions and states |
| Screen modules | UIController, Types, Config | UI components read shared types and display config |

---

## Forbidden Dependencies

These dependencies must NEVER exist. They would create circular requires, layer violations, or security breaches.

| From | To | Why Forbidden |
|---|---|---|
| Any Layer 0–3 module | Any Layer 4+ service | Data/Config must not depend on runtime services |
| Any Core Service (L4) | Any Depth Service (L5) | DEP-03: Core must not call Depth (see API/CrossValidation.md V-1 through V-4) |
| Any service | DataStore directly | SAVE-06: Only DataService touches DataStore |
| Any service | RemoteEvent:FireClient directly | Only StateReplicator fires hero visual updates |
| Client | ServerConfig.lua | ARCH-04: Security-sensitive values are server-only |
| EquipmentAI | Any service | EquipmentAI is Layer 2 (utility); it must remain stateless |
| EventBus | Any gameplay service | EventBus is domain-agnostic infrastructure |

---

## Known Violations (From API Cross-Validation)

| ID | Violation | Severity | Proposed Fix |
|---|---|---|---|
| V-1 | SpawnerService (L4) → FameService.townFame() (L5) | Medium | Inject as parameter |
| V-2 | SpawnerService (L4) → GoalService.assignInitial() (L5) | High | GoalService subscribes to HeroArrived event |
| V-3 | CombatService (L4) → MoodService.apply() (L5) | Medium | Remove; MoodService already subscribes to HeroDefeated |
| V-4 | EconomyService (L4) → FameService.shopDiscount() (L5) | Low | Inject as callback |
| V-5 | CombatService + PartyService mutate hero.gold directly | Low | Route through EconomyService.grantHeroGold() |

**These violations must be resolved before or during implementation.** Do not replicate them in code.

---

## Implementation Order (Dependency-Safe)

This is the only safe order to implement modules. Each item may only depend on items above it.

```
 1. Signal module              (obtain third-party)
 2. Promise module             (obtain third-party)
 3. Enums                      (zero deps)
 4. Types.lua                  (depends: Enums)
 5. Config.lua                 (depends: Types)
 6. ServerConfig.lua           (depends: Types)
 7. Data/Classes.lua           (depends: Types)
 8. Data/Traits.lua            (depends: Types)
 9. Data/Items.lua             (depends: Types)
10. Data/Monsters.lua          (depends: Types)
11. Data/Zones.lua             (depends: Types, Monsters)
12. Data/Goals.lua             (depends: Types)
13. Data/Dungeons.lua          (depends: Types, Monsters)
14. EquipmentAI                (depends: Config, Data/Items)
15. EventBus                   (depends: Signal)
16. RemoteEvent definitions    (depends: nothing)
17. DataService                (depends: Config, ProfileStore)
18. MonetizationService        (depends: Config, DataService)
19. TownService                (depends: Config, Data)
20. HeroService                (depends: Config, Data, EquipmentAI, TownService)
21. CombatService              (depends: Config, Data, HeroService, EquipmentAI, EventBus)
22. EconomyService             (depends: Config, Data, TownService, EquipmentAI, EventBus)
23. CraftingService            (depends: Config, Data, TownService, EconomyService, EventBus)
24. SpawnerService             (depends: Config, HeroService, TownService, EventBus)
25. StateReplicator            (depends: Config, HeroService, Remotes)
26. SimulationService          (depends: Config, HeroService)
27. MoodService                (depends: Config, HeroService, EventBus)
28. RelationshipService        (depends: Config, HeroService, EventBus)
29. FameService                (depends: Config, HeroService, EventBus)
30. GoalService                (depends: Config, Data/Goals, HeroService, EventBus)
31. EventLogService            (depends: Config, EventBus, StateReplicator)
32. PartyService               (depends: Config, Data/Dungeons, HeroService, CombatService, EventBus)
33. PrestigeService            (depends: Config, TownService, HeroService, DataService, EventBus)
34. UIController               (depends: Remotes, Config, Types)
35. TownRenderer               (depends: Remotes, Types)
36. Screen modules             (depends: UIController, Types, Config)
```
