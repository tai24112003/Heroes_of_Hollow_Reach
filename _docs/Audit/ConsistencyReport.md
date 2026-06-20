# Consistency Report

> Verifies internal consistency across all 62 documentation files + 6 original source documents.
> Every inconsistency is cited with exact file references.
> **Constraint:** Only reports findings. Does not fix inconsistencies.

---

## Consistency Categories

| Category | Issues Found |
|---|---|
| Naming Conventions | 6 |
| Terminology | 4 |
| Gameplay Rules | 3 |
| Architecture Rules | 4 |
| Algorithms & Formulas | 2 |
| Cross-References | 5 |
| EventBus Events | 4 |
| Config Constants | 3 |
| **Total** | **31** |

---

## 1. Naming Convention Inconsistencies

### NC-1: MoodService vs. Mood Module

**Files:**
- `docs/Architecture/SystemDependencyGraph.md`: Node labeled "MoodService" in both dependency graphs.
- `docs/Architecture/ServiceResponsibilities.md`: Lists "**MoodService**" in Depth Services table.
- `docs/TDD/05_CombatService.md`: Calls `Mood.apply(hero, Config.MOOD_HOSPITALIZED)` — no "Service" suffix.
- `docs/TDD/08_MoodRelationships.md`: Title is "Mood & Relationship Services" but no "MoodService" API is defined; only describes mood bands and events.

**Issue:** Architecture documents call it "MoodService" (implying a service with .init(), state, subscribers), but code examples use `Mood.apply()` (implying a utility module). No `MoodService.lua` appears in any folder structure — `docs/TDD/16_BuildOrder.md` does not list MoodService.lua.

**Impact:** Implementers don't know whether to create a full service or a utility module.

---

### NC-2: EquipmentAI vs. Service Convention

**Files:**
- `docs/Architecture/ServiceResponsibilities.md`: Lists "**EquipmentAI**" alongside services ending in "Service."
- `docs/TDD/16_BuildOrder.md`: Lists `EquipmentAI.lua` in the folder structure.
- All other services: `HeroService`, `CombatService`, `EconomyService`, etc.

**Issue:** EquipmentAI breaks the `<Domain>Service` naming convention. It's described alongside services but behaves as a stateless utility.

**Impact:** Low — cosmetic. But could confuse new contributors about whether it has .init() or state.

---

### NC-3: "Travelling" vs. "Traveling" Spelling

**Files:**
- `docs/GDD/03_HeroSystem.md`: Uses "Travelling" (British spelling) in the state table.
- `docs/TDD/04_HeroService.md`: Uses "Travelling" consistently.
- `docs/Architecture/GameplayFlow.md`: Uses "Travelling" in the state diagram.
- `docs/Knowledge/Hero.md`: Uses "Travelling."

**Status:** Consistent within the project (British spelling throughout). Not a bug, but worth noting if contributors expect American spelling. **No action needed** — the project is internally consistent.

---

### NC-4: RelData Type Undefined

**Files:**
- `docs/TDD/03_DataModel.md`: Hero type has `relationships: { [string]: RelData }` but RelData is never defined.
- `docs/TDD/08_MoodRelationships.md`: Describes affinity mechanics but doesn't define the RelData type.

**Issue:** The RelData type is referenced but never specified. Implementers must invent the shape (presumably `{ affinity: number, type: "Friend"|"Rival"|"Neutral" }`).

**Impact:** Medium — data shape ambiguity affects save serialization and relationship logic.

---

### NC-5: "EconomyService" Function Placement

**Files:**
- `docs/TDD/05_CombatService.md`: Contains `EconomyService.autoRepair(hero)` and `EconomyService.legacyRepairRelief(hero)` — these are defined in CombatService's document, not in an EconomyService document.
- `docs/Architecture/ServiceResponsibilities.md`: EconomyService owns "Gold flow, repair fees, shop state."
- No standalone EconomyService TDD document exists (its responsibilities are split across `docs/TDD/05_CombatService.md` and `docs/TDD/06_EquipmentAI.md`).

**Issue:** EconomyService code appears in CombatService's document. There's no `TDD/EconomyService.md`.

