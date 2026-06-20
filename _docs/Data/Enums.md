# Enums — Data Schema

> All enum-like constants used across Heroes of Hollow Reach. String enums, never numeric indices.

---

## Purpose

Centralizes every enum used by the game's data model. Luau has no native enum type — these are implemented as frozen string-keyed tables. All values are PascalCase strings.

**Source:** `_docs/GDD/03_HeroSystem.md`, `_docs/GDD/05_Combat.md`, `_docs/GDD/06_Equipment.md`, `_docs/GDD/08_Buildings.md`, `_docs/GDD/10_World.md`, `_docs/GDD/12_Progression.md`, `_docs/TDD/03_DataModel.md`, `_docs/TDD/08_MoodRelationships.md`, `_docs/TDD/09_EventLogService.md`

---

## Ownership

| Owner | Enums Owned |
|---|---|
| Types module (L0) | All enums defined here |
| No service | Enum values are immutable constants. No service "owns" them — services reference them |

---

## HeroState

FSM states for hero behavior loop.

**Source:** `_docs/TDD/04_HeroService.md`

```lua
local HeroState = table.freeze({
    Resting = "Resting",
    Shopping = "Shopping",
    Travelling = "Travelling",
    Hunting = "Hunting",
    Retreating = "Retreating",
    Hospitalized = "Hospitalized",
})
```

| Value | Description | Transitions To |
|---|---|---|
| Resting | Idle in town. Recovers HP via natural regen | Shopping, Travelling |
| Shopping | Browsing shops. Evaluates gear via EquipmentAI | Resting, Travelling |
| Travelling | Moving toward a chosen zone | Hunting, Resting (if interrupted) |
| Hunting | In a zone fighting monsters | Retreating, Hospitalized, Resting (if done) |
| Retreating | Returning to town from a zone (low HP or inventory full) | Resting |
| Hospitalized | Recovering from defeat. Timer-based | Resting |

---

## HeroClass

Playable hero classes.

**Source:** `_docs/GDD/12_Progression.md`

```lua
local HeroClass = table.freeze({
    Warrior = "Warrior",
    Archer = "Archer",
    Mage = "Mage",
    -- Post-MVP:
    -- Cleric = "Cleric",
    -- Rogue = "Rogue",
})
```

| Value | Description | Role | MVP |
|---|---|---|---|
| Warrior | Melee tank. High HP/DEF, low SPD | Frontline | Yes |
| Archer | Ranged DPS. High SPD/CRIT, low DEF | DPS | Yes |
| Mage | Magic DPS. High ATK, low HP/DEF | Burst | Yes |
| Cleric | Healer. High HP, healing skills | Support | Post-MVP |
| Rogue | Assassin. High CRIT/SPD, low HP | DPS | Post-MVP |

---

## HeroRank

Progression rank tiers. Unlocked by level thresholds.

**Source:** `_docs/GDD/12_Progression.md`

```lua
local HeroRank = table.freeze({
    Rookie = "Rookie",
    Veteran = "Veteran",
    Elite = "Elite",
    Legendary = "Legendary",
})
```

| Value | Level Requirement | Description |
|---|---|---|
| Rookie | 1+ | Starting rank |
| Veteran | 10+ | Mid-tier. Unlocks T2 zones |
| Elite | 25+ | High-tier. Unlocks T3 zones |
| Legendary | 50+ | Max rank. Unlocks dungeons/raids. Fires ReachedLegendary event |

---

## Personality

Behavioral AI personality types. Affects zone choice, risk tolerance, and social behavior.

**Source:** `_docs/GDD/03_HeroSystem.md`

```lua
local Personality = table.freeze({
    Aggressive = "Aggressive",
    Cautious = "Cautious",
    Explorer = "Explorer",
    Competitive = "Competitive",
})
```

