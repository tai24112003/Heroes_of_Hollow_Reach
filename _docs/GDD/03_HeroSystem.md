# Hero System

Heroes are independent agents. The player recruits and equips them but never pilots them. Each runs a state machine driven by needs, level, gear, personality, mood, and goals.

---

## Hero AI States

| State | Trigger | Behaviour |
|---|---|---|
| Idle/Rest | Low HP or just returned | Recovers at inn/campfire, socializes |
| Shopping | Has gold + a positive Need Score | Buys upgrades that clear the threshold & value check |
| Travelling | Decided to hunt | Walks to the highest-scoring zone (see [04_ZoneSelectionAI](04_ZoneSelectionAI.md)) |
| Hunting | In a zone | Auto-combats, manages own potions, wears gear |
| Retreating | HP critical / out of potions | Flees toward town |
| Hospitalized | Defeated in combat | Recovers over time, then returns (see Defeat & Recovery below) |

---

## Traits

Each hero rolls a small set of fixed traits at creation — permanent modifiers that shape behaviour and growth.

| Trait | Effect (numeric example) | Flavour |
|---|---|---|
| Brave | Retreat threshold 15% (vs 30% default); +confidence in zone choice | Charges in where others flee |
| Lazy | Rest duration x1.5; hunts less often | Loves the tavern too much |
| Lucky | Rare-drop chance x1.25; 5% chance to survive a fatal blow at 1 HP | Fortune favors them |
| Genius | XP gain x1.3; skill-up cost x0.8 | Learns fast, climbs fast |
| Greedy | Reward weight in Zone Score x1.3; pushes one tier deeper | Never leaves gold behind |

Numbers above are starting values to tune. Traits may be positive, negative, or double-edged; rare traits give the player a reason to value (and protect) specific heroes.

---

## Personality

Where traits are discrete modifiers, personality is a behavioural lean that biases AI decisions — zone choice, risk appetite, and spending.

| Personality | Buying / Zone bias | Behaviour |
|---|---|---|
| Aggressive | Weapons x1.3; lower danger penalty | Targets tougher zones; buys offense |
| Cautious | Armor x1.3, Potions x1.3; higher danger penalty | Prefers safe zones; buys survival |
| Explorer | Bonus to newly-unlocked zones | Seeks new zones first |
| Competitive | All gear x1.2 when behind a rival | Spends to out-perform rivals |

### Traits vs. Personality — the Distinction

- **Traits** = fixed mechanical numbers (Lucky raises drop rate).
- **Personality** = behavioural bias (an Aggressive hero chooses the scarier zone and buys weapons over armor).
- A Lucky + Aggressive hero dives deep AND drops rare loot — emergent character, no extra content authored.

---

## Wealth Classes

Each hero rolls a spending disposition at creation. It multiplies Need Score (see [06_Equipment](06_Equipment.md)), making some heroes tightfisted and others free-spending.

| Wealth Class | WealthModifier | Behaviour |
|---|---|---|
| Frugal | x 0.8 | Hoards gold; only clear upgrades tempt them |
| Normal | x 1.0 | Average shopper |
| Spender | x 1.2 | Buys readily; keeps your shop busy |

- Optional alternative naming — Poor / Middle / Rich — if tied to a hero's gold reserves rather than disposition.
- Wealth class shows on the hero detail screen and adds flavor to event-log lines ("the frugal Garrick finally splurged...").
- Trivial to implement: one extra field and one multiplier in the existing buy formula.

---

## Hero Spawning & Population

### Arrival

```
Every ARRIVAL_INTERVAL (default 10 min):
  if townHeroCount < HeroCap:
    base 20% chance a new hero arrives
    (raised by Town Fame, see FameReputation)
```

- New arrivals roll class (MVP: Warrior/Archer/Mage), traits, personality, and wealth class.
- Higher town Fame raises both arrival chance and recruit quality (see [14_FameReputation](14_FameReputation.md)).
- The player may pay gold to recruit on demand, bypassing the timer (still cap-limited).

### Hero Cap

```
HeroCap = TownLevel x 5
```

### Leaving & Retirement

| Exit | Trigger | Result |
|---|---|---|
| Quits (mood) | Mood stays Miserable too long | Leaves town (post-MVP; off by default) |
| Retires | Max level / very high age | Becomes an honored NPC; frees a slot, grants Fame |
| Hospitalized | Defeated | Temporarily out, not gone |

For MVP heroes do not quit — the simplest stable population. Retirement is gentle late-game slot recycling, not punishment.

---

## Defeat & Recovery (No Permadeath in MVP)

Players get attached to heroes; losing a rare one permanently causes rage-quits. MVP removes permadeath entirely.

```
Defeated  ->  Hospital  ->  Recovery Time  ->  Back to Work
```

| Stage | What Happens |
|---|---|
| Defeated | HP hits 0 in a zone; hero is carried to the Hospital, not killed |
| Hospital | Occupies a recovery bed; player may pay gold to speed healing |
| Recovery Time | Scales with zone tier; Hospital upgrades reduce it |
| Mood hit | -12 mood and a setback event-log entry |
| Back to Work | Returns at full HP and resumes the Hero Loop |

### Hardcore Mode (Later)

- Opt-in mode where defeat is permanent, for players who want RimWorld-style stakes.
- Kept out of MVP so the default experience never punishes attachment.
- Pairs with higher rewards and a memorial in the event log.

---

## Related Documents

- **Required Reading Before Editing:** [01_GameVision](01_GameVision.md), [02_CoreGameplayLoop](02_CoreGameplayLoop.md)
- **Frequently Used Together:** [04_ZoneSelectionAI](04_ZoneSelectionAI.md), [06_Equipment](06_Equipment.md), [12_Progression](12_Progression.md)
- **Never Edit Without Reading:** [02_CoreGameplayLoop](02_CoreGameplayLoop.md), [06_Equipment](06_Equipment.md)
