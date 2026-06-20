# Sprint 00 — Review

> **Final Sprint Decision:** APPROVED WITH CHANGES
> **Reviewed:** During Final Repository Audit (T00-002)

---

## Architecture Review

### Rules Verified

All 88 architecture rules checked against existing stubs and documentation. 15 ADRs confirmed Accepted and pre-sprint. 100% rule/ADR coverage confirmed.

### Issues Found

| ID | Severity | Rule | Description |
|---|---|---|---|
| V-ARCH-04 | Critical | ARCH-04 | `ServerConfig.luau` does not exist. Security-sensitive constants (`BUY_THRESHOLD`, `MIN_VALUE_RATIO`, rate-limit params) are in client-readable `Config.module.luau`. |
| V-NET-01 | Critical | NET-01 | `GetHeroCount` RemoteFunction exists in `RemoteHandler.server.luau`. RemoteFunctions are forbidden for gameplay. |
| V-ARCH-10 | High | ARCH-10 | `SpawnerService.module.luau` uses global hero arrays instead of `{ [Player]: ... }` keyed state. |
| V-DEP-03-V2 | High | DEP-03 | `SpawnerService` calls `GoalService.assignInitial()` directly. L4 must not call L5. |
| V-DEP-03-V1 | Medium | DEP-03 | `SpawnerService` calls `FameService.townFame()` directly. L4 must not call L5. |
| V-DEP-03-V3 | Medium | DEP-03 | `CombatService.hospitalize()` calls `MoodService.apply()` directly. Redundant — MoodService already subscribes to `HeroDefeated`. |
| V-DEP-07 | Medium | DEP-07 | ProfileStore is not declared in `wally.toml` or vendored. Fresh clone has no path to obtain the dependency. |

### Approved Changes

All Sprint 00 infrastructure files (T00-000) comply with all architecture rules. No violations introduced.

EventBus rewrite (T00-001) fully complies with `_docs/API/EventBus.md`. All EVT rules satisfied.

---

## Code Review

### T00-001: EventBus.module.luau

**Pass.** `--!strict` enforced. No `any` in public signatures. `fire(eventName: string, payload: table): ()` matches API contract exactly. `Connection` type exported and closure-based — no memory leak on disconnect. EVT-06 pcall pattern correct. EVT-07 `_depth` counter present and capped at 2. `[EventBus]` prefix on all warns. No undocumented functions.

### T00-000: Infrastructure Files

**Pass.** `.editorconfig`, `.stylua.toml`, `selene.toml`, `project_stds.toml` all present. `aftman.toml` declares tool versions. No gameplay code touched.

---

## Performance Notes

No performance targets apply to Sprint 00. Infrastructure and documentation only.

---

## Security Notes

**Critical gap:** `BUY_THRESHOLD` and `MIN_VALUE_RATIO` are exposed client-side in `Config.module.luau`. Clients who read these constants know the server's price validation thresholds, enabling informed duping exploits. Deferred to FIX-01.

`GetHeroCount` RemoteFunction allows clients to invoke server code synchronously, creating a potential denial-of-service vector if abused. Deferred to FIX-02.

---

## Regression Notes

No regression risk in Sprint 00. No gameplay systems existed before this sprint. EventBus had no callers at time of rewrite.

---

## Deferred Changes

The following issues are APPROVED for deferral into the Sprint 00 post-sprint fix queue. They are tracked as FIX-01 through FIX-07 in `Tasks.md`. No Sprint 01 task may begin until all seven are resolved.

| ID | Description | Deferred To |
|---|---|---|
| FIX-01 | Create ServerConfig.luau | Pre-Sprint 01 |
| FIX-02 | Replace GetHeroCount RemoteFunction | Pre-Sprint 01 |
| FIX-03 | Fix SpawnerService per-player state | Pre-Sprint 01 |
| FIX-04 | Fix DEP-03 V-2: GoalService call | Pre-Sprint 01 |
| FIX-05 | Fix DEP-03 V-3: MoodService call | Pre-Sprint 01 |
| FIX-06 | Fix DEP-03 V-1: FameService call | Pre-Sprint 01 |
| FIX-07 | Declare ProfileStore dependency | Pre-Sprint 01 |

Additionally deferred (no FIX ID required — documentation gaps only):

- 6 tune constants in Config.md have no defaults (`ARRIVAL_FAME_K` etc.) — set provisional values in FIX-01 alongside ServerConfig.luau
- PrestigeController and DebugController are in `StarterGui/` instead of `StarterPlayer/StarterPlayerScripts/Controllers/` (FOLD-01 violation) — acceptable for pre-M4, track in Sprint 02 or later
- 6 undocumented decisions (U-1 through U-6, from `_docs/ADR/CrossValidation.md`) — low priority, no sprint blocking

---

## Final Sprint Decision

**APPROVED WITH CHANGES**

Sprint 00 deliverables (infrastructure scaffolding and EventBus compliance) are complete and correct. The 7 mandatory fixes are known violations in pre-existing stubs — not regressions introduced by Sprint 00 work. They are tracked and gated before Sprint 01 may begin.

Sprint 01 is NOT authorized until all 7 FIX items are marked DONE in `Tasks.md`.
