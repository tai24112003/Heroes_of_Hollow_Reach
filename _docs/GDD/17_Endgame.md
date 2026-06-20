# Prestige & Endgame

> v2.0 progression ended at "better town → better heroes → better zones → then what?" Prestige adds the long-term loop that drives retention.

---

## The Prestige Loop

```
Town reaches Rank S  →  Prestige (optional reset)
                     →  Gain Legacy Points
                     →  Spend on permanent bonuses
                     →  Rebuild faster & stronger
```

**The retention idea:** A tycoon eventually 'finishes.' Prestige converts that wall into a fresh, faster run — players chase a higher ceiling each time, and the early game (which they enjoyed) becomes a quick, satisfying replay rather than a grind.

---

## The Rank-S Gate

Prestige unlocks only when the town reaches Rank S — a milestone combining several progression axes so it represents genuine mastery, not a single grind.

| Rank-S Requirement (example) | Why |
|---|---|
| Town level at max tier | Proves full economic build-out |
| At least one Legendary-rank hero | Proves hero progression mastered |
| A raid boss defeated | Proves access to endgame content |
| Town Fame above a threshold | Proves a thriving, reputable town |

---

## Legacy Points

Legacy Points (LP) are the prestige currency — earned from the achievements of the run being reset, so a stronger run yields more LP and a faster restart.

```
LP = TownFame x FAME_LP_K
   + (heroesRaisedToLegendary x LP_PER_LEGENDARY)
   + (bossesKilled x LP_PER_BOSS)
   + (townTier x LP_PER_TIER)
```

LP accumulates across all prestiges on a never-reset section of the player profile, so progress is permanent even though the town resets.

---

## Legacy Upgrade Tree

Players spend LP on permanent bonuses that apply to every future run.

| Legacy Upgrade | Permanent Effect | Tier |
|---|---|---|
| Founder's Coffers | Start each run with bonus gold | I |
| Veteran Network | Higher base recruit quality | I |
| Master Craft | Faster crafting / cheaper recipes | II |
| Seasoned Heroes | New heroes start a few levels higher | II |
| Hall of Legends | Keep ONE chosen hero across prestige | III |
| Renowned Town | Permanent Fame & visitor bonus | III |
| Eternal Legacy | Bonus LP from every future prestige | III |

### Hall of Legends — Protecting Attachment

The single most important upgrade: letting a player carry their favorite hero through a reset. It removes the emotional cost of prestige — you don't lose Aria, you take her into the next era. This directly supports the game's attachment pillar.

---

## The Repair-Cost Trap (and How It's Solved)

A preserved hero keeps its endgame equipment, but repair fees scale with item baseValue. Dropped into a freshly-reset Tier-1 town, that Legendary gear would cost more to maintain than the early economy can produce.

| Option | What happens | Trade-off |
|---|---|---|
| A — Repair relief (MVP default) | Legacy hero pays a town-scaled fraction of repair fees (near-free at L1, full by ~L10) | Keeps the hero at full power immediately; relief fades as the town recovers |
| B — Down-tier gear | Preserved hero's equipment is reset to an early-game set on prestige | Simpler economically, but strips the gear the player was proud of |

**Recommendation:** Use Option A (repair relief). It preserves the fantasy — your legend keeps her legendary gear — while the town-scaled fee prevents the early economy from collapsing.

---

## What Resets vs. What Persists

| Resets on prestige | Persists across prestige |
|---|---|
| Town level, buildings, layout | Legacy Points (banked + spendable) |
| Gold and materials | Purchased Legacy upgrades |
| Hero roster (except Hall of Legends pick) | One hero, if Hall of Legends owned |
| Zone unlocks & crafting unlocks | Lifetime stats / prestige count |
| Shop stock & prices | Cosmetics & Robux purchases |

---

## Pacing & Player Psychology

- **Optional always:** Players who enjoy steady building never have to reset — prestige is an offer, not a demand.
- **First prestige** should feel earned but reachable, so players experience the loop once and understand its value.
- **Each prestige accelerates** the early game (Founder's Coffers, Seasoned Heroes), so repeat runs feel like power, not repetition.
- **Show projected LP** before committing, so the decision is informed and exciting rather than a leap of faith.

---

## Scope & Tunables

- MVP: Prestige is post-MVP (Stage 2) — don't build it until the core game and endgame content exist.
- Launch tree: the seven upgrades above are enough; expand later with deeper tiers.

| Constant | Default | Effect |
|---|---|---|
| PRESTIGE_RANK | "S" | Rank that unlocks prestige |
| FAME_LP_K | tune | Town Fame → LP conversion |
| LP_PER_LEGENDARY / _BOSS / _TIER | tune | LP from each achievement |

**Build note:** Prestige is the last system to implement. It only matters once players can reach the current ceiling — so finish the Stage 0 loop, the depth layer, and the dungeon/boss endgame first, then add prestige to give the whole climb a reason to repeat.

---

## Related Documents

- **Required Reading Before Editing:** [14_FameReputation](14_FameReputation.md), [07_Economy](07_Economy.md)
- **Frequently Used Together:** [12_Progression](12_Progression.md), [03_HeroSystem](03_HeroSystem.md)
- **Never Edit Without Reading:** [14_FameReputation](14_FameReputation.md), [07_Economy](07_Economy.md)
