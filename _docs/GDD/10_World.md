# World & Zones

The world consists of tiered hunting zones that heroes travel to based on their Zone Score. Each tier gates content behind hero rank and town progression.

---

## Zone Tiers

| Zone Tier | Example | Content | Gate |
|---|---|---|---|
| Tier 1 | Greenwood Fields | Slimes, wolves — starter farm | From start |
| Tier 2 | Shadow Marsh | Tougher packs, first elites | Veteran rank |
| Tier 3 | Emberpeak Caves | Mini-bosses, rare materials | Town upgrade + Elite |
| Dungeons | The Sunken Vault | Multi-room, boss at the end | Party of heroes (see [11_Dungeons](11_Dungeons.md)) |
| Raid Bosses | The Reach Wyrm | High-end, best loot | Legendary heroes + max town |

---

## Zone Properties

Each zone in Data/Zones.lua defines:

| Property | Purpose |
|---|---|
| power | Difficulty rating used by Zone Score (see [04_ZoneSelectionAI](04_ZoneSelectionAI.md)) |
| rewardValue | Expected gold + loot value per hunt cycle |
| Monster table | Which monsters spawn, their stats and drops |
| Tier | Determines gate requirements |
| Unlock requirements | Hero rank and/or town level needed |

---

## Zone Unlock Progression

```
Start  -->  Tier 1 (open)
              |
         Veteran Rank  -->  Tier 2
              |
       Town Upgrade + Elite Rank  -->  Tier 3
              |
         Party Required  -->  Dungeons
              |
     Legendary + Max Town  -->  Raid Bosses
```

---

## Zone Selection

Heroes do not pick zones randomly. They evaluate all unlocked zones using the Zone Score formula and walk to the highest-scoring one. See [04_ZoneSelectionAI](04_ZoneSelectionAI.md) for the full algorithm.

Key behaviors:
- Rookies self-select safe Tier 1 zones.
- Veterans push into high-reward Tier 3 zones.
- Personality and mood tilt the choice (Aggressive → deeper, Cautious → safer).

---

## Related Documents

- **Required Reading Before Editing:** [04_ZoneSelectionAI](04_ZoneSelectionAI.md)
- **Frequently Used Together:** [05_Combat](05_Combat.md), [12_Progression](12_Progression.md)
- **Never Edit Without Reading:** [04_ZoneSelectionAI](04_ZoneSelectionAI.md), [05_Combat](05_Combat.md)
