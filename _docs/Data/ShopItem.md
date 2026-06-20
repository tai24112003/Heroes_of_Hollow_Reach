# ShopItem & CraftEntry — Data Schemas

> Shop stock entries and crafting queue entries — runtime economy state.

---

# ShopItem

## Purpose

A ShopItem represents one entry in a building's shop inventory. It tracks what item is for sale, at what price, and how many are available. Shop stock is managed by EconomyService and refreshed periodically.

**Source:** `_docs/API/EconomyService.md`, `_docs/GDD/06_Equipment.md`, `_docs/GDD/08_Buildings.md`

---

## Ownership

| Owner | Scope |
|---|---|
| EconomyService | Full lifecycle — stock generation, pricing, purchase deduction, restock |

---

## Proposed Luau Type Definition

> **PROPOSAL:** ShopItem is implied by EconomyService.getShopStock() return type and buyItem() parameters but never formally typed. Fields derived from equipment pricing mechanics and shop stock behavior.

```lua
export type ShopItem = {
    itemId: string,
    price: number,
    quantity: number,
}
```

---

## Field Table

| Field | Type | Description | Required | Default | Mutable | Persistent | Replicated | Indexed | Nullable | Validation | Max Size | Example |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| itemId | string | Item template ID. References Data/Items | Yes | — | No | Yes | Yes (via EconomyUpdate) | Yes | No | Must reference valid ItemTemplate | — | `"iron_sword"` |
| price | integer | Current sale price (after fame discount) | Yes | `baseValue × (1 − fameDiscount)` | Yes | Yes | Yes | No | No | ≥ 1 | — | `135` |
| quantity | integer | Number available in stock | Yes | Config-based | Yes | Yes | Yes | No | No | ≥ 0 | — | `3` |

---

## Relationships

| Related Type | Relationship | Cardinality | Description |
|---|---|---|---|
| ItemTemplate | itemId references | N–1 | Shop item references item template |
| Building | Shop belongs to building | N–1 | Each building type has its own shop stock |
| Player | Shop stock is per-player | N–1 | Each player has independent shop inventory |

---

## Lifecycle

| Phase | Trigger | Actions |
|---|---|---|
| **Restock** | Periodic or on town level-up | Generate stock based on building level; set prices with fame discount |
| **Purchase** | `EconomyService.buyItem()` | Decrement quantity; fire ItemSold event |
| **Depletion** | quantity reaches 0 | Item no longer available until restock |
| **Price update** | Fame changes | Recalculate prices with new fame discount |
| **Persistence** | `DataService.saveProfile()` | Serialized as part of economy data |

---

## Validation Rules

1. `itemId` must reference a valid ItemTemplate.
2. `price` must be ≥ 1.
3. `quantity` must be ≥ 0.

---

## Memory Considerations

- **Size per entry:** ~40 bytes serialized.
- **At 8 buildings × 5 items each:** ~40 entries = ~1.6 KB. Negligible.

---

## Examples

```lua
{ itemId = "iron_sword", price = 135, quantity = 3 }
{ itemId = "chain_mail", price = 280, quantity = 1 }
{ itemId = "health_potion", price = 25, quantity = 10 }
```

---

# CraftEntry

## Purpose

A CraftEntry represents one item being crafted in the player's crafting queue. Tracks the recipe, start time, and completion status.

**Source:** `_docs/API/CraftingService.md`

---

## Ownership

| Owner | Scope |
|---|---|
| CraftingService | Full lifecycle — queue, tick, complete |

---

## Proposed Luau Type Definition

> **PROPOSAL:** CraftEntry is implied by CraftingService.queueCraft() and tickCrafts() but not formally typed. Fields derived from crafting queue behavior described in the API contract.

```lua
export type CraftEntry = {
    recipeId: string,
    startTime: number,
    duration: number,
}
```

---

## Field Table

| Field | Type | Description | Required | Default | Mutable | Persistent | Replicated | Indexed | Nullable | Validation | Max Size | Example |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| recipeId | string | Recipe template ID | Yes | — | No | Yes | No | Yes | No | Must reference valid recipe in Data/Recipes | — | `"craft_iron_sword"` |
| startTime | integer | `os.time()` when crafting began | Yes | Current `os.time()` | No | Yes | No | No | No | Valid os.time() value | — | `1719792000` |
| duration | integer | Crafting time in seconds | Yes | Recipe-defined | No | Yes | No | No | No | ≥ 1 | — | `300` |

---

## Lifecycle

| Phase | Trigger | Actions |
|---|---|---|
| **Queue** | `CraftingService.queueCraft()` | Deduct materials, create entry with startTime |
| **Tick** | `CraftingService.tickCrafts()` | Check if `os.time() ≥ startTime + duration` |
| **Complete** | Time elapsed | Add crafted item to shop/inventory; fire CraftCompleted event; remove entry |
| **Persistence** | `DataService.saveProfile()` | Serialized; uses os.time() so survives server restart |

---

## Validation Rules

1. `recipeId` must reference a valid recipe.
2. `startTime` must be a valid `os.time()` value.
3. `duration` must be ≥ 1.

---

## Memory Considerations

- **Size per entry:** ~50 bytes serialized.
- **Max queue depth:** Config-dependent. Estimated 5–10 concurrent crafts.

---

## Example

```lua
{ recipeId = "craft_iron_sword", startTime = 1719792000, duration = 300 }
```
