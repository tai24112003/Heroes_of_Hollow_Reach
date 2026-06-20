# Knowledge: UI

> Quick reference for developers working on UI. Read time: ~2 minutes.

---

## Overview

UI is mobile-first and renders server state received through batched updates. The player never controls heroes directly — UI is for observation, crafting, pricing, and building management.

---

## Important Concepts

| Screen | Purpose |
|---|---|
| Town View | Isometric view with moving heroes |
| Hero Roster | All heroes at a glance (class, level, mood, fame) |
| Hero Detail | Full stats, gear, traits, personality, mood, fame, goals, relationships |
| Crafting/Shops | Recipes, queues, inventory, pricing with fair-price bands |
| World Map | Zones, dungeons, unlock status |
| Event Log | Filterable feed (Combat, Relationship, Economy, Town, Rare, Legendary) |

---

## Key Gameplay Rules

- Heroes must be readable at a glance — mood, class, status shown on/near avatar.
- Big moments surface as toasts and pin to the event log.
- Economic feedback is immediate — sales, profit, demand, fair-price bands.
- Shop UI MUST show fair-price band per item (FairPriceMax x 0.4 to FairPriceMax x 0.8).
- Goal progress bars on Hero Detail screen.
- Mobile-first: touch-friendly, scalable for Roblox cross-platform.

---

## Dependencies

| This system depends on | For |
|---|---|
| StateReplicator | Batched hero updates (hp, state, position) |
| EventLogService | Typed story entries |
| EconomyService | Gold, sales, demand data |
| All game systems | Data to display |

---

## Files to Read Before Editing

1. `Knowledge/UI.md` (this file)
2. `GDD/16_UI.md` — screen design and feedback principles
3. `TDD/12_NetworkArchitecture.md` — how data reaches the client

---

## Common Mistakes

- Requesting data per-frame instead of reading from batched StateReplicator updates.
- Not filtering event log by category — becomes noise at scale.
- Forgetting mobile layout — Roblox is heavily mobile.
- Displaying server-authoritative data (gold, prices) from client state instead of server updates.

---

## Future Expansion

- Event log category filters
- Goal completion notifications
- Town statistics dashboard
