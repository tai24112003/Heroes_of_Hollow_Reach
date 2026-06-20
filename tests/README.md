# Tests — Heroes of Hollow Reach

Test infrastructure for Heroes of Hollow Reach.

Unit tests run via Lune (Luau runtime, no Roblox required).
Integration, performance, and stress tests run in Roblox Studio.

---

## Directory Structure

| Directory | Contents | Runner |
|---|---|---|
| `unit/` | Pure function tests — no Roblox APIs required | Lune |
| `integration/` | Multi-service lifecycle tests | Studio or Lune + mocks |
| `performance/` | Tick budget verification under load | Studio + MicroProfiler |
| `stress/` | Exploit-resistance and rate-limit validation | Studio |
| `fixtures/` | Reusable pre-built data tables (Hero, SaveProfile, etc.) | Shared by all test types |
| `mock/` | Test doubles for Roblox-only APIs (DataStore, RemoteEvent) | Shared by unit and integration |

---

## Naming Convention

```
unit/           {ServiceName}_test.luau         e.g. CombatService_test.luau
integration/    {Feature}Lifecycle_test.luau     e.g. HeroLifecycle_test.luau
performance/    {Target}_test.luau               e.g. SimulationBudget_test.luau
stress/         {Scenario}_stress.luau           e.g. RateLimit_stress.luau
fixtures/       {TypeName}Fixture.luau           e.g. HeroFixture.luau
mock/           Mock{Name}.luau                  e.g. MockDataStore.luau
```

---

## Definition of Done Requirements

Each service must pass checks X1–X5 before its milestone is marked complete:

- **X1** Unit test covers all documented public functions
- **X2** Integration test covers player join / leave lifecycle
- **X3** Performance test validates stated load budget (e.g. < 4ms at 30 heroes)
- **X4** Regression test covers known edge cases
- **X5** Security test validates that RemoteEvent handlers reject invalid input

See `_docs/Quality/DefinitionOfDone.md` for the complete requirements per milestone.

---

## Performance Budgets Under Test

| Check | Target | Source |
|---|---|---|
| Simulation tick at 30 heroes | < 4ms | PC-CPU01 |
| HeroBatchUpdate payload size | < 2 KB | PC-REP02 |
| Profile size at 30 heroes | < 100 KB | PC-MEM05 |
| Rate-limit: rapid C→S events | Silently dropped | SC-RL04 |

See `_docs/Quality/PerformanceChecklist.md` for the full budget table.

---

## Running Tests

```sh
# Unit tests (once implemented)
lune run tests/unit/

# Build and open in Studio for integration/performance/stress
rojo build default.project.json --output build/test.rbxl
```

Tests are not yet implemented. See `_docs/Audit/RepositoryMigrationPlan.md` for the testing roadmap.
