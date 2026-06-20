-- PrestigeController (LocalScript — StarterGui.PrestigeUI)
-- Client-side prestige panel: gate checklist, LP preview, upgrade tree, prestige button.

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")

local player  = Players.LocalPlayer
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local GetPrestigePreview = Remotes:WaitForChild("GetPrestigePreview") :: RemoteFunction
local GetUpgradeTree     = Remotes:WaitForChild("GetUpgradeTree") :: RemoteFunction
local RequestPrestige    = Remotes:WaitForChild("RequestPrestige") :: RemoteEvent
local RequestUpgrade     = Remotes:WaitForChild("RequestUpgrade") :: RemoteEvent
local PrestigeResult     = Remotes:WaitForChild("PrestigeResult") :: RemoteEvent

local gui = script.Parent :: ScreenGui

--------------------------------------------------------------------------------
-- Color palette
--------------------------------------------------------------------------------

local C = {
	bg        = Color3.fromRGB(18, 18, 24),
	panel     = Color3.fromRGB(28, 28, 38),
	accent    = Color3.fromRGB(218, 165, 32),
	accentDim = Color3.fromRGB(160, 120, 20),
	green     = Color3.fromRGB(60, 180, 80),
	red       = Color3.fromRGB(200, 60, 60),
	text      = Color3.fromRGB(230, 230, 230),
	textDim   = Color3.fromRGB(150, 150, 160),
	tier1     = Color3.fromRGB(100, 180, 255),
	tier2     = Color3.fromRGB(180, 120, 255),
	tier3     = Color3.fromRGB(255, 180, 60),
}

--------------------------------------------------------------------------------
-- UI builder helpers
--------------------------------------------------------------------------------

local function create(class: string, props: any): Instance
	local inst = Instance.new(class)
	for k, v in props do
		if k ~= "Parent" and k ~= "Children" then
			(inst :: any)[k] = v
		end
	end
	if props.Parent then inst.Parent = props.Parent end
	return inst
end

local function addCorner(parent: Instance, radius: number)
	create("UICorner", { CornerRadius = UDim.new(0, radius), Parent = parent })
end

local function addPadding(parent: Instance, px: number)
	create("UIPadding", {
		PaddingTop    = UDim.new(0, px),
		PaddingBottom = UDim.new(0, px),
		PaddingLeft   = UDim.new(0, px),
		PaddingRight  = UDim.new(0, px),
		Parent = parent,
	})
end

local function addStroke(parent: Instance, color: Color3, thickness: number)
	create("UIStroke", { Color = color, Thickness = thickness, Parent = parent })
end

--------------------------------------------------------------------------------
-- Build main panel (hidden by default)
--------------------------------------------------------------------------------

local overlay = create("Frame", {
	Name = "Overlay",
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 0.4,
	Visible = false,
	Parent = gui,
}) :: Frame

local mainPanel = create("Frame", {
	Name = "MainPanel",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.5, 0),
	Size = UDim2.new(0, 700, 0, 520),
	BackgroundColor3 = C.bg,
	Parent = overlay,
}) :: Frame
addCorner(mainPanel, 12)
addStroke(mainPanel, C.accent, 2)

-- Title bar
local titleBar = create("Frame", {
	Name = "TitleBar",
	Size = UDim2.new(1, 0, 0, 48),
	BackgroundColor3 = C.panel,
	Parent = mainPanel,
}) :: Frame
addCorner(titleBar, 12)

create("TextLabel", {
	Name = "Title",
	Size = UDim2.new(1, -80, 1, 0),
	Position = UDim2.new(0, 16, 0, 0),
	BackgroundTransparency = 1,
	Text = "PRESTIGE — LEGACY HALL",
	TextColor3 = C.accent,
	TextSize = 20,
	Font = Enum.Font.GothamBold,
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = titleBar,
})

local closeBtn = create("TextButton", {
	Name = "Close",
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -8, 0.5, 0),
	Size = UDim2.new(0, 32, 0, 32),
	BackgroundColor3 = C.red,
	Text = "X",
	TextColor3 = C.text,
	TextSize = 16,
	Font = Enum.Font.GothamBold,
	Parent = titleBar,
}) :: TextButton
addCorner(closeBtn, 6)

-- Content area
local content = create("Frame", {
	Name = "Content",
	Position = UDim2.new(0, 0, 0, 52),
	Size = UDim2.new(1, 0, 1, -52),
	BackgroundTransparency = 1,
	Parent = mainPanel,
}) :: Frame

