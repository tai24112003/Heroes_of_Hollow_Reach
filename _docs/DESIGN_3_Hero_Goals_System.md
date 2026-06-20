
**COMPANION DESIGN DOCUMENT**
**HERO GOALS SYSTEM**
Giving every hero an ambition
Lightweight goals that generate stories automatically
**Heroes of Hollow Reach  ·  Roblox (Luau)**
Version 1.0  ·  Companion to GDD/TDD v3.0

# 1. Purpose
This document specifies the Hero Goals system — the feature the reviewer called the “biggest missing feature.” It expands GDD §16 and TDD §9.5. Goals are deliberately lightweight: each is a target with a progress counter that reuses events combat already fires. The payoff is large — a hero with a visible ambition becomes a character players remember.
**Design intent**
Turn “my archer leveled up” into “Aria spent 40 hunts chasing an Epic Bow and finally got it.” The second is a story; the first is a stat. Goals manufacture the first kind for free.

# 2. Anatomy of a Goal
export type Goal = {
    key: string,          -- event key it listens to
    type: string,         -- template id
    target: number,       -- amount to reach
    progress: number,     -- current amount
    flavorActive: string, -- "is hunting wolves"
    flavorDone: string,   -- "slew her 100th wolf"
}

Each hero holds one or two active goals on the Hero record (TDD §4.1). Goals are rolled from templates in Data/Goals.lua, weighted by class, traits, and personality so they fit the character.

# 3. Goal Templates (Launch Set)
**Template**
**Tracks (event key)**
**Target**
**Best Fit**
**Become Legendary**
**ReachedLegendary**
**rank**
**Any ambitious hero**
**Slay 100 Wolves**
**KillType:Wolf**
**100**
**Aggressive / Competitive**
**Monster Hunter**
**KillType:any**
**500**
**Brave / Warrior**
**Earn 10,000 Gold**
**EarnGold**
**10000**
**Greedy / Spender**
**Own an Epic Weapon**
**EquipRarity:Epic**
**1**
**Warrior / Archer**
**Clear the Sunken Vault**
**DungeonCleared:Vault**
**1**
**Explorer**
**Survivor**
**HuntsWithoutDefeat**
**50**
**Cautious**

## 3.1 Weighting
On assignment, each template gets a weight from the hero’s identity; one is chosen by weighted random so goals feel personal rather than arbitrary.
weight = base
       × (classMatch  ? 2.0 : 1.0)
       × (traitMatch  ? 1.5 : 1.0)
       × (persoMatch  ? 1.5 : 1.0)

# 4. Progress & Completion
GoalService is a pure event-bus subscriber (TDD §9.5). The same events that drive combat, economy, and fame also advance goals — no new tracking infrastructure.
EventBus:on("HeroKilledMonster", function(hero, mob)
    GoalService.progress(hero, "KillType:"..mob.species, 1)
    GoalService.progress(hero, "KillType:any", 1)
end)
EventBus:on("GoldEarned",  (h,a) -> GoalService.progress(h,"EarnGold",a))
EventBus:on("ItemEquipped",(h,i) ->
    GoalService.progress(h, "EquipRarity:"..Items[i].rarity, 1))

## 4.1 On Completion
**Mood  += GOAL_MOOD_REWARD     (big, lasting bump)**
**Fame  += GOAL_FAME_REWARD     (default 40, GDD 15)**
**Log a Legendary-category event (GDD 18.2)**
**Roll the hero a fresh goal**

Because completion fires GoalCompleted on the bus, Fame and the event log react automatically — a single goal finishing ripples through three systems with no extra wiring.

# 5. Surfacing Goals to the Player
- Hero Detail screen shows each active goal as a labeled progress bar (“Epic Weapon — 0/1”, “Wolves — 63/100”).
- Nearing completion (≥90%) can pin a subtle “almost there” hint so players catch the moment.
- Completion fires a headline event-log entry: “Aria finally acquired her Epic Bow.”
- Roster view can show a small icon when any hero is one step from a goal.

# 6. Why This Is High-Value, Low-Cost
**Property**
**Detail**
**Cheap to build**
**Reuses existing bus events; one new service, one data file**
**Cheap to run**
**Event-driven; no polling, no hot-loop cost**
**High emotional ROI**
**Gives heroes arcs — the strongest attachment driver**
**Content multiplier**
**A handful of templates × every hero = endless personal stories**
**Feeds other systems**
**Completions drive Fame (§15) and the event log (§18.2)**

# 7. Scope & Tunables
- MVP: one active goal per hero, the launch template set above, simple weighting.
- Later: a second concurrent goal, chained/legendary goals, player-suggested goals.

**Constant**
**Default**
**Effect**
**GOAL_MOOD_REWARD**
**+20**
**Mood bump on completion**
**GOAL_FAME_REWARD**
**40**
**Fame on completion**
**MAX_ACTIVE_GOALS**
**1 (MVP)**
**Concurrent goals per hero**

**Build note**
Ship goals in Stage 1 (GDD §19.2), right after the core loop is fun. They’re the cheapest way to make players care about individual heroes, and they make the event log instantly more meaningful.

