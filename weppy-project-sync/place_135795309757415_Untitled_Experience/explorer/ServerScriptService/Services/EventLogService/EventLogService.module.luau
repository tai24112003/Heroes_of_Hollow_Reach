--!strict
-- EventLogService: typed emergent story feed (TDD §9.3, GDD §18.2)
-- Categories: Combat | Relationship | Economy | Town | Rare | Legendary

type LogEntry = {
	category: string,  -- one of the six categories above
	text: string,
	t: number,         -- os.time()
	heroId: string?,
}

local EventLogService = {}

-- Appends a typed entry to the capped event log and replicates it to the client.
function EventLogService.push(entry: LogEntry)
end

-- Returns recent entries, optionally filtered by category tab.
function EventLogService.get(category: string?): { LogEntry }
	return {}
end

return EventLogService
