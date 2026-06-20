--!strict
--------------------------------------------------------------------------------
-- Services/SpawnerService
-- Owns the full hero spawn pipeline: cap enforcement → roll → generate → goal → add.
-- All spawn entry points (UI button, periodic arrival) funnel through spawnOne()
-- so cap logic and GoalService wiring live in exactly one place.
--
-- Entry points:
--   SpawnerService.init(seedCount?)    — called once by SimulationService at startup
--   SpawnerService.spawnOne()          — called by RemoteHandler (spawn button)
--   SpawnerService.tryArrival(fame?)   — called by SimulationService heartbeat
--
-- Cap formula: MaxHeroes = currentTownLevel × Config.HERO_CAP_PER_LEVEL
--------------------------------------------------------------------------------

local ReplicatedStorage   = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared   = ReplicatedStorage:WaitForChild("Shared")
local Services = ServerScriptService:WaitForChild("Services")

local Config      = require(Shared:WaitForChild("Config"))
local HeroService = require(Services:WaitForChild("HeroService"))

-- Lazy-require GoalService: avoids circular load since GoalService itself
-- does not require SpawnerService.
local _GoalService: any = nil
local function getGoalService(): any
	if not _GoalService then
		_GoalService = require(Services:WaitForChild("GoalService"))
	end
	return _GoalService
end

-- Lazy-require TownService for the live town level.
-- Falls back to level 1 if TownService is a stub or not yet implemented.
local _TownService: any = nil
local function getTownLevel(): number
	if not _TownService then
		local ok, svc = pcall(function()
			return require(Services:WaitForChild("TownService", 2))
		end)
		if ok and type(svc) == "table" and type((svc :: any).getLevel) == "function" then
			_TownService = svc
		end
	end
	if _TownService then
		local ok, lvl = pcall(function() return (_TownService :: any).getLevel() end)
		if ok and type(lvl) == "number" then return math.max(1, lvl) end
	end
	return 1  -- MVP default while TownService is a stub
end

-- Wealth pool: Normal appears twice so it has 50% base probability.
local WEALTH_POOL = { "Frugal", "Normal", "Normal", "Spender" }

--------------------------------------------------------------------------------

local SpawnerService = {}

-- ── Population cap ────────────────────────────────────────────────────────────

-- Max heroes allowed at the given town level.
function SpawnerService.getCapacity(townLevel: number): number
	return math.max(1, townLevel) * Config.HERO_CAP_PER_LEVEL
end

-- True if the current roster is below the cap for the live town level.
function SpawnerService.hasCapacity(): boolean
	local cap = SpawnerService.getCapacity(getTownLevel())
	return HeroService.count() < cap
end

-- ── Core spawn pipeline ───────────────────────────────────────────────────────

-- Rolls, generates, goal-assigns, and registers one new hero.
-- Returns (hero, nil) on success, or (nil, reason) when the spawn is rejected.
-- Never throws — all sub-calls are pcall-wrapped so callers stay clean.
function SpawnerService.spawnOne(): (any, string?)
	-- 1. Population cap
	if not SpawnerService.hasCapacity() then
		local cap = SpawnerService.getCapacity(getTownLevel())
		print(string.format(
			"[SpawnerService] roster full (%d/%d) — spawn rejected",
			HeroService.count(), cap
		))
		return nil, "cap_reached"
	end

	-- 2. Roll class + wealth
	local classes = Config.MVP_CLASSES
	if not classes or #classes == 0 then
		warn("[SpawnerService] Config.MVP_CLASSES is empty — cannot spawn")
		return nil, "no_classes"
	end
	local chosenClass  = classes[math.random(1, #classes)]
	local chosenWealth = WEALTH_POOL[math.random(1, #WEALTH_POOL)]

	-- 3. Generate full hero profile (stats, equipment, traits, personality, gold…)
	local genOk, heroOrErr = pcall(function()
		return HeroService.generate({
			class  = chosenClass,
			wealth = chosenWealth,
		})
	end)
	if not genOk then
		warn("[SpawnerService] HeroService.generate failed: " .. tostring(heroOrErr))
		return nil, "generate_error"
	end
	local hero = heroOrErr :: any

	-- 4. Assign birth ambition via GoalService (weighted random from Data/Goals)
	local goalOk, goalErr = pcall(function()
		getGoalService().assignInitial(hero)
	end)
	if not goalOk then
		-- Non-fatal: hero enters the roster with hero.goals = {} and will be
		-- skipped by GoalService.progress until reassigned.
		warn("[SpawnerService] GoalService.assignInitial failed: " .. tostring(goalErr))
	end

	-- 5. Register into the live simulation roster
	HeroService.add(hero)

	local cap = SpawnerService.getCapacity(getTownLevel())
	local goalKey = (hero.goals and #(hero.goals :: any) > 0)
		and (hero.goals :: any)[1].key
		or  "none"
	print(string.format(
		"[SpawnerService] +%s the %s [%s/%s] goal='%s' | roster: %d/%d",
		tostring(hero.name),
		tostring(hero.class),
		tostring(hero.personality),
		tostring(hero.wealth),
		tostring(goalKey),
		HeroService.count(),
		cap
	))

	return hero, nil
end

-- ── Startup seeding ───────────────────────────────────────────────────────────

-- Called once by SimulationService.init() to ensure at least `seedCount` heroes
-- are in the roster before the heartbeat begins. Respects the cap — stops early
-- if the cap is reached before seedCount is satisfied.
function SpawnerService.init(seedCount: number?)
	local target = seedCount or 1
	local cap    = SpawnerService.getCapacity(getTownLevel())
	print(string.format(
		"[SpawnerService.init] seeding %d hero(es) | cap = %d",
		target, cap
	))

	for i = 1, target do
		local hero, err = SpawnerService.spawnOne()
		if not hero then
			print(string.format(
				"[SpawnerService.init] stopped at %d/%d — %s",
				i - 1, target, tostring(err)
			))
			break
		end
	end

	print(string.format(
		"[SpawnerService.init] done | roster = %d/%d",
		HeroService.count(), cap
	))
end

-- ── Periodic arrival ──────────────────────────────────────────────────────────

-- Called from SimulationService's heartbeat once per ARRIVAL_INTERVAL seconds.
-- Rolls a probability check; on success, calls spawnOne(). At most one hero
-- per call so arrivals feel organic rather than batch-spawned.
-- `townFame` is the town's accumulated Fame, which raises arrival chance.
function SpawnerService.tryArrival(townFame: number?)
	if not SpawnerService.hasCapacity() then return end
	local fame    = townFame or 0
	local chance  = math.min(
		Config.ARRIVAL_BASE + fame * Config.ARRIVAL_FAME_K,
		0.95
	)
	if math.random() < chance then
		SpawnerService.spawnOne()
	end
end

--------------------------------------------------------------------------------
return SpawnerService
