
**GAME DESIGN DOCUMENT**
**HEROES OF HOLLOW REACH**
A Town-Management Hero-Sim RPG
Autonomous heroes · a living town economy · emergent stories
**90% Evil Hunter Tycoon   +   10% RimWorld**
Platform: Roblox (Luau)      Document: Game Design (GDD)
Version 3.0  ·  Adds zone AI, durability, pricing rules, wealth, goals, prestige  ·  Status: Draft

# What’s New in Version 3.0
Version 3.0 folds in the second round of technical review. v2.0 added the core formulas and economy numbers; v3.0 deepens hero behaviour, closes the remaining economy exploits, and adds the long-term systems (goals, prestige) that carry retention. Four companion design documents accompany this revision (see §20).

**Area**
**Change in v3.0**
**Zone selection AI**
**Added a Zone Score formula so level shapes behaviour (§5.3)**
**Equipment durability**
**Added a maintenance/wear gold sink (§8)**
**Pricing rules**
**Heroes refuse overpriced gear via a Value Ratio check (§9)**
**Hero wealth classes**
**Frugal / Normal / Spender spending multipliers (§10)**
**Dungeon distribution**
**Explicit gold/loot/fame split rules (§14.2)**
**Active Fame**
**Fame now drives discounts, visitors, quests, recruits (§15)**
**Hero Goals**
**New lightweight goal system that auto-generates stories (§16)**
**Prestige / endgame**
**New Rank-S reset with Legacy Points (§17)**
**Event categories**
**Log entries are now typed & filterable (§18.2)**

**Carried over from v2.0**
Need Score & Equipment Score buying (§6), economy reward tables (§7), Hospital recovery instead of permadeath (§12), Friend/Rival relationships (§13), hero spawning & cap (§11), and the 3-stage MVP ladder (§19).

# Table of Contents



# 1. Game Overview
## 1.1 High Concept
Heroes of Hollow Reach is a town-management RPG in which the player does not control a hero — they run the town the heroes depend on. Heroes arrive, live their own lives, march out to hunt monsters, return wounded and wealthy, and spend their gold at the player’s shops. The player crafts the gear, potions, and facilities that make those heroes stronger, and profits from every blade sold and bed rented.
The simulation is 90% Evil Hunter Tycoon — autonomous heroes, a town-driven economy, idle/management progression — layered with 10% RimWorld depth: traits, personalities, relationships, moods, goals, and an emergent story log.

**The One-Sentence Pitch**
You don’t swing the sword — you build the town that arms the heroes who do, and you watch the legends (and feuds, and funerals) write themselves.

## 1.2 Genre & Pillars
**Attribute**
**Definition**
**Genre**
**Management / Tycoon RPG with idle-sim elements**
**Perspective**
**Top-down / isometric town view**
**Session Style**
**Active management + idle/offline progression**
**Target Platform**
**Roblox (PC, mobile, tablet, console)**
**Target Audience**
**Ages 10+, fans of tycoon, idle-RPG, and colony-sim games**
**Monetization**
**Robux: cosmetics, convenience boosts, extra hero slots (not pay-to-win)**

### Design Pillars
- Heroes live, the player provides. No direct combat control; the player’s leverage is the town.
- Every unit is a character. Traits, personality, mood, goals, and bonds make heroes feel alive.
- Profit from the loop. Hero success feeds the economy; the economy funds bigger hero success.
- Stories players retell. The event log should regularly produce screenshot-worthy moments.
- Respect the AFK player. The town keeps earning while the player is away.

# 2. Core Gameplay Loop
The game runs two interlocking loops. The Hero Loop is fully autonomous. The Player Loop is where the human acts. They feed each other continuously.
## 2.1 The Hero Loop (Autonomous)
- Rest & Restock — recovers HP, heals, re-buys consumables.
- Shop — evaluates shop items via Need Score (§6) and the price Value Ratio (§9).
- Depart — picks the highest Zone Score zone for its level, personality, and mood (§5.3).
- Hunt — auto-fights monsters, earns gold and loot, wears gear (§8), pursues goals (§16).
- Return or Fall — retreats when low, or is hospitalized if defeated (§12).
- React — outcomes adjust mood, bonds, fame, goal progress; an event may be logged. Repeat.

