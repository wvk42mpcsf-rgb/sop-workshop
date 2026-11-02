-- Berserker (MYTHICAL) - blessing draw cutscene scene for StarterPlayerScripts.SOPBlessingCutscenes (Tab, Oct 24 2026, SOP Test v476).
-- What his blessing really does (ServerScriptService.BerserkerRageServer "Rage"): he plants his feet and ROARS - a crimson-ember
-- shockwave knocks everyone near him back; then he LEAPS at the nearest enemy and SLAMS down beside them, sending them flying; then he
-- RAGES for 4 s, fists burning ember-orange. So:
--   cold open  a heartbeat-red pulse in the dark, a growl of light
--   quote      Oswald, ALL CAPS, every word slammed in with a hit of screen shake; cracks spreading from each word; embers
--   power      a blood-red storm over the pillars. Two challengers share his pillar: he plants, throws his head back and ROARS - the
--              shockwave throws them off into the void. He crouches and LEAPS for the next pillar, fists ignited, and SLAMS down
--              beside the last one: the stone cracks, the challenger goes flying, he rises in a red rage aura - and punches the lens
--   transition SHATTER: the punch cracks the screen like glass, the cracks race outward, the picture breaks and falls away in shards
--   black      one held beat
--   reveal     on his cracked pillar under the red storm, rage aura smoking, fists burning, eyes glowing, embers rising
-- AVATAR: placeholder default R6 (the owner). When his real cutscene model exists, set avatar = "<model name>" (see the server script).
-- Fonts: quote / name / tags / speech Oswald (bold, condensed).
local function A(id) return "rbxassetid://" .. tostring(id) end
local SIMG = {
	claw = A(121893702124741), crack = A(113601594985003), emblem = A(102424486032724), flame = A(117833171202003), flame2 = A(79795283260452),
}
local BLOOD = Color3.fromRGB(210, 24, 28)
local EMBER = Color3.fromRGB(255, 110, 30)
local HOT = Color3.fromRGB(255, 196, 120)
local DARKRED = Color3.fromRGB(60, 6, 8)
local STONE = Color3.fromRGB(112, 96, 92)

