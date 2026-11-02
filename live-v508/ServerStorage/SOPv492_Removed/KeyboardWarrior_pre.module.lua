-- Keyboard Warrior (LEGENDARY) - blessing draw cutscene scene for StarterPlayerScripts.SOPBlessingCutscenes (Tab, Oct 24 2026, SOP Test v472).
-- What his blessing really does (ServerScriptService.KeyboardWarriorServer "CAPS LOCK" + the passive keycap air-walk): he walks on
-- glowing keycaps across thin air; a glowing keyboard pops up in front of him, he slams it two-handed and a giant red CAPS LOCK key
-- fires off it, tumbling, trailing little keycaps, and the hit pops "ALT+F4!". So:
--   cold open  a terminal prompt blinks in the dark
--   quote      typed live in a terminal (Code font, green), a block cursor riding the letters; CAPS LOCK clicks on for line 2,
--              which types in capitals and shakes the screen on every word; code rain + scanlines in the margins
--   power      a neon synthwave void. He strides across thin air, a glowing keycap popping in under every step; stops; a holographic
--              keyboard pops up in front of him in an RGB wave; he raises both fists and SLAMS it - the CAPS LOCK key tears off,
--              grows huge and comes tumbling straight at YOU, trailing keycaps
--   transition SYSTEM CRASH: the key hits the lens, the frame glitches into RGB tears, a crash screen ("ALT+F4") flashes up and the
--              picture collapses like an old monitor switching off - a line, a dot, gone
--   black      one held beat
--   reveal     standing on a floating island of RGB keycaps above the neon grid, finger-gun at the camera, keycaps raining past
-- AVATAR: placeholder default R6 (the owner). When his real cutscene model exists, set avatar = "<model name>" (see the server script).
-- Fonts: quote Code, name Arcade (pixel), tags/ability Code, speech RobotoMono.
local function A(id) return "rbxassetid://" .. tostring(id) end
local SIMG = {
	keycap = A(74865138357678), glitch = A(127906293553301), scan = A(74705084386052), emblem = A(133018494040746),
}
local GREEN = Color3.fromRGB(90, 255, 120)
local CYAN = Color3.fromRGB(60, 200, 255)
local MAGENTA = Color3.fromRGB(240, 60, 200)
local RED = Color3.fromRGB(240, 52, 66)
local KEYW = Color3.fromRGB(236, 238, 246)
local DARK = Color3.fromRGB(22, 22, 32)
local function rgb(h) return Color3.fromHSV(h % 1, 0.75, 1) end
local function rainbow(E) return E.cseq({ { 0, rgb(0) }, { 0.25, rgb(0.25) }, { 0.5, rgb(0.5) }, { 0.75, rgb(0.75) }, { 1, rgb(0.95) } }) end

local scene = {
	key = "KeyboardWarrior",
	name = "KEYBOARD WARRIOR",
	speaker = "Keyboard Warrior",
	avatar = "DEFAULT_R6", -- the ONE swappable avatar reference for this scene
	speech = "gg ez. ALT+F4.",
	tagIcon = SIMG.keycap,
	IMG = SIMG,
	-- sound: parked (visuals first). Generic approved cues from Infinity's set only: the slam, the crash, the heartbeat in the black
	CUES = {
		{ key = "slam", id = 87571953204867, at = 10.45, vol = 0.6 },
		{ key = "crash", id = 98479830363714, at = 12.4, vol = 0.7 },
		{ key = "black", id = 86077055114599, at = 14.4, vol = 0.5 },
	},
	T = { quote = 1.0, typeStart = 1.45, cps = 21, commaPause = 0.5, quoteOut = 6.1, power = 6.5, trans = 12.4, black = 14.4, reveal = 15.7 },
	quote = {
		lines = { "Sticks and stones may break bones,", "BUT MY WORDS HIT HARDER." },
		font = Enum.Font.Code, weight = Enum.FontWeight.Bold, size = 40, track = 0.02, mode = "type", cursor = true, cursorColor = GREEN,
		top = Color3.fromRGB(200, 255, 210), bot = GREEN, strokeColor = Color3.fromRGB(0, 60, 20), strokeThick = 1,
		bgTop = Color3.fromRGB(2, 8, 4), bgMid = Color3.fromRGB(4, 16, 8), bgBot = Color3.fromRGB(1, 5, 2),
		emblem = SIMG.emblem, emblemTint = GREEN, emblemTransp = 0.82, emblemScale = 2.0,
	},
	lighting = { Ambient = Color3.fromRGB(100, 88, 130), OutdoorAmbient = Color3.fromRGB(84, 74, 114), Brightness = 1.3, ClockTime = 16.5, ColorShift_Top = Color3.fromRGB(200, 110, 255), FogColor = Color3.fromRGB(16, 8, 30), FogStart = 80, FogEnd = 400 },
	look = { bloomIntensity = 0.7, bloomSize = 22, bloomThreshold = 1.1, contrast = 0.12, saturation = 0.12, tint = Color3.fromRGB(246, 240, 255) },
	ui = {
		accent = GREEN, panel = Color3.fromRGB(6, 14, 10), glow = GREEN, nameStroke = Color3.fromRGB(10, 90, 40), nameTop = Color3.fromRGB(230, 255, 236), nameBot = GREEN,
		bannerFont = Enum.Font.Arcade, bannerSize = 54, titleFont = Enum.Font.Code, tagFont = Enum.Font.Code, descFont = Enum.Font.RobotoMono,
		cdColor = GREEN, plate = Color3.fromRGB(20, 120, 56), plateFont = Enum.Font.Code, speechFont = Enum.Font.RobotoMono, speechSize = 30,
		hint = Color3.fromRGB(200, 255, 214),
	},
	poses = {
		stepA = { ["Right Hip"] = { 0.55, 0, 0 }, ["Left Hip"] = { -0.45, 0, 0 }, ["Right Shoulder"] = { -0.45, 0, 0.05 }, ["Left Shoulder"] = { 0.45, 0, -0.05 },
			Neck = { 0.05, 0, 0 }, RootJoint = { 0.06, 0, 0 } },
		stepB = { ["Right Hip"] = { -0.45, 0, 0 }, ["Left Hip"] = { 0.55, 0, 0 }, ["Right Shoulder"] = { 0.45, 0, 0.05 }, ["Left Shoulder"] = { -0.45, 0, -0.05 },
			Neck = { 0.05, 0, 0 }, RootJoint = { 0.06, 0, 0 } },
		ready = { ["Right Shoulder"] = { 0.9, 0, 0.1 }, ["Left Shoulder"] = { 0.9, 0, -0.1 }, ["Right Hip"] = { -0.1, 0, 0.1 }, ["Left Hip"] = { 0.12, 0, -0.1 },
			Neck = { 0.25, 0, 0 }, RootJoint = { 0.05, 0, 0 } },
		raise2 = { ["Right Shoulder"] = { 2.75, 0, -0.2 }, ["Left Shoulder"] = { 2.75, 0, 0.2 }, ["Right Hip"] = { -0.12, 0, 0.12 }, ["Left Hip"] = { 0.12, 0, -0.12 },
			Neck = { -0.15, 0, 0 }, RootJoint = { -0.12, 0, 0 } },
		slam = { ["Right Shoulder"] = { 1.05, 0, 0.12 }, ["Left Shoulder"] = { 1.05, 0, -0.12 }, ["Right Hip"] = { -0.3, 0, 0.12 }, ["Left Hip"] = { 0.3, 0, -0.12 },
			Neck = { 0.3, 0, 0 }, RootJoint = { 0.3, 0, 0 } },
		hero = { ["Right Shoulder"] = { 1.5, 0.05, 0.12 }, ["Left Shoulder"] = { -0.12, 0, -0.32 }, ["Right Hip"] = { -0.06, 0, 0.14 }, ["Left Hip"] = { 0.08, 0, -0.12 },
			Neck = { 0.04, -0.22, 0 }, RootJoint = { 0, 0.36, 0 } },
	},
}

