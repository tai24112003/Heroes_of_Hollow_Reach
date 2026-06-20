# PartyService — API Contract

> **Layer:** 5 (Depth) | **Init Phase:** 4 | **Authority:** Server

---

## Purpose

PartyService manages party formation, dungeon progression, room-by-room combat, reward distribution, and party lifecycle. Parties are runtime-only (not persisted) — they form, clear a dungeon or retreat, and disband.

**Responsibilities:**
- Form parties from eligible heroes (Resting state, meet dungeon requirements)
- Progress parties through dungeon rooms (sequential room combat)
- Monitor party HP ratio for retreat decisions
- Distribute rewards on dungeon completion (gold split, XP split, fame, loot roll)
- Disband parties on completion, retreat, or stuck-hero recovery
- Fire BossKilled and DungeonCleared events

**Ownership:** Party state, dungeon room progress.

**Dependencies:** Types (L0), Config (L1 — PARTY_SIZE, PARTY_RETREAT, DUNGEON_FAME), Data/Dungeons (L3), HeroService (L4 — eligibleForDungeon, get), CombatService (L4 — resolveAgainst), FameService (L5 — add fame on clear), EventBus (L6).

**Initialization:** Phase 4. No EventBus subscriptions — PartyService is tick-driven for active parties.

---

## Public API

---

### `PartyService.init(player: Player): ()`

**Purpose:** Initialize per-player party state.

**Side effects:** Creates empty party tracking for this player.

---

### `PartyService.tryForm(player: Player, dungeonId: string): Party?`

**Purpose:** Attempt to form a dungeon party. Checks hero eligibility and party size requirements.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player |
| dungeonId | string | The dungeon to enter |

**Return type:** `Party?` — the formed party, or nil if insufficient eligible heroes.

**Possible errors:** Returns nil if fewer than PARTY_SIZE heroes are eligible.

**Side effects:** Creates Party table. Transitions selected heroes to party state. Removes heroes from normal tick pool.

**Authority:** Server only.

**Performance:** O(N) hero roster scan for eligibility.

**Example usage:**
```lua
local party = PartyService.tryForm(player, "sunken_vault")
if party then
    -- Party enters first room
end
```

---

### `PartyService.tickRoom(party: Party, dt: number): ()`

**Purpose:** Advance combat for all party members against the current dungeon room. Checks retreat threshold and room completion.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| party | Party | The active party |
| dt | number | Time step |

**Return type:** `()` (void)

**Side effects:** Calls CombatService.resolveAgainst for each member. May trigger retreat or room advancement. On last room clear, calls complete().

**Authority:** Server only.

**Performance:** O(M) where M = party member count (typically 3).

---

### `PartyService.complete(party: Party): ()`

**Purpose:** Handle dungeon completion: distribute rewards, fire events, disband party.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| party | Party | The party that cleared the dungeon |

**Return type:** `()` (void)

**Side effects:**
- Distributes gold (equal split), XP (equal + low-level bonus), fame (full to all), loot (weighted roll)
- Fires DungeonCleared event
- Calls disband()

**Authority:** Server only.

**Performance:** O(M) for reward distribution.

**Reward rules (from GDD):**
| Reward | Rule |
|---|---|
| Gold | Equal split: `floor(goldRange / memberCount)` |
| XP | Equal split + low-level bonus |
| Fame | Full DUNGEON_FAME to every member |
| Loot | Single weighted roll (contribution + Luck) |

---

### `PartyService.retreat(party: Party): ()`

**Purpose:** Pull the party out of the dungeon when HP ratio falls below PARTY_RETREAT threshold.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| party | Party | The retreating party |

**Return type:** `()` (void)

**Side effects:** Transitions all members back to Retreating state. Calls disband(). No rewards granted.

---

### `PartyService.disband(party: Party): ()`

**Purpose:** Dissolve a party. Returns all members to individual hero pool. Used by complete, retreat, and stuck-hero recovery.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| party | Party | The party to disband |

