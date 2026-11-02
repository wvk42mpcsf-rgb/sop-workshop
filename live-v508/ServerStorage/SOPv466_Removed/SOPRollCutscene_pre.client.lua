-- SOPRollCutscene (Tab, Oct 23 2026, SOP Test v465): the blessing DRAW CUTSCENE, client half. RIGHT NOW ONLY INFINITY.
-- The owner 5:45-5:54 PM: Cookie Run Kingdom draw + Sols RNG energy:
--   1. BLACK FLASH  2. quote card "Throughout the Galaxies and Universe, I alone am the Infinite one" (galaxy card, faint galactic
--   infinity emblem behind, typed in)  3. 3D scene in a galaxy: the real Infinity avatar (as-is) charges up, camera orbits, infinity
--   rings + comets + energy swirl + glowing core, then a galactic EXPLOSION (manga impact frames, starburst, shock rings, asteroid
--   chunks, the galaxy blows away) and ONE ROCK HITS THE CAMERA (crack + shake)  4. a beat of black  5. REVEAL: Infinity on a
--   decorated cosmic set + name banner, rarity tag, NEW stamp (first time only), ability name + description, speech box.
-- Skip button (top-right) jumps to the reveal; on the reveal a tap/click anywhere closes it (it auto-closes after ~12 s).
-- Everything is LOCAL to this player's screen and cleans itself up; it aborts at once if a round starts or the player dies.
-- It never touches the roll: RollView is not edited; the roll window is closed through its own close hook (DP_Close) while the
-- cutscene plays and re-opened after (roll cutscenes only). Other HUD is hidden through the shared PanelHud (ref-counted).
-- Colours sampled from the Infinity avatar itself (real client v464): neon pink 239,64,242 (neon part colour 170,85,255),
-- white plates 223,227,236, indigo body 17,12,103 (6,2,94 / 52,39,169), core lavender 236,214,255. The rarity tag uses the
-- game's own rarity colour (BlessingCatalog). Art: files/game/cutscene/w/img (Tab-made PNGs, uploaded as Images, Approved).
-- To add another blessing later: add it to the server TRIGGERS and give it an entry in SCENES below.
-- ROLLBACK: disable this LocalScript (and ServerScriptService.SOPRollCutsceneServer).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local ContentProvider = game:GetService("ContentProvider")

local player = Players.LocalPlayer
local pgui = player:WaitForChild("PlayerGui")

local function A(id) return "rbxassetid://" .. tostring(id) end
local IMG = {
	sky_px = A(92282002931295), sky_nx = A(119204332529736), sky_pz = A(74275420793142), sky_nz = A(137658809944927),
	sky_py = A(73661048428854), sky_ny = A(114321616409714), void = A(101583478619998),
	quote_bg = A(94570845769787), emblem = A(97869189715017), glyph = A(137335136377354), glow = A(119636622719554),
	sparkle = A(105537376945109), ring = A(78992737277146), starburst = A(105352719408653), speedlines = A(129836164370282),
	crack = A(121466795283446), wisp_pink = A(116720462642790), wisp_ind = A(96026097538024),
}
local SND = {
	hum = A(118305543508361), whoosh = A(139513537951840), boom = A(78001878819830), chord = A(9116422213), chord2 = A(9116418035),
	warp = A(9125648137), shatter = A(9119072674), charge = A(9125980435), rumble = A(9118749929), gong = A(9114631615),
	stinger = A(9125641284), chime = A(9116395089), impact = A(9113524237), swoosh = A(9116412767),
	music = A(128109384144180), -- "INFINITE SPACE | Epic Cinematic Space Music" (Roblox creator store, free)
}
local ANIM = { -- Infinity's own animations (his kit Animate uses these)
	conjure = A(134241357210847), stance = A(118083339176491), merge = A(117008588102295), release = A(94048390016101),
}

-- palette (from the avatar)
local PINK = Color3.fromRGB(239, 64, 242)
local NEON = Color3.fromRGB(170, 85, 255) -- the avatar's neon part colour (renders as the pink above)
local LAV = Color3.fromRGB(236, 214, 255)
local WHITE = Color3.fromRGB(223, 227, 236)
local PURE = Color3.fromRGB(255, 255, 255)
local IND = Color3.fromRGB(17, 12, 103)
local INDD = Color3.fromRGB(6, 2, 94)
local INDL = Color3.fromRGB(52, 39, 169)
local SPACE = Color3.fromRGB(5, 3, 32)
local BLACK = Color3.new(0, 0, 0)

-- per-blessing scene data (only Infinity has a scene right now)
local SCENES = {
	Infinity = {
		quote = "Throughout the Galaxies and Universe, I alone am the Infinite one",
		speech = "The Universe is Infinite.", -- The owner 5:54 PM
		rig = "Infinity",
	},
}

-- timeline (seconds from the start)
local T = {
	quoteIn = 0.55, typeStart = 1.0, quoteOut = 4.75, scene = 5.2, peak = 8.7, boom = 9.35, rockGo = 9.8, rockHit = 10.85,
	black = 11.15, reveal = 12.15, tapOk = 13.0, autoClose = 24.5, hardMax = 45,
}

local STAGE = Vector3.new(7600, 3200, 7600) -- far from the map; everything here is local to this client
local HS = 320 -- half size of the galaxy box

local busy = false
local pending = nil
local S = nil -- the running cutscene's state

-- ================= small helpers =================
local function inst(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function tween(o, t, props, style, dir)
	if not o then return nil end
	local ok, tw = pcall(function()
		return TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	end)
	if ok and tw then tw:Play() return tw end
	return nil
end
local function lerp(a, b, x) return a + (b - a) * x end
local function clamp01(x) return math.clamp(x, 0, 1) end
local function smooth(x) x = clamp01(x) return x * x * (3 - 2 * x) end
local function easeOut(x) x = clamp01(x) return 1 - (1 - x) ^ 3 end
local function easeIn(x) x = clamp01(x) return x ^ 3 end
local function nsk(list) local k = {} for _, v in ipairs(list) do table.insert(k, NumberSequenceKeypoint.new(v[1], v[2], v[3] or 0)) end return NumberSequence.new(k) end
local function cs(a, b) return ColorSequence.new(a, b or a) end
local function rnd(a, b) return a + math.random() * (b - a) end

local function part(props, parent)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props or {}) do p[k] = v end
	p.Parent = parent
	return p
end

-- ================= the persistent screen gui =================
local gui = inst("ScreenGui", { Name = "SOPRollCutscene", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 2000,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = false })
pcall(function() gui.ScreenInsets = Enum.ScreenInsets.None end)
gui:SetAttribute("PanelHudKeep", true)
gui.Parent = pgui

local hud = nil
task.spawn(function()
	local okPH, PanelHud = pcall(function() return require(RS:WaitForChild("PanelHud", 10)) end)
	if okPH and type(PanelHud) == "table" and PanelHud.new then
		local ok, h = pcall(function() return PanelHud.new(gui) end)
		if ok then hud = h end
	end
end)

local function viewport()
	local cam = workspace.CurrentCamera
	return cam and cam.ViewportSize or Vector2.new(1280, 720)
end

-- ================= sounds =================
local function sound(id, vol, speed, looped)
	local st = S
	if not st or not st.soundFolder then return nil end
	local s = inst("Sound", { SoundId = id, Volume = vol or 0.6, PlaybackSpeed = speed or 1, Looped = looped == true })
	if st.sfxGroup then pcall(function() s.SoundGroup = st.sfxGroup end) end
	s.Parent = st.soundFolder
	s:Play()
	if not looped then
		task.delay(14, function() if s and s.Parent then s:Destroy() end end)
	end
	return s
end

-- ================= cleanup / restore =================
local function restoreWorld(st)
	if st.restored then return end
	st.restored = true
	pcall(function() RunService:UnbindFromRenderStep("SOPRollCutscene") end)
	for _, c in ipairs(st.conns) do pcall(function() c:Disconnect() end) end
	st.conns = {}
	for _, o in ipairs(st.trash) do pcall(function() o:Destroy() end) end
	st.trash = {}
	pcall(function() if st.world then st.world:Destroy() end end)
	pcall(function() if st.soundFolder then st.soundFolder:Destroy() end end)
	st.soundFolder = nil
	-- lighting (only values that are still ours go back)
	if st.light then
		for k, v in pairs(st.light) do pcall(function() if Lighting[k] == st.lightSet[k] then Lighting[k] = v end end) end
		st.light = nil
	end
	if st.sunRays then pcall(function() st.sunRays.Enabled = st.sunRaysWas end) st.sunRays = nil end
	-- music ducking
	for _, d in ipairs(st.ducked or {}) do pcall(function() if math.abs(d.g.Volume - d.set) < 1e-3 then d.g.Volume = d.was end end) end
	st.ducked = {}
	-- camera
	local cam = workspace.CurrentCamera
	if st.cam and cam then
		pcall(function()
			cam.FieldOfView = st.cam.fov
			cam.CameraType = (st.cam.ctype == Enum.CameraType.Scriptable) and Enum.CameraType.Custom or st.cam.ctype
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			cam.CameraSubject = hum or st.cam.subject
			cam.CFrame = st.cam.cf
		end)
		st.cam = nil
	end
	if st.touchWas ~= nil then pcall(function() GuiService.TouchControlsEnabled = st.touchWas end) st.touchWas = nil end
end

local function finish(st, reopen)
	if st.done then return end
	st.done = true
	restoreWorld(st)
	if reopen and st.rollGui and st.rollGui.Parent and not player:GetAttribute("InRound") then
		pcall(function() st.rollGui.Enabled = true end)
	end
	if hud and st.hudHidden then pcall(function() hud:show() end) end
	pcall(function() if st.root then st.root:Destroy() end end)
	gui.Enabled = false
	if S == st then S = nil end
	busy = false
	if pending then
		local p = pending
		pending = nil
		task.delay(0.6, function() if not busy and p then p() end end)
	end
end

local function abort(st)
	if not st or st.done then return end
	finish(st, false)
end

