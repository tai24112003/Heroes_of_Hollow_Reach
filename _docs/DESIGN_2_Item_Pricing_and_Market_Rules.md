
**COMPANION DESIGN DOCUMENT**
**ITEM PRICING & MARKET RULES**
Keeping the economy exploit-proof
Value Ratio, durability math, and fair-price guidance
**Heroes of Hollow Reach  ·  Roblox (Luau)**
Version 1.0  ·  Companion to GDD/TDD v3.0

# 1. Purpose
This document defines the rules that keep the shop economy believable and exploit-resistant. It expands GDD §8–§9 and TDD §6.4 and §7.2. The central problem: the player sets prices, so the simulation must stop both absurd over-pricing (exploiting dumb AI) and runaway hero wealth (inflation).
**Two jobs**
1. The Value Ratio makes heroes refuse rip-off prices — greedy pricing simply loses sales.
2. Durability fees create a permanent gold sink so heroes never get infinitely rich.

# 2. The Value Ratio (Anti-Exploit)
**ValueRatio = EquipScore / Price**

**Hero refuses if  ValueRatio < MIN_VALUE_RATIO   (default 0.04)**

EquipScore comes from the shared scoring formula (GDD §6.1). The check runs BEFORE the Need Score in EquipmentAI.wantsToBuy (TDD §7.2), so an overpriced item is rejected outright no matter how big an upgrade it is.

## 2.1 Worked Example
**Item**
**Score**
**Price**
**ValueRatio**
**Decision**
**Iron Sword**
**10**
**100**
**0.100**
**Fair — proceeds to Need Score**
**Iron Sword**
**10**
**250**
**0.040**
**Borderline — just acceptable**
**Iron Sword**
**10**
**5000**
**0.002**
**“No thanks.”**

## 2.2 Per-Hero Tolerance Shifts
- Wealth class (GDD §10): Spenders tolerate a slightly lower ValueRatio; Frugal heroes demand a higher one.
- Fame discount (GDD §15): famous heroes negotiate a small price cut, effectively raising their ValueRatio — but the cut is clamped (TDD §9.4) so a max-fame hero never reaches a free price, which would otherwise make ValueRatio infinite and bypass every check.
- Desperation: a hero with no weapon at all relaxes the ratio for that slot (better a pricey sword than none).

# 3. Fair-Price Guidance for the Player
Players shouldn’t have to reverse-engineer the Value Ratio. The shop UI surfaces a fair-price band per item so pricing is an informed decision.
**FairPriceMax = EquipScore / MIN_VALUE_RATIO**
**Suggested band = [ FairPriceMax × 0.4 , FairPriceMax × 0.8 ]**

**Price vs. band**
**Hero reaction**
**Player outcome**
**Below band**
**Buys eagerly**
**High volume, thin margin**
**In band**
**Buys normally**
**Healthy margin + volume (target)**
**Above band**
**Hesitates; only strong upgrades sell**
**Low volume**
**Above FairPriceMax**
**Refuses (Value Ratio)**
**No sales**

**Why a ceiling makes pricing fun**
With a hard refusal point, pricing becomes a real tradeoff between margin and volume instead of “set it as high as possible.” The optimal strategy is to price inside the band — which is also the most profitable — so smart play and believable play align.

# 4. Durability & Maintenance (Gold Sink)
MVP uses Option B (maintenance fee) from GDD §8: gear loses condition per hunt and the hero auto-pays a repair fee on return. This is the primary anti-inflation sink alongside purchases and hospital fees.
## 4.1 The Math
**Per hunt:   condition −= WEAR_PER_HUNT          (0.01)**
**On return:  repairFee = baseValue × (1 − condition)**
**× repairDiscount()**
**hero pays repairFee  →  player income**

**Scenario**
**Condition on return**
**Fee (baseValue 100)**
**10 hunts since repair**
**0.90**
**10 gold**
**25 hunts**
**0.75**
**25 gold**
**50 hunts (neglected)**
**0.50**
**50 gold**

## 4.2 Rules
- Higher-value (legendary) gear costs more to maintain — powerful heroes have real upkeep.
- If a hero can’t pay in full, condition stays below 1.0 and effective stats scale by condition — a natural soft cap on over-gearing and a nudge to go earn more.
- Repair-Bench upgrades reduce repairDiscount(), giving the player an investment that lowers their heroes’ costs.

# 5. Option A — Durability Points (Post-MVP)
If deeper itemization is wanted later, swap the flat fee for tracked durability:
- Each item has maxDurability (e.g., 100) and current durability; hunting consumes points (more vs. tougher monsters).
- Repair restores points for gold at the Repair Bench; cost scales with points restored and item tier.
- At 0 durability the item is unequipped (broken) until repaired — higher stakes, more UI and state.

**Recommendation**
Ship Option B for MVP — it delivers the gold sink with almost no extra UI. Only move to Option A if playtests show players want gear management as a system in its own right.

# 6. The Three Gold Sinks Together
**Sink**
**Drains gold when**
**Tuning lever**
**Gear purchases**
**Heroes buy upgrades**
**BUY_THRESHOLD, prices**
**Repair fees**
**Heroes return from hunts**
**WEAR_PER_HUNT, baseValue**
**Hospital fees**
**Heroes are defeated**
**RECOVER cost, zone tier**

**Balancing target**
Across a typical hunting cycle, a hero should spend most of what it earns: roughly one meaningful upgrade every few hunts, steady small repair fees, and the occasional hospital bill. If gold balances climb without limit, raise wear or lower drop ranges (GDD 7.1).

# 7. Tunables Summary
**Constant**
**Default**
**Effect**
**MIN_VALUE_RATIO**
**0.04**
**Rip-off rejection point**
**WEAR_PER_HUNT**
**0.01**
**Condition lost per hunt**
**FAME_DISCOUNT_K**
**small**
**Fame’s price cut for the hero**
**MIN_PRICE_MULTIPLIER**
**0.5**
**Floor on the fame discount — items never free**
**WEALTH_MODS**
**0.8/1.0/1.2**
**Frugal/Normal/Spender tolerance & buying**

