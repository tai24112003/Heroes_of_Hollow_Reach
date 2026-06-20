
**TECHNICAL DESIGN DOCUMENT**
**HEROES OF HOLLOW REACH**
Technical Architecture & Implementation
Server-authoritative · batched hero agents · data-driven systems
**Platform: Roblox  ·  Language: Luau**
Version 3.2  ·  Cross-system fixes: legacy repair relief, party-safe failsafe, hospital-exempt watchdog, fame-discount floor  ·  Companion to GDD v3.0

# What’s New in Version 3.2
v3.2 fixes cross-system interaction bugs from the fourth review round — cases where two features collide only in a specific edge case. No new systems; these make existing ones safe together.

**Fix**
**Change in v3.2**
**Legacy repair relief**
**Hall-of-Legends heroes pay town-scaled repair fees so endgame gear can’t bankrupt a reset town (§6.5.1)**
**Party-safe failsafe**
**checkStuck disbands a stuck leader’s party first, so members aren’t trapped in a dungeon (§4.3)**
**Hospital-exempt watchdog**
**Hospitalized is excluded from stuck-detection; its recovery scales with tier and could exceed a static timeout (§4.3)**
**Fame-discount floor**
**Shop discount clamped to MIN_PRICE_MULTIPLIER so items are never 100% free (§9.4)**
**Tunables**
**Added MIN_PRICE_MULTIPLIER, LEGACY_REPAIR_FULL_LEVEL, LEGACY_REPAIR_MIN (§7.4)**

# What’s New in Version 3.1
v3.1 is an implementation-hardening pass from the third review round — the bugs you’d hit in the first week of coding. No design changes; these make the spec safe to build directly.

**Fix**
**Change in v3.1**
**Division-by-zero guard**
**Zone Score uses math.max(1, zone.power) (§5.5)**
**Condition-scaled combat**
**EquipScore & combat stats now scale by item condition, so repairs matter (§6.1, §7.1)**
**Batched replication**
**New State Replicator stops the RemoteEvent firehose at 30+ heroes (§11.2)**
**Stuck-hero failsafe**
**Per-state watchdog returns lost heroes to town (§4.3)**
**Persistence library**
**Recommend ProfileStore over a hand-rolled pipeline (§10.3)**
**Tunables**
**Added REPLICATE_HZ and STATE_TIMEOUTS (§7.4)**

**Earlier in v3.0**
Zone Selection AI (§5.5), durability gold sink (§6.5), Value Ratio gate & WealthModifier (§7.2), dungeon reward split (§8.3), active Fame (§9.4), GoalService (§9.5), PrestigeService (§9.6), and typed event categories (§9.3).

# What’s New in Version 3.0
This revision implements the systems added to GDD v3.0 and closes the technical gaps from the second review round.

**Area**
**Change in v3.0**
**Zone Selection AI**
**New Zone Score algorithm in HeroService (§5.5)**
**Durability**
**Per-hunt wear + auto-repair fee in CombatService/Economy (§6.5)**
**Value Ratio gate**
**EquipmentAI now rejects overpriced items (§7.2)**
**Wealth classes**
**WealthModifier added to the buy formula (§7.2)**
**Dungeon distribution**
**Explicit reward-split code in PartyService (§8.3)**
**Active Fame**
**FameService now applies discounts, visitors, quests (§9.4)**
**GoalService**
**New event-driven hero goal tracker (§9.5)**
**PrestigeService**
**New prestige/Legacy Point system (§9.6)**
**Event categories**
**EventLogService entries are now typed (§9.3)**
**Tunables**
**Config table expanded for all new systems (§7.4)**

# Table of Contents



# 1. Purpose & Scope
This document specifies the technical architecture for Heroes of Hollow Reach on Roblox, translating GDD v3.0 systems into a Luau implementation plan. Design rationale lives in the GDD; this document focuses on building it correctly, performantly, and securely.

**Guiding technical principles**
1. Server-authoritative. All simulation, economy, and combat run on the server. The client renders and sends input only.
2. Data-driven. Heroes, items, zones, traits, goals, and all tunable numbers are data, not hard-coded.
3. Simulate in batches. Hundreds of agents must tick cheaply; no per-hero Heartbeat connections.
4. Persist defensively. DataStore is the source of truth; never trust the client, always handle failure.

# 2. Technology Stack
**Layer**
**Technology**
**Use**
**Language**
**Luau**
**All gameplay logic**
**Runtime**
**Roblox Engine**
**Rendering, physics, networking, hosting**
**Server logic**
**ServerScriptService + ModuleScripts**
**Authoritative simulation & services**
**Client logic**
**StarterPlayerScripts (LocalScripts)**
**UI, input, presentation**
**Shared code**
**ReplicatedStorage ModuleScripts**
**Constants, types, item/zone/goal data**
**Networking**
**RemoteEvents / RemoteFunctions**
**Server↔client messaging**
**Persistence**
**DataStoreService (+ MemoryStore optional)**
**Save/load player & town state**
**Monetization**
**MarketplaceService**
**Robux passes & products**
**Scheduling**
**RunService.Heartbeat + task library**
**Simulation ticks & throttling**

Recommended tooling: Rojo for code-as-files + version control, typed Luau (--!strict), and a Signal/Promise module for clean async around DataStore calls.

