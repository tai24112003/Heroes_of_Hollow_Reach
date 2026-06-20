# Network Architecture & Client/Server Boundary

- Server holds authoritative state; clients receive only what they display (their own town).
- Push deltas, not full state — and batch them.
- Hero positions/animations interpolated client-side from sparse server hints.

---

## State Replicator (Batched, Not Per-Event)

Firing a RemoteEvent on every HP tick or state change doesn't scale: ~30 heroes hunting can emit hundreds of messages/second and blow past Roblox's ~50 KB/s per-client budget, causing ping spikes. A replicator buffers changes and flushes at a fixed rate.

### Implementation

Gameplay systems never call RemoteEvents directly for hero visuals. They mark a hero dirty; the StateReplicator coalesces all dirty heroes and sends one batched update per flush tick (5–10 Hz).

```lua
-- StateReplicator.lua (server)
local dirty = {}
function StateReplicator.mark(heroId) dirty[heroId] = true end

-- Gameplay code marks dirty, never fires remotes:
--   StateReplicator.mark(hero.id)

local FLUSH_HZ = Config.REPLICATE_HZ      -- e.g. 8
task.spawn(function()
    while true do
        task.wait(1 / FLUSH_HZ)
        local batch = {}
        for id in dirty do
            local h = HeroService.get(id)
            batch[#batch+1] = {
                id = id, hp = h.stats.hp, state = h.state,
                x = h.pos.X, z = h.pos.Z,
            }
        end
        table.clear(dirty)
        if #batch > 0 then
            HeroBatchUpdate:FireClient(player, batch)
        end
    end
end)
```

### Why This Matters

- One batched event per flush replaces hundreds of per-change events.
- Position is coarse (client interpolates between batches).
- Only changed heroes are included; only UI-relevant fields are sent.
- REPLICATE_HZ is a tunable — lower under load, raise for smoother motion.

---

## Remote Surface

| Remote | Dir | Payload / Purpose |
|---|---|---|
| SetItemPrice | C→S | {itemId, price} — validated & rate-limited |
| QueueCraft | C→S | {workshopId, recipeId} — server checks materials |
| UpgradeBuilding | C→S | {buildingId} — server checks cost/gates |
| RecruitHero | C→S | pay gold; cap-checked |
| PinPartyLeader | C→S | {heroId} — soft hint to PartyService |
| DoPrestige | C→S | {keptHeroId?} — server verifies Rank-S |
| HeroBatchUpdate | S→C | Batched hero hp/state/pos at REPLICATE_HZ |
| EventLogEntry | S→C | New typed story line for the feed |
| EconomyUpdate | S→C | Gold, sales, demand, fair-price bands |

### Security Checklist (Every Remote)

- Type/bounds-check every argument server-side.
- Verify ownership.
- Rate-limit per player.
- Never accept client-authored gold, stats, prices, loot, fame, or prestige eligibility.

---

## Related Documents

- **Required Reading Before Editing:** [01_ProjectArchitecture](01_ProjectArchitecture.md)
- **Frequently Used Together:** [04_HeroService](04_HeroService.md), [14_Performance](14_Performance.md)
- **Never Edit Without Reading:** [01_ProjectArchitecture](01_ProjectArchitecture.md)
