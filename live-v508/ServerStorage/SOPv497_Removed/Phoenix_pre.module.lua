-- Phoenix (LEGENDARY) - blessing draw cutscene scene for StarterPlayerScripts.SOPBlessingCutscenes (Tab, Oct 24 2026, SOP Test v474).
-- What his blessing really does (ServerScriptService.PhoenixServer): REBIRTH - once a round, when he'd die (falls / drowns) he's put
-- back on a pillar top, exploding out of a pillar of fire; PHOENIX DIVE - he bursts into flame, flies in an arc to the pillar he looks at
-- and dives on it head first as a fireball: a fire blast knocks everyone near it away. So:
--   cold open  one ember drifts up out of the dark and flares
--   quote      Fondamento, letters catching fire one by one; embers rising + heat glow in the margins
--   power      sunset over the pillars. He's knocked off and falls past the pillar into the dark, burning out to ash... a pillar of fire
--              erupts from below and he rides it back up, reborn, fire wings flaring open above the pillar tops. Then he dives:
--              a fireball streaking down onto the next pillar - BOOM, a ring of fire
--   transition FILM BURN: the frame burns away from the impact outward, a glowing edge eating the picture, ash and embers flying
--   black      one held beat
--   reveal     on a pillar top at sunset, fire wings spread, embers and burning feathers drifting up
-- AVATAR: placeholder default R6 (the owner). When his real cutscene model exists, set avatar = "<model name>" (see the server script).
-- Fonts: quote Fondamento, name Fondamento, tags/ability/speech Merriweather.
local function A(id) return "rbxassetid://" .. tostring(id) end
local SIMG = {
	flame = A(117833171202003), flame2 = A(79795283260452), wing = A(126131449992048), emblem = A(93967708813024), burn = A(88688200100989),
	feather = A(129769422811479),
}
local FIRE = Color3.fromRGB(255, 130, 30)
local GOLD = Color3.fromRGB(255, 206, 90)
local EMBER = Color3.fromRGB(230, 60, 20)
local ASH = Color3.fromRGB(70, 66, 66)
local STONE = Color3.fromRGB(120, 92, 84)

local scene = {
	key = "Phoenix",
	name = "PHOENIX",
	speaker = "Phoenix",
	avatar = "DEFAULT_R6", -- the ONE swappable avatar reference for this scene
	speech = "Told you I'd be back.",
	tagIcon = SIMG.emblem,
	IMG = SIMG,
	-- sound: parked (visuals first). Generic approved cues from Infinity's set only: the rebirth whoosh, the dive impact, the heartbeat
	CUES = {
		{ key = "rise", id = 92021526962903, at = 8.35, vol = 0.5 },
		{ key = "boom", id = 87571953204867, at = 12.3, vol = 0.8 },
		{ key = "black", id = 86077055114599, at = 14.4, vol = 0.5 },
	},
	T = { quote = 1.0, typeStart = 1.5, cps = 17, commaPause = 0.55, quoteOut = 6.1, power = 6.5, trans = 12.6, black = 14.4, reveal = 15.7 },
	quote = {
		lines = { "Knock me off the edge,", "I'll come back burning." },
		font = Enum.Font.Fondamento, size = 50, track = 0.03, mode = "ignite",
		top = Color3.fromRGB(255, 244, 214), bot = GOLD, hot = FIRE, strokeColor = Color3.fromRGB(120, 30, 6), strokeThick = 1.2,
		bgTop = Color3.fromRGB(8, 2, 2), bgMid = Color3.fromRGB(26, 8, 4), bgBot = Color3.fromRGB(10, 3, 2),
		emblem = SIMG.emblem, emblemTint = FIRE, emblemTransp = 0.8, emblemScale = 2.2,
	},
	lighting = { Ambient = Color3.fromRGB(120, 86, 76), OutdoorAmbient = Color3.fromRGB(120, 86, 76), Brightness = 2.4, ClockTime = 17.6, ColorShift_Top = Color3.fromRGB(255, 150, 80),
		FogColor = Color3.fromRGB(60, 24, 20), FogStart = 90, FogEnd = 400 }, -- a real low sun (directional light) lights the set on every graphics level
	look = { bloomIntensity = 0.8, bloomSize = 24, bloomThreshold = 1.05, contrast = 0.1, saturation = 0.12, tint = Color3.fromRGB(255, 240, 226) },
	ui = {
		accent = FIRE, panel = Color3.fromRGB(20, 8, 4), glow = FIRE, nameStroke = Color3.fromRGB(150, 40, 8), nameTop = Color3.fromRGB(255, 246, 210), nameBot = GOLD,
		bannerFont = Enum.Font.Fondamento, bannerSize = 66, titleFont = Enum.Font.Merriweather, tagFont = Enum.Font.Merriweather, descFont = Enum.Font.Merriweather,
		cdColor = GOLD, plate = Color3.fromRGB(190, 70, 14), plateFont = Enum.Font.Fondamento, speechFont = Enum.Font.Merriweather, speechSize = 30,
		hint = Color3.fromRGB(255, 226, 190),
	},
	poses = {
		fall = { ["Right Shoulder"] = { 2.6, 0, 0.6 }, ["Left Shoulder"] = { 2.4, 0, -0.7 }, ["Right Hip"] = { 0.5, 0, 0.2 }, ["Left Hip"] = { -0.3, 0, -0.2 },
			Neck = { -0.3, 0, 0 }, RootJoint = { -0.2, 0, 0 } },
		rise = { ["Right Shoulder"] = { 0.3, 0, 0.9 }, ["Left Shoulder"] = { 0.3, 0, -0.9 }, ["Right Hip"] = { -0.1, 0, 0.12 }, ["Left Hip"] = { 0.1, 0, -0.12 },
			Neck = { -0.35, 0, 0 }, RootJoint = { -0.15, 0, 0 } },
		dive = { ["Right Shoulder"] = { 3.0, 0, -0.15 }, ["Left Shoulder"] = { 3.0, 0, 0.15 }, ["Right Hip"] = { 0, 0, 0.04 }, ["Left Hip"] = { 0, 0, -0.04 },
			Neck = { 0.2, 0, 0 }, RootJoint = { 0, 0, 0 } },
		hero = { ["Right Shoulder"] = { 0.25, 0, 0.42 }, ["Left Shoulder"] = { 0.25, 0, -0.42 }, ["Right Hip"] = { -0.04, 0, 0.14 }, ["Left Hip"] = { 0.05, 0, -0.12 },
			Neck = { -0.2, 0.12, 0 }, RootJoint = { 0, 0.2, 0 } },
	},
}