local scene = {
	key = "Berserker",
	name = "BERSERKER",
	speaker = "Berserker",
	avatar = "DEFAULT_R6", -- the ONE swappable avatar reference for this scene
	speech = "WHO'S NEXT?!",
	tagIcon = SIMG.emblem,
	IMG = SIMG,
	-- sound: parked (visuals first). Generic approved cues from Infinity's set only: the roar hit, the slam, the glass crack, the heartbeat
	CUES = {
		{ key = "roar", id = 87571953204867, at = 7.35, vol = 0.6 },
		{ key = "slam", id = 87571953204867, at = 10.05, vol = 0.8 },
		{ key = "crack", id = 98479830363714, at = 12.0, vol = 0.8 },
		{ key = "black", id = 86077055114599, at = 14.0, vol = 0.55 },
	},
	T = { quote = 1.0, typeStart = 1.45, cps = 18, commaPause = 0.5, quoteOut = 6.1, power = 6.5, trans = 12.0, black = 14.0, reveal = 15.3 },
	quote = {
		lines = { "THE LOUDER I ROAR,", "THE FURTHER YOU FLY." },
		font = Enum.Font.Oswald, weight = Enum.FontWeight.Bold, size = 58, track = 0.04, mode = "slam", wordGap = 0.42, linePause = 0.5,
		top = Color3.fromRGB(255, 236, 226), bot = Color3.fromRGB(255, 120, 90), strokeColor = Color3.fromRGB(90, 0, 0), strokeThick = 2,
		bgTop = Color3.fromRGB(10, 1, 1), bgMid = Color3.fromRGB(34, 4, 4), bgBot = Color3.fromRGB(12, 1, 1),
		emblem = SIMG.emblem, emblemTint = BLOOD, emblemTransp = 0.78, emblemScale = 2.2,
	},
	lighting = { Ambient = Color3.fromRGB(120, 70, 66), OutdoorAmbient = Color3.fromRGB(120, 70, 66), Brightness = 2, ClockTime = 17.7, ColorShift_Top = Color3.fromRGB(255, 80, 60),
		FogColor = Color3.fromRGB(60, 10, 10), FogStart = 90, FogEnd = 400 },
	look = { bloomIntensity = 0.7, bloomSize = 22, bloomThreshold = 1.1, contrast = 0.18, saturation = 0.05, tint = Color3.fromRGB(255, 232, 226) },
	ui = {
		accent = BLOOD, panel = Color3.fromRGB(22, 4, 4), glow = BLOOD, nameStroke = Color3.fromRGB(110, 0, 0), nameTop = Color3.fromRGB(255, 240, 230), nameBot = Color3.fromRGB(255, 120, 90),
		bannerFont = Enum.Font.Oswald, bannerWeight = Enum.FontWeight.Bold, bannerSize = 70, titleFont = Enum.Font.Oswald, tagFont = Enum.Font.Oswald, descFont = Enum.Font.Oswald,
		cdColor = EMBER, plate = Color3.fromRGB(170, 14, 18), plateFont = Enum.Font.Oswald, speechFont = Enum.Font.Oswald, speechSize = 34,
		hint = Color3.fromRGB(255, 214, 200),
	},
	poses = {
		plant = { ["Right Shoulder"] = { 0.3, 0, 0.7 }, ["Left Shoulder"] = { 0.3, 0, -0.7 }, ["Right Hip"] = { -0.2, 0, 0.3 }, ["Left Hip"] = { 0.2, 0, -0.3 },
			Neck = { 0.2, 0, 0 }, RootJoint = { 0.25, 0, 0 } },
		roar = { ["Right Shoulder"] = { 0.6, 0, 1.2 }, ["Left Shoulder"] = { 0.6, 0, -1.2 }, ["Right Hip"] = { -0.15, 0, 0.32 }, ["Left Hip"] = { 0.15, 0, -0.32 },
			Neck = { -0.55, 0, 0 }, RootJoint = { -0.18, 0, 0 } },
		crouch = { ["Right Shoulder"] = { -0.5, 0, 0.3 }, ["Left Shoulder"] = { -0.5, 0, -0.3 }, ["Right Hip"] = { 0.9, 0, 0.1 }, ["Left Hip"] = { 0.9, 0, -0.1 },
			Neck = { -0.2, 0, 0 }, RootJoint = { 0.5, 0, 0 } },
		leap = { ["Right Shoulder"] = { 2.8, 0, 0.3 }, ["Left Shoulder"] = { 2.8, 0, -0.3 }, ["Right Hip"] = { 0.7, 0, 0.1 }, ["Left Hip"] = { -0.3, 0, -0.1 },
			Neck = { 0.1, 0, 0 }, RootJoint = { 0.3, 0, 0 } },
		slam = { ["Right Shoulder"] = { 1.2, 0, 0.2 }, ["Left Shoulder"] = { 1.2, 0, -0.2 }, ["Right Hip"] = { 1.0, 0, 0.15 }, ["Left Hip"] = { 0.2, 0, -0.15 },
			Neck = { 0.35, 0, 0 }, RootJoint = { 0.6, 0, 0 } },
		punch = { ["Right Shoulder"] = { 1.62, 0, 0.05 }, ["Left Shoulder"] = { 0.4, 0, -0.5 }, ["Right Hip"] = { -0.2, 0, 0.2 }, ["Left Hip"] = { 0.3, 0, -0.2 },
			Neck = { 0.05, 0, 0 }, RootJoint = { 0.1, -0.35, 0 } },
		hero = { ["Right Shoulder"] = { 0.45, 0, 0.62 }, ["Left Shoulder"] = { 0.45, 0, -0.62 }, ["Right Hip"] = { -0.06, 0, 0.22 }, ["Left Hip"] = { 0.06, 0, -0.22 },
			Neck = { 0.08, 0, 0 }, RootJoint = { 0.1, 0, 0 } },
	},
}

local function pillar(E, parent, topCenter, diameter, depth, color)
	local p = E.part({ Name = "Pillar", Shape = Enum.PartType.Cylinder, Size = Vector3.new(depth, diameter, diameter), Color = color or STONE,
		Material = Enum.Material.Slate, CFrame = CFrame.new(topCenter - Vector3.new(0, depth / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)) }, parent)
	local cap = E.part({ Name = "Cap", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, diameter + 0.8, diameter + 0.8), Color = (color or STONE):Lerp(Color3.new(1, 1, 1), 0.1),
		Material = Enum.Material.Slate, CFrame = CFrame.new(topCenter - Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)) }, parent)
	return p, cap
end

-- a plain blocky challenger (no Humanoid: just six parts we move as one)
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
-- knocked flying: an arc away with a tumble
local function launch(E, d, dir, dist, up, dur)
	local c0 = d.cf
	local t0 = E.now()
	E.every(function(t)
		local u = math.min(1, (t - t0) / dur)
		local p = c0.Position + dir * dist * u + Vector3.new(0, up * 4 * u * (1 - u) - 30 * u * u, 0)
		d.set(CFrame.new(p) * (c0 - c0.Position) * CFrame.Angles(u * 9, u * 4, u * 6))
		return u < 1
	end)
end