**Impact:** Implementers looking for EconomyService implementation won't find it in a named document. Functions are scattered.

---

### NC-6: PlayerEconomy vs. EconomyService

**Files:**
- `docs/TDD/05_CombatService.md`: Calls `PlayerEconomy.addIncome(fee)` at the end of autoRepair.
- `docs/Knowledge/Economy.md`: Lists `PlayerEconomy.addIncome(amount)` as a Public API.
- `docs/Architecture/ServiceResponsibilities.md`: Lists "**EconomyService**" — no mention of PlayerEconomy.
- `docs/TDD/16_BuildOrder.md`: Lists `EconomyService.lua` — no `PlayerEconomy.lua`.

**Issue:** `PlayerEconomy` is used in code but never defined as a module or service. Is it a sub-module of EconomyService? A separate module? A namespace?

**Impact:** Implementers don't know what to create or where to put `addIncome()`.

---

## 2. Terminology Inconsistencies

### T-1: "Wealth Class" vs. "Spending Disposition"

**Files:**
- `docs/GDD/03_HeroSystem.md`: Section header "Wealth Classes"; table header "Wealth Class"; also says "Optional alternative naming — Poor / Middle / Rich — if tied to a hero's gold reserves rather than disposition."
- `docs/TDD/03_DataModel.md`: Field `wealth: string -- "Frugal"|"Normal"|"Spender" (GDD 10)` — references "GDD 10" but this field is from GDD Section 3 (HeroSystem), not Section 10.
- `docs/Knowledge/Hero.md`: Lists "Wealth Class" in Important Concepts.
- `docs/GDD/16_UI.md`: Hero Detail screen shows "Wealth" as a section label, not "Wealth Class."

**Issue:** Three different terms: "Wealth Class," "spending disposition," and "Wealth." The GDD comment about "Poor/Middle/Rich" as an alternative adds confusion about whether the naming is final.

**Impact:** Low — the data is clear (Frugal/Normal/Spender). But UI and event log text could use inconsistent labels.

---

### T-2: "Hospital" vs. "Hospital Bed" vs. "Recovery Bed"

**Files:**
- `docs/GDD/03_HeroSystem.md`: "hero is carried to the Hospital"; "Occupies a recovery bed."
- `docs/GDD/08_Buildings.md`: Building listed as "Hospital."
- `docs/Knowledge/Hero.md`: "Defeated heroes go to Hospital."

**Status:** Minor variation — "recovery bed" appears once in the GDD description of hospital beds. **Low impact** — "Hospital" is the consistent noun used everywhere else.

---

### T-3: "Zone Score" vs. "ZoneScore"

**Files:**
- `docs/GDD/04_ZoneSelectionAI.md`: Uses "Zone Score" (two words, title case) and `ZoneScore` (one word) in the formula.
- `docs/Knowledge/Hero.md`: Uses "Zone Score" (two words).
- `docs/TDD/04_HeroService.md`: Code uses `score` as a local variable, not `zoneScore`.

**Status:** Acceptable — design documents use the readable form, code uses a variable name. **No action needed.**

---

### T-4: "Rank S" vs. "Rank-S"

**Files:**
- `docs/GDD/17_Endgame.md`: Uses "Rank S" (no hyphen) in the heading and "Rank-S" (hyphenated) in the table.
- `docs/TDD/10_FameGoalsPrestige.md`: Uses "Rank S" in canPrestige condition.
- `docs/TDD/13_ConfigSystem.md`: `PRESTIGE_RANK` default value is `"S"` (just the letter).

**Impact:** Negligible — cosmetic inconsistency in documentation text, not in code.

---

## 3. Gameplay Rule Inconsistencies

### GR-1: Mood Event Values — Defeat vs. Hospitalized

**Files:**
- `docs/GDD/06_Equipment.md` Mood Inputs table: "Defeat: -8" and "Hospitalized: -12" as separate events.
- `docs/TDD/08_MoodRelationships.md` Mood Events table: "Defeat: -8" and "Hospitalized: -12" as separate entries.
- `docs/TDD/05_CombatService.md` hospitalize(): `Mood.apply(hero, Config.MOOD_HOSPITALIZED)` — applies -12 on hospitalization.
- `docs/GDD/05_Combat.md`: "Mood hit: -12, setback event-log entry" under Defeat section.

