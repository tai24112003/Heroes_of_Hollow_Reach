# Escalation Rules — AI Must NEVER Decide Independently

> This document lists every situation where an AI assistant MUST stop, report, and wait for human approval. No exceptions. No workarounds. No "I'll just do it and explain later."

---

## Core Rule

**ESC-0:** When in doubt, escalate. The cost of asking is zero. The cost of a wrong autonomous decision can be hours of wasted work, data corruption, or architectural damage.

---

## 1. Architecture Changes

| # | Situation | Why AI Must Stop |
|---|---|---|
| ESC-A01 | Adding a new layer or modifying the 8-layer hierarchy | Changes the structural foundation of the entire codebase |
| ESC-A02 | Adding a dependency from Core (L4) to Depth (L5) | Violates DEP-03 — the most critical dependency rule |
| ESC-A03 | Creating a circular dependency | Breaks initialization order and creates coupling |
| ESC-A04 | Proposing a new ADR or modifying an existing one | ADRs are project-level decisions that affect all code |
| ESC-A05 | Changing the initialization order (5-phase boot) | Wrong order → nil references, race conditions, crashes |
| ESC-A06 | Moving a service between layers | Changes dependency graph for all dependent modules |
| ESC-A07 | Merging or splitting services | Changes ownership boundaries |
| ESC-A08 | Adding a new third-party dependency (beyond Signal, Promise, ProfileStore) | Supply chain risk, maintenance burden |

---

## 2. Economy Rebalance

| # | Situation | Why AI Must Stop |
|---|---|---|
| ESC-E01 | Changing gold drop amounts | Directly affects inflation/deflation rate |
| ESC-E02 | Changing item prices or fair-price bands | Affects hero purchasing behavior and player gold flow |
| ESC-E03 | Changing repair cost multiplier | Affects primary gold sink #2 |
| ESC-E04 | Changing hospital fee formula | Affects primary gold sink #3 |
| ESC-E05 | Adding a new gold source (beyond monster drops) | Violates the single-source economy model |
| ESC-E06 | Adding a new gold sink | Changes the economic balance equation |
| ESC-E07 | Changing MIN_VALUE_RATIO or BUY_THRESHOLD | Directly changes whether heroes buy items |
| ESC-E08 | Changing fame discount formula or cap | Affects long-term economy trajectory |

---

## 3. Schema Changes

| # | Situation | Why AI Must Stop |
|---|---|---|
| ESC-S01 | Adding a field to SaveProfile | Affects every existing player's data on next load |
| ESC-S02 | Removing a field from SaveProfile | Existing saves still contain the field — migration needed |
| ESC-S03 | Changing a field's type in SaveProfile | Type mismatch on load → data corruption or crash |
| ESC-S04 | Changing SCHEMA_VERSION | Triggers migration path — must be tested exhaustively |
| ESC-S05 | Changing the profile template defaults | Affects all new players going forward |
| ESC-S06 | Adding a new type to Types.lua that will be persisted | Must be serialization-safe (plain table, no Instances) |
| ESC-S07 | Changing an enum value that is persisted | Existing saves contain old value — migration needed |

---

## 4. API Breaking Changes

| # | Situation | Why AI Must Stop |
|---|---|---|
| ESC-B01 | Renaming a public function | All callers must be updated simultaneously |
| ESC-B02 | Changing a public function's parameters | All callers must be updated simultaneously |
| ESC-B03 | Changing a public function's return type | All consumers must be updated simultaneously |
| ESC-B04 | Removing a public function | All callers must be updated or removed |
| ESC-B05 | Adding a required parameter to an existing function | All callers must be updated |
| ESC-B06 | Changing a function's side effects | Consumers may depend on current behavior |

---

## 5. Save Format Changes

| # | Situation | Why AI Must Stop |
|---|---|---|
| ESC-F01 | Any change to what gets saved per player | Affects data portability and profile size |
| ESC-F02 | Changing the ProfileStore key structure | Affects all existing profiles in DataStore |
| ESC-F03 | Changing autosave interval | Affects data loss risk and DataStore budget |
| ESC-F04 | Changing session locking behavior | Affects multi-device conflict resolution |
| ESC-F05 | Changing BindToClose behavior | Affects data loss on server shutdown |

---

## 6. Networking & Authority

