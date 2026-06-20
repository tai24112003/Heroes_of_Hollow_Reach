# ItemInstance — Data Schema

> A specific instance of an equipped item, representing one piece of gear owned by a hero.

---

## Purpose

An ItemInstance is an individual piece of equipment attached to a hero's equipment slot. It references an item template by `itemId` and tracks its own `condition` (durability). ItemInstances are embedded inside Hero tables — they are not top-level entities.

**Source:** `_docs/TDD/03_DataModel.md`, `_docs/GDD/06_Equipment.md`

---

## Ownership

| Owner | Scope |
|---|---|
| HeroService | Equipment slot assignment (via EconomyService.buyItem purchase flow) |
| CombatService | `condition` degradation via `applyWear()` |
| EconomyService | Repair (condition restoration) via `autoRepair()` |

---

## Luau Type Definition

```lua
export type ItemInstance = {
    itemId: string,
    condition: number,
}
```

---

## Field Table

| Field | Type | Description | Required | Default | Mutable | Persistent | Replicated | Indexed | Nullable | Validation | Max Size | Example |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| itemId | string | Template ID referencing an entry in Data/Items | Yes | — | No | Yes | No | Yes | No | Must exist in Items data table | — | `"iron_sword"` |
| condition | number | Current durability (0.0 = broken, 1.0 = pristine) | Yes | 1.0 | Yes | Yes | No | No | No | 0.0 ≤ condition ≤ 1.0 | — | `0.72` |

---

## Relationships

| Related Type | Relationship | Cardinality | Description |
|---|---|---|---|
| Hero | Embedded in hero.equipment[slot] | 1–1 | Each ItemInstance belongs to exactly one hero slot |
| ItemTemplate | Referenced by itemId | N–1 | Many instances may reference the same template |

---

## Lifecycle

| Phase | Trigger | Actions |
|---|---|---|
| **Creation** | `EconomyService.buyItem()` | Create with itemId from shop stock, condition = 1.0. Place in hero's equipment slot |
| **Wear** | `CombatService.applyWear()` | Reduce condition by WEAR_PER_HUNT (default 0.05) after each hunt |
| **Repair** | `EconomyService.autoRepair()` | Restore condition to 1.0. Deduct repair cost from hero gold |
| **Replacement** | `EconomyService.buyItem()` | Old item replaced when hero buys upgrade. Old ItemInstance is discarded (no sell-back in MVP) |
| **Prestige** | `PrestigeService.prestige()` | Equipment on kept hero is preserved. All other equipment is reset |

---

## Validation Rules

1. `itemId` must reference an existing item template in Data/Items.
2. `condition` must be in range `[0.0, 1.0]`.
3. An ItemInstance must always be associated with a hero equipment slot — orphaned instances are invalid.

---

## Versioning

Versioned via parent SaveProfile `schemaVersion`.

---

## Memory Considerations

- **Size per instance:** ~40 bytes serialized.
- **At 30 heroes × 3 slots:** max 90 instances = ~3.6 KB. Negligible.

---

## Examples

### New Weapon

```lua
{ itemId = "iron_sword", condition = 1.0 }
```

### Worn Armor

```lua
{ itemId = "chain_mail", condition = 0.45 }
```

---

# ItemTemplate — Data Schema

> Static item definition from authored data files. NOT a runtime type — this is a config/data table entry.

---

## Purpose

ItemTemplate defines the properties of an item type (stats, price, rarity, slot). These are authored in data files under `Data/Items` and are never modified at runtime. ItemInstances reference templates by `itemId`.

**Source:** `_docs/GDD/06_Equipment.md`, `_docs/TDD/06_EquipmentAI.md`

---

## Ownership

| Owner | Scope |
|---|---|
| Data/Items module (L3) | Static data. Read-only at runtime |
| EquipmentAI (L2) | Reads templates for score calculations |
| EconomyService (L4) | Reads templates for shop pricing and stock |

---

## Proposed Luau Type Definition

> **PROPOSAL:** This type is implied by GDD/06 and TDD/06 but not explicitly defined in any TDD document. Fields are derived from EquipmentAI.rawScore() parameters and GDD/06 equipment descriptions.

```lua
export type ItemTemplate = {
    id: string,
    name: string,
    slot: string,
    rarity: string,
    stats: {
        atk: number?,
        def: number?,
        hp: number?,
        crit: number?,
        spd: number?,
    },
    baseValue: number,
    requiredLevel: number?,
    requiredClass: string?,
}
```

---

## Field Table

| Field | Type | Description | Required | Default | Mutable | Persistent | Replicated | Indexed | Nullable | Validation | Max Size | Example |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| id | string | Unique template identifier (snake_case) | Yes | — | No | N/A (static data) | Yes (Data/) | Yes | No | Unique across all items | — | `"iron_sword"` |
| name | string | Display name | Yes | — | No | N/A | Yes | No | No | Non-empty; ≤ 32 chars | 32 chars | `"Iron Sword"` |
| slot | string | Equipment slot. See Enums: EquipmentSlot | Yes | — | No | N/A | Yes | Yes | No | Valid EquipmentSlot value | — | `"weapon"` |
| rarity | string | Item rarity. See Enums: Rarity | Yes | `"Common"` | No | N/A | Yes | Yes | No | Valid Rarity value | — | `"Rare"` |
| stats | table | Stat bonuses provided when equipped | Yes | `{}` | No | N/A | Yes | No | No | All values ≥ 0 | — | `{ atk = 15, crit = 0.05 }` |
| stats.atk | number? | Attack bonus | No | 0 | No | N/A | Yes | No | Yes | ≥ 0 | — | `15` |
| stats.def | number? | Defense bonus | No | 0 | No | N/A | Yes | No | Yes | ≥ 0 | — | `10` |
| stats.hp | number? | Max HP bonus | No | 0 | No | N/A | Yes | No | Yes | ≥ 0 | — | `20` |
| stats.crit | number? | Crit chance bonus | No | 0 | No | N/A | Yes | No | Yes | 0.0–1.0 | — | `0.05` |
| stats.spd | number? | Speed bonus | No | 0 | No | N/A | Yes | No | Yes | ≥ 0 | — | `5` |
| baseValue | integer | Base gold price before modifiers | Yes | — | No | N/A | Yes | No | No | ≥ 1 | — | `250` |
| requiredLevel | integer? | Minimum hero level to equip | No | nil (no requirement) | No | N/A | Yes | No | Yes | ≥ 1 | — | `10` |
| requiredClass | string? | Restrict to specific class | No | nil (any class) | No | N/A | Yes | No | Yes | Valid HeroClass or nil | — | `"Warrior"` |

---

## Derived Values

These are computed by EquipmentAI, not stored:

| Derived | Formula | Source |
|---|---|---|
| EquipScore | `ATK×1.0 + DEF×0.8 + CRIT×1.5 + HP×0.1` | `_docs/GDD/06_Equipment.md` |
| ValueRatio | `EquipScore / baseValue` | `_docs/GDD/06_Equipment.md` |
| shopPrice | `baseValue × (1 − fameDiscount)` | `_docs/API/EconomyService.md` |

---

## Examples

### Weapon Template

```lua
{
    id = "iron_sword",
    name = "Iron Sword",
    slot = "weapon",
    rarity = "Common",
    stats = { atk = 12 },
    baseValue = 150,
    requiredLevel = 1,
}
```

### Rare Accessory Template

```lua
{
    id = "shadow_ring",
    name = "Shadow Ring",
    slot = "accessory",
    rarity = "Rare",
    stats = { crit = 0.08, spd = 5 },
    baseValue = 800,
    requiredLevel = 15,
}
```
