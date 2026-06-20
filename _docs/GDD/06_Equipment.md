# Equipment, Buying & Pricing

> The system the player tunes most. Two formulas: Equipment Score (how good is this item?) and Need Score (should I buy it?). Plus the Value Ratio anti-exploit gate and durability gold sink.

---

## Equipment Score

```
EquipScore = ATK x 1.0 + DEF x 0.8 + CRIT x 1.5 + HP x 0.1
```

---

## Need Score & the Buy Decision

```
UpgradeValue = ShopItemScore - EquippedItemScore   (>0 only)

NeedScore = UpgradeValue
          x PersonalityModifier  (see HeroSystem — Personality)
          x MoodModifier         (see Mood Bands below)
          x TraitModifier        (see HeroSystem — Traits)
          x WealthModifier       (see HeroSystem — Wealth Classes)

BUY  if  NeedScore > BUY_THRESHOLD
AND  ValueRatio OK (see Value Ratio below)
AND  hero.gold >= item.price
```

---

## Worked Example

An Aggressive, Happy, Normal-wealth hero eyeing an Iron Sword (score 12) over a Bronze Sword (score 7):

| Term | Value | Source |
|---|---|---|
| UpgradeValue | 12 - 7 = 5 | Score gap |
| PersonalityModifier | x 1.3 | Aggressive favors weapons |
| MoodModifier | x 1.2 | Happy (+20%) |
| WealthModifier | x 1.0 | Normal spender |
| **Need Score** | **= 7.8** | product |
| Threshold | 3.0 | Tunable |
| **Decision** | **BUY (7.8 > 3.0)** | if price is fair & affordable |

---

## Mood Bands (MoodModifier)

| Band | Range | MoodModifier | Behaviour |
|---|---|---|---|
| Happy | 75 – 100 | x 1.2 | Bolder hunting, social, spends freely |
| Content | 45 – 74 | x 1.0 | Normal behaviour |
| Low | 20 – 44 | x 0.8 | Less efficient, rests more |
| Miserable | 0 – 19 | x 0.5, no luxury items | Refuses tough zones; barely shops |

### Mood Inputs

| Event | Mood Change |
|---|---|
| Victory | +8 |
| Upgrade purchased | +5 |
| Defeat | -8 |
| Hospitalized | -12 |
| Friend lost | -15 |

Mood decays toward a baseline of 50. Keeping heroes happy directly grows revenue — the payoff for investing in the depth layer.

---

## Item Pricing & the Value Ratio

> This closes the biggest remaining economy exploit: without it, a player could set an absurd price and a hero would still buy if the Need Score cleared. Heroes must now judge price-for-power.

### The Value Ratio

```
ValueRatio = EquipScore / Price

Hero refuses the item if  ValueRatio < MIN_VALUE_RATIO
```

### Worked Example — The Rip-Off Check

| Item | Score | Price | Value Ratio | Decision |
|---|---|---|---|---|
| Iron Sword | 10 | 100 | 0.10 | Fair — considers buying |
| Iron Sword | 10 | 250 | 0.040 | Borderline — just acceptable |
| Iron Sword | 10 | 5000 | 0.002 | "No thanks." |

### Per-Hero Tolerance Shifts

- **Wealth class:** Spenders tolerate a slightly lower ValueRatio; Frugal heroes demand a higher one.
- **Fame discount:** Famous heroes negotiate a small price cut, effectively raising their ValueRatio — but the cut is clamped so a max-fame hero never reaches a free price (see [14_FameReputation](14_FameReputation.md)).
- **Desperation:** A hero with no weapon at all relaxes the ratio for that slot (better a pricey sword than none).

### Price Guidance for the Player

Players shouldn't have to reverse-engineer the Value Ratio. The shop UI surfaces a fair-price band per item so pricing is an informed decision.

```
FairPriceMax = EquipScore / MIN_VALUE_RATIO
Suggested band = [ FairPriceMax x 0.4 , FairPriceMax x 0.8 ]
```

