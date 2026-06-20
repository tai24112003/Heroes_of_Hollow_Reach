# Simulation Loop

---

## Master Tick Architecture

```mermaid
graph TD
    HB[RunService.Heartbeat] --> ACC[Accumulator += dt]
    ACC --> CHECK{accumulator >= STEP?}
    CHECK -->|Yes| BUCKET[Get current bucket of heroes]
    BUCKET --> TICK[HeroService.tick per hero]
    TICK --> STUCK[HeroService.checkStuck per hero]
    STUCK --> NEXT[Next bucket]
    NEXT --> CHECK
    CHECK -->|No| DONE[Wait for next Heartbeat]
```

---

## Tick Implementation

```lua
local accumulator, STEP, bucket = 0, 1/6, 1
RunService.Heartbeat:Connect(function(dt)
    accumulator += dt
    while accumulator >= STEP do
        accumulator -= STEP
        for _, hero in HeroService.getBucket(bucket) do
            HeroService.tick(hero, STEP)
            HeroService.checkStuck(hero)
        end
        bucket = (bucket % NUM_BUCKETS) + 1
    end
end)
```

---

## Bucketing Strategy

Heroes are divided into NUM_BUCKETS groups. Each tick processes one bucket, distributing load across frames.

```mermaid
graph LR
    subgraph Frame 1
        B1[Bucket 1: Heroes 1-10]
    end
    subgraph Frame 2
        B2[Bucket 2: Heroes 11-20]
    end
    subgraph Frame 3
        B3[Bucket 3: Heroes 21-30]
    end
    subgraph Frame 4
        B1_2[Bucket 1 again: Heroes 1-10]
    end
    
    B1 --> B2 --> B3 --> B1_2
```

---

## System Tick Frequencies

| System | Frequency | Trigger |
|---|---|---|
| Hero AI / combat | High (several Hz) | SimulationService tick |
| Zone re-score | On leaving town only | decideNext() call |
| Economy / goals | Event-driven | EventBus fire |
| Mood & relationships | Very low (5–30s) | Separate slow tick |
| Spawner | Timer (10 min) | SpawnerService timer |
| Persistence | Periodic + on-leave | DataService autosave |
| StateReplicator | REPLICATE_HZ (8) | Independent flush timer |

---

## What Happens in HeroService.tick()

```mermaid
graph TD
    TICK[tick hero] --> STATE{Current state?}
    
    STATE -->|Resting| REST[Recover HP, check if ready]
    REST --> DECIDE{Ready?}
    DECIDE -->|Yes| SHOP[Run Shopping pass]
    SHOP --> ZONE[chooseZone → transition to Travelling]
    DECIDE -->|No| WAIT[Continue resting]
    
    STATE -->|Shopping| BUY[EquipmentAI.wantsToBuy loop]
    BUY --> TRAVEL[transition to Travelling]
    
    STATE -->|Travelling| MOVE[Move toward zone]
    MOVE --> ARRIVE{Arrived?}
    ARRIVE -->|Yes| HUNT_START[transition to Hunting]
    ARRIVE -->|No| CONTINUE[Continue moving]
    
    STATE -->|Hunting| COMBAT[CombatService.resolveStep]
    COMBAT --> WEAR[CombatService.applyWear]
    COMBAT --> HEALTH{HP status?}
    HEALTH -->|Critical| RETREAT[transition to Retreating]
    HEALTH -->|Zero| HOSP[CombatService.hospitalize]
    HEALTH -->|OK| CONTINUE2[Continue hunting]
    
    STATE -->|Retreating| FLEE[Move toward town]
    FLEE --> HOME{In town?}
    HOME -->|Yes| REPAIR[EconomyService.autoRepair]
    REPAIR --> REST2[transition to Resting]
    
    STATE -->|Hospitalized| TIMER{Recovery done?}
    TIMER -->|Yes| REST3[transition to Resting]
    TIMER -->|No| HEAL[Continue recovering]
```

---

## Performance Rules

- No table allocations in the hot tick loop.
- Combat is arithmetic on stats — never spawn parts for offscreen hunting.
- Only render visible heroes (client-side concern).
- Zone Score runs once per departure, not per tick.
- Profile with MicroProfiler to validate.

---

## Related Documents

- [GameplayFlow](GameplayFlow.md)
- [SystemDependencyGraph](SystemDependencyGraph.md)
- [ServiceResponsibilities](ServiceResponsibilities.md)
