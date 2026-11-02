-- Seraph (CELESTIAL) - blessing draw cutscene scene for StarterPlayerScripts.SOPBlessingCutscenes (Tab, Oct 24 2026, SOP Test v478).
-- What her blessing really does (KitAbilities "Glide" + her wings: slow your fall, take to the air): so the cutscene is about falling
-- that turns into flying:
--   cold open  a single white feather drifts down through the dark
--   quote      Garamond, each letter fading up out of light; god rays turning slowly behind, feathers drifting
--   power      dawn above a sea of clouds, pillar tops breaking through. A beam of light falls on her pillar and her wings unfold in a
--              burst of feathers. She steps off the edge - drops - and the wings catch: a long, slow glide across the gap. Then she
--              climbs, spiralling up into the sun, a halo kindling over her head
--   transition ASCENSION: the light gathers into a turning halo that opens across the screen, a storm of feathers sweeps in and covers
--              everything, then the feathers fall away into darkness (no white-out: the light is never more than a glow)
--   black      one held beat
--   reveal     on a cloud-ringed pillar top at dawn, wings spread, halo above her head, god rays behind, feathers falling
-- AVATAR: placeholder default R6 (the owner). When her real cutscene model exists, set avatar = "<model name>" (see the server script).
-- Fonts: quote Garamond, name Garamond, tags/ability/speech Merriweather.
local function A(id) return "rbxassetid://" .. tostring(id) end
local SIMG = {
	wing = A(72515256645767), feather = A(129769422811479), rays = A(124838222150871), emblem = A(106304960924839),
}
local GOLD = Color3.fromRGB(255, 230, 140)
local WHITE = Color3.fromRGB(255, 252, 244)
local SKY = Color3.fromRGB(150, 200, 255)
local STONE = Color3.fromRGB(214, 206, 196)

