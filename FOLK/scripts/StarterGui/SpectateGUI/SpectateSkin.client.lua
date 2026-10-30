-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterGui.SpectateGUI.SpectateSkin (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- SpectateSkin (Tab, Oct 10 2026, SOP Test v27): the spectate bar in the shop's look. LOOK-ONLY.
-- SpectateController is untouched and still owns every behaviour: it finds Main / Status / TargetName / PrevBtn / NextBtn /
-- ExitBtn by name and sets their text; this script only restyles those same objects once (no per-frame work, no new inputs).
-- New look: a white pattern bar with a thick ink outline and a drop, a purple "SPECTATING" title pill on its top edge,
-- the target's name in big navy Fredoka, glossy blue round arrows, and the red-pink X of every other panel.
-- ROLLBACK: SpectateGUI.SpectateSkin.Disabled = true (the next respawn/rejoin shows the old bar; Main is static in StarterGui).
local RS = game:GetService("ReplicatedStorage")
local screen = script.Parent
local main = screen:WaitForChild("Main", 5)
if not main then return end
local okK, K = pcall(function() return require(RS:WaitForChild("SopUI", 5)) end)
if not okK or not K then return end
local status = main:WaitForChild("Status", 5)
local targetLabel = main:WaitForChild("TargetName", 5)
local prevBtn = main:WaitForChild("PrevBtn", 5)
local nextBtn = main:WaitForChild("NextBtn", 5)
local exitBtn = main:WaitForChild("ExitBtn", 5)
if not (status and targetLabel and prevBtn and nextBtn and exitBtn) then return end
if main:FindFirstChild("SkinFace") then return end

local ART, INK, NAVY, WHITE, FONT, hex = K.Art, K.INK, K.NAVY, K.WHITE, K.FONT, K.hex
local frame, corner, stroke, new, img = K.frame, K.corner, K.stroke, K.new, K.img
screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local W, H = 500, 100 -- v237: 92 -> 100 to make room for the film-strip perforations
main.Size = UDim2.fromOffset(W, H)
main.Position = UDim2.new(0.5, 0, 1, -24)
main.BackgroundTransparency = 1
for _, c in ipairs(main:GetChildren()) do if c:IsA("UIStroke") then c.Enabled = false end end

-- drop + white face (inside Main so they follow DeviceLayout's scale and position)
local drop = frame(main, { Name = "SkinDrop", Position = UDim2.fromOffset(0, 7), Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("0A0A19"),
	BackgroundTransparency = 0.45, ZIndex = 1 })
corner(drop, 28)
local face = frame(main, { Name = "SkinFace", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = 2 })
corner(face, 26) stroke(face, 5)
img(face, ART.pattern, { Name = "Pattern", Visible = false, --[[v292: plain outside the Shop]] Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(150, 150), ZIndex = 2 })

local function strokeOf(o)
	for _, c in ipairs(o:GetChildren()) do if c:IsA("UIStroke") then return c end end
	return nil
end

-- title pill on the top edge; the controller's Status label sits on it
local pill = frame(main, { Name = "StatusPill", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, -2), Size = UDim2.fromOffset(330, 42),
	BackgroundColor3 = WHITE, ZIndex = 4 })
corner(pill, 21) stroke(pill, 4)
K.grad(pill, "purple", 90)
K.gloss(pill, 42, 21, 5)
status.AnchorPoint = Vector2.new(0.5, 0.5)
status.Position = UDim2.new(0.5, 0, 0, -3)
status.Size = UDim2.fromOffset(300, 30)
status.BackgroundTransparency = 1
status.Font = FONT
status.TextColor3 = WHITE
status.TextScaled = true
status.ZIndex = 6
local ss = strokeOf(status) or new("UIStroke", {}, status)
ss.Enabled = true ss.Color = INK ss.Thickness = 3 ss.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual ss.LineJoinMode = Enum.LineJoinMode.Round
local sc = status:FindFirstChildOfClass("UITextSizeConstraint") or new("UITextSizeConstraint", {}, status)
sc.MaxTextSize = 22 sc.MinTextSize = 12

-- target name: big navy text on the white bar
targetLabel.AnchorPoint = Vector2.new(0.5, 0.5)
targetLabel.Position = UDim2.new(0.5, 0, 0.5, 8)
targetLabel.Size = UDim2.new(1, -170, 0, 44)
targetLabel.BackgroundTransparency = 1
targetLabel.Font = FONT
targetLabel.TextColor3 = NAVY
targetLabel.TextScaled = true
targetLabel.ZIndex = 6
local ts = strokeOf(targetLabel)
if ts then ts.Enabled = false end
local tc = targetLabel:FindFirstChildOfClass("UITextSizeConstraint") or new("UITextSizeConstraint", {}, targetLabel)
tc.MaxTextSize = 34 tc.MinTextSize = 14

-- arrows: glossy blue round buttons. The face + glyph are children (a UIGradient on the button itself would tint its text too).
-- v237: the glyph is our own arrow icon (SOPIcons ui_arrow_l / ui_arrow_r), no more text triangles.
local okI, Icons = pcall(function() return require(RS:WaitForChild("SOPIcons", 5)) end)
local function ic(n) return (okI and Icons) and Icons.get(n) or "" end
for i, b in ipairs({ prevBtn, nextBtn }) do
	b.AnchorPoint = Vector2.new(i == 1 and 0 or 1, 0.5)
	b.Position = UDim2.new(i == 1 and 0 or 1, i == 1 and 18 or -18, 0.5, 6)
	b.Size = UDim2.fromOffset(56, 56)
	b.BackgroundTransparency = 1
	b.AutoButtonColor = false
	b.Text = ""
	b.ZIndex = 7
	local bs = strokeOf(b)
	if bs then bs.Enabled = false end
	local f = frame(b, { Name = "ArrowFace", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 7 })
	corner(f, 28) stroke(f, 4)
	K.grad(f, "blue", 90)
	K.gloss(f, 56, 28, 8)
	f.Active = false
	local g = img(b, ic(i == 1 and "ui_arrow_l" or "ui_arrow_r"), { Name = "ArrowGlyph", AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, i == 1 and -1 or 1, 0.5, 0), Size = UDim2.fromScale(0.7, 0.7), ZIndex = 9 })
	g.ScaleType = Enum.ScaleType.Fit
	g.Active = false
