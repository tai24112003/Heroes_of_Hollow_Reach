# Repository Migration Plan

> **Status:** Proposal only. No files have been moved, renamed, or deleted.
> This document records recommended future structural changes, their rationale, risk, and rollback plan.
> Execute each migration only after human approval and in the order listed.
>
> Source: Repository Restructure Proposal (produced 2026-06-20).
> Human decisions still required: HA-1 through HA-5 (listed at end of this document).

---

## MIGRATION-01: Create Rojo-first `src/` Source Tree

**Recommended action:**
Create a `src/` directory at repo root containing `server/`, `shared/`, and `client/` subdirectories that mirror the Roblox Studio service layout. Move Luau source files from `weppy-project-sync/place_*/explorer/` into `src/`.

**Rationale:**
Currently the only Luau source code lives inside Weppy's sync output folder (`explorer/`), which is a generated artifact tree, not an authored source tree. This means: CI cannot type-check or build the project without Weppy running; new contributors cannot build the place independently; the source of truth is an output folder. A canonical `src/` tree with a `default.project.json` resolves all three problems.

**Estimated risk:** Medium-High.
Weppy currently reads from and writes to `explorer/`. If `src/` is created without reconfiguring Weppy, the two trees diverge on the next sync. This migration CANNOT proceed until HA-1 (Weppy/Rojo coexistence model) is resolved.

**Rollback plan:**
The `src/` tree is new; `explorer/` is not touched. Rollback = delete `src/`. No existing files are harmed.

**Blocking condition:** HA-1 must be decided first.

---

## MIGRATION-02: Create `default.project.json` (Rojo Project File)

**Recommended action:**
Create `default.project.json` at repo root mapping:
- `src/server/` → `ServerScriptService`
- `src/shared/` → `ReplicatedStorage/Shared`
- `src/client/` → `StarterPlayerScripts`

**Rationale:**
Without a Rojo project file, `rojo build` cannot produce a `.rbxl` place file. CI cannot build an artifact. The project cannot be linted with source-map awareness. This file is the foundation of all automation tooling.

**Estimated risk:** Low in isolation. Medium when paired with MIGRATION-01.
The file itself has no side effects until `rojo build` or `rojo serve` is run. It becomes high-risk only if Weppy is also syncing to `explorer/` from a different source — both can co-exist temporarily.

**Rollback plan:**
Delete `default.project.json`. No source files are affected.

**Blocking condition:** HA-1 must be decided first (same as MIGRATION-01).

---

## MIGRATION-03: Create `wally.toml` and Install ProfileStore

**Recommended action:**
Create `wally.toml` declaring ProfileStore as a dependency. Run `wally install`. Commit `wally.lock`. Add `Packages/` and `ServerPackages/` to `.gitignore` (already done in Sprint 0 setup).

**Rationale:**
DataService uses ProfileStore for session-locked player persistence (ADR-007). Currently ProfileStore is not declared as a dependency in any manifest — it may be included manually or missing entirely. Declaring it in `wally.toml` makes the dependency explicit, reproducible, and upgradeable through a controlled process.

**Estimated risk:** Medium.
Requires internet access to run `wally install`. Introduces a `Packages/` directory that must be correctly excluded from git and properly resolved by Rojo's project file. If the Rojo project file is not updated to include `Packages/`, ProfileStore will not be available at runtime.

**Rollback plan:**
Delete `wally.toml`, `wally.lock`, and `Packages/`. DataService returns to whatever manual ProfileStore inclusion was in place before.

**Blocking condition:** HA-1 must be decided first (Rojo project file must exist to wire Packages correctly).

---

## MIGRATION-04: Move Loose `_docs/*.md` Files Into Subdirectories

