--!strict
-- RelationshipService: Friend/Rival bonds and mood effects (TDD §9.1–9.2, GDD §13)
-- MVP ships Friend and Rival only; Lovers/Family are deferred.

local RelationshipService = {}

-- Slow social tick: adjusts affinities and promotes/demotes Friend ↔ Rival bonds.
function RelationshipService.socialTick()
end

-- Records a shared activity between two heroes, raising their affinity.
function RelationshipService.recordSharedActivity(heroA: any, heroB: any)
end

-- Returns the current relationship type between two heroes, or nil if none.
function RelationshipService.getRelationship(heroA: any, heroB: any): string?
	return nil
end

return RelationshipService
