# MonetizationService — API Contract

> **Layer:** 6 (Infrastructure) | **Init Phase:** 2 | **Authority:** Server

---

## Purpose

MonetizationService is the sole interface to Roblox MarketplaceService. It handles GamePass verification, Developer Product processing, and receipt fulfillment. All monetization is non-pay-to-win (cosmetics, convenience, extra slots).

**Responsibilities:**
- Verify GamePass ownership server-side (never trust client claims)
- Process Developer Product purchases via ProcessReceipt (idempotent)
- Grant purchased benefits (extra hero slots, cosmetics, convenience boosts)
- Re-verify pass ownership periodically
- Provide ownership query API for other services

**Ownership:** Purchase state, receipt processing, MarketplaceService access.

**Dependencies:** Types (L0), Config (L1), MarketplaceService (Roblox API), DataService (L6 — save purchase records).

**Initialization:** Phase 2. Registers ProcessReceipt callback. Verifies owned passes on player join.

---

## Public API

---

### `MonetizationService.init(): ()`

**Purpose:** Register ProcessReceipt callback and prepare pass verification.

**Side effects:** Sets `MarketplaceService.ProcessReceipt`.

---

### `MonetizationService.hasPass(player: Player, passId: number): boolean`

**Purpose:** Check if a player owns a specific GamePass. Verifies server-side via MarketplaceService.

**Parameters:**
| Name | Type | Description |
|---|---|---|
| player | Player | The player |
| passId | number | The GamePass ID |

**Return type:** `boolean`

**Possible errors:** Returns false on MarketplaceService failure (defensive default).

**Side effects:** May cache result for subsequent queries.

**Authority:** Server only.

**Performance:** O(1) if cached. First call involves MarketplaceService API latency.

---

### `MonetizationService.getOwnedPasses(player: Player): { number }`

**Purpose:** Return all GamePass IDs owned by this player.

**Return type:** `{ number }` — array of pass IDs.

---

### `MonetizationService.getExtraHeroSlots(player: Player): number`

**Purpose:** Return additional hero slots granted by purchases.

**Return type:** `number` — extra slots (0 if no relevant purchases).

---

### `MonetizationService.cleanup(player: Player): ()`

**Purpose:** Clear cached purchase state for disconnecting player.

---

## Private API

### `_processReceipt(receiptInfo: ReceiptInfo): Enum.ProductPurchaseDecision`
Handles Developer Product receipt processing. Idempotent — grants before returning PurchaseGranted. Private because receipt handling is internal to MarketplaceService callback.

### `_grantProduct(player: Player, productId: number): boolean`
Applies the purchased product's effect. Private because grant logic is product-specific.

### `_verifyPass(player: Player, passId: number): boolean`
Server-side pass verification via MarketplaceService:UserOwnsGamePassAsync. Private because verification is an internal detail.

---

## Events Published

None.

---

## Events Consumed

None. Callback-driven via MarketplaceService.ProcessReceipt.

---

## Data Ownership

**Owns:** Purchase verification state, receipt processing, MarketplaceService access.

**May read:** Player data for grant application (e.g., hero cap adjustment).

**Must never mutate:** Hero data, economy data, town data directly. Effects are applied through the relevant service APIs (e.g., TownService.heroCap reads MonetizationService.getExtraHeroSlots).

---

## Dependencies

**Depends on:** MarketplaceService (Roblox), Types (L0), Config (L1), DataService (L6 — persist receipt records).

**Forbidden:** All gameplay services (effects are read by them, not pushed by MonetizationService).

**Circular risk:** None.

---

## Error Handling

| Failure Mode | Recovery |
|---|---|
| MarketplaceService unavailable | Default to no-pass (defensive). Retry verification later |
| ProcessReceipt called twice for same receipt | Idempotent — check if already granted before granting |
| Player disconnects during receipt processing | Receipt stays PurchaseGranted in DataStore; re-verified on next join |

---

## Testing

**Unit tests:**
- hasPass returns false when not owned
- processReceipt is idempotent (calling twice grants once)
- getExtraHeroSlots returns correct count

**Edge cases:**
- MarketplaceService failure during verification
- Player purchases during disconnect
- Receipt for unknown product ID

---

## Performance Notes

**Complexity:** O(1) for cached queries. MarketplaceService calls are async.

**Memory:** Cached pass ownership per player. Negligible.
