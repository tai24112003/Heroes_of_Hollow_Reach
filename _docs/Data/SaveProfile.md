# SaveProfile — Data Schema

> The complete persistent data structure saved to DataStore per player. Single versioned key.

---

## Purpose

The SaveProfile is the top-level data structure persisted via ProfileStore under one key per player. It contains all player-owned state: heroes, economy, town, crafting, event log, and legacy data. This is the canonical schema for `DataService.saveProfile()` and `DataService.loadProfile()`.

**Source:** `_docs/TDD/11_SaveService.md`, `_docs/API/DataService.md`, `_docs/Standards/ArchitectureRules.md` (SAVE-01 through SAVE-07)

---

## Ownership

| Owner | Scope |
|---|---|
| DataService | Sole reader/writer of DataStore. Orchestrates save/load |
| All services | Contribute their owned sections via their `.save()` and `.cleanup()` APIs |

---

## Luau Type Definition

```lua
export type SaveProfile = {
    schemaVersion: number,
    lastSaveTime: number,

    heroes: { Hero },
    gold: number,

    town: TownData,
    buildings: { BuildingState },

    shopStock: { [string]: { ShopItem } },
    craftQueue: { CraftEntry },

    eventLog: { LogEntry },

    fame: number,
    legacy: LegacyData,

    monetization: {
        ownedPasses: { number },
        processedReceipts: { string },
    },
}
```

---

## Field Table

| Field | Type | Description | Required | Default | Mutable | Persistent | Replicated | Indexed | Nullable | Validation | Max Size | Example |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| schemaVersion | integer | Data schema version for migrations | Yes | `CURRENT_SCHEMA_VERSION` | Yes (on migration) | Yes | No | No | No | ≥ 1 | — | `1` |
| lastSaveTime | integer | `os.time()` of last successful save | Yes | 0 | Yes | Yes | No | No | No | Valid os.time() value | — | `1719792000` |
| heroes | { Hero } | Array of all player's heroes. See Hero.md | Yes | `{}` | Yes | Yes | Partial (via StateReplicator) | No | No | Valid Hero tables; count ≤ heroCap | 30+ | See Hero.md |
| gold | integer | Player-level gold reserve | Yes | 0 | Yes | Yes | Yes (via EconomyUpdate) | No | No | ≥ 0; ≤ 9,999,999 | — | `5000` |
| town | TownData | Town-level metadata | Yes | See TownData | Yes | Yes | Yes | No | No | Valid TownData | — | See TownData |
| buildings | { BuildingState } | Array of building states. See Building.md | Yes | Default 8 buildings at level 1 | Yes | Yes | Yes | No | No | Valid BuildingState tables | 8 | See Building.md |
| shopStock | { [string]: { ShopItem } } | Map of buildingId → shop items. See ShopItem.md | Yes | `{}` | Yes | Yes | Yes (via EconomyUpdate) | No | No | Keys are valid BuildingType values | 8 keys | See ShopItem.md |
| craftQueue | { CraftEntry } | Active crafting jobs. See ShopItem.md (CraftEntry) | Yes | `{}` | Yes | Yes | No | No | No | Valid CraftEntry tables | 10 | See CraftEntry |
| eventLog | { LogEntry } | Event log entries. See LogEntry.md | Yes | `{}` | Yes | Yes | Yes (individual via EventLogEntry) | No | No | Valid LogEntry tables; ≤ MAX_LOG_ENTRIES (200) | 200 | See LogEntry.md |
| fame | integer | Town-wide fame score | Yes | 0 | Yes | Yes | No | No | No | ≥ 0; ≤ 1,000 | — | `125` |
| legacy | LegacyData | Prestige data (never reset). See LegacyData section | Yes | See LegacyData | Yes | Yes | No | No | No | Valid LegacyData | — | See below |
| monetization | table | Purchase tracking | Yes | See below | Yes | Yes | No | No | No | Valid monetization data | — | See below |
| monetization.ownedPasses | { number } | GamePass IDs owned (cached) | Yes | `{}` | Yes | Yes | No | No | No | Valid Roblox GamePass IDs | 20 | `{12345, 67890}` |
| monetization.processedReceipts | { string } | Processed receipt IDs (idempotency guard) | Yes | `{}` | Yes | Yes | No | No | No | Non-empty strings | 1000 | `{"receipt_abc123"}` |