function scene.coldOpen(E)
	local g = E.img(E.root, E.IMG.glow, { Name = "Pulse", Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(20, 20), ImageColor3 = BLOOD, ImageTransparency = 1, ZIndex = 19 })
	E.at(0.25, function() E.tween(g, 0.1, { Size = UDim2.fromOffset(220, 220), ImageTransparency = 0.3 }) end)
	E.at(0.36, function() E.tween(g, 0.18, { Size = UDim2.fromOffset(120, 120), ImageTransparency = 0.7 }) end)
	E.at(0.56, function() E.tween(g, 0.1, { Size = UDim2.fromOffset(300, 300), ImageTransparency = 0.25 }) end)
	E.at(0.68, function() E.tween(g, 0.25, { Size = UDim2.fromOffset(40, 40), ImageTransparency = 1 }) end)
end

function scene.quoteDecor(E, q)
	local vp, SC = E.vp, E.SC
	-- a crack bursts out behind every word as it slams in (behind the text, never over it: low ZIndex, low alpha)
	local words = {}
	for li, ln in ipairs(scene.quote.lines) do
		for w in string.gmatch(ln, "%S+") do table.insert(words, { li = li }) end
	end
	local wg = scene.quote.wordGap or 0.34
	local lp = scene.quote.linePause or E.T.commaPause
	local n1 = 0
	for _ in string.gmatch(scene.quote.lines[1], "%S+") do n1 += 1 end
	for i, w in ipairs(words) do
		local tw = E.T.typeStart + (i - 1) * wg + ((w.li > 1) and lp or 0)
		E.at(tw, function()
			E.setShake(0.45)
			local cx = vp.X * (0.2 + 0.6 * (((i - 1) % n1) / math.max(1, n1 - 1)))
			local cy = vp.Y * ((w.li == 1) and 0.42 or 0.58)
			local cr = E.img(q, SIMG.crack, { Name = "Crack", Position = UDim2.fromOffset(cx + E.rnd(-40, 40) * SC, cy + E.rnd(-30, 30) * SC), Size = UDim2.fromOffset(60, 60),
				ImageColor3 = BLOOD, ImageTransparency = 0.35, Rotation = E.rnd(0, 360), ZIndex = 3 })
			E.tween(cr, 0.12, { Size = UDim2.fromOffset(vp.Y * 0.5, vp.Y * 0.5) }, Enum.EasingStyle.Quart)
			task.delay(0.15, function() if cr.Parent then E.tween(cr, 1.6, { ImageTransparency = 0.82 }) end end)
			task.delay(0.12, function() E.setShake(0.05) end)
		end)
	end
	local embers = {}
	for i = 1, 16 do
		local im = E.img(q, E.IMG.glow, { Name = "Ember", Size = UDim2.fromOffset(E.rnd(4, 9) * SC, E.rnd(4, 9) * SC), ImageColor3 = (i % 2 == 0) and EMBER or BLOOD,
			ImageTransparency = 1, ZIndex = 4 })
		table.insert(embers, { l = im, x = vp.X * E.rnd(0, 1), y = vp.Y * E.rnd(0.5, 1.1), v = E.rnd(40, 100) * SC, ph = E.rnd(0, 6) })
	end
	local vign = E.img(q, E.IMG.glow, { Name = "RedGlow", Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(vp.X * 1.4, vp.Y * 1.2), ImageColor3 = BLOOD, ImageTransparency = 1, ZIndex = 2 })
	E.at(E.T.quote + 0.2, function() E.tween(vign, 1, { ImageTransparency = 0.8 }) end)
	E.at(E.T.quoteOut, function()
		E.tween(vign, 0.3, { ImageTransparency = 1 })
		for _, d in ipairs(q:GetChildren()) do if d.Name == "Crack" then E.tween(d, 0.3, { ImageTransparency = 1 }) end end
		for _, e in ipairs(embers) do E.tween(e.l, 0.3, { ImageTransparency = 1 }) end
		E.setShake(0)
	end)
	E.every(function(t, dt)
		if t >= E.T.power then return false end
		if t < E.T.quote then return true end
		for _, e in ipairs(embers) do
			e.y -= e.v * (dt or 0.016)
			if e.y < vp.Y * 0.1 then e.y = vp.Y * E.rnd(1.0, 1.1) end
			e.l.Position = UDim2.fromOffset(e.x + math.sin(t * 2 + e.ph) * 12 * SC, e.y)
			if t < E.T.quoteOut then e.l.ImageTransparency = math.max(0.15, 1 - (e.y / vp.Y) * 1.1) end
		end
		return true
	end)
end