## 2.2 The Player Loop (Active)
- Observe — read the event log, hero stats, moods, goals, and shop demand.
- Craft — produce gear, potions, and materials at workshops.
- Price & Stock — set shop inventory and prices within what heroes will pay (§9).
- Invest — upgrade buildings, unlock recipes, expand the town.
- Influence — assign zones, gift gear, build mood facilities (never direct control).

## 2.3 The Economic Flywheel
**Step**
**What Happens**
**Feeds Into**
**1. Player crafts gear**
**Workshops turn materials into sellable items**
**Shop inventory**
**2. Heroes buy**
**Heroes buy upgrades they score as worth the price**
**Player gold + hero power**
**3. Heroes hunt**
**Stronger gear = deeper zones, more loot**
**Loot + materials + XP**
**4. Heroes return richer**
**Gold and rare drops re-enter the town**
**Hero spending power**
**5. Player reinvests**
**Profit funds upgrades & recipes**
**Better gear (back to step 1)**

**The balance that makes or breaks the game**
If gear is too cheap, the player starves. If it’s too expensive, heroes refuse it (§9), stay weak, and stop spending. Durability (§8) and hospital fees (§12) act as gold sinks so wealth never snowballs. Every number in §5–§10 exists to keep this tension tunable.

# 3. Core Systems — The Tycoon Layer (90%)
## 3.1 Autonomous Heroes
Heroes are independent agents. The player recruits and equips them but never pilots them. Each runs a state machine driven by needs, level, gear, personality, mood, and goals.
**State**
**Trigger**
**Behaviour**
**Idle/Rest**
**Low HP or just returned**
**Recovers at inn/campfire, socializes**
**Shopping**
**Has gold + a positive Need Score**
**Buys upgrades that clear the threshold & value check**
**Travelling**
**Decided to hunt**
**Walks to the highest-scoring zone (§5.3)**
**Hunting**
**In a zone**
**Auto-combats, manages own potions, wears gear**
**Retreating**
**HP critical / out of potions**
**Flees toward town**
**Hospitalized**
**Defeated in combat**
**Recovers over time, then returns (§12)**

## 3.2 Town Economy (Buildings)
**Building**
**Function**
**Player Action**
**Weaponsmith**
**Crafts weapons**
**Choose recipes, queue crafting**
**Armorer**
**Crafts armor & shields**
**Manage materials and tiers**
**Alchemy Lab**
**Brews potions & consumables**
**Keep heroes supplied**
**General Shop**
**Sells items to heroes**
**Set inventory and pricing (§9)**
**Inn / Tavern**
**Heroes rest & socialize**
**Upgrade for mood & recovery (rent income)**
**Market Stall**
**Buys raw loot from heroes**
**Acquire materials cheaply**
**Hospital**
**Heals defeated heroes**
**Upgrade to cut recovery time (§12)**
**Repair Bench**
**Restores gear durability**
**Heroes auto-pay repair fees (§8)**

## 3.3 Character Progression & Classes
Classes carry a clear  MVP  /  LATER  split so a solo developer balances three classes first, not five.
**Class**
**Role**
**Identity**
**Scope**
**Warrior**
**Frontline tank/melee**
**High HP & defense**
**MVP**
**Archer**
**Ranged DPS**
**Fast, mobile, kites**
**MVP**
**Mage**
**Burst/AoE caster**
**Glass cannon, clears packs**
**MVP**
**Cleric**
**Support/healer**
**Self-sustain, buffs allies**
**Later**
**Rogue**
**Crit/loot specialist**
**High crit, better drops**
**Later**

### Progression Axes
- Levels & XP: each level grants stat points and skill slots.
- Core Stats: HP, ATK, DEF, SPD, CRIT (+ class stat such as Mana).
- Skills: auto-used active/passive abilities, upgradeable.
- Equipment: weapon, armor, accessory slots; rarity Common → Legendary; wears down (§8).
- Rank: Rookie → Veteran → Elite → Legendary, gating zones and feeding Fame (§15).

