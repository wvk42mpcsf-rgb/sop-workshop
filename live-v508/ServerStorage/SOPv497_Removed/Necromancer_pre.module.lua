-- Necromancer (MYTHICAL) - blessing draw cutscene scene for StarterPlayerScripts.SOPBlessingCutscenes (Tab, Oct 24 2026, SOP Test v477).
-- What his blessing really does (ServerScriptService.Necromancer + KitAbilities "Raise Dead"): he raises skeletons from the ground;
-- they BONE LEAP across the gaps to hunt the nearest enemy and knock them back; every death in the round gives him one more. So:
--   cold open  two green eyes open in the dark
--   quote      Antique serif, carved in bone-white with a sickly green glow; souls drifting up the margins, fog along the bottom
--   power      a green moon over the pillars. He raises his hand: a rune circle burns into the stone and souls spiral round him.
--              Bony hands break up through the pillar top - three skeletons climb out, eyes lit - and one after another they leap
--              the gap to the next pillar and swarm the challenger standing there, knocking him into the void
--   transition DRAGGED UNDER: skeletal hands claw up from the bottom of the screen, green fog boils up behind them and they drag the
--              whole picture down into the dark
--   black      one held beat
--   reveal     on his pillar inside the burning rune circle, two skeletons at his sides, souls circling, green fog
-- AVATAR: placeholder default R6 (the owner). When his real cutscene model exists, set avatar = "<model name>" (see the server script).
-- Fonts: quote Antique, name Creepster-free: banner Antique, tags/ability/speech Merriweather.
local function A(id) return "rbxassetid://" .. tostring(id) end
local SIMG = {
	skull = A(84199293384301), hand = A(101704353653060), soul = A(90617915859883), fog = A(130449499200329), rune = A(103226401285677),
}
local GREEN = Color3.fromRGB(110, 255, 140)
local GHOST = Color3.fromRGB(170, 255, 200)
local BONE = Color3.fromRGB(232, 226, 204)
local VIOLET = Color3.fromRGB(70, 34, 110)
local STONE = Color3.fromRGB(100, 108, 104)

local scene = {
	key = "Necromancer",
	name = "NECROMANCER",
	speaker = "Necromancer",
	avatar = "DEFAULT_R6", -- the ONE swappable avatar reference for this scene
	speech = "Rise. We're not done yet.",
	tagIcon = SIMG.skull,
	IMG = SIMG,
	-- sound: parked (visuals first). Generic approved cues from Infinity's set only: the rune flare, the bones breaking out, the heartbeat
	CUES = {
		{ key = "rune", id = 92021526962903, at = 6.9, vol = 0.45 },
		{ key = "bones", id = 98479830363714, at = 8.35, vol = 0.6 },
		{ key = "black", id = 86077055114599, at = 14.2, vol = 0.55 },
	},
	T = { quote = 1.0, typeStart = 1.5, cps = 17, commaPause = 0.55, quoteOut = 6.1, power = 6.5, trans = 12.2, black = 14.2, reveal = 15.5 },
	quote = {
		lines = { "Every body that falls", "gets back up for me." },
		font = Enum.Font.Antique, size = 52, track = 0.04, mode = "carve",
		top = Color3.fromRGB(244, 240, 222), bot = Color3.fromRGB(190, 230, 196), hot = GREEN, strokeColor = Color3.fromRGB(10, 60, 30), strokeThick = 1.2,
		bgTop = Color3.fromRGB(2, 6, 4), bgMid = Color3.fromRGB(8, 20, 14), bgBot = Color3.fromRGB(2, 6, 4),
		emblem = SIMG.skull, emblemTint = GREEN, emblemTransp = 0.8, emblemScale = 2.1,
	},
	lighting = { Ambient = Color3.fromRGB(108, 136, 124), OutdoorAmbient = Color3.fromRGB(108, 136, 124), Brightness = 1.6, ClockTime = 18.1, ColorShift_Top = Color3.fromRGB(120, 255, 160),
		FogColor = Color3.fromRGB(10, 30, 20), FogStart = 90, FogEnd = 400 },
	look = { bloomIntensity = 0.7, bloomSize = 22, bloomThreshold = 1.1, contrast = 0.12, saturation = -0.05, tint = Color3.fromRGB(232, 255, 238) },
	ui = {
		accent = GREEN, panel = Color3.fromRGB(4, 14, 8), glow = GREEN, nameStroke = Color3.fromRGB(10, 80, 36), nameTop = Color3.fromRGB(246, 244, 228), nameBot = GHOST,
		bannerFont = Enum.Font.Antique, bannerSize = 62, titleFont = Enum.Font.Merriweather, tagFont = Enum.Font.Merriweather, descFont = Enum.Font.Merriweather,
		cdColor = GREEN, plate = Color3.fromRGB(30, 120, 60), plateFont = Enum.Font.Antique, speechFont = Enum.Font.Merriweather, speechSize = 30,
		hint = Color3.fromRGB(210, 255, 222),
	},
	poses = {
		summon = { ["Right Shoulder"] = { 2.4, 0, 0.25 }, ["Left Shoulder"] = { 0.4, 0, -0.35 }, ["Right Hip"] = { -0.08, 0, 0.18 }, ["Left Hip"] = { 0.08, 0, -0.16 },
			Neck = { -0.25, 0, 0 }, RootJoint = { -0.06, 0, 0 } },
		raise = { ["Right Shoulder"] = { 2.1, 0, 0.75 }, ["Left Shoulder"] = { 2.1, 0, -0.75 }, ["Right Hip"] = { -0.1, 0, 0.2 }, ["Left Hip"] = { 0.1, 0, -0.2 },
			Neck = { -0.3, 0, 0 }, RootJoint = { -0.1, 0, 0 } },
		point = { ["Right Shoulder"] = { 1.55, 0, 0.1 }, ["Left Shoulder"] = { 0.2, 0, -0.3 }, ["Right Hip"] = { -0.1, 0, 0.18 }, ["Left Hip"] = { 0.15, 0, -0.15 },
			Neck = { 0.05, -0.1, 0 }, RootJoint = { 0.05, -0.2, 0 } },
		hero = { ["Right Shoulder"] = { 0.9, 0, 0.55 }, ["Left Shoulder"] = { 0.9, 0, -0.55 }, ["Right Hip"] = { -0.05, 0, 0.16 }, ["Left Hip"] = { 0.06, 0, -0.14 },
			Neck = { 0.12, 0, 0 }, RootJoint = { 0, 0.15, 0 } },
	},
}

