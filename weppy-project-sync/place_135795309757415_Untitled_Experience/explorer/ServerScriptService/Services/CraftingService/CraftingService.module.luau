--!strict
--------------------------------------------------------------------------------
-- Services/CraftingService
-- Workshop registration, per-workshop crafting queues, material inventory,
-- and crafted-output tracking.
--
-- Implements: GDD §3.2 (Town Economy — buildings & crafting)
--             GDD §2.2 (Player Loop: Craft)
--             TDD §3.1 (Services list)
--
-- Core data flow:
--   Heroes sell loot → addMaterial()
--   Player queues jobs → queueCraft()  (validates materials, deducts on queue)
--   SimulationService calls tick(dt) → queue timers count down
--   Completed jobs appear in craftedOutput → consumeOutput() moves them to shop
--
-- Three default workshops are registered on module load (Weaponsmith, Armorer,
-- AlchemyLab). TownService registers additional workshops as buildings are built.
--------------------------------------------------------------------------------

local ReplicatedStorage   = game:GetService("ReplicatedStorage")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local SharedData = Shared:WaitForChild("Data")

local ItemsModule = require(SharedData:WaitForChild("Items"))
local Items       = ItemsModule.Items    -- { [itemId]: ItemDef }
local Recipes     = ItemsModule.Recipes  -- { RecipeDef } (sequential array)

-- ── Local types ───────────────────────────────────────────────────────────────

-- Mirrors the RecipeDef shape in Items.lua (which is a local type there).
type RecipeDef = {
    result:    string,
    materials: { [string]: number },
    craftTime: number,
}

-- A single job sitting in a workshop queue or running now.
type CraftJob = {
    recipeId: string,
    timeLeft: number,  -- seconds remaining until completion
}

-- All state for one physical workshop.
type WorkshopState = {
    id:           string,
    workshopType: string,          -- "Weaponsmith" | "Armorer" | "AlchemyLab"
    currentJob:   CraftJob?,       -- nil when idle
    queue:        { CraftJob },    -- jobs waiting behind the active one
}

-- ── Private state ─────────────────────────────────────────────────────────────

-- Live workshops keyed by id.
local workshops: { [string]: WorkshopState } = {}

-- Town-wide material inventory (filled by loot sales, consumed by queueCraft).
local playerMaterials: { [string]: number } = {}

-- Completed items awaiting transfer to the shop (consumeOutput → EconomyService).
local craftedOutput: { [string]: number } = {}

-- ── Recipe index ──────────────────────────────────────────────────────────────
-- Convert the sequential Recipes array to a { [recipeId]: RecipeDef } map.
-- recipeId == result item id, which is how the remotes and UI reference recipes.

local recipeIndex: { [string]: RecipeDef } = {}
for _, r in Recipes do
    recipeIndex[r.result] = r :: RecipeDef
end

-- ── Workshop compatibility ────────────────────────────────────────────────────
-- Maps workshop type → the item slots that workshop can produce.
-- Drives listRecipes() and canCraft() so adding new item slots only requires
-- a data change here, not code changes throughout.

local WORKSHOP_SLOTS: { [string]: { string } } = {
    Weaponsmith = { "weapon" },
    Armorer     = { "armor", "accessory" },
    AlchemyLab  = { "consumable" },
}

-- ── Default workshops ─────────────────────────────────────────────────────────
-- Seeded at module load; TownService.registerWorkshop() adds more as the
-- player builds. Each default workshop uses a stable string id.

local DEFAULT_WORKSHOPS: { { id: string, workshopType: string } } = {
    { id = "weaponsmith_1", workshopType = "Weaponsmith" },
    { id = "armorer_1",     workshopType = "Armorer"     },
    { id = "alchemy_1",     workshopType = "AlchemyLab"  },
}

for _, def in DEFAULT_WORKSHOPS do
    workshops[def.id] = {
        id           = def.id,
        workshopType = def.workshopType,
        currentJob   = nil,
        queue        = {},
    }
end

-- ── Compatibility helper (private) ───────────────────────────────────────────

-- Returns true if the given item slot is compatible with the workshop type.
local function slotCompatible(workshopType: string, itemSlot: string): boolean
    local slots = WORKSHOP_SLOTS[workshopType]
    if not slots then return false end
    for _, s in slots do
        if s == itemSlot then return true end
    end
    return false
end

-- ── CraftingService ───────────────────────────────────────────────────────────

local CraftingService = {}

-- ── Workshop Management ───────────────────────────────────────────────────────

-- Registers a new workshop (called by TownService when a building is placed).
-- No-op if a workshop with that id already exists, so building upgrades are safe.
function CraftingService.registerWorkshop(id: string, workshopType: string)
    if not workshops[id] then
        workshops[id] = {
            id           = id,
            workshopType = workshopType,
            currentJob   = nil,
            queue        = {},
        }
    end
end

-- ── Material Inventory ────────────────────────────────────────────────────────

-- Adds qty of a material to the town inventory.
-- Called by the Market Stall / loot system when heroes sell raw drops.
function CraftingService.addMaterial(materialId: string, qty: number)
    if qty <= 0 then return end
    playerMaterials[materialId] = (playerMaterials[materialId] or 0) + qty
end

-- Returns a snapshot of the current material inventory.
-- Use for UI display; modifying the returned table has no effect.
function CraftingService.getMaterials(): { [string]: number }
    return table.clone(playerMaterials)
end

-- ── Crafted Output ────────────────────────────────────────────────────────────

-- Returns a snapshot of completed items waiting to be listed in the shop.
function CraftingService.getOutput(): { [string]: number }
    return table.clone(craftedOutput)