## 3.4 World Progression
**Zone Tier**
**Example**
**Content**
**Gate**
**Tier 1**
**Greenwood Fields**
**Slimes, wolves — starter farm**
**From start**
**Tier 2**
**Shadow Marsh**
**Tougher packs, first elites**
**Veteran rank**
**Tier 3**
**Emberpeak Caves**
**Mini-bosses, rare materials**
**Town upgrade + Elite**
**Dungeons**
**The Sunken Vault**
**Multi-room, boss at the end**
**Party of heroes (§14)**
**Raid Bosses**
**The Reach Wyrm**
**High-end, best loot**
**Legendary heroes + max town**

## 3.5 Town Development
- Upgrade buildings to higher tiers (better recipes, more output, lower craft times).
- Unlock new building types and crafting trees as the town levels up.
- Raise the hero cap (§11) — more residents = more economy and more stories.
- Build mood facilities (gardens, statues, taverns) that lift town-wide morale (§6.4).

# 4. Hero Depth — The Colony-Sim Layer (10%)
This layer is the smaller share of systems but the larger share of personality. It turns autonomous units into individuals with quirks, feelings, bonds, and ambitions. The sections that follow give it real numbers and a strict MVP scope.
## 4.1 Traits
Each hero rolls a small set of fixed traits at creation — permanent modifiers that shape behaviour and growth.
**Trait**
**Effect (numeric example)**
**Flavour**
**Brave**
**Retreat threshold 15% (vs 30% default); +confidence in zone choice**
**Charges in where others flee**
**Lazy**
**Rest duration ×1.5; hunts less often**
**Loves the tavern too much**
**Lucky**
**Rare-drop chance ×1.25; 5% chance to survive a fatal blow at 1 HP**
**Fortune favors them**
**Genius**
**XP gain ×1.3; skill-up cost ×0.8**
**Learns fast, climbs fast**
**Greedy**
**Reward weight in Zone Score ×1.3; pushes one tier deeper**
**Never leaves gold behind**

Numbers above are starting values to tune. Traits may be positive, negative, or double-edged; rare traits give the player a reason to value (and protect) specific heroes.

## 4.2 Personality
Where traits are discrete modifiers, personality is a behavioural lean that biases AI decisions — zone choice (§5.3), risk appetite, and spending (§6).
**Personality**
**Buying / Zone bias**
**Behaviour**
**Aggressive**
**Weapons ×1.3; lower danger penalty**
**Targets tougher zones; buys offense**
**Cautious**
**Armor ×1.3, Potions ×1.3; higher danger penalty**
**Prefers safe zones; buys survival**
**Explorer**
**Bonus to newly-unlocked zones**
**Seeks new zones first**
**Competitive**
**All gear ×1.2 when behind a rival**
**Spends to out-perform rivals**

**Traits vs. Personality — the distinction**
Traits = fixed mechanical numbers (Lucky raises drop rate).
Personality = behavioural bias (an Aggressive hero chooses the scarier zone and buys weapons over armor).
A Lucky + Aggressive hero dives deep AND drops rare loot — emergent character, no extra content authored.

# 5. Zone Selection AI
 NEW IN v3.0   In v2.0 a hero “picked a zone” and a level-1 and level-20 hero behaved alike. A Zone Score makes that choice depend on power, personality, and mood — the single biggest believability upgrade.

## 5.1 The Zone Score
Each hunting cycle, the hero scores every unlocked zone and walks to the highest. The formula balances reward against the hero’s confidence it can survive there.
**ZoneScore = RewardValue**
**× PersonalityBias   (§4.2)**
**× MoodFactor        (§6 mood band)**
**× Confidence        (§5.2)**
**− DangerPenalty     (§5.2)**

- RewardValue: expected gold + loot value of the zone (from §7.1).
- PersonalityBias: Aggressive/Explorer raise it for hard or new zones; Cautious lowers it.
- MoodFactor: happy heroes take on more; miserable heroes stay shallow.

## 5.2 Confidence & Danger
Confidence is the hero’s power relative to the zone; Danger is the cost of dying there. Together they stop a rookie from marching into a boss cave.
**Confidence  = clamp(HeroPower / ZonePower, 0, 2)**
**DangerPenalty = ZonePower × DEATH_AVERSION**
**× (Cautious ? 1.5 : 1.0)**