local function pillar(E, parent, topCenter, diameter, depth, color)
	local p = E.part({ Name = "Pillar", Shape = Enum.PartType.Cylinder, Size = Vector3.new(depth, diameter, diameter), Color = color or STONE,
		Material = Enum.Material.Slate, CFrame = CFrame.new(topCenter - Vector3.new(0, depth / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)) }, parent)
	local cap = E.part({ Name = "Cap", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, diameter + 0.8, diameter + 0.8), Color = (color or STONE):Lerp(Color3.new(1, 1, 1), 0.1),
		Material = Enum.Material.Slate, CFrame = CFrame.new(topCenter - Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)) }, parent)
	return p, cap
end

-- a small skeleton from bone-white parts, moved as one (root = between the feet)
local function skeleton(E, parent, cf, scale)
	local s = { parts = {}, sc = scale or 1 }
	local k = s.sc
	local function add(shape, size, off, color, mat)
		local p = E.part({ Name = "Bone", Shape = shape or Enum.PartType.Block, Size = size * k, Color = color or BONE, Material = mat or Enum.Material.SmoothPlastic }, parent)
		table.insert(s.parts, { p = p, off = CFrame.new(off.Position * k) * (off - off.Position) })
	end
	add(Enum.PartType.Ball, Vector3.new(1.15, 1.15, 1.15), CFrame.new(0, 4.25, 0))
	add(nil, Vector3.new(0.7, 0.28, 0.6), CFrame.new(0, 3.62, -0.08))
	add(nil, Vector3.new(0.2, 0.14, 0.05), CFrame.new(0.22, 4.3, -0.56), GREEN, Enum.Material.Neon)
	add(nil, Vector3.new(0.2, 0.14, 0.05), CFrame.new(-0.22, 4.3, -0.56), GREEN, Enum.Material.Neon)
	add(nil, Vector3.new(0.24, 1.6, 0.24), CFrame.new(0, 2.65, 0.05))
	for i = 0, 2 do add(nil, Vector3.new(1.25 - i * 0.16, 0.14, 0.62), CFrame.new(0, 3.2 - i * 0.32, -0.05)) end
	add(nil, Vector3.new(1.0, 0.3, 0.5), CFrame.new(0, 1.85, 0))
	add(nil, Vector3.new(0.22, 1.7, 0.22), CFrame.new(0.82, 2.55, 0) * CFrame.Angles(0, 0, math.rad(12)))
	add(nil, Vector3.new(0.22, 1.7, 0.22), CFrame.new(-0.82, 2.55, 0) * CFrame.Angles(0, 0, math.rad(-12)))
	add(nil, Vector3.new(0.26, 1.8, 0.26), CFrame.new(0.32, 0.9, 0))
	add(nil, Vector3.new(0.26, 1.8, 0.26), CFrame.new(-0.32, 0.9, 0))
	function s.set(c) for _, q in ipairs(s.parts) do q.p.CFrame = c * q.off end end
	s.set(cf)
	s.cf = cf
	return s
