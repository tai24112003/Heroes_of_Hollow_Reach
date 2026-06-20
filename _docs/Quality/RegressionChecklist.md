# Regression Checklist

> Re-test scenarios to verify that changes do not break existing functionality. Organized by system. Run the applicable sections whenever a feature is modified.

---

## How to Use This Checklist

1. Identify which system(s) your change touches.
2. Run ALL regression checks for those systems.
3. If your change touches a cross-cutting concern (EventBus, DataService, Config), run ALL sections.
4. If your change touches a Core (L4) service, also run all Depth (L5) sections that depend on it.

### Dependency Impact Map

| If You Changed... | Also Retest... |
|---|---|
| Types.lua / Enums.lua | ALL systems |
| Config.lua / ServerConfig.lua | ALL systems |
| EventBus | ALL systems that subscribe to events |
| DataService | Persistence (Section 6), ALL save/load behavior |
| HeroService | Combat, Economy, Simulation, Mood, Relationships, Goals |
| CombatService | Hero (retreat/hospitalize), Economy (gold/XP drops) |
| EconomyService | Hero (shopping), Equipment AI, Town |
| SimulationService | Hero, Combat (tick scheduling) |
| StateReplicator | Networking (Section 7) |
| MoodService | Hero (ZoneScore moodFactor), Economy (spending) |
| RelationshipService | Goals (relationship-based goals), EventLog |
| GoalService | Fame (goal completion fame), EventLog |
| FameService | Economy (shop discounts) |

---

## 1. Hero System Regression

| # | Scenario | Expected | Verifies |
|---|---|---|---|
| RG-H01 | Hero spawns with correct class and initial stats | Stats match ClassData defaults for class | HeroService.spawnHero |
| RG-H02 | Hero transitions: Resting → Shopping → Travelling → Hunting → Retreating → Hospitalized → Resting | Each transition occurs at correct condition | FSM (ADR-006) |
| RG-H03 | Hero cannot skip FSM states (e.g., Resting → Hunting directly) | Transition rejected, hero stays in current state | FSM validation |
| RG-H04 | Hero at low HP retreats (not at 0 HP) | Retreat triggered at HP ≤ RETREAT_HP_PCT × maxHp | HeroService.tick |
| RG-H05 | Defeated hero enters Hospitalized state with correct timer | Timer matches HOSPITAL_BASE_TICKS | HeroService |
| RG-H06 | Hospital timer expires → hero transitions to Resting | State changes, HP restored | HeroService |
| RG-H07 | Level up at XP threshold with correct stat gains | Stats increase per ClassData growth rates | HeroService.awardXP |
| RG-H08 | Rank promotion at correct levels | Rookie→Veteran→Elite→Legendary at documented thresholds | HeroService |
| RG-H09 | ZoneScore selects appropriate zone for hero level | Low-level heroes avoid high-tier zones | HeroService.chooseZone |
| RG-H10 | Stuck hero detected and recovered | Hero in same state > STUCK_THRESHOLD_TICKS transitions to Resting | HeroService.tick |
| RG-H11 | Hero cap enforced | No hero spawned when count ≥ heroCap | HeroService.spawnHero |
| RG-H12 | Hero IDs are unique strings | No duplicate IDs across all heroes | HeroService |

---

## 2. Combat System Regression

| # | Scenario | Expected | Verifies |
|---|---|---|---|
| RG-C01 | Combat resolves with correct damage calculation | Damage matches formula in API contract | CombatService.resolveStep |
| RG-C02 | Hero kills monster → gold and XP awarded | Amounts match MonsterData for that monster | CombatService |
| RG-C03 | Monster kills hero → hero enters Retreating/Hospitalized | HP ≤ 0 triggers defeat flow | CombatService → HeroService |
| RG-C04 | Crit chance applies correctly | Crit rate matches hero stat, crit multiplier applied | CombatService |
| RG-C05 | Gear condition decreases after combat | Condition reduced by WEAR_PER_HUNT per hunt | CombatService → EquipmentService |
| RG-C06 | Combat with broken gear (condition 0) | Reduced stats or no stat bonus from broken item | CombatService |
| RG-C07 | HeroDefeated event fires with correct payload | heroId, monsterId, zoneId present and typed | EventBus |
| RG-C08 | MonsterKilled event fires with correct payload | heroId, monsterId, goldReward, xpReward present | EventBus |
| RG-C09 | No combat calculation produces NaN | All division guarded, all results finite | ERR-04, ERR-05 |
| RG-C10 | Combat at max level hero vs. min-tier monster | No overflow, correct damage, correct rewards | Edge case |

---

## 3. Economy System Regression

