--!strict
--------------------------------------------------------------------------------
-- Services/DebugService
-- Developer debug back-end: event capture, state snapshots, cheat commands.
-- Taps EventBus to record every game event into a ring buffer and forwards
-- entries to connected clients in real time via DebugEvent.
--------------------------------------------------------------------------------

local ReplicatedStorage   = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local RunService          = game:GetService("RunService")
local Players             = game:GetService("Players")

local Services = ServerScriptService:WaitForChild("Services")
local EventBus = require(Services:WaitForChild("EventBus"))

local function lazyRequire(name: string): () -> any
	local mod: any = nil
	return function(): any
		if not mod then
			local child = Services:FindFirstChild(name)
			if child then mod = require(child) end
		end
		return mod
	end
end

local getHeroService  = lazyRequire("HeroService")
local getDataService  = lazyRequire("DataService")
local getTownService  = lazyRequire("TownService")
local getFameService  = lazyRequire("FameService")
local getGoalService  = lazyRequire("GoalService")

--------------------------------------------------------------------------------
local DebugService = {}

local MAX_LOG       = 500
local _eventLog: { any } = {}

local _tickSamples: { number } = table.create(60, 0)
local _tickIdx     = 0
local TICK_WINDOW  = 60

local _debugRemote: RemoteEvent? = nil

RunService.Heartbeat:Connect(function(dt: number)
	_tickIdx = (_tickIdx % TICK_WINDOW) + 1
	_tickSamples[_tickIdx] = dt
end)

local function avgTickRate(): number
	local sum, n = 0, 0
	for _, dt in _tickSamples do
		if dt > 0 then sum += dt; n += 1 end
	end
	if n == 0 then return 60 end
	return math.floor(1 / (sum / n) + 0.5)
end

local function memoryMB(): number
	return math.floor(gcinfo() / 1024 * 10) / 10
end

--------------------------------------------------------------------------------
-- Event capture
--------------------------------------------------------------------------------
local TRACKED_EVENTS = {
	"HeroKilledMonster", "GoldEarned", "ItemEquipped", "ItemSold",
	"GoalCompleted", "HeroDefeated", "HuntCompleted", "DungeonCleared",
	"HeroReachedLegendary", "Prestige", "HeroSpawned", "HeroRecruited",
	"ZoneEntered", "ZoneExited", "HeroDeparted", "HeroReturned",
	"HeroHospitalized", "HeroHealed", "ItemCrafted", "ShopPriceChanged",
}

