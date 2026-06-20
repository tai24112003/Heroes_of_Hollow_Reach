# EventLogService — API Contract

> **Layer:** 5 (Depth) | **Init Phase:** 4 | **Authority:** Server

---

## Purpose

EventLogService maintains a typed story feed — the primary way players experience emergent narrative. Each entry has a category for client-side filtering. The log is capped at MAX_LOG_ENTRIES (200) with Legendary entries protected from pruning.

**Responsibilities:**
- Accept and store typed log entries (Combat, Relationship, Economy, Town, Rare, Legendary)
- Cap log at MAX_LOG_ENTRIES, pruning oldest non-Legendary entries
- Push new entries to the client via EventLogEntry RemoteEvent
- Provide log retrieval for UI display and persistence

**Ownership:** Event log buffer per player.

**Dependencies:** Types (L0), Config (L1 — MAX_LOG_ENTRIES), EventBus (L6), StateReplicator (L6 — EventLogEntry remote).

**Initialization:** Phase 4. Subscribes to EventBus events.

---

## Public API

---

### `EventLogService.init(player: Player, savedLog: { LogEntry }?): ()`

**Purpose:** Initialize per-player event log. Optionally load saved log entries.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player |
| savedLog | { LogEntry }? | Previously saved log entries, or nil for new player |

**Return type:** `()` (void)

**Side effects:** Populates internal log buffer. Subscribes to EventBus events.

---

### `EventLogService.push(player: Player, entry: LogEntry): ()`

**Purpose:** Add a new entry to the log. Prunes oldest non-Legendary if at cap. Pushes to client.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player |
| entry | LogEntry | `{ category: string, text: string, t: number, heroId: string? }` |

**Return type:** `()` (void)

**Possible errors:** Warns if category is not a valid category string.

**Side effects:** Appends to log buffer. Prunes if over cap. Fires EventLogEntry RemoteEvent to client.

**Authority:** Server only.

**Performance:** O(1) amortized (append + optional prune).

**Example usage:**
```lua
EventLogService.push(player, {
    category = "Legendary",
    text = string.format("%s finally %s.", hero.name, goal.flavorDone),
    t = os.time(),
    heroId = hero.id,
})
```

---

### `EventLogService.getLog(player: Player, category: string?): { LogEntry }`

**Purpose:** Return log entries, optionally filtered by category.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player |
| category | string? | Filter category, or nil for all |

**Return type:** `{ LogEntry }` — array of matching entries.

**Side effects:** None.

**Performance:** O(L) where L = log size. Filtered in-memory.

---

### `EventLogService.save(player: Player): { LogEntry }`

**Purpose:** Return serializable log for DataService persistence.

**Return type:** `{ LogEntry }` — full log array.

---

### `EventLogService.cleanup(player: Player): ()`

**Purpose:** Unsubscribe EventBus listeners. Clear log buffer.

---

## Private API

### `_pruneOldest(player: Player): ()`
Removes the oldest non-Legendary entry when log exceeds MAX_LOG_ENTRIES. Private because pruning strategy is internal.

### `_formatEntry(event: string, payload: table): LogEntry`
Creates a LogEntry with appropriate category and text from an EventBus payload. Private because text formatting is internal.

---

## Events Published

None. EventLogService is a pure consumer — it records events, not produces them.

---

## Events Consumed

| Event | Expected Payload | Action | Failure Handling |
|---|---|---|---|
| HeroKilledMonster | `{ heroId, monsterSpecies, player }` | push(Combat, "{name} slew a {species}.") | pcall-wrapped |
| HeroDefeated | `{ heroId, zoneId, player }` | push(Combat, "{name} was defeated in {zone}.") | pcall-wrapped |
| BossKilled | `{ heroId, player }` | push(Rare, "{name} defeated the {boss}.") | pcall-wrapped |
| ItemSold | `{ heroId, itemId, player }` | push(Economy, "{name} purchased {item}.") | pcall-wrapped |
| GoalCompleted | `{ heroId, goalType, player }` | push(Legendary, "{name} finally {flavorDone}.") | pcall-wrapped |
| DungeonCleared | `{ party, player }` | push(Rare, "The party cleared {dungeon}.") | pcall-wrapped |
| HeroArrived | `{ heroId, player }` | push(Town, "{name} arrived in town.") | pcall-wrapped |
| BuildingUpgraded | `{ buildingId, newLevel, player }` | push(Town, "{building} upgraded to Tier {n}.") | pcall-wrapped |
| CraftCompleted | `{ recipeId, itemId, player }` | push(Economy, "Workshop produced {item}.") | pcall-wrapped |

---

## Data Ownership

**Owns:** Event log buffer per player.

**May read:** Hero names (for text formatting), item/zone names from Data modules.

**Must never mutate:** Any hero, economy, or town data.

---

## Dependencies

**Depends on:** Types (L0), Config (L1), EventBus (L6), StateReplicator (L6 — for EventLogEntry remote), Data/Items, Data/Zones (L3 — for display names).

**Forbidden:** All gameplay services. No client modules.

**Circular risk:** None.

---

## Error Handling

| Failure Mode | Recovery |
|---|---|
| Hero not found for formatting | Use heroId as fallback name |
| Unknown category | Default to "Town" |
| Log at cap with all Legendary | Allow one over cap (warn — should be extremely rare) |

---

## Testing

**Unit tests:**
- push() appends entry to log
- push() prunes oldest non-Legendary at cap
- push() never prunes Legendary entries
- getLog() filters by category correctly
- save() returns complete log

**Edge cases:**
- Log at exactly MAX_LOG_ENTRIES
- Log full of only Legendary entries (cap behavior)
- Empty log (new player)

---

## Performance Notes

**Complexity:** O(1) per push. O(L) for getLog with filter.

**Memory:** MAX_LOG_ENTRIES (200) entries per player × ~100 bytes per entry = ~20 KB per player. At 20 players = 400 KB. Acceptable.
