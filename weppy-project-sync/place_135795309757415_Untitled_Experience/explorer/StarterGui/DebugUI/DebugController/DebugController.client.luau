--!strict
--------------------------------------------------------------------------------
-- StarterGui.DebugUI.DebugController
-- Professional developer debug overlay for Heroes of Hollow Reach.
--
-- Hotkeys
--   F8          Toggle entire overlay
--   F9          Toggle event log panel
--   F10         Toggle inspector panel
--   F11         Free camera (RMB look, WASD+EQ move, Shift fast, Ctrl slow)
--   F12         Dump snapshot to Output
--   [ / ]       Previous / next hero
--   ` (grave)   Focus command bar
--------------------------------------------------------------------------------

local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local UserInputService  = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player  = Players.LocalPlayer
local camera  = workspace.CurrentCamera

local Remotes            = ReplicatedStorage:WaitForChild("Remotes")
local DebugGetSnapshot   = Remotes:WaitForChild("DebugGetSnapshot")  :: RemoteFunction
local DebugGetHeroDetail = Remotes:WaitForChild("DebugGetHeroDetail") :: RemoteFunction
local DebugCommand       = Remotes:WaitForChild("DebugCommand")       :: RemoteFunction
local DebugEvent         = Remotes:WaitForChild("DebugEvent")         :: RemoteEvent

--------------------------------------------------------------------------------
-- THEME
--------------------------------------------------------------------------------
local BG         = Color3.fromRGB(12, 12, 18)
local BG_PANEL   = Color3.fromRGB(18, 20, 28)
local BG_ENTRY   = Color3.fromRGB(24, 26, 35)
local BG_INPUT   = Color3.fromRGB(10, 10, 16)
local BORDER     = Color3.fromRGB(40, 200, 220)
local BORDER_DIM = Color3.fromRGB(30, 55, 65)
local TXT        = Color3.fromRGB(195, 200, 210)
local TXT_DIM    = Color3.fromRGB(100, 105, 118)
local TXT_BRI    = Color3.fromRGB(235, 240, 250)
local ACCENT     = Color3.fromRGB(40, 200, 220)
local WARN       = Color3.fromRGB(255, 200, 50)
local ERR        = Color3.fromRGB(255, 75, 75)
local OK         = Color3.fromRGB(75, 210, 120)
local GOLD       = Color3.fromRGB(255, 215, 80)

local CAT_COL: { [string]: Color3 } = {
	Combat  = Color3.fromRGB(255, 90, 90),
	Economy = Color3.fromRGB(255, 215, 80),
	Goal    = Color3.fromRGB(140, 90, 255),
	Zone    = Color3.fromRGB(80, 200, 130),
	Hero    = Color3.fromRGB(80, 170, 255),
	System  = Color3.fromRGB(160, 165, 175),
}

local EVENT_CAT: { [string]: string } = {
	HeroKilledMonster = "Combat",  HeroDefeated = "Combat",
	HuntCompleted     = "Combat",  HeroHospitalized = "Combat",
	HeroHealed        = "Combat",
	GoldEarned = "Economy", ItemSold = "Economy", ItemEquipped = "Economy",
	ItemCrafted = "Economy", ShopPriceChanged = "Economy",
	GoalCompleted = "Goal", HeroReachedLegendary = "Goal",
	ZoneEntered = "Zone",  ZoneExited = "Zone",  DungeonCleared = "Zone",
	HeroDeparted = "Hero", HeroReturned = "Hero",
	HeroSpawned  = "Hero", HeroRecruited = "Hero",
	Prestige = "System",
}

local MONO = Font.new("rbxasset://fonts/families/RobotoMono.json")
local SANS = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium)
local BOLD = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold)

--------------------------------------------------------------------------------
-- STATE
--------------------------------------------------------------------------------
local debugOn      = false
local freeCamOn    = false
local selectedHero: string? = nil
local eventEntries: { any } = {}
local heroes: { any }       = {}
local latestSnap: any       = nil
local activeFilter          = "All"
local refreshTimer          = 0
local REFRESH_SEC           = 1.0
local MAX_LOG_SHOW          = 120

local fpsBuf = table.create(60, 0)
local fpsIdx = 0

local freeCamYaw   = 0
local freeCamPitch = 0
local freeCamPos   = Vector3.new(0, 50, 0)
local freeCamSpeed = 50
local savedCamType: Enum.CameraType? = nil

--------------------------------------------------------------------------------
-- HELPERS
--------------------------------------------------------------------------------
local gui = script.Parent :: ScreenGui

local function new(cls: string, par: Instance?, p: { [string]: any }?): any
	local o = Instance.new(cls)
	if p then for k, v in p do (o :: any)[k] = v end end
	if par then o.Parent = par end
	return o
end
local function corner(g: GuiObject, r: number?) new("UICorner", g, { CornerRadius = UDim.new(0, r or 4) }) end
local function stroke(g: GuiObject, c: Color3?, t: number?)
	new("UIStroke", g, { Color = c or BORDER_DIM, Thickness = t or 1, Transparency = 0.4 })
end
local function pad(g: GuiObject, n: number?)
	local v = n or 6
	new("UIPadding", g, {
		PaddingTop = UDim.new(0, v), PaddingBottom = UDim.new(0, v),
		PaddingLeft = UDim.new(0, v), PaddingRight = UDim.new(0, v),
	})
end

local function mkLabel(par: GuiObject, txt: string, sz: number?, col: Color3?): TextLabel
	return new("TextLabel", par, {
		BackgroundTransparency = 1, FontFace = MONO,
		Text = txt, TextColor3 = col or TXT, TextSize = sz or 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, 0, 0, 16),
	})
end

local function mkBtn(par: GuiObject, txt: string, col: Color3?, cb: () -> ()): TextButton
	local b: TextButton = new("TextButton", par, {
		BackgroundColor3 = col or ACCENT, BackgroundTransparency = 0.85,
		FontFace = SANS, Text = txt, TextColor3 = col or ACCENT, TextSize = 12,
		AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 0, 24),
		AutoButtonColor = true,
	})
	corner(b, 3); stroke(b, col or ACCENT, 1); pad(b, 4)
	b.Activated:Connect(cb)
	return b
end

local function getCat(e: string): string return EVENT_CAT[e] or "System" end
local function catCol(c: string): Color3 return CAT_COL[c] or CAT_COL.System end

local function getFps(): number
	local s, n = 0, 0
	for _, v in fpsBuf do if v > 0 then s += v; n += 1 end end
	if n == 0 then return 60 end
	return math.floor(1 / (s / n) + 0.5)
end

local function moodWord(m: number?): string
	if not m then return "?" end
	if m >= 80 then return "Happy" elseif m >= 50 then return "Content"
	elseif m >= 25 then return "Unhappy" else return "Miserable" end
end
local function moodCol(m: number?): Color3
	if not m then return TXT_DIM end
	if m >= 80 then return OK elseif m >= 50 then return TXT
	elseif m >= 25 then return WARN else return ERR end
end
local function condPct(c: number?): string
	if not c then return "—" end
	return string.format("%.0f%%", c * 100)
end
local function condCol(c: number?): Color3
	if not c then return TXT_DIM end
	if c >= 0.8 then return OK elseif c >= 0.5 then return WARN else return ERR end
end

--------------------------------------------------------------------------------
-- UI STRUCTURE
--------------------------------------------------------------------------------

-- Master (hidden until F8)
local master = new("Frame", gui, {
	Name = "Master", BackgroundTransparency = 1,
	Size = UDim2.new(1, 0, 1, 0), Visible = false,
})

-- ── STATS BAR ───────────────────────────────────────────────────────────────
local statsBar = new("Frame", master, {
	Name = "Stats", BackgroundColor3 = BG, BackgroundTransparency = 0.06,
	Size = UDim2.new(1, 0, 0, 32), Position = UDim2.new(0, 0, 0, 0),
})
corner(statsBar, 0); stroke(statsBar, BORDER, 1)
new("UIListLayout", statsBar, {
	FillDirection = Enum.FillDirection.Horizontal,
	VerticalAlignment = Enum.VerticalAlignment.Center,
	Padding = UDim.new(0, 16), SortOrder = Enum.SortOrder.LayoutOrder,
})
pad(statsBar, 6)

local titleLbl = mkLabel(statsBar, " [DEBUG]", 14, ACCENT)
titleLbl.LayoutOrder = 0; titleLbl.Size = UDim2.new(0, 68, 1, 0)
titleLbl.FontFace = BOLD

local fpsLbl = mkLabel(statsBar, "FPS —", 13, TXT)
fpsLbl.LayoutOrder = 1; fpsLbl.Size = UDim2.new(0, 56, 1, 0)

local memLbl = mkLabel(statsBar, "MEM —", 13, TXT)
memLbl.LayoutOrder = 2; memLbl.Size = UDim2.new(0, 90, 1, 0)

local tickLbl = mkLabel(statsBar, "TICK —", 13, TXT)
tickLbl.LayoutOrder = 3; tickLbl.Size = UDim2.new(0, 72, 1, 0)

local heroesLbl = mkLabel(statsBar, "H: —", 13, TXT)
heroesLbl.LayoutOrder = 4; heroesLbl.Size = UDim2.new(0, 48, 1, 0)

local townLbl = mkLabel(statsBar, "TOWN —", 13, TXT)
townLbl.LayoutOrder = 5; townLbl.Size = UDim2.new(0, 110, 1, 0)

local camLbl = mkLabel(statsBar, "", 12, TXT_DIM)
camLbl.LayoutOrder = 6; camLbl.Size = UDim2.new(0, 90, 1, 0)

local hintLbl = mkLabel(statsBar, "F8 all | F9 log | F10 insp | F11 cam | [ ] nav", 11, TXT_DIM)
hintLbl.LayoutOrder = 10; hintLbl.TextXAlignment = Enum.TextXAlignment.Right
hintLbl.Size = UDim2.new(1, -600, 1, 0)

-- ── EVENT LOG (left 42%) ────────────────────────────────────────────────────
local logPanel = new("Frame", master, {
	Name = "LogPanel", BackgroundColor3 = BG_PANEL, BackgroundTransparency = 0.04,
	Position = UDim2.new(0, 8, 0, 40),
	Size = UDim2.new(0.42, -12, 1, -88),
})
corner(logPanel, 6); stroke(logPanel, BORDER_DIM, 1)

local logTitleBar = new("Frame", logPanel, {
	BackgroundColor3 = BG, BackgroundTransparency = 0.3,
	Size = UDim2.new(1, 0, 0, 28),
})
corner(logTitleBar, 6)
mkLabel(logTitleBar, "  EVENT LOG", 13, ACCENT)

-- Filters
local filterBar = new("Frame", logPanel, {
	BackgroundTransparency = 1, Position = UDim2.new(0, 0, 0, 30),
	Size = UDim2.new(1, 0, 0, 26),
})
new("UIListLayout", filterBar, {
	FillDirection = Enum.FillDirection.Horizontal,
	Padding = UDim.new(0, 3), VerticalAlignment = Enum.VerticalAlignment.Center,
})
pad(filterBar, 2)

local FILTERS = { "All", "Combat", "Economy", "Goal", "Zone", "Hero", "System" }
local filterBtns: { TextButton } = {}

local logScroll = new("ScrollingFrame", logPanel, {
	Name = "Scroll", BackgroundTransparency = 1,
	Position = UDim2.new(0, 0, 0, 58), Size = UDim2.new(1, 0, 1, -62),
	ScrollBarThickness = 4, ScrollBarImageColor3 = ACCENT,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	ScrollingDirection = Enum.ScrollingDirection.Y, BorderSizePixel = 0,
})
new("UIListLayout", logScroll, { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 1) })
pad(logScroll, 4)

-- ── INSPECTOR (right 58%) ───────────────────────────────────────────────────
local inspPanel = new("Frame", master, {
	Name = "InspPanel", BackgroundColor3 = BG_PANEL, BackgroundTransparency = 0.04,
	Position = UDim2.new(0.42, 4, 0, 40),
	Size = UDim2.new(0.58, -12, 1, -88),
})
corner(inspPanel, 6); stroke(inspPanel, BORDER_DIM, 1)

local inspTitleBar = new("Frame", inspPanel, {
	BackgroundColor3 = BG, BackgroundTransparency = 0.3,
	Size = UDim2.new(1, 0, 0, 28),
})
corner(inspTitleBar, 6)
mkLabel(inspTitleBar, "  RUNTIME INSPECTOR", 13, ACCENT)

-- Hero tabs
local heroBar = new("ScrollingFrame", inspPanel, {
	BackgroundTransparency = 1, Position = UDim2.new(0, 0, 0, 30),
	Size = UDim2.new(1, 0, 0, 28),
	ScrollBarThickness = 0, AutomaticCanvasSize = Enum.AutomaticSize.X,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	ScrollingDirection = Enum.ScrollingDirection.X, BorderSizePixel = 0,
})
new("UIListLayout", heroBar, {
	FillDirection = Enum.FillDirection.Horizontal,
	Padding = UDim.new(0, 4), VerticalAlignment = Enum.VerticalAlignment.Center,
})
pad(heroBar, 2)

-- Detail scroll
local inspScroll = new("ScrollingFrame", inspPanel, {
	Name = "Detail", BackgroundTransparency = 1,
	Position = UDim2.new(0, 0, 0, 62), Size = UDim2.new(1, 0, 1, -108),
	ScrollBarThickness = 4, ScrollBarImageColor3 = ACCENT,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	ScrollingDirection = Enum.ScrollingDirection.Y, BorderSizePixel = 0,
})
new("UIListLayout", inspScroll, { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) })
pad(inspScroll, 6)

-- Actions bar
local actBar = new("Frame", inspPanel, {
	BackgroundColor3 = BG, BackgroundTransparency = 0.5,
	Position = UDim2.new(0, 0, 1, -42), Size = UDim2.new(1, 0, 0, 38),
})
corner(actBar, 6)
new("UIListLayout", actBar, {
	FillDirection = Enum.FillDirection.Horizontal,
	Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Center,
})
pad(actBar, 6)

-- ── COMMAND BAR (bottom) ────────────────────────────────────────────────────
local cmdBar = new("Frame", master, {
	Name = "CmdBar", BackgroundColor3 = BG, BackgroundTransparency = 0.06,
	Position = UDim2.new(0, 8, 1, -42), Size = UDim2.new(1, -16, 0, 34),
})
corner(cmdBar, 4); stroke(cmdBar, BORDER_DIM, 1)

local cmdPrompt = mkLabel(cmdBar, " >", 14, ACCENT)
cmdPrompt.Size = UDim2.new(0, 20, 1, 0); cmdPrompt.Position = UDim2.new(0, 4, 0, 0)

local cmdInput: TextBox = new("TextBox", cmdBar, {
	BackgroundTransparency = 1, FontFace = MONO,
	Text = "", PlaceholderText = "gold 5000 | lv 20 | heal | repair | goalDone | mood 90",
	PlaceholderColor3 = TXT_DIM, TextColor3 = TXT_BRI, TextSize = 13,
	TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false,
	Position = UDim2.new(0, 28, 0, 0), Size = UDim2.new(0.55, 0, 1, 0),
})

local cmdResult = mkLabel(cmdBar, "", 12, TXT_DIM)
cmdResult.Position = UDim2.new(0.58, 0, 0, 0)
cmdResult.Size = UDim2.new(0.42, -8, 1, 0)
cmdResult.TextXAlignment = Enum.TextXAlignment.Right
cmdResult.TextTruncate = Enum.TextTruncate.AtEnd

-- ── TOGGLE BUTTON (always visible) ──────────────────────────────────────────
local toggleBtn: TextButton = new("TextButton", gui, {
	Name = "Toggle", BackgroundColor3 = BG, BackgroundTransparency = 0.3,
	FontFace = MONO, Text = "[F8] DBG", TextColor3 = ACCENT, TextSize = 12,
	Size = UDim2.new(0, 74, 0, 24), Position = UDim2.new(1, -82, 0, 8),
	AutoButtonColor = true,
})
corner(toggleBtn, 4); stroke(toggleBtn, ACCENT, 1)

-- ── FPS MINI-BADGE (visible even when overlay is off) ───────────────────────
local fpsBadge = new("Frame", gui, {
	Name = "FpsBadge", BackgroundColor3 = BG, BackgroundTransparency = 0.4,
	Size = UDim2.new(0, 52, 0, 20), Position = UDim2.new(1, -82, 0, 36),
})
corner(fpsBadge, 3)
local fpsBadgeLbl = mkLabel(fpsBadge, "— fps", 11, TXT_DIM)
fpsBadgeLbl.TextXAlignment = Enum.TextXAlignment.Center
fpsBadgeLbl.Size = UDim2.new(1, 0, 1, 0)

--------------------------------------------------------------------------------
-- BUILD FILTER BUTTONS
--------------------------------------------------------------------------------
for i, name in FILTERS do
	local c = if name == "All" then ACCENT else (CAT_COL[name] or TXT_DIM)
	local btn = mkBtn(filterBar, name, c, function()
		activeFilter = name
		for j, fb in filterBtns do
			fb.BackgroundTransparency = if j == i then 0.55 else 0.9
		end
		renderLog()
	end)
	btn.LayoutOrder = i; btn.Size = UDim2.new(0, 0, 0, 20); btn.TextSize = 11
	filterBtns[i] = btn
end
if filterBtns[1] then filterBtns[1].BackgroundTransparency = 0.55 end

--------------------------------------------------------------------------------
-- BUILD ACTION BUTTONS
--------------------------------------------------------------------------------
local function cmdAct(cmd: string, extra: { [string]: any }?)
	if not selectedHero then
		cmdResult.Text = "Select a hero first"; cmdResult.TextColor3 = WARN
		return
	end
	local args: any = { heroId = selectedHero }
	if extra then for k, v in extra do (args :: any)[k] = v end end
	local ok, res = pcall(function() return DebugCommand:InvokeServer(cmd, args) end)
	if ok and res then
		cmdResult.Text = res.msg or ""
		cmdResult.TextColor3 = if res.ok then OK else ERR
	end
end

mkBtn(actBar, "+1K Gold", GOLD,     function() cmdAct("addGold", { amount = 1000 }) end).LayoutOrder = 1
mkBtn(actBar, "Heal",     OK,       function() cmdAct("heal") end).LayoutOrder = 2
mkBtn(actBar, "Lv +5",    ACCENT,   function()
	if not selectedHero or not latestSnap then return end
	for _, h in latestSnap.heroes do
		if h.id == selectedHero then
			cmdAct("setLevel", { level = (h.level or 1) + 5 }); break
		end
	end
end).LayoutOrder = 3
mkBtn(actBar, "Goal Done", Color3.fromRGB(140, 90, 255), function() cmdAct("completeGoal") end).LayoutOrder = 4
mkBtn(actBar, "Repair",   WARN,     function() cmdAct("repairGear") end).LayoutOrder = 5
mkBtn(actBar, "New Goal", Color3.fromRGB(140, 90, 255), function() cmdAct("assignGoal") end).LayoutOrder = 6

--------------------------------------------------------------------------------
-- RENDER: EVENT LOG
--------------------------------------------------------------------------------
function renderLog()
	for _, ch in logScroll:GetChildren() do
		if ch:IsA("Frame") then ch:Destroy() end
	end

	local filtered: { any } = {}
	for _, e in eventEntries do
		if activeFilter == "All" or getCat(e.event) == activeFilter then
			table.insert(filtered, e)
		end
	end

	local start = math.max(1, #filtered - MAX_LOG_SHOW + 1)
	for i = start, #filtered do
		local e = filtered[i]
		local cat = getCat(e.event)
		local cc  = catCol(cat)

		local row = new("Frame", logScroll, {
			BackgroundColor3 = BG_ENTRY, BackgroundTransparency = 0.3,
			Size = UDim2.new(1, -8, 0, 20), LayoutOrder = i,
		})
		corner(row, 3)

		local tag = new("TextLabel", row, {
			BackgroundColor3 = cc, BackgroundTransparency = 0.78,
			FontFace = MONO, Text = string.sub(cat, 1, 4):upper(),
			TextColor3 = cc, TextSize = 10,
			Size = UDim2.new(0, 38, 0, 16),
			Position = UDim2.new(0, 4, 0.5, -8),
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		corner(tag, 2)

		new("TextLabel", row, {
			BackgroundTransparency = 1, FontFace = MONO,
			Text = string.format("%.1fs", e.t or 0),
			TextColor3 = TXT_DIM, TextSize = 11,
			Size = UDim2.new(0, 48, 1, 0), Position = UDim2.new(0, 46, 0, 0),
			TextXAlignment = Enum.TextXAlignment.Right,
		})

		new("TextLabel", row, {
			BackgroundTransparency = 1, FontFace = MONO,
			Text = e.event .. (if e.detail and e.detail ~= "" then "  " .. e.detail else ""),
			TextColor3 = TXT, TextSize = 12,
			Size = UDim2.new(1, -104, 1, 0), Position = UDim2.new(0, 100, 0, 0),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
	end

	task.defer(function()
		logScroll.CanvasPosition = Vector2.new(0, logScroll.AbsoluteCanvasSize.Y)
	end)
end

--------------------------------------------------------------------------------
-- RENDER: HERO SELECTOR TABS
--------------------------------------------------------------------------------
local function renderHeroTabs()
	for _, ch in heroBar:GetChildren() do
		if ch:IsA("TextButton") then ch:Destroy() end
	end
	for i, h in heroes do
		local sel = h.id == selectedHero
		local sc  = if h.state == "Hospitalized" then ERR
			elseif h.state == "Hunting" then WARN
			elseif h.state == "Idle" then OK
			else TXT_DIM

		local b: TextButton = new("TextButton", heroBar, {
			BackgroundColor3 = if sel then ACCENT else BG_ENTRY,
			BackgroundTransparency = if sel then 0.7 else 0.5,
			FontFace = SANS,
			Text = string.format("%s L%d", h.name or "?", h.level or 0),
			TextColor3 = if sel then TXT_BRI else sc,
			TextSize = 11, AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.new(0, 0, 0, 22), LayoutOrder = i,
		})
		corner(b, 3); stroke(b, if sel then ACCENT else BORDER_DIM, 1); pad(b, 4)
		b.Activated:Connect(function()
			selectedHero = h.id; renderHeroTabs(); renderInspector()
		end)
	end
end

--------------------------------------------------------------------------------
-- RENDER: INSPECTOR DETAIL
--------------------------------------------------------------------------------
function renderInspector()
	for _, ch in inspScroll:GetChildren() do
		if ch:IsA("Frame") or ch:IsA("TextLabel") then ch:Destroy() end
	end

	if not selectedHero then
		local l = mkLabel(inspScroll, "  Select a hero to inspect", 14, TXT_DIM)
		l.LayoutOrder = 0
		return
	end

	local hero: any = nil
	if latestSnap then
		for _, h in latestSnap.heroes do
			if h.id == selectedHero then hero = h; break end
		end
	end
	if not hero then
		mkLabel(inspScroll, "  Hero not in snapshot", 13, ERR).LayoutOrder = 0
		return
	end

	-- Fetch full detail
	pcall(function()
		local d = DebugGetHeroDetail:InvokeServer(selectedHero)
		if d then hero = d end
	end)

	local ord = 0
	local function section(title: string)
		ord += 1
		local l = mkLabel(inspScroll, "── " .. title .. " ──", 12, ACCENT)
		l.LayoutOrder = ord; l.Size = UDim2.new(1, 0, 0, 22)
	end
	local function row(key: string, val: string, vc: Color3?)
		ord += 1
		local f = new("Frame", inspScroll, {
			BackgroundColor3 = if ord % 2 == 0 then BG_ENTRY else BG_PANEL,
			BackgroundTransparency = 0.35,
			Size = UDim2.new(1, -4, 0, 20), LayoutOrder = ord,
		})
		corner(f, 2)
		new("TextLabel", f, {
			BackgroundTransparency = 1, FontFace = MONO,
			Text = key, TextColor3 = TXT_DIM, TextSize = 12,
			Size = UDim2.new(0.38, 0, 1, 0), Position = UDim2.new(0, 8, 0, 0),
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		new("TextLabel", f, {
			BackgroundTransparency = 1, FontFace = MONO,
			Text = val, TextColor3 = vc or TXT_BRI, TextSize = 12,
			Size = UDim2.new(0.58, 0, 1, 0), Position = UDim2.new(0.40, 0, 0, 0),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
	end

	section("IDENTITY")
	row("Name",        tostring(hero.name), TXT_BRI)
	row("ID",          tostring(hero.id),   TXT_DIM)
	row("Class",       tostring(hero.class), Color3.fromRGB(80, 170, 255))
	row("Level",       tostring(hero.level or 0), ACCENT)
	row("Personality", tostring(hero.personality or "?"))
	if hero.traits then
		row("Traits", table.concat(hero.traits, ", "))
	end
	if hero.isLegacy then row("Legacy", "YES", GOLD) end

	section("VITALS")
	local maxHp = hero.maxHp or (hero.stats and hero.stats.maxHp) or 100
	local hpR   = if hero.hp and type(maxHp) == "number" and maxHp > 0 then hero.hp / maxHp else 1
	row("HP",    string.format("%s / %s", tostring(hero.hp or "?"), tostring(maxHp)),
		if hpR >= 0.6 then OK elseif hpR >= 0.3 then WARN else ERR)
	row("Mood",  string.format("%s (%s)", tostring(hero.mood or "?"), moodWord(hero.mood)), moodCol(hero.mood))
	row("Gold",  tostring(hero.gold or 0), GOLD)
	row("State", tostring(hero.state or "?"),
		if hero.state == "Hospitalized" then ERR
		elseif hero.state == "Hunting" then WARN
		elseif hero.state == "Idle" then OK else TXT)
	row("Zone", tostring(hero.zone or "Town"))

	section("EQUIPMENT")
	if hero.weapon then
		row("Weapon", tostring(hero.weapon.name or hero.weapon.id or "?"))
		row("  Condition", condPct(hero.weapon.condition), condCol(hero.weapon.condition))
	else
		row("Weapon", "none", TXT_DIM)
	end
	if hero.armor then
		row("Armor", tostring(hero.armor.name or hero.armor.id or "?"))
		row("  Condition", condPct(hero.armor.condition), condCol(hero.armor.condition))
	else
		row("Armor", "none", TXT_DIM)
	end

	section("GOALS")
	if hero.goals and #hero.goals > 0 then
		for _, g in hero.goals do
			local pct = if g.target > 0 then math.floor(g.progress / g.target * 100) else 0
			row(tostring(g.type or g.key),
				string.format("%d/%d (%d%%)", g.progress, g.target, pct),
				if pct >= 90 then OK elseif pct >= 50 then WARN else TXT)
			row("  Flavor", tostring(g.flavorActive or "—"), TXT_DIM)
		end
	else
		row("Goals", "none active", TXT_DIM)
	end

	if hero.stats then
		section("RAW STATS")
		for k, v in hero.stats :: any do
			row(tostring(k), tostring(v))
		end
	end
end

--------------------------------------------------------------------------------
-- COMMAND INPUT
--------------------------------------------------------------------------------
cmdInput.FocusLost:Connect(function(enter: boolean)
	if not enter then return end
	local raw = cmdInput.Text
	if raw == "" then return end

	local parts = string.split(raw, " ")
	local cmd   = parts[1]
	local args: any = { heroId = selectedHero }

	if cmd == "gold"   or cmd == "addGold" then cmd = "addGold";    args.amount = tonumber(parts[2]) or 1000
	elseif cmd == "lv"    or cmd == "level"   then cmd = "setLevel";   args.level  = tonumber(parts[2]) or 10
	elseif cmd == "mood"                       then cmd = "setMood";    args.mood   = tonumber(parts[2]) or 80
	elseif cmd == "heal"                       then cmd = "heal"
	elseif cmd == "goalDone"                   then cmd = "completeGoal"
	elseif cmd == "repair"                     then cmd = "repairGear"
	elseif cmd == "newGoal"                    then cmd = "assignGoal"
	elseif cmd == "clear" then
		eventEntries = {}; renderLog()
		cmdResult.Text = "Log cleared"; cmdResult.TextColor3 = OK
		cmdInput.Text = ""; return
	end

	local ok, res = pcall(function() return DebugCommand:InvokeServer(cmd, args) end)
	if ok and res then
		cmdResult.Text = res.msg or ""
		cmdResult.TextColor3 = if res.ok then OK else ERR
	else
		cmdResult.Text = "ERR: " .. tostring(res)
		cmdResult.TextColor3 = ERR
	end
	cmdInput.Text = ""
end)

--------------------------------------------------------------------------------
-- CAMERA
--------------------------------------------------------------------------------
local function toggleFreeCam()
	if not camera then return end
	if freeCamOn then
		camera.CameraType = savedCamType or Enum.CameraType.Custom
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		freeCamOn = false
		camLbl.Text = ""
	else
		savedCamType = camera.CameraType
		camera.CameraType = Enum.CameraType.Scriptable
		freeCamPos = camera.CFrame.Position
		local look = camera.CFrame.LookVector
		freeCamYaw   = math.atan2(-look.X, -look.Z)
		freeCamPitch = math.asin(math.clamp(look.Y, -0.99, 0.99))
		freeCamOn = true
		camLbl.Text = "FREE CAM"; camLbl.TextColor3 = OK
	end
end

local function updateFreeCam(dt: number)
	if not freeCamOn or not camera then return end

	if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
		local delta = UserInputService:GetMouseDelta()
		freeCamYaw   -= delta.X * 0.003
		freeCamPitch  = math.clamp(freeCamPitch - delta.Y * 0.003, -1.48, 1.48)
	else
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	end

	local rot = CFrame.Angles(0, freeCamYaw, 0) * CFrame.Angles(freeCamPitch, 0, 0)

	local move = Vector3.zero
	if UserInputService:IsKeyDown(Enum.KeyCode.W) then move += Vector3.new(0, 0, -1) end
	if UserInputService:IsKeyDown(Enum.KeyCode.S) then move += Vector3.new(0, 0,  1) end
	if UserInputService:IsKeyDown(Enum.KeyCode.A) then move += Vector3.new(-1, 0, 0) end
	if UserInputService:IsKeyDown(Enum.KeyCode.D) then move += Vector3.new( 1, 0, 0) end
	if UserInputService:IsKeyDown(Enum.KeyCode.E) then move += Vector3.new(0,  1, 0) end
	if UserInputService:IsKeyDown(Enum.KeyCode.Q) then move += Vector3.new(0, -1, 0) end

	local spd = freeCamSpeed
	if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)   then spd *= 3   end
	if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then spd *= 0.25 end

	if move.Magnitude > 0 then
		freeCamPos += rot:VectorToWorldSpace(move.Unit * spd * dt)
	end
	camera.CFrame = CFrame.new(freeCamPos) * rot
end

--------------------------------------------------------------------------------
-- REFRESH
--------------------------------------------------------------------------------
local function refresh()
	local ok, snap = pcall(function() return DebugGetSnapshot:InvokeServer() end)
	if not ok or not snap then return end

	latestSnap = snap
	heroes     = snap.heroes or {}

	if not selectedHero and #heroes > 0 then
		selectedHero = heroes[1].id
	end

	local fps = getFps()
	fpsLbl.Text = string.format("FPS %d", fps)
	fpsLbl.TextColor3 = if fps >= 50 then OK elseif fps >= 30 then WARN else ERR

	fpsBadgeLbl.Text = string.format("%d fps", fps)
	fpsBadgeLbl.TextColor3 = fpsLbl.TextColor3

	memLbl.Text = string.format("MEM %.1f MB", snap.memoryMB or 0)
	memLbl.TextColor3 = if (snap.memoryMB or 0) < 256 then TXT
		elseif (snap.memoryMB or 0) < 512 then WARN else ERR

	tickLbl.Text = string.format("TICK %d Hz", snap.tickRate or 0)
	tickLbl.TextColor3 = if (snap.tickRate or 0) >= 55 then OK
		elseif (snap.tickRate or 0) >= 40 then WARN else ERR

	heroesLbl.Text = string.format("H: %d", snap.heroCount or 0)
	townLbl.Text   = string.format("TOWN Lv%d [%s] F:%d",
		snap.townLevel or 0, snap.townRank or "?", snap.townFame or 0)

	renderHeroTabs()
	renderInspector()
end

--------------------------------------------------------------------------------
-- TOGGLE
--------------------------------------------------------------------------------
local function setDebug(on: boolean)
	debugOn = on
	master.Visible  = on
	toggleBtn.Text  = if on then "[F8] HIDE" else "[F8] DBG"
	toggleBtn.TextColor3 = if on then OK else ACCENT
	if on then refresh(); renderLog() end
end

toggleBtn.Activated:Connect(function() setDebug(not debugOn) end)

--------------------------------------------------------------------------------
-- LIVE EVENT STREAM
--------------------------------------------------------------------------------
DebugEvent.OnClientEvent:Connect(function(entry: any)
	table.insert(eventEntries, entry)
	if #eventEntries > 500 then table.remove(eventEntries, 1) end
	if debugOn then renderLog() end
end)

--------------------------------------------------------------------------------
-- HOTKEYS
--------------------------------------------------------------------------------
UserInputService.InputBegan:Connect(function(input: InputObject, gpe: boolean)
	if gpe then return end

	local kc = input.KeyCode
	if kc == Enum.KeyCode.F8 then
		setDebug(not debugOn)
	elseif kc == Enum.KeyCode.F9 then
		if not debugOn then setDebug(true) end
		logPanel.Visible = not logPanel.Visible
	elseif kc == Enum.KeyCode.F10 then
		if not debugOn then setDebug(true) end
		inspPanel.Visible = not inspPanel.Visible
	elseif kc == Enum.KeyCode.F11 then
		toggleFreeCam()
	elseif kc == Enum.KeyCode.F12 then
		print("════════ DEBUG SNAPSHOT ════════")
		if latestSnap then
			for k, v in latestSnap :: any do
				if type(v) ~= "table" then print(string.format("  %s = %s", tostring(k), tostring(v))) end
			end
			print(string.format("  heroes: %d | events buffered: %d", #heroes, #eventEntries))
		end
		print("════════════════════════════════")
	elseif kc == Enum.KeyCode.Grave then
		cmdInput:CaptureFocus()
	elseif debugOn then
		if kc == Enum.KeyCode.LeftBracket then
			for i, h in heroes do
				if h.id == selectedHero and i > 1 then
					selectedHero = heroes[i - 1].id
					renderHeroTabs(); renderInspector(); break
				end
			end
		elseif kc == Enum.KeyCode.RightBracket then
			for i, h in heroes do
				if h.id == selectedHero and i < #heroes then
					selectedHero = heroes[i + 1].id
					renderHeroTabs(); renderInspector(); break
				end
			end
		end
	end
end)

--------------------------------------------------------------------------------
-- MAIN LOOP
--------------------------------------------------------------------------------
RunService.RenderStepped:Connect(function(dt: number)
	fpsIdx = (fpsIdx % 60) + 1
	fpsBuf[fpsIdx] = dt

	if freeCamOn then updateFreeCam(dt) end

	if debugOn then
		refreshTimer += dt
		if refreshTimer >= REFRESH_SEC then
			refreshTimer = 0
			refresh()
		end
	end

	-- Update mini FPS badge even when overlay is off
	if not debugOn and fpsIdx % 30 == 0 then
		local fps = getFps()
		fpsBadgeLbl.Text = string.format("%d fps", fps)
		fpsBadgeLbl.TextColor3 = if fps >= 50 then OK elseif fps >= 30 then WARN else ERR
	end
end)

-- Seed event log from server
task.spawn(function()
	local ok, res = pcall(function() return DebugCommand:InvokeServer("getEventLog", { count = 50 }) end)
	if ok and res and res.ok and res.events then
		eventEntries = res.events
	end
end)