-- Left panel: Gate + LP preview
local leftPanel = create("Frame", {
	Name = "LeftPanel",
	Size = UDim2.new(0.45, -8, 1, -8),
	Position = UDim2.new(0, 8, 0, 4),
	BackgroundColor3 = C.panel,
	Parent = content,
}) :: Frame
addCorner(leftPanel, 8)
addPadding(leftPanel, 10)

-- Right panel: Upgrade tree
local rightPanel = create("Frame", {
	Name = "RightPanel",
	Size = UDim2.new(0.55, -8, 1, -8),
	Position = UDim2.new(0.45, 0, 0, 4),
	BackgroundColor3 = C.panel,
	Parent = content,
}) :: Frame
addCorner(rightPanel, 8)
addPadding(rightPanel, 10)

-- ── Left: Section headers ───────────────────────────────────────────────────

create("TextLabel", {
	Name = "GateHeader",
	Size = UDim2.new(1, 0, 0, 22),
	BackgroundTransparency = 1,
	Text = "RANK-S GATE",
	TextColor3 = C.accent,
	TextSize = 14,
	Font = Enum.Font.GothamBold,
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = leftPanel,
})

local gateList = create("Frame", {
	Name = "GateList",
	Position = UDim2.new(0, 0, 0, 26),
	Size = UDim2.new(1, 0, 0, 100),
	BackgroundTransparency = 1,
	Parent = leftPanel,
}) :: Frame
create("UIListLayout", {
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 4),
	Parent = gateList,
})

create("TextLabel", {
	Name = "LPHeader",
	Position = UDim2.new(0, 0, 0, 132),
	Size = UDim2.new(1, 0, 0, 22),
	BackgroundTransparency = 1,
	Text = "LEGACY POINTS EARNED",
	TextColor3 = C.accent,
	TextSize = 14,
	Font = Enum.Font.GothamBold,
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = leftPanel,
})

local lpList = create("Frame", {
	Name = "LPList",
	Position = UDim2.new(0, 0, 0, 158),
	Size = UDim2.new(1, 0, 0, 100),
	BackgroundTransparency = 1,
	Parent = leftPanel,
}) :: Frame
create("UIListLayout", {
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 2),
	Parent = lpList,
})

local lpTotal = create("TextLabel", {
	Name = "LPTotal",
	Position = UDim2.new(0, 0, 0, 264),
	Size = UDim2.new(1, 0, 0, 28),
	BackgroundTransparency = 1,
	Text = "TOTAL: 0 LP",
	TextColor3 = C.accent,
	TextSize = 22,
	Font = Enum.Font.GothamBold,
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = leftPanel,
}) :: TextLabel

local statusLabel = create("TextLabel", {
	Name = "Status",
	Position = UDim2.new(0, 0, 0, 296),
	Size = UDim2.new(1, 0, 0, 20),
	BackgroundTransparency = 1,
	Text = "",
	TextColor3 = C.textDim,
	TextSize = 13,
	Font = Enum.Font.Gotham,
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = leftPanel,
}) :: TextLabel

local prestigeBtn = create("TextButton", {
	Name = "PrestigeButton",
	Position = UDim2.new(0, 0, 1, -50),
	Size = UDim2.new(1, 0, 0, 44),
	BackgroundColor3 = C.accentDim,
	Text = "PRESTIGE",
	TextColor3 = C.bg,
	TextSize = 18,
	Font = Enum.Font.GothamBold,
	AutoButtonColor = false,
	Parent = leftPanel,
}) :: TextButton
addCorner(prestigeBtn, 8)

-- ── Right: Upgrade tree header ──────────────────────────────────────────────

create("TextLabel", {
	Name = "UpgradeHeader",
	Size = UDim2.new(1, 0, 0, 22),
	BackgroundTransparency = 1,
	Text = "LEGACY UPGRADES",
	TextColor3 = C.accent,
	TextSize = 14,
	Font = Enum.Font.GothamBold,
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = rightPanel,
})

local lpBankLabel = create("TextLabel", {
	Name = "LPBank",
	Size = UDim2.new(1, 0, 0, 18),
	Position = UDim2.new(0, 0, 0, 22),
	BackgroundTransparency = 1,
	Text = "Available: 0 LP",
	TextColor3 = C.textDim,
	TextSize = 13,
	Font = Enum.Font.Gotham,
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = rightPanel,
}) :: TextLabel

