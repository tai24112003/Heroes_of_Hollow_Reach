# Prompt Style Guide

> Standard format for all prompts sent to AI assistants in this project. Consistent prompts produce consistent outputs.

---

## 1. Prompt Structure

Every implementation prompt MUST follow this structure:

```
# TASK — [Short Title]

## Role
You are [role description]. You are implementing [feature/fix/review].

## Context
[1-3 sentences of what exists and what is needed]

## Required Reading
Load these documents BEFORE starting:
- [exact file paths]

## Specification
[Exact function signatures, data types, expected behavior]

## Constraints
- [Architecture rules that apply]
- [Forbidden patterns that apply]
- [Performance budgets that apply]

## Expected Output
- [What the AI should produce]

## Stop Conditions
STOP IF:
- [conditions where AI must halt and report]

## Return Summary
When complete, output:
- [what to report back]
```

---

## 2. Constraint Format

Constraints must be specific and verifiable:

**Good constraints:**
```
- All public functions must match _docs/API/HeroService.md signatures
- No table allocations in tick() — PERF-01
- Hero state transitions must use transition() — never direct assignment
- ZoneScore formula: RewardValue × PersonalityBias × MoodFactor × Confidence − DangerPenalty
```

**Bad constraints:**
```
- Follow best practices
- Write clean code
- Be performant
- Handle errors properly
```

---

## 3. Expected Output Format

### For Implementation Tasks

```
## Expected Output
1. Complete `{ServiceName}.lua` file:
   - `--!strict` header
   - All public functions from API contract
   - Input validation on all public functions
   - warn() on all error paths
   - debug.profilebegin/end on tick functions
2. Test verification:
   - All public functions tested
   - Invalid input rejection tested
   - EventBus payloads verified
3. Documentation updates:
   - Any deviations from API contract flagged
```

### For Review Tasks

```
## Expected Output
Per finding:
- FILE: [path]
- LINE: [number]
- FINDING: [description]
- RULE: [rule ID]
- SEVERITY: Critical / High / Medium / Low
- FIX: [specific recommendation]

Summary:
- Total findings: [count]
- Critical: [count]
- Verdict: Approved / Request Changes / Reject
```

### For Design Tasks

```
## Expected Output
1. Proposed design document
2. Architecture rule compliance check
3. Impact analysis (affected services, data types, events)
4. Risk assessment
5. Open questions for human review
```

---

## 4. Return Summary Format

Every prompt that expects a deliverable MUST include a return summary section:

```
## RETURN TO CHATGPT

Output:
- Feature: [name]
- Status: [Complete / Partial / Blocked]
- Files created/modified: [list]
- API compliance: [% of functions matching contract]
- Architecture violations: [count + details]
- Tests: [pass/fail counts]
- Performance: [within budget? measurements]
- Open issues: [list]
- Stop conditions triggered: [list]
```

---

## 5. Cross-Validation Format

For documentation and architecture tasks, include a cross-validation requirement:

```
## Cross Validation

Verify:
- [ ] All types referenced exist in _docs/Data/
- [ ] All functions referenced exist in _docs/API/
- [ ] All rules referenced exist in _docs/Standards/ArchitectureRules.md
- [ ] All events referenced exist in _docs/API/EventBus.md
- [ ] All constants referenced exist in _docs/Data/Config.md
- [ ] Numbers are consistent with existing documentation
```

---

## 6. Prompt Templates

### Template: Implement Service

```
# TASK — Implement {ServiceName}

## Role
You are a Luau developer implementing {ServiceName} for Heroes of Hollow Reach.

## Context
{ServiceName} is a Layer {N} {Core/Depth/Infrastructure} service.
It {one-sentence purpose}.
Milestone: M{N}. Feature ref: F-{XX}.

## Required Reading
- _docs/AI/AGENTS.md
- _docs/API/{ServiceName}.md
- _docs/Data/{UsedTypes}.md
- _docs/Engineering/CodeGenerationGuide.md § F-{XX}
- _docs/API/EventBus.md
- _docs/Data/Config.md (relevant constants only)

## Specification
Public functions (from API contract):
1. {function1}(params): returnType
2. {function2}(params): returnType
...

Events produced: {list}
Events consumed: {list}

## Constraints
- --!strict mandatory
- Layer {N}: may require layers 0–{N-1} only
- No forbidden patterns (see ArchitectureRules §16)
- Tick functions: < {X}ms budget, zero allocations
- {Service-specific constraints}

## Expected Output
1. Complete {ServiceName}.lua
2. All public functions from API contract
3. Tests verifying positive paths and invalid inputs

## Stop Conditions
STOP IF:
- API contract ambiguous or missing → ask
- Need to modify another service's data → propose API
- Need upward dependency → propose EventBus
- Need new type/event/constant → propose addition

## RETURN TO CHATGPT
- Lines of code
- Functions implemented vs contract
- Events wired
- Architecture violations found: 0 expected
- Performance: within budget
```

### Template: Fix Bug

```
# TASK — Fix {Bug Description}

## Role
You are debugging {ServiceName} for Heroes of Hollow Reach.

## Context
Bug: {description}
Expected behavior: {what should happen}
Actual behavior: {what happens instead}

## Required Reading
- _docs/API/{ServiceName}.md
- _docs/Data/{RelevantTypes}.md
- _docs/Quality/RegressionChecklist.md § {section}

## Specification
The fix must:
1. Address root cause, not symptoms
2. Add a regression test that fails without the fix
3. Pass all existing tests
4. Not change API contracts

## Constraints
- Fix scope: ONLY the bug. No refactoring.
- No new forbidden patterns introduced
- Performance budget maintained

## Stop Conditions
STOP IF:
- Bug is in a design flaw, not implementation → escalate
- Fix requires API contract change → escalate
- Fix requires schema change → escalate

## RETURN TO CHATGPT
- Root cause
- Fix description
- Files modified
- Regression test added
- Existing tests still pass
```

### Template: Review Code

```
# TASK — Review {ServiceName} Implementation

## Role
You are reviewing {ServiceName} for architecture compliance.

## Required Reading
- _docs/Standards/ArchitectureRules.md
- _docs/API/{ServiceName}.md
- _docs/Quality/CodeReviewChecklist.md
- _docs/Quality/SecurityChecklist.md (if RemoteEvent handlers)

## Review Against
1. All 88 architecture rules
2. All 22 forbidden patterns
3. API contract compliance
4. Data ownership rules
5. EventBus compliance
6. Performance patterns (if tick-frequency code)
7. Security (if network-facing)

## Expected Output
Per finding: FILE, LINE, FINDING, RULE, SEVERITY, FIX
Summary: Total findings, Critical count, Verdict

## RETURN TO CHATGPT
- Verdict: Approved / Request Changes / Reject
- Critical findings: [count]
- High findings: [count]
- Blocking issues: [list]
```

---

## 7. Anti-Patterns

### Never Include in Prompts

| Anti-Pattern | Why |
|---|---|
| "Use your best judgment" | AI will invent — always specify the documented answer |
| "Improve the design" | AI will redesign — only implement documented designs |
| "Add any missing features" | AI will invent mechanics — AG-S01 violation |
| "Make it production-ready" | Vague — use specific quality gates instead |
| "Follow industry best practices" | This project has documented practices — use those |
| "Write comprehensive tests" | Specify exactly which tests — "every public function has a positive path test" |
| "Handle all edge cases" | Specify which edges — "zero, max, empty, nil, NaN" |
