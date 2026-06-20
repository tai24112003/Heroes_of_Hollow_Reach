--!strict
--------------------------------------------------------------------------------
-- Services/EconomyService
-- Shop stock, validated transactions, auto-repair, and income tracking.
--
-- Implements: TDD §7.3 (transaction flow)
--             TDD §6.5  (durability repair fee)
--             TDD §6.5.1 (legacy repair relief)
--             Design Doc 2 §3–§4 (fair-price bands, gold sink math)
--
-- Server-authoritative: gold, prices, and stock never leave this service
-- until the EconomyUpdate remote fires the display delta to the client.
-- The Value Ratio gate lives in EquipmentAI; this service executes transactions
-- that EquipmentAI has already approved.
--------------------------------------------------------------------------------

local ReplicatedStorage   = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local SharedData = Shared:WaitForChild("Data")
local Services   = ServerScriptService:WaitForChild("Services")

local Config      = require(Shared:WaitForChild("Config"))
local ItemsModule = require(SharedData:WaitForChild("Items"))
local Items       = ItemsModule.Items  -- { [itemId]: ItemDef }

-- ── Cross-service lazy requires ─────────────────────────────────────────────

local _TownService: any = nil
local _FameService: any = nil
local _EquipmentAI: any = nil
local _EventBus: any    = nil

local function getTownService(): any
    if not _TownService then
        _TownService = require(Services:WaitForChild("TownService"))
    end
    return _TownService
end

local function getFameService(): any
    if not _FameService then
        _FameService = require(Services:WaitForChild("FameService"))
    end
    return _FameService
end

local function getEquipmentAI(): any
    if not _EquipmentAI then
        _EquipmentAI = require(Services:WaitForChild("EquipmentAI"))
    end
    return _EquipmentAI
end

local function getEventBus(): any
    if not _EventBus then
        _EventBus = require(Services:WaitForChild("EventBus"))
    end
    return _EventBus
end

-- ── Shop State ──────────────────────────────────────────────────────────────

type ShopEntry = {
    itemId: string,
    price:  number,
    stock:  number,
}

local shopStock: { [string]: ShopEntry } = {}

local playerIncome = 0

local function initShop()
    for id, def in Items do
        shopStock[id] = {
            itemId = id,
            price  = def.baseValue,
            stock  = -1,
        }
    end
end
initShop()

-- ── EconomyService ──────────────────────────────────────────────────────────

local EconomyService = {}

-- ── Stock & Pricing ─────────────────────────────────────────────────────────

function EconomyService.getShopStock(): { any }
    local result: { any } = {}
    for id, entry in shopStock do
        if entry.stock == -1 or entry.stock > 0 then
            local def = Items[id]
            if def then
                table.insert(result, {
                    id    = id,
                    slot  = def.slot,
                    stats = def.stats,
                    price = entry.price,
                })
            end
        end
    end
    return result
end

function EconomyService.setPrice(itemId: string, price: number)
    local entry = shopStock[itemId]
    if entry then
        entry.price = math.max(1, math.floor(price))
    end
end

-- Fair-price band for the shop UI (Design Doc 2 §3).
function EconomyService.fairPriceBand(itemId: string): (number, number, number)
    local EA      = getEquipmentAI()
    local ceiling = EA.rawScore(itemId) / Config.MIN_VALUE_RATIO
    return ceiling * 0.4, ceiling * 0.8, ceiling
end

-- ── Transactions ────────────────────────────────────────────────────────────

function EconomyService.processBuy(hero: any, item: any)
    local entry = shopStock[item.id]
    if not entry then return end
    if entry.stock == 0 then return end

    local FS             = getFameService()
    local effectivePrice = math.ceil(item.price * FS.shopDiscount(hero))
    if hero.gold < effectivePrice then return end

    if entry.stock > 0 then
        entry.stock -= 1
    end

    hero.gold -= effectivePrice
    EconomyService.addIncome(effectivePrice)

    local inst = { itemId = item.id, condition = 1.0 }
    local eq   = hero.equipment :: any
    eq[item.slot] = inst

    hero.mood = math.min(100, hero.mood + Config.MOOD_UPGRADE)

    getEventBus().fire("ItemSold", hero, item, effectivePrice)
end

-- ── Repair ──────────────────────────────────────────────────────────────────

-- Auto-pays repair fees when a hero returns to town (TDD §6.5, Design Doc 2 §4).
--
-- fee per slot = baseValue × (1 − condition)
-- total fee    = sum × repairDiscount() × legacyRepairRelief()
--
-- Design Doc 2 §4.2: if the hero can't pay in full, condition is only
-- partially restored proportional to what they can afford. Worn gear
-- fights worse (CombatService.effectiveStats scales by condition), nudging
-- heroes to earn more gold before their next hunt.
function EconomyService.autoRepair(hero: any)
    local TS       = getTownService()
    local relief   = EconomyService.legacyRepairRelief(hero)
    local discount = TS.repairDiscount()

    -- Pass 1: calculate total raw repair cost
    local rawFee = 0.0
    local eq = hero.equipment :: any
    for _slot, inst in eq do
        if inst ~= nil and inst.condition < 1.0 then
            local def = Items[inst.itemId]
            if def then
                rawFee += def.baseValue * (1.0 - inst.condition)
            end
        end
    end

    if rawFee <= 0 then return end

    local totalFee = rawFee * discount * relief
    local paid     = math.min(totalFee, hero.gold)
    hero.gold -= paid

    -- Pass 2: restore condition proportional to payment
    local payRatio = if totalFee > 0 then paid / totalFee else 1.0

    for _slot, inst in eq do
        if inst ~= nil and inst.condition < 1.0 then
            local restored = (1.0 - inst.condition) * payRatio
            inst.condition = math.min(1.0, inst.condition + restored)
        end
    end

    EconomyService.addIncome(paid)
end

-- Legacy repair relief for Hall-of-Legends heroes (TDD §6.5.1, DESIGN_4 §4.1).
function EconomyService.legacyRepairRelief(hero: any): number
    if not hero.isLegacy then return 1.0 end
    local TS = getTownService()
    local f  = TS.level() / Config.LEGACY_REPAIR_FULL_LEVEL
    return math.clamp(f, Config.LEGACY_REPAIR_MIN, 1.0)
end

-- ── Income Tracking ─────────────────────────────────────────────────────────

function EconomyService.addIncome(amount: number)
    if amount > 0 then
        playerIncome += amount
    end
end

function EconomyService.flushIncome(): number
    local n      = playerIncome
    playerIncome = 0
    return n
end

--------------------------------------------------------------------------------
return EconomyService