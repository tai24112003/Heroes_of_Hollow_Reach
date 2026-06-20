# Data Model

Heroes favour plain data tables over OOP for cheap iteration and simple serialization. They live in one server-side table keyed by id; the town avatar is a separate, disposable rendering concern.

---

## Hero Data Shape

```lua
export type Hero = {
    id: string, name: string, class: string,
    level: number, xp: number,
    stats: { hp, maxHp, atk, def, spd, crit: number },
    skills: { string },
    equipment: { weapon, armor, accessory: ItemInstance? },
    gold: number,
    traits: { string },        -- {"Brave","Lucky"}
    personality: string,
    wealth: string,            -- "Frugal"|"Normal"|"Spender" (GDD 10)
    mood: number,              -- 0..100
    fame: number,              -- 0..1000
    goals: { Goal },           -- 1-2 active goals (GDD 16)
    relationships: { [string]: RelData },
    state: string,
    stateData: {               -- timers, zoneId, partyId, etc.
        stateStartTime: number,  -- os.clock() when state entered
        [string]: any,
    },
}
```

---

## Item Instance

Equipment is an ItemInstance carrying per-item condition, so durability is tracked per equipped piece rather than on the shared item template.

```lua
export type ItemInstance = {  -- equipped instance, not the template
    itemId: string,
    condition: number,         -- 1.0 = pristine (GDD 8)
}
```

---

## Goal Type

```lua
export type Goal = {
    key: string,          -- event key it listens to
    type: string,         -- template id
    target: number,       -- amount to reach
    progress: number,     -- current amount
    flavorActive: string, -- "is hunting wolves"
    flavorDone: string,   -- "slew her 100th wolf"
}
```

---

## Party Type

```lua
export type Party = {
    id, leaderId: string, memberIds: { string },
    dungeonId: string, state: string, room: number,
}
```

---

## Design Decisions

| Decision | Rationale |
|---|---|
| Plain tables, not OOP | Cheap iteration, simple serialization to DataStore |
| Single server-side table | One source of truth, keyed by hero id |
| Avatar is separate | Disposable rendering concern; can be destroyed/recreated freely |
| ItemInstance per slot | Tracks individual condition; shop items are templates |
| stateData.stateStartTime | Enables stuck-hero detection (see [04_HeroService](04_HeroService.md)) |

---

## Related Documents

- **Required Reading Before Editing:** [01_ProjectArchitecture](01_ProjectArchitecture.md)
- **Frequently Used Together:** [04_HeroService](04_HeroService.md), [11_SaveService](11_SaveService.md)
- **Never Edit Without Reading:** [11_SaveService](11_SaveService.md) (data shape changes affect persistence)
