# v1405 source pack 31

Dated Nov 29, 2026 reference, exported Nov 29. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0346-part-1

Path: `StarterGui/SOPClientScripts/RoundUILocalScript.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `89761c3e2acdabca9c659ebf83e4e0465cc1398c986cb9363e439534edea9d6a`.

````lua
-- StarterGui.RoundUILocalScript
-- Comprehensive Pet Simulator / Blade Ball styled Round HUD & Match GUI System

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
-- QuietHUD (Tab, helper #10, Nov 10 2026; owner Nov 9 10:57 PM: the big "You knocked off" text is "so big and incessant and the
-- kill cam is Alr there and so is the top right kill count"): with ReplicatedStorage.QuietHUD (BoolValue) true or missing, the
-- ELIMINATED! / FINAL 3! / FINAL 2! ribbons are off and the top-right kill feed is smaller (max 4 lines). UNDO: set QuietHUD.Value = false.
local function quietHUD() local q = RS:FindFirstChild("QuietHUD") return not (q and q:IsA("BoolValue") and q.Value == false) end
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local SoundManager = require(RS:WaitForChild("SoundManager", 8))
local function sfx(name, vol)
	pcall(function() SoundManager:playSFX(name, vol or 0.5) end)
end
-- v287 whole-game sound pass: the round moments get real stingers from ReplicatedStorage.SOPAudio (3-2-1 that climbs, GO! +
-- whistle, FINAL 2 drum roll, SUDDEN DEATH charge, water rumble, a win stinger with a crowd only for the winner and a
-- softer lose sting for everyone else, a swoosh back to the lobby). Without SOPAudio the old sound plays.
local SOPA = nil
pcall(function() local m = RS:FindFirstChild("SOPAudio") if m then SOPA = require(m) end end)
local function roundSnd(action, text, oldName, oldVol)
	local ok, handled = false, false
	if SOPA then ok, handled = pcall(SOPA.round, action, text) end
	if not (ok and handled) and oldName then sfx(oldName, oldVol) end
end

local player = Players.LocalPlayer
if not player then return end
local pg = player:WaitForChild("PlayerGui", 10)
if not pg then return end

-- Clean up any old instances
pcall(function()
	local old = pg:FindFirstChild("RoundUI")
	if old then old:Destroy() end
end)

local screen = Instance.new("ScreenGui")
screen.Name = "RoundUI"
screen.ResetOnSpawn = false
screen.IgnoreGuiInset = true
screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screen.DisplayOrder = 50
screen.Parent = pg

-- device adaptation (Tab): HUD pop-ins are multiplied by the device HUD scale
local DP = require(RS:WaitForChild("DeviceProfile"))
local okHP_, HP_ = pcall(function() return require(game:GetService("ReplicatedStorage"):WaitForChild("HudPlan", 10)) end)
local function gfx() return okHP_ and HP_ ~= nil and HP_.on() end -- GuiFixNov11b (task e3b33d95): the HUD screen plan (ReplicatedStorage.HudPlan)
local function HS() return DP.HudScale end
local function WF() return DP.panelFactor(560, 420) end
-- the intermission banner: a bit smaller on phones, and dropped below the top bar when the screen is too
-- narrow for it to clear the HUD's top-row buttons (daily rewards / index / etc.)
local function HB() return HS() * (DP.IsPhone and 0.85 or 1) end
local BHB_ -- (defined below; the one-line phone card's scale)
local function BY()
	-- GuiFixNov11b: the card sits IN Roblox's top-bar row (16 px down, as before) unless that row already holds one of our
	-- things across the card's width (the lobby's Daily / Index / Free Rolls strip, the cash box, the trophy) or Roblox's own
	-- buttons; then it sits just UNDER the row. Measured from the real rects, the card's real drawn width.
	if gfx() then
		local ok, y = pcall(function()
			local bfv = RS:FindFirstChild("BugfixNov11")
			local compact = bfv ~= nil and bfv:IsA("BoolValue") and bfv.Value == true and (DP.IsPhone == true or ((DP.Viewport and DP.Viewport.Y) or 720) < 600)
			local w = (compact and 400 or 480) * ((BHB_ and BHB_()) or HB())
			local sp, ss = screen.AbsolutePosition, screen.AbsoluteSize
			local cx = sp.X + ss.X / 2
			local l, r = cx - w / 2 - 8, cx + w / 2 + 8
			local bx0, by = HP_.band()
			local top = 16
			if l < bx0 then top = by + 6 end
			for _, it in ipairs(HP_.bandItems()) do if it[1] < r and it[3] > l then top = by + 6 break end end
			local _, ly = HP_.toLocal(screen, 0, top)
			return ly - 16
		end)
		if ok and type(y) == "number" then return y end
	end
	local w = 480 * HB()
	local left = DP.Viewport.X / 2 - w / 2
	local y = 0
	if left < 390 + DP.Safe.Left then y = math.max(0, DP.TopInset + 6 - 16) end
	-- measured: keep the banner clear of the lobby HUD's top-row buttons (daily rewards / index /
	-- brainrot) wherever they really are on this screen, with an 8pt gap
	pcall(function()
		local hud = DP.gui(pg, "HUD")
		if not (hud and hud.Enabled) then return end
		local sp, ss = screen.AbsolutePosition, screen.AbsoluteSize
		local l = sp.X + ss.X / 2 - w / 2
		local r = sp.X + ss.X / 2 + w / 2
		for _, c in ipairs(hud:GetChildren()) do
			if c:IsA("GuiButton") and c.Visible and c.AbsoluteSize.Y > 4 and c.AbsoluteSize.Y < 120 then
				local p, sz = c.AbsolutePosition, c.AbsoluteSize
				if p.Y - sp.Y < 150 and p.X < r and p.X + sz.X > l then
					y = math.max(y, p.Y + sz.Y - sp.Y + 8 - 16)
				end
			end
		end
	end)
	return y
end

-- ===== HELPER CONSTRUCTORS =====
-- v235 (Tab, lane A): no Roblox emoji in RoundUI any more. Icons are the game's custom set (ReplicatedStorage.SOPIcons).
local okSOPIcons, SOPIcons = pcall(function() return require(game:GetService("ReplicatedStorage"):WaitForChild("SOPIcons", 5)) end)
local function sopIcon(name) if okSOPIcons and SOPIcons then return SOPIcons.get(name) end return "" end
local function new(className, props, children)
	local inst = Instance.new(className)
	for prop, val in pairs(props or {}) do
		inst[prop] = val
	end
	for _, child in ipairs(children or {}) do
		child.Parent = inst
	end
	return inst
end

local function corner(parent, radius)
	return new("UICorner", {
		CornerRadius = UDim.new(0, radius or 16),
		Parent = parent,
	})
end

local function stroke(parent, thickness, color, mode)
	return new("UIStroke", {
		Thickness = thickness or 4,
		Color = color or Color3.fromRGB(17, 17, 21),
		ApplyStrokeMode = mode or Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Round,
		Parent = parent,
	})
end

local function textStroke(parent, thickness, color)
	return stroke(parent, thickness or 3.5, color or Color3.fromRGB(0, 0, 0), Enum.ApplyStrokeMode.Contextual)
end

local function gradient(parent, keypoints, rotation)
	local pts = {}
	for idx, entry in ipairs(keypoints) do
		pts[idx] = ColorSequenceKeypoint.new(entry[1], entry[2])
	end
	return new("UIGradient", {
		Color = ColorSequence.new(pts),
		Rotation = rotation or 90,
		Parent = parent,
	})
end

local function animateButton(button, normalScale, hoverScale, clickScale)
	normalScale = normalScale or 1
	hoverScale = hoverScale or 1.05
	clickScale = clickScale or 0.92
	
	local scale = button:FindFirstChildOfClass("UIScale") or new("UIScale", {
		Scale = normalScale,
		Parent = button,
	})
	
	button.MouseEnter:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Scale = hoverScale,
		}):Play()
	end)
	
	button.MouseLeave:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Scale = normalScale,
		}):Play()
	end)
	
	button.MouseButton1Down:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.07, Enum.EasingStyle.Quad), {
			Scale = clickScale,
		}):Play()
	end)
	
	button.MouseButton1Up:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Scale = hoverScale,
		}):Play()
	end)
	
	return scale
end

local function createRays(parent, color, transparency, rotationSpeed)
	local rays = new("ImageLabel", {
		Name = "Sunburst",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(2.5, 2.5),
		BackgroundTransparency = 1,
		Image = "rbxassetid://135083906498742",
		ImageColor3 = color or Color3.fromRGB(255, 255, 255),
		ImageTransparency = transparency or 0.75,
		ZIndex = parent.ZIndex,
		Parent = parent,
	})
	rotationSpeed = rotationSpeed or 24
	TweenService:Create(rays, TweenInfo.new(rotationSpeed, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), {
		Rotation = 360,
	}):Play()
	return rays
end

-- =========================================================================
-- 1. TOP INTERMISSION & STARTING BANNER (PET SIM HEADER CARD)
-- =========================================================================
local bannerShadow = new("Frame", {
	Name = "BannerShadow",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 20),
	Size = UDim2.new(0, 360, 0, 84),
	BackgroundColor3 = Color3.fromRGB(0, 0, 0),
	BackgroundTransparency = 0.5,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 10,
	Parent = screen,
})
corner(bannerShadow, 22)

local bannerFrame = new("Frame", {
	Name = "IntermissionBar",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 16),
	Size = UDim2.new(0, 480, 0, 140),
	BackgroundColor3 = Color3.fromRGB(255, 255, 255),
	BorderSizePixel = 0,
	ClipsDescendants = false,
	Visible = false,
	ZIndex = 11,
	Parent = screen,
})
corner(bannerFrame, 22)
stroke(bannerFrame, 5, Color3.fromRGB(17, 17, 21))

local bannerScale = new("UIScale", {
	Scale = HB(),
	Parent = bannerFrame,
})

local bannerHeader = new("Frame", {
	Name = "Header",
	Position = UDim2.fromOffset(6, 6),
	Size = UDim2.new(1, -12, 0, 36),
	BackgroundColor3 = Color3.fromRGB(40, 180, 255),
	BorderSizePixel = 0,
	ClipsDescendants = true,
	ZIndex = 12,
	Parent = bannerFrame,
})
corner(bannerHeader, 16)
stroke(bannerHeader, 3.5, Color3.fromRGB(17, 17, 21))
local headerGrad = gradient(bannerHeader, {
	{0, Color3.fromRGB(110, 215, 255)},
	{1, Color3.fromRGB(30, 145, 245)},
})
createRays(bannerHeader, Color3.fromRGB(255, 255, 255), 0.72, 20)

local barTitle = new("TextLabel", {
	Name = "TitleText",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.new(1, -20, 1, 0),
	BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne,
	Text = "INTERMISSION",
	TextColor3 = Color3.fromRGB(255, 255, 255),
	TextSize = 20,
	TextXAlignment = Enum.TextXAlignment.Center,
	ZIndex = 13,
	Parent = bannerHeader,
})
textStroke(barTitle, 3.5, Color3.fromRGB(15, 15, 20))

local barMsg = new("TextLabel", {
	Name = "MsgText",
	Position = UDim2.new(0, 14, 0, 46),
	Size = UDim2.new(1, -28, 0, 36),
	BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne,
	Text = "Starting in 15...",
	TextColor3 = Color3.fromRGB(35, 40, 50),
	TextSize = 24,
	TextScaled = false,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 12,
	Parent = bannerFrame,
})
new("UITextSizeConstraint", {
	MaxTextSize = 24,
	MinTextSize = 14,
	Parent = barMsg,
})

local skipBtn = new("TextButton", {
	Name = "SkipBtn",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 88),
	Size = UDim2.new(0, 180, 0, 38),
	BackgroundColor3 = Color3.fromRGB(255, 190, 20),
	BorderSizePixel = 0,
	Font = Enum.Font.FredokaOne,
	Text = "SKIP (0/1)",
	TextColor3 = Color3.fromRGB(255, 255, 255),
	TextSize = 18,
	AutoButtonColor = false,
	ZIndex = 15,
	Parent = bannerFrame,
})
corner(skipBtn, 16)
stroke(skipBtn, 4, Color3.fromRGB(17, 17, 21))
textStroke(skipBtn, 3.5, Color3.fromRGB(17, 17, 21))
gradient(skipBtn, {
	{0, Color3.fromRGB(255, 220, 60)},
	{1, Color3.fromRGB(255, 160, 10)},
})
animateButton(skipBtn)

-- v(Nov 11 bugfix, the owner 8:16 AM: the "ROUND STARTING IN X" card is way too big on phones and covers other GUIs): with
-- ReplicatedStorage BoolValue BugfixNov11 on, on a phone / any screen under 600 px tall the card becomes ONE compact line at the
-- top centre: white panel, navy FredokaOne "Round starting in 7" (or the intermission words), the SKIP pill small on the right,
-- no header strip or corner badge, scaled by the screen's height (about 0.5-0.75 of the PC card). PC / tablets keep the old card.
-- Off: as before.
local function bfOn() local v = game:GetService("ReplicatedStorage"):FindFirstChild("BugfixNov11") return v ~= nil and v:IsA("BoolValue") and v.Value == true end
local function bCompact()
	if not bfOn() then return false end
	local vy = (DP.Viewport and DP.Viewport.Y) or 720
	return DP.IsPhone == true or vy < 600
end
local function BHB()
	if not bCompact() then return HB() end
	local vy = (DP.Viewport and DP.Viewport.Y) or 720
	return math.clamp(vy / 560, 0.55, 0.78)
end
BHB_ = BHB
local bOrig = nil
local bLineBusy = false
local function bLine()
	local t = barTitle.Text or ""
	local m = barMsg.Text or ""
	local n = string.match(m, "(%d+)")
	if t == "ROUND STARTING!" and n then return "Round starting in " .. n end
	return m
end
local bApplying = false
local function applyCompact()
	if bApplying then return end
	bApplying = true
	if not bOrig then
		bOrig = { size = bannerFrame.Size, mpos = barMsg.Position, msize = barMsg.Size, malign = barMsg.TextXAlignment,
			spos = skipBtn.Position, ssize = skipBtn.Size, sanchor = skipBtn.AnchorPoint, stext = skipBtn.TextSize, ssz = bannerShadow.Size }
	end
	local on = bCompact()
	local badge = bannerFrame:FindFirstChild("PillarBadge")
	if on then
		local W, H = 400, 54
		bannerFrame.Size = UDim2.fromOffset(W, H)
		bannerShadow.Size = UDim2.fromOffset(W, H)
		bannerHeader.Visible = false
		if badge then badge.Visible = false end
		local skipW = skipBtn.Visible and 104 or 0
		barMsg.TextXAlignment = Enum.TextXAlignment.Center
		barMsg.Position = UDim2.fromOffset(12, 0)
		barMsg.Size = UDim2.new(1, -(24 + skipW), 1, 0)
		skipBtn.AnchorPoint = Vector2.new(1, 0.5)
		skipBtn.Position = UDim2.new(1, -9, 0.5, 0)
		skipBtn.Size = UDim2.fromOffset(96, 36)
		skipBtn.TextSize = 16
		local line = bLine()
		if line ~= "" and barMsg.Text ~= line then bLineBusy = true barMsg.Text = line bLineBusy = false end
		barMsg.TextSize = 22
		bannerShadow.Visible = false -- the one-line card has no big drop box under it (it showed as a dark slab on phones)
	elseif bOrig then
		bannerFrame.Size = bOrig.size
		bannerShadow.Size = bOrig.ssz
		bannerHeader.Visible = true
		if badge then badge.Visible = true end
		barMsg.TextXAlignment = bOrig.malign
		barMsg.Position = bOrig.mpos
		barMsg.Size = bOrig.msize
		skipBtn.AnchorPoint = bOrig.sanchor
		skipBtn.Position = bOrig.spos
		skipBtn.Size = bOrig.ssize
		skipBtn.TextSize = bOrig.stext
		if bannerFrame.Visible then bannerShadow.Visible = true end
	end
	bApplying = false
end
barMsg:GetPropertyChangedSignal("Text"):Connect(function() if not bLineBusy and bCompact() then pcall(applyCompact) end end)
-- (the round banner's skin script sets the message spot / shadow once per RoundUI; the one-line card keeps its own)
for _, o in ipairs({ barMsg, bannerShadow }) do
	o:GetPropertyChangedSignal("Position"):Connect(function() if bannerFrame.Visible and bCompact() then task.defer(function() pcall(applyCompact) end) end end)
	o:GetPropertyChangedSignal("Size"):Connect(function() if bannerFrame.Visible and bCompact() then task.defer(function() pcall(applyCompact) end) end end)
end
bannerShadow:GetPropertyChangedSignal("Visible"):Connect(function() if bannerShadow.Visible and bannerFrame.Visible and bCompact() then task.defer(function() pcall(applyCompact) end) end end)
skipBtn:GetPropertyChangedSignal("Visible"):Connect(function() if bCompact() then pcall(applyCompact) end end)
local bannerUpAt = nil -- GuiFixNov11b: when the card last finished dropping in
local function showBanner(show)
	-- GuiFixNov11b: RoundUI calls this on EVERY countdown second. Before, each call dropped the card in again from above the
	-- screen (0.15 s Back tween), so for part of every second it bounced up through the top-bar row and over the buttons
	-- there. Now a card that is already up just updates in place.
	if show and gfx() and bannerFrame.Visible and bannerUpAt and os.clock() - bannerUpAt > 0.2 then
		pcall(applyCompact)
		bannerScale.Scale = BHB()
		bannerFrame.Position = UDim2.new(0.5, 0, 0, 16 + BY())
		bannerShadow.Position = UDim2.new(0.5, 0, 0, 20 + BY())
		return
	end
	if show then bannerUpAt = os.clock() else bannerUpAt = nil end
	if show then
		bannerFrame.Visible = true
		bannerShadow.Visible = true
		pcall(applyCompact) -- v(Nov 11 bugfix)
		bannerScale.Scale = 0.7 * BHB()
		bannerFrame.Position = UDim2.new(0.5, 0, 0, -60)
		bannerShadow.Position = UDim2.new(0.5, 0, 0, -56)
		TweenService:Create(bannerScale, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = BHB()}):Play()
		TweenService:Create(bannerFrame, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Position = UDim2.new(0.5, 0, 0, 16 + BY())}):Play()
		TweenService:Create(bannerShadow, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Position = UDim2.new(0.5, 0, 0, 20 + BY())}):Play()
	else
		local tw = TweenService:Create(bannerScale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Scale = 0.7 * BHB()})
		TweenService:Create(bannerFrame, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Position = UDim2.new(0.5, 0, 0, -70)}):Play()
		TweenService:Create(bannerShadow, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Position = UDim2.new(0.5, 0, 0, -66)}):Play()
		tw:Play()
		tw.Completed:Connect(function()
			if not bannerFrame.Visible then return end
			bannerFrame.Visible = false
			bannerShadow.Visible = false
			bannerScale.Scale = BHB()
			bannerFrame.Position = UDim2.new(0.5, 0, 0, 16 + BY())
		end)
	end
end

-- =========================================================================
-- 2. IN-MATCH TOP STATUS HUD (COUNTDOWN TIMER & ALIVE PLAYERS PILL)
-- =========================================================================
local matchStatusContainer = new("Frame", {
	Name = "MatchStatusContainer",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 16),
	Size = UDim2.new(0, 360, 0, 56),
	BackgroundTransparency = 1,
	Visible = false,
	ZIndex = 20,
	Parent = screen,
})

local statusLayout = new("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	VerticalAlignment = Enum.VerticalAlignment.Center,
	Padding = UDim.new(0, 14),
	Parent = matchStatusContainer,
})

-- Timer Pill
local timerCard = new("Frame", {
	Name = "TimerCard",
	Size = UDim2.new(0, 160, 0, 52),
	BackgroundColor3 = Color3.fromRGB(255, 255, 255),
	BorderSizePixel = 0,
	ClipsDescendants = true,
	Parent = matchStatusContainer,
})
corner(timerCard, 18)
stroke(timerCard, 4.5, Color3.fromRGB(17, 17, 21))

local timerGradient = gradient(timerCard, {
	{0, Color3.fromRGB(255, 255, 255)},
	{1, Color3.fromRGB(235, 240, 255)},
})

local timerIconPlate = new("Frame", {
	Position = UDim2.fromOffset(7, 7),
	Size = UDim2.fromOffset(38, 38),
	BackgroundColor3 = Color3.fromRGB(30, 145, 245),
	BorderSizePixel = 0,
	Parent = timerCard,
})
corner(timerIconPlate, 12)
stroke(timerIconPlate, 2.5, Color3.fromRGB(17, 17, 21))
gradient(timerIconPlate, {
	{0, Color3.fromRGB(90, 205, 255)},
	{1, Color3.fromRGB(20, 120, 230)},
})

local timerIcon = new("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne,
	Text = "",
	TextSize = 22,
	Parent = timerIconPlate,
})

local timerLabel = new("TextLabel", {
	Name = "TimerText",
	Position = UDim2.new(0, 50, 0, 0),
	Size = UDim2.new(1, -54, 1, 0),
	BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne,
	Text = "60s",
	TextColor3 = Color3.fromRGB(25, 30, 45),
	TextSize = 28,
	TextXAlignment = Enum.TextXAlignment.Center,
	Parent = timerCard,
})
textStroke(timerLabel, 2.5, Color3.fromRGB(255, 255, 255))

-- Alive Players Pill
local aliveCard = new("Frame", {
	Name = "AliveCard",
	Size = UDim2.new(0, 160, 0, 52),
	BackgroundColor3 = Color3.fromRGB(255, 255, 255),
	BorderSizePixel = 0,
	ClipsDescendants = true,
	Parent = matchStatusContainer,
})
corner(aliveCard, 18)
stroke(aliveCard, 4.5, Color3.fromRGB(17, 17, 21))
gradient(aliveCard, {
	{0, Color3.fromRGB(255, 255, 255)},
	{1, Color3.fromRGB(235, 255, 240)},
})

local aliveIconPlate = new("Frame", {
	Position = UDim2.fromOffset(7, 7),
	Size = UDim2.fromOffset(38, 38),
	BackgroundColor3 = Color3.fromRGB(50, 205, 50),
	BorderSizePixel = 0,
	Parent = aliveCard,
})
corner(aliveIconPlate, 12)
stroke(aliveIconPlate, 2.5, Color3.fromRGB(17, 17, 21))
gradient(aliveIconPlate, {
	{0, Color3.fromRGB(130, 255, 80)},
	{1, Color3.fromRGB(35, 180, 40)},
})

local aliveIcon = new("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne,
	Text = "",
	TextSize = 22,
	Parent = aliveIconPlate,
})

local aliveLabel = new("TextLabel", {
	Name = "AliveText",
	Position = UDim2.new(0, 50, 0, 0),
	Size = UDim2.new(1, -54, 1, 0),
	BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne,
	Text = "12 ALIVE",
	TextColor3 = Color3.fromRGB(25, 30, 45),
	TextSize = 20,
	TextXAlignment = Enum.TextXAlignment.Center,
	Parent = aliveCard,
})
textStroke(aliveLabel, 2.5, Color3.fromRGB(255, 255, 255))

local aliveScale = new("UIScale", {
	Scale = 1,
	Parent = aliveCard,
})

local function punchAliveCard()
	TweenService:Create(aliveScale, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1.15}):Play()
	task.delay(0.14, function()
		TweenService:Create(aliveScale, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Scale = 1}):Play()
	end)
end

-- Timer Pulse Logic
local timerPulseTween = nil
local timerCardScale = new("UIScale", {
	Scale = 1,
	Parent = timerCard,
})

local function updateTimerVisual(seconds)
	local count = math.max(0, tonumber(seconds) or 0)
	timerLabel.Text = count .. "s"
	
	if count <= 10 and count > 0 then
		timerLabel.TextColor3 = Color3.fromRGB(255, 45, 65)
		timerIconPlate.BackgroundColor3 = Color3.fromRGB(255, 45, 65)
		if not timerPulseTween then
			timerPulseTween = TweenService:Create(timerCardScale, TweenInfo.new(0.28, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
				Scale = 1.1,
			})
			timerPulseTween:Play()
		end
	elseif count <= 25 then
		timerLabel.TextColor3 = Color3.fromRGB(255, 160, 20)
		timerIconPlate.BackgroundColor3 = Color3.fromRGB(255, 160, 20)
		if timerPulseTween then
			timerPulseTween:Cancel()
			timerPulseTween = nil
			timerCardScale.Scale = 1
		end
	else
		timerLabel.TextColor3 = Color3.fromRGB(25, 30, 45)
		timerIconPlate.BackgroundColor3 = Color3.fromRGB(30, 145, 245)
		if timerPulseTween then
			timerPulseTween:Cancel()
			timerPulseTween = nil
			timerCardScale.Scale = 1
		end
	end
end

-- v301 (real client, v300 retest: the round pill read 0s / the lobby strip 0:00 for the whole water phase). The server's
-- round clock (RoundSystem, not changed) stops at 0 when SUDDEN DEATH starts and sends no time during the ~2 min water
-- rise, only the water %. So during the rise the timer pill shows how far the water has risen ("45%", water blue);
-- the next time the server sends a time again (the draw countdown after the rise, or a new round) the clock is back.
local function v301WaterTimer(pct)
	pct = math.clamp(math.floor(tonumber(pct) or 0), 0, 100)
	if timerPulseTween then
		timerPulseTween:Cancel()
		timerPulseTween = nil
		timerCardScale.Scale = 1
	end
	timerLabel.Text = pct .. "%"
	timerLabel.TextColor3 = Color3.fromRGB(20, 120, 230)
	timerIconPlate.BackgroundColor3 = Color3.fromRGB(30, 145, 245)
end

-- =========================================================================
-- 3. CENTER DRAMATIC POPUPS (3-2-1-GO, SUDDEN DEATH, WATER RISING)
-- =========================================================================
local centerPopup = new("Frame", {
	Name = "CenterPopup",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.38),
	Size = UDim2.new(0, 520, 0, 120),
	BackgroundTransparency = 1,
	Visible = false,
	ZIndex = 40,
	Parent = screen,
})

local centerScale = new("UIScale", {
	Scale = 0.1,
	Parent = centerPopup,
})

local centerRays = createRays(centerPopup, Color3.fromRGB(255, 220, 60), 0.45, 15)
centerRays.Visible = false

local centerText = new("TextLabel", {
	Name = "PopupText",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne,
	Text = "",
	TextColor3 = Color3.fromRGB(255, 255, 255),
	TextSize = 64,
	TextScaled = true,
	ZIndex = 41,
	Parent = centerPopup,
})
textStroke(centerText, 6, Color3.fromRGB(15, 15, 20))

-- v82 (Tab): a second line under the big popup word, used for your placing when you're knocked out ("#4 OF 12")
local centerSub = new("TextLabel", {
	Name = "PopupSubText",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 1, 8),
	Size = UDim2.new(0.78, 0, 0, 44),
	BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne,
	Text = "",
	TextColor3 = Color3.fromRGB(255, 255, 255),
	TextScaled = true,
	Visible = false,
	ZIndex = 41,
	Parent = centerPopup,
})
textStroke(centerSub, 4.5, Color3.fromRGB(15, 15, 20))

-- v55: a sequence token + tween cancel, so a popup's delayed shrink/fade can't hide the next one
-- ("3", "2", "1", "GO!", "FIGHT!" arrive about 1 s apart and each old fade used to cut the next popup short).
local popupSeq = 0
local popupTweens = {}
local function stopPopupTweens()
	for _, t in ipairs(popupTweens) do pcall(function() t:Cancel() end) end
	table.clear(popupTweens)
end
local function playPopup(t) table.insert(popupTweens, t) t:Play() return t end
-- v83 (Tab): the popup word used TextScaled, which is allowed to wrap, so "ELIMINATED!" and "WATER IS RISING!"
-- came out as two lines with the last emoji alone underneath. Size it ourselves on ONE line instead: measure at 100 and
-- scale to fit the 520 x 120 box (3 / 2 / 1 / GO! still come out big), and seat the placing line right under the word.
local TextService = game:GetService("TextService")
local function fitPopupText(text)
	local ok, b = pcall(function() return TextService:GetTextSize(text, 100, Enum.Font.FredokaOne, Vector2.new(100000, 100000)) end)
	if not ok or typeof(b) ~= "Vector2" or b.X <= 0 or b.Y <= 0 then
		centerText.TextScaled = true
		centerText.Size = UDim2.fromScale(1, 1)
		centerSub.Position = UDim2.new(0.5, 0, 1, 8)
		return
	end
	-- the label is a little wider than the popup frame (650 vs 520, still centred) so long lines can stay big
	local s = math.max(14, math.floor(math.min(100 * (650 - 16) / b.X, 100 * 118 / b.Y, 100)))
	centerText.Size = UDim2.new(1.25, 0, 1, 0)
	centerText.TextScaled = false
	centerText.TextWrapped = false
	centerText.TextSize = s
	centerSub.Position = UDim2.new(0.5, 0, 0.5, math.floor(s * b.Y / 200) + 8)
end
local QUIET_WORDS = { ["ELIMINATED!"] = true, ["FINAL 3!"] = true, ["FINAL 2!"] = true } -- QuietHUD
local function triggerCenterPopup(text, color, strokeCol, duration, hasRays, noPop, subText, subColor)
	if QUIET_WORDS[text] and quietHUD() then return end -- QuietHUD: the kill cam + round results card say it
	popupSeq += 1
	local my = popupSeq
	stopPopupTweens()
	centerSub.Visible = subText ~= nil and subText ~= ""
	centerSub.Text = subText or ""
	centerSub.TextColor3 = subColor or Color3.fromRGB(255, 255, 255)
	centerSub.TextTransparency = 0
	centerText.Text = text
	pcall(fitPopupText, text)
	centerText.TextColor3 = color or Color3.fromRGB(255, 255, 255)
	centerText.TextTransparency = 0
	if strokeCol then
		local str = centerText:FindFirstChildOfClass("UIStroke")
		if str then str.Color = strokeCol str.Transparency = 0 end
	end

	centerRays.Visible = hasRays or false
	if hasRays and color then
		centerRays.ImageColor3 = color
	end

	centerPopup.Visible = true
	centerPopup.Position = UDim2.fromScale(0.5, 0.38)
	if noPop then
		-- v80: a popup carried over a respawn continues at its settled size instead of popping in a second time
		centerScale.Scale = HS()
	else
		centerScale.Scale = 0.2 * HS()

		playPopup(TweenService:Create(centerScale, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Scale = 1.15 * HS(),
		}))

		task.delay(0.13, function()
			if my ~= popupSeq then return end
			playPopup(TweenService:Create(centerScale, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Scale = HS(),
			}))
		end)
	end

	duration = duration or 1.8
	task.delay(duration, function()
		if my ~= popupSeq then return end
		playPopup(TweenService:Create(centerScale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Scale = 1.4 * HS(),
		}))
		local fadeTw = playPopup(TweenService:Create(centerText, TweenInfo.new(0.12, Enum.EasingStyle.Quad), {
			TextTransparency = 1,
		}))
		if centerSub.Visible then playPopup(TweenService:Create(centerSub, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { TextTransparency = 1 })) end
		fadeTw.Completed:Connect(function()
			if my ~= popupSeq then return end
			centerPopup.Visible = false
			centerScale.Scale = 0.1
			centerRays.Visible = false
			centerSub.Visible = false
		end)
	end)
end

-- v341 BACKPACK-FULL ONCE PER FILL (real client s01-s28: "Backpack full! (6 items)" popped in the kill feed every ~20 s for the
-- whole round while the bag stayed full: the server re-sends it on every 10 s item tick, gated 15 s (ServerScriptService.ItemCap
-- + RoundSystem, both untouched). The feed now shows it ONCE when the bag fills, then not again until a slot has been free (an
-- item used up or dropped, or a new life) and the bag fills again. The hotbar's NEXT ITEM pill keeps reading "BAG FULL" meanwhile.
-- Only an item LEAVING the bag (or a new Backpack / body) can re-arm it, so a slow-arriving tool can never make it repeat.
local v341Bag = { shown = false, max = 6 }
do
	local function countTools(c)
		local n = 0
		if c then
			local ok, kids = pcall(function() return c:GetChildren() end)
			if ok and kids then
				for _, t in ipairs(kids) do
					local okT, counted = pcall(function() return t:IsA("Tool") and not t:GetAttribute("SOPStarter") end)
					if okT and counted then n += 1 end
				end
			end
		end
		return n
	end
	function v341Bag.count()
		return countTools(player:FindFirstChildOfClass("Backpack")) + countTools(player.Character)
	end
	local pending = false
	local function recheck()
		if pending then return end
		pending = true
		task.delay(0.2, function()
			pending = false
			if v341Bag.shown and v341Bag.count() < v341Bag.max then v341Bag.shown = false end
		end)
	end
	v341Bag.recheck = recheck
	local function hookBackpack(bp)
		if bp and bp:IsA("Backpack") then bp.ChildRemoved:Connect(recheck) recheck() end
	end
	local function hookChar(ch)
		if ch then ch.ChildRemoved:Connect(recheck) recheck() end
	end
	pcall(hookBackpack, player:FindFirstChildOfClass("Backpack"))
	player.ChildAdded:Connect(function(c) pcall(hookBackpack, c) end)
	pcall(hookChar, player.Character)
	player.CharacterAdded:Connect(function(c) pcall(hookChar, c) end)
end

-- =========================================================================
-- 4. KILL FEED & ELIMINATION TOASTS (TOP RIGHT)
-- =========================================================================
local killFeedContainer = new("Frame", {
	Name = "KillFeedContainer",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -20, 0, 16),
	Size = UDim2.new(0, 320, 0, 300),
	BackgroundTransparency = 1,
	ZIndex = 30,
	Parent = screen,
})

-- QuietHUD: the feed is drawn at 75% (toasts read ~225x33) and keeps at most 4 lines; off = the old full-size feed
if quietHUD() then
	killFeedContainer.Size = UDim2.new(0, 320, 0, 220)
	new("UIScale", { Name = "QuietScale", Scale = 0.75, Parent = killFeedContainer })
end
local killFeedLayout = new("UIListLayout", {
	FillDirection = Enum.FillDirection.Vertical,
	HorizontalAlignment = Enum.HorizontalAlignment.Right,
	VerticalAlignment = Enum.VerticalAlignment.Top,
	Padding = UDim.new(0, 8),
	Parent = killFeedContainer,
})

-- nextpass (Tab, Oct 23 2026): the kill cam says "KNOCKED OFF BY <display name>" but the feed wrote usernames / bot
-- usernames ("Ethan" vs "iris2025!!" for the same knock-off). The feed now shows the same display name the kill cam and the
-- name tags over heads use. Look only: the merge / dedupe logic above still keys on the server's names.
local v432Names = {}
local function v432Disp(n)
	if type(n) ~= "string" or n == "" then return n end
	local ok, d = pcall(function()
		local p = Players:FindFirstChild(n)
		if p and p:IsA("Player") and p.DisplayName ~= "" then return p.DisplayName end
		local bots = workspace:FindFirstChild("Bots")
		if bots then
			for _, b in ipairs(bots:GetChildren()) do
				if b:GetAttribute("BotName") == n or b.Name == n then
					local bd = b:GetAttribute("BotDisplayName")
					if type(bd) == "string" and bd ~= "" then return bd end
				end
			end
		end
		return nil
	end)
	if ok and d then v432Names[n] = d return d end
	return v432Names[n] or n
end
local function v432Line(text)
	local a, b = string.match(text, "^(.-) was knocked off by (.+)!$")
	if a then return v432Disp(a) .. " was knocked off by " .. v432Disp(b) .. "!" end
	local c, rest = string.match(text, "^(.-) was eliminated!(.*)$")
	if c then return v432Disp(c) .. " was eliminated!" .. rest end
	local d = string.match(text, "^(.-) drowned!$")
	if d then return v432Disp(d) .. " drowned!" end
	return text
end
pcall(function() -- remember bot display names while the bots are alive (a dead bot's body is gone 2.5 s later)
	local function noteBot(b) task.defer(function() local n, d = b:GetAttribute("BotName"), b:GetAttribute("BotDisplayName") if type(n) == "string" and type(d) == "string" and d ~= "" then v432Names[n] = d end end) end
	local function hookB(f) for _, b in ipairs(f:GetChildren()) do noteBot(b) end f.ChildAdded:Connect(noteBot) end
	if workspace:FindFirstChild("Bots") then hookB(workspace.Bots) end
	workspace.ChildAdded:Connect(function(c) if c.Name == "Bots" then hookB(c) end end)
end)
local function v428Short(text)
	if type(text) ~= "string" then return text end
	do local ok, t2 = pcall(v432Line, text) if ok and type(t2) == "string" then text = t2 end end -- nextpass: display names
	return (string.gsub(text, "%S+", function(w) if #w > 14 and not string.find(w, "[\128-\255]") then return string.sub(w, 1, 12) .. ".." end return nil end))
end
-- GuiFixNov11b (real client 874x402: knock-out lines from the round below drew over the open Quests drawer in the lobby):
-- the feed is hidden while the drawer is open
task.spawn(function()
	local qg = pg and pg:WaitForChild("QuestsGUI", 60)
	if not qg then return end
	-- Nov 15 (GUI bug lane): the drawer-open attribute is "QuestsOpen" (written by QuestsGUI.QuestsView setOpen,
	-- the same name SOPActionHUD and LobbyExploreBoardClient read). "DrawerOpen" is never set anywhere, so this
	-- hide never engaged and the kill feed still drew over the open Quests drawer in the lobby.
	local function sync() if gfx() then killFeedContainer.Visible = qg:GetAttribute("QuestsOpen") ~= true end end
	qg:GetAttributeChangedSignal("QuestsOpen"):Connect(sync)
	sync()
end)
player:GetAttributeChangedSignal("ShowKillFeed"):Connect(function()
	if player:GetAttribute("ShowKillFeed") ~= false then return end
	for _, c in ipairs(killFeedContainer:GetChildren()) do if c.Name == "KillToast" then c:Destroy() end end
end)
local function addKillFeedToast(message, isWater, kind)
	-- v96x (GUI helper): Settings > Kill Feed off = no lines in the top-right feed (v300Feed.remember takes the nil fine)
	if player:GetAttribute("ShowKillFeed") == false then return nil end
	-- v428 (fix pass, real client on a phone-size screen): a long username ("TheAbdlfK_3202277623 was knocked off by <name>")
	-- wrapped to 3 lines at the minimum text size and the toast clipped the last line, so the killer's name was cut off.
	-- Any single plain-ASCII word longer than 14 characters is shortened to its first 12 + "..". Look only.
	message = v428Short(message)
	local quiet = quietHUD()
	local compact = quiet and gfx() and DP.IsPhone
	if quiet then -- clip the oldest live notice, not the event that produced it
		local live = {}
		for _, c in ipairs(killFeedContainer:GetChildren()) do
			if c.Name == "KillToast" then table.insert(live, c) end
		end
		table.sort(live, function(a, b) return (a:GetAttribute("QuietAt") or 0) < (b:GetAttribute("QuietAt") or 0) end)
		local keep = compact and 1 or 3 -- before the new entry: the two newest on phone; 4 elsewhere
		for i = 1, #live - keep do live[i]:Destroy() end
	end
	local toast = new("Frame", {
		Name = "KillToast",
		Size = UDim2.new(0, 300, 0, 44),
		BackgroundColor3 = compact and Color3.fromRGB(35, 48, 64) or Color3.fromRGB(255, 255, 255),
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 31,
		Parent = killFeedContainer,
	})
	toast:SetAttribute("QuietAt", os.clock()) -- QuietHUD: line age for the 4-line cap
	corner(toast, 14)
	stroke(toast, compact and 1 or 3.5, compact and Color3.fromRGB(91, 115, 137) or Color3.fromRGB(17, 17, 21))
	
	if not compact then gradient(toast, isWater and {
		{0, Color3.fromRGB(255, 255, 255)},
		{1, Color3.fromRGB(210, 240, 255)},
	} or {
		{0, Color3.fromRGB(255, 255, 255)},
		{1, Color3.fromRGB(255, 225, 230)},
	}) end
	
	local badge = new("Frame", {
		Position = UDim2.fromOffset(5, 5),
		Size = UDim2.fromOffset(34, 34),
		BackgroundColor3 = (kind == "gift" and Color3.fromRGB(255, 196, 40)) or (kind == "bag" and Color3.fromRGB(79, 170, 248)) or (isWater and Color3.fromRGB(30, 160, 250)) or Color3.fromRGB(255, 55, 80),
		BorderSizePixel = 0,
		ZIndex = 32,
		Parent = toast,
	})
	corner(badge, 10)
	stroke(badge, 2, Color3.fromRGB(17, 17, 21))
	
	local badgeIcon = new("ImageLabel", {
		Name = "SopIcon",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(28, 28),
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Fit,
		Image = sopIcon((kind == "gift" and "hud_gift") or (kind == "bag" and "ui_info") or (isWater and "hud_splash") or "hud_ko"),
		ZIndex = 33,
		Parent = badge,
	})
	
	local toastLabel = new("TextLabel", {
		Position = UDim2.new(0, 46, 0, 0),
		Size = UDim2.new(1, -52, 1, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		Text = message,
		TextColor3 = compact and Color3.fromRGB(244, 247, 250) or Color3.fromRGB(30, 30, 40),
		TextSize = 15,
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 32,
		Parent = toast,
	})
	new("UITextSizeConstraint", {
		MaxTextSize = 15,
		MinTextSize = 11,
		Parent = toastLabel,
	})
	if not compact then textStroke(toastLabel, 2, Color3.fromRGB(255, 255, 255)) end
	
	-- Let the badge carry the cause on small phones; no full-card bright swipe.
	if not compact then
		-- v237 signature (GUI-SYSTEM 6.18): a short diagonal colour slash wipes across behind the badge and the text on entry.
		-- Drawn as a diagonal band in a UIGradient on an unrotated full-size frame, so the toast's ClipsDescendants clips it cleanly.
		local slash = new("Frame", {
			Name = "Slash",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = badge.BackgroundColor3,
			BackgroundTransparency = 0.25,
			BorderSizePixel = 0,
			ZIndex = 31,
			Parent = toast,
		})
		local slashGrad = new("UIGradient", {
			Rotation = -68,
			Offset = Vector2.new(-1, 0),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.40, 1), NumberSequenceKeypoint.new(0.43, 0),
				NumberSequenceKeypoint.new(0.57, 0), NumberSequenceKeypoint.new(0.60, 1), NumberSequenceKeypoint.new(1, 1),
			}),
			Parent = slash,
		})
		TweenService:Create(slashGrad, TweenInfo.new(0.34, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Offset = Vector2.new(1, 0) }):Play()
		task.delay(0.36, function() if slash.Parent then slash:Destroy() end end)
	end

	-- Animation slide in
	local toastScale = new("UIScale", {
		Scale = 0.5,
		Parent = toast,
	})
	TweenService:Create(toastScale, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Scale = 1,
	}):Play()
	
	-- Auto fade out
	-- v300: a toast can be held longer (V300HoldUntil, os.clock()) when a death's second line is merged into it
	local function fadeLater(after)
		task.delay(after, function()
			if not toast.Parent then return end
			local hold = toast:GetAttribute("V300HoldUntil")
			if type(hold) == "number" and hold > os.clock() + 0.05 then fadeLater(hold - os.clock()) return end
			local tw = TweenService:Create(toastScale, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Scale = 0.1,
			})
			tw:Play()
			tw.Completed:Connect(function()
				toast:Destroy()
			end)
		end)
	end
	fadeLater(3.8)
	return { toast = toast, label = toastLabel, badge = badge, icon = badgeIcon }
end

-- =========================================================================
-- 5. BOTTOM WATER HAZARD BAR
-- =========================================================================
local waterBarBg = new("Frame", {
	Name = "WaterLevelBar",
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 24, 0.5, 0),
	Size = UDim2.new(0, 46, 0, 240),
	BackgroundColor3 = Color3.fromRGB(255, 255, 255),
	BorderSizePixel = 0,
	ClipsDescendants = false,
	Visible = false,
	ZIndex = 25,
	Parent = screen,
})
corner(waterBarBg, 18)
stroke(waterBarBg, 4.5, Color3.fromRGB(17, 17, 21))

local waterTrack = new("Frame", {
	Name = "Track",
	Position = UDim2.fromOffset(5, 5),
	Size = UDim2.new(1, -10, 1, -10),
	BackgroundColor3 = Color3.fromRGB(225, 240, 255),
	BorderSizePixel = 0,
	ClipsDescendants = true,
	ZIndex = 26,
	Parent = waterBarBg,
})
corner(waterTrack, 14)

local waterFill = new("Frame", {
	Name = "Fill",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, 0),
	Size = UDim2.new(1, 0, 0, 0),
	BackgroundColor3 = Color3.fromRGB(40, 190, 255),
	BorderSizePixel = 0,
	ZIndex = 27,
	Parent = waterTrack,
})
corner(waterFill, 14)
gradient(waterFill, {
	{0, Color3.fromRGB(110, 225, 255)},
	{0.6, Color3.fromRGB(30, 160, 255)},
	{1, Color3.fromRGB(10, 100, 220)},
}, 90)

local waterText = new("TextLabel", {
	Name = "WaterText",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 1, 10),
	Size = UDim2.fromOffset(104, 30),
	BackgroundTransparency = 0,
	BackgroundColor3 = Color3.fromHex("1B1F3B"),
	Font = Enum.Font.FredokaOne,
	Text = "WATER 0%",
	TextColor3 = Color3.fromRGB(255, 255, 255),
	TextSize = 18,
	TextScaled = true,
	ZIndex = 28,
	Parent = waterBarBg,
})
corner(waterText, 12)
stroke(waterText, 2.5, Color3.fromHex("15131F"))
new("UITextSizeConstraint", { MaxTextSize = 18, MinTextSize = 13, Parent = waterText })
textStroke(waterText, 1.5, Color3.fromRGB(15, 15, 20))

-- =========================================================================
-- 6. GRAND VICTORY / WINNER SHOWCASE MODAL
-- =========================================================================
local winnerBackdrop = new("Frame", {
	Name = "WinnerBackdrop",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.fromRGB(10, 14, 28),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 60,
	Parent = screen,
})

local winnerModal = new("Frame", {
	Name = "WinnerModal",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.new(0, 560, 0, 420),
	BackgroundColor3 = Color3.fromRGB(255, 255, 255),
	BorderSizePixel = 0,
	ClipsDescendants = false,
	Visible = false,
	ZIndex = 61,
	Parent = screen,
})
corner(winnerModal, 24)
stroke(winnerModal, 5.5, Color3.fromRGB(17, 17, 21))

local winnerModalScale = new("UIScale", {
	Scale = 0.5,
	Parent = winnerModal,
})

-- Winner Modal Header
local winnerHeader = new("Frame", {
	Name = "Header",
	Position = UDim2.fromOffset(7, 7),
	Size = UDim2.new(1, -14, 0, 76),
	BackgroundColor3 = Color3.fromRGB(255, 205, 30),
	BorderSizePixel = 0,
	ClipsDescendants = true,
	ZIndex = 62,
	Parent = winnerModal,
})
corner(winnerHeader, 18)
stroke(winnerHeader, 4, Color3.fromRGB(17, 17, 21))
gradient(winnerHeader, {
	{0, Color3.fromRGB(255, 235, 100)},
	{0.5, Color3.fromRGB(255, 200, 30)},
	{1, Color3.fromRGB(255, 160, 10)},
})
createRays(winnerHeader, Color3.fromRGB(255, 255, 255), 0.65, 18)

local winnerHeaderTitle = new("TextLabel", {
	Position = UDim2.fromOffset(0, 6),
	Size = UDim2.new(1, 0, 0, 38),
	BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne,
	Text = "ROUND VICTORY!",
	TextColor3 = Color3.fromRGB(255, 255, 255),
	TextSize = 32,
	TextScaled = true,
	ZIndex = 63,
	Parent = winnerHeader,
})
textStroke(winnerHeaderTitle, 4.5, Color3.fromRGB(17, 17, 21))

local winnerHeaderSub = new("TextLabel", {
	Position = UDim2.fromOffset(0, 44),
	Size = UDim2.new(1, 0, 0, 24),
	BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne,
	Text = "LAST PILLAR STANDING!",
	TextColor3 = Color3.fromRGB(255, 255, 255),
	TextSize = 16,
	ZIndex = 63,
	Parent = winnerHeader,
})
textStroke(winnerHeaderSub, 3, Color3.fromRGB(17, 17, 21))

-- Winner Showcase Plate
local winnerShowcase = new("Frame", {
	Name = "Showcase",
	Position = UDim2.fromOffset(16, 94),
	Size = UDim2.new(1, -32, 0, 110),
	BackgroundColor3 = Color3.fromRGB(245, 248, 255),
	BorderSizePixel = 0,
	ZIndex = 62,
	Parent = winnerModal,
})
corner(winnerShowcase, 18)
stroke(winnerShowcase, 3.5, Color3.fromRGB(20, 22, 30))
gradient(winnerShowcase, {
	{0, Color3.fromRGB(255, 255, 255)},
	{1, Color3.fromRGB(230, 240, 255)},
})

local winnerCrownIcon = new("ImageLabel", {
	Name = "SopCrown",
	Position = UDim2.fromOffset(16, 15),
	Size = UDim2.fromOffset(80, 80),
	BackgroundTransparency = 1,
	ScaleType = Enum.ScaleType.Fit,
	Image = sopIcon("hud_crown"),
	Rotation = -8,
	ZIndex = 63,
	Parent = winnerShowcase,
})

local winnerNameLabel = new("TextLabel", {
	Name = "WinnerName",
	Position = UDim2.new(0, 105, 0, 16),
	Size = UDim2.new(1, -115, 0, 44),
	BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne,
	Text = "PlayerName",
	TextColor3 = Color3.fromRGB(25, 30, 45),
	TextSize = 32,
	TextScaled = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 63,
	Parent = winnerShowcase,
})
textStroke(winnerNameLabel, 3, Color3.fromRGB(255, 255, 255))

local winnerDetailLabel = new("TextLabel", {
	Position = UDim2.new(0, 105, 0, 62),
	Size = UDim2.new(1, -115, 0, 32),
	BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne,
	Text = "Dominator of the Arena!",
	TextColor3 = Color3.fromRGB(110, 120, 145),
	TextSize = 18,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 63,
	Parent = winnerShowcase,
})

-- Reward Cards Container
local rewardsContainer = new("Frame", {
	Name = "RewardsRow",
	Position = UDim2.fromOffset(16, 216),
	Size = UDim2.new(1, -32, 0, 116),
	BackgroundTransparency = 1,
	ZIndex = 62,
	Parent = winnerModal,
})

local rewardsLayout = new("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	Padding = UDim.new(0, 12),
	Parent = rewardsContainer,
})

local function createRewardCard(title, value, icon, rayColor)
	local card = new("Frame", {
		Name = "Reward_" .. title,
		Size = UDim2.new(0.31, 0, 1, 0),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 63,
		Parent = rewardsContainer,
	})
	corner(card, 16)
	stroke(card, 3.5, Color3.fromRGB(17, 17, 21))
	
	local sun = createRays(card, rayColor, 0.45, 22)
	
	local cardIcon = new("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 10),
		Size = UDim2.fromOffset(48, 48),
		BackgroundTransparency = 1,
		Image = icon,
		ZIndex = 64,
		Parent = card,
	})
	
	local cardVal = new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -26),
		Size = UDim2.new(1, -8, 0, 28),
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		Text = value,
		TextColor3 = Color3.fromRGB(255, 255, 255),
		TextSize = 22,
		TextScaled = true,
		ZIndex = 65,
		Parent = card,
	})
	textStroke(cardVal, 3.5, Color3.fromRGB(17, 17, 21))
	
	local cardTitle = new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -6),
		Size = UDim2.new(1, -8, 0, 18),
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		Text = title,
		TextColor3 = Color3.fromRGB(255, 255, 255),
		TextSize = 14,
		ZIndex = 65,
		Parent = card,
	})
	textStroke(cardTitle, 2.5, Color3.fromRGB(17, 17, 21))
	
	return card
end

local winCard = createRewardCard("VICTORY", "+1 WIN", "rbxassetid://86840153744187", Color3.fromRGB(255, 200, 40))
local coinCard = createRewardCard("COINS", "+100", "rbxassetid://106254793390209", Color3.fromRGB(120, 245, 60))
local xpCard = createRewardCard("PASS XP", "+250 XP", "rbxassetid://86840153744187", Color3.fromRGB(180, 120, 255))

-- Winner Claim / Close Button
local winnerCloseBtn = new("TextButton", {
	Name = "AwesomeBtn",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -12),
	Size = UDim2.new(0, 240, 0, 52),
	BackgroundColor3 = Color3.fromRGB(78, 225, 23),
	BorderSizePixel = 0,
	Font = Enum.Font.FredokaOne,
	Text = "AWESOME!",
	TextColor3 = Color3.fromRGB(255, 255, 255),
	TextSize = 26,
	AutoButtonColor = false,
	ZIndex = 65,
	Parent = winnerModal,
})
corner(winnerCloseBtn, 18)
stroke(winnerCloseBtn, 4.5, Color3.fromRGB(17, 17, 21))
textStroke(winnerCloseBtn, 4, Color3.fromRGB(17, 17, 21))
gradient(winnerCloseBtn, {
	{0, Color3.fromRGB(139, 255, 45)},
	{1, Color3.fromRGB(48, 205, 18)},
})
animateButton(winnerCloseBtn)

-- v55: a show/hide token so an old hide tween or an old 7 s timer can't close a newer modal; winnerShownAt lets
-- ResetToLobby (fired the same frame as Winner) leave the modal up instead of closing it instantly.
local winnerToken = 0
local winnerShownAt = -100
-- v80 (Tab): this script rebuilds RoundUI on every respawn (RespawnTime is 0.6 s, and Kangaroo/Tank/Seraph players are
-- respawned the moment a round ends or they die, to take the kit body off). The rebuild used to cut the ELIMINATED popup
-- off after 0.6 s and wipe the round-result card for a winner using one of those kits. A small memo in `shared`
-- (same client, survives the rebuild) lets the new build pick the popup / card up where it was.
local function roundMemo()
	local m = shared.SOP_RoundMemo
	if type(m) ~= "table" then m = {} shared.SOP_RoundMemo = m end
	return m
end
local function hideWinnerModal()
	if not winnerModal.Visible then return end
	pcall(function() roundMemo().winnerDismissedAt = os.clock() end)
	winnerToken += 1
	local my = winnerToken
	TweenService:Create(winnerBackdrop, TweenInfo.new(0.12), {BackgroundTransparency = 1}):Play()
	local tw = TweenService:Create(winnerModalScale, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.In), {Scale = 0.5 * WF()})
	tw:Play()
	tw.Completed:Connect(function()
		if my ~= winnerToken then return end
		winnerModal.Visible = false
		winnerBackdrop.Visible = false
		winnerModalScale.Scale = 0.5 * WF()
	end)
end
winnerCloseBtn.MouseButton1Click:Connect(hideWinnerModal)

local function showWinnerModal(winnerNameText, carriedFrom)
	winnerToken += 1
	local my = winnerToken
	winnerShownAt = carriedFrom or os.clock()
	if not carriedFrom then
		pcall(function() local m = roundMemo() m.winnerAt = winnerShownAt m.winnerText = winnerNameText end)
	end
	-- v55: a draw gets its own header instead of "ROUND VICTORY / Dominator of the Arena!"
	local isDraw = type(winnerNameText) == "string" and string.find(string.upper(winnerNameText), "DRAW") ~= nil
	winnerHeaderTitle.Text = isDraw and "DRAW!" or "ROUND VICTORY!"
	winnerHeaderSub.Text = isDraw and "NOBODY WON THIS ROUND" or "LAST PILLAR STANDING!"
	winnerDetailLabel.Text = isDraw and "Too many survivors!" or "Dominator of the Arena!"
	winnerNameLabel.Text = isDraw and "DRAW!" or (winnerNameText or "No Winner")
	winnerBackdrop.Visible = true
	winnerBackdrop.BackgroundTransparency = 1
	winnerModal.Visible = true
	winnerModal.Position = UDim2.new(0.5, 0, 0.5, DP.panelOffsetY(420, WF(), screen))
	winnerModalScale.Scale = 0.5 * WF()

	if carriedFrom and os.clock() - carriedFrom > 0.4 then
		-- carried over a respawn after its pop-in: just show it settled
		winnerBackdrop.BackgroundTransparency = 0.45
		winnerModalScale.Scale = WF()
	else
		TweenService:Create(winnerBackdrop, TweenInfo.new(0.15), {BackgroundTransparency = 0.45}):Play()
		TweenService:Create(winnerModalScale, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = WF()}):Play()
	end
	-- v55: the reward cards pop in one after another (look-only)
	local cards = {}
	for _, c in ipairs(rewardsContainer:GetChildren()) do
		if c:IsA("GuiObject") then table.insert(cards, c) end
	end
	for i, c in ipairs(cards) do
		local sc = c:FindFirstChild("SopPopScale") or new("UIScale", { Name = "SopPopScale", Parent = c })
		sc.Scale = 0.4
		TweenService:Create(sc, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.08 + i * 0.06), {Scale = 1}):Play()
	end

	task.delay(math.max(1.5, 7 - (os.clock() - winnerShownAt)), function()
		if my == winnerToken and winnerModal.Visible then
			hideWinnerModal()
		end
	end)
end

-- =========================================================================
-- 7. EVENT CONNECTIONS & LOGIC
-- =========================================================================
local event = RS:WaitForChild("RoundUIEvent", 10)
if not event then return end

local skipEvent = RS:FindFirstChild("SkipVote")
skipBtn.MouseButton1Click:Connect(function()
	if skipEvent then skipEvent:FireServer() end
end)

local fighting = false
-- v302 (real client, v301 retest: after a FALL / knock-off death - "YOU FELL!" + ELIMINATED - the lobby ROUND LIVE strip never
-- came back for the rest of that round and the water % stopped updating; drown deaths were fine). Your Humanoid.Died clears
-- `fighting` (it still means "you are fighting", nothing about that changes), and the strip / the dead player's water % read
-- it. They now read their OWN flag: the round is live from RoundStart until Intermission / Winner / ResetToLobby, whatever
-- happened to you in it.
local v302RoundLive = false
local function v302Spectating()
	local sp = pg and pg:FindFirstChild("SpectateGUI")
	return sp ~= nil and sp:IsA("ScreenGui") and sp.Enabled == true
end
-- v299 (real client: dead in the lobby during a round, the ALIVE / timer pill sat on the lobby's top icons, Index book +
-- invite): the pill shows while you are IN the round. In the lobby it shows only while you spectate, and not even then if it
-- would cover one of the HUD's top icons (small screens). Nothing else about the pill changes.
local function v299TopIconHit()
	local hud = pg and pg:FindFirstChild("HUD")
	if not (hud and hud:IsA("ScreenGui") and hud.Enabled) then return false end
	local p, s = matchStatusContainer.AbsolutePosition, matchStatusContainer.AbsoluteSize
	if s.X < 2 then return false end
	for _, nm in ipairs({ "DailyRewardsButton", "IndexButton", "Icon" }) do
		local b = hud:FindFirstChild(nm)
		local on = b ~= nil and b:IsA("GuiObject")
		local x = b
		while on and x and x ~= hud do
			if x:IsA("GuiObject") and not x.Visible then on = false end
			x = x.Parent
		end
		if on then
			local q, z = b.AbsolutePosition, b.AbsoluteSize
			if p.X < q.X + z.X and q.X < p.X + s.X and p.Y < q.Y + z.Y and q.Y < p.Y + s.Y then return true end
		end
	end
	return false
end
local function v299StatusWanted()
	if not fighting then
		-- v302: out by a fall (Died cleared `fighting`) and spectating a live round: the pill shows, like after a drown
		if v302RoundLive and player:GetAttribute("InRound") ~= true and v302Spectating() then return not v299TopIconHit() end
		return false
	end
	if player:GetAttribute("InRound") == true then return true end
	local sp = pg and pg:FindFirstChild("SpectateGUI")
	if sp and sp:IsA("ScreenGui") and sp.Enabled then return not v299TopIconHit() end
	return false
end
local function v299StatusRefresh()
	if fighting or v302RoundLive then matchStatusContainer.Visible = v299StatusWanted() end -- v302: + a live round after a fall
end
player:GetAttributeChangedSignal("InRound"):Connect(v299StatusRefresh)
task.spawn(function()
	local sp = pg and pg:WaitForChild("SpectateGUI", 30)
	if sp and sp:IsA("ScreenGui") then sp:GetPropertyChangedSignal("Enabled"):Connect(v299StatusRefresh) end
end)
local lastInRoundAt = -100
local roundTotal, lastAlive = nil, nil -- v82: fighters at the start of the round / still in it, for your placing
-- v331 (real client, v329 clip at 1:03: knocked off -> ELIMINATED! said "#8 OF 12", the podium strip said "#9 of 12", 9 were
-- alive the frame before). The server owns the kill: it sends "<you> was eliminated!" (or "<you> drowned!") and then the new
-- AliveCount without you, and both can reach this script BEFORE your own Humanoid.Died, so lastAlive was already one short.
-- Your place is now the alive count at the moment the server named YOU (it still includes you) - the same moment RoundPodium
-- reads for its strip. When your Died comes first nothing changes. Look only: no remote, no server code, no number changed.
local v331 = { place = nil }
-- v427 (fix pass; sweep #1 "DROWNED! hidden under ELIMINATED!"): when you drown and that ends the round, KnockoffFX's big
-- "DROWNED!" pop and this ELIMINATED! card landed in the same spot in the same frame, and the card (higher DisplayOrder) hid it.
-- Knock-offs already read "KNOCKED OFF!" first and ELIMINATED! ~1.5 s later. Now a drown does the same: your Died waits one
-- short beat (0.15 s, so a same-frame "you drowned" message has landed), and if your DROWNED! pop is up (shared.SOP_OwnDrownPopAt)
-- the card waits until it has faded (1.25 s after it popped). A DRAW or the round's result card in the meantime takes its place.
local v427 = { drawAt = -100 }
function v331.note(text, suffix)
	if v331.place ~= nil or not fighting or type(text) ~= "string" then return end
	local me = player.Name .. suffix
	if string.sub(text, 1, #me) == me then v331.place = lastAlive end
end
player:GetAttributeChangedSignal("InRound"):Connect(function()
	if player:GetAttribute("InRound") ~= true then lastInRoundAt = os.clock() end
end)

local function bindCharacter(char)
	local hum = char and char:WaitForChild("Humanoid", 5)
	if hum then
		hum.Died:Connect(function()
			-- v55: your own elimination gets a clear moment (look-only)
			if fighting and (player:GetAttribute("InRound") == true or os.clock() - lastInRoundAt < 2) then
				local diedAt = os.clock()
				local v331Snap = v331.place or lastAlive -- (read now: the server's new alive count lands during the wait)
				-- v82: your placing under it (the alive count still includes you here: the server's new count comes after)
				local sub, subCol = nil, nil
				local v331Base = v331Snap -- v331: the count when the server named you, if it came first
				if v331Base and roundTotal and v331Base >= 2 then
					local place = math.min(v331Base, roundTotal)
					sub = "#" .. place .. " OF " .. roundTotal
					if place == 2 then sub = "SO CLOSE! #2 OF " .. roundTotal subCol = Color3.fromRGB(255, 215, 60)
					elseif place == 3 then subCol = Color3.fromRGB(255, 215, 60) end
				end
				local function v427Show(held)
					if v427.drawAt >= diedAt then return end -- a draw came in meanwhile: the DRAW screen says it
					if held and winnerModal.Visible then return end -- the round's result card is up by now: it says it
					pcall(triggerCenterPopup, "ELIMINATED!", Color3.fromRGB(255, 70, 85), Color3.fromRGB(17, 17, 21), 1.8, false, false, sub, subCol)
					pcall(function() local m = roundMemo() m.elimAt = os.clock() m.elimSub = sub m.elimSubCol = subCol end) -- v80: survives the 0.6 s respawn rebuild
					sfx("KO", 0.5)
				end
				task.delay(0.15, function() -- v427
					local dAt = shared.SOP_OwnDrownPopAt
					local wait = (type(dAt) == "number" and dAt >= diedAt - 2) and (dAt + 1.25 - os.clock()) or 0
					if wait > 0 then task.delay(wait, v427Show, true) else v427Show(false) end
				end)
			end
			fighting = false
			matchStatusContainer.Visible = false
			waterBarBg.Visible = false
		end)
	end
end
if player.Character then bindCharacter(player.Character) end
player.CharacterAdded:Connect(bindCharacter)

-- v229 (the owner 9:45 PM: the last person to hit you gets the kill, no time limit): the kill feed names who knocked them off.
-- Reads the server's LastHitBy on every fighter's body (players and bots), remembers it per name for this life, and turns
-- "<name> was eliminated! " into "<name> was knocked off by <hitter>!". Cleared when the server wipes the record, after
-- the toast, and on a new round / the lobby. Nobody hit them this life -> the original message, unchanged.
local v229Feed = {}
do
	local hits = {} -- [victim name as the kill feed writes it] = hitter name as the kill feed would write it
	local hooked = setmetatable({}, { __mode = "k" })
	local function feedName(model)
		local plr = Players:GetPlayerFromCharacter(model)
		if plr then return plr.Name end
		return model:GetAttribute("BotName") or model.Name
	end
	local function hitterName(n)
		if Players:FindFirstChild(n) then return n end
		local bots = workspace:FindFirstChild("Bots")
		local m = bots and bots:FindFirstChild(n)
		return (m and m:GetAttribute("BotName")) or n
	end
	local function hook(model)
		if hooked[model] or not model:IsA("Model") then return end
		hooked[model] = true
		local function read()
			local who = feedName(model)
			local n = model:GetAttribute("LastHitBy")
			if type(n) == "string" and n ~= "" then
				local hn = hitterName(n)
				if hn ~= who then hits[who] = hn end
			elseif model:GetAttribute("LastHitTime") == nil then
				hits[who] = nil -- the server wiped this life's record
			end
		end
		pcall(function() -- never let the kill-feed helper take the round UI down
			model:GetAttributeChangedSignal("LastHitTime"):Connect(read)
			if model:GetAttribute("LastHitBy") then read() end
		end)
	end
	local function hookPlayer(p)
		if p.Character then hook(p.Character) end
		p.CharacterAdded:Connect(hook)
	end
	pcall(function()
		Players.PlayerAdded:Connect(hookPlayer)
		for _, p in ipairs(Players:GetPlayers()) do hookPlayer(p) end
	end)
	local function hookBots(f)
		if f.Name ~= "Bots" then return end
		for _, b in ipairs(f:GetChildren()) do hook(b) end
		f.ChildAdded:Connect(hook)
	end
	pcall(function()
		if workspace:FindFirstChild("Bots") then hookBots(workspace.Bots) end
		workspace.ChildAdded:Connect(function(c) if c.Name == "Bots" then hookBots(c) end end)
	end)
	function v229Feed.rewrite(text)
		if type(text) ~= "string" then return text end
		local who, rest = string.match(text, "^(.-) was eliminated! (.*)$")
		if not who or rest ~= "" then return text end -- "left" etc.: as before
		local okB, by = pcall(function() return hits[who] end)
		if not okB then by = nil end
		hits[who] = nil
		if not by then return text end
		-- v395: the rising water reached them while they stood (KnockoffFX's rule): a drowning, not a knock-off
		local rd = shared.SOPRiseDrownedNames
		if type(rd) == "table" and type(rd[who]) == "number" and os.clock() - rd[who] < 15 then return text end
		local okN, isRD = pcall(function() return shared.SOPIsRiseDrownName ~= nil and shared.SOPIsRiseDrownName(who) == true end) -- v395c
		if okN and isRD then return text end
		return who .. " was knocked off by " .. by .. "!"
	end
	function v229Feed.reset() table.clear(hits) end
end

-- v300 (real client: ONE death gave TWO kill-feed lines, "X drowned!" then ~3 s later "X was knocked off by Y!" /
-- "X was eliminated!"). The server says both (WaterDeath / RoundSystem's water: "drowned!" at the splash, RoundSystem's
-- elimination "was eliminated!" when the body dies after the drown), and those server scripts stay untouched, so the feed
-- merges them here: one line per death. The first line shows at once; a second line about the same name within 8 s is
-- folded into it: a credited knock-off ("was knocked off by Y!") REPLACES the drowned text in the same toast (and keeps it on
-- screen 3 s more), a plain "was eliminated!" / a second "drowned!" adds nothing. A death the feed hasn't shown yet shows
-- as before. Cleared on Intermission / ResetToLobby / RoundStart.
local v300Feed = {}
do
	local recent = {} -- [name] = { at = os.clock(), h = toast handle (or nil), ko = true when the line already names a hitter }
	local WINDOW = 8
	local function nameOf(text)
		if type(text) ~= "string" then return nil end
		return string.match(text, "^(.-) drowned!$")
			or string.match(text, "^(.-) was knocked off by .+!$")
			or string.match(text, "^(.-) was eliminated!")
	end
	v300Feed.nameOf = nameOf
	local function fresh(name)
		local r = name and recent[name]
		if r and os.clock() - r.at <= WINDOW then return r end
		return nil
	end
	-- returns true when the line was handled (merged / dropped); false = show it as a new toast (then call remember).
	-- kind "water" (a drowned line) / "feed" (an elimination line). Two elimination lines are never merged (that is not one
	-- death said twice; the feed showed both before v300 and still does).
	function v300Feed.merge(text, kind)
		local name = nameOf(text)
		local r = fresh(name)
		if not r then return false end
		if kind == "feed" and r.kind == "feed" then return false end
		local isKO = string.find(text, " was knocked off by ", 1, true) ~= nil
		if isKO and not r.ko then
			r.ko = true
			local h = r.h
			if h and h.toast and h.toast.Parent then
				pcall(function()
					h.label.Text = v428Short(text) -- v428
					h.toast:SetAttribute("V300HoldUntil", os.clock() + 3)
					h.badge.BackgroundColor3 = Color3.fromRGB(255, 55, 80)
					h.icon.Image = sopIcon("hud_ko")
				end)
			end
		end
		return true
	end
	function v300Feed.remember(text, h, kind)
		local name = nameOf(text)
		if not name then return end
		recent[name] = { at = os.clock(), h = h, kind = kind, ko = string.find(text, " was knocked off by ", 1, true) ~= nil }
	end
	function v300Feed.reset() table.clear(recent) end
end

-- v251 (Tab): FINAL 3! / FINAL 2! callout when the round gets down to its last fighters (client-side, from the server's
-- existing AliveCount; RoundSystem untouched). Once per round each, only when the round started bigger than that, never on
-- top of your own ELIMINATED! moment, and it waits (up to 3 s) for any other centre popup to finish. Look + sound only.
local v251Said, v251Round = {}, 0
-- v251c (batch 15, overnight): spectators get FINAL 3 / FINAL 2 too. Before this,
-- the AliveCount handler below only tracked lastAlive / called this for fighters, so
-- an eliminated player spectating the climax saw only the alive pill tick 3 -> 2.
-- v302 already extended the timer / water % to spectators ("a fall-dead spectator's
-- pill keeps counting") but missed these lines; and this function's own inIt gate
-- (subtext only when still in it) already anticipated non-fighters seeing the ribbon.
-- Same guards as before: QuietHUD off, once per round, never over another centre
-- popup or your own ELIMINATED! moment (elimAt < 3 s). No subtext for spectators.
local function v251Final(n)
	if n ~= 3 and n ~= 2 then return end
	if quietHUD() then return end -- QuietHUD: no FINAL 3 / FINAL 2 ribbon or sting (N ALIVE says it)
	if not roundTotal or n >= roundTotal or v251Said[n] then return end
	v251Said[n] = true
	local myRound = v251Round
	task.spawn(function()
		task.wait(0.35)
		local waited = 0.35
		while centerPopup.Visible and waited < 3.35 do task.wait(0.15) waited += 0.15 end
		if myRound ~= v251Round or not (fighting or v302RoundLive) or lastAlive ~= n or centerPopup.Visible then return end
		local m = shared.SOP_RoundMemo
		if type(m) == "table" and m.elimAt and os.clock() - m.elimAt < 3 then return end
		local inIt = player:GetAttribute("InRound") == true
		if n == 3 then
			triggerCenterPopup("FINAL 3!", Color3.fromRGB(255, 154, 46), Color3.fromRGB(17, 17, 21), 1.6, true, false, inIt and "STAY ON!" or nil, Color3.fromRGB(240, 112, 15))
			roundSnd("Final3", nil, "Whoosh", 0.55)
		else
			triggerCenterPopup("FINAL 2!", Color3.fromRGB(169, 92, 245), Color3.fromRGB(17, 17, 21), 1.9, true, false, inIt and "1V1! WIN IT!" or nil, Color3.fromRGB(130, 64, 232))
			roundSnd("Final2", nil, "Rare", 0.55)
		end
	end)
end

-- v251b (batch 14, overnight): FIRST BLOOD! callout on the round's first elimination
-- (knock-off or drown), same pattern as v251 FINAL 3 / FINAL 2: client-side, from the
-- server's existing KillFeed / WaterDeath lines, once per round, QuietHUD-gated, never
-- on top of your own ELIMINATED! moment, waits (up to 3 s) for any other centre popup.
-- Look + sound only; RoundSystem untouched. The feed lines carry usernames / BotNames
-- (v229Feed.rewrite), so the sub shows the display name via v432Disp like the feed does.
local v251FirstBlood = false
local function v251FirstBloodCheck(line, kind)
	if v251FirstBlood then return end
	if quietHUD() then return end -- QuietHUD: no FIRST BLOOD ribbon or sting (the feed says it)
	if not fighting then return end
	local victim, hitter = string.match(line, "^(.-) was knocked off by (.+)!$")
	local sub, subCol
	if victim and hitter then
		sub = (hitter == player.Name or hitter == player.DisplayName)
			and "YOU DREW FIRST BLOOD!"
			or (v432Disp(hitter) .. " draws first blood")
		subCol = Color3.fromRGB(255, 215, 60)
	elseif kind == "water" then
		victim = string.match(line, "^(.-) drowned!$")
		if not victim then return end
		sub = v432Disp(victim) .. " drowned first"
		subCol = Color3.fromRGB(120, 200, 255)
	else
		return
	end
	v251FirstBlood = true
	local myRound = v251Round
	task.spawn(function()
		task.wait(0.35)
		local waited = 0.35
		while centerPopup.Visible and waited < 3.35 do task.wait(0.15) waited += 0.15 end
		if myRound ~= v251Round or not fighting or centerPopup.Visible then return end
		local m = shared.SOP_RoundMemo
		if type(m) == "table" and m.elimAt and os.clock() - m.elimAt < 3 then return end
		triggerCenterPopup("FIRST BLOOD!", Color3.fromRGB(255, 55, 80), Color3.fromRGB(17, 17, 21), 1.6, true, false, sub, subCol)
		roundSnd("FirstBlood", nil, "Rare", 0.55)
	end)
end

-- v300 (real client: v299 hid the ALIVE / timer pill in the lobby, so a player who died early couldn't see how long the
-- round has left or how many are still in it). A small plain strip "ROUND LIVE · N alive · m:ss" (white box, black outline,
-- the game's UI rules) at the top centre while a round runs and you are in the lobby (not in the round, the big pill not
-- shown). It never covers the lobby's top icons (daily calendar / Index / invite / Quests tab): it starts just under Roblox's
-- top bar and moves down below any of those it would touch, re-checked every second.
local v300Strip = new("Frame", {
	Name = "V300RoundStrip",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 64),
	Size = UDim2.new(0, 236, 0, 28),
	BackgroundColor3 = Color3.fromRGB(255, 255, 255),
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 19,
	Parent = nil, -- v658: removed (never parented, never shown)
})
corner(v300Strip, 10)
stroke(v300Strip, 2.5, Color3.fromRGB(17, 17, 21))
local v300StripLabel = new("TextLabel", {
	Name = "Text",
	Size = UDim2.new(1, -12, 1, 0),
	Position = UDim2.new(0, 6, 0, 0),
	BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne,
	Text = "ROUND LIVE",
	TextColor3 = Color3.fromRGB(17, 17, 21),
	TextSize = 15,
	TextScaled = false,
	ZIndex = 20,
	Parent = v300Strip,
})
local v300Secs, v300Alive = nil, nil
local v301Water = nil -- v301: the water's rise % while SUDDEN DEATH runs (the server sends no time then)
local v300AvoidRects, v300StripRefresh
local function v300StripText()
	local t = "ROUND LIVE"
	if v300Alive then t = t .. " · " .. v300Alive .. " alive" end
	if v301Water then t = t .. " · WATER " .. v301Water .. "%"
	elseif v300Secs then t = t .. " · " .. string.format("%d:%02d", math.floor(v300Secs / 60), v300Secs % 60) end
	return t
end
-- screen y (from the very top) of a ScreenGui's local y = 0 (RoundUI ignores the inset: its y IS the screen y)
local function v300GuiTop(sg)
	local ok, top = pcall(function()
		if sg.IgnoreGuiInset then return 0 end
		local ins = sg.ScreenInsets
		if ins == Enum.ScreenInsets.DeviceSafeInsets or ins == Enum.ScreenInsets.None then return 0 end
		return game:GetService("GuiService"):GetGuiInset().Y
	end)
	return ok and top or 0
end
local function v300Shown(o, sg)
	local x = o
	while x and x ~= sg do
		if x:IsA("GuiObject") and not x.Visible then return false end
		x = x.Parent
	end
	return sg.Enabled
end
-- the rects (screen pixels) the strip must never touch
v300AvoidRects = function()
	local out = {}
	local function add(sg, o)
		if o and o:IsA("GuiObject") and v300Shown(o, sg) and o.AbsoluteSize.X > 1 then
			local top = v300GuiTop(sg)
			table.insert(out, { x = o.AbsolutePosition.X, y = o.AbsolutePosition.Y + top, w = o.AbsoluteSize.X, h = o.AbsoluteSize.Y })
		end
	end
	local hud = pg and pg:FindFirstChild("HUD")
	if hud and hud:IsA("ScreenGui") then
		for _, nm in ipairs({ "DailyRewardsButton", "IndexButton", "Icon", "CurrencyContainer" }) do add(hud, hud:FindFirstChild(nm)) end
	end
	local q = pg and pg:FindFirstChild("QuestsGUI")
	if q and q:IsA("ScreenGui") then add(q, q:FindFirstChild("Container")) end
	return out
end
-- v301 (real client, v300 retest: at the top centre the strip sat on Roblox's open player list - its close X and the
-- "People" header, every time). It now sits at the BOTTOM CENTRE, right above the SPECTATE button (which moved there
-- too, DeviceLayout v301): the two things a player out of the round wants, together, far from the player list (top
-- right), the chat (bottom left), the top icons and the kill feed. It moves up past anything of ours it would touch
-- (the hotbar, the Spectate panel, the top icons). No SPECTATE button on screen: the same spot, worked out.
local function v301SpectRect()
	local hud = pg and pg:FindFirstChild("HUD")
	if not (hud and hud:IsA("ScreenGui")) then return nil end
	local icons = hud:FindFirstChild("Icons")
	local b = icons and icons:FindFirstChild("SpectateIconPanel")
	if not (b and b:IsA("GuiObject") and v300Shown(b, hud) and b.AbsoluteSize.X > 1) then return nil end
	local top = v300GuiTop(hud)
	return { x = b.AbsolutePosition.X, y = b.AbsolutePosition.Y + top, w = b.AbsoluteSize.X, h = b.AbsoluteSize.Y }
end
local function v301BottomRects()
	local out = {}
	local function add(sg, o)
		if sg and sg:IsA("ScreenGui") and o and o:IsA("GuiObject") and v300Shown(o, sg) and o.AbsoluteSize.X > 1 then
			local top = v300GuiTop(sg)
			table.insert(out, { x = o.AbsolutePosition.X, y = o.AbsolutePosition.Y + top, w = o.AbsoluteSize.X, h = o.AbsoluteSize.Y })
		end
	end
	local bp = pg and pg:FindFirstChild("BackpackHUD")
	if bp then for _, nm in ipairs({ "Hotbar", "Toggle", "Overflow" }) do add(bp, bp:FindFirstChild(nm)) end end
	local sp = pg and pg:FindFirstChild("SpectateGUI")
	if sp then add(sp, sp:FindFirstChild("Main")) end
	return out
end
local function v300PlaceStrip()
	local vp = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or Vector2.new(1280, 720)
	local w, h = v300Strip.AbsoluteSize.X, v300Strip.AbsoluteSize.Y
	if w < 2 then w, h = 236, 28 end
	local cx, y = vp.X / 2, nil
	local sr = v301SpectRect()
	if sr then
		cx = sr.x + sr.w / 2
		y = sr.y - 8 - h
	else
		y = vp.Y - math.floor(vp.Y * 0.2) - h
	end
	local x = cx - w / 2
	-- mouse/keyboard: if that spot would sit on Roblox's chat (bottom-left; small windows, e.g. 800x600), the strip goes
	-- right beside SPECTATE instead (same height), away from the chat
	if sr then
		local okC, chat = pcall(function()
			local UIS = game:GetService("UserInputService")
			if UIS.TouchEnabled and not UIS.MouseEnabled then return nil end
			local cfg = game:GetService("TextChatService"):FindFirstChildOfClass("ChatWindowConfiguration")
			if not cfg or cfg.HorizontalAlignment ~= Enum.HorizontalAlignment.Left then return nil end
			local cw, ch = vp.X * 0.4, vp.Y * 0.3
			local sz = cfg.AbsoluteSize
			if typeof(sz) == "Vector2" and math.abs(cfg.HeightScale - 1) < 0.001 and math.abs(cfg.WidthScale - 1) < 0.001
				and sz.X >= vp.X * 0.15 and sz.X <= vp.X * 0.8 and sz.Y >= vp.Y * 0.05 and sz.Y <= vp.Y * 0.6 then cw, ch = sz.X, sz.Y end
			cw *= cfg.WidthScale
			ch = ch * cfg.HeightScale + 48 + 44 -- + its tabs row + input bar
			return { x = 8, y = vp.Y - 8 - ch, w = cw, h = ch }
		end)
		if okC and chat and x < chat.x + chat.w + 8 and chat.x < x + w and y < chat.y + chat.h and chat.y < y + h then
			x = sr.x + sr.w + 8
			y = sr.y + (sr.h - h) / 2
			cx = x + w / 2
		end
	end
	local rects = v301BottomRects()
	for _, r in ipairs(v300AvoidRects()) do table.insert(rects, r) end
	if sr then table.insert(rects, sr) end
	for _ = 1, 6 do
		local moved = false
		for _, r in ipairs(rects) do
			if x < r.x + r.w and r.x < x + w and y < r.y + r.h and r.y < y + h then
				y = r.y - h - 6
				moved = true
			end
		end
		if not moved then break end
	end
	local gs = game:GetService("GuiService")
	local minY = 8
	pcall(function() minY = math.max(minY, gs:GetGuiInset().Y + 6) end)
	y = math.max(minY, y)
	v300Strip.Position = UDim2.new(0.5, math.floor(cx - vp.X / 2), 0, math.floor(y - v300GuiTop(screen)))
end
v300StripRefresh = function()
	-- v658 (the owner, Nov 3 2026: "remove the players left and all that"): the lobby strip "ROUND LIVE · N alive · m:ss" is
	-- gone; it never shows. (The in-round timer / ALIVE pill at the top is unchanged.)
	v300Strip.Visible = false
end
event.OnClientEvent:Connect(function(action, text)
	if action == "RoundStart" then v300Secs, v300Alive, v301Water = 60, nil, nil v302RoundLive = true
	elseif action == "TimerUpdate" then local n = tonumber(text) if n then v300Secs = math.max(0, math.floor(n)) v301Water = nil end
	elseif action == "AliveCount" then local n = tonumber(type(text) == "string" and string.match(text, "^(%d+)") or text) if n then v300Alive = n end
	elseif action == "SuddenDeath" or action == "WaterRising" then if v302RoundLive then v301Water = v301Water or 0 end -- v302: was `fighting`
	elseif action == "WaterLevel" then local n = tonumber(text) if n and v302RoundLive then v301Water = math.clamp(math.floor(n), 0, 100) end -- v302
	elseif action == "Intermission" or action == "ResetToLobby" or action == "Winner" then v300Secs, v300Alive, v301Water = nil, nil, nil v302RoundLive = false end
	task.defer(function() pcall(v300StripRefresh) end)
end)
player:GetAttributeChangedSignal("InRound"):Connect(function() task.defer(function() pcall(v300StripRefresh) end) end)
task.spawn(function() -- v302: off the moment Spectate opens, back the moment it closes
	local sp = pg and pg:WaitForChild("SpectateGUI", 30)
	if sp and sp:IsA("ScreenGui") then sp:GetPropertyChangedSignal("Enabled"):Connect(function() task.defer(function() pcall(v300StripRefresh) end) end) end
end)
task.spawn(function()
	while true do
		task.wait(1)
		pcall(v300StripRefresh)
	end
end)


-- v311 (real Roblox app, v309 y1: the "ROUND STARTING! Starting in 1... SKIP (0/1)" box stayed up 2-4 s on the pillar, its SKIP
-- button dead there - the server stops listening for skip votes before the teleport): the server sets InRound as it puts you
-- on your pillar, so the box goes right then. Lobby players and spectators (InRound false) keep it exactly as before.
player:GetAttributeChangedSignal("InRound"):Connect(function()
	if player:GetAttribute("InRound") == true and not fighting and bannerFrame.Visible then showBanner(false) end
end)

-- Water onset: one brief environmental cue instead of the two central announcement ribbons.
local waterOnsetDone = false
local waterOnsetFX
pcall(function() waterOnsetFX = require(RS.ItemSystem.LabFX) end)
local function resetWaterOnset()
 waterOnsetDone = false
 if waterOnsetFX then waterOnsetFX.cancelWaterRiseTremor() end
end
player.CharacterAdded:Connect(resetWaterOnset)
player:GetAttributeChangedSignal("InRound"):Connect(function()
 if player:GetAttribute("InRound") ~= true and waterOnsetFX then waterOnsetFX.cancelWaterRiseTremor() end
end)
-- Batch 40 (draft augments, BedWars Arena Solos pattern): 3 icon cards, centre
-- screen, shown during the intermission before every 3rd round. No words: each
-- augment is a colour + the game's own SOPIcons image (v235: no Roblox emoji in
-- RoundUI). Tap a card to pick it (fires SkipVote "augment" <id>); the picked
-- card gets a gold outline and the others dim. One active augment per player
-- (SOPAug attribute, session-only); the draft hides at RoundStart / RoundBanner
-- / Winner / lobby, and a missed draft just keeps the previous augment.
local augmentFrame = nil
local augmentCards = {}
local augmentPicked = nil
local AUGMENT_DEFS = {
	power = { color = Color3.fromRGB(255, 80, 60), icon = "act_slam" },
	guard = { color = Color3.fromRGB(60, 200, 110), icon = "act_shield" },
	swift = { color = Color3.fromRGB(60, 150, 255), icon = "hud_timer" },
}
local function hideAugmentDraft()
	if augmentFrame then augmentFrame.Visible = false end
end
local function showAugmentDraft(a, b, c)
	local ids = { a, b, c }
	local hs = HS()
	if not augmentFrame then
		local w = math.floor((92 * 3 + 12 * 2) * hs)
		local h = math.floor(92 * hs)
		augmentFrame = new("Frame", {
			Name = "AugmentDraft",
			Size = UDim2.new(0, w, 0, h),
			Position = UDim2.new(0.5, -math.floor(w / 2), 0.5, -math.floor(h / 2)),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Parent = screen,
		})
		for i, id in ipairs({ "power", "guard", "swift" }) do
			local def = AUGMENT_DEFS[id]
			local card = new("TextButton", {
				Name = "AugCard_" .. id,
				Size = UDim2.new(0, math.floor(92 * hs), 0, math.floor(92 * hs)),
				Position = UDim2.new(0, math.floor((i - 1) * (92 + 12) * hs), 0, 0),
				BackgroundColor3 = def.color,
				BorderSizePixel = 0,
				Text = "",
				AutoButtonColor = true,
				Parent = augmentFrame,
			})
			corner(card, 16)
			new("ImageLabel", {
				Size = UDim2.new(0, math.floor(56 * hs), 0, math.floor(56 * hs)),
				Position = UDim2.new(0.5, -math.floor(28 * hs), 0.5, -math.floor(28 * hs)),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Image = sopIcon(def.icon),
				ImageColor3 = Color3.fromRGB(255, 255, 255),
				Parent = card,
			})
			local ring = new("UIStroke", {
				Color = Color3.fromRGB(255, 210, 40),
				Thickness = 4,
				Enabled = false,
				Parent = card,
			})
			card.MouseButton1Click:Connect(function()
				if augmentPicked then return end
				augmentPicked = id
				ring.Enabled = true
				for otherId, other in pairs(augmentCards) do
					if otherId ~= id then other.card.BackgroundTransparency = 0.5 end
				end
				if skipEvent then skipEvent:FireServer("augment", id) end
			end)
			augmentCards[id] = { card = card, ring = ring }
		end
	end
	-- Fresh offer: clear the old pick, show the offered cards.
	augmentPicked = nil
	for id, parts in pairs(augmentCards) do
		parts.card.BackgroundTransparency = 0
		parts.ring.Enabled = false
		parts.card.Visible = false
		for _, offered in ipairs(ids) do
			if offered == id then parts.card.Visible = true break end
		end
	end
	augmentFrame.Visible = true
end
event.OnClientEvent:Connect(function(action, text, text2, text3)
 if action == "Intermission" or action == "RoundStart" or action == "ResetToLobby" or action == "Winner" then resetWaterOnset() end
	if action == "Intermission" or action == "ResetToLobby" then v229Feed.reset() end -- v229: a new life for everyone
	if action == "Intermission" or action == "ResetToLobby" or action == "RoundStart" then v300Feed.reset() end -- v300
	if action == "Intermission" then
		hideAugmentDraft()
		fighting = false
		v302RoundLive = false
		matchStatusContainer.Visible = false
		waterBarBg.Visible = false
		if os.clock() - winnerShownAt > 6 then hideWinnerModal() end -- v55: don't cut a just-shown result short
		
		barTitle.Text = "INTERMISSION"
		barMsg.Text = text or "Waiting for players..."
		bannerHeader.BackgroundColor3 = Color3.fromRGB(40, 180, 255)
		headerGrad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(110, 215, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(30, 145, 245)),
		})
		showBanner(true)
		
	elseif action == "Countdown" then
		if not fighting then
			if text == "" then
				showBanner(false)
			elseif text == "GO!" or text == "3" or text == "2" or text == "1" then
				showBanner(false) -- v305 (real client: the "ROUND STARTING! Starting in 1..." box stayed up through the 3-2-1)
				local col = text == "GO!" and Color3.fromRGB(60, 255, 100) or Color3.fromRGB(255, 210, 40)
				if player:GetAttribute("InRound") == true then -- v304: round-phase popups only for players in the round
					triggerCenterPopup(text, col, Color3.fromRGB(17, 17, 21), 0.85, true)
				end
				if text == "GO!" then roundSnd("Countdown", text, "Success", 0.6) else roundSnd("Countdown", text, "Beep", 0.4) end
			elseif player:GetAttribute("InRound") == true then
				showBanner(false) -- v311: already on your pillar: no "Starting in 1... SKIP" box (SKIP is dead from here on)
			else
				barTitle.Text = "ROUND STARTING!"
				barMsg.Text = text or ""
				bannerHeader.BackgroundColor3 = Color3.fromRGB(255, 160, 20)
				headerGrad.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 215, 60)),
					ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 140, 10)),
				})
				showBanner(true)
			end
		end
		
	elseif action == "RoundBanner" then
		hideAugmentDraft()
		if not fighting then showBanner(false) end -- v305: the ROUND STARTING box goes when the fight is announced (3-2-1 next)
		if player:GetAttribute("InRound") == true then -- v304: only for players in the round
			triggerCenterPopup("FIGHT!", Color3.fromRGB(255, 75, 95), Color3.fromRGB(17, 17, 21), 1.6, true)
		end
		sfx("Whoosh", 0.55)
		
	elseif action == "RoundStart" then
		hideAugmentDraft()
		fighting = true
		v302RoundLive = true
		roundTotal, lastAlive = nil, nil
		v331.place = nil -- v331
		v251Round += 1 table.clear(v251Said) v251FirstBlood = false -- v251: a fresh round can call FINAL 3 / FINAL 2 again (and FIRST BLOOD)
		showBanner(false)
		matchStatusContainer.Visible = v299StatusWanted()
		waterBarBg.Visible = false
		waterFill.Size = UDim2.new(0, 0, 1, 0)
		updateTimerVisual(60)
		
	elseif action == "TimerUpdate" then
		if fighting or v302RoundLive then -- v302: + a live round (a fall-dead spectator's pill keeps counting)
			matchStatusContainer.Visible = v299StatusWanted()
			updateTimerVisual(text)
		end
		
	elseif action == "AliveCount" then
		if text then
			local num = text:match("^(%d+)") or text
			local n = tonumber(num)
			-- v251c (batch 15): spectators track the count too, so FINAL 3 / FINAL 2 fires
			-- for them as well (v302 pattern: fighting or v302RoundLive, same as the timer).
			if n and (fighting or v302RoundLive) then lastAlive = n if not roundTotal then roundTotal = n end end
			aliveLabel.Text = num .. " ALIVE"
			punchAliveCard()
			if n and (fighting or v302RoundLive) then pcall(v251Final, n) end
		end
		
	elseif action == "SuddenDeath" then
  -- The world announces the rise. Keep the existing actionable water meter/timer.
  waterBarBg.Visible = false -- One water indicator: retain the top timer pill only.
  waterFill.Size = UDim2.new(1, 0, 0, 0)
  if fighting or v302RoundLive then v301WaterTimer(0) end

 elseif action == "WaterRising" then
  if player:GetAttribute("InRound") == true and not waterOnsetDone then
   waterOnsetDone = true
   roundSnd("WaterRising", text, nil)
   if waterOnsetFX then waterOnsetFX.waterRiseTremor() end
  end
  waterBarBg.Visible = false -- One water indicator: retain the top timer pill only.

	elseif action == "WaterLevel" then
		local pct = tonumber(text) or 0
		waterBarBg.Visible = false -- One water indicator: retain the top timer pill only.
		TweenService:Create(waterFill, TweenInfo.new(0.2, Enum.EasingStyle.Quad), {
			Size = UDim2.new(1, 0, math.clamp(pct / 100, 0, 1), 0),
		}):Play()
		waterText.Text = "WATER " .. pct .. "%"
		if fighting or v302RoundLive then v301WaterTimer(pct) end -- v301 (v302: + live round)
		
	elseif action == "KillFeed" then
		if text then
			pcall(v331.note, text, " was eliminated!") -- v331: your place, before the AliveCount that follows drops you
			local line = v229Feed.rewrite(text) -- v229: "... was knocked off by <hitter>!"
			-- GuiFixNov11b (the owner: repeated knock-out lines stacked into the corner): on a phone, a second knock-off by the
			-- same player within 6 s updates that player's line ("nateLi knocked off 2 players!") instead of a new line
			local mergedKO = false
			if gfx() and DP.IsPhone then
				pcall(function()
					local _, hitter = string.match(line, "^(.-) was knocked off by (.+)!$")
					if not hitter then return end
					for _, c in ipairs(killFeedContainer:GetChildren()) do
						if c.Name == "KillToast" and c:GetAttribute("KOHitter") == hitter and os.clock() - (c:GetAttribute("KOAt") or 0) < 6 then
							local n = (c:GetAttribute("KOCount") or 1) + 1
							c:SetAttribute("KOCount", n) c:SetAttribute("KOAt", os.clock())
							c:SetAttribute("V300HoldUntil", os.clock() + 4)
							local lab = c:FindFirstChildWhichIsA("TextLabel", true)
							for _, d in ipairs(c:GetDescendants()) do if d:IsA("TextLabel") and string.find(d.Text, " by ", 1, true) then lab = d break end end
							if lab then lab.Text = v428Short(tostring(v432Disp(hitter)) .. " knocked off " .. n .. " players!") end
							mergedKO = true
							return
						end
					end
				end)
				if mergedKO then sfx("KO", 0.45) end
			end
			if not mergedKO and not v300Feed.merge(line, "feed") then -- v300: one line per death
				local tst = addKillFeedToast(line, false)
				pcall(function()
					local _, hitter = string.match(line, "^(.-) was knocked off by (.+)!$")
					local tt = type(tst) == "table" and tst.toast or nil
					if tt and hitter then tt:SetAttribute("KOHitter", hitter) tt:SetAttribute("KOAt", os.clock()) end
				end)
				v300Feed.remember(line, tst, "feed")
				sfx("KO", 0.45)
				pcall(v251FirstBloodCheck, line, "feed")
			end
		end
		
	elseif action == "WaterDeath" then
		if text then
			pcall(v331.note, text, " drowned!") -- v331
			if not v300Feed.merge(text, "water") then -- v300: one line per death
				v300Feed.remember(text, addKillFeedToast(text, true), "water")
				sfx("Splash", 0.5)
				pcall(v251FirstBloodCheck, text, "water")
			end
		end
		
	elseif action == "ItemReceived" then
		-- v238: ItemsV2 shows its own receive card (icon + name + verb); skip the old generic "You got an item!" toast then
		if text and not game:GetService("ReplicatedStorage"):FindFirstChild("ItemsV2Event") then
			addKillFeedToast(text, false, "gift")
			sfx("Unlock", 0.4)
		end

	elseif action == "BackpackFull" then -- v60 (v311: the cap is ItemCap.MAX in ServerScriptService.ItemCap, 6 now, not 20)
		-- v341: once per fill (see v341Bag above): the server re-sends this every ~20 s while the bag stays full
		if text then
			local m = tonumber(string.match(text, "%((%d+)"))
			if m and m > 0 then v341Bag.max = m end
			if not v341Bag.shown then
				v341Bag.shown = true
				local pv = game:GetService("ReplicatedStorage"):FindFirstChild("PolishNov11") -- v(Nov 11 polish): the hotbar's BAG FULL pill says it
				if not (pv and pv.Value == true) then addKillFeedToast(text, false, "bag") end
			end
		end
		
	elseif action == "Winner" then
		hideAugmentDraft()
		-- v395: "everyone went out together" = nobody placed: your ELIMINATED! card drops its "#4 OF 12" chip (the draw card says it)
		if text == "Draw / No Winner" then
			v427.drawAt = os.clock() -- v427: a held (drown) ELIMINATED! card will not show after this
			pcall(function()
				local m = roundMemo()
				if m.elimAt and os.clock() - m.elimAt < 4 then
					m.elimSub, m.elimSubCol = nil, nil
					if centerPopup.Visible and centerText.Text == "ELIMINATED!" then centerSub.Text = "" centerSub.Visible = false end
				end
				-- v395d (real client on v395: the ELIMINATED! word sat over the DRAW screen's title for ~1.5 s): a draw takes your
				-- ELIMINATED! moment off at once (the DRAW screen says it), and the respawn carry-over will not bring it back
				if centerPopup.Visible and centerText.Text == "ELIMINATED!" then
					popupSeq += 1
					stopPopupTweens()
					centerPopup.Visible = false
					centerScale.Scale = 0.1
					centerRays.Visible = false
					centerSub.Visible = false
				end
				m.elimAt = nil
			end)
		end
		fighting = false
		v302RoundLive = false
		matchStatusContainer.Visible = false
		waterBarBg.Visible = false
		showWinnerModal(text or "Winner!")
		roundSnd("Winner", text, "Victory", 0.6)
		
	elseif action == "ResetToLobby" then
		hideAugmentDraft()
		fighting = false
		v302RoundLive = false
		matchStatusContainer.Visible = false
		waterBarBg.Visible = false
		showBanner(false)
		roundSnd("ResetToLobby", text, nil) -- v287: was silent
		-- v55: the server fires ResetToLobby in the same frame as Winner; closing here made the modal flash for a frame.
		-- A modal shown in the last 6 s stays up (its own 7 s timer or AWESOME! closes it).
		if os.clock() - winnerShownAt > 6 then hideWinnerModal() end
		
	elseif action == "CenterLoot" then
		-- Batch 30 (v1354): the centre orb is now always an Epic item (Stomp Boots /
		-- Tornado Fan) and the server announces it. Same centre popup as FINAL 3! /
		-- FIRST BLOOD! (gold ribbon via CenterPopupV2); fighters and spectators in a
		-- live round see it, lobby players do not. "EPIC LOOT!" is not a QUIET_WORD.
		if text and text ~= "" and (fighting or v302RoundLive) then
			triggerCenterPopup("EPIC LOOT!", Color3.fromRGB(255, 200, 0), Color3.fromRGB(17, 17, 21), 1.6, true, false, text .. " is at the centre!", Color3.fromRGB(240, 170, 20))
			sfx("Unlock", 0.4)
		end

	elseif action == "AugmentDraft" then
		-- Batch 40: the server offers 3 augment ids (text, text2, text3).
		-- Only during the intermission, only while not fighting.
		if not fighting then pcall(showAugmentDraft, text, text2, text3) end

	elseif action == "SkipVoteUpdate" then
		skipBtn.Text = "SKIP (" .. (text or "0") .. ")"
	end
end)

-- v80 (Tab): pick up a popup / result card the previous build (destroyed by the respawn above) was still showing.
-- RoundPopupSkin (StarterPlayerScripts, never rebuilt) also notes every "Winner" event in the memo, in case the old
-- build was removed before its own handler ran. (0.1 s later, so RoundPopupSkin has skinned this build first.)
task.delay(0.1, function()
	local ok, err = pcall(function()
		local m = shared.SOP_RoundMemo
		if type(m) ~= "table" then return end
		local now = os.clock()
		local wAt, wText = m.winnerAt, m.winnerText
		if m.evWinnerAt and (not wAt or m.evWinnerAt > wAt + 1) then wAt, wText = m.evWinnerAt, m.evWinnerText end
		local dismissed = m.winnerDismissedAt and wAt and m.winnerDismissedAt >= wAt
		if wAt and not dismissed and now - wAt < 5.5 and not winnerModal.Visible then
			showWinnerModal(wText or "Winner!", wAt)
		elseif m.elimAt and now - m.elimAt < 1.5 and not centerPopup.Visible then
			triggerCenterPopup("ELIMINATED!", Color3.fromRGB(255, 70, 85), Color3.fromRGB(17, 17, 21), math.max(0.4, 1.8 - (now - m.elimAt)), false, true, m.elimSub, m.elimSubCol)
		end
	end)
	if not ok then warn("[RoundUI] v80 carry-over: " .. tostring(err)) end
end)
````

## s0347-part-1

Path: `StarterGui/SOPClientScripts/SoundSystem.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `a621da5c6bd0356e0274260b67b9c32f3a03a04876af0ed3e3cab50b7e77778d`.

