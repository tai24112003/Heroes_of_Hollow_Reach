# EquipmentAI — Scoring, Buying & Economy

> The most important system in the game. Fully server-authoritative; weights read from Config.

---

## Equipment Score (Condition-Scaled)

Score scales by item condition. Without this, a 0%-condition weapon would score the same as a pristine one and repairs would be pointless. Shop items are always pristine (condition 1.0); equipped items use their current condition.

```lua
local W = Config.EQUIP_WEIGHTS  -- {atk=1.0,def=0.8,crit=1.5,hp=0.1}

function EquipmentAI.rawScore(itemId)
    local s = Items[itemId].stats
    return (s.atk or 0)*W.atk + (s.def or 0)*W.def
         + (s.crit or 0)*W.crit + (s.hp or 0)*W.hp
end

function EquipmentAI.score(itemId, condition)
    condition = condition or 1.0
    return EquipmentAI.rawScore(itemId) * condition
end

function EquipmentAI.scoreInstance(inst)
    return inst and EquipmentAI.score(inst.itemId, inst.condition) or 0
end
```

---

## The Buy Decision (Value Gate + Wealth)

Two v3.0 additions: the Value Ratio rejects rip-off prices, and the WealthModifier varies spending by hero.

```lua
function EquipmentAI.wantsToBuy(hero, item)
    if item.slot == "consumable" then
        return EquipmentAI.wantsConsumable(hero, item) end

    -- (1) VALUE GATE first — anti-exploit
    local valueRatio = EquipmentAI.rawScore(item.id) / item.price
    if valueRatio < Config.MIN_VALUE_RATIO then
        return false   -- "No thanks." overpriced
    end

    -- compare pristine shop item vs the hero's WORN equipped item
    local equipped = hero.equipment[item.slot]
    local upgrade  = EquipmentAI.rawScore(item.id)
        - EquipmentAI.scoreInstance(equipped)
    if upgrade <= 0 then return false end

    local need = upgrade
        * personalityMod(hero, item.slot)
        * moodMod(hero.mood)
        * traitMod(hero, item)
        * wealthMod(hero.wealth)
        * (1 + hero.fame * Config.FAME_BUY_K)

    return need > Config.BUY_THRESHOLD
       and hero.gold >= item.price
end

function EquipmentAI.wealthMod(w)
    return ({Frugal=0.8, Normal=1.0, Spender=1.2})[w] or 1.0
end
```

---

## Transaction Flow (Server-Authoritative)

1. HeroService (Shopping) asks EconomyService for the shop's stock.
2. `EquipmentAI.wantsToBuy(hero, item)` decides server-side — value gate, then need.
3. On a buy: re-validate gold + stock, decrement stock, move gold hero → player, create an ItemInstance (condition 1.0), equip it.
4. Fire `ItemSold` (income UI, demand analytics, Fame visitors, small mood bump).

### Anti-Exploit Posture

Never send gold, prices, stock, or buy authority to the client — it only displays server values. The Value Ratio closes the "absurd price" exploit at the simulation level. Validate every remote arg; rate-limit player price/craft changes.

---

## Related Documents

- **Required Reading Before Editing:** [05_CombatService](05_CombatService.md), [03_DataModel](03_DataModel.md)
- **Frequently Used Together:** [04_HeroService](04_HeroService.md), [13_ConfigSystem](13_ConfigSystem.md)
- **Never Edit Without Reading:** [05_CombatService](05_CombatService.md), [13_ConfigSystem](13_ConfigSystem.md)
