# PrestigeService — API Contract

> **Layer:** 5 (Depth) | **Init Phase:** 4 | **Authority:** Server

---

## Purpose

PrestigeService manages the long-term endgame loop: checking prestige eligibility, executing soft resets, calculating and storing Legacy Points, and applying permanent legacy bonuses. Legacy data survives resets in a never-reset profile section.

**Responsibilities:**
- Check prestige eligibility (town rank >= PRESTIGE_RANK "S")
- Calculate Legacy Points from current run
- Execute soft reset via DataService (clear town/heroes, keep legacy data)
- Optionally snapshot one hero for Hall of Legends (isLegacy flag)
- Apply legacy bonuses on every fresh run (starting gold, recruit quality, craft speed, kept hero, permanent fame)
- Handle DoPrestige RemoteEvent request

**Ownership:** Prestige eligibility check, Legacy Points, legacy bonus state.

**Dependencies:** Types (L0), Config (L1 — PRESTIGE_RANK, legacy bonus values), TownService (L4 — rank check), HeroService (L4 — snapshot), DataService (L6 — softReset), EventBus (L6).

**Initialization:** Phase 4. Loads legacy bonus state from DataService profile (never-reset section).

---

## Public API

---

### `PrestigeService.init(player: Player, legacyData: LegacyData): ()`

**Purpose:** Initialize per-player prestige state from the never-reset profile section.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player |
| legacyData | LegacyData | `{ legacyPoints: number, bonuses: { string: number }, keptHeroes: { Hero } }` |

**Return type:** `()` (void)

---

### `PrestigeService.canPrestige(player: Player): boolean`

**Purpose:** Check if the player's town rank meets the prestige threshold.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player |

**Return type:** `boolean`

**Side effects:** None.

**Performance:** O(1).

**Example usage:**
```lua
if PrestigeService.canPrestige(player) then
    -- Show prestige button in UI
end
```

---

### `PrestigeService.prestige(player: Player, keptHeroId: string?): boolean`

**Purpose:** Execute the prestige soft reset. Awards Legacy Points, optionally keeps one hero, resets town/heroes/economy.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player |
| keptHeroId | string? | Optional hero to keep in Hall of Legends |

**Return type:** `boolean` — true if prestige executed, false if not eligible.

**Possible errors:** Returns false if canPrestige is false. Warns if keptHeroId is invalid.

**Side effects:**
- Calculates and adds Legacy Points to never-reset profile
- Snapshots kept hero (if specified) with isLegacy flag
- Calls DataService.softReset() — clears town, heroes, economy, goals, relationships
- Calls applyLegacyBonuses() for the fresh start
- Fires PrestigeCompleted event (if defined)

**Authority:** Server only (RemoteEvent handler — validated).

**Thread safety:** Must stop simulation for this player during reset.

**Performance:** O(N) for hero snapshot + reset. Infrequent (once per prestige cycle).

**Example usage:**
```lua
-- RemoteEvent handler
Remotes.DoPrestige.OnServerEvent:Connect(function(player, keptHeroId)
    if typeof(keptHeroId) ~= "string" and keptHeroId ~= nil then return end
    PrestigeService.prestige(player, keptHeroId)
end)
```

---

### `PrestigeService.legacyPoints(player: Player): number`

**Purpose:** Calculate Legacy Points earned from the current run (based on town rank, hero levels, fame, etc.).

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player |

**Return type:** `number` — LP earned from this run.

**Side effects:** None. Pure calculation.

---

### `PrestigeService.applyLegacyBonuses(player: Player): ()`

**Purpose:** Apply accumulated legacy bonuses to the current run. Called after prestige reset and on fresh join.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player |

**Return type:** `()` (void)

**Side effects:** Modifies starting gold, recruit quality modifier, craft speed modifier, restores kept heroes.

**Authority:** Server only.

---

### `PrestigeService.getTotalLegacyPoints(player: Player): number`

**Purpose:** Return the player's total accumulated Legacy Points (across all prestiges).

**Return type:** `number`

---

### `PrestigeService.cleanup(player: Player): ()`

**Purpose:** Release per-player prestige state on disconnect. Legacy data is saved as part of the never-reset profile section.

---

## Private API

### `_calculateLP(player: Player): number`
Calculates LP from current run metrics. Private because the LP formula is internal.

### `_applyBonus(player: Player, bonusType: string, value: number): ()`
Applies a single legacy bonus to the current run. Private because bonus application is internal.

---

## Events Published

| Event | Payload | When Fired | Subscribers |
|---|---|---|---|
| PrestigeCompleted | `{ player: Player, lpEarned: number, totalLP: number, keptHeroId: string? }` | After successful prestige reset | EventLogService (Legendary category) |

---

## Events Consumed

None. PrestigeService is triggered by RemoteEvent, not EventBus.

---

## Data Ownership

**Owns:** Prestige eligibility check, Legacy Points (never-reset), legacy bonus state, kept heroes (Hall of Legends).

**May read:** TownService.rank(), HeroService (for snapshot and LP calculation), Config tunables.

**Must never mutate:** Hero data directly (uses HeroService.snapshot), town data (uses DataService.softReset).

---

## Dependencies

**Depends on:** Types (L0), Config (L1), TownService (L4 — rank), HeroService (L4 — snapshot, hero data for LP calc), DataService (L6 — softReset, profile access), EventBus (L6).

**Forbidden:** CombatService, EconomyService, CraftingService (no direct access). No client modules.

**Circular risk:** None.

---

## Error Handling

| Failure Mode | Recovery |
|---|---|
| Not eligible for prestige | Return false |
| Invalid keptHeroId | Warn, prestige without kept hero |
| DataService.softReset fails | Critical — retry once, then warn player |

---

## Testing

**Unit tests:**
- canPrestige returns true only at rank S
- prestige returns false when not eligible
- LP calculation produces expected values
- Kept hero gets isLegacy flag
- Legacy bonuses apply correctly

**Edge cases:**
- Prestige with keptHeroId = nil (no hero kept)
- Prestige with invalid keptHeroId
- Multiple prestiges (LP accumulates)
- Legacy hero repair relief at low town levels

---

## Performance Notes

**Complexity:** O(N) for LP calculation (scans heroes). Infrequent.

**Memory:** Legacy data per player. Negligible.
