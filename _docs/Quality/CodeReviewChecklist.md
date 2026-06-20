# Code Review Checklist

> Professional review checklist for all code in Heroes of Hollow Reach. Every item must be verified before a feature is accepted.

---

## 1. Architecture Compliance

| # | Check | Rule |
|---|---|---|
| CR-AR01 | File begins with `--!strict` | ARCH-11 |
| CR-AR02 | Module is in the correct layer (L0–L7) per `FolderResponsibilities.md` | ARCH-02, FOLD-01 |
| CR-AR03 | No upward `require()` — only requires modules in same or lower layers | DEP-01 |
| CR-AR04 | No circular requires between modules | DEP-02 |
| CR-AR05 | Core (L4) does NOT require any Depth (L5) module | DEP-03 |
| CR-AR06 | Server modules do NOT require client modules | DEP-04 |
| CR-AR07 | Client modules do NOT require server modules | DEP-04 |
| CR-AR08 | All simulation, economy, combat, AI, persistence logic runs server-side | ARCH-01 |
| CR-AR09 | Per-player isolation: all mutable state is keyed by Player | ARCH-10 |
| CR-AR10 | No global mutable state shared across players | ARCH-10 |

## 2. Dependency Management

| # | Check | Rule |
|---|---|---|
| CR-DP01 | Dependencies are injected (passed as arguments or set during init), not hard-required across layers | DEP-05 |
| CR-DP02 | No `_G`, `shared`, or service-locator patterns | DEP-06, F-03 |
| CR-DP03 | Only approved third-party modules used (Signal, Promise, ProfileStore) | DEP-07 |
| CR-DP04 | Initialization follows the 5-phase boot order | DEP-08 |
| CR-DP05 | No module requires another module's internal state | SVC-03 |

## 3. API Contract Compliance

| # | Check | Rule |
|---|---|---|
| CR-AP01 | All public function signatures match `_docs/API/{Service}.md` | DOD-A1 |
| CR-AP02 | All public functions validate inputs (type, range, ownership) | DOD-A2 |
| CR-AP03 | No mutable internal state returned from public functions | SVC-03 |
| CR-AP04 | Return types match documented contract (no undocumented nil) | DOD-A5 |
| CR-AP05 | Lifecycle functions present: `.init(player)`, `.save(player)`, `.cleanup(player)` | SVC-05 |
| CR-AP06 | No public function has side effects not documented in the API contract | SVC-04 |
| CR-AP07 | Private functions prefixed with `_` and not exported | SVC-02 |

## 4. Data Ownership

| # | Check | Rule |
|---|---|---|
| CR-OW01 | Each mutable field has exactly one writer (single ownership) | OWN-01, ARCH-07 |
| CR-OW02 | Service only writes fields it owns per `ServiceResponsibilities.md` | OWN-02 |
| CR-OW03 | Cross-service data access uses read-only copies or EventBus payloads | OWN-03 |
| CR-OW04 | No service modifies another service's owned fields | OWN-01 |

## 5. Naming Conventions

| # | Check | Rule |
|---|---|---|
| CR-NM01 | Files use PascalCase: `HeroService.lua`, `Config.lua` | Convention |
| CR-NM02 | Functions use camelCase: `getHero()`, `addGold()` | Convention |
| CR-NM03 | Constants use UPPER_SNAKE: `MAX_HEROES`, `SIM_HZ` | Convention |
| CR-NM04 | Types use PascalCase: `Hero`, `HeroStats`, `ZoneData` | Convention |
| CR-NM05 | Enum values use PascalCase strings: `"Warrior"`, `"Resting"` | Convention |
| CR-NM06 | Boolean variables/fields use `is`/`has`/`can` prefix: `isDead`, `hasWeapon` | Convention |
| CR-NM07 | Private functions prefixed with `_`: `_calculateDamage()` | SVC-02 |

## 6. Type Safety

