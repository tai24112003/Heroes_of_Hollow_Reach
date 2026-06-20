# Performance Checklist

> Mandatory performance review for all code in Heroes of Hollow Reach. Targets from `_docs/Engineering/MilestoneBreakdown.md` and `_docs/Standards/ArchitectureRules.md`.

---

## 1. CPU — Tick Budget

| # | Check | Target | Rule |
|---|---|---|---|
| PC-CPU01 | SimulationService.tick total time per frame | < 4ms at 30 heroes per player | M2 DoD |
| PC-CPU02 | HeroService.tick per hero | < 0.13ms (4ms / 30 heroes) | Derived from M2 DoD |
| PC-CPU03 | CombatService.resolveStep per hero in combat | < 0.1ms | PERF-02 |
| PC-CPU04 | ZoneScore calculation per hero per decision | < 0.05ms | Derived |
| PC-CPU05 | EquipScore/ValueRatio per item evaluation | < 0.01ms (simple arithmetic) | Derived |
| PC-CPU06 | Simulation tick rate matches SIM_HZ (2) | Exactly 2 ticks/sec via accumulator | ADR-005 |
| PC-CPU07 | Hero tick rate matches HERO_HZ (1) | 1 full hero pass per second via bucketing | ADR-005 |
| PC-CPU08 | No Heartbeat callbacks outside SimulationService | All tick-driven logic funneled through sim | ADR-005 |

**Verification method:** MicroProfiler with `debug.profilebegin()`/`debug.profileend()` labels.

---

## 2. Memory

| # | Check | Target | Rule |
|---|---|---|---|
| PC-MEM01 | No `{}` table allocations per tick | Zero per-frame allocations in hot path | PERF-01 |
| PC-MEM02 | No `string.format()` or `..` per tick | Zero string allocs in hot path | PERF-01 |
| PC-MEM03 | No `Instance.new()` per tick | Zero instance creation in tick loop | PERF-01, F-05 |
| PC-MEM04 | Hero data table size (persistent fields) | < 500 bytes per hero (estimated) | Derived from 100 KB profile limit |
| PC-MEM05 | Full profile size at 30 heroes | < 100 KB serialized | M6 DoD |
| PC-MEM06 | Relationship data bounded | ≤ MAX_RELATIONSHIPS (8) per hero | PERF-07 |
| PC-MEM07 | EventLog bounded | ≤ MAX_LOG_ENTRIES (200) total | PERF-08 |
| PC-MEM08 | Object pool for hero Models — no leak | Pool returns ≤ 30 active + 10 reserve | PERF-05 |
| PC-MEM09 | Cleanup on player leave releases all player state | 0 references to departed player's data | SVC-07 |
| PC-MEM10 | Client memory under load | < 50 MB total | M5 DoD |

**Verification method:** Memory profiler in Studio (ServerMemory → PlaceMemory). Manual serialization measurement for profile size.

---

## 3. Replication

| # | Check | Target | Rule |
|---|---|---|---|
| PC-REP01 | StateReplicator flush rate | REPLICATE_HZ = 8 (every 125ms) | ADR-008 |
| PC-REP02 | HeroBatchUpdate payload size at 30 heroes | < 2 KB per flush | ADR-008 |
| PC-REP03 | Only dirty heroes included in flush | Dirty-set model — clean heroes skipped | ADR-008 |
| PC-REP04 | Only UI fields serialized | id, hp, state, x, z, moodBand (6 fields) | ADR-008 |
| PC-REP05 | No per-change RemoteEvents | All state changes batched | F-14, NET-06 |
| PC-REP06 | EconomyUpdate frequency | On change, throttled (not per-tick) | API contract |
| PC-REP07 | EventLogEntry fires per event, not per tick | Single fire per log-worthy event | API contract |

**Verification method:** Count `FireClient` calls per second. Measure serialized payload size.

---

## 4. Network Traffic

| # | Check | Target | Rule |
|---|---|---|---|
| PC-NET01 | Total S→C bandwidth per player | < 15 KB/s at steady state (30 heroes) | ADR-008 |
| PC-NET02 | C→S events per player | < 10/sec at normal gameplay | NET-05 |
| PC-NET03 | C→S rate limit per remote per player | 10/sec normal, 1/5sec slow (configurable) | NET-05 |
| PC-NET04 | No client polling — all updates server-pushed | Zero client→server state queries | ADR-014 |
| PC-NET05 | RemoteEvent argument count | Minimal — single table payload preferred | Convention |

**Verification method:** Network Stats in Studio Developer Console. Rate limit counter logs.

---

## 5. Object Count

| # | Check | Target | Rule |
|---|---|---|---|
| PC-OBJ01 | Hero model Instances per hero | ≤ 10 parts/meshes per hero (pooled) | PERF-05 |
| PC-OBJ02 | Total Instance count per player's town | < 500 at 30 heroes | Derived |
| PC-OBJ03 | No orphaned Instances after hero despawn | Object returned to pool or Destroyed | PERF-05 |
| PC-OBJ04 | UI elements per hero | ≤ 3 (healthbar, name, state indicator) | Derived |
| PC-OBJ05 | Total ScreenGui elements | < 200 active frames/labels | Derived |

