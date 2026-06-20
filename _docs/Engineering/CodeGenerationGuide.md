# Code Generation Guide

> The definitive guide for AI coding assistants implementing Heroes of Hollow Reach.

---

## Universal Rules (Apply to EVERY Feature)

### Before Writing Any Code

1. Read `_docs/Standards/ArchitectureRules.md` (skim — know the rule IDs).
2. Read the API contract for the service you're implementing (`_docs/API/{ServiceName}.md`).
3. Read the data schemas for types you'll use (`_docs/Data/{TypeName}.md`).
4. Read the relevant TDD document (`_docs/TDD/{ServiceTDD}.md`).
5. Check the Sprint README (`_docs/Sprint/Sprint{N}/README.md`) for scope boundaries.

### Coding Conventions

| Convention | Rule |
|---|---|
| Strict mode | Every `.lua` file starts with `--!strict` |
| No OOP | Plain tables, no metatables, no class hierarchies (ARCH-03) |
| No magic numbers | Every tunable comes from Config (ARCH-04) |
| String enums | Use PascalCase string values from Enums, not numeric indices |
| Error handling | `pcall` at service boundaries; `warn()` with service prefix; never `error()` in hot paths |
| Naming | camelCase fields, PascalCase types/enums, UPPER_SNAKE config constants |
| Comments | Only when the WHY is non-obvious. Never explain WHAT |
| No global state | All state scoped to service modules; no `_G` or `shared` |

### Testing Required

For every service, verify:
- [ ] All public API functions match their contract signature exactly
- [ ] Input validation rejects invalid types/ranges
- [ ] EventBus events fire with correct payload shape
- [ ] Persistent fields survive save/load round-trip
- [ ] No table allocations in tick-frequency code paths

---

## Per-Feature Guides

---

### F-02: Types & Enums Module

| Field | Value |
|---|---|
| **Read First** | `Data/DataDictionary.md`, `Data/Hero.md`, `Data/Enums.md`, `Data/ItemInstance.md`, `Data/Goal.md`, `Data/Party.md`, `Data/Relationship.md` |
| **Services** | None — this is a shared module |
| **Data** | All 19 types, all 14 enums |
| **Events** | None |
| **Output File** | `ReplicatedStorage/Shared/Types.lua` |

**Implementation Notes:**
- Export all types with `export type Hero = { ... }`
- All enum tables must be `table.freeze()`-ed
- RelData type must be included (it was missing from original TDD/03)
- Include all template types (ItemTemplate, ZoneTemplate, MonsterTemplate, etc.)
- The file should be ~120 lines

**Common Mistakes:**
- Forgetting `table.freeze()` on enum tables
- Using `number` where `integer` semantics are needed (add validation elsewhere, not here)
- Making enum values lowercase instead of PascalCase

---

### F-07: DataService

| Field | Value |
|---|---|
| **Read First** | `API/DataService.md`, `Data/SaveProfile.md`, `TDD/11_SaveService.md`, `Standards/ArchitectureRules.md` (SAVE-01 through SAVE-07) |
| **Services** | DataService (sole DataStore accessor) |
| **Data** | SaveProfile, all embedded types |
| **Events** | None published; none consumed |
| **Output File** | `ServerScriptService/Services/DataService.lua` |

**Implementation Notes:**
- Use ProfileStore (third-party module). Do NOT use raw DataStore API
- PROFILE_TEMPLATE must match `Data/SaveProfile.md` ProfileStore Template section exactly
- Session locking is mandatory — never load without acquiring lock
- BindToClose must save all active profiles within 30s
- Schema migration: check `profile.schemaVersion`; apply migrations sequentially
- `softReset()` preserves monetization and legacy sections

**Common Mistakes:**
- Forgetting BindToClose (data loss on server shutdown)
- Not using pcall around DataStore operations
- Saving os.clock() values (meaningless after restart — use os.time())
- Modifying profile data outside of DataService (SAVE-06 violation)

**Review Checklist:**
- [ ] BindToClose registered
- [ ] Session lock acquired before read
- [ ] Session lock released on player leave
- [ ] pcall wraps every DataStore call
- [ ] PROFILE_TEMPLATE matches SaveProfile.md
- [ ] Auto-save timer fires at AUTO_SAVE_INTERVAL_S

