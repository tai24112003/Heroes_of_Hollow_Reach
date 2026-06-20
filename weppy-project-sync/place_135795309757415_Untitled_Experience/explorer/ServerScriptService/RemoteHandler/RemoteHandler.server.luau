-- RemoteHandler (Script — ServerScriptService)
-- Sole owner of all RemoteFunction / RemoteEvent bindings.

local Players             = game:GetService("Players")
local ReplicatedStorage   = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Services    = ServerScriptService:WaitForChild("Services")
local Remotes     = ReplicatedStorage:WaitForChild("Remotes")

local HeroService    = require(Services:WaitForChild("HeroService"))
local SpawnerService = require(Services:WaitForChild("SpawnerService"))
local PrestigeService = require(Services:WaitForChild("PrestigeService"))
local DataService     = require(Services:WaitForChild("DataService"))
local DebugService    = require(Services:WaitForChild("DebugService"))

-- ── GetHeroCount (RemoteFunction) ────────────────────────────────────────────

local GetHeroCount = Remotes:WaitForChild("GetHeroCount")
;(GetHeroCount :: RemoteFunction).OnServerInvoke = function(_player: Player): number
	return HeroService.count()
end

-- ── RequestSpawnHero (RemoteEvent) ───────────────────────────────────────────

local SPAWN_COOLDOWN                      = 0.5
local lastSpawnTime: { [Player]: number } = {}

local RequestSpawnHero = Remotes:WaitForChild("RequestSpawnHero")
;(RequestSpawnHero :: RemoteEvent).OnServerEvent:Connect(function(player: Player)
	local now  = os.clock()
	local last = lastSpawnTime[player] or 0
	if now - last < SPAWN_COOLDOWN then return end
	lastSpawnTime[player] = now

	local hero, err = SpawnerService.spawnOne()
	if not hero then
		print(string.format(
			"[RemoteHandler] %s spawn rejected: %s",
			player.Name, tostring(err)
		))
		return
	end

	print(string.format(
		"[RemoteHandler] %s triggered: +%s the %s | roster: %d",
		player.Name,
		tostring((hero :: any).name),
		tostring((hero :: any).class),
		HeroService.count()
	))
end)

-- ── GetPrestigePreview (RemoteFunction) ──────────────────────────────────────

local GetPrestigePreview = Remotes:WaitForChild("GetPrestigePreview")
;(GetPrestigePreview :: RemoteFunction).OnServerInvoke = function(player: Player): any
	return PrestigeService.getPrestigePreview(player)
end

-- ── GetUpgradeTree (RemoteFunction) ──────────────────────────────────────────

local GetUpgradeTree = Remotes:WaitForChild("GetUpgradeTree")
;(GetUpgradeTree :: RemoteFunction).OnServerInvoke = function(player: Player): any
	return PrestigeService.getUpgradeTree(player)
end

-- ── RequestPrestige (RemoteEvent) ────────────────────────────────────────────

local PRESTIGE_COOLDOWN = 3.0
local lastPrestigeTime: { [Player]: number } = {}

local RequestPrestige = Remotes:WaitForChild("RequestPrestige")
local PrestigeResult  = Remotes:WaitForChild("PrestigeResult")
;(RequestPrestige :: RemoteEvent).OnServerEvent:Connect(function(player: Player, keptHeroId: any)
	local now  = os.clock()
	local last = lastPrestigeTime[player] or 0
	if now - last < PRESTIGE_COOLDOWN then return end
	lastPrestigeTime[player] = now

	local heroId: string? = nil
	if type(keptHeroId) == "string" then
		heroId = keptHeroId
	end

	local ok, err = PrestigeService.prestige(player, heroId)
	;(PrestigeResult :: RemoteEvent):FireClient(player, ok, err)
end)

-- ── RequestUpgrade (RemoteEvent) ─────────────────────────────────────────────

local UPGRADE_COOLDOWN = 0.5
local lastUpgradeTime: { [Player]: number } = {}

local RequestUpgrade = Remotes:WaitForChild("RequestUpgrade")
;(RequestUpgrade :: RemoteEvent).OnServerEvent:Connect(function(player: Player, upgradeId: any)
	local now  = os.clock()
	local last = lastUpgradeTime[player] or 0
	if now - last < UPGRADE_COOLDOWN then return end
	lastUpgradeTime[player] = now

	if type(upgradeId) ~= "string" then return end

	local ok, err = PrestigeService.purchaseUpgrade(player, upgradeId)
	if not ok then
		print(string.format("[RemoteHandler] %s upgrade rejected: %s", player.Name, tostring(err)))
	end
end)

-- ── Debug remotes ──────────────────────────────────────────────────────────

DebugService.init()

local DebugGetSnapshot = Remotes:WaitForChild("DebugGetSnapshot")
;(DebugGetSnapshot :: RemoteFunction).OnServerInvoke = function(player: Player): any
	return DebugService.getSnapshot(player)
end

local DebugGetHeroDetail = Remotes:WaitForChild("DebugGetHeroDetail")
;(DebugGetHeroDetail :: RemoteFunction).OnServerInvoke = function(player: Player, heroId: any): any
	if type(heroId) ~= "string" then return nil end
	return DebugService.getHeroDetail(player, heroId)
end

local DebugCommandRemote = Remotes:WaitForChild("DebugCommand")
;(DebugCommandRemote :: RemoteFunction).OnServerInvoke = function(player: Player, cmd: any, args: any): any
	if type(cmd) ~= "string" then return { ok = false, msg = "Bad command" } end
	return DebugService.executeCommand(player, cmd, args or {})
end

-- ── Player lifecycle ─────────────────────────────────────────────────────────

Players.PlayerAdded:Connect(function(player: Player)
	DataService.loadProfile(player)
end)

for _, player in Players:GetPlayers() do
	task.spawn(function()
		DataService.loadProfile(player)
	end)
end

Players.PlayerRemoving:Connect(function(player: Player)
	lastSpawnTime[player]    = nil
	lastPrestigeTime[player] = nil
	lastUpgradeTime[player]  = nil
end)

print("[RemoteHandler] All remotes bound (Hero + Prestige + Debug)")