local scene = {
	key = "Seraph",
	name = "SERAPH",
	speaker = "Seraph",
	avatar = "DEFAULT_R6", -- the ONE swappable avatar reference for this scene
	speech = "Gravity is optional.",
	tagIcon = SIMG.feather,
	IMG = SIMG,
	-- sound: parked (visuals first). Generic approved cues from Infinity's set only: the wings opening, the heartbeat in the black
	CUES = {
		{ key = "wings", id = 92021526962903, at = 7.2, vol = 0.5 },
		{ key = "black", id = 86077055114599, at = 14.4, vol = 0.45 },
	},
	T = { quote = 1.0, typeStart = 1.5, cps = 16, commaPause = 0.6, quoteOut = 6.1, power = 6.5, trans = 12.4, black = 14.4, reveal = 15.7 },
	quote = {
		lines = { "Look up.", "That's where I'll be." },
		font = Enum.Font.Garamond, size = 62, track = 0.05, mode = "fade",
		top = Color3.fromRGB(255, 252, 240), bot = GOLD, strokeColor = Color3.fromRGB(120, 96, 40), strokeThick = 0.8,
		bgTop = Color3.fromRGB(10, 14, 30), bgMid = Color3.fromRGB(34, 40, 70), bgBot = Color3.fromRGB(12, 14, 30),
		emblem = SIMG.emblem, emblemTint = GOLD, emblemTransp = 0.78, emblemScale = 2.2,
	},
	lighting = { Ambient = Color3.fromRGB(150, 150, 166), OutdoorAmbient = Color3.fromRGB(150, 150, 166), Brightness = 2.6, ClockTime = 7.2, ColorShift_Top = Color3.fromRGB(255, 226, 170),
		FogColor = Color3.fromRGB(220, 220, 240), FogStart = 120, FogEnd = 500 },
	look = { bloomIntensity = 0.8, bloomSize = 26, bloomThreshold = 1.0, contrast = 0.06, saturation = 0.05, tint = Color3.fromRGB(255, 250, 240) },
	ui = {
		accent = GOLD, panel = Color3.fromRGB(16, 20, 40), glow = GOLD, nameStroke = Color3.fromRGB(150, 110, 30), nameTop = Color3.fromRGB(255, 255, 250), nameBot = GOLD,
		bannerFont = Enum.Font.Garamond, bannerWeight = Enum.FontWeight.Bold, bannerSize = 72, titleFont = Enum.Font.Merriweather, tagFont = Enum.Font.Merriweather, descFont = Enum.Font.Merriweather,
		cdColor = GOLD, plate = Color3.fromRGB(190, 150, 60), plateFont = Enum.Font.Garamond, speechFont = Enum.Font.Merriweather, speechSize = 30,
		hint = Color3.fromRGB(255, 244, 214),
	},
	poses = {
		bless = { ["Right Shoulder"] = { 0.4, 0, 0.55 }, ["Left Shoulder"] = { 0.4, 0, -0.55 }, ["Right Hip"] = { -0.04, 0, 0.1 }, ["Left Hip"] = { 0.04, 0, -0.1 },
			Neck = { -0.25, 0, 0 }, RootJoint = { -0.05, 0, 0 } },
		fall = { ["Right Shoulder"] = { 1.6, 0, 1.2 }, ["Left Shoulder"] = { 1.6, 0, -1.2 }, ["Right Hip"] = { 0.2, 0, 0.1 }, ["Left Hip"] = { -0.1, 0, -0.1 },
			Neck = { 0.2, 0, 0 }, RootJoint = { 0.1, 0, 0 } },
		glide = { ["Right Shoulder"] = { 0.2, 0, 1.3 }, ["Left Shoulder"] = { 0.2, 0, -1.3 }, ["Right Hip"] = { -0.15, 0, 0.05 }, ["Left Hip"] = { -0.05, 0, -0.05 },
			Neck = { 0.15, 0, 0 }, RootJoint = { 0.2, 0, 0 } },
		rise = { ["Right Shoulder"] = { 2.9, 0, 0.2 }, ["Left Shoulder"] = { 2.9, 0, -0.2 }, ["Right Hip"] = { 0, 0, 0.05 }, ["Left Hip"] = { 0, 0, -0.05 },
			Neck = { -0.35, 0, 0 }, RootJoint = { -0.1, 0, 0 } },
		hero = { ["Right Shoulder"] = { 0.55, 0, 0.6 }, ["Left Shoulder"] = { 0.55, 0, -0.6 }, ["Right Hip"] = { -0.04, 0, 0.12 }, ["Left Hip"] = { 0.05, 0, -0.1 },
			Neck = { -0.18, 0.1, 0 }, RootJoint = { 0, 0.12, 0 } },
	},
}

local function pillar(E, parent, topCenter, diameter, depth, color)
	local p = E.part({ Name = "Pillar", Shape = Enum.PartType.Cylinder, Size = Vector3.new(depth, diameter, diameter), Color = color or STONE,
		Material = Enum.Material.Marble, CFrame = CFrame.new(topCenter - Vector3.new(0, depth / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)) }, parent)
	local cap = E.part({ Name = "Cap", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, diameter + 0.8, diameter + 0.8), Color = (color or STONE):Lerp(GOLD, 0.2),
		Material = Enum.Material.Marble, CFrame = CFrame.new(topCenter - Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)) }, parent)
	return p, cap
end

