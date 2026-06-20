# ADR-015: Strict Luau Typing (`--!strict`)

## Status

**Accepted**

---

## Context

Luau supports multiple type-checking modes: `--!nocheck` (no type checking), `--!nonstrict` (only check annotated code), and `--!strict` (full type checking with inference). Without strict typing, function parameters are untyped, field access is unchecked, and type errors surface at runtime — often as `attempt to index nil` deep in a tick loop. The project aims for AI-assisted development, where type annotations dramatically improve code generation accuracy and reduce hallucinated field names.

---

## Decision

All Luau files use `--!strict` mode. All public functions have typed parameters and return types. All data shapes use `export type`. No `any` in public interfaces.

```lua
--!strict
export type Hero = {
    id: string,
    class: string,
    level: number,
    stats: HeroStats,
    -- ...
}

function HeroService.tick(hero: Hero, dt: number): ()
    -- Luau validates hero.stats.hp exists, dt is a number, etc.
end
```

---

## Alternatives Considered

### 1. `--!nonstrict` (Default Luau Mode)

Only check explicitly annotated code. Untyped code is treated as `any`.

**Rejected because:** In nonstrict mode, forgetting a type annotation silently disables checking for that function. A function like `function tick(hero, dt)` accepts any argument without error. This defeats the purpose of typing — coverage depends on developer discipline, which erodes over time. Strict mode makes missing annotations an error, ensuring coverage.

### 2. `--!nocheck` with Runtime Assertions

Disable type checking entirely. Use runtime `assert(typeof(...))` calls for validation.

**Rejected because:** Runtime assertions catch errors at execution time, not analysis time. A type error in a rarely-executed code path (e.g., prestige reset) may not be caught until a player triggers it in production. Strict typing catches it immediately during development. Runtime assertions also add performance overhead in hot paths.

### 3. TypeScript via roblox-ts

Use TypeScript with full type system, compiled to Luau.

**Rejected because:** roblox-ts adds a compilation step, a different language syntax, and a dependency on the roblox-ts toolchain. Debugging compiled output is harder than debugging source Luau. The community tooling (Rojo, TestEZ) is designed for Luau, not TypeScript. The benefits of TypeScript's type system are largely matched by Luau `--!strict` for this project's needs.

---

## Consequences

**Advantages:**
- Type errors caught at analysis time, not runtime.
- Field access validation: `hero.stts.hp` (typo) is a compile error, not a runtime `nil`.
- AI code generation produces dramatically more correct code with typed context.
- Self-documenting: type annotations replace the need for many comments.
- Refactoring is safer: renaming a field flags all callsites.

**Trade-offs:**
- More verbose: every function must declare parameter and return types.
- Type system limitations: Luau's type narrowing is less sophisticated than TypeScript's. Some patterns require type casts.
- Third-party libraries (Signal, Promise, ProfileStore) may not have perfect type annotations, requiring `:: any` casts at boundaries.

**Limitations:**
- Luau's type system cannot express some patterns (exact table shapes with optional keys, discriminated unions on string fields). These require runtime validation alongside type annotations.
- `--!strict` is file-local — a module can opt out by using `--!nonstrict`. Convention must prevent this.

**Future risks:**
- As Luau's type system evolves, some patterns may become expressible that currently require workarounds.
- Type annotations must be maintained alongside code changes — stale types are worse than no types.

---

## Impact

**Affected services:** Every `.lua` file must start with `--!strict`.

**Affected data:** All 19 types use `export type` in Types.lua. All API parameters are typed.

**Affected APIs:** Every API contract specifies typed signatures.

**Affected documentation:** `_docs/Standards/ArchitectureRules.md` — ARCH-11. `_docs/Data/DataDictionary.md` — type conventions.

**Affected milestones:** M1 (F-02 Types module — defines all types). All subsequent milestones must maintain strict mode.

---

## Future Reconsideration

Revisit if:
- Luau introduces a better type system mode that supersedes `--!strict`.
- roblox-ts becomes the standard toolchain and the community shifts to TypeScript.
- Type annotation maintenance cost exceeds the bug-prevention benefit (unlikely at this project's scale).

---

## References

- `_docs/Standards/ArchitectureRules.md` — ARCH-11
- `_docs/Data/DataDictionary.md` — Type conventions, naming rules
- `_docs/Data/Hero.md` — Example typed data structure
- `_docs/Engineering/CodeGenerationGuide.md` — Coding conventions (strict mode requirement)