````lua
-- SoundSystem: music & SFX driven by round state and settings
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundManager = require(ReplicatedStorage:WaitForChild("SoundManager", 5))

local player = Players.LocalPlayer
SoundManager:init(player)
-- v199 (Tab, iPad perf): this script now runs ONCE per session (it used to restart on every respawn). SoundManager puts its
-- SFX + Music folders loose in PlayerGui, which a respawn wipes (the restart used to rebuild them), so they move into a
-- ScreenGui that survives respawns. Same sounds, same volumes.
do
	local audioPg = player:WaitForChild("PlayerGui", 10)
	if audioPg then
		local holder = audioPg:FindFirstChild("SOPAudio")
		if not holder then
			holder = Instance.new("ScreenGui")
			holder.Name = "SOPAudio"
			holder.ResetOnSpawn = false
			holder:SetAttribute("PanelHudKeep", true) -- never toggled by the panel hider (holds sounds only)
			holder.Parent = audioPg
		end
		for _, n in ipairs({ "SFX", "Music" }) do
			local f = audioPg:FindFirstChild(n)
			if f and f:IsA("Folder") then f.Parent = holder end
		end
	end
end

-- === MUSIC BY ROUND STATE ===
-- v288 (Tab): VICTORY MUSIC. The server fires "Winner" and "ResetToLobby" in the same frame (and never a "Victory" event),
-- so the round's end always jumped straight to the lobby track. Now, when the round ends with a real winner
-- ("<name> won the round!"), the music holds for VICTORY_HOLD seconds (the win modal is up ~6 s), and the lobby track comes
-- back after it. ResetToLobby / Intermission / a respawn in the lobby during that hold don't cut it; the next round's
-- banner / start does. Draws and "Round ended early" keep the old behaviour. Client-only: the RoundSystem is not touched.
-- v290 (Tab): only the WINNER hears the Victory track (v288 played it for everyone, so losers heard it over their lose
-- sting). "I won" = the same test as the v287 round stingers (SOPAudio.iWon: InRound == true, or my name in the winner
-- text). Everyone: the battle track fades out under the stinger. Winner: the win sting lands first, then the Victory track
-- fades up underneath it (VIC_DELAY / VIC_FADE). Losers: their lose sting, then quiet. Both: the lobby track returns at
-- VICTORY_HOLD, exactly as before.
local VICTORY_HOLD = 9.5
local VIC_DELAY = 1.2 -- the win sting's hit lands before the Victory track starts
local VIC_FADE = 2.5 -- the Victory track fades up under the sting's tail
local DUCK_FADE = 0.6 -- winner: battle music out quickly so the sting is clean
local LOSE_FADE = 1.2 -- loser: battle music fades out under the lose sting
local SOPA = nil
pcall(function()
	local m = ReplicatedStorage:FindFirstChild("SOPAudio")
	if m then
		local a = require(m)
		if type(a) == "table" and type(a.iWon) == "function" then SOPA = a end
	end
end)
local function iWon(text)
	if SOPA then
		local ok, r = pcall(SOPA.iWon, text)
		if ok then return r == true end
	end
	return tostring(text or "") == player.Name .. " won the round!"
