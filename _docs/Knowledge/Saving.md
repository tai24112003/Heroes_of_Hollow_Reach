# Knowledge: Save System

> Quick reference for developers working on persistence. Read time: ~2 minutes.

---

## Overview

DataService is the sole owner of all DataStore I/O. Uses ProfileStore (recommended over hand-rolling). Loads on join, autosaves periodically, force-saves on leave/shutdown.

---

## Important Concepts

| Concept | Summary |
|---|---|
| ProfileStore | Recommended library — handles session locking, retries, BindToClose |
| Session Locking | Prevents profile edits from two servers simultaneously |
| Soft Reset | Prestige clears run data but preserves Legacy section |
| Schema Versioning | Single versioned key per player for safe migrations |
| BindToClose | MANDATORY — must flush all profiles on shutdown |

---

## What Persists

| Domain | Data |
|---|---|
| Player/Town | Gold, building levels, unlocks, layout, town tier, town fame |
| Heroes | Full roster with gear (+condition), wealth, mood, fame, goals, relationships, state |
| Economy | Shop stock, prices, crafting queues |
| Progress | Zone unlocks, milestones, capped event log |
| Prestige | Legacy Points + purchased bonuses (NEVER reset) |
| Monetization | Pass ownership (verified server-side, not from save) |

---

## Key Rules

- UpdateAsync, never SetAsync.
- pcall + retry with backoff.
- Always save on PlayerRemoving + BindToClose.
- Prestige Legacy data in a separate, never-reset profile section.
- Never trust the client for any persisted data.
- Cap event log to prevent save bloat.

---

## Files to Read Before Editing

1. `Knowledge/Saving.md` (this file)
2. `TDD/11_SaveService.md` — full persistence spec
3. `TDD/03_DataModel.md` — data shapes being saved

---

## Common Mistakes

- Forgetting BindToClose — players lose progress on every server restart.
- Not using session locking — data corruption from concurrent edits.
- Trusting client-sent data for persistence.
- Saving pass ownership without re-verifying via MarketplaceService.
- Unbounded event log — save size grows forever.

---

## Future Expansion

- Schema migration tooling
- Backup/rollback system
- Cross-server data access via MemoryStore