### Worked Example — why level now matters
A Tier-3 cave (high reward, high ZonePower) scored by two heroes:
**Term**
**Level 1 Rookie**
**Level 20 Veteran**
**RewardValue**
**High (same)**
**High (same)**
**Confidence**
**0.1 (way underpowered)**
**1.4 (comfortably strong)**
**DangerPenalty**
**Large**
**Small**
**Zone Score**
**Low / negative → avoids**
**High → chooses it**

**The payoff**
The rookie self-selects safe Tier-1 farm; the veteran seeks the lucrative cave. Same code, opposite behaviour — driven entirely by stats, personality, and mood. Greedy or Aggressive heroes shade their choices riskier; Cautious heroes play it safe. (Full algorithm in companion doc “Zone Selection AI” and TDD §5.5.)

# 6. Hero Spending & Equipment Logic
 CRITICAL SYSTEM   The system the player tunes most. Two formulas: Equipment Score (how good is this item?) and Need Score (should I buy it?). The price gate lives in §9.

## 6.1 Equipment Score
**EquipScore = ATK × 1.0 + DEF × 0.8 + CRIT × 1.5 + HP × 0.1**

## 6.2 Need Score & the Buy Decision
**UpgradeValue = ShopItemScore − EquippedItemScore   (>0 only)**

**NeedScore = UpgradeValue**
**× PersonalityModifier  (§4.2)**
**× MoodModifier         (§6.4)**
**× TraitModifier        (§4.1)**
**× WealthModifier       (§10)**

**BUY  if  NeedScore > BUY_THRESHOLD**
**AND  ValueRatio OK (§9)**
**AND  hero.gold ≥ item.price**

## 6.3 Worked Example
An Aggressive, Happy, Normal-wealth hero eyeing an Iron Sword (score 12) over a Bronze Sword (score 7):
**Term**
**Value**
**Source**
**UpgradeValue**
**12 − 7 = 5**
**Score gap**
**PersonalityModifier**
**× 1.3**
**Aggressive favors weapons**
**MoodModifier**
**× 1.2**
**Happy (+20%)**
**WealthModifier**
**× 1.0**
**Normal spender (§10)**
**Need Score**
**= 7.8**
**product**
**Threshold**
**3.0**
**Tunable**
**Decision**
**BUY (7.8 > 3.0)**
**if price is fair & affordable**

## 6.4 Mood → Spending (MoodModifier)
**Band**
**Range**
**MoodModifier**
**Behaviour**
**Happy**
**75 – 100**
**× 1.2**
**Bolder hunting, social, spends freely**
**Content**
**45 – 74**
**× 1.0**
**Normal behaviour**
**Low**
**20 – 44**
**× 0.8**
**Less efficient, rests more**
**Miserable**
**0 – 19**
**× 0.5, no luxury items**
**Refuses tough zones; barely shops**

Mood inputs (victory +8, upgrade +5, defeat −8, hospitalized −12, friend lost −15) decay toward a baseline of 50. Keeping heroes happy directly grows revenue — the payoff for investing in the depth layer.

# 7. Economy Numbers — Where Gold Comes From
All hero wealth originates from monster loot. These tables define the source so inflation stays controllable. Values are starting points for tuning.
## 7.1 Monster Rewards by Zone Tier
**Monster (tier)**
**Gold Drop**
**Loot Drop Chance**
**XP**
**Slime (T1)**
**5 – 10**
**15%**
**4**
**Wolf (T1)**
**10 – 15**
**20%**
**7**
**Marsh Lurker (T2)**
**25 – 40**
**30%**
**18**
**Cave Brute (T3)**
**60 – 90**
**35%**
**40**
**Elite (any)**
**× 3 of base**
**60%**
**× 4 of base**

## 7.2 Dungeon & Boss Rewards
**Encounter**
**Gold**
**Loot**
**Notes**
**Dungeon clear**
**300 – 600**
**1 guaranteed rare**
**Split by §14.2 rules**
**Mini-boss**
**150 – 250**
**50% rare**
**Fires a triumph event**
**Raid boss**
**1,500 – 3,000**
**1 guaranteed epic + Fame**
**Major event + Fame spike (§15)**

