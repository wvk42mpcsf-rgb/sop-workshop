-- v389c (assistant, Oct 21 2026, on top of live v388): Infinity's own sounds (hum, pop, whoosh, boom) replace the borrowed placeholders. No gameplay numbers changed.
-- InfinitySingularity (assistant, SOP Test v388fix candidate on top of live v387, Oct 21 2026: in-game look fixes after the first real-client test -
--   textured glowing ribbon trail instead of the flat white triangle, a quick see-through POP flash/ring instead of a solid white ball,
--   bigger/brighter orbs that read without bloom (corona shells, Highlight rims, stronger lights, glow billboards no longer blown to white),
--   a visible impact dome. No gameplay numbers changed.)
-- (was: assistant, SOP Test v389b candidate, Oct 21 2026; v389b: 4 s charge + the owner's "way crazier" orb look + his 9:19 AM spec: pop merge, recoil kick, ribbon trail, impact before knockback): INFINITY's Q blessing "HOLLOW SINGULARITY", client side.
-- Two jobs, no gameplay authority (the server - ServerScriptService.InfinitySingularityServer - decides everything):
-- 1) INPUT for the local player when his blessing is Infinity: HOLD to charge, LET GO to fire at the crosshair.
--      PC: hold Q (or hold the on-screen Q square).  Phones: hold the BLESSING button.  Controller: hold Y.
--      Aim = the shared item aim helper (ItemSystem.AimController.aimPoint): where the mouse points on PC (the centre with shift
--      lock), the middle of the screen on touch / controller (= the camera's look direction). Sent while holding and on release.
-- 2) LOOKS for every Infinity on this screen (drawn locally from the server's attributes/events, so they are smooth for everyone):
--      SingularityCharge (server clock) -> crimson orb at the right hand + azure orb at the left hand, each with a white-hot core,
--      glow and crackling lightning, grow (0-2.5 s); lightning drags them in (2.5-3.9 s), they implode (0.1 s) and POP at 4.0 s into
--      one big pulsing purple singularity at the chest with a neon ring outline, spinning orbit rings, lightning inside, stray arcs
--      to his hands and violet shards flying out; a soft
--      ring under his feet while he hovers; the caster's own screen dims/tints violet a touch. "fire" -> palm flash, the orb flies
--      (twin crimson/azure orbs for a tap, the purple orb once merged) with bright trails; "impact" -> flash, shock sphere, ground
--      shockwave ring + standing ring, shard/lightning burst; "interrupt" -> the orbs shatter into shards. Sounds (v389c: Infinity's own,
--      made for it): charging hum + crackle (rises with the charge), merge chord at 2.5 s, POP at 4.0 s, whoosh on release, boom on impact.
--      Everything is parented under the local camera and cleaned up on death / round end / morph / leaving.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local Config = require(RS:WaitForChild("InfinitySingularityConfig", 10))
local remote = RS:WaitForChild("InfinitySingularity", 15)
local fxRemote = RS:WaitForChild("InfinitySingularityFX", 15)
local abilityRemote = RS:WaitForChild("UseKitAbility", 15)
local AimController = nil
pcall(function() AimController = require(RS:WaitForChild("ItemSystem", 10):WaitForChild("AimController", 10)) end)
local SOPAudio = nil
pcall(function() SOPAudio = require(RS:WaitForChild("SOPAudio", 5)) end)

local KIT = Config.KIT
local CRIMSON = Color3.fromRGB(255, 30, 55)
local AZURE = Color3.fromRGB(40, 130, 255)
local PURPLE = Color3.fromRGB(165, 60, 255)
local LIGHT = Color3.fromRGB(225, 200, 255)
-- v389c: Infinity's own sounds (assistant-made for this blessing, uploaded as Audio, Approved): charge hum + crackle (seamless loop),
-- the merge POP, the fire whoosh, the impact boom. The chord at 2.5 s and the interrupt shatter keep the game's existing ids.
local SND = { hum = 118305543508361, pop = 117128159017374, whoosh = 139513537951840, boom = 78001878819830,
	chord = 9116422213, chord2 = 9116418035, warp = 9125648137, shatter = 9119072674 }

local function serverNow() return workspace:GetServerTimeNow() end
local function fxRoot()
	local cam = workspace.CurrentCamera
	local f = cam and cam:FindFirstChild("SOPSingularityFX")
	if not f and cam then f = Instance.new("Folder") f.Name = "SOPSingularityFX" f.Parent = cam end
	return f
end
local function ball(color, size, trans)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Size = Vector3.new(size, size, size)
	p.Transparency = trans or 0
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Parent = fxRoot()
	return p
end
local function glowLight(part, color, range)
	local l = Instance.new("PointLight")
	l.Color = color l.Range = range or 8 l.Brightness = 4 l.Parent = part -- v388fix: 2 -> 4 so the orbs light his arms/pillar
	return l
end
local function sparks(part, color, rate)
	local a = Instance.new("Attachment") a.Parent = part
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new(LIGHT, color)
	pe.LightEmission = 1
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	pe.Lifetime = NumberRange.new(0.15, 0.35)
	pe.Speed = NumberRange.new(4, 9)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Rate = rate or 30
	pe.Parent = a
	return pe
end
local function sound(id, parent, vol, pitch, looped)
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. tostring(id)
	s.Volume = vol or 0.5
	s.PlaybackSpeed = pitch or 1
	s.Looped = looped == true
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 12
	s.RollOffMaxDistance = 90
	if SOPAudio and SOPAudio.dress then pcall(SOPAudio.dress, s, "Singularity") end
	s.Parent = parent
	s:Play()
	if not s.Looped then Debris:AddItem(s, 4) end
	return s
end
local function anchorAt(pos)
	local p = Instance.new("Part")
	p.Transparency = 1 p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.CFrame = CFrame.new(pos) p.Parent = fxRoot()
	return p
end

-- ===================== LOOKS (v389b, Oct 21 2026: the owner's "way crazier" pass, matched to his reference picture) =====================
-- Textures are assistant-made PNGs uploaded to SOP Test as Images (all Approved): a lightning strip for the arc beams, a small bolt and a
-- 4-point spark for the crackles, a crystal shard, a neon ring and a soft glow. Particle rates stay modest; everything lives under
-- the camera folder and is destroyed when the charge / shot / burst ends.
local TEX = {
	lightning = "rbxassetid://128671335973557",
	spark = "rbxassetid://94157226543055",
	bolt = "rbxassetid://123875108762930",
	shard = "rbxassetid://119346421967119",
	ring = "rbxassetid://120494176607782",
	glow = "rbxassetid://89763284660770",
	ribbon = "rbxassetid://133839072790016", -- v388fix: soft-edged cosmic ribbon for the shot trails (assistant-made PNG, uploaded as an Image)
}
local WHITE = Color3.new(1, 1, 1)
local CRIMSON_L = Color3.fromRGB(255, 70, 95)
local AZURE_L = Color3.fromRGB(90, 170, 255)
local function NS(a, b) return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b) }) end
local function billboard(part, image, studs, color, trans, brightness)
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.new(studs, 0, studs, 0)
	g.LightInfluence = 0
	g.Brightness = brightness or 2
	g.AlwaysOnTop = false
	local im = Instance.new("ImageLabel")
	im.BackgroundTransparency = 1
	im.Size = UDim2.fromScale(1, 1)
	im.Image = image
	im.ImageColor3 = color
	im.ImageTransparency = trans or 0
	im.Parent = g
	g.Parent = part
	return g, im
