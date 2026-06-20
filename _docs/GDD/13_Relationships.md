# Relationships

> Every relationship type multiplies event complexity. MVP ships only Friend and Rival; Lovers and Family are deferred.

---

## Relationship Types

| Relationship | Scope | Forms From | Effect |
|---|---|---|---|
| Friend | MVP | Resting/hunting together, good outcomes | +3 mood together; may travel to same zone |
| Rival | MVP | Competition, contested kills, clashing traits | Drives growth; mood swing on losing to them |
| Lover | Later | High affinity over time | Strong mood bond; deferred |
| Family | Later | Pre-set or formed bonds | Loyalty, shared events; deferred |

---

## Relationship Dynamics

- Friendships and rivalries shift over time — a rival can become a friend and vice versa.
- Friends may bias toward the same hunting zone (affects Zone Score, see [04_ZoneSelectionAI](04_ZoneSelectionAI.md)).
- Rivals push each other to grow (the Competitive personality benefits from this).
- A friend being hospitalized causes a notable mood hit and an event-log entry.

---

## How Relationships Form

Relationships develop through shared activity and trait compatibility:
- **Shared hunting zones** increase interaction frequency.
- **Shared rest time** at the inn/tavern builds affinity.
- **Compatible traits** raise affinity faster (e.g., two Brave heroes).
- **Clashing traits** generate rivalry (e.g., Brave vs. Cautious).
- **Competition** — contested kills, loot rolls against each other.

Affinity is tracked on a sparse per-hero map (not N×N for all heroes). Thresholds promote or demote: Neutral → Friend / Rival.

---

## Relationship Effects on Other Systems

| System | Friend Effect | Rival Effect |
|---|---|---|
| Mood | +3 when together | Mood swing when rival outperforms |
| Zone Selection | May bias toward same zone | Competitive heroes seek rival's zone |
| Party Formation | Prefer to party together | N/A in MVP |
| Event Log | Friendship events logged | Rivalry events logged |

---

## Related Documents

- **Required Reading Before Editing:** [03_HeroSystem](03_HeroSystem.md)
- **Frequently Used Together:** [06_Equipment — Mood](06_Equipment.md), [11_Dungeons](11_Dungeons.md)
- **Never Edit Without Reading:** [03_HeroSystem](03_HeroSystem.md)
