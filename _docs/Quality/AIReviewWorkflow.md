# AI Review Workflow

> Structured workflow for AI coding assistants implementing, reviewing, and maintaining Heroes of Hollow Reach. Includes mandatory gates, stop conditions, and escalation rules.

---

## Principles

1. **AI is a tool, not an authority.** AI implements the documented design. It does NOT redesign gameplay, invent mechanics, or rewrite specifications.
2. **Documentation is source of truth.** When code and docs disagree, the docs are right until explicitly updated.
3. **Stop conditions are mandatory.** When a stop condition triggers, the AI MUST halt and report — never silently proceed.
4. **Quality gates are non-negotiable.** Every gate must pass before proceeding to the next phase.

---

## Phase 1: Before Implementation

### 1.1 Read Required Documentation

Before writing ANY code for a feature, read these documents:

| Priority | Document | Purpose |
|---|---|---|
| P0 | `_docs/API/{Service}.md` | Exact function signatures and contracts |
| P0 | `_docs/Data/{DataType}.md` | Field names, types, defaults |
| P0 | `_docs/Standards/ArchitectureRules.md` | 88 rules + 22 forbidden patterns |
| P0 | `_docs/Engineering/CodeGenerationGuide.md` | Per-feature implementation instructions |
| P1 | `_docs/ADR/` (relevant ADRs) | WHY decisions were made |
| P1 | `_docs/Engineering/MilestoneBreakdown.md` | Milestone DoD and targets |
| P1 | `_docs/Architecture/FolderResponsibilities.md` | Where files go |
| P2 | `_docs/Quality/DefinitionOfDone.md` | Completion criteria |
| P2 | `_docs/Quality/CodeReviewChecklist.md` | What the review will check |

### 1.2 Pre-Implementation Checklist

Before writing the first line of code:

- [ ] **AI-PRE01:** I have read the API contract for the service I'm implementing
- [ ] **AI-PRE02:** I have read the data schemas for all types this service uses
- [ ] **AI-PRE03:** I have read the CodeGenerationGuide section for this feature
- [ ] **AI-PRE04:** I know which layer this module belongs to (L0–L7)
- [ ] **AI-PRE05:** I know which EventBus events this service produces and/or subscribes to
- [ ] **AI-PRE06:** I know which services this module may require (downward only)
- [ ] **AI-PRE07:** I know the performance budget for this service (tick time, memory)
- [ ] **AI-PRE08:** I have identified all forbidden patterns that apply to this feature

### STOP CONDITION — Pre-Implementation

**STOP IF:**
- The API contract for this service does not exist → Ask for it before implementing
- The CodeGenerationGuide does not cover this feature → Flag as gap
- The feature requires an upward dependency → Propose an EventBus-based alternative
- The feature requires modifying another service's owned data → Propose a cross-service API
- Required data types do not exist in Types.lua → Propose additions, do not invent

---

## Phase 2: During Implementation

### 2.1 Coding Rules

While writing code, enforce at every line:

| Rule | Enforcement |
|---|---|
| `--!strict` at file top | Mandatory |
| Public functions match API contract exactly | Name, params, return type |
| All inputs validated | Type, range, ownership, nil |
| No forbidden patterns | Check against 22 forbidden patterns list |
| Per-player isolation | All state keyed by Player |
| Single ownership | Only write fields you own |
| EventBus for cross-system | Never directly call depth from core |
| Config for tunables | No inline magic numbers |
| warn() for errors | No print(), no bare error() |
| debug.profilebegin/end on tick functions | MicroProfiler support |

### 2.2 Implementation Checklist (per function)

For each public function implemented:

- [ ] **AI-IMP01:** Signature matches API contract exactly
- [ ] **AI-IMP02:** Input validation at function entry (type, range, nil, ownership)
- [ ] **AI-IMP03:** No mutable internal state returned
- [ ] **AI-IMP04:** Division guarded with `math.max(1, denominator)`
- [ ] **AI-IMP05:** NaN check on decision-feeding results: `if x ~= x then`
- [ ] **AI-IMP06:** warn() on every error path with service prefix and context
- [ ] **AI-IMP07:** No table/string/Instance allocation in tick-frequency paths
- [ ] **AI-IMP08:** Complexity noted if called per tick

