# PartyService — Party System & Dungeon Rewards

---

## Party Data & Formation

```lua
export type Party = {
    id, leaderId: string, memberIds: { string },
    dungeonId: string, state: string, room: number,
}

function PartyService.tryForm(dungeonId)
    local pool = HeroService.eligibleForDungeon(dungeonId)
    if #pool < Config.PARTY_SIZE then return nil end
    return PartyService.create(
        pickByRole(pool, Config.PARTY_SIZE), dungeonId)
end
```

---

## Party AI

```lua
function PartyService.tickRoom(party, dt)
    local room = Dungeons[party.dungeonId].rooms[party.room]
    for _, id in party.memberIds do
        CombatService.resolveAgainst(HeroService.get(id), room)
    end
    if PartyService.hpRatio(party) < Config.PARTY_RETREAT then
        PartyService.retreat(party)
    elseif room.cleared then
        party.room += 1
        if party.room > #Dungeons[party.dungeonId].rooms then
            PartyService.complete(party)
        end
    end
end
```

---

## Reward Distribution

Implements GDD Dungeons — explicit split rules so this never needs redesign.

```lua
function PartyService.complete(party)
    local r = Dungeons[party.dungeonId].reward
    local n = #party.memberIds

    -- GOLD: equal split
    local goldEach = math.floor(rng(r.goldMin, r.goldMax) / n)

    -- XP: equal split, small bonus to lowest level
    local xpEach = r.xp / n

    for _, id in party.memberIds do
        local h = HeroService.get(id)
        h.gold += goldEach
        grantXP(h, xpEach * lowLevelBonus(h, party))
        FameService.add(h, Config.DUNGEON_FAME)   -- FAME: full to all
    end

    -- LOOT: single weighted roll (contribution + Luck)
    local winner = weightedRoll(party, "loot")
    giveLoot(HeroService.get(winner), r.guaranteedLoot)

    EventBus:fire("DungeonCleared", party)
    PartyService.disband(party)
end
```

### Distribution Rules Summary

| Reward | Rule | Rationale |
|---|---|---|
| Gold | Equal split | Simple, fair, predictable |
| Loot | Weighted roll (contribution + Luck) | Rewards carries; keeps drops exciting |
| Fame | Full amount to every member | Everyone shares the legend |
| XP | Equal split + low-level bonus | Helps under-leveled catch up |

---

## Related Documents

- **Required Reading Before Editing:** [05_CombatService](05_CombatService.md), [04_HeroService](04_HeroService.md)
- **Frequently Used Together:** [10_FameGoalsPrestige](10_FameGoalsPrestige.md)
- **Never Edit Without Reading:** [05_CombatService](05_CombatService.md)
