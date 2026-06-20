# PR-001 — Technology Stack Proposal

> **Sprint 00 | Status: Proposal | Author: Lead Roblox Engineer**
>
> This document evaluates every technology option for Heroes of Hollow Reach and recommends the final stack. No code is produced — only recommendations with rationale.

---

## 1. Development Toolchain

---

### Rojo

| Field | Assessment |
|---|---|
| **What it is** | Roblox-to-filesystem sync tool. Enables editing Luau in VS Code, version control with git, and CI/CD pipelines |
| **Why needed** | The project requires GitHub-based development, AI-assisted coding (Claude Code reads files on disk), and git history. Without Rojo, all code lives inside Studio's binary format — invisible to AI, ungitifiable, unreviewable |
| **Advantages** | Industry standard; active development by Roblox staff; supports all Instance types; bidirectional sync; `.project.json` defines the full tree |
| **Disadvantages** | Adds a build step; some Instance types (Terrain, complex UI) are awkward to represent on disk; requires learning `.project.json` format |
| **Long-term risk** | Low. Roblox employees maintain it. If Rojo were abandoned, Roblox's own open-cloud tooling would likely replace it |
| **Community adoption** | Very high. De facto standard for professional Roblox development |
| **Performance** | Zero runtime impact — Rojo is a development-time tool only |
| **AI friendliness** | Excellent. Files on disk = Claude/GPT/Gemini can read and write them |
| **Adopt?** | **YES — MANDATORY** |

---

### Aftman

| Field | Assessment |
|---|---|
| **What it is** | Cross-platform toolchain manager for Roblox tools. Manages versions of Rojo, Selene, StyLua, Wally, etc. |
| **Why needed** | Every developer and CI runner must use the same tool versions. Without a version manager, "works on my machine" bugs appear when Rojo 7.4 behaves differently from Rojo 7.3 |
| **Advantages** | Single `aftman.toml` defines all tool versions; works on Windows/Mac/Linux; auto-installs from GitHub releases |
| **Disadvantages** | One more tool to install; occasional GitHub rate-limit issues during install; relies on GitHub releases for packages |
| **Long-term risk** | Low. Maintained by LPGhatguy (Rojo creator). If abandoned, Foreman is the predecessor and still works |
| **Community adoption** | High. Standard companion to Rojo |
| **Performance** | Development-time only. Zero runtime impact |
| **AI friendliness** | Neutral. AI doesn't interact with Aftman directly |
| **Adopt?** | **YES** |

---

### Foreman

| Field | Assessment |
|---|---|
| **What it is** | Predecessor to Aftman. Same concept — toolchain management via TOML config |
| **Why needed** | Not needed if Aftman is adopted. Foreman is the older version |
| **Advantages** | Stable; well-known |
| **Disadvantages** | Superseded by Aftman; slower updates; Aftman fixes several Foreman limitations |
| **Adopt?** | **NO — Aftman replaces it** |

---

### Wally

| Field | Assessment |
|---|---|
| **What it is** | Package manager for Roblox. Installs third-party libraries (ProfileStore, Signal, Promise, etc.) via a registry |
| **Why needed** | The project uses three approved third-party libraries (ProfileStore, Signal, Promise — per DEP-07). Wally provides versioned, reproducible installs via `wally.toml` |
| **Advantages** | Lockfile ensures reproducible builds; large registry; integrates with Rojo; supports scoped packages |
| **Disadvantages** | Adds `Packages/` directory with generated files; some packages are outdated on the registry; package quality varies |
| **Long-term risk** | Low-Medium. Maintained by the Rojo ecosystem. If abandoned, packages can be vendored manually |
| **Community adoption** | High. Standard package manager for Rojo projects |
| **Performance** | Zero runtime impact — packages are just Luau modules |
| **AI friendliness** | Good. AI can read `wally.toml` to understand dependencies |
| **Adopt?** | **YES** |

---

### Pesde

| Field | Assessment |
|---|---|
| **What it is** | Newer cross-runtime package manager supporting Luau and other ecosystems |
| **Why needed** | Potential future alternative to Wally |
| **Advantages** | Broader ecosystem support; growing community; modern architecture |
| **Disadvantages** | Much younger than Wally; smaller registry for Roblox-specific packages; less battle-tested; tooling integration still maturing |
| **Long-term risk** | Medium. May become the standard long-term, but too early to bet on |
| **Community adoption** | Growing but still significantly smaller than Wally for Roblox |
| **Adopt?** | **NO — Monitor for future adoption.** Wally is proven and sufficient. Re-evaluate in 12 months |

---

### Selene

| Field | Assessment |
|---|---|
| **What it is** | Static analysis linter for Luau. Catches common bugs, style issues, unused variables, and shadowed names |
| **Why needed** | Automated code quality enforcement. Catches issues before human or AI review. Essential for CI/CD pipeline |
| **Advantages** | Roblox-aware (knows Roblox globals); configurable via `selene.toml`; can enforce project-specific rules; fast |
| **Disadvantages** | Cannot enforce all 88 architecture rules (requires custom checks for layer violations); some false positives with Roblox APIs |
| **Long-term risk** | Low. Maintained by Kampfkarren; widely adopted |
| **Community adoption** | Very high |
| **Performance** | Development-time only. Fast (Rust-based) |
| **AI friendliness** | Good. AI can read selene config and understand which patterns are forbidden |
| **Adopt?** | **YES** |

---

### StyLua

| Field | Assessment |
|---|---|
| **What it is** | Opinionated Luau code formatter (like Prettier for JavaScript) |
| **Why needed** | Consistent code formatting across human and AI contributors. Eliminates formatting debates. Essential when multiple AIs (Claude, GPT, Weppy) produce code with different styles |
| **Advantages** | Deterministic output; fast (Rust-based); Luau-aware; configurable via `.stylua.toml`; integrates with CI |
| **Disadvantages** | Opinionated — some formatting choices may not match team preference; limited configurability vs. manual formatting |
| **Long-term risk** | Low. Maintained by JohnnyMorganz; widely adopted |
| **Community adoption** | Very high. Standard formatter for Roblox projects |
| **Performance** | Development-time only |
| **AI friendliness** | Excellent. Eliminates formatting variations between AI assistants — all code looks the same after formatting |
| **Adopt?** | **YES** |

---

### Luau LSP