end

-- a challenger (blocky) to be knocked off
local function dummy(E, parent, cf, color)
	local d = { parts = {} }
	local function add(size, off, c)
		local p = E.part({ Name = "Challenger", Size = size, Color = c or color, Material = Enum.Material.SmoothPlastic }, parent)
		table.insert(d.parts, { p = p, off = off })
	end
	add(Vector3.new(2, 2, 1), CFrame.new(0, 0, 0))
	add(Vector3.new(1.2, 1.2, 1.2), CFrame.new(0, 1.6, 0), Color3.fromRGB(200, 180, 150))
	add(Vector3.new(1, 2, 1), CFrame.new(1.5, 0, 0))
	add(Vector3.new(1, 2, 1), CFrame.new(-1.5, 0, 0))
	add(Vector3.new(1, 2, 1), CFrame.new(0.5, -2, 0), Color3.fromRGB(40, 40, 50))
	add(Vector3.new(1, 2, 1), CFrame.new(-0.5, -2, 0), Color3.fromRGB(40, 40, 50))
	function d.set(c) for _, q in ipairs(d.parts) do q.p.CFrame = c * q.off end end
	d.set(cf)
	d.cf = cf
	return d
end

function scene.coldOpen(E)
	local eyes = {}
	for s = -1, 1, 2 do
		local e = E.img(E.root, E.IMG.glow, { Name = "Eye", Position = UDim2.new(0.5, s * 34 * E.SC, 0.46, 0), Size = UDim2.fromOffset(60 * E.SC, 0), ImageColor3 = GREEN, ImageTransparency = 1, ZIndex = 19 })
		table.insert(eyes, e)
	end
	E.at(0.25, function() for _, e in ipairs(eyes) do e.ImageTransparency = 0.05 E.tween(e, 0.18, { Size = UDim2.fromOffset(60 * E.SC, 26 * E.SC) }) end end)
	E.at(0.75, function() for _, e in ipairs(eyes) do E.tween(e, 0.15, { Size = UDim2.fromOffset(60 * E.SC, 0), ImageTransparency = 1 }) end end)
end

function scene.quoteDecor(E, q)
	local vp, SC = E.vp, E.SC
	local fogs = {}
	for i = 1, 3 do
		local f = E.img(q, SIMG.fog, { Name = "Fog", Position = UDim2.fromScale(0.5 + (i - 2) * 0.45, 1.0), Size = UDim2.fromOffset(vp.X * 0.9, vp.Y * 0.4),
			ImageColor3 = Color3.fromRGB(60, 140, 90), ImageTransparency = 1, ZIndex = 3 })
		table.insert(fogs, { l = f, x = 0.5 + (i - 2) * 0.45, v = 0.012 * ((i % 2 == 0) and 1 or -1) })
	end
	local souls = {}
	for i = 1, 8 do
		local x = (i % 2 == 0) and E.rnd(0.04, 0.18) or E.rnd(0.82, 0.96)
		local s = E.rnd(26, 44) * SC
		local im = E.img(q, SIMG.soul, { Name = "Soul", Size = UDim2.fromOffset(s, s * 1.4), ImageColor3 = GHOST, ImageTransparency = 1, ZIndex = 4 })
		table.insert(souls, { l = im, x = vp.X * x, y = vp.Y * E.rnd(0.4, 1.1), v = E.rnd(30, 60) * SC, ph = E.rnd(0, 6) })
	end
	E.at(E.T.quote + 0.2, function() for _, f in ipairs(fogs) do E.tween(f.l, 1.0, { ImageTransparency = 0.55 }) end end)
	E.at(E.T.quoteOut, function()
		for _, f in ipairs(fogs) do E.tween(f.l, 0.3, { ImageTransparency = 1 }) end
		for _, s in ipairs(souls) do E.tween(s.l, 0.3, { ImageTransparency = 1 }) end
	end)
	E.every(function(t, dt)
		if t >= E.T.power then return false end
		if t < E.T.quote then return true end
		for _, f in ipairs(fogs) do
			f.x += f.v * (dt or 0.016)
			f.l.Position = UDim2.fromScale(f.x, 1.0 + 0.01 * math.sin(t))
		end
		for _, s in ipairs(souls) do
			s.y -= s.v * (dt or 0.016)
			if s.y < vp.Y * 0.05 then s.y = vp.Y * 1.1 end
			s.l.Position = UDim2.fromOffset(s.x + math.sin(t * 1.5 + s.ph) * 18 * SC, s.y)
			if t < E.T.quoteOut then s.l.ImageTransparency = math.max(0.35, 1 - (s.y / vp.Y) * 0.9) end
		end
		return true
	end)
