# Security Checklist

> Mandatory security review for all code in Heroes of Hollow Reach. Based on server-authoritative model (ADR-001), RemoteEvent-only networking (ADR-014), and trust boundary analysis from `_docs/Architecture/Networking.md`.

---

## Trust Model

**Trust boundary:** The network. Everything from the client is untrusted. The server is the sole authority over all gameplay state.

```
TRUSTED (Server)                    UNTRUSTED (Client)
├── SimulationService               ├── TownRenderer
├── HeroService                     ├── EventLogUI
├── CombatService                   ├── ShopUI
├── EconomyService                  └── All player input
├── DataService
├── All L4/L5 Services
└── Config / ServerConfig
```

---

## 1. Server Authority

| # | Check | Rule | Severity |
|---|---|---|---|
| SC-SA01 | ALL gameplay state computed server-side | ARCH-01 | Critical |
| SC-SA02 | Client sends ONLY intentions (SetItemPrice, QueueCraft, UpgradeBuilding) | CTL-01 | Critical |
| SC-SA03 | Client NEVER modifies Hero, Town, Economy, Combat, or Inventory state | ARCH-01 | Critical |
| SC-SA04 | Server pushes state to client via RemoteEvents only | ADR-014 | Critical |
| SC-SA05 | No gameplay RemoteFunctions (client cannot block server) | NET-01, F-20 | Critical |
| SC-SA06 | Client rendering is cosmetic only — no gameplay decisions | CTL-02 | High |

---

## 2. Input Validation (C→S RemoteEvents)

Every C→S RemoteEvent handler MUST validate ALL arguments in this order:

| # | Validation Step | Implementation | Rule |
|---|---|---|---|
| SC-IV01 | **Type check** — every argument is the expected Luau type | `typeof(arg) == "string"` etc. | NET-02 |
| SC-IV02 | **Nil check** — required arguments are non-nil | `if arg == nil then return end` | NET-02 |
| SC-IV03 | **Range check** — numeric values within valid bounds | `arg >= MIN and arg <= MAX` | NET-03 |
| SC-IV04 | **Enum check** — string values are valid enum members | `Enums.Class[arg] ~= nil` | NET-03 |
| SC-IV05 | **Ownership check** — player can only affect their own state | `hero.ownerId == player.UserId` | NET-03 |
| SC-IV06 | **Existence check** — referenced entities exist | `heroes[heroId] ~= nil` | NET-03 |
| SC-IV07 | **State check** — action is valid in current state | Hero is in correct FSM state for action | Derived |

### Per-Remote Validation Requirements

| Remote | Type Check | Range Check | Ownership | State Check |
|---|---|---|---|---|
| **SetItemPrice** | itemId: string, price: number | price ≥ 0, price ≤ MAX_PRICE | Item is in player's shop | Shop is operational |
| **QueueCraft** | recipeId: string | Recipe exists in CraftingData | Player has required materials | Craft queue not full |
| **UpgradeBuilding** | buildingId: string | Building exists in BuildingData | Building is in player's town | Player has enough gold |

---

## 3. Exploit Resistance

| # | Check | Attack Vector | Mitigation | Rule |
|---|---|---|---|---|
| SC-EX01 | Gold injection | Client fires fake gold-granting event | Gold only enters via monster drops (server-calculated) | ARCH-01 |
| SC-EX02 | Item duplication | Client fires purchase event multiple times | Server deducts gold atomically, validates stock | EconomyService ownership |
| SC-EX03 | Stat manipulation | Client sends modified hero stats | Stats are server-owned, never read from client | OWN-01 |
| SC-EX04 | Speed hack | Client sends rapid movement | Movement is server-calculated (position lerp) | ARCH-01 |
| SC-EX05 | Free healing | Client fires healing event | Hospital timer is server-managed | HeroService ownership |
| SC-EX06 | Free items | Client fires item-grant event | Items only created by loot drops or crafting (server) | CombatService, CraftingService |
| SC-EX07 | Skip hospital | Client fires state-change event | FSM transitions validated server-side | ADR-006 |
| SC-EX08 | Other-player manipulation | Client fires event with another player's ID | Ownership check on every remote handler | NET-03 |
| SC-EX09 | Data corruption | Client sends NaN, Inf, huge tables | Type + range validation rejects bad data | NET-02, NET-03 |
| SC-EX10 | Memory exhaustion | Client sends massive string/table payloads | Argument size limits enforced | NET-02 |

---

## 4. RemoteEvent Security

| # | Check | Rule | Severity |
|---|---|---|---|
| SC-RE01 | No `RemoteFunction` used for gameplay (only RemoteEvents) | NET-01 | Critical |
| SC-RE02 | All RemoteEvent arguments validated before processing | NET-02 | Critical |
| SC-RE03 | Invalid input SILENTLY discarded — no `error()`, no info leak | NET-04 | High |
| SC-RE04 | Server never reveals internal state in error messages | NET-04 | High |
| SC-RE05 | RemoteEvent handlers do NOT trust client-provided IDs without verification | NET-03 | Critical |
| SC-RE06 | Exactly 3 C→S remotes and 3 S→C remotes in MVP | ADR-014 | Medium |