# 3. High-Level Architecture
## 3.1 Place Structure
ReplicatedStorage/
  Shared/
    Types.lua            -- shared type defs (--!strict)
    Config.lua           -- ALL tunables (see 7.4)
    Data/
      Items.lua          -- item & recipe definitions
      Zones.lua          -- zones, monsters, rewards (GDD 7.1)
      Classes.lua        -- hero class base stats
      Traits.lua         -- trait + personality modifiers
      Goals.lua          -- hero goal templates (GDD 16)
    Remotes/  Util/

ServerScriptService/Services/
    SimulationService.lua  -- master tick / batch scheduler
    HeroService.lua        -- hero lifecycle + FSM + Zone Score (5.5)
    SpawnerService.lua     -- arrivals, cap, recruitment
    CombatService.lua      -- hunt resolution + durability wear (6.5)
    EquipmentAI.lua        -- score + value gate + buy decision (7)
    EconomyService.lua     -- shops, pricing, transactions, repairs
    CraftingService.lua    -- workshops, queues, recipes
    TownService.lua        -- buildings, upgrades, caps
    RelationshipService.lua-- bonds + mood (Friend/Rival)
    FameService.lua        -- fame + active effects (9.4)
    GoalService.lua        -- hero goal tracking (9.5)  [NEW]
    PartyService.lua       -- party + dungeon AI + reward split (8)
    PrestigeService.lua    -- Rank-S reset, Legacy Points (9.6) [NEW]
    EventLogService.lua    -- typed emergent story feed (9.3)
    DataService.lua        -- DataStore load/save, sessions
    MonetizationService.lua-- MarketplaceService callbacks

StarterPlayer/StarterPlayerScripts/
    UIController / TownRenderer / Screens/

## 3.2 Event Bus (Decoupling)
Services communicate through an in-memory bus (BindableEvents or a Signal module), not direct cross-calls. This keeps every reactive system additive — a new subscriber, not an edit to combat code.
**Bus Event (fired by)**
**Subscribers**
**HeroKilledMonster (Combat)**
**Goal, Fame(rare), EventLog, Relationship**
**HeroDefeated (Combat)**
**EventLog, Relationship(grief), Prestige(hardcore)**
**BossKilled (Combat/Party)**
**Fame, Goal, EventLog**
**ItemSold (Economy)**
**Fame(visitors), EventLog(economy), Mood**
**GoalCompleted (Goal)**
**Fame, Mood, EventLog(legendary)**
**DungeonCleared (Party)**
**Fame(all members), Goal, EventLog**

# 4. Hero Agent Model
Heroes favour plain data tables over OOP for cheap iteration and simple serialization. They live in one server-side table keyed by id; the town avatar is a separate, disposable rendering concern.
## 4.1 Hero Data Shape
export type Hero = {
    id: string, name: string, class: string,
    level: number, xp: number,
    stats: { hp, maxHp, atk, def, spd, crit: number },
    skills: { string },
    equipment: { weapon, armor, accessory: ItemInstance? },
    gold: number,
    traits: { string },        -- {"Brave","Lucky"}
    personality: string,
    wealth: string,            -- "Frugal"|"Normal"|"Spender" (GDD 10)
    mood: number,              -- 0..100
    fame: number,              -- 0..1000
    goals: { Goal },           -- 1-2 active goals (GDD 16)
    relationships: { [string]: RelData },
    state: string,
    stateData: {               -- timers, zoneId, partyId, etc.
        stateStartTime: number,  -- os.clock() when state entered (4.2)
        [string]: any,
    },
}

export type ItemInstance = {  -- equipped instance, not the template
    itemId: string,
    condition: number,         -- 1.0 = pristine (GDD 8)
}

Equipment is now an ItemInstance carrying per-item condition, so durability (§6.5) is tracked per equipped piece rather than on the shared item template.

## 4.2 Hero AI State Machine
**State**
**Enters When**
**Exits To**
**Resting**
**In town, HP below threshold**
**Shopping / Idle when recovered**
**Shopping**
**Has gold + a positive Need Score**
**Travelling after purchases**
**Travelling**
**Chose top Zone Score (5.5)**
**Hunting on arrival**
**Hunting**
**In a zone**
**Retreating / Hospitalized / home**
**Retreating**
**HP critical**
**Resting (auto-repairs gear)**
**Hospitalized**
**HP = 0 in combat**
**Resting after recovery time**

decideNext(hero) on leaving Resting runs the Zone Score (5.5) to pick a destination, after a Shopping pass.

## 4.3 Stuck-Prevention Failsafe
 NEW IN v3.1   In a 3D world a hero can snag on terrain, fall off the map, or fail pathfinding and sit in Travelling or Hunting forever — taking no damage, hitting no transition, and holding a HeroCap slot permanently. A per-state watchdog guarantees recovery.

Every state entry stamps stateStartTime. Each tick checks elapsed time against a per-state maximum; if exceeded, the hero is force-returned to Town and set to Resting. This is a safety net, not a normal path — it should rarely fire, and firing it can be logged for debugging.
-- single place that changes state: always stamps the timer
function HeroService.transition(hero, newState)
    hero.state = newState
    hero.stateData.stateStartTime = os.clock()
end

local MAX_TIME = Config.STATE_TIMEOUTS  -- seconds, per state
-- e.g. { Travelling=120, Hunting=900, Retreating=120, Shopping=60 }
-- NOTE: Hospitalized is deliberately NOT listed (see below).

