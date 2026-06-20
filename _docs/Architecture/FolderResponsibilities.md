# Folder Responsibilities

---

## Project Structure

```
ReplicatedStorage/
  Shared/
    Types.lua            -- shared type definitions (--!strict)
    Config.lua           -- ALL tunables (single source of truth)
    Data/
      Items.lua          -- item templates & recipe definitions
      Zones.lua          -- zone definitions, monsters, rewards
      Classes.lua        -- hero class base stats
      Traits.lua         -- trait + personality modifiers
      Goals.lua          -- hero goal templates
    Remotes/             -- RemoteEvent/Function definitions
    Util/                -- shared utility modules

ServerScriptService/
  Services/
    SimulationService.lua
    HeroService.lua
    SpawnerService.lua
    CombatService.lua
    EquipmentAI.lua
    EconomyService.lua
    CraftingService.lua
    TownService.lua
    RelationshipService.lua
    FameService.lua
    GoalService.lua
    PartyService.lua
    PrestigeService.lua
    EventLogService.lua
    DataService.lua
    MonetizationService.lua
    StateReplicator.lua

StarterPlayer/
  StarterPlayerScripts/
    UIController.lua
    TownRenderer.lua
    Screens/
      HeroRoster.lua
      HeroDetail.lua
      CraftingShop.lua
      WorldMap.lua
      EventLog.lua
```

---

## Folder Rules

| Folder | Contains | Who Reads | Who Writes |
|---|---|---|---|
| ReplicatedStorage/Shared | Types, Config, Data | Server + Client | Developers only |
| ReplicatedStorage/Shared/Data | Game data definitions | Server services | Never at runtime |
| ServerScriptService/Services | All game logic | Server only | Server only |
| StarterPlayerScripts | UI and rendering | Client only | Client only |
| ReplicatedStorage/Remotes | Network definitions | Both | Framework setup |

---

## Data File Responsibilities

| File | Defines | Used By |
|---|---|---|
| Types.lua | Hero, ItemInstance, Goal, Party types | All services |
| Config.lua | Every tunable constant | All services |
| Items.lua | Item templates, stats, baseValue, recipes | EquipmentAI, CraftingService, EconomyService |
| Zones.lua | Zone power, rewardValue, monsters, tiers | HeroService, CombatService |
| Classes.lua | Base stats per class | SpawnerService, HeroService |
| Traits.lua | Trait modifiers, personality biases | HeroService, EquipmentAI |
| Goals.lua | Goal templates, weights, flavor text | GoalService |

---

## Related Documents

- [ServiceResponsibilities](ServiceResponsibilities.md)
- [InitializationOrder](InitializationOrder.md)
