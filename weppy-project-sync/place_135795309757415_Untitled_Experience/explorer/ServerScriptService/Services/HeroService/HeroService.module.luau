--!strict
--------------------------------------------------------------------------------
-- HeroService
--
-- _heroes is the FIRST declaration in this file.
-- It is never re-assigned after this line — only table.insert / table.remove
-- ever touch it.  get() returns the exact same table reference every time.
--
-- Command-Bar access (Play mode, Server view):
--   _G._HS.get()     → live hero array
--   _G._HS.count()   → roster size
-- These are the already-loaded module, not a fresh require().
--------------------------------------------------------------------------------

-- ── Internal storage — declared before anything else ─────────────────────────

local _heroes = {}   -- the one and only hero array; never re-created

-- ── Service imports ─────────────────────────────────────────────────────────

local ReplicatedStorage   = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local SharedData = Shared:WaitForChild("Data")
local Services   = ServerScriptService:WaitForChild("Services")

local Config  = require(Shared:WaitForChild("Config"))
local Types   = require(Shared:WaitForChild("Types"))
local Zones   = require(SharedData:WaitForChild("Zones"))
local Classes = require(SharedData:WaitForChild("Classes"))

local _ = Types  -- type import only

-- Lazy require to avoid circular dependency with EquipmentAI
local _EquipmentAI: any = nil
local function getEquipmentAI(): any
    if not _EquipmentAI then _EquipmentAI = require(Services:WaitForChild("EquipmentAI")) end
    return _EquipmentAI
end

-- ── Module table ────────────────────────────────────────────────────────────

local HeroService = {}

-- ── Bucket / novelty state ──────────────────────────────────────────────────

local _bucketIndex:  { [string]: number }            = {}
local _visitedZones: { [string]: { [string]: boolean } } = {}
local _NUM_BUCKETS = 4
local _nextBucket  = 1

-- ── Public: roster access ───────────────────────────────────────────────────

function HeroService.get(): { any }
    return _heroes
end

function HeroService.getAll(): { any }
    return _heroes
end

function HeroService.getById(id: string): any
    for _, hero in _heroes do
        local h = hero :: any
        if h.id == id then return hero end
    end
    return nil
end

function HeroService.add(heroData: any)
    table.insert(_heroes, heroData)
    print(string.format(
        "[HeroService.add] + %s (id=%s) | _heroes size = %d",
        tostring(heroData.name), tostring(heroData.id), #_heroes
    ))
    if heroData.id then
        _bucketIndex[heroData.id]  = _nextBucket
        _visitedZones[heroData.id] = {}
        _nextBucket = (_nextBucket % _NUM_BUCKETS) + 1
    end
end

function HeroService.remove(heroId: string)
    for i, hero in _heroes do
        if (hero :: any).id == heroId then
            table.remove(_heroes, i)
            _bucketIndex[heroId]  = nil
            _visitedZones[heroId] = nil
            return
        end
    end
end

function HeroService.count(): number
    return #_heroes
end

function HeroService.getBucket(bucketIndex: number): { any }
    local out: { any } = {}
    for _, hero in _heroes do
        local h = hero :: any
        if h.id and _bucketIndex[h.id] == bucketIndex then
            table.insert(out, hero)
        end
    end
    return out
end

-- ── Public: FSM ─────────────────────────────────────────────────────────────

function HeroService.transition(hero: any, newState: string)
    hero.state                    = newState
    hero.stateData                = hero.stateData or {}
    hero.stateData.stateStartTime = os.clock()
    if newState ~= "Resting" then
        hero.stateData._retryAt = nil
    end
end

function HeroService.returnToTown(hero: any)
    if hero.stateData then
        hero.stateData.zoneId  = nil
        hero.stateData.partyId = nil
    end
end

