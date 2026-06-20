# Architecture Decision Records — Index

> Chronological index of all ADRs for Heroes of Hollow Reach.

---

## Chronological Order

| # | Title | Status | Category | Date |
|---|---|---|---|---|
| [ADR-001](ADR-001-Server-Authoritative.md) | Server-Authoritative Architecture | Accepted | Security / Authority | Pre-Sprint |
| [ADR-002](ADR-002-Layered-Architecture.md) | 8-Layer Service Architecture | Accepted | Structure / Dependencies | Pre-Sprint |
| [ADR-003](ADR-003-Data-Ownership.md) | Single-Writer Data Ownership | Accepted | Data Integrity | Pre-Sprint |
| [ADR-004](ADR-004-EventBus-Decoupling.md) | EventBus for Cross-System Decoupling | Accepted | Communication | Pre-Sprint |
| [ADR-005](ADR-005-Simulation-Tick.md) | Bucketed Simulation Tick Architecture | Accepted | Performance / Simulation | Pre-Sprint |
| [ADR-006](ADR-006-Hero-FSM.md) | 6-State Hero Finite State Machine | Accepted | Gameplay / AI | Pre-Sprint |
| [ADR-007](ADR-007-Defensive-Persistence.md) | Defensive Persistence with ProfileStore | Accepted | Persistence / Reliability | Pre-Sprint |
| [ADR-008](ADR-008-Batched-Replication.md) | Batched State Replication | Accepted | Networking / Performance | Pre-Sprint |
| [ADR-009](ADR-009-Config-Driven-Design.md) | Config-Driven Design with Client/Server Split | Accepted | Configuration / Security | Pre-Sprint |
| [ADR-010](ADR-010-Dependency-Rules.md) | Strict Dependency Rules | Accepted | Dependencies / Initialization | Pre-Sprint |
| [ADR-011](ADR-011-Per-Player-Isolation.md) | Per-Player Town Isolation | Accepted | Architecture / Multiplayer | Pre-Sprint |
| [ADR-012](ADR-012-Plain-Tables-Over-OOP.md) | Plain Tables Over OOP for Game Data | Accepted | Data Model | Pre-Sprint |
| [ADR-013](ADR-013-Core-Depth-Split.md) | Core/Depth Service Split | Accepted | Architecture / Modularity | Pre-Sprint |
| [ADR-014](ADR-014-RemoteEvent-Only-Networking.md) | RemoteEvent-Only Networking | Accepted | Networking / Security | Pre-Sprint |
| [ADR-015](ADR-015-Strict-Typing.md) | Strict Luau Typing | Accepted | Code Quality / Tooling | Pre-Sprint |

---

## By Category

### Security & Authority
- [ADR-001](ADR-001-Server-Authoritative.md) — Server-Authoritative Architecture
- [ADR-009](ADR-009-Config-Driven-Design.md) — Config-Driven Design (client/server split for security)
- [ADR-014](ADR-014-RemoteEvent-Only-Networking.md) — RemoteEvent-Only Networking (DoS prevention)

### Architecture & Structure
- [ADR-002](ADR-002-Layered-Architecture.md) — 8-Layer Service Architecture
- [ADR-010](ADR-010-Dependency-Rules.md) — Strict Dependency Rules
- [ADR-011](ADR-011-Per-Player-Isolation.md) — Per-Player Town Isolation
- [ADR-013](ADR-013-Core-Depth-Split.md) — Core/Depth Service Split

### Data & Persistence
- [ADR-003](ADR-003-Data-Ownership.md) — Single-Writer Data Ownership
- [ADR-007](ADR-007-Defensive-Persistence.md) — Defensive Persistence with ProfileStore
- [ADR-012](ADR-012-Plain-Tables-Over-OOP.md) — Plain Tables Over OOP

### Communication & Networking
- [ADR-004](ADR-004-EventBus-Decoupling.md) — EventBus for Cross-System Decoupling
- [ADR-008](ADR-008-Batched-Replication.md) — Batched State Replication
- [ADR-014](ADR-014-RemoteEvent-Only-Networking.md) — RemoteEvent-Only Networking

