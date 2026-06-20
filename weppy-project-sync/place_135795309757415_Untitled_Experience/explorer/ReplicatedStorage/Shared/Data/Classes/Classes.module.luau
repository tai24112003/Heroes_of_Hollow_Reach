--!strict
-- Data/Classes: hero class base stats and per-level growth rates (GDD §3.3)

type ClassDef = {
	id: string, name: string, role: string,
	baseStats:  { hp: number, atk: number, def: number, spd: number, crit: number },
	statGrowth: { hp: number, atk: number, def: number, spd: number, crit: number },
	scope: string,  -- "MVP" | "Later"
}

local Classes: { [string]: ClassDef } = {
	Warrior = {
		id = "Warrior", name = "Warrior", role = "Frontline tank/melee",
		baseStats  = { hp = 120, atk = 12, def = 10, spd = 6,  crit = 3 },
		statGrowth = { hp = 15,  atk = 2,  def = 2,  spd = 0,  crit = 0 },
		scope = "MVP",
	},
	Archer = {
		id = "Archer", name = "Archer", role = "Ranged DPS",
		baseStats  = { hp = 80, atk = 15, def = 5, spd = 12, crit = 8 },
		statGrowth = { hp = 8,  atk = 3,  def = 0, spd = 1,  crit = 1 },
		scope = "MVP",
	},
	Mage = {
		id = "Mage", name = "Mage", role = "Burst/AoE caster",
		baseStats  = { hp = 60, atk = 20, def = 3, spd = 8, crit = 10 },
		statGrowth = { hp = 5,  atk = 4,  def = 0, spd = 0, crit = 1  },
		scope = "MVP",
	},
	Cleric = {
		id = "Cleric", name = "Cleric", role = "Support/healer",
		baseStats  = { hp = 90, atk = 8, def = 7, spd = 7, crit = 2 },
		statGrowth = { hp = 10, atk = 1, def = 1, spd = 0, crit = 0 },
		scope = "Later",
	},
	Rogue = {
		id = "Rogue", name = "Rogue", role = "Crit/loot specialist",
		baseStats  = { hp = 75, atk = 14, def = 4, spd = 14, crit = 15 },
		statGrowth = { hp = 7,  atk = 2,  def = 0, spd = 1,  crit = 2  },
		scope = "Later",
	},
}

return Classes
