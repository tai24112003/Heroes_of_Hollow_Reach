--!strict
-- EventBus — Layer 6 Infrastructure | Init Phase 2
-- In-memory synchronous publish/subscribe event bus for server-side events.
-- ADR-004: producers fire events; subscribers react; producers never know who listens.
-- EVT-06: every subscriber runs inside pcall — one failure never stops others.
-- EVT-07: chain depth is capped at 2; a subscriber's subscriber may not fire further events.

export type Connection = {
	Disconnect: (self: Connection) -> (),
}

type Callback = (payload: table) -> ()

type ListenerEntry = {
	id: number,
	callback: Callback,
}

local EventBus = {}

-- eventName → ordered array of registered listener entries
local _listeners: { [string]: { ListenerEntry } } = {}

-- Monotonically increasing connection counter; never reused
local _nextId: number = 0

-- Current dispatch nesting depth; enforces EVT-07
local _depth: number = 0

-- Internal: iterate all listeners for eventName with per-subscriber pcall isolation.
function EventBus:_dispatch(eventName: string, payload: table): ()
	local list = _listeners[eventName]
	if not list then
		return
	end
	for _, entry in list do
		local ok, err = pcall(entry.callback, payload)
		if not ok then
			warn(("[EventBus] Subscriber error on '%s': %s"):format(eventName, tostring(err)))
		end
	end
end

-- Fire an event to all registered subscribers.
-- Warns if no listeners are registered for eventName (possible wiring bug).
-- Drops the fire and warns if chain depth would exceed 2 (EVT-07).
function EventBus:fire(eventName: string, payload: table): ()
	if _depth >= 2 then
		warn(("[EventBus] Chain depth limit reached — dropping '%s' at depth %d"):format(eventName, _depth))
		return
	end
	local list = _listeners[eventName]
	if not list or #list == 0 then
		warn(("[EventBus] No listeners for '%s' — possible wiring bug"):format(eventName))
		return
	end
	_depth += 1
	self:_dispatch(eventName, payload)
	_depth -= 1
end

-- Subscribe to an event.
-- Returns a Connection whose :Disconnect() removes this subscription.
-- Subscribers execute in registration order.
function EventBus:on(eventName: string, callback: (payload: table) -> ()): Connection
	if not _listeners[eventName] then
		_listeners[eventName] = {}
	end

	_nextId += 1
	local capturedId = _nextId
	local capturedEvent = eventName

	local entry: ListenerEntry = { id = capturedId, callback = callback }
	table.insert(_listeners[eventName], entry)

	local connection: Connection = {
		Disconnect = function(_self: Connection): ()
			local list = _listeners[capturedEvent]
			if not list then
				return
			end
			for i, e in list do
				if e.id == capturedId then
					table.remove(list, i)
					return
				end
			end
		end,
	}

	return connection
end

-- Unsubscribe from an event. Equivalent to connection:Disconnect().
function EventBus:off(connection: Connection): ()
	connection:Disconnect()
end

return EventBus