end
local function stopMusic(fade)
	if SoundManager.stopMusic then pcall(function() SoundManager:stopMusic(fade) end) end
end
local victoryUntil = 0
local victoryGen = 0
local function inVictory() return os.clock() < victoryUntil end
local function startVictory(won)
	victoryGen += 1
	local gen = victoryGen
	victoryUntil = os.clock() + VICTORY_HOLD
	stopMusic(won and DUCK_FADE or LOSE_FADE)
	if won then
		task.delay(VIC_DELAY, function()
			if gen ~= victoryGen then return end
			SoundManager:playMusic("Victory", VIC_FADE)
		end)
	end
	task.delay(VICTORY_HOLD, function()
		if gen ~= victoryGen then return end
		victoryUntil = 0
		if player:GetAttribute("InRound") == true then return end -- a new round already owns the music
		SoundManager:playMusic("Lobby", 2)
	end)
end
local function endVictory() victoryGen += 1 victoryUntil = 0 end
local roundEvent = ReplicatedStorage:WaitForChild("RoundUIEvent", 5)
if roundEvent then
	roundEvent.OnClientEvent:Connect(function(eventType, data)
		if eventType == "Winner" then
			if string.find(tostring(data or ""), " won the round", 1, true) then startVictory(iWon(data)) end
		elseif eventType == "Intermission" or eventType == "ResetToLobby" then
			if not inVictory() then SoundManager:playMusic("Lobby", 2) end
		elseif eventType == "RoundBanner" or eventType == "RoundStart" or eventType == "TimerUpdate" or eventType == "SuddenDeath" then
			endVictory()
			SoundManager:playMusic("Battle", 1.5)
		elseif eventType == "Victory" then
			SoundManager:playMusic("Victory", 1)
		end
	end)
