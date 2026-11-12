-- Cine2D (assistant, Nov 10 2026, cutscenes v9, owner Nov 9 10:57 PM: "I want ALL of them like the Chronos one, a 2d images + good
-- models and everything and it should all look good"). The shared runner for the reworked blessing cutscenes: a full-screen 2D
-- scene made of layered custom images (one approved art sheet per 3-4 blessings: emblem, motif sprites, a backdrop shape, small
-- particles; plus the generic glow / rays / ring / glint sprites the reveal already uses), a moving 2D camera (push-ins, a whip pan,
-- shake, a zoom into the centre), the blessing's REAL R6 avatar in a ViewportFrame (silhouette with a rim light, a camera dolly),
-- the scene's approved track + generic hits, impact frames and a white flash into Neo.reveal (3D model + name + rarity + continue).
-- A scene module is DATA: { mode = "2D", key, blessing, rarity, T, sheet, R (sprite rects), theme colours, swarm, emblem motion,
-- line (one short centred line + font), CUES, sfx, trackFrom } and play2D = function(Cx) return Cine2D.play(Cx, S) end.
-- Skippable: the engine calls st.skip (tap / click / A / B) and the scene jumps to the reveal. Nothing here touches the world:
-- no parts, no camera, no Lighting; everything is GUI on the cutscene's own root, removed by the shared restore.
-- v9.1 (assistant, Nov 10 2026, cutscene QA part 2): each scene can carry its OWN story beat (S.story: rebirth / teleport / keys / heartbeat /
-- tunnel / gather / eye), built only from the approved sheets + the generic sprites (no new art); the line sits at the top on a soft
-- band (it was lost over the backdrop shapes); the hero ends fully lit with a ring burst behind it; scenes run longer (T per module).
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local ContentProvider = game:GetService("ContentProvider")
local Cine = {}

local function A(id) return "rbxassetid://" .. tostring(id) end
local GEN = { rays = 83876228146362, glow = 135880945332792, ring = 72483326656233, glint = 139676754099251, burst = 116318324495876, dot = 138048647679996 }
Cine.GEN = GEN
local IDLE = { ["Keyboard Warrior"] = 134743080233436, Phoenix = 140327647078699, Judas = 107606155323787, Berserker = 107582098183895,
	Infinity = 118083339176491, Necromancer = 136699703890190, Seraph = 102604994245503, Chronos = 80462234403697 }

-- ===== maths =====
local function clamp01(x) if x < 0 then return 0 elseif x > 1 then return 1 end return x end
local function lin(t, a, b) return clamp01((t - a) / (b - a)) end
local function smooth(x) x = clamp01(x) return x * x * (3 - 2 * x) end
local function out3(x) x = clamp01(x) return 1 - (1 - x) ^ 3 end
local function in3(x) x = clamp01(x) return x ^ 3 end
local function outBack(x) x = clamp01(x) local c = 1.7 return 1 + (c + 1) * (x - 1) ^ 3 + c * (x - 1) ^ 2 end
local function hash(n) local s = math.sin(n * 127.1 + 311.7) * 43758.5453 return s - math.floor(s) end
local function pulse(t, at, len) if t < at or t > at + len then return 0 end return 1 - (t - at) / len end
local function win(t, a, b, fi, fo) if t < a or t > b then return 0 end return math.min(clamp01((t - a) / math.max(fi, 1e-3)), clamp01((b - t) / math.max(fo, 1e-3))) end
Cine.M = { clamp01 = clamp01, lin = lin, smooth = smooth, out3 = out3, in3 = in3, outBack = outBack, hash = hash, win = win }

-- ===== the timeline (seconds). T = 9.6 by default; every phase scales with the scene's T =====
local PH = { open = 0, act = 2.3, hero = 4.9, build = 7.5, quiet = 8.45, hit = 8.8 }

function Cine.play(ctx, S)
	local st, root = ctx.st, ctx.root
	local info = st.info or {}
	local blessing = info.blessing or S.blessing
	local T = S.T or 9.6
	local k = T / 9.6
	local P = {} for nm, v in pairs(PH) do P[nm] = v * k end
	local theme, deep, hot = S.theme, S.deep, S.hot
	local white = Color3.new(1, 1, 1)
	root.BackgroundColor3 = Color3.new(0, 0, 0)
	root.BackgroundTransparency = 0
	local stage = Instance.new("Frame")
	stage.Name = "Cine2D" stage.Size = UDim2.fromScale(1, 1) stage.BackgroundTransparency = 1 stage.ClipsDescendants = true stage.ZIndex = 10 stage.Parent = root
	local els = {}
	local function frame(props, parent)
		local f = Instance.new("Frame") f.BorderSizePixel = 0
		for kk, v in pairs(props) do f[kk] = v end
		f.Parent = parent or stage
		return f
	end
	-- an image: from the scene's sheet (key in S.R) or a generic sprite (key in GEN). size is in SCREEN HEIGHTS (stays square on any screen)
	local function img(key, z, parent)
		local i = Instance.new("ImageLabel")
		i.BackgroundTransparency = 1 i.AnchorPoint = Vector2.new(0.5, 0.5) i.SizeConstraint = Enum.SizeConstraint.RelativeYY
		i.ScaleType = Enum.ScaleType.Stretch i.ZIndex = z or 20 i.ImageTransparency = 1
		local r = S.R[key]
		if r then
			i.Image = A(S.sheet) i.ImageRectOffset = Vector2.new(r[1], r[2]) i.ImageRectSize = Vector2.new(r[3], r[4])
			i:SetAttribute("ar", r[3] / r[4])
		else
			i.Image = A(GEN[key] or 0) i:SetAttribute("ar", 1)
		end
		i.Parent = parent or stage
		table.insert(els, i)
		return i
	end
	local function place(i, x, y, h, rot, tr, col)
		-- x, y in screen scale (0..1), h in screen heights; the width follows the sprite's own aspect
		local ar = i:GetAttribute("ar") or 1
		i.Position = UDim2.fromScale(x, y)
		i.Size = UDim2.fromScale(h * ar, h)
		if rot then i.Rotation = rot end
		if tr then i.ImageTransparency = math.clamp(tr, 0, 1) end
		if col then i.ImageColor3 = col end
	end

	-- ===== layers (back to front) =====
	local sky = frame({ Name = "Sky", Size = UDim2.fromScale(1, 1), BackgroundColor3 = white, BackgroundTransparency = 1, ZIndex = 11 })
	local skyG = Instance.new("UIGradient") skyG.Rotation = 90
	skyG.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.new(0, 0, 0)), ColorSequenceKeypoint.new(0.55, deep), ColorSequenceKeypoint.new(1, deep:Lerp(theme, 0.35)) })
	skyG.Parent = sky
	-- the moving 2D camera: everything in "cam" pans / zooms / shakes together; far layers move less (parallax)
	local cam = frame({ Name = "Cam", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 12 })
	local camS = Instance.new("UIScale") camS.Parent = cam
	local far = frame({ Name = "Far", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 12 }, cam)
	local mid = frame({ Name = "Mid", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 13 }, cam)
	local near = frame({ Name = "Near", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 16 }, cam)
	local rays = img("rays", 14, far)
	local rays2 = img("rays", 14, far)
	local backC = {} -- the scene's backdrop shape (clouds / mist / nebula / coin pile / keyboard / cracks / wings), 3 copies, far
	for n = 1, 3 do backC[n] = img(S.key .. "_C", 15, far) end
	local halo = img("glow", 18, mid)
	local emb = img(S.key .. "_E", 22, mid)
	local embGlow = img("glow", 21, mid)
	local ringA = img("ring", 23, mid)
	local swarm = {}
	local SW = S.swarm or {}
	for n = 1, (SW.n or 10) do swarm[n] = img(S.key .. "_" .. (SW.sprite or "A"), 24, mid) end
	local partsB = {}
	for n = 1, (S.nB or 4) do partsB[n] = img(S.key .. "_" .. (S.burstSprite or "B"), 25, mid) end
	local dust = {}
	if not S.noDust then for n = 1, 8 do dust[n] = img(S.key .. "_D", 30, near) end end
	local glints = {}
	for n = 1, 10 do glints[n] = img("glint", 31, near) end
	local streaks = {} -- the whip pan: thin horizontal light streaks (plain frames, no image)
	for n = 1, 9 do
		local f = frame({ Name = "Streak", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = white, BackgroundTransparency = 1, ZIndex = 32 }, stage)
		local g = Instance.new("UIGradient")
		g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) })
		g.Parent = f
		streaks[n] = f
	end
	-- the hero: the blessing's real R6 avatar in a ViewportFrame (silhouette + rim light, the camera dollies in)
	local rimGlow = img("glow", 26, mid)
	local vp = Instance.new("ViewportFrame")
	vp.Name = "Hero" vp.BackgroundTransparency = 1 vp.AnchorPoint = Vector2.new(0.5, 0.5) vp.SizeConstraint = Enum.SizeConstraint.RelativeYY
	vp.Size = UDim2.fromScale(0.8, 0.8) vp.Position = UDim2.fromScale(0.5, 0.55) vp.ZIndex = 27 vp.ImageTransparency = 1 vp.Visible = false
	vp.Ambient = Color3.fromRGB(70, 70, 80) vp.LightColor = theme:Lerp(white, 0.5) vp.LightDirection = Vector3.new(0.6, -0.3, 0.7)
	vp.Parent = mid
	local wm = Instance.new("WorldModel") wm.Parent = vp
	local vcam = Instance.new("Camera") vcam.FieldOfView = 34 vcam.Parent = vp vp.CurrentCamera = vcam
	local heroC, heroH, heroFace = Vector3.new(0, 2.5, 0), 5, Vector3.new(0, 0, -1)
	pcall(function()
		local folder = RS:FindFirstChild("SOPBlessingCutsceneRigs") or RS:WaitForChild("SOPBlessingCutsceneRigs", 2)
		local src = folder and folder:FindFirstChild(blessing)
		if not src then return end
		local rig = src:Clone()
		for _, d in ipairs(rig:GetDescendants()) do
			if d:IsA("LuaSourceContainer") then d:Destroy() elseif d:IsA("BasePart") then d.Anchored = false d.CanCollide = false end
		end
		local hrp = rig:FindFirstChild("HumanoidRootPart")
		if hrp then hrp.Anchored = true end
		rig:PivotTo(CFrame.new(0, 0, 0))
		rig.Parent = wm
		local cf, size = rig:GetBoundingBox()
		heroH = math.max(size.Y, 4)
		heroC = cf.Position
		local fp = hrp or rig:FindFirstChild("Torso") or rig:FindFirstChild("Head")
		if fp and fp:IsA("BasePart") then
			local lv = fp.CFrame.LookVector
			local flat = Vector3.new(lv.X, 0, lv.Z)
			if flat.Magnitude > 0.1 then heroFace = flat.Unit end
		end
		local hum = rig:FindFirstChildOfClass("Humanoid")
		if hum and IDLE[blessing] then
			local an = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
			local anim = Instance.new("Animation") anim.AnimationId = A(IDLE[blessing])
			local tr = an:LoadAnimation(anim) tr.Looped = true tr:Play(0)
		end
		vp.Visible = true
	end)
	-- one short centred line in the blessing's own font (typed in), and the flash / impact frames on top
	local line, lineBand = nil, nil
	if S.line then
		line = Instance.new("TextLabel")
		line.Name = "Line" line.BackgroundTransparency = 1 line.AnchorPoint = Vector2.new(0.5, 0.5) line.Position = UDim2.fromScale(0.5, 0.17)
		line.Size = UDim2.fromScale(0.8, 0.08) line.TextScaled = true line.Text = "" line.TextColor3 = hot:Lerp(white, 0.4) line.TextTransparency = 1
		line.TextXAlignment = Enum.TextXAlignment.Center line.ZIndex = 40 line.Parent = stage
		pcall(function() ctx.lockFont(line, Font.new(S.font or "rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Bold)) end)
		local ls = Instance.new("UIStroke") ls.Color = deep:Lerp(Color3.new(0, 0, 0), 0.6) ls.Thickness = 2.5 ls.Transparency = 1 ls.Parent = line
		-- v9.1: a soft dark band behind the line so it reads over any art, on any screen
		lineBand = frame({ Name = "LineBand", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.17), Size = UDim2.fromScale(1, 0.16),
			BackgroundColor3 = deep:Lerp(Color3.new(0, 0, 0), 0.7), BackgroundTransparency = 1, ZIndex = 39 })
		local bg = Instance.new("UIGradient") bg.Rotation = 90
		bg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) })
		bg.Parent = lineBand
	end
	local vig = frame({ Name = "Vignette", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0, ZIndex = 45 })
	local vigG = Instance.new("UIGradient")
	vigG.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.22, 1), NumberSequenceKeypoint.new(0.78, 1), NumberSequenceKeypoint.new(1, 0.1) })
	vigG.Parent = vig
	local fade = frame({ Name = "Fade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0, ZIndex = 48 })
	local flash = frame({ Name = "Flash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = white, BackgroundTransparency = 1, ZIndex = 50 })
	local shock = {}
	for n = 1, 3 do shock[n] = img("ring", 49, stage) end


	-- ===== v9.1: the scene's own story beat (extra layers, built only for that story) =====
	local story = S.story
	local X = {} -- story elements
	if story == "rebirth" then -- Phoenix: the flame burns down to grey ash, then the ash re-ignites
		X.ash = {} for n = 1, 12 do X.ash[n] = img(S.key .. "_D", 26, mid) end
	elseif story == "teleport" then -- Judas: vanishes in violet smoke and reappears behind, twice
		X.puff = {} for n = 1, 10 do X.puff[n] = img(S.key .. "_B", 28, mid) end
		X.blink = img("glow", 28, mid)
	elseif story == "keys" then -- Keyboard Warrior: keys light up in waves under the hero, every press thumps the camera
		X.keys = {} for n = 1, 10 do X.keys[n] = img(S.key .. "_B", 15, far) end
	elseif story == "heartbeat" then -- Berserker: a heartbeat that speeds up, each beat flashes the edges red
		X.edge = frame({ Name = "Pulse", Size = UDim2.fromScale(1, 1), BackgroundColor3 = theme, BackgroundTransparency = 1, ZIndex = 44 })
		local eg = Instance.new("UIGradient")
		eg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.25, 1), NumberSequenceKeypoint.new(0.75, 1), NumberSequenceKeypoint.new(1, 0) })
		eg.Parent = X.edge
		X.edge2 = X.edge:Clone() X.edge2:FindFirstChildOfClass("UIGradient").Rotation = 90 X.edge2.Parent = stage
		X.rocks = {} for n = 1, 6 do X.rocks[n] = img(S.key .. "_C", 26, mid) end
	elseif story == "tunnel" then -- Infinity: rings rush out of the centre, a tunnel with no end
		X.rings = {} for n = 1, 10 do X.rings[n] = img(n % 2 == 0 and "ring" or (S.key .. "_C"), 19, stage) end
	elseif story == "gather" then -- Necromancer: the lights drift in from every side and gather into the hero
		X.souls = {} for n = 1, 16 do X.souls[n] = img(S.key .. "_A", 28, mid) end
	elseif story == "eye" then -- Seraph: an abstract ring of light opens like an eye, and the camera dives into it
		X.line = frame({ Name = "EyeLine", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), BackgroundColor3 = white, BackgroundTransparency = 1, ZIndex = 33 }, stage)
		local lg = Instance.new("UIGradient")
		lg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }) lg.Parent = X.line
		X.glow = img("glow", 33, stage)
		X.ringO = img("ring", 34, stage)
		X.ringI = img(S.key .. "_B", 34, stage) -- the halo ring from the sheet = the "iris"
		X.core = img("glow", 35, stage)
		X.rays = img("rays", 32, stage)
		X.motes = {} for n = 1, 12 do X.motes[n] = img("glint", 36, stage) end
	end
	X.heroRing = img("ring", 26, mid) -- every scene: a ring of light bursts out behind the hero when it appears

	-- preload this scene's images (a short wait; the scene opens on black)
	pcall(function()
		local list = {}
		for _, e in ipairs(els) do table.insert(list, e) end
		local done = false
		task.spawn(function() pcall(function() ContentProvider:PreloadAsync(list) end) done = true end)
		local t0 = os.clock()
		while not done and os.clock() - t0 < 0.8 do task.wait(0.05) end
	end)
	if st.done then return end

	local t0 = os.clock()
	local ended = false
	local trk = st.bank and st.bank.s and st.bank.s.track
	local trackOn = false
	local function startTrack()
		if trackOn or not trk then return end
		trackOn = true
		pcall(function() trk.TimePosition = S.trackFrom or 0 trk:Play() end)
	end
	if (S.trackAt or 0) <= 0 then startTrack() end
	local fired = {}
	st.skip = function()
		if ended or st.done then return end
		t0 = os.clock() - T - 0.02
		trackOn = true -- a skipped scene never starts its track late
		if trk then pcall(function() trk:Stop() end) end
	end
	local function hit(key, vol, pitch)
		local src = st.bank and st.bank.s and st.bank.s[key]
		if not src then return end
		pcall(function()
			local s = src:Clone() s.Looped = false
			if vol then s.Volume = vol end
			if pitch then s.PlaybackSpeed = pitch end
			s.Parent = src.Parent s:Play()
			task.delay(6, function() pcall(function() s:Destroy() end) end)
		end)
	end
	local reduced = false
	pcall(function() reduced = game:GetService("Players").LocalPlayer:GetAttribute("ReducedMotion") == true end)


	-- ===== v9.1: the story beats per frame (runs after the shared frame, so it may override it) =====
	local function storyAt(t, aspect)
		local hp = lin(t, P.hero, P.hero + 0.7) -- every scene: a ring of light bursts out behind the hero as it appears
		place(X.heroRing, vp.Position.X.Scale, 0.5, 0.3 + 1.2 * out3(hp), 0, (hp > 0 and hp < 1) and (0.15 + 0.85 * hp) or 1, theme:Lerp(white, 0.3))
		if story == "rebirth" then
			local a0, a1, ig = P.act + 0.1, P.act + 0.85, P.act + 1.0
			local g = smooth(lin(t, a0, a1)) * (1 - out3(lin(t, ig, ig + 0.3))) -- 0 = flame, 1 = grey ash
			emb.ImageColor3 = white:Lerp(Color3.fromRGB(95, 88, 84), g)
			emb.Size = UDim2.fromScale(emb.Size.X.Scale * (1 - 0.45 * g), emb.Size.Y.Scale * (1 - 0.45 * g))
			embGlow.ImageTransparency = 1 - (1 - embGlow.ImageTransparency) * (1 - g)
			for _, s in ipairs(swarm) do s.ImageTransparency = 1 - (1 - s.ImageTransparency) * (1 - g) end
			for _, e in ipairs({ rays, rays2, halo }) do e.ImageTransparency = 1 - (1 - e.ImageTransparency) * (1 - 0.75 * g) end -- the fire goes out ...
			for _, b in ipairs(backC) do b.ImageColor3 = white:Lerp(Color3.fromRGB(110, 100, 96), g) end
			for n, a in ipairs(X.ash) do
				local u = lin(t, a0 + n * 0.03, ig) -- falls as ash ...
				local v = out3(lin(t, ig, ig + 0.9)) -- ... then is blown out as embers
				local ang = hash(n * 2.3) * math.pi * 2
				local x = 0.5 + (hash(n * 4.1) - 0.5) * 0.22 + math.cos(ang) * v * 0.45 / aspect * 1.6
				local y = 0.5 + u * (0.12 + 0.1 * hash(n)) + math.sin(ang) * v * 0.35
				local on = (u > 0 and 1 or 0) * (1 - lin(t, ig + 0.5, ig + 1.0))
				place(a, x, y, 0.09 + 0.06 * hash(n * 7.7), t * 40 * (hash(n) - 0.5), 1 - on * 0.9, Color3.fromRGB(120, 112, 108):Lerp(hot, v))
			end
			local fl = pulse(t, ig, 0.25) -- the re-ignition flash
			if fl > 0 then flash.BackgroundColor3 = theme flash.BackgroundTransparency = 1 - 0.55 * fl end
		elseif story == "teleport" then
			local T1, T2 = P.hero + 0.95, P.hero + 1.9
			local function blinkW(at) return t >= at - 0.12 and t < at + 0.14 end
			local x = 0.36
			if t >= T1 then x = 0.64 end
			if t >= T2 then x = 0.5 end
			vp.Position = UDim2.fromScale(x, 0.53)
			if blinkW(T1) or blinkW(T2) then vp.ImageTransparency = 1 end
			-- the camera comes round from the other side after each jump ("behind you")
			local sideS = (t >= T1 and t < T2) and -1 or 1
			local dol = smooth(lin(t, P.hero, P.build))
			local close = (t >= T2) and (1 - 0.18 * out3(lin(t, T2, T2 + 0.4))) or 1
			local dist = (heroH * 0.5) / math.tan(math.rad(17)) * (1.9 - 0.55 * dol) * close
			local side = Vector3.new(heroFace.Z, 0, -heroFace.X) * sideS
			local eye = heroC + heroFace * dist + side * (dist * 0.45 * (1 - dol * 0.6)) + Vector3.new(0, heroH * (-0.25 + 0.35 * dol), 0)
			vcam.CFrame = CFrame.lookAt(eye, heroC + Vector3.new(0, heroH * 0.08, 0))
			rimGlow.Position = UDim2.fromScale(x, 0.5)
			for n, p in ipairs(X.puff) do -- violet smoke where he leaves and where he lands
				local at = (n <= 5) and T1 or T2
				local px = (n <= 5) and ((n % 2 == 0) and 0.36 or 0.64) or ((n % 2 == 0) and 0.64 or 0.5)
				local u = lin(t, at - 0.12, at + 0.45)
				local ang = n * 1.3 + hash(n) * 2
				place(p, px + math.cos(ang) * 0.12 * out3(u) / aspect * 1.6, 0.5 + math.sin(ang) * 0.1 * out3(u), 0.2 + 0.22 * out3(u), ang * 50 + t * 40,
					(u > 0 and u < 1) and (0.1 + 0.9 * u) or 1)
			end
			local b1, b2 = pulse(t, T1 - 0.05, 0.3), pulse(t, T2 - 0.05, 0.3)
			place(X.blink, (b2 > 0) and 0.5 or 0.64, 0.5, 0.5 * math.max(b1, b2), 0, 1 - 0.8 * math.max(b1, b2), hot)
			local sh = 0.02 * (b1 + b2)
			camS.Scale = camS.Scale * (1 + sh)
		elseif story == "keys" then
			local on = smooth(lin(t, P.act, P.act + 0.5)) * (1 - smooth(lin(t, P.build, P.quiet)))
			local nk = #X.keys
			local press = 0
			for n, kk in ipairs(X.keys) do
				local wave = (t * 3.2 - n * 0.35) % 2.4 -- a wave of key presses runs left to right
				local lit = (wave < 0.3) and (1 - wave / 0.3) or 0
				local x = 0.06 + (n - 1) / (nk - 1) * 0.88
				local sq = 1 - 0.12 * lit
				place(kk, x, 0.9 + 0.012 * lit, 0.1 * sq, 0, 1 - on * (0.45 + 0.5 * lit), white:Lerp(theme, 0.4 + 0.6 * lit))
				if n == 1 then press = lit end
			end
			camS.Scale = camS.Scale * (1 + 0.012 * press * on)
		elseif story == "heartbeat" then
			local beats = S.beats or {}
			local b = 0
			for _, at in ipairs(beats) do b = math.max(b, pulse(t, at * k, 0.28)) end
			X.edge.BackgroundTransparency = 1 - 0.6 * b
			X.edge2.BackgroundTransparency = 1 - 0.45 * b
			camS.Scale = camS.Scale * (1 + 0.035 * b)
			for n, r in ipairs(X.rocks) do -- the ground cracks open under the hero
				local u = lin(t, P.hero + 0.2 + n * 0.05, P.hero + 0.8 + n * 0.05)
				local ang = (n / #X.rocks) * math.pi * 2
				local d = 0.05 + 0.25 * out3(u)
				local fade2 = 1 - smooth(lin(t, P.build, P.build + 0.6))
				place(r, 0.5 + math.cos(ang) * d / aspect * 1.6, 0.62 + math.sin(ang) * d * 0.35, 0.18 + 0.12 * out3(u), math.deg(ang), 1 - (u > 0 and 0.85 or 0) * fade2, theme:Lerp(hot, 0.4))
			end
		elseif story == "tunnel" then
			local on = smooth(lin(t, P.build - 0.8, P.build - 0.3)) * (1 - lin(t, P.quiet - 0.1, P.quiet + 0.05))
			local s0 = P.build - 0.8
			for n, r in ipairs(X.rings) do
				local ph = ((t - s0) * (0.7 + 0.6 * lin(t, s0, P.quiet)) + n / #X.rings) % 1
				local h = 0.04 + 2.6 * ph * ph
				place(r, 0.5, 0.46, h, n * 30 + t * (n % 2 == 0 and 25 or -25), 1 - on * math.sin(ph * math.pi) * 0.85, (n % 3 == 0) and hot or theme)
			end
		elseif story == "gather" then
			for n, s in ipairs(X.souls) do
				local st0 = P.hero + 0.2 + hash(n * 3.1) * 1.2
				local u = lin(t, st0, st0 + 1.1)
				local ang = hash(n * 5.9) * math.pi * 2 + u * 2.2
				local d = 0.75 * (1 - in3(u)) + 0.02
				local a = (u > 0 and u < 1) and math.sin(math.min(u * 1.6, 1) * math.pi * 0.5) or 0
				place(s, 0.5 + math.cos(ang) * d / aspect * 1.6, 0.5 + math.sin(ang) * d * 0.7, 0.13 * (1 - 0.5 * u), math.deg(ang), 1 - a * 0.9)
			end
			local soak = smooth(lin(t, P.hero + 0.6, P.build - 0.2)) * (1 - smooth(lin(t, P.build, P.build + 0.6)))
			rimGlow.ImageTransparency = math.min(rimGlow.ImageTransparency, 1 - 0.6 * soak)
		elseif story == "eye" then
			local E0 = P.build - 0.35
			local op = out3(lin(t, E0 + 0.25, E0 + 0.95)) -- the ring opens like an eye (an ellipse that grows round)
			local dv = in3(lin(t, E0 + 1.0, P.hit)) -- then the camera dives into it
			local on = (t >= E0) and 1 or 0
			local sc = 1 + 7 * dv
			local fadeOut = 1 - lin(t, P.hit - 0.15, P.hit)
			local ln = win(t, E0, E0 + 0.8, 0.15, 0.4) -- first a thin line of light
			X.line.Size = UDim2.fromScale(0.15 + 1.0 * out3(lin(t, E0, E0 + 0.3)), 0.008)
			X.line.BackgroundTransparency = 1 - ln * 0.9
			local d = 0.5 * sc
			X.ringO.Position = UDim2.fromScale(0.5, 0.46) X.ringO.Size = UDim2.fromScale(d, d * (0.05 + 0.95 * op))
			X.ringO.ImageTransparency = 1 - on * 0.95 * fadeOut X.ringO.ImageColor3 = hot X.ringO.Rotation = 0
			local ar2 = X.ringI:GetAttribute("ar") or 1
			X.ringI.Position = UDim2.fromScale(0.5, 0.46) X.ringI.Size = UDim2.fromScale(d * 0.62 * ar2, d * 0.62 * op)
			X.ringI.ImageTransparency = 1 - on * op * 0.95 * fadeOut X.ringI.Rotation = t * 25 X.ringI.ImageColor3 = theme:Lerp(white, 0.3)
			place(X.core, 0.5, 0.46, d * 0.45 * op * (1 + 0.1 * math.sin(t * 9)), 0, 1 - on * op * fadeOut, white)
			place(X.glow, 0.5, 0.46, d * 1.4, 0, 1 - on * 0.7 * fadeOut, theme)
			place(X.rays, 0.5, 0.46, 1.6 + 2 * dv, t * (10 + 120 * dv), 1 - on * op * 0.55 * fadeOut, hot)
			for n, m in ipairs(X.motes) do
				local ang = n / #X.motes * math.pi * 2 + t * (0.8 + 2.5 * dv)
				local rr = (0.36 + 0.04 * math.sin(t * 3 + n)) * sc
				place(m, 0.5 + math.cos(ang) * rr / aspect, 0.46 + math.sin(ang) * rr * 0.5 * (0.2 + 0.8 * op), 0.035, 0, 1 - on * op * 0.9 * fadeOut, (n % 2 == 0) and theme or white)
			end
			if t >= E0 then
				emb.ImageTransparency = 1 embGlow.ImageTransparency = 1 -- the eye replaces the emblem's return
				fade.BackgroundTransparency = 1 -- no black quiet beat: the dive goes straight into the light
				if t < P.hit then flash.BackgroundColor3 = white flash.BackgroundTransparency = 1 - 0.85 * in3(lin(t, P.quiet - 0.2, P.hit)) end
			end
		end
	end

	local function frameAt(t)
		local aspect = 16 / 9
		pcall(function() local sz = root.AbsoluteSize if sz.Y > 0 then aspect = sz.X / sz.Y end end)
		local cx = 0.5
		-- ---- camera: slow push-in, a whip pan into the hero beat, a pull to the centre in the build, shake on hits ----
		local push = 1 + 0.10 * smooth(lin(t, P.open, P.hero))
		local whip = out3(lin(t, P.hero - 0.05, P.hero + 0.35))
		local panX = (lin(t, P.hero - 0.25, P.hero) * 0.9) * (1 - whip) -- flies left ...
		if t >= P.hero then panX = -0.9 * (1 - whip) end -- ... and lands back on the hero from the right
		local pull = 1 + 0.35 * in3(lin(t, P.build, P.quiet))
		local sh = 0
		for _, h in ipairs(S.shakes or {}) do sh += pulse(t, h * k, 0.5) end
		sh += 0.6 * pulse(t, P.hit, 0.7)
		if reduced then sh *= 0.3 end
		local sx = (math.noise(t * 23, 1.3) * 0.012 + math.noise(t * 31, 4.1) * 0.006) * sh
		local sy = (math.noise(t * 27, 7.9) * 0.012) * sh
		camS.Scale = push * pull * (1 + 0.04 * sh)
		cam.Position = UDim2.fromScale(0.5 + panX + sx, 0.5 + sy)
		cam.Rotation = (S.roll or 0) * math.sin(t * 0.7) + sh * math.noise(t * 19, 3.3) * 2
		far.Position = UDim2.fromScale(0.5 - panX * 0.5, 0.5) -- parallax: the far layer moves half as much
		near.Position = UDim2.fromScale(0.5 + panX * 0.4, 0.5)
		-- ---- sky + rays ----
		local open = smooth(lin(t, 0.0, 0.9))
		local dark = in3(lin(t, P.build + 0.2, P.quiet)) -- everything dims into the quiet beat
		sky.BackgroundTransparency = 1 - open * (1 - dark)
		local rayT = 1 - (0.35 + 0.2 * smooth(lin(t, P.act, P.hero))) * open * (1 - dark)
		place(rays, cx, 0.47, 1.9, t * (6 + 40 * in3(lin(t, P.build, P.quiet))), rayT, theme)
		place(rays2, cx, 0.47, 1.5, -t * 4, rayT + 0.25 * (1 - rayT), hot)
		-- ---- backdrop shapes ----
		for n, b in ipairs(backC) do
			local ph = n / 3
			local bx = 0.5 + (n - 2) * 0.42 + math.sin(t * 0.25 + n) * 0.02
			local by = 0.72 + (n % 2) * 0.06 - 0.03 * smooth(lin(t, P.act, P.hero))
			local vis = smooth(lin(t, 0.4 + ph * 0.6, 1.6 + ph)) * (1 - dark)
			local heroB = 1 + 0.25 * smooth(lin(t, P.hero, P.build)) -- the backdrop rises up big behind the hero
			place(b, bx, by - 0.1 * (heroB - 1), 0.42 * heroB, 0, 1 - vis * (S.backAlpha or 0.75), (S.backTint or white))
		end
		-- ---- the emblem: opens the scene, acts, then hands over to the hero ----
		local eIn = outBack(lin(t, 0.15, 1.1))
		local eOut = vp.Visible and smooth(lin(t, P.hero - 0.25, P.hero + 0.1)) or 0 -- (no avatar: the emblem holds the hero beat)
		local eBack = smooth(lin(t, P.build, P.quiet)) -- comes back small and bright at the end (the hit grows from it)
		local eh = 0.46 * eIn * (1 + 0.06 * math.sin(t * 2.2))
		local erot = 0
		local ex = 1
		local mo = S.emblem or "pulse"
		if mo == "flip" then -- a coin spinning on its edge (width only)
			ex = math.abs(math.cos(t * (2.2 + 6 * lin(t, P.act, P.act + 1.2)))) * (1 - lin(t, P.act + 1.4, P.act + 1.8)) + lin(t, P.act + 1.4, P.act + 1.8)
		elseif mo == "spin" then erot = t * 14
		elseif mo == "rage" then erot = math.noise(t * 9, 2) * 6 eh *= 1 + 0.08 * math.abs(math.sin(t * 7))
		elseif mo == "type" then eh *= 1 - 0.07 * (math.floor(t * 6) % 2)
		elseif mo == "float" then erot = math.sin(t * 1.1) * 6
		end
		eh *= 1 + 0.25 * outBack(lin(t, P.act + 1.0, P.act + 1.4)) * (1 - smooth(lin(t, P.act + 1.4, P.hero)))
		local eAlpha = smooth(lin(t, 0.1, 0.7)) * (1 - eOut)
		if t >= P.build then eAlpha = eBack * (1 - lin(t, P.hit, P.hit + 0.1)) eh = 0.18 + 0.12 * eBack end
		local ar = emb:GetAttribute("ar") or 1
		emb.Position = UDim2.fromScale(cx, 0.46) emb.Size = UDim2.fromScale(eh * ar * ex, eh) emb.Rotation = erot emb.ImageTransparency = 1 - eAlpha
		place(embGlow, cx, 0.46, eh * 1.9, 0, 1 - eAlpha * 0.7, theme)
		place(halo, cx, 0.47, 0.95 + 0.05 * math.sin(t * 1.7), 0, 1 - open * 0.45 * (1 - dark), deep:Lerp(theme, 0.6))
		local rp = lin(t, P.act + 1.0, P.act + 1.9)
		place(ringA, cx, 0.46, 0.3 + 1.1 * out3(rp), t * 20, 1 - (1 - rp) * (rp > 0 and 0.9 or 0), hot)
		-- ---- the swarm (the blessing's motif in motion) ----
		local mode = SW.mode or "rise"
		local sOn = smooth(lin(t, P.act - 0.3, P.act + 0.4)) * (1 - smooth(lin(t, P.build + 0.3, P.quiet)))
		for n, s in ipairs(swarm) do
			local hsh = hash(n * 3.7)
			local x, y, h, r, a = 0.5, 0.5, (SW.size or 0.12) * (0.65 + 0.7 * hash(n * 1.9)), 0, sOn
			local w = (SW.speed or 1)
			if mode == "rise" then
				local ph = (t * 0.22 * w + hsh) % 1
				x = 0.5 + (hash(n * 5.1) - 0.5) * 1.5 + math.sin(t * 1.3 + n) * 0.03
				y = 1.1 - ph * 1.3
				r = math.sin(t * 2 + n) * 12
				a *= math.sin(ph * math.pi)
			elseif mode == "fall" then
				local ph = (t * 0.15 * w + hsh) % 1
				x = 0.5 + (hash(n * 5.1) - 0.5) * 1.6 + math.sin(t * 0.9 + n * 2) * 0.05
				y = -0.1 + ph * 1.25
				r = math.sin(t * 1.4 + n) * 40
				a *= math.sin(ph * math.pi)
			elseif mode == "orbit" then
				local ang = t * 1.4 * w + n / #swarm * math.pi * 2
				local rr = 0.30 + 0.06 * math.sin(t + n) - 0.12 * in3(lin(t, P.build, P.quiet))
				x = 0.5 + math.cos(ang) * rr / aspect * 1.6
				y = 0.46 + math.sin(ang) * rr * 0.55
				r = math.deg(ang)
			elseif mode == "fly" then -- fly in from the edges, toward the centre, again and again
				local ph = (t * 0.35 * w + hsh) % 1
				local ang = hash(n * 7.3) * math.pi * 2
				local d = 1.0 - ph * 0.85
				x = 0.5 + math.cos(ang) * d * 0.6
				y = 0.46 + math.sin(ang) * d * 0.45
				r = (hash(n) - 0.5) * 90 + t * 60 * (hsh - 0.5)
				a *= math.sin(ph * math.pi)
				h *= 0.6 + 0.6 * ph
			end
			place(s, x, y, h, r, 1 - a * 0.95)
		end
		-- ---- the B sprites burst out of the emblem on its "act" beat ----
		for n, b in ipairs(partsB) do
			local bp = lin(t, P.act + 1.0 + n * 0.06, P.act + 2.6)
			local ang = n / #partsB * math.pi * 2 + 0.6
			local d = 0.08 + 0.42 * out3(bp)
			place(b, 0.5 + math.cos(ang) * d / aspect * 1.6, 0.46 + math.sin(ang) * d * 0.7, (S.bSize or 0.16), ang * 40 + t * 30,
				1 - (bp > 0 and (1 - smooth(lin(bp, 0.6, 1))) or 0))
		end
		-- ---- near dust + glints (always drifting, a little faster than everything else) ----
		for n, d in ipairs(dust) do
			local ph = (t * 0.09 + hash(n * 2.1)) % 1
			place(d, (hash(n * 4.4) + ph * 0.3) % 1.2 - 0.1, 0.15 + hash(n * 6.6) * 0.8 - ph * 0.15, 0.16, 0, 1 - 0.55 * math.sin(ph * math.pi) * open * (1 - dark))
		end
		for n, g in ipairs(glints) do
			local ph = (t * 0.6 + hash(n * 8.8) * 3) % 1.7
			local tw = math.sin(math.clamp(ph / 1.7, 0, 1) * math.pi)
			place(g, hash(n * 1.1), 0.1 + hash(n * 3.3) * 0.8, 0.02 + 0.04 * tw, 0, 1 - tw * 0.85 * open * (1 - dark), (n % 3 == 0) and theme or white)
		end
		-- ---- the whip pan: speed lines across the screen ----
		local sp = win(t, P.hero - 0.3, P.hero + 0.45, 0.1, 0.25)
		for n, f in ipairs(streaks) do
			local ph = (t * 3.2 + hash(n * 2.7)) % 1
			f.Position = UDim2.fromScale(1.3 - ph * 1.6, 0.08 + hash(n * 5.3) * 0.84)
			f.Size = UDim2.new(0.35 + 0.4 * hash(n * 9.1), 0, 0, 2 + math.floor(hash(n * 3.1) * 4))
			f.BackgroundColor3 = (n % 3 == 0) and hot or white
			f.BackgroundTransparency = 1 - sp * (0.35 + 0.4 * hash(n * 4.2))
		end
		-- ---- the hero (real avatar): silhouette with a rim light, the camera dollies in and lifts ----
		local hOn = smooth(lin(t, P.hero, P.hero + 0.5)) * (1 - smooth(lin(t, P.build, P.build + 0.6)))
		local lit = smooth(lin(t, P.hero + 1.2, P.build - 0.2)) -- from a dark silhouette to half-lit (the reveal shows it fully lit)
		vp.ImageTransparency = 1 - hOn
		vp.ImageColor3 = deep:Lerp(Color3.new(0, 0, 0), 0.6):Lerp(white, lit) -- v9.1: ends fully lit
		vp.Ambient = Color3.fromRGB(70, 70, 80):Lerp(Color3.fromRGB(150, 150, 160), lit)
		local dol = smooth(lin(t, P.hero, P.build))
		local dist = (heroH * 0.5) / math.tan(math.rad(17)) * (1.9 - 0.55 * dol)
		local side = Vector3.new(heroFace.Z, 0, -heroFace.X)
		local eye = heroC + heroFace * dist + side * (dist * 0.35 * (1 - dol)) + Vector3.new(0, heroH * (-0.25 + 0.35 * dol), 0)
		vcam.CFrame = CFrame.lookAt(eye, heroC + Vector3.new(0, heroH * 0.08, 0))
		vp.Position = UDim2.fromScale(0.5, 0.53)
		place(rimGlow, 0.5, 0.5, 0.95 + 0.1 * math.sin(t * 3), 0, 1 - hOn * (0.55 + 0.25 * lit), theme)
		-- ---- the line (typed in, centred) ----
		if line then
			local la, lb = P.act - 0.1, P.hero - 0.35
			local n = #S.line
			local typed = math.floor(clamp01((t - la) / math.max(0.5, (lb - la) * 0.55)) * n + 0.5)
			line.Text = string.sub(S.line, 1, typed)
			local lA = win(t, la, lb, 0.1, 0.35)
			line.TextTransparency = 1 - lA
			local s = line:FindFirstChildOfClass("UIStroke") if s then s.Transparency = 1 - lA * 0.7 end
		end
		-- ---- fade from black, the quiet beat, the hit: impact frames + shockwaves + white ----
		fade.BackgroundTransparency = math.max(lin(t, 0, 0.45), 0) * (1 - in3(lin(t, P.quiet - 0.15, P.quiet)) * (1 - lin(t, P.hit - 0.02, P.hit)))
		local f = 1
		if t >= P.hit then
			local u = t - P.hit
			if u < 0.06 then f = 0 flash.BackgroundColor3 = white
			elseif u < 0.12 then f = 0 flash.BackgroundColor3 = theme
			elseif u < 0.18 then f = 0 flash.BackgroundColor3 = Color3.new(0, 0, 0)
			elseif u < 0.24 then f = 0 flash.BackgroundColor3 = white
			else flash.BackgroundColor3 = white f = 0.85 * (1 - lin(u, 0.24, 0.5)) end
		end
		flash.BackgroundTransparency = f
		for n, s in ipairs(shock) do
			local u = lin(t, P.hit + 0.18 + n * 0.07, P.hit + 0.75 + n * 0.07)
			place(s, 0.5, 0.46, 0.2 + 2.4 * out3(u), 0, (u > 0 and u < 1) and (0.1 + 0.9 * u) or 1, n == 2 and white or hot)
		end
		if story or X.heroRing then storyAt(t, aspect) end
	end

	-- the score + hits at scene times
	local function cues(t)
		if not trackOn and t >= (S.trackAt or 0) then startTrack() end
		for i, c in ipairs(S.sfx or {}) do
			if not fired[i] and t >= c.at * k then fired[i] = true hit(c.key, c.vol, c.pitch) end
		end
	end
	pcall(frameAt, 0)
	RunService:BindToRenderStep("SOPBlessingCutscene", Enum.RenderPriority.Last.Value, function()
		if st.done or ended then return end
		local t = os.clock() - t0
		if t >= T then
			ended = true
			st.skip = nil
			pcall(function() RunService:UnbindFromRenderStep("SOPBlessingCutscene") end)
			pcall(function() stage:Destroy() end)
			local Neo = require(script.Parent:WaitForChild("Neo", 5))
			Neo.reveal(ctx, blessing, info.rarity or S.rarity, { theme.R, theme.G, theme.B }, function() ctx.close() end)
			return
		end
		pcall(cues, t)
		local ok, err = pcall(frameAt, t)
		if not ok then warn("[Cine2D] " .. tostring(err)) end
	end)
end

return Cine
