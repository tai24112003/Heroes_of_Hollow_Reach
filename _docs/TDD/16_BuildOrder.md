# Suggested Build Order

Mirrors GDD Scope's MVP ladder — smallest fun loop first.

---

## Implementation Phases

### Phase 1 — Foundations
- Place structure, Config + Data modules, DataService save/load.

### Phase 2 — Heroes + SimulationService
- Data shape, FSM, batched tick.

### Phase 3 — Combat + Zones
- Zone Score, combat resolution, Hospitalize, durability fee.

### Phase 4 — Equipment + Economy (Loop Closes)
- EquipmentAI: score, Value Ratio gate, Need Score.
- EconomyService: one shop, transactions.
- **The loop closes here** — heroes spawn, hunt, earn, buy, and the event log gives them identity.

### Phase 5 — SpawnerService
- Arrivals + cap + wealth roll.

### Phase 6 — Client Layer
- Town rendering, roster/hero-detail/shop UI, event-log feed.

### Phase 7 — Depth
- Mood + wealth, Friend/Rival relationships.
- GoalService + active FameService.

### Phase 8 — World & Endgame
- PartyService + dungeons + reward distribution.
- Bosses, classes 4–5, event categories.
- PrestigeService, optional Hardcore.

---

## Build Order Rationale

| Phase | Why This Order |
|---|---|
| 1-4 | Proves the core loop is fun before adding complexity |
| 5 | Population dynamics are needed to stress-test the economy |
| 6 | Visual feedback needed for playtesting and tuning |
| 7 | Depth systems multiply attachment but require a working loop |
| 8 | Endgame only matters once players can reach the ceiling |

---

## Folder Structure Reference

```
ReplicatedStorage/
  Shared/
    Types.lua            -- shared type defs (--!strict)
    Config.lua           -- ALL tunables
    Data/
      Items.lua          -- item & recipe definitions
      Zones.lua          -- zones, monsters, rewards
      Classes.lua        -- hero class base stats
      Traits.lua         -- trait + personality modifiers
      Goals.lua          -- hero goal templates
    Remotes/  Util/

ServerScriptService/Services/
    SimulationService.lua  -- master tick / batch scheduler
    HeroService.lua        -- hero lifecycle + FSM + Zone Score
    SpawnerService.lua     -- arrivals, cap, recruitment
    CombatService.lua      -- hunt resolution + durability wear
    EquipmentAI.lua        -- score + value gate + buy decision
    EconomyService.lua     -- shops, pricing, transactions, repairs
    CraftingService.lua    -- workshops, queues, recipes
    TownService.lua        -- buildings, upgrades, caps
    RelationshipService.lua-- bonds + mood (Friend/Rival)
    FameService.lua        -- fame + active effects
    GoalService.lua        -- hero goal tracking
    PartyService.lua       -- party + dungeon AI + reward split
    PrestigeService.lua    -- Rank-S reset, Legacy Points
    EventLogService.lua    -- typed emergent story feed
    DataService.lua        -- DataStore load/save, sessions
    MonetizationService.lua-- MarketplaceService callbacks

StarterPlayer/StarterPlayerScripts/
    UIController / TownRenderer / Screens/
```

---

## Related Documents

- **Required Reading Before Editing:** [GDD/18_Scope](../GDD/18_Scope.md)
- **Frequently Used Together:** All TDD service documents
- **Never Edit Without Reading:** [GDD/18_Scope](../GDD/18_Scope.md)
