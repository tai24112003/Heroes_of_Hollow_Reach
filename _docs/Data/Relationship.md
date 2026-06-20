# RelData — Data Schema

> Relationship data between two heroes. Tracks friendship score and interaction history.

---

## Purpose

RelData represents the relationship between two heroes. It is stored as a map entry in `hero.relationships[otherHeroId]`. Relationships are bidirectional — if hero A has a RelData entry for hero B, hero B should have a corresponding entry for hero A (maintained by RelationshipService).

**Source:** `_docs/TDD/03_DataModel.md` (referenced as `{ [string]: RelData }` but never formally defined), `_docs/TDD/08_MoodRelationships.md`, `_docs/API/RelationshipService.md`

> **FORMALIZATION NOTE:** The `RelData` type is referenced in the Hero type definition (`relationships: { [string]: RelData }`) but is never formally defined in any TDD document. This schema formalizes the type based on RelationshipService's documented behavior: `tickSocial()` updates relationship scores, `getRelationship()` returns relationship data, and the sparse map design is documented in `_docs/TDD/08_MoodRelationships.md`.

---

## Ownership

| Owner | Scope |
|---|---|
| RelationshipService | Full lifecycle — create, update score, cleanup |

---

## Proposed Luau Type Definition

> **PROPOSAL:** This type is derived from RelationshipService API behavior and MoodRelationships TDD. The `score` field is directly implied by `tickSocial()` and `getRelationship()`. The `lastInteraction` field is proposed to support interaction cooldowns and stale relationship pruning.

```lua
export type RelData = {
    score: number,
    lastInteraction: number,
}
```

---

## Field Table

| Field | Type | Description | Required | Default | Mutable | Persistent | Replicated | Indexed | Nullable | Validation | Max Size | Example |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| score | number | Relationship strength. Positive = friendship, negative = rivalry | Yes | 0 | Yes | Yes | No | No | No | -100 ≤ score ≤ 100 | — | `65` |
| lastInteraction | integer | `os.time()` of last interaction (for cooldown/pruning) | Yes | Current `os.time()` | Yes | Yes | No | No | No | Valid os.time() value | — | `1719792000` |

### Proposed Additional Fields

> **PROPOSAL:** The following fields may be useful but are not directly implied by existing documentation. Documented here as proposals for implementation consideration.

| Field | Type | Description | Justification |
|---|---|---|---|
| sharedKills | integer | Number of monsters killed together | `_docs/TDD/08_MoodRelationships.md` implies shared combat builds relationships. Counter would enable goal-like tracking |
| rivalryReason | string? | Why relationship turned negative | Would improve event log flavor text for rivalries |

---

## Score Mechanics

| Action | Score Change | Source |
|---|---|---|
| Hunt in same zone | +1 per tick (proposal) | `_docs/TDD/08_MoodRelationships.md` — tickSocial() updates scores |
| Complete dungeon together | +5 (proposal) | `_docs/GDD/11_Dungeons.md` — shared challenge builds bonds |
| One hero defeats the other's target | -2 (proposal) | `_docs/TDD/08_MoodRelationships.md` — competitive personality friction |
| Idle in town together | +1 per interaction (proposal) | `_docs/TDD/08_MoodRelationships.md` — social tick during Resting |

> **NOTE:** Exact score change values are not specified in the documentation. The values above are proposals based on the described relationship mechanics. Actual tuning values should be defined in Config.

### Score Bands

| Band | Range | Effect |
|---|---|---|
| Close Friend | 75–100 | Mood bonus when together; prefer same zones |
| Friend | 25–74 | Slight mood bonus when together |
| Neutral | -24–24 | No effect |
| Rival | -74– -25 | Mood penalty when together |
| Nemesis | -100– -75 | Strong mood penalty; avoid same zones |

> **PROPOSAL:** Score bands are not explicitly defined in documentation but are implied by the relationship system's influence on mood and zone choice described in `_docs/TDD/08_MoodRelationships.md`.

---

## Relationships

| Related Type | Relationship | Cardinality | Description |
|---|---|---|---|
| Hero | Map key in hero.relationships | N–N (sparse) | Each hero can have relationships with up to 8 other heroes |

---

## Lifecycle

| Phase | Trigger | Actions |
|---|---|---|
| **Creation** | `RelationshipService.tickSocial()` — first interaction between two heroes | Create RelData entry in both heroes' relationship maps |
| **Update** | `RelationshipService.tickSocial()` — subsequent interactions | Adjust score based on interaction type |
| **Cap enforcement** | Relationship count exceeds MAX_RELATIONSHIPS (8) | Prune weakest (closest to 0) relationship |
| **Hero removal** | `HeroService.remove()` | Remove all RelData entries referencing the removed hero |
| **Persistence** | `DataService.saveProfile()` | Serialized as part of hero table |

---

## Validation Rules

1. `score` must be clamped to `[-100, 100]`.
2. `lastInteraction` must be a valid `os.time()` value.
3. Map keys must reference existing hero IDs belonging to the same player.
4. Total entries per hero must not exceed MAX_RELATIONSHIPS (8) per PERF-07.
5. Relationships must be bidirectional — if A→B exists, B→A must also exist with the same score.

---

## Memory Considerations

- **Size per entry:** ~30 bytes serialized.
- **At 30 heroes × 8 relationships each:** max 240 entries (120 unique pairs) = ~3.6 KB. Negligible.
- **Sparse map:** Only heroes who have interacted have entries. Most heroes will have 2–5 relationships, not the max 8.

---

## Examples

### Friendship

```lua
-- In hero "f7a1c3d9".relationships:
["b2c3d4e5"] = { score = 65, lastInteraction = 1719792000 }
```

### Rivalry

```lua
-- In hero "f7a1c3d9".relationships:
["d4e5f6a7"] = { score = -42, lastInteraction = 1719788400 }
```