**Issue:** Does defeat apply -8 AND then hospitalization apply -12 (total -20)? Or does hospitalization replace defeat (just -12)? The GDD/Combat document says "Mood hit: -12" for defeat, but the Mood Inputs table says defeat is -8 and hospitalized is -12 separately.

**Impact:** Medium — if both apply, a single defeat costs -20 mood, which is very harsh (Miserable threshold is 19). If only hospitalized applies, it's -12. This needs a decision.

---

### GR-2: HeroCap Formula Reference

**Files:**
- `docs/GDD/03_HeroSystem.md`: `HeroCap = TownLevel x 5`
- `docs/GDD/08_Buildings.md`: `HeroCap = TownLevel x 5`
- `docs/TDD/04_HeroService.md`: `HeroCap = TownLevel * HERO_CAP_PER_LEVEL -- default 5`
- `docs/TDD/13_ConfigSystem.md`: `HERO_CAP_PER_LEVEL | 5 | HeroCap = TownLevel x this`

**Status:** Consistent across all files. The TDD properly parameterizes via Config. **No issue.**

---

### GR-3: Retreat Threshold Values

**Files:**
- `docs/GDD/03_HeroSystem.md` Traits table: "Brave: Retreat threshold 15% (vs 30% default)"
- `docs/GDD/05_Combat.md`: "HP drops below retreat threshold (default 30%, Brave trait: 15%)"
- `docs/TDD/13_ConfigSystem.md`: `RETREAT_PCT_DEFAULT | 0.30` and `RETREAT_PCT_BRAVE | 0.15`
- `docs/Knowledge/Hero.md`: "RETREAT_PCT_DEFAULT | 0.30" and "RETREAT_PCT_BRAVE | 0.15"
- `docs/Knowledge/Combat.md`: "Retreat: Hero flees at HP < 30% (Brave: 15%)"

**Status:** Fully consistent across all files. **No issue.**

---

## 4. Architecture Rule Inconsistencies

### AR-1: Hospitalize() Violates Ownership Rule 4

**Files:**
- `docs/Architecture/ServiceResponsibilities.md`: "Only HeroService.transition() changes hero state."
- `docs/TDD/05_CombatService.md`: `hero.state = "Hospitalized"` — set directly by CombatService.

**Issue:** Documented in ArchitectureRiskAssessment.md as RISK-H2. CombatService directly mutates hero state instead of calling HeroService.transition().

---

### AR-2: SpawnerService Directly Adds Heroes

**Files:**
- `docs/Architecture/ServiceResponsibilities.md`: Ownership unclear — HeroService owns the "Hero table, state transitions" but SpawnerService calls `HeroService.add(hero)`.
- `docs/TDD/04_HeroService.md`: SpawnerService.tryArrival() calls `HeroService.add(hero)` — this is fine if add() is an explicit HeroService API.
- GoalService.assignInitial(hero) is called by SpawnerService BEFORE HeroService.add(hero).

**Issue:** GoalService operates on a hero before it's added to the hero table. If GoalService needs to fire a bus event, the hero won't be findable by id yet.

**Impact:** Low — the hero object exists in memory; it's just not in the lookup table yet. But any subscriber that tries to `HeroService.get(hero.id)` during goal assignment would fail.

---

### AR-3: StateReplicator Per-Player Scoping Unclear

**Files:**
- `docs/TDD/12_NetworkArchitecture.md`: `HeroBatchUpdate:FireClient(player, batch)` — fires to a single player.
- `docs/TDD/12_NetworkArchitecture.md`: StateReplicator code iterates a global `dirty` set with no player filtering.

**Issue:** The dirty set is global, but FireClient sends to one player. Either (a) each player has their own dirty set, or (b) all heroes from all players are batched and sent to each player. Neither is specified.

**Impact:** High — ties to RISK-C1 (multiplayer isolation).

---

### AR-4: CraftingService Missing from TDD

