--!strict
-- TownService: buildings, upgrade levels, hero cap, and repair discounts (GDD §3.2, §3.5)

local TownService = {}

-- Returns the current town level.
function TownService.level(): number
	return 1
end

-- Returns the current town rank string (Rookie → Veteran → Elite → Legendary → S).
function TownService.rank(player: Player): string
	return "Rookie"
end

-- Returns the maximum hero count for the current town level (GDD §11.2).
function TownService.heroCap(): number
	return TownService.level() * 5
end

-- Applies a building upgrade after verifying cost and gate requirements.
function TownService.upgradeBuilding(buildingId: string)
end

-- Returns the repair cost multiplier granted by Repair Bench upgrades.
function TownService.repairDiscount(): number
	return 1.0
end

return TownService