---

### F-09: HeroService

| Field | Value |
|---|---|
| **Read First** | `API/HeroService.md`, `Data/Hero.md`, `Data/Enums.md` (HeroState), `TDD/04_HeroService.md`, `Architecture/SimulationLoop.md`, `GDD/03_HeroSystem.md`, `GDD/04_ZoneSelectionAI.md` |
| **Services** | HeroService (L4) — depends on TownService, EquipmentAI, Config |
| **Data** | Hero, HeroStats, HeroStateData, ZoneTemplate |
| **Events** | Publishes: ReachedLegendary. Consumed: none directly |
| **Output File** | `ServerScriptService/Services/HeroService.lua` |

**Implementation Notes:**
- FSM transition table: validate FROM→TO transitions; reject invalid ones
- `chooseZone()`: iterate unlocked zones, compute ZoneScore per zone, pick highest
- `ZoneScore = RewardValue × PersonalityBias × MoodFactor × Confidence − DangerPenalty`
- `checkStuck()`: if hero has been in same state > STATE_TIMEOUT, force transition to Resting
- Hero generation: roll class from available classes; roll 2 unique traits; roll personality; roll wealth class
- getBucket(n): return heroes where `(index % BUCKET_COUNT) + 1 == n`
- On level-up: check if rank should upgrade (Rookie→Veteran→Elite→Legendary thresholds)
- Fire ReachedLegendary when hero reaches rank Legendary

**Common Mistakes:**
- Mutating hero state directly instead of through `transition()`
- Forgetting to call `StateReplicator.mark()` after state changes
- Computing ZoneScore every tick instead of only on zone selection
- Not resetting stateData when transitioning between states
- Allowing heroes to transition from Hospitalized to anything except Resting

**Review Checklist:**
- [ ] All 6 FSM states have transitions defined
- [ ] transition() validates FROM→TO pair
- [ ] chooseZone() uses ZoneScore formula exactly
- [ ] checkStuck() covers all states with appropriate timeouts
- [ ] Hero generation rolls correct class/trait/personality/wealth
- [ ] StateReplicator.mark() called after every visible state change
- [ ] No table allocations in tick()

---

### F-10: CombatService

| Field | Value |
|---|---|
| **Read First** | `API/CombatService.md`, `Data/Monster.md`, `Data/Hero.md` (HeroStats), `TDD/05_CombatService.md`, `GDD/05_Combat.md` |
| **Services** | CombatService (L4) — depends on HeroService, EquipmentAI, Config |
| **Data** | Hero (stats, equipment), MonsterTemplate, ItemInstance |
| **Events** | Publishes: HeroKilledMonster, HeroDefeated, RareDropFound |
| **Output File** | `ServerScriptService/Services/CombatService.lua` |

**Implementation Notes:**
- `effectiveStats()`: base stats + equipment stat bonuses (from EquipmentAI.scoreInstance or direct stat read)
- `resolveStep()`: hero attacks monster, monster attacks hero. Apply crit chance. Deduct HP from both
- On hero kill: roll gold in `[goldMin, goldMax]`; award XP; roll loot table; fire HeroKilledMonster
- On hero defeat: call `hospitalize()`; fire HeroDefeated
- `applyWear()`: reduce all equipped item conditions by WEAR_PER_HUNT
- `hospitalize()`: set hero HP to 0; transition to Hospitalized; set hospitalEndTime
- Gold ownership exception: CombatService adds gold directly to hero.gold (documented in API contract)

**Common Mistakes:**
- Division by zero in damage formula when DEF is very high (use `math.max(1, damage)`)
- Forgetting to fire RareDropFound when a Legendary/Epic item drops
- Calling MoodService.apply() directly (V-3 violation — MoodService subscribes to HeroDefeated)
- Not deducting HP from the monster (one-sided combat)

**Review Checklist:**
- [ ] effectiveStats includes equipment bonuses
- [ ] Crit chance checked with correct CRIT_DAMAGE_MULT
- [ ] Gold roll uses math.random(goldMin, goldMax)
- [ ] Loot table rolled per LootEntry.dropRate
- [ ] HeroKilledMonster payload matches EventBus catalog exactly
- [ ] No direct calls to MoodService (use EventBus)
- [ ] applyWear reduces condition, not stats

