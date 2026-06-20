# ADR Cross-Validation Report

> Verifies that every major architectural decision is captured, every architecture rule has ADR coverage, and no critical trade-off is undocumented.

---

## 1. Architecture Rule → ADR Coverage

| Rule Group | Rules | Covered By ADR | Status |
|---|---|---|---|
| ARCH-01 (Server-Authoritative) | 1 rule | ADR-001 | **COVERED** |
| ARCH-02 (Data-Driven) | 1 rule | ADR-009 | **COVERED** |
| ARCH-03 (Composition Over Inheritance) | 1 rule | ADR-012 | **COVERED** |
| ARCH-04 (Config-First) | 1 rule | ADR-009 | **COVERED** |
| ARCH-05 (Event-Driven) | 1 rule | ADR-004 | **COVERED** |
| ARCH-06 (Single Responsibility) | 1 rule | ADR-003 | **COVERED** |
| ARCH-07 (Explicit Ownership) | 1 rule | ADR-003 | **COVERED** |
| ARCH-08 (Defensive Persistence) | 1 rule | ADR-007 | **COVERED** |
| ARCH-09 (Batch-Process) | 1 rule | ADR-005 (tick), ADR-008 (replication) | **COVERED** |
| ARCH-10 (Per-Player Isolation) | 1 rule | ADR-011 | **COVERED** |
| ARCH-11 (Strict Typing) | 1 rule | ADR-015 | **COVERED** |
| DEP-01 through DEP-08 | 8 rules | ADR-010 | **COVERED** |
| SVC-01 through SVC-07 | 7 rules | ADR-002 (structure), ADR-003 (ownership) | **COVERED** |
| CTL-01 through CTL-04 | 4 rules | ADR-001, ADR-014 | **COVERED** |
| CMP-01 through CMP-04 | 4 rules | ADR-012 | **COVERED** |
| OWN-01 through OWN-03 | 3 rules | ADR-003 | **COVERED** |
| EVT-01 through EVT-07 | 7 rules | ADR-004 | **COVERED** |
| NET-01 through NET-06 | 6 rules | ADR-008, ADR-014 | **COVERED** |
| ERR-01 through ERR-06 | 6 rules | ADR-007 (DataStore errors) | **PARTIAL** — see Undocumented Decisions |
| PERF-01 through PERF-08 | 8 rules | ADR-005 (tick), ADR-008 (replication), ADR-012 (tables) | **COVERED** |
| FOLD-01, FOLD-02 | 2 rules | ADR-002 | **COVERED** |
| F-01 through F-22 | 22 forbidden patterns | Distributed across ADR-001 through ADR-015 | **COVERED** |

**Result:** All 88 architecture rules are covered by at least one ADR. ERR rules have partial coverage (DataStore errors covered by ADR-007, but general error handling strategy lacks a dedicated ADR).

---

## 2. Important API → ADR Coverage

| API Contract | Critical Decision | ADR Coverage | Status |
|---|---|---|---|
| EventBus.md | Decoupling model, pcall isolation, depth limit | ADR-004 | **COVERED** |
| DataService.md | ProfileStore, session locking, schema migration | ADR-007 | **COVERED** |
| StateReplicator.md | Dirty-set/flush model, bandwidth budgeting | ADR-008 | **COVERED** |
| HeroService.md | FSM, ZoneScore, stuck detection | ADR-006 | **COVERED** |
| CombatService.md | Stat-based combat, no physics | ADR-005 (PERF-02), ADR-006 | **COVERED** |
| EconomyService.md | Gold flow model, three sinks | — | **NOT COVERED** — see Undocumented Decisions |
| SimulationService.md | Tick architecture, bucketing | ADR-005 | **COVERED** |
| TownService.md | Building upgrades, hero cap | ADR-003 (ownership) | **COVERED** |
| MonetizationService.md | ProcessReceipt idempotency | ADR-007 (persistence) | **PARTIAL** |

