# CombatService — Hunting, Combat & Durability

Hunting is stat-based math on the server — cheap (works offscreen), tunable, and exploit-free.

---

## Effective Stats (Condition-Aware)

Combat reads a hero's effective stats — base stats plus equipped-gear bonuses, with each gear bonus scaled by that item's condition. Worn gear both scores lower and fights worse.

```lua
function CombatService.effectiveStats(hero)
    local s = table.clone(hero.stats)   -- base stats
    for _, inst in hero.equipment do
        if inst then
            local b = Items[inst.itemId].stats
            s.atk  += (b.atk  or 0) * inst.condition
            s.def  += (b.def  or 0) * inst.condition
            s.crit += (b.crit or 0) * inst.condition
        end
    end
    return s
end
```

---

## Combat Resolution Step

```lua
function CombatService.resolveStep(hero, dt)
    local zone = Zones[hero.stateData.zoneId]
    local mob  = zone:rollMonster()
    local es   = CombatService.effectiveStats(hero)
    local dmgOut = damage(es, mob.def) * skillMod(hero)
    mob.hp -= dmgOut
    if mob.hp <= 0 then
        grantXP(hero, mob.xp)
        hero.gold += rng(mob.goldMin, mob.goldMax)
        rollLoot(hero, mob, luckOf(hero))
        EventBus:fire("HeroKilledMonster", hero, mob)
    else
        hero.stats.hp -= damage(mob, es.def)
        if hero.stats.hp <= 0 then
            CombatService.hospitalize(hero, zone)
        end
    end
end
```

---

## Zones, Dungeons & Bosses

| Content | Data Model | Resolution |
|---|---|---|
| Hunting zone | Monster table, power, reward | Continuous step resolution |
| Dungeon | Ordered rooms + boss; entry reqs | Party sequential rooms (see [07_PartyService](07_PartyService.md)) |
| Raid boss | High HP, phases; needs a party | Multi-hero contribution |

---

## Hospitalize (Replaces Death)

```lua
function CombatService.hospitalize(hero, zone)
    hero.stats.hp = 0; hero.state = "Hospitalized"
    hero.stateData.recover = Config.RECOVER_BASE * zone.tier
    Mood.apply(hero, Config.MOOD_HOSPITALIZED)        -- -12
    EventBus:fire("HeroDefeated", hero, { zone = zone })
end
```

---

## Durability & Repair (Gold Sink)

Implements GDD Equipment Durability Option B (maintenance fee). Gear wears per hunt; the hero auto-pays a repair fee on return.

### Apply Wear (end of hunt session)

```lua
function CombatService.applyWear(hero)
    for slot, inst in hero.equipment do
        if inst then
            inst.condition = math.max(0,
                inst.condition - Config.WEAR_PER_HUNT)  -- 0.01
        end
    end
end
```

### Auto Repair (hero reaches town)

```lua
function EconomyService.autoRepair(hero)
    local fee = 0
    for slot, inst in hero.equipment do
        if inst and inst.condition < 1 then
            local v = Items[inst.itemId].baseValue
            fee += v * (1 - inst.condition)
            inst.condition = 1
        end
    end
    fee = fee * TownService.repairDiscount()
    fee = fee * EconomyService.legacyRepairRelief(hero)
    hero.gold -= math.min(fee, hero.gold)
    PlayerEconomy.addIncome(fee)
end
```

### Legacy Repair Relief

Hall-of-Legends heroes pay town-scaled repair fees so endgame gear can't bankrupt a reset town.

```lua
function EconomyService.legacyRepairRelief(hero)
    if not hero.isLegacy then return 1.0 end
    local f = TownService.level() / Config.LEGACY_REPAIR_FULL_LEVEL
    return math.clamp(f, Config.LEGACY_REPAIR_MIN, 1.0)
end
```

If the hero can't fully pay, condition stays below 1 and effective stats are scaled by condition — a natural soft cap on over-gearing.

---

## Related Documents

- **Required Reading Before Editing:** [04_HeroService](04_HeroService.md), [03_DataModel](03_DataModel.md)
- **Frequently Used Together:** [06_EquipmentAI](06_EquipmentAI.md), [07_PartyService](07_PartyService.md)
- **Never Edit Without Reading:** [03_DataModel](03_DataModel.md), [13_ConfigSystem](13_ConfigSystem.md)
