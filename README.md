# Heroes of Hollow Reach

A Roblox idle management game. Players manage a town of autonomous heroes who explore, fight, craft, shop, and form relationships — without direct player control.

---

## Repository Layout

```
NewGame/
├── _docs/                  All project documentation (Markdown, authoritative)
├── docs/                   Legacy Word documents (non-authoritative; see _docs/)
├── tests/                  Test infrastructure (skeleton; tests not yet authored)
├── scripts/                Developer automation (skeleton)
└── weppy-project-sync/     Live Roblox Studio sync output via Weppy MCP
```

Source code currently lives in `weppy-project-sync/place_*/explorer/` via Weppy MCP.
A Rojo-first `src/` layout is planned pending a toolchain decision. See `_docs/Audit/RepositoryMigrationPlan.md`.

---

## Documentation Entry Points

| Need | File |
|---|---|
| Game design overview | `_docs/GDD/01_GameVision.md` |
| Technical architecture | `_docs/TDD/01_ProjectArchitecture.md` |
| Architecture rules (mandatory) | `_docs/Standards/ArchitectureRules.md` |
| Architecture decisions | `_docs/ADR/ADR-Index.md` |
| Service API contracts | `_docs/API/` — one file per service (19 total) |
| Data type schemas | `_docs/Data/` — one file per type (19 types + 14 enums) |
| AI agent operating guide | `_docs/AI/AGENTS.md` |
| Escalation rules | `_docs/AI/EscalationRules.md` |
| Sprint context | `_docs/Sprint/` |
| Audit and health reports | `_docs/Audit/` |

---

## AI Workflow Overview

Three AI agents collaborate under human review:

| Agent | Role | Operating Guide |
|---|---|---|
| Claude Code | Implements code | `_docs/AI/CLAUDE.md` |
| ChatGPT | Reviews implementations | `_docs/AI/GPT.md` |
| Gemini | Challenges assumptions | `_docs/AI/GEMINI.md` |

All contributors — human and AI — must read `_docs/AI/AGENTS.md` before any task.
Human approval is required at 10 checkpoint types (HA-1 through HA-10). See `_docs/AI/ReviewProtocol.md`.

---

## Development Workflow

1. Read `_docs/AI/AGENTS.md` — universal rules for all contributors
2. Read the API contract for the service you are modifying (`_docs/API/<ServiceName>.md`)
3. Verify no forbidden pattern from `_docs/Standards/ArchitectureRules.md` applies
4. Check `_docs/AI/EscalationRules.md` — if any rule matches your change, stop and escalate
5. Implement against the contract; do not extend or deviate from the documented API
6. Run `scripts/verify/` before committing (once implemented)

---

## Toolchain

Managed via Aftman (`aftman.toml`). Install all tools with: `aftman install`

| Tool | Purpose |
|---|---|
| Rojo | Syncs `src/` to Roblox Studio |
| Wally | Package manager (ProfileStore dependency) |
| Selene | Luau linter |
| StyLua | Luau code formatter |
| Lune | Luau runtime for unit tests and automation scripts |

---

## Quick Start

```sh
# Install toolchain (requires Aftman)
aftman install

# Install packages (once wally.toml is populated)
wally install

# Lint source
selene src/

# Check formatting
stylua --check src/

# Build place (once default.project.json is created)
rojo build default.project.json --output build/place.rbxl
```

Live editing is done through Weppy MCP connected to Roblox Studio.

---

## Contribution Philosophy

- **Documentation first.** Every public API has a contract in `_docs/API/` before implementation begins.
- **Server authority.** All gameplay state is computed server-side. Clients display only. (ADR-001)
- **Per-player isolation.** All mutable state is keyed by `Player`. No global arrays. (ADR-011)
- **No RemoteFunctions for gameplay.** RemoteEvents only — server thread blocking is a DoS vector. (ADR-014)
- **Strict typing.** Every file begins with `--!strict`. No `any` in public signatures. (ADR-015)
- **EventBus decoupling.** Layer 4 Core fires events. Layer 5 Depth subscribes. L4 never requires L5. (ADR-004, ADR-010)
- **Plain tables over OOP.** Data is plain tables, not metatabled class instances. (ADR-012)
