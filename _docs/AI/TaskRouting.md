# Task Routing — Decision Matrix

> For every engineering task, this document specifies the best AI, required documents, expected outputs, and required review.

---

## How to Use This Matrix

1. Identify the task type from the table below.
2. Assign to the recommended AI.
3. Provide the listed required documents.
4. Expect the listed outputs.
5. Route to the listed reviewer before accepting.

---

## Implementation Tasks

| Task | Best AI | Required Documents | Expected Output | Reviewer |
|---|---|---|---|---|
| Implement M1 service (Types, Config, Data, EventBus, DataService) | **Claude Code** | AGENTS.md, API contract, Data schemas, CodeGenGuide § F-02–F-07 | Compilable `.lua` file with all public functions, tests | ChatGPT (architecture compliance) |
| Implement M2 core service (Hero, Combat, Economy, Sim, etc.) | **Claude Code** | AGENTS.md, API contract, Data schemas, CodeGenGuide § F-08–F-15, EventBus.md | Compilable `.lua` file matching API contract, tests | ChatGPT (compliance) + Gemini (performance) |
| Implement M3 depth service (Mood, Relationship, Goal, Fame, EventLog) | **Claude Code** | AGENTS.md, API contract, EventBus.md, CodeGenGuide § Depth, ADR-013 | Compilable `.lua` subscribing to EventBus, tests | ChatGPT (compliance) |
| Implement M4 advanced service (Crafting, Party, Prestige, Monetization) | **Claude Code** | AGENTS.md, API contract, Data schemas, CodeGenGuide § F-21–F-24 | Compilable `.lua` file, tests | ChatGPT (compliance) + Human (monetization) |
| Implement M5 client UI | **Claude Code** + **Weppy** | AGENTS.md, Networking.md, StateReplicator API, ADR-014 | Client scripts, UI layouts | Human (UX review) |
| Implement M6 polish (validation, rate limiting, profiling) | **Claude Code** | AGENTS.md, SecurityChecklist.md, PerformanceChecklist.md | Hardened handlers, MicroProfiler labels | ChatGPT (security) + Gemini (performance) |

---

## Review Tasks

