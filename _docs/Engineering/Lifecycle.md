# Lifecycle Definitions

> Complete state transitions for every major entity in the game.

---

## Player Lifecycle

```
[Connect] → Loading → Active → Saving → [Disconnect]
                                  ↓
                              Prestige → Active (reset)
```

| State | Entry | Actions | Exit |
|---|---|---|---|
| **Loading** | `Players.PlayerAdded` | DataService.loadProfile; distribute state to services; initial flush | → Active (on success) or → Error Screen (on failure) |
| **Active** | Profile loaded | Simulation ticks heroes; player interacts via UI; auto-save at AUTO_SAVE_INTERVAL_S | → Saving (on leave or shutdown) / → Prestige (on prestige) |
| **Prestige** | `PrestigeService.prestige()` | Reset heroes/town/economy; preserve legacy; increment prestigeCount; keep one hero | → Active (with reset state) |
| **Saving** | `Players.PlayerRemoving` or `BindToClose` | Collect all service state; DataService.saveProfile; release session lock; cleanup runtime | → [Disconnect] |

---

## Hero Lifecycle

```
[Spawn] → Resting ⇄ Shopping → Travelling → Hunting → Retreating → Resting
                                                ↓
                                         Hospitalized → Resting
                                                          ↓
                                                     [Removal]
```

### FSM State Transitions

| From | To | Trigger | Actions |
|---|---|---|---|
| **[Spawn]** | Resting | `SpawnerService.tryArrival()` | Generate ID, roll name/class/traits/personality/wealth; set base stats; assign goals; fire HeroArrived |
| Resting | Shopping | HP recovered + decideNext() says hero has equipment needs | Begin EquipmentAI.wantsToBuy() evaluation |
| Resting | Travelling | HP recovered + decideNext() says no shopping needed | chooseZone(); set stateData.zoneId |
| Shopping | Travelling | Shopping complete (bought or no affordable upgrades) | chooseZone(); set stateData.zoneId |
| Shopping | Resting | Rare: no zones available | Return to rest |
| Travelling | Hunting | Arrived at zone | Begin combat resolution |
| Travelling | Resting | Interrupted (zone became unavailable) | Return to town |
| Hunting | Retreating | HP < RETREAT_PCT × maxHp | Begin returning to town |
| Hunting | Hospitalized | HP = 0 | CombatService.hospitalize(); set hospitalEndTime; fire HeroDefeated |
| Hunting | Resting | Zone cleared or hunt duration complete | Return to town; autoRepair |
| Retreating | Resting | Reached town | EconomyService.autoRepair(); reset stateData |
| Hospitalized | Resting | `os.clock() ≥ hospitalEndTime` | Restore HP to partial; clear hospitalEndTime |
| **Any** | **[Removal]** | `HeroService.remove()` | Clean up relationships; disband party if in one; remove from roster |

### Hero Stat Changes Through Lifecycle

| Phase | Stats Changed | By |
|---|---|---|
| Spawn | All stats set from class template | SpawnerService, HeroService |
| Resting | hp regenerates toward maxHp | HeroService.tick (HP_REGEN_RATE) |
| Shopping | equipment slots updated; gold decremented | EconomyService.buyItem |
| Hunting | hp decremented (combat damage); gold incremented (monster kills); xp incremented | CombatService |
| Retreating | equipment.condition decremented | CombatService.applyWear |
| Hospitalized | hp set to 0; mood decremented | CombatService.hospitalize, MoodService |
| Level Up | maxHp/atk/def/spd/crit incremented; possibly rank change | HeroService (on xp ≥ threshold) |

---

## Monster Lifecycle

Monsters are stateless templates — no runtime lifecycle. Combat encounters use template data directly.

```
[Template Loaded] → [Referenced by Zone] → [Instantiated per combat step] → [Destroyed after step]
```

| Phase | Trigger | Actions |
|---|---|---|
| **Template Load** | Phase 1 Data/Monsters.lua loads | Template exists in memory, read-only |
| **Combat Reference** | CombatService.resolveStep() | Read monster stats from template; compute damage/rewards |
| **Kill** | Hero wins combat step | Award gold (random in goldMin–goldMax), xp; roll loot table; fire HeroKilledMonster |
| **Hero Defeat** | Monster wins combat step | Fire HeroDefeated; hero enters Hospitalized |

Monsters have no persistent state. Each combat step is a fresh calculation against the template.

---

## Building Lifecycle

```
[Init Default] → Level 1 → Level 2 → ... → Max Level
```

| State | Entry | Actions | Exit |
|---|---|---|---|
| **Init** | Player first joins (profile template) | Create 8 buildings at level 1 | → Level 1 |
| **Level N** | Stable state | Provides services at current level (shop stock, repair speed, etc.) | → Level N+1 (on upgrade) |
| **Upgrade** | `TownService.upgradeBuilding()` | Validate prerequisites; deduct gold cost; increment level; fire BuildingUpgraded | → Level N+1 |
| **Max Level** | level = MAX_BUILDING_LEVEL | No further upgrades available | Terminal state |

Buildings are never destroyed or removed. They persist across sessions. On prestige, buildings reset to level 1.

---

## Dungeon Lifecycle

Dungeons are static templates. The dungeon *run* has a lifecycle tracked by Party state.

