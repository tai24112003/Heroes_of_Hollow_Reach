-- UIController (LocalScript — StarterPlayerScripts)
-- Owns the hero-count label and the Spawn Hero button.
-- All visual properties are set here in code; Studio instance properties
-- are treated as disposable so failed mutate_instances calls don't matter.

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- ── UI references ─────────────────────────────────────────────────────────────
-- HeroUI is cloned from StarterGui into PlayerGui on join.

local screenGui = playerGui:WaitForChild("HeroUI", 15)

-- Hero count label
local label     = screenGui:WaitForChild("HeroLabel", 15)
label.Size                   = UDim2.new(0.28, 0, 0.06, 0)
label.Position               = UDim2.new(0.01, 0, 0.01, 0)
label.BackgroundColor3       = Color3.fromRGB(15, 15, 25)
label.BackgroundTransparency = 0.3
label.TextColor3             = Color3.fromRGB(255, 255, 255)
label.TextScaled             = true
label.Font                   = Enum.Font.GothamBold
label.Text                   = "Heroes: connecting..."
label.BorderSizePixel        = 0

-- Spawn button: use the instance cloned from StarterGui; create it if absent.
local spawnBtn = (screenGui:FindFirstChild("SpawnButton") or Instance.new("TextButton")) :: TextButton
spawnBtn.Name               = "SpawnButton"
spawnBtn.Size               = UDim2.new(0.18, 0, 0.06, 0)
spawnBtn.Position           = UDim2.new(0.01, 0, 0.09, 0)
spawnBtn.BackgroundColor3   = Color3.fromRGB(40, 120, 60)
spawnBtn.TextColor3         = Color3.fromRGB(255, 255, 255)
spawnBtn.TextScaled         = true
spawnBtn.Font               = Enum.Font.GothamBold
spawnBtn.Text               = "Spawn Hero"
spawnBtn.BorderSizePixel    = 0
spawnBtn.Parent             = screenGui   -- no-op if already parented; safe to repeat

-- ── Remotes ───────────────────────────────────────────────────────────────────

local Remotes          = ReplicatedStorage:WaitForChild("Remotes")
local GetHeroCount     = Remotes:WaitForChild("GetHeroCount")
local RequestSpawnHero = Remotes:WaitForChild("RequestSpawnHero")

-- ── Button click handler ──────────────────────────────────────────────────────
-- 1. Immediately gray out and disable the button (prevents double-fire).
-- 2. Fire the server event.
-- 3. Wait 0.6 s (server cooldown is 0.5 s; extra 0.1 s covers round-trip).
-- 4. Restore the button to its active state.

local BUTTON_COOLDOWN    = 0.6
local BTN_COLOR_ACTIVE   = Color3.fromRGB(40, 120, 60)
local BTN_COLOR_DISABLED = Color3.fromRGB(80, 80, 80)

spawnBtn.MouseButton1Click:Connect(function()
	-- Disable immediately to block re-entry during the wait.
	spawnBtn.Active           = false
	spawnBtn.Text             = "Spawning..."
	spawnBtn.BackgroundColor3 = BTN_COLOR_DISABLED

	RequestSpawnHero:FireServer()

	task.wait(BUTTON_COOLDOWN)

	-- Restore.
	spawnBtn.Text             = "Spawn Hero"
	spawnBtn.BackgroundColor3 = BTN_COLOR_ACTIVE
	spawnBtn.Active           = true
end)

-- ── Hero count poll loop ──────────────────────────────────────────────────────
-- Runs every second. pcall guards against transient server errors so the
-- loop never dies silently.

while true do
	local ok, result = pcall(function()
		return (GetHeroCount :: RemoteFunction):InvokeServer()
	end)
	if ok and result ~= nil then
		label.Text = "Heroes in town: " .. tostring(result)
	else
		label.Text = "Heroes: (error)"
		warn("[UIController] GetHeroCount poll failed: " .. tostring(result))
	end
	task.wait(1)
end