-- white feather wings (own model, welded to her torso) + a halo (a flat gold ring above her head, seen in true perspective)
local function buildWings(E, av)
	if not (av and av.torso) then return nil end
	local w = { parts = {}, decals = {}, model = E.inst("Model", { Name = "SeraphWings" }, E.world) }
	for side = -1, 1, 2 do
		local p = E.part({ Name = "Wing", Size = Vector3.new(6.2, 5.2, 0.05), Transparency = 1, Anchored = false, Massless = true }, w.model)
		local weld = Instance.new("Weld")
		weld.Part0, weld.Part1 = av.torso, p
		weld.C0 = CFrame.new(side * 3.3, 1.2, 0.7) * CFrame.Angles(0, (side < 0) and math.pi or 0, math.rad(-10 * side))
		weld.Parent = p
		for _, f in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
			local d = E.inst("Decal", { Texture = SIMG.wing, Face = f, Color3 = WHITE, Transparency = 1 }, p)
			table.insert(w.decals, d)
		end
		table.insert(w.parts, { p = p, weld = weld, c0 = weld.C0, side = side })
	end
	if av.head then
		local h = E.part({ Name = "Halo", Size = Vector3.new(1.9, 0.05, 1.9), Transparency = 1, Anchored = false, Massless = true }, w.model)
		local hw = Instance.new("Weld") hw.Part0, hw.Part1 = av.head, h hw.C0 = CFrame.new(0, 1.15, 0.1) * CFrame.Angles(math.rad(-12), 0, 0) hw.Parent = h
		w.halo = {}
		for _, f in ipairs({ Enum.NormalId.Top, Enum.NormalId.Bottom }) do
			table.insert(w.halo, E.inst("Decal", { Texture = E.IMG.ring, Face = f, Color3 = GOLD, Transparency = 1 }, h))
		end
		w.haloPart = h
	end
	return w
end
local function wingsOpen(E, w, dur)
	if not w then return end
	for _, d in ipairs(w.decals) do E.tween(d, (dur or 0.3) * 0.6, { Transparency = 0 }) end
	for _, p in ipairs(w.parts) do
		p.weld.C0 = p.c0 * CFrame.new(-p.side * 2.6, -1, 0) * CFrame.Angles(0, -0.9 * p.side, math.rad(60 * p.side))
		E.tween(p.weld, dur or 0.3, { C0 = p.c0 }, Enum.EasingStyle.Back)
	end
end
local function wingsBeat(w, t, amp, speed)
	if not w then return end
	for _, p in ipairs(w.parts) do
		local a = math.sin(t * (speed or 4)) * (amp or 0.1)
		p.weld.C0 = p.c0 * CFrame.Angles(0, a * p.side, a * 0.7 * p.side)
	end
end

function scene.coldOpen(E)
	local f = E.img(E.root, SIMG.feather, { Name = "Feather", Position = UDim2.fromScale(0.52, 0.3), Size = UDim2.fromOffset(46 * E.SC, 46 * E.SC), ImageColor3 = WHITE, ImageTransparency = 1, Rotation = -20, ZIndex = 19 })
	E.at(0.1, function()
		E.tween(f, 0.3, { ImageTransparency = 0.1 })
		E.tween(f, 0.85, { Position = UDim2.fromScale(0.48, 0.55), Rotation = 25 }, Enum.EasingStyle.Sine)
	end)
	E.at(0.7, function() E.tween(f, 0.25, { ImageTransparency = 1 }) end)
end

function scene.quoteDecor(E, q)
	local vp, SC = E.vp, E.SC
	local rays = E.img(q, SIMG.rays, { Name = "Rays", Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(vp.X * 1.3, vp.X * 1.3), ImageColor3 = GOLD, ImageTransparency = 1, ZIndex = 2 })
	local glow = E.img(q, E.IMG.glow, { Name = "Glow", Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(vp.X * 0.9, vp.Y * 0.8), ImageColor3 = Color3.fromRGB(255, 220, 160), ImageTransparency = 1, ZIndex = 2 })
	local feathers = {}
	for i = 1, 12 do
		local s = E.rnd(22, 40) * SC
		local im = E.img(q, SIMG.feather, { Name = "Feather", Size = UDim2.fromOffset(s, s), ImageColor3 = WHITE, ImageTransparency = 1, Rotation = E.rnd(0, 360), ZIndex = 4 })
		local x = (i % 2 == 0) and E.rnd(0.03, 0.2) or E.rnd(0.8, 0.97)
		table.insert(feathers, { l = im, x = vp.X * x, y = vp.Y * E.rnd(-0.2, 1), v = E.rnd(25, 50) * SC, ph = E.rnd(0, 6), r = E.rnd(-40, 40) })
	end
	E.at(E.T.quote + 0.2, function()
		E.tween(rays, 1.2, { ImageTransparency = 0.82 })
		E.tween(glow, 1.2, { ImageTransparency = 0.72 })
	end)
	E.at(E.T.quoteOut, function()
		E.tween(rays, 0.3, { ImageTransparency = 1 }) E.tween(glow, 0.3, { ImageTransparency = 1 })
		for _, f in ipairs(feathers) do E.tween(f.l, 0.3, { ImageTransparency = 1 }) end
	end)
	E.every(function(t, dt)
		if t >= E.T.power then return false end
		if t < E.T.quote then return true end
		rays.Rotation = t * 4
		for _, f in ipairs(feathers) do
			f.y += f.v * (dt or 0.016)
			if f.y > vp.Y * 1.05 then f.y = -vp.Y * 0.05 end
			f.l.Position = UDim2.fromOffset(f.x + math.sin(t * 1.3 + f.ph) * 24 * SC, f.y)
			f.l.Rotation = math.sin(t * 1.3 + f.ph) * f.r
			if t < E.T.quoteOut then f.l.ImageTransparency = 0.25 end
		end
		return true
	end)
