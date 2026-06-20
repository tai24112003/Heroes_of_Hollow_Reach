# ADR-009: Config-Driven Design with Client/Server Split

## Status

**Accepted**

---

## Context

The game has 35+ tunable constants: tick rates, combat multipliers, economy thresholds, mood modifiers, equipment scoring weights, spawn intervals, save intervals. Scattered across service files as magic numbers, these values are ungreppable, undocumented, impossible to tune without reading every file, and easy to duplicate with inconsistent values. Additionally, the original design placed all config in `ReplicatedStorage` — making every threshold readable by exploiters, including security-sensitive values like `BUY_THRESHOLD` and `MIN_VALUE_RATIO`.

---

## Decision

Every tunable constant lives in one of two config modules. No gameplay-relevant number may appear as a literal in service code.

1. **`ReplicatedStorage/Shared/Config.lua`** — Client-safe values. Display-relevant thresholds, fair-price bands, UI hints. Readable by both client and server.
2. **`ServerScriptService/ServerConfig.lua`** — Server-only values. Security-sensitive thresholds: BUY_THRESHOLD, MIN_VALUE_RATIO, retreat percentages, fame formulas, combat multipliers. Not accessible to clients.

Both modules return `table.freeze()`-ed tables. Values are never mutated at runtime in MVP.

**Classification rule:** If an exploiter knowing this value could gain an advantage, it goes in ServerConfig. If the client needs the value for display, it goes in Config.

---

## Alternatives Considered

### 1. Single Config in ReplicatedStorage (Original Design)

All constants in one module, shared with the client.

**Rejected because:** The original TDD/13 design. An exploiter with all thresholds can reverse-engineer exact pricing strategies, know exact retreat percentages, and calculate optimal exploitation paths. While the server remains authoritative, threshold visibility enables more sophisticated exploitation. RISK-M6 flagged this as a Medium security risk.

### 2. Inline Constants in Each Service

Each service defines its own constants at the top of the file.

**Rejected because:** Duplication: `WEAR_PER_HUNT` might be defined in both CombatService and EquipmentAI with different values. Ungovernable: a balance pass requires reading every service file. Undocumented: AI assistants and designers can't find a single file with all tunable values.

### 3. Remote Configuration (Live Tuning via DataStore)

Store config in a DataStore and load it at server start. Change values without redeploying.

**Rejected because:** Premature complexity. Live tuning requires a config management UI, versioning, rollback, and validation — none of which exist or are needed for MVP. A code-level config file iterated via Rojo is sufficient. Live tuning can be added later by making Config.lua read from a DataStore key at init.

---

## Consequences

**Advantages:**
- One file to audit for all tunables. One file to diff for balance changes.
- Zero magic numbers in service code — every tunable is greppable by name.
- Security-sensitive values invisible to exploiters.
- AI assistants can modify balance by editing one file, not 17 service files.
- `table.freeze()` prevents accidental runtime mutation.

**Trade-offs:**
- Two config files instead of one — developers must know which file holds each constant.
- Client cannot display server-only thresholds. If the UI needs to show a "buy threshold hint," a derived/approximate value must be placed in client Config.
- 6 constants are marked "tune" with no defaults — they must be given provisional values before implementation.

**Limitations:**
- No live tuning without server restart in MVP.
- Adding a new constant requires editing the config file AND documenting it in `_docs/Data/Config.md`.

**Future risks:**
- If the constant count grows beyond 100, a single flat table becomes unwieldy. May need to organize by subsystem (Config.Combat, Config.Economy).
- "Tune" constants without defaults could be 0 or nil at runtime, causing division-by-zero or dead features.

---

## Impact

**Affected services:** All services read from Config or ServerConfig. No service stores its own tunable constants.

**Affected data:** `_docs/Data/Config.md` — 35 constants documented with defaults, categories, and sensitivity classification.

**Affected APIs:** All API contracts reference Config constants by name (e.g., "uses `WEAR_PER_HUNT` from Config").

**Affected documentation:** `_docs/Standards/ArchitectureRules.md` — ARCH-04, F-03 (forbidden: magic numbers), F-09 (forbidden: hardcoded configuration).

**Affected milestones:** M1 (F-03 Config Module). M6 ("tune" constants given tested defaults).

---

## Future Reconsideration

Revisit if:
- Live tuning becomes necessary for playtesting (load config from DataStore at init).
- Constant count exceeds 100 (split into subsystem config tables).
- A remote config service (like Roblox's planned feature flags) becomes available.

---

## References

- `_docs/Standards/ArchitectureRules.md` — ARCH-04, F-03, F-09
- `_docs/Data/Config.md` — All 35 constants with categories
- `_docs/Audit/ArchitectureRiskAssessment.md` — RISK-M6 (Config security), RISK-L2 ("tune" values)
- `_docs/Engineering/FeatureImplementationOrder.md` — F-03 (Config Module)