function HeroService.checkStuck(hero: any)
    if hero.state == "Hospitalized" then return end
    local sd = hero.stateData
    if not sd then return end
    local cap: number? = Config.STATE_TIMEOUTS[hero.state]
    if not cap then return end
    if os.clock() - (sd.stateStartTime or 0) > cap then
        warn(string.format("[HeroService] %s stuck in '%s' >%ds", tostring(hero.name), hero.state, cap))
        HeroService.returnToTown(hero)
        if hero.stats then hero.stats.hp = math.max(hero.stats.hp, 1) end
        HeroService.transition(hero, "Resting")
    end
end

function HeroService.tick(hero: any, dt: number)
    local s = tostring(hero.state)
    if s == "Resting" then
        local sd  = hero.stateData or {}
        local now = os.clock()
        if not sd._retryAt or now >= sd._retryAt then
            local zone = HeroService.chooseZone(hero)
            if zone then
                sd.zoneId  = zone.id
                hero.stateData = sd
                HeroService.transition(hero, "Travelling")
            else
                sd._retryAt = now + Config.NO_ZONE_RETRY_INTERVAL
                hero.stateData = sd
            end
        end
    end
end

function HeroService.decideNext(hero: any)
    local zone = HeroService.chooseZone(hero)
    if zone then
        if not hero.stateData then hero.stateData = {} end
        hero.stateData.zoneId = zone.id
        HeroService.transition(hero, "Travelling")
    end
end

-- ── Zone Selection AI (DESIGN_1) ────────────────────────────────────────────
-- ZoneScore = RewardValue × PersonalityBias × MoodFactor × Confidence
--           − DangerPenalty
-- See DESIGN_1_Zone_Selection_AI.md §2 for full specification.

local function heroPower(hero: any): number
    local EA = getEquipmentAI()
    local eq = hero.equipment :: any
    local weaponScore = if eq.weapon then EA.scoreInstance(eq.weapon) else 0
    local armorScore  = if eq.armor  then EA.scoreInstance(eq.armor)  else 0
    return hero.level * Config.LV_W
         + weaponScore + armorScore
         + hero.stats.maxHp * Config.HP_W
end

local function moodFactor(mood: number): number
    if mood >= 75 then return 1.2
    elseif mood >= 45 then return 1.0
    elseif mood >= 20 then return 0.8
    else return 0.5
    end
end

local function personalityBias(hero: any, zone: any, hp: number): number
    local p = hero.personality
    if p == "Aggressive" then
        local conf = hp / math.max(1, zone.power)
        if conf >= Config.AGGRESSIVE_ZONE_THRESHOLD then
            return Config.AGGRESSIVE_ZONE_BIAS
        end
    end
    return 1.0
end

local function dangerPenalty(hero: any, zone: any): number
    local caution = 1.0
    if hero.personality == "Cautious" then caution = 1.5 end

    local braveMod = 1.0
    for _, t in hero.traits do
        if t == "Brave" then braveMod = 0.7; break end
    end

    return zone.power * Config.DEATH_AVERSION * caution * braveMod
end

function HeroService.chooseZone(hero: any): any
    local ok, candidates = pcall(function() return Zones.unlockedFor(hero) end)
    if not ok or not candidates or #candidates == 0 then return nil end

    local hp   = heroPower(hero)
    local mood = moodFactor(hero.mood)

    local greedyMult = 1.0
    for _, t in hero.traits do
        if t == "Greedy" then greedyMult = 1.3; break end
    end

    local best: any    = nil
    local bestScore    = -math.huge
    local bestDanger   = math.huge

    for _, zone in candidates do
        -- §2.2 Confidence: clamp(HeroPower / max(1, zone.power), 0, CAP)
        local confidence = math.clamp(
            hp / math.max(1, zone.power),
            0,
            Config.CONFIDENCE_CAP
        )

        local pBias  = personalityBias(hero, zone, hp)
        local danger = dangerPenalty(hero, zone)

        -- §2 Core formula
        local score = zone.rewardValue * pBias * mood * confidence - danger

        -- §4 Explorer novelty bonus
        if hero.personality == "Explorer" then
            local visited = _visitedZones[hero.id]
            if visited and not visited[zone.id] then
                score *= Config.EXPLORER_NOVELTY
            end
        end

        -- §4 Greedy trait: whole score ×1.3
        score *= greedyMult

        -- Tie-break: higher score wins; on tie, prefer lowest danger, then random
        if score > bestScore
            or (score == bestScore and zone.power < bestDanger)
            or (score == bestScore and zone.power == bestDanger and math.random() > 0.5)
        then
            best       = zone
            bestScore  = score
            bestDanger = zone.power
        end
    end

    -- Mark chosen zone as visited (Explorer novelty tracking)
    if best and hero.id and _visitedZones[hero.id] then
        _visitedZones[hero.id][best.id] = true
    end

    -- §5 Edge case: all scores ≤ 0 → rest in town, never march into certain death
    return (bestScore > 0) and best or nil