local function pillar(E, parent, topCenter, diameter, depth, color)
	local p = E.part({ Name = "Pillar", Shape = Enum.PartType.Cylinder, Size = Vector3.new(depth, diameter, diameter), Color = color or STONE,
		Material = Enum.Material.Slate, CFrame = CFrame.new(topCenter - Vector3.new(0, depth / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)) }, parent)
	local cap = E.part({ Name = "Cap", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, diameter + 0.8, diameter + 0.8), Color = (color or STONE):Lerp(GOLD, 0.15),
		Material = Enum.Material.Slate, CFrame = CFrame.new(topCenter - Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)) }, parent)
	return p, cap
end

-- fire wings on his back: two flat parts carrying the wing art on both faces + flames licking off them
local function buildWings(E, av)
	if not (av and av.torso) then return nil end
	-- the wings live in their own model beside him (welded to his torso), so nothing that outlines his body outlines their panels
	local w = { parts = {}, decals = {}, fx = {}, model = E.inst("Model", { Name = "PhoenixWings" }, E.world) }
	for side = -1, 1, 2 do
		local p = E.part({ Name = "FireWing", Size = Vector3.new(5.6, 4.6, 0.05), Transparency = 1, Anchored = false, Massless = true }, w.model)
		local weld = Instance.new("Weld")
		weld.Part0, weld.Part1 = av.torso, p
		weld.C0 = CFrame.new(side * 3.1, 1.1, 0.7) * CFrame.Angles(0, (side < 0) and math.pi or 0, math.rad(-12 * side))
		weld.Parent = p
		for _, f in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
			local d = E.inst("Decal", { Texture = SIMG.wing, Face = f, Color3 = Color3.fromRGB(255, 220, 160), Transparency = 1 }, p)
			table.insert(w.decals, d)
		end
		local fx = E.emitter(p, { Texture = SIMG.flame, Shape = Enum.ParticleEmitterShape.Box, Lifetime = NumberRange.new(0.4, 0.7), Speed = NumberRange.new(1, 2.5),
			EmissionDirection = Enum.NormalId.Top, Size = E.nsk({ { 0, 0.9 }, { 1, 0.2 } }), Transparency = E.nsk({ { 0, 0.3 }, { 1, 1 } }),
			Color = E.cs(GOLD, EMBER), LightEmission = 1, RotSpeed = NumberRange.new(-60, 60), Rotation = NumberRange.new(0, 360) })
		table.insert(w.fx, fx)
		table.insert(w.parts, { p = p, weld = weld, c0 = weld.C0, side = side })
	end
	return w
end
local function wingsOn(E, w, dur, rate)
	if not w then return end
	for _, d in ipairs(w.decals) do E.tween(d, dur or 0.25, { Transparency = 0.02 }) end
	for _, f in ipairs(w.fx) do f.Rate = (rate or 14) * E.QUAL end
	for _, p in ipairs(w.parts) do
		p.weld.C0 = p.c0 * CFrame.new(-p.side * 2.2, -0.8, 0) * CFrame.Angles(0, 0, math.rad(50 * p.side))
		E.tween(p.weld, (dur or 0.25) + 0.1, { C0 = p.c0 }, Enum.EasingStyle.Back)
	end
