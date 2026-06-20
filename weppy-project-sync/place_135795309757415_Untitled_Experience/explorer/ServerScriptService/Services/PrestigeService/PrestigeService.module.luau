--!strict
--------------------------------------------------------------------------------
-- Services/PrestigeService
-- Rank-S reset, Legacy Points, and permanent bonuses.
-- Implements DESIGN_4: Prestige / Endgame System (TDD §9.6, GDD §17)
--------------------------------------------------------------------------------

local Players             = game:GetService("Players")
local ReplicatedStorage   = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared   = ReplicatedStorage:WaitForChild("Shared")
local Services = ServerScriptService:WaitForChild("Services")
local Config   = require(Shared:WaitForChild("Config"))

local _TownService: any = nil
local _HeroService: any = nil
local _FameService: any = nil
local _DataService: any = nil
local _EventBus: any    = nil

local function getTownService(): any
	if not _TownService then _TownService = require(Services:WaitForChild("TownService")) end
	return _TownService
end
local function getHeroService(): any
	if not _HeroService then _HeroService = require(Services:WaitForChild("HeroService")) end
	return _HeroService
end
local function getFameService(): any
	if not _FameService then _FameService = require(Services:WaitForChild("FameService")) end
	return _FameService
end
local function getDataService(): any
	if not _DataService then _DataService = require(Services:WaitForChild("DataService")) end
	return _DataService
end
local function getEventBus(): any
	if not _EventBus then _EventBus = require(Services:WaitForChild("EventBus")) end
	return _EventBus
end

local PrestigeService = {}

local _legacyData: { [Player]: any } = {}
local _runStats: { [Player]: any } = {}

--------------------------------------------------------------------------------
-- Lifecycle
--------------------------------------------------------------------------------

function PrestigeService.initLegacy(player: Player, saved: any?)
	_legacyData[player] = saved or {
		lp               = 0,
		totalLp          = 0,
		prestigeCount    = 0,
		upgrades         = {},
		keptHeroSnapshot = nil,
	}
	_runStats[player] = { bossKills = 0, legendaryHeroes = 0 }
end

function PrestigeService.getLegacy(player: Player): any
	return _legacyData[player]
end

function PrestigeService.setLegacy(player: Player, data: any)
	_legacyData[player] = data
end

function PrestigeService.clearPlayer(player: Player)
	_legacyData[player] = nil
	_runStats[player]   = nil
end

--------------------------------------------------------------------------------
-- Run-stat tracking (wired via EventBus)
--------------------------------------------------------------------------------

function PrestigeService.recordBossKill(player: Player)
	local rs = _runStats[player]
	if rs then rs.bossKills += 1 end
end

function PrestigeService.recordLegendaryHero(player: Player)
	local rs = _runStats[player]
	if rs then rs.legendaryHeroes += 1 end
end

--------------------------------------------------------------------------------
-- Rank-S Gate
--------------------------------------------------------------------------------

function PrestigeService.canPrestige(player: Player): boolean
	local TS = getTownService()
	local FS = getFameService()
	local HS = getHeroService()

	if TS.rank(player) ~= Config.PRESTIGE_RANK then return false end

	local legendaryCount = 0
	for _, hero in HS.getAll() do
		if (hero :: any).level >= Config.PRESTIGE_LEGENDARY_LEVEL then
			legendaryCount += 1
		end
	end
	if legendaryCount < Config.PRESTIGE_MIN_LEGENDARY_HEROES then return false end

	local rs = _runStats[player]
	if not rs or rs.bossKills < Config.PRESTIGE_MIN_BOSSES_KILLED then return false end

	if FS.townFame() < Config.PRESTIGE_MIN_TOWN_FAME then return false end

	return true
end

function PrestigeService.gateStatus(player: Player): { any }
	local TS = getTownService()
	local FS = getFameService()
	local HS = getHeroService()
	local rs = _runStats[player] or { bossKills = 0 }

	local legendaryCount = 0
	for _, hero in HS.getAll() do
		if (hero :: any).level >= Config.PRESTIGE_LEGENDARY_LEVEL then
			legendaryCount += 1
		end
	end

	return {
		{ name = "Town Rank S",   met = TS.rank(player) == Config.PRESTIGE_RANK,                detail = "Current: " .. TS.rank(player) },
		{ name = "Legendary Hero", met = legendaryCount >= Config.PRESTIGE_MIN_LEGENDARY_HEROES, detail = legendaryCount .. "/" .. Config.PRESTIGE_MIN_LEGENDARY_HEROES },
		{ name = "Boss Defeated",  met = rs.bossKills >= Config.PRESTIGE_MIN_BOSSES_KILLED,      detail = rs.bossKills .. "/" .. Config.PRESTIGE_MIN_BOSSES_KILLED },
		{ name = "Town Fame",      met = FS.townFame() >= Config.PRESTIGE_MIN_TOWN_FAME,         detail = math.floor(FS.townFame()) .. "/" .. Config.PRESTIGE_MIN_TOWN_FAME },
	}
