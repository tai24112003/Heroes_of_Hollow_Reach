# Architecture Risk Assessment

> Identifies structural risks in the documented architecture of Heroes of Hollow Reach.
> Ranked by severity: Critical / High / Medium / Low.
> **Constraint:** Only analyzes what exists in the documentation. Does not redesign systems.

---

## Risk Severity Legend

| Severity | Definition | Action Required |
|---|---|---|
| **Critical** | Will cause system failure or data loss if not addressed before implementation | Must resolve before Sprint 00 ends |
| **High** | Will cause significant bugs or require major refactoring if discovered late | Must resolve before Sprint 01 ends |
| **Medium** | Will degrade quality or performance but won't block shipping | Should resolve before Stage 1 |
| **Low** | Minor concern, cosmetic or future-proofing | Address when convenient |

---

## Critical Risks

### RISK-C1: No Multiplayer Isolation Model

**Severity:** Critical
**Category:** Architecture Ambiguity

**Description:** The documentation never specifies how multiple players coexist on a Roblox server. Roblox servers host multiple players by default. The entire architecture — SimulationService tick, HeroService, CombatService, EconomyService — assumes a single hero table and a single town. If two players join the same server, their heroes, economy, and state would collide without explicit isolation.

**Evidence:**
- `docs/TDD/12_NetworkArchitecture.md`: `HeroBatchUpdate:FireClient(player, batch)` — fires to a single player, implying isolation, but the source hero table is singular.
- `docs/TDD/04_HeroService.md`: `HeroService.getBucket(bucket)` iterates a global hero table with no player scoping.
- `docs/Architecture/SimulationLoop.md`: The master tick processes all heroes in one loop — no player partitioning.
- No document anywhere mentions "per-player instance," "isolated town," or "shared server."

**Impact:** If not resolved before implementation, every service would need to be refactored from global state to per-player state. This is the most expensive architectural change possible.

**Mitigation:** Create `MultiplayerArchitecture.md` (P1) defining the isolation model. Recommended: per-player isolated town instances with player-scoped hero tables (`heroes[playerId][heroId]`). Update the SimulationService tick to iterate per-player. Update StateReplicator to scope dirty sets per player.

---

### RISK-C2: Undocumented Event Bus Events

**Severity:** Critical
**Category:** Data/Event Ownership Ambiguity

**Description:** The EventBus events table (`docs/TDD/02_EventBus.md`) lists only 6 events, but code examples across TDD files fire at least 4 additional events that have no documented producer, payload, or subscriber list.

**Missing Events:**

| Event Name | Used In | Not Listed In EventBus |
|---|---|---|
| RareDropFound | `docs/TDD/10_FameGoalsPrestige.md` (FameService subscriber) | Missing |
| GoldEarned | `docs/TDD/10_FameGoalsPrestige.md` (GoalService progress hook) | Missing |
| HeroArrived | `docs/TDD/04_HeroService.md` (SpawnerService fires it) | Missing |
| ReachedLegendary | `docs/TDD/10_FameGoalsPrestige.md` (FameService subscriber) | Missing |

**Impact:** Implementers following the EventBus specification will not wire these subscribers, causing:
- FameService won't react to rare drops or legendary rank (250 fame missing).
- GoalService won't track gold-earning goals.
- No system reacts to hero arrivals (event log entry, potential welcome event).

**Mitigation:** Update `docs/TDD/02_EventBus.md` to include all events with producer, payload shape, and subscriber list. See `ConsistencyReport.md` for the complete list.

---

## High Risks

### RISK-H1: Circular Service Dependencies

**Severity:** High
**Category:** Circular Dependencies

**Description:** The dependency graph in `docs/Architecture/SystemDependencyGraph.md` shows potential circular dependency paths:

1. **HeroService ↔ CombatService:** HeroService.tick() calls CombatService.resolveStep() for hunting heroes. CombatService.hospitalize() calls HeroService state transition (via `hero.state = "Hospitalized"`). CombatService also depends on HeroService for hero data access.