**Files:**
- `docs/Architecture/ServiceResponsibilities.md`: Lists "CraftingService" as a Core Service.
- `docs/TDD/16_BuildOrder.md`: Lists `CraftingService.lua` in folder structure.
- No `docs/TDD/XX_CraftingService.md` exists.

**Issue:** CraftingService has design coverage (`docs/GDD/09_Crafting.md`) and a Knowledge file (`docs/Knowledge/Crafting.md`) but no TDD implementation document.

**Impact:** Medium — implementers have design intent but no code examples, queue management logic, or material consumption algorithm.

---

## 5. Algorithm & Formula Inconsistencies

### AF-1: Fame's Effect on Buy Decision

**Files:**
- `docs/TDD/06_EquipmentAI.md` wantsToBuy(): `need = upgrade * ... * (1 + hero.fame * Config.FAME_BUY_K)`
- `docs/GDD/14_FameReputation.md`: "Famous heroes negotiate small discounts (and still buy more overall)" — fame affects price, not buy willingness.
- `docs/TDD/10_FameGoalsPrestige.md`: `FameService.shopDiscount(hero)` — fame applies as a price discount.

**Issue:** Fame affects buying in TWO different ways:
1. In EquipmentAI.wantsToBuy(): fame multiplies the Need Score directly via `(1 + hero.fame * FAME_BUY_K)`.
2. In FameService.shopDiscount(): fame reduces the effective price the hero pays.

These are separate mechanisms. If both apply, fame double-dips (higher willingness AND lower effective price). The GDD only describes the price discount mechanism, not the need-score boost.

**Impact:** Medium — could make famous heroes over-eager buyers, draining the shop too fast.

---

### AF-2: DangerPenalty Brave Modifier

**Files:**
- `docs/GDD/04_ZoneSelectionAI.md`: `DangerPenalty = zone.power * DEATH_AVERSION * (Cautious ? 1.5 : 1.0) * (Brave ? 0.7 : 1.0)`
- `docs/TDD/04_HeroService.md` chooseZone(): `local danger = zone.power * Config.DEATH_AVERSION * (isCautious(hero) and 1.5 or 1.0)` — Brave modifier is missing!

**Issue:** The TDD code implementation of chooseZone() omits the Brave trait's DangerPenalty reduction (x0.7). The GDD formula includes it. A Brave hero in the TDD code would have the same danger penalty as a non-Brave hero.

**Impact:** Medium — Brave heroes won't behave as designed. They should push deeper but won't.

---

## 6. Cross-Reference Inconsistencies

### CR-1: GDD References to Wrong Section Numbers

**Files:**
- `docs/TDD/03_DataModel.md`: `wealth: string -- "Frugal"|"Normal"|"Spender" (GDD 10)` — GDD 10 is World/Zones, not Wealth Classes. Wealth classes are in GDD 03 (HeroSystem).

**Issue:** Internal comment references wrong GDD section number.

---

### CR-2: ItemInstance Comment References

**Files:**
- `docs/TDD/03_DataModel.md`: `condition: number -- 1.0 = pristine (GDD 8)` — GDD 08 is Buildings. Equipment durability is in GDD 06 (Equipment).

**Issue:** Internal comment references wrong GDD section number.

---

### CR-3: Mood Bands Location

**Files:**
- `docs/GDD/08_Buildings.md`: "Build mood facilities... that lift town-wide morale (see [06_Equipment — Mood Bands](06_Equipment.md))."
- Mood Bands ARE defined in `docs/GDD/06_Equipment.md`, which is technically correct but architecturally surprising — mood bands feel like they belong in HeroSystem, not Equipment.

**Issue:** Not wrong per se, but the placement of mood bands inside Equipment is unintuitive. They're in Equipment because mood affects buying decisions, but developers looking for mood mechanics will check HeroSystem first.

---

### CR-4: Missing TDD Cross-Reference to TownService

**Files:**
- `docs/Architecture/ServiceResponsibilities.md`: Lists "TownService" as a Core Service.
- No `docs/TDD/XX_TownService.md` exists.
- `docs/TDD/16_BuildOrder.md`: Lists `TownService.lua` in folder structure.
- No TDD document specifies TownService APIs like `TownService.level()`, `TownService.heroCap()`, `TownService.repairDiscount()`, `TownService.rank()`.

