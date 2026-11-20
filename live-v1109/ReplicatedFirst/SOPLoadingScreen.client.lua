-- SOPLoadingScreen v842 (assistant, Nov 9 2026 overnight, SOP Test): the loading screen, rebuilt "super good".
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
-- v8xx (assistant GUI lane, Nov 9 05:30Z): CUSTOM ART layer. Owner approved clean uploads (11:01 PM). Two generated backgrounds
-- (no text/people/symbols), uploaded one at a time and both Approved: dawn pillars 93310844741902, sunset ruins 86199522501892.
-- They sit ABOVE the drawn scene (ZIndex 29, under the logo 30 and the card 40+) and only fade in once ContentProvider has
-- actually loaded them; they crossfade every ~4 s with a slow pan/zoom. If they never load, the drawn UI-only scene below is
-- exactly v842. Logo, card and tips stay TextLabels. ROLLBACK: the previous place version.
do -- LoadingNov12 (assistant GUI-E, Nov 12): while ReplicatedFirst.LoadingNov12 is true, the sibling SOPLoadingScreenNov12 is the loading screen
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
