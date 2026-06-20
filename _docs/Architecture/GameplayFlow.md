# Gameplay Flow

---

## Complete Hero Lifecycle

```mermaid
stateDiagram-v2
    [*] --> Spawning: SpawnerService.tryArrival()
    Spawning --> Resting: Hero enters town
    
    Resting --> Shopping: HP recovered + has gold
    Shopping --> Travelling: Purchases complete
    Travelling --> Hunting: Arrived at zone
    
    Hunting --> Retreating: HP < RETREAT_PCT
    Hunting --> Hospitalized: HP = 0
    
    Retreating --> Resting: Reached town (auto-repair)
    Hospitalized --> Resting: Recovery timer expires
    
    Resting --> Shopping: decideNext() → has needs
    Resting --> Travelling: decideNext() → no needs, ready to hunt
    
    note right of Hunting
        CombatService.resolveStep()
        CombatService.applyWear()
        EventBus fires on kills
    end note
    
    note right of Shopping
        EquipmentAI.wantsToBuy()
        Value Ratio check
        Need Score check
    end note
    
    note right of Travelling
        HeroService.chooseZone()
        Zone Score algorithm
    end note
```

---

## Economic Flywheel

```mermaid
graph LR
    CRAFT[Player Crafts Gear] --> SHOP[Heroes Buy]
    SHOP --> HUNT[Heroes Hunt]
    HUNT --> RETURN[Heroes Return Richer]
    RETURN --> REINVEST[Player Reinvests]
    REINVEST --> CRAFT
    
    SHOP -->|gold| PLAYER[Player Income]
    HUNT -->|gold + loot| HERO[Hero Wealth]
    RETURN -->|repair fees| PLAYER
```

---

## Player Decision Flow

```mermaid
graph TD
    OBS[Observe: Event log, stats, demand] --> CRAFT2[Craft: Choose recipes, queue]
    CRAFT2 --> PRICE[Price: Set within fair-price band]
    PRICE --> INVEST[Invest: Upgrade buildings, unlock recipes]
    INVEST --> INFLUENCE[Influence: Assign zones, gift gear, mood facilities]
    INFLUENCE --> OBS
```

---

## Related Documents

- [SimulationLoop](SimulationLoop.md)
- [DataFlow](DataFlow.md)
- [SystemDependencyGraph](SystemDependencyGraph.md)