**Verification method:** Explorer tree count. `workspace:GetDescendants()` count.

---

## 6. Heartbeat & RunService

| # | Check | Target | Rule |
|---|---|---|---|
| PC-HB01 | Only SimulationService connects to Heartbeat | Single entry point for all tick logic | ADR-005 |
| PC-HB02 | No RenderStepped connections on server | Server has no rendering | Convention |
| PC-HB03 | Client RenderStepped used only for camera/visual interpolation | No gameplay logic in RenderStepped | ARCH-01 |
| PC-HB04 | Total Heartbeat time including sim | < 8ms (leaves room for Roblox internals at 60 FPS) | Derived |

**Verification method:** MicroProfiler Heartbeat label.

---

## 7. Garbage Collection

| # | Check | Target | Rule |
|---|---|---|---|
| PC-GC01 | No per-tick table allocations | Zero `{}` in hot path | PERF-01 |
| PC-GC02 | No per-tick string allocations | Zero `..` or `string.format` in hot path | PERF-01 |
| PC-GC03 | No per-tick closure creation | No `function()` definitions inside tick loop | PERF-01 |
| PC-GC04 | Dirty-set reuses tables between flushes | `table.clear()` not `= {}` | Convention |
| PC-GC05 | EventBus payloads reuse pre-allocated tables where possible | Avoid creating new table per fire | PERF-01 |

**Verification method:** MicroProfiler GC markers. Manual code review for allocation patterns.

---

## 8. Pathfinding & Movement

| # | Check | Target | Rule |
|---|---|---|---|
| PC-PF01 | No `PathfindingService` in MVP | Movement is position-lerp, not physics-based | PERF-02 |
| PC-PF02 | Hero position updates are simple arithmetic | `pos = pos + dir * speed * dt` | ADR-006 |
| PC-PF03 | No raycasting per tick per hero | Not used in MVP combat model | PERF-02 |
| PC-PF04 | Zone-to-zone travel uses predefined distances | Lookup table, not runtime pathfinding | Derived from config-driven |

**Verification method:** Code review — verify no PathfindingService or Raycast calls in tick loop.

---

## 9. Simulation Scaling

| # | Check | Target | Rule |
|---|---|---|---|
| PC-SC01 | Bucketing distributes heroes across BUCKET_COUNT (4) frames | Even distribution: 30 / 4 ≈ 7–8 heroes per bucket | ADR-005 |
| PC-SC02 | Tick budget at 10 players × 30 heroes | < 40ms total (4ms × 10 players) | Derived |
| PC-SC03 | Tick budget at 20 players × 30 heroes | < 80ms total — may exceed budget, document ceiling | Derived |
| PC-SC04 | Depth services add < 1ms per player to tick | MoodService, RelationshipService, GoalService, FameService combined | Derived |
| PC-SC05 | Hero count increase is linear, not quadratic | No O(n²) hero-to-hero interactions in tick | Convention |

**Verification method:** MicroProfiler under load with multiple test clients.

---

## 10. Stress Cases

| # | Check | Scenario | Expected Behavior |
|---|---|---|---|
| PC-ST01 | 30 heroes, all in combat simultaneously | Tick < 4ms, no frame drops | Worst-case tick budget |
| PC-ST02 | 30 heroes, all shopping simultaneously | Equipment AI evaluates all items without lag | Worst-case shop calculation |
| PC-ST03 | Player rapid-fires C→S events (exploit attempt) | Rate limiter silently drops excess, no server lag | NET-05 |
| PC-ST04 | All 30 heroes defeated simultaneously | 30 hospitalization events + 30 state changes | Batch handling |
| PC-ST05 | Autosave triggers during heavy tick | Save does not block tick (uses pcall + async) | ADR-007 |
| PC-ST06 | Player disconnects during save | BindToClose completes save within 30s budget | ADR-007 |
| PC-ST07 | EventBus receives 100 events in one tick | pcall isolation prevents cascade | ADR-004 |
| PC-ST08 | Profile at 30 heroes with max relationships and full log | Serialized < 100 KB | M6 DoD |
| PC-ST09 | 20 concurrent players (server capacity test) | Server tick remains under 100ms total | Scaling target |
| PC-ST10 | Single hero with maximum gear, max level, max fame | No overflow, no NaN in calculations | Edge case |

**Verification method:** Automated stress test scripts in Studio with simulated load.

---

## Performance Budget Summary

| Resource | Budget | Source |
|---|---|---|
| Tick time (30 heroes, 1 player) | < 4ms | M2 DoD |
| Tick time (30 heroes, 10 players) | < 40ms | Derived |
| Tick time (30 heroes, 20 players) | < 80ms | Derived (ceiling) |
| Profile size (30 heroes) | < 100 KB | M6 DoD |
| S→C bandwidth per player | < 15 KB/s | ADR-008 |
| HeroBatchUpdate payload | < 2 KB | ADR-008 |
| Client memory | < 50 MB | M5 DoD |
| Client FPS (30 visible heroes) | 60 FPS | M5 DoD |
| Profile load time | < 500ms | M1 DoD |
| Profile save time | < 500ms | M1 DoD |
| Data module load time | < 10ms total | M1 DoD |
