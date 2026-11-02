-- Judas (LEGENDARY) - blessing draw cutscene scene for StarterPlayerScripts.SOPBlessingCutscenes (Tab, Oct 24 2026, SOP Test v470).
-- What his blessing really does (ServerScriptService.JudasServer "Betrayal"): marks the player he aims at, throws down his thirty
-- pieces of silver, melts into shadow and steps out RIGHT BEHIND them for a crimson backstab. So the cutscene makes YOU the mark:
--   cold open  a silver coin glints in the dark
--   quote      Bodoni italic, silver, letters rising out of shadow; violet smoke + falling silver coins in the margins; a blade glint
--              sweeps across the words
--   power      a crimson moon over a sea of pillars in violet fog. He stands on the next pillar, flips a coin, lets the silver fall,
--              and the crimson mark locks onto YOU. Close-up: he sinks into a pool of shadow and is gone. The empty pillar... smoke
--              creeps in from behind... whip-pan round: he is right behind the camera, eyes red, blade raised - and strikes
--   transition THE SLASH CUT: three crimson slashes cut the screen open; darkness pours out of the cuts until nothing is left
--   black      one held beat
--   reveal     on his pillar under the crimson moon, silver coins drifting down, dagger low, chin down
-- AVATAR: placeholder default R6 (the owner). When Judas's real cutscene model exists, set avatar = "<model name>" (see the server script).
-- Fonts: quote Bodoni italic, name GrenzeGotisch (blackletter), speech Bodoni bold.
local function A(id) return "rbxassetid://" .. tostring(id) end
local SIMG = {
	coin = A(114911798710794), dagger = A(115234177560237), emblem = A(93991701786198),
}
local CRIMSON = Color3.fromRGB(214, 26, 52)
local CRIMSON_HOT = Color3.fromRGB(255, 92, 104)
local SILVER = Color3.fromRGB(222, 226, 236)
local VIOLET = Color3.fromRGB(44, 20, 60)
local SHADOW = Color3.fromRGB(10, 4, 16)
local SLATE = Color3.fromRGB(150, 138, 168)

local scene = {
	key = "Judas",
	name = "JUDAS",
	speaker = "Judas",
	avatar = "DEFAULT_R6", -- the ONE swappable avatar reference for this scene
	speech = "Don't turn around.",
	tagIcon = SIMG.dagger,
	IMG = SIMG,
	-- sound: parked (visuals first). Generic approved cues from Infinity's set only: the hit on the slash, the heartbeat in the black
	CUES = {
		{ key = "slash", id = 87571953204867, at = 12.6, vol = 0.8 },
		{ key = "black", id = 86077055114599, at = 14.3, vol = 0.5 },
	},
	T = { quote = 1.0, typeStart = 1.5, cps = 17, commaPause = 0.4, quoteOut = 6.1, power = 6.5, trans = 12.6, black = 14.25, reveal = 15.15, revealFade = 0.55 },
	quote = {
		lines = { "Keep your friends close,", "I'll be the one right behind you." },
		font = Enum.Font.Bodoni, style = Enum.FontStyle.Italic, size = 46, track = 0.06, mode = "smoke",
		top = Color3.fromRGB(246, 244, 250), bot = Color3.fromRGB(190, 186, 204), smokeColor = Color3.fromRGB(70, 30, 80),
		bgTop = Color3.fromRGB(3, 2, 6), bgMid = Color3.fromRGB(16, 7, 22), bgBot = Color3.fromRGB(6, 2, 8),
		emblem = SIMG.emblem, emblemTint = SILVER, emblemTransp = 0.84, emblemScale = 2.2,
	},
	lighting = { Ambient = Color3.fromRGB(150, 112, 162), OutdoorAmbient = Color3.fromRGB(128, 92, 142), Brightness = 2.2, ClockTime = 17.6, ColorShift_Top = Color3.fromRGB(255, 70, 92), FogColor = Color3.fromRGB(100, 28, 62), FogStart = 160, FogEnd = 1000 },
	look = { bloomIntensity = 0.75, bloomSize = 24, bloomThreshold = 1.05, contrast = 0.16, saturation = 0.06, tint = Color3.fromRGB(255, 242, 250) },
	ui = {
		accent = CRIMSON, panel = Color3.fromRGB(12, 6, 16), glow = CRIMSON, nameStroke = CRIMSON, nameTop = Color3.fromRGB(250, 250, 255), nameBot = Color3.fromRGB(176, 176, 196),
		bannerFont = Enum.Font.GrenzeGotisch, bannerWeight = Enum.FontWeight.Bold, bannerSize = 64, titleFont = Enum.Font.GrenzeGotisch, tagFont = Enum.Font.Bodoni,
		cdColor = CRIMSON_HOT, plate = Color3.fromRGB(150, 14, 34), plateFont = Enum.Font.GrenzeGotisch, speechFont = Enum.Font.Bodoni, speechSize = 32,
		hint = Color3.fromRGB(226, 214, 230),
	},
	poses = {
		flip = { ["Right Shoulder"] = { 1.25, 0.2, 0.1 }, ["Left Shoulder"] = { 0.05, 0, -0.12 }, ["Right Hip"] = { -0.04, 0, 0.06 }, ["Left Hip"] = { 0.04, 0, -0.06 },
			Neck = { 0.18, 0, 0 }, RootJoint = { 0, 0.15, 0 } },
		menace = { ["Right Shoulder"] = { 0.45, 0.1, 0.18 }, ["Left Shoulder"] = { 0.12, 0, -0.14 }, ["Right Hip"] = { -0.08, 0, 0.1 }, ["Left Hip"] = { 0.1, 0, -0.1 },
			Neck = { -0.16, 0.22, 0.08 }, RootJoint = { 0.05, 0.32, 0 } },
		raise = { ["Right Shoulder"] = { 2.75, 0.1, -0.15 }, ["Left Shoulder"] = { 1.15, -0.2, 0 }, ["Right Hip"] = { -0.2, 0, 0.08 }, ["Left Hip"] = { 0.22, 0, -0.08 },
			Neck = { -0.12, 0, 0 }, RootJoint = { -0.06, 0, 0 } },
		strike = { ["Right Shoulder"] = { 1.15, 0.2, 0.05 }, ["Left Shoulder"] = { 0.4, -0.2, -0.1 }, ["Right Hip"] = { -0.3, 0, 0.08 }, ["Left Hip"] = { 0.3, 0, -0.08 },
			Neck = { -0.25, 0, 0 }, RootJoint = { 0.28, 0, 0 } },
		hero = { ["Right Shoulder"] = { 0.18, 0.05, 0.26 }, ["Left Shoulder"] = { -0.22, 0, -0.14 }, ["Right Hip"] = { -0.04, 0, 0.12 }, ["Left Hip"] = { 0.05, 0, -0.1 },
			Neck = { -0.14, -0.18, 0 }, RootJoint = { 0, 0.38, 0 } },
	},
}

