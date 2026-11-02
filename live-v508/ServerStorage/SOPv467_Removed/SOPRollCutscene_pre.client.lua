-- SOPRollCutscene (Tab, Oct 23 2026, SOP Test v466): the blessing DRAW CUTSCENE, client half, v2 (rebuild). ONLY INFINITY for now.
-- v466 rebuilds the visuals, timing, camera, lighting, UI and sound to the owner's Instinct spec (files/game/cutscene/w2/instinct_plan.txt):
--   a letterboxed ~16.5 s cinematic, then the reveal holds until the player taps.
--   Shot 1  0.0-1.0   cold open: true black, letterbox snaps in, sub rumble, one distant star blinks on
--   Shot 2  1.0-6.5   quote card: navy starfield, 3 parallax layers, small faint nebula infinity, quote typed at 17 cps, held
--   Shot 3  6.5-12.5  the charge: Infinity floats in a navy void with drifting asteroid silhouettes; a white-magenta core grows in
--                     his hands (the shot's one hero light); wisps spiral into it; two thin infinity trails orbit; 3 build stages
--   Shot 4 12.5-14.0  the burst: riser cut + 0.3 s silence, 2-frame manga impact frame, starburst + shockwave behind him (he stays a
--                     calm dark silhouette at the centre), 7 asteroid chunks blast out, one hits the lens (crack, shake, 3-frame flash)
--   Shot 5 14.0-16.5  true black, muffled heartbeat, one ember of sound
--   Shot 6 16.5-      reveal: Infinity on a floating obsidian rock, god rays, rising sparkles, planet limb, slow endless push-in;
--                     NEW! (first time only), INFINITY banner, BLESSING + MYTHICAL tags, ability card, typed speech, tap to close
-- The avatar model is used AS-IS (no mesh/material/glow edits): all light comes from external lights and VFX around him.
-- Skip (top-right, from the quote card on) jumps straight to the reveal; a tap on the reveal closes it. Skip, close and every abort
-- (round start, death, leaving) restore camera, controls, game UI, audio, Lighting and its effects exactly as they were.
-- Plumbing kept from v465: the server hook (SOPRollCutsceneServer: RollSpent + hasKit wrap, NEW detection, TRIGGERS), the owner-only
-- /infinitycutscene [old] test command, the roll window closed through its own DP_Close hook and re-opened after.
-- Rarity colour: the roll UI's own Mythical palette (SopUI K.RARITY.MYTHICAL = "pink"), so the tag matches what the roll shows.
-- Art: files/game/cutscene/w2/img + w/img (Tab-made PNGs, uploaded as Images). Sounds: Roblox's free licensed library (APM / ProSoundEffects).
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
local TextService = game:GetService("TextService")

local player = Players.LocalPlayer
local pgui = player:WaitForChild("PlayerGui")

local function A(id) return "rbxassetid://" .. tostring(id) end
local IMG = {
	-- v466 art
	sky = A(129974285130633), starsMid = A(90874508168431), starsDust = A(93564477712260), emblem = A(81610093695912), infTag = A(109527670771290),
	crack = A(127405051694448), rays = A(79261747831756), planet = A(86223480931670),
	-- v465 art kept (the shared glow texture, sparkle, starburst, manga speed lines, shock ring, nebula mist)
	glow = A(119636622719554), sparkle = A(105537376945109), starburst = A(105352719408653), speedlines = A(129836164370282),
	ring = A(78992737277146), mist = A(116720462642790),
}
local SND = { -- Roblox's free licensed library only (APMOfficial / ProSoundEffects), plus Infinity's own in-game hum
	rumble = A(9112795463), -- Hollow Rumble 1 (SFX)
	ambience = A(9119392572), -- Space Presence 1 (SFX)
	drone = A(1839242300), -- Space Drone (APM)
	hum = A(118305543508361), -- Infinity's charge hum (already in the game)
	hum2 = A(9125674129), -- Metallic Glow Constant Deep Ticking Bassy Hum (SFX)
	riser = A(1843490542), -- Critical Mass - SFX Riser 1 (APM)
	suck = A(9120704346), -- Whoosh Deep Booming Blast Reversed At Tail 1 (SFX)
	sub = A(9126009582), -- Subwoofer Impact Deep Rumbling Pops Booming (SFX)
	boom = A(9117876706), -- Power Explosions Big Heavy Searing Boom 2 (SFX)
	sine = A(9043341776), -- SINE BOOM 01 (APM)
	debris = A(9118675035), -- Rocks Dirt Debris Pouring Bursts 1 (SFX)
	whoosh = A(1846396833), -- Space Whoosh (APM)
	glass = A(9114590297), -- Glass Break 1 (SFX)
	clang = A(9119072674), -- Shield Clang (SFX), the glassy ring of the hit
	heart = A(9043365727), -- HEARTBEAT 01 96BPM (APM)
	ember = A(9116395089), -- Magic Glows Soft Clusters Of Chiming Hits 4 (SFX)
	pad = A(1845406070), -- Ethereal Drone (APM)
	choir = A(105763094421280), -- Celestial Bodies Sting (APM)
	harp = A(1840525393), -- Harp Glissando (E) (APM)
	choirLoop = A(1846115874), -- Angel Voices A (APM), quiet loop under the hold
	skip = A(9116412767), -- Magic Swoosh (SFX)
}
local ANIM = { -- Infinity's own animations (his kit uses these)
	hold = A(100404497934003), stance = A(118083339176491), conjure = A(134241357210847),
}

-- palette: the energy is Infinity's own (white light + neon pink-magenta); the environment is deep space navy (never saturated purple)
local PINK = Color3.fromRGB(239, 64, 242)
local MAG = Color3.fromRGB(255, 90, 230)
local LAV = Color3.fromRGB(250, 228, 255)
local PURE = Color3.fromRGB(255, 255, 255)
local STAR = Color3.fromRGB(222, 230, 255)
local NAVY = Color3.fromRGB(5, 7, 20)
local NAVY2 = Color3.fromRGB(10, 13, 34)
local INK = Color3.fromRGB(8, 8, 22)
local ROCK = Color3.fromRGB(44, 42, 56)
local SIL = Color3.fromRGB(11, 11, 19)
local BLACK = Color3.new(0, 0, 0)

local SCENES = {
	Infinity = {
		quote = "Throughout the Galaxies and Universe, I alone am the Infinite one", -- locked text
		quoteLines = { "Throughout the Galaxies and Universe,", "I alone am the Infinite one" }, -- one phrase per line (joined by a space = the quote)
		speech = "The Universe is Infinite.", -- locked text (the owner 5:54 PM)
		name = "INFINITY",
		rig = "Infinity",
	},
}

-- timeline (seconds from the start). 0-16.5 is the active cinematic; the reveal then holds until a tap.
local T = {
	bars = 0.05, star = 0.45, quote = 1.0, typeStart = 1.25, cps = 17, quoteOut = 6.3,
	charge = 6.5, stage2 = 9.0, stage3 = 11.5, cut = 12.5, boom = 12.8, rockGo = 13.25, rockHit = 13.8, black = 14.0,
	reveal = 16.5, ui = 17.3, tapOk = 17.6, speech = 18.3, hardMax = 240,
}
-- exposure (tuning knobs): bloom only catches true emitters (neon lines, the core, the blast), never the white armour
local LOOK = {
	bloomIntensity = 0.4, bloomSize = 16, bloomThreshold = 1.6,
	ambient = Color3.fromRGB(20, 22, 38), outdoor = Color3.fromRGB(14, 16, 30),
	key = 1.0, keyColor = Color3.fromRGB(176, 190, 255), rim = 2.4, rimColor = Color3.fromRGB(255, 70, 228),
	coreMax = 2.2, -- the core's light at full charge (it sits ~1 stud from his chest: higher clips the white armour)
}

local STAGE = Vector3.new(7600, 3200, 7600) -- far from the map; everything here is local to this client
local HS = 600 -- half size of the far star box
local FRONT = Vector3.new(0, 0, -1) -- the avatar faces -Z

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
	local ok, tw = pcall(function()
		return TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	end)
	if ok and tw then tw:Play() return tw end
	for k, v in pairs(props) do pcall(function() o[k] = v end) end
	return nil
end
local function lerp(a, b, x) return a + (b - a) * x end
local function clamp01(x) return math.clamp(x, 0, 1) end
local function smooth(x) x = clamp01(x) return x * x * (3 - 2 * x) end
local function sine(x) x = clamp01(x) return 0.5 - 0.5 * math.cos(x * math.pi) end
local function easeOut(x) x = clamp01(x) return 1 - (1 - x) ^ 3 end
local function easeIn(x) x = clamp01(x) return x ^ 3 end
local function nsk(list) local k = {} for _, v in ipairs(list) do table.insert(k, NumberSequenceKeypoint.new(v[1], v[2], v[3] or 0)) end return NumberSequence.new(k) end
local function cs(a, b) return ColorSequence.new(a, b or a) end
local RNG = Random.new(466)
local function rnd(a, b) return a + RNG:NextNumber() * (b - a) end
local function lem(t, a) -- the infinity curve (lemniscate of Bernoulli)
	local s, c = math.sin(t), math.cos(t)
	local den = 1 + s * s
	return a * c / den, a * s * c / den
end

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
local function bulk(parts, cfs)
	if #parts == 0 then return end
	local ok = pcall(function() workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged) end)
	if not ok then for i, p in ipairs(parts) do p.CFrame = cfs[i] end end
end

