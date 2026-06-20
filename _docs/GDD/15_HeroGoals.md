# Hero Goals System

> The reviewer's "biggest missing feature." Goals are very RimWorld-like but lightweight, and they generate memorable stories automatically.

---

## What a Goal Is

Each hero carries one or two personal goals, rolled from a template list and shaped by class, traits, and personality. A goal is just a target with progress tracking — cheap to implement, high emotional payoff.

**Design intent:** Turn "my archer leveled up" into "Aria spent 40 hunts chasing an Epic Bow and finally got it." The second is a story; the first is a stat. Goals manufacture stories for free.

---

## Goal Data Shape

```lua
type Goal = {
    key: string,          -- event key it listens to
    type: string,         -- template id
    target: number,       -- amount to reach
    progress: number,     -- current amount
    flavorActive: string, -- "is hunting wolves"
    flavorDone: string,   -- "slew her 100th wolf"
}
```

---

## Goal Templates (Launch Set)

| Template | Tracks (event key) | Target | Best Fit |
|---|---|---|---|
| Become Legendary | ReachedLegendary | rank | Any ambitious hero |
| Slay 100 Wolves | KillType:Wolf | 100 | Aggressive / Competitive |
| Monster Hunter | KillType:any | 500 | Brave / Warrior |
| Earn 10,000 Gold | EarnGold | 10000 | Greedy / Spender |
| Own an Epic Weapon | EquipRarity:Epic | 1 | Warrior / Archer |
| Clear the Sunken Vault | DungeonCleared:Vault | 1 | Explorer |
| Survivor | HuntsWithoutDefeat | 50 | Cautious |

---

## Goal Weighting

On assignment, each template gets a weight from the hero's identity; one is chosen by weighted random so goals feel personal rather than arbitrary.

```
weight = base
       x (classMatch  ? 2.0 : 1.0)
       x (traitMatch  ? 1.5 : 1.0)
       x (persoMatch  ? 1.5 : 1.0)
```

---

## Progress & Completion

GoalService is a pure event-bus subscriber. The same events that drive combat, economy, and fame also advance goals — no new tracking infrastructure.

### On Completion

1. **Mood** += GOAL_MOOD_REWARD (big, lasting bump — default +20)
2. **Fame** += GOAL_FAME_REWARD (default 40, see [14_FameReputation](14_FameReputation.md))
3. **Log** a Legendary-category event (see [16_UI — Event Log](16_UI.md))
4. **Roll** the hero a fresh goal

Because completion fires GoalCompleted on the bus, Fame and the event log react automatically — a single goal finishing ripples through three systems with no extra wiring.

---

## Surfacing Goals to the Player

- Hero Detail screen shows each active goal as a labeled progress bar ("Epic Weapon — 0/1", "Wolves — 63/100").
- Nearing completion (>=90%) can pin a subtle "almost there" hint so players catch the moment.
- Completion fires a headline event-log entry: "Aria finally acquired her Epic Bow."
- Roster view can show a small icon when any hero is one step from a goal.

---

## Why This Is High-Value, Low-Cost

| Property | Detail |
|---|---|
| Cheap to build | Reuses existing bus events; one new service, one data file |
| Cheap to run | Event-driven; no polling, no hot-loop cost |
| High emotional ROI | Gives heroes arcs — the strongest attachment driver |
| Content multiplier | A handful of templates x every hero = endless personal stories |
| Feeds other systems | Completions drive Fame and the event log |

---

## Scope

- **MVP:** One active goal per hero, the launch template set above, simple weighting.
- **Later:** A second concurrent goal, chained/legendary goals, player-suggested goals.

### Tunables

| Constant | Default | Effect |
|---|---|---|
| GOAL_MOOD_REWARD | +20 | Mood bump on completion |
| GOAL_FAME_REWARD | 40 | Fame on completion |
| MAX_ACTIVE_GOALS | 1 (MVP) | Concurrent goals per hero |

**Build note:** Ship goals in Stage 1, right after the core loop is fun. They're the cheapest way to make players care about individual heroes, and they make the event log instantly more meaningful.

---

## Related Documents

- **Required Reading Before Editing:** [03_HeroSystem](03_HeroSystem.md), [14_FameReputation](14_FameReputation.md)
- **Frequently Used Together:** [16_UI](16_UI.md), [05_Combat](05_Combat.md)
- **Never Edit Without Reading:** [14_FameReputation](14_FameReputation.md)
