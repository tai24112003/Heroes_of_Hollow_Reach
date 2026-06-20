# DataService — Persistence & Save/Load

DataService is the sole owner of DataStore I/O: loads on join, autosaves periodically, force-saves on leave/shutdown.

---

## What Persists

| Domain | Persisted Data |
|---|---|
| Player/Town | Gold, building levels, unlocks, layout, town tier, town fame |
| Heroes | Roster incl. gear instances (+condition), wealth, mood, fame, goals, relationships, state |
| Economy | Shop stock, prices, crafting queues |
| Progress | Zone unlocks, milestones, capped typed event log |
| Prestige | Legacy Points + purchased permanent bonuses (survive resets) |
| Monetization | Owned passes (verified via MarketplaceService, not trusted from save) |

---

## Persistence Rules

1. **Single versioned key** per player (+ schema number for safe migrations).
2. **Session locking** to stop a profile being edited from two servers.
3. **UpdateAsync** (not SetAsync) for read-modify-write safety; pcall + retry with backoff.
4. **Autosave** balanced against the ~6s/key guidance; always save on PlayerRemoving + BindToClose.
5. **Prestige is a soft reset** — Legacy data lives in a separate, never-reset section of the profile.

### BindToClose is Mandatory

On shutdown Roblox grants a short window to finalize writes. DataService must implement `game:BindToClose` to flush all loaded profiles, or players lose progress on every restart/migration.

---

## Build vs. Buy — Use ProfileStore

> Do not hand-roll the DataStore pipeline.

Use the maintained community library **ProfileStore** (the actively-maintained successor to ProfileService).

| Concern | Hand-rolled | With ProfileStore |
|---|---|---|
| Session locking | You implement & test it | Built in (one owner per profile) |
| Retry/backoff | You write the pcall loops | Built in |
| BindToClose flush | You wire it manually | Handled on release |
| Schema migration | You diff & migrate | Reconcile against a template |
| Dev time / risk | High / high | Low / low |

DataService stays the single owner of persistence — the rest of the codebase never touches ProfileStore directly. The architecture is unchanged; ProfileStore simply becomes its implementation.

---

## Related Documents

- **Required Reading Before Editing:** [03_DataModel](03_DataModel.md), [01_ProjectArchitecture](01_ProjectArchitecture.md)
- **Frequently Used Together:** [10_FameGoalsPrestige](10_FameGoalsPrestige.md) (prestige reset)
- **Never Edit Without Reading:** [03_DataModel](03_DataModel.md)