| Field | Assessment |
|---|---|
| **What it is** | Language Server Protocol implementation for Luau. Provides autocompletion, type checking, go-to-definition, and diagnostics in VS Code |
| **Why needed** | Enables `--!strict` type checking in the editor. Catches type errors before code reaches CI. Essential for human developers |
| **Advantages** | Full `--!strict` support; Roblox API type definitions; fast; integrates with VS Code |
| **Disadvantages** | Some Roblox-specific types require manual definitions; occasional false positives with complex type inference |
| **Long-term risk** | Low. Actively maintained; aligned with Roblox's Luau evolution |
| **Community adoption** | High |
| **Performance** | Development-time only |
| **AI friendliness** | Neutral. AI doesn't use LSP directly, but benefits from the type definitions it enforces |
| **Adopt?** | **YES** |

---

### Darklua

| Field | Assessment |
|---|---|
| **What it is** | Luau code transformer. Can remove debug code, inline constants, minify, and transform `require()` paths |
| **Why needed** | Potentially useful for production builds (stripping debug.profilebegin/end, removing warn() calls), but adds build complexity |
| **Advantages** | Powerful transformations; can enforce some code patterns automatically; can strip test code from production |
| **Disadvantages** | Adds a build step that transforms code — makes debugging harder (transformed code ≠ source code); risk of transformation bugs; complex configuration |
| **Long-term risk** | Medium. Less widely adopted than Rojo/Selene/StyLua; niche tool |
| **Community adoption** | Low-Medium. Used by some large projects but not standard |
| **Performance** | Development-time only. Could improve runtime performance by stripping debug code |
| **AI friendliness** | Poor. Code transformations can confuse AI — the file AI reads differs from what runs |
| **Adopt?** | **NO — Not for MVP.** The build complexity isn't justified for a project that doesn't yet need production optimizations. Revisit for M6 (Polish) when debug stripping becomes relevant |

---

### GitHub Actions

| Field | Assessment |
|---|---|
| **What it is** | CI/CD platform integrated with GitHub |
| **Why needed** | Automated linting, formatting, type checking, and testing on every push/PR. Enforces quality gates without manual review |
| **Advantages** | Free for open-source; deep GitHub integration; marketplace has Rojo/Selene/StyLua actions; matrix builds for testing |
| **Disadvantages** | Cannot run Roblox Studio tests (no headless Studio in CI); limited to file-based checks; some Roblox APIs untestable in CI |
| **Long-term risk** | Low. GitHub Actions is a major platform |
| **Community adoption** | Very high across all software engineering |
| **AI friendliness** | Good. AI can read/write workflow YAML |
| **Adopt?** | **YES** |

---

### Recommended Final Toolchain

| Tool | Purpose | Version Management |
|---|---|---|
| **Rojo** | Filesystem ↔ Studio sync | Via Aftman |
| **Aftman** | Toolchain version management | Self-managed |
| **Wally** | Package management | Via Aftman |
| **Selene** | Linting / static analysis | Via Aftman |
| **StyLua** | Code formatting | Via Aftman |
| **Luau LSP** | Type checking in editor | VS Code extension |
| **GitHub Actions** | CI/CD pipeline | GitHub-native |

---

## 2. Networking

---

### Native RemoteEvents (Roblox Built-in)

| Field | Assessment |
|---|---|
| **What it is** | Roblox's built-in client-server communication primitives |
| **Why needed** | The project's networking model (ADR-014) uses exactly 6 RemoteEvents: 3 C→S (SetItemPrice, QueueCraft, UpgradeBuilding) and 3 S→C (HeroBatchUpdate, EconomyUpdate, EventLogEntry) |
| **Advantages** | Zero dependencies; guaranteed platform compatibility; well-documented; handles serialization automatically; no desync risk from library bugs; rate limiting and validation handled in our own code |
| **Disadvantages** | No automatic type safety on payloads; no built-in compression; no automatic batching (we implement batching ourselves via StateReplicator); verbose boilerplate for argument validation |
| **Long-term risk** | None. RemoteEvents are a core Roblox primitive — they will exist as long as Roblox exists |
| **Community adoption** | Universal |
| **Performance** | Native. No overhead from library abstraction layers. Roblox internally optimizes RemoteEvent transmission |
| **AI friendliness** | Excellent. Every AI knows Roblox RemoteEvents |

### BridgeNet2

| Field | Assessment |
|---|---|
| **What it is** | High-performance networking library that replaces RemoteEvents with a custom protocol. Batches network traffic, compresses data, and provides type-safe communication |
| **Advantages** | Automatic batching; data compression; identifier compression (short IDs instead of full event names); type-safe API |
| **Disadvantages** | Adds abstraction layer over Roblox networking — debugging requires understanding both BridgeNet2 internals AND Roblox networking; library bugs can cause silent data loss; adds dependency; overkill for 6 RemoteEvents; recent maintenance has been inconsistent |
| **Long-term risk** | Medium-High. Single-maintainer open-source project. If abandoned, migration back to native remotes is a full rewrite of networking code. Our networking volume (6 remotes, < 15 KB/s) doesn't justify the risk |
| **AI friendliness** | Poor. AI assistants have less training data on BridgeNet2 than native RemoteEvents |
| **Adopt?** | **NO** |

### Zap

| Field | Assessment |
|---|---|
| **What it is** | Code-generated networking from a schema definition. Defines events in a `.zap` file, generates Luau client/server code |
| **Advantages** | Type-safe by default; schema-driven (aligns with our documentation-first approach); code generation ensures client/server agreement; efficient binary serialization |
| **Disadvantages** | Code generation adds a build step; generated code is verbose and hard to debug; another tool in the pipeline; overkill for 6 RemoteEvents; learning curve for `.zap` schema syntax |
| **Long-term risk** | Medium. Newer project; smaller community; dependency on code generator |
| **AI friendliness** | Poor. AI must understand both `.zap` schema and generated Luau code |
| **Adopt?** | **NO — Monitor for future.** If the project grows to 20+ RemoteEvents, Zap's schema-driven approach becomes more compelling. At 6 remotes, native is simpler |

### Blink

| Field | Assessment |
|---|---|
| **What it is** | Similar to Zap — schema-driven networking with code generation |
| **Advantages** | Similar to Zap; supports more data types |
| **Disadvantages** | Same drawbacks as Zap; even newer; smaller community |
| **Adopt?** | **NO** |

### Custom Networking Layer

| Field | Assessment |
|---|---|
| **What it is** | Building our own networking abstraction on top of RemoteEvents |
| **Adopt?** | **NO.** We already have StateReplicator (ADR-008) which IS the custom layer — it batches hero state and flushes at REPLICATE_HZ. Adding another abstraction would be YAGNI. The 3 C→S remotes are simple fire-and-validate handlers |