**Return type:** `()` (void)

**Side effects:** Clears party reference. Transitions surviving members to Retreating. Removes party from tracking.

---

### `PartyService.get(partyId: string): Party?`

**Purpose:** Retrieve a party by ID. Used by HeroService.checkStuck for party-safe recovery.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| partyId | string | The party ID |

**Return type:** `Party?` — the party table, or nil if not found.

**Side effects:** None.

**Performance:** O(1).

---

### `PartyService.hpRatio(party: Party): number`

**Purpose:** Calculate the party's aggregate HP ratio (current HP / max HP across all members).

**Parameters:**
| Name | Type | Description |
|---|---|---|
| party | Party | The party |

**Return type:** `number` — 0.0 to 1.0.

**Side effects:** None.

**Performance:** O(M).

---

### `PartyService.cleanup(player: Player): ()`

**Purpose:** Disband all active parties for a disconnecting player.

---

## Private API

### `_pickByRole(pool: { Hero }, size: number): { Hero }`
Selects heroes for the party based on class role diversity. Private because role selection logic is internal.

### `_weightedRoll(party: Party, rollType: string): string`
Weighted random selection for loot distribution. Private because roll weighting is internal.

### `_lowLevelBonus(hero: Hero, party: Party): number`
XP bonus multiplier for under-leveled party members. Private because bonus calculation is internal.

---

## Events Published

| Event | Payload | When Fired | Subscribers |
|---|---|---|---|
| BossKilled | `{ player: Player, heroId: string, bossId: string, dungeonId: string }` | Party defeats dungeon boss (last room) | FameService, GoalService, EventLogService |
| DungeonCleared | `{ player: Player, partyId: string, dungeonId: string, memberIds: { string } }` | Party completes all rooms | FameService (all members), GoalService, EventLogService |

---

## Events Consumed

None. PartyService is tick-driven for active parties and called directly for formation.

---

## Data Ownership

**Owns:** Party tables (runtime only, not persisted), dungeon room progress.

**May read:** Hero roster (HeroService.get, eligibleForDungeon), Dungeons data (L3), Config tunables.

**Must never mutate:** Hero state directly (uses HeroService.transition for state changes), hero gold directly (adds via complete flow), hero fame directly (uses FameService.add).

**Ownership exception — reward distribution:** During complete(), PartyService adds gold and XP directly to hero fields for performance (avoids per-member service calls in a tight loop). This is acceptable because the reward amounts are computed server-side and the operation is infrequent.

---

## Dependencies

**Depends on:** Types (L0), Config (L1), Data/Dungeons (L3), HeroService (L4), CombatService (L4 — resolveAgainst), FameService (L5 — add fame on clear), EventBus (L6).

**Forbidden:** EconomyService (rewards are direct), TownService, CraftingService. No client modules.

**Circular risk:** None. PartyService calls into HeroService and CombatService but neither calls PartyService (except HeroService.checkStuck which calls PartyService.get/disband — acceptable read/cleanup).

---

## Error Handling

| Failure Mode | Recovery |
|---|---|
| Party member disconnects mid-dungeon | Remove from party; if below minimum, retreat |
| Invalid dungeonId | Return nil from tryForm |
| All members defeated | Hospitalize all; disband without rewards |

---

## Testing

**Unit tests:**
- tryForm returns nil when too few eligible heroes
- tryForm creates party with correct size
- tickRoom advances room on clear
- complete distributes gold equally
- complete distributes fame to all members
- hpRatio calculates correctly
- retreat disbands without rewards
- disband clears all references

**Edge cases:**
- Party of 1 (if PARTY_SIZE = 1)
- All members hospitalized in same room
- Dungeon with 1 room (instant boss)
- Stuck hero is party leader

---

## Performance Notes

**Complexity:** O(M) per tickRoom, O(M) per complete. Parties are rare (few active at once).

**Memory:** Party tables are runtime-only. Typically 0–2 active parties per player. Negligible.
