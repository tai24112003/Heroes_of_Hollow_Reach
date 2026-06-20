# Knowledge: Hero Goals

> Quick reference for developers working on the goals system. Read time: ~2 minutes.

---

## Overview

Each hero carries 1-2 personal goals (MVP: 1) that create story arcs. Goals reuse existing bus events for progress tracking — no new infrastructure. Completion triggers mood boost, fame gain, and a Legendary event log entry.

---

## Important Concepts

| Concept | Summary |
|---|---|
| Goal Shape | { key, type, target, progress, flavorActive, flavorDone } |
| Templates | 7 launch templates (kill count, gold earned, rank, equip rarity, dungeon clear, survival) |
| Weighting | Goals weighted by class/trait/personality match (2x/1.5x/1.5x) |
| Progress | Pure event-bus subscriber — same events as combat/economy |
| On Complete | Mood +20, Fame +40, Legendary log entry, roll new goal |

---

## Key Rules

- GoalService is additive — reuses existing events, never fires new ones for tracking.
- On completion, fires GoalCompleted on bus → Fame and EventLog react automatically.
- Goals show as progress bars on Hero Detail screen.
- Near completion (>=90%) can show "almost there" hint.
- MVP: 1 active goal per hero. Later: 2 concurrent.

---

## Goal Templates (Launch Set)

| Template | Event Key | Target | Best Fit |
|---|---|---|---|
| Become Legendary | ReachedLegendary | rank | Any ambitious |
| Slay 100 Wolves | KillType:Wolf | 100 | Aggressive |
| Monster Hunter | KillType:any | 500 | Brave/Warrior |
| Earn 10,000 Gold | EarnGold | 10000 | Greedy/Spender |
| Own Epic Weapon | EquipRarity:Epic | 1 | Warrior/Archer |
| Clear Sunken Vault | DungeonCleared:Vault | 1 | Explorer |
| Survivor | HuntsWithoutDefeat | 50 | Cautious |

---

## Files to Read Before Editing

1. `Knowledge/Goals.md` (this file)
2. `GDD/15_HeroGoals.md` — goal design
3. `TDD/10_FameGoalsPrestige.md` — GoalService code

---

## Common Mistakes

- Not rolling a new goal after completion — hero has no ambition.
- Forgetting to fire GoalCompleted on bus — fame and log don't react.
- Adding a goal template without proper weighting — feels random, not personal.
