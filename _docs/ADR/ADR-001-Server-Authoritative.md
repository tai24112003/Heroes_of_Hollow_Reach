# ADR-001: Server-Authoritative Architecture

## Status

**Accepted**

---

## Context

Roblox clients are fully exploitable — any Luau code running in `StarterPlayerScripts` can be read, modified, or replaced by an exploiter. A game where the client computes gameplay outcomes (combat results, gold amounts, equipment scores, purchase decisions) exposes every system to manipulation. A single cheater with client-side authority over gold could collapse the economy for every player on the server. The project needs a security model that makes exploitation impossible for gameplay outcomes, not merely difficult.

---

## Decision

All simulation, economy, combat, hero AI, persistence, and progression run exclusively on the server (`ServerScriptService`). The client renders server-provided state and sends player input (intent). The client never computes gameplay outcomes.

Specifically:
- The server computes all combat damage, loot drops, gold amounts, and XP awards.
- The server runs the Hero FSM, Zone Selection AI, and Equipment AI.
- The server manages all DataStore I/O.
- The client sends only verbs: `SetItemPrice(itemId, price)`, `QueueCraft(recipeId)`, `UpgradeBuilding(buildingId)`.
- The server validates every client request (type, range, ownership, rate).
- The client receives read-only state via `HeroBatchUpdate`, `EconomyUpdate`, `EventLogEntry`.

---

## Alternatives Considered

### 1. Client-Side Simulation with Server Validation

The client runs the simulation locally for responsive visuals, and the server validates key outcomes (gold changes, level-ups, purchases).

**Rejected because:** This creates two simulation implementations that must stay in sync. Desync bugs are extremely difficult to diagnose. The validation layer itself becomes an attack surface — exploiters probe which checks exist and which don't. Maintaining two codebases for a single simulation doubles development and testing cost.

### 2. Hybrid Authority (Client Owns Visuals, Server Owns State)

The client authoritatively controls hero movement and visual position; the server owns combat, gold, and progression.

**Rejected because:** In this game, hero movement IS a gameplay decision — the Zone Selection AI determines where heroes go, and that destination affects rewards and danger. Giving the client authority over movement means exploiters can teleport heroes to high-reward zones. Additionally, the game is a management sim, not an action game — there's no player-controlled character where client-side prediction improves feel.

### 3. Fully Peer-to-Peer

All clients run their own simulation independently.

**Rejected because:** Roblox's architecture is inherently client-server. P2P is not a viable option on the platform. Additionally, this is a single-player tycoon — there's no need for peer synchronization.

---

## Consequences

**Advantages:**
- Exploits are limited to visual glitches (cosmetic, not economy-breaking).
- Single source of truth for all gameplay state.
- One simulation codebase, not two.
- Server-side testing doesn't require a client.

**Trade-offs:**
- Client actions have inherent latency (player sets a price → server validates → client sees update).
- All computation cost is on the server, which hosts multiple players.
- Client cannot do speculative UI updates without risking desync.

**Limitations:**
- Client-side prediction is not possible for gameplay outcomes.
- Every new player action requires a new C→S RemoteEvent and server-side handler.
- Server must rate-limit every remote to prevent spam.

**Future risks:**
- If co-op features are added, server load scales with player count × hero count × tick rate.
- High-latency connections (>300ms) may make UI feel sluggish for price-setting or crafting.

---

## Impact

**Affected services:** All 17 services run server-side. No exceptions.

**Affected data:** All mutable gameplay data lives in server memory, keyed by player.

**Affected APIs:** Every C→S RemoteEvent validates every argument (NET-02). Every S→C remote is fire-and-forget.

**Affected documentation:** NET-01 through NET-06, CTL-01 through CTL-04, ARCH-01.

**Affected milestones:** All milestones. M5 (Client) is explicitly display-only.

---

## Future Reconsideration

Revisit if:
- The game adds real-time PvP where client-side prediction is essential for feel.
- Server performance becomes a bottleneck at 50+ concurrent players and client offloading is needed.
- A future Roblox feature provides secure client-side computation (sandboxed WebAssembly or similar).

---

## References

- `_docs/Standards/ArchitectureRules.md` — ARCH-01
- `_docs/Architecture/Networking.md` — Security Model table
- `_docs/Standards/ArchitectureRules.md` — NET-01 through NET-06, CTL-01 through CTL-04
- `_docs/Audit/ArchitectureRiskAssessment.md` — RISK-M6 (Config visibility)
