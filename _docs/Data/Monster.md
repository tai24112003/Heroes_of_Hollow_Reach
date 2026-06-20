# Monster — Data Schema

> A monster template defining stats, rewards, and loot for enemies in zones.

---

## Purpose

Monsters are the primary source of gold, XP, and loot in the game. Each zone has a `monsterTable` referencing monster template IDs. When a hero hunts in a zone, CombatService resolves combat against monster instances generated from these templates. Monster data is static — defined in data files, read-only at runtime.

**Source:** `_docs/GDD/05_Combat.md`, `_docs/TDD/05_CombatService.md`, `_docs/GDD/10_World.md`

---

## Ownership

| Owner | Scope |
|---|---|
| Data/Monsters module (L3) | Static data. Read-only at runtime |
| CombatService (L4) | Reads monster stats for combat resolution |

---

## Proposed Luau Type Definition

> **PROPOSAL:** Monster template type is implied by GDD/05 combat tables and CombatService.resolveStep() parameters but never given a formal Luau type definition.

```lua
export type MonsterTemplate = {
    id: string,
    name: string,
    species: string,
    hp: number,
    atk: number,
    def: number,
    goldMin: number,
    goldMax: number,
    xp: number,
    lootTable: { LootEntry }?,
}

export type LootEntry = {
    itemId: string,
    dropRate: number,
    rarity: string,
}
```

---

## MonsterTemplate Field Table

| Field | Type | Description | Required | Default | Mutable | Persistent | Replicated | Indexed | Nullable | Validation | Max Size | Example |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| id | string | Unique monster identifier (snake_case) | Yes | — | No | N/A (static) | No | Yes | No | Unique across all monsters | — | `"wolf"` |
| name | string | Display name | Yes | — | No | N/A | No | No | No | Non-empty; ≤ 32 chars | 32 chars | `"Shadow Wolf"` |
| species | string | Species classification for goal matching | Yes | — | No | N/A | No | Yes | No | Non-empty; snake_case | — | `"wolf"` |
| hp | integer | Hit points | Yes | — | No | N/A | No | No | No | ≥ 1 | — | `50` |
| atk | integer | Attack power | Yes | — | No | N/A | No | No | No | ≥ 0 | — | `12` |
| def | integer | Defense | Yes | — | No | N/A | No | No | No | ≥ 0 | — | `8` |
| goldMin | integer | Minimum gold dropped on kill | Yes | — | No | N/A | No | No | No | ≥ 0; ≤ goldMax | — | `5` |
| goldMax | integer | Maximum gold dropped on kill | Yes | — | No | N/A | No | No | No | ≥ goldMin | — | `15` |
| xp | integer | XP awarded on kill | Yes | — | No | N/A | No | No | No | ≥ 0 | — | `20` |
| lootTable | { LootEntry }? | Possible item drops | No | nil | No | N/A | No | No | Yes | If present, valid LootEntry array | 10 | See LootEntry |

---

## LootEntry Field Table

| Field | Type | Description | Required | Default | Mutable | Persistent | Replicated | Indexed | Nullable | Validation | Max Size | Example |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| itemId | string | Item template ID that can drop | Yes | — | No | N/A | No | No | No | Must reference valid ItemTemplate | — | `"iron_sword"` |
| dropRate | number | Probability of drop (0.0–1.0) | Yes | — | No | N/A | No | No | No | 0.0 < dropRate ≤ 1.0 | — | `0.05` |
| rarity | string | Rarity tier of this drop. See Enums: Rarity | Yes | — | No | N/A | No | No | No | Valid Rarity value | — | `"Rare"` |

---

## Monster Tiers (from GDD)

| Tier | Zone | HP Range | ATK Range | Gold Range | XP Range |
|---|---|---|---|---|---|
| T1 | Green Meadow, etc. | 20–60 | 5–12 | 3–15 | 8–25 |
| T2 | Shadow Marsh, etc. | 60–150 | 12–28 | 10–40 | 20–60 |
| T3 | Dragon Peak, etc. | 150–400 | 28–60 | 30–100 | 50–150 |
| Boss | Dungeons | 500–2000 | 50–120 | 200–1000 | 200–500 |

**Source:** `_docs/GDD/05_Combat.md` — reward tables by tier.

---

## Relationships

| Related Type | Relationship | Cardinality | Description |
|---|---|---|---|
| Zone | Referenced by zone.monsterTable | N–N | A monster type can appear in multiple zones |
| ItemTemplate | Referenced by lootTable[].itemId | 1–N | Monster can drop multiple item types |
| Dungeon | Boss monsters referenced by dungeon.bossId | 1–1 | Each dungeon has one boss monster |

---

## Validation Rules

1. `id` must be unique across all monsters.
2. `hp`, `atk`, `def` must be ≥ 0 (hp ≥ 1).
3. `goldMin` ≤ `goldMax`, both ≥ 0.
4. `xp` ≥ 0.
5. `lootTable` entries must reference valid ItemTemplate IDs.
6. `lootTable` drop rates must be in (0.0, 1.0].
7. `species` must be a snake_case string matching GoalService type patterns.

---

## Memory Considerations

- **Size per template:** ~100–200 bytes (static, loaded once).
- **Expected count:** 30–60 monster types across all tiers.
- **Access pattern:** Read during combat resolution. Looked up by ID.

---

## Examples

### T1 Monster

```lua
{
    id = "goblin",
    name = "Forest Goblin",
    species = "goblin",
    hp = 30,
    atk = 8,
    def = 4,
    goldMin = 3,
    goldMax = 10,
    xp = 12,
    lootTable = {
        { itemId = "rusty_dagger", dropRate = 0.10, rarity = "Common" },
    },
}
```

### Dungeon Boss

```lua
{
    id = "forest_guardian",
    name = "Forest Guardian",
    species = "boss",
    hp = 800,
    atk = 65,
    def = 45,
    goldMin = 300,
    goldMax = 600,
    xp = 350,
    lootTable = {
        { itemId = "guardian_blade", dropRate = 0.25, rarity = "Epic" },
        { itemId = "forest_crown", dropRate = 0.05, rarity = "Legendary" },
    },
}
```