---

## TownData Sub-Structure

Embedded in `profile.town`. Tracks town-level progression.

| Field | Type | Description | Required | Default | Mutable | Persistent | Replicated | Nullable | Validation | Example |
|---|---|---|---|---|---|---|---|---|---|---|
| level | integer | Current town level | Yes | 1 | Yes | Yes | Yes | No | ≥ 1; ≤ MAX_TOWN_LEVEL | `5` |
| name | string | Player-chosen town name | Yes | `"New Town"` | Yes | Yes | Yes | No | Non-empty; ≤ 32 chars | `"Hollow Reach"` |

---

## LegacyData Sub-Structure

Embedded in `profile.legacy`. **Never reset on prestige.** Accumulates across all prestige cycles.

**Source:** `_docs/TDD/10_FameGoalsPrestige.md`, `_docs/API/PrestigeService.md`

| Field | Type | Description | Required | Default | Mutable | Persistent | Replicated | Nullable | Validation | Example |
|---|---|---|---|---|---|---|---|---|---|---|
| totalLP | integer | Total legacy points earned across all prestiges | Yes | 0 | Yes | Yes | No | No | ≥ 0 | `150` |
| prestigeCount | integer | Number of times player has prestiged | Yes | 0 | Yes | Yes | No | No | ≥ 0 | `3` |
| bonuses | { [string]: number } | Applied legacy bonuses (bonus key → magnitude) | Yes | `{}` | Yes | Yes | No | No | Valid bonus keys | `{ heroCapBonus = 2, xpMultBonus = 0.1 }` |

### Legacy Bonus Keys

| Key | Type | Description | Source |
|---|---|---|---|
| heroCapBonus | integer | Extra hero slots from legacy | `_docs/TDD/10_FameGoalsPrestige.md` |
| xpMultBonus | number | XP multiplier bonus | `_docs/TDD/10_FameGoalsPrestige.md` |
| statBonus | number | Base stat multiplier for new heroes | `_docs/TDD/10_FameGoalsPrestige.md` |

> **PROPOSAL:** Exact legacy bonus keys are implied by PrestigeService.applyLegacyBonuses() but not enumerated in documentation. The keys above are derived from described prestige benefits.

---

## What Is NOT Persisted

| Data | Why Not |
|---|---|
| Party tables | Runtime-only. Parties are transient; heroes return to Resting on load |
| hero.stateData.stateStartTime | Uses `os.clock()` (monotonic). Reset on load |
| StateReplicator dirty sets | Runtime tracking only |
| Simulation timer state | Recreated on init |
| EventBus listener registry | Recreated during service init |
| SpawnerService accumulator | Resets each session |

---

## Relationships

| Related Type | Relationship | Cardinality | Description |
|---|---|---|---|
| Player | Keyed by Player.UserId | 1–1 | One profile per player |
| Hero | heroes array contains | 1–N | Profile owns all player's heroes |
| BuildingState | buildings array contains | 1–8 | Profile owns all buildings |
| ShopItem | shopStock map contains | 1–N | Profile owns shop inventory |
| LogEntry | eventLog array contains | 1–200 | Profile owns event log |

---

## Lifecycle

| Phase | Trigger | Actions |
|---|---|---|
| **Create** | First-time player joins | Create profile from ProfileStore template with all defaults |
| **Load** | `DataService.loadProfile()` | Acquire session lock; deserialize from DataStore; reconcile with template; apply migrations if schemaVersion < CURRENT |
| **Auto-save** | AUTO_SAVE_INTERVAL_S timer | Collect state from all services; serialize; write to DataStore |
| **Manual save** | Server detects important state change | Same as auto-save but triggered immediately |
| **BindToClose** | Server shutting down | Force-save all active profiles within 30s Roblox BindToClose window |
| **Release** | Player disconnects | Save profile; release session lock; clear runtime state |
| **Prestige** | `PrestigeService.prestige()` | Reset heroes/town/economy. Preserve `legacy` section. Increment `legacy.prestigeCount` |
| **Soft Reset** | `DataService.softReset()` | Reset to template defaults while preserving monetization and legacy data |

