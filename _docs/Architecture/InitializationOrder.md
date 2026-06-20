# Initialization Order

Services must initialize in dependency order. A service cannot call a dependency that hasn't started yet.

---

## Boot Sequence

```mermaid
graph TD
    subgraph Phase 1 - Data
        CONFIG[Config.lua loaded]
        SHARED[Shared/Data loaded]
        TYPES[Types.lua loaded]
    end
    
    subgraph Phase 2 - Infrastructure
        DATA[DataService.init]
        BUS[EventBus.init]
        REPL[StateReplicator.init]
    end
    
    subgraph Phase 3 - Core Services
        TOWN[TownService.init]
        HERO[HeroService.init]
        COMBAT[CombatService.init]
        EQUIP[EquipmentAI.init]
        ECON[EconomyService.init]
        CRAFT[CraftingService.init]
    end
    
    subgraph Phase 4 - Depth Services
        MOOD[MoodService.init]
        REL[RelationshipService.init]
        FAME[FameService.init]
        GOAL[GoalService.init]
        ELOG[EventLogService.init]
        PARTY[PartyService.init]
        PRESTIGE[PrestigeService.init]
    end
    
    subgraph Phase 5 - Simulation
        SIM[SimulationService.start]
        SPAWN[SpawnerService.start]
    end
    
    Phase 1 --> Phase 2
    Phase 2 --> Phase 3
    Phase 3 --> Phase 4
    Phase 4 --> Phase 5
```

---

## Phase Details

### Phase 1 — Data (Immediate)
- Config, Types, and Data modules load as ModuleScripts in ReplicatedStorage.
- No initialization code — just `require()` returns the tables.

### Phase 2 — Infrastructure
- **DataService** — connects to DataStore, prepares session locking.
- **EventBus** — creates the signal/bindable infrastructure.
- **StateReplicator** — initializes the dirty set and flush timer (does NOT start flushing yet).

### Phase 3 — Core Services
- **TownService** — loads town state from DataService.
- **HeroService** — loads hero roster, initializes FSM, registers tick handler.
- **CombatService** — registers combat resolution; depends on HeroService for hero data.
- **EquipmentAI** — reads Config weights; depends on Items data.
- **EconomyService** — loads shop state; depends on TownService for repair discount.
- **CraftingService** — loads craft queues; depends on TownService for building tiers.

### Phase 4 — Depth Services
- All depth services subscribe to EventBus events.
- They read hero data but don't own it.
- Order within this phase doesn't matter (all are bus subscribers).

### Phase 5 — Simulation
- **SimulationService.start()** — begins the Heartbeat tick loop.
- **SpawnerService.start()** — begins the arrival timer.
- **StateReplicator** starts flushing to clients.

---

## Player Join Flow

```mermaid
sequenceDiagram
    participant Player
    participant DataService
    participant Services
    participant Client
    
    Player->>DataService: PlayerAdded
    DataService->>DataService: Load/create profile (ProfileStore)
    DataService->>Services: Distribute loaded state
    Services->>Services: Initialize town, heroes, economy
    Services->>Client: Initial state snapshot
    Client->>Client: Render town, roster, UI
```

---

## Related Documents

- [ServiceResponsibilities](ServiceResponsibilities.md)
- [FolderResponsibilities](FolderResponsibilities.md)
