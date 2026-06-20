# Service Responsibilities

Each server-side service owns one domain. No service touches another's data directly — cross-system communication goes through the Event Bus or explicit API calls.

---

## Core Services

| Service | Responsibility | Owns |
|---|---|---|
| **SimulationService** | Master tick, bucket scheduling | Tick loop, accumulator |
| **HeroService** | Hero lifecycle, FSM, zone selection, stuck detection | Hero table, state transitions |
| **SpawnerService** | Hero arrival, population cap, recruitment | Spawn timer, roll logic |
| **CombatService** | Hunt resolution, effective stats, hospitalize, wear | Combat math, monster encounters |
| **EquipmentAI** | Equipment scoring, buy decision, value gate | Score formulas, need/value checks |
| **EconomyService** | Transactions, repairs, shop stock, pricing | Gold flow, repair fees, shop state |
| **CraftingService** | Workshops, recipe queues, material consumption | Craft timers, recipe unlocks |
| **TownService** | Buildings, upgrades, town level, hero cap | Building state, upgrade gates |

---

## Depth Services

| Service | Responsibility | Owns |
|---|---|---|
| **MoodService** | Mood value, mood bands, mood modifiers | Mood state per hero |
| **RelationshipService** | Friend/Rival bonds, affinity tracking | Relationship map |
| **FameService** | Fame tracking, active effects (discounts, visitors, quests) | Fame values, town fame |
| **GoalService** | Goal assignment, progress tracking, completion | Goal state per hero |
| **EventLogService** | Typed story entries, category filtering | Log buffer (capped) |
| **PrestigeService** | Rank-S check, soft reset, Legacy Points, bonuses | Prestige eligibility, LP |

---

## Infrastructure Services

| Service | Responsibility | Owns |
|---|---|---|
| **DataService** | All DataStore I/O, session locking, schema migration | Profile data, save/load |
| **StateReplicator** | Batched hero state updates to client | Dirty set, flush timer |
| **MonetizationService** | MarketplaceService callbacks, pass verification | Purchase state |

---

## Ownership Rules

```
1. Only DataService touches DataStore.
2. Only StateReplicator fires HeroBatchUpdate.
3. Only EconomyService modifies gold balances.
4. Only HeroService.transition() changes hero state.
5. Only EquipmentAI decides if a hero buys.
6. Only CombatService resolves combat math.
```

---

## Related Documents

- [SystemDependencyGraph](SystemDependencyGraph.md)
- [FolderResponsibilities](FolderResponsibilities.md)
- [InitializationOrder](InitializationOrder.md)
