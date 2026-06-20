# AI Development Workflow

> The complete development workflow for Heroes of Hollow Reach, from idea to release. Every step specifies which AI is responsible, what inputs are required, and what gates must pass.

---

## Workflow Overview

```
Idea
  ↓
Specification (Human + ChatGPT)
  ↓
Architecture Review (ChatGPT + Gemini)
  ↓
Implementation (Claude Code)
  ↓
Self-Review (Claude Code)
  ↓
Cross-Review (ChatGPT reviews Claude)
  ↓
Testing (Claude Code)
  ↓
Performance Review (Gemini)
  ↓
Human Approval
  ↓
Merge
  ↓
Documentation Update (ChatGPT)
  ↓
Release Gate
```

---

## Step 1: Idea

**Who:** Human
**Input:** Gameplay need, bug report, optimization opportunity, or feature request
**Output:** Clear task statement

**Rules:**
- If the idea requires a new game mechanic → Human writes it into GDD first
- If the idea requires an architecture change → Goes through ADR process first
- If the idea is within existing scope → Proceeds to Specification

**Gate:** The idea must be expressible as a task that references existing documentation. If no documentation supports it, documentation must be created first.

---

## Step 2: Specification

**Who:** Human + ChatGPT
**Input:** Task statement + existing documentation
**Output:** Structured implementation prompt (per PromptStyleGuide.md)

**ChatGPT's role:**
1. Verify the task is within documented scope
2. Identify required reading (per ContextLoadingGuide.md)
3. Write the implementation prompt with exact specifications
4. Include all constraints, stop conditions, and expected outputs

**Gate:** The specification must:
- [ ] Reference specific API contracts
- [ ] Reference specific data types
- [ ] List all applicable architecture rules
- [ ] Include stop conditions
- [ ] Include expected output format
- [ ] Include RETURN TO CHATGPT section

---

## Step 3: Architecture Review

**Who:** ChatGPT (compliance) + Gemini (risk/performance)
**Input:** Specification from Step 2
**Output:** Review verdict

**ChatGPT verifies:**
- [ ] Task doesn't violate any of the 88 architecture rules
- [ ] Task doesn't introduce forbidden patterns
- [ ] Task respects data ownership
- [ ] Task respects layer hierarchy
- [ ] Task doesn't expand scope (no new remotes, no new types without approval)

**Gemini verifies:**
- [ ] Performance budget is feasible
- [ ] No scaling risks introduced
- [ ] No unaddressed risks

**Gate:** Both reviews must pass. If either flags a concern:
- ChatGPT concern → Modify specification to comply
- Gemini concern → Add mitigation to specification or escalate to human

---

## Step 4: Implementation

**Who:** Claude Code
**Input:** Approved specification + required documents
**Output:** Compilable code + tests

**Process:**
1. Load documents per ContextLoadingGuide.md
2. Verify understanding: list public functions, events, dependencies
3. Implement one function at a time, in API contract order
4. After each function: verify contract match, add validation
5. After all functions: add lifecycle methods (init, save, cleanup)
6. Add debug.profilebegin/end on tick functions
7. Write tests: positive path + invalid input + edge cases

**Gate:** Before proceeding to review:
- [ ] File compiles under `--!strict`
- [ ] All public functions match API contract
- [ ] All inputs validated
- [ ] No forbidden patterns
- [ ] No upward or circular dependencies
- [ ] All EventBus events match catalog

---

## Step 5: Self-Review

**Who:** Claude Code
**Input:** Own implementation
**Output:** Self-review report

**Claude checks (from Quality/AIReviewWorkflow.md Phase 3):**
1. Every public function has a matching test
2. Invalid input tests exist
3. EventBus payloads match catalog
4. Persistent fields survive round-trip
5. Edge cases tested
6. CodeReviewChecklist mentally verified
7. SecurityChecklist verified (if applicable)
8. PerformanceChecklist verified (if applicable)

**Gate:** All self-review items must pass before submitting for cross-review.

---

## Step 6: Cross-Review

**Who:** ChatGPT reviews Claude's code
**Input:** Implementation file + API contract + ArchitectureRules
**Output:** Review verdict (Approved / Request Changes / Reject)