end
-- kinds: "bolt" (flickering lightning crackles), "spark", "shard" (crystal shards flying outward)
local function emitter(part, kind, color, rate, size)
	local a = Instance.new("Attachment") a.Parent = part
	local pe = Instance.new("ParticleEmitter")
	pe.LightEmission = 1
	pe.LightInfluence = 0
	pe.Brightness = 3
	pe.Rate = rate or 0
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Rotation = NumberRange.new(0, 360)
	size = size or 1
	if kind == "bolt" then
		pe.Texture = TEX.bolt
		pe.Color = ColorSequence.new(WHITE, color)
		pe.Size = NS(1.3 * size, 0.9 * size)
		pe.Transparency = NS(0, 0.4)
		pe.Lifetime = NumberRange.new(0.05, 0.12)
		pe.Speed = NumberRange.new(0, 0)
		pe.LockedToPart = true
		pe.ZOffset = 0.5
	elseif kind == "spark" then
		pe.Texture = TEX.spark
		pe.Color = ColorSequence.new(WHITE, color)
		pe.Size = NS(0.35 * size, 0)
		pe.Transparency = NS(0, 1)
		pe.Lifetime = NumberRange.new(0.15, 0.35)
		pe.Speed = NumberRange.new(5, 11)
	else -- shard
		pe.Texture = TEX.shard
		pe.Color = ColorSequence.new(color, LIGHT)
		pe.Size = NS(0.3 * size, 0)
		pe.Transparency = NS(0, 0.6)
		pe.Lifetime = NumberRange.new(0.35, 0.6)
		pe.Speed = NumberRange.new(9, 16)
		pe.Orientation = Enum.ParticleOrientation.VelocityParallel
	end
	pe.Parent = a
	return pe, a
end
local function lightningBeam(a0, a1, color, width)
	local b = Instance.new("Beam")
	b.Attachment0, b.Attachment1 = a0, a1
	b.Texture = TEX.lightning
	b.TextureMode = Enum.TextureMode.Stretch
	b.TextureLength = 1
	b.TextureSpeed = 0
	b.Color = ColorSequence.new(color)
	b.LightEmission = 1
	b.LightInfluence = 0
	b.Brightness = 4
	b.FaceCamera = true
	b.Segments = 12
	b.Width0, b.Width1 = width, width * 0.6
	b.Transparency = NumberSequence.new(0)
	b.Enabled = false
	b.Parent = a0.Parent
	return b
end
local function flatRing(color, studs, trans)
	local p = Instance.new("Part")
	p.Size = Vector3.new(studs, 0.05, studs)
	p.Transparency = 1
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	for _, face in ipairs({ Enum.NormalId.Top, Enum.NormalId.Bottom }) do
		local sg = Instance.new("SurfaceGui")
		sg.Face = face
		sg.LightInfluence = 0
		sg.Brightness = 3
		sg.CanvasSize = Vector2.new(256, 256)
		local im = Instance.new("ImageLabel")
		im.BackgroundTransparency = 1
		im.Size = UDim2.fromScale(1, 1)
		im.Image = TEX.ring
		im.ImageColor3 = color
		im.ImageTransparency = trans or 0
		im.Parent = sg
		sg.Parent = p
	end
	p.Parent = fxRoot()
	return p
end
local function setRingTrans(p, t)
	for _, sg in ipairs(p:GetChildren()) do
		local im = sg:FindFirstChildOfClass("ImageLabel")
		if im then im.ImageTransparency = t end
	end
