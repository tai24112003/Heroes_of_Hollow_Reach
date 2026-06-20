# System Dependency Graph

---

## Service Dependencies

```mermaid
graph TD
    SIM[SimulationService] --> HERO[HeroService]
    SIM --> COMBAT[CombatService]
    
    HERO --> ZONE[Zone Selection AI]
    HERO --> EQUIP[EquipmentAI]
    HERO --> SPAWN[SpawnerService]
    
    COMBAT --> HERO
    COMBAT --> ECON[EconomyService]
    
    EQUIP --> ECON
    EQUIP --> HERO
    
    SPAWN --> HERO
    SPAWN --> FAME[FameService]
    SPAWN --> GOAL[GoalService]
    
    PARTY[PartyService] --> HERO
    PARTY --> COMBAT
    PARTY --> FAME
    
    FAME --> HERO
    GOAL --> HERO
    
    MOOD[MoodService] --> HERO
    REL[RelationshipService] --> HERO
    
    PRESTIGE[PrestigeService] --> DATA[DataService]
    PRESTIGE --> HERO
    PRESTIGE --> ECON
    
    TOWN[TownService] --> ECON
    CRAFT[CraftingService] --> TOWN
    CRAFT --> ECON
    
    ELOG[EventLogService] --> DATA
    
    NET[StateReplicator] --> HERO
    
    subgraph EventBus
        BUS[Event Bus]
    end
    
    COMBAT -.->|fires| BUS
    PARTY -.->|fires| BUS
    ECON -.->|fires| BUS
    GOAL -.->|fires| BUS
    
    BUS -.->|subscribes| FAME
    BUS -.->|subscribes| GOAL
    BUS -.->|subscribes| ELOG
    BUS -.->|subscribes| MOOD
    BUS -.->|subscribes| REL
```

---

## Dependency Rules

1. **No circular dependencies** — services communicate reactively through the EventBus.
2. **Combat fires events, never calls depth services directly.**
3. **EquipmentAI reads hero data and Config — never modifies state outside the buy transaction.**
4. **DataService is the sole owner of persistence** — no other service touches DataStore.
5. **StateReplicator is the sole owner of client updates** — no service fires RemoteEvents for hero visuals.

---

## Layer Hierarchy

```mermaid
graph TB
    subgraph Client Layer
        UI[UI Controller]
        RENDER[Town Renderer]
    end
    
    subgraph Network Layer
        REMOTE[RemoteEvents]
        REPL[StateReplicator]
    end
    
    subgraph Core Services
        SIM2[SimulationService]
        HERO2[HeroService]
        COMBAT2[CombatService]
        EQUIP2[EquipmentAI]
        ECON2[EconomyService]
    end
    
    subgraph Depth Services
        MOOD2[Mood]
        REL2[Relationships]
        FAME2[Fame]
        GOAL2[Goals]
        PREST2[Prestige]
        ELOG2[EventLog]
    end
    
    subgraph Data Layer
        DATA2[DataService]
        CONFIG[Config.lua]
        SHARED[Shared Data]
    end
    
    Client Layer --> Network Layer
    Network Layer --> Core Services
    Core Services --> Depth Services
    Core Services --> Data Layer
    Depth Services --> Data Layer
```

---

## Related Documents

- [ServiceResponsibilities](ServiceResponsibilities.md)
- [DataFlow](DataFlow.md)
- [SimulationLoop](SimulationLoop.md)
