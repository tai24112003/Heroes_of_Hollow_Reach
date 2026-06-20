# CombatService — API Contract

> **Layer:** 4 (Core) | **Init Phase:** 3 | **Authority:** Server

---

## Purpose

CombatService owns all combat math: effective stat calculation, step-by-step hunt resolution, hospitalization, durability wear, and loot/XP granting. Combat is arithmetic on numbers — no physics, no Parts, no Instances.

**Responsibilities:**
- Calculate effective stats (base + condition-scaled equipment bonuses)
- Resolve one combat step against a zone's monster table
- Grant XP, gold, and loot on kill
- Hospitalize heroes when HP reaches zero
- Apply equipment wear after hunts
- Resolve party combat against dungeon rooms (via resolveAgainst)

**Ownership:** Combat math, monster encounter resolution. Does NOT own hero state — delegates state transitions to HeroService.transition().

**Dependencies:** Types (L0), Config (L1), Data/Items (L3), Data/Zones (L3), Data/Monsters (L3), HeroService (L4 — transition, get), EquipmentAI (L2 — stat lookups), MoodService (L5 — mood penalty on hospitalize, via EventBus), EventBus (L6).

**Initialization:** Phase 3. Registers combat resolution functions. No per-player state — combat is stateless math.

---

## Public API

---

### `CombatService.effectiveStats(hero: Hero): EffectiveStats`

**Purpose:** Calculate a hero's combat stats including condition-scaled equipment bonuses.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| hero | Hero | The hero whose stats to calculate |

**Return type:** `EffectiveStats` — `{ hp: number, atk: number, def: number, spd: number, crit: number }`

**Possible errors:** None. Handles nil equipment slots gracefully.

**Side effects:** None. Pure calculation — clones base stats, adds gear bonuses.

**Authority:** Server only.

**Thread safety:** Pure function, safe to call anywhere.

**Performance:** O(E) where E = equipment slot count (3). Called every combat step — must be fast. No allocations except the return table (consider pre-allocated buffer).

**Example usage:**
```lua
local es = CombatService.effectiveStats(hero)
local dmgOut = damage(es, mob.def)
```

---

### `CombatService.resolveStep(hero: Hero, dt: number): ()`

**Purpose:** Resolve one combat step: roll a monster from the hero's current zone, exchange damage, grant rewards on kill, hospitalize on death.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| hero | Hero | The hero currently Hunting |
| dt | number | Time step (used for DPS scaling if needed) |

**Return type:** `()` (void)

**Possible errors:** Warns if hero.stateData.zoneId is invalid. Returns early.

**Side effects:**
- Modifies hero.stats.hp (damage taken)
- Modifies hero.gold (gold earned on kill)
- Modifies hero.xp (XP earned on kill)
- May add loot to hero equipment
- Fires HeroKilledMonster on kill
- Calls hospitalize() if hero HP reaches zero
- Fires RareDropFound on rare/epic loot rolls

**Authority:** Server only.

**Thread safety:** Called within SimulationService tick — single-threaded per hero.

**Performance:** O(1). Hot path — called every tick for every Hunting hero. No allocations.

**Example usage:**
```lua
-- Called by HeroService._tickHunting
CombatService.resolveStep(hero, dt)
```

---

### `CombatService.hospitalize(hero: Hero, zone: Zone): ()`

**Purpose:** Handle hero defeat: set HP to 0, transition to Hospitalized, calculate recovery time, apply mood penalty, fire event.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| hero | Hero | The defeated hero |
| zone | Zone | The zone where defeat occurred (tier affects recovery time) |

**Return type:** `()` (void)

**Possible errors:** None.

**Side effects:**
- Sets hero.stats.hp = 0
- Calls HeroService.transition(hero, "Hospitalized") — respects ownership rule
- Sets hero.stateData.recover = Config.RECOVER_BASE * zone.tier
- Applies mood hit via MoodService.apply(hero, Config.MOOD_HOSPITALIZED)
- Fires HeroDefeated event

**Authority:** Server only.

**Thread safety:** Called within combat step — single-threaded.

**Performance:** O(1).

**Example usage:**
```lua
if hero.stats.hp <= 0 then
    CombatService.hospitalize(hero, zone)
end
```

---

### `CombatService.applyWear(hero: Hero): ()`

**Purpose:** Reduce condition on all equipped items by WEAR_PER_HUNT. Called when a hero finishes a hunt session (transitions out of Hunting).

**Parameters:**
| Name | Type | Description |
|---|---|---|
| hero | Hero | The hero whose equipment takes wear |

**Return type:** `()` (void)

**Possible errors:** None. Handles nil equipment slots.

**Side effects:** Modifies `inst.condition` for each equipped item. Condition floors at 0.

**Authority:** Server only.

**Thread safety:** Called during FSM transition — single-threaded.

**Performance:** O(E) where E = equipment slots (3).

**Example usage:**
```lua
-- Called by HeroService when hero transitions out of Hunting
CombatService.applyWear(hero)
```

---

### `CombatService.resolveAgainst(hero: Hero, room: DungeonRoom): ()`

**Purpose:** Resolve one combat step in a dungeon room context (used by PartyService). Same mechanics as resolveStep but against a specific room's monster.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| hero | Hero | The hero fighting in the dungeon |
| room | DungeonRoom | The current dungeon room with its monster data |

**Return type:** `()` (void)

