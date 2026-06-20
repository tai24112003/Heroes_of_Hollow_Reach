# Knowledge: Party & Dungeons

> Quick reference for developers working on party/dungeon features. Read time: ~2 minutes.

---

## Overview

Parties are groups of 2-4 heroes (MVP: 3) that form to tackle dungeons. The leader chooses the dungeon via Zone Score; members follow. Rooms are cleared sequentially until the boss or a wipe.

---

## Important Concepts

| Concept | Summary |
|---|---|
| Party Size | MVP: fixed 3 |
| Leader | Highest-level or player-pinned hero |
| Roles | Tank/DPS/Support inferred from class (informational in MVP) |
| Room Progression | Sequential rooms with increasing difficulty |
| Group Retreat | Whole party retreats if summed HP < PARTY_RETREAT (0.35) |

---

## Reward Distribution

| Reward | Rule |
|---|---|
| Gold | Equal split |
| Loot | Weighted roll (contribution + Luck) |
| Fame | Full amount to ALL members |
| XP | Equal split + low-level bonus |

---

## Key Rules

- Party forms from idle, healthy, eligible heroes only.
- Disbands on clear or wipe.
- Bonded heroes (Friends) prefer to party together.
- Stuck leader → disband party FIRST, then failsafe (prevents trapped members).
- Combat resolves per member against room monsters using solo combat math.

---

## Files to Read Before Editing

1. `Knowledge/Party.md` (this file)
2. `GDD/11_Dungeons.md` — dungeon design
3. `TDD/07_PartyService.md` — implementation code

---

## Common Mistakes

- Not disbanding party before stuck-hero failsafe — traps members in dungeon.
- Giving loot to all members instead of weighted roll — removes excitement.
- Not giving Fame to all members — contradicts "everyone shares the legend" principle.

---

## Future Expansion

- Variable party sizes (2-4)
- Player-directed party composition
- Raid boss multi-phase encounters
