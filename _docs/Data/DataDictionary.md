# Data Dictionary — Global Conventions

> Canonical naming, typing, and serialization rules for all data in Heroes of Hollow Reach.
> Every schema document in `_docs/Data/` follows these conventions.

---

## Naming Rules

| Convention | Applies To | Example |
|---|---|---|
| camelCase | Field names in all data types | `heroId`, `maxHp`, `stateStartTime` |
| PascalCase | Type names, enum values, class names | `Hero`, `ItemInstance`, `HeroState.Resting` |
| UPPER_SNAKE_CASE | Config constants | `BUY_THRESHOLD`, `WEAR_PER_HUNT` |
| kebab-case | Never used | — |
| Singular nouns | Field names for single values | `class`, `personality`, `mood` |
| Plural nouns | Field names for collections | `traits`, `skills`, `goals`, `memberIds` |

**Rule:** A field name must be self-describing. Reading `hero.mood` should immediately convey what the field contains. Avoid abbreviations except universally understood ones (`hp`, `atk`, `def`, `xp`, `id`).

---

## Primitive Type Aliases

Luau types used throughout all schemas:

| Alias | Luau Type | Meaning | Example |
|---|---|---|---|
| `string` | `string` | UTF-8 text | `"Kaela"`, `"iron_sword"` |
| `number` | `number` | IEEE 754 double (Luau only has this) | `42`, `0.95`, `3.14` |
| `integer` | `number` | Whole number (enforced by validation, not by Luau type system) | `1`, `100`, `0` |
| `boolean` | `boolean` | true / false | `true` |
| `table` | `{}` | Luau table (array or map) | `{}`, `{1,2,3}` |
| `nil` | `nil` | Absence of value | `nil` |

**Note:** Luau has no native `integer` type. Fields documented as `integer` must be validated with `math.floor(x) == x` at write boundaries.

---

## ID Conventions

| Convention | Format | Example | Used For |
|---|---|---|---|
| Entity IDs | `HttpService:GenerateGUID(false)` or incremented counter | `"a1b2c3d4"` | Hero IDs, Party IDs |
| Template IDs | snake_case descriptive string | `"iron_sword"`, `"shadow_marsh"` | Item templates, Zone IDs, Monster IDs, Dungeon IDs |
| Player IDs | Roblox `Player.UserId` (number) | `123456789` | Player identification |
| Building IDs | snake_case descriptive string | `"weaponsmith"`, `"hospital"` | Building types |
| Recipe IDs | snake_case descriptive string | `"craft_iron_sword"` | Crafting recipes |
| Goal template IDs | snake_case descriptive string | `"slay_wolves"`, `"earn_gold"` | Goal templates |

**Rule:** Entity IDs (generated at runtime) use opaque strings. Template IDs (authored in data files) use human-readable snake_case strings.

---

## Enum Conventions

Enums are PascalCase string values, never numeric indices. Luau has no native enum type; use frozen string-keyed tables.

```lua
local HeroState = table.freeze({
    Resting = "Resting",
    Shopping = "Shopping",
    Travelling = "Travelling",
    Hunting = "Hunting",
    Retreating = "Retreating",
    Hospitalized = "Hospitalized",
})
```

**Why strings over numbers:** String enums are self-documenting in DataStore saves, debug logs, and RemoteEvent payloads. `hero.state = "Hunting"` is readable; `hero.state = 3` is not.

---

## Reference Conventions

| Pattern | Meaning | Example |
|---|---|---|
| `fooId: string` | Foreign key referencing another entity by ID | `hero.stateData.zoneId` references a Zone |
| `fooIds: { string }` | Array of foreign keys | `party.memberIds` references multiple Heroes |
| `foo: FooType` | Embedded/composed sub-object | `hero.stats: HeroStats` |
| `foos: { FooType }` | Array of embedded sub-objects | `hero.goals: { Goal }` |
| `foos: { [string]: FooType }` | Map of sub-objects keyed by ID | `hero.relationships: { [string]: RelData }` |

**Rule:** References to other entities use ID strings, never direct table references in persistent data. Runtime references may hold live table references for performance, but persistent data always uses IDs.

---

## Timestamp Conventions