| # | Scenario | Expected | Verifies |
|---|---|---|---|
| RG-E01 | Gold enters system ONLY via monster drops | No other gold source exists | Economy model |
| RG-E02 | Gold exits via gear purchase | Hero gold decreases, shop gold increases | EconomyService |
| RG-E03 | Gold exits via repair fee | Hero gold decreases by REPAIR_COST_MULT × baseValue | EconomyService |
| RG-E04 | Gold exits via hospital fee | Hero gold decreases by HOSPITAL_FEE formula | EconomyService |
| RG-E05 | Gold conservation holds over 5-min session | Total gold in = total gold out + total gold held | EconomyService |
| RG-E06 | SetItemPrice updates price server-side | New price reflected in shop data and next EconomyUpdate | EconomyService |
| RG-E07 | SetItemPrice with invalid price rejected | Price < 0, price > MAX, non-number: silently dropped | NET-02, NET-03 |
| RG-E08 | EquipmentAI buys items with ValueRatio ≥ MIN_VALUE_RATIO | Hero purchases items meeting threshold | EquipmentAI |
| RG-E09 | EquipmentAI skips overpriced items | Items with ValueRatio < MIN_VALUE_RATIO not purchased | EquipmentAI |
| RG-E10 | Hero with 0 gold cannot purchase | Purchase rejected, hero remains in Shopping | EconomyService |
| RG-E11 | Item stock decreases after purchase | Stock count accurate, out-of-stock items unpurchasable | EconomyService |
| RG-E12 | EconomyUpdate fires with correct payload | gold, shopStock, fairPriceBands present | StateReplicator |

---

## 4. Relationship System Regression

| # | Scenario | Expected | Verifies |
|---|---|---|---|
| RG-R01 | Two heroes in same zone → relationship forms | Relationship created after shared zone ticks | RelationshipService |
| RG-R02 | Relationship affinity increases over time | Affinity value grows with shared zone presence | RelationshipService |
| RG-R03 | Relationship count capped at MAX_RELATIONSHIPS | 9th relationship rejected or weakest pruned | PERF-07 |
| RG-R04 | Relationship data persists across save/load | Relationships survive profile round-trip | DataService |
| RG-R05 | RelationshipFormed event fires with correct payload | heroId1, heroId2, affinity present | EventBus |
| RG-R06 | Removing one hero cleans up their relationships | No orphaned relationship records | Cleanup |

---

## 5. Dungeon System Regression

| # | Scenario | Expected | Verifies |
|---|---|---|---|
| RG-D01 | Party forms from Legendary heroes only | Non-Legendary heroes rejected | PartyService |
| RG-D02 | Party size matches PARTY_SIZE config | Correct number of heroes in party | PartyService |
| RG-D03 | Dungeon rooms progress sequentially | Room counter increments per cleared room | DungeonService |
| RG-D04 | Boss fight resolves with correct reward split | Gold split evenly, XP to all, loot per survivor roll | DungeonService |
| RG-D05 | Dungeon completion event fires | DungeonCompleted event with correct payload | EventBus |
| RG-D06 | Party members return to normal FSM after dungeon | Heroes transition back to Resting | HeroService |
| RG-D07 | Hero death in dungeon doesn't crash party processing | Remaining party members continue | DungeonService |

---

## 6. Save System Regression

| # | Scenario | Expected | Verifies |
|---|---|---|---|
| RG-S01 | Fresh player gets template profile | All fields at documented defaults | DataService.loadProfile |
| RG-S02 | Save → load round-trip preserves all fields | Every field type and value matches | DataService |
| RG-S03 | Autosave triggers at AUTOSAVE_INTERVAL | Save fires on schedule without blocking tick | DataService |
| RG-S04 | BindToClose saves all active profiles | All connected players' data persisted | DataService |
| RG-S05 | Session locking rejects duplicate session | Second join attempt rejected cleanly | ProfileStore |
| RG-S06 | Save failure → read-only mode | Player notified, no data mutation | ERR-06 |
| RG-S07 | Schema version mismatch triggers migration | Old profile upgraded to current schema | DataService |
| RG-S08 | Profile at max size (30 heroes, full data) serializes < 100 KB | Measured payload within budget | M6 DoD |
| RG-S09 | Player leave triggers cleanup | All state for player freed, no memory leak | SVC-07 |
| RG-S10 | Save during heavy tick does not block simulation | Save is async (pcall), tick continues | ADR-007 |

---

## 7. Networking Regression

