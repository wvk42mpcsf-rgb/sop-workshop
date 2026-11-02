-- Chronos (CELESTIAL) - blessing draw cutscene scene for StarterPlayerScripts.SOPBlessingCutscenes (Tab, Oct 24 2026, SOP Test v479).
-- What his blessing really does (KitAbilities "Temporal Stasis", TemporalStasisServer): his hourglass launches into the sky, grows, flips -
-- and time freezes for everyone else while he keeps moving; his hits on frozen people are stored and all land when time resumes.
--   cold open  a single gold clock hand ticks three times in the dark
--   quote      Jura, word by word on the tick; a faint hourglass above, gears turning in the corners, sand drifting down
--   power      dusk over the pillars, a giant clock face in the sky. A challenger leaps the gap at him; he raises his palm, the hourglass
--              launches into the sky, grows and FLIPS - the world drains to grey and stops: the challenger hangs mid-air, rubble and
--              sand frozen around him. The camera circles the frozen moment while Chronos walks calmly to the edge, lays a palm toward
--              him - and time resumes: colour slams back and every stored hit lands at once, the challenger is blown into the void
--   transition REWIND / CLOCK WIPE: a giant clock face over the screen, its hand ticks backwards three times, then sweeps a full
--              turn and the dark follows the hand round the dial (a radial wipe), the dial fades in the black
--   black      one held beat
--   reveal     on his pillar at dusk, the hourglass turning above his raised palm, the great clock behind him, gears and rising sand
-- AVATAR: placeholder default R6 (the owner). When his real cutscene model exists, set avatar = "<model name>" (see the server script).
-- Fonts: quote Jura, name Bodoni (bold), tags/ability/speech Jura.
local function A(id) return "rbxassetid://" .. tostring(id) end
local SIMG = {
	gear = A(136611633074243), gear2 = A(101562603521284), clock = A(84350029024509), hand = A(116365343241180), hourglass = A(140013193608390),
}
local GOLD = Color3.fromRGB(255, 230, 140)
local AMBER = Color3.fromRGB(255, 176, 84)
local WHITE = Color3.fromRGB(255, 250, 238)
local SAND = Color3.fromRGB(236, 200, 128)
local STONE = Color3.fromRGB(150, 140, 128)
local DUSK_TOP = Color3.fromRGB(22, 26, 60)
local DUSK_BOT = Color3.fromRGB(232, 140, 74)

local scene = {
	key = "Chronos",
	name = "CHRONOS",
	speaker = "Chronos",
	avatar = "DEFAULT_R6", -- the ONE swappable avatar reference for this scene
	speech = "Your time is up.",
	tagIcon = SIMG.hourglass,
	IMG = SIMG,
	-- sound: parked (visuals first). Generic approved cues from Infinity's set only: the launch, the freeze hit, the thaw, the heartbeat
	CUES = {
		{ key = "launch", id = 92021526962903, at = 8.6, vol = 0.45 },
		{ key = "freeze", id = 87571953204867, at = 9.9, vol = 0.5 },
		{ key = "thaw", id = 98479830363714, at = 12.1, vol = 0.5 },
		{ key = "black", id = 86077055114599, at = 14.4, vol = 0.45 },
	},
	T = { quote = 1.0, typeStart = 1.5, cps = 16, commaPause = 0.6, quoteOut = 6.4, power = 6.8, trans = 12.6, black = 14.4, reveal = 15.7 },
	quote = {
		lines = { "Time waits for no one.", "Except me." },
		font = Enum.Font.Jura, weight = Enum.FontWeight.Medium, size = 56, track = 0.08, mode = "tick", wordGap = 0.5, linePause = 0.7,
		top = Color3.fromRGB(255, 250, 236), bot = GOLD, strokeColor = Color3.fromRGB(110, 84, 30), strokeThick = 0.8,
		bgTop = Color3.fromRGB(8, 10, 24), bgMid = Color3.fromRGB(28, 26, 48), bgBot = Color3.fromRGB(14, 10, 20),
		emblem = SIMG.hourglass, emblemTint = GOLD, emblemTransp = 0.78, emblemScale = 1.7,
	},
	lighting = { Ambient = Color3.fromRGB(128, 112, 104), OutdoorAmbient = Color3.fromRGB(128, 112, 104), Brightness = 2.2, ClockTime = 17.6, ColorShift_Top = Color3.fromRGB(255, 190, 120),
		FogColor = Color3.fromRGB(120, 80, 70), FogStart = 140, FogEnd = 520 },
	look = { bloomIntensity = 0.7, bloomSize = 22, bloomThreshold = 1.1, contrast = 0.14, saturation = 0.08, tint = Color3.fromRGB(255, 246, 236) },
	ui = {
		accent = GOLD, panel = Color3.fromRGB(14, 16, 34), glow = GOLD, nameStroke = Color3.fromRGB(140, 100, 30), nameTop = Color3.fromRGB(255, 252, 240), nameBot = GOLD,
		bannerFont = Enum.Font.Bodoni, bannerWeight = Enum.FontWeight.Bold, bannerSize = 74, titleFont = Enum.Font.Jura, tagFont = Enum.Font.Jura, descFont = Enum.Font.Jura,
		cdColor = GOLD, plate = Color3.fromRGB(180, 140, 60), plateFont = Enum.Font.Bodoni, speechFont = Enum.Font.Jura, speechSize = 30,
		hint = Color3.fromRGB(255, 240, 210),
	},
	poses = {
		cast = { ["Right Shoulder"] = { 2.2, 0, 0.25 }, ["Left Shoulder"] = { 0.15, 0, -0.25 }, ["Right Hip"] = { -0.05, 0, 0.12 }, ["Left Hip"] = { 0.05, 0, -0.1 },
			Neck = { -0.15, 0, 0 }, RootJoint = { -0.04, 0, 0 } },
		watch = { ["Right Shoulder"] = { 1.2, 0, 0.35 }, ["Left Shoulder"] = { 0.1, 0, -0.2 }, ["Right Hip"] = { -0.05, 0, 0.12 }, ["Left Hip"] = { 0.05, 0, -0.1 },
			Neck = { -0.45, 0, 0 }, RootJoint = { -0.08, 0, 0 } },
		walkA = { ["Right Shoulder"] = { 0.35, 0, 0.1 }, ["Left Shoulder"] = { -0.35, 0, -0.1 }, ["Right Hip"] = { -0.4, 0, 0 }, ["Left Hip"] = { 0.4, 0, 0 },
			Neck = { 0.05, 0, 0 }, RootJoint = { 0, 0, 0 } },
		walkB = { ["Right Shoulder"] = { -0.35, 0, 0.1 }, ["Left Shoulder"] = { 0.35, 0, -0.1 }, ["Right Hip"] = { 0.4, 0, 0 }, ["Left Hip"] = { -0.4, 0, 0 },
			Neck = { 0.05, 0, 0 }, RootJoint = { 0, 0, 0 } },
		push = { ["Right Shoulder"] = { 1.6, 0, 0.05 }, ["Left Shoulder"] = { 0.1, 0, -0.3 }, ["Right Hip"] = { -0.25, 0, 0.1 }, ["Left Hip"] = { 0.25, 0, -0.1 },
			Neck = { 0, 0, 0 }, RootJoint = { 0, 0.25, 0 } },
		hero = { ["Right Shoulder"] = { 2.05, 0, 0.35 }, ["Left Shoulder"] = { 0.12, 0, -0.3 }, ["Right Hip"] = { -0.04, 0, 0.13 }, ["Left Hip"] = { 0.05, 0, -0.11 },
			Neck = { 0.04, -0.1, 0 }, RootJoint = { 0, 0.1, 0 } },
	},
}

