# Event Bus (Decoupling)

Services communicate through an in-memory bus (BindableEvents or a Signal module), not direct cross-calls. This keeps every reactive system additive — a new subscriber, not an edit to combat code.

---

## Bus Events

| Bus Event (fired by) | Subscribers |
|---|---|
| HeroKilledMonster (Combat) | Goal, Fame(rare), EventLog, Relationship |
| HeroDefeated (Combat) | EventLog, Relationship(grief), Prestige(hardcore) |
| BossKilled (Combat/Party) | Fame, Goal, EventLog |
| ItemSold (Economy) | Fame(visitors), EventLog(economy), Mood |
| GoalCompleted (Goal) | Fame, Mood, EventLog(legendary) |
| DungeonCleared (Party) | Fame(all members), Goal, EventLog |

---

## Design Rules

- Services fire events through the bus; they never call other services directly for reactive behavior.
- Adding a new system means adding a new subscriber — zero changes to existing code.
- Use a Signal module (not raw BindableEvents) for type safety and performance.
- Bus events are fire-and-forget; subscribers process asynchronously.

---

## Adding a New Bus Event

1. Define the event name and payload shape.
2. Fire it from the owning service at the appropriate moment.
3. Subscribe in each service that needs to react.
4. No changes to the firing service when new subscribers are added.

---

## Related Documents

- **Required Reading Before Editing:** [01_ProjectArchitecture](01_ProjectArchitecture.md)
- **Frequently Used Together:** [04_HeroService](04_HeroService.md), [05_CombatService](05_CombatService.md), [10_FameGoalsPrestige](10_FameGoalsPrestige.md)
- **Never Edit Without Reading:** [01_ProjectArchitecture](01_ProjectArchitecture.md)
