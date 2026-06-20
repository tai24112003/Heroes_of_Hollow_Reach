# Dungeons & Party System

Dungeons are multi-room challenges that require a party of heroes. They offer the best rewards in the game and are gated behind party formation requirements.

---

## Party Structure

| Element | Definition |
|---|---|
| Size | 2–4 heroes (MVP: fixed 3) |
| Leader | Highest-level or player-pinned hero; makes party zone decisions |
| Roles | Tank / DPS / Support inferred from class (informational in MVP) |
| Join/Leave | Forms from idle, healthy, eligible heroes; disbands on clear/wipe |

---

## Reward Distribution Rules

Explicit rules so this never needs a redesign.

| Reward | Distribution Rule | Rationale |
|---|---|---|
| Gold | Equal split across all members | Simple, fair, predictable |
| Loot | Weighted roll — contribution & Luck raise odds | Rewards carries; keeps drops exciting |
| Fame | Full amount to every member | Everyone shares the legend (see [14_FameReputation](14_FameReputation.md)) |
| XP | Equal split, slight bonus to lowest level | Helps under-leveled members catch up |

---

## Party AI

- The leader chooses the dungeon (via Zone Score, see [04_ZoneSelectionAI](04_ZoneSelectionAI.md)) and advances rooms; members follow as a group.
- Combat resolves per member against room monsters, reusing solo combat math.
- If summed party HP drops below a group threshold, the whole party retreats together.
- Bonded heroes (see [13_Relationships](13_Relationships.md)) prefer to party together.

---

## Dungeon Structure

```
Entry  -->  Room 1 (monsters)  -->  Room 2 (monsters)  -->  ...  -->  Boss Room  -->  Clear
```

- Each dungeon has an ordered list of rooms with increasing difficulty.
- The boss room is the final challenge with the best rewards.
- Party wipe sends all members to Hospital.

---

## Dungeon Rewards

See [05_Combat — Dungeon & Boss Rewards](05_Combat.md) for the reward tables.

| Encounter | Gold | Loot |
|---|---|---|
| Dungeon clear | 300 – 600 | 1 guaranteed rare |
| Mini-boss | 150 – 250 | 50% rare |
| Raid boss | 1,500 – 3,000 | 1 guaranteed epic + Fame |

---

## Related Documents

- **Required Reading Before Editing:** [05_Combat](05_Combat.md), [03_HeroSystem](03_HeroSystem.md)
- **Frequently Used Together:** [10_World](10_World.md), [14_FameReputation](14_FameReputation.md)
- **Never Edit Without Reading:** [05_Combat](05_Combat.md)
