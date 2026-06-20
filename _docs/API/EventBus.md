# EventBus — API Contract

> **Layer:** 6 (Infrastructure) | **Init Phase:** 2 | **Authority:** Server (Shared module)

---

## Purpose

EventBus is the in-memory event system that decouples services. It is NOT a service — it is a shared infrastructure module built on a Signal library. Services fire events when noteworthy things happen; other services subscribe to react. The producer never knows who listens.

**Responsibilities:**
- Provide typed fire-and-forget event dispatching
- Isolate subscriber errors via pcall wrapping (EVT-06)
- Enforce single-producer ownership per event
- Support subscribe/unsubscribe lifecycle

**Ownership:** Signal infrastructure, listener registry.

**Dependencies:** Signal module (third-party, Layer 2).

**Initialization:** Phase 2. Creates all signal instances for documented events.

---

## Public API

---

### `EventBus:fire(eventName: string, payload: table): ()`

**Purpose:** Fire an event to all subscribers. Each subscriber is pcall-wrapped — one subscriber's error does not prevent others from executing.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| eventName | string | The event name (PascalCase, from the event catalog) |
| payload | table | The event payload (typed per event — see catalog below) |

**Return type:** `()` (void)

**Possible errors:** Warns if eventName has no registered listeners (may indicate a wiring bug).

**Side effects:** Invokes all registered callbacks for this event sequentially. Each callback is pcall-wrapped.

**Authority:** Server only (events are server-side concepts).

**Thread safety:** Synchronous dispatch — all subscribers run before fire() returns. No concurrent fires for the same event.

**Performance:** O(S) where S = subscriber count for this event. Typically 2–4 subscribers per event. Must not allocate during dispatch.

**Example usage:**
```lua
EventBus:fire("HeroKilledMonster", {
    player = player,
    heroId = hero.id,
    monsterId = mob.id,
    monsterSpecies = mob.species,
    zoneId = zone.id,
    goldDropped = goldAmount,
})
```

---

### `EventBus:on(eventName: string, callback: (payload: table) -> ()): Connection`

**Purpose:** Subscribe to an event. Returns a connection object that can be used to unsubscribe.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| eventName | string | The event to listen for |
| callback | function | The handler function |

**Return type:** `Connection` — object with `:Disconnect()` method.

**Possible errors:** None.

**Side effects:** Registers the callback in the listener list for this event.

**Performance:** O(1).

**Example usage:**
```lua
local conn = EventBus:on("HeroKilledMonster", function(payload)
    GoalService.progress(payload.hero, "KillType:" .. payload.monsterSpecies, 1)
end)
```

---

### `EventBus:off(connection: Connection): ()`

**Purpose:** Unsubscribe from an event. Alternative to calling `connection:Disconnect()`.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| connection | Connection | The connection returned by `:on()` |

**Return type:** `()` (void)

**Side effects:** Removes the callback from the listener list.

**Performance:** O(1) amortized.

---

## Complete Event Catalog

| Event | Producer | Payload Type | Subscribers |
|---|---|---|---|
| HeroKilledMonster | CombatService | `{ player: Player, heroId: string, monsterId: string, monsterSpecies: string, zoneId: string, goldDropped: number }` | GoalService, FameService, EventLogService, RelationshipService |
| HeroDefeated | CombatService | `{ player: Player, heroId: string, zoneId: string, zoneTier: number }` | EventLogService, RelationshipService, MoodService |
| BossKilled | PartyService | `{ player: Player, heroId: string, bossId: string, dungeonId: string }` | FameService, GoalService, EventLogService |
| RareDropFound | CombatService | `{ player: Player, heroId: string, itemId: string, rarity: string }` | FameService |
| ItemSold | EconomyService | `{ player: Player, heroId: string, itemId: string, price: number, slot: string }` | FameService, EventLogService, MoodService |
| GoalCompleted | GoalService | `{ player: Player, heroId: string, goalType: string, goalKey: string }` | FameService, MoodService, EventLogService |
| DungeonCleared | PartyService | `{ player: Player, partyId: string, dungeonId: string, memberIds: { string } }` | FameService, GoalService, EventLogService |
| GoldEarned | EconomyService | `{ player: Player, heroId: string, amount: number, source: string }` | GoalService |
| HeroArrived | SpawnerService | `{ player: Player, heroId: string }` | EventLogService |
| ReachedLegendary | HeroService | `{ player: Player, heroId: string }` | FameService |
| BuildingUpgraded | TownService | `{ player: Player, buildingId: string, newLevel: number }` | EventLogService |
| CraftCompleted | CraftingService | `{ player: Player, recipeId: string, itemId: string }` | EventLogService |
| PrestigeCompleted | PrestigeService | `{ player: Player, lpEarned: number, totalLP: number, keptHeroId: string? }` | EventLogService |

**Total: 13 documented events.**

---

## Private API

### `_dispatch(eventName: string, payload: table): ()`
Internal dispatch loop with pcall wrapping per subscriber. Private because dispatch mechanics are internal.

```lua
function EventBus:_dispatch(eventName, payload)
    for _, callback in self._listeners[eventName] or {} do
        local ok, err = pcall(callback, payload)
        if not ok then
            warn(("[EventBus] Subscriber error on %s: %s"):format(eventName, err))
        end
    end
end
```

---

## Events Published

N/A — EventBus is the event infrastructure. It does not produce domain events.

---

## Events Consumed

N/A — EventBus does not subscribe to its own events.

---

## Data Ownership

**Owns:** Listener registry (map of eventName → callback list).

**May read:** Nothing. EventBus is pure infrastructure.

**Must never mutate:** Any gameplay data. EventBus only dispatches — it never inspects or modifies payloads.

---

## Dependencies

**Depends on:** Signal module (Layer 2).

**Forbidden:** No gameplay services. No data modules. EventBus must be completely domain-agnostic.

**Circular risk:** None. EventBus is depended on by many services but depends on nothing except Signal.

---

## Error Handling

| Failure Mode | Recovery |
|---|---|
| Subscriber throws | pcall-wrapped; warn with event name and error message; continue to next subscriber (EVT-06) |
| Unknown event name in fire() | Warn (possible wiring bug); no-op |
| Subscriber registered twice | Allowed — callback fires twice. Caller's responsibility to manage connections |

---

## Testing

**Unit tests:**
- fire() calls all registered subscribers
- fire() calls subscribers in registration order
- Subscriber error does not prevent other subscribers from executing
- on() returns a disconnectable connection
- off() / Disconnect() prevents future calls
- fire() with no subscribers is a no-op (with optional warning)

**Integration tests:**
- Full event chain: CombatService fires HeroKilledMonster → GoalService.progress + FameService.add + EventLogService.push all execute
- Event depth limit: GoalCompleted fires → FameService.add + MoodService.apply execute → no further events fired (depth 2 limit)

**Edge cases:**
- 0 subscribers for an event
- Subscriber that disconnects itself during dispatch
- Subscriber that fires another event (depth 2 chain)

---

## Performance Notes

**Complexity:** O(S) per fire where S = subscriber count (typically 2–4).

**Hot path:** HeroKilledMonster fires every monster kill — high frequency during Hunting. Dispatch must be allocation-free.

**Memory:** Listener registry. ~13 events × 3 subscribers average = 39 function references. Negligible.

**Constraint:** Event chain depth limited to 2 (EVT-07). A subscriber may fire at most one event; that event's subscribers may NOT fire further events.