| # | Scenario | Expected | Verifies |
|---|---|---|---|
| RG-N01 | HeroBatchUpdate fires at REPLICATE_HZ (8/sec) | Steady 8 fires/sec, no burst or skip | StateReplicator |
| RG-N02 | Only dirty heroes included in batch | Clean heroes produce no payload | StateReplicator |
| RG-N03 | Payload contains only UI fields | id, hp, state, x, z, moodBand — no internal fields | ADR-008 |
| RG-N04 | EconomyUpdate fires on economy change | Gold, stock, price updates pushed | StateReplicator |
| RG-N05 | EventLogEntry fires per log event | Single fire per event, correct payload | StateReplicator |
| RG-N06 | Rate limit blocks excess C→S events | > 10/sec silently dropped | NET-05 |
| RG-N07 | Invalid RemoteEvent arguments rejected | Bad type, bad range, bad owner: silently discarded | NET-02, NET-03 |
| RG-N08 | Client disconnection during flush | No error, lost events replaced by next flush | ADR-014 |

---

## 8. Simulation Regression

| # | Scenario | Expected | Verifies |
|---|---|---|---|
| RG-SIM01 | SimulationService ticks at SIM_HZ (2/sec) | Accumulator fires exactly 2 times per second | ADR-005 |
| RG-SIM02 | Bucketing distributes heroes across BUCKET_COUNT frames | Even distribution, no heroes skipped | ADR-005 |
| RG-SIM03 | Tick budget < 4ms at 30 heroes | MicroProfiler confirms | M2 DoD |
| RG-SIM04 | Depth services run after core in tick | Mood, Relationship, Goal, Fame after Hero, Combat | Init order |
| RG-SIM05 | Player join initializes simulation state | Heroes, economy, town loaded and ticking | DataService → SimulationService |
| RG-SIM06 | Player leave stops simulation for that player | No tick processing for departed player | SimulationService |
| RG-SIM07 | Multiple players simulated independently | Player A's state changes don't affect Player B | ARCH-10 |
| RG-SIM08 | Frame spike (dt > 0.5s) handled gracefully | Accumulator caps iterations, no runaway tick | ADR-005 |

---

## 9. Mood System Regression

| # | Scenario | Expected | Verifies |
|---|---|---|---|
| RG-MD01 | Mood value changes based on documented events | Each event modifies mood by correct delta | MoodService |
| RG-MD02 | Mood clamped to 0–100 range | Values below 0 clamp to 0, above 100 to 100 | MoodService |
| RG-MD03 | Mood band derived correctly | Happy (75-100), Content (45-74), Low (20-44), Miserable (0-19) | MoodService |
| RG-MD04 | moodFactor affects ZoneScore | Happy heroes (×1.2) choose riskier zones than Miserable (×0.5) | HeroService.chooseZone |
| RG-MD05 | moodFactor affects spending | Happy heroes buy more; Miserable barely shop | EconomyService |
| RG-MD06 | Mood persists across save/load | Mood value survives round-trip | DataService |

---

## 10. Goal System Regression

| # | Scenario | Expected | Verifies |
|---|---|---|---|
| RG-GL01 | Heroes receive 1–3 goals on arrival | Goals assigned from GoalData pool | GoalService |
| RG-GL02 | Goal progress updates on relevant events | MonsterKilled increments kill goals, etc. | GoalService |
| RG-GL03 | Goal completion fires GoalCompleted event | Correct heroId, goalId in payload | EventBus |
| RG-GL04 | Completed goal removed from active list | Hero's active goal count decreases | GoalService |
| RG-GL05 | Goals persist across save/load | Active goals and progress survive round-trip | DataService |

---

## 11. Fame System Regression

| # | Scenario | Expected | Verifies |
|---|---|---|---|
| RG-FM01 | Fame increases from documented sources | Goal completion, dungeon clear, etc. add fame | FameService |
| RG-FM02 | Fame accumulates correctly (no double-counting) | Each event adds fame exactly once | FameService |
| RG-FM03 | Shop discount scales with fame | Higher fame → higher discount (clamped) | EconomyService |
| RG-FM04 | Fame persists across save/load | Fame value survives round-trip | DataService |

---

## 12. EventLog System Regression

| # | Scenario | Expected | Verifies |
|---|---|---|---|
| RG-EL01 | Log entries created for all documented event types | Each event type produces a log entry | EventLogService |
| RG-EL02 | Categories assigned correctly | Combat events → "Combat", Economy → "Economy", etc. | EventLogService |
| RG-EL03 | Log capped at MAX_LOG_ENTRIES (200) | 201st entry evicts oldest non-Legendary | PERF-08 |
| RG-EL04 | Legendary entries survive pruning | Legendary flagged entries not evicted | EventLogService |
| RG-EL05 | EventLog persists across save/load | Log entries survive round-trip | DataService |
| RG-EL06 | EventLogEntry remote fires with correct payload | Entry data matches log content | StateReplicator |