end

-- ── Public: hero generation ─────────────────────────────────────────────────

local _idCounter = 0
local NAMES = {
    "Aria","Boone","Kaela","Garrick","Nova","Mira","Drak","Lena",
    "Torvin","Sasha","Reef","Cira","Aldric","Pell","Vex","Nyx",
    "Bram","Sera","Orin","Cael","Tyra","Finn","Dova","Wren",
}
local ALL_TRAITS        = {"Brave","Lazy","Lucky","Genius","Greedy"}
local ALL_PERSONALITIES = {"Aggressive","Cautious","Explorer","Competitive"}

local function rollTraits(): { string }
    local pool = table.clone(ALL_TRAITS)
    local picked: { string } = {}
    for _ = 1, 2 do
        if #pool == 0 then break end
        local idx = math.random(1, #pool)
        table.insert(picked, pool[idx])
        table.remove(pool, idx)
    end
    return picked
end

function HeroService.generate(opts: { class: string, wealth: string?, quality: number? }): any
    local classData = Classes[opts.class]
    assert(classData ~= nil, "HeroService.generate: unknown class '" .. tostring(opts.class) .. "'")

    _idCounter += 1
    return {
        id    = "hero_" .. _idCounter,
        name  = NAMES[math.random(1, #NAMES)],
        class = opts.class,
        level = 1,
        xp    = 0,
        stats = {
            hp    = classData.baseStats.hp,
            maxHp = classData.baseStats.hp,
            atk   = classData.baseStats.atk,
            def   = classData.baseStats.def,
            spd   = classData.baseStats.spd,
            crit  = classData.baseStats.crit,
        },
        skills        = {},
        equipment     = { weapon = nil, armor = nil, accessory = nil },
        gold          = math.random(50, 150),
        traits        = rollTraits(),
        personality   = ALL_PERSONALITIES[math.random(1, #ALL_PERSONALITIES)],
        wealth        = opts.wealth or "Normal",
        mood          = Config.MOOD_BASELINE,
        fame          = 0,
        goals         = {},
        relationships = {},
        state         = "Resting",
        isLegacy      = nil,
        stateData     = {
            stateStartTime = os.clock(),
            zoneId         = nil,
            partyId        = nil,
            recover        = nil,
            targetShopItem = nil,
        },
    }
end

function HeroService.snapshot(id: string): any
    local hero = HeroService.getById(id)
    if not hero then return nil end
    local snap = {} :: any
    for k, v in hero :: any do
        snap[k] = (type(v) == "table") and table.clone(v :: any) or v
    end
    return snap
end

function HeroService.eligibleForDungeon(_dungeonId: string): { any }
    local eligible: { any } = {}
    for _, hero in _heroes do
        local h = hero :: any
        if h.state == "Resting" or h.state == "Shopping" then
            table.insert(eligible, hero)
        end
    end
    return eligible
end

--------------------------------------------------------------------------------
_G._HS = HeroService
--------------------------------------------------------------------------------

return HeroService