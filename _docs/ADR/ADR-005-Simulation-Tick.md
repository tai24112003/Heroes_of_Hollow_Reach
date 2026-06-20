# ADR-005: Bucketed Simulation Tick Architecture

## Status

**Accepted**

---

## Context

The game simulates 5–30+ heroes per player continuously: each hero has a state machine that advances every tick (zone selection, combat, shopping, travelling, resting). On a Roblox server hosting multiple players, that means potentially hundreds of hero ticks per frame. Processing all heroes in a single Heartbeat callback creates frame-time spikes that cause visible stuttering. The game needs a simulation architecture that distributes load across frames while maintaining correct behavior.

---

## Decision

Use a fixed-timestep accumulator with hero bucketing:

1. `RunService.Heartbeat` fires every frame (~16ms at 60fps).
2. An accumulator collects dt. When `accumulator >= STEP` (where STEP = 1/SIM_HZ), one simulation step runs.
3. Heroes are divided into `BUCKET_COUNT` groups. Each step processes one bucket, rotating cyclically.
4. Each hero's tick advances its FSM state (Resting → Shopping → Travelling → Hunting → Retreating/Hospitalized).
5. After FSM processing, `checkStuck()` detects and recovers blocked heroes.

Default tuning: SIM_HZ = 2, HERO_HZ = 1, BUCKET_COUNT = 4. This means each hero is ticked approximately once per second, spread across 4 frames per cycle.

---

## Alternatives Considered

### 1. Per-Hero Heartbeat Connections

Each hero gets its own `RunService.Heartbeat:Connect()` callback.

**Rejected because:** 30 heroes × N players = potentially hundreds of individual Heartbeat connections. Each connection has overhead in Roblox's event dispatch. More critically, all connections fire in the same frame, creating a single spike rather than distributing load. This also makes it impossible to control tick order or rate.

### 2. Task.spawn Per Hero (Coroutine Model)

Each hero runs in its own coroutine, yielding with `task.wait(interval)`.

**Rejected because:** Coroutines have higher per-instance overhead than a simple table iteration. The scheduler is non-deterministic — heroes tick in unpredictable order. Debugging is harder because each hero has its own call stack. And coroutines that yield during DataStore operations or events create subtle concurrency bugs.

### 3. Full-Frame Processing (All Heroes Every Frame)

Process every hero every Heartbeat frame, relying on the work being fast enough.

**Rejected because:** At 60fps, this runs 60 × 30 = 1,800 hero ticks per second per player. Combat resolution, zone scoring, and equipment AI are not trivial — even at 0.1ms per hero, 30 heroes = 3ms per frame, leaving only 13ms for everything else. Bucketing reduces this by BUCKET_COUNT, providing a safety margin.

---

## Consequences

**Advantages:**
- Consistent frame time: load is distributed across BUCKET_COUNT frames.
- Configurable: adjusting SIM_HZ or BUCKET_COUNT changes simulation density without code changes.
- Deterministic: heroes are processed in a predictable order.
- One Heartbeat connection total, not one per hero.

**Trade-offs:**
- Heroes in different buckets are slightly out of sync (by up to STEP × BUCKET_COUNT seconds).
- Two heroes in the same zone but different buckets might see stale state from each other.
- Fixed-timestep can fall behind if a tick takes longer than STEP, causing "catch-up" spikes.

**Limitations:**
- Not suitable for frame-accurate physics or real-time combat. But this game uses stat-based combat, not physics.
- The accumulator model assumes ticks are cheap relative to STEP. If a single hero's tick takes >STEP ms, the system falls behind.

**Future risks:**
- At 50+ heroes per player, even bucketed ticks may exceed frame budget. Adaptive tick-rate scaling (reducing SIM_HZ under load) is not yet designed.
- MicroProfiler labeling for tick-loop hot paths is deferred to M6 (Polish).

---

## Impact

**Affected services:** SimulationService (master tick), HeroService (tick + checkStuck), CombatService (resolveStep called during Hunting), SpawnerService (arrival check on separate timer).

**Affected data:** Hero state and stateData are mutated during tick. StateReplicator is notified via `mark()`.

**Affected APIs:** `SimulationService.start()`, `SimulationService.stop()`, `HeroService.tick()`, `HeroService.getBucket()`.

**Affected documentation:** `_docs/Architecture/SimulationLoop.md`, `_docs/Data/Config.md` (SIM_HZ, HERO_HZ, BUCKET_COUNT).

**Affected milestones:** M2 (SimulationService implementation, F-13).

---

## Future Reconsideration

Revisit if:
- Performance profiling shows ticks consistently exceeding budget at target hero counts.
- The game adds real-time visual combat that requires frame-accurate simulation.
- Adaptive tick-rate scaling is needed (reduce SIM_HZ when CPU budget is exceeded).

---

## References

- `_docs/Architecture/SimulationLoop.md` — Master tick diagram, bucketing strategy, tick frequencies
- `_docs/Standards/ArchitectureRules.md` — ARCH-09, PERF-01, PERF-03, PERF-04
- `_docs/Data/Config.md` — SIM_HZ, HERO_HZ, BUCKET_COUNT constants
- `_docs/Engineering/FeatureImplementationOrder.md` — F-13 (SimulationService)