2. **HeroService ↔ EquipmentAI:** HeroService's shopping state calls EquipmentAI.wantsToBuy(). EquipmentAI reads hero data from HeroService.

3. **EconomyService ↔ TownService:** EconomyService.autoRepair() calls TownService.repairDiscount(). TownService depends on EconomyService for building upgrade costs.

**Evidence:**
- `docs/Architecture/SystemDependencyGraph.md`: `COMBAT --> HERO` and `HERO --> COMBAT` (via `SIM --> COMBAT`).
- `docs/TDD/05_CombatService.md`: `CombatService.hospitalize()` directly sets `hero.state = "Hospitalized"` — violates Ownership Rule 4 ("Only HeroService.transition() changes hero state").

**Impact:** Circular requires break — typically HeroService.transition(hero, "Hospitalized") instead of CombatService setting state directly. Without resolution, initialization order becomes fragile and runtime cycles can cause stack overflows in edge cases.

**Mitigation:**
- CombatService.hospitalize() should call HeroService.transition(hero, "Hospitalized") instead of setting hero.state directly.
- Use the EventBus for the combat→hero state change to break the direct dependency.
- EquipmentAI reading hero data is acceptable (read-only dependency).
- Document which direction each dependency flows (caller vs. reader).

---

### RISK-H2: Hospitalize Violates Ownership Rule

**Severity:** High
**Category:** Service Ownership Ambiguity

**Description:** `docs/Architecture/ServiceResponsibilities.md` Ownership Rule 4 states: "Only HeroService.transition() changes hero state." However, `docs/TDD/05_CombatService.md` CombatService.hospitalize() directly sets `hero.state = "Hospitalized"` and also sets `hero.stats.hp = 0` and `hero.stateData.recover`.

**Evidence:**
```lua
-- docs/TDD/05_CombatService.md
function CombatService.hospitalize(hero, zone)
    hero.stats.hp = 0; hero.state = "Hospitalized"  -- VIOLATES Rule 4
    hero.stateData.recover = Config.RECOVER_BASE * zone.tier
    Mood.apply(hero, Config.MOOD_HOSPITALIZED)
    EventBus:fire("HeroDefeated", hero, { zone = zone })
end
```

**Impact:**
- Bypasses `HeroService.transition()`, so `stateData.stateStartTime` is NOT stamped.
- Stuck-detection watchdog in `HeroService.checkStuck()` won't have a valid start time for the Hospitalized state (though Hospitalized is excluded from stuck checks, this sets a bad pattern).
- Any future hooks on state transition will be missed.

**Mitigation:** Refactor `CombatService.hospitalize()` to call `HeroService.transition(hero, "Hospitalized")` and pass zone-specific recovery data via stateData.

---

### RISK-H3: No Error Recovery for DataStore Failures

**Severity:** High
**Category:** Replication/Performance Risk

**Description:** The save system documentation (`docs/TDD/11_SaveService.md`) mentions "pcall + retry with backoff" and BindToClose but provides no strategy for:
- What happens to gameplay when a save fails and retries are exhausted?
- How does the game handle a player whose profile couldn't be loaded?
- What happens during a Roblox DataStore outage?
- How are corrupted profiles detected and recovered?

**Evidence:**
- `docs/TDD/11_SaveService.md`: "UpdateAsync (not SetAsync) for read-modify-write safety; pcall + retry with backoff" — mentions the mechanism but not the failure path.
- `docs/TDD/14_Performance.md`: Lists "DataStore limits/failures → Lost progress" as a risk with mitigation "Session locks, retries, BindToClose, capped payloads" — but no fallback behavior.

**Impact:** A DataStore outage during gameplay could cause: player joins but gets default/empty data (overwriting real data on next save), hero progress lost silently, prestige Legacy Points corrupted.

**Mitigation:** Document a failure state machine: load fail → retry → read-only mode → player notification. Specify max retries, backoff schedule, and the "give up" behavior (kick player with message vs. continue in read-only).

---

### RISK-H4: Event Log Save Bloat

**Severity:** High
**Category:** Save System Risk