end
-- an orb = neon shell + white-hot core + glow halo + crackling lightning + sparks
-- v388fix (real-client test): the orbs read small and flat without bloom, and the glow halo at Brightness 3 clipped to near-white.
-- Now: a see-through corona shell around the neon shell (depth + size), a Highlight rim in the light colour (a crisp bright edge that
-- reads on any graphics level), the halo at Brightness 1.4 so it stays saturated crimson / azure / purple, and stronger lights.
local GLOW_K, CORONA_K = 3.2, 1.45
local function makeOrb(color, light, size)
	local o = {}
	o.shell = ball(color, size, 0.15)
	o.core = ball(WHITE, size * 0.45, 0)
	o.corona = ball(color, size * CORONA_K, 0.62)
	o.corona.Material = Enum.Material.Neon
	o.hl = Instance.new("Highlight")
	o.hl.Adornee = o.shell
	o.hl.DepthMode = Enum.HighlightDepthMode.Occluded
	o.hl.FillColor = color
	o.hl.FillTransparency = 0.35
	o.hl.OutlineColor = light
	o.hl.OutlineTransparency = 0
	o.hl.Parent = o.shell
	o.glow, o.glowIm = billboard(o.shell, TEX.glow, size * GLOW_K, color, 0.1, 1.4)
	o.light = glowLight(o.shell, color, 12)
	o.bolts = emitter(o.shell, "bolt", light, 14, size)
	o.sparks = emitter(o.shell, "spark", light, 12, 1)
	o.att = Instance.new("Attachment") o.att.Parent = o.shell
	return o
end
local function placeOrb(o, pos, size, vis)
	o.shell.Position = pos
	o.core.Position = pos
	o.corona.Position = pos
	o.shell.Size = Vector3.new(size, size, size)
	o.core.Size = Vector3.new(size * 0.45, size * 0.45, size * 0.45)
	o.corona.Size = Vector3.new(size * CORONA_K, size * CORONA_K, size * CORONA_K)
	o.glow.Size = UDim2.new(size * GLOW_K, 0, size * GLOW_K, 0)
	local t = vis and 0.15 or 1
	o.shell.Transparency = t
	o.core.Transparency = vis and 0 or 1
	o.corona.Transparency = vis and 0.62 or 1
	o.hl.Enabled = vis
	o.glow.Enabled = vis
	o.bolts.Enabled = vis
	o.sparks.Enabled = vis
end
local function burst(pos, color, nShards, nBolts, size)
	local p = anchorAt(pos)
	local sh = emitter(p, "shard", color, 0, size or 1.4)
	sh.Speed = NumberRange.new(14, 26)
	local bo = emitter(p, "bolt", color, 0, (size or 1.4) * 1.6)
	bo.LockedToPart = false
	bo.Lifetime = NumberRange.new(0.08, 0.18)
	local sp = emitter(p, "spark", color, 0, 1.5)
	sh:Emit(nShards) bo:Emit(nBolts) sp:Emit(nBolts * 2)
	Debris:AddItem(p, 1)
end

-- ===================== LOOKS: charging orbs on any Infinity =====================
local charging = {} -- [character] = { t0, red, blue, purple, arcs, rings, hum, ... }
local function stopCharge(char, shatter)
	local c = charging[char]
	if not c then return end
	charging[char] = nil
	if shatter then
		if c.red and c.red.shell.Transparency < 0.95 then burst(c.red.shell.Position, CRIMSON_L, 14, 5, 1.1) end
		if c.blue and c.blue.shell.Transparency < 0.95 then burst(c.blue.shell.Position, AZURE_L, 14, 5, 1.1) end
		if c.purple and c.purple.shell.Transparency < 0.95 then burst(c.purple.shell.Position, LIGHT, 24, 8, 1.5) end
		if c.anchor then sound(SND.shatter, c.anchor, 0.55, 1.25) end
	end
	for _, o in ipairs({ c.red, c.blue, c.purple }) do
		if o then o.shell:Destroy() o.core:Destroy() o.corona:Destroy() end
	end
	for _, k in ipairs({ "ring", "orbit1", "orbit2", "hub", "cc" }) do
		local o = c[k]
		if o then o:Destroy() end
	end
	if c.anchor then Debris:AddItem(c.anchor, 1.5) end
	if c.hum then c.hum:Stop() c.hum:Destroy() end
end
local function startCharge(char, t0)
	stopCharge(char, false)
	local c = { t0 = t0, nextFlick = 0 }
	c.red = makeOrb(CRIMSON, CRIMSON_L, 0.5)
	c.blue = makeOrb(AZURE, AZURE_L, 0.5)
	c.purple = makeOrb(PURPLE, LIGHT, 0.2)
	c.purple.bolts.Rate = 0
	placeOrb(c.purple, Vector3.new(), 0.2, false)
	c.ringBB, c.ringIm = billboard(c.purple.shell, TEX.ring, 1, LIGHT, 0, 4) -- the bright neon ring outline
	c.inner = emitter(c.purple.shell, "bolt", WHITE, 0, 0.8) -- lightning inside the purple orb
	c.inner.ZOffset = 1
	c.shards = emitter(c.purple.shell, "shard", PURPLE, 0, 1)
	c.redShards = emitter(c.red.shell, "shard", CRIMSON_L, 0, 0.7)
	c.blueShards = emitter(c.blue.shell, "shard", AZURE_L, 0, 0.7)
	c.orbit1 = flatRing(LIGHT, 1, 0.1)
	c.orbit2 = flatRing(LIGHT, 1, 0.1)
	-- lightning arcs: each hand orb -> the centre (two strands per hand)
	c.hub = anchorAt(Vector3.new())
	local hubAtt = Instance.new("Attachment") hubAtt.Parent = c.hub
	c.arcs = {
		lightningBeam(c.red.att, hubAtt, CRIMSON_L, 0.55), lightningBeam(c.red.att, hubAtt, LIGHT, 0.35),
		lightningBeam(c.blue.att, hubAtt, AZURE_L, 0.55), lightningBeam(c.blue.att, hubAtt, LIGHT, 0.35),
	}
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Material = Enum.Material.Neon
	ring.Color = PURPLE
	ring.Size = Vector3.new(0.08, 3, 3)
	ring.Transparency = 0.55
	ring.Anchored, ring.CanCollide, ring.CanTouch, ring.CanQuery, ring.CastShadow = true, false, false, false, false
	ring.Parent = fxRoot()
	c.ring = ring
	c.anchor = anchorAt(Vector3.new())
	c.hum = sound(SND.hum, c.anchor, 0.4, 0.85, true) -- v389c: own hum loop, starts low and rises with the charge
	-- the caster's own screen dims a touch and tints violet as the charge builds (local only; removed when it ends)
	if char == player.Character then
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "SOPSingularityTint"
		cc.Parent = game:GetService("Lighting")
		c.cc = cc
	end
	charging[char] = c
