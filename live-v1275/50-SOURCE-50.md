# v1275 source pack 50

Dated Nov 19, 2026 reference, exported Nov 20. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0509-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPBlessingCutscenes.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `50116fbf37f7359523f5e2a091ef5aa410ddcf5b8998a6a25dbd61b8db5e6c7b`.

````lua
-- SOPBlessingCutscenes (Tab, Oct 24 2026, SOP Test v470+): the LEGENDARY / MYTHICAL / CELESTIAL blessing DRAW CUTSCENES, client half.
-- the owner 12:27 AM: "for every legendary kit and above, make a cutscene for them like you did with Infinity ... make every cutscene unique
-- and fitting the actual Blessing itself ... fonts fitting the blessing". Infinity keeps its own (StarterPlayerScripts.SOPRollCutscene).
-- This LocalScript is the shared PLAYER; each blessing's scene is a ModuleScript child of it (Judas, KeyboardWarrior, Phoenix, Berserker,
-- Necromancer, Seraph, Chronos). The grammar is Infinity's: cold open (letterbox in) -> quote card in that blessing's voice and font ->
-- a "power-up" shot of what the blessing really does -> its own signature transition -> ONE true-black beat -> the reveal (hero pose,
-- name banner, NEW! first time only, BLESSING + rarity tags, the real ability card from KitAbilities, speech box + name plate, Tap to
-- continue). NO SKIP anywhere: Tap to continue on the reveal is the only exit (a round starting / death / leaving abort + restore).
-- The game's own HUD (PanelHud) and Roblox's chat / player list / backpack / emotes / health are hidden for the cinematic; the Roblox
-- menu + mic top bar are left alone. Camera, controls, HUD, CoreGui, Lighting, post effects and audio are put back exactly on close.
-- AVATAR: every scene uses a plain DEFAULT R6 placeholder built here at runtime (scene field `avatar = "DEFAULT_R6"`). To drop in a real
-- model later: put it in ReplicatedStorage.SOPBlessingCutsceneRigs (server AVATAR_RIGS list) and set that scene's `avatar` to its name.
-- Fonts: StarterGui FontEnforcer forces FredokaOne on every label, so every label here re-applies its own FontFace (lockFont).
-- Sound: parked by the owner (visuals first). Each scene has its own CUES table (only generic approved cues from Infinity's set, or none).
-- ROLLBACK: disable this LocalScript (and ServerScriptService.SOPBlessingCutsceneServer).
-- v95x (Tab, Nov 10 2026, owner Nov 9 10:57 PM): CUTSCENE FIRST. A roll's cutscene no longer waits for the roll screen to show the
-- result: it waits for the roll screen's GO (RollUI attribute SOPCutsceneGo = "<name>#<clock>", set as the reel whites out) and
-- the roll screen holds its reveal until this closes. While it waits it says so (this gui's attribute Arming = <name>). The old
-- ResultName wait stays as a fallback. SKIP: a tap / click / A / B / Enter / Space during a scene (after 1.5 s) jumps to the
-- reveal (scenes that support it: st.skip); the reveal closes on the same inputs. ALLOW_SKIP below turns skipping off.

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
local StarterGui = game:GetService("StarterGui")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local pgui = player:WaitForChild("PlayerGui")

local function A(id) return "rbxassetid://" .. tostring(id) end
-- shared art (generic sprites, all white unless noted, tinted per scene with ImageColor3)
local IMG = {
	glow = A(119636622719554), sparkle = A(105537376945109), starburst = A(105352719408653), speedlines = A(129836164370282),
	mist = A(116720462642790), rays = A(79261747831756), stars = A(90874508168431), dust = A(93564477712260), skyStars = A(129974285130633),
	slash = A(82525452895298), streak = A(97355278707422), ring = A(114920912568901), burst = A(75850312923415), smoke = A(85951429091770), smoke2 = A(106539278588428),
}
local AUDIO = { -- Infinity's approved GENERIC cues that scenes may reuse (boom/hit, heartbeat/ember, glass crack, low rumble)
	impact = 87571953204867, black = 86077055114599, crack = 98479830363714, open = 92021526962903,
}

local PURE = Color3.fromRGB(255, 255, 255)
local BLACK = Color3.new(0, 0, 0)
local INK = Color3.fromRGB(10, 10, 16)
local STAGE = Vector3.new(-7600, 3200, 7600) -- far from the map (and from Infinity's stage); everything here is local to this client
local FRONT = Vector3.new(0, 0, -1) -- the avatar faces -Z

local busy = false
local pending = nil
local ALLOW_SKIP = true -- v95x: false = no skip (the reveal's click to continue stays the only exit)
local S = nil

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
local function cseq(list) local k = {} for _, v in ipairs(list) do table.insert(k, ColorSequenceKeypoint.new(v[1], v[2])) end return ColorSequence.new(k) end
local RNG = Random.new(470)
local function rnd(a, b) return a + RNG:NextNumber() * (b - a) end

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
local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.Texture = IMG.sparkle
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Rate = 0
	for k, v in pairs(props) do
		local ok = pcall(function() e[k] = v end)
		if not ok then warn("[SOPBlessingCutscenes] emitter prop " .. tostring(k)) end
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
local function pointLight(parent, pos, color, bright, range)
	local p = anchorPart(parent, pos, "PLight")
	return inst("PointLight", { Color = color, Brightness = bright, Range = range, Shadows = false }, p), p
end
-- a big flat backdrop (a wall of colour/texture facing `from`) placed `dist` studs behind `at`; returns the part + its SurfaceGui
local function backdrop(parent, at, from, dist, w, h, c0, c1, img, imgTransp, imgTint, tile)
	local dir = (at - from)
	dir = Vector3.new(dir.X, 0, dir.Z)
	dir = dir.Magnitude > 0.01 and dir.Unit or Vector3.new(0, 0, -1)
	local p = part({ Name = "Backdrop", Size = Vector3.new(w, h, 1), Transparency = 1, CFrame = CFrame.lookAt(at + dir * dist, at + dir * (dist - 10)) }, parent)
	local sg = inst("SurfaceGui", { Face = Enum.NormalId.Front, LightInfluence = 0, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
		CanvasSize = Vector2.new(1024, math.floor(1024 * h / w)), ClipsDescendants = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, p)
	pcall(function() sg.Brightness = 1 end)
	local f = inst("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = PURE, BorderSizePixel = 0 }, sg)
	inst("UIGradient", { Rotation = 90, Color = ColorSequence.new(c0, c1) }, f)
	local im = nil
	if img then
		im = inst("ImageLabel", { Size = UDim2.new(1, 512, 1, 512), Position = UDim2.fromOffset(-256, -256), BackgroundTransparency = 1, Image = img,
			ImageTransparency = imgTransp or 0.3, ImageColor3 = imgTint or PURE, ZIndex = 2,
			ScaleType = tile and Enum.ScaleType.Tile or Enum.ScaleType.Stretch, TileSize = UDim2.fromOffset(tile or 256, tile or 256) }, sg)
	end
	return p, sg, im
end

-- a closed sky box of 6 walls around `c` (radius r, kept well inside the render distance of low graphics settings - walls past ~300
-- studs were culled on the test client): each wall is a dark Neon part (renders its colour without any light) with a gradient +
-- optional tiled star layer on its inner face, so the game's own sky never shows from any camera angle
local function skybox(parent, c, r, top, bottom, starsImg, starsTint, starsTransp, tile)
	local folder = inst("Folder", { Name = "SkyBox" }, parent)
	local faces = {
		{ d = Vector3.new(1, 0, 0) }, { d = Vector3.new(-1, 0, 0) }, { d = Vector3.new(0, 0, 1) }, { d = Vector3.new(0, 0, -1) },
		{ d = Vector3.new(0, 1, 0), cap = top }, { d = Vector3.new(0, -1, 0), cap = bottom },
	}
	for _, f in ipairs(faces) do
		local pos = c + f.d * r
		local up = (math.abs(f.d.Y) > 0.5) and Vector3.new(0, 0, 1) or Vector3.new(0, 1, 0)
		local mid = f.cap or top:Lerp(bottom, 0.75)
		local p = part({ Name = "SkyWall", Size = Vector3.new(r * 2 + 4, r * 2 + 4, 1), Color = mid, Material = Enum.Material.Neon,
			CFrame = CFrame.lookAt(pos, c, up) }, folder)
		local sg = inst("SurfaceGui", { Face = Enum.NormalId.Front, LightInfluence = 0, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
			CanvasSize = Vector2.new(1024, 1024), ClipsDescendants = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, p)
		pcall(function() sg.Brightness = 1 end)
		local fr = inst("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = PURE, BorderSizePixel = 0 }, sg)
		if f.cap then fr.BackgroundColor3 = f.cap else inst("UIGradient", { Rotation = 90, Color = ColorSequence.new(top, bottom) }, fr) end
		if starsImg and f.d.Y > -0.5 then
			inst("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = starsImg, ImageColor3 = starsTint or PURE,
				ImageTransparency = starsTransp or 0.4, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(tile or 384, tile or 384), ZIndex = 2 }, sg)
		end
	end
	return folder
end

-- ================= the screen guis =================
-- gui: full-bleed layers (backdrops, flashes, the letterbox bars on top). ui: the UI layer inside the device safe inset, above the bars.
local gui = inst("ScreenGui", { Name = "SOPBlessingCutscene", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 2000,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = false })
pcall(function() gui.ScreenInsets = Enum.ScreenInsets.None end)
gui:SetAttribute("PanelHudKeep", true)
gui.Parent = pgui
local ui = inst("ScreenGui", { Name = "SOPBlessingCutsceneUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 2001,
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

-- ================= sounds (each scene's own CUES table) =================
local function gameVolume()
	local v = player:GetAttribute("GameVolume")
	return (type(v) == "number") and math.clamp(v, 0, 1) or 1
end
local function makeBank(cues)
	local folder = Instance.new("Folder")
	folder.Name = "SOPBlessingCutsceneAudio"
	local group = Instance.new("SoundGroup")
	group.Name = "SOPBlessingCutsceneGroup" -- our own group (the game's sliders + round compressor don't touch it), Game Volume only
	group.Volume = gameVolume()
	group.Parent = folder
	local bank = { folder = folder, group = group, s = {} }
	for _, c in ipairs(cues or {}) do
		if c.id then
			local s = Instance.new("Sound")
			s.Name = c.key
			s.SoundId = "rbxassetid://" .. tostring(c.id)
			s.Volume = c.vol or 0.6
			s.Looped = c.looped == true
			s.SoundGroup = group
			s.Parent = folder
			bank.s[c.key] = s
		end
	end
	folder.Parent = SoundService
	return bank
end

-- ================= fonts =================
-- StarterGui.SOPClientScripts.FontEnforcer sets Font = FredokaOne on every label added to PlayerGui. Each label here keeps its own
-- FontFace: set after parenting, and put back (deferred) whenever anything changes it.
local function lockFont(t, face)
	if not face then return end
	t.FontFace = face
	t:GetPropertyChangedSignal("FontFace"):Connect(function()
		if t.FontFace ~= face then
			task.defer(function() if t.Parent and t.FontFace ~= face then t.FontFace = face end end)
		end
	end)
	task.defer(function() if t.Parent and t.FontFace ~= face then t.FontFace = face end end)
end
local function faceOf(font, weight, style)
	local f = Font.fromEnum(font)
	if weight or style then pcall(function() f = Font.new(f.Family, weight or f.Weight, style or f.Style) end) end
	return f
end
local function textWidth(s, size, font)
	local ok, v = pcall(function() return TextService:GetTextSize(s, size, font, Vector2.new(10000, 1000)).X end)
	return (ok and type(v) == "number") and v or (#s * size * 0.8)
end

-- ================= 2D helpers =================
local function full(parent, props)
	local f = inst("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundColor3 = BLACK }, parent)
	for k, v in pairs(props or {}) do f[k] = v end
	return f
end
local function text(parent, props)
	props = props or {}
	local face = props.FontFace or faceOf(props.Font or Enum.Font.GothamBold)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.TextColor3 = PURE
	t.TextScaled = false
	t.TextWrapped = true
	t.RichText = false
	for k, v in pairs(props) do if k ~= "Font" and k ~= "FontFace" then t[k] = v end end
	t.FontFace = face
	t.Parent = parent
	lockFont(t, face)
	return t
end
local function img(parent, image, props)
	local i = inst("ImageLabel", { BackgroundTransparency = 1, Image = image, AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0 }, nil)
	for k, v in pairs(props or {}) do i[k] = v end
	i.Parent = parent
	return i
end
local function corner(o, r) return inst("UICorner", { CornerRadius = UDim.new(0, r) }, o) end
local function stroke(o, color, th, tr)
	return inst("UIStroke", { Color = color, Thickness = th, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end
local function tstroke(o, color, th, tr)
	return inst("UIStroke", { Color = color, Thickness = th, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, o)
end
local function hex3(t) -- SopUI palette ("FFD43B") -> Color3
	local out = {}
	for i, h in ipairs(t) do out[i] = Color3.fromRGB(tonumber(string.sub(h, 1, 2), 16), tonumber(string.sub(h, 3, 4), 16), tonumber(string.sub(h, 5, 6), 16)) end
	return out
end
-- the rarity pill's colours: LEGENDARY = the roll screen's gold, MYTHICAL = the roll screen's pink (what RollView draws, like Infinity),
-- CELESTIAL = pale celestial gold (255, 230, 140)
local function rarityColors(rarity)
	local pal = ({ LEGENDARY = { "FFD43B", "FFAE1F", "FF8A0A" }, MYTHICAL = { "FFA3D2", "FF6FB5", "E2408F" } })[rarity]
	if rarity == "CELESTIAL" then return { Color3.fromRGB(255, 246, 206), Color3.fromRGB(255, 230, 140), Color3.fromRGB(226, 188, 88) } end
	local cols = hex3(pal or { "FFD43B", "FFAE1F", "FF8A0A" })
	pcall(function()
		if SopUI and SopUI.cols3 and SopUI.RARITY and rarity ~= "CELESTIAL" then
			local c = SopUI.cols3(SopUI.RARITY[rarity] or "gold")
			if type(c) == "table" and typeof(c[1]) == "Color3" then cols = c end
		end
	end)
	return cols
end

-- ================= the placeholder avatar: a plain DEFAULT R6 Roblox rig, built here (no model asset, nothing edited) =================
-- Standard R6 sizes + joints (Head 2x1x1 with the classic head mesh + default face, Torso 2x2x1, limbs 1x2x1), classic default colours.
local R6_COLORS = { Head = Color3.fromRGB(245, 205, 48), Torso = Color3.fromRGB(13, 105, 172), ["Left Arm"] = Color3.fromRGB(245, 205, 48),
	["Right Arm"] = Color3.fromRGB(245, 205, 48), ["Left Leg"] = Color3.fromRGB(164, 189, 71), ["Right Leg"] = Color3.fromRGB(164, 189, 71) }
local function buildDefaultR6(name)
	local m = Instance.new("Model")
	m.Name = name or "DefaultR6"
	local function limb(n, size)
		local p = Instance.new("Part")
		p.Name = n
		p.Size = size
		p.Color = R6_COLORS[n] or Color3.fromRGB(163, 162, 165)
		p.Material = Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.Anchored, p.CastShadow = false, false, false, true, false, false
		p.Parent = m
		return p
	end
	local hrp = limb("HumanoidRootPart", Vector3.new(2, 2, 1))
	hrp.Transparency = 1
	hrp.Anchored = true
	local torso = limb("Torso", Vector3.new(2, 2, 1))
	local head = limb("Head", Vector3.new(2, 1, 1))
	inst("SpecialMesh", { MeshType = Enum.MeshType.Head, Scale = Vector3.new(1.25, 1.25, 1.25) }, head)
	inst("Decal", { Name = "face", Texture = "rbxasset://textures/face.png", Face = Enum.NormalId.Front }, head)
	local la, ra = limb("Left Arm", Vector3.new(1, 2, 1)), limb("Right Arm", Vector3.new(1, 2, 1))
	local ll, rl = limb("Left Leg", Vector3.new(1, 2, 1)), limb("Right Leg", Vector3.new(1, 2, 1))
	local function motor(n, p0, p1, c0, c1)
		local j = Instance.new("Motor6D")
		j.Name, j.Part0, j.Part1, j.C0, j.C1 = n, p0, p1, c0, c1
		j.Parent = p0
		return j
	end
	local R = CFrame.fromMatrix(Vector3.new(), Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(0, 1, 0)) -- R6 root/neck basis
	local RS_ = CFrame.fromMatrix(Vector3.new(), Vector3.new(0, 0, -1), Vector3.new(0, 1, 0), Vector3.new(1, 0, 0)) -- right side basis
	local LS_ = CFrame.fromMatrix(Vector3.new(), Vector3.new(0, 0, 1), Vector3.new(0, 1, 0), Vector3.new(-1, 0, 0)) -- left side basis
	motor("RootJoint", hrp, torso, R, R)
	motor("Neck", torso, head, CFrame.new(0, 1, 0) * R, CFrame.new(0, -0.5, 0) * R)
	motor("Right Shoulder", torso, ra, CFrame.new(1, 0.5, 0) * RS_, CFrame.new(-0.5, 0.5, 0) * RS_)
	motor("Left Shoulder", torso, la, CFrame.new(-1, 0.5, 0) * LS_, CFrame.new(0.5, 0.5, 0) * LS_)
	motor("Right Hip", torso, rl, CFrame.new(1, -1, 0) * RS_, CFrame.new(0.5, 1, 0) * RS_)
	motor("Left Hip", torso, ll, CFrame.new(-1, -1, 0) * LS_, CFrame.new(-0.5, 1, 0) * LS_)
	local hum = Instance.new("Humanoid")
	pcall(function() hum.RigType = Enum.HumanoidRigType.R6 end)
	hum.Parent = m
	m.PrimaryPart = hrp
	return m
end

-- R6 poses, as rotations in the parent part's space (x right, y up, -z forward): { pitch, yaw, roll }. Transform = rot0^-1 * R * rot0
-- (rot0 = the joint's C0 rotation), so the same numbers read the same on the placeholder and on a real R6 avatar later.
local BASE_POSES = {
	idle = { ["Right Shoulder"] = { 0.08, 0, 0.16 }, ["Left Shoulder"] = { 0.08, 0, -0.16 }, ["Right Hip"] = { -0.06, 0, 0.03 },
		["Left Hip"] = { 0.06, 0, -0.03 }, Neck = { 0, 0, 0 }, RootJoint = { 0, 0, 0 } },
	hero = { ["Right Shoulder"] = { 0.06, 0, 0.3 }, ["Left Shoulder"] = { 0.04, 0, -0.22 }, ["Right Hip"] = { -0.03, 0, 0.11 },
		["Left Hip"] = { 0.03, 0, -0.11 }, Neck = { 0.1, -0.06, 0 }, RootJoint = { 0, 0.08, 0 } },
}
local function poseCF(v) return CFrame.Angles(0, v[2], 0) * CFrame.Angles(v[1], 0, v[3]) end

local function buildAvatar(st, scene)
	local m = nil
	local want = scene.avatar
	if want and want ~= "DEFAULT_R6" then
		local folder = RS:FindFirstChild("SOPBlessingCutsceneRigs")
		local src = folder and folder:FindFirstChild(want)
		if src then pcall(function() m = src:Clone() end) end
	end
	if not m then m = buildDefaultR6(scene.key or "Avatar") end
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
	pcall(function() local an = hum:FindFirstChildOfClass("Animator") if an then an:Destroy() end end)
	m:PivotTo(CFrame.new(STAGE))
	m.Parent = st.world
	local motors = {}
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("Motor6D") then motors[d.Name] = { m = d, rot0 = d.C0 - d.C0.Position, cur = CFrame.new() } end
	end
	local poses = table.clone(BASE_POSES)
	for k, v in pairs(scene.poses or {}) do poses[k] = v end
	st.avatar = { model = m, hrp = hrp, hum = hum, motors = motors, pose = "idle", poses = poses, breathe = 1,
		head = m:FindFirstChild("Head"), torso = m:FindFirstChild("Torso"), ra = m:FindFirstChild("Right Arm"), la = m:FindFirstChild("Left Arm") }
	return st.avatar
end
local function setPose(st, name, dur, style)
	local av = st.avatar
	if not av then return end
	av.poseFrom = {}
	for k, mo in pairs(av.motors) do av.poseFrom[k] = mo.cur end
	av.pose, av.poseT0, av.poseDur, av.poseStyle = name, os.clock(), dur or 0.6, style
end
local function drivePose(st, t)
	local av = st.avatar
	if not av then return end
	local target = av.poses[av.pose] or av.poses.idle
	local u = math.clamp((os.clock() - (av.poseT0 or 0)) / math.max(av.poseDur or 0.6, 0.01), 0, 1)
	if av.poseStyle == "snap" then u = 1 - (1 - u) ^ 4 elseif av.poseStyle == "back" then
		local c1, c3 = 1.9, 2.9
		u = 1 + c3 * (u - 1) ^ 3 + c1 * (u - 1) ^ 2
	else u = u * u * (3 - 2 * u) end
	local b = av.breathe or 1
	local breath = math.sin(t * 2.2) * b
	local sway = math.sin(t * 0.7) * b
	for k, mo in pairs(av.motors) do
		local v = target[k] or { 0, 0, 0 }
		local goal = poseCF(v)
		if k == "Right Shoulder" or k == "Left Shoulder" then
			goal = goal * CFrame.Angles(0.025 * breath, 0, (k == "Right Shoulder" and 1 or -1) * 0.02 * breath)
		elseif k == "Neck" then
			goal = goal * CFrame.Angles(-0.02 * breath, 0.03 * sway, 0)
		elseif k == "RootJoint" then
			goal = goal * CFrame.Angles(0.012 * breath, 0.03 * sway, 0.01 * sway)
		end
		local from = (av.poseFrom and av.poseFrom[k]) or mo.cur
		mo.cur = from:Lerp(goal, u)
		pcall(function() mo.m.Transform = mo.rot0:Inverse() * mo.cur * mo.rot0 end)
	end
end
-- world position of a point given in a body part's local space (after the current pose)
local function partPoint(av, partName, localPos)
	local p = av and av.model:FindFirstChild(partName)
	if not p then return av and av.hrp.Position or STAGE end
	return (p.CFrame * CFrame.new(localPos or Vector3.new())).Position
end

-- ================= cleanup / restore =================
local function restoreWorld(st)
	if st.restored then return end
	st.restored = true
	pcall(function() RunService:UnbindFromRenderStep("SOPBlessingCutscene") end)
	for _, c in ipairs(st.conns) do pcall(function() c:Disconnect() end) end
	st.conns = {}
	for _, o in ipairs(st.trash) do pcall(function() o:Destroy() end) end
	st.trash = {}
	pcall(function() if st.world then st.world:Destroy() end end)
	pcall(function() if st.bank then for _, s in pairs(st.bank.s) do s:Stop() end st.bank.folder:Destroy() end end)
	st.bank = nil
	for _, c in ipairs(st.coreWas or {}) do pcall(function() StarterGui:SetCoreGuiEnabled(c.t, c.was) end) end
	st.coreWas = {}
	for _, tw in ipairs(st.lightTweens or {}) do pcall(function() tw:Cancel() end) end
	st.lightTweens = {}
	if st.light then
		-- every Lighting property the cutscene touched goes back to exactly what it was (the cutscene owned Lighting while it played)
		for k, v in pairs(st.light) do pcall(function() Lighting[k] = v end) end
		st.light = nil
	end
	for _, e in ipairs(st.effectsOff or {}) do pcall(function() e.o[e.prop] = e.was end) end
	st.effectsOff = {}
	for _, d in ipairs(st.ducked or {}) do pcall(function() if math.abs(d.g.Volume - d.set) < 1e-3 then d.g.Volume = d.was end end) end
	st.ducked = {}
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
	for o, h in pairs(st.held or {}) do if h.want and o.Parent then pcall(function() o.Visible = true end) end end
	st.held = nil
	pcall(function() if st.root then st.root:Destroy() end end)
	pcall(function() if st.uiRoot then st.uiRoot:Destroy() end end)
	gui.Enabled = false
	ui.Enabled = false
	gui:SetAttribute("Playing", nil)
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

-- =====================================================================================================================
-- THE PLAYER: runs one scene (a ModuleScript child) with Infinity's grammar
-- =====================================================================================================================
local DEFAULT_T = { bars = 0.05, quote = 1.0, typeStart = 1.4, cps = 18, commaPause = 0.3, quoteOut = 6.0, power = 6.4,
	trans = 13.0, black = 15.2, reveal = 16.5, uiDelay = 0.8, tapDelay = 1.1, speechDelay = 1.8, hardMax = 240 }

local function run(info, scene)
	local st = { conns = {}, trash = {}, ups = {}, events = {}, ducked = {}, effectsOff = {}, info = info, done = false, scene = scene }
	S = st
	gui:SetAttribute("Playing", scene.key)
	local T = table.clone(DEFAULT_T)
	for k, v in pairs(scene.T or {}) do T[k] = v end
	T.ui, T.tapOk, T.speech = T.reveal + T.uiDelay, T.reveal + T.tapDelay, T.reveal + T.speechDelay
	st.T = T
	local clockStart = os.clock()
	local function now() return os.clock() - clockStart end
	local QUAL = 1
	pcall(function() if SopUI and SopUI.lowGfx and SopUI.lowGfx() then QUAL = 0.6 end end)
	local reduced = player:GetAttribute("ReducedMotion") == true

	-- the reveal's data, read from the game's own tables
	local rarity = info.rarity or "LEGENDARY"
	pcall(function()
		local C = require(RS:WaitForChild("BlessingCatalog", 3))
		local b = C.get(info.blessing)
		if b and b.rarity then rarity = b.rarity end
	end)
	local ability = {}
	pcall(function()
		local KA = require(RS:WaitForChild("KitAbilities", 3))
		local d = KA[info.blessing]
		if type(d) == "table" then ability = { name = d.name, desc = d.desc, cd = d.cooldown } end
	end)
	st.rarity, st.ability = rarity, ability

	-- ---------- the two GUI roots ----------
	local root = inst("Frame", { Name = "Root", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui)
	st.root = root
	local uiRoot = inst("Frame", { Name = "UIRoot", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, ui)
	st.uiRoot = uiRoot
	local vp = viewport()
	local aspect = vp.X / math.max(vp.Y, 1)
	local barFrac = aspect >= 2.15 and 0.095 or 0.11
	local barPx = math.floor(vp.Y * barFrac + 0.5)
	-- full-bleed layer order (ZIndex): backdrops 2-12, quote text 13, scene overlays 14-16, flash 17, black 18, letterbox bars 20
	local blackout = full(root, { Name = "Black", ZIndex = 18, BackgroundTransparency = 0 })
	local flash = full(root, { Name = "Flash", ZIndex = 17, BackgroundColor3 = PURE, BackgroundTransparency = 1 })
	local bars = {}
	for i = 1, 2 do
		bars[i] = inst("Frame", { Name = i == 1 and "BarTop" or "BarBottom", BackgroundColor3 = BLACK, BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, 0), ZIndex = 20, AnchorPoint = Vector2.new(0, i == 1 and 0 or 1), Position = UDim2.fromScale(0, i == 1 and 0 or 1) }, root)
	end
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

	-- ---------- world / camera / lighting ----------
	local world = inst("Model", { Name = "SOPBlessingCutsceneStage" }, workspace)
	st.world = world
	st.bank = info.bank
	info.bank = nil
	pcall(function() if st.bank then st.bank.group.Volume = gameVolume() end end)
	pcall(function()
		for _, g in ipairs(SoundService:GetDescendants()) do
			if g:IsA("SoundGroup") and (g.Name == "SOP_Music" or g.Name == "SOP_Ambience") then
				table.insert(st.ducked, { g = g, was = g.Volume, set = 0 })
			end
		end
	end)
	local cam = workspace.CurrentCamera
	st.cam = { ctype = cam.CameraType, subject = cam.CameraSubject, fov = cam.FieldOfView, cf = cam.CFrame }
	local look = scene.look or {}
	local bloom = inst("BloomEffect", { Name = "SOPBlessingCutsceneBloom", Intensity = look.bloomIntensity or 0.4, Size = look.bloomSize or 18,
		Threshold = look.bloomThreshold or 1.5, Enabled = false }, cam)
	local cc = inst("ColorCorrectionEffect", { Name = "SOPBlessingCutsceneCC", Brightness = 0, Contrast = look.contrast or 0.08,
		Saturation = look.saturation or 0, TintColor = look.tint or PURE, Enabled = false }, cam)
	local blur = inst("BlurEffect", { Name = "SOPBlessingCutsceneBlur", Size = 0, Enabled = false }, cam)
	for _, o in ipairs({ bloom, cc, blur }) do table.insert(st.trash, o) end

	local camCF = CFrame.lookAt(STAGE + Vector3.new(0, 1, -12), STAGE)
	local camFov = 50
	local shake = 0
	local sceneOn = false
	local function setCam(cf, fov) camCF = cf if fov then camFov = fov end end
	local function setShake(v) shake = v end

	-- Lighting: every property a scene sets is remembered once and put back on close (only if it is still the value we set)
	st.light, st.lightSet = {}, {}
	local function setLight(props)
		for k, v in pairs(props) do
			local ok, was = pcall(function() return Lighting[k] end)
			if ok then
				if st.light[k] == nil then st.light[k] = was end
				pcall(function() Lighting[k] = v end)
				pcall(function() st.lightSet[k] = Lighting[k] end)
			end
		end
	end
	-- tween Lighting (remembered the same way; cancelled + put back on close)
	st.lightTweens = {}
	local function lightTo(props, dur)
		for k, v in pairs(props) do
			local ok, was = pcall(function() return Lighting[k] end)
			if ok and st.light[k] == nil then st.light[k] = was end
		end
		if not dur or dur <= 0 then for k, v in pairs(props) do pcall(function() Lighting[k] = v end) end return end
		local okT, tw = pcall(function() return TweenService:Create(Lighting, TweenInfo.new(dur, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), props) end)
		if okT and tw then table.insert(st.lightTweens, tw) tw:Play() else for k, v in pairs(props) do pcall(function() Lighting[k] = v end) end end
	end
	local function enterWorld()
		if st.done or sceneOn then return end
		sceneOn = true
		local base = { Brightness = 0, Ambient = Color3.fromRGB(30, 30, 36), OutdoorAmbient = Color3.fromRGB(24, 24, 30), ExposureCompensation = 0,
			ColorShift_Top = BLACK, ColorShift_Bottom = BLACK, FogStart = 100000, FogEnd = 100000, EnvironmentDiffuseScale = 0, EnvironmentSpecularScale = 0.1 }
		for k, v in pairs(scene.lighting or {}) do base[k] = v end
		setLight(base)
		-- the game's own post effects, sky bodies, atmosphere and clouds are off while the cutscene owns the screen (each goes back exactly)
		local function off(o, prop, v)
			local ok, was = pcall(function() return o[prop] end)
			if ok and was ~= v then
				table.insert(st.effectsOff, { o = o, prop = prop, was = was })
				pcall(function() o[prop] = v end)
			end
		end
		for _, e in ipairs(Lighting:GetChildren()) do
			if e:IsA("PostEffect") then off(e, "Enabled", false)
			elseif e:IsA("Sky") then off(e, "CelestialBodiesShown", false) off(e, "StarCount", 0)
			elseif e:IsA("Atmosphere") then off(e, "Density", 0) off(e, "Haze", 0) off(e, "Glare", 0) end
		end
		pcall(function()
			local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds")
			if clouds then off(clouds, "Enabled", false) end
		end)
		bloom.Enabled = true
		cc.Enabled = true
		blur.Enabled = true
	end

	RunService:BindToRenderStep("SOPBlessingCutscene", Enum.RenderPriority.Camera.Value + 5, function(dt)
		if st.done then return end
		local t = now()
		for _, ev in ipairs(st.events) do
			if not ev.done and t >= ev.t then
				ev.done = true
				local ok, err = pcall(ev.fn, t)
				if not ok then warn("[SOPBlessingCutscenes] " .. tostring(err)) end
			end
		end
		for i = #st.ups, 1, -1 do
			local u = st.ups[i]
			local ok, keep = pcall(u, t, dt)
			if not ok then warn("[SOPBlessingCutscenes] " .. tostring(keep)) table.remove(st.ups, i)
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
		if st.avatar and st.avatar.model.Parent then drivePose(st, t) end
		if t > T.hardMax then abort(st) end
	end)
	local function at(t, fn) table.insert(st.events, { t = t, fn = fn }) end
	local function every(fn) table.insert(st.ups, fn) end

	-- abort rules: a round starts, the player dies (a new body in the lobby is not a reason to stop)
	table.insert(st.conns, player:GetAttributeChangedSignal("InRound"):Connect(function()
		if player:GetAttribute("InRound") then abort(st) end
	end))
	local rev = RS:FindFirstChild("RoundUIEvent")
	-- v498 (bug 1): a player who sits the round out because of this cutscene keeps watching it; only being put in the round stops it
	if rev then table.insert(st.conns, rev.OnClientEvent:Connect(function(a) if a == "RoundStart" and player:GetAttribute("InRound") then abort(st) end end)) end
	local function bindDeath(char)
		local h = char and (char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 5))
		if h and not st.done then table.insert(st.conns, h.Died:Connect(function() abort(st) end)) end
	end
	bindDeath(player.Character)
	table.insert(st.conns, player.CharacterAdded:Connect(function(c) task.spawn(bindDeath, c) end))

	-- hide the game UI (PanelHud) + Roblox's chat / player list / backpack / emotes / health; the Roblox menu + mic top bar stay
	gui.Enabled = true
	ui.Enabled = true
	st.coreWas = {}
	for _, ct in ipairs({ Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Chat, Enum.CoreGuiType.Backpack, Enum.CoreGuiType.EmotesMenu, Enum.CoreGuiType.Health }) do
		local ok, was = pcall(function() return StarterGui:GetCoreGuiEnabled(ct) end)
		if ok and was then
			table.insert(st.coreWas, { t = ct, was = was })
			pcall(function() StarterGui:SetCoreGuiEnabled(ct, false) end)
		end
	end
	if hud then local ok = pcall(function() hud:hide() end) st.hudHidden = ok end
	-- stay on top of anything the game pops up mid-cinematic (e.g. the round-end VICTORY panel): our two guis always sit just above the
	-- highest DisplayOrder in PlayerGui (the game's guis themselves are never touched)
	local function stayOnTop()
		local mx = 0
		for _, g in ipairs(pgui:GetChildren()) do
			if g:IsA("ScreenGui") and g ~= gui and g ~= ui and g.Enabled then mx = math.max(mx, g.DisplayOrder) end
		end
		if mx >= gui.DisplayOrder then gui.DisplayOrder = mx + 1 ui.DisplayOrder = mx + 2 end
	end
	pcall(stayOnTop)
	local topT = 0
	every(function(t)
		if t - topT > 0.2 then topT = t pcall(stayOnTop) end
		return true
	end)
	-- guis the game turns ON mid-cinematic (e.g. the round-end VICTORY panel, seen leaking into a recording on v480) are hidden until the
	-- close by hiding their top-level frames (never their Enabled: WinScreenV2 re-asserts Enabled), then every frame gets back the
	-- Visible state the game last asked for. Guis already on at the start are left to PanelHud.
	st.held = {}
	pcall(function()
		local startOn = {}
		for _, g in ipairs(pgui:GetChildren()) do if g:IsA("ScreenGui") and g.Enabled then startOn[g] = true end end
		local function holdObj(o)
			if st.held[o] or st.done or not o:IsA("GuiObject") then return end
			local h = { want = o.Visible, echo = 0 }
			st.held[o] = h
			local function force() if o.Visible then h.echo += 1 o.Visible = false end end
			table.insert(st.conns, o:GetPropertyChangedSignal("Visible"):Connect(function()
				if o.Visible then h.want = true if not st.done then pcall(force) end
				elseif h.echo > 0 then h.echo -= 1
				else h.want = false end
			end))
			force()
		end
		local function watchGui(g)
			if g == gui or g == ui or g.Name == "RollUI" or not g:IsA("ScreenGui") or startOn[g] then return end
			local function sweep() if g.Enabled and not st.done then for _, c in ipairs(g:GetChildren()) do pcall(holdObj, c) end end end
			table.insert(st.conns, g:GetPropertyChangedSignal("Enabled"):Connect(function() pcall(sweep) end))
			table.insert(st.conns, g.ChildAdded:Connect(function(c) if g.Enabled then task.defer(function() pcall(holdObj, c) end) end end))
			sweep()
		end
		for _, g in ipairs(pgui:GetChildren()) do pcall(watchGui, g) end
		table.insert(st.conns, pgui.ChildAdded:Connect(function(g) task.defer(function() pcall(watchGui, g) end) end))
	end)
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

	-- ---------- the API a scene module gets ----------
	local E = {
		st = st, scene = scene, T = T, vp = vp, SC = SC, barFrac = barFrac, aspect = aspect, root = root, uiRoot = uiRoot, band = band,
		world = world, center = STAGE, FRONT = FRONT, IMG = IMG, AUDIO = AUDIO, QUAL = QUAL, reduced = reduced, rarity = rarity, ability = ability,
		isNew = info.isNew == true, blackout = blackout, flashFrame = flash, bars = bars, cc = cc, bloom = bloom, blur = blur,
		inst = inst, part = part, tween = tween, lerp = lerp, clamp01 = clamp01, smooth = smooth, sine = sine, easeOut = easeOut, easeIn = easeIn,
		nsk = nsk, cs = cs, cseq = cseq, rnd = rnd, bulk = bulk, emitter = emitter, billboard = billboard, anchorPart = anchorPart, spot = spot,
		pointLight = pointLight, backdrop = backdrop, full = full, text = text, img = img, corner = corner, stroke = stroke, tstroke = tstroke,
		faceOf = faceOf, lockFont = lockFont, textWidth = textWidth, now = now, at = at, every = every, setCam = setCam, setShake = setShake,
		setLight = setLight, lightTo = lightTo, enterWorld = enterWorld, skybox = skybox, PURE = PURE, BLACK = BLACK,
	}
	function E.trash(o) table.insert(st.trash, o) return o end
	function E.setPose(name, dur, style) setPose(st, name, dur, style) end
	function E.partPoint(partName, localPos) return partPoint(st.avatar, partName, localPos) end
	function E.cue(key, vol, from)
		local s = st.bank and st.bank.s[key]
		if not s then return nil end
		pcall(function() if vol then s.Volume = vol end s.TimePosition = from or 0 s:Play() end)
		return s
	end
	-- a white (or coloured) flash that never holds longer than ~2 frames at 60 fps unless asked
	function E.flash(color, hold, fadeOut, peak)
		flash.BackgroundColor3 = color or PURE
		flash.BackgroundTransparency = 1 - (peak or 1)
		local h = math.min(hold or 0.017, 0.034)
		task.delay(h, function() if flash.Parent then tween(flash, math.min(fadeOut or 0.12, 0.15), { BackgroundTransparency = 1 }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out) end end)
	end
	function E.black(transp, dur) if dur and dur > 0 then tween(blackout, dur, { BackgroundTransparency = transp }) else blackout.BackgroundTransparency = transp end end
	function E.overlay(name, z) return full(root, { Name = name or "Overlay", ZIndex = z or 15, BackgroundTransparency = 1 }) end
	-- 3D -> screen (fallback to centre)
	function E.toScreen(pos)
		local c = workspace.CurrentCamera
		local ok, v, on = pcall(function() return c:WorldToViewportPoint(pos) end)
		if ok and v then return Vector2.new(v.X, v.Y), on and v.Z > 0 end
		return vp / 2, false
	end
	st.E = E

	-- the avatar (default R6 placeholder unless the scene names a real one)
	local av = buildAvatar(st, scene)
	E.av = av
	if av then av.hrp.CFrame = CFrame.new(STAGE) end

	-- every sound from the scene's CUES table
	for _, c in ipairs(scene.CUES or {}) do
		if c.id then
			at(c.at, function()
				local s = E.cue(c.key, c.fadeIn and 0 or c.vol, c.from)
				if s and c.fadeIn then tween(s, c.fadeIn, { Volume = c.vol }) end
				if s and c.len then
					task.delay(math.max(c.len - 0.08, 0), function()
						if s.Parent then tween(s, 0.08, { Volume = 0 }) task.delay(0.09, function() pcall(function() s:Stop() end) end) end
					end)
				end
			end)
		end
	end

	-- =================================================================================================================
	-- SHOT 1 - COLD OPEN: true black, the letterbox slides in (the scene may add its own first sign of life)
	-- =================================================================================================================
	at(T.bars, function()
		for _, b in ipairs(bars) do tween(b, 0.35, { Size = UDim2.new(1, 0, barFrac, 0) }, Enum.EasingStyle.Quart) end
	end)
	if scene.coldOpen then scene.coldOpen(E) end

	-- =================================================================================================================
	-- SHOT 2 - QUOTE CARD: the scene's own font, colours, typing style and background layers (the scene's emblem small and faint,
	-- always ABOVE the text block, never over a word)
	-- =================================================================================================================
	local Q = scene.quote
	local quote = full(root, { Name = "Quote", ZIndex = 2, BackgroundColor3 = PURE, BackgroundTransparency = 1 })
	inst("UIGradient", { Rotation = 90, Color = cseq({ { 0, Q.bgTop or BLACK }, { 0.55, Q.bgMid or Q.bgTop or BLACK }, { 1, Q.bgBot or BLACK } }) }, quote)
	E.quote = quote
	local QFONT = Q.font or Enum.Font.Garamond
	local qFace = faceOf(QFONT, Q.weight, Q.style)
	local TRACK = Q.track or 0.1
	local lines = Q.lines
	local function glyphText(c) return Q.upper and string.upper(c) or c end
	local function lineWidth(ln, size)
		local w, n = 0, 0
		for _, ch in utf8.codes(ln) do
			local c = glyphText(utf8.char(ch))
			w += (c == " ") and size * (Q.space or 0.3) or textWidth(c, size, QFONT)
			n += 1
		end
		return w + TRACK * size * math.max(n - 1, 0)
	end
	local base = Q.size or 44
	local qSize = base
	do
		local widest = 0
		for i, ln in ipairs(lines) do widest = math.max(widest, lineWidth(ln, base) * ((Q.lineScale and Q.lineScale[i]) or 1)) end
		qSize = math.floor(math.clamp(base * (vp.X * (Q.widthFrac or 0.84)) / math.max(widest, 1), 15, Q.maxSize or 60))
		qSize = math.min(qSize, math.floor((vp.Y * (1 - 2 * barFrac)) * (0.36 / math.max(#lines, 1))))
	end
	local lineGap = qSize * (Q.lineGap or 1.75)
	local glyphs, words = {}, {}
	local typed = 0
	local mode = Q.mode or "carve"
	local cps = Q.cps or T.cps
	local wordIdx = 0
	local tWord = T.typeStart
	for li, ln in ipairs(lines) do
		local size = math.floor(qSize * ((Q.lineScale and Q.lineScale[li]) or 1))
		local lw = lineWidth(ln, size)
		local y = 0.5 + ((li - 1) - (#lines - 1) / 2) * lineGap / math.max(vp.Y, 1) + (Q.yOffset or 0)
		local holder = inst("Frame", { Name = "QuoteLine" .. li, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, y), Size = UDim2.fromOffset(math.ceil(lw), math.floor(size * 1.4)), ZIndex = 12 }, quote)
		holder:SetAttribute("Text", ln)
		local x = 0
		local chars = {}
		for _, ch in utf8.codes(ln) do table.insert(chars, utf8.char(ch)) end
		local newWord = true
		for k, c in ipairs(chars) do
			local tc
			if mode == "slam" or mode == "tick" then
				if c ~= " " and newWord then
					wordIdx += 1
					tWord = T.typeStart + (wordIdx - 1) * (Q.wordGap or 0.34) + ((li > 1) and (Q.linePause or T.commaPause) * (li - 1) or 0)
					table.insert(words, { t = tWord })
				end
				newWord = (c == " ")
				tc = tWord
			else
				tc = T.typeStart + (typed / cps) + ((li > 1) and (Q.linePause or T.commaPause) * (li - 1) or 0)
			end
			typed += 1
			local g = glyphText(c)
			local cw = (g == " ") and size * (Q.space or 0.3) or textWidth(g, size, QFONT)
			if g ~= " " then
				local sh = nil
				if Q.shadow ~= false then
					sh = text(holder, { Name = "S", Text = g, FontFace = qFace, TextSize = size, TextColor3 = Q.shadowColor or BLACK, TextTransparency = 1,
						Position = UDim2.fromOffset(x + 2, 2), Size = UDim2.fromOffset(math.ceil(cw) + 2, math.floor(size * 1.4)), TextWrapped = false, ZIndex = 12 })
				end
				local gl = text(holder, { Name = "G", Text = g, FontFace = qFace, TextSize = size, TextColor3 = PURE, TextTransparency = 1,
					Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(math.ceil(cw) + 2, math.floor(size * 1.4)), TextWrapped = false, ZIndex = 13 })
				inst("UIGradient", { Rotation = 90, Color = ColorSequence.new(Q.top or PURE, Q.bot or Q.top or PURE) }, gl)
				local strk = nil
				if Q.strokeColor then strk = tstroke(gl, Q.strokeColor, Q.strokeThick or 1.5, 1) end
				table.insert(glyphs, { g = gl, s = sh, k = strk, t = tc, x = x, li = li, done = false, size = size, w = cw })
			end
			x += cw + TRACK * size
		end
		typed += 1
	end
	st.glyphs = glyphs
	local lastGlyph = 0
	for _, g in ipairs(glyphs) do lastGlyph = math.max(lastGlyph, g.t) end
	st.quoteDoneAt = lastGlyph + 0.3
	-- the text block's box (screen px) so a scene's decor never covers a word; the emblem sits above it
	local blockTop = vp.Y * (0.5 + (Q.yOffset or 0)) - ((#lines - 1) * lineGap) / 2 - qSize * 0.7
	local blockBot = vp.Y * (0.5 + (Q.yOffset or 0)) + ((#lines - 1) * lineGap) / 2 + qSize * 0.8
	local blockW = 0
	for i, ln in ipairs(lines) do blockW = math.max(blockW, lineWidth(ln, math.floor(qSize * ((Q.lineScale and Q.lineScale[i]) or 1)))) end
	E.textBox = { top = blockTop, bottom = blockBot, left = vp.X / 2 - blockW / 2, right = vp.X / 2 + blockW / 2, size = qSize }
	st.textBox = E.textBox
	local emblem = nil
	if Q.emblem then
		local gap = math.max(8, qSize * 0.35)
		local topLimit = vp.Y * barFrac + 6
		local emH = math.clamp(blockTop - gap - topLimit, 0, qSize * (Q.emblemScale or 2.0))
		local emCY = blockTop - gap - emH / 2
		local ar = Q.emblemAspect or 1
		emblem = img(quote, Q.emblem, { Name = "Emblem", Position = UDim2.new(0.5, 0, 0, math.floor(emCY)), Size = UDim2.fromOffset(math.floor(emH * ar), math.floor(emH)),
			ImageColor3 = Q.emblemTint or PURE, ImageTransparency = 1, ZIndex = 7, Visible = emH >= 14 })
		st.emblemBox = { y0 = emCY - emH / 2, y1 = emCY + emH / 2, h = emH }
		E.emblem = emblem
	end
	if Q.cursor then -- a blinking block cursor that rides the typing (terminal style)
		E.cursor = inst("Frame", { Name = "Cursor", BackgroundColor3 = Q.cursorColor or Q.top or PURE, BorderSizePixel = 0, ZIndex = 13,
			Size = UDim2.fromOffset(math.max(3, math.floor(qSize * 0.5)), math.floor(qSize * 1.0)), AnchorPoint = Vector2.new(0, 0.5), Visible = false }, quote)
	end
	if scene.quoteDecor then scene.quoteDecor(E, quote) end

	at(T.quote, function()
		quote.BackgroundTransparency = 0
		if emblem then tween(emblem, 1.4, { ImageTransparency = Q.emblemTransp or 0.8 }) end
		blackout.BackgroundTransparency = 1
	end)
	local function glyphTo(g, e)
		g.g.TextTransparency = 1 - e
		if g.s then g.s.TextTransparency = 1 - (Q.shadowAlpha or 0.55) * e end
	end
	every(function(t)
		if t < T.quote then return true end
		if t > T.power + 1 or not quote.Parent then return false end
		if t < T.quoteOut then
			local lastShown = nil
			for _, g in ipairs(glyphs) do
				if t >= g.t then lastShown = g end
				if not g.done and t >= g.t then
					local u
					if mode == "type" then
						u = 1
						glyphTo(g, 1)
					elseif mode == "slam" then
						u = clamp01((t - g.t) / 0.16)
						local e = easeOut(u)
						glyphTo(g, math.min(1, u * 3))
						local s = 1 + 0.9 * (1 - e)
						g.g.TextSize = math.floor(g.size * s)
						g.g.Position = UDim2.fromOffset(g.x - g.w * (s - 1) / 2, -g.size * 0.2 * (s - 1))
						if u >= 1 then g.g.TextSize = g.size g.g.Position = UDim2.fromOffset(g.x, 0) end
					elseif mode == "ignite" then
						u = clamp01((t - g.t) / 0.5)
						glyphTo(g, easeOut(math.min(1, u * 2.5)))
						g.g.TextColor3 = (Q.hot or Color3.fromRGB(255, 236, 190)):Lerp(PURE, smooth(u))
						if g.k then g.k.Transparency = lerp(0.2, 0.75, smooth(u)) end
						g.g.Position = UDim2.fromOffset(g.x, 3 * (1 - easeOut(u)))
					elseif mode == "fade" then
						u = clamp01((t - g.t) / 0.7)
						local e = sine(u)
						glyphTo(g, e)
						g.g.Position = UDim2.fromOffset(g.x, -5 * (1 - e))
						if g.s then g.s.Position = UDim2.fromOffset(g.x + 2, 2 - 5 * (1 - e)) end
					elseif mode == "smoke" then
						u = clamp01((t - g.t) / 0.45)
						local e = easeOut(u)
						glyphTo(g, e)
						g.g.TextColor3 = (Q.smokeColor or Color3.fromRGB(90, 80, 100)):Lerp(PURE, smooth(u))
						g.g.Position = UDim2.fromOffset(g.x + 3 * (1 - e), 6 * (1 - e))
						if g.s then g.s.Position = UDim2.fromOffset(g.x + 2, 2 + 6 * (1 - e)) end
					elseif mode == "tick" then
						u = clamp01((t - g.t) / 0.12)
						glyphTo(g, u >= 1 and 1 or 0.6)
						g.g.Position = UDim2.fromOffset(g.x, -4 * (1 - u))
					else -- carve (Infinity's)
						u = clamp01((t - g.t) / 0.22)
						local e = easeOut(u)
						glyphTo(g, e)
						g.g.Position = UDim2.fromOffset(g.x, 4 * (1 - e))
						if g.s then g.s.Position = UDim2.fromOffset(g.x + 2, 2 + 4 * (1 - e)) end
					end
					if u >= 1 then g.done = true end
				end
			end
			if E.cursor then
				local blink = (math.floor(t * 2.4) % 2 == 0)
				if lastShown and t < st.quoteDoneAt + 0.05 then
					local hp = lastShown.g.Parent
					E.cursor.Visible = true
					pcall(function()
						local qa = quote.AbsolutePosition
						E.cursor.Position = UDim2.fromOffset(hp.AbsolutePosition.X - qa.X + lastShown.x + lastShown.w + qSize * 0.12, hp.AbsolutePosition.Y - qa.Y + hp.AbsoluteSize.Y / 2)
					end)
				elseif lastShown then
					E.cursor.Visible = blink
				else
					E.cursor.Visible = blink and t >= T.quote + 0.2
					E.cursor.Position = UDim2.fromOffset(E.textBox.left, vp.Y * (0.5 + (Q.yOffset or 0)) - ((#lines - 1) * lineGap) / 2)
				end
			end
		end
		if scene.quoteUpdate then scene.quoteUpdate(E, t, t - T.quote) end
		return true
	end)
	at(T.quoteOut, function()
		for _, g in ipairs(glyphs) do
			g.done = true
			tween(g.g, 0.25, { TextTransparency = 1 })
			if g.s then tween(g.s, 0.25, { TextTransparency = 1 }) end
		end
		if emblem then tween(emblem, 0.25, { ImageTransparency = 1 }) end
		if E.cursor then E.cursor.Visible = false end
	end)
	-- the card hands over to the power shot (the scene may do its own exit instead)
	at(T.power, function()
		enterWorld()
		if scene.quoteExit then scene.quoteExit(E, quote)
		else
			tween(quote, 0.5, { BackgroundTransparency = 1 })
			for _, d in ipairs(quote:GetDescendants()) do
				if d:IsA("ImageLabel") then tween(d, 0.5, { ImageTransparency = 1 }) elseif d:IsA("Frame") then tween(d, 0.5, { BackgroundTransparency = 1 }) end
			end
			task.delay(0.6, function() if quote.Parent then quote.Visible = false end end)
		end
	end)

	-- =================================================================================================================
	-- SHOTS 3-5 - the scene's own power-up shot(s) and signature transition (scene.setup schedules them with E.at / E.every)
	-- =================================================================================================================
	if scene.setup then scene.setup(E) end

	-- =================================================================================================================
	-- SHOT 6 - ONE true-black beat
	-- =================================================================================================================
	at(T.black, function()
		blackout.BackgroundTransparency = 0
		flash.BackgroundTransparency = 1
		setShake(0)
		blur.Size = 0
		if scene.onBlack then scene.onBlack(E) end
	end)

	-- =================================================================================================================
	-- SHOT 7 - THE REVEAL (until a tap): the scene builds its set + camera (hero pose, slow push-in that never stops, rising particles);
	-- the UI is Infinity's layout in the scene's own fonts + colours: name banner, NEW! (first time only), BLESSING + rarity tags,
	-- the real ability card (KitAbilities), the speech box with the name plate, Tap to continue (the only exit)
	-- =================================================================================================================
	local rv = nil
	local function buildReveal()
		if rv or st.done then return end
		rv = scene.reveal(E) or {}
		st.rv = rv
		if av then
			av.hrp.CFrame = rv.avatarCF or CFrame.new(STAGE)
			setPose(st, rv.pose or "hero", 0.01)
		end
		if rv.camAt then setCam(rv.camAt(T.reveal)) end
	end
	at(T.black + 0.2, buildReveal)
	at(T.reveal, function()
		buildReveal()
		enterWorld()
		blackout.BackgroundTransparency = 0
		tween(blackout, T.revealFade or 1.3, { BackgroundTransparency = 1 }, Enum.EasingStyle.Sine)
		if rv.start then rv.start(E) end
	end)
	every(function(t, dt)
		if t < T.reveal or not rv then return true end
		local k = t - T.reveal
		if rv.camAt then
			local cf, fov = rv.camAt(t)
			setCam(cf, fov)
		end
		setShake(0)
		if rv.update then rv.update(t, k, dt) end
		return true
	end)

	local U = scene.ui or {}
	local ACC = U.accent or PURE
	local PANEL = U.panel or INK
	local u = {}
	local function scaled(o) inst("UIScale", { Scale = SC }, o) return o end
	at(T.ui, function()
		local banner = scaled(inst("Frame", { Name = "NameBanner", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 40, 0, 16 * SC),
			Size = UDim2.fromOffset(560, 96), BackgroundColor3 = PANEL, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 40 }, band))
		inst("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.35, 0.25), NumberSequenceKeypoint.new(1, 0.1) }) }, banner)
		local edge = inst("Frame", { Name = "Edge", AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.new(0.8, 0, 0, 3),
			BackgroundColor3 = ACC, BorderSizePixel = 0, ZIndex = 41, BackgroundTransparency = 1 }, banner)
		inst("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) }) }, edge)
		local bFace = faceOf(U.bannerFont or Enum.Font.Michroma, U.bannerWeight, U.bannerStyle)
		local bSize = U.bannerSize or 56
		local nameGlow = text(banner, { Name = "NameGlow", Text = scene.name, FontFace = bFace, TextSize = bSize, TextColor3 = U.glow or ACC, TextTransparency = 1,
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -22, 0.5, 0), Size = UDim2.new(1, -30, 1, 0), TextXAlignment = Enum.TextXAlignment.Right,
			TextWrapped = false, ZIndex = 41 })
		tstroke(nameGlow, U.glow or ACC, 5, 1)
		local name = text(banner, { Name = "Name", Text = scene.name, FontFace = bFace, TextSize = bSize, TextColor3 = PURE, TextTransparency = 1,
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -22, 0.5, 0), Size = UDim2.new(1, -30, 1, 0), TextXAlignment = Enum.TextXAlignment.Right,
			TextWrapped = false, ZIndex = 42 })
		if U.nameTop then inst("UIGradient", { Rotation = 90, Color = ColorSequence.new(U.nameTop, U.nameBot or U.nameTop) }, name) end
		local nameStroke = tstroke(name, U.nameStroke or ACC, 1.6, 1)
		u.banner, u.name = banner, name
		tween(banner, 0.55, { Position = UDim2.new(1, -24 * SC, 0, 16 * SC), BackgroundTransparency = 0 }, Enum.EasingStyle.Quart)
		tween(edge, 0.6, { BackgroundTransparency = 0.15 })
		tween(name, 0.5, { TextTransparency = 0 })
		tween(nameGlow, 0.7, { TextTransparency = 0.8 })
		tween(nameStroke, 0.6, { Transparency = 0.45 })
		local gs = nameGlow:FindFirstChildOfClass("UIStroke")
		if gs then tween(gs, 0.7, { Transparency = 0.86 }) end
	end)
	at(T.ui + 0.2, function()
		local row = scaled(inst("Frame", { Name = "Tags", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -24 * SC, 0, 122 * SC),
			Size = UDim2.fromOffset(440, 42), BackgroundTransparency = 1, ZIndex = 40 }, band))
		inst("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right,
			Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, row)
		local tagFace = faceOf(U.tagFont or Enum.Font.Michroma)
		local bl = inst("Frame", { Name = "BlessingTag", Size = UDim2.fromOffset(160, 40), BackgroundColor3 = PANEL, BackgroundTransparency = 0.15, LayoutOrder = 1, ZIndex = 41 }, row)
		corner(bl, 8) stroke(bl, PURE, 1.4, 0.45)
		text(bl, { Text = "BLESSING", FontFace = tagFace, TextSize = 17, Size = UDim2.fromScale(1, 1), ZIndex = 42, TextWrapped = false })
		local cols = rarityColors(rarity)
		local rw = math.max(200, math.floor(textWidth(string.upper(rarity), 17, U.tagFont or Enum.Font.Michroma) * 1.3 + (scene.tagIcon and 70 or 40)))
		local my = inst("Frame", { Name = "RarityTag", Size = UDim2.fromOffset(rw, 40), BackgroundColor3 = PURE, BackgroundTransparency = 0, LayoutOrder = 2, ZIndex = 41 }, row)
		corner(my, 8) stroke(my, PURE, 1.4, 0.3)
		inst("UIGradient", { Rotation = 90, Color = cseq({ { 0, cols[1] }, { 0.55, cols[2] }, { 1, cols[3] } }) }, my)
		if scene.tagIcon then
			img(my, scene.tagIcon, { Name = "TagIcon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(26, 26),
				ImageColor3 = PURE, ImageTransparency = 0.05, ZIndex = 42 })
		end
		local rt = text(my, { Text = string.upper(rarity), FontFace = tagFace, TextSize = 17, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
			Size = UDim2.new(1, scene.tagIcon and -48 or -24, 1, 0), ZIndex = 42, TextWrapped = false, TextXAlignment = scene.tagIcon and Enum.TextXAlignment.Right or Enum.TextXAlignment.Center })
		tstroke(rt, cols[3]:Lerp(BLACK, 0.72), 1.8, 0)
		u.tags, u.rarityTag = row, my
		row.Position = UDim2.new(1, 30, 0, 122 * SC)
		tween(row, 0.45, { Position = UDim2.new(1, -24 * SC, 0, 122 * SC) }, Enum.EasingStyle.Quart)
	end)
	at(T.ui + 0.4, function()
		if not ability.name then return end
		local card = scaled(inst("Frame", { Name = "AbilityCard", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -24 * SC, 0, 178 * SC),
			Size = UDim2.fromOffset(470, 132), BackgroundColor3 = PANEL, BackgroundTransparency = 1, ZIndex = 40 }, band))
		corner(card, 12)
		local cst = stroke(card, ACC, 1.5, 1)
		local title = text(card, { Name = "AbilityName", Text = ability.name, Font = U.titleFont or Enum.Font.Sarpanch, TextSize = 32, Size = UDim2.new(1, -150, 0, 40),
			Position = UDim2.fromOffset(20, 12), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 41, TextWrapped = false, TextTransparency = 1, TextScaled = false })
		local cd = text(card, { Name = "Cooldown", Text = ability.cd and (tostring(ability.cd) .. "s cooldown") or "", Font = Enum.Font.GothamBold, TextSize = 17,
			TextColor3 = U.cdColor or ACC, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 22), Size = UDim2.fromOffset(140, 24),
			TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 41, TextTransparency = 1 })
		local desc = text(card, { Name = "AbilityDesc", Text = ability.desc or "", Font = U.descFont or Enum.Font.GothamMedium, TextSize = 19, TextColor3 = Color3.fromRGB(226, 226, 236),
			Size = UDim2.new(1, -40, 0, 70), Position = UDim2.fromOffset(20, 54), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
			ZIndex = 41, TextTransparency = 1 })
		pcall(function() desc.TextScaled = true end)
		inst("UITextSizeConstraint", { MaxTextSize = 19, MinTextSize = 12 }, desc)
		u.card = card
		tween(card, 0.45, { BackgroundTransparency = 0.22 })
		tween(cst, 0.45, { Transparency = 0.45 })
		for _, l in ipairs({ title, cd, desc }) do tween(l, 0.5, { TextTransparency = 0 }) end
	end)
	at(T.ui + 0.6, function()
		if not info.isNew then return end
		local cols = rarityColors(rarity)
		local stamp = scaled(inst("Frame", { Name = "NewStamp", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 110 * SC, 0, 52 * SC),
			Size = UDim2.fromOffset(150, 62), BackgroundColor3 = PURE, Rotation = -8, ZIndex = 45 }, band))
		corner(stamp, 14) stroke(stamp, PURE, 3, 0)
		inst("UIGradient", { Rotation = 90, Color = ColorSequence.new(cols[1], cols[3]) }, stamp)
		local nt = text(stamp, { Text = "NEW!", Font = Enum.Font.FredokaOne, TextSize = 40, Size = UDim2.fromScale(1, 1), ZIndex = 46, TextWrapped = false })
		tstroke(nt, cols[3]:Lerp(BLACK, 0.6), 2.5, 0)
		local us = stamp:FindFirstChildOfClass("UIScale")
		if us then us.Scale = SC * 1.8 tween(us, 0.28, { Scale = SC }, Enum.EasingStyle.Back) end
		u.stamp = stamp
	end)
	at(T.speech, function()
		local box = scaled(inst("Frame", { Name = "SpeechBox", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14 * SC),
			Size = UDim2.fromOffset(760, 96), BackgroundColor3 = PANEL, BackgroundTransparency = 1, ZIndex = 40 }, band))
		corner(box, 16)
		local bst = stroke(box, ACC, 1.6, 1)
		local tag = inst("Frame", { Name = "Speaker", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(26, 0), Size = UDim2.fromOffset(170, 30),
			BackgroundColor3 = U.plate or ACC, ZIndex = 41, BackgroundTransparency = 1 }, box)
		corner(tag, 8)
		local tagT = text(tag, { Text = scene.speaker or scene.name, Font = U.plateFont or U.bannerFont or Enum.Font.Michroma, TextSize = 16, Size = UDim2.fromScale(1, 1),
			ZIndex = 42, TextTransparency = 1, TextWrapped = false, TextColor3 = U.plateText or PURE })
		local line = text(box, { Name = "Speech", Text = scene.speech, Font = U.speechFont or Enum.Font.GothamBold, TextSize = U.speechSize or 30, Size = UDim2.new(1, -60, 0, 44),
			Position = UDim2.fromOffset(30, 26), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 41, MaxVisibleGraphemes = 0, TextColor3 = U.speechColor or PURE })
		local hint = text(box, { Name = "TapHint", Text = "Tap to continue", Font = Enum.Font.GothamMedium, TextSize = 18, TextColor3 = U.hint or Color3.fromRGB(230, 230, 240),
			AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -18, 1, -8), Size = UDim2.fromOffset(200, 20), TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 41, TextTransparency = 1 })
		u.speech, u.hint = line, hint
		tween(box, 0.35, { BackgroundTransparency = 0.18 })
		tween(bst, 0.35, { Transparency = 0.4 })
		tween(tag, 0.35, { BackgroundTransparency = 0 })
		tween(tagT, 0.35, { TextTransparency = 0 })
		local n = utf8.len(scene.speech) or #scene.speech
		local t0 = now() + 0.25
		every(function(t)
			if not line.Parent then return false end
			local m = math.clamp(math.floor((t - t0) * (U.speechCps or 20)), 0, n)
			line.MaxVisibleGraphemes = m
			if m >= n then hint.TextTransparency = 0.2 + 0.4 * (0.5 + 0.5 * math.sin(t * 3.2)) end
			return true
		end)
	end)

	local function close()
		if st.done then return end
		finish(st, true)
	end
	at(T.tapOk, function()
		local tapper = inst("TextButton", { Name = "TapToClose", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 70,
			AutoButtonColor = false }, uiRoot)
		lockFont(tapper, faceOf(Enum.Font.GothamBold))
		tapper.Activated:Connect(close)
	end)
	table.insert(st.conns, UIS.InputBegan:Connect(function(input)
		local kc = input.KeyCode
		if kc == Enum.KeyCode.ButtonA or kc == Enum.KeyCode.ButtonB or kc == Enum.KeyCode.Return or kc == Enum.KeyCode.KeypadEnter then
			if now() >= T.tapOk then close() end
		end
	end))
end

-- =====================================================================================================================
-- TRIGGER: the server says this player rolled a cutscene blessing (or an owner typed /cutscene <name>)
-- =====================================================================================================================
local loaded = {}
local function loadScene(name)
	if loaded[name] then return loaded[name] end
	local ms = script:FindFirstChild(name)
	if not (ms and ms:IsA("ModuleScript")) then return nil end
	local ok, sc = pcall(require, ms)
	if ok and type(sc) == "table" then
		sc.key = sc.key or name
		loaded[name] = sc
		return sc
	end
	warn("[SOPBlessingCutscenes] scene " .. tostring(name) .. " failed: " .. tostring(sc))
	return nil
end
local preloadedScenes = {}
local function POLISH11() local v = RS:FindFirstChild("PolishNov11") return v ~= nil and v.Value == true end -- v(Nov 11 polish)
-- v(Nov 11 polish, anticipation): CHARGE-UP. the owner: "the cutscene should build anticipation before the blessing result is visually
-- revealed". From the roll screen's GO (the reel has just whited out, no tile readable) until the scene's own black cold open, the
-- screen used to sit on the white reel while the scene loaded (up to ~1.5-4 s). Now a short wordless charge fills that wait: the
-- screen darkens, a glow in the RARITY's colour (Legendary gold / Mythical pink / Celestial cyan, never the blessing's) grows with
-- quickening heartbeat pulses, light rays turn and sparkles rush in, then it closes to black and the scene takes over. It never
-- names or shows the blessing; award, odds and the roll screen are untouched. At least 1.1 s, gone the moment the scene plays (or
-- after 9 s / a round start / death). Reduced Motion: a still glow and the fade only. PolishNov11 = false: no charge (as before).
local CHARGE_COL = { LEGENDARY = Color3.fromRGB(255, 179, 0), MYTHICAL = Color3.fromRGB(255, 77, 109), CELESTIAL = Color3.fromRGB(54, 214, 231) }
local function chargeStart(rarity, key)
	local col = CHARGE_COL[tostring(rarity or ""):upper()] or CHARGE_COL.LEGENDARY
	local reduced = player:GetAttribute("ReducedMotion") == true
	local ch = { t0 = os.clock(), alive = true }
	local mx = 0
	for _, g in ipairs(pgui:GetChildren()) do if g:IsA("ScreenGui") and g.Enabled then mx = math.max(mx, g.DisplayOrder) end end
	local sg = inst("ScreenGui", { Name = "SOPCutsceneCharge", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = math.max(mx + 1, 2002),
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	pcall(function() sg.ScreenInsets = Enum.ScreenInsets.None end)
	ch.gui = sg
	local bg = inst("Frame", { Name = "Dark", Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLACK, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 1, Active = true }, sg)
	local function img(name, id, z, sc, tr)
		local o = inst("ImageLabel", { Name = name, Image = id, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(sc, sc), ImageColor3 = col, ImageTransparency = tr, ZIndex = z }, sg)
		inst("UIAspectRatioConstraint", { AspectRatio = 1, DominantAxis = Enum.DominantAxis.Height }, o)
		return o
	end
	local rays = img("Rays", IMG.rays, 2, 1.25, 1)
	local glow = img("Glow", IMG.glow, 3, 0.25, 1)
	local core = img("Core", IMG.glow, 4, 0.12, 1)
	core.ImageColor3 = Color3.new(1, 1, 1):Lerp(col, 0.35)
	local sparks = {}
	if not reduced then
		for i = 1, 12 do
			local s = inst("ImageLabel", { Name = "Spark", Image = IMG.sparkle, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.fromScale(0.05, 0.05), ImageColor3 = (i % 3 == 0) and PURE or col, ImageTransparency = 1, ZIndex = 5 }, sg)
			inst("UIAspectRatioConstraint", { AspectRatio = 1, DominantAxis = Enum.DominantAxis.Height }, s)
			table.insert(sparks, { o = s, a = (i / 12) * math.pi * 2 + RNG:NextNumber() * 0.4, ph = RNG:NextNumber() })
		end
	end
	sg.Parent = pgui
	tween(bg, 0.45, { BackgroundTransparency = 0.3 })
	tween(rays, 0.6, { ImageTransparency = 0.72 })
	tween(glow, 0.5, { ImageTransparency = 0.15 })
	tween(core, 0.5, { ImageTransparency = 0.25 })
	local beat = 0
	ch.conn = RunService.RenderStepped:Connect(function(dt)
		local t = os.clock() - ch.t0
		local grow = math.min(1, t / 1.6)
		if reduced then
			glow.Size = UDim2.fromScale(0.55, 0.55)
			return
		end
		rays.Rotation = (rays.Rotation + dt * (18 + 40 * grow)) % 360
		-- heartbeat: the gap shrinks from 0.6 s to 0.28 s as it charges
		local gap = 0.6 - 0.32 * grow
		beat += dt / gap
		local ph = beat % 1
		local kick = (ph < 0.18) and math.sin(ph / 0.18 * math.pi) or 0
		local base = 0.3 + 0.45 * smooth(grow)
		glow.Size = UDim2.fromScale(base * (1 + 0.14 * kick), base * (1 + 0.14 * kick))
		core.Size = UDim2.fromScale(base * 0.45 * (1 + 0.25 * kick), base * 0.45 * (1 + 0.25 * kick))
		for _, s in ipairs(sparks) do
			local u = (t * (0.9 + 0.6 * grow) + s.ph) % 1 -- rush in from the edge to the glow, over and over
			local r = 0.62 * (1 - easeIn(u)) + 0.04
			s.o.Position = UDim2.fromScale(0.5 + math.cos(s.a) * r * 0.62, 0.5 + math.sin(s.a) * r)
			s.o.ImageTransparency = 0.15 + 0.85 * (1 - math.sin(u * math.pi))
			s.o.Rotation = u * 180
		end
	end)
	local function kill()
		if not ch.alive then return end
		ch.alive = false
		pcall(function() ch.conn:Disconnect() end)
		pcall(function() sg:Destroy() end)
	end
	ch.kill = kill
	-- close: brighten once, then to black, then hand over (the scene's own open is black)
	ch.close = function()
		if not ch.alive or ch.closing then return end
		ch.closing = true
		tween(glow, 0.12, { ImageTransparency = 0 })
		tween(core, 0.12, { ImageTransparency = 0 })
		task.delay(0.12, function()
			if not ch.alive then return end
			tween(bg, 0.22, { BackgroundTransparency = 0 })
			tween(glow, 0.22, { ImageTransparency = 1 })
			tween(core, 0.22, { ImageTransparency = 1 })
			tween(rays, 0.22, { ImageTransparency = 1 })
			for _, s in ipairs(sparks) do tween(s.o, 0.2, { ImageTransparency = 1 }) end
		end)
	end
	-- watchdog: the scene started (hand over), a round started, the body died, or 9 s
	task.spawn(function()
		local seen = nil
		while ch.alive do
			local t = os.clock() - ch.t0
			if gui:GetAttribute("Playing") == key and (S ~= nil) then
				seen = seen or os.clock()
				if os.clock() - seen > 0.1 then
					tween(bg, 0.25, { BackgroundTransparency = 1 })
					task.wait(0.27)
					kill()
					break
				end
			end
			if t > 9 or player:GetAttribute("InRound") then kill() break end
			local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if h and h.Health <= 0 then kill() break end
			if not busy and t > 0.5 and not seen then kill() break end
			task.wait(0.05)
		end
	end)
	return ch
end
local function chargeHold(ch)
	if not ch or not ch.alive then return end
	local left = 1.1 - (os.clock() - ch.t0)
	if left > 0.36 then task.wait(left - 0.36) end
	ch.close()
	task.wait(0.36)
end
local CINE_GEN = { 83876228146362, 135880945332792, 72483326656233, 139676754099251, 116318324495876, 138048647679996 } -- Cine2D.GEN
local function preload(scene, maxWait)
	if preloadedScenes[scene.key] then return end
	local list = {}
	local function addImg(id) if type(id) == "string" then local im = Instance.new("ImageLabel") im.Image = id table.insert(list, im) end end
	for _, id in pairs(IMG) do addImg(id) end
	for _, id in pairs(scene.IMG or {}) do
		if type(id) == "table" then for _, sid in pairs(id) do addImg(sid) end else addImg(id) end
	end
	if POLISH11() then -- v(Nov 11 polish): the 2D scene's art sheet + the shared sprites too (they were not in this list)
		if type(scene.sheet) == "number" then addImg(A(scene.sheet)) end
		for _, id in ipairs(CINE_GEN) do addImg(A(id)) end
	end
	local done = false
	task.spawn(function()
		pcall(function() ContentProvider:PreloadAsync(list) end)
		done = true
		preloadedScenes[scene.key] = true
	end)
	local t0 = os.clock()
	while not done and os.clock() - t0 < (maxWait or 0) do task.wait(0.1) end
end
-- wait until the roll machine has shown the result (its ResultName reads "<name>!  ·  ..."), then a beat for its banner
local function waitForRollReveal(name, t0)
	local rollGui = pgui:FindFirstChild("RollUI")
	local label = rollGui and rollGui:FindFirstChild("ResultName", true)
	local before = label and label:IsA("TextLabel") and label.Text or nil
	-- v95x: the roll screen's GO (it whites the reel out and holds its reveal for us). A GO stamped in the last 4 s counts too
	-- (this event can arrive a moment after the roll screen asked).
	local function goNow()
		local g = rollGui and rollGui:GetAttribute("SOPCutsceneGo")
		if type(g) ~= "string" then return false end
		local nm, stamp = string.match(g, "^(.*)#([%d%.]+)$")
		return nm == name and tonumber(stamp) ~= nil and os.clock() - tonumber(stamp) < 4
	end
	pcall(function() gui:SetAttribute("Arming", name) end)
	local how = "timeout"
	while os.clock() - t0 < 7 do
		if goNow() then how = "go" break end
		if label and label.Parent and label.Text ~= before and string.sub(label.Text, 1, #name + 1) == name .. "!" then how = "label" break end
		if not (rollGui and rollGui.Enabled) and os.clock() - t0 > 0.5 then how = "closed" break end
		task.wait(0.03)
	end
	if how == "label" then task.wait(1.25) end -- (old roll screen: it revealed first, give its banner a beat)
end
-- =====================================================================================================================
-- 2D SCENES (Chronos part 1, v485): a scene with mode = "2D" draws itself full-screen (scene.play2D). Same abort rules, UI hiding,
-- stay-on-top and restore as the 3D scenes; the scene's own "Tap to continue" is the only exit.
-- =====================================================================================================================
local function run2D(info, scene)
	local st = { conns = {}, trash = {}, ups = {}, events = {}, ducked = {}, effectsOff = {}, info = info, done = false, scene = scene }
	S = st
	gui:SetAttribute("Playing", scene.key)
	st.bank = info.bank
	if scene.key == "Phoenix" and st.bank and st.bank.s.track then pcall(function() st.bank.s.track:Play() end) end -- Phoenix only: start its track cue when the 2D scene opens
	local root = inst("Frame", { Name = "Root", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0, BackgroundColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0 }, gui)
	st.root = root
	-- abort rules: a round starts, the player dies (a new body in the lobby is not a reason to stop)
	table.insert(st.conns, player:GetAttributeChangedSignal("InRound"):Connect(function()
		if player:GetAttribute("InRound") then abort(st) end
	end))
	local rev = RS:FindFirstChild("RoundUIEvent")
	-- v498 (bug 1): a player who sits the round out because of this cutscene keeps watching it; only being put in the round stops it
	if rev then table.insert(st.conns, rev.OnClientEvent:Connect(function(a) if a == "RoundStart" and player:GetAttribute("InRound") then abort(st) end end)) end
	local function bindDeath(char)
		local h = char and (char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 5))
		if h and not st.done then table.insert(st.conns, h.Died:Connect(function() abort(st) end)) end
	end
	bindDeath(player.Character)
	table.insert(st.conns, player.CharacterAdded:Connect(function(c) task.spawn(bindDeath, c) end))

	-- hide the game UI (PanelHud) + Roblox's chat / player list / backpack / emotes / health; the Roblox menu + mic top bar stay
	gui.Enabled = true
	ui.Enabled = true
	st.coreWas = {}
	for _, ct in ipairs({ Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Chat, Enum.CoreGuiType.Backpack, Enum.CoreGuiType.EmotesMenu, Enum.CoreGuiType.Health }) do
		local ok, was = pcall(function() return StarterGui:GetCoreGuiEnabled(ct) end)
		if ok and was then
			table.insert(st.coreWas, { t = ct, was = was })
			pcall(function() StarterGui:SetCoreGuiEnabled(ct, false) end)
		end
	end
	if hud then local ok = pcall(function() hud:hide() end) st.hudHidden = ok end
	-- stay on top of anything the game pops up mid-cinematic (e.g. the round-end VICTORY panel): our two guis always sit just above the
	-- highest DisplayOrder in PlayerGui (the game's guis themselves are never touched)
	local function stayOnTop()
		local mx = 0
		for _, g in ipairs(pgui:GetChildren()) do
			if g:IsA("ScreenGui") and g ~= gui and g ~= ui and g.Enabled then mx = math.max(mx, g.DisplayOrder) end
		end
		if mx >= gui.DisplayOrder then gui.DisplayOrder = mx + 1 ui.DisplayOrder = mx + 2 end
	end
	pcall(stayOnTop)
	local topT = 0
	table.insert(st.conns, RunService.Heartbeat:Connect(function()
		if os.clock() - topT > 0.2 then topT = os.clock() pcall(stayOnTop) end
	end))
	-- guis the game turns ON mid-cinematic (e.g. the round-end VICTORY panel, seen leaking into a recording on v480) are hidden until the
	-- close by hiding their top-level frames (never their Enabled: WinScreenV2 re-asserts Enabled), then every frame gets back the
	-- Visible state the game last asked for. Guis already on at the start are left to PanelHud.
	st.held = {}
	pcall(function()
		local startOn = {}
		for _, g in ipairs(pgui:GetChildren()) do if g:IsA("ScreenGui") and g.Enabled then startOn[g] = true end end
		local function holdObj(o)
			if st.held[o] or st.done or not o:IsA("GuiObject") then return end
			local h = { want = o.Visible, echo = 0 }
			st.held[o] = h
			local function force() if o.Visible then h.echo += 1 o.Visible = false end end
			table.insert(st.conns, o:GetPropertyChangedSignal("Visible"):Connect(function()
				if o.Visible then h.want = true if not st.done then pcall(force) end
				elseif h.echo > 0 then h.echo -= 1
				else h.want = false end
			end))
			force()
		end
		local function watchGui(g)
			if g == gui or g == ui or g.Name == "RollUI" or not g:IsA("ScreenGui") or startOn[g] then return end
			local function sweep() if g.Enabled and not st.done then for _, c in ipairs(g:GetChildren()) do pcall(holdObj, c) end end end
			table.insert(st.conns, g:GetPropertyChangedSignal("Enabled"):Connect(function() pcall(sweep) end))
			table.insert(st.conns, g.ChildAdded:Connect(function(c) if g.Enabled then task.defer(function() pcall(holdObj, c) end) end end))
			sweep()
		end
		for _, g in ipairs(pgui:GetChildren()) do pcall(watchGui, g) end
		table.insert(st.conns, pgui.ChildAdded:Connect(function(g) task.defer(function() pcall(watchGui, g) end) end))
	end)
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

	-- v95x SKIP: a tap / click / A / B / Enter / Space during the scene (after 1.5 s) jumps to its reveal (a scene that supports it
	-- sets st.skip); a small hint shows how. The reveal itself closes on the same inputs (Neo.reveal).
	if ALLOW_SKIP then pcall(function()
		local t0s = os.clock()
		local hint = inst("TextLabel", { Name = "SkipHint", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -18), Size = UDim2.new(0.5, 0, 0, 22), TextScaled = true, TextTransparency = 1,
			TextColor3 = Color3.fromRGB(235, 238, 248), ZIndex = 5990, Text = UIS.GamepadEnabled and not UIS.TouchEnabled and "Press A to skip"
				or (UIS.TouchEnabled and "Tap to skip" or "Click to skip") }, ui)
		pcall(lockFont, hint, faceOf(Enum.Font.FredokaOne, Enum.FontWeight.Bold))
		inst("UIStroke", { Color = Color3.fromRGB(10, 10, 20), Thickness = 1.5, Transparency = 0.4 }, hint)
		table.insert(st.trash, hint)
		st.skipHint = hint
		local SKIPKEYS = { [Enum.KeyCode.ButtonA] = true, [Enum.KeyCode.ButtonB] = true, [Enum.KeyCode.Return] = true, [Enum.KeyCode.Space] = true,
			[Enum.KeyCode.KeypadEnter] = true }
		table.insert(st.conns, UIS.InputBegan:Connect(function(io)
			if st.done or st.skipped or not st.skip or os.clock() - t0s < 1.5 then return end
			local ut = io.UserInputType
			if ut == Enum.UserInputType.MouseButton1 or ut == Enum.UserInputType.Touch or SKIPKEYS[io.KeyCode] then
				st.skipped = true
				pcall(function() hint:Destroy() end)
				pcall(st.skip)
			end
		end))
		table.insert(st.conns, RunService.Heartbeat:Connect(function()
			if not hint.Parent then return end
			local tt = os.clock() - t0s
			if st.skipped or st.revealed or not st.skip then hint.TextTransparency = 1 return end
			hint.TextTransparency = 1 - 0.6 * math.clamp((tt - 1.5) / 0.5, 0, 1)
		end))
	end) end
	local ok, err = pcall(scene.play2D, { st = st, root = root, bank = info.bank, lockFont = lockFont, faceOf = faceOf,
		close = function() if not st.done then finish(st, true) end end })
	if not ok then
		warn("[SOPBlessingCutscenes] 2D scene " .. tostring(scene.key) .. " failed: " .. tostring(err))
		abort(st)
	end
end

local waitingInf = false
local function infinityPlaying()
	local g = pgui:FindFirstChild("SOPRollCutscene")
	return g and g:IsA("ScreenGui") and g.Enabled
end

-- LAG PASS 2 (Tab, Nov 10 2026, the owner: "SUPER SUPER laggy ... looks the same visually yet takes up less lag"): the cutscene avatars
-- are no longer sent to every player at join. The server puts the one this cutscene needs into PlayerGui.SOPCutsceneRigStore just
-- before it fires the scene; ensureRig copies it into ReplicatedStorage.SOPBlessingCutsceneRigs (a local folder on this client
-- when the server has none), where the scenes (Cine2D, Neo, buildAvatar) read it exactly as before. If it is not there yet it asks
-- the server again after 0.5 s, then for the old shared path after 1.8 s, and waits at most 3 s in all (on a roll this runs while
-- the reel spins, so normally nothing waits). Switch: ReplicatedStorage.SOPCutsceneRigsOnDemand (false = the old behaviour).
local RIGFOLDER = "SOPBlessingCutsceneRigs"
local function rigsOnDemand()
	local f = RS:FindFirstChild("SOPCutsceneRigsOnDemand")
	return f ~= nil and f:IsA("BoolValue") and f.Value == true
end
local function placeRig(name)
	local folder = RS:FindFirstChild(RIGFOLDER)
	if folder and folder:FindFirstChild(name) then return true end
	local src = nil
	local store = pgui:FindFirstChild("SOPCutsceneRigStore")
	src = store and store:FindFirstChild(name)
	if not src then
		for _, c in ipairs(RS:GetChildren()) do
			if c.Name == RIGFOLDER and c:FindFirstChild(name) then src = c:FindFirstChild(name) break end
		end
	end
	if not src then return false end
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = RIGFOLDER
		folder.Parent = RS
	end
	if src.Parent ~= folder then
		local ok, c = pcall(function() return src:Clone() end)
		if not (ok and c) then return false end
		c.Parent = folder
	end
	return true
end
local function ensureRig(name, maxWait)
	if type(name) ~= "string" or name == "" or name == "DEFAULT_R6" or not rigsOnDemand() then return true end
	if placeRig(name) then return true end
	local rr = RS:FindFirstChild("SOPBlessingCutscene")
	local t0 = os.clock()
	local asked, legacy = false, false
	while os.clock() - t0 < (maxWait or 3) do
		local el = os.clock() - t0
		if not asked and el >= 0.5 then asked = true pcall(function() rr:FireServer("rig", name, false) end) end
		if not legacy and el >= 1.8 then legacy = true pcall(function() rr:FireServer("rig", name, true) end) end
		task.wait(0.05)
		if placeRig(name) then return true end
	end
	return false
end

local function start(info)
	if type(info) ~= "table" or type(info.scene) ~= "string" then return end
	local scene = loadScene(info.scene)
	if not scene then return end
	if busy or infinityPlaying() then
		pending = function() start(info) end
		if not busy and not waitingInf then
			-- Infinity's own cutscene is on screen: wait for it to close, then play
			waitingInf = true
			task.spawn(function()
				local t0 = os.clock()
				while infinityPlaying() and os.clock() - t0 < 300 do task.wait(0.5) end
				waitingInf = false
				task.wait(0.6)
				if pending and not busy then local p = pending pending = nil p() end
			end)
		end
		return
	end
	busy = true
	local t0 = os.clock()
	local rigReady = false -- LAG PASS 2: the avatar arrives while the scene loads (ensureRig above)
	task.spawn(function()
		pcall(ensureRig, info.blessing, 3)
		for _, n in ipairs({ scene.blessing, scene.avatar }) do
			if type(n) == "string" and n ~= info.blessing then pcall(ensureRig, n, 1) end
		end
		rigReady = true
	end)
	task.spawn(function()
		local ok, err = pcall(function()
			local bank = nil
			local chg = nil -- v(Nov 11 polish, anticipation)
			if info.source == "roll" then
				task.spawn(preload, scene, 0)
				-- v95x: the scene's sounds load WHILE the reel spins (they used to load after the wait)
				bank = makeBank(scene.CUES)
				local sDone = false
				task.spawn(function()
					pcall(function()
						local list = {}
						for _, s in pairs(bank.s) do table.insert(list, s) end
						if #list > 0 then ContentProvider:PreloadAsync(list) end
					end)
					sDone = true
				end)
				waitForRollReveal(info.blessing, t0)
				if POLISH11() then chg = chargeStart(info.rarity, scene.key) end -- v(Nov 11 polish, anticipation)
				local tw = os.clock()
				while not sDone and os.clock() - tw < 1.5 do task.wait(0.05) end
			else
				if POLISH11() then chg = chargeStart(info.rarity, scene.key) end -- v(Nov 11 polish, anticipation)
				preload(scene, 2.5)
			end
			if player:GetAttribute("InRound") then if bank then pcall(function() bank.folder:Destroy() end) end busy = false return end
			if not bank then
				bank = makeBank(scene.CUES)
				pcall(function()
					local list = {}
					for _, s in pairs(bank.s) do table.insert(list, s) end
					if #list > 0 then ContentProvider:PreloadAsync(list) end
				end)
			end
			local tr = os.clock()
			while not rigReady and os.clock() - tr < 4 do task.wait(0.05) end -- LAG PASS 2 (normally already true)
			if player:GetAttribute("InRound") then bank.folder:Destroy() busy = false return end
			info.bank = bank
			if chg then chargeHold(chg) end -- v(Nov 11 polish, anticipation)
			if scene.mode == "2D" and type(scene.play2D) == "function" then run2D(info, scene) else run(info, scene) end
		end)
		pcall(function() gui:SetAttribute("Arming", nil) end) -- v95x: the roll screen stops waiting (Playing is on by now, or nothing will play)
		if not ok then
			warn("[SOPBlessingCutscenes] " .. tostring(err))
			if S then abort(S) else busy = false end
		end
	end)
end

local remote = RS:WaitForChild("SOPBlessingCutscene", 60)
if remote then remote.OnClientEvent:Connect(start) end
task.delay(75, function() -- v(Nov 11 polish): warm up the two cutscene art sheets + shared sprites in the lobby (a few images, once)
	if not POLISH11() or busy then return end
	pcall(function()
		local list = {}
		for _, id in ipairs({ 131396850907662, 76728818781051 }) do local im = Instance.new("ImageLabel") im.Image = A(id) table.insert(list, im) end
		for _, id in ipairs(CINE_GEN) do local im = Instance.new("ImageLabel") im.Image = A(id) table.insert(list, im) end
		for _, id in pairs(IMG) do local im = Instance.new("ImageLabel") im.Image = id table.insert(list, im) end
		ContentProvider:PreloadAsync(list)
	end)
end)

-- v498 (the owner 9:57 AM Oct 25 "Fix all of the bugs"):
-- bug 1: while a cutscene is on screen (playing, waiting on Tap to continue, queued, or Infinity's own), tell the server every
-- ~5 s so RoundSystem waits for it / lets this player sit the round out instead of cutting it; say so the moment it closes.
-- bug 3: the mouse cursor is hidden while a cutscene of this script plays (other scripts also set it, so it is re-applied
-- every frame) and put back to what it was when it closes. Infinity's own cutscene script is not touched.
do
	local infRemote = RS:FindFirstChild("SOPRollCutscene")
	local infAt = -100
	if infRemote and infRemote:IsA("RemoteEvent") then infRemote.OnClientEvent:Connect(function() infAt = os.clock() end) end
	local function active()
		return busy or pending ~= nil or S ~= nil or waitingInf or infinityPlaying() or os.clock() - infAt < 12
	end
	if remote then
		task.spawn(function()
			local sent, lastSend = false, 0
			while true do
				local on = active() and true or false
				if on ~= sent or (on and os.clock() - lastSend > 5) then
					sent, lastSend = on, os.clock()
					pcall(function() remote:FireServer("cs", on) end)
				end
				task.wait(0.25)
			end
		end)
	end
	local mouseWas = nil
	RunService.RenderStepped:Connect(function()
		if S and not S.done then
			if mouseWas == nil then mouseWas = UIS.MouseIconEnabled end
			if UIS.MouseIconEnabled then pcall(function() UIS.MouseIconEnabled = false end) end
		elseif mouseWas ~= nil then
			local was = mouseWas
			mouseWas = nil
			pcall(function() UIS.MouseIconEnabled = was end)
		end
	end)
end
````

## s0510-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPBlessingCutscenes/Berserker.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `ec22ff789721e89d7618516e843a961f616268f43c5ff80a120eca48d936fd28`.

````lua
-- Berserker v9 (Tab, Nov 10 2026, cutscenes v9 "like Chronos": 2D custom images + the real 3D avatar). Owner Nov 9 10:57 PM: "rn it's
-- just 3d model slip and not good at all, I want ALL of them like the Chronos one, a 2d images + good models".
-- Plot: a slow heartbeat; a jagged red rage burst flares in the dark -> rocks lift off the ground, lightning bolts burst out, the ground cracks, "Let it out." -> whip pan to the real Berserker avatar in silhouette over the cracked ground, shaking -> drawn into the centre, silence -> impact frames, red-white flash into the reveal.
-- Art: one approved family-friendly sheet (rbxassetid 131396850907662, abstract shapes only: no text, faces, weapons or symbols) + the generic
-- reveal sprites. Track: the scene's approved v8 track, started at scene time 2.883 s (from 0.0 s) so its own hit lands on the
-- impact frames. Played by Cine2D. The v8 scene it replaces is kept in ServerStorage.SOPCutscene_Old.Berserker_v8.
-- v9.1 (Nov 10, part 2): own story beat "heartbeat", T 11.0 s, track start re-timed so the drop still lands on the hit.
local S = { mode = "2D", key = "Berserker", blessing = "Berserker", rarity = "MYTHICAL", T = 11.0, sheet = 131396850907662,
	theme = Color3.fromRGB(255, 55, 40), deep = Color3.fromRGB(48, 4, 4), hot = Color3.fromRGB(255, 200, 120), emblem = "rage",
	swarm = { sprite = "B", mode = "rise", n = 10, size = 0.12, speed = 0.9 }, burstSprite = "A", nB = 6, bSize = 0.18, backAlpha = 0.9, shakes = { 3.3, 4.2, 6.0, 7.0 },
	line = "Let it out.", font = "rbxasset://fonts/families/Sarpanch.json", noDust = true, trackAt = 2.883, story = "heartbeat", beats = { 0.2, 1.0, 1.7, 2.3, 2.8, 3.2, 3.5, 3.75, 4.0, 4.2, 7.5, 7.75, 7.95, 8.1, 8.25, 8.38 }, trackFrom = 0.0 }
S.IMG = { "rbxassetid://131396850907662", "rbxassetid://83876228146362", "rbxassetid://135880945332792", "rbxassetid://72483326656233", "rbxassetid://139676754099251" } -- preloaded while the reel spins
S.R = { Berserker_E = { 512, 512, 320, 320 }, Berserker_A = { 832, 512, 192, 192 }, Berserker_B = { 832, 704, 192, 192 }, Berserker_C = { 512, 832, 320, 192 }, Berserker_D = { 832, 896, 192, 128 } }
S.CUES = { { key = "track", id = 100916972833525, vol = 0.7 }, { key = "beat", id = 86077055114599, vol = 0.6 }, { key = "boom", id = 9117982785, vol = 0.6 },
	{ key = "crack", id = 98479830363714, vol = 0.6 }, { key = "impact", id = 87571953204867, vol = 0.6 }, { key = "punch", id = 9117969687, vol = 0.6 },
	{ key = "rumble", id = 92021526962903, vol = 0.6 }, { key = "whoosh", id = 9126229490, vol = 0.6 }, { key = "zap", id = 9114237487, vol = 0.6 } }
S.sfx = { { at = 0.2, key = "beat", vol = 0.6 }, { at = 1.0, key = "beat", vol = 0.65 }, { at = 1.7, key = "beat", vol = 0.7 }, { at = 2.3, key = "rumble", vol = 0.6 }, { at = 2.8, key = "beat", vol = 0.7 }, { at = 3.2, key = "beat", vol = 0.72 }, { at = 3.3, key = "crack", vol = 0.7 }, { at = 3.5, key = "beat", vol = 0.74 }, { at = 3.75, key = "beat", vol = 0.76 }, { at = 4.0, key = "beat", vol = 0.78 }, { at = 4.2, key = "punch", vol = 0.6 }, { at = 4.9, key = "whoosh", vol = 0.6 }, { at = 7.5, key = "beat", vol = 0.7 }, { at = 7.75, key = "beat", vol = 0.72 }, { at = 7.95, key = "beat", vol = 0.74 }, { at = 8.1, key = "beat", vol = 0.76 }, { at = 8.25, key = "beat", vol = 0.8 }, { at = 8.8, key = "boom", vol = 0.6 } }
function S.play2D(Cx) local Cine2D = require(script.Parent:WaitForChild("Cine2D", 5)) return Cine2D.play(Cx, S) end
return S
````

## s0511-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPBlessingCutscenes/Chronos.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `cf8d6f4c02d902e86ae39670ab066b7ccc0f32399b609a3b1608c932735120fa`.

````lua
-- v491 (task 9a0639ec): sand sheets (HI centre + OPL outer) re-baked 1.6x brighter; white-hot burst core layers 750-754.
-- v487-v490 (task 0015633a): sharper sand vortex/debris (full-res centre crops at 30 fps + outer flipbook), the white-hot burst frames 750-753 are the
-- video's own frames, the hourglass frame outline drawn (it was an empty sprite in v486), brighter rain + hourglass sand, lighter text backing,
-- eye iris clipped by the lids while they open.
-- Chronos (2D) — Tab, Oct 24 2026, SOP Test v485/v486: PART 1 of the NEW Chronos roll cutscene (the owner 3:13 PM: "just put it as the Chronos
-- cutscene rn and delete the old one so I can do /chronoscutscene and see it"). The old 3D Chronos scene (v479-v482, "Time waits for no one.
-- Except me.") was replaced; its source is kept in ServerStorage.SOPv485_Removed (Chronos_pre) and in surviveonpillars-TEST-pre-v485.rbxl.
-- HOW IT WORKS: a full-screen 2D replay of the approved v7 video. Every frame of the video's own render script was exported as a draw list
-- (which sprite, where, how big, rotation, colour, brightness) -> the ChronosData modules (LZ4 + base64). This module plays that list back at
-- 30 fps off the soundtrack's TimePosition, so picture and sound stay in sync. Dense sand (explosion debris, vortex, sand wall drain) is a
-- flipbook made from the same render; the eye is a flipbook; the words are the real Cinzel letters as images.
-- Only exit: "Tap to continue" at the end. Played by StarterPlayerScripts.SOPBlessingCutscenes (mode = "2D" -> run2D).
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local ContentProvider = game:GetService("ContentProvider")
local M = { mode = "2D", key = "Chronos" }
M.CUES = { { key = "track", id = 115283309883211, vol = 0.9 } }
local SH = { "rbxassetid://91382574603440", "rbxassetid://112179186710477", "rbxassetid://136978622157332", "rbxassetid://104673622964384", "rbxassetid://97973786787425", "rbxassetid://101720846504217", "rbxassetid://88156903115727", "rbxassetid://112447446955080" }
local EYE = {  }
local PLATE = { "rbxassetid://89230784967002", "rbxassetid://137566051505907", "rbxassetid://85229553100617", "rbxassetid://129373037693910", "rbxassetid://130683350029198", "rbxassetid://82203546185095", "rbxassetid://125272967643738", "rbxassetid://77846628786418", "rbxassetid://118416074657028", "rbxassetid://134779297465856", "rbxassetid://124374476748566", "rbxassetid://71491866423237", "rbxassetid://117973424602438", "rbxassetid://119816950167559", "rbxassetid://118764538090034", "rbxassetid://87778021555660", "rbxassetid://133166214832452", "rbxassetid://131231852456473", "rbxassetid://81157266627772", "rbxassetid://119551935921469", "rbxassetid://137481662245390", "rbxassetid://77808708841246" }
local HI = { "rbxassetid://90131942342240", "rbxassetid://98415794778645", "rbxassetid://105274066822510", "rbxassetid://96954858483247", "rbxassetid://129998177474265", "rbxassetid://84072399892709", "rbxassetid://131750601056078", "rbxassetid://110984846373446", "rbxassetid://91200700105969", "rbxassetid://106609283222648", "rbxassetid://89913329312599", "rbxassetid://118995833210556", "rbxassetid://107858697425794", "rbxassetid://130903382047048", "rbxassetid://97420575788069", "rbxassetid://106727203900342", "rbxassetid://111324563411739", "rbxassetid://134428480630050", "rbxassetid://103170874024511", "rbxassetid://114218725759663", "rbxassetid://96629967400650", "rbxassetid://86081726757572", "rbxassetid://105215072050033", "rbxassetid://89207319771795", "rbxassetid://127905339485818", "rbxassetid://129060071520990", "rbxassetid://100254715167776", "rbxassetid://125374147171744", "rbxassetid://95902103236407" }
local OPL = { "rbxassetid://87723162052581", "rbxassetid://104368262390639", "rbxassetid://111394069153827", "rbxassetid://76440626577456", "rbxassetid://98098201226342", "rbxassetid://128491847209955", "rbxassetid://118322052415654", "rbxassetid://102017513189012", "rbxassetid://94672281405099", "rbxassetid://132563369628139" }
local HIMAP = { [748]={1,0,0}, [749]={1,414,0}, [750]={1,0,512}, [751]={1,414,512}, [752]={2,0,0}, [753]={2,414,0}, [754]={2,0,512}, [755]={2,414,512}, [756]={3,0,0}, [757]={3,414,0}, [758]={3,0,512}, [759]={3,414,512}, [760]={4,0,0}, [761]={4,414,0}, [762]={4,0,512}, [763]={4,414,512}, [764]={5,0,0}, [765]={5,414,0}, [766]={5,0,512}, [767]={5,414,512}, [768]={6,0,0}, [769]={6,414,0}, [770]={6,0,512}, [771]={6,414,512}, [772]={7,0,0}, [773]={7,414,0}, [774]={7,0,512}, [775]={7,414,512}, [776]={8,0,0}, [777]={8,414,0}, [778]={8,0,512}, [779]={8,414,512}, [780]={9,0,0}, [781]={9,414,0}, [782]={9,0,512}, [783]={9,414,512}, [784]={10,0,0}, [785]={10,414,0}, [786]={10,0,512}, [787]={10,414,512}, [788]={11,0,0}, [789]={11,414,0}, [790]={11,0,512}, [791]={11,414,512}, [792]={12,0,0}, [793]={12,414,0}, [794]={12,0,512}, [795]={12,414,512}, [796]={13,0,0}, [797]={13,414,0}, [798]={13,0,512}, [799]={13,414,512}, [800]={14,0,0}, [801]={14,414,0}, [802]={14,0,512}, [803]={14,414,512}, [804]={15,0,0}, [805]={15,414,0}, [806]={15,0,512}, [807]={15,414,512}, [808]={16,0,0}, [809]={16,414,0}, [810]={16,0,512}, [811]={16,414,512}, [812]={17,0,0}, [813]={17,414,0}, [814]={17,0,512}, [815]={17,414,512}, [816]={18,0,0}, [817]={18,414,0}, [818]={18,0,512}, [819]={18,414,512}, [820]={19,0,0}, [821]={19,414,0}, [822]={19,0,512}, [823]={19,414,512}, [824]={20,0,0}, [825]={20,414,0}, [826]={20,0,512}, [827]={20,414,512}, [828]={21,0,0}, [829]={21,414,0}, [830]={21,0,512}, [831]={21,414,512}, [832]={22,0,0}, [833]={22,414,0}, [834]={22,0,512}, [835]={22,414,512}, [836]={23,0,0}, [837]={23,414,0}, [838]={23,0,512}, [839]={23,414,512}, [840]={24,0,0}, [841]={24,414,0}, [842]={24,0,512}, [843]={24,414,512}, [844]={25,0,0}, [845]={25,414,0}, [846]={25,0,512}, [847]={25,414,512}, [848]={26,0,0}, [849]={26,414,0}, [850]={26,0,512}, [851]={26,414,512}, [852]={27,0,0}, [853]={27,414,0}, [854]={27,0,512}, [855]={27,414,512}, [856]={28,0,0}, [857]={28,414,0}, [858]={28,0,512}, [859]={28,414,512}, [860]={29,0,0}, [861]={29,414,0} }
local OPMAP = { [748]={1,0,0}, [750]={1,512,0}, [752]={1,0,288}, [754]={1,512,288}, [756]={1,0,576}, [758]={1,512,576}, [760]={2,0,0}, [762]={2,512,0}, [764]={2,0,288}, [766]={2,512,288}, [768]={2,0,576}, [770]={2,512,576}, [772]={3,0,0}, [774]={3,512,0}, [776]={3,0,288}, [778]={3,512,288}, [780]={3,0,576}, [782]={3,512,576}, [784]={4,0,0}, [786]={4,512,0}, [788]={4,0,288}, [790]={4,512,288}, [792]={4,0,576}, [794]={4,512,576}, [796]={5,0,0}, [798]={5,512,0}, [800]={5,0,288}, [802]={5,512,288}, [804]={5,0,576}, [806]={5,512,576}, [808]={6,0,0}, [810]={6,512,0}, [812]={6,0,288}, [814]={6,512,288}, [816]={6,0,576}, [818]={6,512,576}, [820]={7,0,0}, [822]={7,512,0}, [824]={7,0,288}, [826]={7,512,288}, [828]={7,0,576}, [830]={7,512,576}, [832]={8,0,0}, [834]={8,512,0}, [836]={8,0,288}, [838]={8,512,288}, [840]={8,0,576}, [842]={8,512,576}, [844]={9,0,0}, [846]={9,512,0}, [848]={9,0,288}, [850]={9,512,288}, [852]={9,0,576}, [854]={9,512,576}, [856]={10,0,0}, [858]={10,512,0}, [860]={10,0,288} }
local WCORE = "rbxassetid://101248656258076" -- v491: white-hot burst core (soft white radial glow, stacked 3x)
local CORE = { [750] = { 1.0, 1.0 }, [751] = { 1.12, 1.0 }, [752] = { 1.0, 0.9 }, [753] = { 0.75, 0.6 }, [754] = { 0.5, 0.3 } }
local CORED = { 620, 400, 220 }
local BFI = { [750]="rbxassetid://81085087732959", [751]="rbxassetid://102646777767140", [752]="rbxassetid://102567252174937", [753]="rbxassetid://80590584555529" }
local HGOI = "rbxassetid://122070803942439"
local HGSET = {} for _, i in ipairs({ 167, 168, 169, 170, 171, 172, 173, 174, 175, 176, 177, 178, 179, 180, 181, 182, 183, 184, 185, 186, 187, 188, 189, 190, 191, 192, 193, 194, 195, 196, 197, 198, 199, 200, 201, 202, 203, 204, 205, 206, 207, 208, 209, 210, 211, 212, 213, 214, 215, 216, 217, 218, 219, 220, 221, 222, 223, 224, 225, 226, 227, 228, 229, 230, 231, 232, 233, 234, 235, 236, 237, 238, 239, 240, 241, 242, 243, 244, 245, 246, 247, 248, 249, 250, 251, 252, 253, 254, 255, 256, 257, 258, 259, 260, 261, 262 }) do HGSET[i] = true end
local NEG = { "rbxassetid://121442559360380", "rbxassetid://115722313818346" }
local BLOOM = { "rbxassetid://82503210791202", "rbxassetid://113680736348079", "rbxassetid://100510706713528", "rbxassetid://109217887126828", "rbxassetid://84921567634391", "rbxassetid://82336594714301", "rbxassetid://85362400867721", "rbxassetid://75039545109917" }
local EP = { "rbxassetid://135023072326835", "rbxassetid://102321488691168", "rbxassetid://84396178537546" }
local EPS = { ["slit#e"]={1,0,0,224,721,2.000,0.00,0.00}, ["iris#e"]={1,226,0,576,576,2.000,0.00,0.00}, ["slitH#n"]={1,804,0,76,571,2.000,0.00,0.00}, ["eyeD#n"]={2,0,0,883,404,1.500,0.50,-24.00}, ["eyeU#e"]={2,0,406,996,338,1.500,0.00,-113.00}, ["eyeL#e"]={3,0,0,996,313,1.500,0.00,101.50}, ["eyeC#e"]={1,0,723,984,207,1.500,1.00,31.50} }
local NSTRIP = { 0.3033, 0.2968, 0.2254, 0.2559, 0.2764, 0.2602, 0.2785, 0.2369, 0.2689, 0.3159, 0.2239, 0.2453, 0.2912, 0.3252, 0.3402, 0.2718, 0.2426, 0.2696, 0.3137, 0.2658, 0.2438, 0.2611, 0.2811, 0.3358, 0.3607, 0.3732, 0.3806, 0.4437, 0.4568, 0.4339, 0.4564, 0.5084, 0.5150, 0.5354, 0.5215, 0.5470, 0.5710, 0.5844, 0.6155, 0.6179, 0.6315, 0.6245, 0.5854, 0.5842, 0.6074, 0.5772, 0.6080, 0.7002 }
local FULL = { txf = "rbxassetid://114922043441351", edge = "rbxassetid://108126247069158", vign = "rbxassetid://70686673115542", fogb = "rbxassetid://107032575369101", fogt = "rbxassetid://119827602150828", tile_CLF = "rbxassetid://118695553279859", tile_CLN = "rbxassetid://134418876283326", tile_RN = "rbxassetid://137830354900233", tile_RF = "rbxassetid://92444016531632" }
M.IMG = {}
for _, t in ipairs({ SH, EP, PLATE, NEG, BLOOM, HI, OPL }) do for _, id in ipairs(t) do table.insert(M.IMG, id) end end
for _, id in pairs(FULL) do table.insert(M.IMG, id) end
for _, id in pairs(BFI) do table.insert(M.IMG, id) end
table.insert(M.IMG, WCORE)
table.insert(M.IMG, HGOI)
local SPR = { {1,172,770,148,236,1.00000,0.00,-9.00}, {1,0,770,170,250,1.00000,0.00,-3.00}, {7,287,730,545,96,1.00000,-7.50,0.00}, {7,0,830,556,96,1.00000,-2.00,0.00}, {4,0,0,512,512,0.50000,0.00,0.00}, {1,770,0,204,614,0.60000,0.00,0.00}, {2,770,0,137,614,0.60000,-56.00,0.00}, {2,909,0,112,614,0.60000,76.50,0.00}, {6,514,580,256,256,0.50000,0.00,0.00}, {1,52,1022,2,2,1.00000,-359.00,-359.00}, {1,56,1022,2,2,1.00000,-359.00,-359.00}, {3,0,972,52,52,1.00000,0.00,0.00}, {3,243,972,48,48,1.00000,0.00,0.00}, {3,0,0,643,643,1.00000,0.50,0.50}, {3,0,645,325,325,0.50000,0.00,0.00}, {7,801,830,68,89,1.00000,22.50,-16.00}, {2,172,941,89,65,1.00000,17.00,23.00}, {7,871,830,69,89,1.00000,-21.00,17.00}, {2,0,941,89,68,1.00000,-16.00,-20.50}, {1,874,770,43,161,1.00000,15.50,6.00}, {5,729,868,101,135,1.00000,3.50,-6.00}, {4,462,948,161,43,1.00000,-5.00,15.50}, {7,0,730,123,98,1.00000,14.00,5.00}, {1,919,770,39,147,1.00000,-16.50,-12.00}, {6,772,580,100,134,1.00000,-2.00,7.50}, {4,625,948,160,43,1.00000,6.50,-14.50}, {7,648,620,135,101,1.00000,-6.00,-2.50}, {1,414,770,68,199,1.00000,11.00,-0.50}, {2,0,770,154,169,1.00000,-1.50,-2.50}, {7,0,928,194,89,1.00000,-4.00,10.00}, {7,162,506,187,111,1.00000,6.00,8.50}, {1,575,770,135,180,1.00000,-2.00,-4.00}, {1,484,770,68,198,1.00000,-9.50,2.00}, {2,156,770,152,169,1.00000,2.50,4.50}, {7,196,928,193,87,1.00000,5.50,-9.50}, {7,432,506,187,110,1.00000,-5.00,-7.50}, {1,712,770,135,180,1.00000,2.50,5.00}, {1,1020,770,2,2,1.00000,-38.00,-69.50}, {1,0,1022,2,2,1.00000,-3.50,-76.50}, {1,4,1022,2,2,1.00000,-29.50,-71.50}, {1,8,1022,2,2,1.00000,-60.50,-54.00}, {1,12,1022,2,2,1.00000,-74.00,-17.50}, {1,16,1022,2,2,1.00000,-75.50,-11.00}, {1,20,1022,2,2,1.00000,-64.50,-49.00}, {1,24,1022,2,2,1.00000,-38.50,-69.50}, {1,28,1022,2,2,1.00000,-4.00,-76.50}, {1,32,1022,2,2,1.00000,-30.00,-71.50}, {1,36,1022,2,2,1.00000,-60.50,-54.00}, {1,40,1022,2,2,1.00000,-74.00,-18.00}, {1,44,1022,2,2,1.00000,-75.50,-11.50}, {1,48,1022,2,2,1.00000,-64.50,-49.00}, {3,709,0,34,335,1.00000,0.00,0.00}, {1,368,770,44,232,1.00000,0.00,0.00}, {3,645,0,26,373,1.00000,0.00,0.00}, {8,533,0,35,41,1.00000,1.00,-21.50}, {3,755,972,38,48,1.00000,1.50,-21.00}, {2,390,941,50,64,1.00000,-0.50,-21.00}, {8,129,0,31,41,1.00000,0.00,-21.50}, {3,564,972,36,48,1.00000,1.50,-21.00}, {2,502,941,47,63,1.00000,-1.00,-21.50}, {8,930,0,20,40,1.00000,0.50,-21.00}, {1,990,770,23,48,1.00000,1.00,-21.00}, {2,551,941,38,62,1.00000,0.50,-21.00}, {4,222,948,59,44,1.00000,0.50,-21.00}, {3,342,972,61,48,1.00000,0.50,-21.00}, {4,0,948,72,57,1.00000,1.00,-18.50}, {7,391,928,49,43,1.00000,0.00,-21.50}, {3,602,972,51,48,1.00000,0.00,-21.00}, {2,643,941,67,60,1.00000,0.00,-21.00}, {7,822,928,47,42,1.00000,0.00,-21.00}, {3,54,972,55,50,1.00000,0.00,-21.00}, {2,263,941,73,64,1.00000,0.00,-21.00}, {8,700,0,44,40,1.00000,2.50,-21.00}, {3,293,972,47,48,1.00000,3.00,-21.00}, {2,442,941,58,63,1.00000,0.50,-21.50}, {5,994,868,28,42,1.00000,0.50,-21.00}, {2,984,941,35,50,1.00000,1.00,-21.00}, {2,591,941,50,62,1.00000,0.50,-21.00}, {8,344,0,38,41,1.00000,0.50,-21.50}, {3,707,972,46,48,1.00000,0.50,-21.00}, {2,338,941,50,64,1.00000,0.50,-22.00}, {7,678,928,46,42,1.00000,0.00,-21.00}, {3,655,972,50,48,1.00000,0.00,-22.00}, {2,925,941,57,58,1.00000,-0.50,-24.00}, {4,787,948,62,43,1.00000,0.50,-21.50}, {3,456,972,64,48,1.00000,0.50,-22.00}, {2,851,941,72,58,1.00000,-0.50,-24.00}, {4,0,1007,10,17,1.00000,0.50,-1.50}, {8,685,44,17,24,1.00000,1.00,-2.00}, {8,580,44,30,32,1.00000,0.50,-2.00}, {2,0,1011,11,10,1.00000,1.50,-5.00}, {4,46,1007,17,16,1.00000,1.50,-5.00}, {8,657,44,26,26,1.00000,1.00,-5.00}, {3,111,972,42,49,1.00000,0.00,-25.50}, {4,74,948,50,56,1.00000,0.00,-25.00}, {2,958,770,54,71,1.00000,0.00,-25.50}, {7,543,928,47,42,1.00000,0.50,-22.00}, {3,405,972,49,48,1.00000,0.50,-21.00}, {2,793,941,56,59,1.00000,1.00,-19.50}, {8,570,0,35,41,1.00000,1.00,-21.50}, {8,607,0,35,41,1.00000,1.00,-21.50}, {8,644,0,31,41,1.00000,3.00,-21.50}, {8,547,44,31,34,1.00000,3.00,-24.00}, {8,162,0,31,41,1.00000,0.00,-21.50}, {8,195,0,31,41,1.00000,0.00,-21.50}, {8,228,0,28,41,1.00000,1.50,-21.50}, {8,519,44,26,34,1.00000,2.50,-24.00}, {8,952,0,20,40,1.00000,0.50,-21.00}, {8,974,0,19,40,1.00000,0.00,-21.00}, {8,995,0,17,40,1.00000,-1.00,-21.00}, {8,0,44,12,40,1.00000,1.50,-21.00}, {4,283,948,59,44,1.00000,0.50,-21.00}, {4,344,948,59,44,1.00000,0.50,-21.00}, {4,405,948,55,44,1.00000,2.50,-21.00}, {8,879,0,49,40,1.00000,1.50,-21.00}, {7,442,928,49,43,1.00000,0.00,-21.50}, {7,493,928,48,43,1.00000,0.50,-21.50}, {8,258,0,44,41,1.00000,-1.50,-20.50}, {8,304,0,38,41,1.00000,1.50,-20.50}, {7,871,928,47,42,1.00000,0.00,-21.00}, {7,920,928,47,42,1.00000,0.00,-21.00}, {7,969,928,47,42,1.00000,0.00,-21.00}, {8,0,0,39,42,1.00000,-2.00,-21.00}, {8,746,0,44,40,1.00000,2.50,-21.00}, {8,792,0,44,40,1.00000,2.50,-21.00}, {8,838,0,39,40,1.00000,0.00,-21.00}, {8,131,44,33,36,1.00000,-3.00,-23.00}, {8,41,0,28,42,1.00000,0.50,-21.00}, {8,71,0,28,42,1.00000,0.50,-21.00}, {8,101,0,26,42,1.00000,0.50,-21.00}, {8,677,0,21,41,1.00000,2.00,-20.50}, {8,384,0,38,41,1.00000,0.50,-21.50}, {8,424,0,38,41,1.00000,0.50,-21.50}, {8,464,0,38,41,1.00000,0.50,-21.50}, {8,504,0,27,41,1.00000,6.00,-21.50}, {7,726,928,46,42,1.00000,0.00,-21.00}, {7,774,928,46,42,1.00000,0.00,-21.00}, {8,83,44,46,38,1.00000,0.00,-23.00}, {8,336,44,41,35,1.00000,-2.50,-24.50}, {4,851,948,62,43,1.00000,0.50,-21.50}, {4,915,948,60,43,1.00000,0.50,-21.50}, {6,959,870,57,43,1.00000,2.00,-21.50}, {8,612,44,43,32,1.00000,1.00,-27.00}, {4,12,1007,10,17,1.00000,0.50,-1.50}, {4,24,1007,9,17,1.00000,1.00,-1.50}, {4,35,1007,9,16,1.00000,1.00,-1.00}, {1,1015,770,3,6,1.00000,0.00,4.00}, {2,13,1011,11,10,1.00000,1.50,-5.00}, {2,26,1011,11,10,1.00000,1.50,-5.00}, {2,39,1011,11,7,1.00000,1.50,-6.50}, {2,52,1011,6,4,1.00000,3.00,-5.00}, {3,155,972,42,49,1.00000,0.00,-25.50}, {3,199,972,42,49,1.00000,0.00,-25.50}, {3,522,972,40,48,1.00000,-1.00,-25.00}, {4,188,948,32,45,1.00000,-5.00,-25.50}, {4,977,948,45,42,1.00000,-0.50,-22.00}, {7,592,928,45,42,1.00000,-0.50,-22.00}, {7,639,928,37,42,1.00000,1.50,-22.00}, {8,57,44,24,38,1.00000,2.00,-20.00}, {1,322,770,44,232,1.00000,0.00,-88.00}, {3,673,0,34,335,1.00000,0.00,-116.50}, {1,976,0,26,373,1.00000,0.00,-109.50}, {1,960,770,28,118,0.50000,0.00,-89.00}, {1,849,770,23,172,0.50000,0.00,-115.50}, {1,554,770,19,188,0.50000,0.00,-106.00}, {1,60,1022,2,2,1.00000,-299.00,-359.00}, {2,91,941,79,66,0.80000,0.50,-45.50}, {2,310,770,79,146,0.80000,0.50,5.00}, {2,391,770,79,146,0.80000,0.50,5.00}, {2,472,770,79,145,0.80000,0.50,5.50}, {2,553,770,79,145,0.80000,0.50,5.50}, {2,634,770,79,144,0.80000,0.50,6.00}, {2,715,770,79,144,0.80000,0.50,6.00}, {2,796,770,79,143,0.80000,0.50,6.50}, {2,877,770,79,143,0.80000,0.50,6.50}, {3,894,645,79,142,0.80000,0.50,7.00}, {4,770,514,79,142,0.80000,0.50,7.50}, {4,851,514,79,142,0.80000,0.50,7.50}, {4,932,514,79,141,0.80000,0.50,8.00}, {5,770,434,79,141,0.80000,0.50,8.00}, {5,851,434,79,140,0.80000,0.50,8.50}, {5,932,434,79,140,0.80000,0.50,8.50}, {5,0,868,79,139,0.80000,0.50,9.00}, {5,81,868,79,138,0.80000,0.50,9.50}, {5,162,868,79,138,0.80000,0.50,9.50}, {5,243,868,79,138,0.80000,0.50,10.00}, {5,324,868,79,138,0.80000,0.50,10.00}, {5,405,868,79,137,0.80000,0.50,10.50}, {5,486,868,79,137,0.80000,0.50,10.50}, {5,567,868,79,136,0.80000,0.50,11.00}, {5,648,868,79,136,0.80000,0.50,11.00}, {5,832,868,79,135,0.80000,0.50,11.50}, {5,913,868,79,135,0.80000,0.50,11.50}, {6,874,580,78,134,0.80000,0.00,12.00}, {6,0,870,78,134,0.80000,0.00,12.50}, {6,80,870,78,134,0.80000,0.00,12.50}, {6,160,870,78,133,0.80000,0.00,13.00}, {6,240,870,78,133,0.80000,0.00,13.00}, {6,320,870,78,132,0.80000,0.00,13.50}, {6,400,870,78,132,0.80000,0.00,13.50}, {6,480,870,78,131,0.80000,0.00,14.00}, {6,560,870,78,131,0.80000,0.00,14.00}, {6,640,870,78,130,0.80000,0.50,14.50}, {6,720,870,78,130,0.80000,0.50,14.50}, {6,800,870,78,130,0.80000,0.50,15.00}, {6,880,870,77,129,0.80000,0.00,15.50}, {7,258,0,77,129,0.80000,0.00,15.50}, {7,337,0,77,128,0.80000,0.00,16.00}, {7,416,0,78,128,0.80000,0.50,16.00}, {7,496,0,78,127,0.80000,0.00,16.50}, {7,576,0,78,127,0.80000,0.00,16.50}, {7,656,0,78,126,0.80000,0.00,17.00}, {7,736,0,78,126,0.80000,0.00,17.50}, {7,816,0,78,126,0.80000,0.00,17.50}, {7,896,0,79,125,0.80000,0.50,18.00}, {7,0,258,79,125,0.80000,0.50,18.00}, {7,81,258,79,124,0.80000,0.50,18.50}, {7,162,258,79,123,0.80000,0.50,19.00}, {7,243,258,79,123,0.80000,0.50,19.00}, {7,324,258,79,122,0.80000,0.50,19.50}, {7,405,258,79,122,0.80000,0.50,19.50}, {7,486,258,79,122,0.80000,0.50,20.00}, {7,567,258,79,122,0.80000,0.50,20.00}, {7,648,258,79,121,0.80000,0.50,20.50}, {7,729,258,79,120,0.80000,0.50,21.00}, {7,810,258,79,120,0.80000,0.50,21.00}, {7,891,258,79,119,0.80000,0.50,21.50}, {7,0,385,79,119,0.80000,0.50,21.50}, {7,81,385,79,118,0.80000,0.50,22.00}, {7,162,385,79,118,0.80000,0.50,22.50}, {7,243,385,79,118,0.80000,0.50,22.50}, {7,324,385,79,117,0.80000,0.50,23.00}, {7,405,385,79,116,0.80000,0.50,23.50}, {7,486,385,79,116,0.80000,0.50,23.50}, {7,567,385,79,115,0.80000,0.50,24.00}, {7,648,385,79,114,0.80000,0.50,24.50}, {7,729,385,79,114,0.80000,0.50,24.50}, {7,810,385,79,114,0.80000,0.50,25.00}, {7,891,385,79,113,0.80000,0.50,25.50}, {7,0,506,79,112,0.80000,0.50,26.00}, {7,81,506,79,112,0.80000,0.50,26.00}, {7,351,506,79,111,0.80000,0.50,26.50}, {7,621,506,79,110,0.80000,0.50,27.00}, {7,702,506,79,110,0.80000,0.50,27.50}, {7,783,506,79,109,0.80000,0.50,28.00}, {7,864,506,79,109,0.80000,0.50,28.00}, {7,0,620,79,108,0.80000,0.50,28.50}, {7,81,620,79,106,0.80000,0.50,29.50}, {7,162,620,79,106,0.80000,0.50,29.50}, {7,243,620,79,106,0.80000,0.50,30.00}, {7,324,620,79,104,0.80000,0.50,31.00}, {7,405,620,79,103,0.80000,0.50,31.50}, {7,486,620,79,102,0.80000,0.50,32.00}, {7,567,620,79,102,0.80000,0.50,32.50}, {7,785,620,79,100,0.80000,0.50,33.50}, {7,866,620,79,99,0.80000,0.50,34.00}, {7,125,730,79,98,0.80000,0.50,35.00}, {7,206,730,79,97,0.80000,0.50,35.50}, {7,558,830,79,95,0.80000,0.50,36.50}, {7,639,830,79,93,0.80000,0.50,38.00}, {7,720,830,79,90,0.80000,0.50,40.00}, {2,712,941,79,60,0.80000,0.50,58.50}, {8,379,44,64,34,1.00000,0.00,0.00}, {3,795,972,86,45,1.00000,0.00,0.00}, {3,883,972,75,45,1.00000,0.00,0.00}, {8,166,44,48,35,1.00000,0.50,0.00}, {3,960,972,58,45,1.00000,0.00,0.00}, {8,216,44,50,35,1.00000,0.00,0.00}, {8,268,44,50,35,1.00000,0.00,0.00}, {4,126,948,60,45,1.00000,0.00,0.00}, {8,445,44,32,34,1.00000,0.00,0.00}, {8,14,44,41,39,1.00000,-2.50,-2.50}, {8,479,44,38,34,1.00000,0.00,-0.50}, {8,320,44,14,35,1.00000,1.00,0.00}, {4,514,0,480,480,1.00000,0.00,0.00}, {2,0,0,768,768,0.75000,0.00,0.00}, {1,0,0,768,768,0.75000,0.00,0.00}, {3,327,645,307,307,0.60000,0.00,0.00}, {7,0,0,256,256,0.50000,0.00,0.00}, {3,636,645,256,256,1.00000,0.00,0.00}, {4,65,1007,128,15,1.00000,0.00,0.50}, {4,0,514,768,432,0.75000,0.00,0.00}, {5,0,0,759,432,0.75000,-6.00,0.00}, {5,0,434,768,432,0.75000,0.00,0.00}, {6,0,0,512,288,0.50000,0.00,0.00}, {6,0,290,512,288,0.50000,0.00,0.00}, {6,0,580,512,288,0.50000,0.00,0.00} }
local IDX = { ["beam0#a"]=3,["beam1#a"]=4,["dial0#a"]=10,["dial1#a"]=11,["dot#a"]=12,["gly_101_0#n"]=55,["gly_101_1#a"]=56,["gly_101_2#a"]=57,["gly_102_0#n"]=58,["gly_102_1#a"]=59,["gly_102_2#a"]=60,["gly_105_0#n"]=61,["gly_105_1#a"]=62,["gly_105_2#a"]=63,["gly_109_0#n"]=64,["gly_109_1#a"]=65,["gly_109_2#a"]=66,["gly_110_0#n"]=67,["gly_110_1#a"]=68,["gly_110_2#a"]=69,["gly_111_0#n"]=70,["gly_111_1#a"]=71,["gly_111_2#a"]=72,["gly_114_0#n"]=73,["gly_114_1#a"]=74,["gly_114_2#a"]=75,["gly_115_0#n"]=76,["gly_115_1#a"]=77,["gly_115_2#a"]=78,["gly_116_0#n"]=79,["gly_116_1#a"]=80,["gly_116_2#a"]=81,["gly_118_0#n"]=82,["gly_118_1#a"]=83,["gly_118_2#a"]=84,["gly_119_0#n"]=85,["gly_119_1#a"]=86,["gly_119_2#a"]=87,["gly_44_0#n"]=88,["gly_44_1#a"]=89,["gly_44_2#a"]=90,["gly_46_0#n"]=91,["gly_46_1#a"]=92,["gly_46_2#a"]=93,["gly_84_0#n"]=94,["gly_84_1#a"]=95,["gly_84_2#a"]=96,["gly_97_0#n"]=97,["gly_97_1#a"]=98,["gly_97_2#a"]=99,["glyd_101_0#n"]=100,["glyd_101_1#n"]=101,["glyd_101_2#n"]=102,["glyd_101_3#n"]=103,["glyd_102_0#n"]=104,["glyd_102_1#n"]=105,["glyd_102_2#n"]=106,["glyd_102_3#n"]=107,["glyd_105_0#n"]=108,["glyd_105_1#n"]=109,["glyd_105_2#n"]=110,["glyd_105_3#n"]=111,["glyd_109_0#n"]=112,["glyd_109_1#n"]=113,["glyd_109_2#n"]=114,["glyd_109_3#n"]=115,["glyd_110_0#n"]=116,["glyd_110_1#n"]=117,["glyd_110_2#n"]=118,["glyd_110_3#n"]=119,["glyd_111_0#n"]=120,["glyd_111_1#n"]=121,["glyd_111_2#n"]=122,["glyd_111_3#n"]=123,["glyd_114_0#n"]=124,["glyd_114_1#n"]=125,["glyd_114_2#n"]=126,["glyd_114_3#n"]=127,["glyd_115_0#n"]=128,["glyd_115_1#n"]=129,["glyd_115_2#n"]=130,["glyd_115_3#n"]=131,["glyd_116_0#n"]=132,["glyd_116_1#n"]=133,["glyd_116_2#n"]=134,["glyd_116_3#n"]=135,["glyd_118_0#n"]=136,["glyd_118_1#n"]=137,["glyd_118_2#n"]=138,["glyd_118_3#n"]=139,["glyd_119_0#n"]=140,["glyd_119_1#n"]=141,["glyd_119_2#n"]=142,["glyd_119_3#n"]=143,["glyd_44_0#n"]=144,["glyd_44_1#n"]=145,["glyd_44_2#n"]=146,["glyd_44_3#n"]=147,["glyd_46_0#n"]=148,["glyd_46_1#n"]=149,["glyd_46_2#n"]=150,["glyd_46_3#n"]=151,["glyd_84_0#n"]=152,["glyd_84_1#n"]=153,["glyd_84_2#n"]=154,["glyd_84_3#n"]=155,["glyd_97_0#n"]=156,["glyd_97_1#n"]=157,["glyd_97_2#n"]=158,["glyd_97_3#n"]=159,["hgo#a"]=166,["ringc#a"]=276,["ringr#a"]=277,["sw2#n"]=284,["swg2#a"]=287 }
local TXT = { {84,447.70,307.50,4.4000,19.4017,0.1800}, {105,487.22,307.50,4.5350,19.3900,0.1800}, {109,532.95,307.50,4.6700,19.3783,0.1800}, {101,586.41,307.50,4.8050,19.3667,0.1800}, {119,662.12,307.50,5.0100,19.3550,0.1800}, {97,718.05,307.50,5.1450,19.3392,0.1800}, {105,757.05,307.50,5.2800,19.3233,0.1800}, {116,794.28,307.50,5.4150,19.3075,0.1800}, {115,836.81,307.50,5.5500,19.2917,0.1800}, {102,417.07,389.50,5.7550,19.2758,0.1800}, {111,466.38,389.50,5.8900,19.2600,0.1800}, {114,519.66,389.50,6.0250,19.2275,0.1800}, {110,595.59,389.50,6.2300,19.1950,0.1800}, {111,652.99,389.50,6.3650,19.1625,0.1800}, {111,732.77,389.50,6.5700,19.1300,0.1800}, {110,790.05,389.50,6.7050,19.0850,0.1800}, {101,840.46,389.50,6.8400,19.0400,0.1800}, {44,872.68,389.50,6.9750,18.9950,0.1800}, {110,370.88,471.50,7.5950,18.9500,0.1800}, {111,428.28,471.50,7.7300,18.7800,0.1800}, {116,479.56,471.50,7.8650,18.7350,0.1800}, {101,546.59,471.50,8.0700,18.6900,0.1800}, {118,592.31,471.50,8.2050,18.4100,0.1800}, {101,637.86,471.50,8.3400,18.3650,0.1800}, {110,688.08,471.50,8.4750,18.3200,0.1800}, {109,770.48,471.50,8.6800,17.8250,0.3400}, {101,823.94,471.50,8.8150,17.7800,0.3400}, {46,855.66,471.50,9.9900,17.0000,0.3400}, {46,886.31,471.50,10.9900,16.0200,0.3400}, {46,916.97,471.50,11.9900,14.9000,0.3400} }
local K = { T_TEXT = 4.4, T_TEXT_GONE = 19.631666666666668, T_RED = 13.65, T_S = 13.0, FREEZE = 0.95, TBX = 304.625, TBY = 115.69999999999999, NFR = 1037, EYECW = 720, EYECH = 404, EYEFW = 324, EYEFH = 182 }
local AG = 1.5
local CW, CH = K.EYECW, K.EYECH
local TILE = { { "CLF", 1440, 720 }, { "CLN", 1600, 800 }, { "RN", 512, 512 }, { "RF", 384, 384 } }

-- ---------- data: base64 -> LZ4 block -> buffer ----------
local B64 = {}
do local a = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/" for i = 1, 64 do B64[string.byte(a, i)] = i - 1 end end
local function unb64(s)
	local n = #s
	local pad = (string.sub(s, -2) == "==" and 2) or (string.sub(s, -1) == "=" and 1) or 0
	local out = buffer.create(n // 4 * 3 - pad)
	local len, o = buffer.len(out), 0
	for i = 1, n, 4 do
		local a, b, c, d = string.byte(s, i, i + 3)
		local v = B64[a] * 262144 + B64[b] * 4096 + (B64[c] or 0) * 64 + (B64[d] or 0)
		buffer.writeu8(out, o, bit32.rshift(v, 16))
		if o + 1 < len then buffer.writeu8(out, o + 1, bit32.band(bit32.rshift(v, 8), 255)) end
		if o + 2 < len then buffer.writeu8(out, o + 2, bit32.band(v, 255)) end
		o += 3
	end
	return out
end
local function unlz4(src, rawLen)
	local dst = buffer.create(rawLen)
	local ip, op, n = 0, 0, buffer.len(src)
	while ip < n do
		local tok = buffer.readu8(src, ip) ip += 1
		local lit = bit32.rshift(tok, 4)
		if lit == 15 then repeat local b = buffer.readu8(src, ip) ip += 1 lit += b until b ~= 255 end
		if lit > 0 then buffer.copy(dst, op, src, ip, lit) ip += lit op += lit end
		if ip >= n then break end
		local off = buffer.readu16(src, ip) ip += 2
		local ml = bit32.band(tok, 15)
		if ml == 15 then repeat local b = buffer.readu8(src, ip) ip += 1 ml += b until b ~= 255 end
		ml += 4
		local mp = op - off
		if off >= ml then buffer.copy(dst, op, dst, mp, ml)
		else for i = 0, ml - 1 do buffer.writeu8(dst, op + i, buffer.readu8(dst, mp + i)) end end
		op += ml
	end
	return dst
end
local DATA = nil
local function loadData()
	if DATA then return DATA end
	local parts = {}
	for i = 1, 5 do
		local base = (script.ClassName == "ModuleScript" and script.Parent) or script
		local ms = base:FindFirstChild("ChronosData" .. i)
		assert(ms, "ChronosData" .. i .. " missing")
		parts[i] = require(ms)
	end
	DATA = unlz4(unb64(table.concat(parts)), 1224495)
	return DATA
end
M.loadData = loadData

local function ease(x) x = math.clamp(x, 0, 1) return x * x * (3 - 2 * x) end
local function lerp(a, b, t) return a + (b - a) * t end
local function redness(t) return ease((t - K.T_RED) / 0.22) end
local function sceneT(tr) if tr < K.T_S then return tr elseif tr < K.T_S + K.FREEZE then return K.T_S else return tr - K.FREEZE end end
local BLUE = { 0.36, 0.62, 1.0 } local RED = { 1.0, 0.20, 0.13 }
local function mix3(a, b, t) return { lerp(a[1], b[1], t), lerp(a[2], b[2], t), lerp(a[3], b[3], t) } end

function M.play2D(C)
	local st, root = C.st, C.root
	local D = loadData()
	local NF = buffer.readu32(D, 0)
	-- make sure the art is in memory before the first frame (black screen meanwhile; max ~6 s)
	do
		local list = {}
		for _, id in ipairs(M.IMG) do local im = Instance.new("ImageLabel") im.Image = id table.insert(list, im) end
		local done = false
		task.spawn(function() pcall(function() ContentProvider:PreloadAsync(list) end) done = true end)
		local w0 = os.clock()
		while not done and os.clock() - w0 < 6 and not st.done do task.wait(0.1) end
		if st.done then return end
	end
	local cam = workspace.CurrentCamera
	-- ---------- layout: the 1280x720 video area fitted inside the screen (full-screen layers fill the rest) ----------
	local scrW, scrH, S, CX, CY = 0, 0, 1, 0, 0
	local function layout()
		local v = (cam and cam.ViewportSize) or Vector2.new(1280, 720)
		pcall(function() local a = root.AbsoluteSize if a.X > 10 then v = a end end)
		scrW, scrH = v.X, v.Y
		S = math.min(scrW / 1280, scrH / 720)
		CX, CY = scrW / 2, scrH / 2
	end
	layout()
	local zoom, dx, dy = 1, 0, 0
	local function X(x) return CX + ((x - 640) * zoom + dx) * S end
	local function Y(y) return CY + ((y - 360) * zoom + dy) * S end
	local function new(class, props)
		local o = Instance.new(class)
		for k, v in pairs(props) do o[k] = v end
		o.Parent = root
		return o
	end
	local function lab(props)
		local o = new("ImageLabel", { BackgroundTransparency = 1, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Visible = false })
		for k, v in pairs(props or {}) do o[k] = v end
		return { o = o }
	end
	local function rect(color)
		return { o = new("Frame", { BackgroundColor3 = color or Color3.new(0, 0, 0), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Visible = false }) }
	end
	-- cached setters (only touch a property when it changes)
	local function set(L, k, v) if L[k] ~= v then L[k] = v L.o[k] = v end end
	local function show(L, z) set(L, "Visible", true) set(L, "ZIndex", z) L.used = true end

	-- ---------- fixed layers ----------
	local bg = new("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 1 })
	local bgG = Instance.new("UIGradient") bgG.Rotation = 90 bgG.Parent = bg
	local bg2 = rect(Color3.new(1, 1, 1)) local bg2G = Instance.new("UIGradient") bg2G.Rotation = 90 bg2G.Parent = bg2.o
	local function bgColors(k, R)
		local c0 = { 0.035, 0.05, 0.11 } local c1 = { 0.01, 0.015, 0.04 }
		local f = { lerp(1, 1.6, R), lerp(1, 0.35, R), lerp(1, 0.3, R) }
		return ColorSequence.new(Color3.new(c0[1] * f[1] * k, c0[2] * f[2] * k, c0[3] * f[3] * k), Color3.new(c1[1] * f[1] * k, c1[2] * f[2] * k, c1[3] * f[3] * k))
	end
	local tiles = {}
	for i, t in ipairs(TILE) do tiles[i] = lab({ Image = FULL["tile_" .. t[1]], ScaleType = Enum.ScaleType.Tile, AnchorPoint = Vector2.new(0, 0) }) end
	local fogb = lab({ Image = FULL.fogb, ScaleType = Enum.ScaleType.Tile, AnchorPoint = Vector2.new(0, 0) })
	local fogt = lab({ Image = FULL.fogt, ScaleType = Enum.ScaleType.Tile, AnchorPoint = Vector2.new(0, 0) })
	local txf = lab({ Image = FULL.txf })
	local edge = lab({ Image = FULL.edge, AnchorPoint = Vector2.new(0, 0), Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Stretch })
	local vign = lab({ Image = FULL.vign, AnchorPoint = Vector2.new(0, 0), Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Stretch })
	local eyeL = lab({}) local plateL = lab({}) local negL = lab({ AnchorPoint = Vector2.new(0, 0), Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Crop })
	local hgoL = lab({}) local hgoL2 = lab({}) local plateH = lab({}) local bfL = lab({})
	local coreL = { lab({}), lab({}), lab({}) } -- v491: white-hot burst core layers (centre only, never full screen)
	-- v490: rolling warm-up: the sand/burst sheets needed in the next ~1.3 s are held by invisible labels so they are in video memory
	-- before their frame (all at once overflowed the low-end texture budget; on demand they arrived late)
	local warmL = {}
	for j = 1, 20 do warmL[j] = lab({ AnchorPoint = Vector2.new(0, 0), Size = UDim2.fromOffset(64, 64), Position = UDim2.fromOffset(0, 0), ImageTransparency = 0.995, ZIndex = 2 }) end
	local warmDone = false
	local irisClip = { o = new("Frame", { BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true, Visible = false }) }
	local irisL = {}
	for j = 1, 7 do local o = Instance.new("ImageLabel") o.BackgroundTransparency = 1 o.BorderSizePixel = 0 o.AnchorPoint = Vector2.new(0.5, 0.5) o.Visible = false o.Parent = irisClip.o irisL[j] = { o = o } end
	local bloomL = lab({})
	local ringL = { lab({}), lab({}) }
	local flood = rect(Color3.new(1.0, 0.08, 0.06)) local white = rect(Color3.new(1, 1, 1)) local eblack = rect() local fadeR = rect()
	local rects, nRect = {}, 0
	local function getRect()
		nRect += 1
		local r = rects[nRect]
		if not r then r = rect() rects[nRect] = r end
		return r
	end
	local pool, nPool = {}, 0
	local function getSpr()
		nPool += 1
		local L = pool[nPool]
		if not L then L = lab({}) pool[nPool] = L end
		return L
	end
	local dots, nDot = {}, 0
	local function getDot()
		nDot += 1
		local L = dots[nDot]
		if not L then
			local s = SPR[IDX["dot#a"]]
			L = lab({ Image = SH[s[1]], ImageRectOffset = Vector2.new(s[2], s[3]), ImageRectSize = Vector2.new(s[4], s[5]) })
			dots[nDot] = L
		end
		return L
	end

	-- one sprite from the atlas: x,y design px (pivot = the original image centre), sc = render scale, rot = Roblox degrees
	local function sprite(idx, x, y, sc, rot, inten, col, z, sx, sy)
		local s = SPR[idx]
		local L = getSpr()
		local k = sc / s[6]
		local ox, oy = s[7] * sc * (sx or 1), s[8] * sc * (sy or 1)
		if rot ~= 0 and (ox ~= 0 or oy ~= 0) then
			local a = math.rad(rot) local c, si = math.cos(a), math.sin(a)
			ox, oy = ox * c - oy * si, ox * si + oy * c
		end
		set(L, "Image", SH[s[1]])
		set(L, "ImageRectOffset", Vector2.new(s[2], s[3]))
		set(L, "ImageRectSize", Vector2.new(s[4], s[5]))
		set(L, "Position", UDim2.fromOffset(X(x + ox), Y(y + oy)))
		set(L, "Size", UDim2.fromOffset(s[4] * k * (sx or 1) * S * zoom, s[5] * k * (sy or 1) * S * zoom))
		set(L, "Rotation", rot)
		set(L, "ImageColor3", col)
		set(L, "ImageTransparency", 1 - inten)
		show(L, z)
	end
	local function addcol(r, g, b, gain, alpha)
		local kr, kg, kb = r * gain, g * gain, b * gain
		local m = math.max(kr, kg, kb, 1e-6)
		return Color3.new(kr / m, kg / m, kb / m), math.min(1, alpha * m / AG)
	end
	local function c3n(r, g, b) return Color3.new(math.min(r, 1), math.min(g, 1), math.min(b, 1)) end

	-- ---------- the words (Cinzel letters as images), the same rules as v7 ----------
	local function drawText(t, z)
		if not (t > K.T_TEXT - 0.1 and t < K.T_TEXT_GONE + 0.1) then return end
		local R = redness(t)
		local C = mix3(BLUE, RED, R)
		local tc = mix3({ 0.90, 0.95, 1.0 }, { 1.0, 0.80, 0.76 }, R)
		local tcC = c3n(tc[1], tc[2], tc[3])
		if t >= K.T_RED and t < K.T_RED + 1.7 then
			local u = t - K.T_RED
			local te = t - 1.0
			local Re = redness(te)
			local ce = mix3(BLUE, RED, Re)
			local tce = mix3({ 0.90, 0.95, 1.0 }, { 1.0, 0.80, 0.76 }, Re)
			local mv = 1 - ease((u - 0.55) / 0.85)
			local ox, oy = 14 * mv, -7 * mv
			local ea = 0.27 * math.clamp(u / 0.1, 0, 1) * (1 - ease((u - 1.3) / 0.4))
			if ea > 0.003 then
				for _, L in ipairs(TXT) do
					if L[4] <= te and te < L[5] then
						local c, it = addcol(ce[1], ce[2], ce[3], 1.2, ea * 0.8)
						sprite(IDX["gly_" .. L[1] .. "_1#a"], L[2] + ox, L[3] + oy, 1, 0, it, c, z)
						sprite(IDX["gly_" .. L[1] .. "_0#n"], L[2] + ox, L[3] + oy, 1, 0, math.min(1, ea), c3n(tce[1], tce[2], tce[3]), z + 1)
					end
				end
			end
		end
		for _, L in ipairs(TXT) do
			local d = t - L[4]
			if d >= 0 then
				local dr = t - L[5]
				if dr < L[6] then
					local ch = L[1]
					if dr > 0 then
						local p = dr / L[6]
						local c, it = addcol(C[1], C[2], C[3], 1.0, 0.35 * (1 - p))
						sprite(IDX["gly_" .. ch .. "_2#a"], L[2], L[3], 1, 0, it, c, z + 2)
						c, it = addcol(C[1], C[2], C[3], 1.1, 0.45 * (1 - p))
						sprite(IDX["gly_" .. ch .. "_1#a"], L[2], L[3], 1, 0, it, c, z + 3)
						local stg = math.clamp(math.floor(p * 4), 0, 3)
						sprite(IDX["glyd_" .. ch .. "_" .. stg .. "#n"], L[2], L[3], 1, 0, 1, tcC, z + 4)
					else
						local ain = ease(d / (ch == 46 and 0.08 or 0.1))
						local pk = 0.9 * math.exp(-d / 0.12)
						local c, it = addcol(C[1], C[2], C[3], 1.0 + pk, ain * 0.35)
						sprite(IDX["gly_" .. ch .. "_2#a"], L[2], L[3], 1, 0, it, c, z + 2)
						c, it = addcol(C[1], C[2], C[3], 1.1 + pk, ain * 0.45)
						sprite(IDX["gly_" .. ch .. "_1#a"], L[2], L[3], 1, 0, it, c, z + 3)
						sprite(IDX["gly_" .. ch .. "_0#n"], L[2], L[3], 1, 0, ain, tcC, z + 4)
					end
				end
			end
		end
	end

	-- ---------- one frame of the v7 draw list ----------
	local u8, u16, i16, u32 = buffer.readu8, buffer.readu16, buffer.readi16, buffer.readu32
	local function rgbAt(o) return Color3.fromRGB(u8(D, o), u8(D, o + 1), u8(D, o + 2)) end
	local lastFi = -1
	local function drawFrame(fi, tScene)
		local o = u32(D, 4 + fi * 4)
		dx, dy, zoom = i16(D, o) / 4, i16(D, o + 2) / 4, u16(D, o + 4) / 10000
		local pFlood, pWhite, pWc, pInv, pEb, pFade = u8(D, o + 6) / 255, u8(D, o + 7) / 255, u8(D, o + 8), u8(D, o + 9), u8(D, o + 10) / 255, u8(D, o + 11) / 255
		o += 12
		local nops, nsets = u16(D, o), u8(D, o + 2)
		o += 3
		nPool, nRect, nDot = 0, 0, 0
		for _, L in ipairs({ tiles[1], tiles[2], tiles[3], tiles[4], fogb, fogt, txf, edge, vign, eyeL, plateL, negL, hgoL, ringL[1], ringL[2], flood, white, eblack, fadeR, bg2, bloomL, hgoL2, plateH, bfL, irisClip, irisL[1], irisL[2], irisL[3], irisL[4], irisL[5], irisL[6], irisL[7] }) do L.used = false end
		local zText = 900
		if fi >= 690 and fi <= 861 then
			local want, list = {}, {}
			local function add(id) if id and not want[id] then want[id] = true table.insert(list, id) end end
			for f = fi, fi + 30 do add(BFI[f]) end
			if fi + 30 >= 750 and fi <= 754 then add(WCORE) end
			for f = math.max(fi, 748), math.min(fi + 40, 861) do local h = HIMAP[f] if h then add(HI[h[1]]) end local om = OPMAP[f - f % 2] if om then add(OPL[om[1]]) end end
			for j, L in ipairs(warmL) do local id = list[j] if id then set(L, "Image", id) set(L, "Visible", true) else set(L, "Visible", false) end end
		elseif fi > 861 and not warmDone then
			warmDone = true
			for _, L in ipairs(warmL) do set(L, "Visible", false) set(L, "Image", "") end
		end
		for i = 1, nops do
			local ty = u8(D, o) o += 1
			local z = 10 + i * 6
			if ty == 1 then
				local idx, x, y, sc, rot, it = u16(D, o), i16(D, o + 2) / 4, i16(D, o + 4) / 4, u16(D, o + 6) / 1000, i16(D, o + 8) / 10, u8(D, o + 10) / 255
				if HGSET[idx + 1] then
					local c = rgbAt(o + 11)
					sprite(idx + 1, x, y, sc, rot, math.min(1, it * 1.12), Color3.new(math.min(1, c.R * 1.18), math.min(1, c.G * 1.18), math.min(1, c.B * 1.18)), z)
				else
					sprite(idx + 1, x, y, sc, rot, it, rgbAt(o + 11), z)
				end
				o += 14
			elseif ty == 2 then
				local tid, ox, oy, it = u8(D, o) + 1, u16(D, o + 1) / 16, u16(D, o + 3) / 16, u8(D, o + 5) / 255
				local L, t = tiles[tid], TILE[tid]
				local tw, th = t[2] * S, t[3] * S
				local x0, y0 = CX - 640 * S, CY - 360 * S
				set(L, "TileSize", UDim2.fromOffset(tw, th))
				set(L, "Size", UDim2.fromOffset(scrW + 2 * tw, scrH + 2 * th))
				set(L, "Position", UDim2.fromOffset(((x0 - ox * S) % tw) - tw, ((y0 - oy * S) % th) - th))
				if tid >= 3 then it = math.min(1, it * 1.9) end   -- v487: rain was ~half as bright as v7
				set(L, "ImageColor3", rgbAt(o + 6)) set(L, "ImageTransparency", 1 - it)
				show(L, z)
				o += 9
			elseif ty == 3 then
				local R = u8(D, o) / 255 o += 1
				bgG.Color = bgColors(1, R)
			elseif ty == 4 then
				local c, it = rgbAt(o), u8(D, o + 3) / 255 o += 4
				local r = getRect() set(r, "BackgroundColor3", c) set(r, "BackgroundTransparency", 1 - it) show(r, z)
			elseif ty == 5 then
				local roll, fa, c = u16(D, o), u8(D, o + 2) / 255, rgbAt(o + 3) o += 6
				local x0, y0 = CX - 640 * S, CY - 360 * S
				local tw = 1280 * S
				for j, L in ipairs({ fogb, fogt }) do
					local h = (j == 1 and 260 or 200) * S
					set(L, "TileSize", UDim2.fromOffset(tw, h))
					set(L, "Size", UDim2.fromOffset(scrW + 2 * tw, h))
					set(L, "Position", UDim2.fromOffset(((x0 + roll * S) % tw) - tw, j == 1 and (y0 + 460 * S) or y0))
					set(L, "ImageColor3", c) set(L, "ImageTransparency", 1 - fa * (j == 1 and 1 or 0.8))
					show(L, z)
				end
			elseif ty == 6 then
				local m = u8(D, o) / 255 o += 1
				local r = getRect() set(r, "BackgroundColor3", Color3.new(0, 0, 0)) set(r, "BackgroundTransparency", m) show(r, z)
			elseif ty == 7 then
				local p = u8(D, o) / 255 o += 1
				set(txf, "Position", UDim2.fromOffset(X(640), Y(360))) set(txf, "Size", UDim2.fromOffset(1280 * S * zoom, 720 * S * zoom))
				set(txf, "ImageTransparency", 1 - 0.2 * p) show(txf, z)
			elseif ty == 8 then
				local a = u8(D, o) / 255 o += 1
				set(edge, "ImageTransparency", 1 - a) show(edge, z)
			elseif ty == 9 then
				local q, a = u16(D, o) / 10000, u8(D, o + 2) / 255 o += 3
				local p = lerp(3.0, 2.0, ease(q * 1.6)) local cf = 2 ^ (1 / p)
				local ax, by = (K.TBX + 18) * cf, (K.TBY + 18) * cf
				local e = q ^ 1.4
				local Rx, Ry = ax + (1000 - ax) * e, by + (1000 - by) * e ^ 0.75
				local wc = 3 - p   -- 0 = rounded box ring, 1 = circle ring
				for j, nm in ipairs({ "ringr#a", "ringc#a" }) do
					local w = j == 1 and (1 - wc) or wc
					if w > 0.01 then
						local s = SPR[IDX[nm]]
						local L = ringL[j]
						local sx, sy = Rx / 490, Ry / 490
						set(L, "Image", SH[s[1]]) set(L, "ImageRectOffset", Vector2.new(s[2], s[3])) set(L, "ImageRectSize", Vector2.new(s[4], s[5]))
						set(L, "Position", UDim2.fromOffset(X(640), Y(360)))
						set(L, "Size", UDim2.fromOffset(s[4] / s[6] * sx * S * zoom, s[5] / s[6] * sy * S * zoom))
						set(L, "ImageColor3", Color3.new(1, 1, 1)) set(L, "ImageTransparency", 1 - math.min(1, a * w))
						show(L, z + j)
					end
				end
			elseif ty == 10 then
				local Rr, it, rot, c, num = u16(D, o) / 4, u8(D, o + 2) / 255, i16(D, o + 3) / 10, rgbAt(o + 5), u8(D, o + 8) o += 9
				sprite(IDX[num == 1 and "dial1#a" or "dial0#a"], 640, 360, Rr / 340, rot, it, c, z)
			elseif ty == 11 then
				local d, it, c = u16(D, o) / 1000, u8(D, o + 2) / 255, rgbAt(o + 3) o += 6
				local Lb = 120 + 1500 * (1 - math.exp(-d / 0.14)) local r0 = 40 + 500 * (1 - math.exp(-d / 0.3))
				for k = 0, 59 do
					local mj = k % 5 == 0
					local an = math.rad(k * 6 - 90)
					local wb = (mj and 26 or 5) * (1 - 0.5 * math.clamp(d / 0.8, 0, 1))
					local Lk = Lb * (mj and 1 or 0.55)
					local rs = r0 * (mj and 1 or 1.3) local rt = r0 + Lk
					local rm = (rs + rt) / 2
					sprite(IDX[mj and "beam1#a" or "beam0#a"], 640 + math.cos(an) * rm, 360 + math.sin(an) * rm, 1, k * 6 - 90, it, c, z, math.max(0.05, (rt - rs) / 520), math.max(0.25, wb / 26))
				end
			elseif ty == 12 then
				-- v487: the thin glowing hourglass frame around the sand silhouette (glow layer + hot core layer, both from v7's own drawing)
				local it, c = u8(D, o) / 255, rgbAt(o + 1) o += 4
				for j, L in ipairs({ hgoL, hgoL2 }) do
					set(L, "Image", HGOI) set(L, "ImageRectOffset", Vector2.new(j == 1 and 0 or 512, 0)) set(L, "ImageRectSize", Vector2.new(507, 504))
					set(L, "Position", UDim2.fromOffset(X(640.0), Y(360.0))) set(L, "Size", UDim2.fromOffset(724 * S * zoom, 720 * S * zoom))
					set(L, "ImageColor3", c) set(L, "ImageTransparency", 1 - math.min(1, it)) show(L, z + j - 1)
				end
			elseif ty == 13 then
				local sh, ex, ey, cx, cy = u8(D, o) + 1, u16(D, o + 1), u16(D, o + 3), i16(D, o + 5) / 4, i16(D, o + 7) / 4 o += 11
				set(eyeL, "Image", EYE[sh]) set(eyeL, "ImageRectOffset", Vector2.new(ex, ey)) set(eyeL, "ImageRectSize", Vector2.new(K.EYEFW, K.EYEFH))
				set(eyeL, "Position", UDim2.fromOffset(X(cx), Y(cy))) set(eyeL, "Size", UDim2.fromOffset(CW * S * zoom, CH * S * zoom))
				set(eyeL, "ImageTransparency", 0) show(eyeL, z)
			elseif ty == 14 then
				local sh, px, py = u8(D, o) + 1, u16(D, o + 1), u16(D, o + 3) o += 5
				local hm = HIMAP[fi]
				if hm then
					-- v487: the explosion debris + vortex at full detail: the centre of the sand at 30 fps, the sparse outer grains as before
					local om = OPMAP[fi - fi % 2] or OPMAP[fi - fi % 2 - 2]
					if om then sh, px, py = 0, om[2], om[3] set(plateL, "Image", OPL[om[1]]) else set(plateL, "Image", PLATE[sh]) end
					set(plateH, "Image", HI[hm[1]]) set(plateH, "ImageRectOffset", Vector2.new(hm[2], hm[3])) set(plateH, "ImageRectSize", Vector2.new(410, 512))
					set(plateH, "Position", UDim2.fromOffset(X(640.0), Y(360.0))) set(plateH, "Size", UDim2.fromOffset(512 * S * zoom, 640 * S * zoom))
					set(plateH, "ImageTransparency", 0) show(plateH, z + 1)
				else
					set(plateL, "Image", PLATE[sh])
				end
				set(plateL, "ImageRectOffset", Vector2.new(px, py)) set(plateL, "ImageRectSize", Vector2.new(512, 288))
				set(plateL, "Position", UDim2.fromOffset(X(640), Y(360))) set(plateL, "Size", UDim2.fromOffset(1280 * S * zoom, 720 * S * zoom))
				set(plateL, "ImageTransparency", 0) show(plateL, z)
			elseif ty == 15 then
				local k = u8(D, o) / 255 o += 1
				bg2G.Color = bgColors(k, 0) set(bg2, "BackgroundTransparency", 0) show(bg2, z)
			elseif ty == 18 then
				-- the video's bloom (glow halo), baked per frame at low res and added on top like the render's own bloom pass
				local sh, bx, by = u8(D, o) + 1, u16(D, o + 1), u16(D, o + 3) o += 5
				set(bloomL, "Image", BLOOM[sh]) set(bloomL, "ImageRectOffset", Vector2.new(bx, by)) set(bloomL, "ImageRectSize", Vector2.new(160, 90))
				set(bloomL, "Position", UDim2.fromOffset(CX, CY)) set(bloomL, "Size", UDim2.fromOffset(1280 * S, 720 * S))
				set(bloomL, "ImageTransparency", 0) show(bloomL, z)
			elseif ty == 19 then
				-- THE EYE AT XII, drawn live from crisp parts (lids, iris with clock ticks, the hands' slit) with v7's own numbers per frame
				local cx, cy, P, a = i16(D, o) / 4, i16(D, o + 2) / 4, u16(D, o + 4) / 1000, u8(D, o + 6) / 255
				local sac, RIf, sw, sa, lw, fl = buffer.readi8(D, o + 7), u8(D, o + 8) / 255, u16(D, o + 9) / 100, u8(D, o + 11) / 255, u8(D, o + 12) / 255, u8(D, o + 13) / 80
				o += 14
				local cyan = Color3.new(0, 0.784, 0.847)
				local blk = Color3.new(0, 0, 0)
				local function part(nm, x, y, sx, sy, it, col, zz)
					if it <= 0.003 then return end
					local s = EPS[nm]
					local L = getSpr()
					set(L, "Image", EP[s[1]]) set(L, "ImageRectOffset", Vector2.new(s[2], s[3])) set(L, "ImageRectSize", Vector2.new(s[4], s[5]))
					set(L, "Position", UDim2.fromOffset(X(x + s[7] / s[6] * sx), Y(y + s[8] / s[6] * sy)))
					set(L, "Size", UDim2.fromOffset(s[4] / s[6] * sx * S * zoom, s[5] / s[6] * sy * S * zoom))
					set(L, "Rotation", 0) set(L, "ImageColor3", col) set(L, "ImageTransparency", 1 - math.min(1, it))
					show(L, zz)
				end
				local function glow(nm, x, y, sx, sy, it, zz)
					part(nm, x, y, sx, sy, it * math.min(fl, 1), cyan, zz)
					if fl > 1 then part(nm, x, y, sx, sy, it * math.min(fl - 1, 1), cyan, zz) end
					if fl > 2 then part(nm, x, y, sx, sy, it * math.min(fl - 2, 1), cyan, zz) end
				end
				local va = math.max(a, 0.03)
				local dyc = 0.22 * 148 * (1 - a) * P
				-- v487: the iris + slit sit in a clip frame the height of the lid opening, so the lids cut them as they open (v7 masks them by the lids)
				local ia = sa
				local HLp = 148 * P
				local cTop, cBot = cy + lerp(0.22 * HLp, -HLp, a), cy + lerp(0.22 * HLp, 0.78 * HLp, a)
				local clx0, cly0 = X(cx - 400), Y(cTop)
				set(irisClip, "Position", UDim2.fromOffset(clx0, cly0)) set(irisClip, "Size", UDim2.fromOffset(800 * S * zoom, math.max(0, (cBot - cTop) * S * zoom)))
				show(irisClip, z + 1)
				local nIris = 0
				local function cpart(nm, x, y, sx, sy, it, col, zz)
					if it <= 0.003 then return end
					nIris += 1
					local L = irisL[nIris] if not L then return end
					local s = EPS[nm]
					set(L, "Image", EP[s[1]]) set(L, "ImageRectOffset", Vector2.new(s[2], s[3])) set(L, "ImageRectSize", Vector2.new(s[4], s[5]))
					set(L, "Position", UDim2.fromOffset(X(x + s[7] / s[6] * sx) - clx0, Y(y + s[8] / s[6] * sy) - cly0))
					set(L, "Size", UDim2.fromOffset(s[4] / s[6] * sx * S * zoom, s[5] / s[6] * sy * S * zoom))
					set(L, "ImageColor3", col) set(L, "ImageTransparency", 1 - math.min(1, it))
					show(L, zz)
				end
				local function cglow(nm, x, y, sx, sy, it, zz)
					cpart(nm, x, y, sx, sy, it * math.min(fl, 1), cyan, zz)
					if fl > 1 then cpart(nm, x, y, sx, sy, it * math.min(fl - 1, 1), cyan, zz) end
					if fl > 2 then cpart(nm, x, y, sx, sy, it * math.min(fl - 2, 1), cyan, zz) end
				end
				part("eyeD#n", cx, cy + dyc, P, P * va, 1, blk, z)
				cglow("iris#e", cx + sac, cy, P * RIf, P * RIf, ia, z + 1)
				cpart("slitH#n", cx + sac, cy, sw / 16, P, ia, blk, z + 2)
				cglow("slit#e", cx + sac, cy, sw / 16, P, ia, z + 3)
				local la = lw * math.clamp(a / 0.35, 0, 1)
				glow("eyeU#e", cx, cy + dyc, P, P * va, la, z + 4)
				glow("eyeL#e", cx, cy + dyc, P, P * va, la, z + 4)
				if a < 0.35 then glow("eyeC#e", cx, cy, P, P, lw * (1 - a / 0.35), z + 4) end
			elseif ty == 20 then
				-- the front sand wall draining down the lens: v7's column drain as vertical strips of the same wall image
				local kind, cx, cy, sc, sl, it = u8(D, o), i16(D, o + 1) / 4, i16(D, o + 3) / 4, u16(D, o + 5) / 1000, u16(D, o + 7) / 4, u8(D, o + 9) / 255
				local col = rgbAt(o + 10)
				o += 13
				local s = SPR[IDX[kind == 0 and "swg2#a" or "sw2#n"]]
				local wn, hn = s[4] / s[6], s[5] / s[6]
				local N = #NSTRIP
				for j = 0, N - 1 do
					local off = sl * (0.45 + 1.1 * NSTRIP[j + 1])
					local L = getSpr()
					set(L, "Image", SH[s[1]]) set(L, "ImageRectOffset", Vector2.new(s[2] + j * s[4] / N, s[3])) set(L, "ImageRectSize", Vector2.new(s[4] / N, s[5]))
					set(L, "Position", UDim2.fromOffset(X(cx + (s[7] + (-wn / 2 + (j + 0.5) * wn / N)) * sc), Y(cy + s[8] * sc + off)))
					set(L, "Size", UDim2.fromOffset(wn / N * sc * S * zoom + 1, hn * sc * S * zoom))
					set(L, "Rotation", 0) set(L, "ImageColor3", col) set(L, "ImageTransparency", 1 - it)
					show(L, z)
				end
			elseif ty == 16 then
				zText = z
			elseif ty == 17 then
				if pFlood > 0.003 then set(flood, "BackgroundTransparency", 1 - pFlood * 0.75) show(flood, z) end
				set(vign, "ImageTransparency", 0.3) show(vign, z + 1)
				if pWhite > 0.003 then set(white, "BackgroundColor3", pWc == 1 and Color3.new(1, 0.97, 0.95) or Color3.new(1, 1, 1)) set(white, "BackgroundTransparency", 1 - pWhite) show(white, z + 2) end
				if pEb > 0.003 then set(eblack, "BackgroundTransparency", 1 - pEb) show(eblack, z + 3) end
				if pFade < 0.997 then set(fadeR, "BackgroundTransparency", pFade) show(fadeR, z + 4) end
				if pInv > 0 then set(negL, "Image", NEG[pInv]) set(negL, "ImageTransparency", 0) show(negL, z + 5) end
			end
		end
		if BFI[fi] then
			-- v487: the white-hot burst frames are the video's own frames (additive white-out cannot be rebuilt from tinted layers)
			set(bfL, "Image", BFI[fi]) set(bfL, "Position", UDim2.fromOffset(CX, CY)) set(bfL, "Size", UDim2.fromOffset(1280 * S, 720 * S))
			set(bfL, "ImageTransparency", 0) show(bfL, 5000)
		end
		-- v491: white-hot core of the burst (v7 reads white at the centre with the colour around it): one soft white radial glow stacked 3x
		-- at the burst centre, scale pop 750 -> 751, gone by 755. Max ~690 px of 1280 wide: centre only, no full-screen white-out.
		local ck = CORE[fi]
		for j, L in ipairs(coreL) do
			if ck then
				local d = CORED[j] * ck[1] * S
				set(L, "Image", WCORE) set(L, "ImageColor3", Color3.new(1, 1, 1))
				set(L, "Position", UDim2.fromOffset(CX + (628 - 640) * S, CY + (356 - 360) * S)) set(L, "Size", UDim2.fromOffset(d, d))
				set(L, "ImageTransparency", 1 - ck[2] * (j == 1 and 0.75 or 1)) set(L, "Visible", true) set(L, "ZIndex", 5000 + j)
			elseif L.Visible then
				set(L, "Visible", false)
			end
		end
		drawText(tScene, zText)
		-- sand grains (points)
		local zP = zText - 1
		for _ = 1, nsets do
			local c = rgbAt(o)
			local n = u16(D, o + 3)
			o += 5
			for j = 0, n - 1 do
				local p = o + j * 5
				local x, y, v = u16(D, p) / 32 - 8, u16(D, p + 2) / 32 - 8, u8(D, p + 4) / 110
				local L = getDot()
				set(L, "Position", UDim2.fromOffset(X(x), Y(y)))
				local sz = 3.4 * S * zoom
				set(L, "Size", UDim2.fromOffset(sz, sz))
				set(L, "ImageColor3", c) set(L, "ImageTransparency", 1 - math.min(1, v * 0.9))
				show(L, zP)
			end
			o += n * 5
		end
		-- hide what this frame did not use
		for i = nPool + 1, #pool do set(pool[i], "Visible", false) end
		for i = nRect + 1, #rects do set(rects[i], "Visible", false) end
		for i = nDot + 1, #dots do set(dots[i], "Visible", false) end
		for _, L in ipairs({ tiles[1], tiles[2], tiles[3], tiles[4], fogb, fogt, txf, edge, vign, eyeL, plateL, negL, hgoL, ringL[1], ringL[2], flood, white, eblack, fadeR, bg2, bloomL, hgoL2, plateH, bfL, irisClip, irisL[1], irisL[2], irisL[3], irisL[4], irisL[5], irisL[6], irisL[7] }) do
			if not L.used then set(L, "Visible", false) end
		end
	end

	-- ---------- clock: the soundtrack ----------
	local snd = C.bank and C.bank.s and C.bank.s.track
	local t0 = nil
	local started = false
	local ended = false
	local function finishUi()
		if ended then return end
		ended = true
		-- v2 (Nov 3, cutscenes v2): the Anime-Adventures-style reveal (real rig idle + name + rarity) instead of the old "Tap to continue"
		local okN, Neo = pcall(function() return require(script.Parent:WaitForChild("Neo", 2)) end)
		if okN and type(Neo) == "table" and Neo.reveal then
			local okR = pcall(Neo.reveal, C, "Chronos", (st.info and st.info.rarity) or "CELESTIAL", { 0.45, 0.72, 1 }, function() C.close() end)
			if okR then return end
		end
		local hint = Instance.new("TextLabel")
		hint.Name = "TapHint" hint.BackgroundTransparency = 1 hint.Text = "Tap to continue" hint.TextSize = 20
		hint.TextColor3 = Color3.fromRGB(225, 232, 245) hint.AnchorPoint = Vector2.new(0.5, 1)
		hint.Position = UDim2.new(0.5, 0, 0.93, 0) hint.Size = UDim2.fromOffset(400, 30) hint.ZIndex = 5000 hint.TextTransparency = 1
		hint.Parent = root
		pcall(function() if C.lockFont then C.lockFont(hint, C.faceOf(Enum.Font.GothamMedium)) end end)
		local tapper = Instance.new("TextButton")
		tapper.Name = "TapToClose" tapper.Text = "" tapper.BackgroundTransparency = 1 tapper.Size = UDim2.fromScale(1, 1) tapper.ZIndex = 5001
		tapper.AutoButtonColor = false tapper.Parent = root
		tapper.Activated:Connect(function() C.close() end)
		table.insert(st.conns, UIS.InputBegan:Connect(function(input)
			local kc = input.KeyCode
			if kc == Enum.KeyCode.ButtonA or kc == Enum.KeyCode.ButtonB or kc == Enum.KeyCode.Return or kc == Enum.KeyCode.KeypadEnter or kc == Enum.KeyCode.Space then C.close() end
		end))
		local h0 = os.clock()
		table.insert(st.conns, RunService.RenderStepped:Connect(function()
			local e = os.clock() - h0
			if e < 0.5 then hint.TextTransparency = 1 - 0.8 * (e / 0.5) else hint.TextTransparency = 0.2 + 0.35 * (0.5 + 0.5 * math.sin((e - 0.5) * 3.2)) end
		end))
	end
	local lastTp, lastClock = 0, nil
	RunService:BindToRenderStep("SOPBlessingCutscene", Enum.RenderPriority.Last.Value, function()
		if st.done then return end
		local nowc = os.clock()
		if not started then
			started = true
			t0 = nowc
			if snd then pcall(function() snd.TimePosition = 0 snd:Play() end) end
		end
		layout()
		-- the soundtrack is the clock; if it is not playing (blocked/failed), the wall clock carries on
		local tp = nowc - t0
		if snd and snd.IsPlaying and snd.TimeLength > 0 then
			local sp = snd.TimePosition
			if sp > 0 then tp = sp end
		end
		local fi = math.floor(tp * 30)
		if fi >= NF then
			fi = NF - 1
			if not ended then finishUi() end
		end
		if fi ~= lastFi then
			lastFi = fi
			drawFrame(fi, sceneT(tp))
		end
	end)
end

return M
````

## s0512-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPBlessingCutscenes/ChronosData1.lua`

Class: ModuleScript. Source line 1; part 1 of 2. Full script SHA-256: `552120817f158748ee4c01d796b621731c866deb9b5931fe633bc36dacccb6c4`.

````lua
-- ChronosData1 (Tab, v486): part 1 of the Chronos part-1 cutscene draw list (LZ4+base64), read by the Chronos module
````