local function pillar(E, parent, topCenter, diameter, depth, color)
	local p = E.part({ Name = "Pillar", Shape = Enum.PartType.Cylinder, Size = Vector3.new(depth, diameter, diameter), Color = color or STONE,
		Material = Enum.Material.Slate, CFrame = CFrame.new(topCenter - Vector3.new(0, depth / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)) }, parent)
	local cap = E.part({ Name = "Cap", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, diameter + 0.8, diameter + 0.8), Color = (color or STONE):Lerp(GOLD, 0.25),
		Material = Enum.Material.Slate, CFrame = CFrame.new(topCenter - Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)) }, parent)
	return p, cap
end

-- the hourglass relic (own parts): gold caps + posts, glass bulbs, sand; hg.set(cf, scale) places and scales it
local function hourglass(E, parent)
	local hg = { parts = {} }
	local function add(props, off)
		local p = E.part(props, parent)
		table.insert(hg.parts, { p = p, off = off, size = props.Size })
	end
	local cyl = CFrame.Angles(0, 0, math.rad(90))
	add({ Name = "Cap", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.22, 1.5, 1.5), Color = GOLD, Material = Enum.Material.Metal }, CFrame.new(0, 1.05, 0) * cyl)
	add({ Name = "Cap", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.22, 1.5, 1.5), Color = GOLD, Material = Enum.Material.Metal }, CFrame.new(0, -1.05, 0) * cyl)
	for i = 0, 2 do
		local a = i * math.pi * 2 / 3
		add({ Name = "Post", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2.1, 0.14, 0.14), Color = GOLD, Material = Enum.Material.Metal },
			CFrame.new(math.cos(a) * 0.62, 0, math.sin(a) * 0.62) * cyl)
	end
	add({ Name = "Glass", Shape = Enum.PartType.Ball, Size = Vector3.new(1.05, 1.0, 1.05), Color = Color3.fromRGB(220, 236, 255), Material = Enum.Material.Glass, Transparency = 0.3 }, CFrame.new(0, 0.48, 0))
	add({ Name = "Glass", Shape = Enum.PartType.Ball, Size = Vector3.new(1.05, 1.0, 1.05), Color = Color3.fromRGB(220, 236, 255), Material = Enum.Material.Glass, Transparency = 0.3 }, CFrame.new(0, -0.48, 0))
	add({ Name = "Sand", Shape = Enum.PartType.Ball, Size = Vector3.new(0.6, 0.34, 0.6), Color = SAND, Material = Enum.Material.SmoothPlastic }, CFrame.new(0, 0.62, 0))
	add({ Name = "Sand", Shape = Enum.PartType.Ball, Size = Vector3.new(0.8, 0.4, 0.8), Color = SAND, Material = Enum.Material.SmoothPlastic }, CFrame.new(0, -0.7, 0))
	add({ Name = "Stream", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.9, 0.06, 0.06), Color = SAND, Material = Enum.Material.Neon }, CFrame.new(0, 0, 0) * cyl)
	hg.core = hg.parts[#hg.parts].p
	hg.light = E.inst("PointLight", { Color = GOLD, Brightness = 0, Range = 10, Shadows = false }, hg.core)
	function hg.set(cf, s)
		s = s or 1
		for _, q in ipairs(hg.parts) do
			q.p.Size = q.size * s
			q.p.CFrame = cf * CFrame.new(q.off.Position * s) * (q.off - q.off.Position)
		end
	end
	function hg.visible(on)
		for _, q in ipairs(hg.parts) do q.p.LocalTransparencyModifier = on and 0 or 1 end
	end
	return hg
end

-- a blocky challenger mid-leap (arms up, one knee tucked)
local function challenger(E, parent)
	local d = { parts = {} }
	local function add(size, off, c)
		local p = E.part({ Name = "Challenger", Size = size, Color = c, Material = Enum.Material.SmoothPlastic }, parent)
		table.insert(d.parts, { p = p, off = off })
	end
	local SHIRT, PANTS, SKIN = Color3.fromRGB(176, 52, 48), Color3.fromRGB(38, 40, 52), Color3.fromRGB(214, 180, 140)
	add(Vector3.new(2, 2, 1), CFrame.new(0, 0, 0), SHIRT)
	add(Vector3.new(1.2, 1.2, 1.2), CFrame.new(0, 1.6, 0), SKIN)
	add(Vector3.new(1, 2, 1), CFrame.new(1.5, 1.2, -0.4) * CFrame.Angles(math.rad(-150), 0, math.rad(-12)), SKIN)
	add(Vector3.new(1, 2, 1), CFrame.new(-1.5, 1.0, -0.2) * CFrame.Angles(math.rad(-120), 0, math.rad(15)), SKIN)
	add(Vector3.new(1, 2, 1), CFrame.new(0.5, -1.6, -0.6) * CFrame.Angles(math.rad(-70), 0, 0), PANTS)
	add(Vector3.new(1, 2, 1), CFrame.new(-0.5, -2, 0.2) * CFrame.Angles(math.rad(15), 0, 0), PANTS)
	function d.set(c) for _, q in ipairs(d.parts) do q.p.CFrame = c * q.off end end
	return d
end

-- a clock-hand image that turns about its bottom (screen pivot): holder frame centred on the pivot, the hand in its top half
local function handOn(E, parent, center, len, color, z)
	local holder = E.inst("Frame", { Name = "HandHolder", AnchorPoint = Vector2.new(0.5, 0.5), Position = center, Size = UDim2.fromOffset(len * 0.25, len * 2),
		BackgroundTransparency = 1, ZIndex = z }, parent)
	local im = E.inst("ImageLabel", { Name = "Hand", BackgroundTransparency = 1, Image = SIMG.hand, ImageColor3 = color, ImageTransparency = 1, Size = UDim2.fromScale(1, 0.5),
		Position = UDim2.fromScale(0, 0), ZIndex = z }, holder)
	return holder, im
end

function scene.coldOpen(E)
	local len = 90 * E.SC
	local holder, im = handOn(E, E.root, UDim2.fromScale(0.5, 0.5), len, GOLD, 19)
	local dot = E.img(E.root, E.IMG.glow, { Name = "Pivot", Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(26 * E.SC, 26 * E.SC), ImageColor3 = GOLD, ImageTransparency = 1, ZIndex = 19 })
	E.at(0.08, function() E.tween(im, 0.18, { ImageTransparency = 0.05 }) E.tween(dot, 0.18, { ImageTransparency = 0.3 }) end)
	for i = 1, 3 do E.at(0.12 + i * 0.2, function() holder.Rotation = i * 6 end) end
	E.at(0.78, function() E.tween(im, 0.2, { ImageTransparency = 1 }) E.tween(dot, 0.2, { ImageTransparency = 1 }) end)
end

function scene.quoteDecor(E, q)
	local vp, SC = E.vp, E.SC
	local gears = {}
	local function gear(img, x, y, s, speed, tr)
		local g = E.img(q, img, { Name = "Gear", Position = UDim2.fromScale(x, y), Size = UDim2.fromOffset(s, s), ImageColor3 = GOLD, ImageTransparency = 1, ZIndex = 2 })
		table.insert(gears, { l = g, v = speed, tr = tr })
	end
	gear(SIMG.gear, 0.04, 0.92, vp.Y * 0.55, 10, 0.82)
	gear(SIMG.gear2, 0.17, 1.02, vp.Y * 0.3, -18, 0.86)
	gear(SIMG.gear2, 0.96, 0.08, vp.Y * 0.42, 12, 0.84)
	gear(SIMG.gear, 0.86, -0.02, vp.Y * 0.24, -20, 0.88)
	local sand = {}
	for i = 1, 14 do
		local s = E.rnd(4, 9) * SC
		local im = E.img(q, E.IMG.glow, { Name = "Sand", Size = UDim2.fromOffset(s, s), ImageColor3 = SAND, ImageTransparency = 1, ZIndex = 3 })
		local x = (i % 2 == 0) and E.rnd(0.03, 0.22) or E.rnd(0.78, 0.97)
		table.insert(sand, { l = im, x = vp.X * x, y = vp.Y * E.rnd(-0.1, 1), v = E.rnd(14, 30) * SC, ph = E.rnd(0, 6) })
	end
	E.at(E.T.quote + 0.2, function() for _, g in ipairs(gears) do E.tween(g.l, 1.0, { ImageTransparency = g.tr }) end end)
	E.at(E.T.quoteOut, function()
		for _, g in ipairs(gears) do E.tween(g.l, 0.3, { ImageTransparency = 1 }) end
		for _, s in ipairs(sand) do E.tween(s.l, 0.3, { ImageTransparency = 1 }) end
	end)
	E.every(function(t, dt)
		if t >= E.T.power then return false end
		if t < E.T.quote then return true end
		-- the gears move on the tick, like the words
		local tick = math.floor((t - E.T.quote) / 0.5) + E.clamp01(((t - E.T.quote) % 0.5) / 0.12)
		for _, g in ipairs(gears) do g.l.Rotation = tick * g.v end
		for _, s in ipairs(sand) do
			s.y += s.v * (dt or 0.016)
			if s.y > vp.Y * 1.05 then s.y = -vp.Y * 0.05 end
			s.l.Position = UDim2.fromOffset(s.x + math.sin(t * 1.3 + s.ph) * 10 * SC, s.y)
			if t < E.T.quoteOut then s.l.ImageTransparency = 0.35 + 0.4 * math.abs(math.sin(t + s.ph)) end
		end
		return true
	end)
end

function scene.setup(E)
	local T, C, av = E.T, E.center, E.av
	local part, tween, inst = E.part, E.tween, E.inst
	local set = inst("Folder", { Name = "Power" }, E.world)
	E.skybox(set, C, 200, DUSK_TOP, DUSK_BOT, E.IMG.skyStars, Color3.fromRGB(255, 240, 220), 0.75, 384)
	local topA = C + Vector3.new(0, -3, 0)
	local topB = C + Vector3.new(30, -5, 12)
	local F = ((topB - topA) * Vector3.new(1, 0, 1)).Unit -- Chronos faces the challenger
	local side = Vector3.new(0, 1, 0):Cross(F).Unit
	pillar(E, set, topA, 12, 140)
	pillar(E, set, topB, 11, 140)
	local rr = Random.new(9301)
	for i = 1, 10 do
		local ang = rr:NextNumber() * math.pi * 2
		local d = 45 + rr:NextNumber() * 90
		pillar(E, set, C + Vector3.new(math.cos(ang) * d, -6 - rr:NextNumber() * 14, math.sin(ang) * d), 8 + rr:NextNumber() * 6, 140, STONE:Lerp(DUSK_TOP, 0.35))
	end
	-- the low sun and the great clock in the sky (behind the challenger as seen from Chronos)
	local sun = part({ Name = "Sun", Shape = Enum.PartType.Ball, Size = Vector3.new(26, 26, 26), Color = Color3.fromRGB(255, 200, 140), Material = Enum.Material.Neon,
		CFrame = CFrame.new(C + F * 170 + side * 40 + Vector3.new(0, 4, 0)) }, set)
	E.billboard(sun, E.IMG.glow, 120, AMBER, 0.3, 1.1)
	local clockP = part({ Name = "SkyClock", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.new(C + F * 120 - side * 25 + Vector3.new(0, 55, 0)) }, set)
	local cbb, cimg = E.billboard(clockP, SIMG.clock, 95, GOLD, 0.45, 1)
	local mh, mhi = handOn(E, cbb, UDim2.fromScale(0.5, 0.5), 160, GOLD, 3)
	pcall(function() mh.Size = UDim2.fromScale(0.08, 0.84) end)
	local hh, hhi = handOn(E, cbb, UDim2.fromScale(0.5, 0.5), 100, GOLD, 3)
	pcall(function() hh.Size = UDim2.fromScale(0.1, 0.56) end)
	mhi.ImageTransparency, hhi.ImageTransparency = 0.35, 0.35
	-- sand on the wind (frozen with everything else)
	local windP = part({ Name = "Wind", Size = Vector3.new(60, 30, 60), Transparency = 1, CFrame = CFrame.new(C + F * 14 + Vector3.new(0, 4, 0)) }, set)
	local sandWind = E.emitter(windP, { Texture = E.IMG.glow, Shape = Enum.ParticleEmitterShape.Box, Lifetime = NumberRange.new(2.5, 4), Speed = NumberRange.new(5, 9),
		EmissionDirection = Enum.NormalId.Right, SpreadAngle = Vector2.new(15, 15), Size = E.nsk({ { 0, 0.18 }, { 1, 0.1 } }), Transparency = E.nsk({ { 0, 1 }, { 0.15, 0.2 }, { 0.85, 0.3 }, { 1, 1 } }),
		Color = E.cs(SAND), LightEmission = 0.5, Rate = 28 * E.QUAL })
	pcall(function() sandWind:Emit(math.floor(60 * E.QUAL)) end)
	-- the relic, the challenger, the rubble his leap kicks up
	local hg = hourglass(E, set)
	hg.visible(false)
	local ch = challenger(E, set)
	local jumpFrom = topB + Vector3.new(0, 3, 0)
	local jumpTo = topA + F * 3 + Vector3.new(0, 3, 0)
	local function leapAt(s) -- s = his own (stoppable) clock, 0..1.6 s of leap
		local u = s / 1.6
		local p = jumpFrom:Lerp(jumpTo, u) + Vector3.new(0, 11 * math.sin(math.min(u, 1) * math.pi), 0)
		return CFrame.lookAt(p, p - F) * CFrame.Angles(math.rad(-15), 0, 0)
	end
	ch.set(leapAt(0))
	local rubble = {}
	for i = 1, 8 do
		local s = 0.5 + rr:NextNumber() * 1.1
		local p = part({ Name = "Rubble", Size = Vector3.new(s, s * 0.8, s * 1.1), Color = STONE:Lerp(DUSK_BOT, 0.15), Material = Enum.Material.Slate,
			CFrame = CFrame.new(jumpFrom - Vector3.new(0, 2.6, 0)) }, set)
		local v = (-F * (5 + rr:NextNumber() * 6)) + side * (rr:NextNumber() - 0.5) * 10 + Vector3.new(0, 7 + rr:NextNumber() * 6, 0)
		table.insert(rubble, { p = p, o = jumpFrom - Vector3.new(0, 2.6, 0) - F * 1.5, v = v, spin = Vector3.new(rr:NextNumber(), rr:NextNumber(), rr:NextNumber()) * 6 })
	end
	local dust = E.emitter(ch.parts[1].p, { Texture = E.IMG.smoke, Lifetime = NumberRange.new(0.8, 1.4), Speed = NumberRange.new(0.5, 2), SpreadAngle = Vector2.new(180, 180),
		Size = E.nsk({ { 0, 1.2 }, { 1, 2.6 } }), Transparency = E.nsk({ { 0, 0.5 }, { 1, 1 } }), Color = E.cs(Color3.fromRGB(200, 170, 140)), Rate = 0 })
	local avPos = topA + Vector3.new(0, 3, 0)
	local ripple = part({ Name = "Ripple", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.new(avPos) }, set)
	local rbb, rimg = E.billboard(ripple, E.IMG.ring, 6, GOLD, 1, 1.4)
	-- the time machine: one clock for everything that can be frozen
	local ts, sim = 1, 0 -- time scale (1 = running, 0 = frozen), simulated seconds since the leap
	local leapStart = 9.1
	local thrown = nil
	local function setFrozen(on)
		ts = on and 0 or 1
		pcall(function() sandWind.TimeScale = on and 0 or 1 end)
		pcall(function() dust.TimeScale = on and 0 or 1 end)
	end
	-- ---------- P1 (6.8-8.6): dusk, the great clock; he lifts his palm and the hourglass kindles in it ----------
	E.at(T.power, function()
		if av then av.hrp.CFrame = CFrame.lookAt(avPos, avPos + F) end
		E.setPose("idle", 0.3)
	end)
	E.at(7.3, function() E.setPose("cast", 0.5) end)
	E.at(7.6, function()
		hg.visible(true)
		if hg.light then tween(hg.light, 0.5, { Brightness = 2.5 }) end
	end)
	-- ---------- P2 (8.6-9.9): the hourglass launches, grows and flips ----------
	E.at(8.6, function() E.setPose("watch", 0.4) end)
	-- ---------- 9.9: FREEZE ----------
	E.at(9.9, function()
		setFrozen(true)
		E.flash(Color3.fromRGB(255, 236, 190), 0.017, 0.12, 0.35)
		E.setShake(0.35)
		tween(E.cc, 0.35, { Saturation = -0.88, Contrast = 0.22, TintColor = Color3.fromRGB(236, 232, 246) })
		rimg.ImageTransparency = 0.05
		ripple.CFrame = CFrame.new(avPos + F * 4 + Vector3.new(0, 24, 0))
		tween(rbb, 0.9, { Size = UDim2.fromScale(140, 140) })
		tween(rimg, 0.9, { ImageTransparency = 1 })
	end)
	E.at(10.15, function() E.setShake(0) end)
	-- ---------- P3 (10.2-12.1): the frozen moment; he walks to the edge and lays a palm toward the challenger ----------
	local walkFrom, walkTo = avPos, avPos + F * 4.2
	for i = 0, 4 do E.at(10.3 + i * 0.3, function() E.setPose((i % 2 == 0) and "walkA" or "walkB", 0.28) end) end
	E.at(11.8, function() E.setPose("push", 0.25, "snap") end)
	-- ---------- 12.1: THAW - colour slams back and every stored hit lands at once ----------
	E.at(12.1, function()
		setFrozen(false)
		tween(E.cc, 0.15, { Saturation = scene.look.saturation, Contrast = scene.look.contrast, TintColor = scene.look.tint })
		E.flash(Color3.fromRGB(255, 244, 220), 0.017, 0.1, 0.3)
		E.setShake(0.5)
		thrown = true
		pcall(function() dust:Emit(math.floor(14 * E.QUAL)) end)
		rimg.ImageTransparency = 0.1
		ripple.CFrame = CFrame.new(walkTo + F * 2)
		rbb.Size = UDim2.fromScale(6, 6)
		tween(rbb, 0.5, { Size = UDim2.fromScale(40, 40) })
		tween(rimg, 0.5, { ImageTransparency = 1 })
	end)
	E.at(12.4, function() E.setShake(0) end)
	local lastT = nil
	local chCF = leapAt(0)
	local launchTime = 0
	E.every(function(t)
		if t < T.power then return true end
		if t >= T.trans then return false end
		local dt = lastT and math.clamp(t - lastT, 0, 0.1) or 0
		lastT = t
		local hand = E.partPoint("Right Arm", Vector3.new(0, -1.25, 0)) or (avPos + Vector3.new(1.5, 1.5, 0))
		-- hourglass: in his palm -> launched 28 up while growing to 7x -> flips 180 (8.6-9.9), hangs there
		local hgCF, hgS
		if t < 8.6 then
			hgCF, hgS = CFrame.new(hand + Vector3.new(0, 0.9, 0)) * CFrame.Angles(0, t * 1.5, 0), 0.7
		else
			local u = E.clamp01((t - 8.6) / 0.85)
			local e = 1 - (1 - u) ^ 3
			local base = hand:Lerp(avPos + F * 4 + Vector3.new(0, 24, 0), e) + Vector3.new(0, 0.9 * (1 - e), 0)
			local flip = E.clamp01((t - 9.45) / 0.45)
			local spin = (t < 9.9) and t * 1.5 or 9.9 * 1.5
			hgCF = CFrame.new(base) * CFrame.Angles(0, spin, 0) * CFrame.Angles(0, 0, math.pi * (1 - (1 - flip) ^ 2))
			hgS = 0.7 + 3.6 * e
		end
		hg.set(hgCF, hgS)
		-- the sky clock's hands run until the freeze
		if ts > 0 then launchTime += dt end
		mh.Rotation = launchTime * 90
		hh.Rotation = launchTime * 7.5
		-- the challenger's leap + rubble: stoppable clock
		if t >= leapStart then sim += dt * ts end
		if not thrown then
			chCF = leapAt(math.min(sim, 1.6))
			ch.set(chCF)
		else
			local k = (t - 12.1)
			local p = chCF.Position + F * (26 * k) + Vector3.new(0, 10 * k - 9 * k * k, 0)
			ch.set(CFrame.new(p) * (chCF - chCF.Position) * CFrame.Angles(-k * 9, k * 3, 0))
		end
		for _, r in ipairs(rubble) do
			local s = sim + (thrown and (t - 12.1) * 1.5 or 0)
			local pos = r.o + r.v * s + Vector3.new(0, -9 * s * s, 0)
			r.p.CFrame = CFrame.new(pos) * CFrame.Angles(r.spin.X * s, r.spin.Y * s, r.spin.Z * s)
		end
		-- Chronos: walks to the edge in the frozen time
		if av then
			local w = E.clamp01((t - 10.3) / 1.45)
			local p = walkFrom:Lerp(walkTo, w)
			av.hrp.CFrame = CFrame.lookAt(p, p + F)
		end
		-- cameras
		local cf, fov
		if t < 8.6 then -- low push-in on his face and palm
			local k = E.clamp01((t - T.power) / 1.8)
			local pos = avPos + F * (8.5 - 2.2 * E.smooth(k)) + side * 2.2 + Vector3.new(0, -0.6 + 0.4 * k, 0)
			cf, fov = CFrame.lookAt(pos, avPos + Vector3.new(0, 1.3, 0) + side * 0.3), 46
		elseif t < 9.9 then -- over his shoulder, tilting up to follow the relic into the sky
			local k = E.clamp01((t - 8.6) / 1.3)
			local pos = avPos - F * 10 + side * 7 + Vector3.new(0, 0.5 + 15 * E.smooth(k), 0)
			cf, fov = CFrame.lookAt(pos, (avPos + Vector3.new(0, 2, 0)):Lerp(hgCF.Position, E.smooth(math.min(1, k * 1.4)))), 56 + 4 * k
		elseif t < 12.1 then -- bullet time: circle the frozen challenger, Chronos walking in the background
			local k = E.clamp01((t - 9.9) / 2.2)
			local c = chCF.Position
			local a = math.rad(55 - 70 * E.smooth(k)) -- swing round the frozen challenger, Chronos behind him in the distance
			local dirv = (F * math.cos(a) + side * math.sin(a))
			local pos = c + dirv * (14 - 2 * k) + Vector3.new(0, -2.5, 0)
			local look = c:Lerp(avPos + Vector3.new(0, 1, 0), 0.12) + Vector3.new(0, -0.5, 0)
			cf, fov = CFrame.lookAt(pos, look), 54
		else -- the hits land: wide, the challenger blown into the void
			local k = E.clamp01((t - 12.1) / 0.5)
			local pos = avPos + side * 12 + F * 3 + Vector3.new(0, 2, 0)
			cf, fov = CFrame.lookAt(pos, (avPos + F * 6):Lerp(chCF.Position + F * 6, 0.5)), 60 + 6 * k
		end
		E.setCam(cf, fov)
		return true
	end)
	-- ---------- TRANSITION 12.6-14.4: REWIND / CLOCK WIPE (the engine leaves the transition to the scene) ----------
	scene.transition(E, E.overlay("ChronosClockWipe", 15))
end

-- REWIND / CLOCK WIPE: the dial over the screen, three ticks backwards, then the hand sweeps a full turn and the dark follows it round
function scene.transition(E, ov)
	local T, vp, SC = E.T, E.vp, E.SC
	local t0 = T.trans
	local diag = math.sqrt(vp.X * vp.X + vp.Y * vp.Y) + 8
	local S = math.min(vp.X, vp.Y) * 0.92
	local dim = E.inst("Frame", { Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 15 }, ov)
	-- radial wipe: two unrotated clip halves, each holding a full square whose gradient (a hard 50% step) turns
	local box = E.inst("Frame", { Name = "Wipe", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(diag, diag),
		BackgroundTransparency = 1, ZIndex = 16 }, ov)
	local step = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.499, 0), NumberSequenceKeypoint.new(0.501, 1), NumberSequenceKeypoint.new(1, 1) })
	local function half(xOff, childX)
		local clip = E.inst("Frame", { Name = "Half", Position = UDim2.fromScale(xOff, 0), Size = UDim2.fromScale(0.5, 1), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 16 }, box)
		local sq = E.inst("Frame", { Name = "Dark", Position = UDim2.fromScale(childX, 0), Size = UDim2.fromScale(2, 1), BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 0, BorderSizePixel = 0, ZIndex = 16, Visible = false }, clip)
		local g = E.inst("UIGradient", { Transparency = step, Rotation = 0 }, sq)
		return sq, g
	end
	local sqR, gR = half(0.5, -1)
	local sqL, gL = half(0, 0)
	local face = E.img(ov, SIMG.clock, { Name = "Dial", Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(S * 1.35, S * 1.35), ImageColor3 = GOLD, ImageTransparency = 1, ZIndex = 17 })
	local glow = E.img(ov, E.IMG.glow, { Name = "DialGlow", Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(S * 1.1, S * 1.1), ImageColor3 = AMBER, ImageTransparency = 1, ZIndex = 15 })
	local holder, hand = handOn(E, ov, UDim2.fromScale(0.5, 0.5), S * 0.44, WHITE, 18)
	local pivot = E.img(ov, E.IMG.glow, { Name = "Pivot", Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(S * 0.08, S * 0.08), ImageColor3 = WHITE, ImageTransparency = 1, ZIndex = 18 })
	local gA = E.img(ov, SIMG.gear, { Name = "GearA", Position = UDim2.fromScale(0.08, 0.86), Size = UDim2.fromOffset(S * 0.55, S * 0.55), ImageColor3 = GOLD, ImageTransparency = 1, ZIndex = 17 })
	local gB = E.img(ov, SIMG.gear2, { Name = "GearB", Position = UDim2.fromScale(0.93, 0.14), Size = UDim2.fromOffset(S * 0.42, S * 0.42), ImageColor3 = GOLD, ImageTransparency = 1, ZIndex = 17 })
	E.at(t0, function()
		E.tween(dim, 0.3, { BackgroundTransparency = 0.45 })
		E.tween(face, 0.3, { ImageTransparency = 0.12, Size = UDim2.fromOffset(S, S) }, Enum.EasingStyle.Quart)
		E.tween(glow, 0.3, { ImageTransparency = 0.6 })
		E.tween(hand, 0.2, { ImageTransparency = 0 })
		E.tween(pivot, 0.2, { ImageTransparency = 0.2 })
		E.tween(gA, 0.3, { ImageTransparency = 0.45 })
		E.tween(gB, 0.3, { ImageTransparency = 0.5 })
		sqR.Visible, sqL.Visible = true, true
	end)
	local function angleAt(k) -- k = seconds into the transition -> hand angle (deg, 0 = 12 o'clock, clockwise)
		if k < 0.15 then return 0 end
		if k < 0.5 then return -6 * math.min(3, math.floor((k - 0.15) / 0.11) + 1) end -- the rewind: tick, tick, tick backwards
		local u = E.clamp01((k - 0.5) / 0.95)
		local e = u < 0.5 and 2 * u * u or 1 - ((-2 * u + 2) ^ 2) / 2
		return -18 + 378 * e
	end
	E.every(function(t)
		if t < t0 then return true end
		if t >= T.black then return false end
		local k = t - t0
		local a = angleAt(k)
		holder.Rotation = a
		gA.Rotation = a * 0.6
		gB.Rotation = -a * 0.9
		local sweep = math.clamp(a, 0, 360)
		gR.Rotation = math.min(sweep, 180)
		gL.Rotation = math.max(sweep, 180)
		if k >= 1.45 and not ov:GetAttribute("faded") then
			ov:SetAttribute("faded", true)
			for _, o in ipairs({ face, glow, hand, pivot, gA, gB }) do E.tween(o, 0.3, { ImageTransparency = 1 }) end
		end
		return true
	end)
	E.at(T.black, function() ov.Visible = false end)
end

-- the reveal: his pillar at dusk, the hourglass turning above his raised palm, the great clock behind him, gears and rising sand
function scene.reveal(E)
	local C, part, inst = E.center, E.part, E.inst
	local old = E.world:FindFirstChild("Power")
	if old then old:Destroy() end
	if E.av then for _, d in ipairs(E.av.model:GetDescendants()) do if d:IsA("ParticleEmitter") then d:Destroy() end end end
	pcall(function() E.cc.Saturation = scene.look.saturation E.cc.Contrast = scene.look.contrast E.cc.TintColor = scene.look.tint end)
	local set = inst("Folder", { Name = "Reveal" }, E.world)
	local rv = {}
	local phi0 = math.rad(6)
	local camDir = Vector3.new(math.sin(phi0), 0, -math.cos(phi0))
	local away = -camDir
	local left = Vector3.new(0, 1, 0):Cross(camDir).Unit
	local top = C + Vector3.new(0, -3, 0)
	E.skybox(set, C, 200, DUSK_TOP, DUSK_BOT, E.IMG.skyStars, Color3.fromRGB(255, 240, 220), 0.7, 384)
	pillar(E, set, top, 12, 140)
	local rr = Random.new(9302)
	for i = 1, 6 do
		local a = away * (40 + i * 16) + left * ((i % 2 == 0) and 1 or -1) * (18 + rr:NextNumber() * 40)
		pillar(E, set, C + a + Vector3.new(0, -7 - rr:NextNumber() * 12, 0), 8 + rr:NextNumber() * 5, 140, STONE:Lerp(DUSK_TOP, 0.35))
	end
	local sun = part({ Name = "Sun", Shape = Enum.PartType.Ball, Size = Vector3.new(22, 22, 22), Color = Color3.fromRGB(255, 200, 140), Material = Enum.Material.Neon,
		CFrame = CFrame.new(C + away * 160 - left * 30 + Vector3.new(0, 2, 0)) }, set)
	local _, sglow = E.billboard(sun, E.IMG.glow, 100, AMBER, 1, 1.1)
	-- the great clock behind him, hands turning slowly
	local clockP = part({ Name = "Clock", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.new(C + away * 26 + Vector3.new(0, 3.5, 0)) }, set)
	local cbb, cimg = E.billboard(clockP, SIMG.clock, 30, GOLD, 1, 1)
	local mh, mhi = handOn(E, cbb, UDim2.fromScale(0.5, 0.5), 100, GOLD, 3)
	pcall(function() mh.Size = UDim2.fromScale(0.08, 0.84) end)
	local hh, hhi = handOn(E, cbb, UDim2.fromScale(0.5, 0.5), 100, GOLD, 3)
	pcall(function() hh.Size = UDim2.fromScale(0.1, 0.56) end)
	rv.clock, rv.mh, rv.hh, rv.mhi, rv.hhi = cimg, mh, hh, mhi, hhi
	-- floating gears at different depths
	rv.gears = {}
	for i, g in ipairs({ { SIMG.gear, away * 14 + left * 9 + Vector3.new(0, 7, 0), 7, 14 }, { SIMG.gear2, away * 18 - left * 10 + Vector3.new(0, 9, 0), 5, -22 },
		{ SIMG.gear2, away * 9 - left * 7 + Vector3.new(0, -1, 0), 3.5, 30 } }) do
		local gp = part({ Name = "Gear", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.new(C + g[2]) }, set)
		local _, gi = E.billboard(gp, g[1], g[3], GOLD, 1, 1)
		table.insert(rv.gears, { l = gi, v = g[4] })
	end
	rv.hg = hourglass(E, set)
	rv.hg.set(CFrame.new(C + Vector3.new(0, 30, 0)), 1)
	local feet = part({ Name = "Feet", Size = Vector3.new(10, 0.5, 10), Transparency = 1, CFrame = CFrame.new(top + Vector3.new(0, 0.2, 0)) }, set)
	rv.sand = E.emitter(feet, { Texture = E.IMG.glow, Shape = Enum.ParticleEmitterShape.Box, EmissionDirection = Enum.NormalId.Top, Lifetime = NumberRange.new(3, 5),
		Speed = NumberRange.new(0.8, 1.8), SpreadAngle = Vector2.new(25, 25), Size = E.nsk({ { 0, 0.16 }, { 1, 0.06 } }), Transparency = E.nsk({ { 0, 1 }, { 0.15, 0.15 }, { 0.8, 0.3 }, { 1, 1 } }),
		Color = E.cs(SAND), LightEmission = 0.6 })
	rv.motes = E.emitter(feet, { Texture = E.IMG.sparkle, Shape = Enum.ParticleEmitterShape.Box, Lifetime = NumberRange.new(2.5, 4), Speed = NumberRange.new(0.4, 1),
		SpreadAngle = Vector2.new(180, 180), Size = E.nsk({ { 0, 0.3 }, { 1, 0.05 } }), Transparency = E.nsk({ { 0, 1 }, { 0.2, 0.2 }, { 1, 1 } }), Color = E.cs(GOLD), LightEmission = 0.6 })
	local chest = C + Vector3.new(0, 0.6, 0)
	rv.key = E.spot(set, chest + camDir * 7 + left * 3 + Vector3.new(0, 4, 0), chest, Color3.fromRGB(255, 240, 222), 0, 18, 45)
	rv.rim = E.spot(set, chest + away * 4.5 + Vector3.new(0.5, 3, 0), chest, AMBER, 0, 12, 50)
	rv.avatarCF = CFrame.lookAt(C, C + camDir)
	rv.pose = "hero"
	function rv.camAt(t)
		local k = math.max(0, t - E.T.reveal)
		local d = math.max(10.2, 13.4 + 4.4 * math.exp(-k / 9) - 0.035 * k)
		local phi = phi0 - math.rad(6) * (1 - math.exp(-k / 14)) - math.rad(0.05) * k
		local dir = Vector3.new(math.sin(phi), 0, -math.cos(phi))
		local tgt0 = C + Vector3.new(0, 0.4, 0)
		local pos = tgt0 + dir * d + Vector3.new(0, -1.4 + 0.1 * math.sin(k * 0.35), 0)
		local base = CFrame.lookAt(pos, tgt0)
		local tgt = tgt0 + base.RightVector * (1.8 * d / 13.4)
		return CFrame.lookAt(pos, tgt), 42 + 5.5 * math.exp(-k / 10) - 0.03 * math.min(k, 40)
	end
	function rv.start(E2)
		E.lightTo({ Ambient = Color3.fromRGB(150, 136, 128), OutdoorAmbient = Color3.fromRGB(140, 128, 122) }, 1.5)
		E.tween(rv.key, 2.0, { Brightness = 1.9 })
		E.tween(rv.rim, 1.6, { Brightness = 2.4 })
		E.tween(sglow, 2.4, { ImageTransparency = 0.35 })
		E.tween(rv.clock, 2.4, { ImageTransparency = 0.5 })
		for _, g in ipairs(rv.gears) do E.tween(g.l, 2.4, { ImageTransparency = 0.45 }) end
		if rv.hg.light then E.tween(rv.hg.light, 1.2, { Brightness = 2 }) end
		rv.sand.Rate = 7 * E.QUAL
		rv.motes.Rate = 4 * E.QUAL
	end
	function rv.update(t, k)
		if E.av then E.av.hrp.CFrame = rv.avatarCF end
		local hand = E.partPoint("Right Arm", Vector3.new(0, -1.25, 0)) or (C + Vector3.new(1.5, 2, 0))
		rv.hg.set(CFrame.new(hand + Vector3.new(0, 1.5 + math.sin(k * 1.4) * 0.15, 0)) * CFrame.Angles(0, k * 0.8, 0), 0.75)
		rv.mh.Rotation = k * 36
		rv.hh.Rotation = k * 3
		rv.mhi.ImageTransparency = rv.clock.ImageTransparency
		rv.hhi.ImageTransparency = rv.clock.ImageTransparency
		for _, g in ipairs(rv.gears) do g.l.Rotation = k * g.v end
	end
	return rv
end

return scene
