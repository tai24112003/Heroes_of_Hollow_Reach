# Performance & Risk Mitigation

---

## Tick Frequency Guidelines

| System | Frequency | Why |
|---|---|---|
| Hero AI / combat | High (several Hz) | Core loop responsiveness |
| Zone re-score | On leaving town only | No need to score every tick |
| Economy / goals | Event-driven | Fire on the bus |
| Mood & relationships | Very low (5–30s) | Slow-moving; cheap to defer |
| Spawner check | Timer (10 min) | Population growth |
| Persistence | Periodic + on-leave | Safety vs. DataStore limits |

### Performance Guardrails

- No table allocations in the hot tick loop.
- Combat is arithmetic on stats — never spawn parts for offscreen hunting.
- Only render visible heroes.
- The Zone Score runs once per town departure, not per tick, so its cost is negligible.
- Profile with the MicroProfiler.

---

## Technical Risks & Mitigations

| Risk | Impact | Mitigation |
|---|---|---|
| Hero count perf | Frame drops | Batched ticks, stat combat, zone-score on departure only |
| Replication firehose | Ping spikes at 30+ heroes | State Replicator batches updates at REPLICATE_HZ (see [12_NetworkArchitecture](12_NetworkArchitecture.md)) |
| Economy exploits | Price abuse / inflation | Value Ratio gate + 3 gold sinks + server authority |
| DataStore limits/failures | Lost progress | Session locks, retries, BindToClose, capped payloads |
| Save bloat | Slow/failed saves | Ids & deltas, capped log, schema versioning |
| Emergent runaway | Mood/fame/goal spam | Low tick rates, decay, thresholds, event de-dupe |
| Stuck / lost heroes | Slot held forever | Per-state watchdog returns hero to town (see [04_HeroService](04_HeroService.md)) |
| Cross-system edge cases | Two features collide | Legacy repair relief, party-safe & hospital-exempt failsafe, fame floor |
| Prestige data loss | Legacy wiped on reset | Legacy in a separate never-reset profile section |

---

## Related Documents

- **Required Reading Before Editing:** [01_ProjectArchitecture](01_ProjectArchitecture.md)
- **Frequently Used Together:** [12_NetworkArchitecture](12_NetworkArchitecture.md), [13_ConfigSystem](13_ConfigSystem.md)
- **Never Edit Without Reading:** [01_ProjectArchitecture](01_ProjectArchitecture.md)