### Performance & Simulation
- [ADR-005](ADR-005-Simulation-Tick.md) — Bucketed Simulation Tick Architecture
- [ADR-008](ADR-008-Batched-Replication.md) — Batched State Replication

### Gameplay & AI
- [ADR-006](ADR-006-Hero-FSM.md) — 6-State Hero Finite State Machine

### Code Quality
- [ADR-015](ADR-015-Strict-Typing.md) — Strict Luau Typing

---

## Related Systems

| ADR | Primary Systems Affected |
|---|---|
| ADR-001 | All services, all remotes, client layer |
| ADR-002 | All modules (layer assignment), initialization order |
| ADR-003 | All services (ownership table), DataService (persistence delegation) |
| ADR-004 | EventBus, all depth services (subscribers), core services (producers) |
| ADR-005 | SimulationService, HeroService, CombatService |
| ADR-006 | HeroService (FSM), CombatService (hunting/hospitalize), EquipmentAI (shopping) |
| ADR-007 | DataService, all services (init/save/cleanup lifecycle) |
| ADR-008 | StateReplicator, HeroService (mark), TownRenderer (client consumer) |
| ADR-009 | Config.lua, ServerConfig.lua, all services (read config) |
| ADR-010 | All modules (require rules), Init.lua (phase ordering) |
| ADR-011 | All services (per-player state keying), SimulationService (per-player iteration) |
| ADR-012 | Types.lua (type definitions), DataService (serialization), HeroService |
| ADR-013 | 8 core services (L4), 7 depth services (L5), EventBus (bridge) |
| ADR-014 | StateReplicator, RemoteEvent handlers, client controllers |
| ADR-015 | All `.lua` files, Types.lua, all API contracts |

---

## Dependencies Between ADRs

| ADR | Depends On | Enables |
|---|---|---|
| ADR-001 | — | ADR-008 (server pushes state), ADR-014 (server validates) |
| ADR-002 | — | ADR-010 (rules enforce layers), ADR-013 (L4/L5 split) |
| ADR-003 | ADR-002 (layers define ownership scope) | ADR-007 (persistence delegation) |
| ADR-004 | ADR-002 (layer separation), ADR-013 (core/depth split) | ADR-013 (depth services are reactive) |
| ADR-005 | ADR-006 (FSM is what gets ticked) | — |
| ADR-006 | ADR-012 (heroes are plain tables) | ADR-005 (FSM is ticked by simulation) |
| ADR-007 | ADR-003 (DataService owns persistence), ADR-012 (plain tables serialize) | — |
| ADR-008 | ADR-001 (server pushes), ADR-005 (tick produces dirty heroes) | — |
| ADR-009 | — | ADR-001 (server-only config for security) |
| ADR-010 | ADR-002 (layers define allowed deps) | ADR-004 (EventBus breaks forbidden deps) |
| ADR-011 | — | ADR-003 (per-player ownership), ADR-008 (per-player replication) |
| ADR-012 | — | ADR-006 (FSM on plain data), ADR-007 (serialization) |
| ADR-013 | ADR-002 (L4/L5 distinction), ADR-004 (EventBus for communication) | — |
| ADR-014 | ADR-001 (server authority), ADR-008 (batched replication) | — |
| ADR-015 | — | ADR-012 (typed plain tables) |

---

## Recommended Reading Order

### For Understanding the Architecture (Top-Down)
1. **ADR-001** — Server-Authoritative (the security foundation)
2. **ADR-002** — 8-Layer Architecture (the structural foundation)
3. **ADR-011** — Per-Player Isolation (the multiplayer model)
4. **ADR-012** — Plain Tables Over OOP (the data model)
5. **ADR-003** — Data Ownership (who writes what)
6. **ADR-010** — Dependency Rules (how modules relate)
7. **ADR-013** — Core/Depth Split (why layers 4 and 5 exist)
8. **ADR-004** — EventBus (how systems communicate)

### For Understanding a Specific System
- **Simulation:** ADR-005, ADR-006
- **Persistence:** ADR-007, ADR-003
- **Networking:** ADR-008, ADR-014, ADR-001
- **Configuration:** ADR-009
- **Code Quality:** ADR-015