### RECOMMENDATION: Native RemoteEvents

**Rationale:** The project has exactly 6 RemoteEvents (ADR-014). All batching is handled by StateReplicator (ADR-008). All validation is handled by per-remote handlers. The total bandwidth is < 15 KB/s per player. At this volume, every networking library adds complexity without benefit. Native RemoteEvents are debuggable, future-proof, and universally understood by AI assistants.

**When to revisit:** If the project grows beyond 15 RemoteEvents or needs binary serialization for bandwidth-constrained scenarios.

---

## 3. Signals

---

### GoodSignal

| Field | Assessment |
|---|---|
| **What it is** | Lightweight, well-tested Signal implementation by stravant. Provides `:Connect()`, `:Fire()`, `:Wait()`, `:DisconnectAll()` |
| **Why needed** | EventBus (ADR-004) requires an in-memory signal system for decoupling. Luau has no built-in event system beyond BindableEvents (which create Instances) |
| **Advantages** | Battle-tested; correct reentrancy behavior; no Instance creation (pure Luau tables); deferred handler support; small codebase (~100 lines); well-documented edge case handling; widely understood by AI |
| **Disadvantages** | Third-party dependency (but minimal — ~100 lines, vendorable) |
| **Long-term risk** | Very low. The codebase is small enough to vendor and maintain internally if abandoned |
| **Community adoption** | Very high. The most recommended Signal library in the Roblox ecosystem |
| **Performance** | Excellent. No Instance creation; table-based dispatch; O(N) fire where N = listeners |
| **AI friendliness** | Excellent. AI assistants are well-trained on GoodSignal's API |
| **Adopt?** | **YES** |

### FastSignal

| Field | Assessment |
|---|---|
| **What it is** | Alternative Signal implementation optimized for speed |
| **Advantages** | Slightly faster dispatch in benchmarks |
| **Disadvantages** | Less community testing; edge case behavior less documented; marginal speed improvement (nanoseconds) is irrelevant when our EventBus fires < 100 events/tick |
| **Adopt?** | **NO — GoodSignal is better tested for negligible speed difference** |

### Roblox BindableEvent

| Field | Assessment |
|---|---|
| **What it is** | Roblox's built-in event system using Instance objects |
| **Adopt?** | **NO.** Creates Instance objects (violates PERF-01 in tick paths), cannot be typed, payload serialization is lossy (tables are copied, metatables stripped), and clutters the Explorer tree |

### Custom Signal

| Field | Assessment |
|---|---|
| **What it is** | Writing our own Signal from scratch |
| **Adopt?** | **NO.** GoodSignal is ~100 lines of battle-tested code. Writing our own for the same API would be identical code with less testing. No advantage |

### RECOMMENDATION: GoodSignal

**Rationale:** Best-tested, widely understood, tiny footprint, vendorable. The EventBus wraps it with project-specific semantics (pcall isolation, depth tracking, event catalog).

---

## 4. Promises

---

### evaera/Promise

| Field | Assessment |
|---|---|
| **What it is** | A/+ compliant Promise library for Luau by evaera. Provides chainable async operations with error handling |
| **Why needed** | DataService operations (pcall + retry + timeout) benefit from Promise chaining. ProfileStore internally uses Promises. The project's failure cascade (ADR-007: retry → read-only → background retry) maps naturally to Promise chains |
| **Advantages** | Well-tested; supports cancellation; timeout support; stack traces; integrates well with pcall patterns; widely known |
| **Disadvantages** | Adds ~1,000 lines of dependency; some developers find Promise chains harder to read than sequential pcall; creates closures (GC pressure if misused in hot paths) |
| **Long-term risk** | Low. Maintained by evaera (one of the most prolific Roblox open-source contributors). Even if abandoned, the library is stable and vendorable |
| **Community adoption** | Very high. The standard async library for Roblox |
| **Performance** | Good for async operations. MUST NOT be used in tick-frequency code paths (closure creation violates PERF-01). Only for DataStore, HTTP, and MarketplaceService calls |
| **AI friendliness** | Good. AI assistants understand Promise patterns |
| **Adopt?** | **YES — DataService and MonetizationService only.** Explicit rule: Promises are forbidden in tick-frequency code (SimulationService, HeroService, CombatService) |

### Native task library

| Field | Assessment |
|---|---|
| **What it is** | Roblox's built-in `task.spawn()`, `task.defer()`, `task.delay()`, `task.wait()` |
| **Why needed** | Already required for general async scheduling (F-04 forbids `wait()`, mandating `task.wait()` instead) |
| **Advantages** | No dependency; built-in; lightweight; no closure overhead for simple scheduling |
| **Disadvantages** | No error chaining; no cancellation; no timeout support; no retry logic; manual pcall wrapping |
| **Adopt?** | **YES — for general scheduling. NOT a replacement for Promise in complex async flows** |

### Custom Promise

| Field | Assessment |
|---|---|
| **Adopt?** | **NO.** evaera/Promise is 1,000 lines of battle-tested A/+ compliant code. Re-implementing would be the same code with less testing |

### RECOMMENDATION: evaera/Promise + native task library

**Rationale:** Promise for complex async chains (DataService retry cascade, MonetizationService ProcessReceipt). `task.*` for simple scheduling (timers, deferred execution). Clear boundary: Promise never enters tick-frequency code.

---

## 5. Resource Cleanup

---

### Janitor

| Field | Assessment |
|---|---|
| **What it is** | Cleanup utility that tracks connections, Instances, and functions, then cleans them all in one call |
| **Why needed** | Services need to clean up per-player state on PlayerRemoving (SVC-04). Connections, timers, and temporary Instances must be released to prevent memory leaks |
| **Advantages** | Well-tested; supports Instances, connections, functions, and promises; `:Destroy()` cleans everything; prevents forgotten disconnects |
| **Disadvantages** | Adds dependency; API uses `:Add()` which creates indirection — harder to see what's being tracked; some developers find it obscures cleanup logic |
| **Long-term risk** | Low. Stable, widely used |
| **Community adoption** | Very high |
| **Performance** | Negligible overhead. Tables of tracked items |
| **AI friendliness** | Good. AI understands Janitor patterns |

### Trove