end

local function clouds(E, set, center, spread, y, n)
	local box = E.part({ Name = "CloudSea", Size = Vector3.new(spread, 2, spread), Transparency = 1, CFrame = CFrame.new(center + Vector3.new(0, y, 0)) }, set)
	local em = E.emitter(box, { Texture = E.IMG.smoke, Shape = Enum.ParticleEmitterShape.Box, Lifetime = NumberRange.new(8, 11), Speed = NumberRange.new(0.2, 0.8),
		Size = E.nsk({ { 0, 26 }, { 1, 36 } }), Transparency = E.nsk({ { 0, 1 }, { 0.25, 0.25 }, { 0.75, 0.3 }, { 1, 1 } }), Color = E.cs(Color3.fromRGB(255, 250, 244), Color3.fromRGB(236, 230, 240)),
		LightEmission = 0.35, RotSpeed = NumberRange.new(-5, 5), Rotation = NumberRange.new(0, 360), Rate = 4 * E.QUAL })
	pcall(function() em:Emit(math.floor((n or 30) * E.QUAL)) end)
	return em
end

function scene.setup(E)
	local T, C, av = E.T, E.center, E.av
	local part, tween, inst = E.part, E.tween, E.inst
	local set = inst("Folder", { Name = "Power" }, E.world)
	E.skybox(set, C, 200, Color3.fromRGB(96, 150, 230), Color3.fromRGB(255, 222, 176), nil, nil, nil, nil)
	local sun = part({ Name = "Sun", Shape = Enum.PartType.Ball, Size = Vector3.new(22, 22, 22), Color = Color3.fromRGB(255, 246, 214), Material = Enum.Material.Neon,
		CFrame = CFrame.new(C + Vector3.new(-20, 60, 160)) }, set)
	E.billboard(sun, E.IMG.glow, 110, Color3.fromRGB(255, 226, 160), 0.25, 1.1)
	local topA = C + Vector3.new(0, -3, 0)
	local topB = C + Vector3.new(36, -9, 22)
	pillar(E, set, topA, 12, 140)
	pillar(E, set, topB, 12, 140)
	local rr = Random.new(7801)
	for i = 1, 9 do
		local ang = rr:NextNumber() * math.pi * 2
		local d = 40 + rr:NextNumber() * 90
		pillar(E, set, C + Vector3.new(math.cos(ang) * d, -4 - rr:NextNumber() * 10, math.sin(ang) * d + 25), 9 + rr:NextNumber() * 6, 140, STONE:Lerp(SKY, 0.2))
	end
	clouds(E, set, C + Vector3.new(0, 0, 30), 230, -16, 34)
	-- the beam of light on her pillar
	local beam = part({ Name = "Beam", Shape = Enum.PartType.Cylinder, Size = Vector3.new(80, 7, 7), Color = Color3.fromRGB(255, 240, 200), Material = Enum.Material.Neon, Transparency = 1,
		CFrame = CFrame.new(topA + Vector3.new(0, 40, 0)) * CFrame.Angles(0, 0, math.rad(90)) }, set)
	local wings = buildWings(E, av)
	local featherBurst = av and E.emitter(av.torso or av.hrp, { Texture = SIMG.feather, Lifetime = NumberRange.new(1.4, 2.2), Speed = NumberRange.new(4, 9), SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -2, 0), Size = E.nsk({ { 0, 0.7 }, { 1, 0.5 } }), Transparency = E.nsk({ { 0, 0 }, { 0.8, 0.2 }, { 1, 1 } }), Color = E.cs(WHITE),
		LightEmission = 0.4, RotSpeed = NumberRange.new(-120, 120), Rotation = NumberRange.new(0, 360) })
	local trail = av and E.emitter(av.torso or av.hrp, { Texture = SIMG.feather, Lifetime = NumberRange.new(1.5, 2.5), Speed = NumberRange.new(0.5, 1.5), SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -1.5, 0), Size = E.nsk({ { 0, 0.55 }, { 1, 0.4 } }), Transparency = E.nsk({ { 0, 0.1 }, { 1, 1 } }), Color = E.cs(WHITE),
		LightEmission = 0.4, RotSpeed = NumberRange.new(-90, 90), Rotation = NumberRange.new(0, 360) })
	local avPos = topA + Vector3.new(0, 3, 0)
	-- ---------- P1 (6.5-8.4): the beam falls, her wings unfold ----------
	E.at(T.power, function()
		if av then av.hrp.CFrame = CFrame.lookAt(avPos, avPos + Vector3.new(1, 0, 0.6)) end
		E.setPose("bless", 0.6)
	end)
	E.at(6.75, function()
		beam.Transparency = 0.35
		tween(beam, 0.6, { Transparency = 0.6, Size = Vector3.new(80, 5, 5) })
		task.delay(1.2, function() if beam.Parent then tween(beam, 0.6, { Transparency = 1 }) end end)
	end)
	E.at(7.2, function()
		wingsOpen(E, wings, 0.4)
		if featherBurst then pcall(function() featherBurst:Emit(math.floor(26 * E.QUAL)) end) end
		E.flash(Color3.fromRGB(255, 244, 220), 0.017, 0.1, 0.3)
		E.setShake(0.25)
	end)
	E.at(7.5, function() E.setShake(0) end)
	E.every(function(t)
		if t < T.power then return true end
		if t >= 8.4 then return false end
		local k = E.clamp01((t - T.power) / 1.9)
		-- rising up out of the clouds toward her
		local cam = avPos + Vector3.new(-9 + 2 * k, -6 + 7 * E.smooth(k), -11 + 2 * k)
		E.setCam(CFrame.lookAt(cam, avPos + Vector3.new(0, 1.2, 0)), 54 - 8 * k)
		if t > 7.6 then wingsBeat(wings, t, 0.06, 3) end
		return true
	end)
	-- ---------- P2 (8.4-10.3): she steps off - drops - and the wings catch: a slow glide across the gap ----------
	local edge = avPos + Vector3.new(5, 0, 3)
	local glideTo = topB + Vector3.new(-3, 9, -2)
	E.at(8.4, function() E.setPose("fall", 0.25) if trail then trail.Rate = 8 * E.QUAL end end)
	E.at(8.95, function() E.setPose("glide", 0.4) E.setShake(0.2) end)
	E.every(function(t)
		if t < 8.4 then return true end
		if t >= 10.3 then return false end
		local p, look
		if t < 8.95 then
			local u = (t - 8.4) / 0.55
			p = avPos:Lerp(edge, u) - Vector3.new(0, 7 * u * u, 0)
			look = (edge - avPos).Unit
			if av then av.hrp.CFrame = CFrame.lookAt(p, p + look) * CFrame.Angles(-0.6 * u, 0, 0) end
		else
			local u = E.clamp01((t - 8.95) / 1.35)
			local from = edge - Vector3.new(0, 7, 0)
			p = from:Lerp(glideTo, u) + Vector3.new(0, math.sin(u * math.pi) * 2.2, 0)
			look = (glideTo - from) * Vector3.new(1, 0, 1)
			if av then av.hrp.CFrame = CFrame.lookAt(p, p + look) * CFrame.Angles(-0.35, 0, math.sin(t * 2) * 0.12) end
			wingsBeat(wings, t, 0.18, 4)
		end
		local cam = p + Vector3.new(-3, 1.5, -11)
		E.setCam(CFrame.lookAt(cam, p + Vector3.new(2, 0.3, 0)), 56)
		return true
	end)
	-- ---------- P3 (10.3-12.4): she climbs, spiralling up into the sun, a halo kindling over her head ----------
	E.at(10.3, function()
		E.setPose("rise", 0.35)
		if wings and wings.halo then for _, d in ipairs(wings.halo) do tween(d, 0.6, { Transparency = 0 }) end end
	end)
	local riseFrom = glideTo
	E.every(function(t)
		if t < 10.3 then return true end
		if t >= T.trans then return false end
		local u = E.clamp01((t - 10.3) / 2.1)
		local a = u * math.pi * 1.4
		local p = riseFrom + Vector3.new(math.cos(a) * 5 - 5, 26 * u * u + 3 * u, math.sin(a) * 5)
		if av then av.hrp.CFrame = CFrame.lookAt(p, p + Vector3.new(-math.sin(a), 0.8, math.cos(a))) end
		wingsBeat(wings, t, 0.22, 7)
		local cam = riseFrom + Vector3.new(-14, -4 + 10 * u, -12)
		E.setCam(CFrame.lookAt(cam, p + Vector3.new(0, 1, 0)), 58 - 10 * u)
		return true
	end)
	-- ---------- TRANSITION 12.4-14.4: ASCENSION (the engine leaves the transition to the scene) ----------
	scene.transition(E, E.overlay("SeraphAscension", 15))