| # | Check | Rule |
|---|---|---|
| CR-TP01 | All public function parameters have type annotations | ARCH-11 |
| CR-TP02 | All public function return types are annotated | ARCH-11 |
| CR-TP03 | No `any` in public function signatures | ARCH-11 |
| CR-TP04 | All data shapes use `export type` from Types.lua | DOD-T1 |
| CR-TP05 | All enum values match the frozen Enums module | DOD-T2 |
| CR-TP06 | IDs are strings, not numbers | DOD-T3 |
| CR-TP07 | Persistent timestamps: `os.time()`. Runtime timestamps: `os.clock()` | DOD-T4 |
| CR-TP08 | Currency values are non-negative integers | DOD-T5 |

## 7. Error Handling

| # | Check | Rule |
|---|---|---|
| CR-ER01 | All DataStore operations wrapped in `pcall` | ERR-01 |
| CR-ER02 | `pcall` failures logged with `warn()` and relevant context | ERR-02 |
| CR-ER03 | No bare `error()` that crashes the thread — use controlled fallbacks | ERR-03 |
| CR-ER04 | Division operations guarded: `math.max(1, denominator)` | ERR-04 |
| CR-ER05 | NaN checks on decision-feeding calculations: `if x ~= x then` | ERR-05 |
| CR-ER06 | Persistence failures cascade: retry → read-only mode → warn | ERR-06, ADR-007 |

## 8. Performance

| # | Check | Rule |
|---|---|---|
| CR-PF01 | No `{}` table creation inside tick-frequency code paths | PERF-01 |
| CR-PF02 | No `string.format()` or `..` concatenation in tick-frequency paths | PERF-01 |
| CR-PF03 | No `Instance.new()` in tick-frequency code paths | PERF-01 |
| CR-PF04 | No `wait()` — use `task.wait()`, `task.defer()`, or `task.delay()` | F-04, PERF-03 |
| CR-PF05 | Caps enforced: MAX_RELATIONSHIPS, MAX_LOG_ENTRIES, hero cap | PERF-07, PERF-08 |
| CR-PF06 | Object pools used for hero Models | PERF-05 |
| CR-PF07 | Tick functions have `debug.profilebegin()`/`debug.profileend()` | PERF-06 |
| CR-PF08 | Complexity documented for every per-tick function | DOD-P5 |

## 9. Security

| # | Check | Rule |
|---|---|---|
| CR-SC01 | No gameplay logic runs on the client | ARCH-01, CTL-01 |
| CR-SC02 | Every C→S RemoteEvent validates: type, range, ownership | NET-02, NET-03 |
| CR-SC03 | Invalid C→S input silently dropped (no `error()`, no info leak) | NET-04 |
| CR-SC04 | Rate limiting on every C→S RemoteEvent | NET-05 |
| CR-SC05 | No RemoteFunctions used for gameplay | NET-01, F-20 |
| CR-SC06 | Server-only config values NOT in ReplicatedStorage | ADR-009 |
| CR-SC07 | No `loadstring()`, `getfenv()`, `setfenv()` | F-01, F-02 |
| CR-SC08 | MarketplaceService calls server-side only (ProcessReceipt, UserOwnsGamePassAsync) | CTL-03 |

## 10. Memory Management

| # | Check | Rule |
|---|---|---|
| CR-MM01 | All event connections cleaned up in `.cleanup(player)` | SVC-06 |
| CR-MM02 | No connection leaks — every `:Connect()` has a matching `:Disconnect()` or cleanup path | SVC-06 |
| CR-MM03 | Collections bounded by caps (relationships ≤ 8, log entries ≤ 200) | PERF-07, PERF-08 |
| CR-MM04 | No references to player data held after `.cleanup(player)` completes | SVC-07 |
| CR-MM05 | Tables cleared/niled on cleanup, not just emptied | PERF-04 |

## 11. Networking

| # | Check | Rule |
|---|---|---|
| CR-NT01 | StateReplicator uses dirty-set/flush, not per-change events | NET-06, ADR-008 |
| CR-NT02 | Only UI-facing fields in replication payload (id, hp, state, x, z, moodBand) | ADR-008 |
| CR-NT03 | Client never directly reads server state — only consumes RemoteEvent payloads | CTL-02 |
| CR-NT04 | Server never calls client RemoteFunctions | NET-01 |
| CR-NT05 | Payload size within budget (< 2 KB for HeroBatchUpdate at 30 heroes) | ADR-008 |

