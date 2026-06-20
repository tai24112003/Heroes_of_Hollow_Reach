# EventLogService — Typed Story Feed

Entries carry a category for filtering. The event log is the primary way players experience the emergent story layer.

---

## Event Categories

```
Combat | Relationship | Economy | Town | Rare | Legendary
```

---

## Implementation

```lua
-- category: Combat|Relationship|Economy|Town|Rare|Legendary
EventBus:on("GoalCompleted", function(hero, goal)
    EventLogService.push({
        category = "Legendary",
        text = string.format("%s finally %s.",
            hero.name, goal.flavorDone),
        t = os.time(), heroId = hero.id,
    })
end)
-- client can filter the feed by category tab
```

---

## Category Examples

| Category | Example Entry |
|---|---|
| Combat | "Kaela slew the Emberpeak Drake." |
| Relationship | "Boone and Mira became friends." |
| Economy | "The frugal Garrick finally splurged on plate armor." |
| Town | "The Hospital was upgraded to Tier 2." |
| Rare | "Nova found an epic relic in the Vault." |
| Legendary | "Aria completed her life's goal and reached Legendary rank." |

---

## Persistence

- Event log is persisted to DataStore (see [11_SaveService](11_SaveService.md)).
- Log is capped to prevent save bloat — old entries are pruned.
- Categories enable client-side filtering without server cost.

---

## Related Documents

- **Required Reading Before Editing:** [02_EventBus](02_EventBus.md)
- **Frequently Used Together:** [08_MoodRelationships](08_MoodRelationships.md), [10_FameGoalsPrestige](10_FameGoalsPrestige.md)
- **Never Edit Without Reading:** [02_EventBus](02_EventBus.md)
