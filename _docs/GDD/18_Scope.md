# Scope — A Solo-Developer MVP Ladder

Build the smallest fun loop first, then layer depth. Each stage is shippable and testable on its own.

---

## Stage 0 — Prove the Loop

> Hero Spawn → Hero Hunt → Earn Gold → Buy Gear → Event Log

| Include | Explicitly Exclude (for now) |
|---|---|
| Autonomous heroes, 3 classes | Relationships of any kind |
| Hero spawning + cap | Goals, Fame, Prestige |
| Zone Score selection | Dungeons, parties, bosses |
| Equipment Score + Need Score + Value Ratio | Wealth classes (or keep all Normal) |
| Simple durability fee | Multiple workshops/recipe trees |
| Basic crafting + one shop | Mood (or mood = cosmetic only) |
| Hospital recovery | Permadeath / Hardcore |
| Basic event log | Event categories & filters |

### Stage 0 Success Test

Is it satisfying to watch heroes spawn, choose sensible zones, earn gold, and buy your gear — with the log giving them identity? If yes, proceed. If no, fix the loop first; depth won't save an unfun core.

---

## Stage 1 — First Depth

- Turn on Mood with its spending modifier and wealth classes (see [06_Equipment](06_Equipment.md)).
- Add Friend & Rival relationships (see [13_Relationships](13_Relationships.md)).
- Add Hero Goals and active Fame — the attachment multipliers (see [15_HeroGoals](15_HeroGoals.md), [14_FameReputation](14_FameReputation.md)).

---

## Stage 2 — Expand the World & Endgame

- Party system & dungeons with distribution rules (see [11_Dungeons](11_Dungeons.md)); then mini-bosses and the raid boss.
- Classes 4–5 (Cleric, Rogue), deeper crafting, event categories (see [16_UI](16_UI.md)).
- Prestige & Legacy Points (see [17_Endgame](17_Endgame.md)); optional Hardcore mode.

---

## Companion Design Documents

Four focused design documents accompany this GDD. They expand the systems most likely to need detail before coding.

| Document | Expands | GDD Link |
|---|---|---|
| Zone Selection AI | Full Zone Score algorithm, tuning, edge cases | [04_ZoneSelectionAI](04_ZoneSelectionAI.md) |
| Item Pricing & Market Rules | Value Ratio, durability math, fair-price guidance | [06_Equipment](06_Equipment.md) |
| Hero Goals System | Goal templates, weighting, progress & rewards | [15_HeroGoals](15_HeroGoals.md) |
| Prestige / Endgame System | Rank-S gate, Legacy Points, upgrade tree | [17_Endgame](17_Endgame.md) |

**The bottom line:** If the Stage 0 loop — spawn, hunt, earn, buy, log — is fun, the rest of this design is strong enough to carry the project. Build that first; everything else is additive.

---

## Related Documents

- **Required Reading Before Editing:** [01_GameVision](01_GameVision.md)
- **Frequently Used Together:** All GDD documents
- **Never Edit Without Reading:** [01_GameVision](01_GameVision.md)