| Field | Assessment |
|---|---|
| **What it is** | Newer cleanup utility by sleitnick. Simpler API than Janitor |
| **Advantages** | Cleaner API; supports same cleanup targets as Janitor; actively maintained |
| **Disadvantages** | Less community history than Janitor; functionally equivalent |
| **Community adoption** | Growing, but smaller than Janitor |

### Maid

| Field | Assessment |
|---|---|
| **What it is** | Older cleanup utility. Predecessor to Janitor |
| **Adopt?** | **NO.** Superseded by Janitor/Trove. Older API, less maintained |

### Custom Cleanup Manager

| Field | Assessment |
|---|---|
| **What it is** | Writing cleanup logic directly in each service's `.cleanup()` function |
| **Advantages** | Zero dependencies; explicit — every cleanup action is visible in the code; no indirection; AI can read exactly what gets cleaned |
| **Disadvantages** | Risk of forgetting to disconnect a connection; no centralized tracking; more boilerplate |
| **Long-term risk** | None. It's just code |

### RECOMMENDATION: Custom cleanup in service `.cleanup()` functions

**Rationale:** This project's cleanup model is already defined — every service has `.cleanup(player)` (SVC-04). The cleanup is per-player, scoped to each service's owned state. Each service knows exactly what it created (connections, tables, timers) and explicitly cleans them in `.cleanup()`. Adding Janitor/Trove would create a pattern where the service creates items via Janitor's API instead of directly — adding indirection without benefit for a project where services already have explicit lifecycle functions.

The project has at most 17 services × 1 cleanup function each. The risk of a forgotten disconnect is mitigated by the code review checklist (CR-MM01: "All event connections cleaned up in `.cleanup(player)`"). A third-party cleanup library solves a problem the architecture already solves.

**If adopted later:** If client-side UI cleanup (M5) becomes complex with many nested UI elements, Trove could be adopted for client controllers only. Server services should keep explicit cleanup.

---

## 6. Dependency Injection

---

### Custom Service Registry (e.g., global `Services` table)

| Field | Assessment |
|---|---|
| **Adopt?** | **NO.** Explicitly forbidden by DEP-06 (No Service Locator Pattern). Hides dependencies, makes the dependency graph ungreppable, and enables invisible circular dependencies |

### Knit / Aero Framework Style

| Field | Assessment |
|---|---|
| **What it is** | Full-featured Roblox game frameworks providing service/controller patterns, auto-discovery, networking abstraction |
| **Why needed** | Not needed. These frameworks impose their own architectural patterns (service discovery, auto-networking, lifecycle management). The project already has a complete architecture defined across 88 rules and 15 ADRs |
| **Advantages** | Rapid prototyping; opinionated conventions reduce decisions |
| **Disadvantages** | Imposes framework conventions that conflict with our architecture (DEP-06, ARCH-03, NET-01); opaque service discovery hides dependencies; auto-networking conflicts with our 6-remote model (ADR-014); framework upgrade risk; large dependency surface; AI generates Knit-style code that conflicts with our patterns |
| **Long-term risk** | High. Framework lock-in. If Knit is abandoned, migration is a full rewrite |
| **Adopt?** | **NO — Explicitly rejected.** Our architecture is self-contained and deliberately avoids framework lock-in |

### Manual Dependency Graph (Explicit `require()`)

| Field | Assessment |
|---|---|
| **What it is** | Each module explicitly `require()`s its dependencies at the top of the file. Dependencies are visible in the source code |
| **Why needed** | Already mandated by DEP-06. The dependency graph is greppable, auditable, and AI-readable |
| **Advantages** | Zero indirection; dependency graph is the `require()` list; no hidden magic; AI can verify layer compliance by reading imports; initialization order is explicit (DEP-08) |
| **Disadvantages** | Verbose require paths; no auto-discovery; changes to file structure require updating require paths |
| **Long-term risk** | None |
| **AI friendliness** | Excellent. AI can verify layer compliance by reading `require()` statements |
| **Adopt?** | **YES** |

### Dependency Injection for External APIs (DEP-05)

| Field | Assessment |
|---|---|
| **What it is** | Services accept external API dependencies as injectable parameters (DataStoreService, MarketplaceService) for testing |
| **Adopt?** | **YES — already mandated by DEP-05.** DataService and MonetizationService accept injectable store/marketplace providers |

### RECOMMENDATION: Manual `require()` + injectable external APIs

**Rationale:** Explicit `require()` is the project's dependency model (DEP-06). Injectable external APIs (DEP-05) enable testing without live Roblox services. No framework needed.

---

## 7. ECS / Components

---

### Pure OOP (Metatables + Inheritance)

| Field | Assessment |
|---|---|
| **Adopt?** | **NO — Explicitly forbidden.** ARCH-03, CMP-01, ADR-012 all prohibit metatables and class hierarchies on game data. Heroes are plain tables, not objects |

### Component Pattern (Entity + attached components)

| Field | Assessment |
|---|---|
| **What it is** | Entities are IDs; components are data tables attached to entities; systems iterate entities with specific component combinations |
| **Advantages** | Flexible composition; easy to add new behaviors |
| **Disadvantages** | Overkill for this project. Heroes have a fixed set of fields (Hero type in Types.lua). There is no need for dynamic component attachment — every hero has stats, equipment, mood, goals, relationships. The flexibility of a component system adds query complexity without benefit |
| **Adopt?** | **NO** |

### ECS (Entity Component System — e.g., Matter)

| Field | Assessment |
|---|---|
| **What it is** | Full ECS framework: entities are IDs, components are data, systems are stateless functions that query component combinations |
| **Advantages** | Excellent performance for large entity counts; clean separation of data and logic; parallel-friendly |
| **Disadvantages** | Significant paradigm shift; all existing documentation (88 rules, 15 ADRs, 20 API contracts) assumes service-based architecture; hero fields become distributed across components instead of one typed table; debugging is harder (data scattered across component stores); AI assistants generate worse code for ECS than for plain service patterns; ADR-012 explicitly rejected ECS |
| **Adopt?** | **NO — Explicitly rejected by ADR-012.** "ECS is overkill at this scale" |

### Hybrid: Plain Tables + Systems (Current Architecture)

| Field | Assessment |
|---|---|
| **What it is** | Heroes are plain typed tables. Services are systems that operate ON data. Data does not operate on itself |
| **Advantages** | Trivially serializable (DataStore); trivially iterable (bucketed tick loop); trivially typed (`export type Hero`); AI generates excellent code for this pattern; aligns with all 88 architecture rules and 15 ADRs |
| **Adopt?** | **YES — Already the architecture.** ADR-012 documents why |

