# Hero — Data Schema

> The central entity of the simulation. Each hero is an autonomous NPC owned by a player's town.

---

## Purpose

A Hero represents one adventurer in the player's town. Heroes make autonomous decisions (shop, hunt, rest), gain XP, equip gear, form relationships, and pursue goals. The Hero table is the most frequently read and written data structure in the game — every simulation tick touches multiple hero fields.

**Source:** `_docs/TDD/03_DataModel.md`, `_docs/GDD/03_HeroSystem.md`, `_docs/GDD/12_Progression.md`

---

## Ownership

| Owner | Scope |
|---|---|
| HeroService | Lifecycle (create, remove), state FSM, stats, equipment slots, level/xp, id/name/class |
| MoodService | `mood` field |
| FameService | `fame` field |
| GoalService | `goals` array |
| RelationshipService | `relationships` map |
| EconomyService | `gold` field (purchases, repairs) |
| CombatService | `gold` field (monster drops — documented exception), `stats.hp` (combat damage) |
| PartyService | `gold` field (dungeon rewards — documented exception) |

---

## Luau Type Definition

```lua
export type Hero = {
    id: string,
    name: string,
    class: string,
    level: number,
    xp: number,
    rank: string,
    stats: HeroStats,
    skills: { string },
    equipment: {
        weapon: ItemInstance?,
        armor: ItemInstance?,
        accessory: ItemInstance?,
    },
    gold: number,
    traits: { string },
    personality: string,
    wealth: string,
    mood: number,
    fame: number,
    goals: { Goal },
    relationships: { [string]: RelData },
    state: string,
    stateData: HeroStateData,
}
```

---

## Field Table

| Field | Type | Description | Required | Default | Mutable | Persistent | Replicated | Indexed | Nullable | Validation | Max Size | Example |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| id | string | Unique identifier (generated GUID) | Yes | Generated | No | Yes | Yes | Yes | No | Non-empty string; unique per player | — | `"a1b2c3d4"` |
| name | string | Display name (generated or assigned) | Yes | Generated | No | Yes | Yes | No | No | Non-empty; ≤ 32 chars | 32 chars | `"Kaela"` |
| class | string | Hero class. See Enums: HeroClass | Yes | Assigned on spawn | No | Yes | Yes | Yes | No | Must be a valid HeroClass enum value | — | `"Warrior"` |
| level | integer | Current level | Yes | 1 | Yes | Yes | Yes | No | No | ≥ 1; ≤ MAX_LEVEL | — | `12` |
| xp | integer | Experience points toward next level | Yes | 0 | Yes | Yes | No | No | No | ≥ 0 | — | `340` |
| rank | string | Current rank. See Enums: HeroRank | Yes | `"Rookie"` | Yes | Yes | Yes | No | No | Must be a valid HeroRank enum value | — | `"Veteran"` |
| stats | HeroStats | Combat statistics sub-table. See HeroStats section | Yes | Class-based defaults | Yes | Yes | Partial | No | No | See HeroStats validation | — | See HeroStats |
| skills | { string } | Learned skill IDs | Yes | `{}` | Yes | Yes | No | No | No | Valid skill IDs; max 6 per hero (proposal) | 6 | `{"slash", "fireball"}` |
| equipment | table | Equipment slots: weapon, armor, accessory | Yes | `{ weapon = nil, armor = nil, accessory = nil }` | Yes | Yes | No | No | No | Each slot nil or valid ItemInstance | 3 slots | See ItemInstance |
| gold | integer | Hero's personal gold | Yes | 0 | Yes | Yes | No | No | No | ≥ 0; ≤ 999,999 | — | `1500` |
| traits | { string } | Personality traits (2 per hero). See Enums: Trait | Yes | Rolled on spawn | No | Yes | No | No | No | 2 valid Trait enum values; no duplicates | 2 | `{"Brave", "Lucky"}` |
| personality | string | Behavioral personality. See Enums: Personality | Yes | Rolled on spawn | No | Yes | No | No | No | Must be a valid Personality enum value | — | `"Aggressive"` |
| wealth | string | Spending behavior. See Enums: WealthClass | Yes | Rolled on spawn | No | Yes | No | No | No | Must be a valid WealthClass enum value | — | `"Spender"` |
| mood | integer | Current mood value | Yes | 75 | Yes | Yes | Yes (as band) | No | No | 0–100 clamped | — | `82` |
| fame | integer | Personal fame points | Yes | 0 | Yes | Yes | No | No | No | ≥ 0; ≤ 1,000 | — | `45` |
| goals | { Goal } | Active goals. See Goal schema | Yes | `{}` (assigned on arrival) | Yes | Yes | No | No | No | Valid Goal tables; max 3 (MVP) | 3 | See Goal |
| relationships | { [string]: RelData } | Map of heroId → relationship data. See RelData schema | Yes | `{}` | Yes | Yes | No | No | No | Keys are valid hero IDs; max 8 entries (PERF-07) | 8 | See RelData |
| state | string | Current FSM state. See Enums: HeroState | Yes | `"Resting"` | Yes | Yes | Yes | Yes | No | Must be a valid HeroState enum value | — | `"Hunting"` |
| stateData | HeroStateData | State-specific mutable data | Yes | `{ stateStartTime = 0 }` | Yes | Yes | No | No | No | See HeroStateData section | — | See below |