---

## Persistence Rules

From `_docs/TDD/11_SaveService.md` and `_docs/Standards/ArchitectureRules.md`:

1. **SAVE-01:** Single versioned key per player. No multi-key saves.
2. **SAVE-02:** ProfileStore recommended. Session locking mandatory.
3. **SAVE-03:** BindToClose must save all active profiles.
4. **SAVE-04:** Auto-save at AUTO_SAVE_INTERVAL_S (default 60s).
5. **SAVE-05:** Schema version tracked. Migrations applied on load.
6. **SAVE-06:** DataService is the sole DataStore accessor. No other service touches DataStore.
7. **SAVE-07:** Save failures are retried with backoff. Never silently lose data.

---

## Validation Rules

1. `schemaVersion` must be ≥ 1 and ≤ CURRENT_SCHEMA_VERSION.
2. `heroes` count must not exceed heroCap (town level + monetization + legacy bonuses).
3. `gold` must be ≥ 0.
4. `eventLog` must not exceed MAX_LOG_ENTRIES (200).
5. All embedded types must pass their own validation rules.

---

## Size Budget

| Section | Estimated Size | Notes |
|---|---|---|
| heroes (30 max) | 15–24 KB | Largest section |
| eventLog (200 max) | 16–30 KB | Second largest |
| shopStock | ~2 KB | 8 buildings × 5 items |
| buildings | ~0.3 KB | 8 buildings |
| town + gold + fame | ~0.1 KB | Flat fields |
| legacy | ~0.2 KB | Small table |
| monetization | ~1–2 KB | Receipts grow over time |
| craftQueue | ~0.5 KB | Max ~10 entries |
| **Total estimated** | **35–60 KB** | **Well under 4 MB DataStore limit** |

---

## ProfileStore Template

Default values used by `ProfileStore:Reconcile()` for new profiles:

```lua
local PROFILE_TEMPLATE = {
    schemaVersion = 1,
    lastSaveTime = 0,
    heroes = {},
    gold = 0,
    town = { level = 1, name = "New Town" },
    buildings = {
        { id = "weaponsmith", type = "Weaponsmith", level = 1 },
        { id = "armorer", type = "Armorer", level = 1 },
        { id = "alchemy_lab", type = "AlchemyLab", level = 1 },
        { id = "general_shop", type = "GeneralShop", level = 1 },
        { id = "inn", type = "Inn", level = 1 },
        { id = "market_stall", type = "MarketStall", level = 1 },
        { id = "hospital", type = "Hospital", level = 1 },
        { id = "repair_bench", type = "RepairBench", level = 1 },
    },
    shopStock = {},
    craftQueue = {},
    eventLog = {},
    fame = 0,
    legacy = { totalLP = 0, prestigeCount = 0, bonuses = {} },
    monetization = { ownedPasses = {}, processedReceipts = {} },
}
```

---

## Versioning

| Version | Change |
|---|---|
| 1 | Initial schema |

---

## Examples

### New Player Profile

```lua
{
    schemaVersion = 1,
    lastSaveTime = 0,
    heroes = {},
    gold = 0,
    town = { level = 1, name = "New Town" },
    buildings = { ... }, -- 8 buildings at level 1
    shopStock = {},
    craftQueue = {},
    eventLog = {},
    fame = 0,
    legacy = { totalLP = 0, prestigeCount = 0, bonuses = {} },
    monetization = { ownedPasses = {}, processedReceipts = {} },
}
```

### Mid-Game Profile (Summary)

```lua
{
    schemaVersion = 1,
    lastSaveTime = 1719792000,
    heroes = { --[[ 12 heroes ]] },
    gold = 5000,
    town = { level = 5, name = "Hollow Reach" },
    buildings = { --[[ 8 buildings, levels 1-4 ]] },
    shopStock = { weaponsmith = { ... }, armorer = { ... } },
    craftQueue = { { recipeId = "craft_iron_sword", startTime = 1719792000, duration = 300 } },
    eventLog = { --[[ 87 entries ]] },
    fame = 125,
    legacy = { totalLP = 0, prestigeCount = 0, bonuses = {} },
    monetization = { ownedPasses = { 12345 }, processedReceipts = { "receipt_abc" } },
}
```
