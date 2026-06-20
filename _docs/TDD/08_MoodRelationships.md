# Mood & Relationship Services

The RimWorld layer runs as low-frequency systems and event-bus subscribers — lightweight to run, high emergent value.

---

## Mood System

Mood is a single 0–100 value nudged by bus events, decaying toward MOOD_BASELINE.

### Mood Functions

- `moodMod()` feeds the buy formula in EquipmentAI (see [06_EquipmentAI](06_EquipmentAI.md)).
- `moodFactor()` feeds the Zone Score in HeroService (see [04_HeroService](04_HeroService.md)).

### Mood Bands

| Band | Range | Modifier | Behaviour |
|---|---|---|---|
| Happy | 75–100 | x1.2 | Bolder hunting, social, spends freely |
| Content | 45–74 | x1.0 | Normal behaviour |
| Low | 20–44 | x0.8 | Less efficient, rests more |
| Miserable | 0–19 | x0.5 | Refuses tough zones; barely shops |

### Mood Events

| Event | Change |
|---|---|
| Victory | +8 |
| Upgrade purchased | +5 |
| Goal completed | +GOAL_MOOD_REWARD (+20) |
| Defeat | -8 |
| Hospitalized | -12 |
| Friend lost | -15 |

Mood decays toward a baseline of 50 on the slow social tick (5–30s frequency).

---

## Relationship Service

Relationships use a sparse per-hero map (not N×N). Shared activity + trait compatibility raise affinity on the slow social tick; thresholds promote/demote Friend ↔ Rival.

### How Affinity Changes

- Shared hunting zones increase interaction.
- Shared rest time builds affinity.
- Compatible traits raise affinity faster.
- Clashing traits generate rivalry.
- Thresholds: Neutral → Friend or Neutral → Rival.

### MVP Scope

- **Friend & Rival only** — Lovers and Family are deferred.
- Tick frequency: very low (5–30s) — slow-moving, cheap to defer.

---

## Related Documents

- **Required Reading Before Editing:** [04_HeroService](04_HeroService.md), [03_DataModel](03_DataModel.md)
- **Frequently Used Together:** [06_EquipmentAI](06_EquipmentAI.md), [09_EventLogService](09_EventLogService.md)
- **Never Edit Without Reading:** [03_DataModel](03_DataModel.md)