function HeroService.checkStuck(hero)
    -- (A) Hospitalized is an intentionally long state whose duration
    -- scales with zone tier (6.4). It must never be stuck-detected,
    -- or a hero hurt in a high tier gets yanked out mid-recovery.
    if hero.state == "Hospitalized" then return end

    local cap = MAX_TIME[hero.state]
    if not cap then return end          -- states with no limit
    if os.clock() - hero.stateData.stateStartTime > cap then
        warn(("[failsafe] %s stuck in %s; recovering")
            :format(hero.id, hero.state))

        -- (B) If the stuck hero is in a party (e.g. a dungeon leader),
        -- disband the party FIRST so members aren't trapped in a room.
        local pid = hero.stateData.partyId
        if pid then
            local party = PartyService.get(pid)
            if party then PartyService.disband(party) end
            -- disband releases every member back to the solo loop
        end

        HeroService.returnToTown(hero)  -- teleport avatar to town
        hero.stats.hp = math.max(hero.stats.hp, 1)
        HeroService.transition(hero, "Resting")
    end
end

-- called from HeroService.tick() every update

- Because every state change goes through transition(), the timer can never be forgotten when a new state is added.
- Timeouts are generous (a real hunt is far shorter than 15 min) so the failsafe only catches genuine stalls, never healthy heroes.
- Hospitalized is excluded entirely — its recovery scales with zone tier (§6.4), so a static timeout could wrongly evict a hero still healing. Recovery has its own timer; it can never “stick.”
- Party-safe — if the stuck hero leads a dungeon party, the party is disbanded before the teleport, releasing every member instead of trapping them in a room.
- returnToTown() also re-anchors a hero that fell out of the world, fixing the most common 3D failure directly.

# 5. Scheduler, Performance, Spawning & Zone AI
## 5.1 Master Tick
local accumulator, STEP, bucket = 0, 1/6, 1
RunService.Heartbeat:Connect(function(dt)
    accumulator += dt
    while accumulator >= STEP do
        accumulator -= STEP
        for _, hero in HeroService.getBucket(bucket) do
            HeroService.tick(hero, STEP)
            HeroService.checkStuck(hero)   -- failsafe (4.3)
        end
        bucket = (bucket % NUM_BUCKETS) + 1
    end
end)

## 5.2 Tick Frequency
**System**
**Frequency**
**Why**
**Hero AI / combat**
**High (several Hz)**
**Core loop responsiveness**
**Zone re-score**
**On leaving town only**
**No need to score every tick**
**Economy / goals**
**Event-driven**
**Fire on the bus**
**Mood & relationships**
**Very low (5–30s)**
**Slow-moving; cheap to defer**
**Spawner check**
**Timer (10 min)**
**Population growth**
**Persistence**
**Periodic + on-leave**
**Safety vs. DataStore limits**

**Performance guardrails**
No table allocations in the hot tick loop. Combat is arithmetic on stats — never spawn parts for offscreen hunting. Only render visible heroes. The Zone Score runs once per town departure, not per tick, so its cost is negligible. Profile with the MicroProfiler.

## 5.3 Hero Capacity & 5.4 SpawnerService
HeroCap = TownLevel * HERO_CAP_PER_LEVEL   -- default 5

function SpawnerService.tryArrival()
    if HeroService.count() >= TownService.heroCap() then return end
    local chance = Config.ARRIVAL_BASE
        + FameService.townFame() * Config.ARRIVAL_FAME_K
    if math.random() < chance then
        local hero = HeroService.generate({
            class   = pickClass(Config.MVP_CLASSES),
            wealth  = rollWealth(),              -- GDD 10
            quality = qualityFromFame(FameService.townFame()),
        })
        GoalService.assignInitial(hero)         -- GDD 16
        HeroService.add(hero)
        EventBus:fire("HeroArrived", hero)
    end
end

## 5.5 Zone Selection Algorithm
 NEW IN v3.0   Implements GDD §5. A level-1 and a level-20 hero now behave differently because Confidence and DangerPenalty depend on the hero’s power.

-- HeroService: choose where to hunt (runs on town departure)
function HeroService.chooseZone(hero)
    local best, bestScore = nil, -math.huge
    for _, zone in Zones.unlockedFor(hero) do
        -- guard: math.max(1, ...) prevents NaN/inf if a zone
        -- has power 0 or unset (e.g. Town/Safe Zone, bad data)
        local conf = math.clamp(
            heroPower(hero) / math.max(1, zone.power), 0, 2)
        local danger = zone.power * Config.DEATH_AVERSION
                     * (isCautious(hero) and 1.5 or 1.0)
        local score = zone.rewardValue
            * personalityZoneBias(hero, zone)   -- GDD 4.2
            * moodFactor(hero.mood)             -- GDD 6.4
            * conf
            - danger
        if greedy(hero) then score *= 1.3 end   -- GDD 4.1
        if score > bestScore then
            best, bestScore = zone, score
        end
    end
    return best   -- may be a safe T1 for a rookie, a T3 for a veteran
end

heroPower() rolls up level, stats, and gear scores; zone.power and zone.rewardValue come from Data/Zones.lua. Full tuning and edge cases (no survivable zone, all-equal scores) are in the companion doc “Zone Selection AI.”