## 7.3 Money In / Money Out (Player)
**Player Income**
**Player Expense**
**Item sales to heroes (core revenue)**
**Buying/refining raw materials**
**Inn & facility rent/fees**
**Building construction & upgrades**
**Repair-bench fees (§8)**
**Recipe unlock costs**
**Buying loot cheap, refining, reselling**
**Hospital & recruitment costs (§12, §11)**

**Three gold sinks keep inflation in check**
1) Gear purchases (§6).  2) Durability repair fees (§8).  3) Hospital fees on defeat (§12).  Tune drop ranges in 7.1 against item prices so a hero affords roughly one meaningful upgrade per few hunts — not one per kill.

# 8. Equipment Durability & Maintenance
 NEW IN v3.0   In v2.0 a hero bought a weapon and kept it forever, which eventually stalls spending. Durability creates a permanent gold sink and keeps the repair economy alive.

## 8.1 Two Options (MVP picks B)
**Option**
**How it works**
**Trade-off**
**A — Durability points**
**Each item has 100 durability; drops per hunt; repair restores it for gold**
**More realistic, more UI & state**
**B — Maintenance fee**
**Gear loses ~1% condition per hunt; hero auto-pays a small repair fee on return**
**Simpler; recommended for MVP**

## 8.2 MVP Rule (Option B)
**Per hunt:  condition −= WEAR_PER_HUNT      (default 1%)**
**On return: repairFee = itemValue × (1 − condition)**
**hero pays repairFee at the Repair Bench**

- The fee scales with how good (expensive) the gear is — legendary heroes pay more to stay sharp.
- If a hero can’t afford repairs, gear effectiveness drops until they earn enough — a natural soft cap on over-gearing.
- Repair-bench upgrades can lower the fee, giving the player another investment lever.

Full pricing math and the upgrade-path option (A) are in the companion doc “Item Pricing & Market Rules.”

# 9. Item Pricing & the Value Ratio
 NEW IN v3.0   This closes the biggest remaining economy exploit: in v2.0 a player could set an absurd price and a hero would still buy if the Need Score cleared. Heroes must now judge price-for-power.

## 9.1 The Value Ratio
**ValueRatio = EquipScore / Price**

**Hero refuses the item if  ValueRatio < MIN_VALUE_RATIO**

### Worked Example — the rip-off check
**Item**
**Score**
**Price**
**Value Ratio**
**Decision**
**Iron Sword**
**10**
**100**
**0.10**
**Fair — considers buying**
**Iron Sword**
**10**
**5000**
**0.002**
**“No thanks.”**

## 9.2 Price Guidance for the Player
- The shop UI shows a suggested fair-price band per item (derived from its score) so players price profitably without guessing.
- Wealth class (§10) and Fame discounts (§15) shift each hero’s personal tolerance slightly.
- MIN_VALUE_RATIO is a global tunable: raise it and heroes get pickier; lower it and they tolerate markups.

**Why this is the most important economy fix**
Without a value check, the “optimal” player strategy is to exploit dumb AI with sky-high prices, which breaks the simulation’s believability and its balance. The Value Ratio means pricing is a real decision with a ceiling — greedy pricing simply loses sales. (Full market rules in the companion doc.)

# 10. Hero Wealth Classes
 NEW IN v3.0   In v2.0 all heroes spent alike. A wealth disposition adds cheap economic variety and more believable shoppers.

## 10.1 The WealthModifier
Each hero rolls a spending disposition at creation. It multiplies Need Score (§6.2), making some heroes tightfisted and others free-spending.
**Wealth Class**
**WealthModifier**
**Behaviour**
**Frugal**
**× 0.8**
**Hoards gold; only clear upgrades tempt them**
**Normal**
**× 1.0**
**Average shopper**
**Spender**
**× 1.2**
**Buys readily; keeps your shop busy**

- Optional alternative naming — Poor / Middle / Rich — if tied to a hero’s gold reserves rather than disposition.
- Wealth class shows on the hero detail screen and adds flavor to event-log lines (“the frugal Garrick finally splurged…”).
- Trivial to implement: one extra field and one multiplier in the existing buy formula.