| Convention | Type | Source | Precision | Example |
|---|---|---|---|---|
| Wall clock time | `integer` | `os.time()` | Seconds since epoch | `1719792000` |
| Monotonic time | `number` | `os.clock()` | Seconds since server start | `245.031` |

**Rule:** Use `os.time()` for timestamps that persist across sessions (event log entries, last-save times). Use `os.clock()` for timestamps that measure duration within a session (stateStartTime, stuck detection). Never persist `os.clock()` values — they are meaningless after server restart.

---

## Currency Conventions

| Currency | Type | Unit | Minimum | Maximum | Precision |
|---|---|---|---|---|---|
| Gold (hero) | `integer` | 1 gold | 0 | 999,999 | Whole numbers only |
| Gold (player) | `integer` | 1 gold | 0 | 9,999,999 | Whole numbers only |
| Legacy Points | `integer` | 1 LP | 0 | No cap | Whole numbers only |
| Fame | `integer` | 1 fame | 0 | 1,000 | Whole numbers only |

**Rule:** All currency values are non-negative integers. No fractional gold.

---

## Coordinate Conventions

| Context | Type | Format | Example |
|---|---|---|---|
| Hero position (server) | `{ X: number, Z: number }` | 2D ground plane | `{ X = 150.5, Z = -42.3 }` |
| Hero position (replicated) | `number, number` | Flat fields `x`, `z` in batch | `x = 150.5, z = -42.3` |
| Building position | `{ X: number, Z: number }` | Grid-snapped | `{ X = 10, Z = 20 }` |

**Rule:** Y-axis (height) is not tracked in data — Roblox terrain handles visual height. Server simulation is 2D on the XZ plane.

---

## Serialization Rules

### What Persists

Only data explicitly marked `Persistent: Yes` in schema documents is written to DataStore. Runtime-only state (Party tables, dirty sets, accumulator values) is never persisted.

### Serialization Format

All persistent data serializes to plain Luau tables compatible with `ProfileStore:Reconcile()`. No metatables, no functions, no userdata, no Instance references.

### Size Budget

Roblox DataStore limit: **4 MB per key**. Target profile size: **< 100 KB**. At 30 heroes with full equipment, goals, and relationships, estimated profile size is ~50–80 KB.

### Nil Policy

| Context | Rule |
|---|---|
| Optional fields | Use `nil` (field absent from table). Never use sentinel values like `""` or `-1` for "no value" |
| Empty arrays | Use `{}` (empty table), not `nil` |
| Empty maps | Use `{}` (empty table), not `nil` |
| Default values | ProfileStore template defines defaults. `nil` fields are reconciled to their default on load |

### Forbidden in Persistent Data

| Forbidden | Reason | Alternative |
|---|---|---|
| Instance references | Cannot serialize | Store by template ID or position |
| Functions | Cannot serialize | Use string keys that map to functions |
| Metatables | Lost on serialize/deserialize | Plain tables only |
| `os.clock()` values | Meaningless after restart | Use `os.time()` or duration in seconds |
| Circular references | Infinite serialization | Flatten with IDs |

---

## Schema Versioning

Every save profile carries a `schemaVersion: integer` field. When the schema changes:

1. Increment `CURRENT_SCHEMA_VERSION` in DataService.
2. Write a migration function `migrateVN_to_VN1(profile)` that transforms old data to new shape.
3. On load, apply all pending migrations sequentially.
4. ProfileStore template defines the current schema's default values.

**Rule:** Migrations must be additive — add fields with defaults, rename fields with copy-and-delete. Never delete data without copying it somewhere first.

---

## Field Documentation Standard

Every field in every schema document uses this table format:

| Column | Description |
|---|---|
| Field | camelCase field name |
| Type | Luau type annotation |
| Description | What the field represents |
| Required | Yes / No (optional fields may be nil) |
| Default | Value assigned on creation |
| Mutable | Yes (changes at runtime) / No (set once at creation) |
| Persistent | Yes (saved to DataStore) / No (runtime only) |
| Replicated | Yes (sent to client) / No (server only) |
| Indexed | Yes (frequently used for lookups) / No |
| Nullable | Yes (can be nil) / No (must always have a value) |
| Validation | Constraints on legal values |
| Max Size | Maximum length or count |
| Example | A concrete example value |
