# StateReplicator — API Contract

> **Layer:** 6 (Infrastructure) | **Init Phase:** 2 (init) / Phase 5 (start flushing) | **Authority:** Server

---

## Purpose

StateReplicator batches hero state updates and flushes them to clients at a fixed rate (REPLICATE_HZ). No gameplay service may fire RemoteEvents for hero visuals directly — they mark heroes dirty, and StateReplicator coalesces all changes into one batched event per flush.

**Responsibilities:**
- Maintain a per-player dirty set (hero IDs that have changed since last flush)
- Flush dirty heroes at REPLICATE_HZ (default 8 Hz)
- Serialize only UI-relevant hero fields (hp, state, position, mood band)
- Fire HeroBatchUpdate RemoteEvent to the owning player only (per-player isolation)
- Provide EconomyUpdate and EventLogEntry remote firing APIs

**Ownership:** Dirty set, flush timer, HeroBatchUpdate/EconomyUpdate/EventLogEntry RemoteEvent firing.

**Dependencies:** Types (L0), Config (L1 — REPLICATE_HZ), HeroService (L4 — get hero data for serialization), Remotes (RemoteEvent instances).

**Initialization:** Phase 2 (init — creates dirty sets). Phase 5 (start — begins flush timer).

---

## Public API

---

### `StateReplicator.init(): ()`

**Purpose:** Initialize replication infrastructure. Creates per-player dirty tracking.

**Side effects:** Sets up internal data structures.

---

### `StateReplicator.start(): ()`

**Purpose:** Begin the flush timer. Called in Phase 5 after all services are ready.

**Side effects:** Starts the `1/REPLICATE_HZ` interval flush loop.

**Performance:** O(1).

---

### `StateReplicator.mark(player: Player, heroId: string): ()`

**Purpose:** Mark a hero as dirty (state has changed since last flush). Called by any service after modifying a hero.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The owning player |
| heroId | string | The hero that changed |

**Return type:** `()` (void)

**Possible errors:** None. Idempotent — marking the same hero twice has no additional effect.

**Side effects:** Adds heroId to the player's dirty set.

**Authority:** Server only.

**Thread safety:** Safe to call from any server context. Dirty set is a simple table keyed by heroId.

**Performance:** O(1). Called frequently — must be trivial.

**Example usage:**
```lua
-- After modifying hero state
HeroService.transition(hero, "Hunting")
StateReplicator.mark(player, hero.id)
```

---

### `StateReplicator.flush(player: Player): ()`

**Purpose:** Immediately flush all dirty heroes for a player. Used for initial state snapshot on join.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player to flush to |

**Return type:** `()` (void)

**Side effects:** Serializes all dirty heroes, fires HeroBatchUpdate to player, clears dirty set.

**Authority:** Server only.

**Performance:** O(D) where D = dirty hero count. Usually called by the timer, not manually.

---

### `StateReplicator.sendEconomyUpdate(player: Player, data: EconomyPayload): ()`

**Purpose:** Fire EconomyUpdate RemoteEvent to a player.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player |
| data | EconomyPayload | `{ gold: number, shopStock: {...}, fairPriceBands: {...} }` |

**Return type:** `()` (void)

**Side effects:** Fires EconomyUpdate:FireClient(player, data).

---

### `StateReplicator.sendEventLogEntry(player: Player, entry: LogEntry): ()`

**Purpose:** Fire EventLogEntry RemoteEvent to a player.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player |
| entry | LogEntry | The log entry to send |

**Return type:** `()` (void)

**Side effects:** Fires EventLogEntry:FireClient(player, entry).

---

### `StateReplicator.stop(player: Player): ()`

**Purpose:** Stop replication for a disconnecting player. Clears their dirty set.

---

## Private API

### `_serializeHero(hero: Hero): HeroBatchEntry`
Extracts UI-relevant fields from a hero: `{ id, hp, state, x, z, moodBand }`. Private because serialization format is an internal concern — clients receive a stable contract, but the exact fields may change.

### `_flushAll(): ()`
The timer callback that iterates all players and flushes their dirty sets. Private because flush scheduling is internal.

---

## Events Published

None (StateReplicator fires RemoteEvents, not EventBus events).

**RemoteEvents fired:**
| Remote | Direction | Payload |
|---|---|---|
| HeroBatchUpdate | S→C | `{ { id, hp, state, x, z }... }` |
| EconomyUpdate | S→C | `{ gold, shopStock, fairPriceBands }` |
| EventLogEntry | S→C | `{ category, text, t, heroId? }` |

---

## Events Consumed

None. StateReplicator is timer-driven and API-driven (mark calls from services).

---

## Data Ownership

**Owns:** Dirty sets per player, flush timer, RemoteEvent firing authority.

**May read:** Hero data via HeroService.get() for serialization. Economy data via EconomyService for EconomyUpdate.

**Must never mutate:** Any gameplay data. StateReplicator only reads and serializes.

---

## Dependencies

**Depends on:** Types (L0), Config (L1), HeroService (L4 — read-only for serialization), Remotes (ReplicatedStorage/Remotes).

**Forbidden:** Must not contain gameplay logic. Must not modify hero state, gold, or any gameplay data.

**Circular risk:** None.

---

## Error Handling

| Failure Mode | Recovery |
|---|---|
| Player disconnects during flush | Player removed from iteration; dirty set cleared |
| FireClient fails (player gone) | pcall-wrapped; silent discard |

---

## Testing

**Unit tests:**
- mark() adds heroId to dirty set
- mark() is idempotent
- flush() clears dirty set after fire
- flush() serializes only dirty heroes
- flush() with empty dirty set fires nothing

**Edge cases:**
- 0 dirty heroes (no-op flush)
- All heroes dirty (maximum batch size)
- Player disconnects between mark and flush

---

## Performance Notes

**Complexity:** O(D) per flush where D = dirty hero count. Runs REPLICATE_HZ times per second per player.

**Bandwidth:** At 30 heroes, worst-case batch ≈ 30 × ~50 bytes = 1.5 KB per flush × 8 Hz = 12 KB/s per player. Well within Roblox's ~50 KB/s budget.

**Memory:** One dirty set per player. Negligible.

**Optimization:** Reduce REPLICATE_HZ under load. Skip flush if dirty set is empty.
