--!strict
-- Data/Traits: trait and personality modifier definitions (GDD §4.1, §4.2)

type TraitDef = {
	id: string, name: string, description: string,
	modifiers: { [string]: number },
}

local Traits: { [string]: TraitDef } = {
	Brave = {
		id = "Brave", name = "Brave", description = "Charges in where others flee.",
		modifiers = { retreatThreshold = 0.15, zoneConfidenceBonus = 0.2 },
	},
	Lazy = {
		id = "Lazy", name = "Lazy", description = "Loves the tavern too much.",
		modifiers = { restDurationMult = 1.5, huntFrequencyMult = 0.7 },
	},
	Lucky = {
		id = "Lucky", name = "Lucky", description = "Fortune favors them.",
		modifiers = { rareDropMult = 1.25, fatalSurviveChance = 0.05 },
	},
	Genius = {
		id = "Genius", name = "Genius", description = "Learns fast, climbs fast.",
		modifiers = { xpMult = 1.3, skillUpCostMult = 0.8 },
	},
	Greedy = {
		id = "Greedy", name = "Greedy", description = "Never leaves gold behind.",
		modifiers = { zoneRewardBias = 1.3, zoneTierBonus = 1 },
	},
}

type PersonalityDef = {
	id: string, name: string,
	dangerPenaltyMult: number,
	buyBias: { [string]: number },
}

local Personalities: { [string]: PersonalityDef } = {
	Aggressive  = { id = "Aggressive",  name = "Aggressive",  dangerPenaltyMult = 0.7, buyBias = { weapon = 1.3 } },
	Cautious    = { id = "Cautious",    name = "Cautious",    dangerPenaltyMult = 1.5, buyBias = { armor = 1.3, consumable = 1.3 } },
	Explorer    = { id = "Explorer",    name = "Explorer",    dangerPenaltyMult = 1.0, buyBias = {} },
	Competitive = { id = "Competitive", name = "Competitive", dangerPenaltyMult = 1.0, buyBias = { allGearWhenBehind = 1.2 } },
}

return { Traits = Traits, Personalities = Personalities }
