# CraftingService — API Contract

> **Layer:** 4 (Core) | **Init Phase:** 3 | **Authority:** Server

---

## Purpose

CraftingService owns workshops, recipe queues, material consumption, and crafting timers. Players queue recipes in workshops; CraftingService processes them over time and produces items for the shop.

**Responsibilities:**
- Manage crafting queue per player (ordered list of recipe IDs)
- Track crafting timers (time remaining per active craft)
- Validate recipe requirements (materials, workshop tier, unlocks)
- Consume materials and produce finished items
- Deliver crafted items to shop stock via EconomyService
- Handle QueueCraft RemoteEvent requests

**Ownership:** Craft queues, craft timers, recipe unlock state.

**Dependencies:** Types (L0), Config (L1), Data/Recipes (L3), Data/Items (L3), TownService (L4 — workshop tier), EconomyService (L4 — material cost, stock delivery), EventBus (L6).

**Initialization:** Phase 3. Loads craft queues from DataService profile.

---

## Public API

---

### `CraftingService.init(player: Player, savedCrafting: CraftingState): ()`

**Purpose:** Initialize per-player crafting state from saved data.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player |
| savedCrafting | CraftingState | `{ queue: { CraftEntry }, unlockedRecipes: { string } }` |

**Return type:** `()` (void)

**Side effects:** Populates internal crafting state. Resumes any in-progress craft timers.

---

### `CraftingService.queueCraft(player: Player, workshopId: string, recipeId: string): boolean`

**Purpose:** Add a recipe to the crafting queue. Validates workshop tier, recipe unlock, material availability, and queue length.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player |
| workshopId | string | The workshop building ID |
| recipeId | string | The recipe to craft |

**Return type:** `boolean` — true if queued successfully.

**Possible errors:** Returns false if: workshop tier too low, recipe locked, materials insufficient, queue full.

**Side effects:** Deducts materials/gold via EconomyService. Adds entry to craft queue. Starts timer if queue was empty.

**Authority:** Server only (RemoteEvent handler — args validated).

**Performance:** O(1).

---

### `CraftingService.tickCrafts(player: Player, dt: number): ()`

**Purpose:** Advance crafting timers for a player. Called on a slower tick than combat (every few seconds).

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player |
| dt | number | Time elapsed since last craft tick |

**Return type:** `()` (void)

**Side effects:** Decrements active craft timer. On completion: creates item, adds to shop stock via EconomyService, advances queue, fires CraftCompleted event.

**Authority:** Server only.

**Performance:** O(Q) where Q = active queue size (typically 1-3).

---

### `CraftingService.getCraftQueue(player: Player): { CraftEntry }`

**Purpose:** Return the current crafting queue for UI display.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player |

**Return type:** `{ CraftEntry }` — array of `{ recipeId: string, timeRemaining: number }`.

**Side effects:** None.

---

### `CraftingService.getRecipes(player: Player): { Recipe }`

**Purpose:** Return all available recipes for a player (filtered by unlocked status and workshop tier).

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player |

**Return type:** `{ Recipe }` — array of available recipes with material costs and craft times.

---

### `CraftingService.save(player: Player): CraftingState`

**Purpose:** Return serializable crafting state for persistence.

### `CraftingService.cleanup(player: Player): ()`

**Purpose:** Release per-player crafting state on disconnect.

---

## Private API

### `_startNextCraft(player: Player): ()`
Begins the timer for the next queued recipe. Private because timer management is internal.

### `_completeCraft(player: Player, entry: CraftEntry): ()`
Handles craft completion: creates item, delivers to shop. Private because completion logic is internal.

### `_validateMaterials(player: Player, recipeId: string): boolean`
Checks if player has required materials/gold. Private because validation details are internal.

---

## Events Published

| Event | Payload | When Fired | Subscribers |
|---|---|---|---|
| CraftCompleted | `{ player: Player, recipeId: string, itemId: string }` | Item finishes crafting | EventLogService (Town category) |

---

## Events Consumed

None. CraftingService is timer-driven and RemoteEvent-driven.

---

## Data Ownership

**Owns:** Craft queues, craft timers, recipe unlock state.

**May read:** Data/Recipes (L3), Data/Items (L3), TownService.getBuildingTier() (workshop level), EconomyService (material costs).

**Must never mutate:** Hero data, combat data, building state, shop stock directly (delivers via EconomyService).

---

## Dependencies

**Depends on:** Types (L0), Config (L1), Data/Recipes (L3), Data/Items (L3), TownService (L4), EconomyService (L4), EventBus (L6).

**Forbidden:** CombatService, HeroService, SpawnerService. No depth services. No client modules.

**Circular risk:** None.

---

## Error Handling

| Failure Mode | Recovery |
|---|---|
| Invalid recipeId | Return false, warn |
| Workshop tier too low | Return false silently |
| Insufficient materials | Return false silently |
| Queue full | Return false silently |

---

## Testing

**Unit tests:**
- queueCraft validates workshop tier
- queueCraft deducts materials
- tickCrafts decrements timer correctly
- Craft completion produces correct item
- Queue advances after completion

**Edge cases:**
- Empty queue (no active craft)
- Queue at max length
- Craft time = 0 (instant craft)
- Player disconnects mid-craft (state persists)

---

## Performance Notes

**Complexity:** O(Q) per tick where Q = queue length (typically 1-3). Not a hot path.

**Memory:** Per-player queue. Negligible.