local upgradeScroll = create("ScrollingFrame", {
	Name = "UpgradeScroll",
	Position = UDim2.new(0, 0, 0, 44),
	Size = UDim2.new(1, 0, 1, -44),
	BackgroundTransparency = 1,
	ScrollBarThickness = 4,
	ScrollBarImageColor3 = C.accent,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	Parent = rightPanel,
}) :: ScrollingFrame
create("UIListLayout", {
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 6),
	Parent = upgradeScroll,
})

--------------------------------------------------------------------------------
-- Open / Close toggle button (bottom-right corner)
--------------------------------------------------------------------------------

local toggleBtn = create("TextButton", {
	Name = "PrestigeToggle",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -12, 1, -12),
	Size = UDim2.new(0, 120, 0, 36),
	BackgroundColor3 = C.accent,
	Text = "PRESTIGE",
	TextColor3 = C.bg,
	TextSize = 14,
	Font = Enum.Font.GothamBold,
	Parent = gui,
}) :: TextButton
addCorner(toggleBtn, 8)

--------------------------------------------------------------------------------
-- Render helpers
--------------------------------------------------------------------------------

local function clearChildren(frame: Frame)
	for _, child in frame:GetChildren() do
		if child:IsA("GuiObject") then child:Destroy() end
	end
end

local tierColors = { [1] = C.tier1, [2] = C.tier2, [3] = C.tier3 }

local function renderGate(gate: { any })
	clearChildren(gateList)
	for i, req in gate do
		local color = if req.met then C.green else C.red
		local icon  = if req.met then "+" else "-"
		create("TextLabel", {
			Name = "Gate" .. i,
			Size = UDim2.new(1, 0, 0, 20),
			BackgroundTransparency = 1,
			Text = icon .. " " .. req.name .. "  (" .. req.detail .. ")",
			TextColor3 = color,
			TextSize = 13,
			Font = Enum.Font.Gotham,
			TextXAlignment = Enum.TextXAlignment.Left,
			LayoutOrder = i,
			Parent = gateList,
		})
	end
end

local function renderLP(breakdown: any)
	clearChildren(lpList)
	local lines = {
		{ "Town Fame",      breakdown.fromFame },
		{ "Legendary Heroes", breakdown.fromLegendary },
		{ "Bosses Killed",  breakdown.fromBoss },
		{ "Town Tier",      breakdown.fromTier },
	}
	for i, line in lines do
		create("TextLabel", {
			Name = "LP" .. i,
			Size = UDim2.new(1, 0, 0, 18),
			BackgroundTransparency = 1,
			Text = "  " .. line[1] .. ": +" .. line[2] .. " LP",
			TextColor3 = C.text,
			TextSize = 12,
			Font = Enum.Font.Gotham,
			TextXAlignment = Enum.TextXAlignment.Left,
			LayoutOrder = i,
			Parent = lpList,
		})
	end
	if breakdown.bonusMultiplier > 1.0 then
		create("TextLabel", {
			Name = "LPBonus",
			Size = UDim2.new(1, 0, 0, 18),
			BackgroundTransparency = 1,
			Text = "  Eternal Legacy: x" .. string.format("%.1f", breakdown.bonusMultiplier),
			TextColor3 = C.tier3,
			TextSize = 12,
			Font = Enum.Font.GothamBold,
			TextXAlignment = Enum.TextXAlignment.Left,
			LayoutOrder = 10,
			Parent = lpList,
		})
	end
	lpTotal.Text = "TOTAL: " .. breakdown.total .. " LP"
end

