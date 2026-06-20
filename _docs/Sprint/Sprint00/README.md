# Sprint 00 — Foundations

> **Status:** COMPLETE
> **Milestone:** M1 — Foundations
> **Stage:** Pre-implementation

---

## Sprint Goal

Establish the repository foundation: toolchain configuration, documentation infrastructure, quality standards, and EventBus. No gameplay. Zero existing files modified.

---

## Milestone

M1 — Foundations

**Reference:** `_docs/Engineering/MilestoneBreakdown.md § M1`

---

## Dependencies

None — this is the first sprint.

---

## Scope

**In scope:**
- Toolchain configuration files (aftman.toml, selene.toml, .stylua.toml, .editorconfig)
- Repository standards documentation (README.md, CLAUDE.md, .gitignore)
- Tests and scripts directory skeletons
- Repository migration plan
- EventBus rewrite to match API contract
- Final repository audit

**Out of scope:**
- All gameplay services
- Hero simulation
- Combat, economy, UI
- Any gameplay mechanics

---

## Deliverables

| Deliverable | Reference | Status |
|---|---|---|
| Root infrastructure files (README, CLAUDE, .gitignore, .editorconfig) | — | DONE |
| Toolchain config (aftman.toml, selene.toml, .stylua.toml, project_stds.toml) | `aftman.toml` | DONE |
| Test skeleton (`tests/` with 6 subdirs) | `tests/README.md` | DONE |
| Scripts skeleton (`scripts/` with 5 subdirs) | `scripts/README.md` | DONE |
| Repository migration plan | `_docs/Audit/RepositoryMigrationPlan.md` | DONE |
| EventBus API contract compliance | `_docs/API/EventBus.md` | DONE |
| Final repository audit (OPTION B) | — | DONE |

---

## Definition of Done Reference

`_docs/Quality/DefinitionOfDone.md § M1`

---

## Related Engineering Documents

- `_docs/Engineering/FeatureImplementationOrder.md` — F-01, F-05
- `_docs/API/EventBus.md` — EventBus contract and event catalog
- `_docs/ADR/ADR-004-EventBus-Decoupling.md` — EVT-01 through EVT-07
- `_docs/Standards/ArchitectureRules.md` — 88 rules, 22 forbidden patterns
- `_docs/Audit/RepositoryMigrationPlan.md` — 11 migration recommendations (HA-1 through HA-5)
- `_docs/Sprint/Sprint00/PR-001-TechStackProposal.md` — approved technology stack
- `_docs/AI/AGENTS.md` — AI operating rules for all sessions
