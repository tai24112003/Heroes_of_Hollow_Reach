# Monetization (Technical)

---

## Implementation Rules

- **MarketplaceService** handles passes & products.
- Ownership verified **server-side**, never read from the save.
- `ProcessReceipt` idempotent; grant before returning `Granted` so disconnects can't double-grant or drop purchases.
- **Non-pay-to-win** (per GDD): cosmetics, extra hero slots, convenience boosts — caps/multipliers, never raw power.

---

## Monetization Categories

| Category | Examples | Implementation |
|---|---|---|
| Cosmetics | Hero skins, building skins, effects | Visual only; no gameplay impact |
| Convenience | Faster crafting, extended AFK | Multipliers with caps; server-validated |
| Extra hero slots | Raises HeroCap beyond default | Server checks ownership; adds to cap |

---

## Security

- Never trust client claims of ownership — always verify via MarketplaceService.
- Store pass ownership verification results but re-verify periodically.
- ProcessReceipt must be idempotent to handle disconnects and retries.

---

## Related Documents

- **Required Reading Before Editing:** [01_ProjectArchitecture](01_ProjectArchitecture.md)
- **Frequently Used Together:** [11_SaveService](11_SaveService.md)
- **Never Edit Without Reading:** [01_ProjectArchitecture](01_ProjectArchitecture.md)
