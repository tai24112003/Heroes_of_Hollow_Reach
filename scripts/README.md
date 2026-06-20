# Scripts — Heroes of Hollow Reach

Developer automation scripts. Directory structure is in place; implementations are not yet authored.

---

## Directory Structure

| Directory | Purpose | Status |
|---|---|---|
| `verify/` | Pre-commit gate: lint + format-check + Rojo sourcemap validation | Skeleton |
| `build/` | Produces `.rbxl` build artifact via Rojo | Skeleton |
| `lint/` | Selene lint pass/fail — faster than full verify | Skeleton |
| `generate/` | Code generation utilities (data file stubs, type stubs) | Skeleton |
| `bootstrap/` | First-time developer environment setup | Skeleton |

---

## Planned Implementations

### `verify/verify.sh`
Pre-commit gate. Run before every commit.
```sh
selene src/                          # lint; fail on any warning
stylua --check src/                  # format check; fail if diff exists
rojo sourcemap default.project.json  # verify project file is valid
```
Exit 1 on any failure. CI runs this on every PR.

### `build/build.sh`
Produce build artifact.
```sh
rojo build default.project.json --output build/place.rbxl
```
Output goes to `build/` which is gitignored.

### `lint/lint.sh`
Lint only (no format check). Faster feedback loop during development.
```sh
selene src/
```

### `generate/`
Planned utilities:
- `generate_data_stubs.sh` — scaffolds empty Luau data modules for Monsters, Dungeons, Buildings, Recipes
- `generate_type_stubs.sh` — generates Types.luau entries from schema files in `_docs/Data/`

### `bootstrap/bootstrap.sh`
First-time setup guide:
```sh
# 1. Install Aftman (see https://github.com/LPGhatguy/aftman)
# 2. Install project toolchain
aftman install
# 3. Install Wally packages
wally install
# 4. Verify lint passes
selene src/
```

---

See `_docs/Audit/RepositoryMigrationPlan.md` for the implementation schedule.
