# Dungeon — Data Schema

> A multi-room challenge area requiring a party of heroes. Static data definition.

---

## Purpose

Dungeons are special zones that require a party (size 3 MVP) to enter. Each dungeon has a sequence of rooms with monster encounters and a final boss. Dungeon templates are static data — defined in data files, read-only at runtime. Party progression through a dungeon is tracked by the Party's `room` field.

**Source:** `_docs/GDD/11_Dungeons.md`, `_docs/TDD/07_PartyService.md`, `_docs/API/PartyService.md`

---

## Ownership

| Owner | Scope |
|---|---|
| Data/Dungeons module (L3) | Static data. Read-only at runtime |
| PartyService (L5) | Reads dungeon data for room progression and reward distribution |

---

## Proposed Luau Type Definition

> **PROPOSAL:** Dungeon structure is implied by GDD/11 and PartyService.tickRoom() but never given a formal type. Fields derived from party progression mechanics and GDD/11 dungeon descriptions.

```lua
export type DungeonTemplate = {
    id: string,
    name: string,
    tier: string,
    roomCount: number,
    rooms: { DungeonRoom },
    bossId: string,
    entryRequirements: {
        minPartySize: number,
        minHeroRank: string,
        minHeroPower: number?,
    },
    rewards: {
        goldMin: number,
        goldMax: number,
        xpBonus: number,
        lootTable: { LootEntry }?,
    },
}

export type DungeonRoom = {
    monsterIds: { string },
    monsterCount: number,
}
```

---

## DungeonTemplate Field Table

| Field | Type | Description | Required | Default | Mutable | Persistent | Replicated | Indexed | Nullable | Validation | Max Size | Example |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| id | string | Unique dungeon identifier (snake_case) | Yes | — | No | N/A (static) | No | Yes | No | Unique across all dungeons | — | `"crystal_caves"` |
| name | string | Display name | Yes | — | No | N/A | No | No | No | Non-empty; ≤ 32 chars | 32 chars | `"Crystal Caves"` |
| tier | string | Difficulty tier. See Enums: ZoneTier | Yes | — | No | N/A | No | Yes | No | `"Dungeon"` or `"Raid"` | — | `"Dungeon"` |
| roomCount | integer | Total rooms including boss room | Yes | — | No | N/A | No | No | No | ≥ 2 (at least 1 room + boss) | — | `5` |
| rooms | { DungeonRoom } | Room definitions (ordered) | Yes | — | No | N/A | No | No | No | Length = roomCount − 1 (boss room is implicit) | 20 | See DungeonRoom |
| bossId | string | Monster template ID for the boss | Yes | — | No | N/A | No | Yes | No | Must reference valid MonsterTemplate | — | `"crystal_golem"` |
| entryRequirements | table | Party requirements to enter | Yes | — | No | N/A | No | No | No | See sub-fields | — | See below |
| entryRequirements.minPartySize | integer | Minimum heroes in party | Yes | 3 (MVP) | No | N/A | No | No | No | ≥ 1; ≤ max party size | — | `3` |
| entryRequirements.minHeroRank | string | Minimum rank for all party members | Yes | `"Legendary"` | No | N/A | No | No | No | Valid HeroRank value | — | `"Legendary"` |
| entryRequirements.minHeroPower | number? | Minimum average party power | No | nil | No | N/A | No | No | Yes | ≥ 1 | — | `40` |
| rewards | table | Completion rewards | Yes | — | No | N/A | No | No | No | See sub-fields | — | See below |
| rewards.goldMin | integer | Minimum gold reward (split among party) | Yes | — | No | N/A | No | No | No | ≥ 0 | — | `500` |
| rewards.goldMax | integer | Maximum gold reward | Yes | — | No | N/A | No | No | No | ≥ goldMin | — | `1500` |
| rewards.xpBonus | integer | Bonus XP per party member | Yes | — | No | N/A | No | No | No | ≥ 0 | — | `200` |
| rewards.lootTable | { LootEntry }? | Boss-specific loot table | No | nil | No | N/A | No | No | Yes | Valid LootEntry array | 10 | See Monster.md LootEntry |

---

## DungeonRoom Field Table

| Field | Type | Description | Required | Default | Mutable | Persistent | Replicated | Indexed | Nullable | Validation | Max Size | Example |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| monsterIds | { string } | Monster template IDs in this room | Yes | — | No | N/A | No | No | No | All must reference valid MonsterTemplate IDs | 5 | `{"crystal_bat", "crystal_golem_minor"}` |
| monsterCount | integer | Number of monsters to spawn | Yes | — | No | N/A | No | No | No | ≥ 1 | — | `3` |

---

## Relationships

| Related Type | Relationship | Cardinality | Description |
|---|---|---|---|
| Party | Party.dungeonId references | N–1 | Multiple parties can attempt the same dungeon (different players) |
| Monster | rooms[].monsterIds and bossId reference | 1–N | Dungeon uses multiple monster types |
| ItemTemplate | rewards.lootTable[].itemId references | 1–N | Dungeon can drop multiple items |

---

## Validation Rules

1. `id` must be unique across all dungeons.
2. `roomCount` must be ≥ 2.
3. `rooms` length must equal `roomCount - 1` (last room is boss, derived from `bossId`).
4. `bossId` must reference a valid MonsterTemplate.
5. All `rooms[].monsterIds` must reference valid MonsterTemplates.
6. `entryRequirements.minHeroRank` must be a valid HeroRank value.
7. `rewards.goldMin` ≤ `rewards.goldMax`.

---

## Memory Considerations

- **Size per dungeon:** ~300–500 bytes (static, loaded once).
- **Expected count:** 3–5 dungeons in MVP.

---

## Examples

### Standard Dungeon

```lua
{
    id = "crystal_caves",
    name = "Crystal Caves",
    tier = "Dungeon",
    roomCount = 5,
    rooms = {
        { monsterIds = { "crystal_bat" }, monsterCount = 3 },
        { monsterIds = { "crystal_bat", "crystal_spider" }, monsterCount = 4 },
        { monsterIds = { "crystal_golem_minor" }, monsterCount = 2 },
        { monsterIds = { "crystal_spider", "crystal_golem_minor" }, monsterCount = 3 },
    },
    bossId = "crystal_golem",
    entryRequirements = {
        minPartySize = 3,
        minHeroRank = "Legendary",
        minHeroPower = 40,
    },
    rewards = {
        goldMin = 500,
        goldMax = 1500,
        xpBonus = 200,
        lootTable = {
            { itemId = "crystal_blade", dropRate = 0.20, rarity = "Epic" },
            { itemId = "crystal_crown", dropRate = 0.03, rarity = "Legendary" },
        },
    },
}
```
