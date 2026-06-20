--!strict
--------------------------------------------------------------------------------
-- Services/GoalService
-- Hero goal assignment, progress tracking, and completion rewards.
-- Pure event-bus subscriber — reuses events combat already fires; no polling.
-- (TDD §9.5 / GDD §16 / DESIGN_3)
--
-- Public API:
--   GoalService.assignInitial(hero)            — pick + assign first goal
--   GoalService.progress(hero, key, amount)    — advance goal; fire completion
--
-- EventBus listeners (wired at module-load):
--   "HeroKilledMonster"  (hero, mob)           → KillType:species + KillType:any
--   "GoldEarned"         (hero, amount)        → EarnGold
--   "ItemEquipped"       (hero, item)          → EquipRarity:rarity
--   "DungeonCleared"     (hero, dungeonId)     → DungeonCleared:id
--   "HeroReachedLegendary" (hero)              → ReachedLegendary
--   "HuntCompleted"      (hero)                → HuntsWithoutDefeat +1
--   "HeroDefeated"       (hero)                → HuntsWithoutDefeat reset to 0
--------------------------------------------------------------------------------

local ReplicatedStorage   = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared   = ReplicatedStorage:WaitForChild("Shared")
local Services = ServerScriptService:WaitForChild("Services")

local Config   = require(Shared:WaitForChild("Config"))
local GoalData = require(Shared:WaitForChild("Data"):WaitForChild("Goals"))
local EventBus = require(Services:WaitForChild("EventBus"))

-- Lazy-require FameService so GoalService → FameService is not a load-time cycle.
local _FameService: any = nil
local function getFameService(): any
	if not _FameService then
		_FameService = require(Services:WaitForChild("FameService"))
	end
	return _FameService
end

local _EventLogService: any = nil
local function getEventLogService(): any
	if not _EventLogService then
		_EventLogService = require(Services:WaitForChild("EventLogService"))
	end
	return _EventLogService
end

--------------------------------------------------------------------------------

local GoalService = {}

-- ── Weight formula helpers ────────────────────────────────────────────────────
-- weight = base × (classMatch? 2.0:1.0) × (traitMatch? 1.5:1.0) × (persoMatch? 1.5:1.0)

local function listContains(list: { string }, value: string): boolean
	for _, v in list do
		if v == value then return true end
	end
	return false
end

local function heroHasTrait(hero: any, fitTraits: { string }): boolean
	if #fitTraits == 0 then return false end
	for _, t in hero.traits or {} do
		if listContains(fitTraits, t) then return true end
	end
	return false
end