---

## HeroStats Sub-Structure

Embedded in `hero.stats`. All stat values are base + level-up bonuses (before equipment).

| Field | Type | Description | Required | Default | Mutable | Persistent | Replicated | Nullable | Validation | Example |
|---|---|---|---|---|---|---|---|---|---|---|
| hp | integer | Current hit points | Yes | = maxHp | Yes | Yes | Yes | No | 0 ≤ hp ≤ maxHp | `85` |
| maxHp | integer | Maximum hit points | Yes | Class-based | Yes | Yes | No | No | ≥ 1 | `100` |
| atk | integer | Attack power | Yes | Class-based | Yes | Yes | No | No | ≥ 0 | `15` |
| def | integer | Defense | Yes | Class-based | Yes | Yes | No | No | ≥ 0 | `10` |
| spd | integer | Speed | Yes | Class-based | Yes | Yes | No | No | ≥ 0 | `12` |
| crit | number | Critical hit chance (0.0–1.0) | Yes | Class-based | Yes | Yes | No | No | 0.0 ≤ crit ≤ 1.0 | `0.05` |

**Source:** `_docs/GDD/12_Progression.md` — base stats per class.

### MVP Base Stats by Class (Level 1)

| Class | hp | atk | def | spd | crit |
|---|---|---|---|---|---|
| Warrior | 120 | 12 | 14 | 8 | 0.05 |
| Archer | 80 | 14 | 8 | 14 | 0.10 |
| Mage | 70 | 18 | 6 | 10 | 0.08 |

**Source:** `_docs/GDD/12_Progression.md`

---

## HeroStateData Sub-Structure

Embedded in `hero.stateData`. Contains state-specific data that changes with FSM transitions. Fields vary by current state — only `stateStartTime` is always present.

| Field | Type | Description | Present When | Persistent | Nullable | Example |
|---|---|---|---|---|---|---|
| stateStartTime | number | `os.clock()` when current state began | Always | No (runtime) | No | `245.031` |
| zoneId | string | Zone the hero is travelling to or hunting in | Travelling, Hunting | No | Yes | `"shadow_marsh"` |
| targetMonsterId | string | Monster currently being fought | Hunting (in combat) | No | Yes | `"wolf_03"` |
| partyId | string | Party the hero belongs to | Hunting (in dungeon) | No | Yes | `"party_a1b2"` |
| hospitalEndTime | number | `os.clock()` when hospitalization ends | Hospitalized | No | No | `305.5` |
| shoppingList | { string } | Item slots the hero wants to fill | Shopping | No | Yes | `{"weapon", "armor"}` |

**Note:** `stateStartTime` uses `os.clock()` (monotonic) and is runtime-only — it resets each session. On load, heroes resume at `Resting` with a fresh `stateStartTime`. See DataDictionary.md Timestamp Conventions.

---

## Relationships

