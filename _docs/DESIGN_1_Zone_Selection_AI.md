
**COMPANION DESIGN DOCUMENT**
**ZONE SELECTION AI**
How heroes decide where to hunt
The Zone Score algorithm, tuning, and edge cases
**Heroes of Hollow Reach  ·  Roblox (Luau)**
Version 1.0  ·  Companion to GDD/TDD v3.0

# 1. Purpose
This document specifies how an autonomous hero chooses a hunting destination. It expands GDD §5 and TDD §5.5. The goal is believable behaviour: a level-1 rookie should farm safe ground while a level-20 veteran seeks lucrative, dangerous zones — all from one formula, with no per-level scripting.
**The core idea**
A hero scores every unlocked zone once per departure and walks to the highest. Reward pulls the hero outward; the danger of dying and the hero’s confidence in surviving pull it back. Personality, mood, and traits tilt the balance.

# 2. The Zone Score Formula
**ZoneScore = RewardValue**
**× PersonalityBias**
**× MoodFactor**
**× Confidence**
**− DangerPenalty**

## 2.1 Terms
**Term**
**Definition**
**Source**
**RewardValue**
**Expected gold + loot value per time in the zone**
**Data/Zones.lua (GDD 7.1)**
**PersonalityBias**
**Multiplier from the hero’s personality**
**GDD 4.2**
**MoodFactor**
**Multiplier from the mood band**
**GDD 6.4**
**Confidence**
**clamp(HeroPower / ZonePower, 0, 2)**
**§2.2**
**DangerPenalty**
**ZonePower × DEATH_AVERSION × caution**
**§2.3**

## 2.2 HeroPower & Confidence
HeroPower rolls up the things that keep a hero alive and killing. ZonePower is the zone’s authored difficulty. Confidence is their ratio, clamped so an over-leveled hero doesn’t infinitely prefer trivial zones.
**HeroPower = level × LV_W**
**+ EquipScore(weapon) + EquipScore(armor)**
**+ stats.maxHp × HP_W**

**Confidence = clamp(HeroPower / math.max(1, zone.power), 0, 2)**

At Confidence < ~0.5 the hero is badly outmatched and the term crushes the score; near 1.0 it’s an even match; at 2.0 the zone is comfortable and the cap prevents runaway preference.

**Safety: never divide by zero**
Always wrap the denominator in math.max(1, zone.power). If a zone (e.g. Town or a Safe Zone) has power 0 or an unset value, a raw division yields NaN or infinity in Luau and corrupts the whole zone-selection pass. The floor of 1 guarantees a finite result.

## 2.3 DangerPenalty
**DangerPenalty = zone.power**
**× DEATH_AVERSION        (Config, default 0.5)**
**× (Cautious ? 1.5 : 1.0)**
**× (Brave    ? 0.7 : 1.0)**

DangerPenalty is an absolute subtraction, not a multiplier, so it dominates when reward is modest and fades when reward is high — exactly how a real adventurer weighs a risky big score.

# 3. Worked Examples
## 3.1 Rookie vs. Veteran, same Tier-3 cave
**Term**
**L1 Rookie**
**L20 Veteran**
**RewardValue**
**800**
**800**
**Confidence**
**0.1**
**1.4**
**DangerPenalty**
**−600**
**−600**
**Reward × bias × mood × conf**
**~80**
**~1120**
**ZoneScore**
**≈ −520  (avoids)**
**≈ 520  (chooses)**

## 3.2 Same veteran comparing a safe T1 farm
**Term**
**T1 Farm**
**T3 Cave**
**RewardValue**
**120**
**800**
**Confidence**
**2.0 (capped)**
**1.4**
**DangerPenalty**
**−30**
**−600**
**ZoneScore**
**≈ 210**
**≈ 520  (wins)**

**Reading the result**
The veteran could safely farm T1 (positive score) but the cave scores higher, so it pushes for the bigger prize. A Cautious veteran’s higher DangerPenalty can flip this back to the farm — same code, different personality.

# 4. Personality & Trait Tilts
**Modifier**
**Effect on Zone choice**
**Aggressive**
**PersonalityBias up for high-power zones; pushes deeper**
**Cautious**
**DangerPenalty ×1.5; prefers known, safe zones**
**Explorer**
**Flat bonus to any newly-unlocked zone (novelty)**
**Competitive**
**Bonus to zones where a rival recently succeeded**
**Brave (trait)**
**DangerPenalty ×0.7**
**Greedy (trait)**
**Whole score ×1.3 — chases reward**

# 5. Edge Cases & Rules
- No survivable zone (all scores ≤ 0): hero picks the highest-scoring zone anyway only if it’s the safest available; otherwise it rests/trains in town and re-scores later. Never march into certain death.
- Ties: break by lowest danger, then by nearest zone, then random — avoids all heroes funneling into one zone.
- Re-score cadence: only on town departure (after shopping), never per tick — negligible cost (TDD §5.2).
- Locked zones: excluded from the candidate set entirely (rank/town gates from GDD §3.4).
- Party context: the party leader scores dungeons; members inherit the choice (GDD §14).

# 6. Tunables
**Constant**
**Default**
**Effect**
**DEATH_AVERSION**
**0.5**
**Global danger weight; raise = more cautious heroes**
**LV_W / HP_W**
**tune**
**HeroPower contribution of level & HP**
**EXPLORER_NOVELTY**
**1.25**
**Explorer’s new-zone bonus**
**CONFIDENCE_CAP**
**2.0**
**Ceiling on the confidence ratio**

**Tuning workflow**
Start with DEATH_AVERSION = 0.5 and playtest one zone tier at a time. If heroes suicide into hard zones, raise it. If they never leave the starter zone, lower it or raise RewardValue on deeper zones. Tune in Config only — never in code.