end
local function limbEnd(char, name)
	local arm = char:FindFirstChild(name)
	if not arm then return nil end
	return (arm.CFrame * CFrame.new(0, -1.35, 0)).Position
end
RunService.RenderStepped:Connect(function()
	local t = serverNow()
	local cam = workspace.CurrentCamera
	for char, c in pairs(charging) do
		local root = char.Parent and char:FindFirstChild("HumanoidRootPart")
		if not root then stopCharge(char, false) continue end
		local held = math.max(0, t - c.t0)
		local u = Config.mergeProgress(held)
		local eu = u * u * (3 - 2 * u)
		local grow = math.clamp(held / Config.SPLIT_TIME, 0, 1)
		local split = held < Config.SPLIT_TIME
		local full = held >= Config.MAX_CHARGE
		local chest = (root.CFrame * CFrame.new(0, -0.25, -1.9)).Position -- between his spread hands, just in front of the chest
		-- hand orbs: spawn + grow 0-2.5 s; 2.5-3.9 s lightning drags them in toward his chest; 3.9-4.0 s they implode into the
		-- centre; at 4.0 s they POP into the full-size purple singularity (v389b, the owner 9:19 AM)
		local pin = math.clamp((held - Config.SPLIT_TIME) / (Config.MAX_CHARGE - Config.IMPLODE_TIME - Config.SPLIT_TIME), 0, 1)
		pin = pin * pin * (3 - 2 * pin)
		local imp = math.clamp((held - (Config.MAX_CHARGE - Config.IMPLODE_TIME)) / Config.IMPLODE_TIME, 0, 1)
		local dPop = held - Config.MAX_CHARGE
		if full then chest += Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 0.08 end -- unstable
		local d = (0.8 + 1.1 * grow) * (1 - 0.2 * pin) * (1 - imp) -- v388fix: max 1.9 studs (was 1.3) so they read big in-game
		local flick = 1 + 0.07 * math.sin(held * 41) + 0.05 * math.sin(held * 67)
		for i, o in ipairs({ c.red, c.blue }) do
			local hand = limbEnd(char, i == 1 and "Right Arm" or "Left Arm") or chest
			local ph = held * 7 + (i == 1 and 0 or math.pi)
			local orbit = (root.CFrame - root.Position) * Vector3.new(math.cos(ph), math.sin(ph), math.sin(ph) * 0.5) * 0.12 * (1 - pin)
			local pos = (hand + orbit):Lerp(chest, 0.5 * pin)
			pos = pos:Lerp(chest, imp * imp)
			if full then pos = hand end -- the orbs are gone; their attachments stay at his hands for the stray arcs
			placeOrb(o, pos, math.max(d, 0.05) * flick, not full and d > 0.05)
			o.bolts.Rate = 10 + 14 * grow
		end
		c.redShards.Rate = split and 4 + 8 * grow or 0
		c.blueShards.Rate = split and 4 + 8 * grow or 0
		-- arcs: flickering hand -> centre from 1.2 s, steady while pulling in, and at max charge stray arcs lash back out to his hands
		c.hub.CFrame = CFrame.new(chest)
		if t >= c.nextFlick then
			c.nextFlick = t + 0.05
			for k, b in ipairs(c.arcs) do
				local on
				if full then on = math.random() < 0.55
				elseif split then on = held > 1.2 and k % 2 == 1 and math.random() < 0.35
				else on = imp < 0.5 end
				b.Enabled = on
				b.CurveSize0 = (math.random() - 0.5) * 2.5
				b.CurveSize1 = (math.random() - 0.5) * 2.5
				b.Width0 = (k % 2 == 1 and 0.55 or 0.35) * (0.7 + math.random() * 0.6)
			end
		end
		if held >= Config.SPLIT_TIME - 0.1 then
			if not c.chorded and held >= Config.SPLIT_TIME then
				c.chorded = true
				sound(SND.chord, c.anchor, 0.3, 0.78)
				sound(SND.chord2, c.anchor, 0.2, 0.9) -- v389c: quieter, under the new hum
			end
			local D
			if not full then
				D = (0.34 + 1.06 * pin) * (1 - 0.45 * imp) * (1 + 0.06 * math.sin(held * 2 * math.pi / 0.3)) -- a small unstable seed
			else
				D = 2.8 * (1 + 0.15 * math.exp(-dPop / 0.05)) * (1 + 0.09 * math.sin(held * 2 * math.pi / 0.25)) -- POP: small overshoot, settles (v388fix: 2 -> 2.8 studs, overshoot 0.35 -> 0.15)
				if not c.popped then
					c.popped = true
					-- the POP: flash, a shockwave ring, a burst of shards + lightning
					-- v388fix: the real-client test showed the old flash (a solid 2.6 -> 6 stud white ball) hiding him for ~0.2 s.
					-- Now a small see-through flash (1.2 -> 3.2 studs, starts 60 % transparent, gone in 0.08 s) and the expanding
					-- neon ring carries the beat: one camera-facing ring + one flat ring, both hollow, so he stays visible.
					local fl = ball(LIGHT, 1.2, 0.6)
					fl.Position = chest
					TweenService:Create(fl, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(3.2, 3.2, 3.2), Transparency = 1 }):Play()
					Debris:AddItem(fl, 0.1)
					local holder = anchorAt(chest)
					local rb, rim = billboard(holder, TEX.ring, 2, LIGHT, 0, 2)
					TweenService:Create(rb, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.new(10, 0, 10, 0) }):Play()
					TweenService:Create(rim, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { ImageTransparency = 1 }):Play()
					Debris:AddItem(holder, 0.25)
					local pr = flatRing(PURPLE, 1.5, 0)
					pr.CFrame = CFrame.new(chest)
					TweenService:Create(pr, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(9, 0.05, 9) }):Play()
					for _, sg in ipairs(pr:GetChildren()) do
						local im = sg:FindFirstChildOfClass("ImageLabel")
						if im then TweenService:Create(im, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { ImageTransparency = 1 }):Play() end
					end
					Debris:AddItem(pr, 0.3)
					burst(chest, LIGHT, 30, 8, 1.3)
					sound(SND.pop, c.anchor, 0.75, 1) -- v389c: own merge POP
				end
			end
			placeOrb(c.purple, chest, D, true)
			c.purple.light.Range = 8 + 10 * (full and 1 or pin)
			c.purple.bolts.Rate = full and 45 or 8 + 12 * pin
			c.inner.Rate = full and 32 or 6 + 10 * pin
			c.inner.Size = NS(0.9 * D, 0.6 * D)
			c.ringBB.Size = UDim2.new(D * 1.15, 0, D * 1.15, 0)
			c.ringIm.ImageTransparency = full and 0 or 0.35
			for k, rp in ipairs({ c.orbit1, c.orbit2 }) do
				local s = D * (1.45 + 0.1 * k)
				rp.Size = Vector3.new(s, 0.05, s)
				local tilt = CFrame.Angles(0, held * (k == 1 and 2.6 or -3.4), 0) * CFrame.Angles(math.rad(k == 1 and 64 or -58), 0, 0) -- precesses around the view axis
				local face = cam and CFrame.lookAt(chest, cam.CFrame.Position) or CFrame.new(chest)
				rp.CFrame = face * CFrame.Angles(math.rad(90), 0, 0) * tilt
				setRingTrans(rp, full and 0.1 or 0.5)
			end
		else
			placeOrb(c.purple, chest, 0.2, false)
			c.inner.Rate = 0
			c.ringBB.Enabled = false
			setRingTrans(c.orbit1, 1) setRingTrans(c.orbit2, 1)
		end
		if held >= Config.SPLIT_TIME - 0.1 then c.ringBB.Enabled = true end
		-- violet shards fly outward, more as the charge builds
		c.shards.Rate = split and 0 or (full and 45 or 10 + 14 * pin)
		c.ring.CFrame = CFrame.new(root.Position - Vector3.new(0, 2.95, 0)) * CFrame.Angles(0, 0, math.rad(90))
		local s = 3 + 0.25 * math.sin(held * 9)
		c.ring.Size = Vector3.new(0.08, s, s)
		c.anchor.CFrame = CFrame.new(chest)
		if c.hum then c.hum.PlaybackSpeed = 0.85 + 0.35 * math.clamp(held / Config.MAX_CHARGE, 0, 1) end
		if c.cc then
			local k = math.clamp(held / Config.MAX_CHARGE, 0, 1)
			c.cc.Brightness = -0.08 * k
			c.cc.Contrast = 0.12 * k
			c.cc.Saturation = 0.15 * k
			c.cc.TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(235, 220, 255), k)
		end
	end