end

-- v292 (bug lab): a mid-round joiner, and anyone respawning in the lobby after dying mid-round, got the lobby track until
-- the server's next 1 s TimerUpdate brought the battle music back. A round is on when any player is InRound (that
-- attribute replicates with the player, so it's readable the moment this script starts).
local function roundLive()
	local ok, live = pcall(function()
		for _, p in ipairs(Players:GetPlayers()) do
			if p:GetAttribute("InRound") == true then return true end
		end
		return false
	end)
	return ok and live == true
end
-- Start lobby music (v292: or the battle music straight away when a round is already on)
SoundManager:playMusic(roundLive() and "Battle" or "Lobby", 1)

-- === VOLUME CHANGE HOOKS ===
player:GetAttributeChangedSignal("MusicVolume"):Connect(function()
	local v = player:GetAttribute("MusicVolume") or 1
	SoundManager:setMusicVolume(v)
end)

-- === UI CLICK SOUNDS (light tap) ===
local function attachClickSound(guiObj)
	if guiObj:IsA("GuiButton") then
		guiObj.MouseButton1Click:Connect(function()
			-- v252: obeys the Settings "UI Sounds" switch (and SoundManager drops a 2nd click on the same press)
			if SoundManager.playUI then SoundManager:playUI("Click", 0.4) else SoundManager:playSFX("Click", 0.4) end
		end)
	end
end

local playerGui = player:WaitForChild("PlayerGui", 5)
if playerGui then
	playerGui.DescendantAdded:Connect(attachClickSound)
	for _, d in ipairs(playerGui:GetDescendants()) do
		attachClickSound(d)
	end
end