```
[Template Loaded] → [Party Enters] → Room 1 → Room 2 → ... → Boss Room → [Complete/Retreat]
```

| Phase | Trigger | Actions |
|---|---|---|
| **Template Load** | Phase 1 Data/Dungeons.lua loads | Template exists in memory |
| **Party Entry** | `PartyService.tryForm()` creates party with dungeonId | Party state = Forming → Exploring |
| **Room Progression** | `PartyService.tickRoom()` | Resolve combat against room monsters; advance room counter |
| **Boss Fight** | room = roomCount - 1 | Resolve combat against bossId monster | 
| **Completion** | Boss defeated | Distribute rewards; fire BossKilled, DungeonCleared; return heroes to town |
| **Retreat** | Too many party member defeats | Partial rewards; return heroes to town |

The dungeon template itself never changes. Party.room tracks progression.

---

## Quest (Goal) Lifecycle

```
[Template Selected] → Assigned → In Progress → Completed → [New Goal Assigned]
```

| State | Entry | Actions | Exit |
|---|---|---|---|
| **Assignment** | `GoalService.assignInitial()` on hero arrival or goal completion | Select from Data/Goals weighted by class/traits; set progress = 0 | → In Progress |
| **In Progress** | Active on hero | `GoalService.progress()` increments progress on matching events | → Completed (when progress ≥ target) |
| **Completed** | progress ≥ target | Fire GoalCompleted; mood boost; fame gain; log entry | → [New Goal Assigned] or removed |

Goals are embedded in the Hero table. A hero has at most 3 active goals. On completion, a new goal may be assigned to fill the slot.

---

## Relationship Lifecycle

```
[First Interaction] → Created (score = 0) → Updated → [Pruned or Hero Removed]
```

| State | Entry | Actions | Exit |
|---|---|---|---|
| **Creation** | `RelationshipService.tickSocial()` detects two heroes interacting for first time | Create RelData entry in both heroes' relationship maps; score = 0 | → Active |
| **Active** | Ongoing interactions | Score adjusted by shared hunts, dungeon runs, competition; lastInteraction updated | → Pruned (if score near 0 and cap reached) / → Removed (if hero removed) |
| **Friendship** | score ≥ 25 | Mood bonus when together; prefer same zones | Continues updating |
| **Rivalry** | score ≤ -25 | Mood penalty when together; avoid same zones | Continues updating |
| **Pruning** | Hero has > MAX_RELATIONSHIPS (8) and a new interaction occurs | Remove weakest relationship (closest to score 0) | Entry deleted from both heroes |
| **Hero Removal** | One hero removed from roster | Delete all RelData entries referencing removed hero | Entry deleted |

Relationships are bidirectional — if A→B exists, B→A must also exist with the same score. RelationshipService is responsible for maintaining this invariant.

---

## Save Profile Lifecycle

```
[First Join] → Created → Active (auto-saved) → [Leave: Final Save] → Dormant
                                                                         ↓
                                                                    [Rejoin] → Loaded → Active
```

| State | Entry | Actions | Exit |
|---|---|---|---|
| **Created** | First-time player joins | ProfileStore creates from template; schemaVersion = CURRENT | → Active |
| **Loaded** | Returning player joins | ProfileStore loads; apply migrations if needed; reconcile defaults | → Active |
| **Active** | Player is in-game | Auto-save every AUTO_SAVE_INTERVAL_S (60s); services mutate runtime state | → Final Save (on leave/shutdown) |
| **Final Save** | Player leaves or server shuts down | Collect all service state; write to ProfileStore; release session lock | → Dormant |
| **Dormant** | Player offline | Data sits in DataStore; session lock released | → Loaded (on rejoin) |
| **Prestige Reset** | `PrestigeService.prestige()` | Reset heroes/town/economy sections; preserve legacy and monetization; save immediately | → Active (reset state) |
| **Soft Reset** | `DataService.softReset()` | Reset to template defaults; preserve monetization and legacy | → Active (fresh state) |

### Session Locking

| Scenario | Behavior |
|---|---|
| Player joins Server A | Server A acquires session lock |
| Player joins Server B while locked to A | Server B waits for lock release (ProfileStore handles) |
| Server A crashes without releasing lock | Lock expires after ProfileStore timeout (~30 min); Server B can then acquire |
| Player leaves normally | Lock released immediately after final save |

---

## Simulation Lifecycle

```
[Server Start] → Initializing → Running → [Shutdown]
```

| State | Entry | Actions | Exit |
|---|---|---|---|
| **Initializing** | Server script begins | Phase 1–4 init; no ticking | → Running (Phase 5) |
| **Running** | `SimulationService.start()` | Heartbeat-driven tick loop; heroes bucketed and processed each frame | → Shutdown |
| **Shutdown** | `BindToClose` triggered | Stop tick loop; stop spawner; final flush; save all profiles | → [Server Destroyed] |

### Per-Player Simulation States

| State | When | Behavior |
|---|---|---|
| **Not Ticking** | Before profile loaded | Player's heroes not in any bucket |
| **Ticking** | Profile loaded, simulation running | Heroes assigned to buckets; ticked at HERO_HZ |
| **Paused** | (Future: admin command) | Heroes remain in buckets but tick is skipped |
| **Stopped** | Player leaving; cleanup in progress | Heroes removed from buckets; no more ticks |