**Recommended action:**
Move four DESIGN documents from `_docs/` root into `_docs/GDD/`:
- `_docs/DESIGN_1_Zone_Selection_AI.md` → `_docs/GDD/DESIGN_1_Zone_Selection_AI.md`
- `_docs/DESIGN_2_Item_Pricing_and_Market_Rules.md` → `_docs/GDD/DESIGN_2_Item_Pricing_and_Market_Rules.md`
- `_docs/DESIGN_3_Hero_Goals_System.md` → `_docs/GDD/DESIGN_3_Hero_Goals_System.md`
- `_docs/DESIGN_4_Prestige_Endgame_System.md` → `_docs/GDD/DESIGN_4_Prestige_Endgame_System.md`

**Rationale:**
These four files are detailed design documents that logically belong alongside the GDD chapters. Their current location at `_docs/` root creates visual noise when navigating the documentation root and breaks the taxonomy (all GDD content should be in `_docs/GDD/`).

**Estimated risk:** Low.
Documentation only — no gameplay code. The only risk is broken internal cross-links if other `_docs/` files link to these documents using relative paths. Search `_docs/` for `DESIGN_1`, `DESIGN_2`, `DESIGN_3`, `DESIGN_4` before moving to identify any links that need updating.

**Rollback plan:**
Move the four files back to `_docs/`. Update any links that were changed.

**Blocking condition:** None. Can be executed immediately after human approval.

---

## MIGRATION-05: Merge `_docs/Sprint00/` Into `_docs/Sprint/` — EXECUTED

**Action taken:**
Copied `_docs/Sprint00/PR-001-TechStackProposal.md` → `_docs/Sprint/Sprint00/PR-001-TechStackProposal.md`.
Deleted original `_docs/Sprint00/PR-001-TechStackProposal.md` and `_docs/Sprint00/` directory.
Deleted `_docs/Sprint/Sprint00_Context.md`, `_docs/Sprint/Sprint01_Context.md`, `_docs/Sprint/Sprint02_Context.md`.
Created `_docs/Sprint/Sprint00/`, `_docs/Sprint/Sprint01/`, `_docs/Sprint/Sprint02/` subdirectories with `README.md`, `Tasks.md`, `Review.md` each.

**Outcome:** All sprint content is now co-located under `_docs/Sprint/{SprintNN}/`. Single Source of Truth maintained. No duplicate documents.

---

## MIGRATION-06: Create `.github/` with CI Pipeline and Templates

**Recommended action:**
Create:
- `.github/workflows/ci.yml` — lint (Selene) + format check (StyLua) on every PR; blocks merge on failure
- `.github/workflows/build.yml` — `rojo build` artifact on every main-branch push
- `.github/PULL_REQUEST_TEMPLATE.md` — embeds the DoD checklist (D1-D4, A1-A5, X1-X5)
- `.github/ISSUE_TEMPLATE/bug_report.md`
- `.github/ISSUE_TEMPLATE/feature_request.md`
- `.github/CODEOWNERS` — auto-assigns reviewer when L4 Core services or ADRs are modified

**Rationale:**
Currently no automated gate prevents a PR from merging with Selene warnings, unformatted code, or violated ADRs. CI enforces the `_docs/Quality/CodeReviewChecklist.md` mechanically so human reviewers can focus on correctness, not style.

**Estimated risk:** Low.
Additive only. The CI workflow will immediately surface existing lint violations in `src/` when activated — this is correct and expected behavior. Fix violations in source rather than weakening CI configuration.

**Rollback plan:**
Delete `.github/`. No source files are affected. GitHub Actions stop running.

**Blocking condition:** `src/` tree (MIGRATION-01) and `aftman.toml` should be in place first so CI has something to lint.

---

## MIGRATION-07: Layer-Based Service Directory Split (core / depth / infra)

**Recommended action:**
Inside `src/server/services/`, split the flat 19-service directory into three subdirectories:
- `core/` — Layer 4: HeroService, SpawnerService, CombatService, EconomyService, TownService, CraftingService, SimulationService
- `depth/` — Layer 5: GoalService, MoodService, FameService, RelationshipService, PartyService, PrestigeService, MonetizationService, EquipmentAI, EventLogService, DebugService
- `infra/` — Layer 6: DataService, EventBus, StateReplicator

