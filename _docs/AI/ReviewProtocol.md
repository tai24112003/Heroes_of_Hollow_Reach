# Review Protocol — Inter-AI Review System

> Defines how one AI reviews another AI's work. Ensures consistency, catches violations, and prevents single-point-of-failure AI errors.

---

## Core Principle

No AI's output is accepted without review by a different AI or human. The implementing AI NEVER approves its own work.

```
Implementation → Different AI Review → Human Approval → Merge
```

---

## 1. ChatGPT Reviews Claude Code

### When

After Claude produces any implementation file (service, module, fix, refactor).

### What ChatGPT Reviews

| Category | Items | Checklist Reference |
|---|---|---|
| Architecture compliance | Layer placement, dependency direction, no circular requires | CR-AR01 through CR-AR10 |
| API contract match | Function names, parameters, return types, side effects | CR-AP01 through CR-AP07 |
| Data ownership | Single writer, no cross-service mutation | CR-OW01 through CR-OW04 |
| Type safety | `--!strict`, typed signatures, no `any`, correct enums | CR-TP01 through CR-TP08 |
| Error handling | pcall on DataStore, warn() with prefix, no bare error() | CR-ER01 through CR-ER06 |
| Forbidden patterns | All 22 forbidden patterns | CR-FB01 through CR-FB22 |
| Security | Input validation, rate limiting, server authority | CR-SC01 through CR-SC08 |
| EventBus compliance | Event names, payload shapes, producer ownership | DOD-X3 |

### How ChatGPT Reviews

1. Load the implementation file
2. Load the matching API contract (`_docs/API/{Service}.md`)
3. Load `_docs/Standards/ArchitectureRules.md` (relevant sections)
4. Load `_docs/Quality/CodeReviewChecklist.md`
5. Check every public function against the contract
6. Check every `require()` against the layer hierarchy
7. Scan for all 22 forbidden patterns
8. Check EventBus events against the catalog
9. Check security (if RemoteEvent handlers present)

### Output Format

```
## Code Review: {ServiceName}.lua

### Findings

| # | File:Line | Finding | Rule | Severity | Fix |
|---|---|---|---|---|---|
| 1 | HeroService.lua:42 | ... | DEP-03 | Critical | ... |
| 2 | HeroService.lua:87 | ... | PERF-01 | High | ... |

### Summary
- Total findings: X
- Critical: X
- High: X
- Medium: X
- Low: X

### Verdict: [Approved / Approved with Notes / Request Changes / Reject]

### Blocking Issues (if any)
1. [issue]
2. [issue]
```

### Verdicts

| Verdict | Meaning | Action |
|---|---|---|
| **Approved** | All checks pass | Proceed to testing |
| **Approved with Notes** | Minor issues, non-blocking | Fix before next review |
| **Request Changes** | Blocking issues found | Fix and re-submit for review |
| **Reject** | Fundamental architecture violation | Requires redesign |

---

## 2. GPT Reviews ChatGPT (Self-Review Limitation)

ChatGPT cannot review its own documentation outputs. When ChatGPT produces documentation (API contracts, data schemas, prompts):

### Review Options

| Reviewer | What They Check |
|---|---|
| **Gemini** | Cross-document consistency, missing coverage, number alignment |
| **Claude Code** | Can the documentation be implemented as-written? Are signatures unambiguous? |
| **Human** | Correctness, completeness, scope alignment |

### Cross-Review Rule

**RP-CR1:** The AI that produced the output NEVER reviews it. A different AI or human must verify.

---

## 3. Gemini Challenges Assumptions

### When

At any point in the workflow, Gemini can be asked to challenge assumptions in:
- Implementation decisions
- Performance claims
- Architecture choices
- Risk assessments

### How Gemini Challenges

**GEM-CH1:** Gemini must ground every challenge in documentation or measurable data. "This feels wrong" is not a valid challenge.

**GEM-CH2:** Gemini challenge format:
```
ASSUMPTION: [what is being assumed]
SOURCE: [where the assumption comes from]
CHALLENGE: [why it might be wrong]
EVIDENCE: [documentation reference or analysis]
RISK IF WRONG: [what breaks]
RECOMMENDATION: [test, measure, or accept]
```