## 12. Testing

| # | Check | Rule |
|---|---|---|
| CR-TS01 | Every public function has at least one positive-path test | DOD-X1 |
| CR-TS02 | Invalid input tests for every public function | DOD-X2 |
| CR-TS03 | EventBus events verified against payload catalog | DOD-X3 |
| CR-TS04 | Persistent fields survive save → load round-trip | DOD-X4 |
| CR-TS05 | Edge cases tested: zero, max, empty table, nil optional, NaN | DOD-X5 |

## 13. Documentation

| # | Check | Rule |
|---|---|---|
| CR-DC01 | API contract in `_docs/API/` matches implementation | DOD-D1 |
| CR-DC02 | Data schemas in `_docs/Data/` match implementation | DOD-D2 |
| CR-DC03 | New EventBus events documented in `_docs/API/EventBus.md` | DOD-D3 |
| CR-DC04 | New Config constants documented in `_docs/Data/Config.md` | DOD-D4 |

## 14. Maintainability & Readability

| # | Check | Rule |
|---|---|---|
| CR-MN01 | No comments explaining WHAT (identifiers should be self-documenting) | DOD-C2 |
| CR-MN02 | Comments exist only for non-obvious WHY | DOD-C3 |
| CR-MN03 | No TODO/FIXME without a linked issue or documented plan | DOD-C4 |
| CR-MN04 | Functions are ≤ 50 lines (extract helpers beyond this) | Convention |
| CR-MN05 | No deeply nested conditionals (≤ 3 levels) — use early returns | Convention |
| CR-MN06 | No magic numbers — use named constants from Config | ARCH-04 |
| CR-MN07 | No dead code — unused functions, unreachable branches, commented-out blocks | Convention |

## 15. Forbidden Patterns

| # | Forbidden Pattern | Rule |
|---|---|---|
| CR-FB01 | `loadstring()` | F-01 |
| CR-FB02 | `getfenv()` / `setfenv()` | F-02 |
| CR-FB03 | `_G` / `shared` for state | F-03 |
| CR-FB04 | `wait()` — use task library | F-04 |
| CR-FB05 | `Instance.new()` in tick loops | F-05 |
| CR-FB06 | `string.format()` in tick loops | F-06 |
| CR-FB07 | Metatables on data tables (`__index`, `setmetatable`) | F-07, ARCH-03 |
| CR-FB08 | Class hierarchies on game data | F-08, CMP-01 |
| CR-FB09 | Direct cross-service field mutation | F-09, OWN-01 |
| CR-FB10 | Upward layer requires | F-10, DEP-01 |
| CR-FB11 | Circular module dependencies | F-11, DEP-02 |
| CR-FB12 | Core→Depth requires | F-12, DEP-03 |
| CR-FB13 | Client-side authority over gameplay | F-13, ARCH-01 |
| CR-FB14 | Per-change RemoteEvents (unbatched replication) | F-14, NET-06 |
| CR-FB15 | Raw DataStore API (use ProfileStore) | F-15, ARCH-08 |
| CR-FB16 | Multiple DataStore keys per player | F-16, ADR-007 |
| CR-FB17 | Service-locator pattern | F-17, DEP-06 |
| CR-FB18 | `any` in public signatures | F-18, ARCH-11 |
| CR-FB19 | Synchronous HTTP in tick loops | F-19 |
| CR-FB20 | RemoteFunctions for gameplay | F-20, NET-01 |
| CR-FB21 | `print()` in production code | F-21 |
| CR-FB22 | Bare `error()` in production code | F-22, ERR-03 |

---

## Review Verdict

| Verdict | Meaning |
|---|---|
| **APPROVED** | All checks pass. Feature meets quality standards. |
| **APPROVED WITH NOTES** | Minor issues that don't affect correctness. Must be addressed before next review. |
| **REQUEST CHANGES** | Blocking issues found. Must be fixed and re-reviewed. |
| **REJECT** | Fundamental architecture violation or security issue. Requires redesign. |
