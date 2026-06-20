# Data Flow

---

## Gold Flow

```mermaid
graph LR
    subgraph Gold Sources
        MON[Monster Kills]
    end
    
    subgraph Hero Gold
        HERO_GOLD[Hero Gold Balance]
    end
    
    subgraph Gold Sinks
        BUY[Gear Purchases]
        REPAIR[Repair Fees]
        HOSPITAL[Hospital Fees]
    end
    
    subgraph Player Gold
        PLAYER_GOLD[Player Gold Balance]
    end
    
    subgraph Player Expenses
        MAT[Materials]
        BUILD[Building Upgrades]
        RECIPE[Recipe Unlocks]
        RECRUIT[Recruitment]
    end
    
    MON --> HERO_GOLD
    HERO_GOLD --> BUY --> PLAYER_GOLD
    HERO_GOLD --> REPAIR --> PLAYER_GOLD
    HERO_GOLD --> HOSPITAL --> PLAYER_GOLD
    PLAYER_GOLD --> MAT
    PLAYER_GOLD --> BUILD
    PLAYER_GOLD --> RECIPE
    PLAYER_GOLD --> RECRUIT
```

---

## Event Bus Data Flow

```mermaid
graph TD
    subgraph Producers
        CS[CombatService]
        PS[PartyService]
        ES[EconomyService]
        GS[GoalService]
    end
    
    BUS[Event Bus]
    
    subgraph Consumers
        FAME[FameService]
        GOAL[GoalService]
        ELOG[EventLogService]
        MOOD[MoodService]
        REL[RelationshipService]
    end
    
    CS -->|HeroKilledMonster| BUS
    CS -->|HeroDefeated| BUS
    PS -->|BossKilled| BUS
    PS -->|DungeonCleared| BUS
    ES -->|ItemSold| BUS
    GS -->|GoalCompleted| BUS
    
    BUS --> FAME
    BUS --> GOAL
    BUS --> ELOG
    BUS --> MOOD
    BUS --> REL
```

---

## Client/Server Data Flow

```mermaid
graph LR
    subgraph Server
        HERO_S[Hero State]
        ECON_S[Economy State]
        LOG_S[Event Log]
    end
    
    subgraph Replication
        SR[StateReplicator]
        RE[RemoteEvents]
    end
    
    subgraph Client
        UI[UI Renderer]
        INPUT[Player Input]
    end
    
    HERO_S -->|mark dirty| SR
    SR -->|HeroBatchUpdate @ 8Hz| UI
    ECON_S -->|EconomyUpdate| UI
    LOG_S -->|EventLogEntry| UI
    
    INPUT -->|SetItemPrice| RE
    INPUT -->|QueueCraft| RE
    INPUT -->|UpgradeBuilding| RE
    RE -->|validated| Server
```

---

## Persistence Data Flow

```mermaid
graph TD
    subgraph Runtime State
        HEROES[Hero Table]
        TOWN[Town State]
        ECONOMY[Economy State]
        PROGRESS[Progress]
    end
    
    DS[DataService]
    
    subgraph DataStore
        PROFILE[Player Profile]
        LEGACY[Legacy Section - never reset]
    end
    
    HEROES --> DS
    TOWN --> DS
    ECONOMY --> DS
    PROGRESS --> DS
    
    DS -->|UpdateAsync + pcall + retry| PROFILE
    DS -->|Prestige LP + upgrades| LEGACY
    
    DS -->|On Join| Runtime State
    DS -->|Autosave + On Leave + BindToClose| DataStore
```

---

## Related Documents

- [SystemDependencyGraph](SystemDependencyGraph.md)
- [Networking](Networking.md)
- [GameplayFlow](GameplayFlow.md)
