# Sprint 00 — Task Board

> **Board Status:** COMPLETE — All sprint tasks done.
> Pre-Sprint 01 mandatory fixes (FIX-01 through FIX-07) are listed below and remain TODO.

---

## DONE

---

### T00-000 — Sprint 00 Infrastructure Setup

| Field | Value |
|---|---|
| **Priority** | Critical |
| **Status** | DONE |
| **Commit** | N/A (no git history initialised) |
| **Review** | APPROVED |

Created 22 infrastructure files with zero gameplay touched and zero existing files overwritten.

Files created: `README.md`, `CLAUDE.md`, `.gitignore`, `.editorconfig`, `.stylua.toml`, `aftman.toml`, `selene.toml`, `project_stds.toml`, `tests/README.md`, `tests/{unit,integration,performance,stress,fixtures,mock}/.gitkeep`, `scripts/README.md`, `scripts/{verify,build,lint,generate,bootstrap}/.gitkeep`, `_docs/Audit/RepositoryMigrationPlan.md`.

**Reference:** `_docs/Engineering/FeatureImplementationOrder.md § F-01`

---

### T00-001 — EventBus API Contract Compliance

| Field | Value |
|---|---|
| **Priority** | Critical |
| **Status** | DONE |
| **Commit** | N/A |
| **Review** | APPROVED |

Rewrote `EventBus.module.luau` from scratch to exactly match `_docs/API/EventBus.md`. Only `EventBus.module.luau` was modified.

Violations fixed:
- `fire()` changed from variadic `(...: any)` to `(eventName: string, payload: table)`
- Added `Connection` export type with closure-based `:Disconnect()`
- Added `off(connection)` function
- EVT-06: every subscriber wrapped in `pcall`
- EVT-07: `_depth` counter with cap at 2; drops and warns on overflow
- Added `[EventBus]` prefix on all `warn()` calls
- Added warn when no listeners are registered (possible wiring bug)
- Removed undocumented `clear()` function
- Removed table allocation in dispatch path

**Reference:** `_docs/API/EventBus.md`, `_docs/ADR/ADR-004-EventBus-Decoupling.md`

---

### T00-002 — Final Repository Audit

| Field | Value |
|---|---|
| **Priority** | High |
| **Status** | DONE |
| **Commit** | N/A |
| **Review** | See `Review.md` |

Read all 14 documentation directories. Cross-checked 88 architecture rules, 15 ADRs, 19 API contracts, 6 quality checklists.

Scores:
- Documentation Quality: 88/100
- Architecture Quality: 72/100
- AI Workflow Readiness: 94/100
- Maintainability Posture: 65/100
- Technical Debt Level: 66/100
- Composite: 77/100

Verdict: OPTION B — NOT ready. 7 mandatory fixes required before Sprint 01.

---

## TODO — Pre-Sprint 01 Mandatory Fixes

These fix active architecture violations in existing service stubs. All must be DONE before any Sprint 01 task begins.

**Reference:** Final Repository Audit (T00-002) OPTION B verdict, `_docs/API/CrossValidation.md`

---

### FIX-01 — Create ServerConfig.luau

| Field | Value |
|---|---|
| **Priority** | Critical |
| **Status** | TODO |

Create `ServerScriptService/ServerConfig.luau`. Move `BUY_THRESHOLD`, `MIN_VALUE_RATIO`, and rate-limit parameters out of `Config.module.luau`. Set provisional defaults for the 6 tune constants (`ARRIVAL_FAME_K`, `FAME_DISCOUNT_K`, `FAME_VISITOR_K`, `FAME_QUEST_MIN`, `DUNGEON_FAME`, `STATE_TIMEOUTS`). Mark tune values with `-- PROVISIONAL: requires playtesting`.

**Reference:** `_docs/Standards/ArchitectureRules.md` ARCH-04, `_docs/ADR/ADR-009-Config-Driven-Design.md`, `_docs/Quality/SecurityChecklist.md` SC-TB01

---

### FIX-02 — Replace GetHeroCount RemoteFunction

| Field | Value |
|---|---|
| **Priority** | Critical |
| **Status** | TODO |

Remove `GetHeroCount` RemoteFunction from `RemoteHandler.server.luau`. Server must push hero count to the client via a `RemoteEvent` (push model). Client never pulls synchronously from the server.

**Reference:** `_docs/Standards/ArchitectureRules.md` NET-01, F-20, `_docs/ADR/ADR-014-RemoteEvent-Only-Networking.md`

---

### FIX-03 — Fix SpawnerService Per-Player State

| Field | Value |
|---|---|
| **Priority** | High |
| **Status** | TODO |

Replace global hero arrays in `SpawnerService.module.luau` with `{ [Player]: ... }` keyed tables. No mutable state may be shared across players at service scope.

**Reference:** `_docs/Standards/ArchitectureRules.md` ARCH-10, SVC-03, `_docs/ADR/ADR-011-Per-Player-Isolation.md`

---

### FIX-04 — Fix DEP-03 V-2: SpawnerService → GoalService

| Field | Value |
|---|---|
| **Priority** | High |
| **Status** | TODO |

Remove `GoalService.assignInitial()` direct call from SpawnerService. GoalService must subscribe to `HeroArrived` event and call `assignInitial` internally. SpawnerService already fires `HeroArrived` — zero changes to SpawnerService after this fix.

**Reference:** `_docs/Standards/ArchitectureRules.md` DEP-03, `_docs/API/CrossValidation.md` V-2

---

### FIX-05 — Fix DEP-03 V-3: CombatService → MoodService

| Field | Value |
|---|---|
| **Priority** | Medium |
| **Status** | TODO |

Remove `MoodService.apply()` direct call from `CombatService.hospitalize()`. MoodService already subscribes to `HeroDefeated` — the direct call is redundant and violates DEP-03. Deleting one line resolves it.

**Reference:** `_docs/Standards/ArchitectureRules.md` DEP-03, `_docs/API/CrossValidation.md` V-3

---

### FIX-06 — Fix DEP-03 V-1: SpawnerService → FameService

| Field | Value |
|---|---|
| **Priority** | Medium |
| **Status** | TODO |

Replace `FameService.townFame()` direct call in SpawnerService with a callback injected during `init`: `SpawnerService.init(player, getFameFn)`. SpawnerService stores and calls the callback. No module-level require of FameService.

**Reference:** `_docs/Standards/ArchitectureRules.md` DEP-03, `_docs/API/CrossValidation.md` V-1

---

### FIX-07 — Declare ProfileStore Dependency

| Field | Value |
|---|---|
| **Priority** | Medium |
| **Status** | TODO |

Create `wally.toml` at repo root declaring ProfileStore as a server dependency. Alternatively, vendor `ProfileStore.lua` directly into `ServerScriptService/Packages/ProfileStore.lua` and document this as a manual vendor. A fresh repo clone must be able to obtain all dependencies without manual steps.

**Reference:** `_docs/ADR/ADR-007-Defensive-Persistence.md`, `_docs/Standards/ArchitectureRules.md` DEP-07, `_docs/Audit/RepositoryMigrationPlan.md` MIGRATION-03