---

## 3. Major Engineering Trade-offs → ADR Coverage

| Trade-off | Decision | ADR | Status |
|---|---|---|---|
| Security vs. client responsiveness | Server-authoritative with latency | ADR-001 | **COVERED** |
| Modularity vs. simplicity | 8 layers with strict rules | ADR-002 | **COVERED** |
| Decoupling vs. traceability | EventBus with depth limit | ADR-004 | **COVERED** |
| Performance vs. accuracy | Bucketed ticks with stale-state window | ADR-005 | **COVERED** |
| Simplicity vs. expressiveness | FSM over behavior trees | ADR-006 | **COVERED** |
| Safety vs. library dependency | ProfileStore over raw DataStore | ADR-007 | **COVERED** |
| Bandwidth vs. freshness | Batched replication at 8 Hz | ADR-008 | **COVERED** |
| Security vs. convenience | Config client/server split | ADR-009 | **COVERED** |
| Incrementality vs. integration | Core/Depth service split | ADR-013 | **COVERED** |
| Speed vs. flexibility | Plain tables over OOP | ADR-012 | **COVERED** |
| Economy balance | Three gold sinks, single source | — | **NOT COVERED** |
| Combat model | Stat-based arithmetic, no physics | ADR-005 (referenced) | **PARTIAL** |

---

## 4. Undocumented Decisions

Architectural decisions that exist in the documentation but lack a dedicated ADR.

| # | Decision | Where Documented | Severity | Recommendation |
|---|---|---|---|---|
| U-1 | **Error Handling Strategy** (ERR-01 through ERR-06) | ArchitectureRules.md Section 10 | Medium | Create ADR-016 if error handling evolves beyond current rules |
| U-2 | **Gold Economy Model** (single source, three sinks) | GDD/07_Economy.md, Architecture/DataFlow.md | Medium | Create ADR when economy tuning reveals design pressure |
| U-3 | **Equipment AI Scoring Formulas** (EquipScore, ValueRatio, NeedScore) | GDD/06_Equipment.md, API/EquipmentAI.md | Low | Well-documented in GDD; ADR warranted only if formulas change significantly |
| U-4 | **Zone Selection Algorithm** (ZoneScore formula) | GDD/04_ZoneSelectionAI.md, API/HeroService.md | Low | Well-documented; ADR warranted if algorithm is redesigned |
| U-5 | **Prestige System Design** (soft reset, legacy preservation) | GDD/15_Prestige.md, API/PrestigeService.md | Low | ADR warranted if prestige mechanics require fundamental redesign |
| U-6 | **Stat-Based Combat** (no physics, no Instances) | TDD/05_CombatService.md, PERF-02 | Low | Referenced in ADR-005; dedicated ADR not essential |

---

# RETURN TO CHATGPT

## ADR Summary

| Metric | Count |
|---|---|
| Total ADRs | 15 |
| Accepted | 15 |
| Proposed | 0 |
| Deprecated | 0 |

---

## Undocumented Decisions

| # | Decision | Risk of Not Documenting |
|---|---|---|
| U-1 | Error Handling Strategy | Medium — ERR rules exist but no ADR explains WHY these specific error patterns were chosen over alternatives. Developers may deviate without understanding the rationale |
| U-2 | Gold Economy Model | Medium — the single-source/three-sink model is a critical design constraint. Without an ADR, a developer might add a second gold source (quest rewards, daily login) without understanding why the economy is designed as closed-loop |
| U-3 | Equipment AI Scoring Formulas | Low — formulas are thoroughly documented in GDD and API contracts |
| U-4 | Zone Selection Algorithm | Low — algorithm is fully specified with formula |
| U-5 | Prestige System Design | Low — design is well-documented in GDD/15 and API contract |
| U-6 | Stat-Based Combat | Low — referenced in ADR-005 (PERF-02 rationale) |

---

## High-Risk Decisions

Decisions most likely to require revision during development.