-- v252: the Roll machine's reel ticks are its own Sounds (RollUI ReelTick); UI Sounds OFF silences them too, through a
-- local SoundGroup (volume 1 = exactly as before, 0 = off). RollView itself is not edited.
do
	local grp = Instance.new("SoundGroup")
	grp.Name = "SOPUISounds"
	grp.Volume = 1
	pcall(function() grp.Parent = game:GetService("SoundService") end)
	-- v278: also follows the v266 "UI Volume" slider like every other menu sound (nil = 100 %, exactly as before)
	local function paintGroup()
		local v = player:GetAttribute("UIVolume")
		v = (type(v) == "number") and math.clamp(v, 0, 1) or 1
		grp.Volume = (player:GetAttribute("UISounds") == false) and 0 or v
	end
	paintGroup()
	player:GetAttributeChangedSignal("UISounds"):Connect(paintGroup)
	player:GetAttributeChangedSignal("UIVolume"):Connect(paintGroup)
	local function watch(d)
		if d:IsA("Sound") and d.Name == "ReelTick" then pcall(function() d.SoundGroup = grp end) end
	end
	if playerGui then
		playerGui.DescendantAdded:Connect(watch)
		for _, d in ipairs(playerGui:GetDescendants()) do watch(d) end
	end
end

-- === PRELOAD SFX ASSETS (click, roll, etc.) ===
-- Use a table of preloaded sounds to avoid lag on first play
local sfxPreload = {}
local function preload(id, name)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = 0
	s.Parent = SoundManager:init(player) and nil -- won't work; just store
	-- Instead store in a folder
	if not sfxPreload[name] then
		s.Parent = playerGui or player
		sfxPreload[name] = s
	end
end

-- Preload common sounds (use roblox asset IDs later, placeholder)
-- preload("rbxassetid://", "Click")

-- v199: as before (the restarted copy began with the lobby track), a respawn switches the music to the lobby track
-- v278: ...but not while you're in a round: a kit morph swaps your body at round start, and that used to cut the lobby track
-- into the countdown / fight until the next round message brought Battle back
player.CharacterAdded:Connect(function()
	if player:GetAttribute("InRound") == true then return end
	if roundLive() then return end -- v292: died mid-round: the round's battle music keeps going (no 1 s lobby blip)
	if inVictory() then return end -- v288/v290: the respawn back to the lobby doesn't cut the post-round hold (it hands over itself)
	task.spawn(function() pcall(function() SoundManager:playMusic("Lobby", 0.3) end) end)
end)
````

## s0348-part-1

Path: `StarterGui/SOPClientScripts/UIPolishVide.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `6807f878f648a9a214e1cb014942205e56f849f6b1cc33ad8f53827f5866e059`.

````lua
-- Vide-powered UI polish: animated counters + smooth button hover/press (FIXED - no leaks)
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService") -- v944

local player = Players.LocalPlayer
if not player then return end

local videModule = RS:WaitForChild("Vide", 5)
if not videModule then return end
local vide = require(videModule)

local source = vide.source
local spring = vide.spring
local effect = vide.effect
local cleanup = vide.cleanup

local pg = player:WaitForChild("PlayerGui", 10)
if not pg then return end

local function isCounter(inst)
	if not inst:IsA("TextLabel") then return false end
	-- v395b (Tab, Oct 22; real-client playtest: the round countdown showed "2" for 3 s, never "3"/"1"): the round's 3-2-1 badge
	-- (CenterPopupV2's "CountText") is a word, not a counter; springing it from 3 to 2 to 1 drew "2" the whole time.
	if inst:FindFirstAncestor("CenterPopupGUI") then return false end
	local n = string.lower(inst.Name)
	return n:find("coin") or n:find("roll") or n:find("cash") or n:find("count") or n:find("currency")
end

local tracked = {}
local hooked = {}

local function hookCounter(label)
	if tracked[label] then return end
	-- v(Nov 9, bug fix: the Blessings panel's "41/17" counter): the counter used to start from ALL the digits glued together
	-- ("13 / 17" -> 1317) and then took its own in-between frames ("7 / 17") as new targets, so a label that a script sets
	-- (not only coins) could stop on a wrong number. It now starts from the first number, keeps the words around it, and
	-- ignores the text it wrote itself; a label with no number yet is left alone (no stray "0").
	local first = label.Text:match("%d+")
	local startNum = tonumber(first or "") or 0
	local target = source(startNum)
	local prefix, suffix = "", ""
	local hasNum = first ~= nil
	local lastWritten = nil
	if first then
		local s0, e0 = label.Text:find(first, 1, true)
		prefix = label.Text:sub(1, s0 - 1)
		suffix = label.Text:sub(e0 + 1)
	end
	local conns = {}

	local destroyRoot = vide.root(function()
		local animated = spring(function() return target() end, 0.35, 1)
		effect(function()
			if not label.Parent then return end
			local v = animated()
			if not hasNum then return end
			local t = prefix.. tostring(math.floor(v + 0.5)).. suffix
			lastWritten = t
			label.Text = t
		end)
		cleanup(function()
			for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
		end)
	end)

	conns[1] = label:GetPropertyChangedSignal("Text"):Connect(function()
		local raw = label.Text
		if raw == lastWritten then return end -- v(Nov 9): our own frame, not a new value
		local numStr = raw:match("%d+")
		if not numStr then return end
		hasNum = true
		local num = tonumber(numStr)
		if not num then return end
		local s, e = raw:find(numStr, 1, true)
		if not s then return end
		prefix = raw:sub(1, s - 1)
		suffix = raw:sub(e + 1)
		if math.abs(num - target()) > 0.5 then target(num) end
	end)
	conns[2] = label.Destroying:Connect(function()
		if destroyRoot then destroyRoot() end
			tracked[label] = nil
	end)

	tracked[label] = {root = destroyRoot, conns = conns}
end

local function hookButton(btn)
	if hooked[btn] then return end
	if not (btn:IsA("TextButton") or btn:IsA("ImageButton")) then return end

	local uiScale = btn:FindFirstChildOfClass("UIScale")
	if not uiScale then
		uiScale = Instance.new("UIScale")
		uiScale.Scale = 1
		uiScale.Parent = btn
	end

	local target = source(1)
	local conns = {}

	local destroyRoot = vide.root(function()
		local animated = spring(function() return target() end, 0.16, 0.55) -- v944: a touch springier (was 0.18, 0.75)
		effect(function()
			if not btn.Parent then return end
			uiScale.Scale = animated()
		end)
		cleanup(function()
			for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
		end)
	end)

	-- v944 (Tab, Nov 9 2026 feel pass; owner: "feedback on everything ... button presses"): a real press squish. Down = 0.92
	-- (0.95 when the button isn't centre-anchored, so it doesn't visibly slide toward its corner), released with a little
	-- overshoot; hover grow (1.04) only with a mouse: on phones a tap used to leave the button stuck at 1.05. Screen-sized
	-- click-catchers / backdrops don't squish at all. Only this UIScale's target changed; Size / Position are never touched.
	local function hoverOK() return UIS.MouseEnabled and not UIS.TouchEnabled end
	local function backdrop()
		local cam = workspace.CurrentCamera
		local vs = cam and cam.ViewportSize or Vector2.new(1280, 720)
		local s = btn.AbsoluteSize
		return s.X >= vs.X * 0.6 and s.Y >= vs.Y * 0.6
	end
	local hovering = false
	conns[1] = btn.MouseEnter:Connect(function() if hoverOK() then hovering = true target(1.04) end end)
	conns[2] = btn.MouseLeave:Connect(function() hovering = false target(1) end)
	conns[3] = btn.MouseButton1Down:Connect(function()
		if player:GetAttribute("ReducedMotion") == true or backdrop() then return end
		local ap = btn.AnchorPoint
		local v = (math.abs(ap.X - 0.5) < 0.01 and math.abs(ap.Y - 0.5) < 0.01) and 0.92 or 0.95
		target(v)
		-- a press that closes its own panel never gets its MouseButton1Up: spring back anyway, so the button is never left
		-- squished for the next time the panel opens
		task.delay(0.45, function() if btn.Parent and target() == v then target(hovering and 1.04 or 1) end end)
	end)
	conns[4] = btn.MouseButton1Up:Connect(function() target(hovering and 1.04 or 1) end)
	conns[5] = btn.Destroying:Connect(function()
		if destroyRoot then destroyRoot() end
			hooked[btn] = nil
	end)

	hooked[btn] = {root = destroyRoot, conns = conns}
end

local function scan(inst)
	if isCounter(inst) then hookCounter(inst)
	elseif inst:IsA("TextButton") or inst:IsA("ImageButton") then hookButton(inst) end
end

for _, desc in ipairs(pg:GetDescendants()) do scan(desc) end
pg.DescendantAdded:Connect(scan)
pg.DescendantRemoving:Connect(function(inst)
	local t = tracked[inst]
	if t and t.root then t.root() tracked[inst] = nil end
	local h = hooked[inst]
	if h and h.root then h.root() hooked[inst] = nil end
end)
````

## s0349-part-1

Path: `StarterGui/SOPClientScripts/UnderwaterBubbles.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `9165d6f043b4389c3991146e1e33522051ff69dc5b229e24754bc1274d0bd200`.

````lua
local player = game.Players.LocalPlayer
if not player then return end

local WaterHeight = require(game:GetService("ReplicatedStorage"):WaitForChild("SOPPresentationWaterHeight"))

local function spawnBubble()
	local char = player.Character
	if not char then return end
	local head = char:FindFirstChild("Head")
	if not head then return end
	
	local bubble = Instance.new("Part")
	bubble.Anchored = true
	bubble.CanCollide = false
	bubble.Size = Vector3.new(0.3, 0.3, 0.3)
	bubble.Shape = Enum.PartType.Ball
	bubble.Material = Enum.Material.Glass
	bubble.Color = Color3.fromRGB(215, 240, 248) -- SOP Test v211 (v210 220,244,250) (v209 220,245,245): clear air bubbles with a hint of turquoise (v208 225,238,245; v207 195,245,240)
	bubble.Transparency = 0.5
	bubble.CFrame = head.CFrame * CFrame.new(math.random(-1,1), math.random(-1,1), math.random(-1,1))
	bubble.Parent = workspace
	
	-- Float upward and pop
	local startY = bubble.Position.Y
	local targetY = startY + 10
	game.TweenService:Create(bubble, TweenInfo.new(1.5), {Position = Vector3.new(bubble.Position.X, targetY, bubble.Position.Z), Transparency = 1}):Play()
	game.Debris:AddItem(bubble, 2)
end

task.spawn(function()
	while true do
		local char = player.Character
		if char then
			local root = char:FindFirstChild("HumanoidRootPart")
			if root and root.Position.Y < WaterHeight.get() - 15 then
				spawnBubble()
			end
		end
		task.wait(0.3)
	end
end)
````

## s0350-part-1

Path: `StarterGui/SOPClientScripts/UnderwaterEffect.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `df70cf3c7be267be8d3159022260c9de2d12c48d0895892ae43b1b939ee8ed64`.

````lua
--!strict
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
if not player then return end

-- Clean up any duplicate/stale underwater effects from Lighting
for _, child in ipairs(Lighting:GetChildren()) do
    if child.Name == "UnderwaterBlur" or child.Name == "UnderwaterTint" then
        pcall(function() child:Destroy() end)
    end
end

local blur = Instance.new("BlurEffect")
blur.Name = "UnderwaterBlur"
blur.Size = 6 -- v313 calmer water (v312 10)
blur.Enabled = false
blur.Parent = Lighting

local tint = Instance.new("ColorCorrectionEffect")
tint.Name = "UnderwaterTint"
tint.Brightness = -0.06
tint.Contrast = 0.12
tint.Saturation = -0.15
tint.TintColor = Color3.fromRGB(80, 182, 208) -- SOP Test v211 deeper turquoise to match the v211 water (v210 95,205,225): shop-turquoise wash (v209 105,200,205): bright clear Caribbean-turquoise wash (v208 110,165,180; v207 70,175,205; v206 60,150,235)
tint.Enabled = false
tint.Parent = Lighting

local lastState -- (v198) forward: what update() last applied
local function disableEffects()
    if blur and blur.Parent then blur.Enabled = false end
    if tint and tint.Parent then tint.Enabled = false end
    lastState = "off"
end

local WaterHeight = require(game:GetService("ReplicatedStorage"):WaitForChild("SOPPresentationWaterHeight"))
local LOBBY_MIN_Y = 250

-- v198 (iPad perf): this ran every frame and re-wrote the blur + colour-correction properties every frame (even when
-- nothing changed). Now it checks 10x a second and only touches the effects when the state actually changes.
lastState = nil -- "off" | "under" | "drown"
local function apply(state)
    if state == lastState then return end
    lastState = state
    local active = state ~= "off"
    if blur and blur.Parent then blur.Enabled = active end
    if tint and tint.Parent then
        tint.Enabled = active
        if state == "drown" then
            -- deeper, more saturated blue so it clearly reads as drowning
            tint.TintColor = Color3.fromRGB(34, 122, 165) -- v211 (v210 40,140,180) (v209 50,140,160) (v208 55,110,130)
            tint.Brightness = -0.12
            tint.Saturation = -0.1
            tint.Contrast = 0.18
        elseif state == "under" then
            tint.TintColor = Color3.fromRGB(80, 182, 208) -- v211 (v210 95,205,225)
            tint.Brightness = -0.06
            tint.Saturation = -0.15
            tint.Contrast = 0.12
        end
    end
end

local function update()
    local camera = Workspace.CurrentCamera
    local char = player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")

    -- If player is dead, in lobby, or no character, disable immediately
    if not char or not hum or hum.Health <= 0 or not root or root.Position.Y >= LOBBY_MIN_Y then
        apply("off")
        return
    end

    -- Drowning (the server marks this while you flail in the water) => strong blue wash
    local drowning = player:GetAttribute("Drowning") == true

    -- Check if camera or player is below water level in the arena
    local camY = camera and camera.CFrame.Position.Y or root.Position.Y
    local waterY = WaterHeight.get()
    local isUnder = (camY < waterY or root.Position.Y < waterY) and (root.Position.Y < LOBBY_MIN_Y)

    apply(drowning and "drown" or (isUnder and "under" or "off"))
end

local acc = 0
RunService.Heartbeat:Connect(function(dt)
    acc += dt
    if acc < 0.1 then return end
    acc = 0
    update()
end)

local function hookCharacter(char)
    disableEffects()
    local hum = char:WaitForChild("Humanoid", 5)
    if hum then
        hum.Died:Connect(disableEffects)
    end
end

if player.Character then hookCharacter(player.Character) end
player.CharacterAdded:Connect(hookCharacter)

````

## s0351-part-1

Path: `StarterGui/SOPClientScripts/WaterRisingEffects.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `e328ee464b794f425e58aebf020ecdeffd7ce515f5362cc5b3bb4a82128adad1`.

````lua
-- Rising water: preserve the arena view. The rise itself and the existing timer/sound carry the warning;
-- past the same 70% threshold, the optional screen cue is a steady, narrow coral edge for fighters only.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local event = RS:WaitForChild("RoundUIEvent", 5)
local player = Players.LocalPlayer
if not event or not player then return end
local pg = player:WaitForChild("PlayerGui", 5)
if not pg then return end

-- Retire only the old rise effects; underwater, hit and camera effects have separate owners.
for _, old in Lighting:GetChildren() do
    if old.Name == "WaterFX" or old.Name == "WaterRisingBlur" then old:Destroy() end
end
for _, old in pg:GetChildren() do
    if old.Name == "WaterDangerFlash" then old:Destroy() end
end

local warning = Instance.new("ScreenGui")
warning.Name = "WaterDangerFlash"
warning.ResetOnSpawn = false
warning.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
warning.DisplayOrder = 50
warning.Enabled = false
warning.Parent = pg

local function makeEdge(side, name)
    local edge = Instance.new("Frame")
    edge.Name = name
    edge.AnchorPoint = Vector2.new(side, 0.5)
    edge.Position = UDim2.fromScale(side, 0.5)
    edge.Size = UDim2.new(0, 10, 0.50, 0)
    edge.BackgroundColor3 = Color3.fromRGB(247, 116, 106)
    edge.BackgroundTransparency = 0.56
    edge.BorderSizePixel = 0
    edge.Active = false
    edge.Selectable = false
    edge.Parent = warning
    local round = Instance.new("UICorner")
    round.CornerRadius = UDim.new(0, 4)
    round.Parent = edge
    local fade = Instance.new("UIGradient")
    fade.Rotation = side * 180
    fade.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0),
        NumberSequenceKeypoint.new(0.28, 0.28),
        NumberSequenceKeypoint.new(1, 1),
    })
    fade.Parent = edge
end
makeEdge(0, "LeftEdge")
makeEdge(1, "RightEdge")

local active, level = false, 0
local function refresh()
    warning.Enabled = active and level > 70 and player:GetAttribute("InRound") == true
        and player:GetAttribute("ScreenFlash") ~= false
end
local function resetEffects()
    active, level = false, 0
    refresh()
end

-- ===== sudden-death cold shift (Pixar color script: the climax reads cold) =====
-- When sudden death starts, the sunny grade goes cold steel-blue for the rest
-- of the round; it comes back warm when the round ends. No new text, no new
-- system — same SuddenDeath event the water edge above already hears.
-- MainColor is the live grade (Lighting child "MainColor", verified on v1398:
-- Tint #FFFAF4 / Saturation 0.36; the other MainColor copies live in the
-- ServerStorage SOPv213-218 archive folders and never render). The baseline is
-- captured at apply time, so restore is exact even if the grade moved.
-- FogColor is NOT tweened here: SOPDistanceFogNov15 owns it (rewrites it every
-- 0.1s), so the shift reaches it through Lighting attribute SOPColdShift.
-- Atmosphere Density is NOT shifted: SOPDistanceFog parks the Atmosphere out of
-- Lighting at startup, so it never renders.
local COLD_TINT = Color3.fromRGB(220, 232, 255) -- #DCE8FF
local COLD_SAT = 0.15
local coldActive = false
local coldSaved = nil
local coldTween = nil
local function gradeTo(tint, sat, dur)
    local cc = Lighting:FindFirstChild("MainColor")
    if not cc or not cc:IsA("ColorCorrectionEffect") then return end
    if coldTween then coldTween:Cancel() coldTween = nil end
    local ok, tw = pcall(function()
        return TweenService:Create(cc, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { TintColor = tint, Saturation = sat })
    end)
    if ok and tw then coldTween = tw tw:Play() end
end
local function applyCold()
    if coldActive then return end
    local cc = Lighting:FindFirstChild("MainColor")
    if cc and cc:IsA("ColorCorrectionEffect") then
        coldSaved = { tint = cc.TintColor, sat = cc.Saturation }
    end
    coldActive = true
    Lighting:SetAttribute("SOPColdShift", true)
    gradeTo(COLD_TINT, COLD_SAT, 1.5)
end
local function restoreWarm()
    if not coldActive then return end
    coldActive = false
    Lighting:SetAttribute("SOPColdShift", nil)
    if not coldSaved then return end
    local saved = coldSaved
    coldSaved = nil
    gradeTo(saved.tint, saved.sat, 1.0)
end
-- NOTE: restoreWarm is called only from the round-over branches below
-- (ResetToLobby / Winner / RoundStart). It is deliberately NOT called from
-- CharacterAdded or InRound=false: a respawned or eliminated player is still
-- watching the same sudden death, so the arena must stay cold for them.
-- (RoundSystem clears InRound on elimination, L882 — that is why.)