---

### F-11: EconomyService

| Field | Value |
|---|---|
| **Read First** | `API/EconomyService.md`, `Data/ShopItem.md`, `Data/ItemInstance.md`, `TDD/05_CombatService.md` (repair section), `GDD/06_Equipment.md`, `GDD/07_Economy.md` |
| **Services** | EconomyService (L4) — depends on TownService, EquipmentAI, Config |
| **Data** | ShopItem, ItemInstance, ItemTemplate, Hero (gold, equipment) |
| **Events** | Publishes: ItemSold, GoldEarned |
| **Output File** | `ServerScriptService/Services/EconomyService.lua` |

**Implementation Notes:**
- Shop stock generated per building type based on building level
- `buyItem()`: validate hero has gold ≥ price; validate EquipmentAI.wantsToBuy(); deduct gold; create ItemInstance; equip; fire ItemSold
- `autoRepair()`: for each equipped item with condition < REPAIR_THRESHOLD, restore to 1.0, charge REPAIR_COST_MULT × baseValue
- Player gold (profile.gold) is separate from hero gold
- Shop purchases transfer gold from hero to player (hero.gold → profile.gold)
- Fame discount: read FameService.shopDiscount() (inject as callback to avoid V-4 violation)

**Common Mistakes:**
- Confusing hero gold and player gold
- Not validating gold ≥ price before purchase (negative gold)
- Forgetting to fire ItemSold event
- Repairing items that are above REPAIR_THRESHOLD
- Not sending EconomyUpdate to client after shop changes

---

### Depth Services (F-16 through F-20)

| Field | Value |
|---|---|
| **Read First** | The specific API contract + `TDD/08_MoodRelationships.md` or `TDD/10_FameGoalsPrestige.md` or `TDD/09_EventLogService.md` |
| **Key Pattern** | All depth services follow the same pattern: init() subscribes to EventBus events; the service reacts when events fire |

**Common Pattern:**
```lua
function Service.init()
    EventBus:on("EventName", function(payload)
        -- React to event
        Service._handleEvent(payload)
    end)
end
```

**Common Mistakes:**
- Calling depth services from core services directly (DEP-03 violation)
- Forgetting pcall isolation — EventBus handles this, but internal event chains need care
- Exceeding event chain depth of 2 (EVT-07): subscriber fires event → subscriber reacts → STOP
- Not marking heroes dirty after changing mood/fame (StateReplicator won't flush)

---

## Global Review Checklist

Apply this to EVERY service before marking it complete:

### Architecture Compliance

- [ ] Service is in correct layer (Core L4, Depth L5, Infrastructure L6)
- [ ] No upward dependencies (L4 does not call L5)
- [ ] Data ownership rules respected (only owner mutates data)
- [ ] State changes go through owning service's API
- [ ] EventBus used for cross-system notifications (not direct calls)

### Data Compliance

- [ ] All fields match Data schema definitions
- [ ] Enum values are PascalCase strings from Enums module
- [ ] IDs are strings (not numbers)
- [ ] Timestamps use os.time() for persistent, os.clock() for runtime
- [ ] Currency values are non-negative integers

### Persistence Compliance

- [ ] Only fields marked Persistent: Yes are saved
- [ ] No Instance references, functions, or metatables in saved data
- [ ] os.clock() values are NOT persisted
- [ ] Profile template includes defaults for all new fields

### Performance Compliance

- [ ] No table allocations in tick-frequency code
- [ ] No string concatenation in hot loops (use string.format)
- [ ] StateReplicator.mark() called (not FireClient directly)
- [ ] Relationship count capped at MAX_RELATIONSHIPS
- [ ] Event log capped at MAX_LOG_ENTRIES

### Security Compliance

- [ ] No client input trusted without validation
- [ ] Server-authoritative for all gameplay outcomes
- [ ] RemoteEvent arguments type-checked and range-checked
- [ ] No security-sensitive config in ReplicatedStorage
