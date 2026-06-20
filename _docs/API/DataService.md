# DataService — API Contract

> **Layer:** 6 (Infrastructure) | **Init Phase:** 2 | **Authority:** Server

---

## Purpose

DataService is the sole owner of all DataStore I/O. No other service may call DataStoreService, GetAsync, SetAsync, UpdateAsync, or ProfileStore methods. DataService loads profiles on join, autosaves periodically, force-saves on leave/shutdown, and manages schema migrations.

**Responsibilities:**
- Load player profiles on join (via ProfileStore)
- Autosave at a safe interval (respecting DataStore rate limits)
- Force-save on PlayerRemoving and BindToClose
- Session locking (one server per profile)
- Schema versioning and migration
- Distribute loaded data to all services via their `.init()` calls
- Collect serializable state from all services via their `.save()` calls
- Execute soft reset for prestige

**Ownership:** Profile data, DataStore access, session locks, schema version.

**Dependencies:** Types (L0), Config (L1), ProfileStore (third-party), all services (for init/save lifecycle calls).

**Initialization:** Phase 2 (first infrastructure). Connects to DataStoreService, prepares session locking infrastructure.

---

## Public API

---

### `DataService.init(): ()`

**Purpose:** Initialize DataService infrastructure. Connect to DataStoreService, prepare ProfileStore template.

**Parameters:** None.

**Return type:** `()` (void)

**Side effects:** Creates ProfileStore reference. Sets up BindToClose handler.

**Authority:** Server only.

---

### `DataService.loadProfile(player: Player): Profile?`

**Purpose:** Load (or create) a player's profile from DataStore. Handles session locking.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player joining |

**Return type:** `Profile?` — the loaded profile, or nil if load fails after retries.

**Possible errors:** Returns nil after 3 retry attempts with exponential backoff. Warns on each failure.

**Side effects:** Acquires session lock. Profile is now "active" — autosave begins.

**Authority:** Server only.

**Thread safety:** One load per player. Must complete before distributing to services.

**Performance:** O(1) plus DataStore latency (100–500ms typical). Runs once per player join.

**Example usage:**
```lua
Players.PlayerAdded:Connect(function(player)
    local profile = DataService.loadProfile(player)
    if not profile then
        player:Kick("Unable to load your data. Please try again.")
        return
    end
    -- Distribute to services
    HeroService.init(player, profile.heroes)
    TownService.init(player, profile.town)
    EconomyService.init(player, profile.economy)
    -- ... etc
end)
```

---

### `DataService.saveProfile(player: Player): boolean`

**Purpose:** Collect state from all services and write to DataStore.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player to save |

**Return type:** `boolean` — true if save succeeded.

**Possible errors:** Returns false on DataStore write failure (after retries).

**Side effects:** Calls `.save()` on every service. Writes assembled profile to DataStore via UpdateAsync. Resets autosave timer.

**Authority:** Server only.

**Thread safety:** Must not run concurrently with another save for the same player.

**Performance:** O(S) where S = total services. Plus DataStore write latency.

**Example usage:**
```lua
-- Autosave timer
task.spawn(function()
    while player.Parent do
        task.wait(Config.AUTOSAVE_INTERVAL)
        DataService.saveProfile(player)
    end
end)
```

---

### `DataService.getProfile(player: Player): Profile?`

**Purpose:** Return the currently loaded profile for a player (in-memory, not a DataStore read).

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player |

**Return type:** `Profile?` — the in-memory profile, or nil if not loaded.

**Side effects:** None.

**Performance:** O(1).

---

### `DataService.softReset(player: Player, options: SoftResetOptions): boolean`

**Purpose:** Execute a prestige soft reset. Clears resettable data while preserving the never-reset legacy section.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player |
| options | SoftResetOptions | `{ keep: Hero? }` — optional hero to preserve |

**Return type:** `boolean` — true if reset succeeded.

**Possible errors:** Returns false on save failure.

