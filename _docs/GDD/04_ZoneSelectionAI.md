# Zone Selection AI

> How heroes decide where to hunt.
> The Zone Score algorithm, tuning, and edge cases.

In v2.0 a hero "picked a zone" and a level-1 and level-20 hero behaved alike. The Zone Score makes that choice depend on power, personality, and mood — the single biggest believability upgrade.

---

## The Zone Score Formula

```
ZoneScore = RewardValue
          x PersonalityBias
          x MoodFactor
          x Confidence
          - DangerPenalty
```

### Terms

| Term | Definition | Source |
|---|---|---|
| RewardValue | Expected gold + loot value per time in the zone | Data/Zones.lua |
| PersonalityBias | Multiplier from the hero's personality | [03_HeroSystem — Personality](03_HeroSystem.md) |
| MoodFactor | Multiplier from the mood band | [06_Equipment — MoodModifier](06_Equipment.md) |
| Confidence | clamp(HeroPower / ZonePower, 0, 2) | See below |
| DangerPenalty | ZonePower x DEATH_AVERSION x caution | See below |

---

## HeroPower & Confidence

HeroPower rolls up the things that keep a hero alive and killing. ZonePower is the zone's authored difficulty. Confidence is their ratio, clamped so an over-leveled hero doesn't infinitely prefer trivial zones.

```
HeroPower = level x LV_W
          + EquipScore(weapon) + EquipScore(armor)
          + stats.maxHp x HP_W

Confidence = clamp(HeroPower / math.max(1, zone.power), 0, 2)
```

- At Confidence < ~0.5 the hero is badly outmatched and the term crushes the score.
- Near 1.0 it's an even match.
- At 2.0 the zone is comfortable and the cap prevents runaway preference.

**Safety: never divide by zero.** Always wrap the denominator in `math.max(1, zone.power)`. If a zone (e.g. Town or a Safe Zone) has power 0 or an unset value, a raw division yields NaN or infinity in Luau and corrupts the whole zone-selection pass.

---

## DangerPenalty

```
DangerPenalty = zone.power
             x DEATH_AVERSION        (Config, default 0.5)
             x (Cautious ? 1.5 : 1.0)
             x (Brave    ? 0.7 : 1.0)
```

DangerPenalty is an absolute subtraction, not a multiplier, so it dominates when reward is modest and fades when reward is high — exactly how a real adventurer weighs a risky big score.

---

## Worked Examples

### Rookie vs. Veteran, Same Tier-3 Cave

| Term | L1 Rookie | L20 Veteran |
|---|---|---|
| RewardValue | 800 | 800 |
| Confidence | 0.1 | 1.4 |
| DangerPenalty | -600 | -600 |
| Reward x bias x mood x conf | ~80 | ~1120 |
| **ZoneScore** | **~-520 (avoids)** | **~520 (chooses)** |

### Same Veteran Comparing a Safe T1 Farm

| Term | T1 Farm | T3 Cave |
|---|---|---|
| RewardValue | 120 | 800 |
| Confidence | 2.0 (capped) | 1.4 |
| DangerPenalty | -30 | -600 |
| **ZoneScore** | **~210** | **~520 (wins)** |

**Reading the result:** The veteran could safely farm T1 (positive score) but the cave scores higher, so it pushes for the bigger prize. A Cautious veteran's higher DangerPenalty can flip this back to the farm — same code, different personality.

**The payoff:** The rookie self-selects safe Tier-1 farm; the veteran seeks the lucrative cave. Same code, opposite behaviour — driven entirely by stats, personality, and mood.

---

## Personality & Trait Tilts

| Modifier | Effect on Zone choice |
|---|---|
| Aggressive | PersonalityBias up for high-power zones; pushes deeper |
| Cautious | DangerPenalty x1.5; prefers known, safe zones |
| Explorer | Flat bonus to any newly-unlocked zone (novelty) |
| Competitive | Bonus to zones where a rival recently succeeded |
| Brave (trait) | DangerPenalty x0.7 |
| Greedy (trait) | Whole score x1.3 — chases reward |

---

## Edge Cases & Rules

- **No survivable zone (all scores <= 0):** Hero picks the highest-scoring zone anyway only if it's the safest available; otherwise it rests/trains in town and re-scores later. Never march into certain death.
- **Ties:** Break by lowest danger, then by nearest zone, then random — avoids all heroes funneling into one zone.
- **Re-score cadence:** Only on town departure (after shopping), never per tick — negligible cost.
- **Locked zones:** Excluded from the candidate set entirely (rank/town gates from [10_World](10_World.md)).
- **Party context:** The party leader scores dungeons; members inherit the choice (see [11_Dungeons](11_Dungeons.md)).

---

## Tunables

| Constant | Default | Effect |
|---|---|---|
| DEATH_AVERSION | 0.5 | Global danger weight; raise = more cautious heroes |
| LV_W / HP_W | tune | HeroPower contribution of level & HP |
| EXPLORER_NOVELTY | 1.25 | Explorer's new-zone bonus |
| CONFIDENCE_CAP | 2.0 | Ceiling on the confidence ratio |

### Tuning Workflow

Start with DEATH_AVERSION = 0.5 and playtest one zone tier at a time. If heroes suicide into hard zones, raise it. If they never leave the starter zone, lower it or raise RewardValue on deeper zones. Tune in Config only — never in code.

---

## Related Documents

- **Required Reading Before Editing:** [03_HeroSystem](03_HeroSystem.md), [06_Equipment](06_Equipment.md)
- **Frequently Used Together:** [10_World](10_World.md), [05_Combat](05_Combat.md)
- **Never Edit Without Reading:** [03_HeroSystem](03_HeroSystem.md)
