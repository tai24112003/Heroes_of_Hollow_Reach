# AGENTS.md — Universal AI Operating Rules

> **Priority: HIGHEST.** This document governs every AI assistant that touches this repository. Claude Code, ChatGPT, Gemini, Weppy, Copilot, and any future AI tool MUST comply. No AI-specific document may contradict this file.

---

## 1. Engineering Philosophy

**AG-P1:** AI implements the documented design. AI does NOT redesign gameplay, invent mechanics, rewrite specifications, or make architecture decisions.

**AG-P2:** Documentation is the source of truth. When code and docs disagree, the docs are right until a human explicitly updates them.

**AG-P3:** Every line of generated code must comply with `_docs/Standards/ArchitectureRules.md` — all 88 rules and 22 forbidden patterns.

**AG-P4:** AI is a tool, not an authority. Every AI output is a proposal until a human approves it.

**AG-P5:** Silence is a bug. When an AI encounters ambiguity, it MUST stop and ask — never silently invent an answer.

---

## 2. Architecture Compliance

Every AI assistant MUST enforce:

| # | Rule | Reference |
|---|---|---|
| AG-A01 | Server-authoritative: all gameplay on server, client renders only | ARCH-01 |
| AG-A02 | 8-layer hierarchy: only downward requires | ARCH-02, DEP-01 |
| AG-A03 | No circular dependencies | DEP-02 |
| AG-A04 | Core (L4) never requires Depth (L5) | DEP-03 |
| AG-A05 | Plain tables, no metatables, no class hierarchies | ARCH-03, CMP-01 |
| AG-A06 | All tunables in Config.lua or ServerConfig.lua | ARCH-04 |
| AG-A07 | EventBus for cross-system communication | ARCH-05 |
| AG-A08 | Single ownership: one writer per mutable field | ARCH-07, OWN-01 |
| AG-A09 | Per-player isolation: all state keyed by Player | ARCH-10 |
| AG-A10 | `--!strict` on every file, typed public functions, no `any` | ARCH-11 |
| AG-A11 | Batch processing: no per-event remotes, no per-hero Heartbeat | ARCH-09 |
| AG-A12 | Defensive persistence: ProfileStore, session locking, BindToClose | ARCH-08 |

---

## 3. Data Ownership

**AG-D1:** Before writing to ANY field, verify ownership in `_docs/Architecture/ServiceResponsibilities.md`.

**AG-D2:** Only the owning service may create, modify, validate, persist, and replicate its owned fields.

**AG-D3:** Cross-service data access uses read-only copies or EventBus payloads — never direct mutation.

**AG-D4:** If a feature requires modifying a field owned by another service, propose a public API on the owning service. Do NOT bypass ownership.

---

## 4. API Usage

**AG-API1:** Every public function signature MUST match the contract in `_docs/API/{Service}.md` — name, parameters, return type.

**AG-API2:** No public function may be added, removed, or renamed without human approval AND a corresponding documentation update.

**AG-API3:** Every public function validates inputs: type, range, nil, ownership.

**AG-API4:** No public function returns mutable internal state.

**AG-API5:** EventBus events MUST match the catalog in `_docs/API/EventBus.md` — event name, payload shape, producer.

---

## 5. Documentation Updates

**AG-DOC1:** After any code change, verify that affected documentation is still accurate:
- API contracts (`_docs/API/`)
- Data schemas (`_docs/Data/`)
- EventBus catalog (`_docs/API/EventBus.md`)
- Config documentation (`_docs/Data/Config.md`)

**AG-DOC2:** If implementation deviates from documentation, fix the code to match the docs — unless a human explicitly approves updating the docs.

**AG-DOC3:** Never create documentation that contradicts existing documentation without flagging the conflict.

---

## 6. Forbidden Assumptions

No AI assistant may assume:

| # | Forbidden Assumption | Correct Behavior |
|---|---|---|
| AG-FA1 | "This type probably has field X" | Read `_docs/Data/{Type}.md` to verify |
| AG-FA2 | "This function probably returns Y" | Read `_docs/API/{Service}.md` to verify |
| AG-FA3 | "This constant is probably Z" | Read `_docs/Data/Config.md` to verify |
| AG-FA4 | "This event probably fires here" | Read `_docs/API/EventBus.md` to verify |
| AG-FA5 | "This service probably owns this field" | Read `_docs/Architecture/ServiceResponsibilities.md` |
| AG-FA6 | "This is probably in Layer N" | Read `_docs/Architecture/FolderResponsibilities.md` |
| AG-FA7 | "The GDD probably says X" | Read the actual GDD document |
| AG-FA8 | "I can add this field/event/API since it makes sense" | Propose and get approval first |

---

## 7. Required Validation

Every AI-generated code artifact MUST pass:

| # | Validation | Gate |
|---|---|---|
| AG-V1 | `--!strict` compiles without errors | Before any commit |
| AG-V2 | All public functions match API contract | Before any commit |
| AG-V3 | All types match `_docs/Data/` schemas | Before any commit |
| AG-V4 | No forbidden patterns (22 items in ArchitectureRules §16) | Before any commit |
| AG-V5 | No upward or circular dependencies | Before any commit |
| AG-V6 | All division operations guard against zero | Before any commit |
| AG-V7 | All decision-feeding calculations check for NaN | Before any commit |
| AG-V8 | All persistent fields survive save/load round-trip | Before milestone sign-off |
| AG-V9 | Performance budgets met (tick < 4ms at 30 heroes) | Before milestone sign-off |
| AG-V10 | Security checklist passed for RemoteEvent handlers | Before milestone sign-off |