**Side effects:** Calls cleanup() on all services, resets profile to default template (preserving legacy section), calls init() on all services with fresh data, saves immediately.

**Authority:** Server only.

**Performance:** O(S) for full service cycle. Infrequent.

---

### `DataService.releaseProfile(player: Player): ()`

**Purpose:** Release session lock and flush final save on PlayerRemoving.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player leaving |

**Return type:** `()` (void)

**Side effects:** Final save, releases ProfileStore session lock, clears in-memory profile.

---

## Private API

### `_assembleProfile(player: Player): Profile`
Calls `.save()` on every service and assembles the complete profile table. Private because assembly order and structure are internal.

### `_migrateSchema(profile: Profile, fromVersion: number): Profile`
Applies schema migrations from the stored version to the current version. Private because migration logic is version-specific and internal.

### `_bindToClose(): ()`
Registers game:BindToClose handler that flushes all active profiles. Private because BindToClose setup is a one-time init concern.

### `_retryWithBackoff(fn: () -> any, maxRetries: number): any?`
Generic retry wrapper with exponential backoff. Private because retry logic is an implementation detail.

---

## Events Published

None. DataService is infrastructure — it does not produce domain events.

---

## Events Consumed

None. DataService is lifecycle-driven (PlayerAdded, PlayerRemoving, BindToClose).

---

## Data Ownership

**Owns (sole writer):** Profile data, DataStore access, session locks, schema version, autosave timer.

**May read:** Every service's `.save()` output.

**Must never mutate:** Gameplay state directly. DataService distributes data to services via their `.init()` calls — it never modifies hero, economy, or town state outside of the load/save lifecycle.

---

## Dependencies

**Depends on:** ProfileStore (third-party), all services (for init/save lifecycle). Depends on Types (L0), Config (L1).

**Forbidden:** Must not contain gameplay logic. Must not compute scores, resolve combat, or make buy decisions.

**Circular risk:** DataService calls every service's init/save/cleanup, creating a hub dependency. This is acceptable because DataService is infrastructure (L6) and the calls are lifecycle-only, not gameplay.

---

## Error Handling

| Failure Mode | Recovery |
|---|---|
| Load failure | Retry 3× with exponential backoff. If exhausted, kick player with message |
| Save failure | Retry 3×. If exhausted, mark player as read-only mode. Continue retrying in background |
| BindToClose timeout | ProfileStore handles graceful release. Log warning for missed profiles |
| Schema migration failure | Revert to pre-migration data. Log error. Player keeps old data |
| Session lock conflict | ProfileStore handles. Player on old server is force-disconnected |

**Logging:** `warn("[DataService]")` prefix. Errors at save/load are always logged.

---

## Testing

**Unit tests:**
- assembleProfile calls .save() on every registered service
- migrateSchema applies migrations in order
- softReset preserves legacy section
- softReset clears resettable sections

**Integration tests:**
- Full join flow: PlayerAdded → loadProfile → distribute to services → services init
- Full leave flow: PlayerRemoving → save → release → cleanup
- Prestige flow: softReset → services cleanup → fresh init → legacy bonuses applied

**Edge cases:**
- Brand new player (no existing profile — use template)
- Player joins while old session lock exists
- BindToClose with 20 players (must save all within time window)
- Schema version ahead of current (corrupted or future data)

**Stress tests:**
- 20 concurrent saves within DataStore rate limits
- Rapid join/leave (player rejoins before old profile is released)

---

## Performance Notes

**Complexity:** O(S) per save/load cycle where S = number of services.

**Hot path:** Not a hot path. Save runs every AUTOSAVE_INTERVAL (suggested 60–120s).

**Memory:** One Profile per active player. ~10–50 KB per profile. 20 players = ~1 MB. Acceptable.

**DataStore budget:** Roblox allows ~60 requests/min per key. At 20 players saving every 120s = 10 saves/min. Well within budget.