end

-- ASCENSION: the light gathers into a turning halo that opens across the screen, a storm of feathers sweeps in and covers everything,
-- then the feathers fall away into darkness
function scene.transition(E, ov)
	local T, vp, SC = E.T, E.vp, E.SC
	local t0 = T.trans
	local diag = math.sqrt(vp.X * vp.X + vp.Y * vp.Y)
	local glow = E.img(ov, E.IMG.glow, { Name = "Light", Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(40, 40), ImageColor3 = Color3.fromRGB(255, 236, 190), ImageTransparency = 1, ZIndex = 15 })
	local rays = E.img(ov, SIMG.rays, { Name = "Rays", Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(diag * 0.4, diag * 0.4), ImageColor3 = GOLD, ImageTransparency = 1, ZIndex = 15 })
	local halo = E.img(ov, E.IMG.ring, { Name = "Halo", Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(30, 30), ImageColor3 = GOLD, ImageTransparency = 1, ZIndex = 16 })
	local back = E.inst("Frame", { Name = "Dark", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 17 }, ov)
	local feathers = {}
	for i = 1, 46 do
		local s = E.rnd(50, 110) * SC
		local ang = E.rnd(0, math.pi * 2)
		local f = E.img(ov, SIMG.feather, { Name = "F", Position = UDim2.fromOffset(vp.X * 0.5 + math.cos(ang) * diag * 0.7, vp.Y * 0.45 + math.sin(ang) * diag * 0.7),
			Size = UDim2.fromOffset(s, s), ImageColor3 = Color3.fromRGB(255, 252, 240):Lerp(GOLD, E.rnd(0, 0.3)), ImageTransparency = 1, Rotation = E.rnd(0, 360), ZIndex = 18 })
		table.insert(feathers, { l = f, ang = ang, tx = vp.X * E.rnd(0.02, 0.98), ty = vp.Y * E.rnd(0.02, 0.98), d = E.rnd(0, 0.3), spin = E.rnd(-200, 200), s = s })
	end
	E.at(t0, function()
		glow.ImageTransparency = 0.2
		E.tween(glow, 0.5, { Size = UDim2.fromOffset(vp.X * 0.9, vp.X * 0.9), ImageTransparency = 0.35 })
		E.tween(rays, 0.5, { ImageTransparency = 0.45, Size = UDim2.fromOffset(diag * 1.2, diag * 1.2) })
		halo.ImageTransparency = 0.1
		E.tween(halo, 0.65, { Size = UDim2.fromOffset(diag * 1.4, diag * 1.4) }, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
	end)
	E.every(function(t)
		if t < t0 then return true end
		if t >= T.black then return false end
		local k = t - t0
		rays.Rotation = k * 40
		halo.Rotation = k * 60
		for _, f in ipairs(feathers) do
			local u = E.clamp01((k - 0.35 - f.d) / 0.55)
			if k < 1.15 then
				local e = 1 - (1 - u) ^ 3
				local sx = vp.X * 0.5 + math.cos(f.ang) * diag * 0.7
				local sy = vp.Y * 0.45 + math.sin(f.ang) * diag * 0.7
				f.l.Position = UDim2.fromOffset(sx + (f.tx - sx) * e, sy + (f.ty - sy) * e)
				f.l.ImageTransparency = 1 - 0.95 * math.min(1, u * 3)
			else
				-- the feathers fall away and fade, leaving the dark behind
				local v = E.clamp01((k - 1.15 - f.d * 0.5) / 0.75)
				f.l.Position = UDim2.fromOffset(f.tx + math.sin(k * 3 + f.ang) * 20, f.ty + vp.Y * 0.5 * v * v)
				f.l.ImageTransparency = 0.05 + 0.95 * v
			end
			f.l.Rotation += f.spin * 0.016
		end
		return true
	end)
	E.at(t0 + 0.85, function()
		back.BackgroundTransparency = 0
		glow.ImageTransparency = 1 rays.ImageTransparency = 1 halo.ImageTransparency = 1
	end)
	E.at(T.black, function() ov.Visible = false end)
end

-- the reveal: dawn above the clouds, wings spread, halo, god rays behind, feathers falling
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
	E.skybox(set, C, 200, Color3.fromRGB(100, 156, 236), Color3.fromRGB(255, 224, 180), nil, nil, nil, nil)
	pillar(E, set, top, 12, 140)
	local rr = Random.new(7802)
	for i = 1, 6 do
		local a = away * (40 + i * 16) + left * ((i % 2 == 0) and 1 or -1) * (18 + rr:NextNumber() * 40)
		pillar(E, set, C + a + Vector3.new(0, -6 - rr:NextNumber() * 10, 0), 9 + rr:NextNumber() * 5, 140, STONE:Lerp(SKY, 0.2))
	end
	rv.clouds = clouds(E, set, C + away * 40, 220, -13, 30)
	local sun = part({ Name = "Sun", Shape = Enum.PartType.Ball, Size = Vector3.new(20, 20, 20), Color = Color3.fromRGB(255, 246, 214), Material = Enum.Material.Neon,
		CFrame = CFrame.new(C + away * 150 + left * 18 + Vector3.new(0, 34, 0)) }, set)
	local _, sglow = E.billboard(sun, E.IMG.glow, 100, Color3.fromRGB(255, 226, 160), 1, 1.1)
	local raysP = part({ Name = "RaysAnchor", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.new(C + away * 6 + Vector3.new(0, 3, 0)) }, set)
	local _, rays = E.billboard(raysP, SIMG.rays, 26, GOLD, 1, 1)
	rv.rays = rays
	-- wings: open, spread wide; halo lit
	local wm = E.world:FindFirstChild("SeraphWings")
	rv.welds = {}
	for _, p in ipairs(wm and wm:GetChildren() or {}) do
		for _, d in ipairs(p:GetChildren()) do if d:IsA("Decal") then d.Transparency = 0 end end
		local w = p:FindFirstChildOfClass("Weld")
		if w and p.Name == "Wing" then table.insert(rv.welds, { w = w, c0 = w.C0, side = (w.C0.Position.X > 0) and 1 or -1 }) end
	end
	local feet = part({ Name = "Feet", Size = Vector3.new(8, 0.5, 8), Transparency = 1, CFrame = CFrame.new(top + Vector3.new(0, 9, 0)) }, set)
	rv.feathers = E.emitter(feet, { Texture = SIMG.feather, Shape = Enum.ParticleEmitterShape.Box, EmissionDirection = Enum.NormalId.Bottom, Lifetime = NumberRange.new(4, 6),
		Speed = NumberRange.new(0.8, 1.6), SpreadAngle = Vector2.new(30, 30), Size = E.nsk({ { 0, 0.6 }, { 1, 0.45 } }), Transparency = E.nsk({ { 0, 1 }, { 0.1, 0.1 }, { 0.85, 0.2 }, { 1, 1 } }),
		Color = E.cs(WHITE), LightEmission = 0.4, RotSpeed = NumberRange.new(-60, 60), Rotation = NumberRange.new(0, 360) })
	rv.motes = E.emitter(feet, { Texture = E.IMG.glow, Shape = Enum.ParticleEmitterShape.Box, Lifetime = NumberRange.new(3, 5), Speed = NumberRange.new(0.3, 0.8),
		SpreadAngle = Vector2.new(180, 180), Size = E.nsk({ { 0, 0.2 }, { 1, 0.05 } }), Transparency = E.nsk({ { 0, 1 }, { 0.2, 0.2 }, { 1, 1 } }), Color = E.cs(GOLD) })
	local chest = C + Vector3.new(0, 0.6, 0)
	rv.key = E.spot(set, chest + camDir * 7 + left * 3 + Vector3.new(0, 4, 0), chest, Color3.fromRGB(255, 246, 230), 0, 18, 45)
	rv.rim = E.spot(set, chest + away * 4.5 + Vector3.new(0.5, 3, 0), chest, GOLD, 0, 12, 50)
	rv.avatarCF = CFrame.lookAt(C, C + camDir)
	rv.pose = "hero"
	function rv.camAt(t)
		local k = math.max(0, t - E.T.reveal)
		local d = math.max(10.2, 13.4 + 4.4 * math.exp(-k / 9) - 0.035 * k)
		local phi = phi0 - math.rad(6) * (1 - math.exp(-k / 14)) - math.rad(0.05) * k
		local dir = Vector3.new(math.sin(phi), 0, -math.cos(phi))
		local tgt0 = C + Vector3.new(0, 0, 0)
		local pos = tgt0 + dir * d + Vector3.new(0, -1.4 + 0.1 * math.sin(k * 0.35), 0)
		local base = CFrame.lookAt(pos, tgt0)
		local tgt = tgt0 + base.RightVector * (1.8 * d / 13.4)
		return CFrame.lookAt(pos, tgt), 40 + 5.5 * math.exp(-k / 10) - 0.03 * math.min(k, 40)
	end
	function rv.start(E2)
		E.lightTo({ Ambient = Color3.fromRGB(170, 168, 180), OutdoorAmbient = Color3.fromRGB(160, 158, 172) }, 1.5)
		E.tween(rv.key, 2.0, { Brightness = 1.8 })
		E.tween(rv.rim, 1.6, { Brightness = 2.6 })
		E.tween(sglow, 2.4, { ImageTransparency = 0.3 })
		E.tween(rv.rays, 2.4, { ImageTransparency = 0.6 })
		rv.feathers.Rate = 2.2 * E.QUAL
		rv.motes.Rate = 6 * E.QUAL
	end
	function rv.update(t, k)
		if E.av then E.av.hrp.CFrame = rv.avatarCF * CFrame.new(0, 0.25 + math.sin(k * 1.2) * 0.12, 0) end
		for _, w in ipairs(rv.welds) do
			local a = math.sin(k * 1.6) * 0.07
			w.w.C0 = w.c0 * CFrame.Angles(0, a * w.side, a * 0.6 * w.side)
		end
		rv.rays.Rotation = t * 3
	end
	return rv
end

return scene