local function calcWeight(template: any, hero: any): number
	local base       = template.baseWeight or 1.0
	local classBonus = (#template.fitClasses > 0 and listContains(template.fitClasses, hero.class)) and 2.0 or 1.0
	local traitBonus = heroHasTrait(hero, template.fitTraits)                                         and 1.5 or 1.0
	local persoBonus = (#template.fitPersonalities > 0 and listContains(template.fitPersonalities, hero.personality)) and 1.5 or 1.0
	return base * classBonus * traitBonus * persoBonus
end

-- ── Weighted random selection ─────────────────────────────────────────────────

local function pickTemplate(hero: any): any
	local weights: { number } = {}
	local total = 0
	for _, t in GoalData do
		local w = calcWeight(t, hero)
		table.insert(weights, w)
		total += w
	end
	if total <= 0 then return GoalData[1] end

	local r = math.random() * total
	local accum = 0
	for i, t in GoalData do
		accum += weights[i]
		if r <= accum then return t end
	end
	return GoalData[#GoalData]
end

-- ── Goal construction ─────────────────────────────────────────────────────────
-- Deep-copies the relevant template fields into a fresh Goal table.

local function makeGoal(template: any): any
	return {
		key          = template.key,
		type         = template.type,
		target       = template.target,
		progress     = 0,
		flavorActive = template.flavorActive,
		flavorDone   = template.flavorDone,
	}
end

-- ── Completion handler ────────────────────────────────────────────────────────

local function completeGoal(hero: any, goal: any)
	-- Mood reward (big, lasting bump — DESIGN_3 §4.1)
	hero.mood = math.clamp(
		(hero.mood or Config.MOOD_BASELINE) + Config.GOAL_MOOD_REWARD,
		0, 100
	)

	-- Fame reward via FameService
	getFameService().add(hero, Config.GOAL_FAME_REWARD)

	-- Legendary-category event log entry
	local msg = string.format(
		"%s %s.",
		tostring(hero.name), tostring(goal.flavorDone)
	)
	print(string.format("[GoalService] LEGENDARY — %s", msg))
	getEventLogService().push({ category = "Legendary", text = msg, t = os.time(), heroId = hero.id })

	-- Notify other systems that a goal was completed
	EventBus.fire("GoalCompleted", hero, goal)

	-- Roll a fresh goal immediately
	GoalService.assignInitial(hero)
end

-- ── Public API ────────────────────────────────────────────────────────────────

-- Selects one goal by weighted random, deep-copies it, and assigns it to the hero.
-- Enforces Config.MAX_ACTIVE_GOALS: replaces the oldest goal once at the cap.
-- Called on hero generation and after each completion.
function GoalService.assignInitial(hero: any)
	if not hero.goals then hero.goals = {} end

	local template = pickTemplate(hero)
	local goal     = makeGoal(template)

	-- MVP: enforce single active goal
	while #(hero.goals :: any) >= Config.MAX_ACTIVE_GOALS do
		table.remove(hero.goals :: any, 1)
	end
	table.insert(hero.goals :: any, goal)

	print(string.format(
		"[GoalService] %s → goal '%s' (target %d, flavor: \"%s\")",
		tostring(hero.name), goal.key, goal.target, goal.flavorActive
	))
end

-- Increments progress for every active goal whose key matches the given key.
-- Fires completeGoal when progress >= target; the completed goal is replaced
-- before this function returns, so the next hunt already has a fresh ambition.
function GoalService.progress(hero: any, key: string, amount: number)
	local goals = hero.goals :: any
	if not goals then return end

	-- Iterate a snapshot so completeGoal (which mutates hero.goals) is safe.
	local snapshot = table.clone(goals)
	for _, goal in snapshot do
		local g = goal :: any
		if g.key == key then
			g.progress = (g.progress or 0) + amount
			if g.progress >= g.target then
				completeGoal(hero, g)
				return  -- goal replaced inside completeGoal; stop here
			end
		end
	end
end

-- ── EventBus listeners ────────────────────────────────────────────────────────
-- Registered at module-load time. Zero runtime cost when no events fire.

-- Combat: every mob kill advances kill-type goals.
EventBus.on("HeroKilledMonster", function(hero: any, mob: any)
	GoalService.progress(hero, "KillType:" .. tostring(mob.species), 1)
	GoalService.progress(hero, "KillType:any", 1)
end)

-- Economy: gold income advances the fortune goal.
EventBus.on("GoldEarned", function(hero: any, amount: number)
	GoalService.progress(hero, "EarnGold", amount)
end)

-- Equipment: equipping any item advances rarity goals.
EventBus.on("ItemEquipped", function(hero: any, item: any)
	GoalService.progress(hero, "EquipRarity:" .. tostring(item.rarity), 1)
end)

-- Dungeon: clearing a dungeon advances dungeon goals.
EventBus.on("DungeonCleared", function(hero: any, dungeonId: string)
	GoalService.progress(hero, "DungeonCleared:" .. tostring(dungeonId), 1)
end)

-- Prestige: reaching Legendary rank.
EventBus.on("HeroReachedLegendary", function(hero: any)
	GoalService.progress(hero, "ReachedLegendary", 1)
end)

-- Survivor: each completed hunt without defeat advances the counter.
EventBus.on("HuntCompleted", function(hero: any)
	GoalService.progress(hero, "HuntsWithoutDefeat", 1)
end)

-- Survivor reset: any defeat wipes the streak back to zero.
EventBus.on("HeroDefeated", function(hero: any)
	local goals = hero.goals :: any
	if not goals then return end
	for _, goal in goals do
		local g = goal :: any
		if g.key == "HuntsWithoutDefeat" then
			g.progress = 0
			print(string.format("[GoalService] %s defeat — HuntsWithoutDefeat streak reset", tostring(hero.name)))
		end
	end
end)

--------------------------------------------------------------------------------
return GoalService
