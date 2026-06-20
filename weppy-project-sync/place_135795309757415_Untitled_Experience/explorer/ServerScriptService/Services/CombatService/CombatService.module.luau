--!strict
--------------------------------------------------------------------------------
-- CombatService: hunt resolution, condition-scaled stats, durability wear,
-- hospitalize (TDD §6, Design Doc 2 §4)
--------------------------------------------------------------------------------

local ReplicatedStorage   = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local SharedData = Shared:WaitForChild("Data")
local Services   = ServerScriptService:WaitForChild("Services")

local Config      = require(Shared:WaitForChild("Config"))
local ItemsModule = require(SharedData:WaitForChild("Items"))
local Items       = ItemsModule.Items

local _HeroService: any = nil
local _EventBus: any    = nil

local function getHeroService(): any
	if not _HeroService then _HeroService = require(Services:WaitForChild("HeroService")) end
	return _HeroService
end
local function getEventBus(): any
	if not _EventBus then _EventBus = require(Services:WaitForChild("EventBus")) end
	return _EventBus
end

local CombatService = {}

--------------------------------------------------------------------------------
-- Effective stats: base stats + gear bonuses scaled by condition (TDD §6.1,
-- Design Doc 2 §4.2).
--
-- Without condition scaling, a 10%-condition weapon would perform identically
-- to pristine gear, making durability cosmetic. Scaling by condition makes
-- worn gear fight worse — the nudge to earn gold for repairs.
--------------------------------------------------------------------------------

function CombatService.effectiveStats(hero: any): any
	local base = table.clone(hero.stats)
	local eq   = hero.equipment :: any

	for _slot, inst in eq do
		if inst ~= nil then
			local def = Items[inst.itemId]
			if def then
				local s    = def.stats
				local cond = inst.condition or 1.0
				base.atk   += (s.atk  or 0) * cond
				base.def   += (s.def  or 0) * cond
				base.hp    += (s.hp   or 0) * cond
				base.maxHp += (s.hp   or 0) * cond
			end
		end
	end

	return base
end

--------------------------------------------------------------------------------
-- Resolves one combat step for a solo hero against a zone monster (TDD §6.2).
--------------------------------------------------------------------------------

function CombatService.resolveStep(hero: any, dt: number)
	-- Stub: full combat tick attached in Stage 1
end

--------------------------------------------------------------------------------
-- Resolves one combat step for a party member against a dungeon room (TDD §8.2).
--------------------------------------------------------------------------------

function CombatService.resolveAgainst(hero: any, room: any)
	-- Stub: dungeon combat attached in Stage 2
end

--------------------------------------------------------------------------------
-- Sends a defeated hero to the Hospital (TDD §6.4).
--------------------------------------------------------------------------------

function CombatService.hospitalize(hero: any, zone: any)
	local HS = getHeroService()
	local EB = getEventBus()

	hero.stats.hp = 0
	hero.mood = math.max(0, hero.mood + Config.MOOD_HOSPITALIZED)

	if hero.stateData then
		hero.stateData.recover = Config.RECOVER_BASE
	end

	HS.returnToTown(hero)
	HS.transition(hero, "Hospitalized")

	EB.fire("HeroDefeated", hero, zone)
end

--------------------------------------------------------------------------------
-- Applies per-hunt gear wear (Design Doc 2 §4.1).
-- condition -= WEAR_PER_HUNT per equipped slot, clamped to [0, 1].
--------------------------------------------------------------------------------

function CombatService.applyWear(hero: any)
	local eq = hero.equipment :: any
	for _slot, inst in eq do
		if inst ~= nil then
			inst.condition = math.max(0, (inst.condition or 1.0) - Config.WEAR_PER_HUNT)
		end
	end
end

return CombatService