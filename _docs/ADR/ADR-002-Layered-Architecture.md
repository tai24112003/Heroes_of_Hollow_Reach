# ADR-002: 8-Layer Service Architecture

## Status

**Accepted**

---

## Context

The game has 17+ server modules, shared data, utilities, and a client layer. Without a clear architectural hierarchy, dependencies become tangled: a utility calls a service, a service calls the client, data modules import config that imports types that imports a service. In Luau, circular `require()` calls cause infinite loops or return `nil` for partially-loaded modules — a class of bugs that crashes at runtime with no useful stack trace. The project needs a dependency model that prevents these failures structurally, not just by convention.

---

## Decision

Organize all code into 8 layers (L0–L7). Dependencies flow strictly downward — a module in Layer N may only `require()` modules in Layer N or lower. No upward requires. No exceptions.

| Layer | Name | Contents | May Depend On |
|---|---|---|---|
| L0 | Types & Constants | `Types.lua`, `Enums.lua` | Nothing |
| L1 | Configuration | `Config.lua`, `ServerConfig.lua` | L0 |
| L2 | Utility | Signal, Promise, MathUtil, EquipmentAI | L0–L1 |
| L3 | Static Data | Items, Zones, Monsters, Classes, Traits, Goals | L0–L1 |
| L4 | Core Services | HeroService, CombatService, EconomyService, TownService, SimulationService, SpawnerService, CraftingService | L0–L3, other L4 |
| L5 | Depth Services | MoodService, FameService, GoalService, RelationshipService, EventLogService, PartyService, PrestigeService | L0–L4 |
| L6 | Infrastructure | DataService, StateReplicator, MonetizationService, EventBus | L0–L3, reads L4–L5 for lifecycle |
| L7 | Client | UIController, TownRenderer, Screens | L0–L2 via Shared; receives server data via remotes only |

---

## Alternatives Considered

### 1. Flat Module Structure (No Layers)

All modules live in one folder. Dependencies are managed by convention ("don't import X from Y").

**Rejected because:** Convention-based dependency management degrades immediately when multiple developers or AI assistants contribute. Without structural enforcement, circular dependencies accumulate until something crashes. The project has 30+ modules — a flat structure is ungovernable at this scale.

### 2. 3-Layer Architecture (Data / Logic / Presentation)

Standard MVC or similar.

**Rejected because:** 3 layers is too coarse for this project. CombatService and MoodService have fundamentally different dependency requirements — combat is core loop, mood is additive depth. Treating them as peers in a single "Logic" layer means no way to enforce the critical rule that core services must not depend on depth services (DEP-03). The 8-layer model separates these concerns.

### 3. Entity-Component-System (ECS)

Use an ECS framework with components and systems instead of services.

**Rejected because:** Roblox Luau has no standard ECS framework. The game has tens to low hundreds of entities (heroes) with a fixed schema — ECS pays off at thousands of entities with dynamic component sets. A flat table with 20 fields is faster to iterate and trivial to serialize. The service model maps naturally to the game's domain (CombatService, EconomyService).

---

## Consequences

**Advantages:**
- Dependency violations are detectable by static analysis (grep for upward `require()` paths).
- Layer boundaries create natural test isolation boundaries.
- New developers understand the architecture by reading the layer hierarchy.
- The layer model maps directly to the initialization phase order (L0 loads first, L7 last).

**Trade-offs:**
- Strict layering occasionally forces indirection. L4 services cannot directly call L5 services even when a direct call would be simpler — they must fire an EventBus event instead.
- EquipmentAI is architecturally L2 but lives in the Services folder (L4 physical location). This exception is documented but adds cognitive overhead.
- L6 (Infrastructure) depends on L4–L5 for lifecycle calls, which is technically an upward dependency. This is accepted because the calls are lifecycle-only (init/save/cleanup), not gameplay.

**Limitations:**
- Adding a new layer requires updating the layer hierarchy, initialization order, and folder structure.
- Cross-cutting concerns (logging, error handling) don't fit cleanly into any layer.

**Future risks:**
- If the layer count grows beyond 8, the model becomes as complex as the problem it's solving.
- Performance-critical modules that need to bypass layers (direct shared memory) would violate the model.

---

## Impact

**Affected services:** All 17 services are assigned a layer. Layer assignment determines initialization order, allowed dependencies, and folder location.

**Affected data:** Data modules (L3) are frozen at load time. Types (L0) define the contract between all layers.

**Affected APIs:** Every API contract specifies its layer in the header.

**Affected documentation:** `_docs/Standards/ArchitectureRules.md` Section 2 (Layered Architecture), `_docs/Architecture/FolderResponsibilities.md`, `_docs/Engineering/DependencyGraph.md`.

**Affected milestones:** M1 creates L0–L3 + L6 infrastructure. M2 creates L4. M3 creates L5. M5 creates L7.

---

## Future Reconsideration

Revisit if:
- The codebase exceeds 50 modules and the current 8 layers can't accommodate new domains.
- A mature Roblox ECS framework emerges that handles serialization and DataStore integration natively.
- Performance profiling shows that layer indirection (EventBus instead of direct calls) creates measurable overhead.

---

## References

- `_docs/Standards/ArchitectureRules.md` — Section 2 (all layer definitions), DEP-01 through DEP-08
- `_docs/Architecture/SystemDependencyGraph.md` — Layer Hierarchy diagram
- `_docs/Architecture/FolderResponsibilities.md` — Physical folder structure
- `_docs/Engineering/DependencyGraph.md` — 36-step implementation order
- `_docs/Engineering/InitializationOrder.md` — 5-phase init sequence