-- ================= the screen guis =================
-- gui: full-bleed layers (backdrops, flashes, the letterbox bars on top of them). ui: the UI layer, inside the device safe inset,
-- drawn above the bars, so the bars never cover the reveal UI and notches never overlap it.
local gui = inst("ScreenGui", { Name = "SOPRollCutscene", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 2000,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = false })
pcall(function() gui.ScreenInsets = Enum.ScreenInsets.None end)
gui:SetAttribute("PanelHudKeep", true)
gui.Parent = pgui
local ui = inst("ScreenGui", { Name = "SOPRollCutsceneUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 2001,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = false })
pcall(function() ui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets end)
ui:SetAttribute("PanelHudKeep", true)
ui.Parent = pgui

local hud = nil
task.spawn(function()
	local okPH, PanelHud = pcall(function() return require(RS:WaitForChild("PanelHud", 10)) end)
	if okPH and type(PanelHud) == "table" and PanelHud.new then
		local ok, h = pcall(function() return PanelHud.new(gui) end)
		if ok then hud = h end
	end
end)
local SopUI = nil
task.spawn(function()
	local ok, K = pcall(function() return require(RS:WaitForChild("SopUI", 10)) end)
	if ok and type(K) == "table" then SopUI = K end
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
		task.delay(20, function() if s and s.Parent then s:Destroy() end end)
	end
	return s
end
local function silenceAll(st, fade)
	if not st.soundFolder then return end
	for _, s in ipairs(st.soundFolder:GetChildren()) do
		if s:IsA("Sound") then
			if fade and fade > 0 then
				tween(s, fade, { Volume = 0 })
				task.delay(fade + 0.05, function() pcall(function() s:Stop() end) end)
			else
				pcall(function() s:Stop() end)
			end
		end
	end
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
	pcall(function() if st.revealSet then st.revealSet:Destroy() end end)
	pcall(function() if st.soundFolder then st.soundFolder:Destroy() end end)
	st.soundFolder = nil
	-- Lighting properties (only values that are still ours go back) and the Lighting effects we switched off
	if st.light then
		for k, v in pairs(st.light) do pcall(function() if Lighting[k] == st.lightSet[k] then Lighting[k] = v end end) end
		st.light = nil
	end
	for _, e in ipairs(st.effectsOff or {}) do pcall(function() e.o[e.prop] = e.was end) end
	st.effectsOff = {}
	-- game audio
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
	-- controls
	if st.touchWas ~= nil then pcall(function() GuiService.TouchControlsEnabled = st.touchWas end) st.touchWas = nil end
	if st.controls then pcall(function() st.controls:Enable() end) st.controls = nil end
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
	pcall(function() if st.uiRoot then st.uiRoot:Destroy() end end)
	gui.Enabled = false
	ui.Enabled = false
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

-- ================= world builders =================
-- far layer: a big box of inward-facing star walls (deep navy, cold white stars), slowly turning
local function buildSkyBox(st, parent)
	local faces = {
		{ dir = Vector3.new(1, 0, 0), face = Enum.NormalId.Left, rot = 0 },
		{ dir = Vector3.new(-1, 0, 0), face = Enum.NormalId.Right, rot = 90 },
		{ dir = Vector3.new(0, 0, 1), face = Enum.NormalId.Front, rot = 180 },
		{ dir = Vector3.new(0, 0, -1), face = Enum.NormalId.Back, rot = 270 },
		{ dir = Vector3.new(0, 1, 0), face = Enum.NormalId.Bottom, rot = 0 },
		{ dir = Vector3.new(0, -1, 0), face = Enum.NormalId.Top, rot = 180 },
	}
	st.sky = { parts = {}, offs = {} }
	for _, f in ipairs(faces) do
		local big = HS * 2 + 8
		local size
		if f.dir.X ~= 0 then size = Vector3.new(1, big, big) elseif f.dir.Y ~= 0 then size = Vector3.new(big, 1, big) else size = Vector3.new(big, big, 1) end
		local w = part({ Name = "Sky", Size = size, CFrame = CFrame.new(STAGE + f.dir * HS), Transparency = 1 }, parent)
		local sg = inst("SurfaceGui", { Face = f.face, LightInfluence = 0, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
			CanvasSize = Vector2.new(1024, 1024), ClipsDescendants = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, w)
		pcall(function() sg.Brightness = 1 end)
		inst("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = NAVY, BorderSizePixel = 0 }, sg)
		inst("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1, Image = IMG.sky, Rotation = f.rot, ZIndex = 2 }, sg)
		table.insert(st.sky.parts, w)
		table.insert(st.sky.offs, CFrame.new(f.dir * HS))
	end
end

-- mid stars + near dust: particles locked to a turning part (cheap: a handful of emitters, re-emitted, never rebuilt)
local function starShell(parent, radius, count, sizeA, sizeB, transp, volume)
	local p = part({ Name = "Stars", Shape = Enum.PartType.Ball, Size = Vector3.new(radius * 2, radius * 2, radius * 2), Transparency = 1,
		CFrame = CFrame.new(STAGE) }, parent)
	local e = inst("ParticleEmitter", {
		Texture = IMG.glow, LightEmission = 1, LightInfluence = 0, Rate = count / 18, Lifetime = NumberRange.new(14, 20),
		Speed = NumberRange.new(0), LockedToPart = true, Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = volume and Enum.ParticleEmitterShapeStyle.Volume or Enum.ParticleEmitterShapeStyle.Surface,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, (sizeA + sizeB) / 2, (sizeB - sizeA) / 2), NumberSequenceKeypoint.new(1, (sizeA + sizeB) / 2, (sizeB - sizeA) / 2) }),
		Transparency = nsk({ { 0, 1 }, { 0.06, transp }, { 0.94, transp }, { 1, 1 } }), Color = cs(STAR),
	}, p)
	pcall(function() e.Brightness = 1.3 end)
	pcall(function() e:Emit(count) end)
	return p, e
end

-- a faceted asteroid chunk: a few rotated blocks overlapping (reads as a real broken rock, not a ball)
local function makeRock(parent, R, color, mat, seed, n)
	local rr = Random.new(seed)
	local function r(a, b) return a + rr:NextNumber() * (b - a) end
	local rock = { parts = {}, offs = {}, R = R }
	for i = 1, n or 4 do
		local sz = Vector3.new(R * r(1.05, 1.6), R * r(0.85, 1.3), R * r(0.95, 1.5))
		local off = CFrame.new(r(-0.3, 0.3) * R, r(-0.25, 0.25) * R, r(-0.3, 0.3) * R) * CFrame.Angles(r(0, 6.28), r(0, 6.28), r(0, 6.28))
		local k = r(0.85, 1.12)
		local c = Color3.new(math.clamp(color.R * k, 0, 1), math.clamp(color.G * k, 0, 1), math.clamp(color.B * k, 0, 1))
		local p = part({ Name = "Rock", Size = sz, Color = c, Material = mat or Enum.Material.Slate, CFrame = CFrame.new(STAGE - Vector3.new(0, 500, 0)) }, parent)
		table.insert(rock.parts, p)
		table.insert(rock.offs, off)
	end
	rock.spin = Vector3.new(r(-1, 1), r(-1, 1), r(-1, 1) + 0.01).Unit
	rock.spinRate = r(0.2, 0.7)
	rock.cf = CFrame.new(STAGE - Vector3.new(0, 500, 0))
	return rock
end
local function queueRock(rock, cf, parts, cfs)
	rock.cf = cf
	for i, p in ipairs(rock.parts) do
		table.insert(parts, p)
		table.insert(cfs, cf * rock.offs[i])
	end
end
local function setRockVisible(rock, on)
	for _, p in ipairs(rock.parts) do p.Transparency = on and 0 or 1 end
end

-- a pre-built thin trail head (an invisible mover carrying a Trail); moved by CFrame each frame, never rebuilt
local function trailHead(parent, width, life, c0, c1, t0, bright)
	local p = part({ Name = "TrailHead", Size = Vector3.new(0.1, 0.1, 0.1), Transparency = 1, CFrame = CFrame.new(STAGE - Vector3.new(0, 500, 0)) }, parent)
	local a0 = inst("Attachment", { Position = Vector3.new(0, width / 2, 0) }, p)
	local a1 = inst("Attachment", { Position = Vector3.new(0, -width / 2, 0) }, p)
	local tr = inst("Trail", { Attachment0 = a0, Attachment1 = a1, Lifetime = life, MinLength = 0.02, FaceCamera = true, LightEmission = 1,
		LightInfluence = 0, Color = ColorSequence.new(c0, c1), Transparency = nsk({ { 0, t0 or 0.1 }, { 0.7, 0.7 }, { 1, 1 } }),
		WidthScale = nsk({ { 0, 1 }, { 1, 0.15 } }), Enabled = false }, p)
	pcall(function() tr.Brightness = bright or 1.4 end)
	return { p = p, tr = tr }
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
local function billboard(parent, img, size, color, transp, bright, alwaysOnTop)
	local bb = inst("BillboardGui", { Size = UDim2.fromScale(size, size), LightInfluence = 0, AlwaysOnTop = alwaysOnTop == true,
		MaxDistance = 5000, ResetOnSpawn = false }, parent)
	pcall(function() bb.Brightness = bright or 1 end)
	local im = inst("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = img, ImageColor3 = color or PURE,
		ImageTransparency = transp or 0 }, bb)
	return bb, im
end
local function anchorPart(parent, pos, name)
	return part({ Name = name or "Anchor", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.new(pos) }, parent)
end
local function spot(parent, pos, at, color, bright, range, angle)
	local p = part({ Name = "Light", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.lookAt(pos, at) }, parent)
	local l = inst("SpotLight", { Color = color, Brightness = bright, Range = range, Angle = angle or 60, Face = Enum.NormalId.Front, Shadows = false }, p)
	return l, p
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
	for k, other in pairs(av.tracks) do if other and k ~= key then pcall(function() other:Stop(fade or 0.3) end) end end
	pcall(function()
		tr.Looped = looped == true
		tr.Priority = Enum.AnimationPriority.Action4
		tr:Play(fade or 0.3, 1, speed or 1)
	end)
	return tr
end

-- ================= 2D helpers =================
local function full(parent, props)
	local f = inst("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundColor3 = BLACK }, parent)
	for k, v in pairs(props or {}) do f[k] = v end
	return f
end
local function text(parent, props)
	local t = inst("TextLabel", { BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextColor3 = PURE, TextScaled = false,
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
local function textWidth(s, size, font)
	local ok, v = pcall(function() return TextService:GetTextSize(s, size, font, Vector2.new(10000, 1000)).X end)
	return (ok and type(v) == "number") and v or (#s * size * 0.8)
end
local function mythicColors()
	local cols = { Color3.fromRGB(255, 163, 210), Color3.fromRGB(255, 111, 181), Color3.fromRGB(226, 64, 143) } -- SopUI pink (Mythical)
	pcall(function()
		if SopUI and SopUI.cols3 and SopUI.RARITY then
			local c = SopUI.cols3(SopUI.RARITY.MYTHICAL or "pink")
			if type(c) == "table" and typeof(c[1]) == "Color3" then cols = c end
		end
	end)
	return cols
end

-- =====================================================================================================================
-- THE CUTSCENE
-- =====================================================================================================================
local function run(info)
	local sceneDef = SCENES[info.blessing]
	if not sceneDef then busy = false return end
	local st = { conns = {}, trash = {}, ups = {}, events = {}, ducked = {}, effectsOff = {}, info = info, done = false }
	S = st
	local clockStart = os.clock()
	local offset = 0
	local function now() return os.clock() - clockStart + offset end
	local QUAL = 1
	pcall(function() if SopUI and SopUI.lowGfx and SopUI.lowGfx() then QUAL = 0.6 end end)
	local reduced = player:GetAttribute("ReducedMotion") == true

	-- the reveal's data, read from the game's own tables
	local rarity = info.rarity or "MYTHICAL"
	pcall(function()
		local C = require(RS:WaitForChild("BlessingCatalog", 3))
		local b = C.get(info.blessing)
		if b and b.rarity then rarity = b.rarity end
	end)
	local abilityName, abilityDesc, abilityCd = nil, nil, nil
	pcall(function()
		local KA = require(RS:WaitForChild("KitAbilities", 3))
		local d = KA[info.blessing]
		if type(d) == "table" then abilityName, abilityDesc, abilityCd = d.name, d.desc, d.cooldown end
	end)

	-- ---------- the two GUI roots ----------
	local root = inst("Frame", { Name = "Root", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui)
	st.root = root
	local uiRoot = inst("Frame", { Name = "UIRoot", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, ui)
	st.uiRoot = uiRoot
	local vp = viewport()
	local aspect = vp.X / math.max(vp.Y, 1)
	local barFrac = aspect >= 2.15 and 0.095 or 0.11 -- tall phones (20:9 and up) get thinner bars
	local barPx = math.floor(vp.Y * barFrac + 0.5)
	st.barFrac = barFrac
	-- full-bleed layer order (ZIndex): backdrops 2-12, quote text 13, manga/flash 15-17, black 18, letterbox bars 20
	local blackout = full(root, { Name = "Black", ZIndex = 18, BackgroundTransparency = 0 })
	local flash = full(root, { Name = "Flash", ZIndex = 17, BackgroundColor3 = PURE, BackgroundTransparency = 1 })
	local bars = {}
	for i = 1, 2 do
		bars[i] = inst("Frame", { Name = i == 1 and "BarTop" or "BarBottom", BackgroundColor3 = BLACK, BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, 0), ZIndex = 20, AnchorPoint = Vector2.new(0, i == 1 and 0 or 1), Position = UDim2.fromScale(0, i == 1 and 0 or 1) }, root)
	end
	st.bars = bars

	-- the middle band between the bars, in the UI layer's own (safe-inset) space
	local band = inst("Frame", { Name = "Band", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, uiRoot)
	local function layoutBand()
		local top, h = barPx, vp.Y - 2 * barPx
		pcall(function()
			local ap = ui.AbsolutePosition
			local as = ui.AbsoluteSize
			if as.Y > 10 then
				top = math.max(0, barPx - ap.Y)
				h = math.min(as.Y - top, (vp.Y - barPx) - ap.Y - top)
			end
		end)
		band.Position = UDim2.new(0, 0, 0, top)
		band.Size = UDim2.new(1, 0, 0, math.max(h, 100))
		return h
	end
	local bandH = layoutBand()
	local SC = math.clamp(math.min(vp.X / 1280, bandH / 520), 0.45, 1.5)

	-- skip button: small, top-right, from the quote card on (it sits in the top bar, inside the safe inset)
	local skipH = math.clamp(barPx - 12, 26, 42)
	local skip = inst("TextButton", { Name = "Skip", AutoButtonColor = true, Text = "SKIP  \u{203A}", Font = Enum.Font.GothamBold,
		TextColor3 = PURE, TextSize = math.floor(skipH * 0.46), BackgroundColor3 = BLACK, BackgroundTransparency = 0.35,
		AnchorPoint = Vector2.new(1, 0.5), Size = UDim2.fromOffset(math.floor(skipH * 2.6), skipH), ZIndex = 80, Visible = false }, uiRoot)
	corner(skip, math.floor(skipH / 2))
	stroke(skip, PURE, 1.2, 0.6)
	pcall(function()
		local ap = ui.AbsolutePosition
		skip.Position = UDim2.new(1, -12, 0, math.max(skipH / 2 + 4, barPx / 2 - ap.Y))
	end)
	if skip.Position == UDim2.new() then skip.Position = UDim2.new(1, -12, 0, math.max(skipH / 2 + 4, barPx / 2)) end

	-- ---------- world / camera / lighting ----------
	local world = inst("Model", { Name = "SOPRollCutsceneStage" }, workspace)
	st.world = world
	st.soundFolder = inst("Folder", { Name = "SOPRollCutsceneSounds" }, SoundService)
	pcall(function()
		for _, g in ipairs(SoundService:GetDescendants()) do
			if g:IsA("SoundGroup") then
				if g.Name == "SOP_SFX" then st.sfxGroup = g end
				if g.Name == "SOP_Music" or g.Name == "SOP_Ambience" then
					table.insert(st.ducked, { g = g, was = g.Volume, set = 0 }) -- the game's music/ambience go quiet for the designed sound
				end
			end
		end
	end)

	local cam = workspace.CurrentCamera
	st.cam = { ctype = cam.CameraType, subject = cam.CameraSubject, fov = cam.FieldOfView, cf = cam.CFrame }
	-- post effects on the camera (this client only); removed in restoreWorld
	local bloom = inst("BloomEffect", { Name = "SOPRollCutsceneBloom", Intensity = LOOK.bloomIntensity, Size = LOOK.bloomSize,
		Threshold = LOOK.bloomThreshold, Enabled = false }, cam)
	local cc = inst("ColorCorrectionEffect", { Name = "SOPRollCutsceneCC", Brightness = 0, Contrast = 0.06, Saturation = 0,
		TintColor = Color3.fromRGB(246, 247, 255), Enabled = false }, cam)
	local blur = inst("BlurEffect", { Name = "SOPRollCutsceneBlur", Size = 0, Enabled = false }, cam)
	table.insert(st.trash, bloom)
	table.insert(st.trash, cc)
	table.insert(st.trash, blur)
	st.cc = cc

	local camCF = CFrame.lookAt(STAGE + Vector3.new(0, 1, -12), STAGE)
	local camFov = 50
	local shake = 0
	local sceneOn = false
	local function setCam(cf, fov) camCF = cf if fov then camFov = fov end end
	local function setShake(v) shake = v end

	-- one place sets the space lighting; everything it changes is remembered and put back on restore
	local function enterWorld()
		if st.done or sceneOn then return end
		sceneOn = true
		st.light = {}
		st.lightSet = {
			Brightness = 0, Ambient = LOOK.ambient, OutdoorAmbient = LOOK.outdoor, ExposureCompensation = 0,
			ColorShift_Top = BLACK, ColorShift_Bottom = BLACK, FogStart = 100000, FogEnd = 100000,
			EnvironmentDiffuseScale = 0, EnvironmentSpecularScale = 0.1,
		}
		for k, v in pairs(st.lightSet) do
			local ok, was = pcall(function() return Lighting[k] end)
			if ok then
				st.light[k] = was
				pcall(function() Lighting[k] = v end)
				pcall(function() st.lightSet[k] = Lighting[k] end) -- the value as stored (float rounding)
			end
		end
		-- the game's own Lighting effects (its bloom, colour grade, sun rays, blur, depth of field) and sky bodies are switched off
		-- while the cutscene owns the screen, so they never stack with ours; each goes back to exactly what it was
		local function off(o, prop, v)
			local ok, was = pcall(function() return o[prop] end)
			if ok and was ~= v then
				table.insert(st.effectsOff, { o = o, prop = prop, was = was })
				pcall(function() o[prop] = v end)
			end
		end
		for _, e in ipairs(Lighting:GetChildren()) do
			if e:IsA("PostEffect") then off(e, "Enabled", false)
			elseif e:IsA("Sky") then off(e, "CelestialBodiesShown", false)
			elseif e:IsA("Atmosphere") then off(e, "Density", 0) off(e, "Haze", 0) off(e, "Glare", 0) end
		end
		pcall(function()
			local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds")
			if clouds then off(clouds, "Enabled", false) end
		end)
		bloom.Enabled = true
		cc.Enabled = true
	end
	st.enterWorld = enterWorld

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
					local k = shake * (reduced and 0.3 or 1)
					sh = CFrame.Angles(math.noise(t * 31, 1.7) * 0.05 * k, math.noise(t * 29, 5.3) * 0.05 * k, math.noise(t * 23, 9.1) * 0.03 * k)
						* CFrame.new(math.noise(t * 37, 2.2) * 0.3 * k, math.noise(t * 41, 7.7) * 0.3 * k, 0)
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

	-- hide the rest of the game UI, close the roll window through its own hook (re-opened at the end), park the controls
	gui.Enabled = true
	ui.Enabled = true
	if hud then local ok = pcall(function() hud:hide() end) st.hudHidden = ok end
	local rollGui = pgui:FindFirstChild("RollUI")
	if info.source == "roll" and rollGui and rollGui:IsA("ScreenGui") and rollGui.Enabled then
		st.rollGui = rollGui
		pcall(function() rollGui:SetAttribute("DP_Close", os.clock()) end)
		task.delay(0.6, function() if not st.done and rollGui.Enabled then pcall(function() rollGui.Enabled = false end) end end)
	end
	for _, d in ipairs(st.ducked) do pcall(function() d.g.Volume = d.set end) end
	pcall(function() st.touchWas = GuiService.TouchControlsEnabled GuiService.TouchControlsEnabled = false end)
	pcall(function()
		local ps = player:FindFirstChild("PlayerScripts")
		local pm = ps and ps:FindFirstChild("PlayerModule")
		if pm then
			local controls = require(pm):GetControls()
			if controls then controls:Disable() st.controls = controls end
		end
	end)

	-- =================================================================================================================
	-- SHOT 1 - COLD OPEN (0-1 s): true black, the letterbox snaps in, a barely audible sub rumble, one distant star blinks on
	-- =================================================================================================================
	at(T.bars, function()
		for _, b in ipairs(bars) do tween(b, 0.35, { Size = UDim2.new(1, 0, barFrac, 0) }, Enum.EasingStyle.Quart) end
		st.rumble = sound(SND.rumble, 0, 1, true)
		if st.rumble then tween(st.rumble, 1.0, { Volume = 0.22 }) end
	end)
	local quote = full(root, { Name = "Quote", ZIndex = 2, BackgroundColor3 = NAVY, BackgroundTransparency = 1 })
	st.quote = quote
	local firstStar = inst("ImageLabel", { Name = "FirstStar", BackgroundTransparency = 1, Image = IMG.glow, ImageColor3 = STAR,
		ImageTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.68, 0.33), Size = UDim2.fromOffset(14, 14), ZIndex = 19 }, root)
	at(T.star, function()
		tween(firstStar, 0.25, { ImageTransparency = 0.05, Size = UDim2.fromOffset(18, 18) })
		task.delay(0.3, function() if firstStar.Parent then tween(firstStar, 0.4, { Size = UDim2.fromOffset(11, 11), ImageTransparency = 0.25 }) end end)
	end)

	-- =================================================================================================================
	-- SHOT 2 - QUOTE CARD (1.0-6.5 s): navy starfield in 3 parallax layers, a small faint nebula infinity, the quote typed + held
	-- =================================================================================================================
	inst("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(3, 4, 12)),
		ColorSequenceKeypoint.new(0.55, NAVY2), ColorSequenceKeypoint.new(1, Color3.fromRGB(4, 5, 15)) }) }, quote)
	local layers = {}
	local function starLayer(img, tile, transp, vx, vy, z)
		local l = inst("ImageLabel", { BackgroundTransparency = 1, Image = img, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(tile, tile),
			Size = UDim2.new(1, tile * 2, 1, tile * 2), Position = UDim2.fromOffset(-tile, -tile), ImageTransparency = 1, ZIndex = z }, quote)
		table.insert(layers, { l = l, tile = tile, vx = vx, vy = vy, tr = transp })
		return l
	end
	starLayer(IMG.sky, 512, 0.35, -5, -1.5, 3) -- far: dense faint stars on navy
	starLayer(IMG.starsMid, 320, 0.1, -13, -4, 4) -- mid
	starLayer(IMG.starsDust, 460, 0.35, -30, -9, 6) -- near dust
	-- the small, faint, nebula-filled infinity behind the text (never the brightest thing on screen)
	local emblem = inst("ImageLabel", { Name = "Emblem", BackgroundTransparency = 1, Image = IMG.emblem, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.3, 0.3), ImageTransparency = 1, ZIndex = 7 }, quote)
	inst("UIAspectRatioConstraint", { AspectRatio = 2 }, emblem)
	-- the energy language starts here: faint white-magenta wisps drifting in toward the centre
	local wisps2d = {}
	for i = 1, 5 do
		local ang = (i / 5) * math.pi * 2 + 0.4
		local w = inst("ImageLabel", { Name = "Wisp", BackgroundTransparency = 1, Image = IMG.glow, ImageColor3 = (i % 2 == 0) and PURE or MAG,
			AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(math.floor(150 * SC + 60), math.floor(8 * SC + 4)),
			ImageTransparency = 1, Rotation = math.deg(ang), ZIndex = 8 }, quote)
		table.insert(wisps2d, { l = w, ang = ang, r0 = rnd(0.42, 0.55), speed = rnd(0.018, 0.03), ph = rnd(0, 1) })
	end
	-- the quote: white, heavy spaced display font, one phrase per line, faint magenta glow
	local lines = sceneDef.quoteLines
	local qFont = Enum.Font.Michroma
	local qSize = 48
	do
		local widest = 0
		for _, ln in ipairs(lines) do widest = math.max(widest, textWidth(ln, 48, qFont)) end
		qSize = math.floor(math.clamp(48 * (vp.X * 0.86) / math.max(widest, 1), 16, 56) * 1) -- fit the longest line to 86% of the width
		qSize = math.min(qSize, math.floor((vp.Y * (1 - 2 * barFrac)) * 0.13))
	end
	local qLabels = {}
	local lineGap = math.floor(qSize * 1.55)
	for i, ln in ipairs(lines) do
		local y = 0.5 + ((i - 1) - (#lines - 1) / 2) * lineGap / math.max(vp.Y, 1)
		local glowL = text(quote, { Name = "QuoteGlow" .. i, Text = ln, Font = qFont, TextSize = qSize, TextColor3 = MAG, TextTransparency = 0.82,
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, y), Size = UDim2.new(1, -24, 0, lineGap), TextWrapped = false,
			ZIndex = 12, MaxVisibleGraphemes = 0 })
		tstroke(glowL, MAG, math.max(2, qSize * 0.12), 0.86)
		local l = text(quote, { Name = "QuoteLine" .. i, Text = ln, Font = qFont, TextSize = qSize, TextColor3 = PURE, TextTransparency = 0,
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, y), Size = UDim2.new(1, -24, 0, lineGap), TextWrapped = false,
			ZIndex = 13, MaxVisibleGraphemes = 0 })
		tstroke(l, PINK, 1.2, 0.55)
		table.insert(qLabels, { l = l, g = glowL, n = utf8.len(ln) or #ln })
	end
	st.qLabels = qLabels

	at(T.quote, function()
		quote.BackgroundTransparency = 0
		for _, L in ipairs(layers) do tween(L.l, 0.8, { ImageTransparency = L.tr }) end
		tween(emblem, 1.4, { ImageTransparency = 0.82 })
		tween(firstStar, 1.0, { ImageTransparency = 0.5 })
		blackout.BackgroundTransparency = 1
		skip.Visible = true
		st.amb = sound(SND.ambience, 0, 1, true)
		if st.amb then tween(st.amb, 1.5, { Volume = 0.32 }) end
		st.drone = sound(SND.drone, 0.04, 0.9, true)
	end)
	every(function(t)
		if t < T.quote then return true end
		if t > T.charge + 0.05 or not quote.Parent then return false end
		local k = t - T.quote
		for _, L in ipairs(layers) do
			local x = (k * L.vx) % L.tile
			local y = (k * L.vy) % L.tile
			L.l.Position = UDim2.fromOffset(-L.tile + x, -L.tile + y)
		end
		emblem.Size = UDim2.fromScale(0.3 + 0.012 * math.sin(k * 0.9), 0.3 + 0.012 * math.sin(k * 0.9))
		-- the drone rises slowly under the line
		if st.drone then
			local u = clamp01(k / (T.charge - T.quote))
			st.drone.Volume = lerp(0.04, 0.4, u)
			st.drone.PlaybackSpeed = lerp(0.9, 1.0, u)
		end
		-- typing: letter by letter at ~17 characters a second across both lines, then the hold (only the stars move)
		local n = math.floor(math.max(0, t - T.typeStart) * T.cps)
		for _, q in ipairs(qLabels) do
			local m = math.clamp(n, 0, q.n)
			q.l.MaxVisibleGraphemes = m
			q.g.MaxVisibleGraphemes = m
			n = n - q.n
		end
		-- wisps drift in; in the last beat they rush to the centre (into the next shot)
		local rush = easeIn(clamp01((t - (T.quoteOut - 0.35)) / 0.55))
		for _, w in ipairs(wisps2d) do
			local life = (k * w.speed + w.ph) % 1
			local r = w.r0 * (1 - life * 0.35) * (1 - rush)
			local a = w.ang + life * 0.6
			w.l.Position = UDim2.fromScale(0.5 + math.cos(a) * r * 0.9, 0.5 + math.sin(a) * r * 1.2)
			w.l.Rotation = math.deg(a) + 90
			local fade = math.sin(life * math.pi)
			w.l.ImageTransparency = 1 - (0.28 * fade + 0.5 * rush) * clamp01(k / 1.2)
		end
		return true
	end)
	at(T.quoteOut, function()
		for _, q in ipairs(qLabels) do tween(q.l, 0.2, { TextTransparency = 1 }) tween(q.g, 0.2, { TextTransparency = 1 }) end
		tween(emblem, 0.2, { ImageTransparency = 1 })
		tween(firstStar, 0.2, { ImageTransparency = 1 })
		tween(blackout, 0.2, { BackgroundTransparency = 0 })
	end)

	-- =================================================================================================================
	-- the 3D sets are pre-built now (behind the black), so nothing is created mid-shot
	-- =================================================================================================================
	local env = inst("Folder", { Name = "Space" }, world) -- shared by the charge and the reveal: far box, mid stars, near dust, silhouettes
	buildSkyBox(st, env)
	local midShell, midEm = starShell(env, 130, math.floor(60 * QUAL), 0.35, 0.75, 0.15, false)
	local dustShell, dustEm = starShell(env, 26, math.floor(26 * QUAL), 0.05, 0.12, 0.45, true)
	local spinFar, spinMid, spinDust = 0, 0, 0
	local spinBoost = 0
	-- asteroid silhouettes (black, drifting, for parallax): 2 foreground, the rest behind
	local sils = {}
	local silDefs = {
		{ 20, 6.5, 0.8, 1.4 }, { 21, -5.8, 2.4, 1.1 }, -- foreground: above / below the eye line
		{ 38, 3, 0.4, 3.2 }, { 46, -7, 1.6, 4.5 }, { 55, 9, 2.9, 3.6 }, { 64, -2, 3.9, 6.0 }, { 72, 14, 5.1, 5.2 },
		{ 85, -12, 0.2, 7.5 }, { 95, 4, 4.6, 6.8 },
	}
	for i, d in ipairs(silDefs) do
		local rock = makeRock(env, d[4], SIL, Enum.Material.SmoothPlastic, 700 + i, 4)
		rock.home = STAGE + Vector3.new(math.cos(d[3]) * d[1], d[2], math.sin(d[3]) * d[1])
		rock.vel = Vector3.new(rnd(-1, 1), rnd(-0.3, 0.3), rnd(-1, 1)).Unit * rnd(0.5, 1.4)
		rock.rot = CFrame.Angles(rnd(0, 6), rnd(0, 6), rnd(0, 6))
		rock.push = Vector3.zero
		table.insert(sils, rock)
	end
	local function driftSpace(t, dt, parts, cfs)
		spinFar = spinFar + dt * math.rad(0.35 + spinBoost * 4)
		spinMid = spinMid + dt * math.rad(1.2 + spinBoost * 30)
		spinDust = spinDust - dt * math.rad(4 + spinBoost * 60)
		local farCF = CFrame.new(STAGE) * CFrame.fromAxisAngle(Vector3.new(0.25, 1, 0.15).Unit, spinFar)
		for i, w in ipairs(st.sky.parts) do table.insert(parts, w) table.insert(cfs, farCF * st.sky.offs[i]) end
		table.insert(parts, midShell) table.insert(cfs, CFrame.new(STAGE) * CFrame.fromAxisAngle(Vector3.new(0.1, 1, -0.2).Unit, spinMid))
		table.insert(parts, dustShell) table.insert(cfs, CFrame.new(STAGE) * CFrame.fromAxisAngle(Vector3.new(-0.3, 1, 0.1).Unit, spinDust))
		for _, r in ipairs(sils) do
			r.push = r.push * math.max(0, 1 - dt * 0.6)
			r.home = r.home + (r.vel + r.push) * dt
			queueRock(r, CFrame.new(r.home) * r.rot * CFrame.fromAxisAngle(r.spin, t * 0.25), parts, cfs)
		end
	end

	-- the space layers drift for the whole cutscene (charge, burst and reveal)
	every(function(t, dt)
		if t < T.charge - 0.1 then return true end
		local parts, cfs = {}, {}
		driftSpace(t, dt, parts, cfs)
		bulk(parts, cfs)
		return true
	end)

	local charge = inst("Folder", { Name = "Charge" }, world)
	local av = buildAvatar(st, sceneDef)
	local center = STAGE
	local function chest() return (av and av.hrp.Position or STAGE) + Vector3.new(0, 0.6, 0) end
	local function handsPos()
		if av and av.ra and av.la and av.ra.Parent and av.la.Parent then
			local a = (av.ra.CFrame * CFrame.new(0, -1.05, 0)).Position
			local b = (av.la.CFrame * CFrame.new(0, -1.05, 0)).Position
			local m = (a + b) / 2
			if (m - chest()).Magnitude < 4 then return m + FRONT * 0.35 end
		end
		return chest() + FRONT * 1.4 - Vector3.new(0, 0.3, 0)
	end
	-- lights: a dim cool key from the front, magenta rims from behind; the core becomes the hero light
	local key = spot(charge, center + Vector3.new(-2.5, 4.5, -8), center, LOOK.keyColor, LOOK.key * 0.7, 18, 55)
	local rimA = spot(charge, center + Vector3.new(3.6, 2.2, 4.6), center + Vector3.new(0, 0.5, 0), LOOK.rimColor, LOOK.rim, 13, 65)
	local rimB = spot(charge, center + Vector3.new(-3.8, 1.2, 4.2), center + Vector3.new(0, 0.5, 0), LOOK.rimColor, LOOK.rim * 0.7, 13, 65)
	-- the core (the visual anchor): a tiny white-hot ball, a magenta glow, and the shot's one real light
	local coreP = part({ Name = "Core", Shape = Enum.PartType.Ball, Size = Vector3.new(0.12, 0.12, 0.12), Material = Enum.Material.Neon,
		Color = Color3.fromRGB(255, 236, 252), Transparency = 1, CFrame = CFrame.new(STAGE - Vector3.new(0, 500, 0)) }, charge)
	local coreGlow, coreGlowIm = billboard(coreP, IMG.glow, 1, MAG, 1, 1.4)
	local coreHot, coreHotIm = billboard(coreP, IMG.glow, 0.5, PURE, 1, 2)
	local coreLight = inst("PointLight", { Color = Color3.fromRGB(255, 160, 240), Brightness = 0, Range = 8, Shadows = false }, coreP)
	local suckP = part({ Name = "Suck", Size = Vector3.new(10, 10, 10), Shape = Enum.PartType.Ball, Transparency = 1, CFrame = CFrame.new(STAGE - Vector3.new(0, 500, 0)) }, charge)
	local suck = emitter(suckP, { Shape = Enum.ParticleEmitterShape.Sphere, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward, Speed = NumberRange.new(5.5, 6.5), Lifetime = NumberRange.new(0.8, 0.85),
		Size = nsk({ { 0, 0.16 }, { 1, 0.02 } }), Transparency = nsk({ { 0, 1 }, { 0.2, 0.15 }, { 1, 0.4 } }), Color = cs(PURE, MAG) })
	-- the wisps (the same energy language as the quote card): thin trails spiralling into the core
	local wisps = {}
	for i = 1, 6 do
		local h = trailHead(charge, 0.16, 0.42, PURE, MAG, 0.15, 1.5)
		h.active = false
		table.insert(wisps, h)
	end
	local function respawnWisp(w, t)
		w.t0 = t
		w.a0 = rnd(0, math.pi * 2)
		w.r0 = rnd(7, 10.5)
		w.h0 = rnd(-3, 4)
		w.turns = rnd(0.9, 1.4) * (RNG:NextNumber() < 0.5 and -1 or 1)
	end
	-- two thin infinity ring trails orbiting him (subordinate to the core)
	local rings = {}
	for i = 1, 2 do
		local h = trailHead(charge, 0.09, 2.0, PURE, PINK, 0.2, 1.1)
		h.phase = (i - 1) * math.pi
		h.tilt = (i == 1) and math.rad(68) or math.rad(112)
		h.yaw0 = (i == 1) and 0 or math.rad(90)
		table.insert(rings, h)
	end
	-- the debris pool: 7 asteroid chunks + 6 small chips; they lift and orbit in stage 2 and are the chunks the burst throws
	local chunks = {}
	for i = 1, 7 do
		local R = (i == 1) and 0.95 or rnd(0.45, 0.85)
		local rock = makeRock(charge, R, ROCK, Enum.Material.Slate, 900 + i, 4)
		rock.orbitR = rnd(4.2, 6.4)
		rock.orbitH = rnd(-1.6, 2.4)
		rock.ang = (i / 7) * math.pi * 2
		rock.w = rnd(0.35, 0.6)
		rock.rot = CFrame.Angles(rnd(0, 6), rnd(0, 6), rnd(0, 6))
		table.insert(chunks, rock)
	end
	for i = 1, 6 do
		local R = rnd(0.16, 0.3)
		local rock = makeRock(charge, R, ROCK, Enum.Material.Slate, 950 + i, 2)
		rock.orbitR = rnd(3.2, 5.2)
		rock.orbitH = rnd(-2.2, 2.8)
		rock.ang = rnd(0, 6.28)
		rock.w = rnd(0.5, 0.9)
		rock.rot = CFrame.Angles(rnd(0, 6), rnd(0, 6), rnd(0, 6))
		rock.chip = true
		table.insert(chunks, rock)
	end
	st.chunks = chunks

	-- =================================================================================================================
	-- SHOT 3 - THE CHARGE (6.5-12.5 s): stage 1 wisps + core ignition, stage 2 debris lifts + real light, stage 3 contraction + shake
	-- =================================================================================================================
	local coreSize, coreBright = 0.12, 0
	local camState = { theta = 200, d = 15, h = -3.4, fov = 52 }
	at(T.charge, function()
		enterWorld()
		quote.Visible = false
		skip.Visible = true
		blackout.BackgroundTransparency = 0
		tween(blackout, 0.25, { BackgroundTransparency = 1 })
		play(st, "hold", 0.2, true)
		coreP.Transparency = 0.05
		for _, w in ipairs(wisps) do respawnWisp(w, T.charge + rnd(-1.2, 0)) end
		suck.Rate = 10 * QUAL
		st.hum = sound(SND.hum, 0.12, 0.9, true)
		if st.amb then tween(st.amb, 2, { Volume = 0.18 }) end
		-- the riser climbs into the burst: positioned so its end lands on the cut
		st.riser = sound(SND.riser, 0.2, 1, false)
		st.riserEnd = T.cut
	end)
	at(T.charge + 0.7, function() for _, r in ipairs(rings) do r.tr.Enabled = true end end)
	at(T.stage2, function()
		st.hum2 = sound(SND.hum2, 0.0, 1, true)
		if st.hum2 then tween(st.hum2, 1.5, { Volume = 0.35 }) end
		suck.Rate = 22 * QUAL
		for _, c in ipairs(chunks) do c.lift0 = T.stage2 + rnd(0, 0.6) end
	end)
	at(T.cut - 3.0, function() st.suckS = sound(SND.suck, 0.55, 1, false) st.suckEnd = T.cut end)
	at(T.stage3, function()
		suck.Rate = 40 * QUAL
		suck.Speed = NumberRange.new(9, 10)
		suck.Lifetime = NumberRange.new(0.5, 0.55)
	end)

	every(function(t, dt)
		if st.chargeCleared then return false end
		if t < T.charge then return true end
		local parts, cfs = {}, {}
		local u = clamp01((t - T.charge) / (T.cut - T.charge))
		local frozen = t >= T.cut and t < T.boom -- the held breath before the boom: everything stops
		if t >= T.boom then
			if av then av.hrp.CFrame = CFrame.new(center + Vector3.new(0, math.sin((t - T.charge) * 1.6) * 0.12, 0)) end
			return true -- the burst owns the core, the trails and the chunks from here
		end
		-- him: calm, hovering, composed
		if av and not frozen then
			av.hrp.CFrame = CFrame.new(center + Vector3.new(0, math.sin((t - T.charge) * 1.6) * 0.12, 0))
		end
		-- sounds positioned to end on the cut
		for _, pair in ipairs({ { st.riser, st.riserEnd, 0.2, 0.95 }, { st.suckS, st.suckEnd, 0.55, 0.55 } }) do
			local s, tEnd = pair[1], pair[2]
			if s and tEnd and not s:GetAttribute("Placed") and (tonumber(s.TimeLength) or 0) > 0 then
				pcall(function() s.TimePosition = math.max(0, s.TimeLength - (tEnd - t)) end)
				s:SetAttribute("Placed", true)
			end
		end
		if st.riser and t < T.cut then st.riser.Volume = lerp(0.2, 0.95, clamp01((t - T.charge) / 6) ^ 2) end
		if st.hum then st.hum.Volume = lerp(0.12, 0.6, u) st.hum.PlaybackSpeed = lerp(0.9, 1.15, u) end
		-- the core grows in three stages
		local target
		if t < T.stage2 then target = lerp(0.12, 0.38, smooth((t - T.charge) / 2.5))
		elseif t < T.stage3 then target = lerp(0.38, 0.62, smooth((t - T.stage2) / 2.5))
		else target = lerp(0.62, 0.95, smooth((t - T.stage3) / 1.0)) end
		local cm = LOOK.coreMax
		local bright = (t < T.stage2) and lerp(0.15, 0.4, smooth((t - T.charge) / 2.5)) * cm or ((t < T.stage3) and lerp(0.4, 0.75, smooth((t - T.stage2) / 1.5)) * cm or lerp(0.75, 1, smooth((t - T.stage3) / 1)) * cm)
		if frozen then target = 0.22 bright = 1.0 end
		coreSize = lerp(coreSize, target, math.min(1, dt * 6))
		coreBright = lerp(coreBright, bright, math.min(1, dt * 5))
		local pulse = 1 + 0.07 * math.sin(t * 9) * (frozen and 0 or 1)
		local cp = handsPos()
		table.insert(parts, coreP) table.insert(cfs, CFrame.new(cp))
		coreP.Size = Vector3.new(coreSize, coreSize, coreSize) * pulse
		coreGlow.Size = UDim2.fromScale(coreSize * 5.5 * pulse, coreSize * 5.5 * pulse)
		coreGlowIm.ImageTransparency = lerp(0.6, 0.15, u)
		coreHot.Size = UDim2.fromScale(coreSize * 2.2, coreSize * 2.2)
		coreHotIm.ImageTransparency = lerp(0.5, 0.05, u)
		coreLight.Brightness = coreBright
		coreLight.Range = lerp(8, 18, u)
		table.insert(parts, suckP) table.insert(cfs, CFrame.new(cp))
		pcall(function() suck.TimeScale = frozen and 0 or 1 end)
		-- wisps spiral in and feed the core (more of them, faster, each stage)
		local nActive = (t < T.stage2) and 3 or ((t < T.stage3) and 5 or 6)
		local dur = (t < T.stage2) and 1.7 or ((t < T.stage3) and 1.25 or 0.8)
		for i, w in ipairs(wisps) do
			local on = i <= nActive and not frozen and t < T.cut
			if on then
				local p = (t - (w.t0 or t)) / dur
				if p >= 1 then respawnWisp(w, t) p = 0 w.clear = true end
				local r = w.r0 * (1 - p) ^ 1.35
				local a = w.a0 + w.turns * math.pi * 2 * p
				local pos = cp + Vector3.new(math.cos(a) * r, w.h0 * (1 - p) ^ 1.2, math.sin(a) * r)
				table.insert(parts, w.p) table.insert(cfs, CFrame.new(pos))
				if w.clear then w.clear = false pcall(function() w.tr:Clear() end) end
				w.tr.Enabled = true
			else
				w.tr.Enabled = false
			end
		end
		-- the infinity ring trails: slow orbit, contracting in stage 3
		local ra = (t < T.stage3) and 4.3 or lerp(4.3, 2.3, smooth((t - T.stage3) / 1.0))
		local speed = (t < T.stage3) and 1.9 or 3.6
		for _, r in ipairs(rings) do
			if not frozen then
				r.phase = r.phase + dt * speed
				local x, y = lem(r.phase, ra)
				local plane = CFrame.new(chest()) * CFrame.Angles(0, r.yaw0 + (t - T.charge) * math.rad(14), 0) * CFrame.Angles(r.tilt, 0, 0)
				table.insert(parts, r.p) table.insert(cfs, plane * CFrame.new(x, y * 1.15, 0))
			end
		end
		-- debris: lifts from below in stage 2 and orbits; stage 3 tightens and speeds up
		for _, c in ipairs(chunks) do
			if t >= T.boom then
				-- the burst owns the chunks from here
			elseif c.lift0 and t >= c.lift0 and not frozen then
				local lift = easeOut((t - c.lift0) / 1.3)
				local tight = (t < T.stage3) and 1 or lerp(1, 0.82, smooth((t - T.stage3) / 1.0))
				c.ang = c.ang + dt * c.w * ((t < T.stage3) and 1 or 2.3)
				local pos = center + Vector3.new(math.cos(c.ang) * c.orbitR * tight, lerp(-7, c.orbitH, lift), math.sin(c.ang) * c.orbitR * tight)
				queueRock(c, CFrame.new(pos) * c.rot * CFrame.fromAxisAngle(c.spin, t * c.spinRate * 2), parts, cfs)
			elseif not c.lift0 then
				queueRock(c, CFrame.new(center - Vector3.new(0, 60, 0)), parts, cfs)
			end
		end
		bulk(parts, cfs)
		-- camera: low behind him, orbiting up into a hero angle with a gentle push-in across all 6 seconds
		if not frozen and t < T.boom then
			local e = sine(u)
			camState.theta = 200 - 172 * e
			camState.d = 15 - 4.8 * e
			camState.h = -3.4 + 3.9 * e
			camState.fov = 52 - 6 * e
			local th = math.rad(camState.theta)
			local look = chest():Lerp(cp, 0.25)
			local pos = center + Vector3.new(math.sin(th) * camState.d, camState.h + 0.6, -math.cos(th) * camState.d)
			setCam(CFrame.lookAt(pos, look), camState.fov)
			setShake(t >= T.stage3 and lerp(0.05, 0.4, smooth((t - T.stage3) / 1.0)) or 0)
			-- the core is the hero light: the key and rims back off as it grows
			key.Brightness = LOOK.key * lerp(0.7, 0.45, u)
		elseif frozen then
			setShake(0)
		end
		return true
	end)

	-- =================================================================================================================
	-- SHOT 4 - THE BURST (12.5-14.0 s): riser cut, 0.3 s of total silence, the 2-frame manga impact frame, starburst + shockwave
	-- behind him (he stays a calm dark silhouette at the centre), chunks blast out, one hits the lens
	-- =================================================================================================================
	local blast = inst("Folder", { Name = "Blast" }, charge)
	local blastLight
	local hitRock = nil
	at(T.cut, function()
		silenceAll(st) -- the riser cuts: total silence
		for _, d in ipairs(st.ducked) do pcall(function() d.g.Volume = d.set end) end
		suck.Rate = 0
		for _, r in ipairs(rings) do r.tr.Enabled = false end
	end)
	-- the manga panels (full-bleed, under the letterbox bars)
	local inkPanel = full(root, { Name = "MangaPanel", ZIndex = 15, BackgroundColor3 = PURE, BackgroundTransparency = 1 })
	local inkLines = inst("ImageLabel", { Name = "MangaLines", BackgroundTransparency = 1, Image = IMG.speedlines, Size = UDim2.fromScale(1, 1),
		ScaleType = Enum.ScaleType.Crop, ZIndex = 16, ImageTransparency = 1, ImageColor3 = BLACK }, root)
	local inkBurst = inst("ImageLabel", { Name = "MangaBurst", BackgroundTransparency = 1, Image = IMG.starburst, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.95, 0.95), ZIndex = 16, ImageTransparency = 1, ImageColor3 = BLACK }, root)
	inst("UIAspectRatioConstraint", { AspectRatio = 1 }, inkBurst)
	local FR = 1 / 30
	at(T.boom, function()
		-- frame 1: inverted ink - white paper, black speed lines, black burst
		inkPanel.BackgroundColor3 = PURE inkPanel.BackgroundTransparency = 0
		inkLines.ImageColor3 = BLACK inkLines.ImageTransparency = 0
		inkBurst.ImageColor3 = BLACK inkBurst.ImageTransparency = 0
		st.boomPos = coreP.Position
		sound(SND.sub, 1.0, 1)
		sound(SND.boom, 0.85, 0.9)
		sound(SND.sine, 0.8, 1)
		task.delay(0.08, function() if not st.done then sound(SND.debris, 0.6, 1) end end)
	end)
	at(T.boom + FR, function()
		-- frame 2: the 3D in hard black and white, white speed lines over it
		inkPanel.BackgroundTransparency = 1
		inkBurst.ImageTransparency = 1
		inkLines.ImageColor3 = PURE inkLines.ImageTransparency = 0.1
		cc.Saturation = -1 cc.Contrast = 2.6 cc.Brightness = 0.12
	end)
	at(T.boom + FR * 2, function()
		inkLines.ImageTransparency = 1
		cc.Saturation = 0 cc.Contrast = 0.06 cc.Brightness = 0
		pcall(function() inkPanel:Destroy() inkLines:Destroy() inkBurst:Destroy() end)
		-- the readable blast: built behind him (relative to the camera), so his body cuts a dark silhouette against it
		local c0 = st.boomPos or chest()
		local away = (chest() - camCF.Position)
		away = Vector3.new(away.X, 0, away.Z).Unit
		local bc = chest() + away * 4.5
		coreP.Transparency = 1
		coreGlowIm.ImageTransparency = 1 coreHotIm.ImageTransparency = 1
		coreLight.Brightness = 0
		key.Brightness = 0 rimA.Brightness = 0 rimB.Brightness = 0
		for _, w in ipairs(wisps) do w.tr.Enabled = false end
		local ap = anchorPart(blast, bc, "Boom")
		blastLight = inst("PointLight", { Color = Color3.fromRGB(255, 175, 245), Brightness = 9, Range = 40, Shadows = false }, ap)
		tween(blastLight, 1.1, { Brightness = 0.6 })
		local sbb, sim = billboard(ap, IMG.starburst, 6, PURE, 0, 3)
		tween(sbb, 0.75, { Size = UDim2.fromScale(46, 46) }, Enum.EasingStyle.Quart)
		tween(sim, 1.05, { ImageTransparency = 1, Rotation = 25 })
		local gbb, gim = billboard(ap, IMG.glow, 8, MAG, 0.05, 2)
		tween(gbb, 0.7, { Size = UDim2.fromScale(60, 60) })
		tween(gim, 1.0, { ImageTransparency = 1 })
		-- the shockwave ring: white core, magenta fringe, expanding around him
		for k, rcf in ipairs({ CFrame.new(), CFrame.Angles(math.rad(-18), 0, math.rad(8)) }) do
			local rp = part({ Name = "Shock", Size = Vector3.new(1, 0.05, 1), CFrame = CFrame.new(chest()) * rcf, Transparency = 1 }, blast)
			local e = emitter(rp, { Texture = IMG.ring, Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top,
				Speed = NumberRange.new(0.01), Lifetime = NumberRange.new(0.7 + k * 0.12), Size = nsk({ { 0, 1.5 }, { 1, 46 + k * 12 } }),
				Transparency = nsk({ { 0, 0 }, { 0.55, 0.35 }, { 1, 1 } }), Color = cs(k == 1 and PURE or LAV, MAG), SpreadAngle = Vector2.new(0, 0) })
			pcall(function() e.Brightness = 2 end)
			task.delay(0.03 * k, function() pcall(function() e:Emit(1) end) end)
		end
		-- the energy flows out as the blast: sparks + glow + nebula mist (short lifetimes, ~100 particles at the peak)
		local dp = part({ Name = "Debris", Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(chest()), Transparency = 1 }, blast)
		emitter(dp, { Shape = Enum.ParticleEmitterShape.Sphere, Speed = NumberRange.new(30, 75), Lifetime = NumberRange.new(0.45, 0.9),
			Drag = 3, Size = nsk({ { 0, 0.45 }, { 1, 0 } }), Color = cs(PURE, MAG), SpreadAngle = Vector2.new(180, 180), RotSpeed = NumberRange.new(-300, 300) }):Emit(math.floor(55 * QUAL))
		emitter(dp, { Texture = IMG.glow, Shape = Enum.ParticleEmitterShape.Sphere, Speed = NumberRange.new(16, 40), Lifetime = NumberRange.new(0.5, 0.9),
			Drag = 2, Size = nsk({ { 0, 0.9 }, { 1, 0 } }), Color = cs(LAV, PINK), SpreadAngle = Vector2.new(180, 180) }):Emit(math.floor(25 * QUAL))
		emitter(dp, { Texture = IMG.mist, Shape = Enum.ParticleEmitterShape.Sphere, Speed = NumberRange.new(14, 26), Lifetime = NumberRange.new(0.9, 1.2),
			Drag = 1.4, LightEmission = 0.5, Size = nsk({ { 0, 3 }, { 1, 14 } }), Transparency = nsk({ { 0, 0.55 }, { 1, 1 } }),
			Color = cs(Color3.fromRGB(150, 120, 230), Color3.fromRGB(40, 46, 110)), RotSpeed = NumberRange.new(-50, 50) }):Emit(math.floor(12 * QUAL))
		-- the galaxy blows away: the silhouettes are pushed out, the star layers whip past
		for _, r in ipairs(sils) do
			local dir = (r.home - center)
			r.push = dir.Unit * rnd(6, 14)
		end
		spinBoost = 1
		-- the chunks: all thrown outward, away from the camera's lane; the one nearest the camera is THE rock
		local camPos = camCF.Position
		local best, bestD = nil, math.huge
		for _, c in ipairs(chunks) do
			if not c.chip then
				local dd = (c.cf.Position - camPos).Magnitude
				if dd < bestD then best, bestD = c, dd end
			end
		end
		hitRock = best
		local toCam = (camPos - center).Unit
		for _, c in ipairs(chunks) do
			local dir = (c.cf.Position - center)
			if dir.Magnitude < 0.1 then dir = Vector3.new(1, 0, 0) end
			dir = (dir.Unit + Vector3.new(0, rnd(-0.15, 0.3), 0)).Unit
			if c ~= hitRock and dir:Dot(toCam) > 0.6 then dir = (dir - toCam * 0.8).Unit end
			c.vel = dir * (c.chip and rnd(30, 50) or rnd(18, 32))
			if c == hitRock then c.vel = dir * 5 end
			c.tumbleRate = rnd(4, 8)
		end
	end)
	-- burst camera: kicked back a touch, FOV punch, hard shake decaying; he stays still and composed
	local burstCam = nil
	every(function(t, dt)
		if st.chargeCleared then return false end
		if t < T.boom then return true end
		if not burstCam then burstCam = { cf = camCF, fov = camFov } end
		local k = t - T.boom
		local back = easeOut(k / 0.6) * 2.4
		local cf0 = burstCam.cf
		local pos = cf0.Position - cf0.LookVector * back
		setCam(CFrame.lookAt(pos, pos + cf0.LookVector), lerp(burstCam.fov + 9, burstCam.fov + 4, easeOut(k / 0.5)))
		if t < T.rockHit then setShake(lerp(0.45, 0.08, easeOut(k / 0.5))) end
		spinBoost = math.max(0, 1 - k / 0.8)
		-- flying chunks (pooled; no new rocks)
		local parts, cfs = {}, {}
		for _, c in ipairs(chunks) do
			if c.vel and c ~= hitRock then
				c.vel = c.vel * math.max(0, 1 - dt * 0.8)
				local p = c.cf.Position + c.vel * dt
				queueRock(c, CFrame.new(p) * (c.cf - c.cf.Position) * CFrame.fromAxisAngle(c.spin, dt * c.tumbleRate), parts, cfs)
			end
		end
		-- THE rock: drifts out, then tumbles straight into the lens
		if hitRock and not hitRock.hit then
			local p
			local camNow = camCF
			if t < T.rockGo then
				p = hitRock.cf.Position + hitRock.vel * dt
				hitRock.start = p
			else
				local q = easeIn((t - T.rockGo) / (T.rockHit - T.rockGo))
				local lens = camNow.Position + camNow.LookVector * 0.55 + camNow.RightVector * 0.18 + camNow.UpVector * 0.1
				local mid = (hitRock.start or hitRock.cf.Position):Lerp(lens, 0.5) + camNow.UpVector * 1.2
				local a = (hitRock.start or hitRock.cf.Position):Lerp(mid, q)
				p = a:Lerp(mid:Lerp(lens, q), q)
				if not hitRock.whoosh then hitRock.whoosh = true sound(SND.whoosh, 0.7, 1.15) end
			end
			queueRock(hitRock, CFrame.new(p) * (hitRock.cf - hitRock.cf.Position) * CFrame.fromAxisAngle(hitRock.spin, dt * 7), parts, cfs)
		end
		bulk(parts, cfs)
		return true
	end)
	-- the rock HITS the lens: glass crack at the impact point, hard shake, a 3-frame white flash (never a sustained white-out)
	local crackIm = inst("ImageLabel", { Name = "Crack", BackgroundTransparency = 1, Image = IMG.crack, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.56, 0.45), Size = UDim2.fromScale(1.1, 1.1), ImageTransparency = 1, ZIndex = 16 }, root)
	inst("UIAspectRatioConstraint", { AspectRatio = 1 }, crackIm)
	at(T.rockHit, function()
		if hitRock then hitRock.hit = true setRockVisible(hitRock, false) end
		flash.BackgroundColor3 = PURE
		flash.BackgroundTransparency = 0
		crackIm.ImageTransparency = 0.05
		crackIm.Size = UDim2.fromScale(1.25, 1.25)
		tween(crackIm, 0.09, { Size = UDim2.fromScale(1.1, 1.1) }, Enum.EasingStyle.Back)
		blur.Enabled = true blur.Size = 14
		tween(blur, 0.2, { Size = 4 })
		setShake(1.8)
		camFov = camFov - 5
		sound(SND.glass, 0.9, 1)
		sound(SND.clang, 0.35, 1.3)
	end)
	at(T.rockHit + 0.05, function() flash.BackgroundTransparency = 1 end) -- 3 frames at 60 fps, max
	every(function(t)
		if t < T.rockHit or st.chargeCleared then return t < T.rockHit end
		setShake(lerp(1.8, 0.6, clamp01((t - T.rockHit) / 0.2)))
		return true
	end)

	-- =================================================================================================================
	-- SHOT 5 - BLACK SUSPENSE (14.0-16.5 s): true black, near-total silence, a muffled heartbeat, one fading ember of sound
	-- =================================================================================================================
	local function clearCharge()
		if st.chargeCleared then return end
		st.chargeCleared = true
		blackout.BackgroundTransparency = 0
		flash.BackgroundTransparency = 1
		pcall(function() crackIm:Destroy() end)
		pcall(function() charge:Destroy() end)
		pcall(function() quote:Destroy() end)
		pcall(function() firstStar:Destroy() end)
		blur.Enabled = false blur.Size = 0
		cc.Saturation = 0 cc.Contrast = 0.06 cc.Brightness = 0
		setShake(0)
		spinBoost = 0
		for _, r in ipairs(sils) do r.push = Vector3.zero end
	end
	st.clearCharge = clearCharge
	at(T.black, function()
		clearCharge()
		silenceAll(st, 0.25)
		skip.Visible = false
		task.delay(0.15, function()
			if st.done then return end
			local hb = sound(SND.heart, 0.0, 1, true)
			if hb then
				inst("EqualizerEffect", { HighGain = -32, MidGain = -12, LowGain = 3 }, hb) -- muffled
				tween(hb, 0.4, { Volume = 0.55 })
				st.heart = hb
			end
		end)
	end)
	at(T.black + 1.6, function() local e = sound(SND.ember, 0.1, 0.8) if e then tween(e, 1.2, { Volume = 0 }) end end)
	at(T.reveal - 0.35, function() if st.heart then tween(st.heart, 0.35, { Volume = 0 }) end end)

	-- =================================================================================================================
	-- SHOT 6 - THE REVEAL (16.5 s until a tap): Infinity, calm, on a floating obsidian rock; god rays, rising sparkles, planet limb,
	-- a slow push-in that never stops; then the UI (NEW! first time only, INFINITY banner, BLESSING + MYTHICAL tags, ability, speech)
	-- =================================================================================================================
	local rv = nil -- reveal set state
	local function buildReveal()
		if rv or st.done then return end
		local set = inst("Folder", { Name = "Reveal" }, world)
		st.revealSet = set
		rv = { set = set, phi0 = math.rad(16) }
		local chestP = center + Vector3.new(0, 0.6, 0)
		local camDir = Vector3.new(math.sin(rv.phi0), 0, -math.cos(rv.phi0)) -- from him toward the camera
		local away = -camDir
		local left = Vector3.new(0, 1, 0):Cross(camDir).Unit -- screen-left of him as the camera sees it
		rv.camDir, rv.away = camDir, away
		-- the floating obsidian rock (flat top under his feet, broken spikes underneath, a few faint magenta veins)
		local rr = Random.new(4660)
		local function r(a, b) return a + rr:NextNumber() * (b - a) end
		rv.rockParts, rv.rockOffs = {}, {}
		local top = -3.05
		local function add(p, off) table.insert(rv.rockParts, p) table.insert(rv.rockOffs, off) end
		for i = 1, 6 do
			local sz = Vector3.new(r(3.6, 5.2), r(0.9, 1.4), r(3.0, 4.4))
			local off = CFrame.new(r(-0.7, 0.7), top - sz.Y / 2 + r(-0.05, 0.02), r(-0.6, 0.6)) * CFrame.Angles(r(-0.06, 0.06), r(0, 3.14), r(-0.06, 0.06))
			add(part({ Name = "Obsidian", Size = sz, Color = Color3.fromRGB(17, 15, 27), Material = Enum.Material.Basalt }, set), off)
		end
		for i = 1, 4 do
			local sz = Vector3.new(r(1.2, 2.2), r(1.6, 2.8), r(1.2, 2.0))
			local off = CFrame.new(r(-1.2, 1.2), top - 1.6 - r(0.2, 0.9), r(-1, 1)) * CFrame.Angles(r(0.5, 0.9), r(0, 6.28), r(0.5, 0.9))
			add(part({ Name = "Obsidian", Size = sz, Color = Color3.fromRGB(13, 12, 22), Material = Enum.Material.Basalt }, set), off)
		end
		for i = 1, 3 do
			local ang = r(0, 6.28)
			local off = CFrame.new(math.cos(ang) * r(1.1, 1.8), top + 0.01, math.sin(ang) * r(1.1, 1.8)) * CFrame.Angles(0, r(0, 6.28), 0)
			add(part({ Name = "Vein", Size = Vector3.new(0.06, 0.03, r(0.8, 1.5)), Color = PINK, Material = Enum.Material.Neon, Transparency = 0.35 }, set), off)
		end
		-- the planet limb, low on the horizon, far behind him; god rays + a soft halo behind him (his body occludes them)
		local pl = anchorPart(set, center + away * 430 + Vector3.new(0, -140, 0), "Planet")
		local pbb = inst("BillboardGui", { Size = UDim2.fromScale(900, 450), LightInfluence = 0, MaxDistance = 5000, ResetOnSpawn = false }, pl)
		pcall(function() pbb.Brightness = 1 end)
		rv.planet = inst("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = IMG.planet, ImageTransparency = 1 }, pbb)
		local rayP = anchorPart(set, chestP + away * 6 + Vector3.new(0, 0.9, 0), "Rays")
		local r1, r1im = billboard(rayP, IMG.rays, 24, Color3.fromRGB(240, 234, 255), 1, 1.25)
		local r2, r2im = billboard(rayP, IMG.rays, 17, Color3.fromRGB(255, 120, 236), 1, 1.1)
		local halo, haloIm = billboard(rayP, IMG.glow, 13, LAV, 1, 1.2)
		rv.rays = { r1im, r2im, haloIm }
		-- lights: magenta rim from behind, a soft cool key from the front, a dim navy fill; all external
		rv.rim = spot(set, chestP + away * 4.2 + Vector3.new(0.8, 2.6, 0), chestP, LOOK.rimColor, 0, 13, 70)
		rv.rim2 = spot(set, chestP + away * 3.6 - left * 2.6 + Vector3.new(0, 1.2, 0), chestP, Color3.fromRGB(235, 225, 255), 0, 12, 65)
		rv.key = spot(set, chestP + camDir * 7 + left * 3 + Vector3.new(0, 4, 0), chestP, LOOK.keyColor, 0, 18, 55)
		rv.fill = inst("PointLight", { Color = Color3.fromRGB(70, 80, 150), Brightness = 0, Range = 12, Shadows = false }, anchorPart(set, chestP + camDir * 4, "Fill"))
		-- the energy, settled: white + magenta sparkles drifting upward (one emitter, plus a few soft motes)
		local sp = part({ Name = "Sparkles", Size = Vector3.new(14, 0.5, 9), Transparency = 1, CFrame = CFrame.new(center + Vector3.new(0, -3.8, 0) + away * 1) }, set)
		rv.sparkle = emitter(sp, { EmissionDirection = Enum.NormalId.Top, Speed = NumberRange.new(0.8, 1.8), SpreadAngle = Vector2.new(20, 20),
			Acceleration = Vector3.new(0, 0.25, 0), Lifetime = NumberRange.new(3.5, 5.5), Size = nsk({ { 0, 0.16 }, { 1, 0.04 } }),
			Transparency = nsk({ { 0, 1 }, { 0.15, 0.1 }, { 0.8, 0.3 }, { 1, 1 } }), Color = cs(PURE, PINK), RotSpeed = NumberRange.new(-90, 90) })
		rv.motes = emitter(sp, { Texture = IMG.glow, EmissionDirection = Enum.NormalId.Top, Speed = NumberRange.new(0.4, 1), SpreadAngle = Vector2.new(30, 30),
			Lifetime = NumberRange.new(4, 6), Size = nsk({ { 0, 0.32 }, { 1, 0.1 } }), Transparency = nsk({ { 0, 1 }, { 0.2, 0.5 }, { 1, 1 } }), Color = cs(LAV, MAG) })
		-- him: calm hero pose
		if av then
			av.hrp.CFrame = CFrame.new(center)
			play(st, "stance", 0.01, true)
		end
		-- the camera starts wider and lower; the push-in runs for the whole hold
		local function camAt(t)
			local k = math.max(0, t - T.reveal)
			local d = math.max(10.1, 11.3 + 4.7 * math.exp(-k / 9) - 0.006 * k) -- eases in, then keeps creeping closer
			local phi = rv.phi0 - math.rad(7) * (1 - math.exp(-k / 14)) - math.rad(0.05) * k
			local dir = Vector3.new(math.sin(phi), 0, -math.cos(phi))
			local tgt0 = center + Vector3.new(0, -0.75, 0)
			local pos = tgt0 + dir * d + Vector3.new(0, -0.35 + 0.12 * math.sin(k * 0.35), 0)
			local base = CFrame.lookAt(pos, tgt0)
			local tgt = tgt0 + base.RightVector * (1.7 * d / 11.3) -- he sits left of centre, the UI owns the right
			return CFrame.lookAt(pos, tgt), 40 + 4 * math.exp(-k / 9)
		end
		rv.camAt = camAt
		setCam(camAt(T.reveal))
	end
	st.buildReveal = buildReveal
	at(T.black + 0.2, buildReveal)

	at(T.reveal, function()
		buildReveal()
		enterWorld()
		if not rv then return end
		-- light rises
		blackout.BackgroundTransparency = 0
		tween(blackout, 1.3, { BackgroundTransparency = 1 }, Enum.EasingStyle.Sine)
		tween(rv.rim, 1.6, { Brightness = LOOK.rim * 1.1 })
		tween(rv.rim2, 1.8, { Brightness = 1.1 })
		tween(rv.key, 2.0, { Brightness = LOOK.key })
		tween(rv.fill, 2.0, { Brightness = 0.35 })
		tween(rv.planet, 2.2, { ImageTransparency = 0.05 })
		tween(rv.rays[1], 2.4, { ImageTransparency = 0.5 })
		tween(rv.rays[2], 2.8, { ImageTransparency = 0.72 })
		tween(rv.rays[3], 2.0, { ImageTransparency = 0.55 })
		rv.sparkle.Rate = 9 * QUAL
		rv.motes.Rate = 2.5 * QUAL
		pcall(function() rv.sparkle:Emit(math.floor(10 * QUAL)) end)
		-- the reveal motif: soft pad + light choir, a sparkle arpeggio with the UI, then a quiet loop under the hold
		silenceAll(st)
		st.pad = sound(SND.pad, 0, 1, false)
		if st.pad then tween(st.pad, 1.2, { Volume = 0.4 }) end
		sound(SND.choir, 0.45, 1)
		task.delay(6, function()
			if st.done then return end
			st.loop = sound(SND.choirLoop, 0, 1, true)
			if st.loop then tween(st.loop, 3, { Volume = 0.12 }) end
		end)
	end)
	every(function(t, dt)
		if t < T.reveal or not rv then return true end
		local k = t - T.reveal
		local cf, fov = rv.camAt(t)
		setCam(cf, fov)
		setShake(0)
		-- the rock floats, he rides it, calm
		local bob = Vector3.new(0, math.sin(k * 2.1) * 0.12, 0)
		local base = CFrame.new(center + bob)
		local cfs = {}
		for i, off in ipairs(rv.rockOffs) do cfs[i] = base * off end
		bulk(rv.rockParts, cfs)
		if av then av.hrp.CFrame = base end
		rv.rays[1].Rotation = k * 3
		rv.rays[2].Rotation = -k * 2
		return true
	end)

	-- ---------- the reveal UI (in the safe-inset UI layer, inside the band between the bars) ----------
	local u = {}
	local function scaled(o) inst("UIScale", { Scale = SC }, o) return o end
	at(T.ui, function()
		sound(SND.harp, 0.32, 1)
		-- name banner, top right
		local banner = scaled(inst("Frame", { Name = "NameBanner", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 40, 0, 16 * SC),
			Size = UDim2.fromOffset(540, 96), BackgroundColor3 = INK, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 40 }, band))
		inst("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.35, 0.25), NumberSequenceKeypoint.new(1, 0.1) }) }, banner)
		local edge = inst("Frame", { Name = "Edge", AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.new(0.8, 0, 0, 3),
			BackgroundColor3 = MAG, BorderSizePixel = 0, ZIndex = 41, BackgroundTransparency = 1 }, banner)
		inst("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) }) }, edge)
		local nameGlow = text(banner, { Name = "NameGlow", Text = sceneDef.name, Font = Enum.Font.Michroma, TextSize = 56, TextColor3 = MAG, TextTransparency = 1,
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -22, 0.5, 0), Size = UDim2.new(1, -30, 1, 0), TextXAlignment = Enum.TextXAlignment.Right,
			TextWrapped = false, ZIndex = 41 })
		tstroke(nameGlow, MAG, 5, 1)
		local name = text(banner, { Name = "Name", Text = sceneDef.name, Font = Enum.Font.Michroma, TextSize = 56, TextColor3 = PURE, TextTransparency = 1,
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -22, 0.5, 0), Size = UDim2.new(1, -30, 1, 0), TextXAlignment = Enum.TextXAlignment.Right,
			TextWrapped = false, ZIndex = 42 })
		local nameStroke = tstroke(name, PINK, 1.6, 1)
		u.banner, u.name = banner, name
		tween(banner, 0.55, { Position = UDim2.new(1, -24 * SC, 0, 16 * SC), BackgroundTransparency = 0 }, Enum.EasingStyle.Quart)
		tween(edge, 0.6, { BackgroundTransparency = 0.15 })
		tween(name, 0.5, { TextTransparency = 0 })
		tween(nameGlow, 0.7, { TextTransparency = 0.8 })
		tween(nameStroke, 0.6, { Transparency = 0.5 })
		local gs = nameGlow:FindFirstChildOfClass("UIStroke")
		if gs then tween(gs, 0.7, { Transparency = 0.88 }) end
	end)
	at(T.ui + 0.2, function()
		-- tags: BLESSING + MYTHICAL (the roll's own Mythical colours, a small infinity emblem inside)
		local row = scaled(inst("Frame", { Name = "Tags", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -24 * SC, 0, 122 * SC),
			Size = UDim2.fromOffset(420, 42), BackgroundTransparency = 1, ZIndex = 40 }, band))
		inst("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right,
			Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, row)
		local bl = inst("Frame", { Name = "BlessingTag", Size = UDim2.fromOffset(160, 40), BackgroundColor3 = INK, BackgroundTransparency = 0.15, LayoutOrder = 1, ZIndex = 41 }, row)
		corner(bl, 8) stroke(bl, PURE, 1.4, 0.45)
		text(bl, { Text = "BLESSING", Font = Enum.Font.Michroma, TextSize = 17, Size = UDim2.fromScale(1, 1), ZIndex = 42, TextWrapped = false })
		local cols = mythicColors()
		local my = inst("Frame", { Name = "RarityTag", Size = UDim2.fromOffset(200, 40), BackgroundColor3 = PURE, BackgroundTransparency = 0, LayoutOrder = 2, ZIndex = 41 }, row)
		corner(my, 8) stroke(my, PURE, 1.4, 0.3)
		inst("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, cols[1]), ColorSequenceKeypoint.new(0.55, cols[2]), ColorSequenceKeypoint.new(1, cols[3]) }) }, my)
		inst("ImageLabel", { Name = "InfinityEmblem", BackgroundTransparency = 1, Image = IMG.infTag, ImageColor3 = PURE, ImageTransparency = 0.05,
			AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), Size = UDim2.fromOffset(36, 18), ZIndex = 42 }, my)
		local rt = text(my, { Text = string.upper(rarity), Font = Enum.Font.Michroma, TextSize = 17, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
			Size = UDim2.new(1, -58, 1, 0), ZIndex = 42, TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Right })
		tstroke(rt, Color3.fromRGB(120, 20, 80), 1.2, 0.35)
		u.tags, u.rarityTag = row, my
		row.Position = UDim2.new(1, 30, 0, 122 * SC)
		tween(row, 0.45, { Position = UDim2.new(1, -24 * SC, 0, 122 * SC) }, Enum.EasingStyle.Quart)
	end)
	at(T.ui + 0.4, function()
		-- the ability card (the game's own Infinity ability text)
		if not abilityName then return end
		local card = scaled(inst("Frame", { Name = "AbilityCard", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -24 * SC, 0, 178 * SC),
			Size = UDim2.fromOffset(470, 132), BackgroundColor3 = INK, BackgroundTransparency = 1, ZIndex = 40 }, band))
		corner(card, 12)
		local cst = stroke(card, MAG, 1.5, 1)
		local title = text(card, { Name = "AbilityName", Text = abilityName, Font = Enum.Font.Sarpanch, TextSize = 32, Size = UDim2.new(1, -150, 0, 40),
			Position = UDim2.fromOffset(20, 12), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 41, TextWrapped = false, TextTransparency = 1 })
		local cd = text(card, { Name = "Cooldown", Text = abilityCd and (tostring(abilityCd) .. "s cooldown") or "", Font = Enum.Font.GothamBold, TextSize = 17,
			TextColor3 = Color3.fromRGB(255, 160, 236), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 22), Size = UDim2.fromOffset(140, 24),
			TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 41, TextTransparency = 1 })
		local desc = text(card, { Name = "AbilityDesc", Text = abilityDesc or "", Font = Enum.Font.GothamMedium, TextSize = 21, TextColor3 = Color3.fromRGB(222, 226, 242),
			Size = UDim2.new(1, -40, 0, 66), Position = UDim2.fromOffset(20, 58), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
			ZIndex = 41, TextTransparency = 1 })
		u.card = card
		tween(card, 0.45, { BackgroundTransparency = 0.22 })
		tween(cst, 0.45, { Transparency = 0.45 })
		for _, l in ipairs({ title, cd, desc }) do tween(l, 0.5, { TextTransparency = 0 }) end
	end)
	at(T.ui + 0.6, function()
		-- NEW! stamp, top left: ONLY on the player's first-ever Infinity
		if not info.isNew then return end
		local cols = mythicColors()
		local stamp = scaled(inst("Frame", { Name = "NewStamp", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 110 * SC, 0, 52 * SC),
			Size = UDim2.fromOffset(150, 62), BackgroundColor3 = PURE, Rotation = -8, ZIndex = 45 }, band))
		corner(stamp, 14) stroke(stamp, PURE, 3, 0)
		inst("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, cols[1]), ColorSequenceKeypoint.new(1, cols[3]) }) }, stamp)
		local nt = text(stamp, { Text = "NEW!", Font = Enum.Font.FredokaOne, TextSize = 40, Size = UDim2.fromScale(1, 1), ZIndex = 46, TextWrapped = false })
		tstroke(nt, Color3.fromRGB(110, 16, 76), 2.5, 0)
		local us = stamp:FindFirstChildOfClass("UIScale")
		if us then us.Scale = SC * 1.8 tween(us, 0.28, { Scale = SC }, Enum.EasingStyle.Back) end
		u.stamp = stamp
		sound(SND.ember, 0.3, 1.2)
	end)
	-- the speech box: types the line, then holds with "Tap to continue"
	at(T.speech, function()
		local box = scaled(inst("Frame", { Name = "SpeechBox", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14 * SC),
			Size = UDim2.fromOffset(760, 96), BackgroundColor3 = INK, BackgroundTransparency = 1, ZIndex = 40 }, band))
		corner(box, 16)
		local bst = stroke(box, MAG, 1.6, 1)
		local tag = inst("Frame", { Name = "Speaker", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(26, 0), Size = UDim2.fromOffset(150, 30),
			BackgroundColor3 = Color3.fromRGB(226, 64, 143), ZIndex = 41, BackgroundTransparency = 1 }, box)
		corner(tag, 8)
		local tagT = text(tag, { Text = "Infinity", Font = Enum.Font.Michroma, TextSize = 15, Size = UDim2.fromScale(1, 1), ZIndex = 42, TextTransparency = 1, TextWrapped = false })
		local line = text(box, { Name = "Speech", Text = sceneDef.speech, Font = Enum.Font.GothamBold, TextSize = 30, Size = UDim2.new(1, -60, 0, 44),
			Position = UDim2.fromOffset(30, 26), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 41, MaxVisibleGraphemes = 0 })
		local hint = text(box, { Name = "TapHint", Text = "Tap to continue", Font = Enum.Font.GothamMedium, TextSize = 18, TextColor3 = Color3.fromRGB(235, 220, 245),
			AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -18, 1, -8), Size = UDim2.fromOffset(200, 20), TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 41, TextTransparency = 1 })
		u.speech, u.hint = line, hint
		tween(box, 0.35, { BackgroundTransparency = 0.18 })
		tween(bst, 0.35, { Transparency = 0.4 })
		tween(tag, 0.35, { BackgroundTransparency = 0 })
		tween(tagT, 0.35, { TextTransparency = 0 })
		local n = utf8.len(sceneDef.speech) or #sceneDef.speech
		local t0 = now() + 0.25
		every(function(t)
			if not line.Parent then return false end
			local m = math.clamp(math.floor((t - t0) * 20), 0, n)
			line.MaxVisibleGraphemes = m
			if m >= n then
				hint.TextTransparency = 0.2 + 0.4 * (0.5 + 0.5 * math.sin(t * 3.2))
			end
			return true
		end)
	end)

	-- closing: a tap/click anywhere on the reveal (or A / Enter) closes it and restores everything
	local function close()
		if st.done then return end
		finish(st, true)
	end
	local tapper = nil
	at(T.tapOk, function()
		tapper = inst("TextButton", { Name = "TapToClose", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 70,
			AutoButtonColor = false }, uiRoot)
		tapper.Activated:Connect(close)
	end)

	-- SKIP: straight to the reveal hold (they still see what they got)
	local skipped = false
	local function goSkip()
		local t = now()
		if skipped or st.done or t >= T.reveal - 0.3 then return end
		skipped = true
		skip.Visible = false
		for _, ev in ipairs(st.events) do if ev.t < T.reveal then ev.done = true end end
		clearCharge()
		silenceAll(st)
		enterWorld()
		buildReveal()
		sound(SND.skip, 0.45, 0.9)
		offset = offset + (T.reveal - 0.12 - t)
	end
	st.goSkip = goSkip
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