end)
local function watchChar(char)
	if not char then return end
	local function sync()
		local t0 = char:GetAttribute("SingularityCharge")
		if type(t0) == "number" then startCharge(char, t0) else stopCharge(char, false) end
	end
	char:GetAttributeChangedSignal("SingularityCharge"):Connect(sync)
	char.AncestryChanged:Connect(function(_, parent) if parent == nil then stopCharge(char, false) end end)
	local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 5)
	if hum then hum.Died:Connect(function() stopCharge(char, false) end) end
	sync()
end
local function watchPlayer(p)
	p.CharacterAdded:Connect(watchChar)
	if p.Character then task.spawn(watchChar, p.Character) end
end
Players.PlayerAdded:Connect(watchPlayer)
for _, p in ipairs(Players:GetPlayers()) do watchPlayer(p) end

-- ===================== LOOKS: shot / impact / interrupt =====================
local shots = {} -- [caster][id] = { parts }
local function endShot(caster, id)
	local s = shots[caster] and shots[caster][id]
	if not s then return end
	shots[caster][id] = nil
	for _, p in ipairs(s.parts) do if p.Parent then p:Destroy() end end
end
if fxRemote then
	fxRemote.OnClientEvent:Connect(function(kind, a, b, c, d, e, f, g, h, i)
		if kind == "fire" then
			local caster, id, origin, dir, speed, charge, life, hitbox, t0 = a, b, c, d, e, f, g, h, i
			if typeof(origin) ~= "Vector3" or typeof(dir) ~= "Vector3" then return end
			if caster and caster.Character then stopCharge(caster.Character, false) end
			local parts = {}
			local merged = (charge or 0) > 0.5
			local core, twin
			local D = merged and 1.5 * (hitbox or 3.5) or 0.85 -- the purple shot: diameter 1.5x hitbox (the Blender preview's size)
			if merged then
				local o = makeOrb(PURPLE, LIGHT, D)
				o.bolts.Rate = 30
				local bb = billboard(o.shell, TEX.ring, D * 1.15, LIGHT, 0, 4)
				local sh = emitter(o.shell, "shard", PURPLE, 30, 1.2)
				sh.Speed = NumberRange.new(3, 7)
				sh.Lifetime = NumberRange.new(0.6, 0.9)
				-- lingering sparkles along the path: the ribbon stays readable from the other pillars
				local lg = emitter(o.shell, "spark", LIGHT, 60, 2.2)
				lg.Speed = NumberRange.new(0, 1.5)
				lg.Lifetime = NumberRange.new(0.6, 1.0)
				lg.Size = NS(0.8, 0)
				o.light.Range = 16
				core = o.shell
				table.insert(parts, o.shell) table.insert(parts, o.core) table.insert(parts, o.corona)
				twin = { o }
			else
				core = ball(LIGHT, 0.3, 1)
				local o1, o2 = makeOrb(CRIMSON, CRIMSON_L, 0.85), makeOrb(AZURE, AZURE_L, 0.85)
				table.insert(parts, core)
				for _, o in ipairs({ o1, o2 }) do table.insert(parts, o.shell) table.insert(parts, o.core) table.insert(parts, o.corona) end
				twin = { o1, o2 }
			end
			-- release flash at his palms (v388fix: smaller and see-through so it reads as a flash, not a white ball; a ring carries it)
			local fl = ball(merged and LIGHT or WHITE, merged and 1.4 or 0.9, 0.55)
			fl.Position = origin
			TweenService:Create(fl, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Size = fl.Size * 2.5, Transparency = 1 }):Play()
			Debris:AddItem(fl, 0.12)
			if merged then
				local rh = anchorAt(origin)
				local rb2, rim2 = billboard(rh, TEX.ring, 2, LIGHT, 0, 2)
				TweenService:Create(rb2, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.new(8, 0, 8, 0) }):Play()
				TweenService:Create(rim2, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { ImageTransparency = 1 }):Play()
				Debris:AddItem(rh, 0.2)
			end
			-- v388fix: the trails rendered in the real client as one flat white triangle (no texture, near-white colour at the wide head,
			-- Brightness 3 clipping to white, width tapering straight to 0). Now three TEXTURED ribbons (assistant's soft-edged cosmic ribbon
			-- image), saturated colours, Brightness <= 2, a slower width taper, plus a glowing particle wake so the path stays readable
			-- from the other pillars.
			local w = merged and D * 0.6 or 0.45 -- half-width in studs (the old 3.15-stud geometry, now textured and coloured)
			local RIB = merged and {
				{ k = 1.0, c0 = Color3.fromRGB(140, 55, 255), c1 = Color3.fromRGB(80, 25, 190), t = { 0, 0.35, 1 }, br = 1.2, life = 0.6, le = 0.15 }, -- violet body
				{ k = 0.55, c0 = Color3.fromRGB(215, 150, 255), c1 = Color3.fromRGB(165, 75, 255), t = { 0, 0.3, 1 }, br = 1.4, life = 0.45, le = 0.5 }, -- glowing ribbon
				{ k = 0.18, c0 = Color3.fromRGB(250, 235, 255), c1 = Color3.fromRGB(220, 170, 255), t = { 0, 0.5, 1 }, br = 1.2, life = 0.25, le = 1 }, -- hot core
			} or {
				{ k = 1.0, c0 = CRIMSON_L, c1 = AZURE_L, t = { 0.15, 0.5, 1 }, br = 1.6, life = 0.32, le = 0.5 },
				{ k = 0.3, c0 = Color3.fromRGB(255, 225, 235), c1 = Color3.fromRGB(190, 210, 255), t = { 0.1, 0.5, 1 }, br = 1.4, life = 0.18, le = 1 },
			}
			-- (LightEmission below 1 on the wide layers: SOP's arenas are bright daylight, and a fully additive purple washes out to
			-- pink-white over the sky / neon pillars; a partly alpha-blended layer keeps its own violet colour there.)
			for _, rd in ipairs(RIB) do
				local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
				local ww = w * rd.k
				a0.Position = Vector3.new(0, ww, 0) a1.Position = Vector3.new(0, -ww, 0)
				a0.Parent = core a1.Parent = core
				local tr = Instance.new("Trail")
				tr.Attachment0, tr.Attachment1 = a0, a1
				tr.Texture = TEX.ribbon
				tr.TextureMode = Enum.TextureMode.Stretch
				tr.TextureLength = 1
				tr.Color = ColorSequence.new(rd.c0, rd.c1)
				tr.LightEmission = rd.le
				tr.LightInfluence = 0
				tr.Brightness = rd.br
				tr.FaceCamera = true
				tr.Lifetime = rd.life
				tr.MinLength = 0.05
				tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.6, 0.7), NumberSequenceKeypoint.new(1, 0.3) })
				tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, rd.t[1]), NumberSequenceKeypoint.new(0.55, rd.t[2]), NumberSequenceKeypoint.new(1, rd.t[3]) })
				tr.Parent = core
			end
			-- glowing wake: soft purple (or crimson/azure) puffs left hanging along the path
			local wa = Instance.new("Attachment") wa.Parent = core
			local wake = Instance.new("ParticleEmitter")
			wake.Texture = TEX.glow
			wake.LightEmission = 0.5
			wake.LightInfluence = 0
			wake.Brightness = 1.5
			wake.Color = merged and ColorSequence.new(Color3.fromRGB(140, 55, 255), Color3.fromRGB(80, 25, 190)) or ColorSequence.new(CRIMSON_L, AZURE_L)
			wake.Size = NS(merged and D * 0.55 or 0.6, 0)
			wake.Transparency = NS(0.35, 1)
			wake.Lifetime = NumberRange.new(0.45, 0.75)
			wake.Speed = NumberRange.new(0, 1)
			wake.SpreadAngle = Vector2.new(180, 180)
			wake.Rate = merged and 45 or 25
			wake.Parent = wa
			local anchor = anchorAt(origin)
			table.insert(parts, anchor)
			sound(SND.whoosh, anchor, merged and 0.85 or 0.6, merged and 0.9 or 1.25) -- v389c: own fire whoosh (deeper for the full shot)
			if merged and caster == player then
				-- recoil: a brief, sharp camera kick for the caster only
				local cam = workspace.CurrentCamera
				if cam and not (player:GetAttribute("ReducedMotion") == true or player:GetAttribute("CameraShake") == false) then -- v97x: Camera Shake / Reduced Motion
					task.spawn(function()
						for n = 1, 5 do
							local a2 = 0.55 * (1 - (n - 1) / 5)
							cam.CFrame = cam.CFrame * CFrame.new((math.random() - 0.5) * a2, (math.random() - 0.5) * a2, a2 * 0.4)
							RunService.RenderStepped:Wait()
						end
					end)
				end
			end
			sound(SND.warp, anchor, 0.25, merged and 0.6 or 0.9)
			shots[caster] = shots[caster] or {}
			shots[caster][id] = { parts = parts }
			local side = dir:Cross(Vector3.new(0, 1, 0))
			if side.Magnitude < 0.05 then side = Vector3.new(1, 0, 0) end
			side = side.Unit
			local up = side:Cross(dir).Unit
			local conn
			local v395held, v395last = 0, nil -- v395: time Chronos held this orb still (Workspace.SOPTimeStoppedUntil)
			conn = RunService.RenderStepped:Connect(function()
				local s = shots[caster] and shots[caster][id]
				local nowS = serverNow()
				local stopU = workspace:GetAttribute("SOPTimeStoppedUntil")
				if v395last and type(stopU) == "number" and stopU > nowS then v395held += nowS - v395last end
				v395last = nowS
				local el = nowS - (t0 or nowS) - v395held
				if not s or el > (life or 2) + 0.1 then conn:Disconnect() endShot(caster, id) return end
				local pos = origin + dir * speed * math.max(0, el)
				core.Position = pos
				if merged then
					placeOrb(twin[1], pos, D, true)
				else
					local ang = el * 60
					placeOrb(twin[1], pos + (side * math.cos(ang) + up * math.sin(ang)) * 0.45, 0.85, true)
					placeOrb(twin[2], pos + (side * math.cos(ang + math.pi) + up * math.sin(ang + math.pi)) * 0.45, 0.85, true)
				end
			end)
		elseif kind == "impact" then
			local caster, pos, radius, charge = a, b, c, d
			if typeof(pos) ~= "Vector3" then return end
			if shots[caster] then for id in pairs(shots[caster]) do endShot(caster, id) end end
			charge = charge or 0
			-- v388fix: the ForceField-material dome was a faint shimmer in the real client. Now a neon violet shell that starts half
			-- see-through and fades as it expands (0.28 s), with a ForceField skin just inside it for the energy ripple.
			local sp = ball(PURPLE, 1, 0.45)
			sp.Position = pos
			TweenService:Create(sp, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), -- the dome: fast-expanding
				{ Size = Vector3.new(radius * 2, radius * 2, radius * 2), Transparency = 1 }):Play()
			Debris:AddItem(sp, 0.32)
			local sk = ball(LIGHT, 0.9, 0.1)
			sk.Material = Enum.Material.ForceField
			sk.Position = pos
			TweenService:Create(sk, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Size = Vector3.new(radius * 1.9, radius * 1.9, radius * 1.9), Transparency = 1 }):Play()
			Debris:AddItem(sk, 0.32)
			local core = ball(LIGHT, 1.2, 0.35)
			core.Position = pos
			glowLight(core, PURPLE, radius * 1.5)
			TweenService:Create(core, TweenInfo.new(0.2), { Size = Vector3.new(radius * 0.7, radius * 0.7, radius * 0.7), Transparency = 1 }):Play()
			Debris:AddItem(core, 0.3)
			-- shockwave rings: one flat along the ground, one standing (faces the camera)
			local gr = flatRing(LIGHT, 1, 0)
			local ground = pos
			local hit = workspace:Raycast(pos + Vector3.new(0, 1, 0), Vector3.new(0, -12, 0))
			if hit then ground = hit.Position + Vector3.new(0, 0.15, 0) end
			gr.CFrame = CFrame.new(ground)
			local R = radius * 2.5
			TweenService:Create(gr, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(R, 0.05, R) }):Play()
			for _, sg in ipairs(gr:GetChildren()) do
				local im = sg:FindFirstChildOfClass("ImageLabel")
				if im then TweenService:Create(im, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { ImageTransparency = 1 }):Play() end
			end
			Debris:AddItem(gr, 0.5)
			local holder = anchorAt(pos)
			local vb, vim = billboard(holder, TEX.ring, 1, LIGHT, 0, 2)
			TweenService:Create(vb, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.new(radius * 2, 0, radius * 2, 0) }):Play()
			TweenService:Create(vim, TweenInfo.new(0.35), { ImageTransparency = 1 }):Play()
			Debris:AddItem(holder, 0.4)
			burst(pos, LIGHT, math.floor(14 + 26 * charge), math.floor(4 + 8 * charge), 1 + 0.8 * charge)
			local anchor = anchorAt(pos)
			sound(SND.boom, anchor, 0.6 + 0.4 * charge, 0.85 + 0.35 * (1 - charge)) -- v389c: own impact boom (bigger + deeper at full charge)
			Debris:AddItem(anchor, 3)
			-- a small shake for this player if they were close
			local cam = workspace.CurrentCamera
			local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if cam and myRoot and (myRoot.Position - pos).Magnitude < radius + 6 and not (player:GetAttribute("ReducedMotion") == true or player:GetAttribute("CameraShake") == false) then -- v97x: Camera Shake / Reduced Motion
				local amp = 0.25 + 0.35 * charge
				task.spawn(function()
					for _ = 1, 6 do
						cam.CFrame = cam.CFrame * CFrame.new((math.random() - 0.5) * amp, (math.random() - 0.5) * amp, 0)
						RunService.RenderStepped:Wait()
					end
				end)
			end
		elseif kind == "fizzle" then
			local caster, id = a, b
			endShot(caster, id)
		elseif kind == "interrupt" then
			local char = a
			if char then stopCharge(char, true) end
		end
	end)
