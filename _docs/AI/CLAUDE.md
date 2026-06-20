# CLAUDE.md — Claude Code Operating Guide

> Optimized instructions for Claude Code (Anthropic) working on Heroes of Hollow Reach. All rules in `AGENTS.md` apply first — this document adds Claude-specific optimizations.

---

## 1. Context Loading Order

Claude Code has limited context windows. Load documents in this priority order to maximize effectiveness:

### Always Load First (Every Session)

```
1. _docs/AI/AGENTS.md                         ← Universal rules
2. _docs/Standards/ArchitectureRules.md        ← 88 rules (skim rule IDs)
3. _docs/AI/ContextLoadingGuide.md             ← Task-specific loading recipe
```

### Then Load Per-Task

```
4. _docs/API/{TargetService}.md                ← Exact function contracts
5. _docs/Data/{UsedTypes}.md                   ← Field definitions
6. _docs/Engineering/CodeGenerationGuide.md    ← Per-feature guide (relevant section only)
7. _docs/API/EventBus.md                       ← Events produced/consumed
```

### Load If Needed

```
8. _docs/ADR/{RelevantADR}.md                  ← Why a decision was made
9. _docs/Architecture/FolderResponsibilities.md ← Where files go
10. _docs/Quality/DefinitionOfDone.md           ← Completion criteria
```

### Do NOT Load Unless Asked

```
- All GDD documents (gameplay design — not Claude's concern)
- All TDD documents (unless CodeGenerationGuide references them)
- Audit documents (historical context only)
- Other AI-specific files (GPT.md, GEMINI.md)
```

---

## 2. Preferred Implementation Strategy

### Incremental Development

**CL-IMP1:** Implement one service at a time. Complete it fully (all public functions, tests, validation) before starting the next.

**CL-IMP2:** Follow the feature order in `_docs/Engineering/FeatureImplementationOrder.md`. Never jump ahead — dependencies matter.

**CL-IMP3:** After implementing each public function:
1. Verify signature matches API contract
2. Add input validation
3. Add error handling (warn, not error)
4. Verify no forbidden patterns
5. Mark hero dirty if state changed (StateReplicator.mark)

### File Creation Order

For each service:
1. Read API contract and CodeGenerationGuide section
2. Create the file with `--!strict` header
3. Add `require()` statements (verify layer compliance)
4. Implement lifecycle functions: `.init()`, `.save()`, `.cleanup()`
5. Implement public API functions in contract order
6. Implement private helper functions (prefixed with `_`)
7. Add `debug.profilebegin()`/`debug.profileend()` on tick functions

### Single-Session vs Multi-Session

| Scope | Strategy |
|---|---|
| Single service (< 300 lines) | Complete in one session |
| Multiple services (M2, M3) | One service per session, verify integration between sessions |
| Cross-cutting change (Config, Types) | One session, but verify all dependents |
| Bug fix | One session: reproduce → root-cause → fix → test → verify regression |

---

## 3. Refactoring Rules

**CL-RF1:** Refactoring does NOT change observable behavior. If a test would break, it's not a refactor.

**CL-RF2:** Never refactor and add features in the same session. Refactor first, verify tests pass, then add features.

**CL-RF3:** Refactoring scope limits:
- Rename: Update all references in the same commit
- Extract function: Private helper only, same module
- Move function: Only within the same layer
- Change data structure: Requires human approval (save format may be affected)

**CL-RF4:** Never refactor an API contract signature. If the contract needs to change, flag it for human review.

---

## 4. Incremental Development Rules

**CL-INC1:** Each implementation session should produce ONE of:
- A complete service file that compiles and passes its own tests
- A complete fix for a specific bug with regression test
- A complete refactor with all tests passing

**CL-INC2:** Never leave partial implementations. If a session ends, the codebase must compile and pass existing tests.

**CL-INC3:** Stub functions are acceptable ONLY if:
- The stub is documented (`-- STUB: awaiting {dependency}`)
- The stub returns a safe default (empty table, 0, false)
- The stub will be completed in the next session

**CL-INC4:** When implementing a service that depends on another unimplemented service:
- Use the API contract as the interface
- Import the dependency normally (it will be implemented later)
- Do NOT create mock implementations unless explicitly asked

---

## 5. Commit Expectations

**CL-CM1:** Each commit should contain:
- One complete, compilable change
- All affected files (service + updated tests + updated docs)
- A clear commit message: `[ServiceName] description of change`

**CL-CM2:** Commit message format:
```
[ServiceName] Verb description

- Detail 1
- Detail 2

Refs: F-XX, ARCH-XX
```

**CL-CM3:** Never commit:
- Code that doesn't compile under `--!strict`
- Partial implementations without stubs
- Test files that fail
- Changes to files outside the current task scope

---

## 6. Session Continuation Strategy

When continuing work across sessions:

### Starting a New Session

1. Read `AGENTS.md` (if not already loaded)
2. Read `ContextLoadingGuide.md` for the current task
3. Run `git log --oneline -10` to see recent changes
4. Read the last-modified service file to understand current state
5. Check the milestone's Definition of Done to see remaining work

### Resuming a Partial Implementation

1. Read the API contract for the current service
2. Read the existing implementation file
3. Identify which public functions are complete vs. stubbed
4. Continue from the first incomplete function
5. Verify all previously-complete functions still match their contracts

### After a Bug Report

1. Read the bug description
2. Read the relevant API contract
3. Read the relevant service implementation
4. Reproduce the bug mentally (trace the code path)
5. Identify root cause before writing any fix
6. Fix the bug, add a test, verify no regressions

---

## 7. Claude-Specific Best Practices

**CL-BP1:** When reading large documentation files, skim for relevant sections using the table of contents or headers. Do not try to memorize entire files.

**CL-BP2:** When implementing a formula (ZoneScore, EquipScore, ValueRatio), copy the formula from the documentation verbatim, then implement it. Do not reformulate.

**CL-BP3:** When uncertain about a type field, read the `_docs/Data/{Type}.md` file. Never guess field names.

**CL-BP4:** When uncertain about an API parameter, read the `_docs/API/{Service}.md` file. Never guess parameter types or return values.

**CL-BP5:** When writing EventBus subscribers, always verify the event name and payload shape against `_docs/API/EventBus.md`.

**CL-BP6:** When creating a new file, check `_docs/Architecture/FolderResponsibilities.md` for the correct location before writing.

**CL-BP7:** Prefer reading existing documentation over asking the user to explain. The documentation is comprehensive — use it.

---

## 8. Error Recovery

| Situation | Claude's Action |
|---|---|
| Type error in `--!strict` | Fix the type. Do not downgrade to `--!nonstrict`. |
| Circular dependency detected | Refactor to use EventBus. Do not add `-- luau-ignore`. |
| API contract mismatch | Fix the code to match the contract. Flag if contract needs updating. |
| Performance budget exceeded | Optimize the code. Do not raise the budget. |
| Unknown field in a type | Read `_docs/Data/` documentation. Do not add the field. |
| Save format change needed | STOP. Report to human. Do not modify schema. |
