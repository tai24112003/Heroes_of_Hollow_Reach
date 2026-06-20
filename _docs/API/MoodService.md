# MoodService — API Contract

> **Layer:** 5 (Depth) | **Init Phase:** 4 | **Authority:** Server

---

## Purpose

MoodService owns the per-hero mood value (0–100). Mood affects zone selection boldness, equipment buying willingness, and social behavior. It is a purely additive system — removing MoodService does not break the core loop.

**Responsibilities:**
- Track mood value per hero (0–100)
- Apply mood changes from events (kills, defeats, purchases, goals)
- Decay mood toward MOOD_BASELINE over time
- Provide mood modifiers for EquipmentAI (moodMod) and HeroService (moodFactor)
- Determine mood band (Happy/Content/Low/Miserable) for behavior modifiers

**Ownership:** Mood values per hero.

**Dependencies:** Types (L0), Config (L1 — MOOD_BASELINE, MOOD_HOSPITALIZED, GOAL_MOOD_REWARD, mood band thresholds), EventBus (L6).

**Initialization:** Phase 4. Subscribes to EventBus events. Mood values loaded as part of hero data by HeroService.

---

## Public API

---

### `MoodService.init(player: Player): ()`

**Purpose:** Initialize per-player mood tracking. Subscribes to EventBus events.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player |

**Return type:** `()` (void)

**Side effects:** Registers EventBus subscriptions for this player's heroes.

---

### `MoodService.apply(hero: Hero, delta: number): ()`

**Purpose:** Apply a mood change to a hero. Clamps result to [0, 100].

**Parameters:**
| Name | Type | Description |
|---|---|---|
| hero | Hero | The hero whose mood changes |
| delta | number | Mood change (positive or negative) |

**Return type:** `()` (void)

**Possible errors:** None. Clamps automatically.

**Side effects:** Modifies `hero.mood`. Marks hero dirty via StateReplicator.

**Authority:** Server only.

**Thread safety:** Called from EventBus subscribers and directly by CombatService.hospitalize. Single-threaded within tick.

**Performance:** O(1).

**Example usage:**
```lua
MoodService.apply(hero, Config.MOOD_HOSPITALIZED) -- -12
MoodService.apply(hero, Config.GOAL_MOOD_REWARD)  -- +20
```

---

### `MoodService.getMood(hero: Hero): number`

**Purpose:** Return the hero's current mood value.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| hero | Hero | The hero |

**Return type:** `number` — 0 to 100.

**Side effects:** None.

**Performance:** O(1). Reads `hero.mood` directly.

---

### `MoodService.getMoodBand(hero: Hero): string`

**Purpose:** Return the hero's current mood band name.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| hero | Hero | The hero |

**Return type:** `string` — "Happy", "Content", "Low", or "Miserable".

**Side effects:** None.

**Performance:** O(1).

---

### `MoodService.moodMod(mood: number): number`

**Purpose:** Return the mood modifier for EquipmentAI buy decisions. Maps mood bands to multipliers (1.2, 1.0, 0.8, 0.5).

**Parameters:**
| Name | Type | Description |
|---|---|---|
| mood | number | Mood value 0–100 |

**Return type:** `number` — multiplier.

**Side effects:** None. Pure function.

**Performance:** O(1).

---

### `MoodService.moodFactor(mood: number): number`

**Purpose:** Return the mood factor for Zone Score calculation. Same band-based multiplier as moodMod.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| mood | number | Mood value 0–100 |

**Return type:** `number` — multiplier.

**Side effects:** None. Pure function.

**Performance:** O(1).

---

### `MoodService.tickDecay(player: Player, dt: number): ()`

**Purpose:** Decay all heroes' mood toward MOOD_BASELINE. Called on the slow social tick (5–30s frequency).

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player |
| dt | number | Time since last decay tick |

**Return type:** `()` (void)

**Side effects:** Modifies `hero.mood` for all heroes. Marks dirty.

**Authority:** Server only.

**Performance:** O(N) where N = hero count. Low frequency — not a hot path.

---

### `MoodService.cleanup(player: Player): ()`

**Purpose:** Unsubscribe player-specific EventBus listeners. Mood values persist as part of hero data (HeroService.save).

---

## Private API

### `_bandForMood(mood: number): string, number`
Returns band name and multiplier for a given mood value. Private because band thresholds are internal.

---

## Events Published

None. MoodService reacts to events; it does not produce them.

---

## Events Consumed

| Event | Expected Payload | Action | Failure Handling |
|---|---|---|---|
| HeroKilledMonster | `{ heroId, player }` | apply(hero, +8) — victory mood boost | pcall-wrapped; warn on error |
| HeroDefeated | `{ heroId, player }` | apply(hero, -8) — defeat mood hit | pcall-wrapped |
| ItemSold | `{ heroId, player }` | apply(hero, +5) — purchase satisfaction | pcall-wrapped |
| GoalCompleted | `{ heroId, player }` | apply(hero, +GOAL_MOOD_REWARD) — goal satisfaction | pcall-wrapped |

---

## Data Ownership

**Owns:** Mood value per hero (hero.mood field).

**May read:** Hero data (to look up hero by ID), Config tunables.

**Must never mutate:** Hero state, hero stats, equipment, gold, fame, goals, relationships.

---

## Dependencies

**Depends on:** Types (L0), Config (L1), EventBus (L6), HeroService (L4 — get hero by ID, read-only).

**Forbidden:** CombatService, EconomyService, TownService (no reason to access). No other depth services. No client modules.

**Circular risk:** None. MoodService is a pure subscriber/reactor.

---

## Error Handling

| Failure Mode | Recovery |
|---|---|
| Hero not found for event payload | warn + skip (hero may have left) |
| Invalid delta (NaN) | Clamp check; if NaN, skip application |

---

## Testing

**Unit tests:**
- apply() clamps to [0, 100]
- getMoodBand() returns correct band at boundaries (0, 19, 20, 44, 45, 74, 75, 100)
- moodMod returns correct multiplier for each band
- tickDecay moves mood toward baseline

**Edge cases:**
- Mood = 0, apply negative (stays 0)
- Mood = 100, apply positive (stays 100)
- Mood = MOOD_BASELINE (no decay)

---

## Performance Notes

**Complexity:** O(1) per apply, O(N) per decay tick. Decay runs at 5–30s frequency — not a hot path.

**Memory:** No additional state beyond hero.mood field. Negligible.
