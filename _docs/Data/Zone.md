# Zone — Data Schema

> A huntable area in the world. Static data definition — zones are authored, not created at runtime.

---

## Purpose

Zones are areas where heroes travel to hunt monsters. Each zone has a power requirement, reward value, monster table, and tier. Heroes choose zones via `HeroService.chooseZone()` using the ZoneScore formula. Zone data is static — defined in data files, read-only at runtime.

**Source:** `_docs/GDD/10_World.md`, `_docs/TDD/04_HeroService.md` (chooseZone), `_docs/API/TownService.md` (getUnlockedZones)

---

## Ownership

| Owner | Scope |
|---|---|
| Data/Zones module (L3) | Static data. Read-only at runtime |
| HeroService (L4) | Reads zone data for chooseZone() |
| TownService (L4) | Tracks which zones are unlocked via town level |

---

## Proposed Luau Type Definition

> **PROPOSAL:** Zone is referenced throughout GDD/10, TDD/04, and API contracts but never given a formal Luau type. Fields are derived from chooseZone() parameters and GDD/10 zone descriptions.

```lua
export type ZoneTemplate = {
    id: string,
    name: string,
    tier: string,
    power: number,
    rewardValue: number,
    monsterTable: { string },
    unlockRequirements: {
        townLevel: number?,
        heroRank: string?,
    },
}
```

---

## Field Table

| Field | Type | Description | Required | Default | Mutable | Persistent | Replicated | Indexed | Nullable | Validation | Max Size | Example |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| id | string | Unique zone identifier (snake_case) | Yes | — | No | N/A (static) | Yes | Yes | No | Unique across all zones | — | `"shadow_marsh"` |
| name | string | Display name | Yes | — | No | N/A | Yes | No | No | Non-empty; ≤ 32 chars | 32 chars | `"Shadow Marsh"` |
| tier | string | Zone difficulty tier. See Enums: ZoneTier | Yes | — | No | N/A | Yes | Yes | No | Valid ZoneTier value | — | `"T2"` |
| power | number | Recommended hero power level | Yes | — | No | N/A | Yes | No | No | ≥ 1 | — | `15` |
| rewardValue | number | Base reward multiplier for ZoneScore | Yes | — | No | N/A | Yes | No | No | > 0 | — | `2.5` |
| monsterTable | { string } | Array of monster template IDs that can spawn | Yes | — | No | N/A | No | No | No | All must reference valid monsters; ≥ 1 entry | 20 | `{"wolf", "shadow_bat", "marsh_troll"}` |
| unlockRequirements | table | Conditions to unlock this zone | Yes | `{}` | No | N/A | Yes | No | No | See sub-fields | — | See below |
| unlockRequirements.townLevel | integer? | Minimum town level required | No | nil | No | N/A | Yes | No | Yes | ≥ 1 | — | `3` |
| unlockRequirements.heroRank | string? | Minimum hero rank required to enter | No | nil | No | N/A | Yes | No | Yes | Valid HeroRank value | — | `"Veteran"` |

---

## ZoneScore Formula

Heroes choose zones using this formula. Higher score = more attractive zone.

```
ZoneScore = RewardValue × PersonalityBias × MoodFactor × Confidence − DangerPenalty
```

| Term | Source | Description |
|---|---|---|
| RewardValue | Zone data (`rewardValue`) | Base attractiveness |
| PersonalityBias | Hero personality vs zone tier | Aggressive heroes prefer high-reward; Cautious prefer safe |
| MoodFactor | MoodService.moodFactor() | Happy = ×1.2, Content = ×1.0, Low = ×0.8, Miserable = ×0.5 |
| Confidence | `heroPower / zone.power` | How well-matched the hero is |
| DangerPenalty | `max(0, zone.power − heroPower) × DANGER_K` | Penalty for under-leveled zones |

**Source:** `_docs/GDD/10_World.md`, `_docs/TDD/04_HeroService.md`

---

## Relationships

| Related Type | Relationship | Cardinality | Description |
|---|---|---|---|
| Monster | monsterTable references | 1–N | Zone spawns multiple monster types |
| Hero | stateData.zoneId references | N–N | Multiple heroes can be in one zone |
| Dungeon | Dungeon zones share the Zone model | 1–1 | Dungeons are special zone-like areas |

---

## Lifecycle

Zones are static data — no runtime lifecycle. They are loaded once from Data/Zones on server start.

---

## Validation Rules

1. `id` must be unique across all zones.
2. `tier` must be a valid ZoneTier value.
3. `power` must be ≥ 1.
4. `rewardValue` must be > 0.
5. `monsterTable` must contain ≥ 1 valid monster template ID.
6. If `unlockRequirements.heroRank` is set, it must be a valid HeroRank value.

---

## Memory Considerations

- **Size per zone:** ~150 bytes (static data, loaded once).
- **Expected count:** 10–20 zones in MVP.
- **Access pattern:** Read-only. Iterated in chooseZone() per hero per tick — keep collection small.

---

## Examples

### T1 Starter Zone

```lua
{
    id = "green_meadow",
    name = "Green Meadow",
    tier = "T1",
    power = 3,
    rewardValue = 1.0,
    monsterTable = { "slime", "rabbit", "goblin" },
    unlockRequirements = {},
}
```

### T2 Mid-Tier Zone

```lua
{
    id = "shadow_marsh",
    name = "Shadow Marsh",
    tier = "T2",
    power = 15,
    rewardValue = 2.5,
    monsterTable = { "wolf", "shadow_bat", "marsh_troll" },
    unlockRequirements = { townLevel = 3, heroRank = "Veteran" },
}
```
