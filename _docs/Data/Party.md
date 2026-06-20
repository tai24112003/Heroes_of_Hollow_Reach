# Party — Data Schema

> A group of heroes undertaking a dungeon together. Runtime-only — not persisted.

---

## Purpose

A Party is a temporary grouping of heroes formed for dungeon exploration. Parties have their own FSM (Forming → Exploring → Fighting → BossFight → Completed/Retreated). Parties are runtime-only — they are disbanded on server shutdown and not saved to DataStore.

**Source:** `_docs/TDD/03_DataModel.md`, `_docs/TDD/07_PartyService.md`, `_docs/GDD/11_Dungeons.md`

---

## Ownership

| Owner | Scope |
|---|---|
| PartyService | Full lifecycle — create, tick, complete, retreat, disband |

---

## Luau Type Definition

```lua
export type Party = {
    id: string,
    leaderId: string,
    memberIds: { string },
    dungeonId: string,
    state: string,
    room: number,
}
```

---

## Field Table

| Field | Type | Description | Required | Default | Mutable | Persistent | Replicated | Indexed | Nullable | Validation | Max Size | Example |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| id | string | Unique party identifier (generated) | Yes | Generated | No | **No** | No | Yes | No | Non-empty; unique per player session | — | `"party_a1b2"` |
| leaderId | string | Hero ID of the party leader | Yes | First eligible hero | No | **No** | No | Yes | No | Must reference existing hero | — | `"f7a1c3d9"` |
| memberIds | { string } | Array of hero IDs in the party | Yes | `{ leaderId }` | Yes | **No** | No | No | No | 1–3 entries (MVP party size 3); all valid hero IDs | 3 | `{"f7a1c3d9", "b2c3d4e5", "c3d4e5f6"}` |
| dungeonId | string | Dungeon template ID being explored | Yes | — | No | **No** | No | Yes | No | Must reference valid dungeon in Data/Dungeons | — | `"crystal_caves"` |
| state | string | Current party FSM state. See Enums: PartyState | Yes | `"Forming"` | Yes | **No** | No | Yes | No | Valid PartyState enum value | — | `"Exploring"` |
| room | integer | Current room index in the dungeon (0-based) | Yes | 0 | Yes | **No** | No | No | No | 0 ≤ room < dungeon.roomCount | — | `2` |

---

## Relationships

| Related Type | Relationship | Cardinality | Description |
|---|---|---|---|
| Hero | memberIds references | 1–3 | Party contains 1–3 heroes |
| Hero | leaderId references | 1 | One hero is the leader |
| Dungeon | dungeonId references | 1 | Party explores one dungeon |
| Player | Implicit (party exists within player's simulation) | N–1 | Party belongs to one player |

---

## Lifecycle

| Phase | Trigger | Actions |
|---|---|---|
| **Formation** | `PartyService.tryForm()` | Find eligible heroes (Legendary, healthy, not in party). Create party with state = Forming. Set heroes to Hunting state with partyId in stateData |
| **Exploration** | `PartyService.tickRoom()` | Advance through dungeon rooms. Fight monsters per room. Transition state between Exploring → Fighting → BossFight |
| **Completion** | Last room cleared + boss defeated | State → Completed. Distribute rewards (gold, XP, loot). Fire BossKilled, DungeonCleared events. Return heroes to town |
| **Retreat** | `PartyService.retreat()` — too many defeats | State → Retreated. Partial rewards. Return heroes to town |
| **Disband** | `PartyService.disband()` — hero stuck detection or manual | Remove party. Set hero states to Resting |
| **Server shutdown** | BindToClose | All parties are implicitly destroyed. Not persisted |

---

## Reward Distribution

On dungeon completion, rewards are split among surviving party members.

| Reward | Distribution | Source |
|---|---|---|
| Gold | Even split: `totalGold / #survivors` | `_docs/GDD/11_Dungeons.md` |
| XP | Full amount to each survivor (not split) | `_docs/GDD/11_Dungeons.md` |
| Loot | One random roll per survivor | `_docs/GDD/11_Dungeons.md` |

**Source:** `_docs/TDD/07_PartyService.md` — complete() distributes rewards.

---

## Validation Rules

1. `memberIds` must contain 1–3 entries (MVP party size is 3).
2. All `memberIds` must reference existing heroes belonging to the same player.
3. `leaderId` must be one of the `memberIds`.
4. `dungeonId` must reference a valid dungeon template.
5. `room` must be ≥ 0 and < the dungeon's room count.
6. `state` must be a valid PartyState enum value.
7. A hero may belong to at most one party at a time.

---

## Memory Considerations

- **Size per party:** ~120 bytes (runtime only, not serialized).
- **Max concurrent parties:** Limited by hero count / party size. At 30 heroes, max ~10 parties. Negligible memory.
- **Not persisted:** Zero DataStore cost.

---

## Examples

### Newly Formed Party

```lua
{
    id = "party_a1b2",
    leaderId = "f7a1c3d9",
    memberIds = { "f7a1c3d9", "b2c3d4e5", "c3d4e5f6" },
    dungeonId = "crystal_caves",
    state = "Forming",
    room = 0,
}
```

### Mid-Dungeon Party

```lua
{
    id = "party_a1b2",
    leaderId = "f7a1c3d9",
    memberIds = { "f7a1c3d9", "b2c3d4e5", "c3d4e5f6" },
    dungeonId = "crystal_caves",
    state = "Fighting",
    room = 3,
}
```