### What Gemini Challenges

| Assumption Category | Examples |
|---|---|
| Performance assumptions | "30 heroes in 4ms" — has this been measured? |
| Scaling assumptions | "20 players on one server" — at what hero count does this fail? |
| Data size assumptions | "Profile < 100 KB" — with max relationships and full event log? |
| Correctness assumptions | "ZoneScore always picks the right zone" — what about ties? Edge cases? |
| Security assumptions | "Rate limiting at 10/sec is sufficient" — what if exploiter uses multiple accounts? |

### Gemini Does NOT

- Override other AIs' work
- Approve or reject implementations
- Make architecture decisions
- Implement fixes for identified issues

Gemini identifies — human decides — Claude implements.

---

## 4. Human Approval Checkpoints

### Mandatory Human Approval Points

| # | Checkpoint | Trigger | What Human Reviews |
|---|---|---|---|
| HA-1 | **Feature merge** | Any implementation ready for merge | AI review verdicts, test results, code diff |
| HA-2 | **Architecture change** | Any proposal to modify architecture rules or ADRs | Full proposal with alternatives |
| HA-3 | **API contract change** | Any change to public function signatures | Impact analysis on dependents |
| HA-4 | **Schema change** | Any change to save format | Migration plan, backwards compatibility |
| HA-5 | **Economy change** | Any modification to gold/price/cost constants | Balance analysis |
| HA-6 | **Security decision** | Any change to trust boundaries or validation | Security analysis |
| HA-7 | **Scope expansion** | New RemoteEvent, new service, new type | Scope justification |
| HA-8 | **Milestone sign-off** | All milestone features complete | Full DoD verification |
| HA-9 | **Monetization change** | Any change to ProcessReceipt or GamePass logic | Revenue/legal review |
| HA-10 | **Disagreement between AIs** | Two AIs produce conflicting recommendations | Both analyses presented |

### Human Approval Format

```
## Human Review: {Feature/Change}

AI Reviews:
- ChatGPT: [Approved / Request Changes / Reject]
- Gemini: [Concerns / No concerns]
- Claude: [Self-review passed / Issues found]

Human Decision: [Approved / Changes Required / Rejected]
Notes: [any guidance for revision]
```

---

## 5. Disagreement Resolution

When two AIs disagree:

### Resolution Process

1. **Document both positions:** Each AI states its reasoning with documentation references
2. **Identify the root cause:** Is it ambiguous documentation? Different interpretation? Missing constraint?
3. **Escalate to human:** Present both positions with trade-offs
4. **Human decides:** The decision is documented for future reference
5. **Update documentation if needed:** If the disagreement revealed an ambiguity, resolve it

### Resolution Rules

**RP-DIS1:** No AI may override another AI's finding. Disagreements go to human.

**RP-DIS2:** Architecture rules trump AI preferences. If the rules are clear, follow them — no debate.

**RP-DIS3:** If the rules are ambiguous, the conservative interpretation applies until human clarifies.

**RP-DIS4:** Performance data trumps theoretical analysis. If Gemini says it should be fast but MicroProfiler shows it's slow, the measurement wins.

---

## 6. Review Scope by Change Type

| Change Type | ChatGPT Review | Gemini Review | Human Approval |
|---|---|---|---|
| New service implementation | Full CodeReviewChecklist | Performance analysis (if tick code) | Required |
| Bug fix (< 20 lines) | Focused review (affected rules only) | Skip | Required |
| Bug fix (> 20 lines) | Full CodeReviewChecklist | Skip (unless perf-related) | Required |
| Refactor (no behavior change) | Dependency + architecture check | Skip | Required |
| Config constant change | Skip | Skip | Required (balance decision) |
| Type/schema change | Full data compliance | Save format impact | Required |
| New EventBus event | EventBus compliance | Skip | Required (scope change) |
| Performance optimization | Architecture compliance | Full performance review | Required |
| Security hardening | Full SecurityChecklist | Skip | Required |
| Documentation update | Cross-reference check | Skip | Recommended |