-- ===== win-moment warm grade pulse (Pixar color script: the win reads warm) =====
-- The win is the game's biggest emotional beat: after the cold sudden-death
-- grade it blooms warm gold for ~1.5 s, then settles back to the pre-cold
-- baseline. Same single grade owner as the cold shift (gradeTo) — no second
-- writer of MainColor. Draws / early ends get a plain restoreWarm, no pulse
-- (the "won the round" gate matches KnockoffFX's finalSlowMo gate, L579).
local WARM_TINT = Color3.fromRGB(255, 242, 204) -- #FFF2CC
local WARM_SAT = 0.55
local winSeq = 0
local function winPulse()
    winSeq += 1
    local my = winSeq
    -- Restore target: the pre-cold baseline when a cold shift is active,
    -- otherwise the grade as it stands now (round ended before sudden death).
    local target = coldSaved
    if not target then
        local cc = Lighting:FindFirstChild("MainColor")
        if not (cc and cc:IsA("ColorCorrectionEffect")) then return end
        target = { tint = cc.TintColor, sat = cc.Saturation }
    end
    coldActive = false
    coldSaved = nil
    Lighting:SetAttribute("SOPColdShift", nil)
    gradeTo(WARM_TINT, WARM_SAT, 0.35)
    task.delay(1.5, function()
        if my ~= winSeq then return end
        if coldActive then return end -- a new cold shift started; leave it alone
        gradeTo(target.tint, target.sat, 1.0)
    end)
end

event.OnClientEvent:Connect(function(action, value)
    if action == "SuddenDeath" or action == "WaterRising" then
        active, level = player:GetAttribute("InRound") == true, 0
        refresh()
        applyCold()
    elseif action == "WaterLevel" and active then
        local pct = tonumber(value)
        if pct and pct == pct then level = math.clamp(pct, 0, 100) end
        refresh()
    elseif action == "ResetToLobby" or action == "Winner" or action == "RoundStart" then
        resetEffects()
        if action == "Winner" and type(value) == "string" and string.find(value, "won the round", 1, true) then
            winPulse()
        else
            restoreWarm()
        end
    end
end)
player.CharacterAdded:Connect(resetEffects)
player:GetAttributeChangedSignal("InRound"):Connect(function()
    if player:GetAttribute("InRound") == true then refresh() else resetEffects() end
end)
player:GetAttributeChangedSignal("ScreenFlash"):Connect(refresh)
````

## s0352-part-1

Path: `StarterGui/SOPClientScripts/WaterSplashEffect.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `0b418ef9ccf6826d42e37905514fb5f6a8babb2b18997162536a38745e1cb113`.

````lua
-- SOP Test v207 (Tab, Oct 13 2026): the splashes moved to StarterPlayer.StarterPlayerScripts.WaterFX, which splashes for
-- EVERY body (players and bots), at the real water height (also while it rises), plus items/projectiles, pillar spray and
-- the rise burst. This script used to splash only at your own position (even when someone else drowned), always at sea
-- level. Kept as an empty script so the client layout stays the same. Roll back: see SOP-TEST-CHANGELOG v207.
````

## s0353-part-1

Path: `StarterGui/SOPClientScripts/WeaponTrails.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `98df166b3b5ddca86823ae7405a1c944592f8b73cecb6c66aa0fa312f125fd75`.

````lua
local player = game.Players.LocalPlayer
if not player then return end

local function addTrail(tool)
    local handle = tool:WaitForChild("Handle", 2)
    if not handle then return end
    
    -- Remove existing trail
    for _, child in ipairs(handle:GetChildren()) do
        if child.Name == "TrailAttachment" then
            child:Destroy()
        end
    end
    
    local attach = Instance.new("Attachment")
    attach.Name = "TrailAttachment"
    attach.Parent = handle
    
    local trail = Instance.new("Trail")
    trail.Attachment0 = attach
    trail.Lifetime = 0.3
    trail.MinLength = 0.1
    trail.MaxLength = 1.5
    trail.LightEmission = 0.5
    -- v230 (Tab bug sweep): the texture id here (10636239103) was a Roblox PLACE, not an image, so it never loaded and
    -- the trail always drew untextured. The broken id is gone; the trail looks exactly as it did.
    trail.Color = ColorSequence.new(handle.Color)
    trail.Parent = attach
end

-- v199 (Tab, iPad perf): this script now runs ONCE per session (it used to be re-cloned and re-run on every respawn), so it
-- binds each new Backpack itself. The old "character ChildAdded" hook was connected after the character already existed, so
-- it never fired; it is left out so nothing new shows up.
local boundBackpacks = setmetatable({}, { __mode = "k" })
local function bindBackpack(bp)
    if not bp or boundBackpacks[bp] then return end
    boundBackpacks[bp] = true
    bp.ChildAdded:Connect(function(child)
        if child:IsA("Tool") then
            addTrail(child)
        end
    end)
end
bindBackpack(player:FindFirstChildOfClass("Backpack"))
player.ChildAdded:Connect(function(c)
    if c:IsA("Backpack") then bindBackpack(c) end
end)
````

## s0354-part-1

Path: `StarterGui/SettingsGUI/ButtonAnimator.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `e31ff1be864c0b55585f6e05665e6eb1119deace2a62e363c8e89c9074d57128`.

````lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Vide = require(ReplicatedStorage:WaitForChild("Vide"))
local root = script.Parent
local animated = {}
local ownerConnections = {}
local stopped = false

local function cleanupButton(button)
	local entry = animated[button]
	animated[button] = nil
	if type(entry) ~= "table" then return end
	for _, connection in ipairs(entry.connections) do connection:Disconnect() end
	entry.destroy()
end

local function animate(obj)
	if stopped or animated[obj] then return end
	animated[obj] = true
	if not (obj:IsA("GuiButton") and obj.Visible) then return end
	if obj.Name == "Backdrop" or obj.Name:sub(1,2) == "__" then return end
	local us = obj:FindFirstChildOfClass("UIScale")
	if not us then
		us = Instance.new("UIScale")
		us.Scale = 1
		us.Parent = obj
	end
	local target = Vide.source(1)
	local sp
	local destroyRoot = Vide.root(function()
		sp = Vide.spring(function() return target() end, 0.35, 0.7)
		target(1)
		-- v74: write the scale only when the spring moves (was a Heartbeat per button, every frame, forever)
		Vide.effect(function()
			local v = sp()
			if us.Parent == obj then us.Scale = v end
		end)
	end)
	local entry = { destroy = destroyRoot, connections = {} }
	animated[obj] = entry
	table.insert(entry.connections, obj.MouseEnter:Connect(function() target(1.06) end))
	table.insert(entry.connections, obj.MouseLeave:Connect(function() target(1) end))
	table.insert(entry.connections, obj.MouseButton1Down:Connect(function() target(0.96) end))
	table.insert(entry.connections, obj.MouseButton1Up:Connect(function() target(1.06) end))
	table.insert(entry.connections, obj.Destroying:Connect(function() cleanupButton(obj) end))
end

local function scan()
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("GuiButton") then animate(d) end
	end
end
scan()
ownerConnections[1] = root.DescendantAdded:Connect(function(d)
	if d:IsA("GuiButton") then animate(d) end
end)

local function cleanupAll()
	if stopped then return end
	stopped = true
	for button in pairs(animated) do cleanupButton(button) end
	for _, connection in ipairs(ownerConnections) do connection:Disconnect() end
	table.clear(ownerConnections)
end
ownerConnections[2] = root.DescendantRemoving:Connect(cleanupButton)
ownerConnections[3] = root.Destroying:Connect(cleanupAll)
ownerConnections[4] = script.Destroying:Connect(cleanupAll)
````

## s0355-part-1

Path: `StarterGui/SettingsGUI/Holder/CloseButton/CloseScript.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `7be44b82986c27c8860cc608cfaa9f101cf21db615d76de278aa206665190e12`.

````lua
local player = game:GetService("Players").LocalPlayer
local pg = player:WaitForChild("PlayerGui", 5)
if not pg then return end
local gui = pg:WaitForChild("SettingsGUI", 5)
if not gui then return end
script.Parent.MouseButton1Click:Connect(function()
	gui.Enabled = false
end)
````

## s0356-part-1

Path: `StarterGui/SettingsGUI/SettingsController.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `ccd5a5c9f39c10f32cd52fa90e37569cb584178b323d8e87cc28a7e12eef433c`.

````lua
--__UIWRAP__
local __ok, __err = pcall(function()
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
-- v268 (bug sweep): the place's own GlobalShadows, read BEFORE anything here changes Lighting. Low Detail (wired below)
-- turns shadows off at once when it is already on at start, so reading it later (as v266 did) saved "off" as the place's
-- value and shadows never came back for that session. Kept on Lighting so a re-run of this script reads the same value.
local PLACE_SHADOWS = Lighting:GetAttribute("SOPPlaceShadows")
if type(PLACE_SHADOWS) ~= "boolean" then
	PLACE_SHADOWS = Lighting.GlobalShadows
	pcall(function() Lighting:SetAttribute("SOPPlaceShadows", PLACE_SHADOWS) end)
end
local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui"):WaitForChild("SettingsGUI", 10) or game:GetService("StarterGui"):WaitForChild("SettingsGUI")
local settingsFrame = gui:WaitForChild("Holder"):WaitForChild("Main"):WaitForChild("Settings")
local visualsRoot = settingsFrame:WaitForChild("Visuals"):WaitForChild("Settings")
local miscRoot = settingsFrame:WaitForChild("Misc"):WaitForChild("Settings")
local audioRoot = settingsFrame:WaitForChild("Audio"):WaitForChild("Settings")
local accessSec = settingsFrame:FindFirstChild("Accessibility")
local accessRoot = accessSec and accessSec:FindFirstChild("Settings")

local ON_BG = Color3.fromRGB(76, 200, 120)
local ON_BALL = Color3.fromRGB(255, 255, 255)
local OFF_BG = Color3.fromRGB(120, 132, 156)
local OFF_BALL = Color3.fromRGB(238, 242, 250)
local TWEEN_INFO = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function paintToggle(slider, on)
	if not slider then return end
	local ball = slider:FindFirstChild("Ball")
	if ball then ball.AnchorPoint = Vector2.new(0.5, 0.5) end
	TweenService:Create(slider, TWEEN_INFO, {BackgroundColor3 = on and ON_BG or OFF_BG}):Play()
	if ball then
		TweenService:Create(ball, TWEEN_INFO, {
			BackgroundColor3 = on and ON_BALL or OFF_BALL,
			Position = on and UDim2.new(0.82, 0, 0.5, 0) or UDim2.new(0.18, 0, 0.5, 0)
		}):Play()
	end
end

local function bindToggle(frame, attrName, onChange)
	if not frame then return end
	local slider = frame:FindFirstChild("Slider")
	local btn = slider and slider:FindFirstChild("Button")
	if not btn then return end
	local function refresh()
		local v = player:GetAttribute(attrName)
		if v == nil then v = false end
		paintToggle(slider, v)
		if onChange then onChange(v) end
	end
	btn.MouseButton1Click:Connect(function()
		local cur = player:GetAttribute(attrName) or false
		player:SetAttribute(attrName, not cur)
	end)
	player:GetAttributeChangedSignal(attrName):Connect(refresh)
	refresh()
end

local function bindCycle(frame, attrName, options, onChange)
	if not frame then return end
	local sb = frame:FindFirstChild("SettingButton")
	local btn = sb and sb:FindFirstChild("Button")
	local label = sb and sb:FindFirstChild("SettingValue")
	if not btn or not label then return end
	local function indexOf(v)
		for i, o in ipairs(options) do if o == v then return i end end
		return 1
	end
	local function refresh()
		local v = player:GetAttribute(attrName) or options[1]
		label.Text = tostring(v)
		if onChange then onChange(v) end
	end
	btn.MouseButton1Click:Connect(function()
		local cur = player:GetAttribute(attrName) or options[1]
		local i = indexOf(cur)
		local nextV = options[(i % #options) + 1]
		player:SetAttribute(attrName, nextV)
	end)
	player:GetAttributeChangedSignal(attrName):Connect(refresh)
	refresh()
end

local function bindVolumeSlider(frame, attrName, onChange)
	if not frame then return end
	local sc = frame:FindFirstChild("SliderContainer")
	local main = sc and sc:FindFirstChild("SliderMain")
	local bg = main and main:FindFirstChild("SliderBackground")
	local pivot = main and main:FindFirstChild("SliderPivot")
	local valueLabel = sc and sc:FindFirstChild("SliderValue")
	local muted = frame:FindFirstChild("MutedContainer")
	local iconContainer = frame:FindFirstChild("IconContainer")
	local muteBtn = iconContainer and iconContainer:FindFirstChild("Button")
	if not (main and bg and pivot) then return end
	local function paint()
		local v = player:GetAttribute(attrName)
		if v == nil then v = 1 end
		v = math.clamp(v, 0, 1)
		bg.Size = UDim2.new(v, 0, 1, 0)
		pivot.Position = UDim2.new(v, 0, 0.5, 0)
		if valueLabel then valueLabel.Text = tostring(math.floor(v * 100 + 0.5)) end
		if muted then muted.Visible = (v <= 0.001) end
		if onChange then onChange(v) end
	end
	local dragging = false
	local function setFromMouseX(mx)
		local absPos = main.AbsolutePosition.X
		local absSize = main.AbsoluteSize.X
		if absSize <= 0 then return end
		local rel = math.clamp((mx - absPos) / absSize, 0, 1)
		player:SetAttribute(attrName, rel)
	end
	local overlay = main:FindFirstChild("__DragOverlay")
	if not overlay then
		overlay = Instance.new("TextButton")
		overlay.Name = "__DragOverlay"
		overlay.BackgroundTransparency = 1
		overlay.Text = ""
		overlay.Size = UDim2.new(1, 20, 1, 20)
		overlay.Position = UDim2.new(0, -10, 0, -10)
		overlay.ZIndex = (pivot.ZIndex or 1) + 1
		overlay.AutoButtonColor = false
		overlay.Parent = main
	end
	overlay.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			setFromMouseX(input.Position.X)
		end
	end)
	overlay.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			setFromMouseX(input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
	if muteBtn then
		muteBtn.MouseButton1Click:Connect(function()
			local cur = player:GetAttribute(attrName) or 1
			if cur > 0.001 then
				player:SetAttribute("__preMute_" .. attrName, cur)
				player:SetAttribute(attrName, 0)
			else
				local restore = player:GetAttribute("__preMute_" .. attrName) or 1
				player:SetAttribute(attrName, restore)
			end
		end)
	end
	player:GetAttributeChangedSignal(attrName):Connect(paint)
	paint()
end

local function bindSegmentedSlider(frame, attrName, minVal, maxVal, steps, onChange)
	if not frame then return end
	local sc = frame:FindFirstChild("SliderContainer")
	local main = sc and sc:FindFirstChild("SliderMain")
	local valueLabel = sc and sc:FindFirstChild("SliderValue")
	if not main then return end
	local ACTIVE_COLOR = Color3.fromRGB(60, 180, 60)
	local INACTIVE_COLOR = Color3.fromRGB(50, 55, 70)
	local function paint()
		local v = player:GetAttribute(attrName)
		if v == nil then v = 1 end
		local stepIndex = math.clamp(math.floor((v - minVal) / ((maxVal - minVal) / steps) + 0.5) + 1, 1, steps)
		for i = 1, steps do
			local cell = main:FindFirstChild(tostring(i))
			if cell then
				local color = (i <= stepIndex) and ACTIVE_COLOR or INACTIVE_COLOR
				if cell:IsA("Frame") then cell.BackgroundColor3 = color
				elseif cell:IsA("ImageLabel") then cell.BackgroundColor3 = color end
			end
		end
		if valueLabel then valueLabel.Text = string.format("%d%%", math.floor(v * 100 + 0.5)) end
		if onChange then onChange(v) end
	end
	for i = 1, steps do
		local cell = main:FindFirstChild(tostring(i))
		if cell then
			local btn = cell:FindFirstChild("Button")
			if btn then
				btn.MouseButton1Click:Connect(function()
					local newVal = minVal + (i - 1) * ((maxVal - minVal) / (steps - 1))
					player:SetAttribute(attrName, math.clamp(newVal, minVal, maxVal))
				end)
			end
		end
	end
	player:GetAttributeChangedSignal(attrName):Connect(paint)
	paint()
end

-- Effects
-- v268 (bug sweep): Low Detail and Visual Effects Off both switch world effects off and each remembers the effect's own
-- state. When the other one already switched it off, its remembered state (not the current "off") is the real one, and
-- turning one setting off no longer switches effects back on while the other is still on.
-- v27x (bug sweep): each remembered "original" state is forgotten once it is restored, so a later Low Detail / Visual
-- Effects Off cycle remembers the state the effect has THEN (it used to restore the first cycle's state forever).
local function fxOrig(d, otherAttr, otherSetting)
	-- All three effect settings hand off the original value, never another setting's temporary false.
	local hidden = d:GetAttribute("__SOPHideOthers")
	if hidden ~= nil and player:GetAttribute("HideOthersFX") == true then return hidden end
	local o = d:GetAttribute(otherAttr)
	if o ~= nil and player:GetAttribute(otherSetting) == true then return o end
	return d.Enabled
end
local savedLighting = {}
-- v274 (bug sweep): SurfaceAppearances Low Detail takes off, with the part each came from, so turning Low Detail off
-- puts them back (it never did: kit wings / skins stayed untextured for the rest of that life).
local removedSA = {}
-- LagFixNov11 (Tab, Nov 11 2026, LAG_NOV11.md): Low Detail keeps every gameplay cue. It no longer switches particles, beams,
-- decals or the fog off (that hid item warnings/telegraphs and showed the far edge of the sea); SOPPerfGuard cuts particle
-- RATES instead, and SOPLagFixNov11Client adds the measured savings. false = the old Low Detail exactly.
local function lagFixOn() local v = ReplicatedStorage:FindFirstChild("LagFixNov11") return v ~= nil and v:IsA("BoolValue") and v.Value end
local function applyLowDetail(on)
	local LF = lagFixOn()
	-- v295: the SavedQualityLevel write is gone: scripts may not set the player's own graphics quality (it never worked and
	-- logged "Insufficient permissions to set SavedQualityLevel" on phones, real error report)
	if on then
		if not savedLighting.GlobalShadows then
			savedLighting.GlobalShadows = Lighting.GlobalShadows
			-- Nov 10 live-server check: game scripts may not READ Lighting.Technology (real server: "lacking capability RobloxScript"); the bare read
			-- errored here, so the first Low Detail ON stopped before shadows/effects were turned down. pcall keeps the old behaviour wherever it can be read.
			pcall(function() savedLighting.Technology = Lighting.Technology end)
			savedLighting.EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale
			savedLighting.EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale
		end
		Lighting.GlobalShadows = false
		pcall(function() Lighting.Technology = Enum.Technology.Compatibility end)
		Lighting.EnvironmentDiffuseScale = 0
		Lighting.EnvironmentSpecularScale = 0
	else
		if savedLighting.GlobalShadows ~= nil then
			Lighting.GlobalShadows = savedLighting.GlobalShadows
			pcall(function() Lighting.Technology = savedLighting.Technology end)
			Lighting.EnvironmentDiffuseScale = savedLighting.EnvironmentDiffuseScale
			Lighting.EnvironmentSpecularScale = savedLighting.EnvironmentSpecularScale
		end
	end
	local atmos = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmos and not LF then
		if on then
			if not savedLighting.AtmosDensity then savedLighting.AtmosDensity = atmos.Density; savedLighting.AtmosGlare = atmos.Glare; savedLighting.AtmosHaze = atmos.Haze end
			atmos.Density = 0; atmos.Glare = 0; atmos.Haze = 0
		else
			if savedLighting.AtmosDensity ~= nil then atmos.Density = savedLighting.AtmosDensity; atmos.Glare = savedLighting.AtmosGlare; atmos.Haze = savedLighting.AtmosHaze end
		end
	end
	for _, fx in ipairs(Lighting:GetChildren()) do
		if fx:IsA("PostEffect") then
			if on then
				if fx:GetAttribute("__origEnabled") == nil then fx:SetAttribute("__origEnabled", fx.Enabled) end
				fx.Enabled = false
			else
				local orig = fx:GetAttribute("__origEnabled")
				if orig ~= nil then fx.Enabled = orig; fx:SetAttribute("__origEnabled", nil) end -- forget it once restored (stale-marker fix)
			end
		end
	end
	for _, d in ipairs(Workspace:GetDescendants()) do
		if LF and on and not d:IsA("Trail") and (d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Fire") or d:IsA("Smoke") or d:IsA("Sparkles") or d:IsA("Decal") or d:IsA("Texture")) then
			-- LagFixNov11: kept (gameplay cues); particle rates are cut by SOPPerfGuard
		elseif d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Fire") or d:IsA("Smoke") or d:IsA("Sparkles") then
			if on then
				if d:GetAttribute("__origEnabled_LD") == nil then d:SetAttribute("__origEnabled_LD", fxOrig(d, "__origEnabled", "DisableVisualEffects")) end
				pcall(function() d.Enabled = false end)
			else
				local orig = d:GetAttribute("__origEnabled_LD")
				-- v268: Visual Effects Off still on keeps it off (it used to come back on here)
				if orig ~= nil then
					if d:GetAttribute("__SOPHideOthers") ~= nil and player:GetAttribute("HideOthersFX") == true then
						d:SetAttribute("__SOPHideOthers", orig)
					elseif player:GetAttribute("DisableVisualEffects") ~= true then pcall(function() d.Enabled = orig end)
					elseif d:GetAttribute("__origEnabled") == nil then d:SetAttribute("__origEnabled", orig) end -- VFX Off now holds it
					d:SetAttribute("__origEnabled_LD", nil) -- forget it, so the next cycle remembers the state it has THEN
				end
			end
		elseif d:IsA("Decal") or d:IsA("Texture") then
			if on then
				if d:GetAttribute("__origTrans_LD") == nil then d:SetAttribute("__origTrans_LD", d.Transparency) end
				d.Transparency = 1
			else
				local orig = d:GetAttribute("__origTrans_LD")
				if orig ~= nil then d.Transparency = orig; d:SetAttribute("__origTrans_LD", nil) end
			end
		elseif d:IsA("SurfaceAppearance") then
			if on then
				if d:GetAttribute("__origParent_LD") == nil then d:SetAttribute("__origParent_LD", d.Parent:GetFullName()) end
				table.insert(removedSA, { d, d.Parent })
				d.Parent = nil
			end
		end
	end
	if not on and #removedSA > 0 then
		for _, e in ipairs(removedSA) do
			local sa, parent = e[1], e[2]
			pcall(function()
				if parent and parent:IsDescendantOf(game) and sa.Parent == nil then
					sa.Parent = parent
					sa:SetAttribute("__origParent_LD", nil)
				end
			end)
		end
		table.clear(removedSA)
	end
	pcall(function()
		local terrain = Workspace.Terrain
		if on then
			if not savedLighting.TerrainDecoration then savedLighting.TerrainDecoration = terrain.Decoration; savedLighting.TerrainWaterWaveSize = terrain.WaterWaveSize; savedLighting.TerrainWaterReflectance = terrain.WaterReflectance end
			terrain.Decoration = false; terrain.WaterWaveSize = 0; terrain.WaterReflectance = 0
		else
			if savedLighting.TerrainDecoration ~= nil then terrain.Decoration = savedLighting.TerrainDecoration; terrain.WaterWaveSize = savedLighting.TerrainWaterWaveSize; terrain.WaterReflectance = savedLighting.TerrainWaterReflectance end
		end
	end)
end

local function applyDisableFx(on)
	for _, d in ipairs(Workspace:GetDescendants()) do
		if d:IsA("Explosion") then
			-- Explosion has Visible, not Enabled. Never change its force or damage properties.
			if on then
				if d:GetAttribute("__origVisible_FX") == nil then d:SetAttribute("__origVisible_FX", d.Visible) end
				d.Visible = false
			else
				local original = d:GetAttribute("__origVisible_FX")
				if original ~= nil then d.Visible = original d:SetAttribute("__origVisible_FX", nil) end
			end
		elseif d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Fire") or d:IsA("Smoke") or d:IsA("Sparkles") then
			if on then
				if d:GetAttribute("__origEnabled") == nil then d:SetAttribute("__origEnabled", fxOrig(d, "__origEnabled_LD", "LowDetailMode")) end
				pcall(function() d.Enabled = false end)
			else
				local orig = d:GetAttribute("__origEnabled")
				-- v268: Low Detail still on keeps it off (it used to come back on here)
				if orig ~= nil then
					if d:GetAttribute("__SOPHideOthers") ~= nil and player:GetAttribute("HideOthersFX") == true then
						d:SetAttribute("__SOPHideOthers", orig)
					elseif not (player:GetAttribute("LowDetailMode") == true and (not lagFixOn() or d:IsA("Trail"))) then pcall(function() d.Enabled = orig end)
					elseif d:GetAttribute("__origEnabled_LD") == nil then d:SetAttribute("__origEnabled_LD", orig) end -- Low Detail now holds it
					d:SetAttribute("__origEnabled", nil) -- forget it, so the next cycle remembers the state it has THEN
				end
			end
		end
	end
end

-- v268 (bug sweep): an effect that appears while Low Detail / Visual Effects Off is on (a respawned body's trails and
-- auras, a new round's map effects) used to be switched off WITHOUT remembering its own state, so turning the setting
-- back off never switched it on again. Its real state is now kept the same way applyLowDetail / applyDisableFx keep it.
-- Read one defer later, after the script that made it has finished setting it up (a burst emitter made with
-- Enabled = false stays off; it is never assumed on).
local function fxOffNew(d)
	if not d.Parent then return end
	local ld = player:GetAttribute("LowDetailMode") == true
	local df = player:GetAttribute("DisableVisualEffects") == true
	if not (ld or df) then return end
	if ld and not df and lagFixOn() and not d:IsA("Trail") then return end -- LagFixNov11: Low Detail keeps cues on
	local cur = fxOrig(d, "__origEnabled", "DisableVisualEffects")
	if ld and d:GetAttribute("__origEnabled_LD") == nil then d:SetAttribute("__origEnabled_LD", cur) end
	if df and d:GetAttribute("__origEnabled") == nil then d:SetAttribute("__origEnabled", cur) end
	d.Enabled = false
end
Workspace.DescendantAdded:Connect(function(d)
	if d:IsA("Explosion") and player:GetAttribute("DisableVisualEffects") == true then
		task.defer(function()
			if d.Parent and player:GetAttribute("DisableVisualEffects") == true then
				if d:GetAttribute("__origVisible_FX") == nil then d:SetAttribute("__origVisible_FX", d.Visible) end
				d.Visible = false
			end
		end)
		return
	end
	if player:GetAttribute("DisableVisualEffects") or player:GetAttribute("LowDetailMode") then
		if d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Fire") or d:IsA("Smoke") or d:IsA("Sparkles") then
			task.defer(function() pcall(fxOffNew, d) end)
		end
	end
end)

local function applyDisableChat(on)
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, not on) end)
end

local function applyTradeRequest(v) end

-- Nov 10 Settings remake: AFK is owned by the server now (ServerScriptService.SOPSettingsServer: AFKWanted, saved, and the "AFK"
-- tag over the head that everyone can see). This script used to fire SettingsUpdate("AFKMode") on every repaint (dropped before the
-- save loaded, rate-limited with every other setting) and made a dark emoji tag only the AFK player could see. Both are gone.
local function applyAFK(_on) end

local function applyUIScale(v)
	local uiScale = gui:FindFirstChild("UIScale")
	if uiScale and uiScale:IsA("UIScale") then uiScale.Scale = v end
end

local function applyGameVolume(_v)
	-- v27x (bug sweep): Game Volume is the GameVolume attribute (bindVolumeSlider sets it), which SoundManager multiplies
	-- into every sound. Roblox's SoundService has no Volume property, so the old write here only ever threw inside a pcall.
end

local function applyMusicVolume(_v)
	-- Nov 10 Settings remake: the music player follows MusicVolume through SoundSystem -> SoundManager:setMusicVolume. The old
	-- fallback here wrote the slider value straight into EVERY looped sound under SoundService (ambience, loops), which broke
	-- their own mix, so it is gone. Game Volume on the music is SOPSettingsClient's job (the SOP_Music group).
end

-- Wire everything
bindToggle(visualsRoot:FindFirstChild("LowDetailMode"), "LowDetailMode", applyLowDetail)
bindToggle(visualsRoot:FindFirstChild("DisableVisualEffects"), "DisableVisualEffects", applyDisableFx)
bindToggle(visualsRoot:FindFirstChild("CameraShake"), "CameraShake", function(on) end)
bindToggle(visualsRoot:FindFirstChild("ReducedMotion"), "ReducedMotion", function(on) end)
bindToggle(miscRoot:FindFirstChild("DisableGlobalMessages"), "DisableGlobalMessages", applyDisableChat)
bindToggle(miscRoot:FindFirstChild("AFKMode"), "AFKMode", applyAFK)
bindCycle(miscRoot:FindFirstChild("TradeRequest"), "TradeRequest", {"All", "Friends", "None"}, applyTradeRequest)
bindVolumeSlider(audioRoot:FindFirstChild("GameVolume"), "GameVolume", applyGameVolume)
bindVolumeSlider(audioRoot:FindFirstChild("MusicVolume"), "MusicVolume", applyMusicVolume)
if accessRoot then
	bindSegmentedSlider(accessRoot:FindFirstChild("UIScale"), "UIScaleSetting", 0.5, 1.5, 9, applyUIScale)
end

-- Close button
local closeBtn = gui:WaitForChild("Holder"):WaitForChild("CloseButton")
if closeBtn and closeBtn:IsA("GuiButton") then
	closeBtn.MouseButton1Click:Connect(function()
		gui.Enabled = false
	end)
end

-- Set defaults
if player:GetAttribute("GameVolume") == nil then player:SetAttribute("GameVolume", 1) end
if player:GetAttribute("MusicVolume") == nil then player:SetAttribute("MusicVolume", 1) end
if player:GetAttribute("TradeRequest") == nil then player:SetAttribute("TradeRequest", "All") end
if player:GetAttribute("UIScaleSetting") == nil then player:SetAttribute("UIScaleSetting", 1) end
if player:GetAttribute("CameraShake") == nil then player:SetAttribute("CameraShake", true) end
if player:GetAttribute("ReducedMotion") == nil then player:SetAttribute("ReducedMotion", false) end
if player:GetAttribute("UISounds") == nil then player:SetAttribute("UISounds", true) end -- v252: Settings "UI Sounds" (menu sounds), on by default

-- ===== v266 (lane A, Oct 15 2026): Settings expansion. Every new setting is a player attribute (saved through the same
-- SettingsUpdate path, DataManager v266 allowlist); nil (older saves) = the default below. All of it is client-side only.
if player:GetAttribute("SFXVolume") == nil then player:SetAttribute("SFXVolume", 1) end
if player:GetAttribute("UIVolume") == nil then player:SetAttribute("UIVolume", 1) end
if player:GetAttribute("Shadows") == nil then player:SetAttribute("Shadows", true) end
if player:GetAttribute("ParticleQuality") == nil then player:SetAttribute("ParticleQuality", "High") end
if player:GetAttribute("ShowStats") == nil then player:SetAttribute("ShowStats", false) end
if player:GetAttribute("ButtonSize") == nil then player:SetAttribute("ButtonSize", "Normal") end
if player:GetAttribute("HotbarSize") == nil then player:SetAttribute("HotbarSize", "Normal") end
if player:GetAttribute("ShiftLockButton") == nil then player:SetAttribute("ShiftLockButton", true) end

-- Effects Volume: every game sound in the world (hits, items, splashes, footsteps...) plays through one local SoundGroup;
-- SoundManager's own effect sounds multiply by SFXVolume and its menu sounds by UIVolume (music has its own slider).
local fxGroup = SoundService:FindFirstChild("SOPEffects")
if not (fxGroup and fxGroup:IsA("SoundGroup")) then
	fxGroup = Instance.new("SoundGroup")
	fxGroup.Name = "SOPEffects"
	fxGroup.Parent = SoundService
end
local function vol01(a) local v = player:GetAttribute(a) if type(v) ~= "number" then return 1 end return math.clamp(v, 0, 1) end
local function applySFXVolume() fxGroup.Volume = vol01("SFXVolume") * vol01("GameVolume") end -- Nov 10: Game Volume is the master here too
local function groupSound(s)
	if not s:IsA("Sound") or s.SoundGroup ~= nil then return end
	if string.find(string.lower(s.Name), "music", 1, true) then return end
	pcall(function() s.SoundGroup = fxGroup end)
end
for _, d in ipairs(Workspace:GetDescendants()) do if d:IsA("Sound") then groupSound(d) end end
Workspace.DescendantAdded:Connect(function(d) if d:IsA("Sound") then groupSound(d) end end)
applySFXVolume()
player:GetAttributeChangedSignal("SFXVolume"):Connect(applySFXVolume)
player:GetAttributeChangedSignal("GameVolume"):Connect(applySFXVolume)
-- UI Volume 0 is the same as UI Sounds off; moving it up turns UI Sounds back on (one control, no stuck-off state)
player:GetAttributeChangedSignal("UIVolume"):Connect(function()
	if vol01("UIVolume") > 0.001 and player:GetAttribute("UISounds") == false then player:SetAttribute("UISounds", true) end
end)

-- Shadows: Lighting.GlobalShadows locally (Low Detail Mode also turns them off; turning either back on restores the place's own value)
local placeShadows = PLACE_SHADOWS -- v268: read at the top, before Low Detail could change it
local function applyShadows()
	local want = placeShadows and player:GetAttribute("Shadows") ~= false and player:GetAttribute("LowDetailMode") ~= true
	pcall(function() Lighting.GlobalShadows = want end)
end
player:GetAttributeChangedSignal("Shadows"):Connect(applyShadows)
player:GetAttributeChangedSignal("LowDetailMode"):Connect(function() task.defer(applyShadows) end)
applyShadows()

-- Particles: Low = every particle emitter in the world runs at 40% of its rate (auras, sparkles, smoke, trails of dust);
-- High = their own rate. v295: the cut itself is done by StarterPlayerScripts.SOPPerfGuard, the one owner of emitter
-- rates on this client (it reads the ParticleQuality attribute set here). Two scripts used to scale the same emitters
-- independently (40% x 40% when both were on, and they fought over the same Rate property).

-- Show FPS & Ping: a small white pill (ink outline) at the top right, under Roblox's top bar
local statsGui, statsConn = nil, nil
do -- this script re-runs if its gui resets on spawn: drop a pill left by the previous run (its updater died with it)
	local pg0 = player:FindFirstChildOfClass("PlayerGui")
	local old = pg0 and pg0:FindFirstChild("SOPStats")
	if old then old:Destroy() end
end
local function applyShowStats()
	local on = player:GetAttribute("ShowStats") == true
	if not on then
		if statsConn then statsConn:Disconnect() statsConn = nil end
		if statsGui then statsGui:Destroy() statsGui = nil end
		return
	end
	if statsGui then return end
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then return end
	statsGui = Instance.new("ScreenGui")
	statsGui.Name = "SOPStats"
	statsGui.ResetOnSpawn = false
	statsGui.DisplayOrder = 60
	statsGui.IgnoreGuiInset = false
	local pill = Instance.new("Frame")
	pill.Name = "StatsPill"
	pill.AnchorPoint = Vector2.new(1, 0)
	pill.Position = UDim2.new(1, -14, 0, 10)
	pill.Size = UDim2.fromOffset(136, 30)
	pill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	pill.Parent = statsGui
	local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, 15) c.Parent = pill
	local st = Instance.new("UIStroke") st.Thickness = 3 st.Color = Color3.fromRGB(21, 19, 31) st.Parent = pill
	local lbl = Instance.new("TextLabel")
	lbl.Name = "StatsText"
	lbl.BackgroundTransparency = 1
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.Font = Enum.Font.FredokaOne
	lbl.TextSize = 16
	lbl.TextColor3 = Color3.fromRGB(28, 36, 74)
	lbl.Text = "-- FPS | -- ms"
	lbl.Parent = pill
	statsGui.Parent = pg
	local frames, acc = 0, 0
	statsConn = game:GetService("RunService").RenderStepped:Connect(function(dt)
		frames += 1
		acc += dt
		if acc >= 0.5 then
			local fps = math.floor(frames / acc + 0.5)
			frames, acc = 0, 0
			local okP, ping = pcall(function() return player:GetNetworkPing() end)
			local ms = (okP and type(ping) == "number") and math.floor(ping * 1000 + 0.5) or nil
			lbl.Text = fps .. " FPS | " .. (ms and (ms .. " ms") or "-- ms")
			lbl.TextColor3 = (fps < 30 or (ms and ms > 200)) and Color3.fromRGB(226, 60, 60) or Color3.fromRGB(28, 36, 74)
		end
	end)
end
player:GetAttributeChangedSignal("ShowStats"):Connect(applyShowStats)
applyShowStats()

-- Observe explicit edits immediately, including edits before the server's saved snapshot arrives.
-- A BindableEvent attribute is a local pending mailbox if SettingsView starts before this controller.
local settingEdits = gui:FindFirstChild("SettingsUserEdit")
if not settingEdits then settingEdits = Instance.new("BindableEvent") settingEdits.Name = "SettingsUserEdit" settingEdits.Parent = gui end
local SAVED = { "GameVolume", "MusicVolume", "UIScaleSetting", "CameraShake", "ReducedMotion", "LowDetailMode", "DisableVisualEffects", "DisableGlobalMessages", "TradeRequest", "UISounds",
	"SFXVolume", "UIVolume", "Shadows", "ParticleQuality", "ShowStats", "ButtonSize", "HotbarSize", "ShiftLockButton" }
local allowed, pending, sequence = {}, {}, {}
for _, k in ipairs(SAVED) do allowed[k] = true end
local saveRemote, ready = nil, false
local function queueSave(k, v)
	if not allowed[k] then return end
	pending[k] = v
	sequence[k] = (sequence[k] or 0) + 1
	local my = sequence[k]
	if not ready then return end
	task.delay(0.6, function()
		if ready and my == sequence[k] then
			saveRemote:FireServer(k, pending[k])
			pending[k] = nil
		end
	end)
end
local function userEdit(k, v)
	if not allowed[k] then return end
	settingEdits:SetAttribute(k, nil)
	queueSave(k, v)
end
settingEdits.Event:Connect(userEdit)
for _, k in ipairs(SAVED) do
	local v = settingEdits:GetAttribute(k)
	if v ~= nil then userEdit(k, v) end
	player:GetAttributeChangedSignal(k):Connect(function()
		if ready then queueSave(k, player:GetAttribute(k)) end
	end)
end
task.spawn(function()
	saveRemote = ReplicatedStorage:WaitForChild("SettingsUpdate", 30)
	if not saveRemote then return end
	while player.Parent and not player:GetAttribute("DataLoaded") do task.wait(0.1) end
	if not player.Parent then return end
	ready = true
	for _, k in ipairs(SAVED) do
		local v = pending[k]
		if v ~= nil then
			player:SetAttribute(k, v)
			queueSave(k, v)
		end
	end
end)

end)
if not __ok then game.ReplicatedStorage:SetAttribute('UIError', tostring(__err)) end
````

## s0357-part-1

Path: `StarterGui/SettingsGUI/SettingsView.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `718921f83adfb57fb27cc94440ce159b090105f3b1b0989f570d800d6226654a`.

````lua
-- SettingsView v946 (Tab, Nov 10 2026, SOP Test): the Settings panel, remade from scratch as a finished product.
-- Batch 50 (v1369): Shop-style reskin — the C palette below was dark (panel #232226, gold #55515A grey) even though
-- this header promised white + gold; now white panels/cards, ink outlines, navy text, gold #F5B73B. LOOK ONLY:
-- no rows, wiring, attributes, remotes, geometry, or text changed.
-- the owner, Nov 9 7:57 PM: "the text for setting is too far right in the top left section and the icon isn't even the setting icon
-- ... the whole settings tab ... is js ugly ... there is barely enough settings, plus most settings don't work especially the afk mode
-- ... just fully make the settings tab a finished product use custom images ... take notes from the icons in the shop gui like 2x luck".
-- LOOK: the game's white panel (SopUI K.panel: white, ink outline, the one-ring X, fit-to-screen), a header with the HUD Settings
--   tile's OWN gear and the title right beside it, a section list on the left (Gameplay / Audio / Graphics / Controls) and roomy white
--   setting cards on the #F3F6FB inner area. Every icon is one custom glossy cartoon icon (navy outline, the Shop pass icons' finish)
--   from ONE icon sheet (ICON_SHEET, ImageRectOffset per icon). Gold #F5B73B accents, navy #1E2A4A text, slate #5A6785 help lines.
--   Pill switches slide with a squash, sliders drag with a gold fill, pickers slide a gold highlight. Pop-in open.
--   Console: every control is selectable with a gold #F5B73B focus ring and a navy inner line; d-pad left/right moves a slider.
-- DATA: the same player attributes as before for the old settings (SettingsController / SoundManager / SOPActionHUD / DeviceLayout /
--   SOPPerfGuard apply them, SettingsController saves them through SettingsUpdate -> DataManager). AFK and the new settings go to the
--   server through RS.SOPSettingsSet (SOPSettingsServer saves them in SOPSettings_v1; AFKWanted keeps the player out of rounds).
-- ROLLBACK: place version v945 has the previous SettingsView (v841) source.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local K = require(RS:WaitForChild("SopUI"))
local HouseStyle = require(RS:WaitForChild("ShopStyle"))
local DP = require(RS:WaitForChild("DeviceProfile"))
local player = Players.LocalPlayer
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
gui.Enabled = false
local holder = gui:FindFirstChild("Holder")
if holder then
	holder.Visible = false -- the old panel's tree stays (SettingsController binds to it); it is never shown
	for _, d in ipairs(holder:GetDescendants()) do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" then
			local nonAscii = false
			for _, cp in utf8.codes(d.Text) do if cp > 127 then nonAscii = true break end end
			if nonAscii then d.Text = "" end
		end
	end
end
local setRemote = RS:WaitForChild("SOPSettingsSet", 10)
-- LAG PASS 3 (Tab, Nov 10 2026, the owner: "SUPER SUPER laggy ... change stuff visually so it looks the same visually yet takes up
-- less lag"): this panel used to build all of its objects the moment a player joined, for a panel most players open later or never.
-- Now it is built the first time it is opened (whatever opens it sets Enabled, as before), then opens exactly as before (ctx.ready()
-- runs the normal open; a controller's selection lands inside it). What it did at join for the rest of the game still runs at join
-- (the old Holder panel is still hidden and cleaned at join; every setting lives in player attributes, read when the panel is built).
-- SWITCH: ReplicatedStorage.SOPLazyMenus (BoolValue, default true). false = built at join as before.
local lazyOpen = false
do
	local f = RS:FindFirstChild("SOPLazyMenus")
	if f and f:IsA("BoolValue") and f.Value == true then
		gui.Enabled = false -- (as before: closed until something opens it)
		-- built, a panel is never switched off by another open panel (PanelHud); the same holds before it is built
		pcall(function() gui:SetAttribute("PanelHudKeep", true) end)
		local sig = gui:GetPropertyChangedSignal("Enabled")
		while not gui.Enabled do
			sig:Wait()
			if not gui.Enabled then task.wait() end -- (a test emulator whose Wait returns at once still yields here)
		end
		lazyOpen = true
	end
end
gui.Enabled = false -- (lazy: closed while it builds; it opens the normal way at the end of this script)

local hex, WHITE = K.hex, K.WHITE
local frame, corner, img, new, tween = K.frame, K.corner, K.img, K.new, K.tween
local FONT = K.FONT

-- ===== icons =====
local HUD_GEAR = "rbxassetid://99048006767034" -- the HUD Settings tile's own gear (HudSkin)
local ICON_SHEET = "rbxassetid://109779688296860" -- one 1020x1020 sheet, 5 x 5 cells of 204 px
local CELL = 204
local SHEET_INDEX = { gear = 0, speaker = 1, monitor = 2, controller = 3, moon = 4, camera = 5, gauge = 6, chat = 7, chats = 8, music = 9, bell = 10, cursor = 11, wave = 12, bolt = 13, sun = 14, sparkle = 15, eyeoff = 16, feather = 17, hotbar = 18, phone = 19, padlock = 20 }
local OLD = { -- the previous icons, used only if the sheet is missing
	gear = "rbxassetid://114627573158362", speaker = "rbxassetid://124739034029496", music = "rbxassetid://138299052046198",
	bell = "rbxassetid://122297289894991", monitor = "rbxassetid://73172175115230", controller = "rbxassetid://90257004801211",
	moon = "rbxassetid://137890116920389", camera = "rbxassetid://122922754035068", bolt = "rbxassetid://73172175115230",
	sun = "rbxassetid://72676336828434", gauge = "rbxassetid://80031726661097", chat = "rbxassetid://129627296048030",
	chats = "rbxassetid://129627296048030", phone = "rbxassetid://90257004801211", sparkle = "rbxassetid://99065666106233",
	wave = "rbxassetid://124739034029496", padlock = "rbxassetid://73745952581785", hotbar = "rbxassetid://108889973791888",
	cursor = "rbxassetid://130526356070677", eyeoff = "rbxassetid://80462935077276", feather = "rbxassetid://97326325430723",
}
-- v947: two existing game icons reused for the new rows (no upload): the Shop basket (ShopConfig Art.basket) and the HUD's
-- Daily "31" (HudSkin V53_TOP)
local EXTRA = { shopbasket = "rbxassetid://128243723889060", daily31 = "rbxassetid://124958364850954",
	-- v96x: three more of the game's own approved icons (SOPIcons hud_ko / ui_eye / fx_burst / ui_group), no upload
	x_ko = "rbxassetid://111506393557292", x_eye = "rbxassetid://123421863676139", x_burst = "rbxassetid://122297289894991", x_group = "rbxassetid://96989933570121" }
local function setIcon(il, key)
	local i = SHEET_INDEX[key]
	if EXTRA[key] then
		il.Image = EXTRA[key]
		il.ImageRectOffset = Vector2.zero
		il.ImageRectSize = Vector2.zero
		il.ScaleType = Enum.ScaleType.Fit
	elseif ICON_SHEET ~= "" and i then
		il.Image = ICON_SHEET
		il.ImageRectOffset = Vector2.new((i % 5) * CELL, math.floor(i / 5) * CELL)
		il.ImageRectSize = Vector2.new(CELL, CELL)
	else
		il.Image = OLD[key] or ""
		il.ImageRectOffset = Vector2.zero
		il.ImageRectSize = Vector2.zero
	end
end

-- ===== colours =====
local C = {
	navy = hex("1E2A4A"), slate = hex("5A6785"), faint = hex("9AA3B5"), line = hex("15131F"), area = hex("F3F6FB"), white = WHITE,
	panel = WHITE, deck = WHITE, selected = hex("E9FBE4"),
	gold = hex("F5B73B"), goldL = hex("FFE9A8"), goldD = hex("F5B73B"), ink = hex("15131F"), off = hex("D5DCE8"), offD = hex("9AA3B5"),
}
local function lerp(a, b, t) return a:Lerp(b, t) end
local function stroke(p, t, col, tr)
	local s = new("UIStroke", { Thickness = t, Color = col or C.line, LineJoinMode = Enum.LineJoinMode.Round, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, p)
	if tr then s.Transparency = tr end
	return s
end
local function grad(o, a, b, rot) return new("UIGradient", { Rotation = rot or 90, Color = ColorSequence.new(a, b) }, o) end
local function text(parent, p)
	return new("TextLabel", { Name = p.name or "Text", BackgroundTransparency = 1, Font = FONT, Text = p.text or "", TextSize = p.size or 22,
		TextColor3 = p.color or C.navy, Size = p.sizeU or UDim2.fromOffset(p.w or 100, p.h or 30), Position = p.pos or UDim2.fromOffset(p.x or 0, p.y or 0),
		AnchorPoint = p.anchor or Vector2.zero, TextXAlignment = p.alignX or Enum.TextXAlignment.Left, TextYAlignment = p.alignY or Enum.TextYAlignment.Center,
		TextWrapped = p.wrap or false, TextTruncate = p.trunc and Enum.TextTruncate.AtEnd or Enum.TextTruncate.None, ZIndex = p.z or 10 }, parent)
end
local function btn(parent, name, z)
	local b = new("TextButton", { Name = name, BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), ZIndex = z or 40, Selectable = true }, parent)
	return b
end
-- console focus: a gold ring with a navy inner line, on every selectable control
local function focusRing(b, r)
	local ring = new("Frame", { Name = "SOPFocus", BackgroundTransparency = 1, Size = UDim2.new(1, 12, 1, 12), Position = UDim2.fromOffset(-6, -6) })
	new("UICorner", { CornerRadius = UDim.new(0, (r or 18) + 6) }, ring)
	new("UIStroke", { Thickness = 4, Color = hex("F5B73B"), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, ring)
	local inner = new("Frame", { Name = "Inner", BackgroundTransparency = 1, Size = UDim2.new(1, -8, 1, -8), Position = UDim2.fromOffset(4, 4) }, ring)
	new("UICorner", { CornerRadius = UDim.new(0, (r or 18) + 2) }, inner)
	new("UIStroke", { Thickness = 1.5, Color = C.navy, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, inner)
	b.SelectionImageObject = ring
end
local function reduced() return K.reduced() end
local function tw(o, t, props, style, dir)
	if reduced() then for k, v in pairs(props) do o[k] = v end return end
	tween(o, t, props, style or Enum.EasingStyle.Quint, dir)
end
local TOUCH = UIS.TouchEnabled
local CONSOLE = DP.IsConsole == true
local PHONE = DP.IsPhone == true

-- ===== panel =====
local W, H = (PHONE and 940 or 1040), (PHONE and 500 or 680) -- Nov 10 GUI part 2: phones 940 wide (was 1040) so the panel draws ~10 % bigger
local IW, IH = W - 10, H - 10
local ctx = K.panel(gui, { W = W, H = H, phoneH = H, title = "", OV = { L = 14, R = 14, T = 20, B = 10 }, displayOrder = math.max(gui.DisplayOrder, 192), name = "SettingsMain" })
local panel, pop = ctx.panel, ctx.pop
panel.BackgroundColor3 = C.panel
local Z = 6

-- header: the HUD gear + "Settings" right beside it (one line, left-aligned, same baseline as the icon's centre)
local HDR = PHONE and 84 or 100
local gearWrap = frame(panel, { Name = "HeaderIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(28 + 31, HDR / 2 + 2), Size = UDim2.fromOffset(62, 62), ZIndex = Z + 2 })
local gearDrop = img(gearWrap, HUD_GEAR, { Name = "Drop", Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, 3), ImageColor3 = C.ink, ImageTransparency = 0.8, ZIndex = Z + 2 })
local gear = img(gearWrap, HUD_GEAR, { Name = "Gear", Size = UDim2.fromScale(1, 1), ZIndex = Z + 3 })
local titleX = 28 + 62 + 14
local title = text(panel, { name = "HeaderTitle", text = "Settings", x = titleX, y = HDR / 2 - 26, w = 420, h = 40, size = 40, color = C.navy, z = Z + 3 })
local sub = text(panel, { name = "Subtitle", text = "", x = titleX + 1, y = HDR / 2 + 14, w = 420, h = 22, size = 18, color = C.slate, z = Z + 3 })
local hair = frame(panel, { Name = "HeaderLine", Position = UDim2.fromOffset(24, HDR), Size = UDim2.new(1, -48, 0, 3), BackgroundColor3 = C.gold, ZIndex = Z + 1 })
corner(hair, 2)
new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.6, 0.55), NumberSequenceKeypoint.new(1, 1) }) }, hair)
-- Nov 10 GUI part 2: the navy round X of the white panels (Daily / How to Play / Index) in place of the Shop's red ink X.
-- Same close path (ctx.close); console B and the backdrop tap still close through SopUI as before.
do
	local okWK, WK = pcall(function() return require(RS:WaitForChild("SOPWhiteKit", 5)) end)
	local oldX = pop:FindFirstChild("CloseX")
	if okWK and WK and WK.closeX and oldX then
		oldX.Visible = false
		WK.closeX(panel, IW - 46, HDR / 2, Z + 6, function() ctx.close() end, 54)
		-- and the Shop's 4 px ink outline + soft shadow (was the white panels' thin light edge)
		for _, c in ipairs(panel:GetChildren()) do if c:IsA("UIStroke") then c.Thickness = 4 c.Color = C.line end end
		local dpp = pop:FindFirstChild("PanelDrop")
		if dpp then dpp.BackgroundColor3 = WK.C.navy dpp.BackgroundTransparency = 0.88 end
	end
end

-- left: the sections
local SECTIONS = {
	{ key = "Gameplay", label = "Gameplay", icon = "gear", col = hex("F5B73B"), sub = PHONE and "AFK, kill cam" or "AFK, kill cam, chat" },
	{ key = "Audio", label = "Audio", icon = "speaker", col = hex("3D8BFF"), sub = PHONE and "Volume, sounds" or "Volume and sounds" }, -- bug hunt 2: shorter on phones so the 18 px sub fits
	{ key = "Graphics", label = "Graphics", icon = "monitor", col = hex("A259FF"), sub = "Quality, effects" },
	{ key = "Controls", label = "Controls", icon = "controller", col = hex("FF8A3D"), sub = PHONE and "UI size, buttons" or (TOUCH and "UI size, buttons, hotbar" or "UI size, hotbar") },
}
local TOP = HDR + 16
local TABW = PHONE and 232 or 262
local tabArea = frame(panel, { Name = "Sections", Position = UDim2.fromOffset(16, TOP), Size = UDim2.fromOffset(TABW, IH - TOP - 16), BackgroundColor3 = C.area, ZIndex = Z })
corner(tabArea, 24)
local TABH = PHONE and 56 or 80
local TABGAP = PHONE and 6 or 12
local tabs = {}
-- the selected-tab card (one white card that slides between tabs)
local sel = frame(tabArea, { Name = "Selected", Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -20, 0, TABH), BackgroundColor3 = WHITE, ZIndex = Z + 1 })
corner(sel, 20)
local selGrad = new("UIGradient", { Rotation = 90 }, sel)
local TABPILL = {
	Gameplay = { hex("FFE9A8"), hex("FFD43B") },
	Audio = { hex("CDEBFF"), hex("8FD3FF") },
	Graphics = { hex("EFD4FF"), hex("D98CFF") },
	Controls = { hex("FFE3C2"), hex("FFC56B") },
}
local selSt = stroke(sel, 3, C.gold)
local selShadow = frame(tabArea, { Name = "SelectedShadow", Position = UDim2.fromOffset(10, 14), Size = UDim2.new(1, -20, 0, TABH), BackgroundColor3 = C.navy, BackgroundTransparency = 0.9, ZIndex = Z })
corner(selShadow, 20)
for i, s in ipairs(SECTIONS) do
	local y = 10 + (i - 1) * (TABH + TABGAP)
	local t = frame(tabArea, { Name = "Tab_" .. s.key, Position = UDim2.fromOffset(10, y), Size = UDim2.new(1, -20, 0, TABH), ZIndex = Z + 3 })
	local isz = PHONE and 42 or 54
	local itile = frame(t, { Name = "IconTile", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0), Size = UDim2.fromOffset(isz + 12, isz + 12), BackgroundColor3 = hex("E8EDF5"), ZIndex = Z + 3 })
	corner(itile, 11)
	local ic = img(itile, "", { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(isz, isz), ZIndex = Z + 4 })
	setIcon(ic, s.icon)
	local isc = new("UIScale", { Scale = 1 }, ic)
	local lx = 22 + isz + 12
	local l = text(t, { name = "Label", text = s.label, x = lx, y = PHONE and 4 or 12, w = TABW - 20 - lx - 8, h = 28, size = PHONE and 22 or 25, color = C.slate, z = Z + 4 })
	local d = text(t, { name = "Sub", text = s.sub, x = lx + 1, y = PHONE and 30 or 42, w = TABW - 20 - lx - 8, h = 18, size = PHONE and 18 or 15, color = C.faint, z = Z + 4, trunc = true }) -- bug hunt 2: phones 18 (was 16: 11.2 px on iPhone 15)
	local b = btn(t, "Button", Z + 6)
	focusRing(b, 20)
	tabs[i] = { f = t, y = y, icon = ic, isc = isc, label = l, sub = d, b = b, itile = itile }