function scene.setup(E)
	local T, C, av = E.T, E.center, E.av
	local part, tween, inst = E.part, E.tween, E.inst
	local set = inst("Folder", { Name = "Power" }, E.world)
	E.skybox(set, C, 200, Color3.fromRGB(40, 6, 8), Color3.fromRGB(210, 56, 34), nil, nil, nil, nil)
	part({ Name = "Sea", Size = Vector3.new(390, 1, 390), Color = Color3.fromRGB(30, 8, 10), Material = Enum.Material.SmoothPlastic, CFrame = CFrame.new(C + Vector3.new(0, -70, 0)) }, set)
	local topA = C + Vector3.new(0, -3, 0) -- his pillar (the roar)
	local topB = C + Vector3.new(34, -3, -6) -- the pillar he leaps to
	pillar(E, set, topA, 13, 140)
	pillar(E, set, topB, 12, 140)
	local rr = Random.new(7601)
	for i = 1, 9 do
		local ang = rr:NextNumber() * math.pi * 2
		local d = 45 + rr:NextNumber() * 90
		pillar(E, set, C + Vector3.new(math.cos(ang) * d, -3 - rr:NextNumber() * 20, math.sin(ang) * d + 20), 9 + rr:NextNumber() * 6, 140, STONE:Lerp(DARKRED, 0.5))
	end
	-- lightning in the storm: a few neon bolts that flicker
	local bolts = {}
	for i = 1, 3 do
		local b = part({ Name = "Bolt", Size = Vector3.new(0.6, 70, 0.6), Color = Color3.fromRGB(255, 200, 190), Material = Enum.Material.Neon, Transparency = 1,
			CFrame = CFrame.new(C + Vector3.new(-60 + i * 50, 30, 140 + i * 6)) * CFrame.Angles(0, 0, math.rad(-10 + i * 7)) }, set)
		table.insert(bolts, b)
	end
	local foes = {
		dummy(E, set, CFrame.lookAt(topA + Vector3.new(-3.2, 3, -1.5), topA + Vector3.new(0, 3, 0)), Color3.fromRGB(70, 110, 190)),
		dummy(E, set, CFrame.lookAt(topA + Vector3.new(3.4, 3, 1.2), topA + Vector3.new(0, 3, 0)), Color3.fromRGB(90, 170, 90)),
	}
	local foe3 = dummy(E, set, CFrame.lookAt(topB + Vector3.new(1.5, 3, 0), topA), Color3.fromRGB(190, 160, 60))
	-- his fists (flames off until the leap), the rage aura and eyes (off until the rage)
	local fists = {}
	if av then
		for _, arm in ipairs({ av.ra, av.la }) do
			if arm then
				local fx = E.emitter(arm, { Texture = SIMG.flame, Shape = Enum.ParticleEmitterShape.Box, Lifetime = NumberRange.new(0.3, 0.55), Speed = NumberRange.new(1.5, 3),
					EmissionDirection = Enum.NormalId.Bottom, Size = E.nsk({ { 0, 1.2 }, { 1, 0.3 } }), Transparency = E.nsk({ { 0, 0.25 }, { 1, 1 } }), Color = E.cs(HOT, EMBER),
					LightEmission = 1, RotSpeed = NumberRange.new(-90, 90), Rotation = NumberRange.new(0, 360) })
				table.insert(fists, fx)
			end
		end
	end
	local aura = av and E.emitter(av.torso or av.hrp, { Texture = E.IMG.smoke, Shape = Enum.ParticleEmitterShape.Box, Lifetime = NumberRange.new(0.8, 1.2), Speed = NumberRange.new(1, 2.5),
		EmissionDirection = Enum.NormalId.Top, Size = E.nsk({ { 0, 2.5 }, { 1, 5 } }), Transparency = E.nsk({ { 0, 0.55 }, { 1, 1 } }), Color = E.cs(BLOOD, DARKRED),
		LightEmission = 0.4, RotSpeed = NumberRange.new(-40, 40), Rotation = NumberRange.new(0, 360) })
	local eyes = {}
	if av and av.head then
		for s = -1, 1, 2 do
			local e = part({ Name = "RageEye", Size = Vector3.new(0.2, 0.1, 0.05), Color = Color3.fromRGB(255, 60, 40), Material = Enum.Material.Neon, Transparency = 1, Anchored = false, Massless = true }, E.world)
			local w = Instance.new("Weld") w.Part0, w.Part1 = av.head, e w.C0 = CFrame.new(0.24 * s, 0.14, -0.52) w.Parent = e
			table.insert(eyes, e)
		end
	end
	local function rageOn()
		for _, f in ipairs(fists) do f.Rate = 26 * E.QUAL end
		if aura then aura.Rate = 10 * E.QUAL end
		for _, e in ipairs(eyes) do e.Transparency = 0 end
	end

	-- ---------- P1 (6.5-8.4): plant + ROAR - the shockwave throws both challengers off the pillar ----------
	E.at(T.power, function()
		if av then av.hrp.CFrame = CFrame.lookAt(topA + Vector3.new(0, 3, 0), topA + Vector3.new(0, 3, 0) + Vector3.new(0.3, 0, -1)) end
		E.setPose("plant", 0.4)
	end)
	E.at(7.15, function() E.setPose("roar", 0.18, Enum.EasingStyle.Back) end)
	E.at(7.35, function()
		local ring = part({ Name = "RoarRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 3, 3), Color = BLOOD, Material = Enum.Material.Neon, Transparency = 0.15,
			CFrame = CFrame.new(topA + Vector3.new(0, 1.2, 0)) * CFrame.Angles(0, 0, math.rad(90)) }, set)
		tween(ring, 0.5, { Size = Vector3.new(0.3, 34, 34), Transparency = 1 }, Enum.EasingStyle.Quart)
		local ring2 = part({ Name = "RoarRing2", Shape = Enum.PartType.Ball, Size = Vector3.new(3, 3, 3), Color = EMBER, Material = Enum.Material.Neon, Transparency = 0.5,
			CFrame = CFrame.new(topA + Vector3.new(0, 3.5, 0)) }, set)
		tween(ring2, 0.4, { Size = Vector3.new(20, 20, 20), Transparency = 1 }, Enum.EasingStyle.Quart)
		local blast = E.emitter(ring, { Texture = E.IMG.glow, Shape = Enum.ParticleEmitterShape.Disc, Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(20, 32),
			Size = E.nsk({ { 0, 0.5 }, { 1, 0.1 } }), Transparency = E.nsk({ { 0, 0 }, { 1, 1 } }), Color = E.cs(HOT, BLOOD), SpreadAngle = Vector2.new(10, 10), EmissionDirection = Enum.NormalId.Top })
		pcall(function() blast:Emit(math.floor(40 * E.QUAL)) end)
		launch(E, foes[1], Vector3.new(-1, 0, -0.4).Unit, 34, 9, 1.1)
		launch(E, foes[2], Vector3.new(1, 0, 0.5).Unit, 36, 11, 1.2)
		E.flash(Color3.fromRGB(255, 120, 100), 0.017, 0.1, 0.5)
		E.setShake(1)
		for _, b in ipairs(bolts) do b.Transparency = 0.1 task.delay(0.08, function() b.Transparency = 1 end) end
	end)
	E.at(7.6, function() E.setShake(0.35) end)
	E.every(function(t)
		if t < T.power then return true end
		if t >= 8.4 then return false end
		local k = E.clamp01((t - T.power) / 1.9)
		local cam
		if t < 7.3 then
			cam = topA + Vector3.new(1.5, 4.6, -9 + 2 * k) -- low, close, pushing in on his face
			E.setCam(CFrame.lookAt(cam, topA + Vector3.new(0, 4.8, 0)), 44 - 6 * k)
		else
			cam = topA + Vector3.new(4, 7, -17) -- pull wide for the blast
			E.setCam(CFrame.lookAt(cam, topA + Vector3.new(0, 3, 0)), 62)
		end
		return true
	end)

	-- ---------- P2 (8.4-10.05): crouch + LEAP for the next pillar, fists ignited ----------
	local leapFrom = topA + Vector3.new(0, 3, 0)
	local leapTo = topB + Vector3.new(-1.5, 3, 0)
	E.at(8.4, function()
		E.setPose("crouch", 0.2)
		for _, f in ipairs(fists) do f.Rate = 26 * E.QUAL end
		if av then av.hrp.CFrame = CFrame.lookAt(leapFrom, leapFrom + (leapTo - leapFrom) * Vector3.new(1, 0, 1)) end
	end)
	E.at(8.75, function() E.setPose("leap", 0.15) E.setShake(0.3) end)
	E.every(function(t)
		if t < 8.4 then return true end
		if t >= 10.05 then return false end
		local p = leapFrom
		if t >= 8.75 then
			local u = E.clamp01((t - 8.75) / 1.3)
			p = leapFrom:Lerp(leapTo, u) + Vector3.new(0, 14 * 4 * u * (1 - u), 0) - Vector3.new(0, (t < 8.75) and 0.8 or 0, 0)
			if av then av.hrp.CFrame = CFrame.lookAt(p, p + (leapTo - leapFrom) * Vector3.new(1, 0, 1)) * CFrame.Angles(math.rad(-25 + 50 * u), 0, 0) end
		elseif av then
			av.hrp.CFrame = CFrame.lookAt(leapFrom - Vector3.new(0, 0.8, 0), leapFrom - Vector3.new(0, 0.8, 0) + (leapTo - leapFrom) * Vector3.new(1, 0, 1))
		end
		-- side tracking shot, low, the storm behind
		local cam = p + Vector3.new(-2, -2.5, -15)
		E.setCam(CFrame.lookAt(cam, p + Vector3.new(2.5, 1, 0)), 56)
		return true
	end)

	-- ---------- P3 (10.05-12.0): SLAM - the stone cracks, the last challenger flies; RAGE; he punches the lens ----------
	E.at(10.05, function()
		E.setPose("slam", 0.06, Enum.EasingStyle.Quart)
		if av then av.hrp.CFrame = CFrame.lookAt(leapTo, foe3.cf.Position * Vector3.new(1, 0, 1) + Vector3.new(0, leapTo.Y, 0)) end
		local crack = part({ Name = "CrackDecal", Size = Vector3.new(14, 0.05, 14), Transparency = 1, CFrame = CFrame.new(topB + Vector3.new(0, 0.03, 0)) }, set)
		local dec = inst("Decal", { Texture = SIMG.crack, Face = Enum.NormalId.Top, Color3 = Color3.fromRGB(255, 120, 60), Transparency = 0 }, crack)
		local ring = part({ Name = "SlamRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 3, 3), Color = EMBER, Material = Enum.Material.Neon, Transparency = 0.1,
			CFrame = CFrame.new(topB + Vector3.new(0, 0.4, 0)) * CFrame.Angles(0, 0, math.rad(90)) }, set)
		tween(ring, 0.45, { Size = Vector3.new(0.3, 30, 30), Transparency = 1 }, Enum.EasingStyle.Quart)
		local dust = E.emitter(ring, { Texture = E.IMG.smoke, Shape = Enum.ParticleEmitterShape.Disc, Lifetime = NumberRange.new(0.7, 1.1), Speed = NumberRange.new(10, 18),
			SpreadAngle = Vector2.new(20, 20), Size = E.nsk({ { 0, 2 }, { 1, 5 } }), Transparency = E.nsk({ { 0, 0.4 }, { 1, 1 } }), Color = E.cs(Color3.fromRGB(150, 120, 110)),
			LightEmission = 0, EmissionDirection = Enum.NormalId.Top })
		pcall(function() dust:Emit(math.floor(22 * E.QUAL)) end)
		launch(E, foe3, (foe3.cf.Position - leapTo).Unit * Vector3.new(1, 0, 1) + Vector3.new(0.001, 0, 0), 46, 14, 1.3)
		E.flash(Color3.fromRGB(255, 170, 120), 0.017, 0.12, 0.75)
		E.setShake(1.1)
		for _, b in ipairs(bolts) do b.Transparency = 0.1 task.delay(0.1, function() b.Transparency = 1 end) end
	end)
	E.at(10.6, function() E.setShake(0.3) E.setPose("roar", 0.25) rageOn() end)
	E.at(11.4, function() E.setPose("punch", 0.12, Enum.EasingStyle.Back) end)
	E.every(function(t)
		if t < 10.05 then return true end
		if t >= T.trans then return false end
		local cam
		if t < 11.2 then
			local k = E.clamp01((t - 10.05) / 1.15)
			cam = topB + Vector3.new(-12 + 3 * k, 2 + 1 * k, -13 + 3 * k) -- low wide on the slam, creeping in
			E.setCam(CFrame.lookAt(cam, leapTo + Vector3.new(0, 0.5, 0)), 58 - 6 * k)
		else
			-- in his face: the punch comes straight at the lens
			local k = E.clamp01((t - 11.2) / 0.8)
			local face = av and av.hrp.CFrame or CFrame.new(leapTo)
			cam = face.Position + face.LookVector * (5.5 - 2.6 * E.smooth(k)) + Vector3.new(0, 1.4, 0)
			E.setCam(CFrame.lookAt(cam, face.Position + Vector3.new(0, 1.3, 0)), 50 + 8 * k)
		end
		return true
	end)
	E.at(11.2, function()
		-- he turns to face the camera for the punch
		if av then
			local p = av.hrp.CFrame.Position
			av.hrp.CFrame = CFrame.lookAt(p, p + Vector3.new(-0.6, 0, -1))
		end
	end)
	-- ---------- TRANSITION 12.0-14.0: SHATTER (the engine leaves the transition to the scene) ----------
	scene.transition(E, E.overlay("BerserkerShatter", 15))
