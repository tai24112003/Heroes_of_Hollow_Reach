# Config System — All Tunables

All tunable constants live in `ReplicatedStorage/Shared/Config.lua`. Tune in Config only — never in code.

---

## Complete Tunables Table

### Equipment & Economy

| Constant | Default | Controls |
|---|---|---|
| EQUIP_WEIGHTS | atk 1.0, def 0.8, crit 1.5, hp 0.1 | Equipment Score formula |
| BUY_THRESHOLD | 3.0 | How freely heroes buy |
| MIN_VALUE_RATIO | 0.04 | Rip-off rejection point |
| WEALTH_MODS | 0.8 / 1.0 / 1.2 | Frugal/Normal/Spender |
| WEAR_PER_HUNT | 0.01 | Durability lost per hunt |
| MIN_PRICE_MULTIPLIER | 0.5 | Fame-discount floor; never free |

### Combat & Zones

| Constant | Default | Controls |
|---|---|---|
| DEATH_AVERSION | 0.5 | Zone danger weight |
| RETREAT_PCT_DEFAULT | 0.30 | HP % to flee at |
| RETREAT_PCT_BRAVE | 0.15 | Brave override |
| RECOVER_BASE | 60s x tier | Hospital recovery time |

### Mood

| Constant | Default | Controls |
|---|---|---|
| MOOD_BASELINE | 50 | Mood decay target |
| MOOD_HOSPITALIZED | -12 | Defeat mood hit |

### Spawning

| Constant | Default | Controls |
|---|---|---|
| ARRIVAL_INTERVAL | 600s | Spawn cadence |
| ARRIVAL_BASE | 0.20 | Base arrival chance |
| HERO_CAP_PER_LEVEL | 5 | HeroCap = TownLevel x this |
| ARRIVAL_FAME_K | tune | Fame's boost to arrival chance |

### Fame & Goals

| Constant | Default | Controls |
|---|---|---|
| FAME_BUY_K | 0.0002 | Fame's nudge to spending |
| FAME_DISCOUNT_K | small | Fame price cut for hero |
| FAME_VISITOR_K | tune | Fame's visitor rate boost |
| FAME_QUEST_MIN | tune | Fame threshold for special quests |
| GOAL_MOOD_REWARD | +20 | Mood on goal completion |
| GOAL_FAME_REWARD | 40 | Fame for completing a goal |

### Party & Dungeons

| Constant | Default | Controls |
|---|---|---|
| PARTY_SIZE | 3 | Dungeon party size |
| PARTY_RETREAT | 0.35 | Group HP retreat threshold |
| DUNGEON_FAME | tune | Fame for dungeon clear |

### Prestige

| Constant | Default | Controls |
|---|---|---|
| PRESTIGE_RANK | "S" | Town rank that unlocks prestige |
| LEGACY_REPAIR_FULL_LEVEL | 10 | Town level where legacy repair relief ends |
| LEGACY_REPAIR_MIN | 0.1 | Lowest repair fraction a legacy hero pays |

### Performance

| Constant | Default | Controls |
|---|---|---|
| REPLICATE_HZ | 8 | State Replicator flush rate |
| STATE_TIMEOUTS | per-state s | Stuck-failsafe limits |

---

## Design Rules

- All gameplay-relevant numbers must live in Config, never hard-coded.
- Config is in ReplicatedStorage so both server and client can read it.
- Changes to Config require no code changes — just re-tune and test.
- Use the MicroProfiler to validate performance after tuning changes.

---

## Related Documents

- **Required Reading Before Editing:** None — this is a standalone reference
- **Frequently Used Together:** Every TDD service document
- **Never Edit Without Reading:** Relevant service doc for the constant being changed