end

function scene.setup(E)
	local T, C, av = E.T, E.center, E.av
	local part, tween, inst = E.part, E.tween, E.inst
	local set = inst("Folder", { Name = "Power" }, E.world)
	E.skybox(set, C, 200, Color3.fromRGB(4, 10, 12), Color3.fromRGB(36, 96, 66), E.IMG.skyStars, Color3.fromRGB(200, 255, 220), 0.4, 300)
	part({ Name = "Sea", Size = Vector3.new(390, 1, 390), Color = Color3.fromRGB(8, 20, 16), Material = Enum.Material.SmoothPlastic, CFrame = CFrame.new(C + Vector3.new(0, -70, 0)) }, set)
	local moon = part({ Name = "Moon", Shape = Enum.PartType.Ball, Size = Vector3.new(18, 18, 18), Color = Color3.fromRGB(150, 255, 180), Material = Enum.Material.Neon,
		CFrame = CFrame.new(C + Vector3.new(30, 36, 165)) }, set)
	E.billboard(moon, E.IMG.glow, 80, GREEN, 0.4, 1.1)
	local topA = C + Vector3.new(0, -3, 0)
	local topB = C + Vector3.new(30, -3, 10)
	pillar(E, set, topA, 13, 140)
	pillar(E, set, topB, 12, 140)
	local rr = Random.new(7701)
	for i = 1, 9 do
		local ang = rr:NextNumber() * math.pi * 2
		local d = 45 + rr:NextNumber() * 90
		pillar(E, set, C + Vector3.new(math.cos(ang) * d, -3 - rr:NextNumber() * 20, math.sin(ang) * d + 20), 9 + rr:NextNumber() * 6, 140, STONE:Lerp(Color3.fromRGB(20, 30, 26), 0.5))
	end
	local fogBox = part({ Name = "FogSea", Size = Vector3.new(220, 2, 220), Transparency = 1, CFrame = CFrame.new(C + Vector3.new(0, -14, 0)) }, set)
	local fog = E.emitter(fogBox, { Texture = SIMG.fog, Shape = Enum.ParticleEmitterShape.Box, Lifetime = NumberRange.new(7, 10), Speed = NumberRange.new(0.3, 1),
		Size = E.nsk({ { 0, 22 }, { 1, 34 } }), Transparency = E.nsk({ { 0, 1 }, { 0.3, 0.6 }, { 0.7, 0.65 }, { 1, 1 } }), Color = E.cs(Color3.fromRGB(50, 110, 80)),
		LightEmission = 0.2, RotSpeed = NumberRange.new(-8, 8), Rotation = NumberRange.new(0, 360), Rate = 4 * E.QUAL })
	pcall(function() fog:Emit(math.floor(24 * E.QUAL)) end)
	-- the rune circle on his pillar (dark until he calls it)
	local runeP = part({ Name = "Rune", Size = Vector3.new(11, 0.05, 11), Transparency = 1, CFrame = CFrame.new(topA + Vector3.new(0, 0.04, 0)) }, set)
	local rune = inst("Decal", { Texture = SIMG.rune, Face = Enum.NormalId.Top, Color3 = GREEN, Transparency = 1 }, runeP)
	local runeGlow = part({ Name = "RuneGlow", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 11, 11), Color = GREEN, Material = Enum.Material.Neon, Transparency = 1,
		CFrame = CFrame.new(topA + Vector3.new(0, 0.02, 0)) * CFrame.Angles(0, 0, math.rad(90)) }, set)
	local souls = E.emitter(runeP, { Texture = SIMG.soul, Shape = Enum.ParticleEmitterShape.Box, Lifetime = NumberRange.new(1.6, 2.4), Speed = NumberRange.new(2, 4),
		EmissionDirection = Enum.NormalId.Top, Size = E.nsk({ { 0, 1.2 }, { 1, 0.6 } }), Transparency = E.nsk({ { 0, 1 }, { 0.2, 0.25 }, { 1, 1 } }), Color = E.cs(GHOST),
		LightEmission = 0.8, RotSpeed = NumberRange.new(-30, 30), Rotation = NumberRange.new(-20, 20), Acceleration = Vector3.new(0, 1, 0) })
	local hand = av and av.ra and E.emitter(av.ra, { Texture = E.IMG.glow, Lifetime = NumberRange.new(0.4, 0.7), Speed = NumberRange.new(0.5, 1.5), SpreadAngle = Vector2.new(180, 180),
		Size = E.nsk({ { 0, 0.5 }, { 1, 0.1 } }), Transparency = E.nsk({ { 0, 0.1 }, { 1, 1 } }), Color = E.cs(GREEN) })
	local foe = dummy(E, set, CFrame.lookAt(topB + Vector3.new(0.5, 3, 0), topA + Vector3.new(0, 3, 0)), Color3.fromRGB(200, 120, 60))
	local skels = {}
	local spots = { Vector3.new(-3.2, 0, -2.2), Vector3.new(3.4, 0, -1.6), Vector3.new(0.4, 0, 3.4) }
	for i, o in ipairs(spots) do
		local base = topA + o
		local s = skeleton(E, set, CFrame.lookAt(base - Vector3.new(0, 5, 0), base - Vector3.new(0, 5, 0) + Vector3.new(0, 0, -1)), 0.9)
		s.base = base
		table.insert(skels, s)
	end
	local avPos = topA + Vector3.new(0, 3, 0)
	E.at(T.power, function()
		if av then av.hrp.CFrame = CFrame.lookAt(avPos, avPos + Vector3.new(0.2, 0, -1)) end
		E.setPose("summon", 0.5)
		if hand then hand.Rate = 14 * E.QUAL end
	end)
	-- ---------- P1 (6.5-8.3): the rune circle burns in, souls spiral up ----------
	E.at(6.9, function()
		tween(rune, 0.5, { Transparency = 0.05 })
		tween(runeGlow, 0.5, { Transparency = 0.7 })
		souls.Rate = 10 * E.QUAL
		E.setShake(0.15)
	end)
	E.every(function(t)
		if t < T.power then return true end
		if t >= T.trans then return false end
		runeP.CFrame = CFrame.new(topA + Vector3.new(0, 0.04, 0)) * CFrame.Angles(0, t * 0.6, 0)
		if t < 8.3 then
			local k = E.clamp01((t - T.power) / 1.8)
			local a = math.rad(200 - 70 * k)
			local cam = avPos + Vector3.new(math.sin(a) * (11 - 2 * k), 1.5 + 3 * k, math.cos(a) * (11 - 2 * k))
			E.setCam(CFrame.lookAt(cam, avPos + Vector3.new(0, 1, 0)), 48)
		end
		return true
	end)
	-- ---------- P2 (8.3-10.2): skeletons climb up out of the stone ----------
	E.at(8.3, function() E.setPose("raise", 0.3) E.setShake(0.4) end)
	for i, s in ipairs(skels) do
		local t0 = 8.35 + (i - 1) * 0.28
		E.at(t0, function()
			local dust = part({ Name = "Burst", Size = Vector3.new(2, 0.2, 2), Transparency = 1, CFrame = CFrame.new(s.base + Vector3.new(0, 0.1, 0)) }, set)
			local fx = E.emitter(dust, { Texture = E.IMG.smoke, Lifetime = NumberRange.new(0.6, 1), Speed = NumberRange.new(3, 6), SpreadAngle = Vector2.new(50, 50),
				EmissionDirection = Enum.NormalId.Top, Size = E.nsk({ { 0, 1 }, { 1, 3 } }), Transparency = E.nsk({ { 0, 0.4 }, { 1, 1 } }), Color = E.cs(Color3.fromRGB(80, 120, 90)), LightEmission = 0.2 })
			pcall(function() fx:Emit(math.floor(8 * E.QUAL)) end)
		end)
		E.every(function(t)
			if t < t0 then return true end
			local u = E.clamp01((t - t0) / 0.9)
			local e = 1 - (1 - u) ^ 3
			local p = s.base - Vector3.new(0, 5 * (1 - e), 0)
			s.set(CFrame.lookAt(p, p + Vector3.new(0, 0, -1)) * CFrame.Angles(0, 0, math.sin(t * 30) * 0.06 * (1 - u)))
			s.cf = CFrame.lookAt(p, p + Vector3.new(0, 0, -1))
			return u < 1
		end)
	end
	E.every(function(t)
		if t < 8.3 then return true end
		if t >= 10.2 then return false end
		local k = E.clamp01((t - 8.3) / 1.9)
		local cam = topA + Vector3.new(2 - 3 * k, 2.2, -12.5 + 1.5 * k) -- low on the pillar top, the bones climbing out in front of him
		E.setCam(CFrame.lookAt(cam, topA + Vector3.new(0, 2.6, 0)), 54 - 4 * k)
		return true
	end)
	-- ---------- P3 (10.2-12.2): BONE LEAP - one after another across the gap, they swarm the challenger ----------
	E.at(10.2, function() E.setPose("point", 0.2) end)
	local landing = { Vector3.new(-2.6, 0, -2.4), Vector3.new(-2.8, 0, 2.2), Vector3.new(2.2, 0, -2.6) }
	for i, s in ipairs(skels) do
		local t0 = 10.3 + (i - 1) * 0.3
		E.every(function(t)
			if t < t0 then return true end
			local u = E.clamp01((t - t0) / 0.85)
			local from = s.base
			local to = topB + landing[i]
			local p = from:Lerp(to, u) + Vector3.new(0, 10 * 4 * u * (1 - u), 0)
			local dir = (to - from) * Vector3.new(1, 0, 1)
			s.set(CFrame.lookAt(p, p + dir) * CFrame.Angles(math.rad(-30 + 60 * u), 0, 0))
			return u < 1
		end)
	end
	E.at(11.35, function()
		local c0 = foe.cf
		local t0 = 11.35
		E.every(function(t)
			local u = math.min(1, (t - t0) / 1.1)
			local p = c0.Position + Vector3.new(14, 0, 18) * u + Vector3.new(0, 9 * 4 * u * (1 - u) - 26 * u * u, 0)
			foe.set(CFrame.new(p) * (c0 - c0.Position) * CFrame.Angles(u * 8, u * 3, u * 5))
			return u < 1
		end)
		E.setShake(0.6)
		local ring = part({ Name = "HitRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 2, 2), Color = GREEN, Material = Enum.Material.Neon, Transparency = 0.2,
			CFrame = CFrame.new(topB + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90)) }, set)
		tween(ring, 0.4, { Size = Vector3.new(0.3, 22, 22), Transparency = 1 }, Enum.EasingStyle.Quart)
		E.flash(Color3.fromRGB(190, 255, 210), 0.017, 0.1, 0.4)
	end)
	E.every(function(t)
		if t < 10.2 then return true end
		if t >= T.trans then return false end
		local k = E.clamp01((t - 10.2) / 2)
		-- wide side view across the gap, both pillars in frame, then pushing toward the challenger
		local mid = topA:Lerp(topB, 0.5 + 0.25 * k)
		local cam = mid + Vector3.new(-6, 7 - 2 * k, -26 + 6 * k)
		E.setCam(CFrame.lookAt(cam, mid + Vector3.new(0, 2.5, 0)), 56 - 6 * k)
		return true
	end)
	-- ---------- TRANSITION 12.2-14.2: DRAGGED UNDER (the engine leaves the transition to the scene) ----------
	scene.transition(E, E.overlay("NecroUnder", 15))