end

-- v237 signature (GUI-SYSTEM 6.24): FILM STRIP. Ink perforation squares run along the top and bottom edge of the bar, and
-- they roll sideways (one frame) each time the camera switches to another target. Static otherwise (no per-frame work).
local PERF, GAP = 10, 12
local STEP = PERF + GAP
local strips = {}
for row = 1, 2 do
	local strip = frame(face, { Name = row == 1 and "FilmTop" or "FilmBottom", AnchorPoint = Vector2.new(0, row == 1 and 0 or 1),
		Position = UDim2.new(0, -STEP, row == 1 and 0 or 1, row == 1 and 5 or -5), Size = UDim2.new(1, STEP * 2, 0, PERF),
		BackgroundTransparency = 1, ZIndex = 3 })
	strip.Active = false
	for x = 0, math.ceil((W + STEP * 2) / STEP) do
		local p = frame(strip, { Name = "Perf", Position = UDim2.fromOffset(x * STEP + GAP / 2, 0), Size = UDim2.fromOffset(PERF, PERF),
			BackgroundColor3 = INK, ZIndex = 3 })
		p.BackgroundTransparency = 0.15
		p.Active = false
		corner(p, 3)
	end
	strips[row] = strip
end
local TweenService = game:GetService("TweenService")
local rolling = false
local function roll(dir)
	if rolling then return end
	local reduced = game:GetService("Players").LocalPlayer:GetAttribute("ReducedMotion") == true
	if reduced then return end
	rolling = true
	for row, strip in ipairs(strips) do
		local d = (row == 1 and dir or -dir) * STEP
		strip.Position = UDim2.new(0, -STEP, strip.Position.Y.Scale, strip.Position.Y.Offset)
		TweenService:Create(strip, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Position = UDim2.new(0, -STEP + d, strip.Position.Y.Scale, strip.Position.Y.Offset) }):Play()
	end
	task.delay(0.36, function()
		for _, strip in ipairs(strips) do strip.Position = UDim2.new(0, -STEP, strip.Position.Y.Scale, strip.Position.Y.Offset) end
		rolling = false
	end)
end
local lastDir = 1
prevBtn.Activated:Connect(function() lastDir = 1 end)
nextBtn.Activated:Connect(function() lastDir = -1 end)
local lastName = targetLabel.Text
targetLabel:GetPropertyChangedSignal("Text"):Connect(function()
	local t = targetLabel.Text
	if t ~= lastName and main.Visible ~= false then roll(lastDir) end
	lastName = t
end)

-- the shop's red-pink X on the top-right corner
exitBtn.AnchorPoint = Vector2.new(0.5, 0.5)
exitBtn.Position = UDim2.new(1, 0, 0, -6)
exitBtn.Size = UDim2.fromOffset(54, 54)
exitBtn.BackgroundTransparency = 1
exitBtn.Text = ""
exitBtn.ZIndex = 9
local es = strokeOf(exitBtn)
if es then es.Enabled = false end
local xDrop = img(exitBtn, ART.close_x, { Name = "XDrop", Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, 4), ImageColor3 = hex("0A0A19"),
	ImageTransparency = 0.5, ZIndex = 9 })
xDrop.Active = false
local xImg = img(exitBtn, ART.close_x, { Name = "XArt", Size = UDim2.fromScale(1, 1), ZIndex = 10 })
xImg.Active = false