# 6. Combat, Hunting & Durability
Hunting is stat-based math on the server — cheap (works offscreen), tunable, and exploit-free.
## 6.1 Effective Stats (Condition-Aware)
Combat reads a hero’s effective stats — base stats plus equipped-gear bonuses, with each gear bonus scaled by that item’s condition (GDD §8.2). This is the same condition multiplier the buy AI uses (§7.1), so worn gear both scores lower and fights worse.
-- gear contributes condition-scaled bonuses to the hero
function CombatService.effectiveStats(hero)
    local s = table.clone(hero.stats)   -- base stats
    for _, inst in hero.equipment do
        if inst then
            local b = Items[inst.itemId].stats
            s.atk  += (b.atk  or 0) * inst.condition
            s.def  += (b.def  or 0) * inst.condition
            s.crit += (b.crit or 0) * inst.condition
        end
    end
    return s   -- damage() below uses these, not raw hero.stats
end

## 6.2 Resolution Step
function CombatService.resolveStep(hero, dt)
    local zone = Zones[hero.stateData.zoneId]
    local mob  = zone:rollMonster()
    local es   = CombatService.effectiveStats(hero)  -- 6.1
    local dmgOut = damage(es, mob.def) * skillMod(hero)
    mob.hp -= dmgOut
    if mob.hp <= 0 then
        grantXP(hero, mob.xp)
        hero.gold += rng(mob.goldMin, mob.goldMax)   -- GDD 7.1
        rollLoot(hero, mob, luckOf(hero))
        EventBus:fire("HeroKilledMonster", hero, mob) -- goals/fame
    else
        hero.stats.hp -= damage(mob, es.def)
        if hero.stats.hp <= 0 then
            CombatService.hospitalize(hero, zone)     -- 6.4
        end
    end
end

## 6.3 Zones, Dungeons & Bosses
**Content**
**Data Model**
**Resolution**
**Hunting zone**
**Monster table, power, reward (GDD 7.1)**
**Continuous step resolution**
**Dungeon**
**Ordered rooms + boss; entry reqs**
**Party sequential rooms (8)**
**Raid boss**
**High HP, phases; needs a party**
**Multi-hero contribution**

## 6.4 Hospitalize (Replaces Death)
function CombatService.hospitalize(hero, zone)
    hero.stats.hp = 0; hero.state = "Hospitalized"
    hero.stateData.recover = Config.RECOVER_BASE * zone.tier
    Mood.apply(hero, Config.MOOD_HOSPITALIZED)        -- -12
    EventBus:fire("HeroDefeated", hero, { zone = zone })
end

## 6.5 Durability & Repair (Gold Sink)
 NEW IN v3.0   Implements GDD §8 Option B (maintenance fee). Gear wears per hunt; the hero auto-pays a repair fee on return, creating a permanent gold sink.

-- called once when a hunt session ends
function CombatService.applyWear(hero)
    for slot, inst in hero.equipment do
        if inst then
            inst.condition = math.max(0,
                inst.condition - Config.WEAR_PER_HUNT)  -- 0.01
        end
    end
end

-- called when hero reaches town (Resting)
function EconomyService.autoRepair(hero)
    local fee = 0
    for slot, inst in hero.equipment do
        if inst and inst.condition < 1 then
            local v = Items[inst.itemId].baseValue
            fee += v * (1 - inst.condition)            -- GDD 8.2
            inst.condition = 1                          -- repaired
        end
    end
    fee = fee * TownService.repairDiscount()  -- repair-bench upgrade
    fee = fee * EconomyService.legacyRepairRelief(hero)  -- 6.5.1
    hero.gold -= math.min(fee, hero.gold)
    PlayerEconomy.addIncome(fee)              -- fee is player income
end

-- 6.5.1  Hall-of-Legends relief: a preserved endgame hero in a
-- freshly-reset low-tier town would otherwise face repair fees its
-- baseValue-priced gear makes unpayable. Scale relief to town level.
function EconomyService.legacyRepairRelief(hero)
    if not hero.isLegacy then return 1.0 end   -- normal heroes: full fee
    -- e.g. town L1 -> pay 10%; town L10 -> pay 100% (back to normal)
    local f = TownService.level() / Config.LEGACY_REPAIR_FULL_LEVEL
    return math.clamp(f, Config.LEGACY_REPAIR_MIN, 1.0)  -- min e.g. 0.1
end

If the hero can’t fully pay, condition stays below 1 and effective stats are scaled by condition — a natural soft cap on over-gearing. Repair-bench upgrades lower the fee (a player investment lever).

**Cross-system fix: Hall of Legends vs. repair costs**
A hero preserved through Prestige (GDD §17) keeps endgame gear whose baseValue-priced repairs would bankrupt a freshly-reset Tier-1 town — the gear would spiral to 0% condition and the “reward” would become a liability.
legacyRepairRelief() scales a legacy hero’s repair fee to town level: nearly free at L1, ramping back to full by LEGACY_REPAIR_FULL_LEVEL. The hero stays useful while the town rebuilds, and the relief disappears once the economy can sustain it.
Alternative (design choice, see Prestige companion doc): instead of relief, down-tier the preserved hero’s equipment to an early-game set on reset. Relief is the less punishing option and is the MVP default.

# 7. Equipment AI, Buying & Economy
 CRITICAL SYSTEM   The most important system in the game. v3.0 adds the Value Ratio gate (anti-exploit) and the WealthModifier. Fully server-authoritative; weights read from Config.

## 7.1 Equipment Score (Condition-Scaled)
 FIXED IN v3.1   Score now scales by item condition (GDD §8.2). Without this, a 0%-condition weapon would score the same as a pristine one and repairs would be pointless. Shop items are always pristine (condition 1.0); equipped items use their current condition.

