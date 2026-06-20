# ADR-003: Single-Writer Data Ownership

## Status

**Accepted**

---

## Context

The game has 17 services and dozens of mutable data fields (hero HP, gold, mood, fame, state, equipment, relationships, goals). When multiple services can write to the same field — for example, both CombatService and HeroService setting `hero.state` — bugs become invisible: you can't grep for the mutation source, you can't add validation in one place, and you can't tell which service corrupted a value. This ambiguity is the root cause of the most expensive bugs in game development: data corruption, save loss, desync, and exploit vulnerabilities.

---

## Decision

Every piece of mutable runtime data has exactly one owning service. The owner is the only module that may create, modify, delete, persist, and replicate that data. Non-owners access data exclusively through the owner's public API.

Key ownership assignments:

| Data | Owner | May Read |
|---|---|---|
| Hero table, state transitions, stats | HeroService | CombatService, EquipmentAI, all depth services |
| Hero gold, player gold, shop stock | EconomyService | EquipmentAI, TownService |
| Hero mood | MoodService | HeroService, EquipmentAI |
| Hero fame | FameService | SpawnerService |
| Hero goals | GoalService | — |
| Hero relationships | RelationshipService | PartyService |
| Building state, town level | TownService | EconomyService, CraftingService |
| Profile data, session locks | DataService | All services (via lifecycle) |
| Dirty sets, RemoteEvent firing | StateReplicator | — |

Rules enforcing this:
- **OWN-01 (Single Writer):** Only the owning service mutates its data.
- **OWN-02 (Read Permissions):** Non-owners read via public API, never via internal state access.
- **OWN-03 (Persistence Delegation):** Services do not call DataStoreService; DataService calls each service's `.save()`.

---

## Alternatives Considered

### 1. Shared Mutable State (Any Service Can Write)

All services access a shared hero table and write whatever fields they need.

**Rejected because:** With 17 services and 20+ hero fields, shared mutability creates an NxM matrix of possible mutation sources. A corrupted `hero.mood` could come from any service. Debugging requires reading every service file. Validation must be duplicated everywhere. This model doesn't scale past 3 services.

### 2. Immutable Data with Event-Sourced Updates

All state changes are events. Services emit events; a reducer applies them to produce new state. No service directly mutates data.

**Rejected because:** Event sourcing is powerful but adds significant complexity for a game at this scale. Roblox Luau has no immutable data structures, so enforcement would be convention-only. The overhead of creating event objects for every HP change in a tick loop creates GC pressure. The single-writer model provides comparable safety with simpler implementation.

### 3. Data Access Objects (DAOs)

Wrap each data type in an access object that controls reads and writes.

**Rejected because:** ARCH-03 (Composition Over Inheritance) explicitly rejects metatable-based abstractions for game data. DAOs add indirection and allocation overhead. The project already bans metatables for hero/item data. Typed Luau + public API contracts achieve similar safety without runtime cost.

---

## Consequences

**Advantages:**
- One place to set breakpoints, add validation, and audit mutations.
- Data corruption is traceable to one service.
- Ownership table is greppable — any `hero.state =` outside HeroService is a violation.
- Persistence is centralized through DataService.

**Trade-offs:**
- Cross-service operations require API calls through owners. CombatService cannot set `hero.state = "Hospitalized"` directly — it must call `HeroService.transition(hero, "Hospitalized")`.
- This adds function call overhead for operations that could be a single field write.
- Some ownership boundaries feel arbitrary (e.g., CombatService adds gold directly to `hero.gold` because it's the combat reward — documented as a critical exception).

**Limitations:**
- Ownership rules are enforced by code review and convention, not by the type system. A careless edit can violate ownership without a compile error.
- Complex transactions that span multiple owners (e.g., prestige reset) require careful orchestration through DataService.

**Future risks:**
- If a new system needs to modify data owned by multiple services, the ownership table must be updated — this is a design discussion, not just a code change.

---

## Impact

**Affected services:** All 17 services. Each has a documented "Owns" and "May Read" section in its API contract.

**Affected data:** Every mutable field in the Hero, Town, Economy, and Profile schemas.

**Affected APIs:** `_docs/API/*.md` — every contract specifies ownership under "Data Ownership."

**Affected documentation:** `_docs/Standards/ArchitectureRules.md` Section 7 (Ownership Table), OWN-01 through OWN-03.

**Affected milestones:** All milestones. Ownership violations (V-1 through V-5 in API/CrossValidation) must be resolved before implementing the affected services.

---

## Future Reconsideration

Revisit if:
- A new domain requires shared writes from multiple services that can't be mediated through one owner.
- Performance profiling shows that public API calls for ownership enforcement create measurable tick-loop overhead.
- The project adopts an ECS framework that replaces service-based ownership with component-based ownership.

---

## References

- `_docs/Standards/ArchitectureRules.md` — ARCH-06, ARCH-07, OWN-01 through OWN-03, Section 7 (Ownership Table)
- `_docs/Architecture/ServiceResponsibilities.md` — 6 ownership rules
- `_docs/API/CrossValidation.md` — V-1 through V-5 (ownership violations)
- `_docs/Audit/ArchitectureRiskAssessment.md` — RISK-H2 (hospitalize ownership violation)
