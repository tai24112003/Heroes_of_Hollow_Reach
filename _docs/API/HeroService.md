# HeroService — API Contract

> **Layer:** 4 (Core) | **Init Phase:** 3 | **Authority:** Server

---

## Purpose

HeroService owns the hero lifecycle: the roster of heroes, the FSM state machine, state transitions, zone selection AI, stuck-hero detection, and the per-hero tick logic. It is the central nervous system of the simulation.

**Responsibilities:**
- Create, store, retrieve, and remove heroes (per player)
- Execute the hero AI FSM (Resting → Shopping → Travelling → Hunting → Retreating → Hospitalized)
- Run the zone selection algorithm on departure
- Detect and recover stuck heroes
- Bucket heroes for SimulationService scheduling
- Provide hero snapshots for prestige (Hall of Legends)

**Ownership:** Hero table, hero state transitions, hero roster membership.

**Dependencies:** Types (L0), Config (L1), Data/Zones (L3), Data/Classes (L3), EventBus (L6), TownService (L4 — hero cap), EconomyService (L4 — shopping/repair), CombatService (L4 — resolveStep during Hunting), EquipmentAI (L2 — buy decisions during Shopping).

**Initialization:** Phase 3. Loads hero roster from DataService-provided profile data. Registers the tick handler but does NOT start ticking (SimulationService starts ticking in Phase 5).

---

## Public API

---

### `HeroService.init(player: Player, savedHeroes: { Hero }): ()`

**Purpose:** Initialize per-player hero state from saved data.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player whose heroes are being loaded |
| savedHeroes | { Hero } | Array of hero tables from DataService profile |

**Return type:** `()` (void)

**Possible errors:** None under normal operation. Warns if savedHeroes contains invalid hero shapes.

**Side effects:** Populates internal `_heroes[player]` table. Assigns each hero a bucket index for simulation scheduling.

**Authority:** Server only.

**Thread safety:** Called once per player during Phase 3 init. Not concurrent-safe — must not be called again for the same player.

**Performance:** O(N) where N = number of saved heroes. Runs once per player join.

**Example usage:**
```lua
-- Called by DataService during player join
local profile = DataService.getProfile(player)
HeroService.init(player, profile.heroes)
```

---

### `HeroService.transition(hero: Hero, newState: string): ()`

**Purpose:** The ONLY approved way to change a hero's FSM state. Stamps the state timer for stuck detection.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| hero | Hero | The hero whose state is changing |
| newState | string | Target state: "Resting", "Shopping", "Travelling", "Hunting", "Retreating", "Hospitalized" |

**Return type:** `()` (void)

**Possible errors:** Warns if newState is not a valid state string. Does not throw.

**Side effects:** Sets `hero.state` and `hero.stateData.stateStartTime`. Marks hero dirty via StateReplicator.

**Authority:** Server only.

**Thread safety:** Must be called from the simulation tick thread or during init. Single-writer guarantee (only HeroService should call).

**Performance:** O(1). Called frequently (every state change).

**Example usage:**
```lua
HeroService.transition(hero, "Travelling")
```

---

### `HeroService.tick(hero: Hero, dt: number): ()`

**Purpose:** Advance one hero's FSM by one simulation step. Dispatches to per-state logic (rest/shop/travel/hunt/retreat/hospitalize).

**Parameters:**
| Name | Type | Description |
|---|---|---|
| hero | Hero | The hero to tick |
| dt | number | Time step in seconds (typically 1/6) |

**Return type:** `()` (void)

**Possible errors:** Warns on unrecognized hero.state. Falls through safely.

**Side effects:** May trigger state transitions, combat resolution, equipment purchases, zone selection. Marks hero dirty via StateReplicator on any state change.

**Authority:** Server only.

**Thread safety:** Called by SimulationService within the bucketed loop. One hero ticked at a time.

**Performance:** O(1) per hero per state (fast-path for each FSM state). Hot path — no allocations permitted.

**Example usage:**
```lua
-- Called by SimulationService, not by other services
HeroService.tick(hero, STEP)
```

---

### `HeroService.checkStuck(hero: Hero): ()`

**Purpose:** Watchdog that detects heroes stuck in a state beyond the configured timeout. Recovers them to town.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| hero | Hero | The hero to check |

**Return type:** `()` (void)

**Possible errors:** None. Hospitalized state is deliberately excluded from timeout checks.

**Side effects:** If stuck: disbands party (if in one via PartyService.disband), calls returnToTown, sets HP to max(hp, 1), transitions to Resting. Warns with hero ID and state.