local W = Config.EQUIP_WEIGHTS  -- {atk=1.0,def=0.8,crit=1.5,hp=0.1}

-- raw score of the item template at full condition
function EquipmentAI.rawScore(itemId)
    local s = Items[itemId].stats
    return (s.atk or 0)*W.atk + (s.def or 0)*W.def
         + (s.crit or 0)*W.crit + (s.hp or 0)*W.hp
end

-- effective score after durability; condition defaults to 1.0
function EquipmentAI.score(itemId, condition)
    condition = condition or 1.0
    return EquipmentAI.rawScore(itemId) * condition
end

-- convenience: score an equipped ItemInstance (carries condition)
function EquipmentAI.scoreInstance(inst)
    return inst and EquipmentAI.score(inst.itemId, inst.condition) or 0
end

The same condition multiplier is applied to the hero’s effective combat stats in CombatService (so worn gear genuinely hits softer and defends worse), keeping the AI’s valuation and the actual combat math consistent.

## 7.2 The Buy Decision (Value Gate + Wealth)
Two v3.0 additions are highlighted: the Value Ratio rejects rip-off prices (GDD §9), and the WealthModifier varies spending by hero (GDD §10).

function EquipmentAI.wantsToBuy(hero, item)
    if item.slot == "consumable" then
        return EquipmentAI.wantsConsumable(hero, item) end

    -- (1) VALUE GATE first  -- GDD 9, anti-exploit
    -- shop items are pristine, so rawScore is fine here
    local valueRatio = EquipmentAI.rawScore(item.id) / item.price
    if valueRatio < Config.MIN_VALUE_RATIO then
        return false   -- "No thanks." overpriced
    end

    -- compare pristine shop item vs the hero's WORN equipped item
    local equipped = hero.equipment[item.slot]   -- ItemInstance?
    local upgrade  = EquipmentAI.rawScore(item.id)
        - EquipmentAI.scoreInstance(equipped)    -- condition-scaled
    if upgrade <= 0 then return false end

    local need = upgrade
        * personalityMod(hero, item.slot)   -- GDD 4.2
        * moodMod(hero.mood)                 -- GDD 6.4
        * traitMod(hero, item)               -- GDD 4.1
        * wealthMod(hero.wealth)             -- GDD 10  [NEW]
        * (1 + hero.fame * Config.FAME_BUY_K)

    return need > Config.BUY_THRESHOLD
       and hero.gold >= item.price
end

function EquipmentAI.wealthMod(w)
    return ({Frugal=0.8, Normal=1.0, Spender=1.2})[w] or 1.0
end

## 7.3 Transaction Flow (Server-Authoritative)
- HeroService (Shopping) asks EconomyService for the shop’s stock.
- EquipmentAI.wantsToBuy(hero, item) decides server-side — value gate, then need.
- On a buy: re-validate gold + stock, decrement stock, move gold hero → player, create an ItemInstance (condition 1.0), equip it.
- Fire ItemSold (income UI, demand analytics, Fame visitors, small mood bump).

**Anti-exploit posture**
Never send gold, prices, stock, or buy authority to the client — it only displays server values. The Value Ratio (7.2) closes the “absurd price” exploit at the simulation level. Validate every remote arg; rate-limit player price/craft changes.

## 7.4 Tunables (Config.lua)
**Constant**
**Default**
**Controls**
**EQUIP_WEIGHTS**
**atk1.0 def0.8 crit1.5 hp0.1**
**Equipment Score**
**BUY_THRESHOLD**
**3.0**
**How freely heroes buy**
**MIN_VALUE_RATIO**
**0.04**
**Rip-off rejection point (GDD 9) [NEW]**
**WEALTH_MODS**
**0.8 / 1.0 / 1.2**
**Frugal/Normal/Spender (GDD 10) [NEW]**
**WEAR_PER_HUNT**
**0.01**
**Durability lost per hunt (GDD 8) [NEW]**
**DEATH_AVERSION**
**0.5**
**Zone danger weight (GDD 5) [NEW]**
**RETREAT_PCT_DEFAULT**
**0.30**
**HP % to flee at**
**RETREAT_PCT_BRAVE**
**0.15**
**Brave override**
**MOOD_BASELINE / _HOSPITALIZED**
**50 / -12**
**Mood decay & defeat hit**
**RECOVER_BASE**
**60s × tier**
**Hospital recovery time**
**ARRIVAL_INTERVAL / _BASE**
**600s / 0.20**
**Spawn cadence & chance**
**HERO_CAP_PER_LEVEL**
**5**
**HeroCap = TownLevel×this**
**FAME_BUY_K**
**0.0002**
**Fame’s nudge to spending**
**PARTY_SIZE / PARTY_RETREAT**
**3 / 0.35**
**Dungeon party size & retreat**
**GOAL_FAME_REWARD**
**40**
**Fame for completing a goal [NEW]**
**PRESTIGE_RANK**
**"S"**
**Town rank that unlocks prestige [NEW]**
**REPLICATE_HZ**
**8**
**State Replicator flush rate (11.2) [v3.1]**
**STATE_TIMEOUTS**
**per-state s**
**Stuck-failsafe limits (4.3) [v3.1]**
**MIN_PRICE_MULTIPLIER**
**0.5**
**Fame-discount floor; never free (9.4) [v3.2]**
**LEGACY_REPAIR_FULL_LEVEL**
**10**
**Town level where legacy repair relief ends (6.5.1) [v3.2]**
**LEGACY_REPAIR_MIN**
**0.1**
**Lowest repair fraction a legacy hero pays (6.5.1) [v3.2]**