end

-- DRAGGED UNDER: bony hands claw up from the bottom, green fog boils up behind them, and they drag the picture down into the dark
function scene.transition(E, ov)
	local T, vp, SC = E.T, E.vp, E.SC
	local t0 = T.trans
	local dark = E.inst("Frame", { Name = "Under", AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromScale(0, 1.05), Size = UDim2.fromScale(1, 1.1),
		BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 15 }, ov)
	local fogTop = E.img(dark, SIMG.fog, { Name = "FogEdge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(1.6, 0, 0, vp.Y * 0.5),
		ImageColor3 = Color3.fromRGB(70, 170, 110), ImageTransparency = 0.25, ZIndex = 16 })
	local hands = {}
	for i = 1, 7 do
		local x = (i - 0.5) / 7 + E.rnd(-0.03, 0.03)
		local s = vp.Y * E.rnd(0.42, 0.6)
		local h = E.img(ov, SIMG.hand, { Name = "Hand", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(x, 0, 1.0, 0), Size = UDim2.fromOffset(s * 0.62, s),
			ImageColor3 = BONE, Rotation = E.rnd(-14, 14), ZIndex = 17 })
		table.insert(hands, { l = h, x = x, s = s, d = E.rnd(0, 0.25) })
	end
	E.every(function(t)
		if t < t0 then return true end
		if t >= T.black then return false end
		local k = t - t0
		for _, h in ipairs(hands) do
			-- hands claw up (0-0.6 s), grip (0.6-0.9), then everything is hauled down (0.9-1.8)
			local up = E.clamp01((k - h.d) / 0.55)
			local y = 1.0 - 0.62 * (1 - (1 - up) ^ 3)
			if k > 0.95 then y = 0.38 + 1.3 * E.clamp01((k - 0.95) / 0.85) ^ 2 end
			h.l.Position = UDim2.new(h.x, math.sin(t * 13 + h.x * 9) * 3 * SC, y, 0)
		end
		-- the darkness rises with the hands, then swallows the frame
		local dy = 1.05 - 0.55 * E.smooth(E.clamp01(k / 0.8))
		if k > 0.9 then dy = 0.5 - 0.6 * E.smooth(E.clamp01((k - 0.9) / 0.75)) end
		dark.Position = UDim2.fromScale(0, dy)
		return true
	end)
	E.at(t0 + 0.6, function() E.setShake(0.5) end)
	E.at(t0 + 0.95, function() E.setShake(0.9) end)
	E.at(t0 + 1.7, function() E.setShake(0) end)
	E.at(T.black, function() ov.Visible = false end)
