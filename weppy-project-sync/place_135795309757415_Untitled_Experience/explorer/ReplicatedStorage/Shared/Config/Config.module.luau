--!strict
--------------------------------------------------------------------------------
-- Shared/Config  — ALL tunable constants for Heroes of Hollow Reach
--------------------------------------------------------------------------------

local Config = {}


-- ── Equipment AI ─────────────────────────────────────────────────────────────

Config.EQUIP_WEIGHTS    = { atk = 1.0, def = 0.8, crit = 1.5, hp = 0.1 }
Config.BUY_THRESHOLD    = 3.0
Config.MIN_VALUE_RATIO  = 0.04


-- ── Wealth classes ───────────────────────────────────────────────────────────

Config.WEALTH_MODS = { Frugal = 0.8, Normal = 1.0, Spender = 1.2 }


-- ── Equipment Durability ─────────────────────────────────────────────────────

Config.WEAR_PER_HUNT = 0.01


-- ── Zone Selection AI ────────────────────────────────────────────────────────

Config.DEATH_AVERSION            = 0.5
Config.LV_W                      = 10
Config.HP_W                      = 0.1
Config.CONFIDENCE_CAP            = 2.0
Config.EXPLORER_NOVELTY          = 1.25
Config.AGGRESSIVE_ZONE_BIAS      = 1.2
Config.AGGRESSIVE_ZONE_THRESHOLD = 0.7


-- ── Combat / Retreat ─────────────────────────────────────────────────────────

Config.RETREAT_PCT_DEFAULT = 0.30
Config.RETREAT_PCT_BRAVE   = 0.15


-- ── Mood ─────────────────────────────────────────────────────────────────────

Config.MOOD_BASELINE      =  50
Config.MOOD_HOSPITALIZED  = -12
Config.MOOD_VICTORY       =   8
Config.MOOD_DEFEAT        =  -8
Config.MOOD_UPGRADE       =   5
Config.MOOD_FRIEND_BONUS  =   3
Config.MOOD_FRIEND_LOST   = -15
Config.MOOD_GOAL_REWARD   =  20  -- alias kept for cross-referencing; see GOAL_MOOD_REWARD


-- ── Hospital ─────────────────────────────────────────────────────────────────

Config.RECOVER_BASE = 60


-- ── Hero FSM Timers ───────────────────────────────────────────────────────────

Config.RESTING_HP_RATE      = 20
Config.TRAVEL_TIME          = 5
Config.RETREAT_TIME         = 3
Config.NO_ZONE_RETRY_INTERVAL = 30


-- ── Hero Spawning & Population ───────────────────────────────────────────────

Config.ARRIVAL_INTERVAL   = 600
Config.ARRIVAL_BASE       = 0.20
Config.ARRIVAL_FAME_K     = 0.0001
Config.HERO_CAP_PER_LEVEL = 5
Config.MVP_CLASSES        = { "Warrior", "Archer", "Mage" }


-- ── Fame ─────────────────────────────────────────────────────────────────────

Config.FAME_BUY_K           = 0.0002
Config.FAME_DISCOUNT_K      = 0.0005
Config.MIN_PRICE_MULTIPLIER = 0.5
Config.FAME_VISITOR_K       = 0.001
Config.FAME_QUEST_MIN       = 200
Config.DUNGEON_FAME         = 60
Config.FAME_BOSS_KILL       = 100
Config.FAME_RARE_DROP       =  25
Config.FAME_REACH_LEGENDARY = 250
Config.FAME_GOAL_COMPLETE   =  40


-- ── Goals ────────────────────────────────────────────────────────────────────
-- TDD §7.4, §9.5  /  GDD §16.2  /  DESIGN_3 §7

--- Fame awarded when a hero completes a goal (DESIGN_3 §4.1).
Config.GOAL_FAME_REWARD = 40

--- Mood bump on goal completion — "big, lasting bump" (DESIGN_3 §4.1).
Config.GOAL_MOOD_REWARD = 20

--- Maximum concurrent active goals per hero (MVP = 1, Stage 2 = 2).
Config.MAX_ACTIVE_GOALS = 1


-- ── Parties & Dungeons ───────────────────────────────────────────────────────

Config.PARTY_SIZE    = 3
Config.PARTY_RETREAT = 0.35


-- ── Prestige ─────────────────────────────────────────────────────────────────

Config.PRESTIGE_RANK               = "S"
Config.PRESTIGE_LEGENDARY_LEVEL    = 50
Config.PRESTIGE_MIN_LEGENDARY_HEROES = 1
Config.PRESTIGE_MIN_BOSSES_KILLED  = 1
Config.PRESTIGE_MIN_TOWN_FAME      = 500

-- LP formula constants
Config.FAME_LP_K        = 0.1
Config.LP_PER_LEGENDARY  = 50
Config.LP_PER_BOSS       = 30
Config.LP_PER_TIER       = 20

-- Legacy upgrade tree
Config.LEGACY_UPGRADES = {
	{ id = "founders_coffers",  name = "Founder's Coffers",  desc = "Start each run with bonus gold",               tier = 1, cost = 50,  maxLevel = 5, effectPerLevel = 500  },
	{ id = "veteran_network",   name = "Veteran Network",    desc = "Higher base recruit quality",                   tier = 1, cost = 50,  maxLevel = 5, effectPerLevel = 1    },
	{ id = "master_craft",      name = "Master Craft",       desc = "Faster crafting / cheaper recipes",             tier = 2, cost = 100, maxLevel = 3, effectPerLevel = 0.1  },
	{ id = "seasoned_heroes",   name = "Seasoned Heroes",    desc = "New heroes start a few levels higher",          tier = 2, cost = 100, maxLevel = 5, effectPerLevel = 2    },
	{ id = "hall_of_legends",   name = "Hall of Legends",    desc = "Keep ONE chosen hero across prestige",          tier = 3, cost = 200, maxLevel = 1, effectPerLevel = 1    },
	{ id = "renowned_town",     name = "Renowned Town",      desc = "Permanent Fame & visitor bonus",                tier = 3, cost = 150, maxLevel = 3, effectPerLevel = 50   },
	{ id = "eternal_legacy",    name = "Eternal Legacy",     desc = "Bonus LP from every future prestige",           tier = 3, cost = 200, maxLevel = 3, effectPerLevel = 0.1  },
}

-- Legacy bonus values
Config.FOUNDERS_GOLD_PER_LEVEL   = 500
Config.SEASONED_LEVEL_PER_UPGRADE = 2
Config.RENOWNED_FAME_PER_LEVEL   = 50
Config.ETERNAL_LEGACY_BONUS      = 0.1
Config.VETERAN_QUALITY_PER_LEVEL = 1
Config.MASTER_CRAFT_DISCOUNT     = 0.1


-- ── Networking ───────────────────────────────────────────────────────────────

Config.REPLICATE_HZ = 8


-- ── Stuck-prevention timeouts ────────────────────────────────────────────────

Config.STATE_TIMEOUTS = {
	Travelling = 120,
	Hunting    = 900,
	Retreating = 120,
	Shopping   =  60,
}


-- ── Legacy repair relief ─────────────────────────────────────────────────────

Config.LEGACY_REPAIR_FULL_LEVEL = 10
Config.LEGACY_REPAIR_MIN        = 0.1


--------------------------------------------------------------------------------
return Config