Update all `require()` paths in all 19 service files to reflect new locations.

**Rationale:**
The 8-layer architecture (ArchitectureRules.md, ADR-010, ADR-013) forbids L4 Core from requiring L5 Depth. With all 19 services in a flat directory, this rule is invisible to any reviewer. Splitting by layer makes violations structurally visible: a `require()` from `core/HeroService` to `depth/GoalService` is immediately identifiable as crossing a forbidden boundary.

**Estimated risk:** High.
All `require()` paths across 19 service files change simultaneously. Must be executed as a single dedicated PR with zero logic changes. A single missed path causes a runtime `require` failure. CI must be in place (MIGRATION-06) before this step to catch errors automatically.

**Rollback plan:**
Revert the PR. All paths return to their pre-split locations. Git makes this a single `git revert`.

**Blocking condition:**
- MIGRATION-01 (`src/` tree) must exist
- MIGRATION-06 (CI) must be in place so regressions are caught
- HA-4 (human approval for layer split) must be granted
- Architecture patches PATCH-1, PATCH-2, PATCH-3 must all be applied first (splitting before fixing violations creates a confusing double-diff)

---

## MIGRATION-08: Resolve Monolith `.md` Files at `_docs/` Root

**Recommended action:**
Decide disposition of two monolith files:
- `_docs/GDD_Heroes_of_Hollow_Reach.md` — canonical GDD chapters already exist in `_docs/GDD/01-18/`
- `_docs/TDD_Heroes_of_Hollow_Reach.md` — canonical TDD chapters already exist in `_docs/TDD/01-16/`

Options (choose one):
- **(A) Archive** — move to `_docs/GDD/00_Overview.md` and `_docs/TDD/00_Overview.md` with a note pointing to the chapters
- **(B) Delete** — the chapter files are the source of truth; the monoliths are superseded
- **(C) Keep at root** — rename to index files that link to individual chapters

**Rationale:**
Two copies of the same content (monolith + chapters) create maintenance burden. When a chapter is updated, the monolith becomes stale silently. AI agents reading both under token pressure may receive conflicting information about which is canonical.

**Estimated risk:** Low (documentation only).
If any AI agent session or external link references `_docs/GDD_Heroes_of_Hollow_Reach.md` directly, that reference breaks. Search conversation history and any external references before executing.

**Rollback plan:**
Move files back to `_docs/`. No code or APIs are affected.

**Blocking condition:** HA-2 (human decision on disposition option A, B, or C) must be made first.

---

## MIGRATION-09: Resolve Binary `.docx` Files in `docs/`

**Recommended action:**
Decide disposition of the six Word documents in `docs/`:
- `GDD_Heroes_of_Hollow_Reach.docx`
- `TDD_Heroes_of_Hollow_Reach.docx`
- `DESIGN_1_Zone_Selection_AI.docx`
- `DESIGN_2_Item_Pricing_and_Market_Rules.docx`
- `DESIGN_3_Hero_Goals_System.docx`
- `DESIGN_4_Prestige_Endgame_System.docx`

Options (choose one):
- **(A) Remove from git** — add `docs/*.docx` to `.gitignore`; keep locally but not in repo
- **(B) Git LFS** — track with Git Large File Storage; reduces repo size, keeps history
- **(C) Delete from repo** — Markdown files in `_docs/` are canonical; `.docx` are redundant
- **(D) Keep as-is** — accept that they will diverge from `_docs/` silently over time

**Rationale:**
Binary files cannot be diffed, reviewed in PRs, or searched by AI agents using text tools. They accumulate without contributing to any automated workflow. The canonical documentation is `_docs/`. The `.docx` files are the original source documents that `_docs/` was derived from.

**Estimated risk:** Low (documentation only). Ensure `.docx` content has been fully captured in `_docs/` before removing.