# 8. Party System & Dungeon Rewards
## 8.1 Party Data & Formation
export type Party = {
    id, leaderId: string, memberIds: { string },
    dungeonId: string, state: string, room: number,
}
function PartyService.tryForm(dungeonId)
    local pool = HeroService.eligibleForDungeon(dungeonId)
    if #pool < Config.PARTY_SIZE then return nil end
    return PartyService.create(
        pickByRole(pool, Config.PARTY_SIZE), dungeonId)
end

## 8.2 Party AI
function PartyService.tickRoom(party, dt)
    local room = Dungeons[party.dungeonId].rooms[party.room]
    for _, id in party.memberIds do
        CombatService.resolveAgainst(HeroService.get(id), room)
    end
    if PartyService.hpRatio(party) < Config.PARTY_RETREAT then
        PartyService.retreat(party)
    elseif room.cleared then
        party.room += 1
        if party.room > #Dungeons[party.dungeonId].rooms then
            PartyService.complete(party)
        end
    end
end

## 8.3 Reward Distribution
 NEW IN v3.0   Implements GDD §14.2 — explicit split rules so this never needs redesign.

function PartyService.complete(party)
    local r = Dungeons[party.dungeonId].reward
    local n = #party.memberIds
    -- GOLD: equal split
    local goldEach = math.floor(rng(r.goldMin, r.goldMax) / n)
    -- XP: equal split, small bonus to lowest level
    local xpEach = r.xp / n
    for _, id in party.memberIds do
        local h = HeroService.get(id)
        h.gold += goldEach
        grantXP(h, xpEach * lowLevelBonus(h, party))
        FameService.add(h, Config.DUNGEON_FAME)   -- FAME: full to all
    end
    -- LOOT: single weighted roll (contribution + Luck)
    local winner = weightedRoll(party, "loot")
    giveLoot(HeroService.get(winner), r.guaranteedLoot)
    EventBus:fire("DungeonCleared", party)
    PartyService.disband(party)
end

# 9. Depth Services — Mood, Relationships, Fame, Goals, Prestige, Events
The RimWorld layer runs as low-frequency systems and event-bus subscribers — lightweight to run, high emergent value.
## 9.1 Mood & 9.2 Relationships
- Mood: single 0–100 value nudged by bus events (GDD 6.4), decaying toward MOOD_BASELINE. moodMod() feeds the buy formula and moodFactor() feeds the Zone Score.
- Relationships: sparse per-hero map (not N×N). Shared activity + trait compatibility raise affinity on the slow social tick; thresholds promote/demote Friend ↔ Rival. Lovers/Family deferred.

## 9.3 EventLogService (Typed Categories)
 EXPANDED IN v3.0   Entries now carry a category for filtering (GDD §18.2).

-- category: Combat|Relationship|Economy|Town|Rare|Legendary
EventBus:on("GoalCompleted", function(hero, goal)
    EventLogService.push({
        category = "Legendary",
        text = string.format("%s finally %s.",
            hero.name, goal.flavorDone),  -- "acquired her Epic Bow"
        t = os.time(), heroId = hero.id,
    })
end)
-- client can filter the feed by category tab

## 9.4 FameService (Now Active)
 EXPANDED IN v3.0   Fame now applies real effects (GDD §15), not just a number.

EventBus:on("BossKilled",      h -> FameService.add(h, 100))
EventBus:on("RareDropFound",   h -> FameService.add(h, 25))
EventBus:on("ReachedLegendary",h -> FameService.add(h, 250))
EventBus:on("GoalCompleted",   h -> FameService.add(h, 40))

function FameService.add(hero, amount)
    hero.fame = math.clamp(hero.fame + amount, 0, 1000)
end

-- ACTIVE EFFECTS (queried by other systems):
function FameService.shopDiscount(hero)
    -- CLAMP the floor: at fame 1000 an unclamped discount could hit
    -- 0 (100% free), breaking Value Ratio (7.2) and Need Score.
    -- MIN_PRICE_MULTIPLIER guarantees a hero always pays something.
    return math.clamp(
        1 - hero.fame * Config.FAME_DISCOUNT_K,
        Config.MIN_PRICE_MULTIPLIER,   -- e.g. 0.5 (never below 50%)
        1)
end
function FameService.visitorRate()       -- famous heroes draw buyers
    return base + FameService.townFame() * Config.FAME_VISITOR_K end
function FameService.unlocksQuestsFor(hero)
    return hero.fame >= Config.FAME_QUEST_MIN end

**Why the floor matters**
The discount multiplies the price a hero pays. Without a floor, a high-fame hero could reach a 0× (free) price, which would make every Value Ratio infinite and let heroes take any item regardless of cost — collapsing the economy. MIN_PRICE_MULTIPLIER (0.5 is a safe start) caps the best discount at 50% off, so fame is a perk, never an exploit.

Visitors are lightweight transient buyers that briefly boost shop demand; quests are special commissions surfaced in the UI. Recruit quality reads townFame() in SpawnerService (§5.4).

## 9.5 GoalService
 NEW IN v3.0   Implements GDD §16 — the “biggest missing feature.” A pure event-bus subscriber; reuses events combat already fires, so it’s cheap.