-- ================= stage building =================
local function buildGalaxyBox(st)
	-- 6 inward-facing walls, each with its face of the galaxy (the faces were made so the edges meet)
	local faces = {
		{ dir = Vector3.new(1, 0, 0), face = Enum.NormalId.Left, img = IMG.sky_px },
		{ dir = Vector3.new(-1, 0, 0), face = Enum.NormalId.Right, img = IMG.sky_nx },
		{ dir = Vector3.new(0, 0, 1), face = Enum.NormalId.Front, img = IMG.sky_pz },
		{ dir = Vector3.new(0, 0, -1), face = Enum.NormalId.Back, img = IMG.sky_nz },
		{ dir = Vector3.new(0, 1, 0), face = Enum.NormalId.Bottom, img = IMG.sky_py },
		{ dir = Vector3.new(0, -1, 0), face = Enum.NormalId.Top, img = IMG.sky_ny },
	}
	st.nebula = {}
	local box = inst("Folder", { Name = "Galaxy" }, st.world)
	for _, f in ipairs(faces) do
		local big = HS * 2 + 6
		local size
		if f.dir.X ~= 0 then size = Vector3.new(1, big, big) elseif f.dir.Y ~= 0 then size = Vector3.new(big, 1, big) else size = Vector3.new(big, big, 1) end
		local w = part({ Name = "Sky", Size = size, CFrame = CFrame.new(STAGE + f.dir * HS), Transparency = 1 }, box)
		local sg = inst("SurfaceGui", { Face = f.face, LightInfluence = 0, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
			CanvasSize = Vector2.new(1024, 1024), ClipsDescendants = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, w)
		pcall(function() sg.Brightness = 1.15 end)
		inst("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLACK, BorderSizePixel = 0 }, sg)
		inst("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = IMG.void, ZIndex = 2 }, sg)
		local neb = inst("ImageLabel", { Name = "Nebula", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = f.img, ZIndex = 3 }, sg)
		table.insert(st.nebula, neb)
	end
end

local function lemniscate(t, a)
	local s, c = math.sin(t), math.cos(t)
	local den = 1 + s * s
	return a * c / den, a * s * c / den
end

-- a neon infinity symbol made of short segments (local, in the XY plane, centred on 0)
local function buildInfinity(parent, a, thick, n, color)
	local pts = {}
	for i = 1, n do
		local x, y = lemniscate((i - 1) / n * math.pi * 2, a)
		pts[i] = Vector3.new(x, y, 0)
	end
	local segs = {}
	for i = 1, n do
		local p0, p1 = pts[i], pts[i % n + 1]
		local len = (p1 - p0).Magnitude
		local p = part({ Name = "Inf", Size = Vector3.new(thick, thick, len + thick * 0.95), Material = Enum.Material.Neon, Color = color or NEON }, parent)
		-- the curve lies in XY, so Z is a safe 'up' (never parallel to the tangent, so the line never pinches)
		table.insert(segs, { p = p, cf = CFrame.lookAt((p0 + p1) / 2, p1, Vector3.zAxis), pos = (p0 + p1) / 2 })
	end
	return segs
end
local function placeInfinity(segs, cf, scale, transp)
	local parts, cfs = {}, {}
	for _, s in ipairs(segs) do
		local l = s.cf
		if scale and scale ~= 1 then l = l - s.pos + s.pos * scale end
		table.insert(parts, s.p)
		table.insert(cfs, cf * l)
		if transp then s.p.Transparency = transp end
	end
	local ok = pcall(function() workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged) end)
	if not ok then for i, p in ipairs(parts) do p.CFrame = cfs[i] end end
end

local function billboard(parent, img, size, color, transp, bright)
	local bb = inst("BillboardGui", { Size = UDim2.fromScale(size, size), LightInfluence = 0, AlwaysOnTop = false, MaxDistance = 3000,
		ResetOnSpawn = false }, parent)
	pcall(function() bb.Brightness = bright or 2 end)
	local im = inst("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = img, ImageColor3 = color or PURE,
		ImageTransparency = transp or 0 }, bb)
	return bb, im
end

local function anchorPart(parent, pos, name)
	return part({ Name = name or "Anchor", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.new(pos) }, parent)
end

local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.Texture = IMG.sparkle
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Rate = 0
	for k, v in pairs(props) do
		local ok = pcall(function() e[k] = v end)
		if not ok then warn("[SOPRollCutscene] emitter prop " .. tostring(k)) end
	end
	e.Parent = parent
	return e
end

-- the real avatar (as-is), posed locally
local function buildAvatar(st, sceneDef)
	local folder = RS:FindFirstChild("SOPCutsceneRigs") or RS:WaitForChild("SOPCutsceneRigs", 3)
	local src = folder and (folder:FindFirstChild(sceneDef.rig) or folder:WaitForChild(sceneDef.rig, 2))
	if not src then return nil end
	local m = src:Clone()
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("LuaSourceContainer") then d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.Massless = true
		end
	end
	local hrp = m:FindFirstChild("HumanoidRootPart")
	local hum = m:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum then m:Destroy() return nil end
	hrp.Anchored = true
	m.PrimaryPart = hrp
	pcall(function()
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		hum.EvaluateStateMachine = false
		hum.BreakJointsOnDeath = false
	end)
	m:PivotTo(CFrame.new(STAGE))
	m.Parent = st.world
	local animator = hum:FindFirstChildOfClass("Animator") or inst("Animator", {}, hum)
	st.avatar = { model = m, hrp = hrp, hum = hum, animator = animator, tracks = {},
		ra = m:FindFirstChild("Right Arm"), la = m:FindFirstChild("Left Arm") }
	return st.avatar
end
local function play(st, key, fade, looped, speed)
	local av = st.avatar
	if not av then return nil end
	local tr = av.tracks[key]
	if tr == nil then
		local ok, t = pcall(function()
			local a = Instance.new("Animation")
			a.AnimationId = ANIM[key]
			return av.animator:LoadAnimation(a)
		end)
		tr = ok and t or false
		av.tracks[key] = tr
	end
	if not tr then return nil end
	for k, other in pairs(av.tracks) do if other and k ~= key then pcall(function() other:Stop(fade or 0.25) end) end end
	pcall(function()
		tr.Looped = looped == true
		tr.Priority = Enum.AnimationPriority.Action4
		tr:Play(fade or 0.25, 1, speed or 1)
	end)
	return tr
end

-- ================= the 2D layer helpers =================
local function full(parent, props)
	local f = inst("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundColor3 = BLACK }, parent)
	for k, v in pairs(props or {}) do f[k] = v end
	return f
end
local function text(parent, props)
	local t = inst("TextLabel", { BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, TextColor3 = PURE, TextScaled = false,
		TextWrapped = true, RichText = false }, parent)
	for k, v in pairs(props or {}) do t[k] = v end
	return t
end
local function corner(o, r) return inst("UICorner", { CornerRadius = UDim.new(0, r) }, o) end
local function stroke(o, color, th, tr)
	return inst("UIStroke", { Color = color, Thickness = th, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end
local function tstroke(o, color, th, tr)
	return inst("UIStroke", { Color = color, Thickness = th, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, o)
end

-- =====================================================================================================================
-- THE CUTSCENE
-- =====================================================================================================================
local function run(info)
	local sceneDef = SCENES[info.blessing]
	if not sceneDef then busy = false return end
	local st = { conns = {}, trash = {}, ups = {}, events = {}, ducked = {}, info = info, done = false }
	S = st
	local clockStart = os.clock()
	local offset = 0
	local function now() return os.clock() - clockStart + offset end

	-- the reveal's data, read from the game's own tables
	local rarity = info.rarity or "MYTHICAL"
	local rarityColor = Color3.fromRGB(235, 45, 45)
	pcall(function()
		local C = require(RS:WaitForChild("BlessingCatalog", 3))
		local b = C.get(info.blessing)
		if b then rarity = b.rarity end
		rarityColor = C.color(rarity)
	end)
	local abilityName, abilityDesc, abilityCd = nil, nil, nil
	pcall(function()
		local KA = require(RS:WaitForChild("KitAbilities", 3))
		local d = KA[info.blessing]
		if type(d) == "table" then abilityName, abilityDesc, abilityCd = d.name, d.desc, d.cooldown end
	end)

	-- ---------- root UI ----------
	local root = inst("Frame", { Name = "Root", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui)
	st.root = root
	local vp = viewport()
	local SC = math.clamp(math.min(vp.X / 1280, vp.Y / 720), 0.42, 1.6)
	local inset = 0
	pcall(function() inset = GuiService:GetGuiInset().Y end)

	local blackout = full(root, { Name = "Black", ZIndex = 50, BackgroundTransparency = 0 })
	local flash = full(root, { Name = "Flash", ZIndex = 60, BackgroundColor3 = PURE, BackgroundTransparency = 1 })
	local bars = {}
	for i = 1, 2 do
		bars[i] = inst("Frame", { BackgroundColor3 = BLACK, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), ZIndex = 20,
			AnchorPoint = Vector2.new(0, i == 1 and 0 or 1), Position = UDim2.fromScale(0, i == 1 and 0 or 1) }, root)
	end

	-- skip button (phone-sized), jumps to the reveal
	local skip = inst("TextButton", { Name = "Skip", AutoButtonColor = true, Text = "SKIP  \u{00BB}", Font = Enum.Font.FredokaOne,
		TextColor3 = PURE, TextSize = 26, BackgroundColor3 = IND, BackgroundTransparency = 0.25, AnchorPoint = Vector2.new(1, 0),
		Size = UDim2.fromOffset(150, 54), Position = UDim2.new(1, -20, 0, inset + 14), ZIndex = 80 }, root)
	corner(skip, 27)
	stroke(skip, PINK, 2.5, 0.1)
	inst("UIScale", { Scale = math.max(SC, 0.72) }, skip)

	-- ---------- world / camera / lighting ----------
	local world = inst("Model", { Name = "SOPRollCutsceneStage" }, workspace)
	st.world = world
	st.soundFolder = inst("Folder", { Name = "SOPRollCutsceneSounds" }, SoundService)
	pcall(function()
		for _, g in ipairs(SoundService:GetDescendants()) do
			if g:IsA("SoundGroup") then
				if g.Name == "SOP_SFX" then st.sfxGroup = g end
				if g.Name == "SOP_Music" or g.Name == "SOP_Ambience" then
					table.insert(st.ducked, { g = g, was = g.Volume, set = g.Volume * 0.12 })
				end
			end
		end
	end)

	local cam = workspace.CurrentCamera
	st.cam = { ctype = cam.CameraType, subject = cam.CameraSubject, fov = cam.FieldOfView, cf = cam.CFrame }
	-- post effects (direct children of the camera = this client only); removed in restoreWorld
	local bloom = inst("BloomEffect", { Name = "SOPRollCutsceneBloom", Intensity = 0.85, Size = 28, Threshold = 0.92, Enabled = false }, cam)
	local cc = inst("ColorCorrectionEffect", { Name = "SOPRollCutsceneCC", Brightness = 0, Contrast = 0.08, Saturation = 0.08,
		TintColor = Color3.fromRGB(255, 246, 255), Enabled = false }, cam)
	table.insert(st.trash, bloom)
	table.insert(st.trash, cc)

	local camCF = CFrame.lookAt(STAGE + Vector3.new(0, 1, -10), STAGE)
	local camFov = 50
	local shake = 0
	local sceneOn = false

	local function enterWorld()
		if st.done or sceneOn then return end
		sceneOn = true
		st.light = {}
		st.lightSet = {
			Brightness = 1.15, Ambient = Color3.fromRGB(34, 22, 78), OutdoorAmbient = Color3.fromRGB(44, 28, 96),
			ColorShift_Top = LAV, ColorShift_Bottom = Color3.fromRGB(60, 30, 110), ExposureCompensation = 0.05,
			FogStart = 100000, FogEnd = 100000, EnvironmentDiffuseScale = 0.12, EnvironmentSpecularScale = 0.35,
		}
		for k, v in pairs(st.lightSet) do
			local ok, was = pcall(function() return Lighting[k] end)
			if ok then
				st.light[k] = was
				pcall(function() Lighting[k] = v end)
				pcall(function() st.lightSet[k] = Lighting[k] end) -- the value as stored (float rounding)
			end
		end
		local sr = Lighting:FindFirstChildOfClass("SunRaysEffect")
		if sr then st.sunRays = sr st.sunRaysWas = sr.Enabled pcall(function() sr.Enabled = false end) end
		bloom.Enabled = true
		cc.Enabled = true
		pcall(function() st.touchWas = GuiService.TouchControlsEnabled GuiService.TouchControlsEnabled = false end)
	end

	RunService:BindToRenderStep("SOPRollCutscene", Enum.RenderPriority.Camera.Value + 5, function(dt)
		if st.done then return end
		local t = now()
		for _, ev in ipairs(st.events) do
			if not ev.done and t >= ev.t then
				ev.done = true
				local ok, err = pcall(ev.fn, t)
				if not ok then warn("[SOPRollCutscene] " .. tostring(err)) end
			end
		end
		for i = #st.ups, 1, -1 do
			local u = st.ups[i]
			local ok, keep = pcall(u, t, dt)
			if not ok then warn("[SOPRollCutscene] " .. tostring(keep)) table.remove(st.ups, i)
			elseif keep == false then table.remove(st.ups, i) end
		end
		if sceneOn and not st.restored then
			local c = workspace.CurrentCamera
			if c then
				c.CameraType = Enum.CameraType.Scriptable
				local sh = CFrame.new()
				if shake > 0.001 then
					local k = shake * (player:GetAttribute("ReducedMotion") and 0.3 or 1)
					sh = CFrame.Angles(math.noise(t * 31, 1.7) * 0.05 * k, math.noise(t * 29, 5.3) * 0.05 * k, math.noise(t * 23, 9.1) * 0.03 * k)
						* CFrame.new(math.noise(t * 37, 2.2) * 0.35 * k, math.noise(t * 41, 7.7) * 0.35 * k, 0)
				end
				c.CFrame = camCF * sh
				c.FieldOfView = camFov
			end
		end
		if t > T.hardMax then abort(st) end
	end)

	local function at(t, fn) table.insert(st.events, { t = t, fn = fn }) end
	local function every(fn) table.insert(st.ups, fn) end

	-- abort rules: a round starts, the player dies, the character is replaced
	table.insert(st.conns, player:GetAttributeChangedSignal("InRound"):Connect(function()
		if player:GetAttribute("InRound") then abort(st) end
	end))
	local rev = RS:FindFirstChild("RoundUIEvent")
	if rev then table.insert(st.conns, rev.OnClientEvent:Connect(function(a) if a == "RoundStart" then abort(st) end end)) end
	local function bindDeath(char)
		local h = char and (char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 5))
		if h and not st.done then table.insert(st.conns, h.Died:Connect(function() abort(st) end)) end
	end
	bindDeath(player.Character)
	-- a new body (the blessing morph swaps the character in the lobby) is not a reason to stop; only a death is
	table.insert(st.conns, player.CharacterAdded:Connect(function(c) task.spawn(bindDeath, c) end))

	-- hide the rest of the game UI, close the roll window through its own hook (re-opened at the end)
	gui.Enabled = true
	if hud then local ok = pcall(function() hud:hide() end) st.hudHidden = ok end
	local rollGui = pgui:FindFirstChild("RollUI")
	if info.source == "roll" and rollGui and rollGui:IsA("ScreenGui") and rollGui.Enabled then
		st.rollGui = rollGui
		pcall(function() rollGui:SetAttribute("DP_Close", os.clock()) end)
		task.delay(0.6, function() if not st.done and rollGui.Enabled then pcall(function() rollGui.Enabled = false end) end end)
	end
	for _, d in ipairs(st.ducked) do pcall(function() d.g.Volume = d.set end) end

	-- ================= 1. BLACK FLASH =================
	sound(SND.whoosh, 0.9, 0.85)
	sound(SND.gong, 0.5, 1.15)
	do
		local burst = inst("ImageLabel", { BackgroundTransparency = 1, Image = IMG.glow, ImageColor3 = PINK, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.25, 0.25), ZIndex = 55, ImageTransparency = 0.05 }, root)
		inst("UIAspectRatioConstraint", { AspectRatio = 1 }, burst)
		local ring = inst("ImageLabel", { BackgroundTransparency = 1, Image = IMG.ring, ImageColor3 = LAV, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.12, 0.12), ZIndex = 56 }, root)
		inst("UIAspectRatioConstraint", { AspectRatio = 1 }, ring)
		local lines = inst("ImageLabel", { BackgroundTransparency = 1, Image = IMG.speedlines, ImageColor3 = LAV, Size = UDim2.fromScale(1, 1),
			ZIndex = 54, ImageTransparency = 0.3, ScaleType = Enum.ScaleType.Crop }, root)
		flash.BackgroundColor3 = LAV
		flash.BackgroundTransparency = 0.5
		tween(flash, 0.16, { BackgroundTransparency = 1 })
		tween(burst, 0.5, { Size = UDim2.fromScale(1.7, 1.7), ImageTransparency = 1 })
		tween(ring, 0.42, { Size = UDim2.fromScale(1.4, 1.4), ImageTransparency = 1 })
		tween(lines, 0.38, { ImageTransparency = 1 })
		task.delay(0.6, function() pcall(function() burst:Destroy() ring:Destroy() lines:Destroy() end) end)
	end

	-- ================= 2. QUOTE CARD (CRK style, galaxy colours) =================
	local quote = inst("Frame", { Name = "Quote", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 30, ClipsDescendants = true }, root)
	local qbg = inst("ImageLabel", { Size = UDim2.fromScale(1.1, 1.1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Image = IMG.quote_bg, ScaleType = Enum.ScaleType.Crop, BackgroundColor3 = SPACE, BackgroundTransparency = 1, BorderSizePixel = 0,
		ImageTransparency = 1, ZIndex = 30 }, quote)
	local emblem = inst("ImageLabel", { BackgroundTransparency = 1, Image = IMG.emblem, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.7, 0.7), ImageTransparency = 1, ZIndex = 31 }, quote)
	inst("UIAspectRatioConstraint", { AspectRatio = 2 }, emblem)
	local emScale = inst("UIScale", { Scale = 0.9 }, emblem)
	local sparks = {}
	for i = 1, 28 do
		local sz = rnd(10, 28) * SC
		local x, y = rnd(0.03, 0.97), rnd(0.05, 0.95)
		local sp = inst("ImageLabel", { BackgroundTransparency = 1, Image = IMG.sparkle, ImageColor3 = (i % 3 == 0) and PINK or LAV,
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromOffset(sz, sz),
			ImageTransparency = 1, ZIndex = 32 }, quote)
		table.insert(sparks, { o = sp, ph = rnd(0, 6.28), sp = rnd(1.2, 2.8), vy = rnd(0.004, 0.014), x = x, y = y })
	end
	local qText = sceneDef.quote
	local qSize = math.floor(50 * SC + 0.5)
	local qGlow = text(quote, { Text = qText, TextSize = qSize, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.72, 0.42), TextColor3 = PINK, TextTransparency = 1, ZIndex = 33, MaxVisibleGraphemes = 0 })
	tstroke(qGlow, PINK, math.max(4, 8 * SC), 0.55)
	local qMain = text(quote, { Text = qText, TextSize = qSize, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.72, 0.42), TextColor3 = PURE, TextTransparency = 1, ZIndex = 34, MaxVisibleGraphemes = 0 })
	tstroke(qMain, INDD, math.max(1.5, 2.6 * SC), 0.1)
	local qLine = inst("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.72), Size = UDim2.fromScale(0, 0.005),
		BackgroundColor3 = PINK, BorderSizePixel = 0, BackgroundTransparency = 0.15, ZIndex = 33 }, quote)
	inst("UIGradient", { Transparency = nsk({ { 0, 1 }, { 0.5, 0 }, { 1, 1 } }) }, qLine)

	at(T.quoteIn, function()
		blackout.BackgroundTransparency = 1
		qbg.BackgroundTransparency = 0
		tween(qbg, 0.5, { ImageTransparency = 0 })
		tween(qbg, 4.8, { Size = UDim2.fromScale(1.0, 1.0) }, Enum.EasingStyle.Sine)
		local s = sound(SND.music, 0, 1, false)
		st.music = s
		if s then tween(s, 1.6, { Volume = 0.55 }) end
	end)
	at(T.quoteIn + 0.25, function()
		tween(emblem, 1.4, { ImageTransparency = 0.5 }, Enum.EasingStyle.Sine)
		tween(emScale, 4.3, { Scale = 1.0 }, Enum.EasingStyle.Sine)
		sound(SND.chime, 0.35, 0.9)
	end)
	every(function(t)
		if not quote.Parent then return false end
		local q = clamp01((t - T.quoteIn) / 0.6) * (1 - clamp01((t - T.quoteOut) / 0.45))
		for _, s in ipairs(sparks) do
			local tw = 0.5 + 0.5 * math.sin(t * s.sp + s.ph)
			s.o.ImageTransparency = 1 - q * (0.2 + 0.8 * tw)
			s.o.Position = UDim2.fromScale(s.x, s.y - (t - T.quoteIn) * s.vy)
			s.o.Rotation = t * 25 + s.ph * 30
		end
		if t > T.quoteIn + 1.7 and t < T.quoteOut then emblem.ImageTransparency = 0.5 + 0.07 * math.sin(t * 2.4) end
		return t < T.quoteOut + 0.6
	end)
	at(T.typeStart, function()
		qMain.TextTransparency = 0
		qGlow.TextTransparency = 0.5
		local n = utf8.len(qText) or #qText
		local per = 0.032
		every(function(t)
			if not qMain.Parent then return false end
			local k = math.floor((t - T.typeStart) / per)
			qMain.MaxVisibleGraphemes = math.clamp(k, 0, n)
			qGlow.MaxVisibleGraphemes = math.clamp(k, 0, n)
			return k < n + 2
		end)
		tween(qLine, 1.5, { Size = UDim2.fromScale(0.44, 0.005) }, Enum.EasingStyle.Sine)
		sound(SND.swoosh, 0.25, 1.2)
	end)
	at(T.quoteOut, function()
		tween(qMain, 0.45, { TextTransparency = 1 })
		tween(qGlow, 0.45, { TextTransparency = 1 })
		tween(emblem, 0.45, { ImageTransparency = 1 })
		tween(qLine, 0.45, { BackgroundTransparency = 1 })
		tween(blackout, 0.42, { BackgroundTransparency = 0 })
	end)
	at(T.scene - 0.02, function() pcall(function() quote:Destroy() end) end)

	-- ================= 3. THE GALAXY SCENE =================
	local stage = inst("Folder", { Name = "Build" }, world)
	local av = nil
	local core, coreGlow, coreLight, coreSuck, suckP, swirlPart, swirlA, swirlB, rings, comets, wisps
	local coreBase = STAGE + Vector3.new(0, 0.6, -1.6)
	local corePos = coreBase

	local function buildScene()
		buildGalaxyBox(st)
		av = buildAvatar(st, sceneDef)
		-- key light (lavender, front) + rim light (his pink, behind)
		inst("PointLight", { Color = LAV, Brightness = 1.6, Range = 18 }, anchorPart(stage, STAGE + Vector3.new(2, 4, -7), "Key"))
		inst("PointLight", { Color = PINK, Brightness = 3, Range = 14 }, anchorPart(stage, STAGE + Vector3.new(-1.5, 3.5, 5), "Rim"))
		-- cosmic dust / stars all around
		local starBox = part({ Name = "Stars", Size = Vector3.new(110, 70, 110), CFrame = CFrame.new(STAGE), Transparency = 1 }, stage)
		local se = emitter(starBox, { Shape = Enum.ParticleEmitterShape.Box, Rate = 70, Lifetime = NumberRange.new(3, 5),
			Speed = NumberRange.new(0.2, 0.8), Size = nsk({ { 0, 0 }, { 0.2, 0.35, 0.15 }, { 0.8, 0.3, 0.12 }, { 1, 0 } }),
			Color = cs(LAV, PURE), Transparency = nsk({ { 0, 1 }, { 0.2, 0.1 }, { 0.8, 0.2 }, { 1, 1 } }), RotSpeed = NumberRange.new(-60, 60) })
		se:Emit(160)
		-- floating nebula clouds (they get blown away)
		wisps = {}
		for i = 1, 12 do
			local ang = i / 12 * math.pi * 2 + rnd(-0.2, 0.2)
			local r = rnd(26, 52)
			local pos = STAGE + Vector3.new(math.cos(ang) * r, rnd(-10, 14), math.sin(ang) * r)
			local ap = anchorPart(stage, pos, "Wisp")
			local _, im = billboard(ap, (i % 2 == 0) and IMG.wisp_pink or IMG.wisp_ind, rnd(26, 46), PURE, 0.35, 1.4)
			table.insert(wisps, { p = ap, im = im, pos = pos, dir = (pos - STAGE).Unit, rot = rnd(-8, 8) })
		end
		-- three of his infinity symbols orbiting him, with comets racing along them
		rings = {}
		local defs = {
			{ a = 6.2, tilt = CFrame.Angles(math.rad(75), 0, math.rad(12)), spin = 0.55 },
			{ a = 7.4, tilt = CFrame.Angles(math.rad(-62), 0, math.rad(-28)), spin = -0.42 },
			{ a = 5.0, tilt = CFrame.Angles(math.rad(8), 0, 0), spin = 0.8 },
		}
		local holder = inst("Model", { Name = "Rings" }, stage)
		for i, d in ipairs(defs) do
			local segs = buildInfinity(holder, d.a, 0.16, 72, NEON)
			for _, sgm in ipairs(segs) do sgm.p.Transparency = 1 end
			rings[i] = { segs = segs, def = d, scale = 1 }
		end
		comets = {}
		for i = 1, 3 do
			local cp = part({ Name = "Comet", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.new(STAGE) }, stage)
			local a0 = inst("Attachment", { Position = Vector3.new(0, 0.22, 0) }, cp)
			local a1 = inst("Attachment", { Position = Vector3.new(0, -0.22, 0) }, cp)
			local tr = inst("Trail", { Attachment0 = a0, Attachment1 = a1, Lifetime = 0.5, LightEmission = 1, LightInfluence = 0, FaceCamera = true,
				Color = cs(LAV, PINK), Transparency = nsk({ { 0, 0 }, { 1, 1 } }), WidthScale = nsk({ { 0, 1 }, { 1, 0.1 } }), Enabled = false }, cp)
			local bb = billboard(cp, IMG.glow, 2.4, PINK, 0.1, 3)
			bb.Enabled = false
			comets[i] = { p = cp, tr = tr, bb = bb, ring = i, ph = i * 2.1, speed = 3.2 + i * 0.4 }
		end
		-- energy swirl (particles locked to a spinning disc around him)
		swirlPart = part({ Name = "Swirl", Size = Vector3.new(15, 5, 15), CFrame = CFrame.new(STAGE + Vector3.new(0, 0.3, 0)), Transparency = 1 }, stage)
		swirlA = emitter(swirlPart, { Shape = Enum.ParticleEmitterShape.Cylinder, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward, LockedToPart = true, Lifetime = NumberRange.new(1.0, 1.6),
			Speed = NumberRange.new(3.5, 5.5), Size = nsk({ { 0, 0.15 }, { 0.5, 0.45, 0.2 }, { 1, 0 } }), Color = cs(PINK, LAV),
			Transparency = nsk({ { 0, 1 }, { 0.15, 0.05 }, { 1, 0.6 } }), Texture = IMG.glow })
		swirlB = emitter(swirlPart, { Shape = Enum.ParticleEmitterShape.Cylinder, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward, LockedToPart = true, Lifetime = NumberRange.new(0.8, 1.3),
			Speed = NumberRange.new(4, 7), Size = nsk({ { 0, 0.5 }, { 1, 0.05 } }), Color = cs(PURE, LAV),
			Transparency = nsk({ { 0, 0.2 }, { 1, 1 } }), RotSpeed = NumberRange.new(-200, 200) })
		-- the glowing core between his hands
		core = part({ Name = "Core", Shape = Enum.PartType.Ball, Size = Vector3.new(0.3, 0.3, 0.3), Material = Enum.Material.Neon, Color = LAV,
			CFrame = CFrame.new(coreBase), Transparency = 1 }, stage)
		coreGlow = billboard(core, IMG.glow, 3, PINK, 1, 3)
		coreLight = inst("PointLight", { Color = PINK, Brightness = 0, Range = 10 }, core)
		suckP = part({ Name = "Suck", Shape = Enum.PartType.Ball, Size = Vector3.new(9, 9, 9), Transparency = 1, CFrame = CFrame.new(coreBase) }, stage)
		coreSuck = emitter(suckP, { Shape = Enum.ParticleEmitterShape.Sphere, ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
			Lifetime = NumberRange.new(0.45, 0.6), Speed = NumberRange.new(8, 10), Size = nsk({ { 0, 0.05 }, { 0.3, 0.22 }, { 1, 0 } }),
			Color = cs(PURE, PINK), Transparency = nsk({ { 0, 1 }, { 0.2, 0 }, { 1, 0.2 } }), Texture = IMG.glow })
	end

	local function handsPoint()
		if av and av.ra and av.la and av.ra.Parent and av.la.Parent then
			local r = (av.ra.CFrame * CFrame.new(0, -1.05, 0)).Position
			local l = (av.la.CFrame * CFrame.new(0, -1.05, 0)).Position
			if (r - l).Magnitude < 3.2 then return (r + l) / 2 + av.hrp.CFrame.LookVector * 0.55 end
		end
		return coreBase
	end

	at(T.scene - 0.15, function()
		local ok, err = pcall(buildScene)
		if not ok then warn("[SOPRollCutscene] scene: " .. tostring(err)) end
		enterWorld()
		play(st, "conjure", 0.1, true, 0.9)
		if st.music then tween(st.music, 3, { Volume = 0.7 }) end
		st.hum = sound(SND.hum, 0.15, 0.85, true)
		if st.hum then tween(st.hum, 3.5, { Volume = 0.6, PlaybackSpeed = 1.15 }, Enum.EasingStyle.Sine) end
		sound(SND.rumble, 0.35, 0.8)
	end)
	at(T.scene, function()
		blackout.BackgroundTransparency = 0
		tween(blackout, 0.55, { BackgroundTransparency = 1 })
		for _, b in ipairs(bars) do b.Size = UDim2.new(1, 0, 0.085, 0) end
	end)

	-- the build-up: camera orbit, rings fade in and spin, comets race, swirl spins up, the core grows in his hands
	every(function(t, dt)
		if t < T.scene - 0.1 then return true end
		if t >= T.boom then return false end
		if av then av.hrp.CFrame = CFrame.new(STAGE + Vector3.new(0, math.sin(t * 1.7) * 0.18, 0)) end
		local b = clamp01((t - T.scene) / (T.peak - T.scene)) -- 0..1 build
		local p = clamp01((t - T.peak) / (T.boom - T.peak)) -- 0..1 peak
		corePos = corePos:Lerp(handsPoint(), math.clamp(dt * 8, 0, 1))
		if core then
			local s = lerp(0.35, 1.6, smooth(b)) + p * 1.6 + math.sin(t * 9) * 0.06
			core.Size = Vector3.new(s, s, s)
			core.CFrame = CFrame.new(corePos)
			core.Transparency = 1 - clamp01((t - T.scene - 0.3) / 0.6)
			coreGlow.Size = UDim2.fromScale(s * 4.5, s * 4.5)
			local im = coreGlow:FindFirstChildOfClass("ImageLabel")
			if im then im.ImageTransparency = 1 - clamp01((t - T.scene - 0.2) / 0.8) * 0.85 end
			coreLight.Brightness = lerp(0.5, 4, b) + p * 6
			coreLight.Range = lerp(8, 18, b) + p * 8
			suckP.CFrame = CFrame.new(corePos)
			coreSuck.Rate = (b > 0.25) and (lerp(20, 140, b) + p * 200) or 0
		end
		if swirlPart then
			swirlPart.CFrame = CFrame.new(STAGE + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, t * lerp(1.2, 4.5, b) + p * 3, 0)
			swirlA.Rate = lerp(10, 120, smooth(b)) + p * 150
			swirlB.Rate = lerp(0, 70, smooth(b)) + p * 120
		end
		if rings then
			for i, r in ipairs(rings) do
				local appear = clamp01((t - T.scene - 0.4 - (i - 1) * 0.55) / 0.5)
				local contract = 1 - easeIn(p) * 0.92
				local centre = (STAGE + Vector3.new(0, 0.5, 0)):Lerp(corePos, p)
				local cf = CFrame.new(centre) * CFrame.Angles(0, t * r.def.spin * (1 + p * 3), 0) * r.def.tilt
				r.cf = cf
				r.scale = contract
				placeInfinity(r.segs, cf, contract, 1 - appear)
			end
		end
		if comets and rings then
			for i, c in ipairs(comets) do
				local r = rings[c.ring]
				if r and r.cf then
					local on = t > T.scene + 0.9 + i * 0.35
					c.tr.Enabled = on
					c.bb.Enabled = on
					local x, y = lemniscate(t * c.speed * (1 + p * 1.5) + c.ph, r.def.a * r.scale)
					c.p.CFrame = r.cf * CFrame.new(x, y, 0)
				end
			end
		end
		if wisps then for _, w in ipairs(wisps) do w.im.Rotation = w.im.Rotation + w.rot * dt end end
		-- camera: from his front-left, around his right side, then push into him for the peak
		local th = lerp(math.rad(-115), math.rad(95), smooth(b))
		local rad = lerp(8.5, 11, math.sin(b * math.pi))
		local h = lerp(-1.6, 1.4, b) + math.sin(b * math.pi * 2) * 0.4
		local target = (STAGE + Vector3.new(0, 0.7, 0)):Lerp(corePos + Vector3.new(0, 0.2, 0), 0.35)
		local pos = STAGE + Vector3.new(math.sin(th) * rad, h, -math.cos(th) * rad)
		if p > 0 then
			local thp = lerp(math.rad(95), math.rad(12), smooth(p))
			local rp = lerp(11, 6.2, easeOut(p))
			pos = STAGE + Vector3.new(math.sin(thp) * rp, lerp(1.4, 0.2, p), -math.cos(thp) * rp)
			target = target:Lerp(corePos, 0.5 * p)
		end
		camCF = CFrame.lookAt(pos, target)
		camFov = lerp(52, 46, b) - p * 8
		shake = b * 0.25 + p * 1.1
		cc.TintColor = Color3.fromRGB(255, 246, 255):Lerp(Color3.fromRGB(255, 222, 255), p)
		cc.Brightness = p * 0.06
		return true
	end)

	-- the peak: he merges the energy, everything is pulled into the core
	at(T.peak, function()
		play(st, "merge", 0.15, false, 1)
		sound(SND.charge, 0.75, 1.05)
		sound(SND.warp, 0.6, 0.8)
		if st.hum then tween(st.hum, 0.6, { PlaybackSpeed = 1.6, Volume = 0.8 }) end
	end)

	-- ================= THE EXPLOSION =================
	local rocks = {}
	local blast = nil
	local hitRock = nil
	local function spawnRock(pos, vel, size, trail)
		local r = part({ Name = "Rock", Shape = Enum.PartType.Ball, Size = Vector3.new(size, size * rnd(0.6, 0.85), size * rnd(0.7, 1.0)),
			Material = (math.random() < 0.5) and Enum.Material.Slate or Enum.Material.Basalt,
			Color = INDD:Lerp(INDL, rnd(0.1, 0.55)):Lerp(Color3.fromRGB(70, 66, 92), 0.35), CFrame = CFrame.new(pos) }, blast)
		if trail then
			local a0 = inst("Attachment", { Position = Vector3.new(0, size * 0.25, 0) }, r)
			local a1 = inst("Attachment", { Position = Vector3.new(0, -size * 0.25, 0) }, r)
			inst("Trail", { Attachment0 = a0, Attachment1 = a1, Lifetime = 0.35, LightEmission = 1, LightInfluence = 0, FaceCamera = true,
				Color = cs(PINK, INDL), Transparency = nsk({ { 0, 0.15 }, { 1, 1 } }) }, r)
		end
		return { p = r, pos = pos, vel = vel, spin = Vector3.new(rnd(-6, 6), rnd(-6, 6), rnd(-6, 6)), rot = CFrame.Angles(rnd(0, 6), rnd(0, 6), rnd(0, 6)) }
	end

	at(T.boom, function()
		blast = inst("Folder", { Name = "Blast" }, world)
		play(st, "release", 0.05, false, 1)
		if st.music then pcall(function() st.music:Stop() end) end
		if st.hum then pcall(function() st.hum:Stop() end) end
		sound(SND.boom, 1.0, 0.85)
		sound(SND.boom, 0.7, 0.6)
		sound(SND.gong, 0.7, 0.7)
		local c0 = corePos
		st.boomPos = c0
		-- MANGA IMPACT FRAMES: hard black/white, inverted panels, speed lines
		local panel = full(root, { ZIndex = 45, BackgroundTransparency = 1 })
		local lines = inst("ImageLabel", { BackgroundTransparency = 1, Image = IMG.speedlines, Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Crop,
			ZIndex = 46, ImageTransparency = 1 }, root)
		local burst2d = inst("ImageLabel", { BackgroundTransparency = 1, Image = IMG.starburst, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.9, 0.9), ZIndex = 47, ImageTransparency = 1 }, root)
		inst("UIAspectRatioConstraint", { AspectRatio = 1 }, burst2d)
		st.temp = { panel, lines, burst2d }
		local frames = {
			{ 0.00, function() cc.Saturation = -1 cc.Contrast = 3 cc.Brightness = 0.25 lines.ImageColor3 = BLACK lines.ImageTransparency = 0 end },
			{ 0.07, function() panel.BackgroundColor3 = PURE panel.BackgroundTransparency = 0 burst2d.ImageColor3 = BLACK burst2d.ImageTransparency = 0 end },
			{ 0.14, function() panel.BackgroundTransparency = 1 burst2d.ImageTransparency = 1 cc.Brightness = -0.2 cc.Contrast = 4 lines.ImageColor3 = PURE end },
			{ 0.21, function() panel.BackgroundColor3 = BLACK panel.BackgroundTransparency = 0 burst2d.ImageColor3 = PURE burst2d.ImageTransparency = 0 burst2d.Size = UDim2.fromScale(1.3, 1.3) end },
			{ 0.28, function()
				pcall(function() panel:Destroy() burst2d:Destroy() end)
				cc.Saturation = 0.25 cc.Contrast = 0.15 cc.Brightness = 0.35 cc.TintColor = Color3.fromRGB(255, 222, 255)
				tween(cc, 0.6, { Brightness = 0.02, Saturation = 0.12, Contrast = 0.08 })
				tween(lines, 0.35, { ImageTransparency = 1 })
				flash.BackgroundColor3 = LAV flash.BackgroundTransparency = 0.2 tween(flash, 0.35, { BackgroundTransparency = 1 })
				task.delay(0.4, function() pcall(function() lines:Destroy() end) end)
			end },
		}
		for _, f in ipairs(frames) do at(T.boom + f[1], f[2]) end
		-- the world side of the blast
		if core then core.Transparency = 0 tween(core, 0.25, { Size = Vector3.new(9, 9, 9), Transparency = 1 }) end
		if coreGlow then
			tween(coreGlow, 0.5, { Size = UDim2.fromScale(70, 70) })
			local im = coreGlow:FindFirstChildOfClass("ImageLabel")
			if im then im.ImageTransparency = 0.05 tween(im, 0.9, { ImageTransparency = 1 }) end
		end
		if coreLight then coreLight.Brightness = 25 coreLight.Range = 60 tween(coreLight, 1.2, { Brightness = 0 }) end
		if coreSuck then coreSuck.Rate = 0 end
		if swirlA then swirlA.Rate = 0 swirlB.Rate = 0 end
		for _, r in ipairs(rings or {}) do for _, sgm in ipairs(r.segs) do sgm.p.Transparency = 1 end end
		for _, c in ipairs(comets or {}) do c.tr.Enabled = false c.bb.Enabled = false end
		local ap = anchorPart(blast, c0, "Boom")
		local sbb, sim = billboard(ap, IMG.starburst, 14, PURE, 0, 4)
		tween(sbb, 0.9, { Size = UDim2.fromScale(95, 95) }, Enum.EasingStyle.Quart)
		tween(sim, 1.0, { ImageTransparency = 1, Rotation = 40 })
		local gbb, gim = billboard(ap, IMG.glow, 10, PINK, 0, 3)
		tween(gbb, 0.7, { Size = UDim2.fromScale(120, 120) })
		tween(gim, 1.1, { ImageTransparency = 1 })
		-- shock rings (flat, expanding, in three planes)
		for k, rcf in ipairs({ CFrame.new(), CFrame.Angles(math.rad(70), 0, math.rad(20)), CFrame.Angles(math.rad(-55), math.rad(30), 0) }) do
			local rp = part({ Name = "Shock", Size = Vector3.new(1, 0.05, 1), CFrame = CFrame.new(c0) * rcf, Transparency = 1 }, blast)
			local e = emitter(rp, { Texture = IMG.ring, Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top,
				Speed = NumberRange.new(0.01), Lifetime = NumberRange.new(0.75 + k * 0.1), Size = nsk({ { 0, 2 }, { 1, 70 + k * 15 } }),
				Transparency = nsk({ { 0, 0 }, { 0.6, 0.35 }, { 1, 1 } }), Color = cs(k == 1 and PURE or LAV, PINK), SpreadAngle = Vector2.new(0, 0) })
			task.delay(0.02 * k, function() pcall(function() e:Emit(1) end) end)
		end
		-- galactic debris: sparks, glow, nebula puffs
		local dp = part({ Name = "Debris", Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(c0), Transparency = 1 }, blast)
		emitter(dp, { Shape = Enum.ParticleEmitterShape.Sphere, Speed = NumberRange.new(40, 110), Lifetime = NumberRange.new(0.7, 1.4),
			Drag = 2.5, Size = nsk({ { 0, 0.9 }, { 1, 0 } }), Color = cs(PURE, PINK), SpreadAngle = Vector2.new(180, 180), RotSpeed = NumberRange.new(-300, 300) }):Emit(140)
		emitter(dp, { Texture = IMG.glow, Shape = Enum.ParticleEmitterShape.Sphere, Speed = NumberRange.new(20, 70), Lifetime = NumberRange.new(0.8, 1.6),
			Drag = 1.5, Size = nsk({ { 0, 1.6 }, { 1, 0 } }), Color = cs(PINK, INDL), SpreadAngle = Vector2.new(180, 180) }):Emit(90)
		emitter(dp, { Texture = IMG.wisp_pink, Shape = Enum.ParticleEmitterShape.Sphere, Speed = NumberRange.new(30, 60), Lifetime = NumberRange.new(1.0, 1.6),
			Drag = 1.2, LightEmission = 0.6, Size = nsk({ { 0, 6 }, { 1, 22 } }), Transparency = nsk({ { 0, 0.3 }, { 1, 1 } }), RotSpeed = NumberRange.new(-60, 60) }):Emit(26)
		-- asteroid chunks blasting outward (some streak in his pink)
		local toCam = (camCF.Position - c0).Unit
		for i = 1, 34 do
			local dir = Vector3.new(rnd(-1, 1), rnd(-0.7, 0.9), rnd(-1, 1))
			if dir.Magnitude < 0.1 then dir = Vector3.new(1, 0, 0) end
			dir = dir.Unit
			if dir:Dot(toCam) > 0.8 then dir = (dir - toCam * 0.9).Unit end -- keep the camera's lane for THE rock
			table.insert(rocks, spawnRock(c0 + dir * rnd(0.5, 2.5), dir * rnd(35, 95), rnd(0.6, 3.4), i % 3 == 0))
		end
		-- the galaxy blows away: the nebula rushes outward and fades, leaving the void
		for _, neb in ipairs(st.nebula or {}) do
			tween(neb, 1.1, { Size = UDim2.fromScale(2.2, 2.2), ImageTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
		for _, w in ipairs(wisps or {}) do w.blow = true end
	end)

	-- after the boom: camera blown back, debris flying, the rock that comes for the camera
	every(function(t, dt)
		if t < T.boom then return true end
		if t > T.black + 0.1 then return false end
		local k = clamp01((t - T.boom) / 0.5)
		local c0 = st.boomPos or coreBase
		local back = lerp(6.2, 15, easeOut(k))
		local thp = math.rad(12)
		local pos = STAGE + Vector3.new(math.sin(thp) * back, lerp(0.2, 1.2, k), -math.cos(thp) * back)
		camCF = CFrame.lookAt(pos, c0 + Vector3.new(0, 0.3, 0))
		camFov = lerp(38, 64, easeOut(k))
		if t < T.rockHit then shake = lerp(2.4, 0.7, clamp01((t - T.boom) / 0.9)) end
		for _, r in ipairs(rocks) do
			if r.p.Parent then
				r.vel = r.vel * (1 - math.min(dt * 0.6, 0.2))
				r.pos = r.pos + r.vel * dt
				r.rot = r.rot * CFrame.Angles(r.spin.X * dt, r.spin.Y * dt, r.spin.Z * dt)
				r.p.CFrame = CFrame.new(r.pos) * r.rot
			end
		end
		for _, w in ipairs(wisps or {}) do
			if w.blow and w.p.Parent then
				w.pos = w.pos + w.dir * 140 * dt
				w.p.CFrame = CFrame.new(w.pos)
				w.im.ImageTransparency = math.min(1, w.im.ImageTransparency + dt * 1.1)
			end
		end
		if hitRock and hitRock.p.Parent then
			local hk = clamp01((t - T.rockGo) / (T.rockHit - T.rockGo))
			local e = easeIn(hk) * 0.9 + hk * 0.1
			local aim = camCF.Position + camCF.LookVector * 0.8
			local wob = Vector3.new(math.sin(hk * 7) * 0.7, math.cos(hk * 5) * 0.45, 0) * (1 - hk)
			hitRock.rot = hitRock.rot * CFrame.Angles(4 * dt, 7 * dt, 3 * dt)
			hitRock.p.CFrame = CFrame.new(hitRock.from:Lerp(aim, e) + wob) * hitRock.rot
		end
		return true
	end)

	at(T.rockGo, function()
		if not blast then return end
		local c0 = (st.boomPos or coreBase) + Vector3.new(0.8, 0.6, 0)
		hitRock = spawnRock(c0, Vector3.zero, 2.6, true)
		hitRock.from = c0
		sound(SND.whoosh, 0.9, 0.7)
	end)

	at(T.rockHit, function()
		-- CRACK: the rock hits the lens
		if hitRock then pcall(function() hitRock.p:Destroy() end) hitRock = nil end
		shake = 3.2
		sound(SND.shatter, 1.0, 1.0)
		sound(SND.impact, 0.9, 0.8)
		flash.BackgroundColor3 = PURE
		flash.BackgroundTransparency = 0.1
		tween(flash, 0.12, { BackgroundTransparency = 1 })
		local crack = inst("ImageLabel", { BackgroundTransparency = 1, Image = IMG.crack, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5 + rnd(-0.04, 0.04), 0.5 + rnd(-0.04, 0.04)), Size = UDim2.fromScale(1.5, 1.5), ZIndex = 44,
			Rotation = rnd(-20, 20) }, root)
		inst("UIAspectRatioConstraint", { AspectRatio = 1 }, crack)
		local csc = inst("UIScale", { Scale = 1.25 }, crack)
		tween(csc, 0.09, { Scale = 1 }, Enum.EasingStyle.Back)
		st.crack = crack
		task.delay(0.05, function()
			if st.done then return end
			tween(blackout, 0.26, { BackgroundTransparency = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end)
	end)

	-- ================= 4. THE BEAT OF BLACK =================
	local function clearBuild()
		blackout.BackgroundTransparency = 0
		for _, o in ipairs(st.temp or {}) do pcall(function() o:Destroy() end) end
		st.temp = {}
		if st.crack then pcall(function() st.crack:Destroy() end) st.crack = nil end
		pcall(function() stage:Destroy() end)
		if blast then pcall(function() blast:Destroy() end) blast = nil end
		rocks = {}
		hitRock = nil
		core, rings, comets, wisps, swirlPart = nil, nil, nil, nil, nil
		if st.music then pcall(function() st.music:Stop() end) end
		if st.hum then pcall(function() st.hum:Stop() end) end
		shake = 0
		cc.Saturation = 0.1 cc.Contrast = 0.08 cc.Brightness = 0 cc.TintColor = Color3.fromRGB(255, 246, 255)
		for _, neb in ipairs(st.nebula or {}) do neb.Size = UDim2.fromScale(1, 1) neb.ImageTransparency = 0 end
		for _, b in ipairs(bars) do b.Size = UDim2.new(1, 0, 0, 0) end
	end
	at(T.black, function() clearBuild() end)

	-- ================= 5. THE REVEAL =================
	local closing = false
	local function close()
		if closing or st.done then return end
		closing = true
		sound(SND.swoosh, 0.4, 1.1)
		tween(blackout, 0.3, { BackgroundTransparency = 0 })
		task.delay(0.32, function()
			if st.done then return end
			restoreWorld(st)
			for _, c in ipairs(root:GetChildren()) do if c ~= blackout then pcall(function() c:Destroy() end) end end
			if st.rollGui and st.rollGui.Parent and not player:GetAttribute("InRound") then pcall(function() st.rollGui.Enabled = true end) end
			tween(blackout, 0.35, { BackgroundTransparency = 1 })
			task.delay(0.36, function() finish(st, false) end)
		end)
	end

	at(T.reveal - 0.2, function()
		enterWorld()
		if not st.nebula then pcall(function() buildGalaxyBox(st) end) end
		if not st.avatar then pcall(function() buildAvatar(st, sceneDef) end) end
		av = st.avatar
		local set = inst("Folder", { Name = "Reveal" }, world)
		if av then
			av.hrp.CFrame = CFrame.new(STAGE)
			play(st, "stance", 0.05, true, 1)
		end
		-- the hovering platform: white plate, neon rim, glow underneath
		part({ Name = "Plate", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 8.5, 8.5), Material = Enum.Material.SmoothPlastic,
			Color = WHITE, CFrame = CFrame.new(STAGE + Vector3.new(0, -3.3, 0)) * CFrame.Angles(0, 0, math.rad(90)) }, set)
		part({ Name = "Rim", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.18, 8.9, 8.9), Material = Enum.Material.Neon,
			Color = NEON, CFrame = CFrame.new(STAGE + Vector3.new(0, -3.18, 0)) * CFrame.Angles(0, 0, math.rad(90)) }, set)
		local under = part({ Name = "Under", Size = Vector3.new(8, 0.2, 8), Transparency = 1, CFrame = CFrame.new(STAGE + Vector3.new(0, -3.9, 0)) }, set)
		billboard(under, IMG.glow, 16, PINK, 0.45, 2)
		emitter(under, { Shape = Enum.ParticleEmitterShape.Box, Rate = 18, Lifetime = NumberRange.new(1.5, 2.5),
			Speed = NumberRange.new(1, 2.5), EmissionDirection = Enum.NormalId.Bottom, Size = nsk({ { 0, 0.3 }, { 1, 0 } }), Color = cs(LAV, PINK) })
		-- lights
		inst("PointLight", { Color = LAV, Brightness = 1.8, Range = 20 }, anchorPart(set, STAGE + Vector3.new(-2.5, 3, -8), "Key"))
		inst("PointLight", { Color = PINK, Brightness = 4, Range = 14 }, anchorPart(set, STAGE + Vector3.new(0, 4, 4), "Rim"))
		-- the big galactic infinity emblem behind him
		local eb = anchorPart(set, STAGE + Vector3.new(-1.5, 3.4, 17), "Emblem")
		local ebb = inst("BillboardGui", { Size = UDim2.fromScale(36, 18), LightInfluence = 0, AlwaysOnTop = false, MaxDistance = 3000 }, eb)
		pcall(function() ebb.Brightness = 1.6 end)
		local eim = inst("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = IMG.emblem, ImageTransparency = 0.25 }, ebb)
		-- a big neon infinity halo behind him (his own symbol)
		local halo = inst("Model", { Name = "Halo" }, set)
		local hsegs = buildInfinity(halo, 6.5, 0.14, 84, NEON)
		-- floating infinity symbols, orbs, sparkles, nebula clouds
		local deco = {}
		local spots = {
			{ Vector3.new(-6.5, 3.6, 4), 3.4 }, { Vector3.new(7.5, 4.5, 6), 4.2 }, { Vector3.new(-9, -0.5, 8), 3.0 }, { Vector3.new(5.5, -1.6, 2.5), 2.2 },
			{ Vector3.new(-3.6, 6.2, 9), 2.6 }, { Vector3.new(10, 1.6, 12), 3.6 }, { Vector3.new(-12, 4.8, 14), 4.6 },
		}
		for i, s in ipairs(spots) do
			local p = anchorPart(set, STAGE + s[1], "Glyph")
			local bb = inst("BillboardGui", { Size = UDim2.fromScale(s[2], s[2] / 2), LightInfluence = 0, MaxDistance = 3000 }, p)
			pcall(function() bb.Brightness = 2.2 end)
			local r0 = rnd(-18, 18)
			local im = inst("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = IMG.glyph, ImageTransparency = 1, Rotation = r0 }, bb)
			table.insert(deco, { p = p, base = STAGE + s[1], ph = rnd(0, 6.28), im = im, amp = rnd(0.25, 0.55), rot = r0, delay = 0.1 * i })
		end
		local orbs = {
			{ Vector3.new(-4.5, 1.5, 1.5), 0.9, NEON }, { Vector3.new(4.2, 2.6, 2), 0.7, LAV }, { Vector3.new(3.2, -1.2, -1.5), 0.55, NEON },
			{ Vector3.new(-3.4, -1.8, -1.2), 0.6, LAV }, { Vector3.new(-7.5, 1.2, 6), 1.2, NEON }, { Vector3.new(8, 0, 7), 1.0, LAV },
			{ Vector3.new(1.5, 5.8, 5), 0.8, NEON },
		}
		for i, o in ipairs(orbs) do
			local b = part({ Name = "Orb", Shape = Enum.PartType.Ball, Size = Vector3.new(o[2], o[2], o[2]), Material = Enum.Material.Neon, Color = o[3],
				CFrame = CFrame.new(STAGE + o[1]) }, set)
			billboard(b, IMG.glow, o[2] * 4.2, PINK, 0.35, 2)
			if i <= 2 then inst("PointLight", { Color = PINK, Brightness = 1.2, Range = 7 }, b) end
			table.insert(deco, { p = b, base = STAGE + o[1], ph = rnd(0, 6.28), amp = rnd(0.3, 0.7), orb = true })
		end
		local spk = part({ Name = "Sparkles", Size = Vector3.new(26, 14, 14), CFrame = CFrame.new(STAGE + Vector3.new(0, 1.5, 3)), Transparency = 1 }, set)
		emitter(spk, { Shape = Enum.ParticleEmitterShape.Box, Rate = 26, Lifetime = NumberRange.new(1.2, 2.2), Speed = NumberRange.new(0.2, 0.6),
			Size = nsk({ { 0, 0 }, { 0.3, 0.55, 0.2 }, { 1, 0 } }), Color = cs(PURE, LAV), RotSpeed = NumberRange.new(-90, 90) }):Emit(20)
		for i = 1, 5 do
			local p = anchorPart(set, STAGE + Vector3.new(rnd(-22, 22), rnd(-6, 10), rnd(18, 34)), "Wisp")
			billboard(p, (i % 2 == 0) and IMG.wisp_pink or IMG.wisp_ind, rnd(24, 38), PURE, 0.45, 1.3)
		end
		-- camera: Infinity a little left of centre (his name sits top-right), slow push-in from slightly below
		local t0 = T.reveal
		every(function(t)
			if not set.Parent then return false end
			local k = clamp01((t - t0) / 10)
			local dist = lerp(13.5, 10.2, easeOut(k))
			local target = STAGE + Vector3.new(-2.3, -0.2, 0) -- the camera looks along +Z, so -X is screen-right: he sits left of centre
			local pos = target + Vector3.new(0.6, lerp(-0.25, 0.3, k), -dist)
			camCF = CFrame.lookAt(pos, target)
			camFov = 44
			shake = 0
			if av then av.hrp.CFrame = CFrame.new(STAGE + Vector3.new(0, math.sin(t * 1.4) * 0.12, 0)) end
			placeInfinity(hsegs, CFrame.new(STAGE + Vector3.new(0, 1.2, 5.5)) * CFrame.Angles(0, 0, math.sin(t * 0.5) * 0.08), 1 + math.sin(t * 1.3) * 0.03)
			for _, d in ipairs(deco) do
				d.p.CFrame = CFrame.new(d.base + Vector3.new(0, math.sin(t * 1.1 + d.ph) * d.amp, 0))
				if not d.orb then
					local a = clamp01((t - t0 - 0.3 - d.delay) / 0.6)
					d.im.ImageTransparency = 1 - a * (0.85 + 0.1 * math.sin(t * 2 + d.ph))
					d.im.Rotation = d.rot + math.sin(t * 0.7 + d.ph) * 6
				end
			end
			eim.ImageTransparency = 0.25 + 0.08 * math.sin(t * 1.6)
			return true
		end)
	end)

	at(T.reveal, function()
		blackout.BackgroundTransparency = 0
		tween(blackout, 0.6, { BackgroundTransparency = 1 }, Enum.EasingStyle.Sine)
		flash.BackgroundColor3 = LAV
		flash.BackgroundTransparency = 0.4
		tween(flash, 0.9, { BackgroundTransparency = 1 })
		skip.Visible = false
		sound(SND.chord, 0.7, 1)
		sound(SND.chord2, 0.5, 1)
		sound(SND.stinger, 0.55, 1)
		task.delay(0.25, function() if not st.done then sound(SND.chime, 0.45, 1) end end)
		local m = sound(SND.music, 0, 1, true)
		if m then pcall(function() m.TimePosition = 40 end) tween(m, 2.5, { Volume = 0.32 }) end
	end)

	-- the reveal UI (CRK layout): NEW stamp top-left, name banner + tags top-right, ability card, speech box at the bottom
	at(T.reveal + 0.6, function()
		local ui = inst("Frame", { Name = "RevealUI", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 40 }, root)
		local top = inset + 18 * SC
		local margin = 26 * SC
		-- name banner (top-right)
		local banner = inst("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -margin, 0, top), Size = UDim2.fromOffset(560, 176),
			BackgroundTransparency = 1, ZIndex = 41 }, ui)
		local bsc = inst("UIScale", { Scale = SC }, banner)
		local plate = inst("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(540, 112),
			BackgroundColor3 = PURE, BackgroundTransparency = 0.04, ZIndex = 41 }, banner)
		corner(plate, 20)
		stroke(plate, PINK, 3.5, 0)
		inst("UIGradient", { Color = ColorSequence.new(INDL, INDD), Rotation = 90 }, plate)
		inst("ImageLabel", { BackgroundTransparency = 1, Image = IMG.glyph, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.5, 0),
			Size = UDim2.fromOffset(96, 48), ZIndex = 42 }, plate)
		local name = text(plate, { Text = info.blessing, TextSize = 82, Size = UDim2.new(1, -130, 1, 0), Position = UDim2.fromOffset(118, -3),
			TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = false, ZIndex = 43 })
		tstroke(name, PINK, 4, 0)
		inst("UIGradient", { Color = ColorSequence.new(PURE, LAV), Rotation = 90 }, name)
		-- rarity tag (the game's own rarity colour) + a "Blessing" tag
		local rTag = inst("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 124), Size = UDim2.fromOffset(200, 46),
			BackgroundColor3 = rarityColor, ZIndex = 42 }, banner)
		corner(rTag, 23)
		stroke(rTag, PURE, 3, 0)
		local rText = text(rTag, { Text = string.upper(rarity), TextSize = 30, Size = UDim2.fromScale(1, 1), ZIndex = 43, TextWrapped = false })
		tstroke(rText, Color3.new(0, 0, 0), 2, 0.5)
		local bTag = inst("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -214, 0, 124), Size = UDim2.fromOffset(170, 46),
			BackgroundColor3 = WHITE, ZIndex = 42 }, banner)
		corner(bTag, 23)
		stroke(bTag, PINK, 2.5, 0)
		text(bTag, { Text = "BLESSING", TextSize = 26, Size = UDim2.fromScale(1, 1), TextColor3 = IND, ZIndex = 43, TextWrapped = false })
		banner.Position = UDim2.new(1, -margin + 700 * SC, 0, top)
		tween(banner, 0.45, { Position = UDim2.new(1, -margin, 0, top) }, Enum.EasingStyle.Back)
		sound(SND.swoosh, 0.5, 1)

		-- ability card (right, under the banner)
		local card = nil
		if abilityName then
			card = inst("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -margin, 0, top + 186 * SC), Size = UDim2.fromOffset(540, 168),
				BackgroundColor3 = WHITE, BackgroundTransparency = 0.03, ZIndex = 41 }, ui)
			inst("UIScale", { Scale = SC }, card)
			corner(card, 18)
			stroke(card, PINK, 3, 0)
			text(card, { Text = "ABILITY", TextSize = 22, Size = UDim2.fromOffset(200, 26), Position = UDim2.fromOffset(20, 12), TextColor3 = PINK,
				TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = false, ZIndex = 42 })
			if abilityCd then
				text(card, { Text = tostring(abilityCd) .. "s cooldown", TextSize = 20, AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(220, 26),
					Position = UDim2.new(1, -20, 0, 13), TextColor3 = INDL, TextXAlignment = Enum.TextXAlignment.Right, TextWrapped = false, ZIndex = 42 })
			end
			text(card, { Text = abilityName, TextSize = 36, Size = UDim2.new(1, -40, 0, 40), Position = UDim2.fromOffset(20, 38), TextColor3 = IND,
				TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = false, ZIndex = 42 })
			text(card, { Text = abilityDesc or "", TextSize = 22, Size = UDim2.new(1, -40, 0, 78), Position = UDim2.fromOffset(20, 82), TextColor3 = INDD,
				TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Font = Enum.Font.GothamMedium, ZIndex = 42 })
			card.BackgroundTransparency = 1
			for _, d in ipairs(card:GetDescendants()) do
				if d:IsA("TextLabel") then local w = d.TextTransparency d.TextTransparency = 1 task.delay(0.35, function() tween(d, 0.3, { TextTransparency = w }) end)
				elseif d:IsA("UIStroke") then d.Transparency = 1 task.delay(0.35, function() tween(d, 0.3, { Transparency = 0 }) end) end
			end
			task.delay(0.35, function() tween(card, 0.3, { BackgroundTransparency = 0.03 }) end)
		end

		-- NEW stamp (top-left) - only the first time they get this blessing
		if info.isNew then
			task.delay(0.55, function()
				if st.done or not ui.Parent then return end
				local stamp = inst("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, margin + 110 * SC, 0, top + 62 * SC),
					Size = UDim2.fromOffset(210, 104), BackgroundColor3 = PINK, Rotation = -12, ZIndex = 45 }, ui)
				corner(stamp, 22)
				stroke(stamp, PURE, 6, 0)
				inst("UIGradient", { Color = ColorSequence.new(PINK, Color3.fromRGB(190, 40, 200)), Rotation = 90 }, stamp)
				local nt = text(stamp, { Text = "NEW!", TextSize = 70, Size = UDim2.fromScale(1, 1), ZIndex = 46, TextWrapped = false })
				tstroke(nt, INDD, 4, 0)
				local ss = inst("UIScale", { Scale = SC * 3 }, stamp)
				tween(ss, 0.28, { Scale = SC }, Enum.EasingStyle.Back)
				sound(SND.impact, 0.6, 1.3)
				sound(SND.chime, 0.4, 1.25)
				every(function(t)
					if not stamp.Parent then return false end
					stamp.Rotation = -12 + math.sin(t * 3) * 2
					return true
				end)
			end)
		end

		-- speech box (bottom)
		task.delay(0.8, function()
			if st.done or not ui.Parent then return end
			local box = inst("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -24 * SC), Size = UDim2.fromOffset(920, 132),
				BackgroundColor3 = WHITE, ZIndex = 41 }, ui)
			local bsc2 = inst("UIScale", { Scale = SC * 0.85 }, box)
			corner(box, 28)
			stroke(box, IND, 4, 0)
			local tag = inst("Frame", { Position = UDim2.fromOffset(34, -26), Size = UDim2.fromOffset(210, 50), BackgroundColor3 = PINK, ZIndex = 43 }, box)
			corner(tag, 25)
			stroke(tag, PURE, 3, 0)
			local tagT = text(tag, { Text = info.blessing, TextSize = 32, Size = UDim2.fromScale(1, 1), ZIndex = 44, TextWrapped = false })
			tstroke(tagT, INDD, 2, 0.3)
			local line = sceneDef.speech
			local say = text(box, { Text = line, TextSize = 44, Size = UDim2.new(1, -80, 1, -40), Position = UDim2.fromOffset(40, 26), TextColor3 = IND,
				TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 42, MaxVisibleGraphemes = 0 })
			local hint = text(box, { Text = "Tap to continue  \u{25BC}", TextSize = 22, AnchorPoint = Vector2.new(1, 1), Size = UDim2.fromOffset(300, 28),
				Position = UDim2.new(1, -26, 1, -10), TextColor3 = PINK, TextXAlignment = Enum.TextXAlignment.Right, TextTransparency = 1, ZIndex = 42, TextWrapped = false })
			tween(bsc2, 0.3, { Scale = SC }, Enum.EasingStyle.Back)
			local n = utf8.len(line) or #line
			local t1 = now()
			every(function(t)
				if not say.Parent then return false end
				local k = math.floor((t - t1 - 0.2) / 0.045)
				say.MaxVisibleGraphemes = math.clamp(k, 0, n)
				if t > T.tapOk then hint.TextTransparency = 0.15 + 0.35 * (0.5 + 0.5 * math.sin(t * 4)) end
				return true
			end)
		end)
	end)

	-- closing: tap anywhere / click / A button on the reveal; auto-close
	at(T.tapOk, function()
		local tapper = inst("TextButton", { Name = "TapToClose", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 70,
			AutoButtonColor = false }, root)
		tapper.Activated:Connect(close)
	end)
	at(T.autoClose, function() close() end)

	-- SKIP: jump straight to the reveal (so they still see what they got)
	local skipped = false
	local function goSkip()
		local t = now()
		if skipped or st.done or t >= T.reveal - 0.35 then return end
		skipped = true
		skip.Visible = false
		for _, ev in ipairs(st.events) do if ev.t < T.reveal - 0.25 then ev.done = true end end
		pcall(function() if quote.Parent then quote:Destroy() end end)
		clearBuild()
		sound(SND.swoosh, 0.5, 0.9)
		offset = offset + (T.reveal - 0.3 - t)
	end
	skip.Activated:Connect(goSkip)
	table.insert(st.conns, UIS.InputBegan:Connect(function(input)
		local kc = input.KeyCode
		if kc == Enum.KeyCode.ButtonA or kc == Enum.KeyCode.ButtonB or kc == Enum.KeyCode.Return or kc == Enum.KeyCode.KeypadEnter then
			if now() >= T.tapOk then close() else goSkip() end
		end
	end))
