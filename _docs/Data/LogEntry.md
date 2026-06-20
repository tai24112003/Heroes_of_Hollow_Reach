# LogEntry — Data Schema

> A single entry in the player's event log. Records noteworthy in-game events.

---

## Purpose

LogEntries record important events for the player's event log feed — kills, purchases, upgrades, rare events. The log is capped at MAX_LOG_ENTRIES (200) with Legendary entries protected from pruning. LogEntries are persisted and replicated individually via StateReplicator.

**Source:** `_docs/TDD/09_EventLogService.md`, `_docs/API/EventLogService.md`, `_docs/API/StateReplicator.md`

---

## Ownership

| Owner | Scope |
|---|---|
| EventLogService | Full lifecycle — create (push), prune, save |
| StateReplicator | Replicates new entries to client via EventLogEntry RemoteEvent |

---

## Proposed Luau Type Definition

> **PROPOSAL:** LogEntry structure is implied by EventLogService.push() and StateReplicator.sendEventLogEntry() but not formally typed. Fields derived from TDD/09 push() implementation and the EventCategory enum.

```lua
export type LogEntry = {
    category: string,
    text: string,
    t: number,
    heroId: string?,
}
```

---

## Field Table

| Field | Type | Description | Required | Default | Mutable | Persistent | Replicated | Indexed | Nullable | Validation | Max Size | Example |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| category | string | Event category. See Enums: EventCategory | Yes | — | No | Yes | Yes | Yes | No | Valid EventCategory value | — | `"Combat"` |
| text | string | Human-readable event description | Yes | — | No | Yes | Yes | No | No | Non-empty; ≤ 128 chars | 128 chars | `"Kaela slew a Shadow Wolf in Shadow Marsh"` |
| t | integer | Wall-clock timestamp (`os.time()`) | Yes | Current `os.time()` | No | Yes | Yes | No | No | Valid os.time() value | — | `1719792000` |
| heroId | string? | ID of the hero involved (if applicable) | No | nil | No | Yes | Yes | No | Yes | If present, must reference a valid hero ID | — | `"f7a1c3d9"` |

---

## Pruning Rules

When the log exceeds MAX_LOG_ENTRIES (200):

1. **Protected:** Entries with `category = "Legendary"` are never pruned.
2. **Pruned first:** Oldest non-Legendary entries are removed to bring count to MAX_LOG_ENTRIES.
3. **Order:** Log is ordered by `t` (timestamp), newest first.

**Source:** `_docs/TDD/09_EventLogService.md`, `_docs/API/EventLogService.md` — MAX_LOG_ENTRIES cap, Legendary protection.

---

## Event Sources

| Category | Produced By | Event Trigger | Example Text |
|---|---|---|---|
| Combat | EventLogService (subscribes to HeroKilledMonster, HeroDefeated) | Monster kill, hero defeat | `"Kaela slew a Shadow Wolf"` |
| Relationship | EventLogService (subscribes to relationship events) | Friendship formed | `"Kaela and Bron became friends"` |
| Economy | EventLogService (subscribes to ItemSold) | Item purchase/sale | `"Kaela bought an Iron Sword for 150g"` |
| Town | EventLogService (subscribes to BuildingUpgraded, HeroArrived) | Building upgrade, new hero | `"Weaponsmith upgraded to level 3"` |
| Rare | EventLogService (subscribes to RareDropFound, BossKilled) | Rare drop, boss kill | `"Kaela found a Shadow Ring!"` |
| Legendary | EventLogService (subscribes to ReachedLegendary, PrestigeCompleted) | Legendary rank, prestige | `"Kaela reached Legendary rank!"` |

---

## Relationships

| Related Type | Relationship | Cardinality | Description |
|---|---|---|---|
| Hero | heroId references | N–1 (optional) | Entry may reference a hero |
| Player | Stored in player's event log | N–1 | Log belongs to one player |

---

## Lifecycle

| Phase | Trigger | Actions |
|---|---|---|
| **Creation** | `EventLogService.push()` | Create entry, add to log, prune if over cap, replicate to client |
| **Pruning** | Log size > MAX_LOG_ENTRIES | Remove oldest non-Legendary entries |
| **Persistence** | `DataService.saveProfile()` | Full log serialized to DataStore |
| **Load** | `DataService.loadProfile()` | Log deserialized, sorted by timestamp |

---

## Validation Rules

1. `category` must be a valid EventCategory enum value.
2. `text` must be non-empty and ≤ 128 characters.
3. `t` must be a valid `os.time()` value.
4. If `heroId` is present, it must reference a valid hero.

---

## Memory Considerations

- **Size per entry:** ~80–150 bytes serialized.
- **At 200 entries (max):** ~16–30 KB. Significant portion of save profile.
- **Replication:** Individual entries sent via EventLogEntry RemoteEvent (not batched).

---

## Examples

### Combat Entry

```lua
{
    category = "Combat",
    text = "Kaela slew a Shadow Wolf in Shadow Marsh",
    t = 1719792000,
    heroId = "f7a1c3d9",
}
```

### Legendary Entry (Protected)

```lua
{
    category = "Legendary",
    text = "Kaela reached Legendary rank!",
    t = 1719795600,
    heroId = "f7a1c3d9",
}
```

### Town Entry (No Hero)

```lua
{
    category = "Town",
    text = "Weaponsmith upgraded to level 3",
    t = 1719793200,
    heroId = nil,
}
```