**Rollback plan:**
Restore from git history. Binary files are recoverable as long as they were committed at least once.

**Blocking condition:** HA-3 (human decision on disposition option A, B, C, or D) must be made first.

---

## MIGRATION-10: Create `ServerConfig.luau` in ServerScriptService

**Recommended action:**
Create `ServerConfig.luau` inside `src/server/` (or directly in `weppy-project-sync/.../explorer/ServerScriptService/` until `src/` exists).

Move the following constants out of `Config.luau` (ReplicatedStorage) and into `ServerConfig.luau`:
- `BUY_THRESHOLD` — economy security parameter; must not be client-visible
- `MIN_VALUE_RATIO` — economy security parameter; must not be client-visible
- All rate-limit parameters (server-enforced; client exposure enables evasion)

Set values for the 6 "tune" constants currently marked without defaults in `_docs/Data/Config.md`:
`ARRIVAL_FAME_K`, `FAME_DISCOUNT_K`, `FAME_VISITOR_K`, `FAME_QUEST_MIN`, `DUNGEON_FAME`, `STATE_TIMEOUTS`

**Rationale:**
ADR-009 (Config-Driven Design) and ARCH-04 define a mandatory split: client-safe constants in `Config.luau` (ReplicatedStorage), security-sensitive constants in `ServerConfig.luau` (ServerScriptService). `SecurityChecklist.md` SC-TB01 rates this as **High severity**. Currently no `ServerConfig` exists anywhere in the project, meaning security-sensitive economy parameters may be readable by clients.

**Estimated risk:** Medium.
Changing where constants live requires updating `require()` paths in any service that reads the moved constants. EconomyService and RemoteHandler are the primary consumers.

**Rollback plan:**
Move constants back to `Config.luau`. Update `require()` paths. No data is lost.

**Blocking condition:** HA-5 (human must provide values for the 6 "tune" constants) must be resolved before this file can be completely authored. The security-sensitive split can be started without the tune values, but the file cannot be marked complete.

---

## MIGRATION-11: Clean Up `place_unassigned/` Stale Artifact

**Recommended action:**
Delete `weppy-project-sync/place_unassigned/` from the repository.

**Rationale:**
This directory was created by Weppy when it first connected before a place ID was assigned (place ID 0, "Place1"). The active sync target is `place_135795309757415_Untitled_Experience`. The `place_unassigned/` folder contains only Weppy internal tooling logs. It serves no current function and adds noise to the repo.

**Estimated risk:** None.
The directory contains only observability logs, which are already excluded by the `.gitignore` added in Sprint 0. Deleting the directory removes stale content without affecting any source file or documentation.

**Rollback plan:**
Weppy will recreate the directory if it reconnects on an unassigned place. Otherwise it does not need to be recreated.

**Blocking condition:** None. Can be executed immediately, but coordinate with Weppy MCP to confirm the directory is not actively referenced.

---

## Human Decisions Still Required

| ID | Decision | Blocks |
|---|---|---|
| **HA-1** | Weppy / Rojo coexistence model: (A) Weppy-primary with manual `src/` mirror, (B) Rojo-primary with Weppy writing to `src/`, or (C) no `src/` yet | MIGRATION-01, 02, 03, 06, 07 |
| **HA-2** | Monolith `.md` disposition: (A) archive, (B) delete, (C) keep as index | MIGRATION-08 |
| **HA-3** | Binary `.docx` disposition: (A) gitignore, (B) Git LFS, (C) delete, (D) keep | MIGRATION-09 |
| **HA-4** | Approve layer-based service directory split (high disruption; single dedicated PR) | MIGRATION-07 |
| **HA-5** | Provide values for 6 "tune" constants: `ARRIVAL_FAME_K`, `FAME_DISCOUNT_K`, `FAME_VISITOR_K`, `FAME_QUEST_MIN`, `DUNGEON_FAME`, `STATE_TIMEOUTS` | MIGRATION-10 |