# 11. Hero Spawning & Population
## 11.1 Arrival
**Every ARRIVAL_INTERVAL (default 10 min):**
**if townHeroCount < HeroCap:**
**base 20% chance a new hero arrives**
**(raised by Town Fame, §15)**

- New arrivals roll class (MVP: Warrior/Archer/Mage), traits, personality, and wealth class (§10).
- Higher town Fame raises both arrival chance and recruit quality (§15).
- The player may pay gold to recruit on demand, bypassing the timer (still cap-limited).

## 11.2 Hero Cap
**HeroCap = TownLevel × 5**

## 11.3 Leaving & Retirement
**Exit**
**Trigger**
**Result**
**Quits (mood)**
**Mood stays Miserable too long**
**Leaves town (post-MVP; off by default)**
**Retires**
**Max level / very high age**
**Becomes an honored NPC; frees a slot, grants Fame**
**Hospitalized**
**Defeated (§12)**
**Temporarily out, not gone**

For MVP heroes do not quit — the simplest stable population. Retirement is gentle late-game slot recycling, not punishment.

# 12. Defeat & Recovery (No Permadeath in MVP)
 FROM v2.0   Players get attached to heroes; losing a rare one permanently causes rage-quits. MVP removes permadeath entirely.

**Defeated  →  Hospital  →  Recovery Time  →  Back to Work**

**Stage**
**What Happens**
**Defeated**
**HP hits 0 in a zone; hero is carried to the Hospital, not killed**
**Hospital**
**Occupies a recovery bed; player may pay gold to speed healing**
**Recovery Time**
**Scales with zone tier; Hospital upgrades reduce it**
**Mood hit**
**−12 mood and a setback event-log entry**
**Back to Work**
**Returns at full HP and resumes the Hero Loop**

## 12.1 Hardcore Mode (Later)
- Opt-in mode where defeat is permanent, for players who want RimWorld-style stakes.
- Kept out of MVP so the default experience never punishes attachment.
- Pairs with higher rewards and a memorial in the event log.

# 13. Relationships (Trimmed for MVP)
 FROM v2.0   Every relationship type multiplies event complexity. MVP ships only Friend and Rival; Lovers and Family are deferred.

**Relationship**
**Scope**
**Forms From**
**Effect**
**Friend**
**MVP**
**Resting/hunting together, good outcomes**
**+3 mood together; may travel to same zone**
**Rival**
**MVP**
**Competition, contested kills, clashing traits**
**Drives growth; mood swing on losing to them**
**Lover**
**Later**
**High affinity over time**
**Strong mood bond; deferred**
**Family**
**Later**
**Pre-set or formed bonds**
**Loyalty, shared events; deferred**

- Friendships and rivalries shift over time — a rival can become a friend and vice versa.
- Friends may bias toward the same hunting zone; rivals push each other to grow.
- A friend being hospitalized causes a notable mood hit and an event-log entry.

# 14. Party System & Dungeon Rewards
 FROM v2.0   +  NEW IN v3.0   reward distribution rules. PartyService is required for dungeons.

## 14.1 Party Structure
**Element**
**Definition**
**Size**
**2–4 heroes (MVP: fixed 3)**
**Leader**
**Highest-level or player-pinned hero; makes party zone decisions**
**Roles**
**Tank / DPS / Support inferred from class (informational in MVP)**
**Join/Leave**
**Forms from idle, healthy, eligible heroes; disbands on clear/wipe**

## 14.2 Reward Distribution Rules
 NEW IN v3.0   v2.0 said “split rewards” without saying how. Explicit rules now, so this never needs a redesign.

**Reward**
**Distribution Rule**
**Rationale**
**Gold**
**Equal split across all members**
**Simple, fair, predictable**
**Loot**
**Weighted roll — contribution & Luck raise odds**
**Rewards carries; keeps drops exciting**
**Fame**
**Full amount to every member**
**Everyone shares the legend (§15)**
**XP**
**Equal split, slight bonus to lowest level**
**Helps under-leveled members catch up**

## 14.3 Party AI
- The leader chooses the dungeon (via Zone Score, §5) and advances rooms; members follow as a group.
- Combat resolves per member against room monsters, reusing solo combat math.
- If summed party HP drops below a group threshold, the whole party retreats together.
- Bonded heroes (§13) prefer to party together.