end

-- Removes qty of itemId from the crafted output (moves it to the shop).
-- Returns true if there was enough stock to consume.
-- Called by EconomyService or the player's "list item" action in the UI.
function CraftingService.consumeOutput(itemId: string, qty: number): boolean
    local have = craftedOutput[itemId] or 0
    if have < qty then return false end
    craftedOutput[itemId] = have - qty
    if craftedOutput[itemId] == 0 then
        craftedOutput[itemId] = nil
    end
    return true
end

-- ── Recipe Queries ────────────────────────────────────────────────────────────

-- Returns all recipes this workshop is capable of producing, based on type.
-- For example, a Weaponsmith returns only weapon recipes.
function CraftingService.listRecipes(workshopId: string): { RecipeDef }
    local ws = workshops[workshopId]
    if not ws then return {} end

    local result: { RecipeDef } = {}
    for recipeId, recipe in recipeIndex do
        local itemDef = Items[recipeId]
        if itemDef and slotCompatible(ws.workshopType, itemDef.slot) then
            table.insert(result, recipe)
        end
    end
    return result
end

-- Returns true if the town currently has all materials for a recipe
-- AND the workshop type is compatible with that recipe's output slot.
function CraftingService.canCraft(workshopId: string, recipeId: string): boolean
    local ws = workshops[workshopId]
    if not ws then return false end

    local recipe = recipeIndex[recipeId]
    if not recipe then return false end

    -- Workshop compatibility check
    local itemDef = Items[recipeId]
    if not itemDef or not slotCompatible(ws.workshopType, itemDef.slot) then
        return false
    end

    -- Material availability check
    for materialId, qty in recipe.materials do
        if (playerMaterials[materialId] or 0) < qty then
            return false
        end
    end
    return true
end

-- ── Queue Management ──────────────────────────────────────────────────────────

-- Validates the job and enqueues it if feasible.
-- Materials are deducted immediately on queueing (not on start) so the
-- player can't queue the same recipe twice on the same materials.
-- Returns true on success, false if the workshop/recipe is invalid or
-- materials are insufficient.
function CraftingService.queueCraft(workshopId: string, recipeId: string): boolean
    if not CraftingService.canCraft(workshopId, recipeId) then
        return false
    end

    local recipe = recipeIndex[recipeId]
    local ws     = workshops[workshopId]

    -- Deduct materials up-front
    for materialId, qty in recipe.materials do
        playerMaterials[materialId] = (playerMaterials[materialId] or 0) - qty
        if playerMaterials[materialId] <= 0 then
            playerMaterials[materialId] = nil
        end
    end

    -- Enqueue the job
    local job: CraftJob = {
        recipeId = recipeId,
        timeLeft = recipe.craftTime,
    }
    table.insert(ws.queue, job)
    return true
end

-- Cancels a queued job (by 1-based position in the visible queue) and
-- refunds its materials to the town inventory.
-- Position 1 = the job immediately behind the active one.
-- The currently-running job (currentJob) cannot be cancelled here.
-- Returns true on success, false if the position is invalid.
function CraftingService.cancelJob(workshopId: string, jobIndex: number): boolean
    local ws = workshops[workshopId]
    if not ws or not ws.queue[jobIndex] then return false end

    local job    = ws.queue[jobIndex]
    local recipe = recipeIndex[job.recipeId]
    if recipe then
        for materialId, qty in recipe.materials do
            playerMaterials[materialId] = (playerMaterials[materialId] or 0) + qty
        end
    end
    table.remove(ws.queue, jobIndex)
    return true
end

-- ── Tick ──────────────────────────────────────────────────────────────────────

-- Advances all active crafting queues by dt seconds.
-- Called by SimulationService at ~1 Hz (medium path).
-- When a job finishes, its output is placed in craftedOutput.
function CraftingService.tick(dt: number)
    for _, ws in workshops do
        -- Start the next queued job if the workshop is idle
        if ws.currentJob == nil and #ws.queue > 0 then
            ws.currentJob = ws.queue[1]
            table.remove(ws.queue, 1)
        end

        -- Advance the active job's timer
        local job = ws.currentJob
        if job ~= nil then
            job.timeLeft -= dt
            if job.timeLeft <= 0 then
                -- Job complete: move result to craftedOutput
                craftedOutput[job.recipeId] =
                    (craftedOutput[job.recipeId] or 0) + 1
                ws.currentJob = nil
                -- TODO: EventBus:fire("ItemCrafted", job.recipeId, ws.id)
            end
        end
    end
end

-- ── UI Helpers ────────────────────────────────────────────────────────────────

-- Returns the full queue for a workshop as a flat list:
-- index 1 = currently running job (if any), then queued jobs in order.
-- The UI should render timeLeft on index 1 as a progress bar.
function CraftingService.getQueue(workshopId: string): { CraftJob }
    local ws = workshops[workshopId]
    if not ws then return {} end

    local result: { CraftJob } = {}
    if ws.currentJob ~= nil then
        table.insert(result, ws.currentJob)
    end
    for _, job in ws.queue do
        table.insert(result, job)
    end
    return result
end

-- Returns the time remaining on the currently active job for a workshop.
-- Returns 0 if the workshop is idle. Useful for a compact progress indicator.
function CraftingService.getActiveTimeLeft(workshopId: string): number
    local ws = workshops[workshopId]
    if ws and ws.currentJob ~= nil then
        return ws.currentJob.timeLeft
    end
    return 0
end

--------------------------------------------------------------------------------
return CraftingService