local function renderUpgrades(tree: { any }, currentLP: number)
	clearChildren(upgradeScroll)
	lpBankLabel.Text = "Available: " .. currentLP .. " LP"

	for i, up in tree do
		local tierColor = tierColors[up.tier] or C.text
		local card = create("Frame", {
			Name = up.id,
			Size = UDim2.new(1, 0, 0, 62),
			BackgroundColor3 = C.bg,
			LayoutOrder = up.tier * 100 + i,
			Parent = upgradeScroll,
		}) :: Frame
		addCorner(card, 6)
		addStroke(card, tierColor, 1)
		addPadding(card, 6)

		create("TextLabel", {
			Name = "Name",
			Size = UDim2.new(0.65, 0, 0, 18),
			BackgroundTransparency = 1,
			Text = up.name .. " (T" .. up.tier .. ")",
			TextColor3 = tierColor,
			TextSize = 14,
			Font = Enum.Font.GothamBold,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = card,
		})

		local lvText = "Lv " .. up.currentLevel .. "/" .. up.maxLevel
		create("TextLabel", {
			Name = "Level",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, 0),
			Size = UDim2.new(0.3, 0, 0, 18),
			BackgroundTransparency = 1,
			Text = lvText,
			TextColor3 = C.text,
			TextSize = 13,
			Font = Enum.Font.Gotham,
			TextXAlignment = Enum.TextXAlignment.Right,
			Parent = card,
		})

		create("TextLabel", {
			Name = "Desc",
			Position = UDim2.new(0, 0, 0, 20),
			Size = UDim2.new(0.7, 0, 0, 14),
			BackgroundTransparency = 1,
			Text = up.desc,
			TextColor3 = C.textDim,
			TextSize = 11,
			Font = Enum.Font.Gotham,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = card,
		})

		if up.nextCost then
			local canAfford = currentLP >= up.nextCost
			local buyBtn = create("TextButton", {
				Name = "Buy",
				AnchorPoint = Vector2.new(1, 1),
				Position = UDim2.new(1, 0, 1, 0),
				Size = UDim2.new(0, 90, 0, 26),
				BackgroundColor3 = if canAfford then C.accent else C.panel,
				Text = up.nextCost .. " LP",
				TextColor3 = if canAfford then C.bg else C.textDim,
				TextSize = 12,
				Font = Enum.Font.GothamBold,
				AutoButtonColor = canAfford,
				Parent = card,
			}) :: TextButton
			addCorner(buyBtn, 4)

			if canAfford then
				buyBtn.MouseButton1Click:Connect(function()
					RequestUpgrade:FireServer(up.id)
					task.wait(0.3)
					refreshAll()
				end)
			end
		else
			create("TextLabel", {
				Name = "Maxed",
				AnchorPoint = Vector2.new(1, 1),
				Position = UDim2.new(1, 0, 1, 0),
				Size = UDim2.new(0, 90, 0, 26),
				BackgroundTransparency = 1,
				Text = "MAXED",
				TextColor3 = C.green,
				TextSize = 12,
				Font = Enum.Font.GothamBold,
				TextXAlignment = Enum.TextXAlignment.Right,
				Parent = card,
			})
		end
	end
end

--------------------------------------------------------------------------------
-- Refresh
--------------------------------------------------------------------------------

function refreshAll()
	local preview = GetPrestigePreview:InvokeServer()
	if not preview then return end

	renderGate(preview.gate)
	renderLP(preview.lpBreakdown)

	local canDo = preview.canPrestige
	prestigeBtn.BackgroundColor3 = if canDo then C.accent else C.accentDim
	prestigeBtn.Text = if canDo then "PRESTIGE NOW" else "REQUIREMENTS NOT MET"

	statusLabel.Text = "Prestige Count: " .. (preview.prestigeCount or 0)
		.. "  |  Banked LP: " .. (preview.currentLP or 0)

	local tree = GetUpgradeTree:InvokeServer()
	if tree then
		renderUpgrades(tree, preview.currentLP or 0)
	end
end

--------------------------------------------------------------------------------
-- Events
--------------------------------------------------------------------------------

local panelOpen = false

local function togglePanel()
	panelOpen = not panelOpen
	if panelOpen then
		overlay.Visible = true
		refreshAll()
	else
		overlay.Visible = false
	end
end

toggleBtn.MouseButton1Click:Connect(togglePanel)
closeBtn.MouseButton1Click:Connect(function()
	panelOpen = false
	overlay.Visible = false
end)

prestigeBtn.MouseButton1Click:Connect(function()
	RequestPrestige:FireServer(nil)
end)

PrestigeResult.OnClientEvent:Connect(function(ok: boolean, err: string?)
	if ok then
		statusLabel.Text = "PRESTIGE SUCCESSFUL!"
		statusLabel.TextColor3 = C.green
		task.wait(1.5)
		refreshAll()
		statusLabel.TextColor3 = C.textDim
	else
		statusLabel.Text = "Failed: " .. tostring(err)
		statusLabel.TextColor3 = C.red
		task.wait(2)
		statusLabel.TextColor3 = C.textDim
		refreshAll()
	end
end)

print("[PrestigeController] loaded")