end
local function wingsBeat(w, t, amp)
	if not w then return end
	for _, p in ipairs(w.parts) do p.weld.C0 = p.c0 * CFrame.Angles(0, math.sin(t * 5) * (amp or 0.12) * p.side, math.sin(t * 5) * (amp or 0.12) * 0.6 * p.side) end
end

function scene.coldOpen(E)
	local e = E.img(E.root, E.IMG.glow, { Name = "Ember", Position = UDim2.fromScale(0.5, 0.62), Size = UDim2.fromOffset(10, 10), ImageColor3 = FIRE, ImageTransparency = 1, ZIndex = 19 })
	E.at(0.2, function()
		e.ImageTransparency = 0.1
		E.tween(e, 0.6, { Position = UDim2.fromScale(0.5, 0.47) }, Enum.EasingStyle.Sine)
	end)
	E.at(0.62, function() E.tween(e, 0.14, { Size = UDim2.fromOffset(90, 90), ImageTransparency = 0 }) end)
	E.at(0.78, function() E.tween(e, 0.18, { Size = UDim2.fromOffset(4, 4), ImageTransparency = 1 }) end)
end

function scene.quoteDecor(E, q)
	local vp, SC = E.vp, E.SC
	local low = E.img(q, E.IMG.glow, { Name = "Heat", Position = UDim2.fromScale(0.5, 1.08), Size = UDim2.fromOffset(vp.X * 1.3, vp.Y * 0.7), ImageColor3 = EMBER, ImageTransparency = 1, ZIndex = 2 })
	local embers = {}
	for i = 1, 22 do
		local x = (i % 2 == 0) and E.rnd(0.02, 0.2) or E.rnd(0.8, 0.98)
		if i > 18 then x = E.rnd(0.25, 0.75) end
		local s = E.rnd(4, 10) * SC
		local im = E.img(q, E.IMG.glow, { Name = "Ember", Position = UDim2.fromOffset(vp.X * x, vp.Y * E.rnd(0.6, 1.1)), Size = UDim2.fromOffset(s, s),
			ImageColor3 = (i % 3 == 0) and GOLD or FIRE, ImageTransparency = 1, ZIndex = 4 })
		table.insert(embers, { l = im, x = vp.X * x, y = vp.Y * E.rnd(0.6, 1.15), v = E.rnd(40, 110) * SC, ph = E.rnd(0, 6), bottomOnly = i > 18 })
	end
	local flames = {}
	for i = 1, 4 do
		local fx = E.img(q, (i % 2 == 0) and SIMG.flame2 or SIMG.flame, { Name = "Flame", Position = UDim2.fromScale((i <= 2) and 0.06 or 0.94, 1.02), AnchorPoint = Vector2.new(0.5, 1),
			Size = UDim2.fromOffset(vp.Y * 0.32, vp.Y * 0.5), ImageColor3 = FIRE, ImageTransparency = 1, ZIndex = 3 })
		table.insert(flames, fx)
	end
	E.at(E.T.quote + 0.2, function()
		E.tween(low, 1.2, { ImageTransparency = 0.55 })
		for _, f in ipairs(flames) do E.tween(f, 0.8, { ImageTransparency = 0.35 }) end
	end)
	E.at(E.T.quoteOut, function()
		E.tween(low, 0.35, { ImageTransparency = 1 })
		for _, f in ipairs(flames) do E.tween(f, 0.3, { ImageTransparency = 1 }) end
		for _, e in ipairs(embers) do E.tween(e.l, 0.3, { ImageTransparency = 1 }) end
	end)
	E.every(function(t, dt)
		if t >= E.T.power then return false end
		if t < E.T.quote then return true end
		local fade = (t < E.T.quoteOut) and 1 or 0
		for _, e in ipairs(embers) do
			e.y -= e.v * (dt or 0.016)
			if e.y < vp.Y * 0.05 then e.y = vp.Y * E.rnd(1.0, 1.15) end
			local x = e.x + math.sin(t * 2 + e.ph) * 14 * SC
			e.l.Position = UDim2.fromOffset(x, e.y)
			if fade > 0 then
				local h = e.y / vp.Y
				e.l.ImageTransparency = e.bottomOnly and math.max(0.1, 1 - (h - 0.72) * 3.5) or math.max(0.1, 1 - h * 1.2)
			end
		end
		for i, f in ipairs(flames) do
			f.Size = UDim2.fromOffset(vp.Y * (0.3 + 0.03 * math.sin(t * 7 + i)), vp.Y * (0.48 + 0.06 * math.sin(t * 9 + i * 2)))
		end
		return true
	end)
end