end

-- right: the rows
local RX = 16 + TABW + 14
local RW = IW - RX - 16
local rowsArea = frame(panel, { Name = "RowsArea", Position = UDim2.fromOffset(RX, TOP), Size = UDim2.fromOffset(RW, IH - TOP - 16), BackgroundColor3 = C.area, ClipsDescendants = true, ZIndex = Z })
corner(rowsArea, 24)
local ROWH = 144
local pages = {}
for i, s in ipairs(SECTIONS) do
	local sf = new("ScrollingFrame", { Name = "Page_" .. s.key, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1),
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 6, ScrollBarImageColor3 = C.offD, ScrollBarImageTransparency = 0.2, Visible = i == 1, ZIndex = Z + 1,
		ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, Selectable = false }, rowsArea)
	new("UIPadding", { PaddingTop = UDim.new(0, 14), PaddingBottom = UDim.new(0, 16), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 20) }, sf)
	new("UIListLayout", { Padding = UDim.new(0, PHONE and 10 or 12), SortOrder = Enum.SortOrder.LayoutOrder }, sf)
	pages[i] = { f = sf, s = s, n = 0, rows = {} }
end

local paints = {}
-- Explicit local edits survive the save-loading handshake; replicated defaults are not user edits.
local settingEdits = gui:FindFirstChild("SettingsUserEdit")
if not settingEdits then settingEdits = Instance.new("BindableEvent") settingEdits.Name = "SettingsUserEdit" settingEdits.Parent = gui end
local function setLocalSetting(k, v)
	settingEdits:SetAttribute(k, v)
	player:SetAttribute(k, v)
	settingEdits:Fire(k, v)
end
local function send(k, v)
	player:SetAttribute(k, v) -- shows at once; the server sends the saved value back
	if setRemote then setRemote:FireServer(k, v) end
end
local function click() K.sfx("Click", 0.5) end