**Issue:** TownService is called by multiple services but has no TDD document defining its implementation.

---

### CR-5: Missing TDD Cross-Reference to SimulationService

**Files:**
- `docs/Architecture/ServiceResponsibilities.md`: Lists "SimulationService" as a Core Service owning "Tick loop, accumulator."
- The tick code appears in `docs/TDD/04_HeroService.md` and `docs/Architecture/SimulationLoop.md`, but there's no dedicated SimulationService TDD document.

**Issue:** SimulationService implementation is documented in HeroService's TDD and Architecture, not its own document.

---

## 7. EventBus Event Inconsistencies

### EB-1 through EB-4: Undocumented Events

See `ArchitectureRiskAssessment.md` RISK-C2 for the complete list. Summary:

| Event | Used In | Missing From EventBus Table |
|---|---|---|
| RareDropFound | TDD/10 FameService | TDD/02 EventBus |
| GoldEarned | TDD/10 GoalService | TDD/02 EventBus |
| HeroArrived | TDD/04 SpawnerService | TDD/02 EventBus |
| ReachedLegendary | TDD/10 FameService | TDD/02 EventBus |

---

## 8. Config Constant Inconsistencies

### CC-1: FAME_DISCOUNT_K vs. MIN_PRICE_MULTIPLIER Usage

**Files:**
- `docs/TDD/13_ConfigSystem.md`: Lists both `FAME_DISCOUNT_K | small` and `MIN_PRICE_MULTIPLIER | 0.5`.
- `docs/GDD/06_Equipment.md`: Lists `FAME_DISCOUNT_K | small` — same undefined "small."
- `docs/TDD/10_FameGoalsPrestige.md`: Uses `Config.FAME_DISCOUNT_K` in shopDiscount().

**Issue:** FAME_DISCOUNT_K has no concrete default value — just "small." Without a number, the fame discount formula `1 - hero.fame * FAME_DISCOUNT_K` can't be validated. If K is too large, fame discount hits the floor (0.5) at low fame; if too small, fame is meaningless.

---

### CC-2: ARRIVAL_INTERVAL Discrepancy

**Files:**
- `docs/GDD/03_HeroSystem.md`: "Every ARRIVAL_INTERVAL (default 10 min)"
- `docs/TDD/13_ConfigSystem.md`: `ARRIVAL_INTERVAL | 600s`
- `docs/Knowledge/Hero.md`: "New heroes arrive every 10 min (20% base chance)"

**Status:** Consistent — 600s = 10 min. **No issue.**

---

### CC-3: RECOVER_BASE Format

**Files:**
- `docs/TDD/13_ConfigSystem.md`: `RECOVER_BASE | 60s x tier`
- `docs/TDD/05_CombatService.md`: `hero.stateData.recover = Config.RECOVER_BASE * zone.tier`

**Issue:** Is RECOVER_BASE a number (60) that gets multiplied by tier, or is the Config entry literally "60s x tier"? The code implies it's a number (60) that gets multiplied. The Config table should list `60` not `60s x tier`.

---

## Summary

| Severity | Count | Categories |
|---|---|---|
| High Impact | 8 | AR-1, AR-3, AR-4, AF-1, AF-2, CR-4, CR-5, NC-1 |
| Medium Impact | 11 | NC-4, NC-5, NC-6, GR-1, EB-1-4, CC-1, CC-3 |
| Low Impact | 12 | NC-2, NC-3, T-1-4, CR-1-3, CC-2, GR-2, GR-3 |
| **Total** | **31** | |

### Top 5 Inconsistencies to Fix First

1. **AF-2:** Brave modifier missing from TDD chooseZone() code — behavior mismatch between GDD and TDD.
2. **EB-1-4:** Four undocumented EventBus events — subscribers won't be wired.
3. **AR-1 / RISK-H2:** Hospitalize violates ownership rule — sets hero state directly.
4. **NC-1:** MoodService vs. Mood module — implementers don't know what to create.
5. **CR-4:** TownService has no TDD document — APIs called but never specified.
