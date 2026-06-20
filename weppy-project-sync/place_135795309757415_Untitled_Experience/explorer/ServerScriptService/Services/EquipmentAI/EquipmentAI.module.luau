--!strict
--------------------------------------------------------------------------------
-- Services/EquipmentAI
-- Equipment scoring (condition-aware), Value Ratio gate, Need Score,
-- and the full hero buy decision.
--
-- Implements: TDD §7.1–7.2
--             Design Doc 2 (Item Pricing & Market Rules v1.0)
--
-- All weights and thresholds come from Config — never hardcoded here.
-- Called by HeroService (Shopping state) and EconomyService (fairPriceBand).
--------------------------------------------------------------------------------

local ReplicatedStorage   = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local SharedData = Shared:WaitForChild("Data")
local Services   = ServerScriptService:WaitForChild("Services")

local Config      = require(Shared:WaitForChild("Config"))
local ItemsModule = require(SharedData:WaitForChild("Items"))
local Items       = ItemsModule.Items  -- { [itemId]: ItemDef }

-- ── Cross-service lazy require ────────────────────────────────────────────────

local _FameService: any = nil
local function getFameService(): any
    if not _FameService then
        _FameService = require(Services:WaitForChild("FameService"))
    end
    return _FameService
end

-- ── Equipment Score ───────────────────────────────────────────────────────────

-- Shared stat weight table (read once; hot path safe).
local W = Config.EQUIP_WEIGHTS  -- { atk=1.0, def=0.8, crit=1.5, hp=0.1 }

local EquipmentAI = {}

-- Raw score of an item template at full condition (TDD §7.1).
-- EquipScore = atk×W.atk + def×W.def + crit×W.crit + hp×W.hp
function EquipmentAI.rawScore(itemId: string): number
    local def = Items[itemId]
    if not def then return 0 end
    local s = def.stats
    return (s.atk  or 0) * W.atk
        + (s.def   or 0) * W.def
        + (s.crit  or 0) * W.crit
        + (s.hp    or 0) * W.hp
end

-- Score scaled by durability condition (TDD §7.1 v3.1 fix).
-- Shop items are always pristine (condition=1.0); equipped items carry worn value.
-- Without this, a 0%-condition weapon scores the same as pristine and repairs are pointless.
function EquipmentAI.score(itemId: string, condition: number?): number
    return EquipmentAI.rawScore(itemId) * (condition or 1.0)
end

-- Convenience: score a live ItemInstance (carries its own condition).
-- Returns 0 for an empty slot (inst == nil).
function EquipmentAI.scoreInstance(inst: any): number
    if inst == nil then return 0 end
    return EquipmentAI.score(inst.itemId, inst.condition)
end

-- ── Modifier helpers (private) ────────────────────────────────────────────────

-- Personality tilt on shopping urgency (GDD §4.2).
-- Aggressive heroes prioritise offense; Cautious heroes prioritise defense.
local function personalityMod(hero: any, slot: string): number
    local p = hero.personality
    if p == "Aggressive" then
        if slot == "weapon" then return 1.2
        elseif slot == "armor" then return 0.85
        end
    elseif p == "Cautious" then
        if slot == "armor" then return 1.2
        elseif slot == "weapon" then return 0.85
        end
    end
    return 1.0
end

-- Mood's influence on spending willingness (GDD §6.4).
-- Mirrors moodFactor in HeroService to keep valuations consistent.
local function moodMod(mood: number): number
    if mood >= 75 then return 1.2       -- Happy: spends freely
    elseif mood >= 45 then return 1.0   -- Content: normal
    elseif mood >= 20 then return 0.8   -- Low: cautious
    else return 0.5                     -- Miserable: barely shops
    end
end

-- Trait modifiers on Need Score (GDD §4.1).
local function traitMod(hero: any, _item: any): number
    local mult = 1.0
    for _, t in hero.traits do
        if t == "Greedy" then
            -- Greedy heroes pursue gear as eagerly as they pursue gold.
            mult *= 1.2
        elseif t == "Lazy" then
            -- Lazy heroes avoid the effort of shopping.
            mult *= 0.85
        end
    end
    return mult
end

-- ── Public API ────────────────────────────────────────────────────────────────

-- WealthModifier: varies spending willingness by wealth class (GDD §10, TDD §7.2).
function EquipmentAI.wealthMod(wealth: string): number
    return Config.WEALTH_MODS[wealth] or 1.0
end

-- Consumable buy logic: health potion when HP is below 60% and hero can afford it.
function EquipmentAI.wantsConsumable(hero: any, item: any): boolean
    if item.id == "health_potion" then
        return hero.stats.hp < hero.stats.maxHp * 0.6
            and hero.gold >= item.price
    end
    return false
end

