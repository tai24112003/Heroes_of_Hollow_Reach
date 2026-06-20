# Fame, Goals & Prestige Services

These three depth services are event-bus subscribers that build on the core loop. Each is lightweight and additive.

---

## FameService (Active Fame)

Fame now applies real effects, not just a number.

### Fame Sources

```lua
EventBus:on("BossKilled",      h -> FameService.add(h, 100))
EventBus:on("RareDropFound",   h -> FameService.add(h, 25))
EventBus:on("ReachedLegendary",h -> FameService.add(h, 250))
EventBus:on("GoalCompleted",   h -> FameService.add(h, 40))

function FameService.add(hero, amount)
    hero.fame = math.clamp(hero.fame + amount, 0, 1000)
end
```

### Active Effects

```lua
function FameService.shopDiscount(hero)
    -- Floor: MIN_PRICE_MULTIPLIER guarantees hero always pays something.
    -- Without it, fame 1000 could reach 0 (100% free), breaking
    -- Value Ratio and Need Score.
    return math.clamp(
        1 - hero.fame * Config.FAME_DISCOUNT_K,
        Config.MIN_PRICE_MULTIPLIER,   -- e.g. 0.5
        1)
end

function FameService.visitorRate()
    return base + FameService.townFame() * Config.FAME_VISITOR_K
end

function FameService.unlocksQuestsFor(hero)
    return hero.fame >= Config.FAME_QUEST_MIN
end
```

### Why the Floor Matters

The discount multiplies the price a hero pays. Without a floor, a high-fame hero could reach a 0x (free) price, which would make every Value Ratio infinite and let heroes take any item regardless of cost — collapsing the economy. MIN_PRICE_MULTIPLIER (0.5) caps the best discount at 50% off.

Visitors are lightweight transient buyers that briefly boost shop demand; quests are special commissions surfaced in the UI. Recruit quality reads `townFame()` in SpawnerService.

---

## GoalService

A pure event-bus subscriber; reuses events combat already fires, so it's cheap.

```lua
function GoalService.assignInitial(hero)
    hero.goals = { rollGoal(hero) }   -- weighted by class/traits
end

-- Progress hooks
EventBus:on("HeroKilledMonster", function(hero, mob)
    GoalService.progress(hero, "KillType:"..mob.species, 1)
end)
EventBus:on("GoldEarned", function(hero, amt)
    GoalService.progress(hero, "EarnGold", amt)
end)

function GoalService.progress(hero, key, amount)
    for _, g in hero.goals do
        if g.key == key then
            g.progress += amount
            if g.progress >= g.target then
                Mood.apply(hero, Config.GOAL_MOOD_REWARD)
                EventBus:fire("GoalCompleted", hero, g)
                replaceGoal(hero, g)   -- roll a fresh ambition
            end
        end
    end
end
```

---

## PrestigeService

The long-term endgame loop.

```lua
function PrestigeService.canPrestige(player)
    return TownService.rank(player) >= Config.PRESTIGE_RANK  -- "S"
end

function PrestigeService.prestige(player, keptHeroId?)
    local lp = PrestigeService.legacyPoints(player)
    Profile.legacyPoints += lp

    local kept = nil
    if keptHeroId then                  -- "Hall of Legends" upgrade
        kept = HeroService.snapshot(keptHeroId)
        kept.isLegacy = true            -- flags repair relief
    end

    DataService.softReset(player, { keep = kept })
    PrestigeService.applyLegacyBonuses(player)
end
```

Legacy bonuses (starting gold, recruit quality, craft speed, kept hero, permanent fame) are stored on the profile and applied on every fresh run. Always optional.

---

## Related Documents

- **Required Reading Before Editing:** [02_EventBus](02_EventBus.md), [04_HeroService](04_HeroService.md)
- **Frequently Used Together:** [05_CombatService](05_CombatService.md), [06_EquipmentAI](06_EquipmentAI.md), [09_EventLogService](09_EventLogService.md)
- **Never Edit Without Reading:** [02_EventBus](02_EventBus.md), [13_ConfigSystem](13_ConfigSystem.md)