| Task | Best AI | Required Documents | Expected Output | Reviewer |
|---|---|---|---|---|
| Architecture compliance review | **ChatGPT** | ArchitectureRules.md, API contracts, ServiceResponsibilities.md | Finding report (rule violations, severity, fixes) | Human (final approval) |
| Performance review | **Gemini** | PerformanceChecklist.md, SimulationLoop.md, ADR-005, ADR-008 | Performance analysis (tick budget, memory, bandwidth) | Human (budget approval) |
| Security review | **ChatGPT** | SecurityChecklist.md, Networking.md, ADR-001, ADR-014 | Security finding report (exploits, mitigations) | Human (security approval) |
| Cross-document consistency check | **Gemini** | All `_docs/` documents | Consistency report (number mismatches, contradictions) | Human (reconciliation) |
| Code review (Claude's output) | **ChatGPT** | CodeReviewChecklist.md, API contract, ArchitectureRules.md | Review verdict (Approved / Request Changes / Reject) | Human (merge approval) |
| Code review (alternative analysis) | **Gemini** | Implementation file, API contract, PerformanceChecklist.md | Alternative proposals with trade-off analysis | Human (decision) |

---

## Design Tasks

| Task | Best AI | Required Documents | Expected Output | Reviewer |
|---|---|---|---|---|
| New API contract design | **ChatGPT** | ArchitectureRules.md, ServiceResponsibilities.md, existing API contracts | Draft API contract document | Human + Gemini (risk analysis) |
| Data schema design | **ChatGPT** | DataDictionary.md, existing Data schemas, SaveProfile.md | Draft data type document | Human + Gemini (save format impact) |
| Architecture decision proposal | **ChatGPT** | All ADRs, ArchitectureRules.md | Draft ADR document | Human + Gemini (alternative analysis) |
| Prompt engineering for Claude | **ChatGPT** | PromptStyleGuide.md, ContextLoadingGuide.md, CodeGenGuide | Structured implementation prompt | Human (scope approval) |
| Risk assessment | **Gemini** | All architecture + quality docs | Risk report (category, severity, mitigation) | Human (acceptance) |
| Performance optimization plan | **Gemini** | PerformanceChecklist.md, current implementation | Optimization proposal with measurements | Human + Claude (implementation) |

---

## Documentation Tasks

| Task | Best AI | Required Documents | Expected Output | Reviewer |
|---|---|---|---|---|
| Update API contract after implementation | **ChatGPT** | Current API doc, implementation file | Updated API contract | Human (accuracy) |
| Update Data schema after type change | **ChatGPT** | Current Data doc, Types.lua | Updated data type document | Human (accuracy) |
| Cross-validation report | **Gemini** | All documents in scope | Consistency findings + coverage matrix | Human (reconciliation) |
| Generate test plan | **ChatGPT** | API contract, RegressionChecklist.md, DefinitionOfDone.md | Test scenarios per public function | Human (completeness) |
| Post-mortem analysis | **Gemini** | Bug report, implementation, architecture docs | Root-cause analysis, prevention recommendations | Human (action items) |

---

## Bug Fix Tasks

| Task | Best AI | Required Documents | Expected Output | Reviewer |
|---|---|---|---|---|
| Fix implementation bug | **Claude Code** | API contract, Data schemas, RegressionChecklist § relevant | Fix + regression test | ChatGPT (compliance) |
| Diagnose performance issue | **Gemini** | PerformanceChecklist.md, implementation, MicroProfiler data | Root cause + optimization proposal | Claude (implementation) |
| Diagnose save/load bug | **Claude Code** | DataService API, SaveProfile.md, ADR-007 | Fix + round-trip test | ChatGPT (persistence compliance) |
| Diagnose networking issue | **Claude Code** | StateReplicator API, Networking.md, ADR-008 | Fix + bandwidth verification | Gemini (performance) |

---

## Escalation Tasks (Human Required)

| Task | AI Preparation | Human Decision | Why Human |
|---|---|---|---|
| Architecture change | Gemini: risk analysis, ChatGPT: impact assessment | Approve / reject / modify | ADR-level decisions |
| Economy rebalancing | Gemini: analysis, ChatGPT: impact review | Set new constant values | Balance is game design |
| Schema version change | Claude: migration code draft, ChatGPT: review | Approve migration plan | Save format is irreversible |
| API breaking change | ChatGPT: impact analysis, affected services | Approve new contract | Cross-system impact |
| Security policy change | ChatGPT: security analysis | Approve new policy | Trust boundary decisions |
| New RemoteEvent | ChatGPT: networking impact, Gemini: bandwidth analysis | Approve addition | Networking scope change |
| Monetization logic | Claude: implementation draft, ChatGPT: review | Approve behavior | Revenue/legal implications |

---

## Multi-AI Workflow Patterns

### Pattern A: Standard Feature Implementation

```
1. ChatGPT → Generate structured prompt (PromptStyleGuide)
2. Claude Code → Implement feature
3. ChatGPT → Architecture compliance review
4. Gemini → Performance review (if tick-frequency code)
5. Human → Final approval
```

### Pattern B: Bug Fix

```
1. Claude Code → Reproduce + root-cause + fix + test
2. ChatGPT → Code review
3. Human → Approve merge
```

### Pattern C: Architecture Question

```
1. ChatGPT → Architecture analysis against rules + ADRs
2. Gemini → Alternative analysis + risk assessment
3. Human → Decision
```

### Pattern D: Performance Optimization

```
1. Gemini → Performance analysis + optimization proposals
2. Human → Select approach
3. Claude Code → Implement optimization
4. Gemini → Verify optimization against budgets
5. Human → Approve merge
```