| # | Situation | Why AI Must Stop |
|---|---|---|
| ESC-N01 | Adding a new RemoteEvent (C→S or S→C) | Expands attack surface, changes networking scope |
| ESC-N02 | Removing a RemoteEvent | Breaks client-server communication |
| ESC-N03 | Changing RemoteEvent payload format | Client and server must agree on format |
| ESC-N04 | Changing REPLICATE_HZ | Affects bandwidth budget and UI smoothness |
| ESC-N05 | Adding a RemoteFunction (for any purpose) | Forbidden by NET-01, ADR-014 |
| ESC-N06 | Changing rate limit thresholds | Affects exploit resistance vs. legitimate UX |
| ESC-N07 | Moving server logic to client | Violates ARCH-01 — critical security breach |
| ESC-N08 | Changing which fields are replicated | Affects bandwidth and client-side rendering |

---

## 7. Monetization

| # | Situation | Why AI Must Stop |
|---|---|---|
| ESC-M01 | Changing ProcessReceipt behavior | Legal and financial implications — must be idempotent |
| ESC-M02 | Adding a new GamePass or Developer Product | Revenue model decision |
| ESC-M03 | Changing what a GamePass grants | Changes value proposition — affects refund policy |
| ESC-M04 | Changing premium benefit magnitudes | Balance + monetization intersection |
| ESC-M05 | Adding or removing a monetization hook | Revenue model change |
| ESC-M06 | Changing any MarketplaceService integration | Platform compliance risk |

---

## 8. Security

| # | Situation | Why AI Must Stop |
|---|---|---|
| ESC-X01 | Weakening input validation on any C→S remote | Opens exploit vector |
| ESC-X02 | Moving security-sensitive config to ReplicatedStorage | Exposes thresholds to exploiters |
| ESC-X03 | Removing rate limiting from any remote | Opens DoS vector |
| ESC-X04 | Adding client-side computation of gameplay values | Violates ARCH-01 |
| ESC-X05 | Returning internal state or error details to client | Information leak |
| ESC-X06 | Logging player-identifiable data | Privacy risk |
| ESC-X07 | Using loadstring, getfenv, setfenv | Code injection risk |
| ESC-X08 | Accepting Instance values from client RemoteEvents | Spoofable — use string IDs |

---

## 9. EventBus Changes

| # | Situation | Why AI Must Stop |
|---|---|---|
| ESC-V01 | Adding a new event to the EventBus catalog | All producers and consumers must agree on contract |
| ESC-V02 | Changing an event's payload shape | All subscribers must be updated |
| ESC-V03 | Removing an event from the catalog | All subscribers will silently stop receiving |
| ESC-V04 | Changing event producer ownership | Violates EVT-02 (single producer) |
| ESC-V05 | Exceeding event chain depth of 2 | Violates EVT-07 — risk of cascading recursion |

---

## 10. Cross-Cutting Concerns

| # | Situation | Why AI Must Stop |
|---|---|---|
| ESC-C01 | Modifying Config.lua or ServerConfig.lua | Affects all services |
| ESC-C02 | Modifying Types.lua | Affects all services |
| ESC-C03 | Modifying Enums.lua | Affects all services + persisted data |
| ESC-C04 | Modifying EventBus infrastructure (not events) | Affects all event communication |
| ESC-C05 | Modifying the simulation tick loop | Affects all per-tick services |
| ESC-C06 | Modifying DataService core logic | Affects all persistence |
| ESC-C07 | Modifying StateReplicator core logic | Affects all client-facing state |

---

## Escalation Protocol

When an escalation condition is triggered:

### Step 1: STOP
Do not proceed. Do not implement a workaround. Do not make the change "temporarily."

### Step 2: REPORT
Clearly state:
```
ESCALATION TRIGGERED: ESC-{ID}
SITUATION: [what you were about to do]
WHY BLOCKED: [which rule prevents autonomous action]
IMPACT: [what would change if this were approved]
PROPOSAL: [your recommended approach]
ALTERNATIVES: [other options, if any]
```

### Step 3: WAIT
Wait for explicit human approval. "Proceed" or "Approved" from the human.

### Step 4: DOCUMENT
After human decision:
- Record the decision in the commit message
- Update documentation if the decision changes a documented constraint
- Note which escalation rule was triggered and the outcome

---

## Escalation Summary

| Category | Escalation Count | Highest Risk |
|---|---|---|
| Architecture | 8 | Layer/dependency changes |
| Economy | 8 | Gold source/sink balance |
| Schema | 7 | Save format migration |
| API Breaking | 6 | Cross-service compatibility |
| Save Format | 5 | Data loss/corruption |
| Networking | 8 | Attack surface expansion |
| Monetization | 6 | Legal/financial compliance |
| Security | 8 | Exploit vectors |
| EventBus | 5 | Cross-system contract |
| Cross-Cutting | 7 | Global impact |
| **Total** | **68** | |