function scene.setup(E)
	local T, C, av = E.T, E.center, E.av
	local part, tween, inst = E.part, E.tween, E.inst
	local set = inst("Folder", { Name = "Power" }, E.world)
	-- sunset sky (bright horizon, so the sky really reads), a dark sea far below, pillars
	E.skybox(set, C, 200, Color3.fromRGB(70, 26, 64), Color3.fromRGB(255, 140, 64), nil, nil, nil, nil)
	part({ Name = "Sea", Size = Vector3.new(390, 1, 390), Color = Color3.fromRGB(26, 14, 30), Material = Enum.Material.SmoothPlastic, CFrame = CFrame.new(C + Vector3.new(0, -70, 0)) }, set)
	local sun = part({ Name = "Sun", Shape = Enum.PartType.Ball, Size = Vector3.new(26, 26, 26), Color = Color3.fromRGB(255, 196, 110), Material = Enum.Material.Neon,
		CFrame = CFrame.new(C + Vector3.new(-30, -4, 160)) }, set)
	E.billboard(sun, E.IMG.glow, 90, Color3.fromRGB(255, 150, 60), 0.3, 1.2)
	local topA = C + Vector3.new(-26, -3, 12) -- he gets knocked off this one (and is reborn onto it)
	local topB = C + Vector3.new(0, -3, 0) -- the dive target
	pillar(E, set, topA, 12, 140)
	pillar(E, set, topB, 12, 140)
	local rr = Random.new(7501)
	for i = 1, 9 do
		local ang = rr:NextNumber() * math.pi * 2
		local d = 40 + rr:NextNumber() * 90
		pillar(E, set, C + Vector3.new(math.cos(ang) * d, -3 - rr:NextNumber() * 20, math.sin(ang) * d + 25), 9 + rr:NextNumber() * 6, 140, STONE:Lerp(Color3.fromRGB(40, 20, 30), 0.45))
	end
	local orig = {}
	if av then
		for _, d in ipairs(av.model:GetDescendants()) do
			if d:IsA("BasePart") and d ~= av.hrp and d.Name ~= "FireWing" then orig[d] = d.Color end
		end
	end
	local wings = buildWings(E, av)
	local hl = nil
	-- his body fire (off until the rebirth)
	local bodyFire = av and E.emitter(av.torso or av.hrp, { Texture = SIMG.flame2, Shape = Enum.ParticleEmitterShape.Box, Lifetime = NumberRange.new(0.35, 0.6),
		Speed = NumberRange.new(2, 4), EmissionDirection = Enum.NormalId.Top, Size = E.nsk({ { 0, 1.6 }, { 1, 0.4 } }), Transparency = E.nsk({ { 0, 0.35 }, { 1, 1 } }),
		Color = E.cs(GOLD, EMBER), LightEmission = 1, RotSpeed = NumberRange.new(-90, 90), Rotation = NumberRange.new(0, 360) })
	local glow = av and select(2, E.billboard(av.torso or av.hrp, E.IMG.glow, 9, FIRE, 1, 1.4))

	-- ---------- P1 (6.5-8.3): knocked off - he falls past the pillar into the dark, burning out to ash ----------
	local fall0 = topA + Vector3.new(4.2, 4.5, 0)
	E.at(T.power, function() E.setPose("fall", 0.3) end)
	E.every(function(t)
		if t < T.power then return true end
		if t >= 8.3 then return false end
		local u = (t - T.power) / 1.8
		local p = fall0 + Vector3.new(0.8 * u, -42 * u * u - 2 * u, 0)
		if av then av.hrp.CFrame = CFrame.new(p) * CFrame.Angles(u * 2.2, u * 1.3, math.sin(u * 5) * 0.3) end
		-- side-on, the sunset behind: he drops past the pillar's edge and out of frame into the dark
		local cam = topA + Vector3.new(16, 3 - 20 * u * u, -20)
		E.setCam(CFrame.lookAt(cam, p:Lerp(topA + Vector3.new(4, -6, 0), 0.35)), 48)
		return true
	end)
	E.at(7.4, function()
		-- burning out: his colours drain to ash, a puff of smoke
		for d in pairs(orig) do if d.Parent then tween(d, 0.7, { Color = ASH }) end end
		if av then
			local s = E.emitter(av.torso or av.hrp, { Texture = E.IMG.smoke, Lifetime = NumberRange.new(0.8, 1.2), Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(180, 180),
				Size = E.nsk({ { 0, 1.5 }, { 1, 4 } }), Transparency = E.nsk({ { 0, 0.4 }, { 1, 1 } }), Color = E.cs(Color3.fromRGB(80, 74, 72)), LightEmission = 0 })
			pcall(function() s:Emit(math.floor(10 * E.QUAL)) end)
		end
	end)

	-- ---------- P2 (8.3-10.2): REBIRTH - a pillar of fire erupts and he rides it back up, wings flaring ----------
	local column = nil
	local riseFrom = topA + Vector3.new(4.2, -44, 0)
	local riseTo = topA + Vector3.new(1.5, 7.5, 0)
	E.at(8.3, function()
		column = part({ Name = "FireColumn", Shape = Enum.PartType.Cylinder, Size = Vector3.new(4, 5, 5), Color = FIRE, Material = Enum.Material.Neon, Transparency = 0.35,
			CFrame = CFrame.new(riseFrom) * CFrame.Angles(0, 0, math.rad(90)) }, set)
		local col2 = part({ Name = "FireCore", Shape = Enum.PartType.Cylinder, Size = Vector3.new(4, 2.4, 2.4), Color = Color3.fromRGB(255, 236, 170), Material = Enum.Material.Neon, Transparency = 0.1,
			CFrame = CFrame.new(riseFrom) * CFrame.Angles(0, 0, math.rad(90)) }, set)
		column:SetAttribute("core", true)
		local h = 58
		local mid = riseFrom + Vector3.new(0, h / 2 - 2, 0)
		tween(column, 0.35, { Size = Vector3.new(h, 6, 6), CFrame = CFrame.new(mid) * CFrame.Angles(0, 0, math.rad(90)) }, Enum.EasingStyle.Quart)
		tween(col2, 0.35, { Size = Vector3.new(h, 2.6, 2.6), CFrame = CFrame.new(mid) * CFrame.Angles(0, 0, math.rad(90)) }, Enum.EasingStyle.Quart)
		task.delay(1.0, function() if column.Parent then tween(column, 0.6, { Transparency = 1, Size = Vector3.new(h, 9, 9) }) tween(col2, 0.5, { Transparency = 1 }) end end)
		local fx = E.emitter(column, { Texture = SIMG.flame, Shape = Enum.ParticleEmitterShape.Cylinder, Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(14, 22),
			EmissionDirection = Enum.NormalId.Right, Size = E.nsk({ { 0, 3 }, { 1, 1 } }), Transparency = E.nsk({ { 0, 0.3 }, { 1, 1 } }), Color = E.cs(GOLD, EMBER),
			LightEmission = 1, RotSpeed = NumberRange.new(-90, 90), Rotation = NumberRange.new(0, 360), Rate = 30 * E.QUAL })
		task.delay(1.1, function() if fx.Parent then fx.Rate = 0 end end)
		E.setPose("rise", 0.25)
		E.flash(Color3.fromRGB(255, 200, 140), 0.017, 0.12, 0.5)
		E.setShake(0.6)
	end)
	E.at(8.6, function()
		for d, c in pairs(orig) do if d.Parent then tween(d, 0.3, { Color = c }) end end
		if bodyFire then bodyFire.Rate = 22 * E.QUAL end
		if glow then tween(glow, 0.3, { ImageTransparency = 0.35 }) end
		if hl then tween(hl, 0.3, { OutlineTransparency = 0.35, OutlineColor = FIRE }) end
	end)
	E.at(9.2, function()
		wingsOn(E, wings, 0.3, 12)
		E.setShake(0.35)
		E.flash(Color3.fromRGB(255, 220, 160), 0.017, 0.1, 0.35)
	end)
	E.every(function(t)
		if t < 8.3 then return true end
		if t >= 10.2 then return false end
		local u = E.clamp01((t - 8.3) / 1.1)
		local e = 1 - (1 - u) * (1 - u) * (1 - u)
		local p = riseFrom:Lerp(riseTo, e) + Vector3.new(0, (t > 9.4) and math.sin((t - 9.4) * 3) * 0.3 or 0, 0)
		if av then av.hrp.CFrame = CFrame.lookAt(p, p + Vector3.new(0.5, 0, -1)) end
		wingsBeat(wings, t, 0.16)
		-- low angle beside the pillar looking up: he shoots past and up into the sunset
		local camK = E.clamp01((t - 8.3) / 1.9)
		local cam = topA + Vector3.new(15, -22 + 18 * E.smooth(camK), -14)
		E.setCam(CFrame.lookAt(cam, p + Vector3.new(0, 0.5, 0)), 56 - 10 * camK)
		return true
	end)

	-- ---------- P3 (10.2-12.6): PHOENIX DIVE - a fireball streaking down onto the next pillar, a ring of fire ----------
	local diveFrom = topB + Vector3.new(-26, 34, 18)
	local hit = topB + Vector3.new(0, 3, 0)
	local ball = nil
	local trail = nil
	E.at(10.2, function()
		E.setPose("dive", 0.2)
		if av then
			ball = part({ Name = "Fireball", Shape = Enum.PartType.Ball, Size = Vector3.new(7.5, 7.5, 7.5), Color = FIRE, Material = Enum.Material.Neon, Transparency = 0.55,
				CFrame = av.hrp.CFrame }, set)
			trail = E.emitter(ball, { Texture = SIMG.flame2, Shape = Enum.ParticleEmitterShape.Sphere, Lifetime = NumberRange.new(0.4, 0.7), Speed = NumberRange.new(0.5, 2),
				Size = E.nsk({ { 0, 3.4 }, { 1, 0.8 } }), Transparency = E.nsk({ { 0, 0.25 }, { 1, 1 } }), Color = E.cs(GOLD, EMBER), LightEmission = 1,
				RotSpeed = NumberRange.new(-120, 120), Rotation = NumberRange.new(0, 360), Rate = 36 * E.QUAL })
			E.billboard(ball, E.IMG.glow, 16, FIRE, 0.25, 1.5)
		end
	end)
	E.every(function(t)
		if t < 10.2 then return true end
		if t >= 12.3 then return false end
		local u = E.clamp01((t - 10.2) / 2.1)
		local e = u * u * u
		local arc = Vector3.new(0, 10 * math.sin(u * math.pi) * (1 - u), 0)
		local p = diveFrom:Lerp(hit, e) + arc
		local dir = (hit - diveFrom).Unit
		if av then av.hrp.CFrame = CFrame.lookAt(p, p + dir) * CFrame.Angles(-math.pi / 2, 0, 0) end
		if ball then ball.CFrame = CFrame.new(p) end
		wingsBeat(wings, t * 1.4, 0.08)
		-- the target pillar from close by; the camera finds him in the sky and follows him down
		if t < 11.55 then
			-- chase: right behind and beside the fireball as it turns over and drops
			local k = E.clamp01((t - 10.2) / 1.35)
			local cam = p - dir * (11 - 3 * k) + Vector3.new(5, 3, -4)
			E.setCam(CFrame.lookAt(cam, p + dir * 6), 60 - 6 * k)
		else
			-- the target pillar from close by: the fireball comes in from the top of frame
			local k = E.clamp01((t - 11.55) / 0.75)
			local cam = topB + Vector3.new(13, 4.5, -14)
			E.setCam(CFrame.lookAt(cam, p:Lerp(topB + Vector3.new(0, 2, 0), 0.55 + 0.4 * k)), 58 - 4 * k)
		end
		return true
	end)
	E.at(12.3, function()
		if ball then ball.Transparency = 1 end
		if trail then trail.Rate = 0 end
		if av then av.hrp.CFrame = CFrame.lookAt(topB + Vector3.new(0, 3, 0), topB + Vector3.new(0, 3, 0) + Vector3.new(0.6, 0, -1)) end
		E.setPose("rise", 0.12)
		local ring = part({ Name = "FireRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 4, 4), Color = FIRE, Material = Enum.Material.Neon, Transparency = 0.1,
			CFrame = CFrame.new(topB + Vector3.new(0, 0.4, 0)) * CFrame.Angles(0, 0, math.rad(90)) }, set)
		tween(ring, 0.45, { Size = Vector3.new(0.3, 40, 40), Transparency = 1 }, Enum.EasingStyle.Quart)
		local blast = E.emitter(ring, { Texture = SIMG.flame, Shape = Enum.ParticleEmitterShape.Disc, Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(18, 30),
			SpreadAngle = Vector2.new(70, 70), Size = E.nsk({ { 0, 3 }, { 1, 1 } }), Transparency = E.nsk({ { 0, 0.2 }, { 1, 1 } }), Color = E.cs(GOLD, EMBER),
			LightEmission = 1, RotSpeed = NumberRange.new(-90, 90), Rotation = NumberRange.new(0, 360), EmissionDirection = Enum.NormalId.Top })
		pcall(function() blast:Emit(math.floor(36 * E.QUAL)) end)
		E.flash(Color3.fromRGB(255, 214, 160), 0.017, 0.12, 0.8)
		E.setShake(1)
		E.setCam(CFrame.lookAt(topB + Vector3.new(10, 6, -11), topB + Vector3.new(0, 2.5, 0)), 58)
	end)
	-- ---------- TRANSITION 12.6-14.4: FILM BURN (the engine leaves the transition to the scene) ----------
	scene.transition(E, E.overlay("PhoenixBurn", 15))
