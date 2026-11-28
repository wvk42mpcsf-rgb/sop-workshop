# v1388 source pack 01

Dated Nov 28, 2026 reference, exported Nov 28. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0001-part-1

Path: `ReplicatedFirst/SOPForceLandscape.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `ae5cbf126090b654c18953a78dad5bade01e51108556487dde08d3d3c230c1cf`.

````lua
-- SOPForceLandscape (LocalScript in ReplicatedFirst), added Nov 10 2026.
-- the owner: "whenever a player joins on phone or iPad and is in portrait, AUTOMATICALLY switch them straight away to landscape".
-- Phones/tablets are held in landscape: LandscapeSensor = both landscape sides, never portrait.
-- StarterGui.ScreenOrientation is LandscapeSensor too, so it already applies at join; this script re-applies it on the
-- PlayerGui at once and puts it back if anything changes it later.
-- SWITCH: ReplicatedStorage.ForceLandscape (BoolValue). true = landscape lock. false = the old free rotation (Sensor).
-- PC and console: nothing happens (no touch screen).
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LANDSCAPE = Enum.ScreenOrientation.LandscapeSensor
local FREE = Enum.ScreenOrientation.Sensor

if not UserInputService.TouchEnabled then return end

local player = Players.LocalPlayer
local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 30)
if not playerGui then return end

local switch = ReplicatedStorage:FindFirstChild("ForceLandscape")

local function wanted()
	if switch and switch:IsA("BoolValue") then return switch.Value end
	return true -- the switch has not arrived yet: StarterGui already says landscape
end

local function apply()
	local target = if wanted() then LANDSCAPE else FREE
	pcall(function()
		if playerGui.ScreenOrientation ~= target then playerGui.ScreenOrientation = target end
	end)
end

apply()

pcall(function()
	playerGui:GetPropertyChangedSignal("ScreenOrientation"):Connect(function()
		if wanted() then apply() end
	end)
end)

local function hookSwitch(s)
	switch = s
	s.Changed:Connect(apply)
	apply()
end

if switch then
	hookSwitch(switch)
else
	task.spawn(function()
		local s = ReplicatedStorage:WaitForChild("ForceLandscape", 60)
		if s then hookSwitch(s) end
	end)
end

player.CharacterAdded:Connect(function()
	if wanted() then apply() end
end)
````

## s0002-part-1

Path: `ReplicatedFirst/SOPLoadingScreen.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `48f810d6e99dc4ccccb39616400207644fabb99db673b9ae7d6510894d87c05b`.

