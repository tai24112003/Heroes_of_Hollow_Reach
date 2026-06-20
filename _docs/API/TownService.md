# TownService — API Contract

> **Layer:** 4 (Core) | **Init Phase:** 3 | **Authority:** Server

---

## Purpose

TownService owns building state, town level, upgrade gates, hero capacity, and repair discounts. It is the structural foundation that gates progression — building upgrades unlock zones, increase hero capacity, improve repair rates, and enable crafting.

**Responsibilities:**
- Track building levels and states per player
- Calculate town level (aggregate of building levels)
- Calculate hero capacity (TownLevel × HERO_CAP_PER_LEVEL)
- Provide repair discount based on Hospital building level
- Gate building upgrades (cost, prerequisite buildings)
- Determine town rank (for prestige eligibility)
- Handle building upgrade RemoteEvent requests

**Ownership:** Building state, town level, hero cap, zone unlock gates, repair discount.

**Dependencies:** Types (L0), Config (L1), Data/Buildings (L3), EconomyService (L4 — cost deduction for upgrades), EventBus (L6).

**Initialization:** Phase 3 (first in Phase 3). Loads building state from DataService profile.

---

## Public API

---

### `TownService.init(player: Player, savedTown: TownState): ()`

**Purpose:** Initialize per-player town state from saved data.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player |
| savedTown | TownState | `{ buildings: { [string]: BuildingState }, zoneUnlocks: { string } }` |

**Return type:** `()` (void)

**Side effects:** Populates internal town state for this player.

**Authority:** Server only.

---

### `TownService.level(player: Player): number`

**Purpose:** Return the current town level (sum or formula of building levels).

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player |

**Return type:** `number`

**Side effects:** None.

**Authority:** Server only.

**Performance:** O(1) if cached; O(B) if computed from buildings.

---

### `TownService.heroCap(player: Player): number`

**Purpose:** Return the maximum hero count for a player. `TownLevel × HERO_CAP_PER_LEVEL`.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player |

**Return type:** `number`

**Side effects:** None.

**Authority:** Server only.

**Performance:** O(1).

**Example usage:**
```lua
if HeroService.count(player) >= TownService.heroCap(player) then return end
```

---

### `TownService.repairDiscount(player: Player): number`

**Purpose:** Return the repair cost multiplier based on Hospital building level. Higher hospital = cheaper repairs.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player |

**Return type:** `number` — multiplier between 0.5 and 1.0.

**Side effects:** None.

**Authority:** Server only.

**Performance:** O(1).

---

### `TownService.rank(player: Player): string`

**Purpose:** Return the town's current rank letter (used for prestige eligibility). Based on total progression milestones.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player |

**Return type:** `string` — "F", "E", "D", "C", "B", "A", "S"

**Side effects:** None.

**Authority:** Server only.

**Performance:** O(1).

---

### `TownService.upgradeBuilding(player: Player, buildingId: string): boolean`

**Purpose:** Upgrade a building by one level. Validates cost, prerequisites, and max level.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player |
| buildingId | string | The building to upgrade |

**Return type:** `boolean` — true if upgraded successfully.

**Possible errors:** Returns false if: insufficient gold, prerequisites not met, already at max level, or unknown buildingId.

**Side effects:** Increments building level. Deducts gold via EconomyService. Recalculates town level and hero cap. Fires BuildingUpgraded event (if defined). Marks dirty for StateReplicator.

**Authority:** Server only (RemoteEvent handler — args validated).

**Performance:** O(1).

---

### `TownService.getBuildingTier(player: Player, buildingId: string): number`

**Purpose:** Return the current level/tier of a specific building. Used by CraftingService (workshop tiers) and EconomyService (hospital discount).

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player |
| buildingId | string | The building ID |

**Return type:** `number` — building level (0 if not built).

**Side effects:** None.

**Authority:** Server only.

**Performance:** O(1).

---

### `TownService.getUnlockedZones(player: Player): { string }`

**Purpose:** Return the list of zone IDs unlocked by this player's town progression.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player |

**Return type:** `{ string }` — array of zone IDs.

**Side effects:** None.

**Authority:** Server only.

**Performance:** O(Z) where Z = total zones (scan for unlocked).

---

### `TownService.save(player: Player): TownState`

**Purpose:** Return serializable town state for DataService persistence.

**Return type:** `TownState` — `{ buildings: { [string]: BuildingState }, zoneUnlocks: { string } }`

---

### `TownService.cleanup(player: Player): ()`

**Purpose:** Release per-player town state on disconnect.

---

## Private API

### `_checkPrerequisites(player: Player, buildingId: string): boolean`
Checks if all prerequisite buildings are at required levels. Private because prerequisite logic is data-driven from Data/Buildings.

### `_recalculateTownLevel(player: Player): ()`
Recomputes town level from building levels. Private because recalculation is triggered internally on upgrade.

### `_unlockZonesForLevel(player: Player): ()`
Checks if new zones should be unlocked based on updated town level. Private because unlock logic is internal.

---

## Events Published

| Event | Payload | When Fired | Subscribers |
|---|---|---|---|
| BuildingUpgraded | `{ player: Player, buildingId: string, newLevel: number }` | After successful upgrade | EventLogService (Town category) |

---

## Events Consumed

None. TownService is called directly via RemoteEvents and by other services.

---

## Data Ownership

**Owns (sole writer):** Building levels, town level, zone unlocks, hero cap (derived), repair discount (derived), town rank (derived).

**May read:** Config tunables, Data/Buildings (L3), EconomyService (gold check for upgrades).

**Must never mutate:** Hero data, shop data, combat data, fame/mood/goals.

---

## Dependencies

**Depends on:** Types (L0), Config (L1), Data/Buildings (L3), EconomyService (L4 — gold deduction on upgrade), EventBus (L6).

**Forbidden:** CombatService, HeroService (TownService is read BY them, not the reverse). No depth services. No client modules.

**Circular risk:** None. TownService is read-only from other services' perspective.

---

## Error Handling

| Failure Mode | Recovery |
|---|---|
| Unknown buildingId | Return false, warn |
| Insufficient gold for upgrade | Return false silently (expected gameplay) |
| Max level reached | Return false silently |
| Prerequisite not met | Return false silently |

**Logging:** `warn("[TownService]")` for programmer errors only.

---

## Testing

**Unit tests:**
- level() returns correct sum of building levels
- heroCap() = level × HERO_CAP_PER_LEVEL
- repairDiscount() decreases with hospital level
- upgradeBuilding() deducts correct gold amount
- upgradeBuilding() rejects when gold insufficient
- upgradeBuilding() rejects at max level
- rank() returns correct rank letter for various levels

**Integration tests:**
- Upgrade → town level increase → hero cap increase → SpawnerService allows more heroes
- Upgrade → zone unlock → HeroService.chooseZone sees new zone

**Edge cases:**
- Town level 0 (no buildings)
- All buildings at max level
- Building upgrade when gold exactly equals cost

---

## Performance Notes

**Complexity:** O(1) for most reads. O(B) for level recalculation (B = building count, typically < 10).

**Hot path:** heroCap() and repairDiscount() called during spawn/repair cycles. Should be cached and invalidated on upgrade.

**Memory:** Per-player building state. ~10 buildings × 20 players = 200 entries. Negligible.