# 15. Fame & Reputation (Now Active)
 EXPANDED IN v3.0   v2.0 Fame was mostly a number. It now touches multiple systems, so a hero’s legend has real gameplay weight.

## 15.1 Hero Fame (0–1000)
**Fame Source**
**Fame Gained**
**Boss kill**
**+100**
**Rare/epic drop**
**+25**
**Reaching Legendary rank**
**+250**
**Dungeon clear**
**+60**
**Completing a hero goal**
**+40 (§16)**

## 15.2 What Fame Now Does
**Effect**
**How it works**
**Hero popularity**
**Famous heroes draw town visitors who spend at shops**
**Special quests**
**High-fame heroes unlock unique commissions & events**
**Shop discounts**
**Famous heroes negotiate small discounts (and still buy more overall)**
**Recruit quality**
**High Town Fame attracts stronger, rarer arrivals (§11)**
**Town reputation**
**Town Fame = sum of hero Fame; gates prestige content (§17)**

**Why active Fame is worth it**
By wiring Fame into visitors, quests, discounts, and recruiting, a famous hero visibly changes the town around them — turning a lucky rookie into “the famous one” and giving players a reason to chase legends. It reuses events you already fire, so the cost is low.

# 16. Hero Goals
 NEW IN v3.0   The reviewer’s “biggest missing feature.” Goals are very RimWorld-like but lightweight, and they generate memorable stories automatically.

## 16.1 What a Goal Is
Each hero carries one or two personal goals, rolled from a template list and shaped by class, traits, and personality. A goal is just a target with progress tracking — cheap to implement, high emotional payoff.
**Goal Template**
**Tracks**
**Example Fit**
**Become Legendary**
**Reach Legendary rank**
**Any ambitious hero**
**Slay 100 Wolves**
**Kill count of a monster type**
**Aggressive / Competitive**
**Earn 10,000 Gold**
**Lifetime gold earned**
**Greedy / Spender**
**Own an Epic Weapon**
**Equip an item of Epic+ rarity**
**Warrior / Archer**
**Clear the Sunken Vault**
**Complete a specific dungeon**
**Explorer**

## 16.2 Progress & Rewards
**Goal:  { type, target, progress }**
**progress updates from the same bus events combat already fires**

**On completion:  Mood +big,  Fame +40 (§15),  log a Legendary-class event**
**Then:  roll the hero a new goal**

- Goals show as a progress bar on the hero detail screen — players watch them inch forward.
- Completion fires a headline event: “Aria finally acquired her Epic Bow.”
- Because goals reuse existing kill/gold/rank/loot events, the implementation cost is small.

**Why goals make players remember heroes**
A hero with a visible ambition stops being a unit and becomes a character with a story arc. When Aria spends 40 hunts chasing an Epic Bow and finally gets it, the player remembers Aria. That is the single cheapest way to multiply attachment — see the companion doc “Hero Goals System” for the full template list and weighting.

# 17. Prestige & Endgame
 NEW IN v3.0   v2.0 progression ended at “better town → better heroes → better zones → then what?” Prestige adds the long-term loop that drives retention.

## 17.1 The Prestige Loop
**Town reaches Rank S  →  Prestige (optional reset)**
**→  Gain Legacy Points**
**→  Spend on permanent bonuses**
**→  Rebuild faster & stronger**

## 17.2 Legacy Points & Permanent Bonuses
**Legacy Upgrade**
**Permanent Effect**
**Founder’s Coffers**
**Start each run with bonus gold**
**Veteran Network**
**Higher base recruit quality**
**Master Craft**
**Faster crafting / cheaper recipes**
**Hall of Legends**
**Keep one chosen hero across prestige**
**Renowned Town**
**Permanent Fame & visitor bonus (§15)**

- Prestige is always optional — players who just want to keep building never have to reset.
- “Hall of Legends” lets a player carry their favorite hero forward, protecting attachment across resets.
- Each prestige makes the early loop faster, so repeat runs feel like acceleration, not grind.

Full Rank-S requirements, the Legacy Point formula, and the upgrade tree are in the companion doc “Prestige / Endgame System.”