### RECOMMENDATION: Plain Tables + Service Systems (status quo)

**Rationale:** ADR-012 comprehensively analyzed OOP, components, ECS, and plain tables. Plain tables won on serialization, performance, type safety, and AI friendliness. The entire documentation suite is built on this model.

---

## 8. Data Validation

---

### Runtime Validation Strategy

**Where validation happens:**

| Boundary | What to Validate | How |
|---|---|---|
| C→S RemoteEvent handlers | Every argument: type, range, nil, ownership, existence, state | Manual `typeof()` + range checks per NET-02/NET-03 |
| DataService.loadProfile | Schema version + field presence + type correctness | Schema migration functions per ADR-007 |
| Service public functions | Input parameters per API contract | `typeof()` + range checks at function entry |
| EventBus payloads | Payload shape matches catalog | Verified during testing (DOD-X3) |

### Evaluation: t (Runtime Type Checker)

| Field | Assessment |
|---|---|
| **What it is** | Runtime type checking library (`t.string`, `t.number`, `t.interface({ ... })`) |
| **Advantages** | Composable type checks; clear error messages; validates complex shapes |
| **Disadvantages** | Adds dependency; runtime overhead on every check; `--!strict` already provides compile-time type checking; redundant for typed Luau; creates GC pressure from check functions |
| **Adopt?** | **NO.** With `--!strict` enforced (ARCH-11), compile-time type checking covers internal code. Runtime validation at boundaries is manual `typeof()` checks — simple, fast, no dependency |

### Schema Validation & Version Migration

**Strategy:** Hardcoded migration functions in DataService.

```
Profile loaded → check schemaVersion → apply sequential migrations (v1→v2, v2→v3) → update schemaVersion
```

Per ADR-007, this is already designed. No additional library needed.

### Serialization

**Strategy:** Plain tables serialize directly to DataStore via ProfileStore. No serialization library needed — Luau tables with string keys and primitive values are the native DataStore format.

**Rule:** No Instance references, functions, metatables, or `os.clock()` values in persisted data (per CodeGenerationGuide Persistence Compliance checklist).

### RECOMMENDATION: Manual validation at boundaries + `--!strict` internally + hardcoded schema migration

**Rationale:** The combination of compile-time type checking (`--!strict`) and manual runtime validation at trust boundaries (RemoteEvents, DataStore loads) is sufficient. No validation library adds value over what Luau's type system + simple `typeof()` checks already provide.

---

## 9. Configuration

---

### How Configs Should Be Stored

| Option | Assessment | Adopt? |
|---|---|---|
| **Lua tables (frozen ModuleScripts)** | Already mandated by ARCH-04, ADR-009. Client-safe in `Config.lua`, server-only in `ServerConfig.lua`. `table.freeze()` prevents runtime modification. | **YES** |
| **JSON files** | Would require parsing at load time; not natively supported in Roblox's module system; loses type annotations; no advantage over Lua tables | **NO** |
| **Instance Attributes** | Runtime-mutable (security risk); not typed; scattered across instances; not git-trackable; violates config-first principle | **NO** |
| **Hybrid (Lua + hot-reload)** | Hot-reload adds complexity for a feature needed only during playtesting. Config changes during development use the Rojo sync workflow (edit file → Rojo syncs → values update) | **NO for MVP** |

### RECOMMENDATION: Frozen Lua ModuleScripts (status quo)

**Rationale:** ADR-009 comprehensively documents why. Two files, both frozen, both git-tracked, both AI-readable. The client/server split prevents exploiters from reading security-sensitive values.

---

## 10. Testing

---

### TestEZ

| Field | Assessment |
|---|---|
| **What it is** | BDD-style testing framework for Roblox (describe/it/expect). Created by Roblox |
| **Why needed** | The project requires testing of all public API functions (DOD-X1), invalid inputs (DOD-X2), EventBus payloads (DOD-X3), and save/load round-trips (DOD-X4) |
| **Advantages** | Roblox-aware; runs in Studio; BDD syntax; snapshot testing; widely known; AI generates correct TestEZ test code |
| **Disadvantages** | Officially deprecated by Roblox (replaced by Jest-Roblox/fork — but those are also stalled); no active development; some missing features (mocking, async test support) |
| **Long-term risk** | Medium. Deprecated but stable — no critical bugs, just no new features. The community fork (Jest-Roblox-Luau) exists but has its own maintenance risks |
| **Community adoption** | Still high despite deprecation. Most Roblox projects use TestEZ |
| **Performance** | Fast. Pure Luau execution |
| **AI friendliness** | Excellent. AI assistants generate correct TestEZ tests consistently |
| **Adopt?** | **YES.** Despite deprecation, it is stable, well-understood, and adequate for this project's needs. The testing requirements (DOD-X1 through DOD-X5) are simple assertion-based tests that don't need advanced framework features |

### TestService (Roblox Built-in)

| Field | Assessment |
|---|---|
| **What it is** | Roblox's built-in test runner. Runs scripts tagged as test scripts |
| **Adopt?** | **NO as primary.** Too primitive — no describe/it structure, no assertion library, no test discovery. Can be used as the test runner that triggers TestEZ suites |

### Custom Integration Tests

| Field | Assessment |
|---|---|
| **What it is** | Test scripts that run in Studio play mode, testing multi-service interactions |
| **Why needed** | Unit tests verify individual functions; integration tests verify the full hero lifecycle (spawn → shop → hunt → earn → buy). Required by M2 DoD |
| **Adopt?** | **YES — as TestEZ suites that init multiple services.** Integration tests use dependency injection (DEP-05) to swap DataStore for in-memory storage |

### Performance Tests

| Field | Assessment |
|---|---|
| **What it is** | Scripts that spawn N heroes and measure tick time via `os.clock()` |
| **Adopt?** | **YES — as dedicated test scripts.** Run in Studio with MicroProfiler. Required for M2 performance targets (tick < 4ms at 30 heroes) |

### Stress Tests

| Field | Assessment |
|---|---|
| **What it is** | Scripts that push the system to limits: 30 heroes all in combat, rapid C→S events, max profile size |
| **Adopt?** | **YES — as dedicated test scripts.** Per PerformanceChecklist § 10 (Stress Cases, PC-ST01 through PC-ST10) |

### RECOMMENDATION: TestEZ + custom integration/performance/stress scripts

**Rationale:** TestEZ for unit tests (BDD structure, assertion library, AI compatibility). Custom scripts in Studio for integration, performance, and stress testing. No additional testing framework needed.

