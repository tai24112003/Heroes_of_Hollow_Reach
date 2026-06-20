# GoalService — API Contract

> **Layer:** 5 (Depth) | **Init Phase:** 4 | **Authority:** Server

---

## Purpose

GoalService assigns and tracks hero goals (personal ambitions). Goals are event-driven progress counters that fire GoalCompleted when targets are met, triggering mood boosts and fame rewards. A pure EventBus subscriber — lightweight and additive.

**Responsibilities:**
- Assign initial goals to newly arrived heroes (class/trait-weighted)
- Track goal progress from EventBus events (kills, gold earned, etc.)
- Detect goal completion and fire GoalCompleted event
- Replace completed goals with new ones
- Provide goal state for UI display and persistence

**Ownership:** Goal state per hero (`hero.goals`).

**Dependencies:** Types (L0), Config (L1 — GOAL_MOOD_REWARD, GOAL_FAME_REWARD), Data/Goals (L3 — goal templates), EventBus (L6), MoodService (L5 — apply mood reward on completion).

**Initialization:** Phase 4. Subscribes to EventBus events.

---

## Public API

---

### `GoalService.init(player: Player): ()`

**Purpose:** Initialize per-player goal tracking. Subscribes to EventBus events.

**Side effects:** Registers EventBus subscriptions.

---

### `GoalService.assignInitial(hero: Hero): ()`

**Purpose:** Assign the first goal(s) to a newly arrived hero. Called by SpawnerService after hero generation.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| hero | Hero | The newly arrived hero |

**Return type:** `()` (void)

**Side effects:** Sets `hero.goals` to an array containing 1 goal (weighted by class and traits).

**Authority:** Server only.

**Performance:** O(G) where G = goal template count (one weighted roll).

**Example usage:**
```lua
GoalService.assignInitial(hero)
-- hero.goals = { { key = "KillType:Wolf", type = "slay_wolves", target = 50, progress = 0, ... } }
```

---

### `GoalService.progress(hero: Hero, key: string, amount: number): ()`

**Purpose:** Advance progress on any matching goal. Checks completion, fires events, and replaces completed goals.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| hero | Hero | The hero whose goals to check |
| key | string | The progress key (e.g., "KillType:Wolf", "EarnGold") |
| amount | number | Amount to add to progress |

**Return type:** `()` (void)

**Possible errors:** None. If no goal matches the key, nothing happens.

**Side effects:** Modifies `goal.progress`. On completion: applies mood reward via MoodService.apply, fires GoalCompleted event, replaces goal with a new one.

**Authority:** Server only.

**Performance:** O(G) where G = active goals per hero (1–2). Called on every relevant event.

**Example usage:**
```lua
GoalService.progress(hero, "KillType:Wolf", 1)
GoalService.progress(hero, "EarnGold", 150)
```

---

### `GoalService.getGoals(hero: Hero): { Goal }`

**Purpose:** Return the hero's active goals for UI display.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| hero | Hero | The hero |

**Return type:** `{ Goal }` — array of active goals.

**Side effects:** None.

**Performance:** O(1).

---

### `GoalService.cleanup(player: Player): ()`

**Purpose:** Unsubscribe player-specific EventBus listeners. Goal state persists as part of hero data.

---

## Private API

### `_rollGoal(hero: Hero): Goal`
Rolls a new goal weighted by class and traits. Private because goal generation logic is internal.

### `_replaceGoal(hero: Hero, completedGoal: Goal): ()`
Removes the completed goal and assigns a new one. Private because replacement logic is internal.

---

## Events Published

| Event | Payload | When Fired | Subscribers |
|---|---|---|---|
| GoalCompleted | `{ player: Player, heroId: string, goalType: string, goalKey: string }` | Hero reaches goal target | FameService (+GOAL_FAME_REWARD), MoodService (+GOAL_MOOD_REWARD), EventLogService (Legendary category) |

---

## Events Consumed

| Event | Expected Payload | Action | Failure Handling |
|---|---|---|---|
| HeroKilledMonster | `{ heroId, monsterSpecies, player }` | progress(hero, "KillType:" .. species, 1) | pcall-wrapped |
| GoldEarned | `{ heroId, amount, player }` | progress(hero, "EarnGold", amount) | pcall-wrapped |

---

## Data Ownership

**Owns:** Goal state per hero (`hero.goals` array).

**May read:** Hero data (class, traits for goal weighting), Data/Goals (templates), Config tunables.

**Must never mutate:** Hero state, stats, equipment, gold, mood (delegates to MoodService), fame (delegates via event).

---

## Dependencies

**Depends on:** Types (L0), Config (L1), Data/Goals (L3), EventBus (L6), MoodService (L5 — apply mood reward), HeroService (L4 — hero lookup, read-only).

**Forbidden:** CombatService, EconomyService, TownService. No client modules.

**Circular risk:** GoalService → MoodService.apply() — one-directional, no cycle.

---

## Error Handling

| Failure Mode | Recovery |
|---|---|
| Hero not found for event | warn + skip |
| No matching goal template for class | Fall back to generic goal pool |
| progress amount NaN | Skip application |

---

## Testing

**Unit tests:**
- assignInitial creates exactly 1 goal with valid fields
- progress increments correctly
- Completion fires GoalCompleted at exact target
- Completed goal is replaced with a new one
- No-match key does nothing

**Edge cases:**
- Hero with 0 goals (should never happen after assignInitial)
- Goal target = 1 (instant completion on first event)
- Multiple goals matching same key (all should progress)

---

## Performance Notes

**Complexity:** O(G) per progress call (G = 1–2 active goals). Called on every kill and gold-earn event — frequent but cheap.

**Memory:** 1–2 Goal tables per hero. Negligible.