local function pushEvent(eventName: string, ...)
	local args = { ... }
	local parts: { string } = {}
	for i = 1, math.min(#args, 4) do
		local a = args[i]
		if type(a) == "table" then
			table.insert(parts, tostring((a :: any).name or (a :: any).id or (a :: any).key or "{}"))
		else
			table.insert(parts, tostring(a))
		end
	end

	local entry = {
		t      = os.clock(),
		event  = eventName,
		detail = table.concat(parts, ", "),
	}
	table.insert(_eventLog, entry)
	if #_eventLog > MAX_LOG then table.remove(_eventLog, 1) end

	if _debugRemote then
		for _, p in Players:GetPlayers() do
			pcall(function() (_debugRemote :: RemoteEvent):FireClient(p, entry) end)
		end
	end
end

for _, name in TRACKED_EVENTS do
	EventBus.on(name, function(...) pushEvent(name, ...) end)
end

function DebugService.init()
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	if remotes then
		_debugRemote = remotes:FindFirstChild("DebugEvent") :: RemoteEvent?
	end
end

--------------------------------------------------------------------------------
-- Hero access helpers
--------------------------------------------------------------------------------
local function getHeroes(player: Player): { any }
	local ok, result = pcall(function(): { any }
		local hs = getHeroService()
		if hs then
			if (hs :: any).getHeroes then return (hs :: any).getHeroes(player) end
			if (hs :: any).getRoster then return (hs :: any).getRoster(player) end
		end
		local ds = getDataService()
		if ds and (ds :: any).getProfile then
			local profile = (ds :: any).getProfile(player)
			if profile and profile.run and profile.run.heroes then
				return profile.run.heroes
			end
		end
		return {}
	end)
	return if ok and result then result else {}
end

local function findHero(player: Player, heroId: string): any
	for _, h in getHeroes(player) do
		if (h :: any).id == heroId then return h end
	end
	return nil
end

--------------------------------------------------------------------------------
-- Public API
--------------------------------------------------------------------------------
function DebugService.getSnapshot(player: Player): any
	local raw = getHeroes(player)
	local heroes: { any } = {}
	for _, h in raw do
		table.insert(heroes, {
			id = h.id, name = h.name, class = h.class,
			level = h.level, hp = h.hp,
			maxHp = h.maxHp or (h.stats and h.stats.maxHp) or 100,
			gold = h.gold, mood = h.mood,
			personality = h.personality, traits = h.traits,
			state = h.state, zone = h.zone,
			isLegacy = h.isLegacy,
			goalCount = h.goals and #h.goals or 0,
		})
	end

	local townLv, townRank, townFame = 0, "?", 0
	pcall(function()
		local ts = getTownService()
		if ts then
			if (ts :: any).level then townLv = (ts :: any).level(player) end
			if (ts :: any).rank  then townRank = (ts :: any).rank(player) end
		end
	end)
	pcall(function()
		local fs = getFameService()
		if fs and (fs :: any).townFame then townFame = (fs :: any).townFame(player) end
	end)

	return {
		serverTime = os.clock(),
		tickRate   = avgTickRate(),
		memoryMB   = memoryMB(),
		heroCount  = #heroes,
		heroes     = heroes,
		townLevel  = townLv,
		townRank   = townRank,
		townFame   = townFame,
	}
end

function DebugService.getHeroDetail(player: Player, heroId: string): any
	return findHero(player, heroId)
end

function DebugService.getEventLog(count: number?): { any }
	local n = count or 50
	local out: { any } = {}
	local start = math.max(1, #_eventLog - n + 1)
	for i = start, #_eventLog do
		table.insert(out, _eventLog[i])
	end
	return out
end

function DebugService.executeCommand(player: Player, cmd: string, args: any): any
	local a = args :: any

	if cmd == "addGold" then
		local hero = findHero(player, a.heroId or "")
		if not hero then return { ok = false, msg = "Hero not found" } end
		hero.gold = (hero.gold or 0) + (a.amount or 1000)
		return { ok = true, msg = ("%s +%dg → %dg"):format(hero.name, a.amount or 1000, hero.gold) }

	elseif cmd == "setLevel" then
		local hero = findHero(player, a.heroId or "")
		if not hero then return { ok = false, msg = "Hero not found" } end
		hero.level = math.clamp(a.level or 10, 1, 100)
		return { ok = true, msg = ("%s → Lv.%d"):format(hero.name, hero.level) }

	elseif cmd == "setMood" then
		local hero = findHero(player, a.heroId or "")
		if not hero then return { ok = false, msg = "Hero not found" } end
		hero.mood = math.clamp(a.mood or 80, 0, 100)
		return { ok = true, msg = ("%s mood → %d"):format(hero.name, hero.mood) }

	elseif cmd == "heal" then
		local hero = findHero(player, a.heroId or "")
		if not hero then return { ok = false, msg = "Hero not found" } end
		hero.hp = hero.maxHp or (hero.stats and hero.stats.maxHp) or 100
		if hero.state == "Hospitalized" then hero.state = "Idle" end
		return { ok = true, msg = ("%s healed"):format(hero.name) }

	elseif cmd == "completeGoal" then
		local hero = findHero(player, a.heroId or "")
		if not hero then return { ok = false, msg = "Hero not found" } end
		if not hero.goals or #hero.goals == 0 then return { ok = false, msg = "No active goal" } end
		local gs = getGoalService()
		if gs and (gs :: any).progress then
			local goal = hero.goals[1]
			local remaining = goal.target - goal.progress
			if remaining > 0 then (gs :: any).progress(hero, goal.key, remaining) end
			return { ok = true, msg = ("%s goal done"):format(hero.name) }
		end
		return { ok = false, msg = "GoalService unavailable" }

	elseif cmd == "repairGear" then
		local hero = findHero(player, a.heroId or "")
		if not hero then return { ok = false, msg = "Hero not found" } end
		if hero.weapon then hero.weapon.condition = 1.0 end
		if hero.armor  then hero.armor.condition  = 1.0 end
		return { ok = true, msg = ("%s gear → 100%%"):format(hero.name) }

	elseif cmd == "assignGoal" then
		local hero = findHero(player, a.heroId or "")
		if not hero then return { ok = false, msg = "Hero not found" } end
		local gs = getGoalService()
		if gs and (gs :: any).assignInitial then
			(gs :: any).assignInitial(hero)
			return { ok = true, msg = ("%s new goal"):format(hero.name) }
		end
		return { ok = false, msg = "GoalService unavailable" }

	elseif cmd == "getEventLog" then
		return { ok = true, events = DebugService.getEventLog(a.count) }
	end

	return { ok = false, msg = "Unknown: " .. tostring(cmd) }
end

return DebugService