---

## 11. Logging

---

### Logging Framework

**Recommendation: Custom lightweight logging module (NOT a third-party library).**

**Rationale:** The project's logging requirements are simple and already specified:
- `warn("[ServiceName] ...")` for all diagnostics (DOD-L1, DOD-L2)
- No `print()` in production (DOD-L3, F-21)
- No logging in hot tick paths unless guarded by debug flag (DOD-L4)

A custom module wrapping `warn()` with service-prefix injection is ~30 lines:

```
Logger.new("HeroService") → warn("[HeroService] message")
```

**Why not a third-party logging library:** Roblox has no filesystem to write logs to. All output goes to the Output console (`warn()`) or Developer Console. A logging framework with file rotation, structured output, or log levels is pointless in Roblox's sandboxed environment.

### Log Levels

| Level | Luau Function | When |
|---|---|---|
| **ERROR** | `warn("[Service] ERROR: ...")` | Unrecoverable failures (pcall failures, data corruption) |
| **WARN** | `warn("[Service] ...")` | Recoverable issues (invalid input, retry, fallback) |
| **DEBUG** | `warn("[Service] DEBUG: ...")` (guarded by Config.DEBUG_MODE) | Development-only diagnostics |

### Runtime Debug Strategy

- Config.DEBUG_MODE flag (default false) gates verbose logging
- MicroProfiler labels on tick functions for performance debugging
- Developer Console for real-time output monitoring

### Crash Reporting

- ProfileStore handles DataStore failures with retries and fallbacks (ADR-007)
- `warn()` with full context (heroId, playerId, error message) for all pcall failures
- No external crash reporting service in MVP (Roblox has no native crash analytics API for game code)

---

## 12. Performance Profiling

---

### MicroProfiler Workflow

**Strategy:** `debug.profilebegin("label")` / `debug.profileend()` on all tick-frequency functions (DOD-F1).

Labels:
- `SimulationService.tick`
- `HeroService.tick`
- `CombatService.resolveStep`
- `StateReplicator.flush`

Accessed via Ctrl+F6 in Studio play mode.

### Memory Profiling

**Strategy:** Studio Developer Console → ServerMemory → PlaceMemory. Track per-player memory growth over time.

Key metrics:
- Profile serialization size (target: < 100 KB at 30 heroes)
- Per-player table count (verify cleanup releases all tables)
- Client memory (target: < 50 MB)

### Custom Metrics

**Strategy:** A lightweight Stats module that tracks counters at runtime:

| Metric | How |
|---|---|
| Tick time per player | `os.clock()` before/after SimulationService.tick per player |
| Heroes ticked per frame | Counter in SimulationService |
| Events fired per tick | Counter in EventBus |
| Dirty heroes per flush | Counter in StateReplicator |

Exposed via a debug RemoteEvent (guarded by DEBUG_MODE) for development only.

### Debug Overlays

**Strategy:** A developer-only ScreenGui showing real-time metrics. Enabled by DEBUG_MODE. Shows tick time, hero count, event count, memory usage. Client-side only — reads from debug RemoteEvent.

### Performance Dashboards

**Strategy:** Not in MVP. Roblox Analytics provides server-side performance data post-launch. In-game metrics are sufficient for pre-launch development.

---

## 13. CI/CD Pipeline

---

### GitHub Actions Pipeline Design

```yaml
Stages (triggered on every PR):

1. Lint (Selene)
   - Run selene on all .lua files
   - Fail on errors, warn on warnings
   - ~5 seconds

2. Format Check (StyLua)
   - Run stylua --check on all .lua files
   - Fail if any file isn't formatted
   - ~3 seconds

3. Build (Rojo)
   - Run rojo build to produce .rbxl
   - Verify no build errors
   - ~10 seconds

4. Static Analysis (Luau type checking)
   - Run luau-lsp analyze on all --!strict files
   - Fail on type errors
   - ~15 seconds

5. Architecture Verification (Custom script)
   - Parse all require() statements
   - Verify no upward-layer dependencies (DEP-01)
   - Verify no L4→L5 requires (DEP-03)
   - Verify no circular requires (DEP-02)
   - Verify all files start with --!strict (ARCH-11)
   - Verify no forbidden patterns (grep for loadstring, getfenv, _G, shared, wait(), print())
   - ~10 seconds

6. Documentation Verification (Custom script)
   - Verify all services in Services/ have a matching API contract in _docs/API/
   - Verify all types in Types.lua have a matching schema in _docs/Data/
   - ~5 seconds
```

**Note on testing in CI:** Roblox tests (TestEZ) require Studio or a Roblox server environment, which is not available in GitHub Actions. Unit tests and integration tests run in Studio manually. CI covers everything that can be verified from source files alone.

**When to add Studio-based CI:** If Roblox releases a headless testing runtime, add a test stage. Until then, testing is a manual gate.

---

## 14. Folder Structure

---

### Review of Existing Proposed Structure

The structure from `_docs/Architecture/FolderResponsibilities.md`:

```
ReplicatedStorage/
  Shared/
    Types.lua
    Config.lua
    Enums.lua
    Data/
      Items.lua, Zones.lua, Monsters.lua, Classes.lua, Traits.lua, Goals.lua, Dungeons.lua
    Util/
      Signal.lua (GoodSignal)
      Promise.lua
    Remotes/

ServerScriptService/
  ServerConfig.lua
  Services/
    [17 service files]
  Packages/
    ProfileStore/
  Init.server.lua

StarterPlayer/
  StarterPlayerScripts/
    Controllers/
    Screens/
```

### Suggested Improvements

| # | Change | Rationale |
|---|---|---|
| 1 | Add `ReplicatedStorage/Packages/` for shared third-party packages (GoodSignal, Promise) | Separates our code from vendored libraries. DEP-07 mandates packages in `Packages/` |
| 2 | Move `Enums.lua` into `Shared/` alongside `Types.lua` (already implied but worth being explicit) | Enums are Layer 0, same as Types |
| 3 | Add `ServerScriptService/Tests/` for server-side TestEZ specs | Convention for test file location (FOLD-01 references `.spec.lua` convention) |
| 4 | Add `ReplicatedStorage/Shared/Tests/` for shared module tests | Tests for Types, Config, Data modules |
| 5 | Add `ServerScriptService/Init.server.lua` explicitly in the tree | The 5-phase initialization script (DEP-08) |
| 6 | Add `.github/workflows/` for CI pipeline | GitHub Actions workflow files |

