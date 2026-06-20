--!strict
-- PartyService: party formation, dungeon room AI, and reward distribution (TDD §8, GDD §14)

local PartyService = {}

-- Attempts to form a party for a dungeon from eligible heroes.
function PartyService.tryForm(dungeonId: string): any
	return nil
end

-- Creates and registers a new party from a member list.
function PartyService.create(members: { any }, dungeonId: string): any
	return {}
end

-- Returns a party by id.
function PartyService.get(partyId: string): any
	return nil
end

-- Advances one dungeon room: resolves combat per member and checks group retreat.
function PartyService.tickRoom(party: any, dt: number)
end

-- Completes a dungeon: distributes gold/xp/fame/loot per explicit split rules (TDD §8.3).
function PartyService.complete(party: any)
end

-- Disbands a party and releases all members back to the solo hero loop.
-- Also called by the stuck-hero failsafe to avoid trapping members (TDD §4.3).
function PartyService.disband(party: any)
end

-- Retreats the whole party toward town.
function PartyService.retreat(party: any)
end

-- Returns the combined HP ratio of all living party members.
function PartyService.hpRatio(party: any): number
	return 1.0
end

return PartyService
