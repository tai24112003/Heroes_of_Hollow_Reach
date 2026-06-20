# Building — Data Schema

> A player-owned town building. Tracks type and upgrade level.

---

## Purpose

Buildings are town structures that provide services to heroes (shops, hospital, repair bench). Each building has a type and level. Upgrading buildings unlocks better stock, faster repairs, and new zones. Building state is per-player and persists.

**Source:** `_docs/GDD/08_Buildings.md`, `_docs/API/TownService.md`

---

## Ownership

| Owner | Scope |
|---|---|
| TownService | Full lifecycle — init, upgrade, level queries |

---

## Proposed Luau Type Definition

> **PROPOSAL:** Building state is implied by TownService API (upgradeBuilding, getBuildingTier) and GDD/08 building descriptions but never given a formal type. Fields derived from TownService.upgradeBuilding() parameters and GDD/08 prerequisite tables.

```lua
export type BuildingState = {
    id: string,
    type: string,
    level: number,
}
```

---

## Field Table

| Field | Type | Description | Required | Default | Mutable | Persistent | Replicated | Indexed | Nullable | Validation | Max Size | Example |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| id | string | Building instance identifier (same as type for MVP — one building per type) | Yes | = type | No | Yes | Yes | Yes | No | Valid BuildingType value | — | `"weaponsmith"` |
| type | string | Building type. See Enums: BuildingType | Yes | — | No | Yes | Yes | Yes | No | Valid BuildingType value | — | `"Weaponsmith"` |
| level | integer | Current upgrade level | Yes | 1 | Yes | Yes | Yes | No | No | 1 ≤ level ≤ MAX_BUILDING_LEVEL | — | `3` |

---

## Building Effects by Level

Effects are read by various services — not stored in BuildingState directly.

| Building | Level Effect | Read By |
|---|---|---|
| Weaponsmith | Unlocks higher-tier weapon stock | EconomyService |
| Armorer | Unlocks higher-tier armor stock | EconomyService |
| AlchemyLab | Unlocks potions and accessories | EconomyService |
| GeneralShop | Broader low-tier stock | EconomyService |
| Inn | Faster mood recovery | MoodService |
| MarketStall | Better sell-back prices (future) | EconomyService |
| Hospital | Reduced hospitalization time | CombatService |
| RepairBench | Cheaper/faster repairs | EconomyService |

**Source:** `_docs/GDD/08_Buildings.md`

---

## Relationships

| Related Type | Relationship | Cardinality | Description |
|---|---|---|---|
| Player | Stored in player's town profile | N–1 | Each building belongs to one player |
| ItemTemplate | Building level determines shop stock | 1–N | Higher building level unlocks more items |

---

## Lifecycle

| Phase | Trigger | Actions |
|---|---|---|
| **Init** | `TownService.init()` on player join | Create default building set at level 1 |
| **Upgrade** | `TownService.upgradeBuilding()` | Increment level; deduct gold cost; fire BuildingUpgraded event |
| **Query** | `TownService.getBuildingTier()` | Read current level for service calculations |
| **Persistence** | `DataService.saveProfile()` | Serialized as part of town data |

---

## Validation Rules

1. `type` must be a valid BuildingType enum value.
2. `level` must be ≥ 1 and ≤ MAX_BUILDING_LEVEL (config constant).
3. MVP: one building per type per player (id = type).

---

## Memory Considerations

- **Size per building:** ~40 bytes serialized.
- **At 8 building types:** ~320 bytes total. Negligible.

---

## Examples

### Default Building

```lua
{ id = "weaponsmith", type = "Weaponsmith", level = 1 }
```

### Upgraded Building

```lua
{ id = "hospital", type = "Hospital", level = 3 }
```
