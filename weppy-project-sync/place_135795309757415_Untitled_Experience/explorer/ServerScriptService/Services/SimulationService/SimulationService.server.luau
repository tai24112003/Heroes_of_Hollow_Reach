--!strict
-- SimulationService (Script — ServerScriptService)
-- Owns the heartbeat loop only.
-- Remote bindings (GetHeroCount, RequestSpawnHero) are owned exclusively
-- by RemoteHandler.lua — do NOT add OnServerInvoke / OnServerEvent here.

local RunService          = game:GetService("RunService")
local ReplicatedStorage   = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Services            = ServerScriptService:WaitForChild("Services")

-- ── Service requires ──────────────────────────────────────────────────────────
-- HeroService and SpawnerService required first so the roster is seeded
-- before the heartbeat loop starts.

local HeroService    = require(Services:WaitForChild("HeroService"))
local SpawnerService = require(Services:WaitForChild("SpawnerService"))

SpawnerService.init()

-- CraftingService loaded in pcall; a broken CraftingService must not prevent
-- heroes from ticking.
local CraftingService: any = nil
local csOk, csResult = pcall(function()
	return require(Services:WaitForChild("CraftingService"))
end)
if csOk then
	CraftingService = csResult
else
	warn("[SimulationService] CraftingService failed to load: " .. tostring(csResult))
end

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

-- ── Startup log ───────────────────────────────────────────────────────────────

local heroes = HeroService.get()
print(string.format("[SimulationService] startup complete | heroes=%d", #heroes))
for i, hero in heroes do
	print(string.format("  [%d] %s (id=%s)",
		i, tostring((hero :: any).name), tostring((hero :: any).id)))
end

-- ── Heartbeat ─────────────────────────────────────────────────────────────────

local HERO_STEP   = 1 / 6   -- 6 Hz FSM tick
local NUM_BUCKETS = 4

local heroAccum    = 0
local craftAccum   = 0
local arrivalAccum = 0
local bucket       = 1

RunService.Heartbeat:Connect(function(dt: number)
	-- Hero FSM (6 Hz, 4-bucket spread)
	heroAccum += dt
	while heroAccum >= HERO_STEP do
		heroAccum -= HERO_STEP
		for _, hero in HeroService.getBucket(bucket) do
			HeroService.tick(hero, HERO_STEP)
			HeroService.checkStuck(hero)
		end
		bucket = (bucket % NUM_BUCKETS) + 1
	end

	-- Crafting queue (1 Hz) — skipped if CraftingService failed to load
	if CraftingService then
		craftAccum += dt
		if craftAccum >= 1 then
			CraftingService.tick(craftAccum)
			craftAccum = 0
		end
	end

	-- Periodic hero arrival (every Config.ARRIVAL_INTERVAL seconds)
	-- SpawnerService.tryArrival rolls ARRIVAL_BASE probability; at most
	-- one hero arrives per check. Increase ARRIVAL_INTERVAL in Config to slow arrivals.
	arrivalAccum += dt
	if arrivalAccum >= Config.ARRIVAL_INTERVAL then
		arrivalAccum = 0
		SpawnerService.tryArrival()
	end
end)