end

-- ===================== INPUT (local player as Infinity) =====================
local cooldownUntil = 0
if abilityRemote then
	abilityRemote.OnClientEvent:Connect(function(kitName, duration)
		if kitName == KIT and type(duration) == "number" then cooldownUntil = os.clock() + duration end
	end)
end
local function isInfinity()
	local kit = player:GetAttribute("CurrentKit")
	return kit == KIT
end
local function alive()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	return char ~= nil and hum ~= nil and hum.Health > 0 and char:FindFirstChild("HumanoidRootPart") ~= nil
end
local function canBegin()
	return isInfinity() and alive() and player:GetAttribute("InRound") == true and not player:GetAttribute("RoundFrozen")
		and os.clock() >= cooldownUntil
end
local function aimPoint()
	if AimController and AimController.aimPoint then
		local ok, pt = pcall(AimController.aimPoint, nil, nil)
		if ok and typeof(pt) == "Vector3" then return pt end
	end
	local cam = workspace.CurrentCamera
	return cam.CFrame.Position + cam.CFrame.LookVector * 300
end
local hold = nil -- { mode, input, t0 }
local lastEnd = 0
local function begin(mode, input)
	if hold or not canBegin() then return false end
	hold = { mode = mode, input = input, t0 = os.clock() }
	remote:FireServer("begin")
	task.spawn(function()
		local my = hold
		while hold == my do
			task.wait(0.1)
			if hold ~= my then break end
			remote:FireServer("aim", aimPoint())
		end
	end)
	return true