### Recommended Final Structure

```
.github/
  workflows/
    ci.yml

src/
  ReplicatedStorage/
    Shared/
      Types.lua
      Enums.lua
      Config.lua
      Data/
        Items.lua
        Zones.lua
        Monsters.lua
        Classes.lua
        Traits.lua
        Goals.lua
        Dungeons.lua
        Recipes.lua
      Util/
        Logger.lua
      Remotes/
    Packages/
      Signal.lua
      Promise/

  ServerScriptService/
    ServerConfig.lua
    Init.server.lua
    Services/
      SimulationService.lua
      HeroService.lua
      SpawnerService.lua
      CombatService.lua
      EquipmentAI.lua
      EconomyService.lua
      CraftingService.lua
      TownService.lua
      MoodService.lua
      RelationshipService.lua
      FameService.lua
      GoalService.lua
      EventLogService.lua
      PartyService.lua
      PrestigeService.lua
      DataService.lua
      MonetizationService.lua
      StateReplicator.lua
    Packages/
      ProfileStore/
    Tests/
      HeroService.spec.lua
      CombatService.spec.lua
      ...

  StarterPlayer/
    StarterPlayerScripts/
      Controllers/
        UIController.lua
        TownRenderer.lua
      Screens/
        HeroRoster.lua
        HeroDetail.lua
        CraftingShop.lua
        WorldMap.lua
        EventLog.lua

_docs/
  [existing documentation structure]

default.project.json
aftman.toml
wally.toml
selene.toml
.stylua.toml
CLAUDE.md
```

---

## 15. Packages — Final Table

| Package | Adopt? | Why | Risk | Alternative |
|---|---|---|---|---|
| **Rojo** | YES | Filesystem sync — mandatory for git + AI workflow | Low | None viable |
| **Aftman** | YES | Tool version management | Low | Foreman (older) |
| **Wally** | YES | Package management for ProfileStore/Signal/Promise | Low-Medium | Manual vendoring |
| **Selene** | YES | Static analysis / linting | Low | None |
| **StyLua** | YES | Code formatting | Low | None |
| **Luau LSP** | YES | Type checking in editor | Low | Studio type checker |
| **GitHub Actions** | YES | CI/CD pipeline | Low | None |
| **GoodSignal** | YES | EventBus signal infrastructure | Very Low | FastSignal, custom |
| **evaera/Promise** | YES | Async DataStore/Marketplace operations | Low | Manual pcall chains |
| **ProfileStore** | YES | Defensive persistence (ADR-007) | Low | Raw DataStore (rejected by ADR-007) |
| **TestEZ** | YES | Unit/integration testing framework | Medium (deprecated) | Jest-Roblox-Luau (less stable) |
| **Pesde** | NO | Too young; Wally is sufficient | Medium | Wally |
| **Foreman** | NO | Superseded by Aftman | Low | Aftman |
| **Darklua** | NO | Build complexity not justified for MVP | Medium | None needed |
| **BridgeNet2** | NO | Overkill for 6 RemoteEvents; maintenance risk | Medium-High | Native RemoteEvents |
| **Zap** | NO | Code generation overhead for 6 remotes | Medium | Native RemoteEvents |
| **Blink** | NO | Same as Zap; even younger | Medium | Native RemoteEvents |
| **FastSignal** | NO | Marginal speed gain over GoodSignal; less tested | Low | GoodSignal |
| **Janitor** | NO | Service .cleanup() already solves this | Low | Custom cleanup |
| **Trove** | NO | Same rationale as Janitor | Low | Custom cleanup |
| **Maid** | NO | Superseded by Janitor/Trove | Medium | Custom cleanup |
| **t (type checker)** | NO | --!strict makes runtime type library redundant | Low | typeof() checks |
| **Knit** | NO | Framework lock-in conflicts with architecture | High | Manual require() |
| **Aero** | NO | Same as Knit | High | Manual require() |
| **Matter (ECS)** | NO | Rejected by ADR-012 | Medium | Plain tables |

---

## 16. Final Recommendation

### The Approved Technology Stack

| Category | Technology | Justification |
|---|---|---|
| **Sync** | Rojo | Git + AI workflow. Industry standard |
| **Toolchain Manager** | Aftman | Reproducible tool versions across developers and CI |
| **Package Manager** | Wally | Versioned, lockfile-based installs for 3 approved packages |
| **Linter** | Selene | Automated code quality in CI |
| **Formatter** | StyLua | Consistent formatting across human + multi-AI contributors |
| **Type Checking** | Luau `--!strict` + Luau LSP | Compile-time type safety. ARCH-11 mandate |
| **CI/CD** | GitHub Actions | Lint → Format → Build → Analyze → Verify Architecture |
| **Networking** | Native RemoteEvents | 6 remotes. Batching via StateReplicator. No library needed |
| **Signals** | GoodSignal | EventBus infrastructure. Battle-tested, tiny, vendorable |
| **Promises** | evaera/Promise | DataService + MonetizationService async operations |
| **Persistence** | ProfileStore | Session locking, retry, BindToClose. ADR-007 mandate |
| **Cleanup** | Custom `.cleanup()` per service | SVC-04 lifecycle. No library needed |
| **DI** | Explicit `require()` + injectable external APIs | DEP-05, DEP-06. No framework |
| **Data Model** | Plain typed tables | ADR-012. No OOP, no ECS |
| **Configuration** | Frozen Lua ModuleScripts | ADR-009. Client/server split |
| **Testing** | TestEZ + custom integration/perf/stress scripts | Adequate for project needs despite deprecation |
| **Logging** | Custom Logger module (~30 lines) | `warn()` with service prefix. No external framework |
| **Profiling** | MicroProfiler + `debug.profilebegin/end` | Roblox-native. DOD-F1 mandate |
| **Validation** | Manual `typeof()` at boundaries + `--!strict` internally | No validation library needed |

### Why This Stack for 3–5 Years

1. **Minimal dependency surface.** Only 3 runtime dependencies (GoodSignal, Promise, ProfileStore). Each is vendorable and small enough to maintain internally if abandoned. No framework lock-in.

2. **Tooling is the industry standard.** Rojo + Aftman + Wally + Selene + StyLua is the canonical Roblox development stack. Hiring developers or onboarding AI tools works immediately — no bespoke toolchain to learn.

3. **Architecture enforced by convention AND tooling.** `--!strict` catches type errors at analysis time. Selene catches pattern violations. CI verifies layer compliance. Code review catches the rest. No single point of failure.

