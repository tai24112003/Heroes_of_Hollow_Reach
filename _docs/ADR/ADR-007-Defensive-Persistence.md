# ADR-007: Defensive Persistence with ProfileStore

## Status

**Accepted**

---

## Context

Roblox DataStore is the only server-side persistence option, and it's unreliable: rate-limited (~60 req/min per key), occasionally unavailable during outages, and subject to eventual consistency. Players invest hours building their town, leveling heroes, and accumulating gold. A single missed save can erase that progress. Additionally, Roblox servers can host the same player on multiple servers simultaneously (rejoin during slow disconnect), creating race conditions where two servers write to the same profile. The project needs a persistence strategy that handles failures, prevents data races, and never silently drops progress.

---

## Decision

Use ProfileStore (third-party library) with a defensive persistence posture:

1. **Session Locking:** One server holds the lock per profile. A second server attempting to load the same profile waits for release or force-disconnects the old session.
2. **Single Key Per Player:** All player data lives in one DataStore key, versioned with `schemaVersion`.
3. **Schema Migration:** On load, compare `profile.schemaVersion` to current version. Apply sequential migration functions (v1→v2, v2→v3, etc.).
4. **Autosave:** DataService saves all active profiles at `AUTO_SAVE_INTERVAL_S` (60s default).
5. **BindToClose:** On server shutdown, save all active profiles within the 30-second BindToClose window.
6. **PlayerRemoving:** Save + release session lock on disconnect.
7. **Failure Cascade:** Load fail → retry 3× with exponential backoff → kick player with message. Save fail → retry 3× → mark player read-only → notify client → continue retrying in background.
8. **Soft Reset (Prestige):** Reset heroes/town/economy while preserving the never-reset `legacy` and `monetization` sections.

Profile template with defaults ensures new players always get valid initial state.

---

## Alternatives Considered

### 1. Raw DataStoreService API

Use `GetAsync`/`SetAsync`/`UpdateAsync` directly without a wrapper library.

**Rejected because:** Raw DataStore requires implementing session locking, retry logic, BindToClose orchestration, and error handling from scratch. These are solved problems — ProfileStore handles them correctly with battle-tested code. Reimplementing them would be ~500 lines of infrastructure code with subtle race-condition bugs. The engineering time is better spent on game features.

### 2. Multiple DataStore Keys Per Player

Split player data across multiple keys: one for heroes, one for economy, one for buildings, etc.

**Rejected because:** Multiple keys mean multiple load/save operations per player, multiplying DataStore request count. With 20 players and 5 keys each, that's 100 requests per autosave cycle — potentially exceeding rate limits. More importantly, multi-key saves aren't atomic: saving heroes but failing to save economy creates inconsistent state. A single key ensures atomic writes.

### 3. OrderedDataStore for Leaderboards + Regular DataStore for State

Use OrderedDataStore for fame/level leaderboards alongside the main profile.

**Rejected because:** Premature. The game has no leaderboard features in any current milestone. OrderedDataStore adds complexity and request budget consumption. Can be added later without redesigning the persistence model.

### 4. In-Memory Only (No Persistence)

Don't save. Players start fresh each session.

**Rejected because:** The game is a progression-based tycoon. Starting over every session destroys the core loop (invest → grow → prestige). This is not a viable option for the genre.

---

## Consequences

**Advantages:**
- Session locking prevents data races from concurrent server access.
- Autosave + BindToClose + PlayerRemoving creates triple-redundant save triggers.
- Schema versioning enables safe data model evolution post-launch.
- Soft reset for prestige preserves purchase history and legacy data.
- Single key = atomic saves.

**Trade-offs:**
- All player data in one key means the payload must stay under DataStore's 4 MB limit. Budget: 35–60 KB estimated, well within limits.
- ProfileStore is a third-party dependency — if it breaks or is abandoned, the project must fork or replace it.
- Read-only mode during save failures preserves the player experience but can cause confusion ("why can't I buy gear?").

**Limitations:**
- DataStore has a maximum payload of 4 MB. Very long play sessions with 30+ heroes and 200 log entries must stay within this limit.
- Autosave interval (60s) means up to 60 seconds of progress can be lost on an unexpected server crash (after BindToClose timeout).

**Future risks:**
- Event log entries, relationship maps, and goal history accumulate unboundedly without caps. PERF-07 (MAX_RELATIONSHIPS = 8) and PERF-08 (MAX_LOG_ENTRIES = 200) address this, but must be enforced.
- Cross-server features (trading, leaderboards) would require additional DataStore keys or MessagingService.

---

## Impact

**Affected services:** DataService (sole DataStore accessor). All services implement `.init(player, data)`, `.save(player)`, `.cleanup(player)` lifecycle.

**Affected data:** `_docs/Data/SaveProfile.md` — complete profile schema.

**Affected APIs:** `DataService.loadProfile()`, `DataService.saveProfile()`, `DataService.softReset()`, `DataService.releaseProfile()`.

**Affected documentation:** `_docs/Standards/ArchitectureRules.md` — ARCH-08, OWN-03, SAVE-01 through SAVE-07, ERR-03.

**Affected milestones:** M1 (F-07 DataService), M4 (F-23 PrestigeService soft reset), M6 (profile size verification).

---

## Future Reconsideration

Revisit if:
- Profile size approaches 1 MB (need to split or compress data).
- Roblox introduces a better persistence API (MemoryStore v2, Universes API).
- Cross-server features require multi-key or distributed state.
- ProfileStore is deprecated or a superior alternative emerges.

---

## References

- `_docs/Standards/ArchitectureRules.md` — ARCH-08, OWN-03, ERR-03
- `_docs/Data/SaveProfile.md` — Complete profile schema with defaults
- `_docs/API/DataService.md` — Full API contract
- `_docs/Audit/ArchitectureRiskAssessment.md` — RISK-H3 (DataStore failure recovery), RISK-H4 (log bloat), RISK-H5 (schema migration)
- `_docs/Engineering/Lifecycle.md` — SaveProfile lifecycle
