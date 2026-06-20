# ADR-008: Batched State Replication via StateReplicator

## Status

**Accepted**

---

## Context

The game simulates 5–30 heroes per player. Each hero's HP, state, position, and mood change frequently during combat and movement. Naively, each change would fire a RemoteEvent to the client — 30 heroes × multiple changes per tick × 6+ ticks/second = hundreds of RemoteEvents per second. Roblox imposes a ~50 KB/s per-client bandwidth budget. Per-change replication easily exceeds this, causing network congestion, client-side lag, and dropped events. The project needs a replication model that keeps clients updated without overwhelming the network.

---

## Decision

Centralize all hero state replication through StateReplicator, which uses a dirty-set/flush model:

1. When any service modifies hero state, it calls `StateReplicator.mark(player, heroId)` — O(1), idempotent.
2. StateReplicator maintains a per-player dirty set (table of hero IDs that have changed since last flush).
3. At `REPLICATE_HZ` (default 8 Hz), StateReplicator flushes: serializes all dirty heroes, fires one `HeroBatchUpdate` RemoteEvent per player, clears the dirty set.
4. Serialization includes only UI-relevant fields: `{ id, hp, state, x, z, moodBand }`.
5. Economy and log updates use separate dedicated remotes: `EconomyUpdate`, `EventLogEntry`.

No gameplay service may fire RemoteEvents for hero visuals directly — StateReplicator is the sole authority for hero replication.

---

## Alternatives Considered

### 1. Per-Change RemoteEvents

Each service fires a RemoteEvent whenever it changes hero state (HP, position, mood).

**Rejected because:** 30 heroes × 5 changes/tick × 6 ticks/sec = 900 events/sec. At ~50 bytes/event = 45 KB/s — nearly the entire Roblox bandwidth budget for a single player. Adding economy updates, log entries, and building changes would exceed the budget. Network congestion causes dropped events, which causes visual desync.

### 2. Client Polling (RequestState Remote)

The client periodically asks the server for the current state via RemoteFunction.

**Rejected because:** Polling wastes bandwidth when nothing has changed (client requests, server responds with "no change"). RemoteFunctions block the calling thread — a malicious client can hold the RemoteFunction open indefinitely, blocking the server thread (NET-01 DoS risk). Push-based updates are cheaper and always consistent.

### 3. Roblox Value Objects (Replicated Automatically)

Store hero state in Roblox `NumberValue`/`StringValue` instances under `ReplicatedStorage` — Roblox handles replication automatically.

**Rejected because:** Value objects replicate every property change immediately to all clients. With 30 heroes and multiple properties each, this creates the same per-change flood as option 1. Additionally, the data model (plain Luau tables) doesn't map to Instance hierarchies — creating Instance trees for data is an anti-pattern (ARCH-03). And per-player isolation (ARCH-10) means hero data should only go to the owning player, not all clients.

---

## Consequences

**Advantages:**
- One batched RemoteEvent per flush replaces hundreds of per-change events.
- Bandwidth: 30 heroes × ~50 bytes = 1.5 KB per flush × 8 Hz = 12 KB/s. Well within 50 KB/s budget.
- Only dirty heroes are included — if nothing changed, no flush occurs.
- Centralized serialization means one place to control what the client sees.

**Trade-offs:**
- Client state is up to 125ms stale (1/REPLICATE_HZ). For a management sim, this is imperceptible.
- Client must interpolate between batches for smooth visual movement.
- All services must remember to call `mark()` after state changes — forgetting means the client never sees the update.

**Limitations:**
- StateReplicator cannot handle real-time combat visuals (100ms is too coarse for action combat). But combat in this game is stat-based and invisible — only the outcome matters.
- The batch format (`{ id, hp, state, x, z, moodBand }`) is fixed. Adding fields requires updating serialization, batch format, and client parsing.

**Future risks:**
- If hero count exceeds ~100 per player, worst-case batch size (~5 KB × 8 Hz = 40 KB/s) approaches the bandwidth budget.
- Reducing REPLICATE_HZ under load affects visual smoothness.

---

## Impact

**Affected services:** All services that modify hero state must call `StateReplicator.mark()`. StateReplicator reads HeroService data for serialization.

**Affected data:** Hero state fields replicated: id, hp, state, x, z, moodBand. Economy payload: gold, shopStock, fairPriceBands.

**Affected APIs:** `StateReplicator.mark()`, `StateReplicator.flush()`, `StateReplicator.sendEconomyUpdate()`, `StateReplicator.sendEventLogEntry()`.

**Affected documentation:** `_docs/Architecture/Networking.md` — Replication Strategy, Bandwidth Budget. `_docs/API/StateReplicator.md`.

**Affected milestones:** M2 (F-15 StateReplicator), M5 (client consumes HeroBatchUpdate).

---

## Future Reconsideration

Revisit if:
- The game adds real-time combat visuals that need sub-100ms updates.
- Hero count per player exceeds 100 and bandwidth budget is strained.
- Roblox introduces a native batched replication API that replaces custom StateReplicator.

---

## References

- `_docs/Standards/ArchitectureRules.md` — ARCH-09, NET-04, F-13 (forbidden: per-change RemoteEvents)
- `_docs/API/StateReplicator.md` — Full API contract
- `_docs/Architecture/Networking.md` — Replication Strategy, Bandwidth Budget
- `_docs/Architecture/DataFlow.md` — Client/Server Data Flow
- `_docs/Data/Config.md` — REPLICATE_HZ constant