end

-- the reveal: inside the burning rune circle, two skeletons at his sides, souls circling, green fog
function scene.reveal(E)
	local C, part, inst = E.center, E.part, E.inst
	local old = E.world:FindFirstChild("Power")
	if old then old:Destroy() end
	if E.av then for _, d in ipairs(E.av.model:GetDescendants()) do if d:IsA("ParticleEmitter") then d:Destroy() end end end
	local set = inst("Folder", { Name = "Reveal" }, E.world)
	local rv = {}
	local phi0 = math.rad(6)
	local camDir = Vector3.new(math.sin(phi0), 0, -math.cos(phi0))
	local away = -camDir
	local left = Vector3.new(0, 1, 0):Cross(camDir).Unit
	local top = C + Vector3.new(0, -3, 0)
	E.skybox(set, C, 200, Color3.fromRGB(4, 10, 12), Color3.fromRGB(40, 104, 72), E.IMG.skyStars, Color3.fromRGB(200, 255, 220), 0.4, 300)
	part({ Name = "Sea", Size = Vector3.new(390, 1, 390), Color = Color3.fromRGB(8, 20, 16), Material = Enum.Material.SmoothPlastic, CFrame = CFrame.new(C + Vector3.new(0, -70, 0)) }, set)
	pillar(E, set, top, 13, 140)
	local rr = Random.new(7702)
	for i = 1, 6 do
		local a = away * (40 + i * 16) + left * ((i % 2 == 0) and 1 or -1) * (18 + rr:NextNumber() * 40)
		pillar(E, set, C + a + Vector3.new(0, -6 - rr:NextNumber() * 16, 0), 9 + rr:NextNumber() * 5, 140, STONE:Lerp(Color3.fromRGB(20, 30, 26), 0.5))
	end
	local moon = part({ Name = "Moon", Shape = Enum.PartType.Ball, Size = Vector3.new(18, 18, 18), Color = Color3.fromRGB(150, 255, 180), Material = Enum.Material.Neon,
		CFrame = CFrame.new(C + away * 150 - left * 36 + Vector3.new(0, 30, 0)) }, set)
	local _, mglow = E.billboard(moon, E.IMG.glow, 80, GREEN, 1, 1.1)
	rv.runeP = part({ Name = "Rune", Size = Vector3.new(11, 0.05, 11), Transparency = 1, CFrame = CFrame.new(top + Vector3.new(0, 0.04, 0)) }, set)
	inst("Decal", { Texture = SIMG.rune, Face = Enum.NormalId.Top, Color3 = GREEN, Transparency = 0.05 }, rv.runeP)
	part({ Name = "RuneGlow", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 11, 11), Color = GREEN, Material = Enum.Material.Neon, Transparency = 0.75,
		CFrame = CFrame.new(top + Vector3.new(0, 0.02, 0)) * CFrame.Angles(0, 0, math.rad(90)) }, set)
	rv.skels = {}
	for s = -1, 1, 2 do
		local base = top + left * (3.6 * s) + away * 1.2
		local sk = skeleton(E, set, CFrame.lookAt(base, base + camDir), 0.85)
		sk.base = base
		table.insert(rv.skels, sk)
	end
	rv.souls = E.emitter(rv.runeP, { Texture = SIMG.soul, Shape = Enum.ParticleEmitterShape.Box, Lifetime = NumberRange.new(2.4, 3.4), Speed = NumberRange.new(1.2, 2.4),
		EmissionDirection = Enum.NormalId.Top, Size = E.nsk({ { 0, 1.1 }, { 1, 0.6 } }), Transparency = E.nsk({ { 0, 1 }, { 0.2, 0.3 }, { 1, 1 } }), Color = E.cs(GHOST),
		LightEmission = 0.8, RotSpeed = NumberRange.new(-30, 30), Rotation = NumberRange.new(-20, 20) })
	local fogBox = part({ Name = "FogSea", Size = Vector3.new(220, 2, 220), Transparency = 1, CFrame = CFrame.new(C + away * 60 + Vector3.new(0, -12, 0)) }, set)
	rv.fog = E.emitter(fogBox, { Texture = SIMG.fog, Shape = Enum.ParticleEmitterShape.Box, Lifetime = NumberRange.new(7, 10), Speed = NumberRange.new(0.3, 1),
		Size = E.nsk({ { 0, 22 }, { 1, 34 } }), Transparency = E.nsk({ { 0, 1 }, { 0.3, 0.6 }, { 0.7, 0.65 }, { 1, 1 } }), Color = E.cs(Color3.fromRGB(50, 110, 80)),
		LightEmission = 0.2, RotSpeed = NumberRange.new(-8, 8), Rotation = NumberRange.new(0, 360) })
	pcall(function() rv.fog:Emit(math.floor(22 * E.QUAL)) end)
	local chest = C + Vector3.new(0, 0.6, 0)
	rv.key = E.spot(set, chest + camDir * 7 + left * 3 + Vector3.new(0, 4, 0), chest, Color3.fromRGB(226, 246, 236), 0, 18, 45)
	rv.up = E.spot(set, top + camDir * 2 + Vector3.new(0, 0.5, 0), chest + Vector3.new(0, 1, 0), GREEN, 0, 12, 70)
	rv.avatarCF = CFrame.lookAt(C, C + camDir)
	rv.pose = "hero"
	function rv.camAt(t)
		local k = math.max(0, t - E.T.reveal)
		local d = math.max(9.4, 12.4 + 4.4 * math.exp(-k / 9) - 0.035 * k)
		local phi = phi0 - math.rad(6) * (1 - math.exp(-k / 14)) - math.rad(0.05) * k
		local dir = Vector3.new(math.sin(phi), 0, -math.cos(phi))
		local tgt0 = C + Vector3.new(0, -0.7, 0)
		local pos = tgt0 + dir * d + Vector3.new(0, -0.8 + 0.1 * math.sin(k * 0.35), 0)
		local base = CFrame.lookAt(pos, tgt0)
		local tgt = tgt0 + base.RightVector * (1.7 * d / 12.4)
		return CFrame.lookAt(pos, tgt), 40 + 5.5 * math.exp(-k / 10) - 0.03 * math.min(k, 40)
	end
	function rv.start(E2)
		E.lightTo({ Ambient = Color3.fromRGB(104, 130, 118), OutdoorAmbient = Color3.fromRGB(96, 122, 110) }, 1.5)
		E.tween(rv.key, 2.0, { Brightness = 2.1 })
		E.tween(rv.up, 1.6, { Brightness = 2.4 })
		E.tween(mglow, 2.4, { ImageTransparency = 0.4 })
		rv.souls.Rate = 4 * E.QUAL
		rv.fog.Rate = 3 * E.QUAL
	end
	function rv.update(t, k)
		if E.av then E.av.hrp.CFrame = rv.avatarCF * CFrame.new(0, math.sin(k * 1.4) * 0.03, 0) end
		rv.runeP.CFrame = CFrame.new(C + Vector3.new(0, -2.96, 0)) * CFrame.Angles(0, t * 0.4, 0)
		for i, sk in ipairs(rv.skels) do
			sk.set(CFrame.lookAt(sk.base, sk.base + camDir) * CFrame.Angles(0, 0, math.sin(t * 2 + i * 2) * 0.03) * CFrame.new(0, math.abs(math.sin(t * 2 + i)) * 0.06, 0))
		end
	end
	return rv
end

return scene