| Value | Description | Zone Bias | Risk Tolerance |
|---|---|---|---|
| Aggressive | Fights first, thinks later | High-reward zones | High |
| Cautious | Avoids danger, prefers safe zones | Low-tier zones | Low |
| Explorer | Seeks new zones, variety-driven | Unvisited zones | Medium |
| Competitive | Wants to outperform other heroes | Zones matching power level | Medium-High |

---

## Trait

Hero traits (2 per hero, assigned at spawn, immutable).

**Source:** `_docs/GDD/03_HeroSystem.md`

```lua
local Trait = table.freeze({
    Brave = "Brave",
    Lazy = "Lazy",
    Lucky = "Lucky",
    Genius = "Genius",
    Greedy = "Greedy",
})
```

| Value | Effect | Description |
|---|---|---|
| Brave | Reduced DangerPenalty in ZoneScore | Less afraid of dangerous zones |
| Lazy | Longer rest times | Takes more time between hunts |
| Lucky | +CRIT chance, better loot rolls | Higher critical strike and rare drop chance |
| Genius | +XP gain multiplier | Levels faster |
| Greedy | Higher MIN_VALUE_RATIO threshold | More selective with purchases, hoards gold |

---

## WealthClass

Spending behavior classification.

**Source:** `_docs/GDD/03_HeroSystem.md`, `_docs/TDD/06_EquipmentAI.md`

```lua
local WealthClass = table.freeze({
    Frugal = "Frugal",
    Normal = "Normal",
    Spender = "Spender",
})
```

| Value | wealthMod() | BUY_THRESHOLD Multiplier | Description |
|---|---|---|---|
| Frugal | 0.7 | Buys only good deals | Saves gold, waits for value |
| Normal | 1.0 | Standard purchasing | Balanced spending |
| Spender | 1.4 | Buys more freely | Spends gold readily, less price-sensitive |

---

## MoodBand

Mood classification bands.

**Source:** `_docs/TDD/08_MoodRelationships.md`

```lua
local MoodBand = table.freeze({
    Happy = "Happy",
    Content = "Content",
    Low = "Low",
    Miserable = "Miserable",
})
```

| Value | Range | moodFactor | Effect |
|---|---|---|---|
| Happy | 75–100 | ×1.2 | Bonus to ZoneScore, shopping enthusiasm |
| Content | 45–74 | ×1.0 | Normal behavior |
| Low | 20–44 | ×0.8 | Reduced combat effectiveness |
| Miserable | 0–19 | ×0.5 | Severely debuffed; may refuse to hunt |

---

## Rarity

Item rarity tiers.

**Source:** `_docs/GDD/06_Equipment.md`

```lua
local Rarity = table.freeze({
    Common = "Common",
    Uncommon = "Uncommon",
    Rare = "Rare",
    Epic = "Epic",
    Legendary = "Legendary",
})
```

| Value | Drop Rate | Stat Multiplier | Description |
|---|---|---|---|
| Common | High | ×1.0 | Base gear |
| Uncommon | Medium | ×1.2 | Slightly improved |
| Rare | Low | ×1.5 | Notably stronger |
| Epic | Very Low | ×2.0 | Powerful |
| Legendary | Extremely Low | ×3.0 | Best-in-slot. Fires RareDropFound event |

---

## EquipmentSlot

Valid equipment slot names.

**Source:** `_docs/TDD/03_DataModel.md`

```lua
local EquipmentSlot = table.freeze({
    Weapon = "weapon",
    Armor = "armor",
    Accessory = "accessory",
})
```

| Value | Description |
|---|---|
| weapon | Melee or ranged weapon. Provides ATK |
| armor | Body armor. Provides DEF, HP |
| accessory | Ring, amulet, etc. Provides CRIT, SPD, or mixed stats |

---

## ZoneTier

Zone difficulty tiers.

**Source:** `_docs/GDD/10_World.md`

```lua
local ZoneTier = table.freeze({
    T1 = "T1",
    T2 = "T2",
    T3 = "T3",
    Dungeon = "Dungeon",
    Raid = "Raid",
})
```