**Review checklist (from Quality/CodeReviewChecklist.md):**
- Architecture compliance (10 items)
- Dependency management (5 items)
- API contract compliance (7 items)
- Data ownership (4 items)
- Naming conventions (7 items)
- Type safety (8 items)
- Error handling (6 items)
- Performance (8 items)
- Security (8 items)
- Memory management (5 items)
- Networking (5 items)
- Testing (5 items)
- Documentation (4 items)
- Maintainability (7 items)
- Forbidden patterns (22 items)

**Gate:**
- **Approved:** All items pass → proceed to testing
- **Approved with notes:** Minor issues → fix, then proceed
- **Request Changes:** Blocking issues → fix, re-review
- **Reject:** Fundamental violation → redesign required

---

## Step 7: Testing

**Who:** Claude Code
**Input:** Implementation + tests
**Output:** Test results

**Testing scope:**
1. Unit tests: every public function
2. Integration tests: EventBus wiring, service interactions
3. Persistence tests: save/load round-trip
4. Regression tests: per RegressionChecklist.md for affected systems
5. Performance tests: tick budget, memory, bandwidth

**Gate:**
- [ ] All unit tests pass
- [ ] All integration tests pass
- [ ] All persistence tests pass
- [ ] All relevant regression tests pass
- [ ] Performance within budget

---

## Step 8: Performance Review

**Who:** Gemini (if tick-frequency or network-facing code)
**Input:** Implementation + MicroProfiler data (if available)
**Output:** Performance analysis

**Gemini checks:**
- Tick budget compliance (< 4ms at 30 heroes)
- Memory allocation patterns (zero in tick path)
- Replication payload size (< 2 KB at 30 heroes)
- Scaling projection (10, 20, 30 players)

**Gate:**
- All performance budgets met → proceed
- Budget exceeded → optimize, re-test, re-review

**Skip condition:** Non-tick, non-network code (Config, Types, Data modules) skips this step.

---

## Step 9: Human Approval

**Who:** Human
**Input:** All review reports + test results + implementation
**Output:** Approve / Request Changes / Reject

**Human reviews:**
- AI review verdicts
- Any stop conditions that were triggered
- Any scope expansions flagged
- Any architecture concerns raised
- Any "tune" constants that need values

**Gate:** Explicit human "Approved" before merge.

---

## Step 10: Merge

**Who:** Claude Code (on human approval)
**Input:** Approved implementation
**Output:** Committed code

**Merge rules:**
- Single commit per feature
- Commit message: `[ServiceName] description`
- All files included (service + tests + doc updates)
- Code compiles and tests pass after merge

---

## Step 11: Documentation Update

**Who:** ChatGPT
**Input:** Merged implementation
**Output:** Updated documentation

**Documents to check:**
- [ ] `_docs/API/{Service}.md` — matches implementation
- [ ] `_docs/Data/{Types}.md` — matches Types.lua
- [ ] `_docs/API/EventBus.md` — all events documented
- [ ] `_docs/Data/Config.md` — all constants documented
- [ ] `_docs/Engineering/CodeGenerationGuide.md` — any new guidance

**Gate:** Documentation matches implementation exactly.

---

## Step 12: Release Gate

**Who:** Human + ChatGPT + Gemini
**Input:** Complete milestone implementation

**Milestone release checklist:**
- [ ] All features in milestone pass their Definition of Done
- [ ] All performance targets met
- [ ] All regression tests pass across all systems
- [ ] SecurityChecklist passed for all RemoteEvent handlers
- [ ] Profile size within budget
- [ ] No known architecture violations
- [ ] All documentation synced

**Gate:** Human signs off on milestone completion.

---

## Emergency Workflow: Hotfix

For critical bugs that need immediate fixing:

```
1. Claude Code → Reproduce + root-cause + fix + test (1 session)
2. ChatGPT → Quick compliance review (focus on security + architecture)
3. Human → Approve
4. Claude Code → Merge
5. ChatGPT → Update docs if needed
```

Skip: Gemini performance review, full regression suite (run later).
