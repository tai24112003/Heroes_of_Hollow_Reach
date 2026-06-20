# Project Architecture

---

## Purpose & Scope

This document specifies the technical architecture for Heroes of Hollow Reach on Roblox, translating GDD v3.0 systems into a Luau implementation plan. Design rationale lives in the GDD; this document focuses on building it correctly, performantly, and securely.

### Guiding Technical Principles

1. **Server-authoritative.** All simulation, economy, and combat run on the server. The client renders and sends input only.
2. **Data-driven.** Heroes, items, zones, traits, goals, and all tunable numbers are data, not hard-coded.
3. **Simulate in batches.** Hundreds of agents must tick cheaply; no per-hero Heartbeat connections.
4. **Persist defensively.** DataStore is the source of truth; never trust the client, always handle failure.

---

## Technology Stack

| Layer | Technology | Use |
|---|---|---|
| Language | Luau | All gameplay logic |
| Runtime | Roblox Engine | Rendering, physics, networking, hosting |
| Server logic | ServerScriptService + ModuleScripts | Authoritative simulation & services |
| Client logic | StarterPlayerScripts (LocalScripts) | UI, input, presentation |
| Shared code | ReplicatedStorage ModuleScripts | Constants, types, item/zone/goal data |
| Networking | RemoteEvents / RemoteFunctions | Server↔client messaging |
| Persistence | DataStoreService (+ MemoryStore optional) | Save/load player & town state |
| Monetization | MarketplaceService | Robux passes & products |
| Scheduling | RunService.Heartbeat + task library | Simulation ticks & throttling |

### Recommended Tooling

- **Rojo** for code-as-files + version control
- **Typed Luau** (`--!strict`)
- **Signal/Promise module** for clean async around DataStore calls

---

## Related Documents

- **Required Reading Before Editing:** [GDD/01_GameVision](../GDD/01_GameVision.md)
- **Frequently Used Together:** [02_EventBus](02_EventBus.md), [03_DataModel](03_DataModel.md)
- **Never Edit Without Reading:** [GDD/01_GameVision](../GDD/01_GameVision.md)