end

-- SHATTER: the punch cracks the lens - the crack races out from the impact, the screen pulses red, then breaks into shards that fall away
function scene.transition(E, ov)
	local T, vp, SC = E.T, E.vp, E.SC
	local t0 = T.trans
	local cx, cy = vp.X * 0.5, vp.Y * 0.48
	local cracks = {}
	for i = 1, 3 do
		local c = E.img(ov, SIMG.crack, { Name = "LensCrack", Position = UDim2.fromOffset(cx + (i - 2) * 40 * SC, cy + ((i == 2) and 0 or 30) * SC), Size = UDim2.fromOffset(10, 10),
			ImageColor3 = Color3.fromRGB(255, 246, 240), ImageTransparency = 1, Rotation = (i - 1) * 117, ZIndex = 16 })
		table.insert(cracks, c)
	end
	local red = E.inst("Frame", { Name = "RedPulse", Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLOOD, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 15 }, ov)
	E.at(t0, function()
		local c = cracks[1]
		c.ImageTransparency = 0
		E.tween(c, 0.1, { Size = UDim2.fromOffset(vp.Y * 0.9, vp.Y * 0.9) }, Enum.EasingStyle.Quart)
		E.flash(Color3.fromRGB(255, 230, 220), 0.017, 0.1, 0.6)
		E.setShake(1.2)
	end)
	E.at(t0 + 0.28, function()
		for i = 2, 3 do
			local c = cracks[i]
			c.ImageTransparency = 0.05
			E.tween(c, 0.14, { Size = UDim2.fromOffset(vp.X * 1.1, vp.X * 1.1) }, Enum.EasingStyle.Quart)
		end
		E.tween(cracks[1], 0.14, { Size = UDim2.fromOffset(vp.X * 1.2, vp.X * 1.2) }, Enum.EasingStyle.Quart)
		red.BackgroundTransparency = 0.55
		E.tween(red, 0.35, { BackgroundTransparency = 1 })
		E.setShake(0.6)
	end)
	-- the break: dark shards (the picture's pieces) drop and spin away, revealing black behind
	E.at(t0 + 0.75, function()
		E.black(0, 0)
		local cols, rows = 6, 4
		for r = 0, rows - 1 do
			for c = 0, cols - 1 do
				local w, h = vp.X / cols, vp.Y / rows
				local sh = E.inst("Frame", { Name = "Shard", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset((c + 0.5) * w, (r + 0.5) * h), Size = UDim2.fromOffset(w * 1.15, h * 1.15),
					BackgroundColor3 = Color3.fromRGB(70 + (r + c) % 3 * 18, 12, 12), BorderSizePixel = 0, Rotation = E.rnd(-8, 8), ZIndex = 17 }, ov)
				E.stroke(sh, Color3.fromRGB(255, 220, 210), 1.5, 0.2)
				local dx = ((c + 0.5) * w - cx) * E.rnd(0.2, 0.6)
				E.tween(sh, E.rnd(0.7, 1.1), { Position = UDim2.fromOffset((c + 0.5) * w + dx, (r + 0.5) * h + vp.Y * E.rnd(0.9, 1.4)), Rotation = E.rnd(-120, 120),
					BackgroundTransparency = 0.3 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				local st_ = sh:FindFirstChildOfClass("UIStroke")
				if st_ then E.tween(st_, 0.9, { Transparency = 1 }) end
			end
		end
		for _, c in ipairs(cracks) do E.tween(c, 0.3, { ImageTransparency = 1 }) end
		E.setShake(0.25)
	end)
	E.at(t0 + 1.7, function() E.setShake(0) end)
	E.at(T.black, function() ov.Visible = false end)
end

-- the reveal: his cracked pillar under the red storm, rage aura, fists burning, eyes glowing, embers rising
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
	E.skybox(set, C, 200, Color3.fromRGB(36, 5, 8), Color3.fromRGB(200, 52, 32), nil, nil, nil, nil)
	part({ Name = "Sea", Size = Vector3.new(390, 1, 390), Color = Color3.fromRGB(30, 8, 10), Material = Enum.Material.SmoothPlastic, CFrame = CFrame.new(C + Vector3.new(0, -70, 0)) }, set)
	pillar(E, set, top, 13, 140)
	local crack = part({ Name = "CrackDecal", Size = Vector3.new(13, 0.05, 13), Transparency = 1, CFrame = CFrame.new(top + Vector3.new(0, 0.03, 0)) }, set)
	inst("Decal", { Texture = SIMG.crack, Face = Enum.NormalId.Top, Color3 = Color3.fromRGB(255, 120, 60) }, crack)
	local rr = Random.new(7602)
	for i = 1, 6 do
		local a = away * (40 + i * 16) + left * ((i % 2 == 0) and 1 or -1) * (18 + rr:NextNumber() * 40)
		pillar(E, set, C + a + Vector3.new(0, -6 - rr:NextNumber() * 16, 0), 9 + rr:NextNumber() * 5, 140, STONE:Lerp(DARKRED, 0.5))
	end
	rv.bolts = {}
	for i = 1, 3 do
		local b = part({ Name = "Bolt", Size = Vector3.new(0.6, 70, 0.6), Color = Color3.fromRGB(255, 200, 190), Material = Enum.Material.Neon, Transparency = 1,
			CFrame = CFrame.new(C + away * 140 + left * (-60 + i * 40) + Vector3.new(0, 30, 0)) * CFrame.Angles(0, 0, math.rad(-12 + i * 8)) }, set)
		table.insert(rv.bolts, b)
	end
	local feet = part({ Name = "Feet", Size = Vector3.new(6, 0.5, 6), Transparency = 1, CFrame = CFrame.new(top + Vector3.new(0, 0.3, 0)) }, set)
	rv.embers = E.emitter(feet, { Texture = E.IMG.glow, Shape = Enum.ParticleEmitterShape.Box, Lifetime = NumberRange.new(2.5, 4), Speed = NumberRange.new(1, 2.4),
		EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(30, 30), Size = E.nsk({ { 0, 0.25 }, { 1, 0.05 } }),
		Transparency = E.nsk({ { 0, 1 }, { 0.15, 0.1 }, { 1, 1 } }), Color = E.cs(EMBER, BLOOD) })
	rv.dust = E.emitter(feet, { Texture = E.IMG.smoke, Shape = Enum.ParticleEmitterShape.Box, Lifetime = NumberRange.new(2, 3), Speed = NumberRange.new(0.3, 0.8),
		EmissionDirection = Enum.NormalId.Top, Size = E.nsk({ { 0, 2 }, { 1, 4.5 } }), Transparency = E.nsk({ { 0, 1 }, { 0.3, 0.6 }, { 1, 1 } }), Color = E.cs(Color3.fromRGB(120, 40, 34)),
		LightEmission = 0, RotSpeed = NumberRange.new(-20, 20), Rotation = NumberRange.new(0, 360) })
	local chest = C + Vector3.new(0, 0.6, 0)
	rv.key = E.spot(set, chest + camDir * 7 + left * 3 + Vector3.new(0, 4, 0), chest, Color3.fromRGB(255, 226, 214), 0, 18, 45)
	rv.rim = E.spot(set, chest + away * 4.5 + Vector3.new(0.5, 3, 0), chest, BLOOD, 0, 12, 50)
	rv.avatarCF = CFrame.lookAt(C, C + camDir)
	rv.pose = "hero"
	function rv.camAt(t)
		local k = math.max(0, t - E.T.reveal)
		local d = math.max(8.8, 11.6 + 4.6 * math.exp(-k / 9) - 0.035 * k)
		local phi = phi0 - math.rad(6) * (1 - math.exp(-k / 14)) - math.rad(0.05) * k
		local dir = Vector3.new(math.sin(phi), 0, -math.cos(phi))
		local tgt0 = C + Vector3.new(0, -0.7, 0)
		local pos = tgt0 + dir * d + Vector3.new(0, -1.1 + 0.1 * math.sin(k * 0.35), 0)
		local base = CFrame.lookAt(pos, tgt0)
		local tgt = tgt0 + base.RightVector * (1.7 * d / 11.6)
		return CFrame.lookAt(pos, tgt), 38 + 5.5 * math.exp(-k / 10) - 0.03 * math.min(k, 40)
	end
	function rv.start(E2)
		E.lightTo({ Ambient = Color3.fromRGB(140, 86, 80), OutdoorAmbient = Color3.fromRGB(130, 80, 74) }, 1.5)
		E.tween(rv.key, 2.0, { Brightness = 2.2 })
		E.tween(rv.rim, 1.6, { Brightness = 3.2 })
		rv.embers.Rate = 10 * E.QUAL
		rv.dust.Rate = 3 * E.QUAL
		rv.nextBolt = E.T.reveal + 2.5
	end
	function rv.update(t, k)
		if E.av then E.av.hrp.CFrame = rv.avatarCF * CFrame.new(0, math.sin(k * 1.6) * 0.03, 0) end
		if rv.nextBolt and t >= rv.nextBolt then
			rv.nextBolt = t + 3.5 + math.random() * 3
			local b = rv.bolts[math.random(1, #rv.bolts)]
			b.Transparency = 0.1
			task.delay(0.07, function() b.Transparency = 1 end)
			task.delay(0.14, function() b.Transparency = 0.3 end)
			task.delay(0.2, function() b.Transparency = 1 end)
		end
	end
	return rv
end

return scene