**Authority:** Server only.

**Thread safety:** Called by SimulationService after each tick. Single-threaded.

**Performance:** O(1). Simple clock comparison.

**Example usage:**
```lua
-- Called by SimulationService after tick
HeroService.checkStuck(hero)
```

---

### `HeroService.chooseZone(hero: Hero): Zone?`

**Purpose:** Run the Zone Score algorithm. Picks the best hunting zone for a hero based on reward value, personality, mood, confidence, and danger.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| hero | Hero | The hero choosing a zone |

**Return type:** `Zone?` — the chosen zone table, or nil if no zones are unlocked.

**Possible errors:** Returns nil if no unlocked zones exist. Guards against division by zero via math.max(1, zone.power).

**Side effects:** None — pure read-only scoring. Does not modify hero state.

**Authority:** Server only.

**Thread safety:** Safe to call anytime. No side effects.

**Performance:** O(Z) where Z = number of unlocked zones. Runs once per hero per departure from town — NOT per tick.

**Example usage:**
```lua
local zone = HeroService.chooseZone(hero)
if zone then
    hero.stateData.zoneId = zone.id
    HeroService.transition(hero, "Travelling")
end
```

---

### `HeroService.get(player: Player, heroId: string): Hero?`

**Purpose:** Retrieve a single hero by ID for the given player.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The owning player |
| heroId | string | The hero's unique ID |

**Return type:** `Hero?` — the hero table, or nil if not found.

**Possible errors:** Returns nil for unknown heroId. Never throws.

**Side effects:** None. Returns the live reference (caller must treat as read-only per OWN-02).

**Authority:** Server only.

**Thread safety:** Read-safe from any server thread.

**Performance:** O(1) hash lookup.

**Example usage:**
```lua
local hero = HeroService.get(player, heroId)
if hero then print(hero.name, hero.state) end
```

---

### `HeroService.getAll(player: Player): { [string]: Hero }`

**Purpose:** Retrieve the full hero roster for a player.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The owning player |

**Return type:** `{ [string]: Hero }` — map of heroId → Hero.

**Possible errors:** Returns empty table if player has no heroes.

**Side effects:** None. Returns the live table (caller must treat as read-only).

**Authority:** Server only.

**Thread safety:** Read-safe.

**Performance:** O(1) table return.

**Example usage:**
```lua
for id, hero in HeroService.getAll(player) do
    print(hero.name)
end
```

---

### `HeroService.count(player: Player): number`

**Purpose:** Return the current hero count for a player. Used by SpawnerService for cap checks.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The owning player |

**Return type:** `number`

**Possible errors:** Returns 0 if player not initialized.

**Side effects:** None.

**Authority:** Server only.

**Thread safety:** Read-safe.

**Performance:** O(1) if cached; O(N) if counted on demand.

**Example usage:**
```lua
if HeroService.count(player) >= TownService.heroCap(player) then return end
```

---

### `HeroService.generate(params: HeroGenParams): Hero`

**Purpose:** Create a new hero table with randomized stats based on class, wealth, and quality parameters.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| params | HeroGenParams | `{ class: string, wealth: string, quality: number }` |

**Return type:** `Hero` — a fully-formed hero table ready to be added.

**Possible errors:** Asserts if params.class is not a valid class name (programmer error).

**Side effects:** None — returns a new table, does NOT add it to the roster.

**Authority:** Server only.

**Thread safety:** Pure function, safe to call anywhere.

**Performance:** O(1). Random rolls for stats, traits, personality.

**Example usage:**
```lua
local hero = HeroService.generate({
    class = "Warrior",
    wealth = "Normal",
    quality = qualityFromFame(FameService.townFame(player)),
})
```

---

### `HeroService.add(player: Player, hero: Hero): ()`

**Purpose:** Add a generated hero to the player's roster.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The owning player |
| hero | Hero | The hero table to add (from generate) |

**Return type:** `()` (void)

**Possible errors:** Warns if roster is at cap. Does not add if at cap.

**Side effects:** Inserts hero into `_heroes[player]`. Assigns bucket index. Marks dirty for StateReplicator.

**Authority:** Server only.

**Thread safety:** Not concurrent-safe for the same player.

**Performance:** O(1).

**Example usage:**
```lua
HeroService.add(player, hero)
EventBus:fire("HeroArrived", { player = player, heroId = hero.id })
```

---

### `HeroService.remove(player: Player, heroId: string): boolean`

