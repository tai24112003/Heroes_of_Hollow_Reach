# SimulationService — API Contract

> **Layer:** 4 (Core) | **Init Phase:** 5 | **Authority:** Server

---

## Purpose

SimulationService is the master tick scheduler. It owns the Heartbeat connection, the fixed-timestep accumulator, and the bucket rotation. It does not contain gameplay logic — it calls HeroService.tick() and HeroService.checkStuck() for each hero in the active bucket.

**Responsibilities:**
- Run the fixed-timestep simulation loop (default STEP = 1/6 second)
- Rotate through hero buckets to distribute load across frames
- Iterate all connected players, processing each player's heroes independently (per-player isolation)
- Start/stop the simulation (Phase 5 start, shutdown stop)

**Ownership:** Tick loop, accumulator, bucket counter.

**Dependencies:** HeroService (L4 — tick/checkStuck), Config (L1 — STEP, NUM_BUCKETS).

**Initialization:** Phase 5. Called after all services have initialized. `start()` connects to RunService.Heartbeat.

---

## Public API

---

### `SimulationService.start(): ()`

**Purpose:** Begin the simulation loop. Connects to RunService.Heartbeat.

**Parameters:** None.

**Return type:** `()` (void)

**Possible errors:** Warns if already started (idempotent — does not double-connect).

**Side effects:** Creates the Heartbeat connection. Heroes begin ticking.

**Authority:** Server only.

**Thread safety:** Must be called exactly once, after all services init.

**Performance:** O(1). Registers one Heartbeat listener.

**Example usage:**
```lua
-- In Init.lua, Phase 5
SimulationService.start()
```

---

### `SimulationService.stop(): ()`

**Purpose:** Stop the simulation loop. Disconnects the Heartbeat connection.

**Parameters:** None.

**Return type:** `()` (void)

**Possible errors:** Safe to call even if not started.

**Side effects:** Disconnects Heartbeat. Heroes stop ticking.

**Authority:** Server only.

**Performance:** O(1).

---

### `SimulationService.pause(): ()`

**Purpose:** Temporarily pause simulation without disconnecting. Useful for server-wide events or maintenance.

**Parameters:** None.

**Return type:** `()` (void)

**Side effects:** Sets internal `_paused` flag. Heartbeat still fires but tick logic is skipped.

**Authority:** Server only.

**Performance:** O(1).

---

### `SimulationService.resume(): ()`

**Purpose:** Resume simulation after a pause.

**Parameters:** None.

**Return type:** `()` (void)

**Side effects:** Clears `_paused` flag. Resets accumulator to prevent time-skip burst.

**Authority:** Server only.

**Performance:** O(1).

---

## Private API

### `_tickFrame(dt: number): ()`
The Heartbeat callback. Accumulates dt, processes buckets while accumulator >= STEP. Private because external code must never manually advance the simulation — timing is managed exclusively by Heartbeat.

### `_processBucket(player: Player, bucketIndex: number): ()`
Iterates all heroes in one bucket for one player, calling HeroService.tick() and HeroService.checkStuck(). Private because bucket processing is an internal scheduling detail.

---

## Events Published

None. SimulationService is a scheduler — it drives other services but produces no domain events.

---

## Events Consumed

None. Tick-driven, not event-driven.

---

## Data Ownership

**Owns:** Tick accumulator, bucket counter, paused flag, Heartbeat connection reference.

**May read:** Config.STEP, Config.NUM_BUCKETS, list of connected players.

**Must never mutate:** Hero data, economy data, combat data, or any gameplay state. SimulationService only calls HeroService.tick() — it never modifies hero fields directly.

---

## Dependencies

**Depends on:** HeroService (L4 — tick, checkStuck, getBucket), Config (L1).

**Forbidden:** No depth services (L5). No infrastructure services (L6) except indirect through HeroService. No client modules (L7).

**Circular risk:** None. SimulationService is a pure caller — nothing depends on it.

---

## Error Handling

| Failure Mode | Recovery |
|---|---|
| HeroService.tick() throws | pcall-wrapped per hero; warn and skip to next hero |
| Heartbeat dt spike (lag) | Accumulator caps at MAX_CATCHUP_STEPS to prevent runaway |
| Player disconnects mid-tick | Player removed from iteration on next frame |

**Logging:** `warn("[SimulationService]")` prefix.

---

## Testing

**Unit tests:**
- Accumulator advances correctly with known dt values
- Bucket rotation wraps from NUM_BUCKETS to 1
- Pause prevents tick processing
- Resume resets accumulator

**Integration tests:**
- Full tick cycle with mock HeroService — verify tick() called for correct bucket
- Multi-player iteration — each player's heroes ticked independently

**Edge cases:**
- dt = 0 (no advancement)
- Very large dt (lag spike) — verify max catchup
- Zero heroes (empty buckets)
- Player joins/leaves mid-tick

**Stress tests:**
- 20 players × 30 heroes — tick must complete within 16ms frame budget

---

## Performance Notes

**Complexity:** O(P × B) per tick step, where P = player count and B = heroes per bucket.

**Hot path:** The entire `_tickFrame` → `_processBucket` → `HeroService.tick` chain is the hottest path in the server. Zero allocations permitted.

**Memory:** Negligible — only stores accumulator, bucket index, and connection reference.

**Optimization:** If server load exceeds budget, reduce STEP frequency or increase NUM_BUCKETS to process fewer heroes per frame.
