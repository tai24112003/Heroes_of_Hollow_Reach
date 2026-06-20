# ADR-013: Core/Depth Service Split

## Status

**Accepted**

---

## Context

The game has two categories of server systems: those needed for the basic gameplay loop (spawn heroes, buy gear, hunt monsters, earn gold) and those that add emergent depth (mood, fame, goals, relationships, prestige). The GDD scoping document explicitly separates "Stage 0" (core loop works, no depth) from later stages. The development plan has Sprint 01 shipping the core loop and Sprint 02 adding depth. If depth services are entangled with core services, Sprint 01 can't ship without implementing mood, fame, goals, and relationships — all of which are lower priority and less specified.

---

## Decision

Split server services into two architectural layers:

**Layer 4 — Core Services:** Systems required for the basic gameplay loop to function.
- SimulationService, HeroService, SpawnerService, CombatService, EquipmentAI, EconomyService, CraftingService, TownService

**Layer 5 — Depth Services:** Systems that add emergent depth but are not required for the loop.
- MoodService, RelationshipService, FameService, GoalService, EventLogService, PartyService, PrestigeService

**Enforcement rule (DEP-03):** No module in Layer 4 may `require()` any module in Layer 5. Core services communicate to depth services exclusively by firing EventBus events. Depth services subscribe to those events — they are reactive, not called.

**Consequence:** Removing any depth service requires only commenting out its `.init()` call. The core loop continues unaffected.

---

## Alternatives Considered

### 1. Single Service Layer (All Services Are Peers)

All services live in one layer with no formal distinction between core and depth.

**Rejected because:** Without a separation, CombatService might `require(MoodService)` directly. Then Sprint 01 can't ship without MoodService. Adding GoalService requires editing CombatService. Every new depth feature becomes a blocker for the core loop. The incremental development model (ship core first, add depth later) becomes impossible.

### 2. Plugin Architecture (Depth Services as Hot-Loadable Plugins)

Depth services are dynamically loaded plugins that register themselves at runtime.

**Rejected because:** Roblox Luau doesn't support dynamic module loading — all modules are resolved at require-time. A plugin architecture would require a custom loader, runtime registration, and dynamic dispatch — significant infrastructure for a project that can achieve the same goal with a simple layer rule and EventBus subscriptions.

### 3. Feature Flags (Compile-Time Exclusion)

Use `if` checks around depth service calls instead of architectural separation.

**Rejected because:** Feature flags scattered through core services are a maintenance burden. Every core service would have `if MOOD_ENABLED then ...` guards. When depth is always enabled (post-Sprint 02), these guards become dead code. The EventBus subscription model achieves "no-op when disabled" without any flag checks — if MoodService isn't init'd, nobody subscribes to HeroDefeated for mood changes, and nothing breaks.

---

## Consequences

**Advantages:**
- Sprint 01 can ship with just core services. No mood, goals, or fame needed.
- Adding a new depth system requires zero changes to existing core services.
- Depth services are testable in isolation — they only read core state and react to events.
- Removing a broken depth service is a one-line change (comment out its init call).

**Trade-offs:**
- Core services cannot benefit from depth data without indirection. CombatService can't check mood directly — it fires HeroDefeated, and MoodService reacts asynchronously.
- Some logical groupings feel forced. PartyService is L5 (Depth) because parties are post-MVP, but it calls CombatService (L4) for dungeon combat — reading downward is allowed.
- EventBus adds a layer of indirection that makes tracing "what happens after a kill" require consulting the event catalog instead of following function calls.

**Limitations:**
- The classification is fixed at design time. If a depth service becomes critical to the core loop later (e.g., mood becomes a core mechanic), it must be promoted to L4 — which may require restructuring its dependencies.

**Future risks:**
- If depth services need to communicate with each other (GoalService → MoodService), they'd need EventBus chains (depth 2 limit applies). Cross-depth communication is not currently needed but could become complex.

---

## Impact

**Affected services:** 8 core services (L4), 7 depth services (L5).

**Affected data:** Depth services read core data via public APIs. They own their domain data (mood, fame, goals, relationships).

**Affected APIs:** All depth service API contracts specify Layer 5 and their EventBus subscriptions.

**Affected documentation:** `_docs/Standards/ArchitectureRules.md` — DEP-03, Layer 4 and Layer 5 definitions. `_docs/Engineering/MilestoneBreakdown.md` — M2 (Core), M3 (Depth).

**Affected milestones:** M2 (Core Loop — L4 only), M3 (Depth — L5), M4 (Advanced depth — PartyService, PrestigeService).

---

## Future Reconsideration

Revisit if:
- A depth system becomes essential to the core loop and needs promotion to L4.
- Cross-depth communication requirements exceed the EventBus depth-2 limit.
- The number of depth services exceeds 10 and sub-layers within L5 are needed.

---

## References

- `_docs/Standards/ArchitectureRules.md` — DEP-03, Layer 4 (Core), Layer 5 (Depth)
- `_docs/Architecture/ServiceResponsibilities.md` — Core vs. Depth service tables
- `_docs/Architecture/SystemDependencyGraph.md` — EventBus connection pattern
- `_docs/Engineering/MilestoneBreakdown.md` — M2 (Core), M3 (Depth)
- `_docs/Engineering/FeatureImplementationOrder.md` — Phase 2 (Core), Phase 3 (Depth)