end
local function finish()
	if not hold then return end
	hold = nil
	lastEnd = os.clock()
	remote:FireServer("release", aimPoint())
end
-- the server ended it (interrupt / auto-fire / round over): stop sending
task.spawn(function()
	local function hookChar(char)
		char:GetAttributeChangedSignal("SingularityCharge"):Connect(function()
			if char:GetAttribute("SingularityCharge") == nil and hold and os.clock() - hold.t0 > 0.3 then hold = nil lastEnd = os.clock() end
		end)
	end
	player.CharacterAdded:Connect(hookChar)
	if player.Character then hookChar(player.Character) end
end)
UIS.InputBegan:Connect(function(input, processed)
	if processed or not isInfinity() then return end
	if input.KeyCode == Enum.KeyCode.Q then begin("key", input) return end
	if input.KeyCode == Enum.KeyCode.ButtonY and GuiService.SelectedObject == nil then begin("pad", input) return end
end)
UIS.InputEnded:Connect(function(input)
	if not hold then return end
	if hold.mode == "key" and input.KeyCode == Enum.KeyCode.Q then finish()
	elseif hold.mode == "pad" and input.KeyCode == Enum.KeyCode.ButtonY then finish()
	elseif (hold.mode == "touch" or hold.mode == "button") and input == hold.input then finish()
	elseif hold.mode == "button" and hold.input and hold.input.UserInputType == Enum.UserInputType.MouseButton1
		and input.UserInputType == Enum.UserInputType.MouseButton1 then finish() end
end)
-- phones: hold the action HUD's BLESSING button; PC: hold the Q square (KitAbilityUI.AbilityBtn)
local hooked = setmetatable({}, { __mode = "k" })
local function hook(b, mode)
	if not b or hooked[b] then return end
	hooked[b] = true
	b.InputBegan:Connect(function(input)
		if not isInfinity() then return end
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			begin(mode, input)
		end
	end)