-- Data/Goals.lua templates: { type, target, flavorDone, weight }
function GoalService.assignInitial(hero)
    hero.goals = { rollGoal(hero) }   -- weighted by class/traits
end

-- progress hooks (examples)
EventBus:on("HeroKilledMonster", function(hero, mob)
    GoalService.progress(hero, "KillType:"..mob.species, 1)
end)
EventBus:on("GoldEarned", function(hero, amt)
    GoalService.progress(hero, "EarnGold", amt)
end)

function GoalService.progress(hero, key, amount)
    for _, g in hero.goals do
        if g.key == key then
            g.progress += amount
            if g.progress >= g.target then
                Mood.apply(hero, Config.GOAL_MOOD_REWARD)
                EventBus:fire("GoalCompleted", hero, g)  -- fame+log
                replaceGoal(hero, g)   -- roll a fresh ambition
            end
        end
    end
end

## 9.6 PrestigeService
 NEW IN v3.0   Implements GDD §17 — the long-term endgame loop.

function PrestigeService.canPrestige(player)
    return TownService.rank(player) >= Config.PRESTIGE_RANK  -- "S"
end

function PrestigeService.prestige(player, keptHeroId?)
    local lp = PrestigeService.legacyPoints(player)  -- from town fame,
        -- heroes raised, bosses killed, etc.
    Profile.legacyPoints += lp
    local kept = nil
    if keptHeroId then                  -- "Hall of Legends" upgrade
        kept = HeroService.snapshot(keptHeroId)
        kept.isLegacy = true            -- flags repair relief (6.5.1)
        -- ALTERNATIVE (config): down-tier kept.equipment to a starter
        -- set here instead of relying on relief. See Prestige doc.
    end
    DataService.softReset(player, { keep = kept })
    -- apply permanent bonuses from purchased Legacy upgrades
    PrestigeService.applyLegacyBonuses(player)
end

Legacy bonuses (starting gold, recruit quality, craft speed, kept hero, permanent fame) are stored on the profile and applied on every fresh run. Always optional. Full Rank-S gate, the Legacy Point formula, and the upgrade tree are in the companion doc “Prestige / Endgame System.”

# 10. Data Persistence
DataService is the sole owner of DataStore I/O: loads on join, autosaves periodically, force-saves on leave/shutdown.
## 10.1 What Persists
**Domain**
**Persisted Data**
**Player/Town**
**Gold, building levels, unlocks, layout, town tier, town fame**
**Heroes**
**Roster incl. gear instances (+condition), wealth, mood, fame, goals, relationships, state**
**Economy**
**Shop stock, prices, crafting queues**
**Progress**
**Zone unlocks, milestones, capped typed event log**
**Prestige**
**Legacy Points + purchased permanent bonuses (survive resets)**
**Monetization**
**Owned passes (verified via MarketplaceService, not trusted from save)**

## 10.2 Persistence Rules
- Single versioned key per player (+ schema number for safe migrations).
- Session locking to stop a profile being edited from two servers.
- UpdateAsync (not SetAsync) for read-modify-write safety; pcall + retry with backoff.
- Autosave balanced against the ~6s/key guidance; always save on PlayerRemoving + BindToClose.
- Prestige is a soft reset — Legacy data lives in a separate, never-reset section of the profile.

**BindToClose is mandatory**
On shutdown Roblox grants a short window to finalize writes. DataService must implement game:BindToClose to flush all loaded profiles, or players lose progress on every restart/migration.

## 10.3 Build vs. Buy — Use ProfileStore
 RECOMMENDATION   Do not hand-roll the DataStore pipeline. Use the maintained community library ProfileStore (the actively-maintained successor to ProfileService).

Session locking, UpdateAsync retries with backoff, BindToClose flushing, and reconciliation against a default template are exactly the parts that are easy to get subtly wrong — and the cost of a bug is corrupted or lost player saves. ProfileStore already solves all of them and is battle-tested across thousands of live games.
**Concern (10.2)**
**Hand-rolled**
**With ProfileStore**
**Session locking**
**You implement & test it**
**Built in (one owner per profile)**
**Retry/backoff**
**You write the pcall loops**
**Built in**
**BindToClose flush**
**You wire it manually**
**Handled on release**
**Schema migration**
**You diff & migrate**
**Reconcile against a template**
**Dev time / risk**
**High / high**
**Low / low**

DataService stays the single owner of persistence (the rest of the codebase never touches ProfileStore directly) — so the architecture in 10.1–10.2 is unchanged; ProfileStore simply becomes its implementation. If a from-scratch pipeline is ever required (e.g. to avoid a dependency), 10.2 remains the spec to build to.

# 11. Networking & Client/Server Boundary
- Server holds authoritative state; clients receive only what they display (their own town).
- Push deltas, not full state — and batch them: a State Replicator (§11.2) coalesces hero hp/state/position into one update per flush tick instead of an event per change.
- Hero positions/animations interpolated client-side from sparse server hints.

## 11.2 State Replicator (Batched, Not Per-Event)
 NEW IN v3.1   Firing a RemoteEvent on every HP tick or state change doesn’t scale: ~30 heroes hunting can emit hundreds of messages/second and blow past Roblox’s ~50 KB/s per-client budget, causing ping spikes. A replicator buffers changes and flushes at a fixed rate.