**Possible errors:** Warns if room has no monster data.

**Side effects:** Same as resolveStep but scoped to dungeon context.

**Authority:** Server only.

**Performance:** O(1).

---

### `CombatService.save(player: Player): nil`

**Purpose:** CombatService has no per-player persistent state. Returns nil.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player (unused) |

**Return type:** `nil`

---

### `CombatService.cleanup(player: Player): ()`

**Purpose:** No-op. CombatService holds no per-player state.

---

## Private API

### `_damage(attacker: EffectiveStats, defenderDef: number): number`
Core damage formula. Private because the formula is an implementation detail that may be tuned — callers use resolveStep which encapsulates it.

### `_grantXP(hero: Hero, xp: number): ()`
Adds XP and handles level-up thresholds. Private because XP math and level-up triggers are internal to combat resolution.

### `_rollLoot(hero: Hero, mob: Monster, luck: number): ItemInstance?`
Rolls the monster's drop table with luck modifier. Private because loot generation is an internal concern of combat resolution.

### `_luckOf(hero: Hero): number`
Calculates hero's luck from traits. Private because luck calculation is a helper for rollLoot.

### `_skillMod(hero: Hero): number`
Returns the skill damage modifier for a hero. Private because skill effects on combat are an internal calculation. Specification for skills is pending (see MissingDocumentation.md #10).

---

## Events Published

| Event | Payload | When Fired | Subscribers |
|---|---|---|---|
| HeroKilledMonster | `{ player: Player, heroId: string, monsterId: string, monsterSpecies: string, zoneId: string, goldDropped: number }` | Hero kills a monster | GoalService, FameService (rare drops), EventLogService, RelationshipService |
| HeroDefeated | `{ player: Player, heroId: string, zoneId: string, zoneTier: number }` | Hero HP reaches 0 | EventLogService, RelationshipService (grief), MoodService |
| RareDropFound | `{ player: Player, heroId: string, itemId: string, rarity: string }` | Loot roll produces rare/epic item | FameService |

---

## Events Consumed

None. CombatService is called synchronously during the tick — it does not subscribe to events.

---

## Data Ownership

**Owns:** Combat math formulas, monster encounter rolls (ephemeral — not persisted).

**May read:** Hero stats (via HeroService.get or direct reference in tick), Items data (L3), Zones data (L3), Monsters data (L3), Config tunables.

**Must never mutate:**
- hero.state — must use HeroService.transition()
- hero.gold ownership is shared: CombatService adds gold earned from kills (this is the documented exception where gold is added at the point of earning, validated by the combat system)
- Shop stock/prices (owned by EconomyService)
- Fame/mood values directly (fires events instead)

**Ownership exception — hero.gold:** CombatService adds gold to hero.gold on monster kills. This is architecturally acceptable because the gold originates from combat (the only entry point for gold into the economy). EconomyService owns all other gold mutations (purchases, repairs, shop income).

---

## Dependencies

**Depends on:** HeroService (L4 — transition), EquipmentAI (L2 — stat lookups), MoodService (L5 — apply on hospitalize), Types (L0), Config (L1), Data modules (L3), EventBus (L6).

**Forbidden:** EconomyService (no direct access — gold addition at kill is the exception documented above). No TownService, CraftingService, or SpawnerService.

**Circular risk:** CombatService ↔ HeroService (see HeroService.md Dependencies). Managed by same-layer init and synchronous tick-time calls.

---

## Error Handling

| Failure Mode | Recovery |
|---|---|
| Invalid zoneId in stateData | warn + return early (hero stays Hunting, stuck detection will catch) |
| Division by zero in damage calc | Guard: math.max(1, defender.def) |
| NaN in damage result | Check result ~= result; default to 0 damage |
| Loot roll produces invalid itemId | warn + skip loot grant |

**Logging:** `warn("[CombatService]")` prefix.

**Assertions:** assert on programmer errors only (e.g., zone table structure).

---

## Testing

**Unit tests:**
- effectiveStats correctly sums base + gear with condition scaling
- effectiveStats handles nil equipment slots
- damage formula produces expected values with known inputs
- hospitalize sets correct recovery time per zone tier
- applyWear reduces condition by WEAR_PER_HUNT
- applyWear floors condition at 0

**Integration tests:**
- Kill flow: resolveStep → monster HP 0 → gold/XP granted → HeroKilledMonster fired
- Death flow: resolveStep → hero HP 0 → hospitalize → HeroDefeated fired
- Wear + repair cycle: hunt → applyWear → autoRepair → condition restored

**Edge cases:**
- Hero with 0 ATK (damage = 0, can't kill anything — infinite hunt)
- Monster with 0 DEF (maximum damage)
- Equipment at condition 0 (provides no stat bonus)
- Loot table with 100% drop rate
- Loot table with 0% drop rate

**Stress tests:**
- 100 heroes Hunting simultaneously — resolveStep per tick must stay under budget

---

## Performance Notes

**Complexity:** O(1) per resolveStep call. O(E) per effectiveStats call (E = 3 slots).

**Hot path:** resolveStep is called every tick for every Hunting hero. effectiveStats is called within resolveStep. Both must be allocation-free.

**Memory:** No persistent state. Monster encounter data is ephemeral per step.

**Optimization:** Pre-compute effectiveStats when equipment changes (not every tick). Cache until equipment slot is modified. This would reduce effectiveStats from per-tick to per-equip-change.
