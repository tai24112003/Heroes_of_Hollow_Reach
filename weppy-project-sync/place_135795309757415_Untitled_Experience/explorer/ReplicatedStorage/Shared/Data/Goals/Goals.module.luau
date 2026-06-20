--!strict
--------------------------------------------------------------------------------
-- Shared/Data/Goals  — Goal template library (DESIGN_3 §3)
--
-- Each template defines one achievable hero ambition.
-- GoalService.assignInitial() reads this table, weights each entry by the
-- hero's class / traits / personality, then picks one via weighted random.
--
-- Fit metadata axes:
--   fitClasses       — class names that get a 2× multiplier
--   fitTraits        — traits that get a 1.5× multiplier
--   fitPersonalities — personality strings that get a 1.5× multiplier
--   Empty list on any axis = no multiplier for that axis (neutral 1.0×).
--
-- baseWeight is the pre-multiplier starting value (default 1.0).
-- Raising it makes a goal appear more often across all heroes.
--------------------------------------------------------------------------------

type GoalTemplate = {
	key:              string,
	type:             string,
	target:           number,
	flavorActive:     string,
	flavorDone:       string,
	baseWeight:       number,
	fitClasses:       { string },
	fitTraits:        { string },
	fitPersonalities: { string },
}

local templates: { GoalTemplate } = {

	-- ── Become Legendary ─────────────────────────────────────────────────────
	-- Any hero can aspire to this; no class/trait/personality multipliers.
	{
		key          = "ReachedLegendary",
		type         = "ReachRank",
		target       = 1,
		flavorActive = "striving to become Legendary",
		flavorDone   = "reached Legendary rank",
		baseWeight   = 1.0,
		fitClasses       = {},
		fitTraits        = {},
		fitPersonalities = {},
	},

	-- ── Slay 100 Wolves ───────────────────────────────────────────────────────
	-- Aggressive and Competitive heroes are drawn to specific prey.
	{
		key          = "KillType:Wolf",
		type         = "KillType",
		target       = 100,
		flavorActive = "hunting wolves",
		flavorDone   = "slew their 100th wolf",
		baseWeight   = 1.0,
		fitClasses       = {},
		fitTraits        = {},
		fitPersonalities = { "Aggressive", "Competitive" },
	},

	-- ── Monster Hunter ────────────────────────────────────────────────────────
	-- Brave Warriors accumulate the highest body-count ambition.
	{
		key          = "KillType:any",
		type         = "KillType",
		target       = 500,
		flavorActive = "becoming a Monster Hunter",
		flavorDone   = "defeated 500 monsters in total",
		baseWeight   = 1.0,
		fitClasses       = { "Warrior" },
		fitTraits        = { "Brave" },
		fitPersonalities = {},
	},

	-- ── Earn 10,000 Gold ──────────────────────────────────────────────────────
	-- Greedy trait drives the accumulation goal.
	-- (Spender wealth also fits per GDD §16, but wealth is not a weight axis.)
	{
		key          = "EarnGold",
		type         = "EarnGold",
		target       = 10000,
		flavorActive = "amassing a personal fortune",
		flavorDone   = "earned 10,000 gold",
		baseWeight   = 1.0,
		fitClasses       = {},
		fitTraits        = { "Greedy" },
		fitPersonalities = {},
	},

	-- ── Own an Epic Weapon ────────────────────────────────────────────────────
	-- Weapon-focused classes aspire to top-tier gear.
	{
		key          = "EquipRarity:Epic",
		type         = "OwnRarityWeapon",
		target       = 1,
		flavorActive = "seeking an Epic piece of gear",
		flavorDone   = "acquired an Epic piece of gear",
		baseWeight   = 1.0,
		fitClasses       = { "Warrior", "Archer" },
		fitTraits        = {},
		fitPersonalities = {},
	},

	-- ── Clear the Sunken Vault ────────────────────────────────────────────────
	-- Explorers are drawn to the most storied dungeon on the map.
	{
		key          = "DungeonCleared:Vault",
		type         = "ClearDungeon",
		target       = 1,
		flavorActive = "dreaming of clearing the Sunken Vault",
		flavorDone   = "cleared the Sunken Vault",
		baseWeight   = 1.0,
		fitClasses       = {},
		fitTraits        = {},
		fitPersonalities = { "Explorer" },
	},

	-- ── Survivor ──────────────────────────────────────────────────────────────
	-- Cautious heroes measure themselves by avoiding defeat.
	-- Progress resets to 0 on any defeat (GoalService.on("HeroDefeated")).
	{
		key          = "HuntsWithoutDefeat",
		type         = "HuntsWithoutDefeat",
		target       = 50,
		flavorActive = "surviving without defeat",
		flavorDone   = "completed 50 hunts without a single defeat",
		baseWeight   = 1.0,
		fitClasses       = {},
		fitTraits        = {},
		fitPersonalities = { "Cautious" },
	},
}

return templates
