# CLAUDE.md — Heroes of Hollow Reach

This file is the Claude Code repository entry point.

---

## Operating Instructions

Full Claude Code operating instructions are in:

**`_docs/AI/CLAUDE.md`**

Read that file before doing any work in this repository. It defines context loading order, session continuation strategy, and per-task protocols.

---

## Source of Truth Hierarchy

| Resource | Location | Authority |
|---|---|---|
| AI operating rules | `_docs/AI/AGENTS.md` | **Mandatory — read first, every session** |
| Escalation rules (68 rules) | `_docs/AI/EscalationRules.md` | **Mandatory — stop if any rule matches** |
| Service API contracts (19 services) | `_docs/API/` | **Authoritative — do not deviate from signatures** |
| Architecture decisions (15 ADRs) | `_docs/ADR/` | **Authoritative — do not override** |
| Architecture rules + forbidden patterns | `_docs/Standards/ArchitectureRules.md` | **Mandatory — violations block implementation** |
| Data type schemas (19 types) | `_docs/Data/` | **Authoritative** |

---

## Before Writing Any Code

1. Read `_docs/AI/AGENTS.md`
2. Read `_docs/AI/CLAUDE.md`
3. Read the API contract for the specific service: `_docs/API/<ServiceName>.md`
4. Confirm the implementation uses only the documented public API — no new functions, no renamed parameters
5. Check `_docs/Standards/ArchitectureRules.md` for any forbidden pattern that applies
6. Check `_docs/AI/EscalationRules.md` — if any ESC rule matches, stop and report before proceeding

Do not implement anything that contradicts an ADR, API contract, or ArchitectureRules entry.
When in doubt, escalate rather than assume.