| Value | Unlock | Power Range | Description |
|---|---|---|---|
| T1 | Town Level 1 | 1–10 | Starter zones. Low risk, low reward |
| T2 | Town Level 3+ | 10–25 | Mid-tier zones. Requires Veteran heroes |
| T3 | Town Level 5+ | 25–50 | High-tier zones. Requires Elite heroes |
| Dungeon | Legendary hero + party | 40–60 | Party-required. Boss encounters |
| Raid | Post-MVP | 60+ | Large-scale encounters (future) |

---

## PartyState

Dungeon party FSM states.

**Source:** `_docs/TDD/07_PartyService.md`

```lua
local PartyState = table.freeze({
    Forming = "Forming",
    Exploring = "Exploring",
    Fighting = "Fighting",
    BossFight = "BossFight",
    Completed = "Completed",
    Retreated = "Retreated",
})
```

| Value | Description |
|---|---|
| Forming | Gathering members. Not yet entered dungeon |
| Exploring | Moving through dungeon rooms |
| Fighting | In combat with room monsters |
| BossFight | Fighting the dungeon boss |
| Completed | Dungeon cleared. Distributing rewards |
| Retreated | Party retreated (too many defeats) |

---

## EventCategory

Event log entry categories.

**Source:** `_docs/TDD/09_EventLogService.md`

```lua
local EventCategory = table.freeze({
    Combat = "Combat",
    Relationship = "Relationship",
    Economy = "Economy",
    Town = "Town",
    Rare = "Rare",
    Legendary = "Legendary",
})
```

| Value | Description | Pruning |
|---|---|---|
| Combat | Kill, defeat, dungeon events | Normal (pruned when log exceeds MAX_LOG_ENTRIES) |
| Relationship | Friendship formed/broken | Normal |
| Economy | Purchase, sale, crafting | Normal |
| Town | Building upgrade, hero arrival | Normal |
| Rare | Rare drops, boss kills | Normal |
| Legendary | Reached Legendary rank, prestige | Protected from pruning |

---

## BuildingType

Town building types.

**Source:** `_docs/GDD/08_Buildings.md`

```lua
local BuildingType = table.freeze({
    Weaponsmith = "Weaponsmith",
    Armorer = "Armorer",
    AlchemyLab = "AlchemyLab",
    GeneralShop = "GeneralShop",
    Inn = "Inn",
    MarketStall = "MarketStall",
    Hospital = "Hospital",
    RepairBench = "RepairBench",
})
```

| Value | Sells/Provides | Revenue Source | Description |
|---|---|---|---|
| Weaponsmith | Weapons | Hero purchases | Sells swords, bows, staves |
| Armorer | Armor | Hero purchases | Sells body armor |
| AlchemyLab | Potions/Accessories | Hero purchases | Consumables, accessories |
| GeneralShop | Mixed low-tier items | Hero purchases | Starter gear |
| Inn | Rest/mood boost | Rest fees | Heroes visit to recover mood |
| MarketStall | Sell loot | Buy-back | Heroes sell unwanted drops |
| Hospital | Healing | Hospital fees (gold sink) | Reduces hospitalization time |
| RepairBench | Equipment repair | Repair fees (gold sink) | Restores item condition |

---

## CombatOutcome

Possible outcomes of a combat step.

**Source:** `_docs/GDD/05_Combat.md`

```lua
local CombatOutcome = table.freeze({
    HeroWins = "HeroWins",
    HeroDefeated = "HeroDefeated",
    Ongoing = "Ongoing",
})
```

---

## Implementation Notes

All enum tables must be:
1. `table.freeze()`-ed to prevent runtime modification.
2. Defined in `ReplicatedStorage/Shared/Types.lua` (Layer 0).
3. Referenced by string value in persistent data (not by table reference).
4. Validated at data boundaries (profile load, RemoteEvent receipt).