-- a small 3D dagger welded into the right fist (blade in line with the arm), with a glint point at the tip
local function buildDagger(E, av)
	local ra = av and av.ra
	if not ra then return nil end
	local d = {}
	local function piece(name, size, off, color, mat, rot)
		local p = E.part({ Name = name, Size = size, Color = color, Material = mat or Enum.Material.Metal, Anchored = false, Massless = true }, av.model)
		local w = Instance.new("Weld")
		w.Part0, w.Part1 = ra, p
		w.C0 = CFrame.new(off) * (rot or CFrame.new())
		w.Parent = p
		table.insert(d, p)
		return p
	end
	piece("Grip", Vector3.new(0.22, 0.55, 0.22), Vector3.new(0, -1.02, 0), Color3.fromRGB(46, 30, 26), Enum.Material.Wood)
	piece("Guard", Vector3.new(0.12, 0.1, 0.7), Vector3.new(0, -1.32, 0), Color3.fromRGB(70, 66, 80))
	piece("Blade", Vector3.new(0.07, 1.45, 0.28), Vector3.new(0, -2.08, 0), Color3.fromRGB(214, 218, 230))
	local tip = piece("Tip", Vector3.new(0.07, 0.2, 0.2), Vector3.new(0, -2.8, 0), Color3.fromRGB(214, 218, 230), nil, CFrame.Angles(math.rad(45), 0, 0))
	local edge = piece("Edge", Vector3.new(0.02, 1.4, 0.04), Vector3.new(0.03, -2.08, -0.13), Color3.fromRGB(255, 240, 244), Enum.Material.Neon)
	edge.Transparency = 0.35
	local gbb, gim = E.billboard(tip, E.IMG.sparkle, 2.2, Color3.fromRGB(255, 255, 255), 1, 2)
	return { parts = d, tip = tip, glint = gim }
end
local function glint(E, g, size)
	if not g then return end
	local bb = g.Parent
	g.ImageTransparency = 0
	bb.Size = UDim2.fromScale(0.3, 0.3)
	E.tween(bb, 0.12, { Size = UDim2.fromScale(size or 3, size or 3) })
	g.Rotation = 0
	E.tween(g, 0.45, { Rotation = 90 })
	task.delay(0.14, function() if g.Parent then E.tween(g, 0.3, { ImageTransparency = 1 }) E.tween(bb, 0.3, { Size = UDim2.fromScale(0.4, 0.4) }) end end)
end

local function pillar(E, parent, topCenter, diameter, depth, color)
	local p = E.part({ Name = "Pillar", Shape = Enum.PartType.Cylinder, Size = Vector3.new(depth, diameter, diameter), Color = color or SLATE,
		Material = Enum.Material.Slate, CFrame = CFrame.new(topCenter - Vector3.new(0, depth / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)) }, parent)
	local cap = E.part({ Name = "Cap", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, diameter + 0.8, diameter + 0.8), Color = (color or SLATE):Lerp(Color3.new(1, 1, 1), 0.08),
		Material = Enum.Material.Slate, CFrame = CFrame.new(topCenter - Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)) }, parent)
	E.part({ Name = "Lip", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.18, diameter + 1.0, diameter + 1.0), Color = Color3.fromRGB(255, 52, 78),
		Material = Enum.Material.Neon, Transparency = 0.15, CFrame = CFrame.new(topCenter - Vector3.new(0, 0.62, 0)) * CFrame.Angles(0, 0, math.rad(90)) }, parent)
	return p, cap
end

function scene.coldOpen(E)
	local g = E.img(E.root, E.IMG.sparkle, { Name = "ColdGlint", Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromOffset(4, 4), ImageColor3 = SILVER, ImageTransparency = 1, ZIndex = 19 })
	E.at(0.45, function()
		E.tween(g, 0.12, { Size = UDim2.fromOffset(56, 56), ImageTransparency = 0 })
		E.tween(g, 0.6, { Rotation = 120 })
		task.delay(0.16, function() if g.Parent then E.tween(g, 0.35, { Size = UDim2.fromOffset(6, 6), ImageTransparency = 1, Position = UDim2.fromScale(0.5, 0.52) }) end end)
	end)
end