Gameplay systems never call RemoteEvents directly for hero visuals. They mark a hero dirty; the StateReplicator coalesces all dirty heroes and sends one batched update per flush tick (5–10 Hz). The client interpolates between batches for smooth motion.
-- StateReplicator.lua (server)
local dirty = {}                 -- [heroId] = true
function StateReplicator.mark(heroId) dirty[heroId] = true end

-- gameplay code does NOT fire remotes; it just marks dirty:
--   StateReplicator.mark(hero.id)   when hp/state/pos changes

local FLUSH_HZ = Config.REPLICATE_HZ      -- e.g. 8
task.spawn(function()
    while true do
        task.wait(1 / FLUSH_HZ)
        local batch = {}
        for id in dirty do
            local h = HeroService.get(id)
            batch[#batch+1] = {            -- send only what UI needs
                id = id, hp = h.stats.hp, state = h.state,
                x = h.pos.X, z = h.pos.Z,  -- coarse position
            }
        end
        table.clear(dirty)
        if #batch > 0 then
            HeroBatchUpdate:FireClient(player, batch)  -- ONE event
        end
    end
end)

- One batched event per flush replaces hundreds of per-change events — traffic scales with hero count, not with event count.
- Position is coarse (the client interpolates/tweens between batches); exact transforms never need replicating for offscreen or distant heroes.
- Only heroes that actually changed since the last flush are included, and only fields the UI renders are sent.
- REPLICATE_HZ is a tunable — lower it under load, raise it for smoother motion.

## 11.3 Remote Surface (examples)
**Remote**
**Dir**
**Payload / Purpose**
**SetItemPrice**
**C→S**
**{itemId, price} — validated & rate-limited**
**QueueCraft**
**C→S**
**{workshopId, recipeId} — server checks materials**
**UpgradeBuilding**
**C→S**
**{buildingId} — server checks cost/gates**
**RecruitHero**
**C→S**
**pay gold; cap-checked**
**PinPartyLeader**
**C→S**
**{heroId} — soft hint to PartyService**
**DoPrestige**
**C→S**
**{keptHeroId?} — server verifies Rank-S (9.6)**
**HeroBatchUpdate**
**S→C**
**Batched hero hp/state/pos at REPLICATE_HZ (11.2)**
**EventLogEntry**
**S→C**
**New typed story line for the feed**
**EconomyUpdate**
**S→C**
**Gold, sales, demand, fair-price bands**

**Security checklist (every remote)**
Type/bounds-check every argument server-side. Verify ownership. Rate-limit per player. Never accept client-authored gold, stats, prices, loot, fame, or prestige eligibility.

# 12. Monetization (Technical)
- MarketplaceService handles passes & products; ownership verified server-side, never read from the save.
- ProcessReceipt idempotent; grant before returning Granted so disconnects can’t double-grant or drop purchases.
- Non-pay-to-win (per GDD): cosmetics, extra hero slots (raises HeroCap), convenience boosts — caps/multipliers, never raw power.

# 13. Technical Risks & Mitigations
**Risk**
**Impact**
**Mitigation**
**Hero count perf**
**Frame drops**
**Batched ticks, stat combat, zone-score on departure only**
**Replication firehose**
**Ping spikes at 30+ heroes**
**State Replicator batches updates at REPLICATE_HZ (11.2)**
**Economy exploits**
**Price abuse / inflation**
**Value Ratio gate (7.2) + 3 gold sinks + server authority**
**DataStore limits/failures**
**Lost progress**
**Session locks, retries, BindToClose, capped payloads**
**Save bloat**
**Slow/failed saves**
**Ids & deltas, capped log, schema versioning**
**Emergent runaway**
**Mood/fame/goal spam**
**Low tick rates, decay, thresholds, event de-dupe**
**Stuck / lost heroes**
**Slot held forever**
**Per-state watchdog returns hero to town (4.3)**
**Cross-system edge cases**
**Two features collide**
**Legacy repair relief (6.5.1), party-safe & hospital-exempt failsafe (4.3), fame floor (9.4)**
**Prestige data loss**
**Legacy wiped on reset**
**Legacy in a separate never-reset profile section (10.2)**

# 14. Suggested Build Order
Mirrors GDD §19’s MVP ladder — smallest fun loop first.
- Foundations: place structure, Config + Data modules, DataService save/load.
- Heroes + SimulationService: data shape, FSM, batched tick.
- Combat + Zones + Zone Score (5.5) + Hospitalize + durability fee (6.5).
- EquipmentAI + EconomyService: score, Value Ratio gate, Need Score, one shop — loop closes.
- SpawnerService: arrivals + cap + wealth roll.
- Client layer: town rendering, roster/hero-detail/shop UI, event-log feed.
- Depth: Mood + wealth, Friend/Rival, then GoalService + active FameService.
- World & endgame: PartyService + dungeons + distribution, bosses, classes 4–5, event categories, PrestigeService, optional Hardcore.

# 15. Companion Documents
Four focused design docs accompany this TDD and the GDD. After these, the recommendation is to stop writing and build Stage 0.
**Document**
**Implements (TDD link)**
**Zone Selection AI**
**§5.5 algorithm, tuning, edge cases**
**Item Pricing & Market Rules**
**§6.5 durability, §7.2 value gate, fair-price bands**
**Hero Goals System**
**§9.5 templates, weighting, rewards**
**Prestige / Endgame System**
**§9.6 Rank-S gate, Legacy formula, upgrade tree**

**End of Technical Design Document (v3.2)**
Companions: Game Design Document (GDD) v3.0, plus the four design docs listed above.