-- one setting card: icon tile, name, help line; the control sits on the right (controlW wide)
local function card(page, label, help, iconKey, controlW)
	page.n += 1
	local s = page.s
	local r = frame(page.f, { Name = "Row_" .. label:gsub("%W", ""), LayoutOrder = page.n, Size = UDim2.new(1, 0, 0, ROWH), ZIndex = Z + 2 })
	local inF = frame(r, { Name = "In", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = Z + 2 })
	local sh = frame(inF, { Name = "Shadow", Position = UDim2.fromOffset(0, 4), Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.navy, BackgroundTransparency = 0.93, ZIndex = Z + 2 })
	corner(sh, 20)
	local face = frame(inF, { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.deck, ZIndex = Z + 3 })
	corner(face, 20)
	local faceSt = stroke(face, 2, C.line)
	local tsz = 52
	local tile = frame(face, { Name = "IconTile", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0, 38), Size = UDim2.fromOffset(tsz, tsz), BackgroundColor3 = lerp(C.deck, s.col, 0.28), ZIndex = Z + 4 })
	corner(tile, 16)
	local ic = img(tile, "", { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.86, 0.86), ZIndex = Z + 5 })
	setIcon(ic, iconKey)
	local isc = new("UIScale", { Scale = 1 }, ic)
	local lx = 12 + tsz + 14
	local tw_ = RW - 34 - lx - 18
	local l = text(face, { name = "Label", text = label, x = lx, y = 23, w = tw_, h = 30, size = 24, color = C.navy, z = Z + 5 })
	local ctl = frame(face, { Name = "Control", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -22, 0, 110), Size = UDim2.fromOffset(controlW, 48), ZIndex = Z + 5 })
	local o = { row = r, inF = inF, face = face, faceSt = faceSt, icon = ic, isc = isc, ctl = ctl, s = s, tile = tile }
	table.insert(page.rows, o)
	function o.bump()
		if reduced() then return end
		isc.Scale = 0.78 tween(isc, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	o.baseCol = C.deck
	o.hovered = false
	function o.recolor(anim)
		local target = o.hovered and lerp(o.baseCol, hex("DCE1EC"), 0.6) or o.baseCol
		local tileCol = lerp(target, o.s.col, 0.28)
		if anim and not reduced() then
			tween(face, 0.15, { BackgroundColor3 = target }, Enum.EasingStyle.Quad)
			tween(o.tile, 0.15, { BackgroundColor3 = tileCol }, Enum.EasingStyle.Quad)
		else
			face.BackgroundColor3 = target
			o.tile.BackgroundColor3 = tileCol
		end
	end
	function o.hover(on)
		o.hovered = on
		o.recolor(true)
		tw(faceSt, 0.15, { Color = on and C.goldD or C.line, Thickness = on and 3 or 2 }, Enum.EasingStyle.Quad)
	end
	return o
end

-- pill switch
local function switchRow(page, label, help, iconKey, get, set, watch)
	local TWd, THd = 92, 46
	local o = card(page, label, help, iconKey, TWd + 64)
	local tr = frame(o.ctl, { Name = "Switch", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(TWd, THd), BackgroundColor3 = C.off, ZIndex = Z + 6 })
	corner(tr, THd / 2)
	local trSt = stroke(tr, 2, C.line)
	local fill = frame(tr, { Name = "OnFill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = Z + 6 })
	corner(fill, THd / 2)
	grad(fill, hex("6BE08A"), hex("2FB35A"))
	local ks = THd - 10
	local function kpos(on) return on and UDim2.new(1, -5 - ks / 2, 0.5, 0) or UDim2.new(0, 5 + ks / 2, 0.5, 0) end
	local ksh = frame(tr, { Name = "KnobShadow", AnchorPoint = Vector2.new(0.5, 0.5), Position = kpos(false) + UDim2.fromOffset(0, 2), Size = UDim2.fromOffset(ks, ks), BackgroundColor3 = C.ink, BackgroundTransparency = 0.8, ZIndex = Z + 7 })
	corner(ksh, ks / 2)
	local knob = frame(tr, { Name = "Knob", AnchorPoint = Vector2.new(0.5, 0.5), Position = kpos(false), Size = UDim2.fromOffset(ks, ks), BackgroundColor3 = WHITE, ZIndex = Z + 8 })
	corner(knob, ks / 2)
	grad(knob, WHITE, hex("EEF2F8"))
	local last
	local function paint(anim)
		local on = get() == true
		o.baseCol = on and C.selected or C.deck
		local p = kpos(on)
		if anim and last ~= nil and last ~= on and not reduced() then
			tween(knob, 0.26, { Position = p }, Enum.EasingStyle.Back)
			tween(ksh, 0.26, { Position = p + UDim2.fromOffset(0, 2) }, Enum.EasingStyle.Back)
			tween(fill, 0.18, { BackgroundTransparency = on and 0 or 1 }, Enum.EasingStyle.Quad)
			tween(trSt, 0.18, { Color = on and hex("2FB35A") or C.line }, Enum.EasingStyle.Quad)
			o.recolor(true)
			knob.Size = UDim2.fromOffset(ks + 12, ks - 4)
			tween(knob, 0.3, { Size = UDim2.fromOffset(ks, ks) }, Enum.EasingStyle.Back)
			o.bump()
		else
			knob.Position = p ksh.Position = p + UDim2.fromOffset(0, 2)
			fill.BackgroundTransparency = on and 0 or 1
			trSt.Color = on and hex("2FB35A") or C.line
			o.recolor(false)
		end
		last = on
	end
	local b = btn(o.face, "Toggle", Z + 12)
	focusRing(b, 20)
	b.Activated:Connect(function() click() set(not (get() == true)) end)
	b.MouseEnter:Connect(function() o.hover(true) end)
	b.MouseLeave:Connect(function() o.hover(false) end)
	b.SelectionGained:Connect(function() o.hover(true) end)
	b.SelectionLost:Connect(function() o.hover(false) end)
	for _, a in ipairs(watch) do player:GetAttributeChangedSignal(a):Connect(function() paint(true) end) end
	paint(false)
	table.insert(paints, function() paint(false) end)
	o.btn = b
	return o
end
local function attrSwitch(page, label, help, iconKey, attr, default, invert)
	return switchRow(page, label, help, iconKey, function()
		local v = player:GetAttribute(attr)
		if v == nil then v = default end
		v = v == true
		if invert then return not v end
		return v
	end, function(want)
		local v = want
		if invert then v = not v end
		setLocalSetting(attr, v)
	end, { attr })
end
local function serverSwitch(page, label, help, iconKey, attr, default, invert)
	return switchRow(page, label, help, iconKey, function()
		local v = player:GetAttribute(attr)
		if v == nil then v = default end
		v = v == true
		if invert then return not v end
		return v
	end, function(want)
		local v = want
		if invert then v = not v end
		send(attr, v)
	end, { attr })
end

-- Audio sliders only. Existing setting attributes and edit handshake are unchanged.
local sliderDragOwner = nil
local sliderTweenService=game:GetService("TweenService")
local function sliderTween(object,duration,properties,style)
 local t=sliderTweenService:Create(object,TweenInfo.new(duration,style or Enum.EasingStyle.Quad,Enum.EasingDirection.Out),properties)
 t:Play();return t
end
local sliderTickAt = -math.huge
local sliderSoundManager
pcall(function()
 local m=RS:FindFirstChild("SoundManager")
 if m then sliderSoundManager=require(m)end
end)
local function sliderTick(value)
 local now=os.clock()
 if now-sliderTickAt<0.08 then return end
 sliderTickAt=now
 if sliderSoundManager and sliderSoundManager.playUI then
  pcall(function()sliderSoundManager:playUI("Click",0.24,0.85+0.3*value)end)
 end
end
local function sliderRow(page,label,help,iconKey,attr)
 local SW=RW-44
 local o=card(page,label,help,iconKey,SW)
 -- Preserve the existing row height/help. Reserve only this row's upper right for its value.
 local numberWidth,percentWidth=90,32
 local headerWidth=RW-34-78-18-numberWidth-percentWidth-12
 for _,name in ipairs({"Label","Help"})do
  local l=o.face:FindFirstChild(name)
  if l then l.Size=UDim2.fromOffset(math.max(180,headerWidth),name=="Label"and 30 or 36)end
 end
 local numberRoot=frame(o.face,{Name="SliderNumber",AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-22-percentWidth-6,0,38),Size=UDim2.fromOffset(numberWidth,60),ZIndex=Z+7})
 local numberScale=new("UIScale",{Scale=1},numberRoot)
 local percent=text(o.face,{name="Percent",text="%",anchor=Vector2.new(1,0.5),pos=UDim2.new(1,-22,0,38),w=percentWidth,h=60,size=28,color=C.slate,z=Z+7,alignX=Enum.TextXAlignment.Left})
 local off=text(numberRoot,{name="Off",text="Off",sizeU=UDim2.fromScale(1,1),size=34,color=C.faint,z=Z+8,alignX=Enum.TextXAlignment.Right})
 local slots={}
 for i=1,3 do
  local clip=frame(numberRoot,{Name="Digit"..i,Position=UDim2.fromOffset((i-1)*30,0),Size=UDim2.fromOffset(30,60),ClipsDescendants=true,ZIndex=Z+8})
  local current=text(clip,{name="Current",text="",sizeU=UDim2.fromScale(1,1),size=46,color=C.navy,z=Z+9,alignX=Enum.TextXAlignment.Center})
  local nextLabel=text(clip,{name="Next",text="",sizeU=UDim2.fromScale(1,1),size=46,color=C.navy,z=Z+9,alignX=Enum.TextXAlignment.Center})
  slots[i]={clip=clip,current=current,nextLabel=nextLabel,token=0,shown=""}
 end
 local trk=frame(o.ctl,{Name="Track",AnchorPoint=Vector2.new(0,0.5),Position=UDim2.fromScale(0,0.5),Size=UDim2.fromOffset(SW,10),BackgroundColor3=C.off,ZIndex=Z+6})
 corner(trk,5)
 local fillF=frame(trk,{Name="Fill",Size=UDim2.fromScale(1,1),BackgroundColor3=hex("F5B73B"),ZIndex=Z+7})
 corner(fillF,5)
 local ticks={}
 for i=0,20 do
  local t=frame(trk,{Name="Step"..i,AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(i/20,0.5),Size=UDim2.fromOffset(2,i%5==0 and 18 or 10),BackgroundColor3=C.offD,ZIndex=Z+8})
  corner(t,1);ticks[i+1]=t
 end
 local needle=frame(trk,{Name="Needle",AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(1,0.5),Size=UDim2.fromOffset(8,34),BackgroundColor3=hex("FFB84D"),ZIndex=Z+10})
 corner(needle,4)
 -- Transparent whole-row input target. Its focus ring remains available to controllers.
 local hitF=frame(o.face,{Name="Grab",Size=UDim2.fromScale(1,1),ZIndex=Z+11})
 local b=btn(hitF,"Slider",Z+12)
 focusRing(b,20)
 local connections={}
 local function listen(signal,fn)
  local connection=signal:Connect(fn)
  table.insert(connections,connection)
  return connection
 end
 local dragging=nil
 local dragActive=false
 local startX,startY,startValue=0,0,0
 local scrollWasEnabled=nil
 local changedDuringDrag=false
 local hovered=false
 local lastPaint=nil
 local function get()
  local v=player:GetAttribute(attr)
  if type(v)~="number"or v~=v then v=1 end
  return math.clamp(v,0,1)
 end
 local function stopRoll(slot)
  slot.token+=1
  if slot.outTween then slot.outTween:Cancel();slot.outTween=nil end
  if slot.inTween then slot.inTween:Cancel();slot.inTween=nil end
  slot.current.Position=UDim2.fromOffset(0,0)
  slot.nextLabel.Position=UDim2.fromOffset(0,60)
  slot.nextLabel.Text=""
 end
 local function digit(slot,value,animate,direction)
  if value==slot.shown and animate then return end
  local previous=slot.shown
  stopRoll(slot);slot.shown=value
  if not animate or reduced()or previous==""then slot.current.Text=value;return end
  local token=slot.token
  slot.current.Text=previous
  slot.nextLabel.Text=value
  slot.nextLabel.Position=UDim2.fromOffset(0,60*direction)
  slot.outTween=sliderTween(slot.current,0.12,{Position=UDim2.fromOffset(0,-60*direction)},Enum.EasingStyle.Quad)
  slot.inTween=sliderTween(slot.nextLabel,0.12,{Position=UDim2.fromOffset(0,0)},Enum.EasingStyle.Quad)
  task.delay(0.13,function()
   if slot.token~=token or not slot.current.Parent then return end
   slot.current.Text=slot.shown;slot.current.Position=UDim2.fromOffset(0,0)
   slot.nextLabel.Text="";slot.nextLabel.Position=UDim2.fromOffset(0,60)
   slot.outTween=nil;slot.inTween=nil
  end)
 end
 local function paint(animate)
  local v=get();local n=math.floor(v*100+0.5)
  local doRoll=animate==true and lastPaint~=nil and gui.Enabled and page.f.Visible and not reduced()
  local direction=lastPaint and n<lastPaint and -1 or 1
  fillF.Size=UDim2.new(v,0,1,0);fillF.Visible=v>0.005
  needle.Position=UDim2.fromScale(v,0.5)
  for i,t in ipairs(ticks)do t.BackgroundColor3=(i-1)/20<=v and C.goldD or C.offD end
  off.Visible=v<=0.005;percent.Visible=not off.Visible
  local value=string.format("%3d",n)
  for i,slot in ipairs(slots)do
   slot.clip.Visible=not off.Visible
   digit(slot,value:sub(i,i),doRoll and not off.Visible,direction)
  end
  lastPaint=n
 end
 local scaleTween,borderTween
 local function feel(on)
  if scaleTween then scaleTween:Cancel();scaleTween=nil end
  if borderTween then borderTween:Cancel();borderTween=nil end
  if reduced()then
   numberScale.Scale=1;o.faceSt.Color=C.line;o.faceSt.Thickness=2
  else
   scaleTween=sliderTween(numberScale,0.12,{Scale=on and 1.07 or 1})
   local active=on or hovered
   borderTween=sliderTween(o.faceSt,0.15,{Color=active and C.goldD or C.line,Thickness=active and 3 or 2})
  end
 end
 local function setV(v)
  v=math.clamp(math.floor(v*20+0.5)/20,0,1)
  if math.abs(v-get())<=0.001 then return false end
  setLocalSetting(attr,v)
  sliderTick(v)
  return true
 end
 local function activate()
  if dragActive then return end
  dragActive=true
  scrollWasEnabled=page.f.ScrollingEnabled
  page.f.ScrollingEnabled=false
  feel(true)
 end
 local function endDrag(io,cancelled)
  if not dragging then return end
  if not cancelled and io~=dragging and not(dragging.UserInputType==Enum.UserInputType.MouseButton1 and io.UserInputType==Enum.UserInputType.MouseButton1)then return end
  local wasActive=dragActive
  dragging=nil;dragActive=false
  if sliderDragOwner==b then sliderDragOwner=nil end
  if scrollWasEnabled~=nil then page.f.ScrollingEnabled=scrollWasEnabled end
  scrollWasEnabled=nil
  feel(false)
  if wasActive and not cancelled and not changedDuringDrag then click()end
 end
 listen(b.InputBegan,function(io)
  if not gui.Enabled or not page.f.Visible then return end
  local isMouse=io.UserInputType==Enum.UserInputType.MouseButton1
  if not isMouse and io.UserInputType~=Enum.UserInputType.Touch then return end
  if dragging or sliderDragOwner then return end
  dragging=io;sliderDragOwner=b
  startX=io.Position.X;startY=io.Position.Y;startValue=get();changedDuringDrag=false
  -- Touch is only a candidate until horizontal intent wins; vertical scroll remains enabled.
  if isMouse then activate()end
 end)
 listen(UIS.InputChanged,function(io)
  if not gui.Enabled or not page.f.Visible then endDrag(nil,true);return end
  if not dragging then return end
  if io~=dragging and not(dragging.UserInputType==Enum.UserInputType.MouseButton1 and io.UserInputType==Enum.UserInputType.MouseMovement)then return end
  if io.UserInputState==Enum.UserInputState.Cancel then endDrag(nil,true);return end
  local dx,dy=io.Position.X-startX,io.Position.Y-startY
  if not dragActive then
   if math.abs(dy)>=8 and math.abs(dy)>=math.abs(dx)/1.25 then endDrag(nil,true);return end
   if math.abs(dx)<8 or math.abs(dx)<=math.abs(dy)*1.25 then return end
   activate()
  end
  local width=trk.AbsoluteSize.X
  if width>1 and setV(startValue+dx/width)then changedDuringDrag=true end
 end)
 listen(UIS.InputEnded,function(io)endDrag(io,false)end)
 listen(UIS.WindowFocusReleased,function()endDrag(nil,true)end)
 local function settle()
  endDrag(nil,true)
  paint(false)
  if scaleTween then scaleTween:Cancel();scaleTween=nil end
  if borderTween then borderTween:Cancel();borderTween=nil end
  numberScale.Scale=1
 end
 script.Destroying:Connect(function()settle();for _,c in ipairs(connections)do c:Disconnect()end end)
 listen(gui:GetPropertyChangedSignal("Enabled"),function()if not gui.Enabled then settle()end end)
 listen(page.f:GetPropertyChangedSignal("Visible"),function()if not page.f.Visible then settle()end end)
 listen(player:GetAttributeChangedSignal("ReducedMotion"),function()
  if reduced()then paint(false);feel(dragActive)end
 end)
 b.NextSelectionLeft=b;b.NextSelectionRight=b
 listen(UIS.InputBegan,function(io)
  if not gui.Enabled or not page.f.Visible or GuiService.SelectedObject~=b or UIS:GetFocusedTextBox()or sliderDragOwner then return end
  local k=io.KeyCode
  if k==Enum.KeyCode.DPadLeft or k==Enum.KeyCode.Left then if not setV(get()-0.1)then click()end
  elseif k==Enum.KeyCode.DPadRight or k==Enum.KeyCode.Right then if not setV(get()+0.1)then click()end end
 end)
 listen(b.MouseEnter,function()hovered=true;feel(dragActive)end)
 listen(b.MouseLeave,function()hovered=false;feel(dragActive)end)
 listen(b.SelectionGained,function()hovered=true;feel(dragActive)end)
 listen(b.SelectionLost,function()hovered=false;feel(dragActive)end)
 listen(player:GetAttributeChangedSignal(attr),function()paint(true)end)
 paint(false)
 table.insert(paints,function()paint(false)end)
 o.btn=b
 return o
end

-- picker (2-3 choices) with a sliding gold highlight
local function pickRow(page, label, help, iconKey, choices, get, set, watch)
	local CW = PHONE and 84 or 96
	local PW = CW * #choices + 8
	local o = card(page, label, help, iconKey, PW)
	local box = frame(o.ctl, { Name = "Picker", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(PW, 46), BackgroundColor3 = hex("F3F6FB"), ZIndex = Z + 6 })
	corner(box, 23)
	stroke(box, 1.5, C.line)
	local hl = frame(box, { Name = "Highlight", Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(CW, 38), BackgroundColor3 = WHITE, ZIndex = Z + 7 })
	corner(hl, 19)
	grad(hl, hex("C79BFF"), hex("A259FF"))
	local labels, buttons = {}, {}
	for i, ch in ipairs(choices) do
		local cell = frame(box, { Name = "Choice_" .. ch, Position = UDim2.fromOffset(4 + (i - 1) * CW, 4), Size = UDim2.fromOffset(CW, 38), ZIndex = Z + 8 })
		labels[i] = text(cell, { name = "Label", text = ch, sizeU = UDim2.fromScale(1, 1), size = 18, color = C.slate, z = Z + 9, alignX = Enum.TextXAlignment.Center }) -- bug hunt 2: phones 18 too (was 17)
		local b = btn(cell, "Pick", Z + 12)
		focusRing(b, 19)
		b.Activated:Connect(function() if get() ~= ch then click() set(ch) end end)
		b.MouseEnter:Connect(function() o.hover(true) end)
		b.MouseLeave:Connect(function() o.hover(false) end)
		b.SelectionGained:Connect(function() o.hover(true) end)
		b.SelectionLost:Connect(function() o.hover(false) end)
		buttons[i] = b
	end
	local last
	local function paint(anim)
		local cur = get()
		local idx = 1
		for i, ch in ipairs(choices) do if ch == cur then idx = i end end
		o.baseCol = (table.find(choices, "Off") and idx > 1) and C.selected or C.deck
		local p = UDim2.fromOffset(4 + (idx - 1) * CW, 4)
		if anim and last and last ~= idx and not reduced() then
			tween(hl, 0.24, { Position = p }, Enum.EasingStyle.Back)
			o.bump()
			o.recolor(true)
		else hl.Position = p o.recolor(false) end
		for i, l in ipairs(labels) do l.TextColor3 = (i == idx) and WHITE or C.slate end
		last = idx
	end
	for _, a in ipairs(watch) do player:GetAttributeChangedSignal(a):Connect(function() paint(true) end) end
	paint(false)
	table.insert(paints, function() paint(false) end)
	o.btn = buttons[1]
	return o
end
local function attrPick(page, label, help, iconKey, attr, choices, default)
	return pickRow(page, label, help, iconKey, choices, function()
		local v = player:GetAttribute(attr)
		if type(v) ~= "string" then v = default end
		return v
	end, function(v) setLocalSetting(attr, v) end, { attr })
end

-- ===== the settings =====
local PG = {}
for i, s in ipairs(SECTIONS) do PG[s.key] = pages[i] end
-- Gameplay
serverSwitch(PG.Gameplay, "AFK Mode", "Sit out rounds and chill in the lobby. Stays on when you rejoin.", "moon", "AFKWanted", false)
attrSwitch(PG.Gameplay, "Camera Shake", "Shake the camera on hits, rumbles and big moments.", "camera", "CameraShake", true)
-- v96x (GUI helper, Nov 10): Kill Cam / Kill Feed / Bot Chat (saved in SOPSettings_v1 by SOPSettingsServer)
serverSwitch(PG.Gameplay, "Kill Cam", "When you get knocked off, the camera shows who did it.", "x_eye", "ShowKillCam", true)
serverSwitch(PG.Gameplay, "Kill Feed", "The small knock-off list in the top right.", "x_ko", "ShowKillFeed", true)
attrSwitch(PG.Gameplay, "Show FPS & Ping", "A small frame-rate and ping counter, top right.", "gauge", "ShowStats", false)
attrSwitch(PG.Gameplay, "Chat Window", "Show the chat window on your screen.", "chat", "DisableGlobalMessages", false, true)
serverSwitch(PG.Gameplay, "Chat Bubbles", "Speech bubbles over players' heads.", "chats", "BubbleChat", true)
serverSwitch(PG.Gameplay, "Bot Chat", "Show what the bots type in chat.", "x_group", "ShowBotChat", true)
-- v947
serverSwitch(PG.Gameplay, "Confirm Before Buying", "A quick check before any Robux buy in the Shop.", "shopbasket", "ConfirmBuy", true)
serverSwitch(PG.Gameplay, "Auto-Claim Daily", "Grab your daily reward the moment it's ready.", "daily31", "AutoClaimDaily", false)
-- Audio
sliderRow(PG.Audio, "Master Volume", "Every sound in the game.", "speaker", "GameVolume")
sliderRow(PG.Audio, "Music", "Lobby, round and victory music.", "music", "MusicVolume")
sliderRow(PG.Audio, "Effects", "Hits, items, splashes and blessings.", "bell", "SFXVolume")
sliderRow(PG.Audio, "Menu Sounds", "Clicks, pops and menu sounds.", "cursor", "UIVolume")
serverSwitch(PG.Audio, "Ocean Sounds", "Waves and wind around the map.", "wave", "AmbienceMuted", false, true)
-- Graphics
attrSwitch(PG.Graphics, "Low Detail Mode", "Turns off shadows and effects for a smoother game.", "bolt", "LowDetailMode", false)
attrSwitch(PG.Graphics, "Shadows", "Shadows from the sun on players and the map.", "sun", "Shadows", true)
pickRow(PG.Graphics, "Particles", "Sparkles, auras, smoke and trails.", "sparkle", { "Off", "Low", "High" }, function()
	if player:GetAttribute("DisableVisualEffects") == true then return "Off" end
	return player:GetAttribute("ParticleQuality") == "Low" and "Low" or "High"
end, function(v)
	if v == "Off" then
		setLocalSetting("DisableVisualEffects", true)
	else
		setLocalSetting("ParticleQuality", v)
		setLocalSetting("DisableVisualEffects", false)
	end
end, { "DisableVisualEffects", "ParticleQuality" })
serverSwitch(PG.Graphics, "Screen Flash", "White flashes and coloured screen edges on hits and big moments.", "x_burst", "ScreenFlash", true) -- v96x
serverSwitch(PG.Graphics, "Hide Others' Effects", "Hide trails and auras on other players. Yours stay.", "eyeoff", "HideOthersFX", false)
attrSwitch(PG.Graphics, "Reduced Motion", "No camera kicks or zooms, calmer menus and effects.", "feather", "ReducedMotion", false)
-- Controls (touch-only rows show only on touch screens)
-- v947: UI Size scales the HUD and the menus (x0.85 / x1 / x1.15 on top of the phone / console scaling), saved in SOPSettings_v1
pickRow(PG.Controls, "UI Size", "Size of the buttons and menus.", "monitor", { "Small", "Normal", "Large" }, function()
	local v = player:GetAttribute("UISize")
	if v ~= "Small" and v ~= "Large" then v = "Normal" end
	return v
end, function(v) send("UISize", v) end, { "UISize" })
attrPick(PG.Controls, "Hotbar Size", "The size of your item hotbar.", "hotbar", "HotbarSize", { "Small", "Normal", "Big" }, "Normal")
if TOUCH then
	attrPick(PG.Controls, "Button Size", "The size of the jump, item and blessing buttons.", "phone", "ButtonSize", { "Small", "Normal", "Big" }, "Normal")
	attrSwitch(PG.Controls, "Shift Lock Button", "Show the shift lock button on screen.", "padlock", "ShiftLockButton", true)
end

-- console: tabs go down the left column, right moves into the rows
for i, t in ipairs(tabs) do
	if tabs[i - 1] then t.b.NextSelectionUp = tabs[i - 1].b end
	if tabs[i + 1] then t.b.NextSelectionDown = tabs[i + 1].b end
end

-- ===== section switching =====
local current = 1
local function selectTab(i, anim)
	local prev = current
	current = i
	local s = SECTIONS[i]
	anim = anim and not reduced()
	local p = UDim2.fromOffset(10, tabs[i].y)
	if anim then
		tween(sel, 0.28, { Position = p }, Enum.EasingStyle.Back)
		tween(selShadow, 0.28, { Position = p + UDim2.fromOffset(0, 4) }, Enum.EasingStyle.Back)
	else
		sel.Position = p selShadow.Position = p + UDim2.fromOffset(0, 4)
	end
	selSt.Color = s.col
	local pill = TABPILL[s.key]
	selGrad.Color = ColorSequence.new(pill[1], pill[2])
	for k2, t in ipairs(tabs) do
		local on = k2 == i
		t.label.TextColor3 = on and C.navy or C.slate
		t.sub.TextColor3 = on and C.slate or C.faint
		t.icon.ImageTransparency = on and 0 or 0.25
		t.itile.BackgroundColor3 = on and s.col or hex("E8EDF5")
		if on and anim then t.isc.Scale = 0.75 tween(t.isc, 0.32, { Scale = 1 }, Enum.EasingStyle.Back) end
		local first = pages[k2].rows[1]
		if first and first.btn then t.b.NextSelectionRight = first.btn end
	end
	for k2, pg in ipairs(pages) do pg.f.Visible = k2 == i end
	pages[i].f.CanvasPosition = Vector2.new(0, 0)
	for _, r in ipairs(pages[i].rows) do if r.btn then r.btn.NextSelectionLeft = r.btn.NextSelectionLeft == r.btn and r.btn or tabs[i].b end end
	if anim then
		local dir = (i >= prev) and 1 or -1
		for n2, r in ipairs(pages[i].rows) do
			r.inF.Position = UDim2.new(0.5, 0, 0.5, 26 * dir)
			r.inF.Size = UDim2.fromScale(0.97, 0.97)
			task.delay(0.035 * (n2 - 1), function()
				tween(r.inF, 0.26, { Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1) }, Enum.EasingStyle.Back)
			end)
		end
	end
end
for i, t in ipairs(tabs) do
	if not (TOUCH and not UIS.MouseEnabled) then
		t.b.MouseEnter:Connect(function() if current ~= i then tween(t.isc, 0.12, { Scale = 1.08 }, Enum.EasingStyle.Back) end end)
		t.b.MouseLeave:Connect(function() tween(t.isc, 0.12, { Scale = 1 }) end)
	end
	t.b.Activated:Connect(function()
		if current ~= i then click() selectTab(i, true) end
	end)
	t.b.SelectionGained:Connect(function() if CONSOLE and current ~= i then selectTab(i, true) end end)
end

-- ===== open / close =====
ctx.opts.onOpen = function()
	if holder then holder.Visible = false end
	for _, pnt in ipairs(paints) do pnt() end
	selectTab(current, false)
	if CONSOLE or GuiService.SelectedObject ~= nil then pcall(function() GuiService.SelectedObject = tabs[current].b end) end
	if reduced() then return end
	task.defer(function()
		ctx.popScale.Scale = 0.82
		tween(ctx.popScale, 0.34, { Scale = 1 }, Enum.EasingStyle.Back)
		gear.Rotation = -90
		tween(gear, 0.6, { Rotation = 0 }, Enum.EasingStyle.Back)
		for n2, r in ipairs(pages[current].rows) do
			r.inF.Position = UDim2.new(0.5, 0, 0.5, 22)
			task.delay(0.07 + 0.04 * (n2 - 1), function() tween(r.inF, 0.28, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Back) end)
		end
		for n2, t in ipairs(tabs) do
			t.isc.Scale = 0.6
			task.delay(0.05 * n2, function() tween(t.isc, 0.3, { Scale = 1 }, Enum.EasingStyle.Back) end)
		end
	end)
end
ctx.opts.onClose = function()
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then pcall(function() GuiService.SelectedObject = nil end) end
end
selectTab(1, false)
ctx.ready()
if lazyOpen then -- LAG PASS 3: built on the first open; now open it the normal way (SopUI's open: pop-in, dim, onOpen, controller selection)
	gui.Enabled = true
	task.defer(function() if gui.Enabled then pcall(function() require(RS:WaitForChild("DeviceProfile")).selectFirst(gui) end) end end)
end
````

## s0358-part-1

Path: `StarterGui/ShopGui/ShopController.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `3c8bd8f1d10db3401c244702b9a6e9ca43a87d08f7716eb5d659181b17d66a3b`.

````lua
-- ShopController (Tab, Oct 2026): bootstrap only. Wiring lives in ReplicatedStorage.ShopService, ids/prices/catalog
-- in ReplicatedStorage.ShopConfig, and the look in a view ModuleScript next to this script (ShopConfig.View,
-- default "ShopView"). To restyle the shop, replace the view module; nothing else changes.
--
-- VIEW CONTRACT: the module returns { mount = function(gui: ScreenGui, Shop) } and inside mount it
--   * builds its frames under gui (this script clears any old static frames first),
--   * shows itself when gui.Enabled becomes true (HUD.Icons...OpenShop toggles Enabled) and ends its close with
--     gui.Enabled = false,
--   * keeps gui:SetAttribute("DP_CloseHook", true) + listens to the "DP_Close" attribute so controller B uses its
--     animated close (DeviceLayout),
--   * uses ReplicatedStorage.DeviceProfile for fit (see work/rbx/UI-DEVICE-NOTES.md "Shop"),
--   * buys only through Shop.buy / buyPass / buyProduct / buyWithCash, redeems through Shop.redeem, and reads
--     ownership / balances / global luck through Shop (signals: BalanceChanged, OwnershipChanged,
--     GlobalLuckChanged, PurchaseFinished, CashPurchaseResult).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
gui.Enabled = false
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 191
for _, c in ipairs(gui:GetChildren()) do
	if not c:IsA("LuaSourceContainer") then c:Destroy() end
end

local Shop = require(ReplicatedStorage:WaitForChild("ShopService"))
local viewName = Shop.Config.View or "ShopView"
local viewModule = gui:WaitForChild(viewName, 10)
if not viewModule then warn("[Shop] view module " .. viewName .. " is missing") return end
local ok, err = pcall(function() require(viewModule).mount(gui, Shop) end)
if not ok then warn("[Shop] view " .. viewName .. " failed: " .. tostring(err)) end
````