**Description:** Event log persistence is mentioned as "capped" in `docs/TDD/09_EventLogService.md` but the cap is never quantified. Each event log entry contains `category`, `text`, `t` (timestamp), and `heroId`. At scale with 20+ heroes, hundreds of events accumulate per session.

**Evidence:**
- `docs/TDD/09_EventLogService.md`: "Log is capped to prevent save bloat — old entries are pruned."
- `docs/TDD/11_SaveService.md`: "capped typed event log" under Progress domain.
- No document specifies the cap number, pruning strategy (FIFO? Keep latest per category? Keep Legendary always?), or maximum bytes.

**Impact:** Without a quantified cap:
- Save payload size is unbounded in practice.
- DataStore has a 4 MB per-key limit — unbounded logs can hit this.
- Load times grow with log size.

**Mitigation:** Specify: max entries (e.g., 200), pruning strategy (FIFO with Legendary entries protected), maximum age for entries, and estimated per-entry byte size.

---

### RISK-H5: No Schema Migration Strategy

**Severity:** High
**Category:** Save System Risk

**Description:** `docs/TDD/11_SaveService.md` mentions "Single versioned key per player (+ schema number for safe migrations)" but provides no migration strategy: how are old schemas detected? How are fields added/removed/transformed? What about concurrent old-version and new-version servers?

**Evidence:**
- `docs/TDD/11_SaveService.md`: One sentence about schema versioning.
- ProfileStore's "Reconcile against a template" is mentioned in the comparison table but not designed.

**Impact:** Any change to the Hero, Goal, or ItemInstance data shape after initial launch requires a migration. Without a strategy, live players could lose data or encounter runtime errors when their profile is loaded by updated code.

**Mitigation:** Document: version numbering scheme, migration function pattern (v1→v2, v2→v3), default value strategy for new fields, deprecation path for removed fields, testing procedure for migrations.

---

## Medium Risks

### RISK-M1: Mood Feedback Loop

**Severity:** Medium
**Category:** Future Maintenance Risk

**Description:** Hospitalization causes -12 mood. Low mood (Miserable, 0-19) causes MoodModifier x0.5, making heroes pick easier zones and barely shop. But if they pick an inappropriately dangerous zone on the edge (mood transitioning from Content to Low mid-hunt), they can be hospitalized again, driving mood further down. This creates a potential death spiral.

**Evidence:**
- `docs/GDD/06_Equipment.md`: Miserable MoodModifier = x0.5.
- `docs/TDD/08_MoodRelationships.md`: Mood events table shows Hospitalized = -12, Defeat = -8.
- `docs/Sprint/Sprint02_Context.md`: Lists "Mood feedback loop: hospitalization → low mood → worse zones → more hospitalization" as a Potential Risk.

**Impact:** A hero can become permanently Miserable and contribute nothing to the economy.