### STOP CONDITION — During Implementation

**STOP IF:**
- You are about to create a circular dependency → Refactor or use EventBus
- You are about to require an L5 module from L4 → Use EventBus instead
- You are about to modify a field owned by another service → Propose API on owning service
- The API contract is ambiguous or contradictory → Flag and ask for clarification
- You are about to add a new RemoteEvent not in the documented 6 → Flag as scope expansion
- You need a type not defined in Types.lua → Propose addition, do not invent
- A "tune" constant has no default and you need a value → Use a documented provisional default and flag for tuning

---

## Phase 3: After Implementation (Self-Review)

### 3.1 Self-Review Checklist

Before declaring the feature complete, run through:

- [ ] **AI-REV01:** Every public function has a matching test (positive path)
- [ ] **AI-REV02:** Invalid input tests for every public function
- [ ] **AI-REV03:** EventBus events fire with correct payload shape
- [ ] **AI-REV04:** Persistent fields survive save → load round-trip
- [ ] **AI-REV05:** Edge cases tested (zero, max, empty, nil, NaN)
- [ ] **AI-REV06:** Run full CodeReviewChecklist mentally — all items pass
- [ ] **AI-REV07:** Run SecurityChecklist for any RemoteEvent handlers
- [ ] **AI-REV08:** Run PerformanceChecklist for any tick-frequency code

### 3.2 Self-Review Questions

Answer each honestly:

1. "Does every public function signature match the API contract EXACTLY?" If no → fix.
2. "Can any input to this service cause a crash?" If yes → add validation.
3. "Can any calculation produce NaN or Inf?" If yes → add guards.
4. "Does this service write any field it doesn't own?" If yes → refactor.
5. "Does this service require any module in a higher layer?" If yes → refactor.
6. "Are there any inline magic numbers?" If yes → move to Config.
7. "Is there any table/string allocation in the tick path?" If yes → pre-allocate.
8. "Could a malicious client exploit any RemoteEvent handler?" If yes → add validation.

---

## Phase 4: Before Merge

### 4.1 Pre-Merge Gate

ALL must pass before code is merged:

- [ ] **AI-MRG01:** Definition of Done (Universal section) — all items checked
- [ ] **AI-MRG02:** Definition of Done (milestone-specific section) — all items checked
- [ ] **AI-MRG03:** CodeReviewChecklist — all items pass
- [ ] **AI-MRG04:** SecurityChecklist — verdict is SECURE or CONDITIONAL
- [ ] **AI-MRG05:** PerformanceChecklist — all budgets met
- [ ] **AI-MRG06:** No violations of ArchitectureRules.md
- [ ] **AI-MRG07:** No forbidden patterns (22 items)
- [ ] **AI-MRG08:** API contracts updated if implementation deviated (with approval)
- [ ] **AI-MRG09:** Data schemas updated if fields changed (with approval)
- [ ] **AI-MRG10:** EventBus catalog updated if events added/changed

### STOP CONDITION — Before Merge

**STOP IF:**
- Any CodeReviewChecklist item fails → Fix before merge
- SecurityChecklist verdict is INSECURE → Must be fixed, blocks merge
- PerformanceChecklist shows budget exceeded → Optimize before merge
- Definition of Done has unchecked items → Complete before merge
- API contract and implementation diverge → Reconcile before merge

---

## Phase 5: After Testing

### 5.1 Post-Test Validation

After tests pass:

- [ ] **AI-TST01:** All public API tests pass
- [ ] **AI-TST02:** All invalid input tests pass (functions reject bad data)
- [ ] **AI-TST03:** All EventBus payload tests pass
- [ ] **AI-TST04:** Save/load round-trip tests pass
- [ ] **AI-TST05:** Performance tests confirm budget compliance
- [ ] **AI-TST06:** Regression tests for affected systems pass (see RegressionChecklist.md)

### STOP CONDITION — After Testing

**STOP IF:**
- Any test fails → Fix the code, not the test (unless the test itself is wrong)
- Performance budget exceeded → Optimize, don't raise the budget
- Regression failure in an unrelated system → Investigate — your change may have side effects

---

## Phase 6: Bug Fixing

### 6.1 Bug Fix Process