end
task.spawn(function()
	while true do
		local pg = player:FindFirstChildOfClass("PlayerGui")
		local hud = pg and pg:FindFirstChild("SOPActionHUD")
		local b = hud and hud:FindFirstChild("BlessingButton", true)
		if b and b:IsA("GuiObject") then hook(b, "touch") end
		local ku = pg and pg:FindFirstChild("KitAbilityUI")
		local sq = ku and ku:FindFirstChild("AbilityBtn", true)
		if sq and sq:IsA("GuiObject") then hook(sq, "button") end
		task.wait(1)
	end
end)
player:GetAttributeChangedSignal("CurrentKit"):Connect(function() if hold then hold = nil end end)
player:GetAttributeChangedSignal("InRound"):Connect(function() if player:GetAttribute("InRound") ~= true then hold = nil cooldownUntil = 0 end end)

-- KitAbilityUI (Q square click / BLESSING button tap) calls this for Infinity: a hold that just ran already handled the press;
-- anything else (a plain click with no hold seen) is a tap = a quick shot.
_G.SOPInfinitySingularity = {
	fromButton = function()
		if hold then return end
		if os.clock() - lastEnd < 0.5 then return end
		if begin("tap", nil) then task.delay(0.05, finish) end
	end,
	holding = function() return hold ~= nil end,
}
