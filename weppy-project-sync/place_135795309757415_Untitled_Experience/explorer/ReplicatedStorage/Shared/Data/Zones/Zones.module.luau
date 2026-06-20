--!strict
-- Data/Zones: zone definitions, monster tables, and dungeon data (GDD §7.1, §3.4)

type MonsterDef = {
	species: string,
	goldMin: number, goldMax: number,
	lootChance: number,
	xp: number,
	hp: number,
	def: number,
}

type ZoneDef = {
	id: string,
	name: string,
	tier: number,
	power: number,        -- used in Zone Score formula (TDD §5.5)
	rewardValue: number,  -- expected gold+loot for Zone Score
	requiredRank: string,
	monsters: { MonsterDef },
}

local Zones: { [string]: ZoneDef } = {
	greenwood_fields = {
		id = "greenwood_fields", name = "Greenwood Fields", tier = 1,
		power = 5, rewardValue = 30, requiredRank = "Rookie",
		monsters = {
			{ species = "Slime", goldMin = 5,  goldMax = 10, lootChance = 0.15, xp = 4,  hp = 20, def = 0 },
			{ species = "Wolf",  goldMin = 10, goldMax = 15, lootChance = 0.20, xp = 7,  hp = 30, def = 2 },
		},
	},
	shadow_marsh = {
		id = "shadow_marsh", name = "Shadow Marsh", tier = 2,
		power = 20, rewardValue = 100, requiredRank = "Veteran",
		monsters = {
			{ species = "MarshLurker", goldMin = 25, goldMax = 40, lootChance = 0.30, xp = 18, hp = 80, def = 5 },
		},
	},
	emberpeak_caves = {
		id = "emberpeak_caves", name = "Emberpeak Caves", tier = 3,
		power = 50, rewardValue = 250, requiredRank = "Elite",
		monsters = {
			{ species = "CaveBrute", goldMin = 60, goldMax = 90, lootChance = 0.35, xp = 40, hp = 200, def = 15 },
		},
	},
}

type DungeonDef = {
	id: string, name: string, tier: number,
	rooms: { any },
	reward: { goldMin: number, goldMax: number, xp: number, guaranteedLoot: string },
}

local Dungeons: { [string]: DungeonDef } = {
	sunken_vault = {
		id = "sunken_vault", name = "The Sunken Vault", tier = 3,
		rooms = {},  -- populated in Stage 2
		reward = { goldMin = 300, goldMax = 600, xp = 200, guaranteedLoot = "rare" },
	},
}

local function unlockedFor(hero: any): { ZoneDef }
	local result: { ZoneDef } = {}
	for _, zone in Zones do
		table.insert(result, zone)  -- rank gate added in Stage 1
	end
	return result
end

return { Zones = Zones, Dungeons = Dungeons, unlockedFor = unlockedFor }
