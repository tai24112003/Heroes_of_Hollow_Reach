# ADR-012: Plain Tables Over OOP for Game Data

## Status

**Accepted**

---

## Context

Heroes are the central entity — the game simulates tens to hundreds of them per player. Each hero has 20+ fields (stats, state, equipment, mood, goals, relationships). The data model choice (OOP class hierarchies vs. plain tables) affects iteration speed, serialization cost, debugging clarity, and AI code generation accuracy. Luau has no native class system — any OOP is simulated via `setmetatable()` chains, which have hidden costs.

---

## Decision

Heroes, items, goals, parties, relationships, and all game entities are plain data tables with typed fields. No metatables, no class hierarchies, no method dispatch. Systems operate ON data; data does not operate on itself.

```lua
-- CORRECT: plain table, external function
export type Hero = {
    id: string,
    class: string,
    level: number,
    stats: HeroStats,
    state: string,
    -- ... 15+ more fields
}

function HeroService.tick(hero: Hero, dt: number): ()
    -- operates on hero data
end

-- FORBIDDEN: OOP with metatables
local Hero = {}
Hero.__index = Hero
function Hero.new(...) return setmetatable({...}, Hero) end
function Hero:tick(dt) ... end
```

This applies to all 19 documented data types and 14 enums.

---

## Alternatives Considered

### 1. OOP with Metatables

Define a Hero class with `setmetatable()`, methods, and potential inheritance (Warrior extends Hero).

**Rejected because:**
- **Serialization:** Metatables are lost on DataStore save/load. A hero saved as a plain table loads without its methods — calling `hero:tick()` on a loaded hero crashes. The workaround (re-attach metatables on load) is fragile and a common source of bugs.
- **Iteration cost:** `setmetatable()` adds a per-instance indirection. With 30+ heroes ticked every cycle, plain table field access (`hero.stats.hp`) is measurably faster than method dispatch through `__index` chains.
- **GC pressure:** Each metatable link is an additional reference the garbage collector must trace.
- **Debugging:** Inspecting a plain table shows all fields. Inspecting an OOP object shows a proxy table with a metatable chain — harder to read in Roblox's output/debugger.
- **AI reliability:** AI code generators produce more correct code with typed plain tables than with metatable-based classes, because the data shape is explicit in the type annotation.

### 2. Entity-Component-System (ECS)

Use an ECS framework where heroes are entities and stats/equipment/mood are components.

**Rejected because:** ECS pays off at thousands of entities with dynamic component sets. This game has tens to low hundreds of heroes with a fixed schema (every hero has the same fields). A flat table with 20 fields is faster to iterate and simpler to serialize than an entity with 8 component attachments. Roblox has no standard ECS framework.

### 3. Functional Records (Immutable + Transform Functions)

Heroes are immutable records. Every modification creates a new copy.

**Rejected because:** Luau has no efficient copy-on-write semantics. Creating a new hero table (20+ fields) every time HP changes in a tick loop generates enormous GC pressure. Immutability is a good principle but impractical at this performance scale.

---

## Consequences

**Advantages:**
- Trivial serialization: hero tables go directly into DataStore without transformation.
- Fast iteration: no metatable indirection in hot tick loops.
- Type safety: `export type Hero` gives full field visibility to the Luau type checker.
- Debuggable: `print(hero)` shows all fields immediately.
- AI-friendly: typed tables are unambiguous for code generation.

**Trade-offs:**
- No method dispatch: all functions must explicitly take the entity as a parameter (`HeroService.tick(hero, dt)` instead of `hero:tick(dt)`).
- No inheritance: shared behavior between Warrior/Archer/Mage is handled by class-based stat lookups in Data/Classes.lua, not by class hierarchies.
- No encapsulation: hero fields are accessible to any code that has a reference. Ownership is enforced by convention (OWN-01), not by access control.

**Limitations:**
- Adding a new field to Hero requires updating the type definition, save template, and any services that read/write the field.
- Polymorphism (different behavior by class) uses conditional checks (`if hero.class == "Warrior"`) instead of virtual dispatch.

**Future risks:**
- If hero complexity grows significantly (50+ fields, deep nesting), the flat table model may become unwieldy.
- If dynamic component sets are needed (heroes gaining/losing capabilities at runtime), ECS may become appropriate.

---

## Impact

**Affected services:** All services that handle game entities. Especially HeroService, CombatService, EquipmentAI.

**Affected data:** All 19 types in `_docs/Data/` are plain tables. All 14 enums are frozen string tables.

**Affected APIs:** All public APIs use typed parameters and return types referencing Types.lua.

**Affected documentation:** `_docs/Standards/ArchitectureRules.md` — ARCH-03, CMP-01, F-15 (forbidden: metatables for hero/item data).

**Affected milestones:** M1 (F-02 Types module defines all types as plain tables).

---

## Future Reconsideration

Revisit if:
- Hero complexity exceeds 50 fields and a structural organization is needed beyond flat tables.
- Roblox introduces native typed class support with serialization.
- ECS framework adoption becomes standard in Roblox development with proven DataStore integration.

---

## References

- `_docs/Standards/ArchitectureRules.md` — ARCH-03, CMP-01, CMP-02, F-15
- `_docs/Data/DataDictionary.md` — Serialization rules, nil policy
- `_docs/Data/Hero.md` — 20+ field hero type definition
- `_docs/Engineering/CodeGenerationGuide.md` — F-02 implementation notes
