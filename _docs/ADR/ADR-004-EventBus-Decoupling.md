# ADR-004: EventBus for Cross-System Decoupling

## Status

**Accepted**

---

## Context

The game has 8 core services (combat, economy, heroes, etc.) and 7 depth services (mood, fame, goals, etc.). When a hero kills a monster, multiple systems need to react: GoalService tracks kill progress, FameService awards fame for rare drops, MoodService boosts mood, EventLogService records the story, RelationshipService notes shared combat. Without decoupling, CombatService would need to directly call all five services — and every new depth system would require editing CombatService. This creates fragile, tightly-coupled code where adding features requires modifying existing, working code.

---

## Decision

Use an in-memory EventBus (built on a Signal library) for all reactive cross-system communication. Services fire events when noteworthy things happen. Other services subscribe to react. The producer never knows who listens.

Key design rules:
- **EVT-01/02:** Use events for notifications, not queries. Queries use direct function calls.
- **EVT-04:** Payloads carry IDs and scalars, not mutable table references (MVP compromise: references allowed, treated as read-only).
- **EVT-05:** Every event has exactly one producer (single-producer ownership).
- **EVT-06:** Every subscriber is pcall-wrapped. One subscriber's error never prevents others from running.
- **EVT-07:** Event chain depth limited to 2. A subscriber may fire at most one event; that event's subscribers may NOT fire further events.

13 documented events with typed payloads:

| Event | Producer | Subscriber Count |
|---|---|---|
| HeroKilledMonster | CombatService | 4 |
| HeroDefeated | CombatService | 3 |
| BossKilled | PartyService | 3 |
| RareDropFound | CombatService | 1 |
| ItemSold | EconomyService | 3 |
| GoalCompleted | GoalService | 3 |
| DungeonCleared | PartyService | 3 |
| GoldEarned | EconomyService | 1 |
| HeroArrived | SpawnerService | 1 |
| ReachedLegendary | HeroService | 1 |
| BuildingUpgraded | TownService | 1 |
| CraftCompleted | CraftingService | 1 |
| PrestigeCompleted | PrestigeService | 1 |

---

## Alternatives Considered

### 1. Direct Service Calls (No EventBus)

CombatService directly calls GoalService, FameService, MoodService, etc. when a kill happens.

**Rejected because:** This violates DEP-03 (Core services may not require Depth services). It makes every depth system a hard dependency of core services. Adding GoalService means editing CombatService, EconomyService, and SpawnerService. Removing GoalService means editing them again. The core loop can't run without depth services. Testing CombatService requires mocking 5 depth services.

### 2. External Message Queue (Roblox MessagingService)

Use Roblox's cross-server MessagingService for event dispatch.

**Rejected because:** MessagingService is designed for cross-server communication, not intra-server events. It has rate limits (150 messages/min), latency (~100ms), and payload size limits (1 KB). In-game events fire hundreds of times per minute with zero latency tolerance. This is the wrong tool for the job.

### 3. Observer Pattern (Services Register Callbacks Directly)

CombatService exposes `onKill(callback)`. Other services register directly.

**Rejected because:** This is essentially an EventBus but distributed across every producer. It doesn't centralize the event catalog, makes the subscription model harder to audit, and requires every producer to implement its own pcall wrapping and subscriber management. A centralized EventBus is cleaner.

---

## Consequences

**Advantages:**
- Adding a new depth service requires zero changes to core services.
- Depth services are purely additive — removing one (commenting out its init) doesn't break anything.
- Event catalog provides a complete picture of inter-service communication in one document.
- Subscriber error isolation prevents cascade failures.

**Trade-offs:**
- Events are fire-and-forget. The producer cannot know if a subscriber failed or what effect it had.
- Debugging event-driven code is harder — you must trace from producer → EventBus → subscriber, not just follow function calls.
- Synchronous dispatch means all subscribers run before `fire()` returns, adding latency to the producer's code path.

**Limitations:**
- Events cannot carry return values. Queries require direct API calls.
- Event chain depth of 2 limits complex reactive chains.
- MVP compromise: passing hero table references in payloads creates a mutation risk that subscribers must discipline themselves to avoid.

**Future risks:**
- If the event catalog grows beyond 25 events, the centralized catalog becomes unwieldy.
- Subscribers that fire events (depth 2 chains) can create subtle ordering dependencies.

---

## Impact

**Affected services:** All 17 services. Core services (L4) fire events. Depth services (L5) subscribe.

**Affected data:** Event payloads define the data contract between producers and consumers.

**Affected APIs:** `_docs/API/EventBus.md` — complete event catalog with typed payloads.

**Affected documentation:** `_docs/Standards/ArchitectureRules.md` — EVT-01 through EVT-07, ARCH-05, DEP-03.

**Affected milestones:** M1 (EventBus infrastructure), M2 (core events fire), M3 (depth services subscribe), M4 (party/prestige events).

---

## Future Reconsideration

Revisit if:
- Event chain depth of 2 proves insufficient for a legitimate multi-step reaction.
- Synchronous dispatch creates measurable tick-loop latency with 6+ subscribers on HeroKilledMonster.
- The project needs cross-server events (then use MessagingService alongside the in-memory bus).
- Post-MVP payload safety: migrate from table references to ID-based payloads once performance impact is measured.

---

## References

- `_docs/Standards/ArchitectureRules.md` — ARCH-05, EVT-01 through EVT-07, DEP-03
- `_docs/API/EventBus.md` — Complete event catalog, 13 events
- `_docs/Architecture/DataFlow.md` — EventBus Data Flow diagram
- `_docs/Audit/ArchitectureRiskAssessment.md` — RISK-C2 (undocumented events, now resolved)
