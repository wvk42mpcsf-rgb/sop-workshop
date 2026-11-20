-- StarterGui.RoundUILocalScript
-- Comprehensive Pet Simulator / Blade Ball styled Round HUD & Match GUI System

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
-- QuietHUD (assistant, helper #10, Nov 10 2026; owner Nov 9 10:57 PM: the big "You knocked off" text is "so big and incessant and the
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

-- device adaptation (assistant): HUD pop-ins are multiplied by the device HUD scale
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
-- v235 (assistant, lane A): no Roblox emoji in RoundUI any more. Icons are the game's custom set (ReplicatedStorage.SOPIcons).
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

-- v82 (assistant): a second line under the big popup word, used for your placing when you're knocked out ("#4 OF 12")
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
-- v83 (assistant): the popup word used TextScaled, which is allowed to wrap, so "ELIMINATED!" and "WATER IS RISING!"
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

-- nextpass (assistant, Oct 23 2026): the kill cam says "KNOCKED OFF BY <display name>" but the feed wrote usernames / bot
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
	local function sync() if gfx() then killFeedContainer.Visible = qg:GetAttribute("DrawerOpen") ~= true end end
	qg:GetAttributeChangedSignal("DrawerOpen"):Connect(sync)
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
	if quietHUD() then -- QuietHUD: at most 4 lines; the oldest goes
		local live = {}
		for _, c in ipairs(killFeedContainer:GetChildren()) do
			if c.Name == "KillToast" then table.insert(live, c) end
		end
		table.sort(live, function(a, b) return (a:GetAttribute("QuietAt") or 0) < (b:GetAttribute("QuietAt") or 0) end)
		local keep = (gfx() and DP.IsPhone) and 2 or 3 -- GuiFixNov11b: 3 lines on a phone (was 4: they filled the right side)
		for i = 1, #live - keep do live[i]:Destroy() end
	end
	local toast = new("Frame", {
		Name = "KillToast",
		Size = UDim2.new(0, 300, 0, 44),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 31,
		Parent = killFeedContainer,
	})
	toast:SetAttribute("QuietAt", os.clock()) -- QuietHUD: line age for the 4-line cap
	corner(toast, 14)
	stroke(toast, 3.5, Color3.fromRGB(17, 17, 21))
	
	local toastGrad = gradient(toast, isWater and {
		{0, Color3.fromRGB(255, 255, 255)},
		{1, Color3.fromRGB(210, 240, 255)},
	} or {
		{0, Color3.fromRGB(255, 255, 255)},
		{1, Color3.fromRGB(255, 225, 230)},
	})
	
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
		TextColor3 = Color3.fromRGB(30, 30, 40),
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
	textStroke(toastLabel, 2, Color3.fromRGB(255, 255, 255))
	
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
	Position = UDim2.new(0.5, 0, 1, 8),
	Size = UDim2.new(1, 70, 0, 22),
	BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne,
	Text = "WATER 0%",
	TextColor3 = Color3.fromRGB(255, 255, 255),
	TextSize = 16,
	TextScaled = true,
	ZIndex = 28,
	Parent = waterBarBg,
})
textStroke(waterText, 3.5, Color3.fromRGB(15, 15, 20))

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
-- v80 (assistant): this script rebuilds RoundUI on every respawn (RespawnTime is 0.6 s, and Kangaroo/Tank/Seraph players are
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

-- v251 (assistant): FINAL 3! / FINAL 2! callout when the round gets down to its last fighters (client-side, from the server's
-- existing AliveCount; RoundSystem untouched). Once per round each, only when the round started bigger than that, never on
-- top of your own ELIMINATED! moment, and it waits (up to 3 s) for any other centre popup to finish. Look + sound only.
local v251Said, v251Round = {}, 0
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
		if myRound ~= v251Round or not fighting or lastAlive ~= n or centerPopup.Visible then return end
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

-- QuietHUD (v955b): the server sends SUDDEN DEATH! and WATER IS RISING! in the same frame, so the second ribbon replaced the first
-- at once (and both stings played). Quiet = ONE ribbon: SUDDEN DEATH! with a WATER IS RISING! chip under it.
local v955SD = -100
event.OnClientEvent:Connect(function(action, text)
	if action == "Intermission" or action == "ResetToLobby" then v229Feed.reset() end -- v229: a new life for everyone
	if action == "Intermission" or action == "ResetToLobby" or action == "RoundStart" then v300Feed.reset() end -- v300
	if action == "Intermission" then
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
		if not fighting then showBanner(false) end -- v305: the ROUND STARTING box goes when the fight is announced (3-2-1 next)
		if player:GetAttribute("InRound") == true then -- v304: only for players in the round
			triggerCenterPopup("FIGHT!", Color3.fromRGB(255, 75, 95), Color3.fromRGB(17, 17, 21), 1.6, true)
		end
		sfx("Whoosh", 0.55)
		
	elseif action == "RoundStart" then
		fighting = true
		v302RoundLive = true
		roundTotal, lastAlive = nil, nil
		v331.place = nil -- v331
		v251Round += 1 table.clear(v251Said) -- v251: a fresh round can call FINAL 3 / FINAL 2 again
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
			if n and fighting then lastAlive = n if not roundTotal then roundTotal = n end end
			aliveLabel.Text = num .. " ALIVE"
			punchAliveCard()
			if n and fighting then pcall(v251Final, n) end
		end
		
	elseif action == "SuddenDeath" then
		-- v304 (real client: the banner showed to a dead player in the lobby): only for players alive in the round,
		-- the same gate v302 put on WATER IS RISING
		if player:GetAttribute("InRound") == true then
			v955SD = os.clock()
			if quietHUD() then
				triggerCenterPopup("SUDDEN DEATH!", Color3.fromRGB(255, 45, 65), Color3.fromRGB(17, 17, 21), 2.2, true, false, "WATER IS RISING!", Color3.fromRGB(40, 150, 235))
			else
				triggerCenterPopup("SUDDEN DEATH!", Color3.fromRGB(255, 45, 65), Color3.fromRGB(17, 17, 21), 2.2, true)
			end
		end
		if player:GetAttribute("InRound") == true then -- v311: the sting only for players in the round (was every player, lobby too)
			roundSnd("SuddenDeath", text, "Rare", 0.5)
		end
		waterBarBg.Visible = (player:GetAttribute("InRound") == true) and fighting
		waterFill.Size = UDim2.new(1, 0, 0, 0)
		if fighting or v302RoundLive then v301WaterTimer(0) end -- v301: the pill shows the water's rise, not a frozen 0s (v302: + live round)
		
	elseif action == "WaterRising" then
		-- v302 (real client: the banner showed to dead players in the lobby): only for players in the round
		local v955Merged = quietHUD() and os.clock() - v955SD < 1 -- QuietHUD: already said on the SUDDEN DEATH! ribbon
		if player:GetAttribute("InRound") == true and not v955Merged then
			triggerCenterPopup("WATER IS RISING!", Color3.fromRGB(40, 190, 255), Color3.fromRGB(17, 17, 21), 2.2, true)
		end
		if not v955Merged then roundSnd("WaterRising", text, nil) end -- v287: was silent
		waterBarBg.Visible = (player:GetAttribute("InRound") == true) and fighting
		
	elseif action == "WaterLevel" then
		local pct = tonumber(text) or 0
		waterBarBg.Visible = (player:GetAttribute("InRound") == true) and fighting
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
			end
		end
		
	elseif action == "WaterDeath" then
		if text then
			pcall(v331.note, text, " drowned!") -- v331
			if not v300Feed.merge(text, "water") then -- v300: one line per death
				v300Feed.remember(text, addKillFeedToast(text, true), "water")
				sfx("Splash", 0.5)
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
		fighting = false
		v302RoundLive = false
		matchStatusContainer.Visible = false
		waterBarBg.Visible = false
		showBanner(false)
		roundSnd("ResetToLobby", text, nil) -- v287: was silent
		-- v55: the server fires ResetToLobby in the same frame as Winner; closing here made the modal flash for a frame.
		-- A modal shown in the last 6 s stays up (its own 7 s timer or AWESOME! closes it).
		if os.clock() - winnerShownAt > 6 then hideWinnerModal() end
		
	elseif action == "SkipVoteUpdate" then
		skipBtn.Text = "SKIP (" .. (text or "0") .. ")"
	end
end)

-- v80 (assistant): pick up a popup / result card the previous build (destroyed by the respawn above) was still showing.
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
