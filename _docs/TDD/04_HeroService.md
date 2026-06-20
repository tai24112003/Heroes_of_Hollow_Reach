# HeroService — Lifecycle, FSM, Spawning & Zone AI

HeroService owns the hero lifecycle: state machine transitions, the master simulation tick, spawning, and zone selection.

---

## Hero AI State Machine

| State | Enters When | Exits To |
|---|---|---|
| Resting | In town, HP below threshold | Shopping / Idle when recovered |
| Shopping | Has gold + a positive Need Score | Travelling after purchases |
| Travelling | Chose top Zone Score | Hunting on arrival |
| Hunting | In a zone | Retreating / Hospitalized / home |
| Retreating | HP critical | Resting (auto-repairs gear) |
| Hospitalized | HP = 0 in combat | Resting after recovery time |

`decideNext(hero)` on leaving Resting runs the Zone Score to pick a destination, after a Shopping pass.

---

## State Transition

All state changes go through one function that stamps the timer:

```lua
function HeroService.transition(hero, newState)
    hero.state = newState
    hero.stateData.stateStartTime = os.clock()
end
```

---

## Stuck-Prevention Failsafe

In a 3D world a hero can snag on terrain, fall off the map, or fail pathfinding and sit in a state forever. A per-state watchdog guarantees recovery.

```lua
local MAX_TIME = Config.STATE_TIMEOUTS  -- seconds, per state
-- e.g. { Travelling=120, Hunting=900, Retreating=120, Shopping=60 }
-- NOTE: Hospitalized is deliberately NOT listed.

function HeroService.checkStuck(hero)
    -- Hospitalized is excluded: its recovery scales with zone tier
    -- and could exceed a static timeout.
    if hero.state == "Hospitalized" then return end

    local cap = MAX_TIME[hero.state]
    if not cap then return end
    if os.clock() - hero.stateData.stateStartTime > cap then
        warn(("[failsafe] %s stuck in %s; recovering")
            :format(hero.id, hero.state))

        -- If stuck hero is in a party, disband FIRST
        -- so members aren't trapped in a dungeon room.
        local pid = hero.stateData.partyId
        if pid then
            local party = PartyService.get(pid)
            if party then PartyService.disband(party) end
        end

        HeroService.returnToTown(hero)
        hero.stats.hp = math.max(hero.stats.hp, 1)
        HeroService.transition(hero, "Resting")
    end
end
```

### Failsafe Rules

- Every state change goes through `transition()`, so the timer can never be forgotten.
- Timeouts are generous (a real hunt is far shorter than 15 min) — only catches genuine stalls.
- **Hospitalized excluded entirely** — its recovery scales with zone tier; a static timeout could wrongly evict a hero still healing.
- **Party-safe** — stuck leader's party is disbanded before teleport, releasing every member.
- `returnToTown()` also re-anchors a hero that fell out of the world.

---

## Master Tick (Scheduler)

```lua
local accumulator, STEP, bucket = 0, 1/6, 1
RunService.Heartbeat:Connect(function(dt)
    accumulator += dt
    while accumulator >= STEP do
        accumulator -= STEP
        for _, hero in HeroService.getBucket(bucket) do
            HeroService.tick(hero, STEP)
            HeroService.checkStuck(hero)
        end
        bucket = (bucket % NUM_BUCKETS) + 1
    end
end)
```

---

## Hero Capacity

```lua
HeroCap = TownLevel * HERO_CAP_PER_LEVEL   -- default 5
```

---

## SpawnerService

```lua
function SpawnerService.tryArrival()
    if HeroService.count() >= TownService.heroCap() then return end
    local chance = Config.ARRIVAL_BASE
        + FameService.townFame() * Config.ARRIVAL_FAME_K
    if math.random() < chance then
        local hero = HeroService.generate({
            class   = pickClass(Config.MVP_CLASSES),
            wealth  = rollWealth(),
            quality = qualityFromFame(FameService.townFame()),
        })
        GoalService.assignInitial(hero)
        HeroService.add(hero)
        EventBus:fire("HeroArrived", hero)
    end
end
```

---

## Zone Selection Algorithm

Implements GDD Zone Selection AI. A level-1 and a level-20 hero now behave differently because Confidence and DangerPenalty depend on the hero's power.

```lua
function HeroService.chooseZone(hero)
    local best, bestScore = nil, -math.huge
    for _, zone in Zones.unlockedFor(hero) do
        local conf = math.clamp(
            heroPower(hero) / math.max(1, zone.power), 0, 2)
        local danger = zone.power * Config.DEATH_AVERSION
                     * (isCautious(hero) and 1.5 or 1.0)
        local score = zone.rewardValue
            * personalityZoneBias(hero, zone)
            * moodFactor(hero.mood)
            * conf
            - danger
        if greedy(hero) then score *= 1.3 end
        if score > bestScore then
            best, bestScore = zone, score
        end
    end
    return best
end
```

`heroPower()` rolls up level, stats, and gear scores; `zone.power` and `zone.rewardValue` come from `Data/Zones.lua`.

---

## Related Documents

- **Required Reading Before Editing:** [03_DataModel](03_DataModel.md), [02_EventBus](02_EventBus.md)
- **Frequently Used Together:** [05_CombatService](05_CombatService.md), [06_EquipmentAI](06_EquipmentAI.md)
- **Never Edit Without Reading:** [03_DataModel](03_DataModel.md), [13_ConfigSystem](13_ConfigSystem.md)
