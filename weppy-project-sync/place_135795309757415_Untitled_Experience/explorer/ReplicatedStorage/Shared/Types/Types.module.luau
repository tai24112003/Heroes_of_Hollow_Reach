--!strict
--------------------------------------------------------------------------------
-- Shared/Types  — runtime type definitions for Heroes of Hollow Reach
-- Every server service and data module imports this file.
-- Sections mirror TDD §4.1 (Hero / ItemInstance), §8.1 (Party),
-- §9.3 (LogEntry), §9.5 (Goal), and GDD §13 (RelData).
--------------------------------------------------------------------------------


-- ── Item ─────────────────────────────────────────────────────────────────────

--- An equipped item instance; distinct from the static template in Data/Items.
--- Carries per-hero condition so durability is tracked per-slot, not per-template.
export type ItemInstance = {
	itemId:    string,
	condition: number,
}


-- ── Hero sub-tables ───────────────────────────────────────────────────────────

export type HeroStats = {
	hp:    number,
	maxHp: number,
	atk:   number,
	def:   number,
	spd:   number,
	crit:  number,
}

export type HeroEquipment = {
	weapon:    ItemInstance?,
	armor:     ItemInstance?,
	accessory: ItemInstance?,
}

--- Per-state context carried on every hero.
export type StateData = {
	stateStartTime: number,
	zoneId:         string?,
	partyId:        string?,
	recover:        number?,
	targetShopItem: string?,
}


-- ── Goal ─────────────────────────────────────────────────────────────────────

--- A live goal on a hero; progress increments from event-bus calls in GoalService.
--- key doubles as the routing token GoalService.progress() matches against.
--- flavorActive is shown while in-progress; flavorDone is used in the completion log entry.
--- (TDD §9.5, GDD §16, DESIGN_3)
export type Goal = {
	key:          string,   -- e.g. "KillType:Wolf" | "EarnGold" | "ReachedLegendary"
	type:         string,   -- "KillType" | "EarnGold" | "ReachRank" | "OwnRarityWeapon" | "ClearDungeon"
	target:       number,
	progress:     number,
	flavorActive: string,   -- "is hunting wolves"
	flavorDone:   string,   -- "slew her 100th wolf"
}


-- ── Relationship ─────────────────────────────────────────────────────────────

export type RelData = {
	type:     string,
	affinity: number,
}


-- ── Hero ─────────────────────────────────────────────────────────────────────

--- The authoritative server-side hero data table (TDD §4.1).
export type Hero = {
	id:          string,
	name:        string,
	class:       string,
	level:       number,
	xp:          number,

	stats:     HeroStats,
	skills:    { string },
	equipment: HeroEquipment,

	gold: number,

	traits:        { string },
	personality:   string,
	wealth:        string,
	mood:          number,
	fame:          number,
	goals:         { Goal },             -- 0–MAX_ACTIVE_GOALS live goals (GDD §16)
	relationships: { [string]: RelData },

	state:     string,
	stateData: StateData,

	isLegacy: boolean?,
}


-- ── Party ─────────────────────────────────────────────────────────────────────

export type Party = {
	id:        string,
	leaderId:  string,
	memberIds: { string },
	dungeonId: string,
	state:     string,
	room:      number,
}


-- ── Event Log ─────────────────────────────────────────────────────────────────

export type LogEntry = {
	category: string,   -- "Combat"|"Relationship"|"Economy"|"Town"|"Rare"|"Legendary"
	text:     string,
	t:        number,
	heroId:   string?,
}


--------------------------------------------------------------------------------
return {}
