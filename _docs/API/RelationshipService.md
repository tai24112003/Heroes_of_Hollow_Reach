# RelationshipService — API Contract

> **Layer:** 5 (Depth) | **Init Phase:** 4 | **Authority:** Server

---

## Purpose

RelationshipService tracks Friend/Rival bonds between heroes using a sparse per-hero affinity map. Shared activity and trait compatibility drive affinity changes on a slow social tick.

**Responsibilities:**
- Track per-hero relationship map (`{ [heroId]: RelData }`)
- Advance affinity based on shared zone activity, rest proximity, and trait compatibility
- Promote/demote relationships at affinity thresholds (Neutral → Friend, Neutral → Rival)
- Cap relationship entries per hero (MAX_RELATIONSHIPS, default 8)
- Prune weakest entries when cap is reached

**Ownership:** Relationship maps per hero.

**Dependencies:** Types (L0), Config (L1 — affinity thresholds, MAX_RELATIONSHIPS), EventBus (L6), HeroService (L4 — hero roster, read-only).

**Initialization:** Phase 4. Relationship data loaded as part of hero data by HeroService.

---

## Public API

---

### `RelationshipService.init(player: Player): ()`

**Purpose:** Initialize per-player relationship tracking. Subscribes to events.

**Side effects:** Registers EventBus subscriptions.

---

### `RelationshipService.tickSocial(player: Player, dt: number): ()`

**Purpose:** Run the slow social tick: check hero pairs for shared activity, update affinity, promote/demote bonds.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player |
| dt | number | Time since last social tick |

**Return type:** `()` (void)

**Side effects:** Modifies `hero.relationships` entries. May promote/demote bonds. Prunes at MAX_RELATIONSHIPS cap.

**Authority:** Server only.

**Performance:** O(N²) in worst case (all hero pairs), but mitigated by only checking heroes in same state/zone. Runs at very low frequency (5–30s).

---

### `RelationshipService.getRelationship(heroA: Hero, heroB: Hero): RelData?`

**Purpose:** Return the relationship data between two heroes, if any exists.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| heroA | Hero | First hero |
| heroB | Hero | Second hero |

**Return type:** `RelData?` — `{ affinity: number, type: string }` or nil.

**Side effects:** None.

**Performance:** O(1) hash lookup.

---

### `RelationshipService.getRelationships(hero: Hero): { [string]: RelData }`

**Purpose:** Return all relationships for a hero.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| hero | Hero | The hero |

**Return type:** `{ [string]: RelData }` — map of heroId → RelData.

**Side effects:** None. Returns the live table (treat as read-only).

**Performance:** O(1).

---

### `RelationshipService.cleanup(player: Player): ()`

**Purpose:** Unsubscribe player-specific listeners. Relationship data persists as part of hero data.

---

## Private API

### `_updateAffinity(heroA: Hero, heroB: Hero, delta: number): ()`
Modifies affinity between two heroes. Handles promotion/demotion at thresholds. Private because affinity math is internal.

### `_pruneWeakest(hero: Hero): ()`
Removes the lowest-affinity entry when relationship count exceeds MAX_RELATIONSHIPS. Private because pruning is an internal memory management concern.

### `_traitCompatibility(heroA: Hero, heroB: Hero): number`
Returns compatibility multiplier based on trait overlap. Private because compatibility formulas are internal.

---

## Events Published

None directly. RelationshipService does not fire domain events — bond changes are reflected in hero data and surfaced through EventLogService subscriptions.

---

## Events Consumed

| Event | Expected Payload | Action | Failure Handling |
|---|---|---|---|
| HeroKilledMonster | `{ heroId, zoneId, player }` | Track shared zone activity for affinity | pcall-wrapped |
| HeroDefeated | `{ heroId, player }` | Apply grief modifier to friends of defeated hero | pcall-wrapped |

---

## Data Ownership

**Owns:** Relationship map per hero (`hero.relationships`).

**May read:** Hero roster (HeroService.getAll), hero traits, hero state/zone.

**Must never mutate:** Hero state, stats, equipment, gold, mood, fame, goals.

---

## Dependencies

**Depends on:** Types (L0), Config (L1), EventBus (L6), HeroService (L4 — read-only).

**Forbidden:** All other services. No client modules.

**Circular risk:** None.

---

## Error Handling

| Failure Mode | Recovery |
|---|---|
| Hero not found | Skip pair; hero may have departed |
| Affinity NaN | Default to 0 |

---

## Testing

**Unit tests:**
- Affinity increases for heroes in same zone
- Promotion triggers at threshold
- Pruning removes weakest entry at cap
- Compatible traits boost affinity faster
- Clashing traits decrease affinity

**Edge cases:**
- Hero with 0 relationships
- Hero at MAX_RELATIONSHIPS cap
- Both heroes in pair defeated simultaneously
- Hero removed mid-social-tick

---

## Performance Notes

**Complexity:** O(N²) worst case for tickSocial. Mitigated by low frequency (5–30s) and same-zone filtering.

**Memory:** Sparse map capped at MAX_RELATIONSHIPS (8) per hero. At 30 heroes × 8 entries = 240 entries per player. Negligible.