end

-- =====================================================================================================================
-- TRIGGER: the server says this player rolled a cutscene blessing (or an owner typed /infinitycutscene)
-- =====================================================================================================================
local preloaded = false
local function preload(maxWait)
	if preloaded then return end
	local list = {}
	for _, id in pairs(IMG) do local im = Instance.new("ImageLabel") im.Image = id table.insert(list, im) end
	for _, id in pairs(SND) do local s = Instance.new("Sound") s.SoundId = id table.insert(list, s) end
	for _, id in pairs(ANIM) do local a = Instance.new("Animation") a.AnimationId = id table.insert(list, a) end
	local done = false
	task.spawn(function()
		pcall(function() ContentProvider:PreloadAsync(list) end)
		done = true
		preloaded = true
	end)
	local t0 = os.clock()
	while not done and os.clock() - t0 < (maxWait or 0) do task.wait(0.1) end
end

-- wait until the roll machine has shown the result (its ResultName reads "<name>!  ·  ..."), then a beat for its banner
local function waitForRollReveal(name, t0)
	local rollGui = pgui:FindFirstChild("RollUI")
	local label = rollGui and rollGui:FindFirstChild("ResultName", true)
	local before = label and label:IsA("TextLabel") and label.Text or nil
	while os.clock() - t0 < 3.6 do
		if label and label.Parent and label.Text ~= before and string.sub(label.Text, 1, #name + 1) == name .. "!" then break end
		if not (rollGui and rollGui.Enabled) and os.clock() - t0 > 0.5 then break end
		task.wait(0.05)
	end
	task.wait(1.25)
end

local function start(info)
	if type(info) ~= "table" or not SCENES[info.blessing] then return end
	if busy then
		pending = function() start(info) end
		return
	end
	busy = true
	local t0 = os.clock()
	task.spawn(function()
		local ok, err = pcall(function()
			if info.source == "roll" then
				task.spawn(preload, 0)
				waitForRollReveal(info.blessing, t0)
			else
				preload(2.5)
			end
			if player:GetAttribute("InRound") then busy = false return end
			run(info)
		end)
		if not ok then
			warn("[SOPRollCutscene] " .. tostring(err))
			if S then abort(S) else busy = false end
		end
	end)
end

local remote = RS:WaitForChild("SOPRollCutscene", 60)
if remote then
	remote.OnClientEvent:Connect(start)
end
-- warm the art in the background so the first cutscene starts sharp
task.delay(20, function() preload(0) end)