| # | ADR | Risk | Why |
|---|---|---|---|
| 1 | **ADR-005** (Simulation Tick) | High | Default SIM_HZ and BUCKET_COUNT values are untested. At 20+ concurrent players with 30 heroes each, the tick budget may be exceeded. Adaptive tick-rate scaling is not designed |
| 2 | **ADR-009** (Config-Driven) | Medium | 6 "tune" constants have no defaults. If implemented as 0 or nil, they cause division-by-zero or dead features. Must be resolved during M1 |
| 3 | **ADR-004** (EventBus) | Medium | Event chain depth limit of 2 may prove restrictive if complex multi-step reactions are needed. The MVP payload compromise (table references instead of ID-based payloads) creates mutation risk |
| 4 | **ADR-011** (Per-Player Isolation) | Medium | No design for cross-player features. If co-op/social features are added, the isolation model needs extension points that don't exist yet |
| 5 | **ADR-006** (Hero FSM) | Low-Medium | Party/dungeon behavior overlays the FSM in ways that aren't fully specified. Party members in "Hunting" state but processed by PartyService may create edge cases with stuck detection |

---

## Missing Rationale

Places where the documentation states a rule but the WHY behind it is absent or insufficient.

| # | Rule/Decision | Where Stated | What's Missing |
|---|---|---|---|
| 1 | **PERF-05: Object Pooling** | ArchitectureRules.md | Rule states "use object pools for hero Models" but never explains how pooling interacts with StreamingEnabled or what happens when pool is exhausted |
| 2 | **NET-05: Rate Limiting** | ArchitectureRules.md | Default rate (10/sec) and slow rate (1/5sec) are stated but the reasoning for these specific numbers is not documented. Why 10 and not 5 or 20? |
| 3 | **PERF-08: MAX_LOG_ENTRIES = 200** | ArchitectureRules.md, Data/Config.md | The cap of 200 is stated but no calculation shows why 200 is the right number. What's the expected entry size? At what cap does the save payload become a concern? |
| 4 | **PERF-07: MAX_RELATIONSHIPS = 8** | ArchitectureRules.md, Data/Config.md | Cap of 8 is stated but no analysis of why 8 vs. 5 or 12. What's the memory cost per relationship? At what cap does save payload bloat? |
| 5 | **EVT-07: Event Chain Depth = 2** | ArchitectureRules.md | Depth of 2 is stated. Why not 3? The explanation is "prevents exponential cascades" but no analysis shows at what depth cascades actually become problematic |
| 6 | **F-04: Forbidden `wait()`** | ArchitectureRules.md | States `wait()` is deprecated but doesn't explain the specific timing bugs it causes. The alternative `task.wait()` is recommended without explaining the precise difference |

---

## Confidence

**Score: 88 / 100**

A future developer reading only the ADRs would understand:
- **WHY** the server owns all gameplay (ADR-001) and the specific exploit vectors that drove this.
- **HOW** modules relate to each other (ADR-002, ADR-010, ADR-013) and what happens when dependencies are violated.
- **WHAT** alternatives were considered for every major decision and why they were rejected.
- **WHEN** each decision should be reconsidered (Future Reconsideration sections).

The 12-point gap comes from:
- **U-1/U-2 (-4 points):** Error handling and economy model lack dedicated ADRs. A developer might not find the rationale for the error cascade or the closed-loop gold model.
- **Missing rationale (-4 points):** Six rules state numbers without analysis (MAX_LOG = 200, MAX_REL = 8, rate limit = 10/sec, etc.). A developer who wants to change these values has no basis for evaluating alternatives.
- **No implementation validation (-4 points):** All 15 ADRs are pre-implementation. Zero decisions have been validated against running code. Some will require revision once real performance data exists.

Despite these gaps, the ADR suite is comprehensive for a pre-implementation project. The 15 ADRs cover every major architectural decision, with alternatives considered and consequences documented.