end

--------------------------------------------------------------------------------
-- Legacy Points
--------------------------------------------------------------------------------

function PrestigeService.legacyPointsBreakdown(player: Player): any
	local FS     = getFameService()
	local HS     = getHeroService()
	local legacy = _legacyData[player]
	local rs     = _runStats[player] or { bossKills = 0, legendaryHeroes = 0 }

	local townFame = FS.townFame()
	local townTier = getTownService().level()

	local legendaryCount = 0
	for _, hero in HS.getAll() do
		if (hero :: any).level >= Config.PRESTIGE_LEGENDARY_LEVEL then
			legendaryCount += 1
		end
	end

	local eternalLevel = if legacy then (legacy.upgrades["eternal_legacy"] or 0) else 0
	local bonusMult    = 1.0 + (eternalLevel * Config.ETERNAL_LEGACY_BONUS)

	local fromFame      = math.floor(townFame * Config.FAME_LP_K)
	local fromLegendary = legendaryCount * Config.LP_PER_LEGENDARY
	local fromBoss      = rs.bossKills * Config.LP_PER_BOSS
	local fromTier      = townTier * Config.LP_PER_TIER

	local baseLP  = fromFame + fromLegendary + fromBoss + fromTier
	local totalLP = math.floor(baseLP * bonusMult)

	return {
		fromFame        = fromFame,
		fromLegendary   = fromLegendary,
		fromBoss        = fromBoss,
		fromTier        = fromTier,
		bonusMultiplier = bonusMult,
		total           = totalLP,
	}
end

function PrestigeService.legacyPoints(player: Player): number
	return PrestigeService.legacyPointsBreakdown(player).total
end

--------------------------------------------------------------------------------
-- Prestige Execution
--------------------------------------------------------------------------------

function PrestigeService.prestige(player: Player, keptHeroId: string?): (boolean, string?)
	if not PrestigeService.canPrestige(player) then
		return false, "Requirements not met"
	end

	local legacy = _legacyData[player]
	if not legacy then
		PrestigeService.initLegacy(player)
		legacy = _legacyData[player]
	end

	local earnedLP = PrestigeService.legacyPoints(player)
	legacy.lp            += earnedLP
	legacy.totalLp       += earnedLP
	legacy.prestigeCount += 1

	local keptSnapshot = nil
	if keptHeroId and (legacy.upgrades["hall_of_legends"] or 0) >= 1 then
		local HS = getHeroService()
		keptSnapshot = HS.snapshot(keptHeroId)
		if keptSnapshot then
			keptSnapshot.isLegacy = true
		end
	end
	legacy.keptHeroSnapshot = keptSnapshot

	getEventBus().fire("Prestige", player, earnedLP, legacy.prestigeCount)

	getDataService().softReset(player, {
		keptHero   = keptSnapshot,
		legacyData = legacy,
	})

	_runStats[player] = { bossKills = 0, legendaryHeroes = 0 }

	PrestigeService.applyLegacyBonuses(player)

	print(string.format(
		"[PrestigeService] %s prestiged (#%d) | +%d LP | total: %d",
		player.Name, legacy.prestigeCount, earnedLP, legacy.totalLp
	))

	return true, nil
end

--------------------------------------------------------------------------------
-- Legacy Bonuses
--------------------------------------------------------------------------------

function PrestigeService.applyLegacyBonuses(player: Player)
	local legacy = _legacyData[player]
	if not legacy then return end
	local up = legacy.upgrades

	local coffersLv = up["founders_coffers"] or 0
	if coffersLv > 0 then
		local gold = coffersLv * Config.FOUNDERS_GOLD_PER_LEVEL
		print(string.format("[PrestigeService] Founder's Coffers Lv%d: +%dg", coffersLv, gold))
	end

	local renownedLv = up["renowned_town"] or 0
	if renownedLv > 0 then
		local fame = renownedLv * Config.RENOWNED_FAME_PER_LEVEL
		print(string.format("[PrestigeService] Renowned Town Lv%d: +%d fame", renownedLv, fame))
	end

	local seasonedLv = up["seasoned_heroes"] or 0
	if seasonedLv > 0 then
		local lvl = seasonedLv * Config.SEASONED_LEVEL_PER_UPGRADE
		print(string.format("[PrestigeService] Seasoned Heroes Lv%d: start Lv%d", seasonedLv, lvl))
	end

	if legacy.keptHeroSnapshot and (up["hall_of_legends"] or 0) >= 1 then
		getHeroService().add(legacy.keptHeroSnapshot)
		print(string.format("[PrestigeService] Hall of Legends: restored %s", tostring(legacy.keptHeroSnapshot.name)))
	end
