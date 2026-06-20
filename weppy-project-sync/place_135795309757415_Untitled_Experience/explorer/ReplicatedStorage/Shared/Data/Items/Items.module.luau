--!strict
-- Data/Items: item & recipe definitions (GDD §3.2)

type ItemDef = {
	id: string,
	name: string,
	slot: string,       -- "weapon" | "armor" | "accessory" | "consumable"
	rarity: string,     -- "Common" | "Uncommon" | "Rare" | "Epic" | "Legendary"
	stats: { atk: number, def: number, crit: number, hp: number },
	baseValue: number,
}

type RecipeDef = {
	result: string,
	materials: { [string]: number },
	craftTime: number,  -- seconds
}

local Items: { [string]: ItemDef } = {
	bronze_sword = {
		id = "bronze_sword", name = "Bronze Sword", slot = "weapon", rarity = "Common",
		stats = { atk = 5, def = 0, crit = 0, hp = 0 }, baseValue = 50,
	},
	iron_sword = {
		id = "iron_sword", name = "Iron Sword", slot = "weapon", rarity = "Common",
		stats = { atk = 10, def = 0, crit = 0, hp = 0 }, baseValue = 100,
	},
	leather_armor = {
		id = "leather_armor", name = "Leather Armor", slot = "armor", rarity = "Common",
		stats = { atk = 0, def = 8, crit = 0, hp = 20 }, baseValue = 80,
	},
	health_potion = {
		id = "health_potion", name = "Health Potion", slot = "consumable", rarity = "Common",
		stats = { atk = 0, def = 0, crit = 0, hp = 0 }, baseValue = 20,
	},
}

local Recipes: { RecipeDef } = {
	{ result = "bronze_sword",  materials = { iron_ore = 2 },             craftTime = 10 },
	{ result = "iron_sword",    materials = { iron_ore = 4 },             craftTime = 20 },
	{ result = "leather_armor", materials = { leather = 3 },              craftTime = 15 },
	{ result = "health_potion", materials = { herb = 2, empty_vial = 1 }, craftTime = 5  },
}

return { Items = Items, Recipes = Recipes }