````lua
-- SOPLoadingScreen v842 (Tab, Nov 9 2026 overnight, SOP Test): the loading screen, rebuilt "super good".
-- Owner, Nov 8 11:00 PM: "make the loading screen way better ... focus a lot on the loading screen pls make the loading screen super
-- good". He asked for custom images; tonight has ZERO uploads (one strike from a ban), so this is drawn entirely from UI shapes
-- (Frames, UICorner, UIStroke, UIGradient). A version with custom art needs his upload OK.
--  * removes Roblox's default loading screen straight away (ReplicatedFirst)
--  * a sunny sky (deep blue to pearl haze), a turning sunburst + soft sun glow behind the logo, drifting clouds
--  * pearl-white marble pillars with gold bands and caps, far ones small and hazy, near ones big at the sides; they rise out of
--    the sea when the screen opens, then bob; the centre far pillar carries the glowing gold loot orb
--  * the sea: three animated wave bands (scalloped crests sliding at different speeds) + foam sparkles; the water creeps UP as
--    the game loads (the game's own rule: the water rises)
--  * the logo: SURVIVE ON (white) / PILLARS (gold gradient, navy outline, a light shine that sweeps across it), dropping in
--  * a white pearl card at the bottom: what is loading, the %, a gold progress bar with moving stripes, and a tips line that
--    changes every few seconds
--  * same contract as v295: sized from the REAL screen (re-checked every 0.25 s), real progress (ContentProvider queue +
--    game:IsLoaded) with a creeping floor, MIN 2 s / MAX 12 s, Skip after 5 s, everything pcall'd (it can never block the game),
--    LocalPlayer attributes SOPLoading (true while shown) and SOPLoadingDone (true when gone) for later screens.
-- ROLLBACK: place version v841 has the v295 SOPLoadingScreen source.
-- v8xx (Tab GUI lane, Nov 9 05:30Z): CUSTOM ART layer. Owner approved clean uploads (11:01 PM). Two generated backgrounds
-- (no text/people/symbols), uploaded one at a time and both Approved: dawn pillars 93310844741902, sunset ruins 86199522501892.
-- They sit ABOVE the drawn scene (ZIndex 29, under the logo 30 and the card 40+) and only fade in once ContentProvider has
-- actually loaded them; they crossfade every ~4 s with a slow pan/zoom. If they never load, the drawn UI-only scene below is
-- exactly v842. Logo, card and tips stay TextLabels. ROLLBACK: the previous place version.
do -- LoadingNov12 (Tab GUI-E, Nov 12): while ReplicatedFirst.LoadingNov12 is true, the sibling SOPLoadingScreenNov12 is the loading screen
	local sw = script.Parent:FindFirstChild("LoadingNov12") or script.Parent:WaitForChild("LoadingNov12", 2)
	if sw and sw:IsA("BoolValue") and sw.Value == true then return end
end
local ReplicatedFirst = game:GetService("ReplicatedFirst")
pcall(function() ReplicatedFirst:RemoveDefaultLoadingScreen() end)

local MIN_TIME = 2      -- seconds on screen at least
local MAX_TIME = 12     -- hard cap: always gone by then
local SKIP_AFTER = 5    -- Skip button appears after this
local FADE_TIME = 0.5
local TIP_TIME = 3.2

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local okCP, ContentProvider = pcall(function() return game:GetService("ContentProvider") end)
if not okCP then ContentProvider = nil end

local player = Players.LocalPlayer
if not player then return end
local pg = player:WaitForChild("PlayerGui", 10)
if not pg then return end
for _, v in ipairs(pg:GetChildren()) do if v.Name == "SOPLoadingScreen" then v:Destroy() end end

local FONT = Enum.Font.FredokaOne
local function hex(s) return Color3.fromHex(s) end
local WHITE = Color3.new(1, 1, 1)
local NAVY, SLATE, GOLD, GOLDL, ORANGE = hex("1E2A4A"), hex("5A6785"), hex("F5B73B"), hex("FFD67A"), hex("F08A24")
local gui, conn
local finished, destroyed = false, false
local fadeList = {} -- { obj, prop, base }
local ART_IDS = { "rbxassetid://93310844741902", "rbxassetid://86199522501892" }
local ART_SHOW, ART_XF = 4, 1.2 -- seconds each image holds, crossfade length
local art = { imgs = {}, on = false, a = 0, t = 0, okIds = {}, okN = 0, ready = false }

local TIPS = {
	"The water rises every round. Stay high!",
	"Knock players off their pillars. Only the water can knock you out.",
	"Every player gets a blessing with its own ability.",
	"Grab items as they spawn and use them fast.",
	"Claim your Daily Reward every day for a bigger prize.",
	"Join the group and favorite the game for free rolls every day.",
	"Low Detail Mode in Settings helps on slower devices.",
	"Watch the edges. One good hit sends you flying!",
}

local function setFlag(k, v) pcall(function() player:SetAttribute(k, v) end) end

local function destroyNow()
	if destroyed then return end
	destroyed = true
	finished = true
	if conn then pcall(function() conn:Disconnect() end) conn = nil end
	if gui then pcall(function() gui:Destroy() end) end
	gui = nil
	setFlag("SOPLoading", false)
	setFlag("SOPLoadingDone", true)
end

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function track(o, prop) table.insert(fadeList, { o, prop, o[prop] }) return o end
local function setBase(o, prop, v) o[prop] = v for i = #fadeList, 1, -1 do local f = fadeList[i] if f[1] == o and f[2] == prop then f[3] = v break end end end
local function box(name, color, parent, z, corner, alpha)
	local f = new("Frame", { Name = name, BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z or 1, BackgroundTransparency = alpha or 0 }, parent)
	track(f, "BackgroundTransparency")
	if corner then new("UICorner", { CornerRadius = corner }, f) end
	return f
end
local function label(name, text, color, parent, z)
	local t = new("TextLabel", { Name = name, Text = text, Font = FONT, TextColor3 = color, TextScaled = true,
		BackgroundTransparency = 1, ZIndex = z or 10 }, parent)
	track(t, "TextTransparency")
	return t
end
local function stroke(parent, color, thick, border, alpha)
	local s = new("UIStroke", { Color = color, Thickness = thick or 2, LineJoinMode = Enum.LineJoinMode.Round, Transparency = alpha or 0 }, parent)
	if border then s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border end
	track(s, "Transparency")
	return s
end
local function grad(parent, keys, rot)
	local kp = {}
	for _, k in ipairs(keys) do table.insert(kp, ColorSequenceKeypoint.new(k[1], k[2])) end
	return new("UIGradient", { Color = ColorSequence.new(kp), Rotation = rot or 90 }, parent)
end
local function tgrad(parent, keys, rot)
	local kp = {}
	for _, k in ipairs(keys) do table.insert(kp, NumberSequenceKeypoint.new(k[1], k[2])) end
	return new("UIGradient", { Transparency = NumberSequence.new(kp), Rotation = rot or 0 }, parent)
end
local function round(o, ratio) new("UIAspectRatioConstraint", { AspectRatio = ratio or 1 }, o) end
local HALF = UDim.new(0.5, 0)

-- ===================== build =====================
local P = {}
-- pillars: x (fraction of width), height (u), width (u), depth (0 near .. 1 far), loot orb
local PILLARS = {
	{ 0.30, 1.5, 0.62, 1 }, { 0.40, 2.1, 0.66, 1 }, { 0.50, 1.8, 0.7, 1, true }, { 0.60, 2.3, 0.66, 1 }, { 0.70, 1.6, 0.62, 1 },
	{ 0.075, 4.6, 1.45, 0 }, { 0.205, 3.2, 1.2, 0.35 }, { 0.795, 3.5, 1.2, 0.35 }, { 0.925, 4.9, 1.45, 0 },
}
local CLOUDS = { { 0.12, 0.14, 1.0 }, { 0.36, 0.06, 0.7 }, { 0.68, 0.11, 0.85 }, { 0.9, 0.22, 1.1 } }
local WAVES = { -- colour, alpha, y (u above the waterline), height (u), crests per screen, speed (screens / s)
	{ hex("8FD3FF"), 0.15, -0.18, 0.42, 9, 0.012 },
	{ hex("4FB0F2"), 0.0, 0.12, 0.46, 11, -0.02 },
	{ WHITE, 0.35, 0.45, 0.22, 14, 0.03 },
}

local function pillar(i, s, root)
	local depth = s[4]
	local z = depth >= 1 and 6 or (depth > 0 and 8 or 10)
	local p = box("Pillar" .. i, WHITE, root, z, UDim.new(0.08, 0))
	-- marble cylinder shading: dark rim, bright centre-left, soft right
	local haze = depth * 0.55
	local function hz(c) return c:Lerp(hex("CFE3F7"), haze) end
	grad(p, { { 0, hz(hex("AFC0DA")) }, { 0.22, hz(hex("F4F8FF")) }, { 0.42, hz(WHITE) }, { 0.75, hz(hex("DFE8F5")) }, { 1, hz(hex("A9BBD6")) } }, 0)
	-- fluting
	for k = 1, 3 do
		local fl = box("Flute" .. k, NAVY, p, z + 1, UDim.new(0.5, 0), 0.9 + depth * 0.06)
		fl.AnchorPoint = Vector2.new(0.5, 0)
		fl.Position = UDim2.fromScale(0.25 * k, 0.16)
		fl.Size = UDim2.fromScale(0.05, 0.84)
	end
	-- gold band under the cap
	local band = box("Band", WHITE, p, z + 2, nil, depth * 0.3)
	band.Position = UDim2.fromScale(0, 0.07) band.Size = UDim2.fromScale(1, 0.045)
	grad(band, { { 0, hz(hex("C77812")) }, { 0.35, hz(GOLDL) }, { 0.6, hz(GOLD) }, { 1, hz(hex("B4700E")) } }, 0)
	-- cap: a wider slab with a gold rim
	local cap = box("Cap", WHITE, p, z + 3, UDim.new(0.25, 0))
	cap.AnchorPoint = Vector2.new(0.5, 1)
	cap.Position = UDim2.fromScale(0.5, 0.075) cap.Size = UDim2.new(1.22, 0, 0.075, 0)
	grad(cap, { { 0, hz(hex("BCCBE2")) }, { 0.3, hz(WHITE) }, { 0.7, hz(hex("EEF3FB")) }, { 1, hz(hex("B2C3DD")) } }, 0)
	local capRim = stroke(cap, hz(GOLD), 2, true, depth * 0.4)
	local entry = { frame = p, cap = cap, spec = s, strokes = { capRim }, z = z }
	if s[5] then
		local orb = box("LootOrb", GOLD, root, z + 4, HALF)
		round(orb)
		grad(orb, { { 0, GOLDL }, { 0.5, GOLD }, { 1, ORANGE } }, 45)
		local og = box("OrbGlow", GOLDL, root, z + 3, HALF, 0.7)
		round(og)
		local og2 = box("OrbGlow2", GOLDL, root, z + 3, HALF, 0.85)
		round(og2)
		entry.orb, entry.orbGlow, entry.orbGlow2 = orb, og, og2
	end
	local ripple = box("Ripple" .. i, WHITE, root, 23, HALF, 0.4)
	entry.ripple = ripple
	return entry
end

local function build()
	gui = new("ScreenGui", { Name = "SOPLoadingScreen", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 999999,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, nil)
	local root = box("Root", WHITE, gui, 1)
	root.Size = UDim2.fromScale(1, 1)
	root.Active = true
	grad(root, { { 0, hex("2F7FE0") }, { 0.45, hex("6FB6FA") }, { 0.72, hex("B9DEFF") }, { 1, hex("EEF5FF") } }, 90)
	P.root = root
	-- custom art (hidden until loaded; never blocks)
	pcall(function()
		for i, id in ipairs(ART_IDS) do
			local im = new("ImageLabel", { Name = "Art" .. i, Image = id, BackgroundTransparency = 1, ImageTransparency = 1,
				ScaleType = Enum.ScaleType.Crop, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(1.12, 1.12), ZIndex = 27 }, root)
			art.imgs[i] = im
		end
		local shade = new("Frame", { Name = "ArtShade", BackgroundColor3 = NAVY, BorderSizePixel = 0, BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1), ZIndex = 29 }, root)
		tgrad(shade, { { 0, 0.55 }, { 0.32, 0.88 }, { 0.6, 1 }, { 1, 0.75 } }, 90)
		art.shade = shade
	end)
	if ContentProvider and #art.imgs > 0 then
		task.spawn(function()
			local t0 = os.clock()
			local okP, eP = pcall(function()
				ContentProvider:PreloadAsync(art.imgs, function(id, st)
					if st == Enum.AssetFetchStatus.Success then local d = string.match(tostring(id), "%d+") if d then art.okIds[d] = true end end
				end)
			end)
			for i, id in ipairs(ART_IDS) do if art.okIds[string.match(id, "%d+")] then art.okN = i == art.okN + 1 and i or art.okN end end
			art.ready = true
			print(string.format("[SOPLoad] art preload %s in %.1f s, fetched %d/%d", okP and "ok" or ("err " .. tostring(eP)), os.clock() - t0, art.okN, #ART_IDS))
		end)
	end
	-- sun glow + sunburst behind the logo
	P.sun = {}
	for i, a in ipairs({ 0.9, 0.82, 0.7 }) do
		local d = box("SunGlow" .. i, i == 3 and hex("FFF6DA") or WHITE, root, 2, HALF, a)
		round(d)
		P.sun[i] = d
	end
	local rays = new("Frame", { Name = "Rays", BackgroundTransparency = 1, ZIndex = 2 }, root)
	round(rays)
	for i = 0, 11 do
		local b = box("Beam" .. i, WHITE, rays, 2, UDim.new(0.5, 0), 0)
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Position = UDim2.fromScale(0.5, 0.5)
		b.Size = UDim2.fromScale(1, 0.07)
		b.Rotation = i * 15
		tgrad(b, { { 0, 1 }, { 0.3, 0.86 }, { 0.5, 0.7 }, { 0.7, 0.86 }, { 1, 1 } }, 0)
	end
	P.rays = rays
	-- clouds
	P.clouds = {}
	for i, c in ipairs(CLOUDS) do
		local holder = new("Frame", { Name = "Cloud" .. i, BackgroundTransparency = 1, ZIndex = 3 }, root)
		round(holder, 2.8)
		for j, spec in ipairs({ { 0, 0.42, 1, 0.58 }, { 0.14, 0.08, 0.4, 0.92 }, { 0.42, 0, 0.36, 1 }, { 0.66, 0.24, 0.3, 0.76 } }) do
			local b = box("Puff" .. j, WHITE, holder, 4, HALF, 0.12)
			b.Position = UDim2.fromScale(spec[1], spec[2]) b.Size = UDim2.fromScale(spec[3], spec[4])
		end
		local under = box("Shade", hex("C9DDF5"), holder, 3, HALF, 0.35)
		under.Position = UDim2.fromScale(0.04, 0.62) under.Size = UDim2.fromScale(0.94, 0.42)
		table.insert(P.clouds, { holder = holder, spec = c })
	end
	-- pillars
	P.pillars = {}
	for i, s in ipairs(PILLARS) do P.pillars[i] = pillar(i, s, root) end
	-- sea
	local water = box("Water", WHITE, root, 20)
	grad(water, { { 0, hex("5BBDF6") }, { 0.4, hex("2E8FE3") }, { 1, hex("0F4FB0") } }, 90)
	P.water = water
	P.waves = {}
	for i, wv in ipairs(WAVES) do
		local band = new("Frame", { Name = "Wave" .. i, BackgroundTransparency = 1, ZIndex = 21 + i }, root)
		local n = wv[5] * 2
		for k = 0, n - 1 do
			local c = box("Crest" .. k, wv[1], band, 21 + i, HALF, wv[2])
			c.AnchorPoint = Vector2.new(0.5, 0)
			c.Position = UDim2.fromScale((k + 0.5) / n, 0)
			c.Size = UDim2.fromScale(1.5 / n, 1)
		end
		local fillb = box("Body", wv[1], band, 21 + i, nil, wv[2])
		fillb.Position = UDim2.fromScale(0, 0.5) fillb.Size = UDim2.fromScale(1, 0.5)
		if i == 3 then fillb.Visible = false end
		P.waves[i] = { band = band, spec = wv }
	end
	P.foam = {}
	for i = 1, 14 do
		local f = box("Foam" .. i, WHITE, root, 26, HALF, 0.3)
		round(f)
		f.Rotation = 45
		P.foam[i] = { f = f, x = (i * 0.137) % 1, y = 0.25 + ((i * 0.31) % 0.6), ph = i * 0.9 }
	end
	-- logo: SURVIVE ON / PILLARS
	P.titles = {}
	for i, t in ipairs({ { "SURVIVE ON", WHITE }, { "PILLARS", WHITE } }) do
		local sh = label("TitleShadow" .. i, t[1], NAVY, root, 30)
		setBase(sh, "TextTransparency", 0.55)
		local l = label("Title" .. i, t[1], t[2], root, 31)
		local s = stroke(l, NAVY, 4)
		if i == 2 then grad(l, { { 0, hex("FFE9A8") }, { 0.45, GOLD }, { 1, ORANGE } }, 90) end
		table.insert(P.titles, { label = l, shadow = sh, stroke = s })
	end
	local shine = label("TitleShine", "PILLARS", WHITE, root, 32)
	P.shineG = tgrad(shine, { { 0, 1 }, { 0.44, 1 }, { 0.5, 0.25 }, { 0.56, 1 }, { 1, 1 } }, 20)
	P.shine = shine
	-- the pearl card: status + % + bar + tip
	local card = box("Card", WHITE, root, 40, UDim.new(0.28, 0), 0.04)
	P.cardStroke = stroke(card, hex("DCE2EC"), 2, true)
	local cardSh = box("CardShadow", NAVY, root, 39, UDim.new(0.28, 0), 0.85)
	P.card, P.cardSh = card, cardSh
	P.status = label("Status", "Loading the arena", NAVY, card, 42)
	P.status.TextXAlignment = Enum.TextXAlignment.Left
	P.status.Position = UDim2.fromScale(0.06, 0.1) P.status.Size = UDim2.fromScale(0.6, 0.26)
	P.pct = label("Percent", "0%", hex("D9901A"), card, 42)
	P.pct.TextXAlignment = Enum.TextXAlignment.Right
	P.pct.Position = UDim2.fromScale(0.7, 0.08) P.pct.Size = UDim2.fromScale(0.24, 0.3)
	local bar = box("Bar", hex("E6ECF5"), card, 41, HALF)
	bar.Position = UDim2.fromScale(0.06, 0.44) bar.Size = UDim2.fromScale(0.88, 0.17)
	bar.ClipsDescendants = true
	local fill = box("Fill", WHITE, bar, 42, HALF)
	fill.Size = UDim2.fromScale(0, 1)
	fill.ClipsDescendants = true
	grad(fill, { { 0, GOLDL }, { 0.6, GOLD }, { 1, ORANGE } }, 0)
	local gloss = box("Gloss", WHITE, fill, 43, HALF, 0.6)
	gloss.Position = UDim2.fromScale(0.02, 0.12) gloss.Size = UDim2.fromScale(0.96, 0.3)
	local stripes = new("Frame", { Name = "Stripes", BackgroundTransparency = 1, Size = UDim2.fromScale(2, 1), ZIndex = 44 }, fill)
	for k = 0, 19 do
		local st = box("Stripe" .. k, WHITE, stripes, 44, nil, 0.78)
		st.AnchorPoint = Vector2.new(0.5, 0.5)
		st.Position = UDim2.fromScale((k + 0.5) / 20, 0.5)
		st.Size = UDim2.new(0.018, 0, 1.8, 0)
		st.Rotation = 30
	end
	P.bar, P.fill, P.stripes = bar, fill, stripes
	P.tipIcon = box("TipDot", GOLD, card, 42, HALF)
	round(P.tipIcon)
	P.tipIcon.AnchorPoint = Vector2.new(0, 0.5)
	P.tipIcon.Position = UDim2.fromScale(0.06, 0.8) P.tipIcon.Size = UDim2.fromScale(0.03, 0.14)
	P.tip = label("Tip", "Tip: " .. TIPS[1], SLATE, card, 42)
	P.tip.TextXAlignment = Enum.TextXAlignment.Left
	P.tip.Position = UDim2.fromScale(0.1, 0.69) P.tip.Size = UDim2.fromScale(0.84, 0.22)
	-- Skip (appears after SKIP_AFTER)
	local skip = new("TextButton", { Name = "Skip", Text = "SKIP", Font = FONT, TextScaled = true, TextColor3 = NAVY,
		BackgroundColor3 = WHITE, BorderSizePixel = 0, AutoButtonColor = true, Visible = false, ZIndex = 45 }, root)
	track(skip, "BackgroundTransparency") track(skip, "TextTransparency")
	new("UICorner", { CornerRadius = HALF }, skip)
	P.skipStroke = stroke(skip, hex("DCE2EC"), 2, true)
	new("UIPadding", { PaddingTop = UDim.new(0.22, 0), PaddingBottom = UDim.new(0.22, 0) }, skip)
	P.skip = skip
	gui.Parent = pg
end

-- ===================== layout (all Scale, recomputed from the real screen size) =====================
local VP = Vector2.new(1280, 720)
local function okSize(v) return typeof(v) == "Vector2" and v.X > 50 and v.Y > 50 end
local function vpNow()
	local a
	pcall(function() a = gui and gui.AbsoluteSize end)
	if okSize(a) then return a end
	local v
	pcall(function() local cam = workspace.CurrentCamera v = cam and cam.ViewportSize end)
	if okSize(v) then return v end
	return VP
end
local WATER_Y = 0.74
local function S(x, y, w, h) return UDim2.fromScale(x / VP.X, y / VP.Y), UDim2.fromScale(w / VP.X, h / VP.Y) end
local function place(o, x, y, w, h, ax, ay)
	o.AnchorPoint = Vector2.new(ax or 0, ay or 0)
	o.Position, o.Size = S(x, y, w, h)
end
-- Roblox caps scaled text at 100 px: big text is laid out at <= 100 px and grown with a UIScale (outline divided back)
local function placeText(o, st, x, y, w, h, ax, ay, strokePx)
	local k = math.max(1, h * 0.92 / 100)
	local sc = o:FindFirstChildOfClass("UIScale") or new("UIScale", { Name = "UIScale" }, o)
	sc.Scale = k
	o.AnchorPoint = Vector2.new(ax or 0, ay or 0)
	o.Position, o.Size = S(x, y, w / k, h / k)
	if st then st.Thickness = math.max(1.5, strokePx) / k end
	return k
end
local L = {}
local function layout()
	VP = vpNow()
	local W, H = VP.X, VP.Y
	local u = math.min(W / 16, H / 9)
	local wy = H * WATER_Y
	L.u, L.wy, L.W, L.H = u, wy, W, H
	-- sun + rays behind the logo
	local sx, sy = W / 2, H * 0.3
	for i, d in ipairs(P.sun) do local r = u * ({ 5.2, 3.6, 2.2 })[i] place(d, sx, sy, r * 2, r * 2, 0.5, 0.5) end
	place(P.rays, sx, sy, u * 13, u * 13, 0.5, 0.5)
	for _, c in ipairs(P.clouds) do place(c.holder, W * c.spec[1], H * c.spec[2], u * 2.8 * c.spec[3], u * 1.0 * c.spec[3], 0.5, 0.5) end
	L.pillars = {}
	for i, b in ipairs(P.pillars) do
		local s = b.spec
		local h, w = u * s[2], u * s[3]
		local base = wy + u * (0.5 - s[4] * 0.35)
		place(b.frame, W * s[1], base, w, h, 0.5, 1)
		L.pillars[i] = { x = W * s[1], y = base, h = h, w = w }
		place(b.ripple, W * s[1], wy + u * (0.08 - s[4] * 0.1), w * 1.5, math.max(4, u * (0.16 - s[4] * 0.06)), 0.5, 0.5)
		if b.orb then
			local r = u * 0.42
			place(b.orb, W * s[1], base - h - u * 0.55, r, r, 0.5, 0.5)
			place(b.orbGlow, W * s[1], base - h - u * 0.55, r * 2, r * 2, 0.5, 0.5)
			place(b.orbGlow2, W * s[1], base - h - u * 0.55, r * 3.2, r * 3.2, 0.5, 0.5)
		end
	end
	place(P.water, 0, wy, W, H - wy + u)
	for i, wv in ipairs(P.waves) do
		local sp = wv.spec
		place(wv.band, 0, wy - u * 0.25 + u * sp[3], W * 2, u * sp[4])
	end
	for _, f in ipairs(P.foam) do local s2 = math.max(4, u * 0.1) place(f.f, W * f.x, wy + (H - wy) * f.y, s2, s2, 0.5, 0.5) end
	-- logo
	local t1y, t2y = H * 0.2, H * 0.2 + u * 1.75
	local TT = { { t1y, u * 9.5, u * 1.05, 0.07 }, { t2y, u * 12.5, u * 2.45, 0.12 } }
	for i, t in ipairs(P.titles) do
		local d = TT[i]
		local sh = u * 0.09
		placeText(t.label, t.stroke, W / 2, d[1], d[2], d[3], 0.5, 0.5, math.max(2, u * d[4]))
		placeText(t.shadow, nil, W / 2 + sh * 0.4, d[1] + sh * 1.3, d[2], d[3], 0.5, 0.5)
	end
	placeText(P.shine, nil, W / 2, t2y, u * 12.5, u * 2.45, 0.5, 0.5)
	L.t1y, L.t2y = t1y, t2y
	-- card at the bottom (over the sea)
	local cw = math.min(W * 0.62, u * 10.5)
	local ch = math.max(96, u * 1.85)
	local cy = H - math.max(u * 0.35, H * 0.04) - ch
	place(P.card, W / 2, cy, cw, ch, 0.5, 0)
	place(P.cardSh, W / 2, cy + math.max(4, u * 0.1), cw, ch, 0.5, 0)
	for _, t in ipairs({ P.status, P.pct, P.tip }) do
		local c = t:FindFirstChildOfClass("UITextSizeConstraint") or new("UITextSizeConstraint", {}, t)
		c.MaxTextSize = math.floor(t == P.pct and ch * 0.3 or (t == P.tip and ch * 0.18 or ch * 0.22))
		c.MinTextSize = 8
	end
	-- Skip: top-right (the card owns the bottom), clear of a phone's notch
	local sw, sh2 = u * 1.9, math.max(30, u * 0.66)
	place(P.skip, W - math.max(u * 0.45, W * 0.05), math.max(u * 0.4, H * 0.06), sw, sh2, 1, 0)
end

-- ===================== run =====================
local elapsed, shown, peak = 0, 0, 0
local fading, fadeT = false, 0
local sizeCheck = 0
local tipI, tipT = 1, 0
local function finish()
	if finished then return end
	finished = true
	print(string.format("[SOPLoad] finish at %.1f s, art %s", elapsed, art.on and "shown" or "not loaded (drawn fallback)"))
	fading = true
	fadeT = 0
	setFlag("SOPLoading", false)
	pcall(function() P.skip.Active = false end)
end

local function readProgress()
	local q = 0
	if ContentProvider then
		local ok, v = pcall(function() return ContentProvider.RequestQueueSize end)
		if ok and type(v) == "number" then q = v end
	end
	if q > peak then peak = q end
	local okL, loaded = pcall(function() return game:IsLoaded() end)
	loaded = okL and loaded == true
	local queuePart = peak > 0 and (1 - q / peak) or 1
	local real = (loaded and 0.5 or 0) + 0.5 * queuePart
	if not loaded then real = math.min(real, 0.85) end
	local ready = loaded and (q <= 0 or elapsed >= 6)
	return real, ready
end

local function ease(a) a = math.clamp(a, 0, 1) return 1 - (1 - a) * (1 - a) * (1 - a) end
local function back(a) a = math.clamp(a, 0, 1) local c1 = 1.70158 local c3 = c1 + 1 return 1 + c3 * (a - 1) ^ 3 + c1 * (a - 1) ^ 2 end
local STATUS = { { 0, "Loading the arena" }, { 0.35, "Raising the pillars" }, { 0.65, "Filling the sea" }, { 0.9, "Almost there" } }
local function step(dt)
	dt = math.clamp(tonumber(dt) or 1 / 60, 0, 0.25)
	elapsed += dt
	if fading then
		fadeT += dt
		local a = math.clamp(fadeT / FADE_TIME, 0, 1)
		pcall(function()
			for _, im in ipairs(art.imgs) do im.ImageTransparency = math.max(im.ImageTransparency, a) end
			if art.shade then art.shade.BackgroundTransparency = 1 end
		end)
		for _, f in ipairs(fadeList) do
			pcall(function() f[1][f[2]] = f[3] + (1 - f[3]) * a end)
		end
		if a >= 1 then destroyNow() end
		return
	end
	sizeCheck += dt
	if sizeCheck >= 0.25 then
		sizeCheck = 0
		local v = vpNow()
		if math.abs(v.X - VP.X) > 1 or math.abs(v.Y - VP.Y) > 1 then layout() end
	end
	local real, ready = readProgress()
	local floor = 0.9 * (1 - math.exp(-elapsed / 3.5))
	local target = math.min(math.max(real, floor), 0.97)
	local rate = 3
	if ready and elapsed >= MIN_TIME then target, rate = 1, 7 end
	local nxt = shown + (target - shown) * math.min(1, dt * rate)
	if nxt > shown then shown = nxt end
	if ready and elapsed >= MIN_TIME and shown >= 0.995 then shown = 1 end
	local u, W, H = L.u or 40, VP.X, VP.Y
	-- card
	P.fill.Size = UDim2.fromScale(math.max(shown, 0.035), 1)
	P.fill.Visible = shown > 0.005
	P.stripes.Position = UDim2.fromScale(-((elapsed * 0.8) % 1) * 0.1, 0)
	P.pct.Text = tostring(math.floor(shown * 100 + 0.0001)) .. "%"
	local st = STATUS[1][2]
	for _, s in ipairs(STATUS) do if shown >= s[1] then st = s[2] end end
	P.status.Text = st .. string.rep(".", math.floor(elapsed / 0.4) % 4)
	-- tips: fade out, swap, fade in
	tipT += dt
	if tipT >= TIP_TIME then tipT = 0 tipI = tipI % #TIPS + 1 P.tip.Text = "Tip: " .. TIPS[tipI] end
	local ta = 0
	if tipT < 0.25 then ta = 1 - tipT / 0.25 elseif tipT > TIP_TIME - 0.25 then ta = (tipT - (TIP_TIME - 0.25)) / 0.25 end
	P.tip.TextTransparency = math.clamp(ta, 0, 1)
	-- the water creeps up as the game loads
	local wy = L.wy - u * 0.45 * shown
	P.water.Position = UDim2.fromScale(0, wy / H)
	for i, wv in ipairs(P.waves) do
		local sp = wv.spec
		local x = -((elapsed * math.abs(sp[6])) % 0.5) * 2
		if sp[6] < 0 then x = -1 - x end
		local bob = math.sin(elapsed * (1.2 + i * 0.3) + i) * u * 0.05
		wv.band.Position = UDim2.fromScale(x / 2 * 2, (wy - u * 0.25 + u * sp[3] + bob) / H)
	end
	for i, f in ipairs(P.foam) do
		local tw = (math.sin(elapsed * 2.4 + f.ph) + 1) / 2
		f.f.BackgroundTransparency = 0.25 + 0.7 * (1 - tw)
		f.f.Position = UDim2.fromScale(f.x, (wy + (H - wy) * f.y) / H)
	end
	-- pillars rise out of the sea, then bob; the loot orb floats + glows
	for i, b in ipairs(P.pillars) do
		local d = L.pillars and L.pillars[i]
		if d then
			local rise = (1 - ease((elapsed - 0.05 * i) / 0.9)) * d.h * 1.1
			local bob = math.sin(elapsed * 1.3 + i * 1.3) * u * 0.05
			local y = d.y + rise + bob
			b.frame.Position = UDim2.fromScale(d.x / W, y / H)
			b.ripple.Position = UDim2.fromScale(d.x / W, (wy + u * (0.08 - b.spec[4] * 0.1)) / H)
			if b.orb then
				local oy = y - d.h - u * 0.55 + math.sin(elapsed * 2.2) * u * 0.1
				local g = 0.6 + 0.15 * math.sin(elapsed * 3)
				b.orb.Position = UDim2.fromScale(d.x / W, oy / H)
				b.orbGlow.Position = b.orb.Position b.orbGlow2.Position = b.orb.Position
				b.orbGlow.BackgroundTransparency = g b.orbGlow2.BackgroundTransparency = 0.25 + g * 0.9
			end
		end
	end
	-- sunburst turns, sun breathes
	P.rays.Rotation = (elapsed * 6) % 360
	-- logo drops in (Back ease), then bobs; the shine sweeps every 2.6 s
	local drop = (1 - back((elapsed - 0.15) / 0.7)) * -u * 3
	local lb = math.sin(elapsed * 1.8) * u * 0.05
	for i, t in ipairs(P.titles) do
		local y = (i == 1 and L.t1y or L.t2y)
		if y then
			local dd = i == 1 and drop * 1.2 or drop
			t.label.Position = UDim2.fromScale(0.5, (y + lb + dd) / H)
			t.shadow.Position = UDim2.new(t.shadow.Position.X.Scale, 0, (y + lb + dd + u * 0.117) / H, 0)
		end
	end
	P.shine.Position = UDim2.fromScale(0.5, (L.t2y + lb + drop) / H)
	local sp = (elapsed % 2.6) / 1.1
	P.shineG.Offset = Vector2.new(-1.2 + 2.4 * math.clamp(sp, 0, 1), 0)
	for _, c in ipairs(P.clouds) do
		local x = (c.spec[1] + elapsed * 0.006 * c.spec[3]) % 1.25 - 0.08
		c.holder.Position = UDim2.new(x, 0, c.holder.Position.Y.Scale, 0)
	end
	-- custom art: fade in once PreloadAsync has fetched it, then crossfade + slow pan
	pcall(function()
		local n = #art.imgs
		if n == 0 then return end
		if not art.on and art.ready and art.okN > 0 then
			-- PreloadAsync said the bytes are here (ImageLabel.IsLoaded stays false while ImageTransparency is 1, so it is not used)
			art.on = true
			if art.okN < n then art.n = art.okN end
			print(string.format("[SOPLoad] art on at %.1f s (%d image%s)", elapsed, art.okN, art.okN == 1 and "" or "s"))
		end
		if not art.on then return end
		local cnt = art.n or n
		art.a = math.min(1, art.a + dt / 0.6)
		art.t += dt
		local per = ART_SHOW + ART_XF
		local cyc = art.t / per
		local cur = math.floor(cyc) % cnt + 1
		local nx = cur % cnt + 1
		local ph = (art.t % per)
		local xf = cnt > 1 and math.clamp((ph - ART_SHOW) / ART_XF, 0, 1) or 0
		for i, im in ipairs(art.imgs) do
			-- the current image is opaque underneath; the next one fades in ON TOP of it, so the drawn scene never shows through
			local vis, z = 0, 27
			if i == cur then vis = 1 elseif i == nx and i <= cnt then vis, z = xf, 28 end
			im.ZIndex = z
			im.ImageTransparency = 1 - vis * art.a
			local k = (art.t + (i - 1) * 2.7) * 0.12
			local zm = 1.12 + 0.04 * math.sin(k)
			im.Size = UDim2.fromScale(zm, zm)
			im.Position = UDim2.fromScale(0.5 + 0.03 * math.sin(k * 0.9 + i), 0.5 + 0.015 * math.cos(k * 0.7 + i))
		end
		if art.shade then art.shade.BackgroundTransparency = 1 - art.a end
	end)
	if elapsed >= SKIP_AFTER and not P.skip.Visible then P.skip.Visible = true end
	-- custom art gets its moment: while it is still loading (cold cache) hold up to 8 s, once it is up show it >= 3 s, never past 9.5 s
	local artHold = false
	if #art.imgs > 0 and elapsed < 9.5 then
		if art.on then artHold = (art.t < 3) elseif not art.ready then artHold = elapsed < 8 end
	end
	if (ready and elapsed >= MIN_TIME and shown >= 1 and not artHold) or elapsed >= MAX_TIME then finish() end
end

local okBuild, err = pcall(function()
	setFlag("SOPLoading", true)
	build()
	layout()
	P.skip.Activated:Connect(function() if elapsed >= SKIP_AFTER then finish() end end)
	conn = RunService.Heartbeat:Connect(function(dt)
		if destroyed then return end
		local ok = pcall(step, dt)
		if not ok then
			if fading then destroyNow() else finish() end
		end
	end)
end)
if not okBuild then
	warn("[SOPLoadingScreen] " .. tostring(err))
	destroyNow()
	return
end
-- failsafe outside the frame loop: whatever happens, it is gone shortly after the cap
task.delay(MAX_TIME + FADE_TIME + 1.5, destroyNow)
````

## s0003-part-1

Path: `ReplicatedFirst/SOPLoadingScreenNov12.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `a59db264cc478dc5e613be8d6a8d962f33e4f5473935613ac56bdd5b47cca48e`.

````lua
--!optimize 0
-- Stormbreak: early on-device join UI. The screen is never a global asset download gate.
local RF = script.Parent
local switch = RF:FindFirstChild("LoadingNov12") or RF:WaitForChild("LoadingNov12", 2)
if not (switch and switch:IsA("BoolValue") and switch.Value) then return end
local player = game:GetService("Players").LocalPlayer
if not player then return end
local pg = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 10)
if not pg then return end
local run, RS = game:GetService("RunService"), game:GetService("ReplicatedStorage")
local touch = game:GetService("UserInputService").TouchEnabled
local BLACK = Color3.fromRGB(0, 0, 0)
local FULL = UDim2.fromScale(1, 1)
local CAP, PORTRAIT_ESCAPE, INTRO, MIN_ART, FAST_TAP, EXIT = 12.65, 1.5, 1.15, 3.40, 3.40, .64
-- Left-to-right wave reveals PILLARS, then a full 2.25-second readable hold before exit.
local PRIORITY = Enum.RenderPriority.Camera.Value
local PRE, SHOW = "SOPJoinRestoreCam", "SOPJoinCurtain"
local finished, roots, held = false, {}, {}
local start, nextChat = os.clock(), 0
local wantWide, startFrames, nativeCut = false, 0, false
local layers, matte, shade, stamp, word, tide, veil, glow, tap, markParts
local reduced, painted, artOpen, age, artSkipped = false, false, false, 0, false
local layoutChanged, viewport, stableFor, baseTide, driftW, driftH, artworkUsable, preparing
local slideAt, phase, exitAge, exitSpeed, slideCamera, lastCam, lastSubject, lastViewport = false, "stay", 0, 0, false, nil, nil, nil
local frames, startValid, addedCamera, exitLocked, lastGuiSize = 0, nil, nil, nil, nil
local frameSignal, sizeSignal, hasBinds
local topInk,letterClip,letterInk,titleCanvas,waveCanvas,foamCanvas
local canvasW,canvasH,lockedScale,wordW,wordH,foamParts,lastFoamTick=nil,nil,nil,nil,nil,{},-1
local revealParts,lastReveal={},-1
local function make(class, name, parent)
 local el = Instance.new(class)
 el.Name = name
 if parent then el.Parent = parent end
 return el
end
local function motionDisabled()
 return player:GetAttribute("ReducedMotion") == true or player:GetAttribute("DisableVisualEffects") == true or player:GetAttribute("LowDetailMode") == true
end
local function orientationAllowed()
 local f = RS:FindFirstChild("ForceLandscape")
 return not (f and f:IsA("BoolValue") and not f.Value)
end
pcall(function()
 if touch and orientationAllowed() then pg.ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor; wantWide = true end
end)
local function flag(name,value) pcall(function() player:SetAttribute(name,value) end) end
local function holdChat()
 pcall(function()
  local svc=game:GetService("TextChatService")
  for _, name in ipairs({"ChatWindowConfiguration","ChatInputBarConfiguration"}) do
   local conf=svc:FindFirstChildOfClass(name)
   if conf and not held[name] and conf.Enabled then held[name]=conf;conf.Enabled=false end
  end
 end)
end
local function undoCamera()
 local a=addedCamera; addedCamera=nil
 if not a then return end
 pcall(function()
  if a.cam.CameraType == Enum.CameraType.Custom and a.cam.CameraSubject == a.subject and a.cam.CFrame == a.written then a.cam.CFrame=a.base end
 end)
end
local function finish()
 if finished then return end
 finished=true
 undoCamera()
 if hasBinds then pcall(function() run:UnbindFromRenderStep(PRE);run:UnbindFromRenderStep(SHOW) end) end
 if frameSignal then pcall(function() frameSignal:Disconnect() end) end
 if sizeSignal then pcall(function() sizeSignal:Disconnect() end) end
 if word and not word.Parent then pcall(function() word:Destroy() end) end
 if tide and not tide.Parent then pcall(function() tide:Destroy() end) end
 for i=#roots,1,-1 do pcall(function() roots[i]:Destroy() end) end
 for _,cn in pairs(held) do pcall(function() if cn.Parent then cn.Enabled=true end end) end
 flag("SOPLoading",false); flag("SOPLoadingDone",true)
end
local function screen(name,order)
 local s=make("ScreenGui",name,nil)
 table.insert(roots,s)
 s.DisplayOrder=order; s.ResetOnSpawn=false; s.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
 s.IgnoreGuiInset=true; s.ScreenInsets=Enum.ScreenInsets.None; s.ClipToDeviceSafeArea=false
 s.SafeAreaCompatibility=Enum.SafeAreaCompatibility.None
 return s
end
local function frame(name,parent,size,pos,gray)
 local f=make("Frame",name,nil)
 f.Size=size;f.Position=pos;f.BorderSizePixel=0
 f.BackgroundColor3=gray or BLACK; f.BackgroundTransparency=gray and 0 or 1
 if parent then f.Parent=parent end
 return f
end
local solid=function(name,parent,sz,pos,clr) return frame(name,parent,UDim2.fromScale(sz[1],sz[2]),UDim2.fromScale(pos[1],pos[2]),clr) end
local function layer(name,order)
 local s=screen(name,order)
 return s,frame(name.."Mount",s,FULL,UDim2.fromScale(0,0),nil)
end
local function artData()
 return {115,43,{{16,51,77},{26,145,176},{107,233,225},{222,139,48},{255,214,116}}, {
  {92,1,8,17,1,1},{21,21,6,22,1,1},{101,20,10,13,1,1},{29,36,32,4,1,1},{13,2,7,17,1,1},{2,22,5,20,1,1},{81,30,14,7,1,1},{47,22,5,20,1,1},{31,22,5,20,1,1},{82,21,13,6,1,1},{63,33,15,5,1,1},{70,0,4,18,1,1},
  {38,8,12,6,1,1},{38,1,12,6,1,1},{80,6,7,10,1,1},{99,35,11,6,1,1},{67,23,8,8,1,1},{32,1,4,14,1,1},{23,1,4,14,1,1},{12,22,4,14,1,1},{56,8,5,11,1,1},{24,13,10,5,1,1},{1,31,13,6,1,1},{74,38,12,3,1,1},
  {106,29,7,10,1,1},{91,23,6,11,1,1},{68,1,14,3,1,1},{53,2,5,6,1,1},{60,3,5,6,1,1},{85,2,5,6,1,1},{81,27,6,12,1,1},{2,22,14,5,1,1},{92,12,12,6,1,1},{11,2,17,4,1,1},{10,13,11,6,1,1},{91,37,6,4,1,1},
  {37,11,5,7,1,1},{61,37,5,5,1,1},{58,19,7,3,1,1},{92,1,10,10,1,1},{29,36,15,6,1,1},{46,1,4,17,1,1},{65,27,6,11,1,1},{18,37,10,5,1,1},{100,22,13,6,1,1},{72,27,5,11,1,1},{20,21,9,6,1,1},{45,36,13,6,1,1},
  {86,1,20,2,1,1},{67,13,8,4,1,1},{78,1,4,8,1,1},{62,1,5,4,1,1},{10,5,10,5,1,1},{55,8,7,7,1,1},{55,34,6,6,1,1},{12,23,5,11,1,1},{13,10,9,7,1,1},{46,27,6,15,1,1},{46,2,5,9,1,1},{32,1,5,9,1,1},
  {69,0,7,6,1,1},{31,7,4,10,1,1},{75,34,4,8,1,1},{0,37,7,4,1,1},{52,1,5,4,1,1},{63,17,2,7,1,1},{55,22,4,2,1,1},{39,35,13,5,1,1},{68,22,7,9,1,1},{106,30,8,7,1,1},{69,7,5,11,1,1},{79,6,9,6,1,1},
  {31,22,6,7,1,1},{63,31,4,10,1,1},{38,1,5,14,1,1},{92,1,12,5,1,1},{59,6,4,7,1,1},{2,30,16,1,1,1},{60,17,2,7,1,1},{99,25,12,4,1,1},{23,1,5,9,1,1},{98,37,14,3,1,1},{91,25,7,5,1,1},{11,9,10,3,1,1},
  {55,17,1,7,1,1},{101,20,12,8,1,1},{21,21,7,10,1,1},{20,34,7,9,1,1},{30,32,6,10,1,1},{100,22,14,4,1,1},{81,21,14,4,1,1},{70,0,5,10,1,1},{81,6,4,11,1,1},{20,23,10,4,1,1},{12,26,6,5,1,1},{90,35,6,4,1,1},
  {46,23,7,2,1,1},{46,16,6,2,1,1},{100,22,11,10,1,1},{82,21,6,16,1,1},{2,22,6,15,1,1},{62,34,17,4,1,1},{67,24,9,7,1,1},{91,13,13,3,1,1},{9,16,12,3,1,1},{84,5,5,5,1,1},{54,8,10,2,1,1},{45,36,15,5,1,1},
  {11,2,11,5,1,1},{19,37,9,6,1,1},{92,1,13,4,1,1},{72,31,6,7,1,1},{45,8,5,8,1,1},{68,13,7,5,1,1},{100,23,15,2,1,1},{13,12,14,2,1,1},{77,1,5,5,1,1},{83,6,2,12,1,1},{75,38,6,4,1,1},{19,23,11,2,1,1},
  {86,1,5,4,1,1},{61,2,5,4,1,1},{91,39,7,2,1,1},{41,33,1,9,1,1},{22,1,1,1,1,1},{51,1,1,1,1,1},{105,3,1,1,1,1},{82,5,1,1,1,1},{87,12,1,1,1,1},{50,15,1,1,1,1},{61,15,1,1,1,1},{56,19,1,1,1,1},
  {46,22,1,1,1,1},{59,22,1,1,1,1},{66,26,1,1,1,1},{28,27,1,1,1,1},{64,30,1,1,1,1},{56,33,1,1,1,1},{45,34,1,1,1,1},{1,41,1,1,1,1},{31,22,4,18,2,2},{82,21,4,17,2,2},{22,21,3,20,2,2},{63,33,15,4,2,2},
  {2,22,4,15,2,2},{101,20,12,5,2,2},{47,22,3,18,2,2},{45,36,13,4,2,2},{100,35,10,4,2,2},{12,23,4,10,2,2},{82,21,13,4,2,2},{81,31,12,4,2,2},{30,36,12,4,2,2},{102,28,8,4,2,2},{72,23,3,14,2,2},{2,22,13,4,2,2},
  {2,30,12,4,2,2},{92,23,4,8,2,2},{65,27,4,10,2,2},{68,22,6,5,2,2},{109,30,4,6,2,2},{19,37,8,4,2,2},{91,34,4,5,2,2},{21,21,7,4,2,2},{100,22,3,8,2,2},{74,36,5,4,2,2},{1,34,4,6,2,2},{21,27,5,7,2,2},
  {47,22,4,12,2,2},{62,34,3,6,2,2},{56,34,3,5,2,2},{81,30,4,9,2,2},{46,29,4,11,2,2},{12,23,5,7,2,2},{72,27,4,10,2,2},{31,22,5,6,2,2},{67,24,3,6,2,2},{40,35,3,4,2,2},{82,21,5,9,2,2},{90,30,3,8,2,2},
  {63,31,3,7,2,2},{2,22,5,12,2,2},{20,35,5,6,2,2},{109,29,3,8,2,2},{92,24,5,4,2,2},{91,28,4,4,2,2},{72,30,5,7,2,2},{30,33,5,7,2,2},{99,36,11,3,2,2},{71,23,4,7,2,2},{18,38,9,3,2,2},{99,26,4,3,2,2},
  {22,21,4,13,2,2},{89,31,4,6,2,2},{20,23,8,2,2,2},{91,37,5,2,2,2},{0,38,5,2,2,2},{61,38,4,2,2,2},{56,34,4,2,2,2},{40,35,4,2,2,2},{46,22,6,1,2,2},{113,22,1,1,2,2},{28,23,1,1,2,2},{81,23,1,1,2,2},
  {19,24,1,1,2,2},{103,25,1,1,2,2},{66,26,1,1,2,2},{64,30,1,1,2,2},{108,32,1,1,2,2},{21,34,1,1,2,2},{44,35,1,1,2,2},{96,38,1,1,2,2},{29,39,1,1,2,2},{101,20,12,2,3,3},{2,22,13,1,3,3},{21,21,7,2,3,3},
  {46,22,6,1,3,3},{68,22,6,1,3,3},{82,21,13,2,3,3},{100,22,14,1,3,3},{20,23,9,1,3,3},{68,23,7,1,3,3},{81,23,15,1,3,3},{19,24,9,1,3,3},{82,24,15,1,3,3},{100,23,13,2,3,3},{2,23,15,3,3,3},{67,24,8,2,3,3},
  {100,25,4,1,3,3},{22,25,3,2,3,3},{66,26,9,1,3,3},{31,22,5,6,3,3},{92,25,5,3,3,3},{99,26,4,2,3,3},{47,23,4,6,3,3},{99,28,11,1,3,3},{2,26,5,4,3,3},{12,26,5,4,3,3},{65,27,5,3,3,3},{71,27,5,3,3,3},
  {82,25,5,5,3,3},{91,28,5,2,3,3},{100,29,12,1,3,3},{2,30,14,1,3,3},{64,30,5,1,3,3},{72,30,5,1,3,3},{81,30,5,1,3,3},{90,30,6,1,3,3},{21,27,4,5,3,3},{81,31,8,1,3,3},{102,30,5,2,3,3},{2,31,6,2,3,3},
  {31,28,4,5,3,3},{46,29,5,4,3,3},{63,31,6,2,3,3},{30,33,1,2,3,3},{19,37,8,1,3,3},{92,2,5,14,4,2},{70,0,3,17,4,2},{24,1,3,16,4,2},{38,1,3,15,4,2},{55,8,6,7,4,2},{32,1,3,13,4,2},{12,2,9,4,4,2},
  {38,1,11,4,4,2},{11,13,8,4,4,2},{79,2,3,10,4,2},{13,7,6,5,4,2},{93,1,11,3,4,2},{81,9,4,7,4,2},{92,12,11,4,4,2},{45,8,3,8,4,2},{53,2,4,6,4,2},{86,1,3,7,4,2},{58,19,7,3,4,2},{92,6,9,5,4,2},
  {60,3,4,5,4,2},{67,13,7,4,4,2},{24,14,8,3,4,2},{18,9,3,7,4,2},{47,2,3,7,4,2},{55,17,7,2,4,2},{85,3,2,9,4,2},{38,9,10,3,4,2},{69,0,6,4,4,2},{11,3,3,7,4,2},{78,1,3,8,4,2},{32,1,4,9,4,2},
  {23,6,4,9,4,2},{62,1,3,4,4,2},{59,6,3,7,4,2},{70,0,4,10,4,2},{31,10,3,5,4,2},{63,17,2,6,4,2},{69,8,4,9,4,2},{52,1,4,2,4,2},{38,1,4,11,4,2},{56,8,4,8,4,2},{54,8,9,2,4,2},{43,8,6,3,4,2},
  {68,1,8,2,4,2},{86,1,4,4,4,2},{77,1,4,4,4,2},{45,12,4,4,4,2},{37,12,4,4,4,2},{84,6,2,7,4,2},{55,17,1,6,4,2},{80,9,5,6,4,2},{10,14,9,3,4,2},{23,1,4,3,4,2},{10,6,4,3,4,2},{55,22,4,1,4,2},
  {55,6,3,9,4,2},{92,13,12,2,4,2},{93,1,6,4,4,2},{44,8,4,6,4,2},{11,3,11,2,4,2},{92,6,10,2,4,2},{67,13,8,2,4,2},{45,14,5,2,4,2},{32,1,5,2,4,2},{83,8,5,1,4,2},{65,1,1,1,4,2},{76,1,1,1,4,2},
  {90,1,1,1,4,2},{104,1,1,1,4,2},{61,2,1,1,4,2},{68,3,1,1,4,2},{46,7,1,1,4,2},{97,11,1,1,4,2},{21,12,1,1,4,2},{27,13,1,1,4,2},{30,13,1,1,4,2},{50,15,1,1,4,2},{9,16,1,1,4,2},{60,22,1,1,4,2},
  {38,1,11,4,5,3},{32,1,4,9,5,3},{12,2,9,4,5,3},{92,2,5,7,5,3},{24,1,3,10,5,3},{78,2,4,7,5,3},{93,1,11,3,5,3},{70,0,3,8,5,3},{54,2,3,8,5,3},{11,7,8,3,5,3},{86,1,3,7,5,3},{60,3,4,5,5,3},
  {38,1,3,10,5,3},{47,2,3,7,5,3},{55,17,7,2,5,3},{92,6,9,3,5,3},{69,0,6,4,5,3},{53,1,3,7,5,3},{85,3,3,6,5,3},{62,1,3,4,5,3},{77,1,4,4,5,3},{67,13,7,1,5,3},{58,19,7,1,5,3},{92,2,3,9,5,3},
  {11,3,3,7,5,3},{59,6,4,3,5,3},{69,8,3,2,5,3},{23,6,4,5,5,3},{38,1,4,8,5,3},{68,1,8,2,5,3},{86,1,4,4,5,3},{43,8,7,1,5,3},{63,17,2,3,5,3},{79,9,4,1,5,3},{84,6,4,3,5,3},{54,6,4,3,5,3},
  {23,1,4,3,5,3},{10,6,4,3,5,3},{55,17,1,5,5,3},{93,1,6,4,5,3},{11,3,11,2,5,3},{92,6,10,2,5,3},{13,2,1,10,5,3},{11,9,10,1,5,3},{32,1,5,2,5,3},{52,1,4,2,5,3},{65,1,1,1,5,3},{76,1,1,1,5,3},
  {90,1,1,1,5,3},{104,1,1,1,5,3},{61,2,1,1,5,3},{68,3,1,1,5,3},{46,7,1,1,5,3},{58,8,1,1,5,3},{83,8,1,1,5,3}
 }}, {88,33,{{11,29,43},{20,70,94},{42,163,170},{139,231,213},{227,184,107}}, {
  {17,26,56,6,1,1},{53,23,28,5,1,1},{66,6,15,5,1,1},{58,13,7,19,1,1},{23,23,14,9,1,1},{5,30,18,3,1,1},{62,9,8,4,1,1},{11,28,67,2,1,1},{19,25,28,7,1,1},{77,21,5,6,1,1},{55,21,13,11,1,1},{78,9,6,3,1,1},
  {60,11,6,6,1,1},{49,25,27,6,1,1},{69,5,7,6,1,1},{79,20,4,4,1,1},{56,19,10,13,1,1},{81,10,4,3,1,1},{23,24,19,8,1,1},{14,27,65,2,1,1},{65,7,7,5,1,1},{83,12,3,2,1,1},{73,2,2,2,1,1},{57,16,8,16,1,1},
  {2,31,71,1,1,1},{61,10,7,4,1,1},{71,4,3,7,1,1},{83,6,3,1,1,1},{64,8,18,3,1,1},{85,9,2,1,1,1},{83,16,2,1,1,1},{80,16,2,1,1,1},{77,3,2,1,1,1},{68,3,2,1,1,1},{74,1,1,1,1,1},{85,3,1,1,1,1},
  {77,4,1,1,1,1},{84,7,1,1,1,1},{85,14,1,1,1,1},{81,19,1,1,1,1},{66,20,1,1,1,1},{68,22,1,1,1,1},{70,22,1,1,1,1},{76,22,1,1,1,1},{52,24,1,1,1,1},{10,29,1,1,1,1},{73,3,2,1,2,2},{77,3,2,1,2,2},
  {71,4,3,1,2,2},{77,4,1,1,2,2},{73,6,1,1,2,2},{83,6,3,1,2,2},{70,7,8,1,2,2},{84,7,1,1,2,2},{69,8,12,1,2,2},{66,9,17,1,2,2},{85,9,2,1,2,2},{65,10,20,1,2,2},{64,11,8,1,2,2},{78,11,7,1,2,2},
  {64,12,6,1,2,2},{81,12,4,1,2,2},{62,13,6,1,2,2},{83,13,3,1,2,2},{62,14,4,1,2,2},{61,15,5,2,2,2},{83,16,2,1,2,2},{60,17,5,2,2,2},{59,19,6,1,2,2},{81,19,1,1,2,2},{59,20,7,1,2,2},{79,20,3,1,2,2},
  {58,21,9,1,2,2},{78,21,3,1,2,2},{58,22,10,1,2,2},{70,22,1,1,2,2},{77,22,4,1,2,2},{23,23,8,1,2,2},{57,23,12,1,2,2},{72,23,8,1,2,2},{26,24,7,1,2,2},{56,24,17,1,2,2},{77,24,3,1,2,2},{19,25,17,1,2,2},
  {55,25,24,1,2,2},{17,26,22,1,2,2},{54,26,25,1,2,2},{14,27,9,1,2,2},{31,27,13,1,2,2},{51,27,27,1,2,2},{11,28,7,1,2,2},{36,28,40,1,2,2},{10,29,5,1,2,2},{25,29,6,1,2,2},{40,29,36,1,2,2},{6,30,1,1,2,2},
  {18,30,4,1,2,2},{35,30,3,1,2,2},{66,30,7,1,2,2},{70,7,8,2,3,3},{62,13,2,6,3,3},{58,21,3,3,3,3},{23,23,8,1,3,3},{60,18,2,4,3,3},{66,9,7,1,3,3},{72,23,6,1,3,3},{83,10,2,3,3,3},{79,20,2,3,3,3},
  {78,8,3,2,3,3},{65,10,3,2,3,3},{57,23,2,3,3,3},{64,11,1,5,3,3},{61,15,2,5,3,3},{53,27,4,1,3,3},{51,28,4,1,3,3},{49,29,4,1,3,3},{81,9,2,2,3,3},{56,25,2,2,3,3},{83,6,3,1,3,3},{71,4,3,1,3,3},
  {78,21,3,2,3,3},{59,20,1,5,3,3},{85,9,2,1,3,3},{83,16,2,1,3,3},{81,19,1,2,3,3},{77,3,2,1,3,3},{73,3,2,1,3,3},{77,4,1,1,3,3},{73,6,1,1,3,3},{84,7,1,1,3,3},{69,8,1,1,3,3},{68,10,1,1,3,3},
  {82,11,1,1,3,3},{65,12,1,1,3,3},{85,13,1,1,3,3},{70,22,1,1,3,3},{77,22,1,1,3,3},{55,26,1,1,3,3},{70,7,8,2,4,4},{69,8,12,1,4,4},{79,9,4,1,4,4},{66,9,4,1,4,4},{83,10,2,2,4,4},{79,20,3,1,4,4},
  {71,4,3,1,4,4},{65,10,3,1,4,4},{62,13,1,3,4,4},{78,21,2,1,4,4},{73,3,2,1,4,4},{64,11,2,1,4,4},{61,15,1,2,4,4},{73,6,1,1,4,4},{82,10,1,1,4,4},{64,12,1,1,4,4},{63,13,1,1,4,4},{60,18,1,1,4,4},
  {81,19,1,1,4,4},{80,16,2,1,5,4},{74,1,1,2,5,4},{68,3,2,1,5,4},{73,2,1,1,5,4},{85,3,1,1,5,4}
 }}
end
local function dye(target, name, spec)
 local w,h=spec[1],spec[2]
 local palette=spec[3]
 for k,p in ipairs(palette) do palette[k]=Color3.fromRGB(p[1],p[2],p[3]) end
 local since=os.clock()
 for i,a in ipairs(spec[4]) do
  if finished then return false end
  local q=frame(name,nil,UDim2.fromScale(a[3]/w,a[4]/h),UDim2.fromScale(a[1]/w,a[2]/h),palette[a[5]])
  q.ZIndex=a[6]
  if name=="Ink" then
   q.Parent=(a[2]>=20 and letterInk or topInk)
   if a[2]>=20 then table.insert(revealParts,{part=q,x=a[1]/w,w=a[3]/w,h=a[4]/h});q.Visible=false end
  else q.Parent=target end
  if i%36==0 or os.clock()-since>.003 then task.wait(); since=os.clock() end
 end
 return not finished
end
local function relayout()
 local size=matte.AbsoluteSize
 if size.X<240 or size.Y<240 then return end
 if lastGuiSize and size==lastGuiSize then return end
 lastGuiSize=size;layoutChanged=os.clock()
 local portrait=size.Y>size.X
 if not canvasW then
  canvasW,canvasH=math.max(size.X,size.Y)-4,math.min(size.X,size.Y)-4
  lockedScale=math.min(canvasW*.67/890,canvasH*.55/336,880/890)
  wordW,wordH=math.round(890*lockedScale),math.round(336*lockedScale)
 end
 -- One fixed landscape canvas: OS rotation never recalculates the title's size.
 for _,canvas in ipairs({titleCanvas,waveCanvas,foamCanvas}) do
  canvas.Size=UDim2.fromOffset(canvasW,canvasH)
  canvas.Position=UDim2.fromScale(.5,.5)
  canvas.Rotation=portrait and 90 or 0
 end
 word.Size=UDim2.fromOffset(wordW,wordH);word.Position=UDim2.fromScale(.5,.462)
 letterClip.Size=FULL;letterInk.Size=UDim2.fromOffset(wordW,wordH)
 local ww=wordW*.64
 tide.Size=UDim2.fromOffset(math.round(ww),math.round(ww*33/88))
 -- Rotation changes orientation only. Keep the readable beat after orientation settles.
 -- Artwork/reveal age is not rewound by rotation.
end
local function chargeAlpha(a)
 for _,frag in ipairs(markParts) do frag.BackgroundTransparency=math.clamp(a,0,1) end
end
local function resetArt()
 if not artOpen then return end
 artOpen=false;age=0;artSkipped=false
 word.Visible=false;tide.Visible=false;veil.Visible=false
 stamp.Visible=false;chargeAlpha(0)
end
local function look(now)
 local size=matte.AbsoluteSize
 local wide=size.X>size.Y
 if size.X<240 or size.Y<240 then viewport,stableFor=nil,nil;return false,wide end
 if not viewport or size~=viewport then viewport,stableFor=size,now end
 return artOpen or now-stableFor>=.050,wide
end
local function chamber()
	local cam = workspace.CurrentCamera
	if not cam or cam.ViewportSize.X < 32 or cam.ViewportSize.Y < 32 then return end
	local subject = cam.CameraSubject
	if not subject or not subject:IsDescendantOf(workspace) then return end
	local target = subject:IsA("Humanoid") and subject.RootPart or subject:IsA("BasePart") and subject
	if not target and subject:IsA("Model") then target = subject.PrimaryPart end
	if not target or not target:IsA("BasePart") or not target:IsDescendantOf(workspace) then return end
	local character = player.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	if not rootPart or not rootPart:IsA("BasePart") or not rootPart:IsDescendantOf(workspace) then return end
	if player:GetAttribute("InRound") == true then
		local arena = workspace:FindFirstChild("Arena")
		if not arena or not arena:FindFirstChildWhichIsA("BasePart", true) then return end
	else
		local lobby = workspace:FindFirstChild("LobbyHub")
		local deck = lobby and lobby:FindFirstChild("MainPlatform")
		if not deck or not deck:IsA("BasePart") then return end
		-- The real join spawn sits on this deck. Its presence alone doesn't mean the local character arrived there.
		local at = deck.CFrame:PointToObjectSpace(rootPart.Position)
		if math.abs(at.X) > deck.Size.X*.5 + 26 or math.abs(at.Z) > deck.Size.Z*.5 + 26
			or at.Y < -8 or at.Y > deck.Size.Y*.5 + 44 then return end
	end
	local diff = target.Position - cam.CFrame.Position
	local dist = diff.Magnitude
	if dist > 200 then return end
	if dist > 3 and cam.CFrame.LookVector:Dot(diff.Unit) < .20 then return end
	-- With this check the uninitialized origin/sky camera does not count as a rendered game view.
	if dist > 25 and (cam.Focus.Position - target.Position).Magnitude > 48 and cam.CFrame.LookVector:Dot(diff.Unit) < .82 then return end
	return cam, subject, cam.ViewportSize, target, dist, character
end
local function ease(x) local r=math.clamp(x,0,1);return r*r*(3-2*r) end
local function keepArt(dt,usable)
 if not usable then return end
 if not painted or not wordW then return end
 if not artOpen then
  artOpen=true;age=0;word.Visible=true;tide.Visible=artworkUsable
  veil.BackgroundTransparency=1;veil.Visible=false
 else age+=math.clamp(dt,0,.070) end
 local sweep=ease((age-.08)/1.02)
 -- Per-rectangle reveal works even when the landscape canvas is rotated.
 if sweep~=lastReveal then
  lastReveal=sweep
  for _,r in ipairs(revealParts) do
   local width=math.clamp(sweep-r.x,0,r.w)
   r.part.Visible=width>0;r.part.Size=UDim2.fromScale(width,r.h)
  end
 end
 topInk.GroupTransparency=1-ease((age-.68)/.47)
 -- The wave's crest travels with the reveal front instead of bobbing below a finished title.
 local ww=wordW*.64
 local front=(canvasW-wordW)*.5+wordW*sweep
 local crestX=ww*(74/88-.5)
 tide.Position=UDim2.fromOffset(front-crestX,canvasH*.462+wordH*.20)
 tide.GroupTransparency=ease((age-1.02)/.34)
 if reduced then
  tide.Visible=false;topInk.GroupTransparency=0
  for _,r in ipairs(revealParts) do r.part.Visible=true;r.part.Size=UDim2.fromScale(r.w,r.h) end
 else
  tide.Visible=artworkUsable and age<1.36
 end
 local tick=math.floor(age*30)
 if tick~=lastFoamTick then
  lastFoamTick=tick
  for i,frag in ipairs(foamParts) do
   local life=(age*1.6+i*.137)%1
   local behind=(i%5)*wordW*.025
   local lift=math.sin(life*math.pi)*(9+(i%4)*5)*lockedScale
   frag.Position=UDim2.fromOffset(front-behind-life*wordW*.12,canvasH*.462+wordH*.13-lift)
   frag.BackgroundTransparency=math.clamp(life*.8+ease((age-1.0)/.4),0,1)
   frag.Visible=not reduced and age>.08 and age<1.4
  end
 end
end
local function pull(cam, subject, target, dist, character, p)
 if not slideCamera or not hasBinds or motionDisabled() or cam.CameraType~=Enum.CameraType.Custom
  or player:GetAttribute("InRound")==true or player:GetAttribute("RoundFrozen")==true
  or player:GetAttribute("Spectating")==true or not target:IsDescendantOf(character) or dist<7 or dist>85 then slideCamera=false;return end
 local amount=math.min(3.1,dist*.19)*(1-p)
 if amount<=.06 then return end
 local c=cam.CFrame
 if workspace:Raycast(c.Position,c.LookVector*amount) then slideCamera=false;return end
 cam.CFrame=c*CFrame.new(0,0,-amount)
 addedCamera={cam=cam,subject=subject,base=c,written=cam.CFrame}
end
local function clearPose(preserveArt)
 phase="stay";exitAge=0;exitLocked=nil;slideCamera=false
 frames,startValid,lastCam,lastSubject,lastViewport=0,nil,nil,nil,nil
 for _,b in pairs(layers) do b.Position=UDim2.fromScale(0,0) end
 matte.BackgroundTransparency=0
 glow.Visible=false
 if not preserveArt then
  resetArt();word.Visible=false;tide.Visible=false;veil.Visible=false
 elseif artOpen then
  word.Visible=true;tide.Visible=false;veil.Visible=false
 end
 undoCamera()
end
local function dock(now, elapsed, usable, wide, dt)
 local camera,subject,vp,target,dist,character
 if game:IsLoaded() then camera,subject,vp,target,dist,character=chamber() end
 local vpMatch=vp and ((vp.X>vp.Y)==wide)
 if phase=="out" then
  if not camera or not vpMatch or wide~=exitLocked.wide or camera~=exitLocked.cam or subject~=exitLocked.subject or vp~=exitLocked.vp
    or lastGuiSize~=exitLocked.gui then clearPose(true);keepArt(0,usable);return end
  exitAge+=math.min(math.max(dt,0),.085)
  if exitAge>=exitSpeed then finish();return end
  -- Fade the title into an opaque black cover, then reveal gameplay once.
  local inkEnd=exitSpeed*.625
  if exitAge<inkEnd then
   matte.BackgroundTransparency=0
   veil.Visible=true;veil.BackgroundTransparency=1-ease(exitAge/inkEnd)
  else
   word.Visible=false;tide.Visible=false;veil.Visible=false
   matte.BackgroundTransparency=ease((exitAge-inkEnd)/(exitSpeed-inkEnd))
  end
  return
 end
 if not camera or not vpMatch or (not wide and elapsed<PORTRAIT_ESCAPE) then frames,startValid=0,nil;return end
 if camera~=lastCam or subject~=lastSubject or vp~=lastViewport or not startValid then
  lastCam,lastSubject,lastViewport=camera,subject,vp
  frames,startValid=1,now
 else frames+=1 end
 if frames<3 or now-startValid<.067 or (layoutChanged and now-layoutChanged<.055) then return end
 local remaining=CAP-elapsed
 if not usable or not painted or not artOpen or age<MIN_ART or (layoutChanged and now-layoutChanged<2.25) then return end
 exitLocked={cam=camera,subject=subject,vp=vp,wide=wide,gui=lastGuiSize}
 phase,exitAge="out",0
 slideAt=false;slideCamera=false
 exitSpeed=math.min(EXIT,math.max(.07,remaining-.10))
 matte.BackgroundTransparency=0
 veil.BackgroundTransparency=1;veil.Visible=true

end
local function tick(dt)
 if finished then return end
 local now=os.clock();local elapsed=now-start
 if elapsed>=CAP then finish();return end
 relayout()
 if now>=nextChat and elapsed<CAP-.25 then nextChat=now+.25;holdChat() end
 if not nativeCut then
  if layers.matte.Parent.Parent==pg and lastGuiSize and matte.BackgroundTransparency==0 then startFrames+=1 else startFrames=0 end
  if startFrames>=2 then nativeCut=true;pcall(function() RF:RemoveDefaultLoadingScreen() end) end
 end
 if not nativeCut then return end
 local usable,wide=look(now)
 reduced=motionDisabled()
 if phase~="out" then keepArt(dt,usable) end
 dock(now,elapsed,usable,wide,dt)
end
local function safe(dt)
 local ok,why=pcall(tick,tonumber(dt) or 1/60)
 if not ok then
  pcall(function() clearPose();word.Visible=false;tide.Visible=false;veil.Visible=false;stamp.Visible=false;chargeAlpha(0) end)
  if hasBinds then pcall(function() run:UnbindFromRenderStep(SHOW) end) end
  if frameSignal then pcall(function() frameSignal:Disconnect() end) end
  warn("[StormbreakJoin] cover timed fallback: "..tostring(why))
 end
end
local ok,err=pcall(function()
 flag("SOPLoading",true);flag("SOPLoadingDone",false)
 local c1,m1=layer("SOPLoadingScreen",999996)
 local c2,m2=layer("SOPStormbreakWave",999997)
 local c3,m3=layer("SOPStormbreakTitle",999998)
 local c4,m4=layer("SOPStormbreakTransition",999999)
 layers={matte=m1,wave=m2,title=m3,fx=m4}
 matte=frame("StormbreakMatte",m1,UDim2.new(1,4,1,4),UDim2.fromOffset(-2,-2),BLACK);matte.Active=true
 glow=frame("Feather",m1,UDim2.new(1,4,0,24),UDim2.new(0,-2,1,0),BLACK);glow.Visible=false
 -- The gradient is optional decorative feathering; the normal matte remains valid if it cannot be built.
 pcall(function()
  local g=make("UIGradient","FeatherFalloff",nil);g.Rotation=90
  g.Transparency=NumberSequence.new{NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(1,1)};g.Parent=glow
 end)
 if not glow:FindFirstChildOfClass("UIGradient") then glow.Size=UDim2.new(1,4,0,0) end
 titleCanvas=frame("LandscapeTitleCanvas",m3,FULL,UDim2.fromScale(.5,.5),nil);titleCanvas.AnchorPoint=Vector2.new(.5,.5)
 waveCanvas=frame("LandscapeWaveCanvas",m2,FULL,UDim2.fromScale(.5,.5),nil);waveCanvas.AnchorPoint=Vector2.new(.5,.5)
 foamCanvas=frame("LandscapeFoamCanvas",m3,FULL,UDim2.fromScale(.5,.5),nil);foamCanvas.AnchorPoint=Vector2.new(.5,.5);foamCanvas.ZIndex=8
 word=frame("StormbreakLogo",nil,FULL,UDim2.fromScale(.5,.462),nil);word.AnchorPoint=Vector2.new(.5,.5);word.Visible=false
 topInk=make("CanvasGroup","SurviveInk",word);topInk.Size=FULL;topInk.BackgroundTransparency=1;topInk.GroupTransparency=1
 letterClip=frame("PillarsReveal",word,UDim2.fromScale(0,1),UDim2.fromScale(0,0),nil);letterClip.ClipsDescendants=false
 letterInk=frame("PillarsInk",letterClip,FULL,UDim2.fromScale(0,0),nil)
 tide=make("CanvasGroup","StormbreakTide",nil);tide.Size=FULL;tide.BackgroundTransparency=1;tide.AnchorPoint=Vector2.new(.5,.5);tide.Visible=false
 for i=1,18 do
  local c=i%6==0 and Color3.fromRGB(255,214,116) or (i%2==0 and Color3.fromRGB(139,231,213) or Color3.fromRGB(42,163,170))
  local frag=frame("CrestFoam"..i,foamCanvas,UDim2.fromOffset(i%3==0 and 5 or 3,i%3==0 and 2 or 3),UDim2.fromScale(0,0),c)
  frag.BorderSizePixel=0;frag.Visible=false;frag.ZIndex=9;table.insert(foamParts,frag)
 end
 veil=frame("InkFade",m4,FULL,UDim2.fromScale(0,0),BLACK);veil.ZIndex=1;veil.Visible=false
 stamp=frame("UnusedJoinMark",m4,UDim2.fromOffset(0,0),UDim2.fromScale(0,0),nil)
 stamp.Visible=false;markParts={}
 tap=make("ImageButton","TapBlock",word);tap.Size=FULL;tap.Image="";tap.BackgroundTransparency=1;tap.AutoButtonColor=false;tap.Selectable=false;tap.ZIndex=4
 -- No tap shortcut: this invisible button swallows taps on the title during the hold so stray taps don't reach the game. It never skips.
 for _,s in ipairs({c1,c2,c3,c4}) do
  local stale=pg:FindFirstChild(s.Name);if stale and stale:IsA("ScreenGui") then stale:Destroy() end
  s.Parent=pg
 end
 relayout();holdChat()
 sizeSignal=matte:GetPropertyChangedSignal("AbsoluteSize"):Connect(relayout)
 task.delay(CAP,finish)
 hasBinds=pcall(function()run:BindToRenderStep(PRE,PRIORITY-1,undoCamera);run:BindToRenderStep(SHOW,PRIORITY+2,safe)end)
 if not hasBinds then
  pcall(function()run:UnbindFromRenderStep(PRE);run:UnbindFromRenderStep(SHOW)end)
  frameSignal=run.RenderStepped:Connect(safe)
 end
 preparing=true
 task.defer(function()
  local result,problem=pcall(function()
   local a,b=artData()
   if not dye(word,"Ink",a) then return end
   local worked,shown=pcall(dye,tide,"TideInk",b)
   if finished then return end
   artworkUsable=worked and shown
   if artworkUsable then tide.Parent=waveCanvas end
   word.Parent=titleCanvas;painted=true
  end)
  preparing=false
  if not result then warn("[StormbreakJoin] keeping graphic fallback: "..tostring(problem)) end
 end)
end)
if not ok then warn("[StormbreakJoin] startup: "..tostring(err));finish() end
````

## s0004-part-1

Path: `ReplicatedStorage/BalanceNov10Config.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `dc611f0baa665053d381f28356b080977d0d430febdf75e1db7fbd41b725519c`.

````lua
-- BalanceNov10Config (ReplicatedStorage, ModuleScript) - Tab, Nov 10 2026. the owner 2:28 PM: "better balance the blessings, the higher
-- rarity the better but they should all still be good + don't change anything abt the ability itself ... js pure stats and cooldown"
-- + "adjust all that so it fits the % knockback modifier now". ONE table with every number this pass changed: the v999 value (old)
-- and the new value. Nothing here changes how a blessing works, looks or is controlled - only pushes, % added, cooldowns,
-- durations and ranges. The numbers are applied at run time by ServerScriptService.SOPBalanceNov10Server (server tables) and
-- StarterPlayerScripts.SOPBalanceNov10Client (the client's copy of the shared tables, for the Blessings panel cooldown chip and
-- Seraph's / Infinity's own client numbers).
-- SWITCH: ReplicatedStorage.BalanceNov10 (BoolValue). true = the new numbers; false = exactly the v999 numbers, instantly, no publish.
-- % added per push = CombatUtil.dmgGain(push) = round(4 + push x 0.14), 3..20 (the damage % curve, unchanged).
-- Targets: "KA" = ReplicatedStorage.KitAbilities (server + client), "CU" = ServerScriptService.CombatUtil, "G:<name>" = the blessing
-- server's own _G handle (its live CFG table), "INF" = ReplicatedStorage.InfinitySingularityConfig (server + client),
-- "SER" = ReplicatedStorage.SeraphFlightCore (server + client). path = keys inside the target. Docs: files/game/BALANCE_NOV10.md.
local C = {}
C.SWITCH = "BalanceNov10"
C.entries = {
	-- ===== COMMON =====
	{ b = "Kangaroo", what = "cooldown", t = "KA", path = { "Kangaroo", "cooldown" }, old = 10, new = 9 },
	{ b = "Kangaroo", what = "cooldown (server)", t = "G:SOPKangaroo", path = { "CFG", "COOLDOWN" }, old = 10, new = 9 },
	{ b = "Kangaroo", what = "landing stomp push (+10% -> +11%)", t = "G:SOPKangaroo", path = { "CFG", "BUMP_POWER" }, old = 46, new = 50 },
	{ b = "Kangaroo", what = "landing stomp radius", t = "G:SOPKangaroo", path = { "CFG", "BUMP_R" }, old = 9, new = 10 },
	{ b = "Tank", what = "cooldown", t = "KA", path = { "Tank", "cooldown" }, old = 12, new = 13 },
	{ b = "Tank", what = "belly flop push (+12% -> +13%)", t = "KA", path = { "Tank", "power" }, old = 56, new = 62 },
	-- Flash: unchanged (dash 52, cooldown 10)
	-- ===== RARE =====
	{ b = "Swimmer", what = "water dash cooldown", t = "KA", path = { "Swimmer", "cooldown" }, old = 24, new = 20 },
	{ b = "Swimmer", what = "water dash cooldown (server)", t = "G:SOPSwimmerDash", path = { "CFG", "COOLDOWN" }, old = 24, new = 20 },
	{ b = "Hot Potato", what = "cooldown", t = "KA", path = { "Hot Potato", "cooldown" }, old = 16, new = 15 },
	{ b = "Hot Potato", what = "cooldown (server)", t = "G:SOPHotPotato", path = { "CFG", "COOLDOWN" }, old = 16, new = 15 },
	{ b = "Hot Potato", what = "splash push (+10% -> +11%)", t = "G:SOPHotPotato", path = { "CFG", "SPLASH_POWER" }, old = 46, new = 48 },
	{ b = "Sloth", what = "cooldown", t = "KA", path = { "Sloth", "cooldown" }, old = 15, new = 11 },
	-- ===== EPIC =====
	{ b = "Phantom", what = "cooldown", t = "KA", path = { "Phantom", "cooldown" }, old = 16, new = 12 },
	{ b = "Phantom", what = "cooldown (server)", t = "G:SOPPhantom", path = { "CFG", "COOLDOWN" }, old = 16, new = 12 },
	{ b = "Builderman", what = "cooldown", t = "KA", path = { "Builderman", "cooldown" }, old = 12, new = 10 },
	{ b = "Builderman", what = "cooldown (server)", t = "G:SOPBuilderman", path = { "CFG", "COOLDOWN" }, old = 12, new = 10 },
	{ b = "Builderman", what = "bridge lasts (s)", t = "G:SOPBuilderman", path = { "CFG", "LIFE" }, old = 7, new = 8 },
	-- Web Shooter: unchanged (web regrow 6 s)
	-- ===== LEGENDARY =====
	{ b = "Phoenix", what = "cooldown", t = "KA", path = { "Phoenix", "cooldown" }, old = 16, new = 18 },
	{ b = "Phoenix", what = "cooldown (server)", t = "G:SOPPhoenix", path = { "CFG", "COOLDOWN" }, old = 16, new = 18 },
	{ b = "Phoenix", what = "dive blast push (+12% -> +11%)", t = "G:SOPPhoenix", path = { "CFG", "POWER" }, old = 54, new = 50 },
	{ b = "Phoenix", what = "egg rebirth blast push (+12% -> +11%)", t = "G:SOPPhoenix", path = { "CFG", "REBIRTH_POWER" }, old = 58, new = 52 },
	{ b = "Judas", what = "backstab adds % (no push)", t = "G:SOPJudas", path = { "CFG", "STAB_PCT" }, old = 0, new = 10 },
	-- Keyboard Warrior: unchanged (key caps 4 s, refill 2 s after empty)
	-- ===== MYTHICAL =====
	{ b = "Berserker", what = "cooldown from the press", t = "KA", path = { "Berserker", "cooldown" }, old = 30, new = 24 },
	{ b = "Berserker", what = "cooldown from the press (server)", t = "G:SOPBerserkerRage", path = { "CFG", "COOLDOWN" }, old = 30, new = 24 },
	{ b = "Berserker", what = "knockback taken while raging", t = "KA", path = { "Berserker", "knockTaken" }, old = 0.5, new = 0.4 },
	{ b = "Berserker", what = "knockback taken while raging (server)", t = "G:SOPBerserkerRage", path = { "CFG", "KNOCK_TAKEN" }, old = 0.5, new = 0.4 },
	{ b = "Berserker", what = "knockback taken while raging (CombatUtil)", t = "CU", path = { "BERSERKER_KNOCKBACK" }, old = 0.5, new = 0.4 },
	{ b = "Infinity", what = "cooldown after a shot", t = "INF", path = { "COOLDOWN" }, old = 18, new = 13 },
	{ b = "Infinity", what = "cooldown (Blessings panel)", t = "KA", path = { "Infinity", "cooldown" }, old = 18, new = 13 },
	{ b = "Infinity", what = "interrupted cooldown", t = "INF", path = { "INTERRUPT_COOLDOWN" }, old = 4, new = 3 },
	{ b = "Infinity", what = "full orb knockback studs (+17% -> +19%)", t = "INF", path = { "FULL", "knock" }, old = 30, new = 36 },
	{ b = "Infinity", what = "knockback cap studs", t = "INF", path = { "MAX_KNOCK" }, old = 30, new = 36 },
	{ b = "Infinity", what = "tap orb knockback studs", t = "INF", path = { "TAP", "knock" }, old = 6, new = 8 },
	{ b = "Necromancer", what = "cooldown between raises", t = "KA", path = { "Necromancer", "cooldown" }, old = 15, new = 14 },
	{ b = "Necromancer", what = "skeleton lifetime (s)", t = "G:SOPNecro", path = { "V2", "LIFE" }, old = 40, new = 45 },
	{ b = "Necromancer", what = "sword swing push (+10%)", t = "G:SOPNecro", path = { "V2", "SWING_POWER" }, old = 42, new = 44 },
	{ b = "Necromancer", what = "bone leap push (+10%)", t = "G:SOPNecro", path = { "V2", "LEAP_POWER" }, old = 44, new = 46 },
	-- ===== CELESTIAL =====
	{ b = "Seraph", what = "flight meter refill per s", t = "SER", path = { "REFILL_RATE" }, old = 0.75, new = 0.65 },
	{ b = "Seraph", what = "take off again after a hit (s)", t = "SER", path = { "HIT_LOCK" }, old = 1, new = 1.5 },
	-- Chronos: unchanged (freeze 7 s, 25 s after it ends = 32 s between casts)
}
-- which side applies which target
C.SERVER = { KA = true, CU = true, INF = true, SER = true, G = true }
C.CLIENT = { KA = true, INF = true, SER = true }
return C
````

## s0005-part-1

Path: `ReplicatedStorage/BattlePassData.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `3df8f6e19d0e30932fe61b36db8ee2cb53d4d04d30e1bd580ab29b267a929ec9`.

````lua
--[[
	BattlePassData — single source of truth for battle pass tiers/rewards, XP curve and XP sources.
	Used by BOTH the server (validation + granting) and the client (display).
	The server NEVER trusts a client-sent reward table; it looks rewards up here by (track, tier).
	Season 1 (Tab, lane C, Oct 14 2026) per night/BATTLE-PASS-SPEC.md: free rewards on tiers 1,3,...,23 + 25 (Mythic Potion),
	premium on all 25 with SERAPH (the celestial blessing) at 25; XP curve 1,100 -> 3,170 per tier (51,240 total).
	The level math lives ONLY here (levelFromXP / progress / xpToReach): every reader must call it.
--]]
local BattlePassData = {}

BattlePassData.TIERS = 25
BattlePassData.SeasonNumber = 1
BattlePassData.SeasonName = "Sky Isles"
BattlePassData.SeasonEndsUtc = nil -- unix seconds; nil hides the countdown

-- LEGACY: the old flat curve. Kept so an old reader does not crash; NOTHING should use it (use levelFromXP).
BattlePassData.XP_PER_LEVEL = 3000

-- Battle Pass premium Game Pass ID (0 = purchase disabled).
-- the owner: create a Game Pass named 'Battle Pass Premium', suggested 399 R$, paste its id here.
BattlePassData.PremiumGamePassId = <gamepass id> -- Premium Battle Pass gamepass (399 R$), created by the owner Oct 14

-- ===== XP curve =====
-- XP to go from tier t to t+1 = Base + Step*(t-1). Tier 1 is reached at 0 XP.
BattlePassData.CurveBase = 1100
BattlePassData.CurveStep = 90

local reach = { [1] = 0 }
for t = 2, BattlePassData.TIERS do
	reach[t] = reach[t - 1] + BattlePassData.CurveBase + BattlePassData.CurveStep * (t - 2)
end
BattlePassData.Reach = reach -- cumulative XP needed to REACH each tier (Reach[25] = 51,240)

function BattlePassData:xpToReach(tier)
	tier = math.clamp(math.floor(tonumber(tier) or 1), 1, BattlePassData.TIERS)
	return reach[tier]
end

function BattlePassData:levelFromXP(xp)
	xp = tonumber(xp) or 0
	if xp ~= xp then xp = 0 end -- NaN guard
	local lvl = 1
	for t = 2, BattlePassData.TIERS do
		if xp >= reach[t] then lvl = t else break end
	end
	return lvl
end

-- tier, xpIntoTier, xpNeeded (xpNeeded = 0 at max tier)
function BattlePassData:progress(xp)
	xp = math.max(0, tonumber(xp) or 0)
	local lvl = BattlePassData:levelFromXP(xp)
	if lvl >= BattlePassData.TIERS then return lvl, xp - reach[lvl], 0 end
	return lvl, xp - reach[lvl], reach[lvl + 1] - reach[lvl]
end

-- ===== XP sources (server only: ServerScriptService.BattlePassXP) =====
BattlePassData.XP = {
	RoundPlayed = 60,      -- in the round >= MinRoundSeconds AND moved >= MinMoveStuds (or knocked someone off); AFK = 0
	MinRoundSeconds = 30,
	MinMoveStuds = 25,
	SurvivalEvery = 5,     -- 1 XP per 5 s alive in the round after GO!
	SurvivalCap = 60,      -- per round
	KnockOff = 30,         -- credited knock-off (v229 last hitter), players and bots count as victims
	KnockOffCapPerRound = 5,
	FirstWinOfDay = 250,   -- on top of RoundSystem's existing +250 win XP (UTC day, attribute BP_FirstWinDay)
}

-- owned blessing -> cash instead (the card says so before claiming)
BattlePassData.DupeCash = { COMMON = 250, RARE = 500, EPIC = 1000, LEGENDARY = 2500, MYTHICAL = 5000, CELESTIAL = 10000 }

-- ===== rewards =====
BattlePassData.Premium = {
	{ type = "cash", amt = 500, name = "500 Cash" },
	{ type = "rolls", amt = 2, name = "2 Rolls" },
	{ type = "potion", id = "XPPotion", name = "XP Potion", amount = 1 },
	{ type = "potion", id = "CashPotion", name = "2 Cash Potions", amount = 2 },
	{ type = "potion", id = "LuckPotion", name = "Luck Potion", amount = 1, milestone = true },
	{ type = "rolls", amt = 4, name = "4 Rolls" },
	{ type = "cash", amt = 1000, name = "1,000 Cash" },
	{ type = "potion", id = "CashPotion", name = "2 Cash Potions", amount = 2 },
	{ type = "rolls", amt = 5, name = "5 Rolls" },
	{ type = "kit", kit = "Phantom", name = "Phantom", rarity = "EPIC", milestone = true },
	{ type = "potion", id = "LuckPotion", name = "Luck Potion", amount = 1 },
	{ type = "potion", id = "LegendaryLuckPotion", name = "Legendary Potion", amount = 1 },
	{ type = "rolls", amt = 6, name = "6 Rolls" },
	{ type = "potion", id = "XPPotion", name = "2 XP Potions", amount = 2 },
	{ type = "kit", kit = "Judas", name = "Judas", rarity = "LEGENDARY", milestone = true },
	{ type = "cash", amt = 1750, name = "1,750 Cash" },
	{ type = "kit", kit = "Web Shooter", name = "Web Shooter", rarity = "EPIC" },
	{ type = "potion", id = "MythicLuckPotion", name = "Mythic Potion", amount = 1 },
	{ type = "cash", amt = 2000, name = "2,000 Cash" },
	{ type = "kit", kit = "Necromancer", name = "Necromancer", rarity = "MYTHICAL", milestone = true },
	{ type = "rolls", amt = 10, name = "10 Rolls" },
	{ type = "potion", id = "LegendaryLuckPotion", name = "2 Legendary Potions", amount = 2 },
	{ type = "cash", amt = 2500, name = "2,500 Cash" },
	{ type = "rolls", amt = 15, name = "15 Rolls" },
	{ type = "kit", kit = "Seraph", name = "Seraph", rarity = "CELESTIAL", milestone = true, featured = true },
}

BattlePassData.Free = {
	[1] = { type = "cash", amt = 150, name = "150 Cash" },
	[3] = { type = "rolls", amt = 1, name = "1 Roll" },
	[5] = { type = "potion", id = "CashPotion", name = "Cash Potion", amount = 1 },
	[7] = { type = "rolls", amt = 2, name = "2 Rolls" },
	[9] = { type = "kit", kit = "Tank", name = "Tank", rarity = "COMMON" },
	[11] = { type = "potion", id = "XPPotion", name = "XP Potion", amount = 1 },
	[13] = { type = "rolls", amt = 3, name = "3 Rolls" },
	[15] = { type = "potion", id = "LuckPotion", name = "Luck Potion", amount = 1 },
	[17] = { type = "kit", kit = "Swimmer", name = "Swimmer", rarity = "RARE" },
	[19] = { type = "rolls", amt = 4, name = "4 Rolls" },
	[21] = { type = "potion", id = "LegendaryLuckPotion", name = "Legendary Potion", amount = 1 },
	[23] = { type = "rolls", amt = 5, name = "5 Rolls" },
	[25] = { type = "potion", id = "MythicLuckPotion", name = "Mythic Potion", amount = 1, milestone = true, featured = true },
}

-- Returns the reward table for a given track/tier, or nil
function BattlePassData:getReward(track, tier)
	if type(tier) ~= "number" or tier ~= tier then return nil end
	tier = math.floor(tier)
	if tier < 1 or tier > BattlePassData.TIERS then return nil end
	if track == "Free" then return BattlePassData.Free[tier]
	elseif track == "Premium" then return BattlePassData.Premium[tier] end
	return nil
end

-- the attribute that marks a claim (saved by DataManager's BP_* sweep)
function BattlePassData:flag(track, tier)
	return "BP_" .. track .. "Claimed_" .. tostring(tier)
end

-- every (track, tier) a player could claim right now, given their attributes (for the HUD pip and CLAIM ALL)
-- attrs: function(name) -> value  (player:GetAttribute on the server, the same on the client for display)
function BattlePassData:claimable(getAttr)
	local out = {}
	local lvl = BattlePassData:levelFromXP(getAttr("BattlePassXP") or 0)
	local premium = getAttr("BattlePassPremium") == true
	for tier = 1, math.min(lvl, BattlePassData.TIERS) do
		for _, track in ipairs({ "Free", "Premium" }) do
			if BattlePassData:getReward(track, tier) and (track == "Free" or premium) and not getAttr(BattlePassData:flag(track, tier)) then
				table.insert(out, { track = track, tier = tier })
			end
		end
	end
	return out
end

return BattlePassData
````

## s0006-part-1

Path: `ReplicatedStorage/BlessingCatalog.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `da5a7a18c8dc89a9a8d2852b8f1819be135a929c44511ef52b15f44336a83e27`.

````lua
-- BlessingCatalog — single source of truth for every blessing (name, rarity, desc).
-- Used by the Index (collection screen) and milestone rewards. Keep in sync with
-- ServerScriptService.KitHandler.KIT_POOL.

local BlessingCatalog = {}

BlessingCatalog.RarityOrder = { "COMMON", "RARE", "EPIC", "LEGENDARY", "MYTHICAL", "CELESTIAL" }

BlessingCatalog.RarityColors = {
	COMMON    = Color3.fromRGB(120, 230, 95),
	RARE      = Color3.fromRGB(70, 160, 255),
	EPIC      = Color3.fromRGB(170, 85, 255),
	LEGENDARY = Color3.fromRGB(255, 200, 50),
	MYTHICAL  = Color3.fromRGB(235, 45, 45),
	CELESTIAL = Color3.fromRGB(255, 230, 140),
}

BlessingCatalog.RarityRank = {
	COMMON = 1, RARE = 2, EPIC = 3, LEGENDARY = 4, MYTHICAL = 5, CELESTIAL = 6,
}

-- Every rollable blessing (Default is NOT rollable so it is excluded).
BlessingCatalog.List = {
	{ name = "Kangaroo",         rarity = "COMMON",    desc = "Jump super high and stomp where you land" },
	{ name = "Flash",            rarity = "COMMON",    desc = "Dash across gaps in a flash" },
	{ name = "Tank",             rarity = "COMMON",    desc = "Belly flop across the gap and knock players back" },
	{ name = "Swimmer",          rarity = "RARE",      desc = "Survive in water and dash out to a pillar" },
	{ name = "Hot Potato",       rarity = "RARE",      desc = "Throw a ticking bomb at a nearby player" },
	{ name = "Sloth",            rarity = "RARE",      desc = "Fall asleep and nothing can touch you" },
	{ name = "Phantom",          rarity = "EPIC",      desc = "Vanish for 6 s: 1.5x speed, jump and push" },
	{ name = "Web Shooter",      rarity = "EPIC",      desc = "Swing across gaps on webs" },
	{ name = "Builderman",       rarity = "EPIC",      desc = "Build a bridge to the pillar you look at" },
	{ name = "Keyboard Warrior", rarity = "LEGENDARY", desc = "Key caps catch you when you fall" },
	{ name = "Phoenix",          rarity = "LEGENDARY", desc = "Fireball dive to a pillar, revive once a round" },
	{ name = "Judas",            rarity = "LEGENDARY", desc = "Throw a coin that never misses, then teleport behind" },
	{ name = "Berserker",        rarity = "MYTHICAL",  desc = "Rage for 10 s: 3x speed and jump" },
	{ name = "Infinity",         rarity = "MYTHICAL",  desc = "Hover and fire a charged knockback orb" },
	{ name = "Necromancer",      rarity = "MYTHICAL",  desc = "Raise sword skeletons that hunt your enemies" },
	{ name = "Seraph",           rarity = "CELESTIAL", desc = "Soar up, fly freely, then float down" },
	{ name = "Chronos",          rarity = "CELESTIAL", desc = "Freeze time for everyone else for 7 s" },
}

BlessingCatalog.Total = #BlessingCatalog.List

-- Milestone rewards: claimable when the player owns >= count unique blessings.
BlessingCatalog.Milestones = {
	{ count = 6,  reward = "coins", amount = 1000,  label = "1,000 Coins" },
	{ count = 10, reward = "rolls", amount = 10,    label = "10 Rolls" },
	{ count = 14, reward = "coins", amount = 5000,  label = "5,000 Coins" },
	{ count = 17, reward = "coins", amount = 15000, label = "15,000 Coins" },
}

local byName = {}
for _, b in ipairs(BlessingCatalog.List) do
	byName[b.name] = b
end

function BlessingCatalog.get(name)
	return byName[name]
end

function BlessingCatalog.color(rarity)
	return BlessingCatalog.RarityColors[rarity] or BlessingCatalog.RarityColors.COMMON
end

function BlessingCatalog.percentOwned(ownedSet)
	local n = 0
	for _, b in ipairs(BlessingCatalog.List) do
		if ownedSet[b.name] then n += 1 end
	end
	return n, BlessingCatalog.Total
end

return BlessingCatalog
````

## s0007-part-1

Path: `ReplicatedStorage/CandyTheme.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `b75bf983ad9eab1604817cadcce6fd592b7c4b39be3be32186fa95cc0a81d237`.

````lua
-- CandyTheme: single source of truth for the game's UI design system.
-- Built on TweenService for motion (Vide was too crash-prone).
local TweenService = game:GetService("TweenService")

local Theme = {}

-- ===== PALETTE =====
Theme.Ink        = Color3.fromRGB(18, 22, 36)     -- universal outline
Theme.Paper      = Color3.fromRGB(248, 250, 255)  -- window base
Theme.PaperDim   = Color3.fromRGB(232, 238, 250)  -- inset panels
Theme.TextDark   = Color3.fromRGB(30, 42, 68)
Theme.TextLight  = Color3.fromRGB(255, 255, 255)
Theme.TextCream  = Color3.fromRGB(255, 240, 200)

Theme.Red        = Color3.fromRGB(255, 59, 92)
Theme.RedHi      = Color3.fromRGB(255, 105, 130)
Theme.Green      = Color3.fromRGB(28, 200, 92)
Theme.GreenHi    = Color3.fromRGB(72, 235, 130)
Theme.Orange     = Color3.fromRGB(255, 150, 40)
Theme.OrangeHi   = Color3.fromRGB(255, 195, 80)
Theme.Gold       = Color3.fromRGB(255, 210, 60)
Theme.GoldHi     = Color3.fromRGB(255, 235, 130)
Theme.Sky        = Color3.fromRGB(55, 170, 255)
Theme.SkyHi      = Color3.fromRGB(130, 215, 255)
Theme.Purple     = Color3.fromRGB(150, 80, 245)
Theme.PurpleHi   = Color3.fromRGB(195, 140, 255)
Theme.PurpleDeep = Color3.fromRGB(38, 26, 74)
Theme.Grape      = Color3.fromRGB(36, 26, 72)
Theme.Gray       = Color3.fromRGB(150, 160, 185)
Theme.GrayHi     = Color3.fromRGB(205, 215, 235)

Theme.Rarity = {
	COMMON    = { c = Color3.fromRGB(180, 185, 195), g = {Color3.fromRGB(225,230,238), Color3.fromRGB(160,168,182)} },
	RARE      = { c = Color3.fromRGB(70, 160, 255),  g = {Color3.fromRGB(130,205,255), Color3.fromRGB(50,130,225)} },
	EPIC      = { c = Color3.fromRGB(160, 80, 255),  g = {Color3.fromRGB(205,150,255), Color3.fromRGB(135,60,230)} },
	LEGENDARY = { c = Color3.fromRGB(255, 200, 50),  g = {Color3.fromRGB(255,230,120), Color3.fromRGB(240,175,30)} },
	MYTHICAL  = { c = Color3.fromRGB(255, 60, 90),   g = {Color3.fromRGB(255,130,150), Color3.fromRGB(230,35,70)} },
	CELESTIAL = { c = Color3.fromRGB(255, 255, 255), g = {Color3.fromRGB(255,255,255), Color3.fromRGB(190,205,255)} },
}

Theme.Gradients = {
	Sunset  = {Color3.fromRGB(255,115,80), Color3.fromRGB(255,75,120), Color3.fromRGB(170,45,220)},
	Ocean   = {Color3.fromRGB(80,190,255), Color3.fromRGB(60,120,255)},
	Grape   = {Color3.fromRGB(120,70,220), Color3.fromRGB(70,40,150)},
	Gold    = {Color3.fromRGB(255,235,130), Color3.fromRGB(250,180,40)},
	Mint    = {Color3.fromRGB(90,235,150), Color3.fromRGB(30,180,90)},
	Berry   = {Color3.fromRGB(255,120,160), Color3.fromRGB(200,50,120)},
}

Theme.FontTitle  = Enum.Font.FredokaOne
Theme.FontBody   = Enum.Font.FredokaOne

Theme.Icons = {
	Coin  = "rbxassetid://106254793390209",
	Rays  = "rbxassetid://135083906498742",
	Basket = "rbxassetid://114395480108146",
	Crown = "rbxassetid://86840153744187",
	Luck  = "rbxassetid://113950422557662",
	Gear  = "rbxassetid://95803734857819",
	Gift  = "rbxassetid://107473719264296", -- (v498, Oct-24 C4: two pasted duplicate Gear / Gift lines removed, same values)
}

-- ===== PRIMITIVES =====
function Theme.new(className, props)
	local obj = Instance.new(className)
	for k, v in pairs(props or {}) do obj[k] = v end
	return obj
end

function Theme.corner(parent, r)
	return Theme.new("UICorner", { CornerRadius = UDim.new(0, r or 16), Parent = parent })
end

function Theme.stroke(parent, t, color)
	return Theme.new("UIStroke", {
		Thickness = t or 3,
		Color = color or Theme.Ink,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Round,
		Parent = parent,
	})
end

function Theme.tstroke(parent, t, color)
	return Theme.new("UIStroke", {
		Thickness = t or 3,
		Color = color or Theme.Ink,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
		LineJoinMode = Enum.LineJoinMode.Round,
		Parent = parent,
	})
end

function Theme.gradient(parent, colors, rotation)
	local pts = {}
	if typeof(colors) == "table" and colors[1] and typeof(colors[1]) ~= "table" then
		pts = {
			ColorSequenceKeypoint.new(0, colors[1]),
			ColorSequenceKeypoint.new(1, colors[2] or colors[1]),
		}
	else
		for i, c in ipairs(colors) do pts[i] = ColorSequenceKeypoint.new((i - 1) / math.max(#colors - 1, 1), c) end
	end
	return Theme.new("UIGradient", { Color = ColorSequence.new(pts), Rotation = rotation or 90, Parent = parent })
end

function Theme.sunburst(parent, transparency)
	local rays = Theme.new("ImageLabel", {
		Name = "Sunburst",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(2.4, 2.4),
		BackgroundTransparency = 1,
		Image = Theme.Icons.Rays,
		ImageColor3 = Theme.TextLight,
		ImageTransparency = transparency or 0.75,
		ZIndex = parent.ZIndex + 1,
		Parent = parent,
	})
	TweenService:Create(rays, TweenInfo.new(34, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1, true), {Rotation = 360}):Play()
	return rays
end

-- ===== MOTION (Vide springs) =====
-- Bouncy hover for any GuiButton.
function Theme.animateButton(button, hoverScale)
	local us = button:FindFirstChildOfClass("UIScale") or Theme.new("UIScale", { Parent = button })
	local targetScale = hoverScale or 1.06
	button.MouseEnter:Connect(function()
		TweenService:Create(us, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = targetScale}):Play()
	end)
	button.MouseLeave:Connect(function()
		TweenService:Create(us, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
	end)
	button.MouseButton1Down:Connect(function()
		TweenService:Create(us, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Scale = 0.96}):Play()
	end)
	button.MouseButton1Up:Connect(function()
		TweenService:Create(us, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = targetScale}):Play()
	end)
end

-- Spring-driven window pop in/out. Returns hide().
function Theme.popWindow(main)
	local us = main:FindFirstChildOfClass("UIScale") or Theme.new("UIScale", { Parent = main })
	us.Scale = 0.7
	TweenService:Create(us, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
	return function(hideForever)
		TweenService:Create(us, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Scale = 0.7}):Play()
		if hideForever then
			task.delay(0.22, function() main.Parent.Enabled = false end)
		end
	end
end

-- ===== COMPONENTS =====
-- Standard window: white rounded card, dark outline, shadow. Returns main frame.
function Theme.makeWindow(parent, name, size)
	local shadow = Theme.new("Frame", {
		Name = "Shadow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 10),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.6,
		BorderSizePixel = 0,
		ZIndex = 1,
		Parent = parent,
	})
	Theme.corner(shadow, 24)
	local holder = Theme.new("Frame", {
		Name = name or "Window",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = size or UDim2.new(0.7, 0, 0.7, 0),
		BackgroundColor3 = Theme.Paper,
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = parent,
	})
	Theme.new("UISizeConstraint", { MinSize = Vector2.new(760, 500), MaxSize = Vector2.new(1280, 800), Parent = holder })
	Theme.corner(holder, 24)
	Theme.stroke(holder, 5, Theme.Ink)
	return holder
end

-- Standard header banner with gradient + sunburst.
function Theme.makeHeader(parent, title, subtitle, iconAsset, gradientName)
	local header = Theme.new("Frame", {
		Name = "Header",
		Position = UDim2.fromOffset(8, 8),
		Size = UDim2.new(1, -16, 0, 84),
		BackgroundColor3 = Theme.TextLight,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 4,
		Parent = parent,
	})
	Theme.corner(header, 18)
	Theme.stroke(header, 3, Theme.TextLight)
	Theme.gradient(header, Theme.Gradients[gradientName or "Sunset"], 30)
	Theme.sunburst(header, 0.8)

	if iconAsset then
		local icon = Theme.new("ImageLabel", {
			Name = "HeaderIcon",
			Position = UDim2.fromOffset(12, -8),
			Size = UDim2.fromOffset(88, 88),
			BackgroundTransparency = 1,
			Image = iconAsset,
			ZIndex = 9,
			Parent = header,
		})
		task.spawn(function()
			while icon and icon.Parent do
				TweenService:Create(icon, TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {Position = UDim2.fromOffset(12, -8 - 6)}):Play()
				task.wait(1.6)
				TweenService:Create(icon, TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {Position = UDim2.fromOffset(12, -8)}):Play()
				task.wait(1.6)
			end
		end)
	end

	local titleL = Theme.new("TextLabel", {
		Name = "Title",
		Position = UDim2.fromOffset(iconAsset and 112 or 18, 10),
		Size = UDim2.new(1, iconAsset and -400 or -300, 0, 38),
		BackgroundTransparency = 1,
		Font = Theme.FontTitle,
		Text = title,
		TextColor3 = Theme.TextLight,
		TextSize = 34,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextScaled = true,
		ZIndex = 9,
		Parent = header,
	})
	Theme.new("UITextSizeConstraint", { MaxTextSize = 34, MinTextSize = 18, Parent = titleL })
	Theme.tstroke(titleL, 4.5, Color3.fromRGB(25, 10, 45))

	if subtitle then
		local sub = Theme.new("TextLabel", {
			Name = "Subtitle",
			Position = UDim2.fromOffset(iconAsset and 114 or 20, 50),
			Size = UDim2.new(1, iconAsset and -420 or -320, 0, 22),
			BackgroundTransparency = 1,
			Font = Theme.FontBody,
			Text = subtitle,
			TextColor3 = Theme.TextCream,
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 9,
			Parent = header,
		})
		Theme.tstroke(sub, 2.5, Color3.fromRGB(20, 10, 30))
	end
	return header
end

-- Standard red X close button.
function Theme.makeCloseButton(parent, onClose)
	local close = Theme.new("TextButton", {
		Name = "Close",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -10, 0, 12),
		Size = UDim2.fromOffset(50, 50),
		BackgroundColor3 = Theme.Red,
		BorderSizePixel = 0,
		Font = Theme.FontTitle,
		Text = "X",
		TextColor3 = Theme.TextLight,
		TextSize = 26,
		AutoButtonColor = false,
		ZIndex = 15,
		Parent = parent,
	})
	Theme.corner(close, 16)
	Theme.stroke(close, 4, Theme.Ink)
	Theme.gradient(close, {Theme.RedHi, Color3.fromRGB(220, 30, 70)}, 90)
	Theme.animateButton(close)
	if onClose then close.MouseButton1Click:Connect(onClose) end
	return close
end

-- Currency pill (coin/roll counters). Returns {frame, label}.
function Theme.makePill(parent, colorHi, colorBase, iconAsset, order)
	local pill = Theme.new("Frame", {
		Name = "Pill",
		Size = UDim2.fromOffset(128, 42),
		BackgroundColor3 = colorBase,
		BorderSizePixel = 0,
		LayoutOrder = order or 1,
		ZIndex = 10,
		Parent = parent,
	})
	Theme.corner(pill, 14)
	Theme.stroke(pill, 3, Theme.Ink)
	Theme.gradient(pill, {colorHi, colorBase}, 90)
	if iconAsset then
		Theme.new("ImageLabel", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 7, 0.5, 0),
			Size = UDim2.fromOffset(28, 28),
			BackgroundTransparency = 1,
			Image = iconAsset,
			ZIndex = 11,
			Parent = pill,
		})
	end
	local label = Theme.new("TextLabel", {
		Position = UDim2.fromOffset(38, 0),
		Size = UDim2.new(1, -44, 1, 0),
		BackgroundTransparency = 1,
		Font = Theme.FontTitle,
		Text = "0",
		TextColor3 = Theme.TextLight,
		TextSize = 20,
		ZIndex = 11,
		Parent = pill,
	})
	Theme.tstroke(label, 2.5, Theme.Ink)
	return pill, label
end

-- Standard candy button. Returns the button.
function Theme.makeButton(parent, text, colorHi, colorBase, size, pos, textSize)
	local btn = Theme.new("TextButton", {
		Name = "Btn_" .. text:gsub("%W", ""),
		Size = size or UDim2.fromOffset(140, 46),
		Position = pos,
		BackgroundColor3 = colorBase,
		BorderSizePixel = 0,
		Font = Theme.FontTitle,
		Text = text,
		TextColor3 = Theme.TextLight,
		TextSize = textSize or 20,
		AutoButtonColor = false,
		ZIndex = (parent.ZIndex or 1) + 2,
		Parent = parent,
	})
	Theme.corner(btn, 14)
	Theme.stroke(btn, 3.5, Theme.Ink)
	Theme.gradient(btn, {colorHi, colorBase}, 90)
	Theme.animateButton(btn)
	return btn
end

-- Section header strip inside windows.
function Theme.makeSection(parent, title, order)
	local sec = Theme.new("Frame", {
		Name = "Section",
		Size = UDim2.new(1, 0, 0, 44),
		BackgroundColor3 = Theme.PaperDim,
		BorderSizePixel = 0,
		LayoutOrder = order or 0,
		ZIndex = 6,
		Parent = parent,
	})
	Theme.corner(sec, 12)
	Theme.stroke(sec, 2.5, Color3.fromRGB(190, 205, 230))
	local lbl = Theme.new("TextLabel", {
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.new(1, -28, 1, 0),
		BackgroundTransparency = 1,
		Font = Theme.FontTitle,
		Text = title,
		TextColor3 = Theme.TextDark,
		TextSize = 18,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 7,
		Parent = sec,
	})
	Theme.tstroke(lbl, 1.5, Theme.TextLight)
	return sec
end

return Theme
````

## s0008-part-1

Path: `ReplicatedStorage/DailySpinConfig.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `eb6572131675b4a691a48d1bc52254bab66839022436af653c28a25c17c4b590`.

````lua
-- DailySpinConfig (Tab, Nov 6 2026, SOP Test): the DAILY FREE SPIN wheel's tuning table. Edit freely.
-- v2 (Nov 6, owner: "a rainbow one with a mythical blessing + another color for potion ... get creative"):
--   6 slices, each its own colour; the rainbow MYTHICAL slice; a purple potion slice; a 7-day streak with a bonus spin.
-- Slices in wheel order: slice 1 starts at the top and they go clockwise.
--   kind    = "coins"  (paid through ServerUtil:addCoins, the DailyRewardManager path)
--             "rolls"  (added to the Rolls attribute, the InviteRewards path; DataManager saves it)
--             "potion" (PotionManager's own AddPotion hook; potion = the potion id; DataManager saves Potion_<id>)
--             "mythic" (one Mythical blessing the player does NOT own yet, added through InventoryManager:addKit and
--                       equipped if it beats the equipped one, like a roll; owns them all -> FallbackRolls rolls instead)
--             "blessing" (one NAMED blessing - blessing = the kit id, e.g. "Judas"; auto-equipped only when it beats
--                       the equipped kit's BlessingRank. Owns it already -> no duplicate grant, same as KitHandler's
--                       roll system rule for owned blessings)
--   amount  = how many;  weight = chance in percent (chance = weight / sum of weights; the wheel shows it as %)
--   tag     = small extra line on the slice;  label = text on the result card
--   icon    = the slice's picture as an image id ("rbxassetid://123..."); while it is rbxassetid://0 the slice shows `emoji`
--    short = the text on the slice
--   color   = slice gradient { outer, middle, inner } (a single Color3 works too);  rainbow = true draws the animated rainbow slice
-- The server picks the slice; the client only animates to it.
local Config = {}

Config.CooldownSeconds = 24 * 60 * 60 -- one free spin per rolling 24 h, per player
Config.DataStoreName = "SOP_DailySpin_v1" -- record { last = os.time(), streak = 0..7, bonus = bonus spins waiting }
Config.SpinSeconds = 4.5 -- main spin length on the client (near-misses add a slow creep on top)

-- streak: a spin within StreakGraceSeconds of the previous one counts as the next day; StreakDays in a row = +1 bonus spin
Config.StreakDays = 7
Config.StreakGraceSeconds = 48 * 60 * 60
Config.StreakBonusSpins = 1

-- the Mythical blessings the rainbow slice can give (the MYTHICAL tier of KitHandler's roll pool)
Config.MythicalBlessings = { "Berserker", "Infinity", "Necromancer" }
Config.FallbackRolls = 10 -- rainbow prize for a player who already owns every Mythical
-- blessing tiers, so the rainbow prize is only auto-equipped when it beats what the player has on (KitHandler's rule)
Config.BlessingRank = {
	Kangaroo = 1, Flash = 1, Tank = 1, Swimmer = 2, ["Hot Potato"] = 2, Sloth = 2, Phantom = 3, ["Web Shooter"] = 3,
	Builderman = 3, ["Keyboard Warrior"] = 4, Phoenix = 4, Judas = 4, Berserker = 5, Infinity = 5, Necromancer = 5,
	Seraph = 6, Chronos = 6,
}

-- slice colours = the Shop's 3-stop card gradients (ReplicatedStorage.ShopStyle.PAL): outer rim -> middle -> hub
local function pal(a, b, c) return { Color3.fromHex(a), Color3.fromHex(b), Color3.fromHex(c) } end
local GOLD = pal("FFD43B", "FFAE1F", "FF8A0A")
local BLUE = pal("8FD3FF", "4FAAF8", "3386D3")
local ORANGE = pal("FFC56B", "FF9A2E", "F0700F")
local PURPLE = pal("D98CFF", "A95CF5", "8240E8")
local TEAL = pal("7FF0E0", "2FD4C0", "16A99A")

-- v3 (Nov 6, owner: "one should be a celestial potion 1% while one should be Judas mythic and rest are either
--   potions cash or rolls ... maybe like 4% for Judas"): 7 slices. The CELESTIAL potion keeps the game's own
--   Potions-panel art; the JUDAS slice is a fixed LEGENDARY blessing (its BlessingCatalog rarity stays LEGENDARY)
--   with the game's own Judas art; LegendaryPotion 8% -> 4% to make room. Weights still total 100.
-- wheel order matches the owner-approved p34/v5 preview: CELESTIAL at the top-right of the pointer,
-- JUDAS at the top-left (the two rare slices flank the pointer), commons fill the rest clockwise.
Config.Rewards = {
	{ kind = "potion", amount = 1,   weight = 0.5,  label = "Celestial Potion", icon = "rbxassetid://112330622088522", emoji = "✨", short = "CELESTIAL", tag = "CELESTIAL",
		potion = "CelestialPotion", color = pal("85C9FF", "67BBFF", "5BA5E0") },
	{ kind = "coins",  amount = 100, weight = 35, label = "100 Coins",  icon = "rbxassetid://0", emoji = "💰", short = "100",      color = GOLD },
	{ kind = "spins",  amount = 1,   weight = 15, label = "+1 Spin",    icon = "rbxassetid://0", emoji = "↻", short = "+1 SPIN", color = BLUE },
	{ kind = "xp", amount = 500, weight = 25, label = "500 Battle Pass XP", icon = "rbxassetid://0", emoji = "XP", short = "500 XP", color = TEAL },
	{ kind = "potion", amount = 1,   weight = 5,  label = "Legendary Potion", icon = "rbxassetid://0", emoji = "🧪", short = "POTION", tag = "LEGENDARY",
		potion = "LegendaryLuckPotion", color = PURPLE },
	{ kind = "rolls",  amount = 10,  weight = 18, label = "10 Rolls",    icon = "rbxassetid://0", emoji = "🎲", short = "10 ROLLS",  color = TEAL },
	{ kind = "blessing", amount = 1, weight = 1.5,  label = "Judas Blessing", icon = "rbxassetid://135712896651908", emoji = "🪙", short = "JUDAS", tag = "LEGENDARY",
		blessing = "Judas", color = pal("FFA3D2", "FF6FB5", "E2408F") },
}

-- optional pictures for the wheel itself (rbxassetid://0 = the code-built look)
Config.RimImage = "rbxassetid://0" -- drawn over the rim ring
Config.HubImage = "rbxassetid://0" -- drawn on the centre SPIN! hub

return Config
````

## s0009-part-1

Path: `ReplicatedStorage/DeviceProfile.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `859898cc45b8305f1b51b3abbf7028a3671d3e950519c5fdd567c3ede9913fb4`.

````lua
--!nocheck
-- DeviceProfile (ReplicatedStorage) — ONE place that decides how the UI adapts to the device.
-- Added by Tab, Oct 9 2026. See the notes at the bottom of this file for the pattern.
--
--   local DP = require(game.ReplicatedStorage:WaitForChild("DeviceProfile"))
--   DP.Device            "Phone" | "Tablet" | "Desktop" | "Console"
--   DP.IsTouch, DP.IsGamepad, DP.IsConsole, DP.IsPhone, DP.IsTablet
--   DP.Viewport          Vector2 (points)
--   DP.HudScale          scale for HUD widgets designed at PC size (phone ~0.7, iPad ~0.95, PC 1, console 1.2)
--   DP.TouchSize         side of a touch button in points (phone 60, tablet 78)
--   DP.Safe              {Left, Top, Right, Bottom} device safe-area insets (notch / home bar)
--   DP.TopInset          height of Roblox's top bar
--   DP.Changed           :Connect(fn) — fires (debounced) when the viewport / input mode changes
--   DP.onChange(fn)      calls fn now and on every change; returns the connection
--   DP.hud(obj, mul)     puts a "DeviceScale" UIScale on a NON-button Frame and keeps it = HudScale*mul
--   DP.panelFactor(w,h)  factor to multiply a centred panel's UIScale by so a w x h panel fits on screen
--   DP.panelOffsetY(h,s) vertical offset that keeps a centred panel of height h*s below the top bar
--   DP.jumpRect()        absolute pos,size of Roblox's touch jump button (or a good estimate)
--   DP.toLocal(gui, v)   converts an AbsolutePosition into a ScreenGui-local offset
--   DP.selectFirst(root) console: put gamepad selection on the first visible button under root

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")

local DP = {}

local changedEvent = Instance.new("BindableEvent")
DP.Changed = changedEvent.Event

DP.Device = "Desktop"
DP.IsTouch = false
DP.IsGamepad = false
DP.IsConsole = false
DP.IsPhone = false
DP.IsTablet = false
DP.Viewport = Vector2.new(1920, 1080)
DP.HudScale = 1
DP.PanelBoost = 1
DP.TouchSize = 72
DP.Margin = 16
DP.TopInset = 58
DP.Safe = {Left = 0, Top = 0, Right = 0, Bottom = 0}
-- v947 (Nov 10 2026, Settings "UI Size"): the player's own size choice, MULTIPLIED into the device scales below (never replaces
-- them). Small 0.85 / Normal 1 / Large 1.15, from the LocalPlayer attribute UISize (saved by SOPSettingsServer in SOPSettings_v1).
-- Large is clamped so nothing leaves the screen: panelFactor / panelFit (and SopUI panels) never exceed the room on screen, and
-- DeviceLayout already caps the HUD column to the free height. On a phone the HUD grows at most to 0.9.
DP.UISizes = {Small = 0.85, Normal = 1, Large = 1.15}
DP.UserScale = 1
DP.DeviceHudScale = 1 -- HudScale before the player's UI Size

local function clamp(x, a, b) if x < a then return a elseif x > b then return b end return x end
DP.clamp = clamp

-- probes: two invisible ScreenGuis tell us where the notch / home bar / top bar are
local probeNone, probeSafe
local function makeProbes()
	if not RunService:IsClient() then return end
	local lp = Players.LocalPlayer
	if not lp then return end
	local pg = lp:FindFirstChildOfClass("PlayerGui")
	if not pg then return end
	if probeNone and probeNone.Parent then return end
	local function mk(name, insets)
		local g = Instance.new("ScreenGui")
		g.Name = name
		g.ResetOnSpawn = false
		g.IgnoreGuiInset = true
		pcall(function() g.ScreenInsets = insets end)
		g.Enabled = true
		g.DisplayOrder = -100
		g.Parent = pg
		return g
	end
	probeNone = mk("DP_ProbeFull", Enum.ScreenInsets.None)
	probeSafe = mk("DP_ProbeSafe", Enum.ScreenInsets.DeviceSafeInsets)
	probeNone:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() DP._schedule() end)
	probeSafe:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() DP._schedule() end)
end

local function readSafe()
	local s = {Left = 0, Top = 0, Right = 0, Bottom = 0}
	if probeNone and probeSafe then
		local ok = pcall(function()
			local p0, s0 = probeNone.AbsolutePosition, probeNone.AbsoluteSize
			local p1, s1 = probeSafe.AbsolutePosition, probeSafe.AbsoluteSize
			if s0.X > 2 and s1.X > 2 then
				s.Left = math.max(0, p1.X - p0.X)
				s.Top = math.max(0, p1.Y - p0.Y)
				s.Right = math.max(0, (p0.X + s0.X) - (p1.X + s1.X))
				s.Bottom = math.max(0, (p0.Y + s0.Y) - (p1.Y + s1.Y))
			end
		end)
		if not ok then s = {Left = 0, Top = 0, Right = 0, Bottom = 0} end
		-- v(Nov 9 layout pass): right after a window resize / rotation the safe-area probe can report its OLD size for a
		-- while, which read as a huge inset on one side and pushed every centred panel off to the side (seen in the real
		-- client: 844 -> 667 wide gave a 177 px "right inset"). A real notch / home bar is under ~10 % of the screen, so
		-- an inset over 15 % is treated as stale: 0 now, and the probes are read again shortly.
		local vp = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or Vector2.new(1920, 1080)
		local stale = false
		for _, k in ipairs({"Left", "Right"}) do if s[k] > vp.X * 0.15 then s[k] = 0 stale = true end end
		for _, k in ipairs({"Top", "Bottom"}) do if s[k] > vp.Y * 0.15 then s[k] = 0 stale = true end end
		if stale and DP._schedule then task.delay(0.6, function() DP._schedule() end) end
	end
	return s
end

local function compute()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1920, 1080)
	if vp.X < 2 or vp.Y < 2 then vp = Vector2.new(1920, 1080) end
	local short = math.min(vp.X, vp.Y)
	local tenFoot = false
	pcall(function() tenFoot = GuiService:IsTenFootInterface() end)
	local touch = UIS.TouchEnabled
	local mouse = UIS.MouseEnabled
	local gamepad = UIS.GamepadEnabled

	local device
	if tenFoot then
		device = "Console"
	elseif touch and (not mouse or short < 900) then
		device = (short < 500) and "Phone" or "Tablet"
	else
		device = "Desktop"
	end

	local hud, boost, touchSize, margin
	if device == "Phone" then
		hud = clamp(short / 520, 0.62, 0.8)
		boost = 1; touchSize = 60; margin = 6
	elseif device == "Tablet" then
		hud = clamp(short / 850, 0.8, 1.0)
		boost = 1.1; touchSize = 78; margin = 14 -- iPad: menus may grow 10% past design size to use the big screen
	elseif device == "Console" then
		hud = clamp(vp.Y / 900, 1.0, 1.3)
		boost = 1.15; touchSize = 72; margin = 54 -- TV overscan-safe margin (~5% of 1080)
	else
		hud = clamp(math.min(vp.Y / 1000, vp.X / 1500), 0.72, 1.0)
		boost = 1; touchSize = 72; margin = 16
	end

	-- v947: the player's UI Size, multiplied in (Normal = 1 = exactly as before)
	local u = 1
	if RunService:IsClient() then
		local lp = Players.LocalPlayer
		local v = lp and lp:GetAttribute("UISize")
		u = (type(v) == "string" and DP.UISizes[v]) or 1
	end
	DP.UserScale = u
	DP.DeviceHudScale = hud
	if u ~= 1 then
		local h2 = hud * u
		if device == "Phone" and u > 1 then h2 = math.min(h2, math.max(hud, 0.9)) end
		hud = h2
	end

	local inset = 58
	pcall(function() inset = GuiService:GetGuiInset().Y end)
	if inset <= 0 then inset = 36 end

	DP.Device = device
	DP.IsTouch = touch
	DP.IsGamepad = gamepad
	DP.IsConsole = device == "Console"
	DP.IsPhone = device == "Phone"
	DP.IsTablet = device == "Tablet"
	DP.Viewport = vp
	DP.HudScale = hud
	DP.PanelBoost = boost
	DP.TouchSize = touchSize
	DP.Margin = margin
	DP.TopInset = inset
	DP.Safe = readSafe()
end

-- factor to multiply a centred panel's own scale by, so a (w x h) panel stays fully on screen
function DP.panelFactor(w, h)
	local vp, s = DP.Viewport, DP.Safe
	local m = DP.Margin
	local availW = vp.X - s.Left - s.Right - 2 * m
	local availH = vp.Y - math.max(s.Top, DP.TopInset) - s.Bottom - 2 * m
	if w <= 0 or h <= 0 then return 1 end
	local f = math.min(DP.PanelBoost, availW / w, availH / h)
	-- v947: UI Size multiplies the fit, then is clamped to the room on screen (Large never pushes a panel off)
	if DP.UserScale ~= 1 then f = math.min(f * DP.UserScale, availW / w, availH / h) end
	return math.max(0.3, f)
end

-- Phone layouts for big panels: instead of only shrinking a w x h panel until its height fits (tiny
-- text), keep the width-limited scale and make the panel SHORTER (its scroll area shows fewer rows).
-- Returns fit, H, W: the UIScale factor, the panel height and width to use. minH = the shortest the
-- panel's fixed content allows; phoneW = an optional different design width on phones.
-- Non-phones get exactly panelFactor(w, h), h, w (unchanged behaviour).
function DP.panelFit(w, h, minH, phoneW)
	if not DP.IsPhone then return DP.panelFactor(w, h), h, w end
	local vp, s = DP.Viewport, DP.Safe
	local m = DP.Margin
	local W = phoneW or w
	local availW = vp.X - s.Left - s.Right - 2 * m
	local availH = vp.Y - math.max(s.Top, DP.TopInset) - s.Bottom - 2 * m
	local f = math.min(DP.PanelBoost, availW / W)
	local H = math.floor(clamp(availH / f, math.min(minH or h, h), h))
	local g = math.min(f, availH / H)
	if DP.UserScale ~= 1 then g = math.min(g * DP.UserScale, availW / W, availH / H) end -- v947 UI Size, clamped
	return math.max(0.3, g), H, W
end

-- The ScreenGui called `name` under PlayerGui. A LocalScript in StarterGui is copied into PlayerGui
-- under its own name, so pg:FindFirstChild("ControlSystem") can return the SCRIPT, not its ScreenGui.
function DP.gui(pg, name)
	if not pg then return nil end
	for _, c in ipairs(pg:GetChildren()) do
		if c.Name == name and c:IsA("LayerCollector") then return c end
	end
	return nil
end

-- offset (points) to add to a centred panel's Position.Y so it sits between Roblox's top bar and the
-- bottom safe edge. Pass the panel's ScreenGui so its real on-screen area is used.
function DP.panelOffsetY(h, scale, gui)
	local vp = DP.Viewport
	local H = h * scale
	local top, bottom = 0, vp.Y
	if gui then
		pcall(function()
			local ap, as = gui.AbsolutePosition, gui.AbsoluteSize
			if as.Y > 2 then
				local inset = 0
				pcall(function() inset = GuiService:GetGuiInset().Y end)
				top = ap.Y + inset
				bottom = top + as.Y
			end
		end)
	end
	local center = (top + bottom) / 2
	local minTop = math.max(DP.Safe.Top, DP.TopInset) + DP.Margin
	local maxBottom = vp.Y - DP.Safe.Bottom - DP.Margin
	local lo = minTop - (center - H / 2)    -- push down at least this much
	local hi = maxBottom - (center + H / 2) -- push down at most this much
	if lo > 0 then return math.min(lo, math.max(hi, 0)) end
	if hi < 0 then return hi end
	return 0
end

-- UIScale on a container Frame (never on a button: the game's hover animators own button UIScales)
function DP.hud(obj, mul)
	if not obj then return nil end
	local sc = obj:FindFirstChild("DeviceScale")
	if not sc then
		sc = Instance.new("UIScale")
		sc.Name = "DeviceScale"
		sc.Parent = obj
	end
	sc:SetAttribute("Mul", mul or sc:GetAttribute("Mul") or 1)
	sc.Scale = DP.HudScale * (sc:GetAttribute("Mul") or 1)
	if not sc:GetAttribute("Bound") then
		sc:SetAttribute("Bound", true)
		DP.Changed:Connect(function()
			if sc.Parent then sc.Scale = DP.HudScale * (sc:GetAttribute("Mul") or 1) end
		end)
	end
	return sc
end

function DP.toLocal(gui, absPos)
	local o = Vector2.new(0, 0)
	pcall(function() o = gui.AbsolutePosition end)
	return absPos - o
end

-- Roblox's own touch jump button, in absolute coordinates (falls back to Roblox's layout formula)
function DP.jumpRect()
	local lp = Players.LocalPlayer
	local pg = lp and lp:FindFirstChildOfClass("PlayerGui")
	local tg = pg and pg:FindFirstChild("TouchGui")
	local jb = tg and tg:FindFirstChild("JumpButton", true)
	if jb and jb:IsA("GuiObject") and jb.Visible and jb.AbsoluteSize.X > 4 then
		return jb.AbsolutePosition, jb.AbsoluteSize, true
	end
	-- estimate (PlayerModule TouchJump): small screens 70px at (1,-95,1,-90), else 120px at (1,-170,1,-210)
	local vp = DP.Viewport
	local small = math.min(vp.X, vp.Y) <= 500
	local size = small and 70 or 120
	local x = vp.X - (small and 95 or 170) - DP.Safe.Right
	local y = vp.Y - (small and 90 or 210) - DP.Safe.Bottom
	local inset = 0
	pcall(function() inset = GuiService:GetGuiInset().Y end)
	return Vector2.new(x, y - inset), Vector2.new(size, size), false
end

function DP.selectFirst(root)
	-- v(Nov 9 console pass): a console (ten-foot UI) always counts, even before its pad reports in
	if UIS.GamepadEnabled ~= true and not DP.IsConsole then return end
	local last = UIS:GetLastInputType()
	local padLast = last and tostring(last):find("Gamepad") ~= nil
	if not (DP.IsConsole or padLast) then return end
	task.defer(function()
		-- topmost-left content button; never the full-screen backdrop, and the close X only as a last resort
		local vp = DP.Viewport
		local best, bestY, closeB = nil, math.huge, nil
		for _, d in ipairs(root:GetDescendants()) do
			if d:IsA("GuiButton") and d.Visible and d.Selectable and d.AbsoluteSize.X > 8 and d.Name ~= "Backdrop"
				and not (d.AbsoluteSize.X >= vp.X * 0.9 and d.AbsoluteSize.Y >= vp.Y * 0.9) then
				local n = string.lower(d.Name)
				if n == "close" or n == "closebutton" or n == "closebtn" or n == "x" then
					closeB = closeB or d
				else
					local y = d.AbsolutePosition.Y * 10000 + d.AbsolutePosition.X
					if y < bestY then best, bestY = d, y end
				end
			end
		end
		best = best or closeB
		if best then pcall(function() GuiService.SelectedObject = best end) end
	end)
end

function DP.clearSelectionIn(root)
	local sel = GuiService.SelectedObject
	if sel and sel:IsDescendantOf(root) then pcall(function() GuiService.SelectedObject = nil end) end
end

function DP.onChange(fn)
	task.spawn(fn, DP)
	return DP.Changed:Connect(fn)
end

-- debounced recompute
local pending = false
local lastKey = ""
function DP._schedule()
	if pending then return end
	pending = true
	task.delay(0.05, function()
		pending = false
		compute()
		local s = DP.Safe
		local key = table.concat({DP.Device, math.floor(DP.Viewport.X), math.floor(DP.Viewport.Y),
			tostring(DP.IsTouch), tostring(DP.IsGamepad), s.Left, s.Top, s.Right, s.Bottom, DP.TopInset, DP.UserScale}, "|")
		if key ~= lastKey then
			lastKey = key
			changedEvent:Fire(DP)
		end
	end)
end

compute()
if RunService:IsClient() then
	pcall(makeProbes)
	local camConn
	local function hookCam()
		if camConn then camConn:Disconnect() end
		local cam = workspace.CurrentCamera
		-- v(Nov 9 layout pass): read again 0.5 s and 1.5 s after a viewport change too (the safe-area probes settle late)
		if cam then camConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			DP._schedule()
			task.delay(0.5, DP._schedule)
			task.delay(1.5, DP._schedule)
		end) end
		DP._schedule()
	end
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(hookCam)
	hookCam()
	UIS:GetPropertyChangedSignal("TouchEnabled"):Connect(DP._schedule)
	UIS:GetPropertyChangedSignal("GamepadEnabled"):Connect(DP._schedule)
	UIS:GetPropertyChangedSignal("MouseEnabled"):Connect(DP._schedule)
	task.delay(1, function() pcall(makeProbes); DP._schedule() end)
	-- v947: re-lay out when the player picks a UI Size (DeviceLayout, DP.hud scales and SopUI panels all follow DP.Changed)
	task.spawn(function()
		local lp = Players.LocalPlayer
		while not lp do task.wait(0.1) lp = Players.LocalPlayer end
		lp:GetAttributeChangedSignal("UISize"):Connect(DP._schedule)
		if lp:GetAttribute("UISize") ~= nil then DP._schedule() end
	end)
	task.delay(4, DP._schedule)
end

return DP

--[[ PATTERN
 * HUD widgets: keep the PC design in offsets; call DP.hud(frame) on the top-level Frame. Never put a
   UIScale on a TextButton/ImageButton (UIPolishVide / HUDIconAnimator drive button UIScales).
 * Animated UIScales (pop-ins): multiply the tween targets by DP.HudScale.
 * Panels: their Heartbeat line becomes  scale = spring() * DP.panelFactor(W, H)  where W,H is the
   panel's offset size; Position.Y offset = DP.panelOffsetY(H, scale).
 * Touch buttons: size = DP.TouchSize, placed around DP.jumpRect() (see StarterPlayerScripts.DeviceLayout).
]]
````

## s0010-part-1

Path: `ReplicatedStorage/FreeRollsConfig.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `621a66a9dc86b997d76f9eb9d37107aed39992108feaee79eee3918ad21d299a`.

````lua
-- FreeRollsConfig (Tab, Nov 8 2026, SOP Test v827): settings for the Free Rolls panel (InviteRewards server + RewardsView).
-- Owner, Nov 8 11:23 AM: players who join the group AND favorite the game get 10 free rolls every day (both, not just some of the steps).
-- GroupId: paste the game's Roblox group id here (the number in roblox.com/communities/<THIS NUMBER>/name) and republish.
-- 0 = use ShopConfig.GroupId (also 0 today: the game has no group yet). While no group id is set the group step reads
-- "Group coming soon" and the claim stays locked, because BOTH steps are required.
local M = {}
M.GroupId = 0
M.Reward = 10 -- rolls per claim (same amount as before)
-- the like can't be checked by any Roblox API, so it is only asked for, never required
return M
````

## s0011-part-1

Path: `ReplicatedStorage/GameUI.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `59b3d170c52a622e61f38fd43d74b23703c4153ced8e8689f0b101b42587f068`.

````lua
--[[
	GameUI — shared premium UI design system.
	Bold saturated colors, soft depth (drop shadows), subtle gloss, smooth motion.
	Usage: local UI = require(game.ReplicatedStorage.GameUI)
	       local card = UI.card(parent, {color = UI.C.Gold, size = UDim2.fromOffset(200,240)})
--]]
local TweenService = game:GetService("TweenService")

local GameUI = {}

-- ===== PALETTE (bold, high-saturation) =====
GameUI.C = {
	Ink       = Color3.fromRGB(26, 18, 46),   -- deep purple-black outline
	White     = Color3.fromRGB(255, 255, 255),
	WinTop    = Color3.fromRGB(88, 178, 255), -- window gradient
	WinBot    = Color3.fromRGB(178, 140, 255),
	Surface   = Color3.fromRGB(255, 255, 255),
	Surface2  = Color3.fromRGB(236, 243, 255),
	Gold      = Color3.fromRGB(255, 188, 36),
	GoldHi    = Color3.fromRGB(255, 222, 112),
	Green     = Color3.fromRGB(28, 200, 92),
	GreenHi   = Color3.fromRGB(92, 236, 142),
	Red       = Color3.fromRGB(240, 58, 78),
	RedHi     = Color3.fromRGB(255, 110, 128),
	Blue      = Color3.fromRGB(46, 138, 255),
	BlueHi    = Color3.fromRGB(112, 180, 255),
	Purple    = Color3.fromRGB(150, 78, 240),
	PurpleHi  = Color3.fromRGB(186, 140, 255),
	Orange    = Color3.fromRGB(255, 138, 36),
	OrangeHi  = Color3.fromRGB(255, 182, 92),
	Pink      = Color3.fromRGB(255, 88, 150),
	PinkHi    = Color3.fromRGB(255, 140, 190),
}

function GameUI.lighten(c, amt) return c:Lerp(GameUI.C.White, amt or 0.1) end
function GameUI.darken(c, amt) return c:Lerp(GameUI.C.Ink, amt or 0.2) end

function GameUI.new(cls, props)
	local o = Instance.new(cls)
	for k, v in pairs(props or {}) do o[k] = v end
	return o
end

function GameUI.corner(p, r)
	return GameUI.new("UICorner", {CornerRadius = UDim.new(0, r or 12), Parent = p})
end

function GameUI.stroke(p, t, col)
	return GameUI.new("UIStroke", {
		Thickness = t or 3, Color = col or GameUI.C.Ink,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Round, Parent = p,
	})
end

function GameUI.textStroke(p, t, col)
	return GameUI.new("UIStroke", {
		Thickness = t or 3, Color = col or GameUI.C.Ink,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
		LineJoinMode = Enum.LineJoinMode.Round, Parent = p,
	})
end

function GameUI.grad(p, a, b, rot)
	return GameUI.new("UIGradient", {
		Color = ColorSequence.new(a, b or a), Rotation = rot or 90, Parent = p,
	})
end

-- soft drop shadow that follows the frame
function GameUI.shadow(frame, offset, transparency)
	offset = offset or 5
	local sh = GameUI.new("Frame", {
		Name = "Shadow",
		AnchorPoint = frame.AnchorPoint,
		Position = frame.Position + UDim2.fromOffset(offset, offset + 1),
		Size = frame.Size,
		BackgroundColor3 = GameUI.C.Ink,
		BackgroundTransparency = transparency or 0.74,
		BorderSizePixel = 0,
		ZIndex = math.max((frame.ZIndex or 1) - 1, 0),
		Parent = frame.Parent,
	})
	GameUI.corner(sh, 18)
	local fr = frame:FindFirstChildOfClass("UICorner")
	if fr then sh:FindFirstChildOfClass("UICorner").CornerRadius = fr.CornerRadius end
	frame:GetPropertyChangedSignal("Size"):Connect(function() sh.Size = frame.Size end)
	frame:GetPropertyChangedSignal("Position"):Connect(function()
		sh.Position = frame.Position + UDim2.fromOffset(offset, offset + 1)
	end)
	frame:GetPropertyChangedSignal("Visible"):Connect(function() sh.Visible = frame.Visible end)
	return sh
end

-- top gloss highlight strip
function GameUI.gloss(frame, transparency, radius)
	local g = GameUI.new("Frame", {
		Name = "Gloss",
		Size = UDim2.new(1, 0, 0.5, 0),
		Position = UDim2.new(0, 0, 0, 0),
		BackgroundColor3 = GameUI.C.White,
		BackgroundTransparency = transparency or 0.86,
		BorderSizePixel = 0,
		ZIndex = (frame.ZIndex or 1) + 1,
		Parent = frame,
	})
	GameUI.corner(g, radius or 12)
	GameUI.new("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, transparency or 0.86),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Parent = g,
	})
	return g
end

-- periodic shine sweep across a button
function GameUI.shine(button)
	local sh = GameUI.new("Frame", {
		Name = "Shine",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(-0.3, 0, 0.5, 0),
		Size = UDim2.new(0.35, 0, 2, 0),
		BackgroundColor3 = GameUI.C.White,
		BackgroundTransparency = 0.78,
		BorderSizePixel = 0,
		Rotation = 18,
		ZIndex = (button.ZIndex or 1) + 5,
		Parent = button,
	})
	GameUI.corner(sh, 6)
	task.spawn(function()
		while button and button.Parent do
			task.wait(math.random(28, 50) / 10)
			if not (button and button.Parent) then break end
			sh.Position = UDim2.new(-0.3, 0, 0.5, 0)
			TweenService:Create(sh, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = UDim2.new(1.3, 0, 0.5, 0),
			}):Play()
		end
	end)
	return sh
end

-- interactive hover/press scaling
function GameUI.hover(obj, base, up)
	if obj:IsA("TextButton") or obj:IsA("ImageButton") then obj.AutoButtonColor = false end
	local us = obj:FindFirstChildOfClass("UIScale") or GameUI.new("UIScale", {Scale = base or 1, Parent = obj})
	obj.MouseEnter:Connect(function()
		TweenService:Create(us, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = up or 1.05}):Play()
	end)
	obj.MouseLeave:Connect(function()
		TweenService:Create(us, TweenInfo.new(0.14, Enum.EasingStyle.Quad), {Scale = base or 1}):Play()
	end)
	obj.MouseButton1Down:Connect(function()
		TweenService:Create(us, TweenInfo.new(0.06, Enum.EasingStyle.Quad), {Scale = (base or 1) * 0.94}):Play()
	end)
	obj.MouseButton1Up:Connect(function()
		TweenService:Create(us, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = up or 1.05}):Play()
	end)
	return us
end

-- entrance pop
function GameUI.popIn(scaleObj, target)
	scaleObj.Scale = (target or 1) * 0.7
	local tw = TweenService:Create(scaleObj, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = target or 1})
	tw:Play()
	return tw
end

-- bold colored card with outline + gloss
function GameUI.card(parent, opts)
	opts = opts or {}
	local cls = opts.class or "Frame"
	local card = GameUI.new(cls, {
		Name = opts.name or "Card",
		Text = (cls == "TextButton") and "" or nil,
		Size = opts.size or UDim2.fromOffset(200, 200),
		Position = opts.position,
		AnchorPoint = opts.anchor,
		BackgroundColor3 = opts.color or GameUI.C.White,
		BorderSizePixel = 0,
		ZIndex = opts.z or 8,
		Parent = parent,
	})
	GameUI.corner(card, opts.radius or 16)
	GameUI.stroke(card, opts.strokeWidth or 4, opts.strokeColor or GameUI.C.Ink)
	if opts.color then
		GameUI.grad(card, GameUI.lighten(opts.color, 0.08), GameUI.darken(opts.color, 0.24), 90)
	end
	if opts.gloss ~= false then GameUI.gloss(card, opts.glossTrans or 0.88, opts.radius or 16) end
	return card
end

-- bold colored button with outline + gloss + shine + hover
function GameUI.button(parent, opts)
	opts = opts or {}
	local col = opts.color or GameUI.C.Green
	local b = GameUI.new("TextButton", {
		Name = opts.name or "Button",
		Size = opts.size or UDim2.fromOffset(180, 48),
		Position = opts.position,
		AnchorPoint = opts.anchor,
		BackgroundColor3 = col,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		ZIndex = opts.z or 12,
		Parent = parent,
	})
	GameUI.corner(b, opts.radius or 12)
	GameUI.stroke(b, opts.strokeWidth or 4, GameUI.C.Ink)
	GameUI.grad(b, GameUI.lighten(col, 0.16), GameUI.darken(col, 0.2), 90)
	GameUI.gloss(b, 0.82, opts.radius or 12)
	if opts.shine ~= false then GameUI.shine(b) end
	GameUI.hover(b, 1, opts.hoverScale or 1.06)
	return b
end

return GameUI
````

## s0012-part-1

Path: `ReplicatedStorage/GuiCenter.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `e29d906a1cd44c63f9e143dad9ac1edc91959a85cc73f02d3e8234a762d4a86d`.

````lua
-- GuiCenter (Tab, Nov 11 2026, task d36691c9; switch ReplicatedStorage.GuiCenterNov11)
-- ONE rule for where SOP's UI goes, shared by every screen (rules + sources: files/game/GUI_CENTER_RULES.md):
--   * a centred thing is centred on the SCREEN (not on the area under the top bar), within 1 px;
--   * it stays clear of Roblox's top bar, the notch and the home bar on BOTH sides (symmetric area), so being
--     centred and being clear never fight: if it is taller/wider than that area it is scaled down, never pushed off-centre;
--   * one size rule: design size x clamp(min(areaW / designW, areaH / designH), 0.3, cap), cap 1 on phones (never
--     bigger than designed), PanelBoost on tablets, 1..1.35 with screen height on PC, 1.45 on console;
--   * positions are measured from what the engine actually drew (AbsolutePosition/AbsoluteSize), not guessed.
-- AbsolutePosition is measured from the bottom-left of the top bar (CoreUISafeInsets origin) whatever IgnoreGuiInset
-- says (DevForum 3771408), so GC.drawn() adds GuiService:GetGuiInset() to report SCREEN pixels.
local RS = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local GC = {}

function GC.on()
	local b = RS:FindFirstChild("GuiCenterNov11")
	return b ~= nil and b:IsA("BoolValue") and b.Value == true
end

local DP = nil
pcall(function()
	local m = RS:WaitForChild("DeviceProfile", 10)
	if m then local ok, r = pcall(require, m) if ok and type(r) == "table" then DP = r end end
end)
GC.DP = DP

function GC.viewport()
	local cam = workspace.CurrentCamera
	if cam and cam.ViewportSize.X > 2 then return cam.ViewportSize end
	return (DP and DP.Viewport) or Vector2.new(1280, 720)
end

function GC.safe()
	local s = (DP and DP.Safe) or {}
	return { Left = s.Left or 0, Top = s.Top or 0, Right = s.Right or 0, Bottom = s.Bottom or 0 }
end

-- bottom edge of Roblox's top bar in screen px (58 on the current top bar; TopbarInset can read 0 on the first frame)
function GC.topbar()
	local y = (DP and DP.TopInset) or 58
	pcall(function() local tl = GuiService:GetGuiInset() if tl and tl.Y > 0 then y = math.max(y, tl.Y) end end)
	pcall(function() local r = GuiService.TopbarInset if r and r.Height > 0 then y = math.max(y, r.Max.Y) end end)
	return y
end

function GC.margin()
	if DP and DP.IsPhone then return math.max(6, DP.Margin or 6) end
	if DP and DP.IsConsole then return DP.Margin or 54 end
	return 16
end

-- shrink any box to the biggest box centred on the screen that still fits inside it
function GC.symmetric(left, top, right, bottom, vp)
	vp = vp or GC.viewport()
	local cx, cy = vp.X / 2, vp.Y / 2
	local hw = math.max(0, math.min(cx - left, right - cx))
	local hh = math.max(0, math.min(cy - top, bottom - cy))
	return cx - hw, cy - hh, cx + hw, cy + hh
end

-- the area a centred panel may use, screen px
function GC.area(m)
	local vp = GC.viewport()
	local s = GC.safe()
	m = m or GC.margin()
	local mx = (DP and DP.IsConsole) and math.max(m, math.floor(vp.X * 0.05)) or m
	local l, t, r, b = s.Left + mx, math.max(s.Top, GC.topbar()) + m, vp.X - s.Right - mx, vp.Y - s.Bottom - m - ((DP and DP.IsConsole) and 56 or 0)
	l, t, r, b = GC.symmetric(l, t, r, b, vp)
	return { left = l, top = t, right = r, bottom = b, w = r - l, h = b - t, cx = vp.X / 2, cy = vp.Y / 2 }
end

function GC.cap()
	if DP and DP.IsConsole then return 1.45 end
	if DP and DP.IsPhone then return 1 end
	if DP and DP.IsTablet then return DP.PanelBoost or 1 end
	return math.clamp(GC.viewport().Y / 1080, 1, 1.35)
end

-- the one size rule
function GC.fit(designW, designH, m)
	local a = GC.area(m)
	return math.clamp(math.min(a.w / math.max(1, designW), a.h / math.max(1, designH)), 0.3, GC.cap())
end

-- union of what is DRAWN under root (root itself included when includeSelf), clipped like the engine clips,
-- shadows/drops left out; SCREEN px; nil when nothing is drawn
local function isDrawn(o)
	if o.BackgroundTransparency < 0.95 then return true end
	if (o:IsA("ImageLabel") or o:IsA("ImageButton")) and o.Image ~= "" and o.ImageTransparency < 0.95 then return true end
	if (o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox")) and o.Text ~= "" and o.TextTransparency < 0.9 then return true end
	if o:IsA("ViewportFrame") or o:IsA("VideoFrame") then return true end
	return false
end
local function skipName(o)
	local nm = string.lower(o.Name)
	return string.find(nm, "shadow", 1, true) ~= nil or string.find(nm, "drop", 1, true) ~= nil
end
-- body = true: the panel's BODY only — pieces narrower than 30 % of the widest piece AND shorter than half the tallest (corner X
-- buttons, badges, sparkles hanging over an edge) do not count, so a close button on one corner does not pull the panel
-- off-centre (pro rule: centre the panel, let the badge overhang)
function GC.drawn(root, includeSelf, body)
	local rects = {}
	local function add(c, cx0, cy0, cx1, cy1)
		local p, sz = c.AbsolutePosition, c.AbsoluteSize
		local ax0, ay0 = math.max(p.X, cx0), math.max(p.Y, cy0)
		local ax1, ay1 = math.min(p.X + sz.X, cx1), math.min(p.Y + sz.Y, cy1)
		if ax1 - ax0 >= 2 and ay1 - ay0 >= 2 and isDrawn(c) then
			table.insert(rects, { ax0, ay0, ax1, ay1 })
		end
		if c.ClipsDescendants or c:IsA("ScrollingFrame") then
			return math.max(cx0, p.X), math.max(cy0, p.Y), math.min(cx1, p.X + sz.X), math.min(cy1, p.Y + sz.Y)
		end
		return cx0, cy0, cx1, cy1
	end
	local function walk(o, cx0, cy0, cx1, cy1)
		for _, c in ipairs(o:GetChildren()) do
			if c:IsA("GuiObject") and c.Visible and not skipName(c) then
				local a, b, cc, d = add(c, cx0, cy0, cx1, cy1)
				walk(c, a, b, cc, d)
			end
		end
	end
	local H = math.huge
	if includeSelf and root:IsA("GuiObject") then
		local a, b, c, d = add(root, -H, -H, H, H)
		walk(root, a, b, c, d)
	else
		walk(root, -H, -H, H, H)
	end
	if #rects == 0 then return nil end
	local mw, mh = 0, 0
	for _, r in ipairs(rects) do mw, mh = math.max(mw, r[3] - r[1]), math.max(mh, r[4] - r[2]) end
	local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
	for _, r in ipairs(rects) do
		if not body or (r[3] - r[1]) >= mw * 0.3 or (r[4] - r[2]) >= mh * 0.5 then
			x0, y0, x1, y1 = math.min(x0, r[1]), math.min(y0, r[2]), math.max(x1, r[3]), math.max(y1, r[4])
		end
	end
	local tl = Vector2.new(0, 0)
	pcall(function() tl = GuiService:GetGuiInset() end)
	return { x0 = x0 + tl.X, y0 = y0 + tl.Y, x1 = x1 + tl.X, y1 = y1 + tl.Y }
end

return GC
````

## s0013-part-1

Path: `ReplicatedStorage/HudPlan.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `3e617250619f39a79c161f0060d962acb7601528a8e367e49b60e3349eacad17`.

````lua
-- HudPlan (Tab, Nov 11 2026, task e3b33d95, switch ReplicatedStorage.GuiFixNov11b): the HUD's SCREEN PLAN.
-- the owner's real iPhone (v1055): the round-start card sat on the top-row buttons, the trophy on the cash, banners piled on the
-- status row, three knock-out lines stacked into the corner. Root cause: every HUD script placed itself from its own guess
-- of where the others were. This module is the one place that says where each KIND of HUD thing lives, measured from the
-- engine's real safe area (notch / Dynamic Island / home bar) and Roblox's real top bar, plus two shared lanes so banners
-- and centre pop-ups take turns / stack instead of drawing on top of each other. The owner scripts ask it; it never moves
-- anything it was not handed. Off (GuiFixNov11b false or missing) = nobody asks it = v1056 exactly.
--   P.on()                         the switch
--   P.safe()  -> x0, y0, x1, y1    the device safe area, SCREEN px (0,0 = very top-left of the screen)
--   P.band()  -> x0, y1            Roblox's top-bar row: its own buttons end at x0, the row ends at y1 (58 phone/PC, 87 console)
--   P.rect(o) -> x0, y0, x1, y1    a GuiObject's drawn rect in screen px
--   P.toLocal(gui, x, y)           screen px -> that ScreenGui's own offset px
--   P.bandItems()                  rects of our own things that live in the top-bar row (top-left strip, cash, trophy)
--   P.statusBottom()               screen y under the top-centre status (round timer / alive, or the round-start card)
--   P.join(lane, obj, prio, opts)  hand an object to a shared lane ("announce": top-centre under the status row;
--                                  "center": the middle of the screen). The lane owns its Position from then on.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local P = {}

function P.on()
	local v = RS:FindFirstChild("GuiFixNov11b")
	return v ~= nil and v:IsA("BoolValue") and v.Value == true
end

local function vp()
	local cam = workspace.CurrentCamera
	local v = cam and cam.ViewportSize or Vector2.new(1280, 720)
	if v.X < 2 or v.Y < 2 then v = Vector2.new(1280, 720) end
	return v
end
P.viewport = vp

local function insY()
	local y = 0
	pcall(function() y = GuiService:GetGuiInset().Y end)
	return y
end

function P.safe()
	local v = vp()
	local x0, y0, x1, y1 = 0, 0, v.X, v.Y
	pcall(function()
		local r = GuiService:GetInsetArea(Enum.ScreenInsets.DeviceSafeInsets)
		local iy = insY()
		if r and r.Width > 10 and r.Height > 10 then
			x0, x1 = r.Min.X, r.Max.X
			y0, y1 = r.Min.Y + iy, r.Max.Y + iy
		end
	end)
	-- an inset over 15 % of the screen is a stale read during a rotation; ignore it
	if x0 > v.X * 0.15 then x0 = 0 end
	if v.X - x1 > v.X * 0.15 then x1 = v.X end
	if v.Y - y1 > v.Y * 0.15 then y1 = v.Y end
	return math.max(0, x0), math.max(0, y0), math.min(v.X, x1), math.min(v.Y, y1)
end

function P.band()
	local x0, y1 = 214, 58
	pcall(function()
		local r = GuiService.TopbarInset
		if r and r.Height > 0 then y1 = r.Max.Y end
		if r and r.Width > 0 and r.Max.X > r.Min.X then x0 = r.Min.X end
	end)
	if y1 <= 0 then y1 = math.max(36, insY()) end
	return x0, y1
end

function P.rect(o)
	if not (o and o:IsA("GuiObject")) then return nil end
	local p, s = o.AbsolutePosition, o.AbsoluteSize
	local iy = insY()
	return p.X, p.Y + iy, p.X + s.X, p.Y + iy + s.Y
end

-- is o really on screen (itself and every ancestor visible, its ScreenGui enabled)?
function P.shown(o)
	if not (o and o.Parent) then return false end
	local x = o
	while x do
		if x:IsA("GuiObject") and not x.Visible then return false end
		if x:IsA("LayerCollector") then return x.Enabled end
		x = x.Parent
	end
	return false
end

function P.toLocal(gui, x, y)
	local o = gui.AbsolutePosition
	return x - o.X, y - (o.Y + insY())
end

local function pg()
	local lp = Players.LocalPlayer
	return lp and lp:FindFirstChildOfClass("PlayerGui")
end

-- our own things in the top-bar row (screen rects): the lobby's top-left strip, the cash box (phone) and the trophy
function P.bandItems()
	local out = {}
	local g = pg()
	if not g then return out end
	local _, by = P.band()
	local hud = g:FindFirstChild("HUD")
	if hud and hud:IsA("ScreenGui") and hud.Enabled then
		for _, n in ipairs({ "DailyRewardsButton", "IndexButton", "Icon", "CurrencyContainer" }) do
			local b = hud:FindFirstChild(n)
			if b and P.shown(b) then
				local x0, y0, x1, y1 = P.rect(b)
				if y0 < by and x1 - x0 > 4 then table.insert(out, { x0, y0, x1, y1, n }) end
			end
		end
	end
	local lb = g:FindFirstChild("SOPLeaderboardGui")
	local pill = lb and lb:FindFirstChild("BoardPill")
	if pill and P.shown(pill) then
		local x0, y0, x1, y1 = P.rect(pill)
		table.insert(out, { x0, y0, x1, y1, "BoardPill" })
	end
	return out
end

-- bottom of the top-centre status (round timer / alive pill or the round-start card), screen px; at least the top-bar row
function P.statusBottom()
	local _, by = P.band()
	local b = by
	local g = pg()
	local ru = g and g:FindFirstChild("RoundUI")
	if ru and ru:IsA("ScreenGui") and ru.Enabled then
		for _, n in ipairs({ "MatchStatusContainer", "IntermissionBar" }) do
			local o = ru:FindFirstChild(n)
			if o and P.shown(o) and o.AbsoluteSize.Y > 4 then
				local _, y0, _, y1 = P.rect(o)
				if y0 > -20 and y1 > b then b = y1 end
			end
		end
	end
	return b
end

---------------------------------------------------------------------------------------------------------------------
-- shared lanes
---------------------------------------------------------------------------------------------------------------------
local lanes = { announce = {}, center = {} }
local pending = false
local seq = 0
local function layoutLane(name)
	local L = lanes[name]
	local live = {}
	for i = #L, 1, -1 do
		local m = L[i]
		if not (m.obj and m.obj.Parent) then table.remove(L, i)
		elseif P.shown(m.obj) and m.obj.AbsoluteSize.X > 2 then table.insert(live, m) end
	end
	table.sort(live, function(a, b) if a.prio ~= b.prio then return a.prio > b.prio end return a.at > b.at end)
	local v = vp()
	local sx0, _, sx1, sy1 = P.safe()
	local cx = (sx0 + sx1) / 2
	local y
	if name == "announce" then
		y = P.statusBottom() + 6
	else
		-- the middle lane is centred on the screen's middle; members stack downward from just above it
		local total = 0
		for _, m in ipairs(live) do total += m.obj.AbsoluteSize.Y + 8 end
		y = math.max(P.statusBottom() + 6, v.Y * 0.36 - total / 2)
	end
	for i, m in ipairs(live) do
		local o = m.obj
		local gui = o:FindFirstAncestorWhichIsA("LayerCollector")
		-- size without the object's own pop-in UIScale, so a scale tween does not move its anchor
		local own = 1
		for _, c in ipairs(o:GetChildren()) do if c:IsA("UIScale") and c.Scale > 0.05 then own *= c.Scale end end
		local h = o.AbsoluteSize.Y / own
		local wdt = o.AbsoluteSize.X / own
		local ap = o.AnchorPoint
		local par = o.Parent
		-- screen top-left we want -> the object's own Position (its parent's origin, its anchor point)
		local px, py = 0, 0
		if par and par:IsA("GuiObject") then
			local a, b2 = par.AbsolutePosition.X, par.AbsolutePosition.Y + insY()
			px, py = a, b2
		elseif gui then
			local a = gui.AbsolutePosition
			px, py = a.X, a.Y + insY()
		end
		local wantX = cx
		local wantY = y + ap.Y * h
		-- UIScale on the object scales around its anchor; the anchor is what we place
		o.Position = UDim2.fromOffset(math.floor(wantX - px + (ap.X - 0.5) * wdt + 0.5), math.floor(wantY - py + 0.5))
		y += h + 6
		if i >= 3 then break end
	end
	-- the budget is 3: anything past it waits off screen until a slot frees (its owner's own fade / timer still runs)
	for i = 4, #live do live[i].obj.Position = UDim2.new(0.5, 0, 0, -400) end
end
local function schedule()
	if pending then return end
	pending = true
	task.defer(function()
		pending = false
		for n in pairs(lanes) do pcall(layoutLane, n) end
	end)
end
P.relayout = schedule

function P.join(lane, obj, prio, opts)
	if not (obj and obj:IsA("GuiObject")) then return end
	local L = lanes[lane]
	if not L then return end
	for _, m in ipairs(L) do if m.obj == obj then m.prio = prio or m.prio return end end
	seq += 1
	local m = { obj = obj, prio = prio or 0, at = seq, maxStack = opts and opts.maxStack }
	table.insert(L, m)
	for _, prop in ipairs({ "Visible", "AbsoluteSize" }) do
		obj:GetPropertyChangedSignal(prop):Connect(function()
			if prop == "Visible" and obj.Visible then seq += 1 m.at = seq end
			schedule()
		end)
	end
	local gui = obj:FindFirstAncestorWhichIsA("LayerCollector")
	if gui then gui:GetPropertyChangedSignal("Enabled"):Connect(schedule) end
	schedule()
end

-- the status row and the screen size move the announce lane too
task.spawn(function()
	if not RunService:IsClient() then return end
	local function hookCam()
		local cam = workspace.CurrentCamera
		if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(schedule) end
	end
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(hookCam)
	hookCam()
	local g = pg() or (Players.LocalPlayer and Players.LocalPlayer:WaitForChild("PlayerGui", 30))
	if not g then return end
	local function hookRU(ru)
		if not (ru and ru.Name == "RoundUI") then return end
		for _, n in ipairs({ "MatchStatusContainer", "IntermissionBar" }) do
			local o = ru:WaitForChild(n, 10)
			if o then
				o:GetPropertyChangedSignal("Visible"):Connect(schedule)
				o:GetPropertyChangedSignal("AbsoluteSize"):Connect(schedule)
			end
		end
	end
	g.ChildAdded:Connect(function(c) if c.Name == "RoundUI" then task.defer(hookRU, c) end end)
	if g:FindFirstChild("RoundUI") then task.spawn(hookRU, g.RoundUI) end
end)

return P
````

## s0014-part-1

Path: `ReplicatedStorage/IndexQuests.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `fc764e527c0f34134ce234f292e35a99f14d1266a84a808a02e74a8b696cb574`.

````lua
-- IndexQuests v1 (Gritz, Oct 31 2026): the Index "Rewards!" quest tracks, shared by IndexView (client) and IndexQuestHandler (server).
-- One card per track. Claiming a tier shows the next, bigger goal in the same card.
-- Claimed tier count per track lives in the player attribute IndexMilestone_Q_<id> (a number). DataManager already saves and loads
-- every IndexMilestone_ attribute, so no save code changes. Rewards: "cash" (coins, shown to players as Cash) or "rolls".
local Q = {}

local function c(n) return { kind = "cash", amount = n } end
local function r(n) return { kind = "rolls", amount = n } end

Q.Tracks = {
	{ id = "collect", title = "Collector", stat = "blessings", fmt = "Collect %s blessings", pal = "purple",
		goals = { 3, 6, 10, 14, 17 },
		rewards = { c(500), r(5), c(2500), r(15), c(10000) } },
	{ id = "kos", title = "Knockouts", stat = "kos", fmt = "Knock out %s players", pal = "red",
		goals = { 5, 15, 30, 50, 100, 200, 350, 500, 750, 1000 },
		rewards = { c(250), c(500), r(5), c(1500), r(10), c(4000), r(20), c(8000), r(30), c(15000) } },
	{ id = "wins", title = "Champion", stat = "wins", fmt = "Win %s rounds", pal = "gold",
		goals = { 1, 3, 5, 10, 20, 35, 50, 75, 100, 150 },
		rewards = { c(300), r(5), c(1000), r(10), c(3000), r(20), c(6000), r(30), c(12000), r(50) } },
	{ id = "rounds", title = "Survivor", stat = "rounds", fmt = "Play %s rounds", pal = "teal",
		goals = { 5, 10, 25, 50, 100, 200, 350, 500, 750, 1000 },
		rewards = { c(200), c(400), r(5), c(1200), r(10), c(3000), r(15), c(6000), r(25), c(12000) } },
	{ id = "rolls", title = "High Roller", stat = "rolls", fmt = "Roll %s times", pal = "blue",
		goals = { 10, 25, 50, 100, 250, 500, 1000, 2000 },
		rewards = { c(250), r(3), c(750), r(8), c(2500), r(15), c(7500), r(30) } },
	{ id = "time", title = "Dedicated", stat = "time", fmt = "Play for %s", pal = "sky", time = true,
		goals = { 900, 1800, 3600, 7200, 18000, 36000, 86400, 172800, 360000 },
		rewards = { c(200), r(3), c(800), r(8), c(2500), r(15), c(6000), r(25), c(15000) } },
	{ id = "falls", title = "Wipeout", stat = "deaths", fmt = "Get wiped out %s times", pal = "pink",
		goals = { 5, 10, 25, 50, 100, 250, 500, 1000 },
		rewards = { c(150), c(300), r(3), c(1000), r(8), c(3000), r(15), c(8000) } },
}

Q.ById = {}
for _, t in ipairs(Q.Tracks) do
	assert(#t.goals == #t.rewards, "IndexQuests: goals/rewards mismatch in " .. t.id)
	Q.ById[t.id] = t
end

function Q.attr(id) return "IndexMilestone_Q_" .. id end

function Q.tier(player, id)
	local v = tonumber(player:GetAttribute(Q.attr(id))) or 0
	return math.clamp(math.floor(v), 0, #Q.ById[id].goals)
end

local function comma(n)
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then out = out:sub(2) end
	return out
end
Q.comma = comma

function Q.timeText(sec)
	if sec >= 3600 then
		local h = sec / 3600
		return (h == math.floor(h) and tostring(h) or string.format("%.1f", h)) .. (h == 1 and " hour" or " hours")
	end
	return tostring(math.floor(sec / 60)) .. " minutes"
end

-- "Knock out 30 players"
function Q.questText(t, goal)
	return string.format(t.fmt, t.time and Q.timeText(goal) or comma(goal))
end

-- "+2,500 Cash" / "+10 Rolls"
function Q.rewardText(rw)
	return "+" .. comma(rw.amount) .. (rw.kind == "rolls" and (rw.amount == 1 and " Roll" or " Rolls") or " Cash")
end

-- stat reader that works on both sides (player attributes replicate; blessings count is passed in)
function Q.statValue(player, t, blessingsOwned)
	if t.stat == "blessings" then return blessingsOwned or 0 end
	if t.stat == "wins" then
		local ls = player:FindFirstChild("leaderstats")
		local w = ls and ls:FindFirstChild("Wins")
		return (w and tonumber(w.Value)) or 0
	end
	local a = ({ kos = "Eliminations", rounds = "RoundsPlayed", rolls = "TotalRolls", time = "GameTime", deaths = "Deaths" })[t.stat]
	return tonumber(a and player:GetAttribute(a)) or 0
end

return Q
````

## s0015-part-1

Path: `ReplicatedStorage/InfinitySingularityConfig.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `daf9e62f4d7f7c249297ab82936363e24db2f9d342d81b77bd6be661d3d1392b`.

````lua
-- InfinitySingularityConfig (Tab, SOP Test v389b candidate, Oct 21 2026; v389b = the owner's 9:15 + 9:19 AM changes: full charge at 4 s, pop merge, recoil, faster shot, impact flash): the numbers + pure logic of INFINITY's Q blessing,
-- "HOLLOW SINGULARITY" (the owner's spec, Oct 21 8:04 AM). Shared by the server (InfinitySingularityServer), the client
-- (InfinitySingularity) and the offline tests. Pure Luau: no services, no instances, so it is tested outside Roblox.
--   Hold Q / the BLESSING button / controller Y: he glides HOVER_HEIGHT studs up and hovers (no walking, no jumping).
--   0 - 2.5 s : crimson orb (right hand) + azure orb (left hand) spawn and grow, crackling with lightning.
--   2.5 - 4.0 s: lightning arcs pull them in toward his chest; the last 0.1 s they implode into the centre, and at 4.0 s they
--                POP into the full-size purple singularity (max size, unstable crackle, his arms jitter).
--   Past 4.0 s : stays at full charge; at AUTO_FIRE (5.5 s) it fires by itself (design choice: nobody hovers forever).
--   Let go     : fires toward the crosshair. Hitbox, impact radius, speed and knockback scale with the charge
--                (tap 6 studs of knockback -> full 30 studs). Cooldown 18 s after a shot.
--   Hit / shoved while hovering or charging: cancelled at once, orbs vanish, he drops, 4 s interrupt cooldown.
local C = {}

C.KIT = "Infinity"
C.VERSION = "v389b"
C.HOVER_HEIGHT = 4.5        -- studs up (spec: 4-5)
C.HOVER_RISE_SPEED = 14     -- studs/s: the glide up takes ~0.32 s
C.TAP_GRACE = 0.25          -- s: a press shorter than this is a TAP (exactly the tap numbers)
C.SPLIT_TIME = 2.5          -- s: two orbs until here (v389: 1.5; the owner 9:19 AM: spawn + expand 0-2.5 s)
C.IMPLODE_TIME = 0.1        -- s: the red + blue snap into the centre right before the pop at MAX_CHARGE (looks only)
C.MAX_CHARGE = 4.0          -- s: merged purple orb at full charge (v389: 2.5; the owner Oct 21 9:15 AM: "charge should be like 4 seconds")
C.AUTO_FIRE = 5.5           -- s held: fires by itself (v389: 4.0)
C.COOLDOWN = 18             -- s after a shot
C.INTERRUPT_COOLDOWN = 4    -- s after being hit / shoved mid-charge
C.SHOVE_DRIFT = 3           -- studs pushed sideways off his hover spot = shoved (backup for pushes that leave no hit record)
C.RANGE = 170               -- studs a shot flies before it fizzles
C.KNOCK_DELAY = 0.06        -- s: the impact burst + hit-flash show first, then the knockback launches (the owner 9:19 AM)
C.HIT_FLASH = 0.18          -- s: white/purple Highlight on whoever it hits
C.DRIFT_SPEED = 7           -- studs/s: after a shot he drifts back down instead of dropping

-- tap (charge 0) -> full (charge 1); linear in between
C.TAP  = { hitbox = 1.5, impact = 4,  speed = 88,  knock = 6  } -- speeds +17% vs v389 (the owner 9:19 AM: +15-20%)
C.FULL = { hitbox = 3.5, impact = 12, speed = 175, knock = 30 }
C.MAX_KNOCK = 30            -- studs: hard clamp, nobody is flung farther than this

local function clamp(x, a, b)
	if x ~= x then return a end -- NaN
	if x < a then return a elseif x > b then return b end
	return x
end
C.clamp = clamp
local function lerp(a, b, f) return a + (b - a) * f end

-- charge 0..1 from seconds held: 0 for a tap (< TAP_GRACE), then linear to 1 at MAX_CHARGE
function C.charge(held)
	return clamp(((tonumber(held) or 0) - C.TAP_GRACE) / (C.MAX_CHARGE - C.TAP_GRACE), 0, 1)
end

-- "split" (two orbs) / "merge" (pulling together) / "full" (purple orb at full power)
function C.stage(held)
	held = clamp(tonumber(held) or 0, 0, math.huge)
	if held < C.SPLIT_TIME then return "split" end
	if held < C.MAX_CHARGE then return "merge" end
	return "full"
end

-- 0..1 progress of the merge (0 until 2.5 s, 1 from 4.0 s)
function C.mergeProgress(held)
	return clamp(((tonumber(held) or 0) - C.SPLIT_TIME) / (C.MAX_CHARGE - C.SPLIT_TIME), 0, 1)
end

-- everything a shot needs, from seconds held
function C.params(held)
	local c = C.charge(held)
	local speed = lerp(C.TAP.speed, C.FULL.speed, c)
	return {
		charge = c,
		stage = C.stage(held),
		hitbox = lerp(C.TAP.hitbox, C.FULL.hitbox, c),
		impact = lerp(C.TAP.impact, C.FULL.impact, c),
		speed = speed,
		knock = math.min(lerp(C.TAP.knock, C.FULL.knock, c), C.MAX_KNOCK),
		life = C.RANGE / speed,
	}
end

-- how a knockback of `dist` studs is flown: a sideways speed for a short time, then braked (the v93 Void Pull / Magnet
-- clamp), plus a little lift. The sideways travel is speed * time = dist exactly; after the brake no sideways speed is left.
function C.knockMotion(dist)
	dist = clamp(tonumber(dist) or 0, 0, C.MAX_KNOCK)
	local speed = 40 + 1.5 * dist          -- 6 studs -> 49 studs/s, 30 studs -> 85 studs/s
	local time = dist / speed              -- 6 -> 0.12 s, 30 -> 0.35 s
	local lift = 10 + 0.9 * dist           -- 6 -> 15.4, 30 -> 37 studs/s up
	return speed, time, lift
end

-- ===== per-player state machine (the server runs exactly this; the tests drive it with fake clocks) =====
local State = {}
State.__index = State
function C.newState()
	return setmetatable({ phase = "idle", t0 = 0, readyAt = 0 }, State)
end
function State:remaining(now) return math.max(0, self.readyAt - now) end
function State:canBegin(now)
	if self.phase ~= "idle" then return false, "busy" end
	if now < self.readyAt then return false, "cooldown" end
	return true
end
function State:begin(now)
	local ok, why = self:canBegin(now)
	if not ok then return false, why end
	self.phase = "charging"
	self.t0 = now
	return true
end
function State:held(now)
	if self.phase ~= "charging" then return 0 end
	return math.max(0, now - self.t0)
end
-- let go (or auto-fire): the shot's params; starts the 18 s cooldown
function State:release(now)
	if self.phase ~= "charging" then return nil end
	local p = C.params(math.min(self:held(now), C.AUTO_FIRE))
	self.phase = "idle"
	self.readyAt = now + C.COOLDOWN
	return p
end
-- hit / shoved mid-charge: cancelled, 4 s cooldown
function State:interrupt(now)
	if self.phase ~= "charging" then return false end
	self.phase = "idle"
	self.readyAt = now + C.INTERRUPT_COOLDOWN
	return true
end
-- death / round end / morph out / left: dropped with no cooldown change
function State:cancel()
	local was = self.phase == "charging"
	self.phase = "idle"
	return was
end
-- new round: everything clear
function State:reset()
	self.phase = "idle"
	self.readyAt = 0
end
-- "autofire" once held reaches AUTO_FIRE
function State:tick(now)
	if self.phase == "charging" and self:held(now) >= C.AUTO_FIRE then return "autofire" end
	return nil
end

return C
````

## s0016-part-1

Path: `ReplicatedStorage/ItemSystem/AimCamera.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `1390c227e3543600380176e693e33a7f736579cc445d9dbfbe8649a63b36f692`.

````lua
-- AimCamera (Tab, SOP Test v359; Nov 2 2026 rework): runs right after Roblox's own camera every frame while you draw an aimed item.
-- Nov 2 2026 (the owner: "doesn't lock in on players on mobile and other devices make it a real aiming system"): it does exactly ONE
-- thing now: on touch, the thumb that holds the ITEM button turns the camera (drag it to aim) at one steady rate. There is no aim
-- assist (no slowdown near anyone, no snap, no auto-turn), no "aim-down-sights" slowdown and no low-pass smoothing: with no drag the
-- camera is left exactly as Roblox's camera put it (output turn == input turn, tested), so nothing ever moves by itself.
-- env: { camera(), active() -> bool, platform() -> "pad"|"touch"|"pc", candidates(), los() } (the last two are no longer called)
local AimCore = require(script.Parent:WaitForChild("AimCore"))

local AimCamera = {}
AimCamera.__index = AimCamera

function AimCamera.new(env)
	local self = setmetatable({ env = env }, AimCamera)
	self.lastLook = nil
	self.pendYaw, self.pendPitch = 0, 0
	self.dragYaw, self.dragPitch = 0, 0
	self.weight = 0
	self.factor = 1
	self.on = false
	return self
end

-- the thumb that holds the ITEM button moved (touch): pixels
function AimCamera:addDrag(dxPx, dyPx)
	local bd = AimCore.CONFIG.buttonDrag
	if bd.spikePx and (math.abs(dxPx) > bd.spikePx or math.abs(dyPx) > bd.spikePx) then return end -- a re-touch / palm jump
	self.dragPx = (self.dragPx or Vector2.new(0, 0)) + Vector2.new(dxPx, dyPx)
end

local function basis(pos, look)
	local up0 = Vector3.new(0, 1, 0)
	local right = look:Cross(up0)
	if right.Magnitude < 1e-4 then right = Vector3.new(1, 0, 0) end
	right = right.Unit
	local up = right:Cross(look).Unit
	return CFrame.fromMatrix(pos, right, up, -look)
end
AimCamera.basis = basis

-- point the camera along `look`, orbiting the focus point it already had (keeps the same distance / shoulder offset)
function AimCamera:write(cam, look)
	local cf = cam.CFrame
	local pos = cf.Position
	local focus = cam.Focus and cam.Focus.Position or pos
	local dist = (pos - focus).Magnitude
	local newPos = dist > 0.6 and (focus - look * dist) or pos
	cam.CFrame = basis(newPos, look)
end

function AimCamera:reset(cam)
	-- whatever turn is still being smoothed is applied in one go, so nothing the player asked for is lost
	if cam and self.lastLook and (math.abs(self.pendYaw) > 1e-6 or math.abs(self.pendPitch) > 1e-6) then
		local look = AimCore.applyRotation(cam.CFrame.LookVector, self.pendYaw, self.pendPitch)
		pcall(function() self:write(cam, look) end)
	end
	self.lastLook = nil
	self.pendYaw, self.pendPitch = 0, 0
	self.dragYaw, self.dragPitch = 0, 0
	self.dragPx = nil
	self.weight, self.factor, self.on = 0, 1, false
end

-- every frame (after the camera): returns weight (always 0: no assist), factor (always 1)
function AimCamera:step(dt)
	local env = self.env
	local cam = env.camera()
	if not cam or not env.active() or (cam.CameraType ~= nil and cam.CameraType ~= Enum.CameraType.Custom) then
		if self.on or self.lastLook then self:reset(cam) end
		return 0, 1
	end
	self.on = true
	local look = cam.CFrame.LookVector
	self.weight, self.factor = 0, 1
	if self.dragPx then -- the ITEM-button thumb's drag since last frame: one constant rate (no acceleration, no smoothing)
		local px = self.dragPx
		self.dragPx = nil
		local dy, dp = AimCore.buttonDragToTurn(px.X, px.Y, AimCore.CONFIG, 1)
		if math.abs(dy) + math.abs(dp) > 0 then
			look = AimCore.applyRotation(look, dy, dp)
			self:write(cam, look)
		end
	end
	self.lastLook = look
	return 0, 1
end

return AimCamera
````

## s0017-part-1

Path: `ReplicatedStorage/ItemSystem/AimController.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `ae54ef3d1aa2741699f20774e38842e0cdd006c2ed0133e0c74a2ca1755e4cf0`.

````lua
local ItemInputMode=require(script.Parent:WaitForChild("ItemAimInputMode"))
local AimFeel=require(script.Parent:WaitForChild("AimFeelCore"))
-- AimController (Tab, v96 item overhaul; REAL AIM rework, overnight Nov 2 2026): the ONE aiming system every ranged / throwable item
-- shares, built the way the Bow aims. the owner (Nov 1, 10:56 PM): "every crosshair and aiming system should be like the bow system with
-- some exceptions for like example the firework launcher or other shi where u throw it ... fix it so its much more smooth and doesn't
-- lock in on players on mobile and other devices make it a real aiming system bro no dumb shi".
--   * AIM = the crosshair (AimCrosshair): the screen centre on touch, controller and shift lock; the cursor on a free PC mouse.
--   * The shot ray-casts from the CAMERA through that screen point (starting at your character's depth, so a wall or pillar behind
--     you never eats the shot) and the projectile flies from your hand toward the point it hits. Ballistics.aimDir solves the launch
--     so a straight shot (Bow, Hookshot, Swap Blaster, Freeze Ray, Rubber Ball) lands ON the crosshair; thrown things keep a real lob.
--   * Straight shots show the crosshair (+ a charge ring that fills, gold when full) and a small white hit dot. Thrown things
--     (Fireball, Black Hole Bomb, Banana Peel, Launch Pad, Jelly Wall, Mirror Decoy, Firework Rocket) also show ONE clean preview:
--     a thin white dotted arc along the exact path the server flies + a small landing ring at the real effect size.
--   * NO aim assist: no snap, no slowdown, no auto-turn, no target pick. The camera never moves by itself; the character's yaw eases
--     to the aim (no per-frame snap, no 180-degree flips).
-- Usage (unchanged): local aim = AimController.new(def, getOrigin, id) ; aim:begin() ; aim:update() every frame ;
--   aim:release() -> origin, dir, charge ; aim:cancel()
-- New helpers for other scripts: AimController.aimRay(), AimController.aimDirFrom(origin, def?), AimController.style(def, id)
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Ballistics = require(script.Parent:WaitForChild("Ballistics"))
local AimCore = require(script.Parent:WaitForChild("AimCore")) -- v359
local AimIndicators = require(script.Parent:WaitForChild("AimIndicators")) -- v359
local AimCrosshair = nil
pcall(function() AimCrosshair = require(script.Parent:WaitForChild("AimCrosshair", 5)) end)

local AimController = {}
AimController.__index = AimController

local SHOULDER = Vector3.new(1.7, 0.35, 0)
local FOV_DROP = 5

local player = Players.LocalPlayer

function AimController.new(def, getOrigin, id)
	local self = setmetatable({}, AimController)
	self.def = def
	self.id = id -- the item id picks its aim look (AimCore.INDICATORS)
	self.getOrigin = getOrigin
	self.charging = false
	self.charge = 0
	return self
end

local function castParams()
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { Workspace.CurrentCamera }
	if player.Character then table.insert(ex, player.Character) end
	local pf = Workspace:FindFirstChild("SOPProjectiles")
	if pf then table.insert(ex, pf) end
	local fx = Workspace:FindFirstChild("SOPItemFX")
	if fx then table.insert(ex, fx) end
	p.FilterDescendantsInstances = ex
	p.IgnoreWater = true
	return p
end
AimController.castParams = castParams

-- the screen point you aim with: the mouse cursor on a free PC mouse, the screen centre on touch, gamepad, shift lock and
-- first person. (v196 override kept for old callers: {x, y} = a screen point, {world} = a fixed world point)
local override = nil
function AimController.setOverride(o) override = o end
function AimController.hasOverride() return override ~= nil end
local function padInput()
	local ok, lit = pcall(function() return UserInputService:GetLastInputType() end)
	return ok and string.find(tostring(lit), "Gamepad", 1, true) ~= nil
end
AimController.padInput = padInput
function AimController.freeMouse()
	local flag=game:GetService("ReplicatedStorage"):FindFirstChild("ItemFeelCandidate")
 if flag and flag.Value then return ItemInputMode.freeMouse(UserInputService)end
 return not padInput() and UserInputService.MouseEnabled and not UserInputService.TouchEnabled
		and UserInputService.MouseBehavior ~= Enum.MouseBehavior.LockCenter
end
function AimController.screenPoint()
	local cam = Workspace.CurrentCamera
	local vp = cam.ViewportSize
	if override and override.x then return override.x, override.y, true end
	if AimController.freeMouse() then
		local m = UserInputService:GetMouseLocation()
		return m.X, m.Y, false
	end
	return vp.X / 2, vp.Y / 2, true
end

local function isCharacterPart(inst)
	local m = inst and inst:FindFirstAncestorOfClass("Model")
	return m ~= nil and m:FindFirstChildOfClass("Humanoid") ~= nil
end
AimController.isCharacterPart = isCharacterPart

-- the camera ray through the crosshair. Its cast starts at your character's depth along the ray (minus a little), so nothing
-- between the camera and you (a pillar behind you, a wall you back into) is ever "what you aim at".
function AimController.aimRay()
	local cam = Workspace.CurrentCamera
	local sx, sy = AimController.screenPoint()
	local ray = cam:ViewportPointToRay(sx, sy)
	local dir = ray.Direction.Unit
	local start = ray.Origin
	local char = player.Character
	local head = char and (char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart"))
	if head then
		local along = (head.Position - ray.Origin):Dot(dir)
		if along > 1.5 then start = ray.Origin + dir * (along - 1.5) end
	end
	return ray, start, dir
end

-- where you are aiming in the world: the first thing the crosshair ray hits (def lets an arcing item aim at a sensible
-- distance when the ray hits sky). Returns point, ray (the camera's own ray), overridden
local NO_HIT_RANGE = 80
function AimController.aimPoint(params, def)
	local cam = Workspace.CurrentCamera
	if override and override.world then
		local o = cam.CFrame.Position
		local d = override.world - o
		return override.world, { Origin = o, Direction = d.Magnitude > 1e-3 and d.Unit or cam.CFrame.LookVector }, true
	end
	local ray, start, dir = AimController.aimRay()
	params = params or castParams()
	local res = Workspace:Raycast(start, dir * 1000, params)
	if res then return res.Position, ray, false, res end
	local far = (def and def.proj and (def.proj.gravity or 0) > 1e-3) and NO_HIT_RANGE or 1000
	return start + dir * far, ray, false
end

-- the unit direction from `origin` (your hand / head / root) to the point under the crosshair (lab items and new items use it)
function AimController.aimDirFrom(origin, def)
	local target, ray = AimController.aimPoint(nil, def)
	local d = target - origin
	if d.Magnitude < 1 then return ray.Direction.Unit, target end
	return d.Unit, target
end

-- "straight" | "arc" | "none" (AimCore.styleFor)
function AimController.style(def, id) return AimCore.styleFor(id or (def and def.id), def) end

-- the camera's resting FOV / offset, read only when no aim ease is moving them (so quick re-draws never drift them)
local baseFov, baseOffset, settleAt = nil, nil, 0

-- feel2 (Nov 2 2026, "much more smooth"): the over-the-shoulder shift while drawing is eased every frame in CAMERA space.
-- Before, it was a 0.18 s tween of Humanoid.CameraOffset, which Roblox applies in the ROOT's space: while the body was still
-- easing round after a quick turn, the camera slid sideways on its own and the crosshair point drifted. Now the shift is
-- always "to the camera's right", so turning the body never moves the camera, and it eases in/out with a smoothstep
-- (0.3 s in, 0.25 s out), so the draw never snaps. A free PC mouse gets no shift and no zoom (the world must not slide
-- under the cursor).
local SH_IN, SH_OUT = 0.3, 0.25
local sh = { p = 0, want = 0, hum = nil, bound = false }
local RunService = game:GetService("RunService")
local function shoulderVec(hum, k)
	local char = hum and hum.Parent
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local cam = Workspace.CurrentCamera
	if not root or not cam then return Vector3.zero end
	local r = cam.CFrame.RightVector
	r = Vector3.new(r.X, 0, r.Z)
	r = r.Magnitude > 1e-3 and r.Unit or Vector3.new(1, 0, 0)
	local world = r * (SHOULDER.X * k) + Vector3.new(0, SHOULDER.Y * k, 0)
	return root.CFrame:VectorToObjectSpace(world)
end
function AimController._shoulderStep(dt)
	local hum = sh.hum
	if not hum or not hum.Parent or (hum.Health or 0) <= 0 then
		sh.p, sh.want, sh.hum = 0, 0, nil
		return false
	end
	dt = math.clamp(dt or 0, 0, 0.1)
	-- first person (zoomed all the way in): no shoulder shift (it would put the view beside your own head); eases out/in
	local cam = Workspace.CurrentCamera
	local want = sh.want
	if cam and cam.Focus and (cam.CFrame.Position - cam.Focus.Position).Magnitude < 1.5 then want = 0 end
	if want > sh.p then sh.p = math.min(want, sh.p + dt / SH_IN) elseif want < sh.p then sh.p = math.max(want, sh.p - dt / SH_OUT) end
	local k = sh.p * sh.p * (3 - 2 * sh.p) -- smoothstep: starts and ends at rest, no jolt
	if sh.p <= 0 and sh.want <= 0 then
		hum.CameraOffset = baseOffset or Vector3.zero
		sh.hum = nil
		return false
	end
	hum.CameraOffset = (baseOffset or Vector3.zero) + shoulderVec(hum, k)
	return true
end
AimController._sh = sh
local function shoulderBind()
	if sh.bound then return end
	sh.bound = true
	local function step(dt) pcall(AimController._shoulderStep, dt) end
	-- just BEFORE Roblox's camera, so the camera uses this frame's shift
	if not pcall(function() RunService:BindToRenderStep("SOPAimShoulder", Enum.RenderPriority.Camera.Value - 1, step) end) then
		RunService.RenderStepped:Connect(step)
	end
end

function AimController:begin()
	if self.charging then return end
	self.charging = true
	self.t0 = os.clock()
	self.charge = 0
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	self.hum = hum
	local cam = Workspace.CurrentCamera
	local settled = os.clock() >= settleAt
	if settled or not baseFov then baseFov = cam.FieldOfView end
	local free = AimController.freeMouse()
	if hum then
		if sh.hum ~= hum or sh.p <= 0 then baseOffset = hum.CameraOffset; sh.p = (sh.hum == hum) and sh.p or 0 end
		self.prevAuto = hum.AutoRotate
		hum.AutoRotate = false
		sh.hum = hum
		sh.want = free and 0 or 1
		shoulderBind()
	end
	if self.fovTween then self.fovTween:Cancel() end
	-- a small zoom while drawing, only when the aim is the screen centre (a zoom would slide the world under a free mouse cursor);
	-- a gentle sine ease that finishes a little before full draw (no snap at the start, no lurch at the end)
	if not free then
		local t = math.clamp((self.def.chargeTime or 0.6) * 0.85, 0.3, 0.8)
		self.fovTween = TweenService:Create(cam, TweenInfo.new(t, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { FieldOfView = baseFov - FOV_DROP })
		self.fovTween:Play()
	end
	settleAt = math.huge
	self.lastT = os.clock()
	self.spec = AimCore.indicatorFor(self.id or (self.def and self.def.id), self.def)
	-- the crosshair ring shows the draw for items that really charge (a 0.1 s "tap" item has nothing to fill)
	self.showRing = (self.def.chargeTime or 0) >= 0.25 and (self.def.minCharge or 0) < 1
end

function AimController:_restore()
	local hum = self.hum
	if hum and hum.Parent then
		if sh.hum == hum then sh.want = 0 end -- eases back out (camera space), then the resting offset is put back exactly
		if self.prevAuto ~= nil then hum.AutoRotate = self.prevAuto end
	end
	local cam = Workspace.CurrentCamera
	if self.fovTween then self.fovTween:Cancel() end
	if baseFov then
		self.fovTween = TweenService:Create(cam, TweenInfo.new(SH_OUT, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { FieldOfView = baseFov })
		self.fovTween:Play()
	end
	settleAt = os.clock() + 0.3
	AimIndicators.hide()
	if AimCrosshair then AimCrosshair.setCharge("AimController", nil) end
end

-- the body's yaw eases toward the aim: exponential, wrapped (no 180-degree snap, no jitter), only ever a yaw (never tilts you)
local function wrap(a)
	while a > math.pi do a -= 2 * math.pi end
	while a < -math.pi do a += 2 * math.pi end
	return a
end
function AimController.turnStep(curLook, wantLook, dt, tau)
	local cy = math.atan2(-curLook.X, -curLook.Z)
	local wy = math.atan2(-wantLook.X, -wantLook.Z)
	local k = (tau and tau > 0) and (1 - math.exp(-math.max(dt, 0) / tau)) or 1
	return wrap(cy + wrap(wy - cy) * k)
end

-- returns origin, dir, charge for the current frame (also draws the aim look)
function AimController:update()
	if not self.charging then return nil end
	local def = self.def
	self.charge = math.clamp((os.clock() - self.t0) / (def.chargeTime or 0.6), 0, 1)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return nil end
	local tnow = os.clock()
	local dt = math.clamp(tnow - (self.lastT or tnow), 0, 0.1)
	self.lastT = tnow
	local params = castParams()
	local target, ray = AimController.aimPoint(params, def)
	local look = ray.Direction.Unit
	local flat = Vector3.new(look.X, 0, look.Z)
	-- the body faces where you aim, smoothly (never while knocked flat / seated: that would fight the physics)
	local hum = self.hum
	local limp = hum ~= nil and (hum.PlatformStand == true or hum.Sit == true)
	if flat.Magnitude > 0.05 and not limp then
		local lv = root.CFrame.LookVector
		local curF = Vector3.new(lv.X, 0, lv.Z)
		local yaw
		if curF.Magnitude > 0.05 then yaw = AimController.turnStep(curF.Unit, flat.Unit, dt, AimCore.CONFIG.bodyTurnTau)
		else yaw = math.atan2(-flat.X, -flat.Z) end
		root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, yaw, 0)
	end
	local origin = self.getOrigin()
	local charge = math.max(self.charge, def.minCharge or 0)
	local speed = Ballistics.speedFor(def.proj, charge)
	-- the launch solves for the crosshair point (straight items land ON it; throws keep their lob, proj.assist)
	local dir = (target - origin).Magnitude >= 1 and Ballistics.aimDir(def.proj, origin, target, speed, override and override.assist) or look
	dir = (dir or look).Unit
	local v0 = dir * speed
	local spec = self.spec or AimCore.indicatorFor(self.id or def.id, def)
	self.spec = spec
	local full = self.charge >= 1
	if AimCrosshair then AimCrosshair.setCharge("AimController", self.showRing and self.charge or nil) end
	if AimFeel.on() and (spec.type=="arc" or spec.type=="wall" or spec.type=="path") then params.IgnoreWater=false end
	local pts, hitPos, normal, hitInst, water = AimIndicators.samplePath(origin, v0, def.proj.gravity or 0, Ballistics.pathLife(def.proj, v0), params, def.proj.path and def.proj or nil)
	self.lastDraw = { spec = spec, hitPos = hitPos }
	AimIndicators.draw(spec, {
		origin = origin, points = pts, hitPos = hitPos, hitNormal = normal or Vector3.new(0, 1, 0),
		full = full, drawCharge = self.showRing and self.charge or nil, water=water, hitInst=hitInst, ground = root.Position - Vector3.new(0, 2.9, 0), look = flat.Magnitude > 0.05 and flat.Unit or nil,
	})
	return origin, dir, charge
end

function AimController:release()
	if not self.charging then return nil end
	local origin, dir, charge = self:update()
	self.charging = false
	self:_restore()
	return origin, dir, charge
end

function AimController:cancel()
	if not self.charging then return end
	self.charging = false
	self:_restore()
end

return AimController
````

## s0018-part-1

Path: `ReplicatedStorage/ItemSystem/AimCore.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `c5a0fb9f2bbc468ad9331216951007474e5e826d371b2ab9f711ed881de6ab4c`.

````lua
-- AimCore (Tab, SOP Test v359, Oct 20 2026; REAL AIM rework, overnight Nov 2 2026): the shared brain of the aiming system.
-- the owner (Nov 1, 10:56 PM): "every crosshair and aiming system should be like the bow system with some exceptions for like example the
-- firework launcher or other shi where u throw it ... fix it so its much more smooth and doesn't lock in on players on mobile and
-- other devices make it a real aiming system bro no dumb shi".
-- What this gives every aimed item (AimController, AimCamera, AimIndicators, AimCrosshair):
--   * NO AIM ASSIST OF ANY KIND on any device: the v359 slowdown ("friction") near enemies is gone, there is no snap, no auto-turn
--     and no cone target pick. bestTarget() always answers "nobody" and frictionFactor() is always 1 (kept only so old callers
--     still load). The camera only ever turns by the player's own input.
--   * STEADY LOOK while aiming: no "aim-down-sights" slowdown (that was a sudden speed change when you started drawing), no touch
--     low-pass (it felt floaty / laggy), no drag acceleration: the ITEM-button thumb turns the camera at one constant rate.
--   * ONE look per item family (AimCore.indicatorFor -> spec.type):
--       "crosshair" = straight shots (the Bow and everything aimed like it): crosshair + a small white hit dot, nothing else;
--       "arc"       = thrown things (Fireball, Black Hole Bomb, Banana Peel, Launch Pad, Mirror Decoy, Firework Rocket ...): a thin
--                     white dotted arc + a small landing ring at the real effect size (gold at full charge);
--       "wall"      = the arc + a thin bar where the Jelly Wall stands;
--       ground helpers for melee / lab items (ring / shortfat / dash / cone) are thin white outlines, never coloured bands.
-- ALL the numbers live in AimCore.CONFIG below.
local AimCore = {}

AimCore.CONFIG = {
	-- Nov 2 2026: aim assist is OFF on every device (strength 0 everywhere, and the code paths below return "no target" anyway).
	assist = {
		pad   = { strength = 0, innerDeg = 0, outerDeg = 0, awayScale = 0, range = 0, fadeFrom = 0, minDist = 0 },
		touch = { strength = 0, innerDeg = 0, outerDeg = 0, awayScale = 0, range = 0, fadeFrom = 0, minDist = 0 },
		pc    = { strength = 0, innerDeg = 0, outerDeg = 0, awayScale = 0, range = 0, fadeFrom = 0, minDist = 0 },
	},
	minFactor = 1,         -- the look speed is never changed by the aim system
	bodyRadius = 1.5,      -- studs: the body's half-width
	aimHeight = 0.6,       -- studs above the root part: the middle of the chest
	rampIn = 0.12,
	rampOut = 0.20,
	aimScale = { pad = 1, touch = 1, pc = 1 },   -- Nov 2: no slowdown while drawing (steady sensitivity, no sudden speed change)
	smoothTau = { pad = 0, touch = 0, pc = 0 },  -- Nov 2: no low-pass (it made touch aim feel floaty / laggy)
	buttonDrag = { yawDegPerPx = 0.30, pitchDegPerPx = 0.24, deadzonePx = 0, spikePx = 120, -- the thumb that holds the ITEM button
		slowPxPerS = 300, fastPxPerS = 1500, slowMul = 1, fastMul = 1 }, -- Nov 2: constant rate (no acceleration)
	touchHoldT = 0.12,     -- s: a finger held still this long on the world starts a draw
	touchTapMove = 10,     -- px: a finger that moves more than this before the hold is a camera drag, never a shot
	pitchLimit = 80,       -- degrees up/down (Roblox's own camera limit)
	bodyTurnTau = 0.08,    -- s: the character's yaw eases to the aim (no snap, no per-frame jitter)
	reticleAssistTint = nil, -- Nov 2: the crosshair never changes colour on people (that was an assist tell)
	dotSpacing = 1.6,      -- studs between the dots of a thrown item's arc preview
	dotSize = 0.2,         -- studs: one arc dot
	hitDot = 0.32,         -- studs: the hit dot of a straight shot
}

-- ===== platform =====
-- lastInput: Enum.UserInputType (or its name); centred: is the aim point the middle of the screen (always on touch / pad)
function AimCore.platform(lastInput, touchEnabled, mouseEnabled)
	local s = tostring(lastInput or "")
	if string.find(s, "Gamepad", 1, true) then return "pad" end
	if string.find(s, "Touch", 1, true) then return "touch" end
	if touchEnabled and not mouseEnabled then return "touch" end
	return "pc"
end

-- ===== small maths =====
local function clamp(x, a, b) if x < a then return a elseif x > b then return b end return x end
local function smoothstep(e0, e1, x)
	if e1 <= e0 then return x <= e0 and 1 or 0 end
	local t = clamp((x - e0) / (e1 - e0), 0, 1)
	return t * t * (3 - 2 * t)
end
AimCore.clamp = clamp

-- yaw (radians, 0 = looking down -Z) and pitch (radians, + = up) of a unit look vector
function AimCore.yawPitch(look)
	local m = look.Magnitude
	if m < 1e-6 then return 0, 0 end
	local l = look / m
	return math.atan2(-l.X, -l.Z), math.asin(clamp(l.Y, -1, 1))
end
function AimCore.lookFrom(yaw, pitch)
	local cp = math.cos(pitch)
	return Vector3.new(-math.sin(yaw) * cp, math.sin(pitch), -math.cos(yaw) * cp)
end
local function wrap(a)
	while a > math.pi do a -= 2 * math.pi end
	while a < -math.pi do a += 2 * math.pi end
	return a
end
-- how far (yaw, pitch) the look turned from `from` to `to`
function AimCore.angleDelta(from, to)
	local y0, p0 = AimCore.yawPitch(from)
	local y1, p1 = AimCore.yawPitch(to)
	return wrap(y1 - y0), p1 - p0
end
function AimCore.applyRotation(from, dyaw, dpitch, pitchLimitDeg)
	local y, p = AimCore.yawPitch(from)
	local lim = math.rad(pitchLimitDeg or AimCore.CONFIG.pitchLimit)
	return AimCore.lookFrom(wrap(y + dyaw), clamp(p + dpitch, -lim, lim))
end
function AimCore.angleBetween(a, b)
	local ma, mb = a.Magnitude, b.Magnitude
	if ma < 1e-6 or mb < 1e-6 then return math.pi end
	return math.acos(clamp(a:Dot(b) / (ma * mb), -1, 1))
end

-- ===== assist =====
-- weight 0..1 for one target: 1 = the crosshair is on their body (plus innerDeg), fading to 0 at outerDeg past the body edge
function AimCore.targetWeight(_cfgP, _angDeg, _dist, _bodyRadius)
	return 0 -- Nov 2 2026: no aim assist
end

-- candidates: { { pos = Vector3, model = any }, ... } (already only enemies: AimCore.collect); los(origin, pos, model) -> bool
-- returns weight, bestCandidate, angleDeg
function AimCore.bestTarget(_origin, _look, _candidates, _platform, _los, _cfg)
	return 0, nil, nil -- Nov 2 2026: no aim assist: nobody is ever "the target"
end

-- eases the live weight toward the target weight (in fast, out slower)
function AimCore.ramp(cur, target, dt, cfg)
	cfg = cfg or AimCore.CONFIG
	local tau = target > cur and cfg.rampIn or cfg.rampOut
	if tau <= 0 then return target end
	return cur + (target - cur) * (1 - math.exp(-math.max(dt, 0) / tau))
end

-- the look-speed multiplier (minFactor..1). away = this frame's turn moves the crosshair away from the target
function AimCore.frictionFactor(_platform, _weight, _away, _cfg)
	return 1 -- Nov 2 2026: the look speed is never scaled
end

-- exponential smoothing of a pending turn: returns (applyNow, stillPending)
function AimCore.smooth(pending, dt, tau)
	if not tau or tau <= 0 then return pending, 0 end
	local a = 1 - math.exp(-math.max(dt, 0) / tau)
	local now = pending * a
	return now, pending - now
end

-- thumb drag on the ITEM button -> (dyaw, dpitch) radians (drag right = turn right, drag up = look up)
function AimCore.buttonDragToTurn(dxPx, dyPx, cfg, mul)
	cfg = cfg or AimCore.CONFIG
	local bd = cfg.buttonDrag
	if bd.spikePx and (math.abs(dxPx) > bd.spikePx or math.abs(dyPx) > bd.spikePx) then return 0, 0 end -- a re-touch / palm jump
	mul = mul or 1
	local dz = bd.deadzonePx or 0
	local function dzf(v) if math.abs(v) <= dz then return 0 end return v - dz * (v > 0 and 1 or -1) end
	return -math.rad(dzf(dxPx) * bd.yawDegPerPx * mul), -math.rad(dzf(dyPx) * bd.pitchDegPerPx * mul)
end
-- drag speed (px/s) -> multiplier: slowMul under slowPxPerS, fastMul over fastPxPerS, linear between
function AimCore.dragAccel(_pxPerS, _cfg)
	return 1 -- Nov 2 2026: one constant drag rate (no acceleration curve)
end

-- ===== who counts as an enemy =====
-- env: { players = {...}, me = LocalPlayer, bots = {models} } ; returns { {pos, model} }
function AimCore.collect(playersList, me, botModels, cfg)
	cfg = cfg or AimCore.CONFIG
	local out = {}
	local function add(model)
		if not model then return end
		local root = model:FindFirstChild("HumanoidRootPart")
		local hum = model:FindFirstChildOfClass("Humanoid")
		if root and hum and hum.Health > 0 then
			table.insert(out, { pos = root.Position + Vector3.new(0, cfg.aimHeight, 0), model = model })
		end
	end
	for _, p in ipairs(playersList or {}) do
		if p ~= me and p.Character and p:GetAttribute("InRound") == true then
			local mate = me and p.Team ~= nil and me.Team ~= nil and p.Team == me.Team and not p.Neutral and not me.Neutral
			if not mate then add(p.Character) end
		end
	end
	local myChar = me and me.Character
	for _, m in ipairs(botModels or {}) do
		if m ~= myChar then add(m) end
	end
	return out
end

-- ===== aim indicators (data-driven) =====
-- Nov 2 2026 (the owner: "the ones with purple lines ... is horrible ... should be like the bow"): every aimed item now uses one of
-- a few CLEAN looks, all white (gold at full charge, grey on cooldown); per-item colours / fat bands are gone.
--   "crosshair" : straight shots: the screen crosshair (AimCrosshair) + a small white dot where the shot will hit
--   "arc"       : thrown things: thin white dotted arc along the real Ballistics path + a small landing ring (radius = effect size)
--   "wall"      : the arc + a thin bar across the landing spot (Jelly Wall: the wall's real width)
--   "path"      : the Boomerang's out-and-back loop as dots
--   "ring" / "shortfat" / "dash" / "cone" : ground helpers for melee / lab items, drawn as thin white outlines
-- Legacy names still accepted (an old def.aim or an old caller): line / thickline / star / bounce -> crosshair, lob / decoy -> arc,
-- target -> crosshair (no target highlight any more).
AimCore.TYPES = { crosshair = true, arc = true, wall = true, path = true, ring = true, shortfat = true, dash = true, cone = true }
AimCore.LEGACY = { line = "crosshair", thickline = "crosshair", star = "crosshair", bounce = "crosshair", target = "crosshair",
	lob = "arc", decoy = "arc" }
local WHITE = Color3 and Color3.new(1, 1, 1) or nil
local GOLD = Color3 and Color3.fromRGB(255, 214, 90) or nil
AimCore.WHITE, AimCore.GOLD = WHITE, GOLD
AimCore.INDICATORS = {
	-- STRAIGHT (like the Bow): crosshair + hit dot
	Longbow       = { type = "crosshair" },
	Hookshot      = { type = "crosshair" },
	SwapBlaster   = { type = "crosshair" },
	FreezeRay     = { type = "crosshair" },
	RubberBall    = { type = "crosshair" },
	ShadowKnife   = { type = "crosshair" }, -- the kunai flies straight where you aim
	BubbleWand    = { type = "crosshair" },
	-- THROWN (the exceptions the owner named): dotted arc + landing ring at the real effect size
	Fireball      = { type = "arc", radius = "blastRadius" },
	BlackHoleBomb = { type = "arc", radius = "pullRadius" },
	BananaPeel    = { type = "arc", radius = "place.radius" },
	LaunchPad     = { type = "arc", radius = "place.radius" },
	FireworkRocket = { type = "arc", radius = "proj.armLen" }, -- the "firework launcher": its flight + where the star bursts
	MirrorDecoy   = { type = "arc", radius = 1.4 },
	JellyWall     = { type = "wall", radius = 1.2, length = "proj.wallW" },
	-- ground helpers (melee / lab), thin white outlines
	SpringGlove   = { type = "shortfat", width = 2.6, length = "lab.reach" },
	CometGauntlet = { type = "dash", width = 3, radius = 2.2 },
	SlamHammer    = { type = "ring", radius = 8 },
	TideWave      = { type = "ring", radius = "range" }, -- Nov 5: the wave slams 14 studs, every side (its real range)
}
AimCore.MELEE_ROOT_SLACK = 2.5 -- mirrors ItemHandler melee: inRadius(root, def.range + 2.5)
-- reads "blastRadius" / "place.radius" / numbers from the item's own numbers (so the circle is always the real size)
local function lookup(def, key)
	if type(key) == "number" then return key end
	if type(key) ~= "string" or not def then return nil end
	if key == "coneDeg2" then return def.coneDeg and def.coneDeg * 2 or nil end
	if key == "range" then return def.range end
	local a, b = string.match(key, "^(%w+)%.(%w+)$")
	if a then return def[a] and def[a][b] or nil end
	return (def.proj and def.proj[key]) or def[key]
end
AimCore.lookup = lookup

-- the aim STYLE of an item: "straight" (crosshair), "arc" (thrown), or "none" (no aim: self / meter / melee items)
function AimCore.styleFor(id, def)
	if def and def.aimStyle then return def.aimStyle end
	local e = AimCore.INDICATORS[id]
	local t = e and e.type
	if t == "arc" or t == "wall" or t == "path" then return "arc" end
	if t == "crosshair" then return "straight" end
	if not def then return "none" end
	if def.kind == "throw" then return "arc" end
	if def.kind == "charge" or def.kind == "target" then
		if def.proj and def.proj.path then return "arc" end
		return "straight"
	end
	if def.kind == "lab" then return "straight" end -- lab items aim where the crosshair is (their own scripts read AimController)
	return "none"
end

-- the indicator spec for an item: its own entry, or a sensible default from how it flies
function AimCore.indicatorFor(id, def)
	local e = AimCore.INDICATORS[id] or (def and def.aim)
	local spec = {}
	if e then for k, v in pairs(e) do spec[k] = v end end
	if spec.type and AimCore.LEGACY[spec.type] then spec.type = AimCore.LEGACY[spec.type] end
	if def and def.aimStyle == "arc" and spec.type == nil then spec.type = "arc" end
	if def and def.aimStyle == "straight" and spec.type == nil then spec.type = "crosshair" end
	if not spec.type then
		local proj = def and def.proj
		if proj and proj.path then spec.type = "path"
		elseif def and def.kind == "throw" then spec.type = "arc"
		else spec.type = "crosshair" end
	end
	if not AimCore.TYPES[spec.type] then spec.type = "crosshair" end
	local r = lookup(def, spec.radius)
	spec.radius = r or (spec.type == "arc" and 1.6) or (spec.type == "wall" and 1.2) or (spec.type == "ring" and 8) or 0.8
	spec.length = lookup(def, spec.length) or spec.length
	spec.angle = lookup(def, spec.angle) or spec.angle or 30
	spec.width = spec.width or ((spec.type == "shortfat" and 2.2) or (spec.type == "dash" and 1.0) or 0.2)
	-- one look for everything: white, gold at full charge (callers may set spec.color to grey while the item cools down)
	spec.color = WHITE
	spec.fullColor = GOLD
	return spec
end

-- CANDIDATE (pure, unit-testable): is anyone the melee swing would reach? entries = { { pos = Vector3, protected = bool } }.
-- Mirrors the shared melee test: 3D root distance <= range + 2.5 and |dy| <= 7 (ring items have arcDot = -1, every side).
-- Returns "aligned" (someone in reach), "blocked" (everyone in reach is shielded / immune), or nil.
function AimCore.meleeReachState(origin, range, entries)
	local reach = range + AimCore.MELEE_ROOT_SLACK
	local any, plain = false, false
	for _, e in ipairs(entries) do
		local to = e.pos - origin
		if to.Magnitude <= reach and math.abs(to.Y) <= 7 then
			any = true
			if not e.protected then plain = true end
		end
	end
	if plain then return "aligned" end
	if any then return "blocked" end
	return nil
end

return AimCore
````

## s0019-part-1

Path: `ReplicatedStorage/ItemSystem/AimCrosshair.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `eee04df19d835f127ce57a11d165298259ad47872addcecc96b28ad995f0f0b4`.

````lua
local ItemInputMode=require(script.Parent:WaitForChild("ItemAimInputMode"))
local AimFeel=require(script.Parent:WaitForChild("AimFeelCore"))
-- AimCrosshair (revamped Nov 4-5 2026 overnight item revamp): the ONE crosshair every aimed item shares.
--   * where: the screen centre on touch, controller and shift-lock / first person; at the cursor on a free PC mouse (the OS
--     cursor is hidden while it shows, so there is exactly one pointer). It is where the shot goes: AimController ray-casts
--     from the camera through this exact screen point.
--   * look (revamp): chunkier rounded white ticks + centre dot with a strong dark edge, readable at a glance on sky, water
--     and pillars (kid-readable sizes, the game's soft-rounded UI language). A charge item fills a thin ring of dots while
--     you draw, gold when full. It never moves or recolours on its own: no assist tells.
--   * feel (revamp): X.pulse() pops the ticks out and back the moment an item actually fires/swings/uses (wired in
--     ItemClient, LabItemsClient and MovementItemsClient); X.flash(big) throws the hit markers outward as they fade.
-- API (ref-counted by key, so several scripts can hold it):
--   AimCrosshair.acquire(key) / AimCrosshair.release(key)   show while any key holds it
--   AimCrosshair.setCharge(key, k)                          0..1 ring fill (nil = no ring); gold at 1
--   AimCrosshair.pulse()                                    a quick fire pop (ticks out and back)
--   AimCrosshair.flash(big)                                 a hit tick thrown outward (white, gold when big)
--   AimCrosshair.screenPoint() -> x, y, centred             (same as AimController.screenPoint)
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local X = {}
local player = Players.LocalPlayer
local WHITE = Color3.new(1, 1, 1)
local GOLD = Color3.fromRGB(255, 214, 90)
local EDGE = Color3.new(0, 0, 0)
local RING_N = 32
local RING_R = 20
local TICK_R = 13        -- resting distance of the 4 ticks from centre
local PULSE_D = 5        -- how far the ticks pop on a fire pulse
local HIT_R = 13         -- resting distance of the hit markers
local HIT_THROW = 6      -- how far the hit markers fly out on a flash

local holders = {}   -- [key] = true
local charges = {}   -- [key] = 0..1
local ui = nil
local iconHiddenByUs = false
local AimController = nil

local function padInput()
	local ok, lit = pcall(function() return UIS:GetLastInputType() end)
	return ok and string.find(tostring(lit), "Gamepad", 1, true) ~= nil
end
function X.freeMouse()
	local flag=game:GetService("ReplicatedStorage"):FindFirstChild("ItemFeelCandidate")
 if flag and flag.Value then return ItemInputMode.freeMouse(UIS)end
 return not padInput() and UIS.MouseEnabled and not UIS.TouchEnabled and UIS.MouseBehavior ~= Enum.MouseBehavior.LockCenter
end
function X.screenPoint()
	if AimController and AimController.screenPoint then return AimController.screenPoint() end
	local cam = Workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
	if X.freeMouse() then
		local m = UIS:GetMouseLocation()
		return m.X, m.Y, false
	end
	return vp.X / 2, vp.Y / 2, true
end

local function stroke(f)
	local s = Instance.new("UIStroke")
	s.Thickness = 1.5
	s.Color = EDGE
	s.Transparency = 0.25
	s.Parent = f
	return s
end
local function box(parent, w, h, round)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Size = UDim2.fromOffset(w, h)
	f.BackgroundColor3 = WHITE
	f.BorderSizePixel = 0
	f.Parent = parent
	if round then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = f
	end
	return f
end

local function build()
	if ui and ui.gui.Parent then return ui end
	local pg = player and player:FindFirstChildOfClass("PlayerGui")
	if not pg then return nil end
	local old = pg:FindFirstChild("SOPCrosshair")
	if old then old:Destroy() end
	local gui = Instance.new("ScreenGui")
	gui.Name = "SOPCrosshair"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Enabled = false
	gui.Parent = pg
	local c = Instance.new("Frame")
	c.Name = "Center"
	c.AnchorPoint = Vector2.new(0.5, 0.5)
	c.Size = UDim2.fromOffset(56, 56)
	c.BackgroundTransparency = 1
	c.Parent = gui
	local dot = box(c, 5, 5, true)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	stroke(dot)
	local ticks = {}
	for i, d in ipairs({ Vector2.new(0, -1), Vector2.new(0, 1), Vector2.new(-1, 0), Vector2.new(1, 0) }) do
		local t = box(c, d.X == 0 and 3 or 10, d.X == 0 and 10 or 3, true)
		t.Position = UDim2.new(0.5, d.X * TICK_R, 0.5, d.Y * TICK_R)
		stroke(t)
		ticks[i] = { f = t, dx = d.X, dy = d.Y, out = nil, back = nil }
	end
	local ring = {}
	for i = 1, RING_N do
		local a = (i - 1) / RING_N * math.pi * 2
		local r = box(c, 4, 4, true)
		r.Position = UDim2.new(0.5, math.sin(a) * RING_R, 0.5, -math.cos(a) * RING_R)
		r.BackgroundTransparency = 1
		r.Visible = false
		ring[i] = r
	end
	local scale=Instance.new("UIScale");scale.Parent=c
	local hits = {}
	for i = 1, 4 do
		local a = math.rad(45 + 90 * (i - 1))
		local h = box(c, 3, 11, true)
		h.Rotation = 45 + 90 * (i - 1)
		h.Position = UDim2.new(0.5, math.sin(a) * HIT_R, 0.5, -math.cos(a) * HIT_R)
		h.BackgroundTransparency = 1
		hits[i] = { f = h, sx = math.sin(a), sy = -math.cos(a) }
	end
	ui = { gui = gui, center = c, dot = dot, ticks = ticks, ring = ring, hits = hits, scale=scale }
	return ui
end

local function anyHolder() return next(holders) ~= nil end
local function chargeShown()
	local k = nil
	for _, v in pairs(charges) do if type(v) == "number" then k = math.max(k or 0, v) end end
	return k
end

local function setIcon(hide)
	if hide then
		UIS.MouseIconEnabled = false
		iconHiddenByUs = true
	elseif iconHiddenByUs then
		iconHiddenByUs = false
		UIS.MouseIconEnabled = true
	end
end

local stepConn = nil
local function step()
	local u = ui
	if not u or not anyHolder() then return end
	local x, y = X.screenPoint()
	u.center.Position = UDim2.fromOffset(x, y)
	-- one pointer only: on a free mouse our crosshair IS the cursor
	setIcon(X.freeMouse())
	local k = chargeShown()
    u.scale.Scale=AimFeel.on() and (.8+.064*(k or 0)) or 1
	if k then
		local full = k >= 0.999
		local n = math.floor(k * RING_N + 0.5)
		local col = full and GOLD or WHITE
		for i, r in ipairs(u.ring) do
			r.Visible = true
			r.BackgroundColor3 = col
			r.BackgroundTransparency = i <= n and 0.05 or 0.72
		end
		u.dot.BackgroundColor3 = col
		for _, t in ipairs(u.ticks) do t.f.BackgroundColor3 = col end
	else
		for _, r in ipairs(u.ring) do r.Visible = false end
		u.dot.BackgroundColor3 = WHITE
		for _, t in ipairs(u.ticks) do t.f.BackgroundColor3 = WHITE end
	end
end

local function refresh()
	local u = build()
	if not u then return end
	local on = false -- owner selected world-space aiming: never render a screen crosshair
	u.gui.Enabled = on
	if on then
		if not stepConn then
			-- after the camera, so the crosshair sits on this frame's aim
			local ok = pcall(function() RunService:BindToRenderStep("SOPCrosshair", Enum.RenderPriority.Camera.Value + 2, step) end)
			stepConn = ok and "bound" or RunService.RenderStepped:Connect(step)
		end
		step()
	else
		if stepConn == "bound" then pcall(function() RunService:UnbindFromRenderStep("SOPCrosshair") end)
		elseif stepConn then stepConn:Disconnect() end
		stepConn = nil
		setIcon(false)
	end
end

function X.acquire(key)
	holders[key or "default"] = true
	refresh()
end
function X.release(key)
	key = key or "default"
	holders[key] = nil
	charges[key] = nil
	refresh()
end
function X.setCharge(key, k)
	key = key or "default"
	charges[key] = (type(k) == "number") and math.clamp(k, 0, 1) or nil
end
function X.isShown() return false end
function X.pulse()
	local u = ui
	if not u or not anyHolder() then return end
	for _, t in ipairs(u.ticks) do
		if t.out then t.out:Cancel() end
		if t.back then t.back:Cancel() end
		local f = t.f
		f.Position = UDim2.new(0.5, t.dx * TICK_R, 0.5, t.dy * TICK_R)
		t.out = TweenService:Create(f, TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.new(0.5, t.dx * (TICK_R + PULSE_D), 0.5, t.dy * (TICK_R + PULSE_D)),
		})
		t.back = TweenService:Create(f, TweenInfo.new(0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
			Position = UDim2.new(0.5, t.dx * TICK_R, 0.5, t.dy * TICK_R),
		})
		t.out:Play()
		t.out.Completed:Connect(function()
			if t.back then t.back:Play() end
		end)
	end
end
function X.flash(big)
 if AimFeel.on() then
  X.acquire("AimFeelHit")
  X._hitSeq=(X._hitSeq or 0)+1;local seq=X._hitSeq
  task.delay(.15,function() if X._hitSeq==seq then X.release("AimFeelHit") end end)
 end
	local u = build()
	if not u then return end
	for _, h in ipairs(u.hits) do
		local f = h.f
        if AimFeel.on() and h.tween then h.tween:Cancel() end
		f.BackgroundColor3 = AimFeel.on() and (big and Color3.fromRGB(255,85,85) or WHITE) or (big and GOLD or WHITE)
		f.BackgroundTransparency = 0
		f.Position = UDim2.new(0.5, h.sx * HIT_R, 0.5, h.sy * HIT_R)
		h.tween=TweenService:Create(f, TweenInfo.new(AimFeel.on() and 0.15 or 0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundTransparency = 1,
			Position = UDim2.new(0.5, h.sx * (HIT_R + HIT_THROW), 0.5, h.sy * (HIT_R + HIT_THROW)),
		})
        h.tween:Play()
	end
end
-- AimController is required lazily (it requires nothing from here) so the screen point is computed in one place
function X.bind(ac) AimController = ac end
task.defer(function()
	local ok, ac = pcall(function() return require(script.Parent:WaitForChild("AimController", 10)) end)
	if ok and type(ac) == "table" and not AimController then AimController = ac end
end)
-- a dead character lets go of everything (nothing stays on screen)
if player then
	player.CharacterRemoving:Connect(function()
		for k in pairs(holders) do holders[k] = nil end
		for k in pairs(charges) do charges[k] = nil end
		refresh()
	end)
end

return X
````

## s0020-part-1

Path: `ReplicatedStorage/ItemSystem/AimFeelCore.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `a83c54b4fb37774a886c8c41c241a7da324311b8267506a40514fa89ccc9ada2`.

````lua
-- AimFeelNov12: shared opt-in state and touch-button cancellation. No target selection.
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local F={}
local touches=setmetatable({},{__mode="k"})
function F.on()
 local v=RS:FindFirstChild("AimFeelNov12")
 return v~=nil and v:IsA("BoolValue") and v.Value==true
end
function F.inside(button,p,pad)
 local a,z=button.AbsolutePosition,button.AbsoluteSize
 pad=pad or 0
 return p.X>=a.X-pad and p.X<=a.X+z.X+pad and p.Y>=a.Y-pad and p.Y<=a.Y+z.Y+pad
end
function F.begin(input,button)
 if F.on() and input.UserInputType==Enum.UserInputType.Touch then touches[input]={button=button,left=false,last=input.Position} end
end
function F.changed(input)
 local s=touches[input]
 if s then
  if not F.inside(s.button,input.Position,8) then s.left=true end
  local d=input.Position-s.last;s.last=input.Position
  if F.on() and _G.SOPLabAimDrag then _G.SOPLabAimDrag(d.X,d.Y) end
 end
end
function F.release(input)
 local s=touches[input];touches[input]=nil
 return F.on() and s~=nil and s.left and F.inside(s.button,input.Position,0) or false
end
function F.touching() return next(touches)~=nil end
function F.reset() table.clear(touches) end
function F.water(material,instance)
 if material==Enum.Material.Water then return true end
 return instance~=nil and (instance.Name=="RisingWaterRing" or instance.Name=="KillPlane")
end
UIS.InputChanged:Connect(F.changed)
return F
````

## s0021-part-1

Path: `ReplicatedStorage/ItemSystem/AimIndicators.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `c1a7f0a3725d9dc61c9158eeea322002ecf6b66891b9786d8c231863c626d300`.

````lua
local Line=require(script.Parent:WaitForChild("ItemAimLine"))
local AimFeel=require(script.Parent:WaitForChild("AimFeelCore"))
-- AimIndicators (Tab, SOP Test v359; CLEAN rework, overnight Nov 2 2026): draws an item's aim helper from its data
-- (AimCore.indicatorFor). the owner (Nov 1, 10:56 PM): "the ones with purple lines or sum as crosshairs of aiming is horrible every
-- crosshair and aiming system should be like the bow system with some exceptions for like example the firework launcher or other
-- shi where u throw it". So there are no coloured / fat bands any more; everything is white (gold at full charge, grey on cooldown):
--   crosshair : straight shots: only a small white dot where the shot will hit (the screen crosshair itself is AimCrosshair)
--   arc       : thrown things: a thin dotted arc along the REAL Ballistics path (the same one the server flies) + a small landing
--               ring at the real effect size (blast / pull / trap / pad / burst radius)
--   wall      : the arc + a thin bar where the Jelly Wall stands (its real width, across the throw)
--   path      : the Boomerang-style loop as dots
--   ring / shortfat / dash / cone : ground helpers for melee / lab items, thin white outlines with an almost clear fill
-- API (unchanged + one helper): Ind.draw(spec, d) ; Ind.hide() ; Ind.drawArc(spec, origin, v0, gravity, life, full, params?)
-- d: { origin, points = {Vector3...} (the path, sampled), hitPos, hitNormal, full, ground (Vector3 at your feet), look (flat unit),
--      dashLen } (old fields c0/c1/cf0/cf1 are accepted and ignored)
local Workspace = game:GetService("Workspace")
local IS = script.Parent
local AimCore = require(IS:WaitForChild("AimCore"))
local Ballistics = require(IS:WaitForChild("Ballistics"))

local Ind = {}
local WHITE = Color3.new(1, 1, 1)
local CFG = AimCore.CONFIG
local MAX_DOTS = 64

local vis = nil
local function part(name, parent, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	if shape then p.Shape = shape end
	p.Parent = parent
	return p
end
-- a flat outline lying on a surface (round = a circle, else a rounded bar): an almost clear fill + a thin bright rim
local function flat(name, parent, round)
	local p = part(name, parent)
	p.Size = Vector3.new(2, 0.05, 2)
	local sg = Instance.new("SurfaceGui")
	sg.Name = "Face"
	sg.Face = Enum.NormalId.Top
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 20
	sg.LightInfluence = 0
	sg.AlwaysOnTop = false
	sg.Adornee = p
	sg.Enabled = false
	sg.Parent = p
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.AnchorPoint = Vector2.new(0.5, 0.5)
	fill.Position = UDim2.fromScale(0.5, 0.5)
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = WHITE
	fill.BackgroundTransparency = 0.9
	fill.BorderSizePixel = 0
	fill.Parent = sg
	local c = Instance.new("UICorner") c.CornerRadius = round and UDim.new(0.5, 0) or UDim.new(0, 10) c.Parent = fill
	local rim = Instance.new("UIStroke")
	rim.Name = "Rim"
	rim.Color = WHITE
	rim.Thickness = 3
	rim.Transparency = 0.1
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rim.Parent = fill
	return { part = p, sg = sg, fill = fill, rim = rim }
end

-- A normally hidden pool is detached, not destroyed. Validate every retained node before reusing it.
-- Only detached pools need the full check; the active-frame fast path stays unchanged.
local function detachedPoolIntact(v)
	if not v.poolNodes or #v.folder:GetDescendants() ~= #v.poolNodes then return false end
	for _, node in ipairs(v.poolNodes) do
		if node[1].Parent ~= node[2] then return false end
	end
	return true
end
local function build()
	if vis and vis.dots[1] and vis.dots[1].Parent == vis.folder
		and (vis.folder.Parent ~= nil or detachedPoolIntact(vis)) then return vis end
	if vis and vis.folder then pcall(function() vis.folder:Destroy() end) end
	local folder = Instance.new("Folder")
	folder.Name = "SOPAimIndicator"
	local dots = {}
	for i = 1, MAX_DOTS do
		local p = part("Dot" .. i, folder, Enum.PartType.Ball)
		p.Material = Enum.Material.Neon
		p.Color = WHITE
		p.Size = Vector3.new(CFG.dotSize, CFG.dotSize, CFG.dotSize)
		p.CFrame = CFrame.new(0, -1e4, 0)
		dots[i] = p
	end
	local hit = part("HitDot", folder, Enum.PartType.Ball)
	hit.Material = Enum.Material.Neon
	hit.Color = WHITE
	hit.Size = Vector3.new(CFG.hitDot, CFG.hitDot, CFG.hitDot)
	hit.CFrame = CFrame.new(0, -1e4, 0)
	local edges = {}
	for i = 1, 2 do edges[i] = flat("ConeEdge" .. i, folder, false) end
	vis = { folder = folder, dots = dots, hit = hit, disc = flat("Disc", folder, true), bar = flat("Bar", folder, false), edges = edges, nDots = 0 }
	vis.poolNodes = {}
	for _, node in ipairs(folder:GetDescendants()) do table.insert(vis.poolNodes, { node, node.Parent }) end
	return vis
end

local function hideFlat(f) f.sg.Enabled = false f.part.CFrame = CFrame.new(0, -1e4, 0) end
local function hideAll(v)
	for i = 1, v.nDots do v.dots[i].Transparency = 1 v.dots[i].CFrame = CFrame.new(0, -1e4, 0) end
	v.nDots = 0
	v.hit.Transparency = 1
	hideFlat(v.disc) hideFlat(v.bar)
	for _, e in ipairs(v.edges) do hideFlat(e) end
end

function Ind.hide()
 Line.hide("shared")
	if vis and vis.folder.Parent then
		hideAll(vis)
		vis.folder.Parent = nil
	end
end

local function show()
	local v = build()
	local cam = Workspace.CurrentCamera
	if cam and v.folder.Parent ~= cam then v.folder.Parent = cam end
	return v
end

-- The draw cue lives at the world hit/landing point, not on the screen reticle.
-- Only AimController's deliberately chargeable draws supply drawCharge.
local READY_GOLD = Color3.fromRGB(255, 216, 130)
local function drawCharge(d)
	return type(d.drawCharge) == "number" and math.clamp(d.drawCharge, 0, 1) or nil
end

-- a flat outline lying on a surface: centre, normal, size (studs: X across, Z along), forward (along)
local function lay(f, pos, normal, sx, sz, fwd, color, fillT, rimThickness, fillColor)
	local n = (normal and normal.Magnitude > 0.1) and normal.Unit or Vector3.new(0, 1, 0)
	local along = fwd and (fwd - n * fwd:Dot(n)) or Vector3.new(0, 0, -1)
	if along.Magnitude < 1e-3 then along = n:Cross(Vector3.new(1, 0, 0)) end
	if along.Magnitude < 1e-3 then along = Vector3.new(0, 0, -1) end
	along = along.Unit
	local right = along:Cross(n).Unit
	f.part.Size = Vector3.new(math.max(sx, 0.1), 0.05, math.max(sz, 0.1))
	f.part.CFrame = CFrame.fromMatrix(pos + n * 0.08, right, n, -along)
	f.fill.BackgroundColor3 = fillColor or color
	f.fill.BackgroundTransparency = fillT or 0.9
	f.rim.Color = color
	f.rim.Thickness = rimThickness or 3
	f.sg.Enabled = true
end

-- dots every CFG.dotSpacing studs along a polyline (fading a little toward the end)
local function dotsAlong(v, pts, col, full)
 if Line.on() then
  for i=1,v.nDots do v.dots[i].Transparency=1 end
  v.nDots=0;Line.draw("shared",pts,col);return
 end
 Line.hide("shared")
	local n = 0
	if pts and #pts >= 2 then
		local spacing = CFG.dotSpacing or 1.6
		local acc = spacing * 0.6 -- the first dot sits a little ahead of the hand
		local total = 0
		for i = 2, #pts do total += (pts[i] - pts[i - 1]).Magnitude end
		local walked = 0
		for i = 2, #pts do
			local a, b = pts[i - 1], pts[i]
			local seg = (b - a).Magnitude
			while seg > 1e-4 and acc <= seg and n < MAX_DOTS do
				local p = a + (b - a) * (acc / seg)
				n += 1
				local dot = v.dots[n]
				local k = total > 0 and (walked + acc) / total or 0
				dot.Color = col
				dot.Size = Vector3.new(CFG.dotSize, CFG.dotSize, CFG.dotSize) * (full and 1.15 or 1)
				dot.Transparency = 0.1 + 0.45 * k
				dot.CFrame = CFrame.new(p)
				acc += spacing
			end
			acc -= seg
			walked += seg
		end
	end
	for i = n + 1, v.nDots do v.dots[i].Transparency = 1 v.dots[i].CFrame = CFrame.new(0, -1e4, 0) end
	v.nDots = n
end

-- samples a Ballistics path to its first hit (or its life): returns points, hitPos, hitNormal, hitInst
function Ind.samplePath(origin, v0, gravity, life, params, proj)
	local pts = { origin }
 local hitWater=false
	local cast = function(a, b)
		local r = Workspace:Raycast(a, b - a, params)
		if r then hitWater=AimFeel.water(r.Material,r.Instance); return r.Position, r.Instance, r.Normal end
		return nil
	end
	local t1, hitPos, hitInst, normal
	if proj and proj.path then
		local T = Ballistics.pathLife(proj, v0)
		local prev = origin
		for i = 1, 30 do
			local p = Ballistics.pathPos(proj, origin, v0, T * i / 30)
			local hp, hi, hn = cast(prev, p)
			if hp then table.insert(pts, hp) return pts, hp, hn, hi, hitWater end
			table.insert(pts, p)
			prev = p
		end
		return pts, nil, nil, nil
	end
	t1, hitPos, hitInst, normal = Ballistics.trace(origin, v0, gravity, life or 3, 1 / 30, cast)
	local steps = math.clamp(math.ceil(t1 * 30), 2, 120)
	for i = 1, steps do
		table.insert(pts, Ballistics.position(origin, v0, gravity, t1 * i / steps))
	end
	if hitInst then pts[#pts] = hitPos end
	return pts, hitInst and hitPos or nil, normal, hitInst, hitWater
end

-- one call for another script's thrown item: traces + draws the dotted arc and the landing ring
function Ind.drawArc(spec, origin, v0, gravity, life, full, params)
	if not params then
		params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local ex = {}
		local lp = game:GetService("Players").LocalPlayer
		if lp and lp.Character then table.insert(ex, lp.Character) end
		if Workspace.CurrentCamera then table.insert(ex, Workspace.CurrentCamera) end
		params.FilterDescendantsInstances = ex
		params.IgnoreWater = false
	end
	local pts, hitPos, n, hitInst, water = Ind.samplePath(origin, v0, gravity, life, params)
	local flatDir = Vector3.new(v0.X, 0, v0.Z)
	Ind.draw(spec, { origin = origin, points = pts, hitPos = hitPos, hitNormal = n or Vector3.new(0, 1, 0), full = full, water=water, hitInst=hitInst,
		look = flatDir.Magnitude > 0.05 and flatDir.Unit or nil })
	return hitPos
end

function Ind.draw(spec, d)
	local v = show()
	local col = WHITE -- thin reference line and footprints, no full-charge recolor
	local t = spec.type
	if AimCore.LEGACY and AimCore.LEGACY[t] then t = AimCore.LEGACY[t] end
	hideFlat(v.disc) hideFlat(v.bar)
	for _, e in ipairs(v.edges) do hideFlat(e) end
	v.hit.Transparency = 1
	if t == "crosshair" then
		dotsAlong(v, Line.on() and d.points or nil, col, d.full)
		if d.hitPos then
			local charge = drawCharge(d)
			local size = CFG.hitDot * (charge and (1 + 0.24 * charge) or 1)
			local oldSize = v.hit.Size.X
			if math.abs(size - oldSize) > 0.002 then v.hit.Size = Vector3.new(size, size, size) end
			v.hit.Color = charge == 1 and READY_GOLD or col
			v.hit.Transparency = 0.15
			v.hit.CFrame = CFrame.new(d.hitPos + ((d.hitNormal and d.hitNormal.Magnitude > 0.1) and d.hitNormal.Unit * 0.1 or Vector3.zero))
		end
		return
	end
	if t == "arc" or t == "wall" or t == "path" then
		dotsAlong(v, d.points, col, d.full)
		local endPos = d.hitPos or (d.points and d.points[#d.points])
		if endPos then
			local fwd = d.look or Vector3.new(0, 0, -1)
			if d.origin then
				local f = Vector3.new(endPos.X - d.origin.X, 0, endPos.Z - d.origin.Z)
				if f.Magnitude > 0.1 then fwd = f.Unit end
			end
			local r = spec.radius or 1.6
			-- the landing ring is a footprint: it lies on the floor it lands on (a wall hit = a level ring at the hit point)
			local normal = (d.hitPos and d.hitNormal and d.hitNormal.Y > 0.5) and d.hitNormal or Vector3.new(0, 1, 0)
			local wet = AimFeel.on() and d.water
			local charge = (d.hitPos and not wet) and drawCharge(d) or nil
			local ringCol = wet and Color3.fromRGB(255,70,70) or (charge == 1 and READY_GOLD or col)
			-- Rim width is a second cue, without growing the footprint or darkening the floor.
			local thickness = charge and (3 + 1.25 * charge + (charge == 1 and 0.75 or 0)) or nil
			lay(v.disc, endPos, normal, r * 2, r * 2, fwd, ringCol, d.hitPos and 0.9 or 0.96, thickness, charge and col or nil)
			if t == "wall" then
				local len = spec.length or 8
				lay(v.bar, endPos, Vector3.new(0, 1, 0), len, 0.6, fwd, col, 0.88)
			end
		end
		return
	end
	dotsAlong(v, nil)
	local g = d.ground
	local look = d.look or Vector3.new(0, 0, -1)
	if not g then return end
	if t == "shortfat" or t == "dash" then
		local len = (t == "dash" and d.dashLen) or spec.length or 12
		lay(v.bar, g + look * (len / 2 + 0.5), Vector3.new(0, 1, 0), spec.width or 2, len, look, col, 0.92)
		if t == "dash" then
			local r = spec.radius or 4
			lay(v.disc, g + look * (len + 0.5), Vector3.new(0, 1, 0), r * 2, r * 2, look, col, 0.9)
		end
	elseif t == "ring" then
		local r = spec.radius or 8
		lay(v.disc, g, Vector3.new(0, 1, 0), r * 2, r * 2, look, col, 0.94)
	elseif t == "cone" then
		local half = math.rad((spec.angle or 30) / 2)
		local len = spec.length or 20
		local yaw = math.atan2(-look.X, -look.Z)
		local apex = g + look * 0.6
		for i, a in ipairs({ -half, half }) do
			local dir = Vector3.new(-math.sin(yaw + a), 0, -math.cos(yaw + a))
			lay(v.edges[i], apex + dir * (len / 2), Vector3.new(0, 1, 0), 0.2, len, dir, col, 0.2)
		end
	end
end

return Ind
````
