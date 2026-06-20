# ADR-014: RemoteEvent-Only Networking (No RemoteFunctions)

## Status

**Accepted**

---

## Context

Roblox provides two networking primitives: RemoteEvents (fire-and-forget) and RemoteFunctions (request-response). RemoteFunctions block the calling thread until the other side responds. When a server calls a RemoteFunction on a client, a malicious or slow client can hold the call open indefinitely, blocking the server thread. When a client calls a RemoteFunction on the server, the client is blocked during the response — fine for rare operations, but a design risk if overused. The project needs a networking model that is secure against denial-of-service and efficient for high-frequency state updates.

---

## Decision

All gameplay networking uses RemoteEvents exclusively. RemoteFunctions are forbidden for gameplay communication.

**Client → Server (3 remotes):**
| Remote | Purpose |
|---|---|
| SetItemPrice | Player sets a shop item's price |
| QueueCraft | Player queues a crafting recipe |
| UpgradeBuilding | Player upgrades a building |

**Server → Client (3 remotes):**
| Remote | Purpose |
|---|---|
| HeroBatchUpdate | Batched hero state at REPLICATE_HZ |
| EconomyUpdate | Gold, shop stock, fair-price bands |
| EventLogEntry | New story log entries |

Every C→S remote validates every argument: type-check, bounds-check, ownership-verify, rate-limit. Invalid input is silently discarded — never `error()`, never send error details to client.

---

## Alternatives Considered

### 1. RemoteFunctions for Player Actions

Use RemoteFunctions for actions like SetItemPrice so the client gets a success/failure response.

**Rejected because:** The server never needs to wait for the client, and the client's perceived latency is low enough that a success callback isn't needed — the EconomyUpdate remote pushes the new state within 125ms. RemoteFunctions create a DoS vector: a malicious client can hold open multiple RemoteFunction calls, consuming server threads. With RemoteEvents, the server is never blocked.

### 2. Mixed Model (Events for Updates, Functions for Queries)

Use RemoteEvents for S→C updates but RemoteFunctions for C→S queries ("what's in the shop?").

**Rejected because:** The server pushes all relevant state via EconomyUpdate — the client never needs to query. Server-push eliminates polling, reduces round-trips, and keeps the server in control of when data is sent. If the client needs initial state, it receives it as part of the join flow, not via a query.

### 3. Custom Binary Protocol Over HttpService

Use a custom binary protocol for more efficient data transfer.

**Rejected because:** HttpService in Roblox is for external HTTP requests, not client-server communication. Roblox's RemoteEvent system handles serialization, compression, and delivery automatically. A custom protocol would require reimplementing all of these features and would not work within Roblox's security model.

---

## Consequences

**Advantages:**
- Server thread is never blocked by client responses.
- Immune to client-side DoS via held RemoteFunction calls.
- Simpler mental model: all networking is fire-and-forget in both directions.
- Rate limiting is straightforward (token bucket per player per remote).

**Trade-offs:**
- Client cannot get confirmation that a SetItemPrice succeeded. It must wait for the next EconomyUpdate to see the change reflected.
- Error reporting to the client is limited — the server can't return "invalid price" as a RemoteFunction response. Instead, the server can fire a separate "error notification" remote if needed.

**Limitations:**
- If the game needs a request-response pattern (e.g., "load leaderboard data"), a workaround is needed: client fires a request event, server fires a response event tagged with a request ID.
- RemoteEvents have no built-in delivery guarantee — if the client disconnects during a flush, those events are lost. For this game, this is acceptable because the next flush will send updated state.

**Future risks:**
- If complex query patterns are needed (e.g., "show me the top 10 players"), the event-pair pattern becomes verbose. Consider adding a limited set of RemoteFunctions for non-gameplay queries with a server-side timeout.

---

## Impact

**Affected services:** StateReplicator (fires S→C remotes). All C→S remote handlers validate and rate-limit.

**Affected data:** Remote payload shapes are documented in API contracts.

**Affected APIs:** `_docs/API/StateReplicator.md`, NET-01 through NET-05 in Standards.

**Affected documentation:** `_docs/Standards/ArchitectureRules.md` — NET-01 through NET-06, F-20. `_docs/Architecture/Networking.md`.

**Affected milestones:** M1 (F-06 RemoteEvent definitions), M2 (server-side handlers), M5 (client connects).

---

## Future Reconsideration

Revisit if:
- Non-gameplay features (leaderboards, social) need true request-response patterns.
- Roblox introduces a RemoteFunction variant with server-side timeout protection.
- Client needs guaranteed delivery of critical one-time events (consider acknowledgment pattern).

---

## References

- `_docs/Standards/ArchitectureRules.md` — NET-01 through NET-06, F-20 (forbidden: RemoteFunctions for gameplay)
- `_docs/Architecture/Networking.md` — Client/Server boundary, Security Model
- `_docs/API/StateReplicator.md` — RemoteEvent firing
- `_docs/Engineering/FeatureImplementationOrder.md` — F-06 (RemoteEvent definitions)
