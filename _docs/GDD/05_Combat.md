# Combat & Monster Encounters

Combat in Heroes of Hollow Reach is fully autonomous — heroes auto-fight monsters based on their stats, gear, and skills. The player never controls combat directly; their influence is indirect through gear, potions, and town facilities.

---

## Combat Philosophy

- Heroes fight automatically using their equipped gear and learned skills.
- Combat outcomes (gold, loot, XP, defeat) drive the entire economic loop.
- The player's role: provide better gear, potions, and facilities so heroes survive deeper zones.
- See [03_HeroSystem](03_HeroSystem.md) for hero states (Hunting, Retreating, Hospitalized).

---

## Monster Rewards by Zone Tier

All hero wealth originates from monster loot. These tables define the source so inflation stays controllable. Values are starting points for tuning.

| Monster (tier) | Gold Drop | Loot Drop Chance | XP |
|---|---|---|---|
| Slime (T1) | 5 – 10 | 15% | 4 |
| Wolf (T1) | 10 – 15 | 20% | 7 |
| Marsh Lurker (T2) | 25 – 40 | 30% | 18 |
| Cave Brute (T3) | 60 – 90 | 35% | 40 |
| Elite (any) | x3 of base | 60% | x4 of base |

---

## Dungeon & Boss Rewards

| Encounter | Gold | Loot | Notes |
|---|---|---|---|
| Dungeon clear | 300 – 600 | 1 guaranteed rare | Split by party distribution rules (see [11_Dungeons](11_Dungeons.md)) |
| Mini-boss | 150 – 250 | 50% rare | Fires a triumph event |
| Raid boss | 1,500 – 3,000 | 1 guaranteed epic + Fame | Major event + Fame spike (see [14_FameReputation](14_FameReputation.md)) |

---

## Combat Outcomes

### Retreat

- Triggered when HP drops below retreat threshold (default 30%, Brave trait: 15%).
- Hero flees toward town.
- On return: auto-repairs gear, rests, then re-enters the loop.

### Defeat

- HP hits 0 → hero sent to Hospital (see [03_HeroSystem — Defeat & Recovery](03_HeroSystem.md)).
- Not permanent in MVP — heroes always recover.
- Mood hit: -12, setback event-log entry.
- Recovery time scales with zone tier; Hospital upgrades reduce it.

---

## Gold Sink Role

Combat rewards are the ONLY source of new gold entering the system. The balance target:
- A hero should afford roughly one meaningful upgrade per few hunts — not one per kill.
- Three gold sinks keep inflation in check: gear purchases, durability repair fees, hospital fees.
- See [07_Economy](07_Economy.md) for the full money flow.

---

## Related Documents

- **Required Reading Before Editing:** [03_HeroSystem](03_HeroSystem.md), [07_Economy](07_Economy.md)
- **Frequently Used Together:** [04_ZoneSelectionAI](04_ZoneSelectionAI.md), [06_Equipment](06_Equipment.md), [10_World](10_World.md)
- **Never Edit Without Reading:** [07_Economy](07_Economy.md)
