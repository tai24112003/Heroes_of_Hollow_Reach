# FameService — API Contract

> **Layer:** 5 (Depth) | **Init Phase:** 4 | **Authority:** Server

---

## Purpose

FameService tracks per-hero fame (0–1000) and provides active fame effects: shop discounts, visitor rate boosts, quest unlock gates, and recruit quality modifiers. Fame is purely additive — removing it does not break the core loop.

**Responsibilities:**
- Track fame value per hero (0–1000, clamped)
- Add fame from achievement events (boss kills, rare drops, goals, legendary rank, dungeon clears)
- Provide shop discount multiplier based on hero fame
- Provide visitor arrival rate bonus based on town-wide fame
- Provide quest unlock gate based on hero fame threshold
- Calculate town fame (aggregate of all heroes' fame)

**Ownership:** Fame values per hero, town fame aggregate.

**Dependencies:** Types (L0), Config (L1 — FAME_DISCOUNT_K, MIN_PRICE_MULTIPLIER, FAME_VISITOR_K, FAME_QUEST_MIN, FAME_BUY_K), EventBus (L6), HeroService (L4 — read-only for hero lookups and town fame aggregation).

**Initialization:** Phase 4. Subscribes to EventBus events. Fame values loaded as part of hero data.

---

## Public API

---

### `FameService.init(player: Player): ()`

**Purpose:** Initialize per-player fame tracking. Subscribes to EventBus events.

**Side effects:** Registers EventBus subscriptions.

---

### `FameService.add(hero: Hero, amount: number): ()`

**Purpose:** Add fame to a hero. Clamps to [0, 1000].

**Parameters:**
| Name | Type | Description |
|---|---|---|
| hero | Hero | The hero gaining fame |
| amount | number | Fame to add |

**Return type:** `()` (void)

**Side effects:** Modifies `hero.fame`. Marks hero dirty.

**Authority:** Server only.

**Performance:** O(1).

**Example usage:**
```lua
FameService.add(hero, 100) -- boss kill
FameService.add(hero, 250) -- reached legendary
```

---

### `FameService.shopDiscount(hero: Hero): number`

**Purpose:** Calculate price multiplier for a hero's purchases. Higher fame = lower prices, floored at MIN_PRICE_MULTIPLIER to prevent free items.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| hero | Hero | The hero |

**Return type:** `number` — multiplier between MIN_PRICE_MULTIPLIER (0.5) and 1.0.

**Side effects:** None. Pure calculation.

**Performance:** O(1).

**Example usage:**
```lua
local effectivePrice = item.price * FameService.shopDiscount(hero)
```

---

### `FameService.visitorRate(player: Player): number`

**Purpose:** Calculate the fame-boosted arrival rate for SpawnerService. Higher town fame = more frequent hero arrivals.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player |

**Return type:** `number` — arrival rate value.

**Side effects:** None.

**Performance:** O(1) if townFame is cached.

---

### `FameService.townFame(player: Player): number`

**Purpose:** Calculate aggregate fame across all heroes for a player's town.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player |

**Return type:** `number` — aggregate town fame.

**Side effects:** None.

**Performance:** O(N) where N = hero count. Cache and invalidate on fame changes.

---

### `FameService.unlocksQuestsFor(hero: Hero): boolean`

**Purpose:** Check if a hero's fame meets the threshold for special quests.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| hero | Hero | The hero |

**Return type:** `boolean`

**Side effects:** None.

**Performance:** O(1).

---

### `FameService.cleanup(player: Player): ()`

**Purpose:** Unsubscribe player-specific EventBus listeners. Fame persists as part of hero data.

---

## Private API

### `_recalcTownFame(player: Player): number`
Sums fame across all heroes. Private because aggregation is an internal caching concern.

---

## Events Published

None. FameService reacts to events; it does not produce domain events.

---

## Events Consumed

| Event | Expected Payload | Action | Failure Handling |
|---|---|---|---|
| BossKilled | `{ heroId, player }` | add(hero, 100) | pcall-wrapped |
| RareDropFound | `{ heroId, player }` | add(hero, 25) | pcall-wrapped |
| ReachedLegendary | `{ heroId, player }` | add(hero, 250) | pcall-wrapped |
| GoalCompleted | `{ heroId, player }` | add(hero, GOAL_FAME_REWARD) | pcall-wrapped |
| DungeonCleared | `{ party }` | add(hero, DUNGEON_FAME) to ALL members | pcall-wrapped; iterate memberIds |

---

## Data Ownership

**Owns:** Fame value per hero (`hero.fame`), town fame cache.

**May read:** Hero roster (HeroService), Config tunables.

**Must never mutate:** Hero state, stats, equipment, gold, mood, goals, relationships.

---

## Dependencies

**Depends on:** Types (L0), Config (L1), EventBus (L6), HeroService (L4 — read-only).

**Forbidden:** CombatService, EconomyService, TownService. No other depth services. No client modules.

**Circular risk:** None.

---

## Error Handling

| Failure Mode | Recovery |
|---|---|
| Hero not found for event | warn + skip |
| Fame overflow > 1000 | Clamped by math.clamp |

---

## Testing

**Unit tests:**
- add() clamps to [0, 1000]
- shopDiscount() returns MIN_PRICE_MULTIPLIER at fame 1000
- shopDiscount() returns 1.0 at fame 0
- townFame() sums all heroes correctly
- unlocksQuestsFor() returns true/false at threshold

**Edge cases:**
- Fame exactly at 1000 (max)
- Fame exactly at FAME_QUEST_MIN threshold
- Town with 0 heroes (townFame = 0)
- DungeonCleared with party members who have left the roster

---

## Performance Notes

**Complexity:** O(1) for most operations. O(N) for townFame calculation — cache aggressively.

**Memory:** No additional state beyond hero.fame field and townFame cache. Negligible.