-- one glowing keycap (body + neon edge + its letter on top)
local function keycap(E, parent, cf, size, color, letter, lit)
	local body = E.part({ Name = "Key", Size = size, Color = DARK, Material = Enum.Material.SmoothPlastic, CFrame = cf }, parent)
	local edge = E.part({ Name = "KeyGlow", Size = Vector3.new(size.X + 0.12, size.Y * 0.35, size.Z + 0.12), Color = color, Material = Enum.Material.Neon,
		CFrame = cf * CFrame.new(0, -size.Y * 0.3, 0), Transparency = 0.15 }, parent)
	local top = E.part({ Name = "KeyTop", Size = Vector3.new(size.X * 0.82, 0.06, size.Z * 0.82), Color = (lit and color) or KEYW, Material = Enum.Material.Neon,
		CFrame = cf * CFrame.new(0, size.Y / 2 + 0.03, 0), Transparency = lit and 0.1 or 0.75 }, parent)
	local lbl = nil
	if letter then
		local sg = E.inst("SurfaceGui", { Face = Enum.NormalId.Top, LightInfluence = 0, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
			CanvasSize = Vector2.new(128, math.floor(128 * size.Z / size.X)), ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, body)
		pcall(function() sg.Brightness = 2 end)
		lbl = E.text(sg, { Text = letter, Font = Enum.Font.Code, TextSize = (#letter > 2) and 30 or 72, TextColor3 = color, Size = UDim2.fromScale(1, 1),
			TextStrokeTransparency = 0.5, TextStrokeColor3 = Color3.new(0, 0, 0) })
	end
	return { body = body, edge = edge, top = top, lbl = lbl, size = size }
end
local function moveKey(k, cf)
	k.body.CFrame = cf
	k.edge.CFrame = cf * CFrame.new(0, -k.size.Y * 0.3, 0)
	k.top.CFrame = cf * CFrame.new(0, k.size.Y / 2 + 0.03, 0)
end
local function tintKey(k, c)
	k.edge.Color = c
	if k.lbl then k.lbl.TextColor3 = c end
end

-- the synthwave void: closed sky, a neon grid far below, a sun, floating code windows
local CODE = {
	"if enemy:talks() then\n  CAPS_LOCK()\nend", "while true do\n  type(\"gg\")\nend", "> ping enemy\n  timed out", "ALT+F4\n  ALT+F4\n  ALT+F4",
	"local rage = 100\nrage += 1\n-- no cap", "> whoami\n  keyboard_warrior",
}
local function world(E, parent, c, seed, windows)
	local rr = Random.new(seed)
	E.skybox(parent, c, 200, Color3.fromRGB(8, 4, 26), Color3.fromRGB(116, 28, 156), E.IMG.skyStars, Color3.fromRGB(200, 210, 255), 0.35, 300)
	local gy = c.Y - 30
	for i = -9, 9 do
		local col = (i % 3 == 0) and MAGENTA or Color3.fromRGB(150, 40, 170)
		E.part({ Name = "GridX", Size = Vector3.new(190, 0.3, 0.3), Color = col, Material = Enum.Material.Neon, CFrame = CFrame.new(c.X, gy, c.Z + i * 10) }, parent)
		E.part({ Name = "GridZ", Size = Vector3.new(0.3, 0.3, 190), Color = col, Material = Enum.Material.Neon, CFrame = CFrame.new(c.X + i * 10, gy, c.Z) }, parent)
	end
	E.part({ Name = "GridFloor", Size = Vector3.new(196, 0.5, 196), Color = Color3.fromRGB(8, 4, 20), Material = Enum.Material.SmoothPlastic, CFrame = CFrame.new(c.X, gy - 0.5, c.Z) }, parent)
	local wins = {}
	for i, w in ipairs(windows) do
		local p = E.part({ Name = "Window", Size = Vector3.new(w.s * 1.6, w.s, 0.2), Color = Color3.fromRGB(10, 40, 26), Material = Enum.Material.Neon, Transparency = 0.55,
			CFrame = CFrame.lookAt(w.p, w.p + (w.face or Vector3.new(0, 0, 1))) }, parent)
		local sg = E.inst("SurfaceGui", { Face = Enum.NormalId.Back, LightInfluence = 0, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, CanvasSize = Vector2.new(320, 200) }, p)
		local sg2 = E.inst("SurfaceGui", { Face = Enum.NormalId.Front, LightInfluence = 0, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, CanvasSize = Vector2.new(320, 200) }, p)
		for _, g in ipairs({ sg, sg2 }) do
			pcall(function() g.Brightness = 1.6 end)
			E.inst("Frame", { Size = UDim2.new(1, 0, 0, 18), BackgroundColor3 = GREEN, BackgroundTransparency = 0.3, BorderSizePixel = 0 }, g)
			E.text(g, { Text = CODE[(i - 1) % #CODE + 1], Font = Enum.Font.Code, TextSize = 26, TextColor3 = GREEN, TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(12, 26), Size = UDim2.new(1, -20, 1, -30) })
		end
		table.insert(wins, { p = p, cf = p.CFrame, ph = rr:NextNumber() * 6 })
	end
	return wins
end

function scene.coldOpen(E)
	local prompt = E.text(E.root, { Name = "Prompt", Text = "C:\\SOP>", Font = Enum.Font.Code, TextSize = math.floor(26 * E.SC), TextColor3 = GREEN,
		TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.new(0, 40 * E.SC, 0.5, -14 * E.SC), Size = UDim2.fromOffset(400 * E.SC, 30 * E.SC),
		TextTransparency = 1, ZIndex = 19 })
	local cur = E.inst("Frame", { Name = "Blink", BackgroundColor3 = GREEN, BorderSizePixel = 0, Size = UDim2.fromOffset(13 * E.SC, 24 * E.SC),
		Position = UDim2.new(0, 40 * E.SC + E.textWidth("C:\\SOP>", math.floor(26 * E.SC), Enum.Font.Code) + 6, 0.5, -12 * E.SC), BackgroundTransparency = 1, ZIndex = 19 }, E.root)
	E.at(0.15, function() prompt.TextTransparency = 0 cur.BackgroundTransparency = 0 end)
	E.at(0.45, function() cur.BackgroundTransparency = 1 end)
	E.at(0.7, function() cur.BackgroundTransparency = 0 end)
	E.at(0.95, function() prompt:Destroy() cur:Destroy() end)
end

function scene.quoteDecor(E, q)
	local vp, SC = E.vp, E.SC
	-- scanlines over the whole card + code rain in the margins
	E.img(q, SIMG.scan, { Name = "Scan", AnchorPoint = Vector2.new(0, 0), Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Tile,
		TileSize = UDim2.fromOffset(128, 128), ImageColor3 = GREEN, ImageTransparency = 0.9, ZIndex = 9 })
	local rain = {}
	local chars = "0101101<>/{}#$%&*+=ABCDEF0110"
	local rr = Random.new(7311)
	local cols = { 0.04, 0.09, 0.15, 0.85, 0.91, 0.96 }
	for i, x in ipairs(cols) do
		local s = ""
		for n = 1, 22 do local k = math.floor(rr:NextNumber() * #chars) + 1 s = s .. string.sub(chars, k, k) .. "\n" end
		local t = E.text(q, { Name = "Rain", Text = s, Font = Enum.Font.Code, TextSize = math.floor(15 * SC), TextColor3 = GREEN, TextTransparency = 1,
			TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = false,
			AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(x, 0, -1, 0), Size = UDim2.new(0, 20 * SC, 2, 0), ZIndex = 3 })
		local g = E.inst("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.6, 0.55), NumberSequenceKeypoint.new(0.95, 0), NumberSequenceKeypoint.new(1, 1) }) }, t)
		table.insert(rain, { t = t, v = 0.12 + rr:NextNumber() * 0.12, y = -rr:NextNumber() })
	end
	-- the CAPS LOCK key in the corner: its light clicks on for line 2
	local capsW = 150 * SC
	local caps = E.img(q, SIMG.keycap, { Name = "CapsKey", Position = UDim2.new(1, -capsW * 0.7, 0, capsW * 0.6), Size = UDim2.fromOffset(capsW, capsW * 0.78),
		ImageColor3 = Color3.fromRGB(90, 96, 110), ImageTransparency = 1, ZIndex = 6 })
	local capsT = E.text(caps, { Text = "CAPS LOCK", Font = Enum.Font.Code, TextSize = math.floor(16 * SC), TextColor3 = Color3.fromRGB(20, 20, 26), TextTransparency = 1,
		Position = UDim2.fromScale(0.5, 0.42), AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.3), ZIndex = 7 })
	local led = E.inst("Frame", { Name = "Led", BackgroundColor3 = Color3.fromRGB(40, 60, 44), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.78, 0.22), Size = UDim2.fromOffset(10 * SC, 10 * SC), BackgroundTransparency = 1, ZIndex = 8 }, caps)
	E.corner(led, 6)
	local ledGlow = E.img(caps, E.IMG.glow, { Position = UDim2.fromScale(0.78, 0.22), Size = UDim2.fromOffset(46 * SC, 46 * SC), ImageColor3 = GREEN, ImageTransparency = 1, ZIndex = 8 })
	E.at(E.T.quote + 0.25, function()
		for _, r in ipairs(rain) do E.tween(r.t, 0.6, { TextTransparency = 0.35 }) end
		E.tween(caps, 0.5, { ImageTransparency = 0.15 }) E.tween(capsT, 0.5, { TextTransparency = 0.1 }) E.tween(led, 0.5, { BackgroundTransparency = 0 })
	end)
	-- line 2 starts: click (key dips) + LED on
	local cps = E.T.cps
	local l1 = #scene.quote.lines[1]
	local tLine2 = E.T.typeStart + l1 / cps + E.T.commaPause - 0.12
	E.at(tLine2, function()
		E.tween(caps, 0.06, { Size = UDim2.fromOffset(capsW * 0.92, capsW * 0.72) })
		task.delay(0.08, function() if caps.Parent then E.tween(caps, 0.12, { Size = UDim2.fromOffset(capsW, capsW * 0.78) }) end end)
		led.BackgroundColor3 = GREEN
		E.tween(ledGlow, 0.1, { ImageTransparency = 0.1 })
		E.setShake(0.25)
	end)
	-- every word of line 2 lands like a key hit
	local w2 = scene.quote.lines[2]
	local pos = 0
	for word in string.gmatch(w2, "%S+") do
		local s = string.find(w2, word, pos + 1, true)
		pos = s + #word
		E.at(tLine2 + 0.12 + (s - 1) / cps, function() E.setShake(0.3) end)
	end
	E.at(tLine2 + 0.12 + #w2 / cps + 0.2, function() E.setShake(0) end)
	E.at(E.T.quoteOut, function()
		for _, r in ipairs(rain) do E.tween(r.t, 0.3, { TextTransparency = 1 }) end
		E.tween(caps, 0.3, { ImageTransparency = 1 }) E.tween(capsT, 0.3, { TextTransparency = 1 }) E.tween(led, 0.3, { BackgroundTransparency = 1 }) E.tween(ledGlow, 0.3, { ImageTransparency = 1 })
	end)
	E.every(function(t, dt)
		if t >= E.T.power then return false end
		for _, r in ipairs(rain) do
			r.y += r.v * (dt or 0.016)
			if r.y > 0 then r.y -= 1 end
			r.t.Position = UDim2.new(r.t.Position.X.Scale, 0, r.y, 0)
		end
		return true
	end)
end

function scene.setup(E)
	local T, C, av = E.T, E.center, E.av
	local part, tween, inst = E.part, E.tween, E.inst
	local set = inst("Folder", { Name = "Power" }, E.world)
	local X = Vector3.new(1, 0, 0)
	local wins = world(E, set, C, 7401, {
		{ p = C + Vector3.new(-20, 8, -46), s = 9 }, { p = C + Vector3.new(14, 14, -52), s = 11 }, { p = C + Vector3.new(36, 4, -38), s = 8 },
		{ p = C + Vector3.new(40, 9, 30), s = 10, face = Vector3.new(-0.6, 0, -1) }, { p = C + Vector3.new(30, -2, -24), s = 6 },
	})
	local sun = part({ Name = "Sun", Shape = Enum.PartType.Ball, Size = Vector3.new(20, 20, 20), Color = Color3.fromRGB(255, 110, 150), Material = Enum.Material.Neon,
		CFrame = CFrame.new(C + Vector3.new(46, -8, -150)) }, set)
	E.billboard(sun, E.IMG.glow, 64, Color3.fromRGB(255, 80, 170), 0.4, 1.1)
	E.lightTo({ Ambient = Color3.fromRGB(96, 84, 126), OutdoorAmbient = Color3.fromRGB(80, 70, 110) })
	local hl = nil
	if av then hl = inst("Highlight", { Name = "KWEdge", FillTransparency = 1, OutlineColor = GREEN, OutlineTransparency = 0.55, DepthMode = Enum.HighlightDepthMode.Occluded, Adornee = av.model }, av.model) end
	-- light on him (works where local lights render; the ambient + outline carry him where they don't)
	local keyL, keyP = E.spot(set, C + Vector3.new(-6, 8, 10), C, Color3.fromRGB(220, 230, 255), 1.6, 40, 50)
	local rimL, rimP = E.spot(set, C + Vector3.new(8, 6, -8), C, MAGENTA, 2.5, 30, 50)

	-- ---------- P1 (6.5-8.4): AIR-WALK on keycaps ----------
	local start, stop = C + Vector3.new(-15, 0, 0), C
	local steps = {}
	local stepLetters = { "G", "G", "E", "Z", "W", "A", "S", "D" }
	local nSteps = 6
	for i = 1, nSteps do
		local tt = T.power + 0.08 + (i - 1) * 0.31
		E.at(tt, function()
			local k = (tt - T.power) / 1.9
			local p = start:Lerp(stop, math.min(1, k + 0.06)) + Vector3.new(0.5, -3.3, ((i % 2 == 0) and 0.45 or -0.45))
			local key = keycap(E, set, CFrame.new(p) * CFrame.new(0, -0.6, 0), Vector3.new(1.7, 0.55, 1.7), rgb(i * 0.13), stepLetters[i], false)
			moveKey(key, CFrame.new(p))
			key.body.Size = Vector3.new(0.4, 0.2, 0.4)
			tween(key.body, 0.12, { Size = key.size }, Enum.EasingStyle.Back)
			key.edge.Transparency = 0
			tween(key.edge, 1.2, { Transparency = 0.5 })
			table.insert(steps, key)
		end)
		E.at(tt, function() E.setPose((i % 2 == 0) and "stepB" or "stepA", 0.22, Enum.EasingStyle.Sine) end)
	end
	E.at(T.power, function()
		if av then av.hrp.CFrame = CFrame.lookAt(start, start + X) end
	end)
	E.every(function(t)
		if t < T.power then return true end
		if t >= 8.4 then return false end
		local k = E.clamp01((t - T.power) / 1.9)
		local p = start:Lerp(stop, k) + Vector3.new(0, math.abs(math.sin(k * math.pi * 6)) * 0.12, 0)
		if av then av.hrp.CFrame = CFrame.lookAt(p, p + X) end
		-- tracking side view: low, a little ahead, the grid and the sun behind
		local cam = p + Vector3.new(2.5 + 2 * k, -0.6, 15 - 3 * k)
		E.setCam(CFrame.lookAt(cam, p + Vector3.new(1.4, -0.6, 0)), 46 - 6 * k)
		for i, s in ipairs(steps) do tintKey(s, rgb(t * 0.5 + i * 0.13)) end
		return true
	end)

	-- ---------- P2 (8.4-10.4): the keyboard pops up; fists up ----------
	local kbCF = CFrame.new(C + Vector3.new(2.6, -1.2, 0)) * CFrame.Angles(0, 0, math.rad(14)) -- in front of him (he faces +X), tilted to him
	local kb = {}
	local base = nil
	local caps = nil
	E.at(8.4, function()
		E.setPose("ready", 0.3)
		if av then av.hrp.CFrame = CFrame.lookAt(stop, stop + X) end
		base = part({ Name = "KeyboardBase", Size = Vector3.new(2.6, 0.25, 0.4), Color = Color3.fromRGB(14, 30, 40), Material = Enum.Material.Neon, Transparency = 0.35, CFrame = kbCF }, set)
		tween(base, 0.18, { Size = Vector3.new(2.6, 0.25, 7.4) }, Enum.EasingStyle.Back)
		local rows = { "QWERTYUIO", "ASDFGHJKL", "ZXCVBNM<>" }
		for r = 1, 3 do
			for c = 1, 9 do
				local isCaps = (r == 2 and c == 1)
				local lx = (r - 2) * 0.72
				local lz = (c - 5) * 0.76 + (isCaps and -0.3 or 0)
				local cf = kbCF * CFrame.new(lx, 0.36, lz)
				local key = keycap(E, set, cf, isCaps and Vector3.new(0.62, 0.32, 1.25) or Vector3.new(0.62, 0.32, 0.62), isCaps and RED or rgb(c * 0.08 + r * 0.1),
					isCaps and "CAPS" or string.sub(rows[r], c, c), isCaps)
				key.cf0 = cf
				key.r, key.c = r, c
				if isCaps then caps = key else table.insert(kb, key) end
				key.body.Transparency = 1 key.top.Transparency = 1 key.edge.Transparency = 1
				task.delay(0.05 + c * 0.025 + r * 0.03, function()
					if key.body.Parent then key.body.Transparency = 0 key.top.Transparency = isCaps and 0.1 or 0.75 key.edge.Transparency = 0.15 end
				end)
			end
		end
	end)
	E.every(function(t)
		if t < 8.4 then return true end
		if t >= T.trans then return false end
		if t < 10.45 then
			local k = E.clamp01((t - 8.4) / 2.05)
			local cam = stop + Vector3.new(9.5 - 2 * k, 1.6 - 0.8 * k, 6.5 - 1.5 * k)
			E.setCam(CFrame.lookAt(cam, stop + Vector3.new(1.6, 0.2 + 0.3 * k, 0.2)), 44 - 4 * k)
		end
		for _, key in ipairs(kb) do tintKey(key, rgb(t * 0.6 + key.c * 0.08 + key.r * 0.1)) end
		return true
	end)
	E.at(9.45, function() E.setPose("raise2", 0.45, Enum.EasingStyle.Back) tween(keyL, 0.4, { Brightness = 2.4 }) end)

	-- ---------- P3 (10.45-12.4): SLAM - the CAPS LOCK key tears off and comes for YOU ----------
	local camFar = stop + Vector3.new(26, 1.6, -2)
	local fly = nil
	E.at(10.45, function()
		E.setPose("slam", 0.09, Enum.EasingStyle.Quart)
		E.flash(Color3.fromRGB(200, 255, 220), 0.017, 0.12, 0.45)
		E.setShake(0.8)
		for _, key in ipairs(kb) do
			local d = 0.12 + 0.03 * math.abs(key.c - 5)
			moveKey(key, key.cf0 * CFrame.new(0, -0.18, 0))
			task.delay(d, function() if key.body.Parent then moveKey(key, key.cf0 * CFrame.new(0, 0.12, 0)) end end)
			task.delay(d + 0.12, function() if key.body.Parent then moveKey(key, key.cf0) end end)
		end
		if base then
			local burst = E.emitter(base, { Texture = SIMG.keycap, Shape = Enum.ParticleEmitterShape.Box, Lifetime = NumberRange.new(0.8, 1.4), Speed = NumberRange.new(8, 16),
				SpreadAngle = Vector2.new(60, 60), Acceleration = Vector3.new(0, -14, 0), Size = E.nsk({ { 0, 0.5 }, { 1, 0.4 } }), Transparency = E.nsk({ { 0, 0 }, { 0.8, 0.2 }, { 1, 1 } }),
				Color = rainbow(E), LightEmission = 0.6, RotSpeed = NumberRange.new(-300, 300), Rotation = NumberRange.new(0, 360), EmissionDirection = Enum.NormalId.Top })
			pcall(function() burst:Emit(math.floor(26 * E.QUAL)) end)
		end
		tween(keyL, 0.1, { Brightness = 3.5 })
	end)
	-- the cut to the "it's coming at you" angle
	E.at(10.75, function()
		E.setShake(0.15)
		if caps then
			fly = { p0 = caps.body.CFrame.Position, t0 = 10.8 }
			local trail = E.emitter(caps.body, { Texture = SIMG.keycap, Shape = Enum.ParticleEmitterShape.Box, Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(1, 3),
				SpreadAngle = Vector2.new(180, 180), Size = E.nsk({ { 0, 0.55 }, { 1, 0.25 } }), Transparency = E.nsk({ { 0, 0 }, { 0.7, 0.3 }, { 1, 1 } }),
				Color = rainbow(E), LightEmission = 0.5, RotSpeed = NumberRange.new(-200, 200), Rotation = NumberRange.new(0, 360), Rate = 34 * E.QUAL })
			fly.trail = trail
			E.billboard(caps.top, E.IMG.glow, 5, RED, 0.35, 1.5)
		end
	end)
	E.every(function(t)
		if t < 10.75 then return true end
		if t >= T.trans then return false end
		-- camera out in front of him, looking back down the line of fire; small push
		local k = E.clamp01((t - 10.75) / 1.65)
		local cam = camFar + Vector3.new(-1.5 * k, 0, 0)
		E.setCam(CFrame.lookAt(cam, stop + Vector3.new(1, 0.6, 0)), 50 - 4 * k)
		if fly and caps then
			local u = E.clamp01((t - fly.t0) / 1.6)
			local e = u * u * (1.2 - 0.2 * u)
			local p = fly.p0 + Vector3.new(0, 1.6, 0) * math.sin(math.min(1, u * 2) * math.pi * 0.5) * (1 - u) + (cam - fly.p0) * e * 0.985
			local sz = 1 + 3.2 * E.clamp01(u * 1.8)
			local ksz = Vector3.new(0.62 * sz, 0.32 * sz, 1.25 * sz)
			caps.size = ksz
			caps.body.Size = ksz
			caps.edge.Size = Vector3.new(ksz.X + 0.12, ksz.Y * 0.35, ksz.Z + 0.12)
			caps.top.Size = Vector3.new(ksz.X * 0.82, 0.06, ksz.Z * 0.82)
			local cf = CFrame.lookAt(p, cam) * CFrame.Angles(-math.pi / 2, 0, 0) * CFrame.Angles(math.sin(t * 9) * 0.35, t * 5, math.cos(t * 7) * 0.3)
			moveKey(caps, cf)
		end
		return true
	end)
	-- the windows drift
	E.every(function(t)
		if t >= T.trans then return false end
		for _, w in ipairs(wins) do w.p.CFrame = w.cf * CFrame.new(0, math.sin(t * 0.8 + w.ph) * 0.6, 0) end
		return true
	end)
	-- ---------- TRANSITION 12.4-14.4: SYSTEM CRASH (the engine leaves the transition to the scene) ----------
	scene.transition(E, E.overlay("KWCrash", 15))
end

-- SYSTEM CRASH: the key hits the lens -> RGB glitch tears -> crash screen -> the picture collapses like an old monitor switching off
function scene.transition(E, ov)
	local T, vp, SC = E.T, E.vp, E.SC
	local t0 = T.trans
	local face = E.inst("Frame", { Name = "KeyFace", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.5, 1.5),
		BackgroundColor3 = Color3.fromRGB(226, 40, 54), BorderSizePixel = 0, Visible = false, ZIndex = 14 }, ov)
	E.corner(face, math.floor(60 * SC))
	E.stroke(face, Color3.fromRGB(120, 10, 20), 14 * SC, 0)
	local faceTop = E.inst("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.47), Size = UDim2.fromScale(0.82, 0.8),
		BackgroundColor3 = Color3.fromRGB(250, 70, 82), BorderSizePixel = 0, ZIndex = 14 }, face)
	E.corner(faceTop, math.floor(40 * SC))
	local capsTxt = E.text(faceTop, { Text = "CAPS LOCK", Font = Enum.Font.Arcade, TextSize = math.floor(84 * SC), TextColor3 = Color3.fromRGB(255, 246, 246),
		Size = UDim2.fromScale(1, 0.4), Position = UDim2.fromScale(0.5, 0.56), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 15 })
	local led = E.inst("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.82, 0.2), Size = UDim2.fromOffset(34 * SC, 34 * SC), BackgroundColor3 = GREEN, BorderSizePixel = 0, ZIndex = 15 }, faceTop)
	E.corner(led, math.floor(17 * SC))
	-- RGB tears (glitch bars in three channels) + chunky offset slices
	local tears = {}
	local tints = { Color3.fromRGB(255, 40, 60), Color3.fromRGB(40, 255, 120), Color3.fromRGB(60, 140, 255) }
	for i = 1, 3 do
		local g = E.img(ov, SIMG.glitch, { Name = "Tear", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.3, 1.3),
			ImageColor3 = tints[i], ImageTransparency = 1, ZIndex = 16 })
		table.insert(tears, g)
	end
	local slices = {}
	for i = 1, 7 do
		local s = E.inst("Frame", { Name = "Slice", Position = UDim2.fromScale(0, (i - 1) / 7 + 0.02), Size = UDim2.new(1, 0, 0, math.floor(vp.Y * E.rnd(0.02, 0.07))),
			BackgroundColor3 = tints[(i % 3) + 1], BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 17 }, ov)
		table.insert(slices, s)
	end
	-- crash screen
	local crash = E.inst("Frame", { Name = "Crash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(14, 46, 150), BorderSizePixel = 0, Visible = false, ZIndex = 18 }, ov)
	local sad = E.text(crash, { Text = ":(", Font = Enum.Font.Code, TextSize = math.floor(120 * SC), TextColor3 = Color3.fromRGB(240, 244, 255), TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.new(0.12, 0, 0.16, 0), Size = UDim2.new(0.5, 0, 0.22, 0), ZIndex = 19 })
	local msg = E.text(crash, { Text = "Your opponent ran into a problem\nand has been disconnected.", Font = Enum.Font.Code, TextSize = math.floor(30 * SC),
		TextColor3 = Color3.fromRGB(230, 236, 255), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
		Position = UDim2.new(0.12, 0, 0.42, 0), Size = UDim2.new(0.8, 0, 0.2, 0), ZIndex = 19 })
	local pct = E.text(crash, { Text = "0% complete", Font = Enum.Font.Code, TextSize = math.floor(26 * SC), TextColor3 = Color3.fromRGB(200, 214, 255), TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.new(0.12, 0, 0.62, 0), Size = UDim2.new(0.5, 0, 0.06, 0), ZIndex = 19 })
	local alt = E.text(crash, { Text = "ALT+F4", Font = Enum.Font.Arcade, TextSize = math.floor(110 * SC), TextColor3 = Color3.fromRGB(255, 255, 255),
		Position = UDim2.new(0.5, 0, 0.82, 0), AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(1, 0, 0.25, 0), TextTransparency = 1, ZIndex = 20 })
	E.tstroke(alt, RED, 4, 1)
	-- the CRT switch-off: a line, then a dot
	local line = E.inst("Frame", { Name = "CrtLine", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0, 0),
		BackgroundColor3 = Color3.fromRGB(230, 255, 240), BorderSizePixel = 0, Visible = false, ZIndex = 22 }, ov)
	local dotGlow = E.img(ov, E.IMG.glow, { Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(60 * SC, 60 * SC), ImageColor3 = GREEN, ImageTransparency = 1, ZIndex = 23 })

	E.at(t0, function()
		face.Visible = true
		face.Size = UDim2.fromScale(2.4, 2.4)
		E.tween(face, 0.12, { Size = UDim2.fromScale(1.12, 1.12) }, Enum.EasingStyle.Quart)
		E.flash(Color3.fromRGB(255, 220, 224), 0.017, 0.1, 0.7)
		E.setShake(1)
	end)
	E.at(t0 + 0.35, function()
		E.setShake(0.5)
		for i, g in ipairs(tears) do
			g.ImageTransparency = 0.15
			g.Position = UDim2.new(0.5, (i - 2) * 26 * SC, 0.5, 0)
		end
	end)
	E.every(function(t)
		if t < t0 + 0.35 then return true end
		if t >= t0 + 1.25 then
			for _, g in ipairs(tears) do g.ImageTransparency = 1 end
			for _, s in ipairs(slices) do s.BackgroundTransparency = 1 end
			return false
		end
		-- jitter: tears + slices jump every frame; the key face splits by channel
		for i, g in ipairs(tears) do
			g.Position = UDim2.new(0.5, (i - 2) * E.rnd(10, 46) * SC, 0.5, E.rnd(-30, 30) * SC)
			g.Rotation = (math.random() < 0.15) and 180 or 0
		end
		for _, s in ipairs(slices) do
			s.BackgroundTransparency = (math.random() < 0.5) and E.rnd(0.2, 0.6) or 1
			s.Position = UDim2.new(E.rnd(-0.1, 0.1), 0, s.Position.Y.Scale, 0)
		end
		face.Position = UDim2.new(0.5, E.rnd(-18, 18) * SC, 0.5, E.rnd(-10, 10) * SC)
		return true
	end)
	E.at(t0 + 0.72, function()
		face.Visible = false
		crash.Visible = true
		E.setShake(0.2)
	end)
	E.every(function(t)
		if t < t0 + 0.72 then return true end
		if t >= t0 + 1.4 then pct.Text = "100% complete" return false end
		pct.Text = tostring(math.floor(E.clamp01((t - t0 - 0.72) / 0.6) * 100)) .. "% complete"
		return true
	end)
	E.at(t0 + 1.0, function()
		alt.TextTransparency = 0
		alt.Size = UDim2.new(1.6, 0, 0.4, 0)
		E.tween(alt, 0.1, { Size = UDim2.new(1, 0, 0.25, 0) }, Enum.EasingStyle.Quart)
		E.tween(alt:FindFirstChildOfClass("UIStroke"), 0.1, { Transparency = 0 })
		E.setShake(0.7)
	end)
	-- switch-off: everything squeezes into a bright line (thin - never a white-out), the line into a dot, the dot dies
	E.at(t0 + 1.45, function()
		E.setShake(0)
		crash.Visible = false
		E.black(0, 0)
		line.Visible = true
		line.Size = UDim2.new(1, 0, 0, math.floor(vp.Y * 0.5))
		line.BackgroundColor3 = Color3.fromRGB(28, 70, 170)
		E.tween(line, 0.12, { Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = Color3.fromRGB(230, 255, 240) }, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
	end)
	E.at(t0 + 1.62, function()
		E.tween(line, 0.16, { Size = UDim2.new(0, 6, 0, 3) }, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
		dotGlow.ImageTransparency = 0.2
	end)
	E.at(t0 + 1.8, function()
		E.tween(line, 0.18, { BackgroundTransparency = 1 })
		E.tween(dotGlow, 0.18, { ImageTransparency = 1, Size = UDim2.fromOffset(8, 8) })
	end)
	E.at(T.black, function() ov.Visible = false end)
end

-- the reveal: a floating island of RGB keycaps above the neon grid, finger-gun at the camera, keycaps raining past
function scene.reveal(E)
	local C, part, inst = E.center, E.part, E.inst
	local old = E.world:FindFirstChild("Power")
	if old then old:Destroy() end
	if E.av then
		for _, d in ipairs(E.av.model:GetDescendants()) do if d:IsA("Highlight") then d:Destroy() end end
	end
	local set = inst("Folder", { Name = "Reveal" }, E.world)
	local rv = {}
	local phi0 = math.rad(8)
	local camDir = Vector3.new(math.sin(phi0), 0, -math.cos(phi0))
	local away = -camDir
	local left = Vector3.new(0, 1, 0):Cross(camDir).Unit
	local top = C + Vector3.new(0, -3, 0)
	rv.wins = world(E, set, C, 7402, {
		{ p = C + away * 34 + left * 16 + Vector3.new(0, 8, 0), s = 9, face = camDir }, { p = C + away * 46 - left * 22 + Vector3.new(0, 12, 0), s = 11, face = camDir },
		{ p = C + away * 26 - left * 30 + Vector3.new(0, -1, 0), s = 7, face = camDir }, { p = C + away * 40 + left * 38 + Vector3.new(0, 2, 0), s = 8, face = camDir },
	})
	local sun = part({ Name = "Sun", Shape = Enum.PartType.Ball, Size = Vector3.new(18, 18, 18), Color = Color3.fromRGB(255, 110, 150), Material = Enum.Material.Neon,
		CFrame = CFrame.new(C + away * 150 + left * 44 + Vector3.new(0, -6, 0)) }, set)
	local _, sglow = E.billboard(sun, E.IMG.glow, 60, Color3.fromRGB(255, 80, 170), 1, 1.1)
	-- the island: 3x3 big keycaps under his feet
	rv.island = {}
	local letters = { "W", "A", "S", "D", "G", "G", "E", "Z", "!" }
	local n = 0
	for a = -1, 1 do
		for b = -1, 1 do
			n += 1
			local pos = top + left * (a * 2.35) + away * (b * 2.35) + Vector3.new(0, -0.45 - ((a == 0 and b == 0) and 0 or 0.15), 0)
			local k = keycap(E, set, CFrame.lookAt(pos, pos + camDir), Vector3.new(2.2, 0.8, 2.2), rgb(n * 0.11), letters[n], false)
			k.a, k.b, k.cf0, k.n = a, b, CFrame.lookAt(pos, pos + camDir), n
			table.insert(rv.island, k)
		end
	end
	local rain = part({ Name = "KeyRain", Size = Vector3.new(30, 1, 14), Transparency = 1, CFrame = CFrame.new(C + away * 8 + Vector3.new(0, 14, 0)) }, set)
	rv.rain = E.emitter(rain, { Texture = SIMG.keycap, Shape = Enum.ParticleEmitterShape.Box, EmissionDirection = Enum.NormalId.Bottom, Lifetime = NumberRange.new(4.5, 6),
		Speed = NumberRange.new(3, 4.5), Size = E.nsk({ { 0, 0.55 }, { 1, 0.55 } }), Transparency = E.nsk({ { 0, 1 }, { 0.1, 0.1 }, { 0.85, 0.2 }, { 1, 1 } }),
		Color = rainbow(E), LightEmission = 0.5, RotSpeed = NumberRange.new(-90, 90), Rotation = NumberRange.new(0, 360) })
	local feet = part({ Name = "Feet", Size = Vector3.new(6, 0.5, 6), Transparency = 1, CFrame = CFrame.new(top + Vector3.new(0, 0.2, 0)) }, set)
	rv.bits = E.emitter(feet, { Texture = E.IMG.glow, Shape = Enum.ParticleEmitterShape.Box, Lifetime = NumberRange.new(2, 3.5), Speed = NumberRange.new(0.8, 1.8),
		EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(25, 25), Size = E.nsk({ { 0, 0.2 }, { 1, 0.05 } }),
		Transparency = E.nsk({ { 0, 1 }, { 0.15, 0.1 }, { 1, 1 } }), Color = E.cs(GREEN, CYAN) })
	local chest = C + Vector3.new(0, 0.6, 0)
	rv.key = E.spot(set, chest + camDir * 7 + left * 3 + Vector3.new(0, 4, 0), chest, Color3.fromRGB(230, 236, 255), 0, 18, 45)
	rv.fill = E.spot(set, chest + camDir * 6 - left * 4 + Vector3.new(0, 0.5, 0), chest, Color3.fromRGB(110, 180, 255), 0, 16, 50)
	rv.rim = E.spot(set, chest + away * 4.5 + Vector3.new(0.5, 3, 0), chest, MAGENTA, 0, 12, 50)
	rv.rim2 = E.spot(set, chest + away * 3.5 - left * 3 + Vector3.new(0, 1, 0), chest, GREEN, 0, 10, 40)
	rv.avatarCF = CFrame.lookAt(C, C + camDir)
	rv.pose = "hero"
	function rv.camAt(t)
		local k = math.max(0, t - E.T.reveal)
		local d = math.max(8.8, 11.8 + 4.4 * math.exp(-k / 9) - 0.035 * k)
		local phi = phi0 - math.rad(7) * (1 - math.exp(-k / 14)) - math.rad(0.05) * k
		local dir = Vector3.new(math.sin(phi), 0, -math.cos(phi))
		local tgt0 = C + Vector3.new(0, -0.7, 0)
		local pos = tgt0 + dir * d + Vector3.new(0, -0.9 + 0.1 * math.sin(k * 0.35), 0)
		local base = CFrame.lookAt(pos, tgt0)
		local tgt = tgt0 + base.RightVector * (1.7 * d / 11.8)
		return CFrame.lookAt(pos, tgt), 38 + 5.5 * math.exp(-k / 10) - 0.03 * math.min(k, 40)
	end
	function rv.start(E2)
		E.lightTo({ Ambient = Color3.fromRGB(104, 96, 132), OutdoorAmbient = Color3.fromRGB(90, 82, 118) }, 1.5)
		E.tween(rv.key, 2.0, { Brightness = 2.3 })
		E.tween(rv.fill, 2.0, { Brightness = 0.8 })
		E.tween(rv.rim, 1.6, { Brightness = 3 })
		E.tween(rv.rim2, 1.8, { Brightness = 1.6 })
		E.tween(sglow, 2.4, { ImageTransparency = 0.35 })
		rv.rain.Rate = 3 * E.QUAL
		rv.bits.Rate = 8 * E.QUAL
		pcall(function() rv.rain:Emit(math.floor(10 * E.QUAL)) end)
	end
	function rv.update(t, k)
		if E.av then E.av.hrp.CFrame = rv.avatarCF * CFrame.new(0, math.sin(k * 1.4) * 0.03, 0) end
		for _, key in ipairs(rv.island) do
			tintKey(key, rgb(t * 0.35 + (key.a + key.b) * 0.07))
			if key.a ~= 0 or key.b ~= 0 then moveKey(key, key.cf0 * CFrame.new(0, math.sin(t * 1.6 + key.n) * 0.06, 0)) end
		end
		for _, w in ipairs(rv.wins) do w.p.CFrame = w.cf * CFrame.new(0, math.sin(t * 0.8 + w.ph) * 0.5, 0) end
	end
	return rv
end

return scene