| Price vs. band | Hero reaction | Player outcome |
|---|---|---|
| Below band | Buys eagerly | High volume, thin margin |
| In band | Buys normally | Healthy margin + volume (target) |
| Above band | Hesitates; only strong upgrades sell | Low volume |
| Above FairPriceMax | Refuses (Value Ratio) | No sales |

**Why a ceiling makes pricing fun:** With a hard refusal point, pricing becomes a real tradeoff between margin and volume instead of "set it as high as possible." The optimal strategy is to price inside the band — which is also the most profitable — so smart play and believable play align.

---

## Equipment Durability & Maintenance

> In v2.0 a hero bought a weapon and kept it forever, which eventually stalls spending. Durability creates a permanent gold sink and keeps the repair economy alive.

### Two Options (MVP picks B)

| Option | How it works | Trade-off |
|---|---|---|
| A — Durability points | Each item has 100 durability; drops per hunt; repair restores it for gold | More realistic, more UI & state |
| B — Maintenance fee | Gear loses ~1% condition per hunt; hero auto-pays a small repair fee on return | Simpler; recommended for MVP |

### MVP Rule (Option B)

```
Per hunt:  condition -= WEAR_PER_HUNT      (default 1%)
On return: repairFee = itemValue x (1 - condition)
           hero pays repairFee at the Repair Bench
```

- The fee scales with how good (expensive) the gear is — legendary heroes pay more to stay sharp.
- If a hero can't afford repairs, gear effectiveness drops until they earn enough — a natural soft cap on over-gearing.
- Repair-bench upgrades can lower the fee, giving the player another investment lever.

### Durability Math Detail

| Scenario | Condition on return | Fee (baseValue 100) |
|---|---|---|
| 10 hunts since repair | 0.90 | 10 gold |
| 25 hunts | 0.75 | 25 gold |
| 50 hunts (neglected) | 0.50 | 50 gold |

### Option A — Durability Points (Post-MVP)

If deeper itemization is wanted later, swap the flat fee for tracked durability:
- Each item has maxDurability (e.g., 100) and current durability; hunting consumes points (more vs. tougher monsters).
- Repair restores points for gold at the Repair Bench; cost scales with points restored and item tier.
- At 0 durability the item is unequipped (broken) until repaired — higher stakes, more UI and state.

**Recommendation:** Ship Option B for MVP — it delivers the gold sink with almost no extra UI. Only move to Option A if playtests show players want gear management as a system in its own right.

---

## The Three Gold Sinks Together

| Sink | Drains gold when | Tuning lever |
|---|---|---|
| Gear purchases | Heroes buy upgrades | BUY_THRESHOLD, prices |
| Repair fees | Heroes return from hunts | WEAR_PER_HUNT, baseValue |
| Hospital fees | Heroes are defeated | RECOVER cost, zone tier |

**Balancing target:** Across a typical hunting cycle, a hero should spend most of what it earns: roughly one meaningful upgrade every few hunts, steady small repair fees, and the occasional hospital bill. If gold balances climb without limit, raise wear or lower drop ranges.

---

## Tunables Summary

| Constant | Default | Effect |
|---|---|---|
| EQUIP_WEIGHTS | atk 1.0, def 0.8, crit 1.5, hp 0.1 | Equipment Score |
| BUY_THRESHOLD | 3.0 | How freely heroes buy |
| MIN_VALUE_RATIO | 0.04 | Rip-off rejection point |
| WEALTH_MODS | 0.8 / 1.0 / 1.2 | Frugal/Normal/Spender |
| WEAR_PER_HUNT | 0.01 | Condition lost per hunt |
| FAME_DISCOUNT_K | small | Fame's price cut for the hero |
| MIN_PRICE_MULTIPLIER | 0.5 | Floor on the fame discount — items never free |

---

## Related Documents

- **Required Reading Before Editing:** [03_HeroSystem](03_HeroSystem.md), [07_Economy](07_Economy.md)
- **Frequently Used Together:** [05_Combat](05_Combat.md), [09_Crafting](09_Crafting.md), [14_FameReputation](14_FameReputation.md)
- **Never Edit Without Reading:** [07_Economy](07_Economy.md), [03_HeroSystem](03_HeroSystem.md)
