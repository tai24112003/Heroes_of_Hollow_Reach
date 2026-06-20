# Knowledge: Networking

> Quick reference for developers working on client/server communication. Read time: ~2 minutes.

---

## Overview

Server-authoritative architecture. Client receives batched hero state updates via StateReplicator (not per-event remotes). Client sends input via validated RemoteEvents.

---

## Important Concepts

| Concept | Summary |
|---|---|
| StateReplicator | Buffers dirty heroes, flushes one batch at REPLICATE_HZ (default 8) |
| Dirty Marking | Services call `StateReplicator.mark(heroId)`, never RemoteEvents directly |
| Batched Updates | One HeroBatchUpdate event per flush replaces hundreds of per-change events |
| Client Interpolation | Client smooths between batched position updates |
| Coarse Position | Only X,Z sent — client handles visual interpolation |

---

## Key Rules

- NEVER send gold, prices, stock, or buy authority to the client.
- Type/bounds-check every remote argument server-side.
- Verify ownership on every remote call.
- Rate-limit per player.
- Never accept client-authored stats, loot, fame, or prestige eligibility.

---

## Remote Surface

| Remote | Direction | Purpose |
|---|---|---|
| SetItemPrice | C→S | Player sets shop price |
| QueueCraft | C→S | Player queues crafting |
| UpgradeBuilding | C→S | Player upgrades building |
| RecruitHero | C→S | Player pays to recruit |
| PinPartyLeader | C→S | Player suggests party leader |
| DoPrestige | C→S | Player triggers prestige |
| HeroBatchUpdate | S→C | Batched hero state at REPLICATE_HZ |
| EventLogEntry | S→C | New event log entry |
| EconomyUpdate | S→C | Gold, sales, demand data |

---

## Files to Read Before Editing

1. `Knowledge/Networking.md` (this file)
2. `TDD/12_NetworkArchitecture.md` — full network spec
3. `TDD/14_Performance.md` — bandwidth considerations

---

## Common Mistakes

- Firing RemoteEvents per HP change — causes firehose at 30+ heroes.
- Not marking heroes dirty after state changes — client misses updates.
- Sending authoritative game data to client — security vulnerability.
- Setting REPLICATE_HZ too high — wastes bandwidth for negligible visual gain.

---

## Future Expansion

- Adaptive REPLICATE_HZ based on hero count
- Priority-based replication (nearby heroes update faster)