**Purpose:** Remove a hero from the roster (permanent departure or prestige reset).

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The owning player |
| heroId | string | The hero to remove |

**Return type:** `boolean` — true if removed, false if not found.

**Possible errors:** Returns false for unknown heroId.

**Side effects:** Removes from `_heroes[player]` and bucket assignment. Marks dirty.

**Authority:** Server only.

**Thread safety:** Not concurrent-safe for the same player.

**Performance:** O(1).

---

### `HeroService.returnToTown(hero: Hero): ()`

**Purpose:** Teleport a hero back to town. Used by stuck detection and retreat completion.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| hero | Hero | The hero to return |

**Return type:** `()` (void)

**Side effects:** Resets hero position to town origin. Clears zone-related stateData.

**Authority:** Server only.

**Performance:** O(1).

---

### `HeroService.snapshot(player: Player, heroId: string): Hero?`

**Purpose:** Create a deep copy of a hero for prestige (Hall of Legends). The copy is detached from the live roster.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The owning player |
| heroId | string | The hero to snapshot |

**Return type:** `Hero?` — deep copy, or nil if not found.

**Side effects:** None. Returns an independent copy.

**Authority:** Server only.

**Performance:** O(F) where F = number of fields. Infrequent (prestige only).

---

### `HeroService.getBucket(player: Player, bucketIndex: number): { Hero }`

**Purpose:** Return all heroes assigned to a specific bucket for the given player. Used by SimulationService for bucketed ticking.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The owning player |
| bucketIndex | number | 1-based bucket index (1 to NUM_BUCKETS) |

**Return type:** `{ Hero }` — array of heroes in this bucket.

**Side effects:** None.

**Authority:** Server only.

**Performance:** O(B) where B = heroes per bucket (typically N/NUM_BUCKETS).

---

### `HeroService.eligibleForDungeon(player: Player, dungeonId: string): { Hero }`

**Purpose:** Return heroes in Resting state that meet dungeon entry requirements. Used by PartyService.tryForm.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The owning player |
| dungeonId | string | The dungeon to check eligibility for |

**Return type:** `{ Hero }` — array of eligible heroes.

**Side effects:** None.

**Authority:** Server only.

**Performance:** O(N) scan of hero roster.

---

### `HeroService.heroPower(hero: Hero): number`

**Purpose:** Calculate a hero's combat power from level, base stats, and equipment scores.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| hero | Hero | The hero to evaluate |

**Return type:** `number` — composite power rating.

**Side effects:** None. Pure calculation.

**Authority:** Server only.

**Performance:** O(E) where E = equipment slot count (3). Fast.

---

### `HeroService.save(player: Player): { Hero }`

**Purpose:** Return the serializable hero roster for DataService persistence.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player whose heroes to serialize |

**Return type:** `{ Hero }` — array of serializable hero tables.

**Side effects:** None. Returns a clean copy suitable for DataStore.

**Authority:** Server only.

**Performance:** O(N) where N = hero count.

---

### `HeroService.cleanup(player: Player): ()`

**Purpose:** Release all per-player state on PlayerRemoving. Called after save.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player leaving |

**Return type:** `()` (void)

**Side effects:** Removes `_heroes[player]` and all bucket assignments for this player.

**Authority:** Server only.

**Performance:** O(N).

---

## Private API

### `_decideNext(hero: Hero): ()`
Runs the Shopping → chooseZone → transition(Travelling) sequence when a hero leaves Resting. Private because it's an internal FSM dispatch — external callers should never force a hero through the decision pipeline.

### `_tickResting(hero: Hero, dt: number): ()`
### `_tickShopping(hero: Hero, dt: number): ()`
### `_tickTravelling(hero: Hero, dt: number): ()`
### `_tickHunting(hero: Hero, dt: number): ()`
### `_tickRetreating(hero: Hero, dt: number): ()`
### `_tickHospitalized(hero: Hero, dt: number): ()`
Per-state tick handlers dispatched by `tick()`. Private because state-specific logic must not be called out of sequence. Each handles the inner behavior of one FSM state.

### `_assignBucket(hero: Hero): number`
Assigns a hero to a simulation bucket. Private because bucket assignment is an internal scheduling concern — callers should use `getBucket()`.

---

## Events Published

None directly. HeroService drives the simulation but delegates event publishing to the services that own the relevant domain:
- SpawnerService fires `HeroArrived`
- CombatService fires `HeroKilledMonster`, `HeroDefeated`
- HeroService fires `ReachedLegendary` when a hero reaches the legendary rank milestone

