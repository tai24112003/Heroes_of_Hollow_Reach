# ADR-006: 6-State Hero Finite State Machine

## Status

**Accepted**

---

## Context

Heroes are autonomous agents with complex behavior: they rest, shop for gear, travel to zones, fight monsters, retreat when hurt, and recover in hospital. This behavior must be deterministic, debuggable, resumable after a server restart, and cheap to persist. The project needs a behavioral model that makes every hero's current activity unambiguous, ensures valid transitions, and supports stuck detection.

---

## Decision

Model hero behavior as a 6-state Finite State Machine (FSM) with a validated transition table. Each hero has exactly one state at all times. State transitions are gated by HeroService.transition() — the only function allowed to change hero.state (OWN-01).

**States:**
| State | Description | Next States |
|---|---|---|
| Resting | In town, recovering HP | Shopping, Travelling |
| Shopping | Evaluating shop stock via EquipmentAI | Travelling |
| Travelling | Moving toward chosen zone | Hunting |
| Hunting | In combat with zone monsters | Retreating, Hospitalized |
| Retreating | Returning to town at low HP | Resting |
| Hospitalized | Recovering from defeat; timed | Resting |

**Decision logic:**
- Zone selection uses ZoneScore formula: `RewardValue × PersonalityBias × MoodFactor × Confidence − DangerPenalty`
- Equipment purchasing uses EquipScore + ValueRatio gate
- Retreat triggers at configurable HP threshold
- Hospital duration scales with zone tier
- Stuck detection: if a hero stays in one state beyond `STUCK_TIMEOUT_S`, force-transition to Resting

**State data contract:** Each state stores relevant context in `hero.stateData`:
- All states: `stateStartTime` (always present)
- Hunting: `zoneId`, `targetMonsterId`
- Hospitalized: `hospitalEndTime`
- Shopping: `shoppingList`
- Party states: `partyId`

---

## Alternatives Considered

### 1. Behavior Tree

Use a hierarchical behavior tree with selectors, sequences, and decorators.

**Rejected because:** Behavior trees are powerful for complex AI with branching conditions and priorities, but they're overkill for a 6-state loop. The hero lifecycle is fundamentally linear (rest → shop → travel → hunt → retreat/hospital → rest). A behavior tree adds runtime overhead (tree traversal per tick), debugging complexity (which node is active?), and serialization difficulty (saving tree state for DataStore). The FSM is simpler, cheaper, and directly serializable (save the state name + stateData).

### 2. GOAP (Goal-Oriented Action Planning)

Heroes plan sequences of actions to achieve goals, re-planning when conditions change.

**Rejected because:** GOAP is designed for agents with multiple competing goals and many possible actions. This game's heroes have exactly one goal at a time (their assigned Goal) and a fixed behavioral loop. GOAP's planning step is expensive (search space grows exponentially with action count) and unnecessary when the action sequence is predetermined. The ZoneScore algorithm already captures the "goal-directed" aspect without full planning.

### 3. Coroutine-Based State (Each Hero Runs a Script)

Each hero runs a coroutine that `yield`s between states:

```lua
while alive do
    rest(); shop(); travel(); hunt()
end
```

**Rejected because:** Coroutine state is not serializable — if the server restarts, the hero's position in the coroutine is lost. DataStore persistence requires knowing the hero's current state as a string ("Hunting") and its data (zoneId, HP), not the program counter of a coroutine. Additionally, coroutines make stuck detection harder — a hung coroutine doesn't report its state.

---

## Consequences

**Advantages:**
- Hero state is always a single string — trivially serializable, debuggable, and greppable.
- Transition validation catches invalid state changes (e.g., Hospitalized → Shopping is rejected).
- Stuck detection is simple: compare `stateStartTime` against timeout.
- ZoneScore runs once per departure, not per tick — efficient.
- State is resumable after server restart: load state + stateData, pick up where left off.

**Trade-offs:**
- The FSM is rigid — adding a 7th state (e.g., "Socializing") requires updating the transition table, stuck detection, StateReplicator serialization, and client rendering.
- Heroes can only be in one state at a time. A hero can't "shop while resting" — they must transition explicitly.

**Limitations:**
- The FSM doesn't model sub-states within a state (e.g., "Hunting and winning" vs. "Hunting and losing"). This is handled by HeroService.tick() logic within the Hunting state.
- Party/dungeon behavior requires special handling — party members may be in "Hunting" state but processed by PartyService.tickRoom() instead of normal combat.

**Future risks:**
- If heroes need simultaneous activities (crafting while resting, socializing while shopping), the single-state model breaks down.

---

## Impact

**Affected services:** HeroService (FSM owner), CombatService (Hunting → Retreating/Hospitalized triggers), EquipmentAI (Shopping evaluation), all depth services (read hero state).

**Affected data:** `hero.state` (HeroState enum), `hero.stateData` (HeroStateData).

**Affected APIs:** `HeroService.transition()`, `HeroService.tick()`, `HeroService.checkStuck()`, `HeroService.chooseZone()`.

**Affected documentation:** `_docs/Architecture/GameplayFlow.md`, `_docs/Architecture/SimulationLoop.md`, `_docs/Data/Hero.md`, `_docs/Data/Enums.md` (HeroState enum).

**Affected milestones:** M2 (F-09 HeroService — FSM is the core deliverable).

---

## Future Reconsideration

Revisit if:
- Heroes need more than 8 states (complexity threshold for a flat FSM).
- Concurrent activities are required (consider Hierarchical FSM or parallel state regions).
- Hero behavior needs dynamic replanning based on changing conditions (consider utility-based AI).

---

## References

- `_docs/Architecture/GameplayFlow.md` — Complete Hero Lifecycle statechart
- `_docs/Architecture/SimulationLoop.md` — HeroService.tick() flow
- `_docs/Data/Hero.md` — HeroStateData sub-structure
- `_docs/Data/Enums.md` — HeroState enum (6 values)
- `_docs/API/HeroService.md` — transition(), tick(), chooseZone(), checkStuck()
- `_docs/Engineering/CodeGenerationGuide.md` — F-09 implementation notes
