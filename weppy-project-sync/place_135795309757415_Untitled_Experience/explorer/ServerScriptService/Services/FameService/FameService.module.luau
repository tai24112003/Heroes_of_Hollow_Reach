--!strict
-- Services/FameService
-- Hero fame tracking and active effects: shop discounts, visitor rate, quests.
-- Implements TDD §9.4, GDD §15.
-- Active effects are queried by EquipmentAI (shopDiscount) and SpawnerService (townFame).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared  = ReplicatedStorage:WaitForChild("Shared")
local Config  = require(Shared:WaitForChild("Config"))

local FameService = {}

-- Adds fame to a hero, clamped to 0..1000.
function FameService.add(hero: any, amount: number)
    hero.fame = math.clamp(hero.fame + amount, 0, 1000)
end

-- Shop discount multiplier for a famous hero (TDD §9.4 v3.2).
-- discount = 1 − fame × FAME_DISCOUNT_K, clamped to [MIN_PRICE_MULTIPLIER, 1].
-- The floor (MIN_PRICE_MULTIPLIER = 0.5) ensures items are never free:
-- a free price makes ValueRatio infinite and collapses the economy gate (TDD §9.4).
function FameService.shopDiscount(hero: any): number
    return math.clamp(
        1 - hero.fame * Config.FAME_DISCOUNT_K,
        Config.MIN_PRICE_MULTIPLIER,
        1
    )
end

-- Visitor rate bonus from total town fame (GDD §15.2).
function FameService.visitorRate(): number
    return FameService.townFame() * Config.FAME_VISITOR_K
end

-- Returns the sum of all heroes' fame currently tracked in town.
-- Stub: HeroService roster access wired in Stage 1.
function FameService.townFame(): number
    return 0
end

-- Returns true if the hero's fame unlocks special quests (GDD §15.3).
function FameService.unlocksQuestsFor(hero: any): boolean
    return hero.fame >= Config.FAME_QUEST_MIN
end

return FameService