**Mitigation:** Already partially acknowledged in Sprint 02. Concrete solution: add a mood floor after consecutive hospitalizations (e.g., mood can't drop below 10 from hospital events), or add a recovery mood bonus (+5 on leaving hospital).

---

### RISK-M2: Relationship Map Memory Growth

**Severity:** Medium
**Category:** Performance/Save Risk

**Description:** Relationships use "a sparse per-hero map (not N×N)" (`docs/GDD/13_Relationships.md`). But with 20+ heroes and no documented cap on relationships per hero, the map can still grow significantly. Each relationship entry stores affinity data that must be saved.

**Evidence:**
- `docs/GDD/13_Relationships.md`: "Affinity is tracked on a sparse per-hero map."
- `docs/TDD/03_DataModel.md`: `relationships: { [string]: RelData }` — no cap specified.
- `docs/TDD/08_MoodRelationships.md`: No cap mentioned.

**Impact:** Over long play sessions, a hero could accumulate relationships with every other hero that ever existed, growing the save payload per hero.

**Mitigation:** Cap relationships per hero (e.g., max 5 friends + 3 rivals). Prune weak affinity entries (below a threshold) on save.

---

### RISK-M3: RepairDiscount and LegacyRepairRelief Stacking

**Severity:** Medium
**Category:** Economic Balance Risk

**Description:** `docs/TDD/05_CombatService.md` autoRepair() applies TWO multiplicative discounts:
1. `TownService.repairDiscount()` — from Repair Bench upgrades
2. `EconomyService.legacyRepairRelief(hero)` — from Hall of Legends

If both are at their minimum values, repair fees could become near-zero, removing a gold sink.

**Evidence:**
```lua
-- docs/TDD/05_CombatService.md
fee = fee * TownService.repairDiscount()
fee = fee * EconomyService.legacyRepairRelief(hero)
```
- LEGACY_REPAIR_MIN = 0.1 (`docs/TDD/13_ConfigSystem.md`).
- repairDiscount() from building upgrades is not quantified.

**Impact:** If repairDiscount() can reach 0.3 and legacyRepairRelief is 0.1, the combined fee is 3% of base — effectively free repairs, removing a critical gold sink for the most powerful heroes.

**Mitigation:** Add a combined floor: `fee = math.max(fee, baseValue * REPAIR_FEE_FLOOR)` to ensure repairs always cost something. Or make the discounts additive rather than multiplicative.

---

### RISK-M4: No Defined Behavior for Zero-Inventory Shop

**Severity:** Medium
**Category:** Edge Case Risk

**Description:** What happens when the shop has no items and heroes enter the Shopping state? The Shopping→Travelling transition assumes purchases were attempted. But `EquipmentAI.wantsToBuy()` evaluates against shop stock — if stock is empty, all heroes skip buying and proceed to hunt with whatever they have.

**Evidence:**
- `docs/TDD/06_EquipmentAI.md`: Transaction flow step 1 — "HeroService (Shopping) asks EconomyService for the shop's stock."
- No document specifies behavior when stock is empty.
- Early game (Sprint 00, before player crafts anything) will have this state.

**Impact:** In early game or after a prestige reset, heroes hunt with no gear, die quickly, mood drops, economy stalls — possible soft-lock of the game loop.

**Mitigation:** Document starter-kit behavior: new towns should begin with a minimal shop stock (e.g., 3 basic weapons, 3 basic armor). Or provide default gear on hero spawn.

---

### RISK-M5: PartyService and Stuck Detection Interaction

**Severity:** Medium
**Category:** Cross-System Edge Case

**Description:** `docs/TDD/04_HeroService.md` checkStuck() correctly disbands the party before returning a stuck leader to town. But what if a non-leader party member is stuck (fell off the map)? The code checks `hero.stateData.partyId` but a member in a dungeon room might be in "Hunting" state within the party context, not a separate state.

**Evidence:**
- `docs/TDD/04_HeroService.md`: checkStuck() checks the hero's own state and partyId.
- `docs/TDD/07_PartyService.md`: Party members are processed by `tickRoom(party, dt)` — they're iterated by the party, not by HeroService.tick() individually.
- It's unclear if party members go through HeroService.tick() at all during dungeon runs.

**Impact:** A party member stuck in a dungeon room (pathfinding fail, physics glitch) might not trigger the individual hero failsafe, holding the entire party hostage.

**Mitigation:** Add party-level stuck detection in PartyService.tickRoom() — if the party has been in one room for > PARTY_ROOM_TIMEOUT, auto-retreat the entire party.

---

### RISK-M6: Config.lua in ReplicatedStorage is Client-Readable

**Severity:** Medium
**Category:** Security Risk

**Description:** `docs/TDD/13_ConfigSystem.md` states "Config is in ReplicatedStorage so both server and client can read it." This means all tunables — BUY_THRESHOLD, MIN_VALUE_RATIO, WEAR_PER_HUNT, retreat percentages — are visible to any client-side exploiter.

**Evidence:**
- `docs/TDD/13_ConfigSystem.md`: "Config is in ReplicatedStorage so both server and client can read it."
- `docs/Architecture/FolderResponsibilities.md`: ReplicatedStorage/Shared is read by "Server + Client."

**Impact:** Exploiters can read exact buy thresholds and reverse-engineer pricing strategies, retreat thresholds, fame formulas, etc. While the server remains authoritative (exploiters can't change values), knowledge of exact thresholds enables more sophisticated exploitation.

**Mitigation:** Split Config into client-safe (UI display values, fair-price bands) and server-only (security-sensitive thresholds, combat formulas). Move server-only config to ServerScriptService.

---

## Low Risks

### RISK-L1: Inconsistent Service Naming Convention

**Severity:** Low
**Category:** Naming Consistency

**Description:** Most services use the pattern `<Domain>Service` (HeroService, CombatService, FameService), but EquipmentAI breaks this convention. It's not a "service" in the same sense — it's a stateless utility module. The Architecture documents sometimes reference it as a service, sometimes as an AI module.

**Evidence:**
- `docs/Architecture/ServiceResponsibilities.md`: Lists "EquipmentAI" alongside other services.
- `docs/TDD/16_BuildOrder.md`: Folder structure lists `EquipmentAI.lua` alongside `*Service.lua` files.

**Impact:** Minor developer confusion. New contributors may expect EquipmentAI to have .init(), subscribers, or state when it doesn't.

**Mitigation:** Either rename to EquipmentService for consistency, or document explicitly that EquipmentAI is a stateless utility, not a service.

---

### RISK-L2: "tune" Values in Config

**Severity:** Low
**Category:** Incomplete Specification

**Description:** Several Config constants have default value "tune" instead of a concrete number: FAME_VISITOR_K, FAME_QUEST_MIN, DUNGEON_FAME, ARRIVAL_FAME_K, FAME_LP_K, LP_PER_LEGENDARY, LP_PER_BOSS, LP_PER_TIER.

**Evidence:** `docs/TDD/13_ConfigSystem.md` — 8 constants marked "tune."

**Impact:** Implementers must choose placeholder values. If forgotten, these could be 0 or nil at runtime, causing division-by-zero or dead features.

**Mitigation:** Provide conservative starting values (e.g., FAME_VISITOR_K = 0.001, DUNGEON_FAME = 60) even if they'll be tuned. A bad starting value is better than no value.

---

### RISK-L3: No Versioning Strategy for Documentation

**Severity:** Low
**Category:** Documentation Maintenance

**Description:** The original GDD states "v3.0" and TDD states "v3.2" (`docs/GDD/01_GameVision.md`). The modular split documents carry no individual version numbers. When a GDD file is updated, there's no way to know which "version" the split file represents.

**Impact:** Minor — git history tracks changes. But for external collaborators or AI assistants referencing specific document versions, there's no semantic versioning.

**Mitigation:** Add a version field to each document's header, or rely on git commit hashes (acceptable for this project scale).

---

## Risk Summary Table

| ID | Risk | Severity | Category | Status |
|---|---|---|---|---|
| C1 | No Multiplayer Isolation Model | Critical | Architecture | Open |
| C2 | Undocumented EventBus Events | Critical | Data/Event Ownership | Open |
| H1 | Circular Service Dependencies | High | Dependencies | Open |
| H2 | Hospitalize Violates Ownership Rule | High | Service Ownership | Open |
| H3 | No Error Recovery for DataStore | High | Performance/Save | Open |
| H4 | Event Log Save Bloat | High | Save System | Open |
| H5 | No Schema Migration Strategy | High | Save System | Open |
| M1 | Mood Feedback Loop | Medium | Maintenance | Acknowledged |
| M2 | Relationship Map Memory Growth | Medium | Performance/Save | Open |
| M3 | Repair Discount Stacking | Medium | Economic Balance | Open |
| M4 | Zero-Inventory Shop | Medium | Edge Case | Open |
| M5 | Party Stuck Detection | Medium | Cross-System | Open |
| M6 | Config in ReplicatedStorage | Medium | Security | Open |
| L1 | Inconsistent Service Naming | Low | Naming | Open |
| L2 | "tune" Values in Config | Low | Specification | Open |
| L3 | No Doc Versioning | Low | Documentation | Open |

| Severity | Count |
|---|---|
| Critical | 2 |
| High | 5 |
| Medium | 6 |
| Low | 3 |
| **Total** | **16** |