# 18. Player Experience & UI
## 18.1 Core Screens
**Screen**
**Purpose**
**Town View**
**Isometric town; heroes visibly move, shop, rest, head out**
**Hero Roster**
**All heroes with class, level, mood, fame, wealth, traits**
**Hero Detail**
**Stats, skills, gear (+condition), traits, personality, relationships, mood, fame, goals**
**Crafting/Shops**
**Recipes, queues, inventory, pricing with fair-price guidance (§9)**
**World Map**
**Hunting zones, dungeons, unlock status**
**Event Log**
**Filterable feed of emergent story events (§18.2)**

## 18.2 Event Log Categories
 NEW IN v3.0   Once hundreds of events exist, an unfiltered feed is noise. Typed categories let players filter and find the moments they care about.

**Category**
**Example Entry**
**Combat**
**“Kaela slew the Emberpeak Drake.”**
**Relationship**
**“Boone and Mira became friends.”**
**Economy**
**“The frugal Garrick finally splurged on plate armor.”**
**Town**
**“The Hospital was upgraded to Tier 2.”**
**Rare**
**“Nova found an epic relic in the Vault.”**
**Legendary**
**“Aria completed her life’s goal and reached Legendary rank.”**

### Feedback Principles
- Heroes readable at a glance — mood, class, and status shown on/near the avatar.
- Big moments surface as toasts and pin to the event log under their category.
- Economic feedback is immediate — sales, profit, demand, and fair-price bands are easy to read.
- Mobile-first: touch-friendly, scalable UI for Roblox’s cross-platform audience.

# 19. Scope — A Solo-Developer MVP Ladder
Build the smallest fun loop first, then layer depth. Each stage is shippable and testable on its own.

## 19.1 Stage 0 — Prove the Loop
**Hero Spawn → Hero Hunt → Earn Gold → Buy Gear → Event Log**

**Include**
**Explicitly Exclude (for now)**
**Autonomous heroes, 3 classes**
**Relationships of any kind**
**Hero spawning + cap (§11)**
**Goals, Fame, Prestige**
**Zone Score selection (§5)**
**Dungeons, parties, bosses**
**Equipment Score + Need Score + Value Ratio (§6, §9)**
**Wealth classes (or keep all Normal)**
**Simple durability fee (§8)**
**Multiple workshops/recipe trees**
**Basic crafting + one shop**
**Mood (or mood = cosmetic only)**
**Hospital recovery (§12)**
**Permadeath / Hardcore**
**Basic event log**
**Event categories & filters**

**Stage 0 success test**
Is it satisfying to watch heroes spawn, choose sensible zones, earn gold, and buy your gear — with the log giving them identity? If yes, proceed. If no, fix the loop first; depth won’t save an unfun core.

## 19.2 Stage 1 — First Depth
- Turn on Mood with its spending modifier (§6.4) and wealth classes (§10).
- Add Friend & Rival relationships (§13).
- Add Hero Goals (§16) and active Fame (§15) — the attachment multipliers.

## 19.3 Stage 2 — Expand the World & Endgame
- Party system & dungeons with distribution rules (§14); then mini-bosses and the raid boss.
- Classes 4–5 (Cleric, Rogue), deeper crafting, event categories (§18.2).
- Prestige & Legacy Points (§17); optional Hardcore mode (§12.1).

# 20. Companion Design Documents
Per the review, four focused design documents accompany this GDD. They expand the systems most likely to need detail before coding. After these, the recommendation is to stop writing and build Stage 0.

**Document**
**Expands**
**GDD Link**
**Zone Selection AI**
**Full Zone Score algorithm, tuning, edge cases**
**§5**
**Item Pricing & Market Rules**
**Value Ratio, durability math, fair-price guidance**
**§8, §9**
**Hero Goals System**
**Goal templates, weighting, progress & rewards**
**§16**
**Prestige / Endgame System**
**Rank-S gate, Legacy Points, upgrade tree**
**§17**

**The bottom line**
If the Stage 0 loop — spawn, hunt, earn, buy, log — is fun, the rest of this design is strong enough to carry the project. Build that first; everything else is additive.

**End of Game Design Document (v3.0)**
Companions: Technical Design Document (TDD) v3.0, plus the four design docs listed in §20.