---

## 5. Rate Limiting

| # | Check | Target | Rule |
|---|---|---|---|
| SC-RL01 | Every C→S RemoteEvent has rate limiting | All 3 remotes | NET-05 |
| SC-RL02 | Normal rate: ≤ 10 events/sec per player per remote | Configurable via ServerConfig | NET-05 |
| SC-RL03 | Slow rate: ≤ 1 event/5sec for expensive operations | Configurable via ServerConfig | NET-05 |
| SC-RL04 | Rate-limited events silently dropped (no error to client) | No feedback to exploiter | NET-04 |
| SC-RL05 | Rate limit state is per-player (not global) | One player's spam doesn't affect others | ARCH-10 |
| SC-RL06 | Rate limit state cleaned up on player leave | No memory leak from tracking departed players | SVC-07 |

---

## 6. Data Validation

| # | Check | Validation | Rule |
|---|---|---|---|
| SC-DV01 | String arguments: type check + length limit | `typeof(s) == "string" and #s <= MAX_LEN` | NET-02 |
| SC-DV02 | Number arguments: type + finite + range | `typeof(n) == "number" and n == n and n >= MIN and n <= MAX` | NET-02, ERR-05 |
| SC-DV03 | Table arguments: type + size limit + field validation | `typeof(t) == "table" and #t <= MAX_SIZE` + per-field checks | NET-02 |
| SC-DV04 | No `Instance` values accepted from client RemoteEvents | Instances can be spoofed — use string IDs | Convention |
| SC-DV05 | Boolean arguments: type check | `typeof(b) == "boolean"` | NET-02 |
| SC-DV06 | NaN/Inf rejection | `n ~= n` (NaN check), `math.abs(n) ~= math.huge` | ERR-05 |

---

## 7. Trust Boundaries

| # | Check | Rule | Severity |
|---|---|---|---|
| SC-TB01 | `ServerConfig.lua` is in ServerScriptService (NOT ReplicatedStorage) | ADR-009 | High |
| SC-TB02 | `Config.lua` in ReplicatedStorage contains ONLY client-safe values | ADR-009 | High |
| SC-TB03 | Monster loot tables are server-only (prevent drop rate snooping) | Convention | Medium |
| SC-TB04 | Combat formulas are server-only (prevent damage calculation exploitation) | ARCH-01 | High |
| SC-TB05 | Hero decision algorithms are server-only (prevent AI manipulation) | ARCH-01 | Medium |
| SC-TB06 | Economy parameters (gold amounts, prices) are server-authoritative | ARCH-01 | High |
| SC-TB07 | Client receives only what it needs to render (minimal information exposure) | ADR-008 | Medium |

---

## 8. Persistence Security

| # | Check | Rule | Severity |
|---|---|---|---|
| SC-PS01 | ProfileStore with session locking (prevents dual-edit) | ADR-007 | Critical |
| SC-PS02 | Schema version checked on load — migration if outdated | ADR-007 | High |
| SC-PS03 | BindToClose saves all active profiles | ADR-007 | Critical |
| SC-PS04 | Save failure cascades to read-only mode (not data loss) | ERR-06 | High |
| SC-PS05 | ProcessReceipt is idempotent (double-processing safe) | M4 DoD | Critical |
| SC-PS06 | No raw DataStore API calls — all through ProfileStore | F-15 | High |
| SC-PS07 | Single key per player — atomic saves | F-16 | High |

---

## 9. MarketplaceService Security

| # | Check | Rule | Severity |
|---|---|---|---|
| SC-MK01 | `ProcessReceipt` handler is server-side only | CTL-03 | Critical |
| SC-MK02 | `UserOwnsGamePassAsync` checked server-side only | CTL-03 | Critical |
| SC-MK03 | Receipt processing is idempotent | M4 DoD | Critical |
| SC-MK04 | GamePass benefits applied server-side after verification | ARCH-01 | High |
| SC-MK05 | Client never self-grants premium benefits | CTL-01 | Critical |

---

## 10. Forbidden Patterns (Security-Relevant)

| # | Forbidden | Why | Rule |
|---|---|---|---|
| SC-FP01 | `loadstring()` | Remote code execution | F-01 |
| SC-FP02 | `getfenv()` / `setfenv()` | Environment manipulation | F-02 |
| SC-FP03 | `_G` / `shared` for mutable state | Global state tampering | F-03 |
| SC-FP04 | `RemoteFunction` for gameplay | Server thread blocking (DoS) | F-20 |
| SC-FP05 | Client-side `require()` of server modules | Code leak | DEP-04 |
| SC-FP06 | `HttpService:RequestAsync()` to external endpoints | Data exfiltration risk | Convention |
| SC-FP07 | Logging player-identifiable data to console | Privacy risk | Convention |

---

## Security Review Verdict

| Verdict | Meaning |
|---|---|
| **SECURE** | All security checks pass. No exploitable vectors identified. |
| **CONDITIONAL** | Minor security gaps that don't allow direct exploitation. Must be resolved before release. |
| **INSECURE** | Exploitable vulnerability found. Must be fixed immediately. Blocks release. |