| Event | Payload | When Fired | Subscribers |
|---|---|---|---|
| ReachedLegendary | `{ player: Player, heroId: string }` | Hero reaches legendary level threshold | FameService |

---

## Events Consumed

None. HeroService is tick-driven, not event-driven. It reads state from other services via their public APIs during the tick.

---

## Data Ownership

**Owns (sole writer):**
- Hero table per player (`{ [string]: Hero }`)
- Hero state transitions (via `transition()`)
- Hero base stats (level, xp, hp, atk, def, spd, crit)
- Hero equipment slots (mutated via EquipmentAI transaction flow)
- Hero bucket assignments

**May read:**
- Config (L1) — timeouts, caps, zone score weights
- Data/Zones (L3) — zone power, reward values
- Data/Classes (L3) — class base stats
- TownService — heroCap, repairDiscount
- FameService — townFame (for recruit quality)
- MoodService — moodFactor (for zone score)
- PartyService — party lookup (for stuck detection)

**Must never mutate:**
- Player gold (owned by EconomyService)
- Shop stock/prices (owned by EconomyService)
- Building state (owned by TownService)
- Fame values (owned by FameService)
- Mood values (owned by MoodService)
- Goal progress (owned by GoalService)

---

## Dependencies

**Depends on:**
- Types (L0), Config (L1), Data/Zones (L3), Data/Classes (L3)
- TownService (L4) — hero cap
- EconomyService (L4) — autoRepair, shop stock during Shopping
- CombatService (L4) — resolveStep during Hunting
- EquipmentAI (L2) — wantsToBuy during Shopping
- StateReplicator (L6) — mark dirty

**Forbidden:**
- No depth services (L5) may be required. Mood/Fame are read via their public APIs where needed; GoalService is not called by HeroService.
- No client modules (L7).

**Circular risk:** HeroService ↔ CombatService. CombatService.hospitalize() needs HeroService.transition(). Resolution: CombatService calls HeroService.transition() as a downward dependency (both L4, CombatService depends on HeroService). HeroService calls CombatService.resolveStep() during Hunting tick. This bidirectional relationship within the same layer is acceptable because both services init in Phase 3 and the calls are synchronous within the tick — no require-time circular dependency exists if both are initialized before the tick loop starts.

---

## Error Handling

| Failure Mode | Recovery |
|---|---|
| Invalid state in tick() | warn + skip tick for this hero |
| Hero stuck beyond timeout | returnToTown + transition(Resting) |
| Party-stuck hero | Disband party first, then recover |
| NaN in zone score | Guard with math.max(1, zone.power); score defaults to 0 |
| No unlocked zones | chooseZone returns nil; hero stays Resting |

**Logging:** `warn("[HeroService]")` prefix for all warnings.

**Assertions:** `assert(typeof(heroId) == "string")` in public API entry points (programmer error only).

---

## Testing

**Unit tests:**
- `transition()` stamps stateStartTime correctly
- `chooseZone()` returns highest-scored zone with known inputs
- `chooseZone()` returns nil when no zones unlocked
- `chooseZone()` handles zone.power = 0 without NaN
- `generate()` produces valid Hero shapes with all required fields
- `checkStuck()` triggers at exactly the timeout threshold
- `checkStuck()` skips Hospitalized heroes
- `count()` reflects add/remove operations

**Integration tests:**
- Full FSM cycle: Resting → Shopping → Travelling → Hunting → Retreating → Resting
- Hospitalization path: Hunting → Hospitalized → Resting
- Stuck detection with party disbanding

**Edge cases:**
- Zero heroes (empty roster)
- Hero at max level
- All zones locked
- Hero with no equipment (empty slots)
- Simultaneous stuck detection on multiple heroes

**Stress tests:**
- 200 heroes across 3 buckets — tick must complete within frame budget
- Bucket distribution remains balanced after add/remove operations

---

## Performance Notes

**Complexity:** `tick()` is O(1) per hero. `chooseZone()` is O(Z) per call, amortized to rare (once per town departure). `getBucket()` is O(B) per call.

**Hot paths:** `tick()` and `checkStuck()` run every simulation step for every hero in the active bucket. No allocations permitted inside these functions.

**Memory:** One Hero table (~20 fields) per hero per player. At 30 heroes × 20 players = 600 hero tables. Negligible.

**Optimization opportunities:**
- Cache heroPower if base stats + equipment don't change between ticks
- Pre-sort zones by reward for early-exit in chooseZone (diminishing returns with few zones)
