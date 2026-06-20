# Goal — Data Schema

> A personal objective assigned to a hero. Tracks progress toward a specific target.

---

## Purpose

Goals give heroes short-term objectives (kill 10 wolves, earn 500 gold). Completing a goal fires the `GoalCompleted` event, which triggers fame, mood, and log effects. Goals are embedded inside the Hero table — they are not top-level entities.

**Source:** `_docs/TDD/03_DataModel.md`, `_docs/TDD/10_FameGoalsPrestige.md`, `_docs/API/GoalService.md`

---

## Ownership

| Owner | Scope |
|---|---|
| GoalService | Create (assignInitial), progress tracking, completion detection |

---

## Luau Type Definition

```lua
export type Goal = {
    key: string,
    type: string,
    target: number,
    progress: number,
    flavorActive: string,
    flavorDone: string,
}
```

---

## Field Table

| Field | Type | Description | Required | Default | Mutable | Persistent | Replicated | Indexed | Nullable | Validation | Max Size | Example |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| key | string | Goal template identifier (snake_case) | Yes | — | No | Yes | No | Yes | No | Must match a goal template in Data/Goals | — | `"slay_wolves"` |
| type | string | Goal type for progress matching. Format: `Category:Subtype` | Yes | — | No | Yes | No | Yes | No | Non-empty; follows `Category:Subtype` pattern | — | `"KillType:wolf"` |
| target | integer | Number required to complete the goal | Yes | — | No | Yes | No | No | No | ≥ 1 | — | `10` |
| progress | integer | Current count toward target | Yes | 0 | Yes | Yes | No | No | No | 0 ≤ progress ≤ target | — | `7` |
| flavorActive | string | Display text while goal is in progress | Yes | — | No | Yes | No | No | No | Non-empty; ≤ 64 chars | 64 chars | `"Hunt the pack"` |
| flavorDone | string | Display text when goal is completed | Yes | — | No | Yes | No | No | No | Non-empty; ≤ 64 chars | 64 chars | `"Wolf slayer"` |

---

## Goal Type Patterns

The `type` field uses a `Category:Subtype` pattern for matching progress events.

| Category | Subtype | Progressed By | Example |
|---|---|---|---|
| KillType | Monster species | HeroKilledMonster event (match monsterSpecies) | `"KillType:wolf"` |
| KillZone | Zone ID | HeroKilledMonster event (match zoneId) | `"KillZone:shadow_marsh"` |
| EarnGold | — | GoldEarned event (accumulate amount) | `"EarnGold"` |
| BossKill | Boss ID | BossKilled event (match bossId) | `"BossKill:forest_guardian"` |
| DungeonClear | Dungeon ID | DungeonCleared event (match dungeonId) | `"DungeonClear:crystal_caves"` |

**Source:** `_docs/TDD/10_FameGoalsPrestige.md` — GoalService.progress() switches on type prefix.

---

## Relationships

| Related Type | Relationship | Cardinality | Description |
|---|---|---|---|
| Hero | Embedded in hero.goals | N–1 | Each goal belongs to exactly one hero |

---

## Lifecycle

| Phase | Trigger | Actions |
|---|---|---|
| **Assignment** | `GoalService.assignInitial()` on hero arrival | Select goal templates from Data/Goals; create Goal entries with progress = 0 |
| **Progress** | `GoalService.progress()` on matching event | Increment progress by event amount |
| **Completion** | progress ≥ target | Fire GoalCompleted event; mark goal done; may assign replacement goal |
| **Persistence** | `DataService.saveProfile()` | Serialized as part of hero table |

---

## Validation Rules

1. `key` must reference a valid goal template.
2. `type` must follow the `Category:Subtype` pattern.
3. `target` must be ≥ 1.
4. `progress` must be in range `[0, target]`.
5. `flavorActive` and `flavorDone` must be non-empty strings.
6. A hero may have at most 3 active goals (MVP).

---

## Memory Considerations

- **Size per goal:** ~100–150 bytes serialized.
- **At 30 heroes × 3 goals:** max 90 goals = ~9–13 KB. Manageable.

---

## Examples

### In-Progress Goal

```lua
{
    key = "slay_wolves",
    type = "KillType:wolf",
    target = 10,
    progress = 7,
    flavorActive = "Hunt the pack",
    flavorDone = "Wolf slayer",
}
```

### Completed Goal

```lua
{
    key = "earn_gold_500",
    type = "EarnGold",
    target = 500,
    progress = 500,
    flavorActive = "Amass a fortune",
    flavorDone = "Wealthy adventurer",
}
```