4. **AI-optimized.** Every technology chosen has high AI training data coverage. Claude, ChatGPT, and Gemini all generate correct code for native RemoteEvents, GoodSignal, TestEZ, and plain Luau tables. Niche libraries (BridgeNet2, Zap, Matter) produce worse AI output.

5. **Upgradable.** If Zap matures and the project exceeds 15 remotes, migration is additive. If Pesde supersedes Wally, migration is a one-time config change. If Roblox releases a headless test runtime, CI gains a test stage. No decision is irreversible.

---

# RETURN TO CHATGPT

## Final Tech Stack

| Category | Adopted Technology |
|---|---|
| Filesystem sync | Rojo |
| Toolchain manager | Aftman |
| Package manager | Wally |
| Linter | Selene |
| Formatter | StyLua |
| Type checking | Luau `--!strict` + Luau LSP |
| CI/CD | GitHub Actions (6-stage pipeline) |
| Networking | Native RemoteEvents (6 total) |
| Signals | GoodSignal |
| Async | evaera/Promise (DataService + MonetizationService only) |
| Persistence | ProfileStore |
| Cleanup | Custom service `.cleanup()` functions |
| Dependency injection | Explicit `require()` + injectable external APIs |
| Data model | Plain typed Luau tables |
| Configuration | Frozen Lua ModuleScripts (client/server split) |
| Testing | TestEZ + custom integration/performance/stress scripts |
| Logging | Custom Logger module (~30 lines wrapping `warn()`) |
| Profiling | MicroProfiler + `debug.profilebegin/end` |
| Validation | Manual `typeof()` at boundaries + `--!strict` internally |

---

## Rejected Technologies

| Technology | Reason |
|---|---|
| **Foreman** | Superseded by Aftman |
| **Pesde** | Too young; Wally is sufficient. Re-evaluate in 12 months |
| **Darklua** | Build complexity not justified for MVP. Revisit at M6 |
| **BridgeNet2** | Overkill for 6 RemoteEvents; single-maintainer risk; worse AI compatibility |
| **Zap** | Code generation overhead not justified at 6 remotes. Monitor for future |
| **Blink** | Same as Zap, even less mature |
| **FastSignal** | Marginal speed gain over GoodSignal; less community testing |
| **Roblox BindableEvent** | Creates Instances; violates PERF-01; no typing; lossy serialization |
| **Custom Signal** | GoodSignal already solves this with 100 lines of battle-tested code |
| **Custom Promise** | evaera/Promise is battle-tested; reimplementing adds risk |
| **Janitor** | Service `.cleanup()` already solves resource cleanup; adding indirection without benefit |
| **Trove** | Same rationale as Janitor |
| **Maid** | Superseded by Janitor/Trove |
| **Knit** | Framework lock-in; conflicts with DEP-06, ARCH-03, NET-01, ADR-014 |
| **Aero** | Same as Knit |
| **Pure OOP** | Forbidden by ARCH-03, CMP-01, ADR-012 |
| **ECS / Matter** | Rejected by ADR-012; overkill at this scale; poor AI compatibility |
| **Component pattern** | Heroes have fixed fields; dynamic composition adds complexity without benefit |
| **t (runtime type checker)** | `--!strict` makes it redundant; runtime overhead unnecessary |
| **JSON config** | Lua tables are native; JSON requires parsing; no advantage |
| **Instance Attributes** | Not git-trackable; runtime-mutable (security risk); not typed |
| **Service Locator** | Forbidden by DEP-06 |
| **Custom networking layer** | StateReplicator already IS the custom layer; another abstraction is YAGNI |

---

## Open Questions

| # | Question | Decision Needed From |
|---|---|---|
| 1 | Should TestEZ tests live as `.spec.lua` siblings or in a separate `Tests/` folder? | Human (developer workflow preference) |
| 2 | What StyLua configuration values? (indent width, quote style, line width) | Human (code style preference) |
| 3 | Should `src/` prefix be used in the folder structure or keep files at root? | Human (project organization preference) |
| 4 | Which GoodSignal version / source? (Wally package vs. vendored copy) | Human (dependency management preference) |
| 5 | Should the CI architecture verification script be Luau, Python, or shell? | Human (CI maintenance preference) |
| 6 | Target Selene standard library version (roblox vs. roblox-cli)? | Human (Selene configuration) |

---

## Potential Risks

| # | Risk | Severity | Mitigation |
|---|---|---|---|
| 1 | **TestEZ is deprecated** — no new features, potential future incompatibility with Luau changes | Medium | TestEZ is stable; vendor the source; migrate to successor only if breaking changes appear |
| 2 | **Roblox headless testing never materializes** — CI can only verify static properties, not runtime behavior | Medium | Studio-based testing remains manual; maximize static analysis coverage in CI |
| 3 | **ProfileStore maintainer stops updating** — Roblox DataStore API changes could break it | Low | ProfileStore is widely used; community would fork. ~2,000 lines, vendorable |
| 4 | **GoodSignal reentrancy edge case** — signal fired during signal handler creates subtle ordering bugs | Low | EventBus depth limit of 2 (EVT-07) prevents deep reentrancy chains |
| 5 | **Wally registry goes offline** — packages can't be installed fresh | Low | Use lockfile + vendored `Packages/` in git; installs are reproducible from vendored copies |
| 6 | **AI generates code for wrong library version** — Promise v4 vs v3 API differences | Low | Pin version in `wally.toml`; include version in AI context loading |

---

## Confidence

**Score: 92 / 100**

This stack is well-suited for a 3–5 year Roblox live-service project because:

- **Minimal runtime dependencies (3)** reduce the maintenance surface and supply-chain risk
- **Every tool is the industry standard** — new team members and AI assistants are immediately productive
- **Every technology decision aligns with the existing 88 architecture rules and 15 ADRs** — no friction between stack and architecture
- **Every choice is reversible** — no framework lock-in, no code generation dependencies, no proprietary formats
- **AI compatibility is maximized** — all chosen technologies have high training data coverage across Claude, ChatGPT, and Gemini

The 8-point gap:
- **TestEZ deprecation (-3):** The testing framework is stable but unmaintained. A successor must be evaluated if Luau breaks backwards compatibility
- **No CI testing (-3):** Cannot run Roblox game tests in GitHub Actions without a headless runtime. Critical tests remain manual
- **Tune constants still unset (-2):** 6 gameplay constants need human-decided values before implementation