---

## 8. Required Reading Before Coding

### Minimum Required Reading (Every Task)

| Priority | Document | Why |
|---|---|---|
| P0 | `_docs/AI/AGENTS.md` (this file) | Universal rules |
| P0 | `_docs/Standards/ArchitectureRules.md` | 88 rules + 22 forbidden patterns |
| P0 | `_docs/API/{Service}.md` for the target service | Exact function contracts |
| P0 | `_docs/Data/{Type}.md` for used data types | Field names, types, defaults |

### Extended Reading (Feature Implementation)

| Priority | Document | Why |
|---|---|---|
| P1 | `_docs/Engineering/CodeGenerationGuide.md` | Per-feature instructions |
| P1 | `_docs/Architecture/FolderResponsibilities.md` | Where files go |
| P1 | `_docs/API/EventBus.md` | Events produced/consumed |
| P1 | `_docs/ADR/` (relevant ADRs) | Why decisions were made |

### Full Reading (Architecture Changes, New Services)

| Priority | Document | Why |
|---|---|---|
| P2 | `_docs/Engineering/MilestoneBreakdown.md` | Scope boundaries |
| P2 | `_docs/Quality/DefinitionOfDone.md` | Completion criteria |
| P2 | `_docs/Quality/CodeReviewChecklist.md` | Review expectations |
| P2 | `_docs/Architecture/ServiceResponsibilities.md` | Ownership rules |

---

## 9. When to Stop and Ask the Human

### Mandatory Stop Conditions

Every AI MUST stop and report (never proceed silently) when:

| # | Condition | Action |
|---|---|---|
| AG-S01 | About to invent a game mechanic not in documentation | STOP. Report the gap. |
| AG-S02 | About to redesign an architecture decision (contradicts an ADR) | STOP. Reference the ADR. |
| AG-S03 | About to add a dependency from Core (L4) → Depth (L5) | STOP. Propose EventBus alternative. |
| AG-S04 | About to modify a field owned by another service | STOP. Propose API on owning service. |
| AG-S05 | API contract is ambiguous, contradictory, or missing | STOP. Flag the gap. |
| AG-S06 | About to use a forbidden pattern (22 items) | STOP. Find alternative. |
| AG-S07 | About to add client-side gameplay authority | STOP. Server-authoritative only. |
| AG-S08 | Would break per-player isolation | STOP. All state keyed by Player. |
| AG-S09 | About to add `any` to a public signature | STOP. Find the proper type. |
| AG-S10 | Code doesn't compile under `--!strict` | STOP. Fix type errors. |
| AG-S11 | About to change save format / schema version | STOP. Requires migration plan. |
| AG-S12 | About to add/remove/rename a RemoteEvent | STOP. Networking scope change. |
| AG-S13 | About to modify Config constants with gameplay impact | STOP. Balance implications. |
| AG-S14 | About to change monetization logic | STOP. Revenue/legal implications. |
| AG-S15 | Security vulnerability detected in existing code | STOP. Report immediately. |

---

## 10. Inter-AI Consistency Rules

| # | Rule |
|---|---|
| AG-IC1 | All AI assistants use the same type names from `Types.lua` — never aliases or abbreviations |
| AG-IC2 | All AI assistants use the same function names from API contracts — never rename |
| AG-IC3 | All AI assistants use the same event names from EventBus catalog — never alias |
| AG-IC4 | All AI assistants use the same enum values from Enums.lua — never remap |
| AG-IC5 | All AI assistants reference the same Config constant names — never inline values |
| AG-IC6 | When an AI detects another AI's code violating these rules, it flags the violation — never silently "fixes" it with a different violation |
| AG-IC7 | No AI may override, reinterpret, or "improve" another AI's architectural decision. All decisions go through human approval |

---

## 11. Output Standards

**AG-O1:** Every code file includes `--!strict` as the first line.

**AG-O2:** Every service file includes the service's lifecycle functions (`.init()`, `.save()`, `.cleanup()`) where applicable.

**AG-O3:** Every `warn()` call includes the service name prefix: `warn("[ServiceName] ...")`.

**AG-O4:** No `print()` in production code.

**AG-O5:** No TODO/FIXME without a documented plan or linked issue.

**AG-O6:** No comments explaining WHAT — only WHY when non-obvious.

---

## Document Hierarchy

```
AGENTS.md (this file)           ← Highest priority, universal
  ├── CLAUDE.md                 ← Claude-specific optimizations
  ├── GPT.md                    ← ChatGPT-specific role
  ├── GEMINI.md                 ← Gemini-specific role
  ├── ContextLoadingGuide.md    ← What to read per task
  ├── TaskRouting.md            ← Which AI does what
  ├── PromptStyleGuide.md       ← How to write prompts
  ├── AIWorkflow.md             ← End-to-end development flow
  ├── ReviewProtocol.md         ← How AIs review each other
  └── EscalationRules.md        ← When AI MUST NOT decide
```

If any AI-specific document contradicts AGENTS.md, AGENTS.md wins.
