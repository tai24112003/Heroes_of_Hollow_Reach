# ADR-011: Per-Player Town Isolation

## Status

**Accepted**

---

## Context

Roblox servers host multiple players simultaneously. The game is a single-player tycoon where "the player does not control a hero — they run the town." All architecture documents (HeroService, SimulationService, EconomyService) were originally written assuming a single hero table and a single town — no multiplayer isolation was specified. If two players joined the same server, their heroes, economy, and buildings would collide in shared tables. The Architecture Risk Assessment flagged this as RISK-C1 (Critical): "the most expensive architectural change possible" if discovered late.

---

## Decision

Each player's town is a fully isolated simulation instance. Player A's heroes, economy, buildings, and state are invisible to and cannot interact with Player B's.

Implementation:
- All service-level mutable state is keyed by `Player` (or `playerId`).
- SimulationService runs one tick loop that iterates all active players, processing each player's hero bucket independently.
- StateReplicator sends hero data only to the owning player.
- No cross-player hero interaction exists in any milestone.

```lua
-- All hero storage is per-player
local _heroes: { [Player]: { [string]: Hero } } = {}

-- SimulationService iterates per-player
for player, heroes in _heroes do
    for _, hero in getBucket(player, bucket) do
        HeroService.tick(hero, STEP)
    end
end
```

Rule SVC-03 enforces this: "All service-level mutable state must be keyed by Player. No global mutable state shared across players."

---

## Alternatives Considered

### 1. Shared World (All Players See All Heroes)

All players share one town, one hero roster, and one economy.

**Rejected because:** The game design is a single-player tycoon, not a multiplayer sandbox. Shared heroes would create conflicts: whose shop does Hero A buy from? Who gets the gold? Shared economy would allow one player's pricing decisions to affect another player's income. This fundamentally contradicts the game vision.

### 2. Separate Roblox Places Per Player (Teleport Service)

Each player gets teleported to their own private server.

**Rejected because:** Private servers add startup latency (5–15 seconds per teleport), consume more Roblox hosting resources, and prevent any future social features (visiting other towns, leaderboards, co-op). The per-player isolation model achieves the same gameplay isolation without the infrastructure overhead.

### 3. Instance-Based Isolation (Separate Workspace Folders)

Create a separate Workspace folder per player for their town, using Roblox's Instance hierarchy for isolation.

**Rejected because:** The game's simulation is data-driven, not Instance-driven (ARCH-03). Hero behavior runs on plain tables, not on Models. Instance-based isolation would couple gameplay to the visual layer, violating the architectural principle that the town avatar is a disposable rendering concern. Data-level isolation (per-player tables) is correct.

---

## Consequences

**Advantages:**
- One player's bugs, exploits, or state corruption cannot affect another player.
- Server resources scale linearly: N players × ~30 heroes × tick cost.
- StateReplicator naturally scopes to the owning player — no need to filter.
- Clean lifecycle: PlayerAdded → init per-player state; PlayerRemoving → save + cleanup.

**Trade-offs:**
- Every service function takes a `player: Player` parameter, even though the game feels single-player.
- Server CPU scales with player count × hero count. At 20 players × 30 heroes = 600 hero ticks per cycle.
- No emergent multiplayer interactions (heroes from different players can't meet).

**Limitations:**
- Cross-player features (visiting towns, trading, leaderboards) require extension points not currently designed.
- Maximum concurrent players is limited by server CPU budget, not network bandwidth.

**Future risks:**
- If co-op or social features are added later, the isolation model must be carefully extended — not abandoned.
- At 50+ concurrent players, the tick loop may exceed frame budget. Adaptive tick-rate scaling is not yet designed.

---

## Impact

**Affected services:** All 17 services must key state by Player. SVC-03 enforces this.

**Affected data:** Every mutable data structure has `{ [Player]: ... }` as its outer container.

**Affected APIs:** Every public API function takes `player: Player` as its first argument.

**Affected documentation:** `_docs/Standards/ArchitectureRules.md` — ARCH-10, SVC-03. All API contracts include player parameter.

**Affected milestones:** All milestones. This is a foundational architectural decision that affects every line of gameplay code.

---

## Future Reconsideration

Revisit if:
- The game adds co-op features (visiting towns, trading heroes, shared dungeons) — needs a cross-player communication layer.
- Server player count target changes — may need sharding or per-player private servers.
- Roblox introduces native per-player simulation isolation.

---

## References

- `_docs/Standards/ArchitectureRules.md` — ARCH-10, SVC-03
- `_docs/Audit/ArchitectureRiskAssessment.md` — RISK-C1 (Critical — triggered this decision)
- `_docs/Architecture/SimulationLoop.md` — Per-player tick iteration
- `_docs/API/StateReplicator.md` — Per-player dirty sets and flush
