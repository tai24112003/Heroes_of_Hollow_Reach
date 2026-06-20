# Networking Architecture

---

## Client/Server Boundary

```mermaid
graph TB
    subgraph Server - Authoritative
        SIM[Simulation Loop]
        SERVICES[All Game Services]
        DATA[DataService]
    end
    
    subgraph Network Layer
        SR[StateReplicator]
        C2S[Client→Server Remotes]
        S2C[Server→Client Events]
    end
    
    subgraph Client - Display Only
        UI[UI Controller]
        RENDER[Town Renderer]
        INPUT[Input Handler]
    end
    
    SIM --> SR
    SR -->|HeroBatchUpdate @ 8Hz| RENDER
    SERVICES -->|EconomyUpdate| UI
    SERVICES -->|EventLogEntry| UI
    
    INPUT -->|SetItemPrice, QueueCraft, etc.| C2S
    C2S -->|validate + rate-limit| SERVICES
```

---

## Replication Strategy

```mermaid
sequenceDiagram
    participant GS as Game Services
    participant SR as StateReplicator
    participant Client
    
    GS->>SR: mark(heroId) on hp/state/pos change
    Note over SR: Collects dirty set
    
    loop Every 1/REPLICATE_HZ seconds
        SR->>SR: Build batch from dirty heroes
        SR->>Client: HeroBatchUpdate (one event)
        SR->>SR: Clear dirty set
    end
    
    Client->>Client: Interpolate between batches
```

---

## Security Model

| Rule | Implementation |
|---|---|
| Server-authoritative | All simulation runs server-side |
| No trust | Never accept client gold, stats, prices, loot, fame |
| Validate | Type/bounds-check every remote argument |
| Ownership | Verify player owns the resource being modified |
| Rate-limit | Per-player limits on price/craft changes |
| Display only | Client receives read-only state snapshots |

---

## Bandwidth Budget

- Roblox budget: ~50 KB/s per client
- 30 heroes x per-change events = hundreds/sec = over budget
- StateReplicator at 8Hz = 8 batched events/sec = well within budget
- Only changed heroes included; only UI fields sent

---

## Related Documents

- [DataFlow](DataFlow.md)
- [SystemDependencyGraph](SystemDependencyGraph.md)
