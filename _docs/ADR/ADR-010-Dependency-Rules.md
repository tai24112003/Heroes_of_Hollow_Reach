# ADR-010: Strict Dependency Rules

## Status

**Accepted**

---

## Context

Luau's `require()` is synchronous and caches by identity. A circular require returns a partially-constructed module table, leading to `nil` function references that crash at runtime with no useful stack trace. The project has 30+ modules across 8 layers — without explicit dependency rules, circular requires and initialization-order bugs are inevitable. The project also needs deterministic startup (services initialize in dependency order) and auditable dependency graphs (you can see what each module depends on by reading its require list).

---

## Decision

Eight dependency rules govern all inter-module relationships:

1. **DEP-01 (Downward-Only):** A module may only `require()` modules in the same or lower layer. Never upward.
2. **DEP-02 (No Circular):** If A requires B, B may not require A — directly or transitively. Break circles with EventBus, lower-layer extraction, or dependency injection.
3. **DEP-03 (Core ≠ Depth):** Layer 4 (Core) may never `require()` Layer 5 (Depth). Core communicates to depth exclusively through EventBus.
4. **DEP-04 (Server ≠ Client):** Server modules may never `require()` client modules. Communication crosses the boundary only via RemoteEvents.
5. **DEP-05 (Dependency Injection):** Services dependent on external APIs (DataStoreService, MarketplaceService) accept injected providers for testing.
6. **DEP-06 (No Service Locator):** No global `Services` table. Explicit `require()` at the top of each file.
7. **DEP-07 (Third-Party Policy):** Only ProfileStore, Signal, and Promise are approved. Others require explicit approval.
8. **DEP-08 (Initialization Order):** 5-phase sequence. A service's `.init()` may only call services from earlier phases.

**Initialization phases:**
1. Data: Types, Config, Data modules (pure `require()`)
2. Infrastructure: DataService, EventBus, StateReplicator
3. Core Services: TownService → HeroService → CombatService → EconomyService → CraftingService → SpawnerService
4. Depth Services: All (order within phase doesn't matter)
5. Simulation: SimulationService.start(), SpawnerService.start(), StateReplicator flushing

---

## Alternatives Considered

### 1. No Formal Dependency Rules (Convention Only)

Trust developers to avoid bad dependencies. Fix issues when they arise.

**Rejected because:** Circular dependencies in Luau are silent at load time and crash at call time — the error is `attempt to call a nil value` with no indication that a circular require caused it. With 30+ modules and AI assistants contributing, convention alone is insufficient. One bad `require()` can break the entire server.

### 2. Runtime Dependency Resolution (Lazy Loading)

Use a service locator that lazily `require()`s modules on first access, avoiding load-time circular dependencies.

**Rejected because:** This hides dependencies — you can't see what a module needs by reading its require list. Lazy loading defers errors to runtime instead of preventing them at design time. It also makes initialization order non-deterministic. DEP-06 explicitly forbids this pattern.

### 3. Strict Compile-Time Enforcement

Use a Luau linter or custom tool to statically verify the dependency graph.

**Rejected because:** No such tool exists for Roblox Luau as of the current toolchain. The rules are enforced by code review, grep-based auditing, and the documented layer hierarchy. Static enforcement can be added later if a suitable linter is developed.

---

## Consequences

**Advantages:**
- Dependencies are explicit and greppable (search for `require()` in any file).
- Initialization order is deterministic — no "is X ready yet?" bugs.
- Circular dependencies are prevented by design, not debugged after the fact.
- DEP-03 guarantees the core loop works without depth services.
- Dependency injection enables testing without mocking Roblox APIs.

**Trade-offs:**
- Strict layering forces indirect communication patterns (EventBus instead of direct calls).
- Third-party library approval adds friction to adopting new tools.
- Phase 3 initialization order within core services creates fragility — changing TownService's dependencies could require reordering Phase 3.

**Limitations:**
- Enforcement is manual (code review). A PR with a DEP-03 violation will pass Luau type checking but fail architecture review.
- 5 known violations exist in the current TDD documentation (V-1 through V-5). These must be resolved before implementation.

**Future risks:**
- If Phase 3 grows beyond 8 services, manual ordering becomes error-prone. An automated topological sort could help.
- The managed circular dependency between HeroService and CombatService (both L4, call each other at runtime but not at require-time) is acceptable but requires ongoing vigilance.

---

## Impact

**Affected services:** All 17 services have assigned layers, phases, and dependency constraints.

**Affected data:** Types (L0) define the shared contract. Config (L1) is the shared configuration.

**Affected APIs:** Every API contract header specifies layer and init phase.

**Affected documentation:** `_docs/Standards/ArchitectureRules.md` — DEP-01 through DEP-08. `_docs/Engineering/DependencyGraph.md` — 36-step order. `_docs/Engineering/InitializationOrder.md` — 5-phase sequence.

**Affected milestones:** All. M1 establishes L0–L3 + L6 infrastructure. Each subsequent milestone adds services in layer order.

---

## Future Reconsideration

Revisit if:
- A Luau linter that validates layer dependencies statically becomes available.
- The initialization sequence needs to become dynamic (runtime topological sort).
- New cross-cutting concerns (logging, analytics) require a dependency pattern outside the current model.

---

## References

- `_docs/Standards/ArchitectureRules.md` — DEP-01 through DEP-08
- `_docs/Architecture/InitializationOrder.md` — 5-phase boot sequence
- `_docs/Engineering/DependencyGraph.md` — Complete dependency chain, 36-step order, forbidden dependencies
- `_docs/API/CrossValidation.md` — V-1 through V-5 (known violations)
- `_docs/Audit/ArchitectureRiskAssessment.md` — RISK-H1 (circular dependencies)