function scene.quoteDecor(E, q)
	local vp, tb, SC = E.vp, E.textBox, E.SC
	local smokes, coins = {}, {}
	-- violet smoke banks drifting in the margins (never over the words: they live left/right of the text box and along the bottom)
	local spots = { { 0.08, 0.3, 1.0 }, { 0.92, 0.7, 1.1 }, { 0.15, 0.82, 1.3 }, { 0.86, 0.22, 0.9 }, { 0.5, 0.97, 1.6 } }
	for i, sp in ipairs(spots) do
		local s = vp.Y * 0.55 * sp[3]
		local im = E.img(q, (i % 2 == 0) and E.IMG.smoke2 or E.IMG.smoke, { Name = "Smoke", Position = UDim2.fromOffset(vp.X * sp[1], vp.Y * sp[2]),
			Size = UDim2.fromOffset(s * 1.6, s), ImageColor3 = VIOLET, ImageTransparency = 1, ZIndex = 4 })
		table.insert(smokes, { l = im, x = vp.X * sp[1], y = vp.Y * sp[2], s = s, ph = E.rnd(0, 6), vx = E.rnd(-10, 10) })
	end
	-- a dim crimson glow from below (the moon's light leaking into the card)
	local low = E.img(q, E.IMG.glow, { Name = "LowGlow", Position = UDim2.fromScale(0.5, 1.05), Size = UDim2.fromOffset(vp.X * 1.3, vp.Y * 0.7), ImageColor3 = CRIMSON, ImageTransparency = 1, ZIndex = 3 })
	-- thirty pieces of silver: coins tumbling down the margins (fake spin = width breathing), a couple big and soft (near)
	for i = 1, 9 do
		local left = (i % 2 == 1)
		local x = left and E.rnd(0.03, math.max(0.05, tb.left / vp.X - 0.05)) or E.rnd(math.min(0.95, tb.right / vp.X + 0.05), 0.97)
		local near = i <= 2
		local s = (near and E.rnd(70, 100) or E.rnd(16, 34)) * SC + 6
		local im = E.img(q, SIMG.coin, { Name = "Coin", Position = UDim2.fromOffset(vp.X * x, -40), Size = UDim2.fromOffset(s, s), ImageColor3 = SILVER,
			ImageTransparency = 1, ZIndex = near and 9 or 5 })
		table.insert(coins, { l = im, x = vp.X * x, s = s, speed = (near and E.rnd(70, 95) or E.rnd(28, 55)) * SC, ph = E.rnd(0, 1), spin = E.rnd(2.5, 5),
			tr = near and 0.55 or E.rnd(0.25, 0.5), y0 = E.rnd(-0.1, 1.0) })
	end
	-- the blade glint that sweeps across the words once they are all there
	local sweep = E.img(q, E.IMG.streak, { Name = "BladeGlint", Size = UDim2.fromOffset(vp.X * 0.5, 26 * SC + 10), Rotation = -12, ImageColor3 = Color3.fromRGB(255, 250, 255),
		ImageTransparency = 1, ZIndex = 14, Position = UDim2.fromOffset(tb.left - vp.X * 0.3, (tb.top + tb.bottom) / 2) })
	local T = E.T
	E.at(T.quote, function()
		for _, s in ipairs(smokes) do E.tween(s.l, 1.6, { ImageTransparency = 0.55 }) end
		E.tween(low, 1.5, { ImageTransparency = 0.82 })
		for _, c in ipairs(coins) do E.tween(c.l, 1.0, { ImageTransparency = c.tr }) end
	end)
	E.at(5.35, function()
		sweep.ImageTransparency = 0.15
		E.tween(sweep, 0.55, { Position = UDim2.fromOffset(tb.right + vp.X * 0.3, (tb.top + tb.bottom) / 2) }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
		task.delay(0.42, function() if sweep.Parent then E.tween(sweep, 0.15, { ImageTransparency = 1 }) end end)
	end)
	E.every(function(t)
		if t < T.quote then return true end
		if t > T.power + 0.8 or not q.Parent then return false end
		local k = t - T.quote
		for _, s in ipairs(smokes) do
			local b = 1 + 0.06 * math.sin(k * 0.6 + s.ph)
			s.l.Position = UDim2.fromOffset(s.x + s.vx * k + 14 * math.sin(k * 0.4 + s.ph), s.y + 8 * math.cos(k * 0.5 + s.ph))
			s.l.Size = UDim2.fromOffset(s.s * 1.6 * b, s.s * b)
			s.l.Rotation = 6 * math.sin(k * 0.3 + s.ph)
		end
		for _, c in ipairs(coins) do
			local y = ((c.y0 * vp.Y) + k * c.speed) % (vp.Y + 120) - 60
			c.l.Position = UDim2.fromOffset(c.x + 10 * math.sin(k * 1.3 + c.ph * 6), y)
			local sp = math.cos(k * c.spin + c.ph * 6)
			c.l.Size = UDim2.fromOffset(math.max(2, c.s * math.abs(sp)), c.s)
			c.l.ImageColor3 = SILVER:Lerp(Color3.fromRGB(120, 116, 136), 0.5 - 0.5 * sp)
		end
		return true
	end)
end

function scene.setup(E)
	local T, w, C, av = E.T, E.world, E.center, E.av
	local part, tween, inst = E.part, E.tween, E.inst
	local set = inst("Folder", { Name = "Power" }, w)
	-- ---------- the world: pillars in violet fog under a crimson moon ----------
	local farTop = C + Vector3.new(0, -3, 0) -- he stands on this pillar (the "next pillar")
	local povTop = C + Vector3.new(0, -3, -22) -- YOU stand here
	pillar(E, set, farTop, 13, 160)
	pillar(E, set, povTop, 13, 160)
	local rr = Random.new(4701)
	for i = 1, 9 do
		local ang = rr:NextNumber() * math.pi * 2
		local d = 45 + rr:NextNumber() * 100
		local top = C + Vector3.new(math.cos(ang) * d, -3 - rr:NextNumber() * 18, math.sin(ang) * d + 20)
		pillar(E, set, top, 10 + rr:NextNumber() * 6, 160, SLATE:Lerp(SHADOW, 0.3))
	end
	-- the moon (neon disc + glow) low behind his pillar
	local moonPos = C + Vector3.new(-26, 34, 165)
	local moon = part({ Name = "Moon", Shape = Enum.PartType.Ball, Size = Vector3.new(26, 26, 26), Color = Color3.fromRGB(255, 84, 96), Material = Enum.Material.Neon,
		CFrame = CFrame.new(moonPos) }, set)
	local mbb = E.billboard(moon, E.IMG.glow, 120, Color3.fromRGB(255, 60, 84), 0.12, 1.6)
	E.billboard(moon, E.IMG.glow, 260, Color3.fromRGB(200, 40, 80), 0.55, 1.2)
	-- night sky (a closed box, so the game's daytime sky never shows) + fog sea
	E.skybox(set, C, 210, Color3.fromRGB(30, 8, 48), Color3.fromRGB(186, 44, 84), E.IMG.skyStars, Color3.fromRGB(240, 226, 255), 0.25, 300)
	local fogBox = part({ Name = "FogSea", Size = Vector3.new(240, 2, 240), Transparency = 1, CFrame = CFrame.new(C + Vector3.new(0, -16, 0)) }, set)
	local fog = E.emitter(fogBox, { Texture = E.IMG.smoke, Shape = Enum.ParticleEmitterShape.Box, Lifetime = NumberRange.new(7, 10), Speed = NumberRange.new(0.3, 1),
		Size = E.nsk({ { 0, 22 }, { 1, 34 } }), Transparency = E.nsk({ { 0, 1 }, { 0.3, 0.5 }, { 0.7, 0.55 }, { 1, 1 } }), Color = E.cs(Color3.fromRGB(176, 84, 150)),
		LightEmission = 0.35, RotSpeed = NumberRange.new(-8, 8), Rotation = NumberRange.new(0, 360), Rate = 4 * E.QUAL })
	pcall(function() fog:Emit(math.floor(26 * E.QUAL)) end)
	-- lights: a cold silver key on him, a strong crimson rim from the moon side
	local key = E.spot(set, farTop + Vector3.new(-6, 9, -14), farTop + Vector3.new(0, 4, 0), Color3.fromRGB(214, 220, 255), 3.2, 34, 45)
	local rim = E.spot(set, farTop + Vector3.new(3, 8, 9), farTop + Vector3.new(0, 4, 0), CRIMSON_HOT, 7, 26, 50)
	local povRim = E.spot(set, povTop + Vector3.new(0, 10, -12), povTop + Vector3.new(0, 4, 0), Color3.fromRGB(90, 40, 120), 0, 24, 50)
	-- the lights for the "behind you" shot exist from the start (off), so nothing is created mid-shot
	local behindPos = povTop + Vector3.new(0.4, 3, -5.0)
	local upL = E.spot(set, behindPos + Vector3.new(0, -2.5, 2.5), behindPos + Vector3.new(0, 1.6, 0), CRIMSON, 0, 14, 70)
	local faceL = E.spot(set, povTop + Vector3.new(-1.4, 6.2, 0.5), behindPos + Vector3.new(0, 1.8, 0), Color3.fromRGB(210, 216, 255), 0, 14, 40)
	-- a thin crimson outline keeps him readable in the dark shots on every graphics setting
	local hl = nil
	if av then hl = inst("Highlight", { Name = "JudasEdge", FillTransparency = 1, OutlineColor = CRIMSON_HOT, OutlineTransparency = 0.25, DepthMode = Enum.HighlightDepthMode.Occluded, Adornee = av.model }, av.model) end
	E.lightTo({ Ambient = Color3.fromRGB(150, 112, 162), OutdoorAmbient = Color3.fromRGB(128, 92, 142) })
	-- him
	local dagger = buildDagger(E, av)
	-- every body part's own look, so the melt can be undone exactly (works the same on a real avatar later)
	local orig = {}
	if av then
		for _, d in ipairs(av.model:GetDescendants()) do
			if d:IsA("BasePart") and d ~= av.hrp then orig[d] = { c = d.Color, tr = d.Transparency } elseif d:IsA("Decal") then orig[d] = { tr = d.Transparency } end
		end
	end
	scene._orig = orig
	local function place(cf) if av then av.hrp.CFrame = cf end end
	place(CFrame.lookAt(farTop + Vector3.new(0, 3, 0), povTop + Vector3.new(0, 3, 0)))
	E.setPose("idle", 0.01)
	local eyes = {}
	if av and av.head then
		for i = -1, 1, 2 do
			local a = inst("Attachment", { Position = Vector3.new(0.22 * i, 0.12, -0.62) }, av.head)
			local bb = inst("BillboardGui", { Size = UDim2.fromScale(0.5, 0.5), LightInfluence = 0, AlwaysOnTop = false, Adornee = a, MaxDistance = 400 }, av.head)
			pcall(function() bb.Brightness = 3 end)
			local im = inst("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = E.IMG.glow, ImageColor3 = Color3.fromRGB(255, 40, 60), ImageTransparency = 1 }, bb)
			table.insert(eyes, im)
		end
	end
	-- coins he lets fall (3D, spinning silver)
	local coinParts = {}
	for i = 1, 6 do
		local c = part({ Name = "Silver", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.07, 0.5, 0.5), Color = Color3.fromRGB(205, 208, 220), Material = Enum.Material.Metal,
			Transparency = 1, CFrame = CFrame.new(C - Vector3.new(0, 400, 0)) }, set)
		table.insert(coinParts, { p = c, t0 = 0, v = Vector3.new(), spin = rr:NextNumber() * 20 + 12 })
	end
	local function throwCoin(i, t, vel)
		local c = coinParts[i]
		if not (c and av) then return end
		c.t0, c.v, c.on = t, vel, true
		c.from = E.partPoint("Right Arm", Vector3.new(0, -1.1, 0))
		c.p.Transparency = 0
	end
	-- the shadow pool he sinks into
	local pool = part({ Name = "ShadowPool", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.06, 0.1, 0.1), Color = Color3.fromRGB(6, 2, 10), Material = Enum.Material.SmoothPlastic,
		CFrame = CFrame.new(farTop + Vector3.new(0, 0.04, 0)) * CFrame.Angles(0, 0, math.rad(90)) }, set)
	local poolEdge = part({ Name = "PoolEdge", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.04, 0.1, 0.1), Color = Color3.fromRGB(150, 16, 40), Material = Enum.Material.Neon,
		Transparency = 0.2, CFrame = CFrame.new(farTop + Vector3.new(0, 0.02, 0)) * CFrame.Angles(0, 0, math.rad(90)) }, set)
	local smokeSrc = part({ Name = "ShadowSmoke", Size = Vector3.new(3, 0.5, 3), Transparency = 1, CFrame = CFrame.new(farTop + Vector3.new(0, 0.5, 0)) }, set)
	local shadowSmoke = E.emitter(smokeSrc, { Texture = E.IMG.smoke2, Shape = Enum.ParticleEmitterShape.Box, Lifetime = NumberRange.new(1.2, 2), Speed = NumberRange.new(2, 4.5),
		EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(20, 20), Size = E.nsk({ { 0, 1.6 }, { 1, 4.5 } }), Transparency = E.nsk({ { 0, 1 }, { 0.15, 0.2 }, { 1, 1 } }),
		Color = E.cs(Color3.fromRGB(26, 10, 34), Color3.fromRGB(8, 2, 12)), LightEmission = 0, RotSpeed = NumberRange.new(-40, 40), Rotation = NumberRange.new(0, 360) })
	local wisps = E.emitter(smokeSrc, { Texture = E.IMG.glow, Shape = Enum.ParticleEmitterShape.Box, Lifetime = NumberRange.new(0.8, 1.4), Speed = NumberRange.new(3, 6),
		EmissionDirection = Enum.NormalId.Top, Size = E.nsk({ { 0, 0.35 }, { 1, 0 } }), Transparency = E.nsk({ { 0, 0.2 }, { 1, 1 } }), Color = E.cs(CRIMSON_HOT, CRIMSON) })
	-- 2D: the crimson mark that locks onto YOU; creeping smoke behind you
	local ov = E.overlay("JudasOverlay", 14)
	local vp, SC = E.vp, E.SC
	local mark = E.img(ov, E.IMG.ring, { Name = "Mark", Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(vp.Y * 1.2, vp.Y * 1.2), ImageColor3 = CRIMSON_HOT, ImageTransparency = 1, ZIndex = 15 })
	local ticks = {}
	for i = 0, 3 do
		local tk = E.inst("Frame", { Name = "Tick", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = CRIMSON_HOT, BorderSizePixel = 0, BackgroundTransparency = 1,
			Size = UDim2.fromOffset(4, 26 * SC + 6), Rotation = i * 90, ZIndex = 15 }, ov)
		table.insert(ticks, tk)
	end
	local creep = {}
	for i = 1, 6 do
		local left = i % 2 == 1
		local im = E.img(ov, (i % 2 == 0) and E.IMG.smoke or E.IMG.smoke2, { Name = "Creep", Position = UDim2.fromScale(left and -0.2 or 1.2, E.rnd(0.15, 0.9)),
			Size = UDim2.fromOffset(vp.Y * 0.9, vp.Y * 0.6), ImageColor3 = Color3.fromRGB(14, 6, 20), ImageTransparency = 1, ZIndex = 14, Rotation = E.rnd(-20, 20) })
		table.insert(creep, { l = im, left = left })
	end

	-- ---------- life in the air (polish v483): silver coins hanging and turning in the air between the pillars, crimson embers rising
	-- out of the fog, and dark smoke wisps sliding past the lens in the foreground (parallax) ----------
	local floatCoins = {}
	for i = 1, 12 do
		local a = rr:NextNumber() * math.pi * 2
		local base = (farTop + povTop) / 2 + Vector3.new(math.cos(a) * (7 + rr:NextNumber() * 10), 2 + rr:NextNumber() * 9, math.sin(a) * 12)
		local c = part({ Name = "HangingSilver", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 0.9, 0.9), Color = Color3.fromRGB(226, 228, 240),
			Material = Enum.Material.Neon, Transparency = 0.05, CFrame = CFrame.new(base) }, set)
		table.insert(floatCoins, { p = c, base = base, ph = rr:NextNumber() * 6, sp = 0.6 + rr:NextNumber() * 1.2 })
	end
	E.at(10.4, function() for _, c in ipairs(floatCoins) do c.p.Transparency = 1 end end)
	E.every(function(t)
		if t < T.power then return true end
		if t >= 10.4 then return false end
		for _, c in ipairs(floatCoins) do
			c.p.CFrame = CFrame.new(c.base + Vector3.new(0, math.sin(t * 0.9 + c.ph) * 0.6, 0)) * CFrame.Angles(t * c.sp + c.ph, t * c.sp * 0.7, 0)
		end
		return true
	end)
	local emberSrc = part({ Name = "EmberSea", Size = Vector3.new(60, 1, 60), Transparency = 1, CFrame = CFrame.new((farTop + povTop) / 2 + Vector3.new(0, -8, 0)) }, set)
	E.emitter(emberSrc, { Texture = E.IMG.glow, Shape = Enum.ParticleEmitterShape.Box, Lifetime = NumberRange.new(4, 6), Speed = NumberRange.new(1.5, 3.5),
		EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(25, 25), Size = E.nsk({ { 0, 0.32 }, { 1, 0.08 } }),
		Transparency = E.nsk({ { 0, 1 }, { 0.15, 0.05 }, { 1, 1 } }), Color = E.cs(CRIMSON_HOT, Color3.fromRGB(255, 170, 120)), LightEmission = 1, Rate = 14 * E.QUAL })
	local fgWisps = {}
	local fgOv = E.overlay("JudasFG", 13)
	for i = 1, 3 do
		local im = E.img(fgOv, (i % 2 == 0) and E.IMG.smoke or E.IMG.smoke2, { Name = "FgWisp", Position = UDim2.fromScale(i == 2 and 1.3 or -0.3, 0.25 + 0.3 * i),
			Size = UDim2.fromOffset(E.vp.Y * 1.1, E.vp.Y * 0.7), ImageColor3 = Color3.fromRGB(40, 14, 44), ImageTransparency = 1, ZIndex = 13, Rotation = E.rnd(-15, 15) })
		table.insert(fgWisps, im)
	end
	E.at(T.power + 0.1, function()
		for i, im in ipairs(fgWisps) do
			im.ImageTransparency = 0.35
			E.tween(im, 2.6 + 0.4 * i, { Position = UDim2.fromScale(i == 2 and -0.4 or 1.4, im.Position.Y.Scale - 0.08), ImageTransparency = 0.7 }, Enum.EasingStyle.Linear)
		end
	end)
	E.at(8.9, function() for _, im in ipairs(fgWisps) do im.Visible = false end end)
	-- "MARKED": what his blessing does to you, said under the lock-on ring
	local marked = E.text(ov, { Text = "MARKED", Font = Enum.Font.GrenzeGotisch, TextSize = math.floor(44 * SC), TextColor3 = CRIMSON_HOT, TextTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.74), Size = UDim2.new(1, 0, 0, math.floor(60 * SC)), ZIndex = 16 })
	local markedStroke = E.tstroke(marked, Color3.fromRGB(20, 4, 10), 2, 1)
	E.at(8.25, function()
		marked.TextTransparency = 0 markedStroke.Transparency = 0.1
		marked.TextSize = math.floor(70 * SC)
		E.tween(marked, 0.22, { TextSize = math.floor(44 * SC) }, Enum.EasingStyle.Back)
	end)
	E.at(8.75, function() E.tween(marked, 0.15, { TextTransparency = 1 }) E.tween(markedStroke, 0.15, { Transparency = 1 }) end)

	-- ---------- P1 6.5-8.9: the next pillar. He flips a coin, lets the silver fall, and marks YOU ----------
	local eye = povTop + Vector3.new(0.6, 4.6, 0)
	local farHead = farTop + Vector3.new(0, 4.6, 0)
	E.at(T.power, function()
		E.setCam(CFrame.lookAt(eye + Vector3.new(2.6, 0.9, -2.5), farHead + Vector3.new(0, -0.6, 0)), 52)
	end)
	E.every(function(t)
		if t < T.power then return true end
		if t >= 8.9 then return false end
		local k = (t - T.power) / (8.9 - T.power)
		local s = E.sine(k)
		local pos = eye + Vector3.new(2.6 - 2.6 * s, 0.9 - 0.7 * s, -2.5 + 10.5 * s)
		E.setCam(CFrame.lookAt(pos, farHead + Vector3.new(0, -0.8 + 0.3 * s, 0)), 52 - 20 * s)
		return true
	end)
	E.at(7.05, function() E.setPose("flip", 0.25, "snap") end)
	E.at(7.25, function() throwCoin(1, 7.25, Vector3.new(0.3, 11, -0.6)) end)
	E.at(7.75, function() E.setPose("idle", 0.4) end)
	E.at(7.85, function()
		for i = 2, 6 do throwCoin(i, 7.85 + i * 0.03, Vector3.new(rr:NextNumber() * 4 - 2, rr:NextNumber() * 2 + 1, -rr:NextNumber() * 3 - 2)) end
	end)
	E.at(8.2, function()
		mark.ImageTransparency = 0.1
		E.tween(mark, 0.28, { Size = UDim2.fromOffset(vp.Y * 0.32, vp.Y * 0.32), ImageTransparency = 0 }, Enum.EasingStyle.Back)
		for i, tk in ipairs(ticks) do
			local a = (i - 1) * math.pi / 2
			local r0, r1 = vp.Y * 0.5, vp.Y * 0.2
			tk.Position = UDim2.new(0.5, math.sin(a) * r0, 0.5, -math.cos(a) * r0)
			tk.BackgroundTransparency = 0
			E.tween(tk, 0.28, { Position = UDim2.new(0.5, math.sin(a) * r1, 0.5, -math.cos(a) * r1) }, Enum.EasingStyle.Back)
		end
		E.setShake(0.15)
		task.delay(0.15, function() E.setShake(0) end)
	end)
	E.at(8.75, function()
		E.tween(mark, 0.15, { ImageTransparency = 1 })
		for _, tk in ipairs(ticks) do E.tween(tk, 0.15, { BackgroundTransparency = 1 }) end
	end)
	E.every(function(t)
		if t < 7.2 then return true end
		if t > 10.5 then for _, c in ipairs(coinParts) do c.p.Transparency = 1 end return false end
		for _, c in ipairs(coinParts) do
			if c.on then
				local k = t - c.t0
				if k >= 0 then
					local pos = c.from + c.v * k + Vector3.new(0, -24, 0) * k * k * 0.5
					c.p.CFrame = CFrame.new(pos) * CFrame.Angles(k * c.spin, k * c.spin * 0.6, 0)
				end
			end
		end
		return true
	end)

	-- ---------- P2 8.9-10.4: close on him. He sinks into his own shadow and is gone ----------
	E.at(8.9, function()
		E.setPose("menace", 0.5)
		tween(key, 0.4, { Brightness = 2.2 })
		if hl then tween(hl, 0.4, { OutlineTransparency = 0.5 }) end
		E.lightTo({ Ambient = Color3.fromRGB(150, 76, 120) }, 0.4)
	end)
	E.every(function(t)
		if t < 8.9 then return true end
		if t >= 10.4 then return false end
		local k = (t - 8.9) / 1.5
		local ang = math.rad(-28 + 22 * k)
		local d = 7.2 - 1.6 * E.sine(k)
		local tgt = farTop + Vector3.new(0, 4.0, 0)
		local pos = tgt + Vector3.new(math.sin(ang) * d, -1.1 + 0.4 * k, -math.cos(ang) * d)
		E.setCam(CFrame.lookAt(pos, tgt + Vector3.new(0, -0.3, 0)), 40)
		return true
	end)
	E.at(9.3, function()
		tween(pool, 0.5, { Size = Vector3.new(0.06, 6.5, 6.5) }, Enum.EasingStyle.Quart)
		tween(poolEdge, 0.5, { Size = Vector3.new(0.04, 7.0, 7.0) }, Enum.EasingStyle.Quart)
		shadowSmoke.Rate = 40 * E.QUAL
		wisps.Rate = 18 * E.QUAL
		pcall(function() shadowSmoke:Emit(math.floor(14 * E.QUAL)) end)
	end)
	E.at(9.45, function()
		if not av then return end
		for _, d in ipairs(av.model:GetDescendants()) do
			if d:IsA("BasePart") and d ~= av.hrp then
				tween(d, 0.6, { Color = Color3.fromRGB(12, 6, 18) })
				task.delay(0.35, function() if d.Parent then tween(d, 0.45, { Transparency = 1 }) end end)
			elseif d:IsA("Decal") then tween(d, 0.7, { Transparency = 1 })
			end
		end
		local base = av.hrp.CFrame
		E.every(function(t)
			if t > 10.25 then return false end
			local k = E.clamp01((t - 9.45) / 0.8)
			av.hrp.CFrame = base * CFrame.new(0, -2.4 * E.easeIn(k), 0)
			return true
		end)
	end)
	E.at(10.05, function()
		shadowSmoke.Rate = 0
		wisps.Rate = 0
		tween(pool, 0.35, { Size = Vector3.new(0.06, 0.1, 0.1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tween(poolEdge, 0.35, { Size = Vector3.new(0.04, 0.1, 0.1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end)

	-- ---------- P3 10.4-12.6: the empty pillar... smoke creeps in from behind... whip-pan: he is RIGHT behind you ----------
	local behind = povTop + Vector3.new(0.4, 3, -5.0) -- where he steps out (behind the camera)
	E.at(10.4, function()
		-- restore his body (shadow-dark, then lit) and put him behind you, facing the camera
		if av then
			for d, o in pairs(orig) do
				if d.Parent then
					d.Transparency = o.tr
					if o.c then d.Color = Color3.fromRGB(14, 8, 20) end
				end
			end
			av.hrp.CFrame = CFrame.lookAt(behind, eye + Vector3.new(0, -1.5, 0))
			E.setPose("raise", 0.01)
		end
		tween(povRim, 0.1, { Brightness = 0 })
	end)
	E.every(function(t)
		if t < 10.4 then return true end
		if t >= T.trans then return false end
		local camPos = eye + Vector3.new(0, 0.1, 0)
		local yaw
		if t < 11.2 then
			yaw = 0
			local k = (t - 10.4) / 0.8
			E.setCam(CFrame.lookAt(camPos, farHead + Vector3.new(0, -1.2, 0)) * CFrame.Angles(0, 0, math.rad(-1.5 * k)), 34 + 2 * k)
			E.blur.Size = 0
		elseif t < 11.55 then
			local k = E.smooth((t - 11.2) / 0.35)
			yaw = math.pi * k
			local look = CFrame.lookAt(camPos, camPos + Vector3.new(0, -0.05, 1))
			E.setCam(look * CFrame.Angles(0, yaw, 0), 40)
			E.blur.Size = 22 * math.sin(math.pi * k)
		else
			local k = E.clamp01((t - 11.55) / 1.05)
			local look = CFrame.lookAt(camPos + Vector3.new(0, -0.1, -0.25 * k), behind + Vector3.new(0, 1.6 + 0.5 * k, 0))
			E.setCam(look, 52 - 6 * k)
			E.blur.Size = 0
		end
		return true
	end)
	E.at(10.6, function()
		for i, c in ipairs(creep) do
			c.l.ImageTransparency = 1
			E.tween(c.l, 0.9, { ImageTransparency = 0.25, Position = UDim2.fromScale(c.left and E.rnd(0.02, 0.18) or E.rnd(0.82, 0.98), c.l.Position.Y.Scale) }, Enum.EasingStyle.Sine)
		end
		E.tween(E.cc, 0.8, { Brightness = -0.03, Saturation = -0.15 })
	end)
	E.at(11.2, function()
		for _, c in ipairs(creep) do E.tween(c.l, 0.25, { ImageTransparency = 1 }) end
		tween(key, 0.01, { Brightness = 0 })
	end)
	E.at(11.5, function()
		-- he is lit from below in crimson, the silver key catches his face and the blade
		for d, o in pairs(orig) do if d.Parent and o.c then tween(d, 0.25, { Color = o.c }) end end
		for _, e in ipairs(eyes) do e.ImageTransparency = 0.05 end
		tween(upL, 0.2, { Brightness = 3 })
		tween(faceL, 0.25, { Brightness = 1.4 })
		if hl then hl.OutlineTransparency = 0.25 end
		E.lightTo({ Ambient = Color3.fromRGB(196, 84, 104), OutdoorAmbient = Color3.fromRGB(150, 60, 80) }, 0.2)
		E.setShake(0.25)
		task.delay(0.2, function() E.setShake(0.05) end)
		E.tween(E.cc, 0.2, { Brightness = 0, Saturation = 0 })
	end)
	E.at(11.85, function() glint(E, dagger and dagger.glint, 3.4) end)
	E.at(12.4, function() E.setPose("strike", 0.18, "snap") E.setShake(0.5) end)
	-- ---------- TRANSITION 12.6-14.3: THE SLASH CUT ----------
	scene.transition(E, ov)
end

-- three crimson slashes cut the screen; darkness pours out of each cut and swallows the frame (the flash is held 2 frames, never more)
function scene.transition(E, ov)
	local T, vp = E.T, E.vp
	local diag = math.sqrt(vp.X * vp.X + vp.Y * vp.Y)
	local cuts = {
		{ t = T.trans, a = -28, c = Vector2.new(0.5, 0.48) },
		{ t = T.trans + 0.24, a = 34, c = Vector2.new(0.46, 0.55) },
		{ t = T.trans + 0.5, a = -6, c = Vector2.new(0.5, 0.5) },
	}
	local gaps = {}
	for i, c in ipairs(cuts) do
		E.at(c.t, function()
			local cx, cy = vp.X * c.c.X, vp.Y * c.c.Y
			-- the slash arc sweeping through
			local arc = E.img(ov, E.IMG.slash, { Name = "SlashArc", Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(diag * 0.3, diag * 0.15),
				Rotation = c.a, ImageColor3 = Color3.fromRGB(255, 120, 130), ImageTransparency = 0, ZIndex = 16 })
			E.tween(arc, 0.14, { Size = UDim2.fromOffset(diag * 1.25, diag * 0.42) }, Enum.EasingStyle.Quart)
			task.delay(0.1, function() if arc.Parent then E.tween(arc, 0.2, { ImageTransparency = 1 }) end end)
			-- the cut: a black gap that opens along the line, its lips glowing crimson
			local gap = E.inst("Frame", { Name = "Cut", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(0, 2),
				BackgroundColor3 = Color3.fromRGB(0, 0, 0), BorderSizePixel = 0, Rotation = c.a, ZIndex = 15 }, ov)
			local lip = E.stroke(gap, Color3.fromRGB(255, 50, 72), 3, 0)
			local core = E.inst("Frame", { Name = "Line", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0, 3),
				BackgroundColor3 = Color3.fromRGB(255, 236, 238), BorderSizePixel = 0, ZIndex = 16 }, gap)
			E.tween(gap, 0.12, { Size = UDim2.fromOffset(diag * 1.3, 4) }, Enum.EasingStyle.Quart)
			task.delay(0.2, function() if core.Parent then E.tween(core, 0.3, { BackgroundTransparency = 1 }) end end)
			table.insert(gaps, { f = gap, lip = lip })
			E.flash(Color3.fromRGB(255, 210, 214), 0.017, 0.12, i == 1 and 0.85 or 0.5)
			E.setShake(0.6 - 0.15 * i)
		end)
	end
	-- polish v483: the strike FREEZES the frame in crimson; "BETRAYED." slams in, thirty pieces of silver burst out of it, the third
	-- slash cuts the word in two and the halves slide apart along the cut
	local SC = E.SC
	local wordBox = E.inst("Frame", { Name = "Betrayed", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(vp.X, math.floor(190 * SC)), BackgroundTransparency = 1, ZIndex = 17, Visible = false }, ov)
	local halves = {}
	for h = 0, 1 do
		local clip = E.inst("Frame", { Name = "Half" .. h, Position = UDim2.fromScale(0, h * 0.5), Size = UDim2.fromScale(1, 0.5), BackgroundTransparency = 1,
			ClipsDescendants = true, ZIndex = 17 }, wordBox)
		E.inst("Frame", { Name = "Band", Position = UDim2.new(0, 0, -h, 0), Size = UDim2.fromScale(1, 2), BackgroundColor3 = Color3.fromRGB(8, 0, 4), BackgroundTransparency = 0.12,
			BorderSizePixel = 0, ZIndex = 17 }, clip)
		local w = E.text(clip, { Text = "BETRAYED.", Font = Enum.Font.GrenzeGotisch, TextSize = math.floor(170 * SC), TextColor3 = Color3.fromRGB(255, 236, 240),
			Position = UDim2.new(0, 0, -h, 0), Size = UDim2.fromScale(1, 2), ZIndex = 18 })
		E.inst("UIGradient", { Rotation = 90, Color = E.cseq({ { 0, Color3.fromRGB(255, 255, 255) }, { 0.5, Color3.fromRGB(255, 120, 132) }, { 1, CRIMSON } }) }, w)
		E.tstroke(w, Color3.fromRGB(30, 0, 8), 3, 0)
		table.insert(halves, clip)
	end
	E.at(T.trans, function()
		E.tween(E.cc, 0.12, { Saturation = -0.55, TintColor = Color3.fromRGB(255, 196, 202), Contrast = 0.3, Brightness = -0.05 })
	end)
	E.at(T.trans + 0.36, function()
		wordBox.Visible = true
		wordBox.Size = UDim2.fromOffset(vp.X * 1.5, math.floor(285 * SC))
		E.tween(wordBox, 0.16, { Size = UDim2.fromOffset(vp.X, math.floor(190 * SC)) }, Enum.EasingStyle.Back)
		E.setShake(0.7)
		for i = 1, 30 do
			local a = (i / 30) * math.pi * 2 + E.rnd(-0.1, 0.1)
			local r = vp.Y * E.rnd(0.45, 0.95)
			local sz = E.rnd(16, 46) * SC
			local c = E.img(ov, E.IMG.coin or SIMG.coin, { Name = "Silver", Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(sz, sz),
				ImageColor3 = Color3.fromRGB(236, 238, 248), Rotation = E.rnd(0, 360), ZIndex = 16 })
			E.tween(c, E.rnd(0.7, 1.1), { Position = UDim2.new(0.5, math.cos(a) * r * 1.4, 0.5, math.sin(a) * r), Rotation = c.Rotation + E.rnd(-540, 540),
				ImageTransparency = 1 }, Enum.EasingStyle.Quart)
		end
	end)
	E.at(T.trans + 0.62, function()
		E.tween(halves[1], 0.7, { Position = UDim2.new(-0.12, 0, -0.18, 0) }, Enum.EasingStyle.Quart)
		E.tween(halves[2], 0.7, { Position = UDim2.new(0.12, 0, 0.68, 0) }, Enum.EasingStyle.Quart)
		for _, hf in ipairs(halves) do
			for _, d in ipairs(hf:GetDescendants()) do if d:IsA("TextLabel") then E.tween(d, 0.75, { TextTransparency = 1 }) elseif d:IsA("UIStroke") then E.tween(d, 0.75, { Transparency = 1 }) elseif d:IsA("Frame") then E.tween(d, 0.6, { BackgroundTransparency = 1 }) end end
		end
	end)
	E.at(T.black, function()
		local look = scene.look
		E.cc.Saturation, E.cc.TintColor, E.cc.Contrast, E.cc.Brightness = look.saturation or 0, look.tint or E.PURE, look.contrast or 0.08, 0
	end)
	-- the cuts open: darkness pours out of each one until the frame is gone
	E.at(T.trans + 0.75, function()
		for i, g in ipairs(gaps) do
			E.tween(g.f, 0.95 + 0.1 * i, { Size = UDim2.fromOffset(diag * 1.3, diag * (0.7 + 0.1 * i)) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			E.tween(g.lip, 1.0, { Thickness = 6, Color = Color3.fromRGB(120, 8, 26) })
		end
		E.setShake(0.15)
	end)
	-- embers drifting out of the last of the light
	E.at(T.trans + 1.1, function()
		for i = 1, 14 do
			local e = E.img(ov, E.IMG.glow, { Name = "Ember", Position = UDim2.fromOffset(vp.X * E.rnd(0.2, 0.8), vp.Y * E.rnd(0.3, 0.7)), Size = UDim2.fromOffset(10, 10),
				ImageColor3 = Color3.fromRGB(255, 70, 80), ImageTransparency = 0.1, ZIndex = 16 })
			E.tween(e, E.rnd(0.5, 0.9), { Position = UDim2.fromOffset(e.Position.X.Offset + E.rnd(-40, 40), e.Position.Y.Offset - E.rnd(30, 90)), ImageTransparency = 1, Size = UDim2.fromOffset(3, 3) })
		end
	end)
	E.at(T.black - 0.05, function() E.setShake(0) end)
	E.at(T.black, function() ov.Visible = false end)
end

-- the reveal: his pillar under the crimson moon, coins drifting down, dagger low, chin down
function scene.reveal(E)
	local C, part, inst = E.center, E.part, E.inst
	local set = inst("Folder", { Name = "Reveal" }, E.world)
	local rv = {}
	local phi0 = math.rad(6)
	local camDir = Vector3.new(math.sin(phi0), 0, -math.cos(phi0))
	local away = -camDir
	local left = Vector3.new(0, 1, 0):Cross(camDir).Unit
	local top = C + Vector3.new(0, -3, 0)
	-- clear the power set (the cut swallowed it)
	local old = E.world:FindFirstChild("Power")
	if old then old:Destroy() end
	if E.av then
		for d, o in pairs(scene._orig or {}) do
			if d.Parent then d.Transparency = o.tr if o.c then d.Color = o.c end end
		end
		for _, d in ipairs(E.av.model:GetDescendants()) do
			if (d:IsA("BillboardGui") and d.Parent == E.av.head) or d:IsA("Highlight") then d:Destroy() end
		end
	end
	pillar(E, set, top, 12, 140, Color3.fromRGB(120, 110, 136))
	local rr = Random.new(4702)
	for i = 1, 6 do
		local a = away * (40 + i * 16) + left * ((i % 2 == 0) and 1 or -1) * (18 + rr:NextNumber() * 40)
		pillar(E, set, C + a + Vector3.new(0, -6 - rr:NextNumber() * 16, 0), 9 + rr:NextNumber() * 5, 140, SLATE:Lerp(SHADOW, 0.35))
	end
	local moon = part({ Name = "Moon", Shape = Enum.PartType.Ball, Size = Vector3.new(24, 24, 24), Color = Color3.fromRGB(255, 84, 96), Material = Enum.Material.Neon,
		CFrame = CFrame.new(C + away * 150 + left * 20 + Vector3.new(0, 34, 0)) }, set)
	local _, mglow = E.billboard(moon, E.IMG.glow, 110, Color3.fromRGB(255, 60, 84), 1, 1.5)
	E.skybox(set, C, 200, Color3.fromRGB(30, 8, 48), Color3.fromRGB(186, 44, 84), E.IMG.skyStars, Color3.fromRGB(240, 226, 255), 0.25, 300)
	local fogBox = part({ Name = "FogSea", Size = Vector3.new(220, 2, 220), Transparency = 1, CFrame = CFrame.new(C + away * 60 + Vector3.new(0, -14, 0)) }, set)
	rv.fog = E.emitter(fogBox, { Texture = E.IMG.smoke, Shape = Enum.ParticleEmitterShape.Box, Lifetime = NumberRange.new(7, 10), Speed = NumberRange.new(0.3, 1),
		Size = E.nsk({ { 0, 22 }, { 1, 34 } }), Transparency = E.nsk({ { 0, 1 }, { 0.3, 0.5 }, { 0.7, 0.55 }, { 1, 1 } }), Color = E.cs(Color3.fromRGB(176, 84, 150)),
		LightEmission = 0.35, RotSpeed = NumberRange.new(-8, 8), Rotation = NumberRange.new(0, 360) })
	pcall(function() rv.fog:Emit(math.floor(24 * E.QUAL)) end)
	-- silver drifting down behind him, crimson embers rising, shadow curling at his feet
	local coinBox = part({ Name = "CoinRain", Size = Vector3.new(26, 1, 10), Transparency = 1, CFrame = CFrame.new(C + away * 7 + Vector3.new(0, 12, 0)) }, set)
	rv.coins = E.emitter(coinBox, { Texture = SIMG.coin, Shape = Enum.ParticleEmitterShape.Box, EmissionDirection = Enum.NormalId.Bottom, Lifetime = NumberRange.new(5, 7),
		Speed = NumberRange.new(2.2, 3.4), Size = E.nsk({ { 0, 0.42 }, { 1, 0.42 } }), Transparency = E.nsk({ { 0, 1 }, { 0.1, 0.15 }, { 0.85, 0.2 }, { 1, 1 } }),
		Color = E.cs(SILVER), LightEmission = 0.25, RotSpeed = NumberRange.new(-120, 120), Rotation = NumberRange.new(0, 360) })
	pcall(function() rv.coins.Brightness = 1.6 end)
	local feet = part({ Name = "Feet", Size = Vector3.new(5, 0.5, 5), Transparency = 1, CFrame = CFrame.new(top + Vector3.new(0, 0.4, 0)) }, set)
	rv.smoke = E.emitter(feet, { Texture = E.IMG.smoke2, Shape = Enum.ParticleEmitterShape.Box, Lifetime = NumberRange.new(2.5, 3.5), Speed = NumberRange.new(0.4, 1),
		EmissionDirection = Enum.NormalId.Top, Size = E.nsk({ { 0, 2 }, { 1, 5 } }), Transparency = E.nsk({ { 0, 1 }, { 0.3, 0.45 }, { 1, 1 } }),
		Color = E.cs(Color3.fromRGB(34, 14, 44)), LightEmission = 0, RotSpeed = NumberRange.new(-20, 20), Rotation = NumberRange.new(0, 360) })
	rv.embers = E.emitter(feet, { Texture = E.IMG.glow, Shape = Enum.ParticleEmitterShape.Box, Lifetime = NumberRange.new(3, 5), Speed = NumberRange.new(0.8, 1.8),
		EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(25, 25), Acceleration = Vector3.new(0, 0.3, 0), Size = E.nsk({ { 0, 0.22 }, { 1, 0.05 } }),
		Transparency = E.nsk({ { 0, 1 }, { 0.15, 0.1 }, { 1, 1 } }), Color = E.cs(CRIMSON_HOT, CRIMSON) })
	local chest = C + Vector3.new(0, 0.6, 0)
	rv.key = E.spot(set, chest + camDir * 7 + left * 3 + Vector3.new(0, 4, 0), chest, Color3.fromRGB(226, 230, 255), 0, 18, 45)
	rv.fill = E.spot(set, chest + camDir * 6 - left * 4 + Vector3.new(0, 0.5, 0), chest, Color3.fromRGB(120, 90, 150), 0, 16, 50)
	rv.rim = E.spot(set, chest + away * 4.5 + Vector3.new(0.5, 3, 0), chest, CRIMSON, 0, 12, 50)
	rv.rim2 = E.spot(set, chest + away * 3.5 - left * 3 + Vector3.new(0, 1, 0), chest, Color3.fromRGB(255, 70, 90), 0, 10, 40)
	rv.pillarTop = E.spot(set, top + camDir * 4 + Vector3.new(0, 2, 0), top, Color3.fromRGB(200, 196, 220), 0, 10, 70)
	rv.avatarCF = CFrame.lookAt(C, C + camDir)
	rv.pose = "hero"
	function rv.camAt(t)
		local k = math.max(0, t - E.T.reveal)
		local d = math.max(8.6, 11.6 + 4.6 * math.exp(-k / 9) - 0.035 * k)
		local phi = phi0 - math.rad(6) * (1 - math.exp(-k / 14)) - math.rad(0.05) * k
		local dir = Vector3.new(math.sin(phi), 0, -math.cos(phi))
		local tgt0 = C + Vector3.new(0, -0.7, 0)
		local pos = tgt0 + dir * d + Vector3.new(0, -0.6 + 0.1 * math.sin(k * 0.35), 0)
		local base = CFrame.lookAt(pos, tgt0)
		local tgt = tgt0 + base.RightVector * (1.7 * d / 11.6)
		return CFrame.lookAt(pos, tgt), 38 + 5.5 * math.exp(-k / 10) - 0.03 * math.min(k, 40)
	end
	function rv.start(E2)
		E.lightTo({ Ambient = Color3.fromRGB(160, 124, 172), OutdoorAmbient = Color3.fromRGB(136, 100, 150) }, 1.0)
		E.tween(rv.key, 2.0, { Brightness = 2.3 })
		E.tween(rv.fill, 2.0, { Brightness = 0.7 })
		E.tween(rv.rim, 1.6, { Brightness = 3.2 })
		E.tween(rv.rim2, 1.8, { Brightness = 1.2 })
		E.tween(rv.pillarTop, 2.0, { Brightness = 1.4 })
		E.tween(mglow, 2.4, { ImageTransparency = 0.35 })
		rv.coins.Rate = 2.4 * E.QUAL
		rv.smoke.Rate = 5 * E.QUAL
		rv.embers.Rate = 9 * E.QUAL
		pcall(function() rv.coins:Emit(math.floor(8 * E.QUAL)) end)
	end
	function rv.update(t, k)
		if E.av then E.av.hrp.CFrame = rv.avatarCF * CFrame.new(0, math.sin(k * 1.4) * 0.03, 0) end
	end
	return rv
end

return scene
