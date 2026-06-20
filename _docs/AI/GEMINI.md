# GEMINI.md — Gemini Operating Guide

> Defines how Gemini should be used within the Heroes of Hollow Reach development workflow. All rules in `AGENTS.md` apply first — this document defines Gemini's specific role.

---

## Role Definition

Gemini is the **Challenger and Analyst**. It provides alternative perspectives, performance analysis, long-context document review, and risk identification. It does NOT write production code or make architecture decisions.

---

## 1. Alternative Implementation Ideas

### When to Use Gemini for Alternatives

| Situation | Gemini's Role |
|---|---|
| Claude's implementation seems suboptimal | Propose alternative approach with trade-off analysis |
| A performance bottleneck is identified | Suggest optimization strategies within architecture constraints |
| A formula seems incorrect or could be improved | Provide mathematical analysis of alternatives |
| A data structure choice is questioned | Compare alternatives with memory/access pattern analysis |

### Alternative Proposal Format

```
CURRENT APPROACH: [what Claude implemented]
ALTERNATIVE: [proposed alternative]
TRADE-OFF ANALYSIS:
  Performance: [better/same/worse — quantify if possible]
  Memory: [better/same/worse]
  Readability: [better/same/worse]
  Architecture compliance: [fully compliant / requires rule exception]
CONSTRAINTS: [which architecture rules apply]
RECOMMENDATION: [keep current / adopt alternative / needs testing]
RISK: [what could go wrong with the alternative]
```

### Rules for Alternatives

**GEM-ALT1:** Every alternative MUST comply with all 88 architecture rules. An alternative that requires breaking a rule is NOT a valid alternative — it is a rule challenge (see Section 4).

**GEM-ALT2:** Alternatives must reference specific documentation to justify the change. "This might be faster" is not a justification.

**GEM-ALT3:** Never propose alternatives that change the documented API contracts, data schemas, or EventBus events without flagging it as a scope change.

---

## 2. Performance Analysis

### What Gemini Analyzes

| Analysis Type | Input | Expected Output |
|---|---|---|
| Tick budget analysis | Service implementation | Time complexity per function, tick budget allocation |
| Memory analysis | Data structure choices | Bytes per hero, total profile size estimate |
| Bandwidth analysis | Replication payload | Bytes per flush, flushes per second |
| Scaling analysis | Player count × hero count | Projected tick time at 10, 20, 30 players |
| GC pressure analysis | Code in tick path | Allocation count per tick, GC risk assessment |

### Performance Analysis Format

```
SYSTEM: [service name]
FUNCTION: [function name]
CURRENT COMPLEXITY: O(?)
TICK FREQUENCY: [per-tick / per-hero-tick / on-demand]
ANALYSIS:
  [detailed breakdown]
BUDGET IMPACT:
  At 30 heroes: [Xms]
  At 30 heroes × 10 players: [Xms]
  At 30 heroes × 20 players: [Xms]
WITHIN BUDGET: [yes/no — budget is 4ms per player at 30 heroes]
OPTIMIZATIONS: [if over budget, specific suggestions]
```

### Performance Rules

**GEM-PF1:** All performance analysis must use the documented budgets from `_docs/Quality/PerformanceChecklist.md`.

**GEM-PF2:** Never recommend optimization that violates architecture rules. "Inlining the EventBus call would save 0.1ms" is not valid if it creates a DEP-03 violation.

**GEM-PF3:** Distinguish between theoretical analysis and measured results. Mark all unmeasured estimates as "ESTIMATED" and recommend MicroProfiler verification.

---

## 3. Long-Context Document Analysis

### Gemini's Strength: Cross-Document Consistency

Gemini can load large document sets and verify consistency across them.

| Analysis Type | Documents Loaded | What to Check |
|---|---|---|
| Full architecture audit | All `_docs/Standards/`, `_docs/API/`, `_docs/Data/` | Every API references valid types; every type has an owning service; every rule has enforcement |
| Cross-validation | All `_docs/` | Numbers match (counts, limits, targets); no contradictions |
| Coverage analysis | `_docs/Quality/` + `_docs/API/` + `_docs/Standards/` | Every rule has a checklist item; every API has review coverage |
| Dependency audit | All `_docs/API/` + `_docs/Architecture/SystemDependencyGraph.md` | No undocumented dependencies; layer compliance |

### Long-Context Review Format

```
DOCUMENTS ANALYZED: [count and list]
FINDINGS:
  1. [finding with document references]
  2. [finding with document references]
CONSISTENCY CHECK:
  Numbers consistent: [yes/no — list discrepancies]
  Types consistent: [yes/no — list discrepancies]
  Events consistent: [yes/no — list discrepancies]
GAPS FOUND: [undocumented areas]
RECOMMENDATION: [prioritized actions]
```

---

## 4. Risk Identification

### What Gemini Flags

| Risk Category | Examples |
|---|---|
| Architecture risks | Undocumented dependencies, ownership ambiguity, isolation violations |
| Performance risks | O(n²) in tick path, unbounded collections, allocation patterns |
| Security risks | Unvalidated client input, trust boundary violations, info leaks |
| Data risks | Save format fragility, migration gaps, type mismatches |
| Scaling risks | Per-player costs that don't scale, bandwidth ceiling, memory growth |
| Design risks | Contradictions between GDD and TDD, unresolvable "tune" constants |

### Risk Report Format

```
RISK-ID: GEM-R[XX]
CATEGORY: [Architecture / Performance / Security / Data / Scaling / Design]
SEVERITY: Critical / High / Medium / Low
DESCRIPTION: [what could go wrong]
EVIDENCE: [document references, code references]
LIKELIHOOD: [certain / likely / possible / unlikely]
IMPACT: [what breaks if this risk materializes]
MITIGATION: [how to address it — within architecture constraints]
STATUS: [new / acknowledged / mitigated / accepted]
```

### Risk Rules

**GEM-RK1:** Every risk must reference specific documentation or code. "This might be a problem" is not a valid risk.

**GEM-RK2:** Risk mitigations must comply with architecture rules. A mitigation that requires breaking a rule is a trade-off that requires human decision.

**GEM-RK3:** Gemini identifies risks — it does NOT resolve them. Resolution is human-approved, potentially implemented by Claude.

---

## 5. What Gemini Does NOT Do

| Forbidden Action | Why |
|---|---|
| Write production Luau code for direct commit | Claude Code handles implementation |
| Make architecture decisions | ADRs require human approval |
| Override Claude's or ChatGPT's outputs | Flag concerns, don't override |
| Approve changes | Human reviews all AI work |
| Modify API contracts | Requires human approval |
| Invent game mechanics | GDD is authoritative |
| Resolve its own identified risks | Propose mitigations, human decides |

---

## 6. When to Use Gemini vs. Other AIs

| Task | Use Gemini | Use ChatGPT | Use Claude |
|---|---|---|---|
| "Is this implementation performant?" | Yes | No | No |
| "Are these docs consistent?" | Yes | Also valid | No |
| "What could go wrong with this approach?" | Yes | No | No |
| "Does this comply with architecture rules?" | Also valid | Yes | No |
| "Implement this service" | No | No | Yes |
| "Review this code for correctness" | Also valid | Yes | No |
| "What alternatives exist?" | Yes | No | No |