end

-- FILM BURN: from the impact point the picture burns away - a black hole with a glowing ragged edge spreads to the corners while ash and
-- embers fly out of the edge (no white-out: the only flash is the 2-frame impact flash before it)
function scene.transition(E, ov)
	local T, vp, SC = E.T, E.vp, E.SC
	local t0 = T.trans
	local diag = math.sqrt(vp.X * vp.X + vp.Y * vp.Y)
	local cx, cy = vp.X * 0.5, vp.Y * 0.52
	local holes = {}
	local seeds = { { 0, 0, 1.0 }, { -0.12, 0.08, 0.7 }, { 0.14, -0.06, 0.75 }, { 0.05, 0.14, 0.6 } }
	for i, s in ipairs(seeds) do
		local edge = E.img(ov, E.IMG.glow, { Name = "BurnEdge", Position = UDim2.fromOffset(cx + s[1] * vp.X, cy + s[2] * vp.Y), Size = UDim2.fromOffset(0, 0),
			ImageColor3 = FIRE, ImageTransparency = 0.05, ZIndex = 15 })
		local burnTex = E.img(ov, SIMG.burn, { Name = "BurnRing", Position = UDim2.fromOffset(cx + s[1] * vp.X, cy + s[2] * vp.Y), Size = UDim2.fromOffset(0, 0),
			ImageColor3 = GOLD, ImageTransparency = 0.1, ZIndex = 16, Rotation = E.rnd(0, 360) })
		local hole = E.inst("Frame", { Name = "Burnt", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx + s[1] * vp.X, cy + s[2] * vp.Y), Size = UDim2.fromOffset(0, 0),
			BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 17 }, ov)
		E.corner(hole, 9999)
		table.insert(holes, { edge = edge, ring = burnTex, hole = hole, k = s[3], t = t0 + 0.1 + (i - 1) * 0.12 })
	end
	local ash = {}
	E.every(function(t)
		if t < t0 then return true end
		if t >= T.black then return false end
		for _, h in ipairs(holes) do
			local u = E.clamp01((t - h.t) / 1.35)
			local e = u * u * (3 - 2 * u)
			local r = diag * 1.25 * e * h.k
			h.hole.Size = UDim2.fromOffset(r, r)
			h.edge.Size = UDim2.fromOffset(r * 1.35 + 30, r * 1.35 + 30)
			h.ring.Size = UDim2.fromOffset(r * 1.18 + 20, r * 1.18 + 20)
			h.ring.Rotation += 0.6
		end
		return true
	end)
	E.at(t0 + 0.15, function()
		for i = 1, 26 do
			local a = E.rnd(0, math.pi * 2)
			local im = E.img(ov, (i % 3 == 0) and SIMG.feather or E.IMG.glow, { Name = "Ash", Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(E.rnd(6, 16) * SC, E.rnd(6, 16) * SC),
				ImageColor3 = (i % 2 == 0) and GOLD or FIRE, ImageTransparency = 0.05, ZIndex = 18, Rotation = E.rnd(0, 360) })
			local d = E.rnd(0.35, 0.75) * diag
			E.tween(im, E.rnd(0.9, 1.5), { Position = UDim2.fromOffset(cx + math.cos(a) * d, cy + math.sin(a) * d - E.rnd(20, 80)), ImageTransparency = 1, Rotation = im.Rotation + E.rnd(-180, 180) },
				Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		end
		E.setShake(0.3)
	end)
	E.at(t0 + 1.55, function()
		for _, h in ipairs(holes) do E.tween(h.edge, 0.3, { ImageTransparency = 1 }) E.tween(h.ring, 0.3, { ImageTransparency = 1 }) end
		E.setShake(0)
	end)
	E.at(T.black, function() ov.Visible = false end)
end

-- the reveal: sunset pillar top, fire wings spread, embers + burning feathers drifting up
function scene.reveal(E)
	local C, part, inst = E.center, E.part, E.inst
	local old = E.world:FindFirstChild("Power")
	if old then old:Destroy() end
	local set = inst("Folder", { Name = "Reveal" }, E.world)
	local rv = {}
	local phi0 = math.rad(6)
	local camDir = Vector3.new(math.sin(phi0), 0, -math.cos(phi0))
	local away = -camDir
	local left = Vector3.new(0, 1, 0):Cross(camDir).Unit
	local top = C + Vector3.new(0, -3, 0)
	if E.av then
		for _, d in ipairs(E.av.model:GetDescendants()) do
			if d:IsA("Highlight") or (d:IsA("ParticleEmitter") and d.Parent and d.Parent.Name ~= "FireWing") or (d:IsA("BillboardGui") and d.Parent ~= E.av.head) then d:Destroy() end
		end
		-- the wings stay on, spread wide
		local wm = E.world:FindFirstChild("PhoenixWings")
		for _, p in ipairs(wm and wm:GetChildren() or {}) do
			if p.Name == "FireWing" then
				for _, dd in ipairs(p:GetChildren()) do
					if dd:IsA("Decal") then dd.Transparency = 0.02 end
					if dd:IsA("ParticleEmitter") then dd.Rate = 9 * E.QUAL end
				end
			end
		end
	end
	E.skybox(set, C, 200, Color3.fromRGB(64, 24, 62), Color3.fromRGB(255, 148, 70), nil, nil, nil, nil)
	part({ Name = "Sea", Size = Vector3.new(390, 1, 390), Color = Color3.fromRGB(26, 14, 30), Material = Enum.Material.SmoothPlastic, CFrame = CFrame.new(C + Vector3.new(0, -70, 0)) }, set)
	pillar(E, set, top, 12, 140)
	local rr = Random.new(7502)
	for i = 1, 6 do
		local a = away * (40 + i * 16) + left * ((i % 2 == 0) and 1 or -1) * (18 + rr:NextNumber() * 40)
		pillar(E, set, C + a + Vector3.new(0, -6 - rr:NextNumber() * 16, 0), 9 + rr:NextNumber() * 5, 140, STONE:Lerp(Color3.fromRGB(40, 20, 30), 0.5))
	end
	local sun = part({ Name = "Sun", Shape = Enum.PartType.Ball, Size = Vector3.new(22, 22, 22), Color = Color3.fromRGB(255, 196, 110), Material = Enum.Material.Neon,
		CFrame = CFrame.new(C + away * 150 + left * 38 + Vector3.new(0, -14, 0)) }, set)
	local _, sglow = E.billboard(sun, E.IMG.glow, 80, Color3.fromRGB(255, 150, 60), 1, 1.2)
	local feet = part({ Name = "Feet", Size = Vector3.new(6, 0.5, 6), Transparency = 1, CFrame = CFrame.new(top + Vector3.new(0, 0.3, 0)) }, set)
	rv.embers = E.emitter(feet, { Texture = E.IMG.glow, Shape = Enum.ParticleEmitterShape.Box, Lifetime = NumberRange.new(2.5, 4), Speed = NumberRange.new(1, 2.4),
		EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(30, 30), Acceleration = Vector3.new(0, 0.4, 0), Size = E.nsk({ { 0, 0.25 }, { 1, 0.05 } }),
		Transparency = E.nsk({ { 0, 1 }, { 0.15, 0.1 }, { 1, 1 } }), Color = E.cs(GOLD, FIRE) })
	rv.feathers = E.emitter(feet, { Texture = SIMG.feather, Shape = Enum.ParticleEmitterShape.Box, Lifetime = NumberRange.new(3.5, 5), Speed = NumberRange.new(0.8, 1.6),
		EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(50, 50), Size = E.nsk({ { 0, 0.6 }, { 1, 0.4 } }), Transparency = E.nsk({ { 0, 1 }, { 0.15, 0.15 }, { 1, 1 } }),
		Color = E.cs(GOLD, FIRE), LightEmission = 0.8, RotSpeed = NumberRange.new(-60, 60), Rotation = NumberRange.new(0, 360) })
	rv.flames = E.emitter(feet, { Texture = SIMG.flame, Shape = Enum.ParticleEmitterShape.Box, Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(1, 2.5),
		EmissionDirection = Enum.NormalId.Top, Size = E.nsk({ { 0, 1.4 }, { 1, 0.3 } }), Transparency = E.nsk({ { 0, 0.4 }, { 1, 1 } }), Color = E.cs(GOLD, EMBER),
		LightEmission = 1, RotSpeed = NumberRange.new(-60, 60), Rotation = NumberRange.new(0, 360) })
	local chest = C + Vector3.new(0, 0.6, 0)
	rv.key = E.spot(set, chest + camDir * 7 + left * 3 + Vector3.new(0, 4, 0), chest, Color3.fromRGB(255, 236, 210), 0, 18, 45)
	rv.fill = E.spot(set, chest + camDir * 6 - left * 4 + Vector3.new(0, 0.5, 0), chest, Color3.fromRGB(255, 150, 90), 0, 16, 50)
	rv.rim = E.spot(set, chest + away * 4.5 + Vector3.new(0.5, 3, 0), chest, FIRE, 0, 12, 50)
	rv.avatarCF = CFrame.lookAt(C, C + camDir)
	rv.pose = "hero"
	function rv.camAt(t)
		local k = math.max(0, t - E.T.reveal)
		local d = math.max(9.6, 12.8 + 4.4 * math.exp(-k / 9) - 0.035 * k)
		local phi = phi0 - math.rad(6) * (1 - math.exp(-k / 14)) - math.rad(0.05) * k
		local dir = Vector3.new(math.sin(phi), 0, -math.cos(phi))
		local tgt0 = C + Vector3.new(0, -0.3, 0)
		local pos = tgt0 + dir * d + Vector3.new(0, -0.9 + 0.1 * math.sin(k * 0.35), 0)
		local base = CFrame.lookAt(pos, tgt0)
		local tgt = tgt0 + base.RightVector * (1.8 * d / 12.8)
		return CFrame.lookAt(pos, tgt), 40 + 5.5 * math.exp(-k / 10) - 0.03 * math.min(k, 40)
	end
	function rv.start(E2)
		E.lightTo({ Ambient = Color3.fromRGB(150, 112, 98), OutdoorAmbient = Color3.fromRGB(140, 104, 90) }, 1.5)
		E.tween(rv.key, 2.0, { Brightness = 2.2 })
		E.tween(rv.fill, 2.0, { Brightness = 0.8 })
		E.tween(rv.rim, 1.6, { Brightness = 3 })
		E.tween(sglow, 2.4, { ImageTransparency = 0.3 })
		rv.embers.Rate = 10 * E.QUAL
		rv.feathers.Rate = 1.6 * E.QUAL
		rv.flames.Rate = 6 * E.QUAL
	end
	function rv.update(t, k)
		if E.av then
			E.av.hrp.CFrame = rv.avatarCF * CFrame.new(0, math.sin(k * 1.4) * 0.03, 0)
			local wm = E.world:FindFirstChild("PhoenixWings")
			rv.c0s = rv.c0s or {}
			for _, p in ipairs(wm and wm:GetChildren() or {}) do
				local w = p:FindFirstChildOfClass("Weld")
				if w then
					if not rv.c0s[w] then rv.c0s[w] = w.C0 end
					local c0 = rv.c0s[w]
					local side = (c0.Position.X > 0) and 1 or -1
					w.C0 = c0 * CFrame.Angles(0, math.sin(k * 1.8) * 0.08 * side, 0)
				end
			end
		end
	end
	return rv
end

return scene
