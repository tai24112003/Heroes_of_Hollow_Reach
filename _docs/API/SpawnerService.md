# SpawnerService — API Contract

> **Layer:** 4 (Core) | **Init Phase:** 5 | **Authority:** Server

---

## Purpose

SpawnerService manages hero arrivals. It runs a periodic timer that rolls for new hero arrivals based on fame, town capacity, and config-driven probability. It does NOT own heroes — it generates them and hands them to HeroService.

**Responsibilities:**
- Run the arrival timer (default ARRIVAL_INTERVAL = 600s)
- Roll arrival probability (base + fame modifier)
- Check hero capacity before spawning
- Generate hero parameters (class, wealth, quality scaled by fame)
- Delegate hero creation to HeroService.generate() and HeroService.add()
- Assign initial goals via GoalService.assignInitial()
- Fire HeroArrived event

**Ownership:** Spawn timer, roll logic.

**Dependencies:** HeroService (L4), TownService (L4 — heroCap), FameService (L5 — townFame, read-only), GoalService (L5 — assignInitial), Config (L1), EventBus (L6).

**Initialization:** Phase 5. `start()` begins the arrival timer after all services are ready.

**Note on Layer 5 reads:** SpawnerService reads FameService.townFame() and calls GoalService.assignInitial(). These are read/call operations on depth services, which is permitted per ArchitectureRules DEP-03 (core services may not `require` depth services). SpawnerService accesses these via EventBus subscriptions or init-time injection — not via direct `require()`.

---

## Public API

---

### `SpawnerService.start(player: Player): ()`

**Purpose:** Begin the arrival timer for a player.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player to start spawning for |

**Return type:** `()` (void)

**Possible errors:** Warns if already started for this player.

**Side effects:** Creates a recurring timer (task.delay loop) for this player.

**Authority:** Server only.

**Thread safety:** One timer per player. Not concurrent-safe for the same player.

**Performance:** O(1). Timer fires every ARRIVAL_INTERVAL seconds.

**Example usage:**
```lua
-- In Init.lua, Phase 5
SpawnerService.start(player)
```

---

### `SpawnerService.stop(player: Player): ()`

**Purpose:** Stop the arrival timer for a player (on disconnect or prestige reset).

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player to stop spawning for |

**Return type:** `()` (void)

**Side effects:** Cancels the recurring timer.

**Authority:** Server only.

**Performance:** O(1).

---

### `SpawnerService.tryArrival(player: Player): boolean`

**Purpose:** Attempt one hero arrival. Checks capacity, rolls probability, generates and adds hero if successful.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player whose town may receive a hero |

**Return type:** `boolean` — true if a hero arrived, false otherwise.

**Possible errors:** None. Silently returns false if at cap or roll fails.

**Side effects:** On success: creates hero via HeroService.generate/add, assigns goals, fires HeroArrived event.

**Authority:** Server only.

**Thread safety:** Called by the timer. Not concurrent-safe for the same player.

**Performance:** O(1). One random roll + conditional hero generation.

**Example usage:**
```lua
local arrived = SpawnerService.tryArrival(player)
```

---

### `SpawnerService.save(player: Player): SpawnerState`

**Purpose:** Return serializable spawner state for persistence (timer progress, last arrival time).

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player to save for |

**Return type:** `SpawnerState` — `{ lastArrivalTime: number }`

**Side effects:** None.

**Authority:** Server only.

---

### `SpawnerService.cleanup(player: Player): ()`

**Purpose:** Release per-player state on disconnect.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player leaving |

**Return type:** `()` (void)

**Side effects:** Stops timer, clears per-player spawner state.

**Authority:** Server only.

---

## Private API

### `_rollArrivalChance(player: Player): number`
Calculates arrival probability: `Config.ARRIVAL_BASE + townFame * Config.ARRIVAL_FAME_K`. Private because the formula is an internal concern — callers use tryArrival() which encapsulates the roll.

### `_qualityFromFame(townFame: number): number`
Maps town fame to recruit quality tier. Private because quality calculation is an internal detail of hero generation.

### `_pickClass(): string`
Randomly selects a hero class from Config.MVP_CLASSES. Private because class selection logic may change (weighted by town buildings, etc.).

### `_rollWealth(): string`
Randomly selects "Frugal", "Normal", or "Spender". Private because wealth distribution is an internal tunable.

---

## Events Published

| Event | Payload | When Fired | Subscribers |
|---|---|---|---|
| HeroArrived | `{ player: Player, heroId: string }` | After a hero is successfully added to the roster | EventLogService |

---

## Events Consumed

None. Timer-driven, not event-driven.

---

## Data Ownership

**Owns:** Spawn timer per player, last arrival timestamp.

**May read:** HeroService.count(), TownService.heroCap(), FameService.townFame(), Config tunables.

**Must never mutate:** Hero data (delegates to HeroService), economy data, town data.

---

## Dependencies

**Depends on:** HeroService (L4), TownService (L4), FameService (L5 — read-only), GoalService (L5 — assignInitial call), Config (L1), EventBus (L6).

**Forbidden:** CombatService, EconomyService (no reason to access). No client modules (L7).

**Circular risk:** None. SpawnerService is a leaf caller.

---

## Error Handling

| Failure Mode | Recovery |
|---|---|
| FameService not available | Use ARRIVAL_BASE only (fame bonus = 0) |
| GoalService.assignInitial fails | pcall-wrapped; hero arrives without goals (non-critical for core loop) |
| Hero count exceeds cap race condition | HeroService.add() rejects at-cap additions |

**Logging:** `warn("[SpawnerService]")` prefix.

---

## Testing

**Unit tests:**
- tryArrival returns false when at hero cap
- tryArrival returns false when roll fails (seeded RNG)
- tryArrival returns true and creates hero when roll succeeds
- Arrival probability increases with fame

**Integration tests:**
- Full arrival flow: timer fires → hero added → HeroArrived event received by EventLogService

**Edge cases:**
- Town fame = 0 (base chance only)
- Town fame = 1000 (max boost)
- Hero cap = 0 (no arrivals ever)
- Prestige reset mid-timer

**Stress tests:**
- 20 concurrent players with timers — verify no timer drift

---

## Performance Notes

**Complexity:** O(1) per arrival attempt.

**Hot path:** Not a hot path — fires every 600s per player.

**Memory:** One timer reference + one timestamp per player. Negligible.