end

function PrestigeService.heroStartLevel(player: Player): number
	local legacy = _legacyData[player]
	if not legacy then return 1 end
	local lv = legacy.upgrades["seasoned_heroes"] or 0
	return 1 + (lv * Config.SEASONED_LEVEL_PER_UPGRADE)
end

function PrestigeService.founderGold(player: Player): number
	local legacy = _legacyData[player]
	if not legacy then return 0 end
	local lv = legacy.upgrades["founders_coffers"] or 0
	return lv * Config.FOUNDERS_GOLD_PER_LEVEL
end

function PrestigeService.craftDiscount(player: Player): number
	local legacy = _legacyData[player]
	if not legacy then return 1.0 end
	local lv = legacy.upgrades["master_craft"] or 0
	return math.max(0.5, 1.0 - lv * Config.MASTER_CRAFT_DISCOUNT)
end

function PrestigeService.recruitQualityBonus(player: Player): number
	local legacy = _legacyData[player]
	if not legacy then return 0 end
	local lv = legacy.upgrades["veteran_network"] or 0
	return lv * Config.VETERAN_QUALITY_PER_LEVEL
end

function PrestigeService.baseFameBonus(player: Player): number
	local legacy = _legacyData[player]
	if not legacy then return 0 end
	local lv = legacy.upgrades["renowned_town"] or 0
	return lv * Config.RENOWNED_FAME_PER_LEVEL
end

--------------------------------------------------------------------------------
-- Upgrade Tree
--------------------------------------------------------------------------------

function PrestigeService.purchaseUpgrade(player: Player, upgradeId: string): (boolean, string?)
	local legacy = _legacyData[player]
	if not legacy then return false, "No legacy data" end

	local upgradeDef = nil
	for _, def in Config.LEGACY_UPGRADES do
		if def.id == upgradeId then
			upgradeDef = def
			break
		end
	end
	if not upgradeDef then return false, "Unknown upgrade" end

	local currentLevel = legacy.upgrades[upgradeId] or 0
	if currentLevel >= upgradeDef.maxLevel then return false, "Already max level" end

	local cost = upgradeDef.cost * (currentLevel + 1)
	if legacy.lp < cost then return false, "Not enough LP" end

	legacy.lp -= cost
	legacy.upgrades[upgradeId] = currentLevel + 1

	getEventBus().fire("LegacyUpgradePurchased", player, upgradeId, currentLevel + 1)

	print(string.format(
		"[PrestigeService] %s purchased %s Lv%d for %d LP",
		player.Name, upgradeDef.name, currentLevel + 1, cost
	))
	return true, nil
end

function PrestigeService.getUpgradeTree(player: Player): { any }
	local legacy = _legacyData[player]
	local result: { any } = {}

	for _, def in Config.LEGACY_UPGRADES do
		local currentLevel = if legacy then (legacy.upgrades[def.id] or 0) else 0
		local nextCost     = if currentLevel < def.maxLevel then def.cost * (currentLevel + 1) else nil

		table.insert(result, {
			id             = def.id,
			name           = def.name,
			desc           = def.desc,
			tier           = def.tier,
			currentLevel   = currentLevel,
			maxLevel       = def.maxLevel,
			nextCost       = nextCost,
			effectPerLevel = def.effectPerLevel,
		})
	end

	return result
end

function PrestigeService.getPrestigePreview(player: Player): any
	return {
		canPrestige   = PrestigeService.canPrestige(player),
		gate          = PrestigeService.gateStatus(player),
		lpBreakdown   = PrestigeService.legacyPointsBreakdown(player),
		currentLP     = if _legacyData[player] then _legacyData[player].lp else 0,
		prestigeCount = if _legacyData[player] then _legacyData[player].prestigeCount else 0,
	}
end

--------------------------------------------------------------------------------
-- Cleanup
--------------------------------------------------------------------------------

Players.PlayerRemoving:Connect(function(player: Player)
	task.defer(function()
		PrestigeService.clearPlayer(player)
	end)
end)

print("[PrestigeService] loaded")
return PrestigeService