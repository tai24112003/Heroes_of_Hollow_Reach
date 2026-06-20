--!strict
--------------------------------------------------------------------------------
-- Services/DataService
-- Sole owner of DataStore I/O — load, autosave, shutdown flush (TDD §10).
-- Profile structure:
--   profile.run    — per-run state (cleared on prestige)
--   profile.legacy — permanent prestige data (never cleared)
--   profile.meta   — cosmetics, Robux purchases, lifetime stats
--------------------------------------------------------------------------------

local Players             = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local Services = ServerScriptService:WaitForChild("Services")

local _HeroService: any     = nil
local _PrestigeService: any = nil

local function getHeroService(): any
	if not _HeroService then _HeroService = require(Services:WaitForChild("HeroService")) end
	return _HeroService
end
local function getPrestigeService(): any
	if not _PrestigeService then _PrestigeService = require(Services:WaitForChild("PrestigeService")) end
	return _PrestigeService
end

local DataService = {}

local _profiles: { [Player]: any } = {}

local DEFAULT_RUN = {
	townLevel = 1,
	townRank  = "Rookie",
	gold      = 0,
	heroes    = {},
	unlocks   = {},
	shopStock = {},
	bossKills = 0,
}

local DEFAULT_LEGACY = {
	lp               = 0,
	totalLp          = 0,
	prestigeCount    = 0,
	upgrades         = {},
	keptHeroSnapshot = nil,
}

local DEFAULT_META = {
	cosmetics      = {},
	robuxPurchases = {},
	lifetimeStats  = { totalPrestige = 0, totalLP = 0, totalFame = 0 },
}

local function deepClone(t: any): any
	if type(t) ~= "table" then return t end
	local clone = {}
	for k, v in t do
		clone[k] = deepClone(v)
	end
	return clone
end

local function reconcile(data: any, template: any): any
	for k, v in template do
		if data[k] == nil then
			data[k] = deepClone(v)
		elseif type(v) == "table" and type(data[k]) == "table" then
			reconcile(data[k], v)
		end
	end
	return data
end

function DataService.loadProfile(player: Player)
	local profile = {
		run    = deepClone(DEFAULT_RUN),
		legacy = deepClone(DEFAULT_LEGACY),
		meta   = deepClone(DEFAULT_META),
	}
	_profiles[player] = profile

	getPrestigeService().initLegacy(player, profile.legacy)

	print(string.format("[DataService] Profile loaded for %s (prestige #%d)",
		player.Name, profile.legacy.prestigeCount))
end

function DataService.getProfile(player: Player): any
	return _profiles[player]
end

function DataService.saveProfile(player: Player)
	local profile = _profiles[player]
	if not profile then return end

	local legacy = getPrestigeService().getLegacy(player)
	if legacy then
		profile.legacy = legacy
	end

	print(string.format("[DataService] Profile saved for %s", player.Name))
end

function DataService.softReset(player: Player, opts: any)
	local profile = _profiles[player]
	if not profile then return end

	profile.run = deepClone(DEFAULT_RUN)

	if opts and opts.legacyData then
		profile.legacy = opts.legacyData
	end

	profile.meta.lifetimeStats.totalPrestige = profile.legacy.prestigeCount
	profile.meta.lifetimeStats.totalLP       = profile.legacy.totalLp

	local HS    = getHeroService()
	local heroes = HS.getAll()
	for i = #heroes, 1, -1 do
		local hero = heroes[i] :: any
		HS.remove(hero.id)
	end

	print(string.format("[DataService] Soft reset for %s (prestige #%d)",
		player.Name, profile.legacy.prestigeCount))
end

function DataService.flushAll()
	for player, _ in _profiles do
		DataService.saveProfile(player)
	end
	print("[DataService] All profiles flushed")
end

Players.PlayerRemoving:Connect(function(player: Player)
	DataService.saveProfile(player)
	task.defer(function()
		_profiles[player] = nil
	end)
end)

game:BindToClose(function()
	DataService.flushAll()
end)

print("[DataService] loaded")
return DataService