-- Full buy decision (TDD §7.2, Design Doc 2).
-- Steps in order:
--   (1) Value Ratio gate — rejects overpriced items BEFORE need is evaluated.
--   (2) Upgrade check   — shop item must score higher than the hero's worn gear.
--   (3) Need Score      — weighted willingness; must exceed BUY_THRESHOLD.
function EquipmentAI.wantsToBuy(hero: any, item: any): boolean
    if item.slot == "consumable" then
        return EquipmentAI.wantsConsumable(hero, item)
    end

    -- ── (1) Value Ratio gate (Design Doc 2 §2, TDD §7.2) ─────────────────────
    --
    -- What it measures:
    --   ValueRatio = EquipScore / Price
    --   It answers: "how much stat power does the hero get per gold spent?"
    --   A low ratio means the item is overpriced relative to its combat benefit.
    --
    -- Why effectivePrice, not raw price:
    --   Famous heroes earn a shop discount via FameService.shopDiscount(), so
    --   they effectively pay less. Using the discounted price raises their
    --   ValueRatio and makes them more likely to clear the gate — reflecting that
    --   the same item is genuinely a better deal for them. The discount is clamped
    --   to MIN_PRICE_MULTIPLIER (0.5) so effectivePrice can never reach zero,
    --   which would make ValueRatio infinite and bypass every check (TDD §9.4 v3.2).
    --
    --   effectivePrice = item.price × shopDiscount(hero)
    --                  = item.price × clamp(1 − fame × FAME_DISCOUNT_K, 0.5, 1)
    --
    -- Worked example (iron_sword, price 100, fame 0):
    --   EquipScore  = 10 × 1.0 (atk weight) = 10
    --   ValueRatio  = 10 / 100 = 0.10   →  above MIN_VALUE_RATIO (0.04): passes
    --
    -- Worked example (iron_sword, price 5000, fame 0):
    --   ValueRatio  = 10 / 5000 = 0.002  →  below 0.04: rejected ("No thanks.")
    --
    -- Worked example (iron_sword, price 100, fame 600):
    --   shopDiscount = clamp(1 − 600 × 0.0005, 0.5, 1) = clamp(0.7, 0.5, 1) = 0.7
    --   effectivePrice = 100 × 0.7 = 70
    --   ValueRatio  = 10 / 70 ≈ 0.143  →  passes (and the hero only pays 70 gold)
    local FS             = getFameService()
    local effectivePrice = item.price * FS.shopDiscount(hero)

    -- Per-hero threshold shifts (Design Doc 2 §2.2):
    --
    --   Wealth tolerance — the minimum acceptable ValueRatio is scaled by wealth class:
    --     Frugal  × 1.2 → stricter gate (0.048): demands better value per gold
    --     Normal  × 1.0 → baseline gate (0.04)
    --     Spender × 0.8 → looser gate  (0.032): accepts marginally worse value
    --
    --   Desperation multiplier — if the hero has nothing equipped in this slot, the
    --   gate is halved (× 0.5). Any sword is better than bare hands, so the hero
    --   tolerates a worse deal to fill an empty slot. This only applies when the
    --   hero has never owned anything for that slot (equipped == nil).
    --
    --   Combined threshold example — Frugal hero, empty weapon slot:
    --     ratioThreshold = 0.04 × 1.2 × 0.5 = 0.024
    local equipped = hero.equipment[item.slot]

    local wealthTolerance = 1.0
    if hero.wealth == "Frugal"      then wealthTolerance = 1.2
    elseif hero.wealth == "Spender" then wealthTolerance = 0.8
    end

    local desperationMult = (equipped == nil) and 0.5 or 1.0
    local ratioThreshold  = Config.MIN_VALUE_RATIO * wealthTolerance * desperationMult

    local valueRatio = EquipmentAI.rawScore(item.id) / effectivePrice
    if valueRatio < ratioThreshold then
        return false  -- "No thanks." — overpriced for this hero
    end

    -- ── (2) Upgrade check ─────────────────────────────────────────────────────
    -- Pristine shop item vs. the hero's worn equipped item (condition-scaled score).
    -- rawScore for the shop item (always pristine); scoreInstance for the worn piece.
    local upgrade = EquipmentAI.rawScore(item.id)
        - EquipmentAI.scoreInstance(equipped)
    if upgrade <= 0 then return false end

    -- ── (3) Need Score (TDD §7.2) ─────────────────────────────────────────────
    -- Multiplies the raw upgrade value by all willingness modifiers.
    -- Result must exceed BUY_THRESHOLD and the hero must have enough gold.
    local need = upgrade
        * personalityMod(hero, item.slot)
        * moodMod(hero.mood)
        * traitMod(hero, item)
        * EquipmentAI.wealthMod(hero.wealth)
        * (1 + hero.fame * Config.FAME_BUY_K)

    return need > Config.BUY_THRESHOLD
        and hero.gold >= effectivePrice
end

--------------------------------------------------------------------------------
return EquipmentAI