| Related Type | Relationship | Cardinality | Description |
|---|---|---|---|
| ItemInstance | equipment.weapon/armor/accessory | 0–3 embedded | Hero owns up to 3 equipped items |
| Goal | goals | 0–3 embedded | Hero pursues up to 3 goals |
| RelData | relationships[heroId] | 0–8 mapped | Relationship scores with other heroes |
| Zone | stateData.zoneId | 0–1 reference | Zone hero is currently in |
| Party | stateData.partyId | 0–1 reference | Party hero currently belongs to |
| Player | Implicit (heroes stored in player's profile) | N–1 | Each hero belongs to exactly one player |

---

## Lifecycle

| Phase | Trigger | Actions |
|---|---|---|
| **Spawn** | `SpawnerService.tryArrival()` | Generate ID, roll name/class/traits/personality/wealth, set stats from class template, set state to Resting, assign initial goals |
| **Active** | Simulation tick | FSM transitions, stat changes, equipment changes, gold earned/spent, mood shifts, goal progress, relationship changes |
| **Prestige Keep** | `PrestigeService.prestige()` | One hero kept; reset to level 1 with legacy bonus stats |
| **Removal** | `HeroService.remove()` — hero dismissed or dies permanently (future mechanic) | Remove from heroes table, clean up relationships, disband party if in one |
| **Save** | `DataService.saveProfile()` | Serialize all persistent fields to DataStore |
| **Load** | `DataService.loadProfile()` | Deserialize from DataStore; set state to Resting; set stateStartTime to current os.clock() |

---

## Validation Rules

1. `id` must be unique among all heroes for a given player.
2. `class` must be a valid HeroClass enum value.
3. `level` must be ≥ 1. `xp` must be ≥ 0.
4. `stats.hp` must be in range `[0, stats.maxHp]`.
5. `stats.crit` must be in range `[0.0, 1.0]`.
6. `traits` must contain exactly 2 values, no duplicates, all valid Trait enum values.
7. `personality` must be a valid Personality enum value.
8. `wealth` must be a valid WealthClass enum value.
9. `mood` must be clamped to `[0, 100]`.
10. `fame` must be clamped to `[0, 1000]`.
11. `goals` must contain ≤ 3 entries, each a valid Goal table.
12. `relationships` must contain ≤ 8 entries (PERF-07). Keys must reference existing hero IDs.
13. `state` must be a valid HeroState enum value.
14. `gold` must be ≥ 0.
15. Equipment slots must each be nil or a valid ItemInstance.

---

## Versioning

Hero schema is versioned via the parent SaveProfile's `schemaVersion`. Migrations handle field additions/removals.

| Version | Change |
|---|---|
| 1 | Initial schema |

---

## Memory Considerations

- **Size per hero:** ~500–800 bytes serialized (depends on equipment, goals, relationships).
- **At 30 heroes:** ~15–24 KB for hero data alone.
- **Hot path fields:** `id`, `state`, `stats.hp`, `gold` — read every tick. Keep these at top level for fast access.
- **Replication:** Only `id`, `hp`, `state`, `x`, `z`, `moodBand` are replicated via StateReplicator. Full hero data stays server-side.

---

## Examples

### Newly Spawned Hero

```lua
{
    id = "f7a1c3d9",
    name = "Kaela",
    class = "Warrior",
    level = 1,
    xp = 0,
    rank = "Rookie",
    stats = { hp = 120, maxHp = 120, atk = 12, def = 14, spd = 8, crit = 0.05 },
    skills = {},
    equipment = { weapon = nil, armor = nil, accessory = nil },
    gold = 0,
    traits = { "Brave", "Lucky" },
    personality = "Aggressive",
    wealth = "Normal",
    mood = 75,
    fame = 0,
    goals = {},
    relationships = {},
    state = "Resting",
    stateData = { stateStartTime = 10.5 },
}
```

### Mid-Game Hero

```lua
{
    id = "f7a1c3d9",
    name = "Kaela",
    class = "Warrior",
    level = 12,
    xp = 340,
    rank = "Veteran",
    stats = { hp = 85, maxHp = 180, atk = 28, def = 32, spd = 15, crit = 0.07 },
    skills = { "slash", "shield_bash" },
    equipment = {
        weapon = { itemId = "iron_sword", condition = 0.72 },
        armor = { itemId = "chain_mail", condition = 0.90 },
        accessory = nil,
    },
    gold = 1500,
    traits = { "Brave", "Lucky" },
    personality = "Aggressive",
    wealth = "Normal",
    mood = 82,
    fame = 45,
    goals = {
        { key = "slay_wolves", type = "KillType:wolf", target = 10, progress = 7, flavorActive = "Hunt the pack", flavorDone = "Wolf slayer" },
    },
    relationships = {
        ["b2c3d4e5"] = { score = 65, lastInteraction = 1719792000 },
    },
    state = "Hunting",
    stateData = { stateStartTime = 245.031, zoneId = "shadow_marsh" },
}
```