1. **Reproduce:** Confirm the bug exists and identify the root cause
2. **Root-cause:** Identify the exact line/logic error, not just the symptom
3. **Fix scope:** Fix ONLY the bug. Do not refactor surrounding code
4. **Test the fix:** Add a test that fails without the fix and passes with it
5. **Regression check:** Run regression tests for the affected system

### STOP CONDITION — Bug Fixing

**STOP IF:**
- The bug fix requires changing an API contract → Flag for design review
- The bug fix reveals a design flaw → Flag for design review, don't redesign
- The bug is in a system you don't own → Flag for the owning service's review
- The fix introduces a forbidden pattern → Find an alternative fix

---

## Phase 7: Refactoring

### 7.1 Refactoring Rules

- [ ] **AI-RF01:** Refactoring does NOT change observable behavior
- [ ] **AI-RF02:** All existing tests still pass after refactoring
- [ ] **AI-RF03:** API contracts remain unchanged (or are updated with approval)
- [ ] **AI-RF04:** No new dependencies introduced
- [ ] **AI-RF05:** No forbidden patterns introduced
- [ ] **AI-RF06:** Performance budgets still met after refactoring

### STOP CONDITION — Refactoring

**STOP IF:**
- Refactoring would change a public API signature → Propose, don't implement
- Refactoring would change observable behavior → It's not a refactor, it's a feature change
- Refactoring introduces a circular dependency → Abandon the refactor
- Tests fail after refactoring → Revert and re-approach

---

## Phase 8: Documentation Updates

### 8.1 Documentation Sync

After any code change, verify:

- [ ] **AI-DOC01:** API contract in `_docs/API/` matches current implementation
- [ ] **AI-DOC02:** Data schemas in `_docs/Data/` match current types
- [ ] **AI-DOC03:** EventBus catalog in `_docs/API/EventBus.md` is current
- [ ] **AI-DOC04:** Config documentation in `_docs/Data/Config.md` is current
- [ ] **AI-DOC05:** CodeGenerationGuide notes any new per-feature guidance

### STOP CONDITION — Documentation

**STOP IF:**
- Implementation deviates from API contract and no approval was given → Fix the code to match the contract, or get approval to update the contract
- A new event type exists without a catalog entry → Add it before proceeding

---

## Phase 9: Release Readiness

### 9.1 Release Checklist

Before any milestone is declared complete:

- [ ] **AI-REL01:** All features in the milestone pass their Definition of Done
- [ ] **AI-REL02:** All performance targets for the milestone are met
- [ ] **AI-REL03:** All regression tests for all affected systems pass
- [ ] **AI-REL04:** SecurityChecklist passes for all RemoteEvent handlers
- [ ] **AI-REL05:** Profile size at max state is within budget
- [ ] **AI-REL06:** No known architecture violations remain
- [ ] **AI-REL07:** All documentation is synced with implementation

---

## Global Stop Conditions

These conditions ALWAYS apply, regardless of phase:

| # | Condition | Action |
|---|---|---|
| STOP-G1 | About to invent a game mechanic not in documentation | **STOP.** Implement only what is documented. |
| STOP-G2 | About to redesign an architecture decision | **STOP.** ADRs document the rationale — follow them. |
| STOP-G3 | About to add a dependency from L4 → L5 | **STOP.** Use EventBus. This is a critical architecture violation. |
| STOP-G4 | About to modify data owned by another service | **STOP.** Propose an API on the owning service. |
| STOP-G5 | API contract is ambiguous or missing | **STOP.** Ask for clarification or flag the gap. |
| STOP-G6 | About to use a forbidden pattern (22 items) | **STOP.** Find an alternative approach. |
| STOP-G7 | About to add client-side authority over gameplay | **STOP.** All gameplay is server-authoritative. |
| STOP-G8 | Change would break per-player isolation | **STOP.** All state must be keyed by Player. |
| STOP-G9 | About to add `any` to a public function signature | **STOP.** Find the proper type. |
| STOP-G10 | About to commit code that doesn't compile under `--!strict` | **STOP.** Fix type errors first. |

---

## Escalation Path

When a stop condition triggers:

1. **Report** the stop condition clearly (which one, where, why)
2. **Propose** an alternative approach that doesn't violate the constraint
3. **Wait** for explicit approval before proceeding
4. **Never** silently work around a stop condition
