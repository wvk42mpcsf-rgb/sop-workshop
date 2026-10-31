-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: ReplicatedStorage.ItemSystem.LabFX (ModuleScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- LabFX (ReplicatedStorage.ItemSystem ModuleScript) — Tab items lab (lane B), Oct 15 2026. Client-side juice for the lab
-- weapons, built from what the owner's two "how to make it juicy" references do on the impact frame (REFERENCE-NOTES.md):
-- white FLASH on the victim, the hit SOUND on the contact frame, a PARTICLE cone out the far side, KNOCKBACK (server),
-- tiny SCREEN SHAKE + HITSTOP; spells add a CHARGE (energy pulled in), a glowing CORE, a TRAIL, a BURST, an AFTERMATH.
-- Everything is made locally, parented to Workspace.LabFX and removed by Debris (nothing lingers, nothing replicates).
-- Respects the Settings toggles: CameraShake = false -> no shake; DisableVisualEffects / LowDetailMode -> fewer particles.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")

local FX = {}
local player = Players.LocalPlayer
local IS = RS:WaitForChild("ItemSystem")
local Assets = IS:WaitForChild("LabAssets", 10)

FX.TEX = {
	glow = "rbxassetid://115262059642167", star = "rbxassetid://124784219008813", streak = "rbxassetid://97065097549905",
	snow = "rbxassetid://74317651776869", smoke = "rbxassetid://96133699881625",
}
local WHITE = Color3.new(1, 1, 1)
FX.COL = {
	ThunderBat = { main = Color3.fromRGB(255, 220, 60), hot = Color3.fromRGB(255, 255, 210), edge = Color3.fromRGB(90, 200, 255) },
	FrostAxe = { main = Color3.fromRGB(140, 215, 255), hot = Color3.fromRGB(235, 250, 255), edge = Color3.fromRGB(60, 150, 255) },
	ShadowKnife = { main = Color3.fromRGB(160, 64, 255), hot = Color3.fromRGB(240, 210, 255), edge = Color3.fromRGB(70, 20, 120) }, -- v284: = the rev3 knife's neon (A040FF)
	MagmaWrench = { main = Color3.fromRGB(255, 110, 30), hot = Color3.fromRGB(255, 230, 120), edge = Color3.fromRGB(200, 40, 20) },
	WindSword = { main = Color3.fromRGB(58, 168, 255), hot = Color3.fromRGB(235, 248, 255), edge = Color3.fromRGB(154, 216, 255) }, -- v284: rev3 sky-blue steel (was mint)
	CycloneMachete = { main = Color3.fromRGB(255, 90, 170), hot = Color3.fromRGB(255, 225, 242), edge = Color3.fromRGB(200, 40, 120) },
}
-- v284 (rev3 look): only the neon rares (Thunder Bat, Shadow Knife) and the lava Magma Wrench light up while held; every other
-- lab weapon is a real material now (ice, steel, brass ...), so its LabGlow stays off and only its LabAura specks show.
FX.GLOW = { ThunderBat = true, ShadowKnife = true, MagmaWrench = true }

local function lowFx()
	return player and (player:GetAttribute("DisableVisualEffects") == true or player:GetAttribute("LowDetailMode") == true)
end
FX.lowFx = lowFx
local folder
function FX.folder()
	if folder and folder.Parent then return folder end
	folder = Workspace:FindFirstChild("LabFX")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "LabFX"
		folder.Parent = Workspace
	end
	return folder
end
local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end
FX.tween = tween
local function part(props)
	local p = Instance.new("Part")
	p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do p[k] = v end
	p.Parent = props.Parent or FX.folder()
	return p
end
FX.part = part
-- a clone of one of the lab's uploaded meshes (Crescent, Ring, IceCluster, FlameColumn, or a weapon), scaled
local function mesh(name, size, cf, color, transp)
	local tpl = Assets and Assets:FindFirstChild(name)
	local m
	if tpl then
		m = tpl:Clone()
		m.Anchored = true m.CanCollide = false m.CanQuery = false m.CanTouch = false m.CastShadow = false
	else
		m = Instance.new("Part") -- (no template: a plain block stands in, so nothing errors)
		m.Anchored = true m.CanCollide = false m.CanQuery = false m.CanTouch = false m.CastShadow = false
	end
	if size then m.Size = size end
	if cf then m.CFrame = cf end
	if color then m.Color = color m.Material = Enum.Material.Neon end
	m.Transparency = transp or 0
	m.Parent = FX.folder()
	return m
end
FX.mesh = mesh

-- ===== sound =====
local Defs = require(IS:WaitForChild("ItemDefs"))
local SOPA = nil -- v287: ReplicatedStorage.SOPAudio (loaded on first sound)
local Feel = nil -- v287: ItemSystem.ItemFeel (pooled hit flash)
function FX.sound(name, at, volMul, pitch, maxLen)
	local s = Defs.Sounds and Defs.Sounds[name]
	if not s then return nil end
	local snd = Instance.new("Sound")
	snd.SoundId = s.id
	snd.Volume = (s.vol or 0.5) * (volMul or 1)
	snd.PlaybackSpeed = pitch or (0.95 + math.random() * 0.1)
	snd.RollOffMinDistance = 12
	snd.RollOffMaxDistance = 180
	if SOPA == nil then SOPA = false pcall(function() local m = RS:FindFirstChild("SOPAudio") if m then SOPA = require(m) end end) end
	if SOPA then pcall(SOPA.dress, snd, name) end -- v287: SOP_SFX group + pitch jitter (set before parenting)
	local holder
	if typeof(at) == "Vector3" then
		holder = Instance.new("Attachment")
		holder.WorldPosition = at
		holder.Parent = Workspace.Terrain
		snd.Parent = holder
	elseif typeof(at) == "Instance" then
		snd.Parent = at
	else
		snd.Parent = Workspace.CurrentCamera
	end
	snd:Play()
	Debris:AddItem(holder or snd, maxLen or 3)
	return snd
end

-- ===== the impact layers =====
-- FLASH: the victim goes white for a few frames (the punch video's first layer)
function FX.flash(model, color, dur)
	if not model or not model.Parent then return end
	-- v287: one pooled Highlight per target (ItemFeel) instead of a new one per hit (Roblox shows at most 31 at once)
	if Feel == nil then Feel = false pcall(function() local m = IS:FindFirstChild("ItemFeel") if m then Feel = require(m) end end) end
	if Feel then
		if player and player:GetAttribute("DisableVisualEffects") == true then return nil end
		return Feel.flash(model, color or WHITE, dur or 0.18)
	end
	local h = Instance.new("Highlight")
	h.FillColor = color or WHITE
	h.OutlineColor = color or WHITE
	h.FillTransparency = 0
	h.OutlineTransparency = 0.2
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Parent = model
	tween(h, dur or 0.18, { FillTransparency = 1, OutlineTransparency = 1 })
	Debris:AddItem(h, (dur or 0.18) + 0.1)
	return h
end
-- PARTICLES: a one-shot burst (an anchored invisible part with an emitter, Emit(n), then gone)
function FX.burst(pos, o)
	o = o or {}
	local n = o.n or 14
	if lowFx() then n = math.ceil(n * 0.4) end
	local holder = part({ Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = o.cf or CFrame.new(pos) })
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = FX.TEX[o.tex or "star"] or o.tex
	pe.Color = ColorSequence.new(o.color or WHITE, o.color2 or o.color or WHITE)
	pe.LightEmission = o.light or 1
	pe.LightInfluence = 0
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, o.size or 0.8), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0.2), NumberSequenceKeypoint.new(1, 1) })
	pe.Lifetime = NumberRange.new((o.life or 0.35) * 0.6, o.life or 0.35)
	pe.Speed = NumberRange.new((o.speed or 30) * 0.5, o.speed or 30)
	pe.SpreadAngle = Vector2.new(o.spread or 180, o.spread or 180)
	pe.Drag = o.drag or 6
	pe.Acceleration = o.accel or Vector3.zero
	pe.Rotation = NumberRange.new(0, 360)
	pe.RotSpeed = NumberRange.new(-200, 200)
	pe.EmissionDirection = o.emitDir or Enum.NormalId.Front
	pe.Orientation = o.orient or Enum.ParticleOrientation.FacingCamera
	pe.Enabled = false
	pe.Parent = holder
	pe:Emit(n)
	Debris:AddItem(holder, (o.life or 0.35) + 0.5)
	return holder
end
-- a quick expanding ring (the Ring mesh), flat on the ground unless a cf is given
function FX.ring(pos, color, r0, r1, dur, cf, thick)
	local base = cf or CFrame.new(pos)
	local m = mesh("Ring", Vector3.new(r0 * 2, thick or 0.4, r0 * 2), base, color, 0.05)
	tween(m, dur or 0.35, { Size = Vector3.new(r1 * 2, (thick or 0.4) * 0.4, r1 * 2), Transparency = 1 })
	Debris:AddItem(m, (dur or 0.35) + 0.1)
	return m
end
-- a flash of light at a point
function FX.light(pos, color, bright, range, dur)
	local holder = part({ Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.new(pos) })
	local l = Instance.new("PointLight")
	l.Color = color or WHITE
	l.Brightness = bright or 6
	l.Range = range or 14
	l.Shadows = false
	l.Parent = holder
	tween(l, dur or 0.25, { Brightness = 0 })
	Debris:AddItem(holder, (dur or 0.25) + 0.1)
	return holder
end
-- a hot white sphere that pops and fades (the "impact frame" star)
function FX.pop(pos, color, size, dur)
	local p = part({ Shape = Enum.PartType.Ball, Size = Vector3.new(size * 0.4, size * 0.4, size * 0.4), CFrame = CFrame.new(pos), Color = color or WHITE, Transparency = 0 })
	tween(p, dur or 0.16, { Size = Vector3.new(size, size, size), Transparency = 1 })
	Debris:AddItem(p, (dur or 0.16) + 0.1)
	return p
end
-- a jagged lightning bolt between two points (neon segments), flickers and fades
function FX.bolt(a, b, color, width, segs)
	segs = segs or 9
	local model = Instance.new("Model")
	model.Name = "Bolt"
	model.Parent = FX.folder()
	local pts = { a }
	local dir = b - a
	local len = dir.Magnitude
	local side = dir:Cross(Vector3.new(0, 1, 0))
	if side.Magnitude < 0.1 then side = dir:Cross(Vector3.new(1, 0, 0)) end
	side = side.Unit
	local up = side:Cross(dir).Unit
	for i = 1, segs - 1 do
		local t = i / segs
		local jit = len * 0.08 * math.sin(t * math.pi)
		table.insert(pts, a + dir * t + side * (math.random() * 2 - 1) * jit + up * (math.random() * 2 - 1) * jit)
	end
	table.insert(pts, b)
	for i = 1, #pts - 1 do
		local p0, p1 = pts[i], pts[i + 1]
		local d = (p1 - p0).Magnitude
		local w = (width or 0.35) * (1 - 0.5 * i / #pts)
		local core = part({ Size = Vector3.new(w, w, d), CFrame = CFrame.lookAt((p0 + p1) / 2, p1), Color = WHITE, Parent = model })
		local glow = part({ Size = Vector3.new(w * 2.6, w * 2.6, d), CFrame = core.CFrame, Color = color or WHITE, Transparency = 0.45, Parent = model })
		glow.Material = Enum.Material.Neon
	end
	task.spawn(function()
		for k = 1, 3 do
			task.wait(0.04)
			for _, p in ipairs(model:GetChildren()) do p.Transparency = math.clamp((p.Transparency or 0) + (k % 2 == 1 and 0.5 or -0.4), 0, 1) end
		end
		for _, p in ipairs(model:GetChildren()) do tween(p, 0.18, { Transparency = 1 }) end
	end)
	Debris:AddItem(model, 0.5)
	return model
end
-- a crescent smear (the slash arc), oriented by cf (crescent faces cf.LookVector, flat in cf's XZ plane)
function FX.crescent(cf, color, width, dur, grow)
	local m = mesh("Crescent", Vector3.new(width, width * 0.06, width * 0.38), cf, color, 0.1)
	m.Material = Enum.Material.Neon
	local g = grow or 1.25
	tween(m, dur or 0.2, { Transparency = 1, Size = Vector3.new(width * g, width * 0.02, width * 0.38 * g) })
	Debris:AddItem(m, (dur or 0.2) + 0.1)
	return m
end
-- a punchy word over the hit (the spell video's "numbers" layer): ZAP!, FROZEN!, ...
FX.hitWords = false -- v329 (the owner: "I don't like the text whenever you hit someone with an item"): floating hit words are off; the hit, its sounds and its non-text effects stay
function FX.word(adornee, text, color, big)
	if not FX.hitWords then return end -- v329
	if not adornee then return end
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(big and 220 or 160, big and 70 or 50)
	bb.StudsOffsetWorldSpace = Vector3.new(math.random() * 1.2 - 0.6, 3.6, 0)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.MaxDistance = 140
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.FredokaOne
	t.Text = text
	t.TextScaled = true
	t.TextColor3 = color or WHITE
	t.Rotation = math.random(-8, 8)
	local st = Instance.new("UIStroke")
	st.Thickness = big and 4 or 3
	st.Color = Color3.fromRGB(20, 20, 24)
	st.Parent = t
	local sc = Instance.new("UIScale")
	sc.Scale = 0.2
	sc.Parent = t
	t.Parent = bb
	if typeof(adornee) == "Vector3" then
		local a = Instance.new("Attachment")
		a.WorldPosition = adornee
		a.Parent = Workspace.Terrain
		bb.Adornee = a
		bb.Parent = a
		Debris:AddItem(a, 1)
	else
		bb.Adornee = adornee
		bb.Parent = FX.folder()
		Debris:AddItem(bb, 1)
	end
	tween(sc, 0.12, { Scale = big and 1.25 or 1.1 }, Enum.EasingStyle.Back)
	task.delay(0.12, function() if sc.Parent then tween(sc, 0.1, { Scale = 1 }) end end)
	task.delay(0.55, function()
		if t.Parent then
			tween(t, 0.3, { TextTransparency = 1 })
			tween(st, 0.3, { Transparency = 1 })
			tween(bb, 0.3, { StudsOffsetWorldSpace = bb.StudsOffsetWorldSpace + Vector3.new(0, 1.2, 0) })
		end
	end)
	return bb
end

-- ===== camera: shake + hitstop (the local player only) =====
local shakeUntil, shakeMag = 0, 0
function FX.shake(mag, dur)
	if player and (player:GetAttribute("CameraShake") == false or player:GetAttribute("ReducedMotion") == true) then return end -- v287: + Reduced Motion
	shakeMag = math.max(shakeMag, mag)
	shakeUntil = math.max(shakeUntil, os.clock() + dur)
end
if RunService:IsClient() then
	RunService:BindToRenderStep("LabItemsShake", Enum.RenderPriority.Camera.Value + 2, function()
		local t = os.clock()
		if t < shakeUntil then
			local k = math.min(1, (shakeUntil - t) * 6) * shakeMag
			local cam = Workspace.CurrentCamera
			if cam then cam.CFrame = cam.CFrame * CFrame.Angles(math.rad((math.random() - 0.5) * k), math.rad((math.random() - 0.5) * k), 0) end
		else
			shakeMag = 0
		end
	end)
end
-- HITSTOP: freeze the attacker's own animation for a few frames on contact, then let it go (the punch video's layer 5)
function FX.hitstop(hum, dur)
	if not hum then return end
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then return end
	local tracks = {}
	for _, tr in ipairs(animator:GetPlayingAnimationTracks()) do
		if tr.Priority == Enum.AnimationPriority.Action3 or tr.Priority == Enum.AnimationPriority.Action4 or tr.Priority == Enum.AnimationPriority.Action2 then
			table.insert(tracks, { tr, tr.Speed })
			tr:AdjustSpeed(0)
		end
	end
	task.delay(dur or 0.07, function()
		for _, e in ipairs(tracks) do pcall(function() e[1]:AdjustSpeed(e[2] ~= 0 and e[2] or 1) end) end
	end)
end

-- ===== a weapon's own glow (trail + aura) on the held tool =====
function FX.trail(tool, on)
	if not tool then return end
	local tr = tool:FindFirstChild("LabTrail", true)
	if tr and tr:IsA("Trail") then tr.Enabled = on and not lowFx() end -- (Low Detail / Visual Effects Off: no swing trail; lane A bug sweep v274)
end
function FX.aura(tool, on, rate)
	if not tool then return end
	for _, pe in ipairs(tool:GetDescendants()) do
		if pe:IsA("ParticleEmitter") and pe.Name == "LabAura" then
			pe.Enabled = on and not lowFx()
			if rate then -- v295: the full rate; Particles Low / low mode cuts it in SOPPerfGuard (the one owner of emitter rates)
				pe.Rate = rate
			end
		elseif pe:IsA("PointLight") and pe.Name == "LabGlow" then
			pe.Enabled = on and FX.GLOW[tool:GetAttribute("ItemId")] == true
			if rate then pe.Brightness = math.clamp(rate / 10, 0.5, 4) end
		end
	end
end

-- ===== screen tint for the local victim (frozen / zapped), very short =====
function FX.tint(color, dur)
	local cc = Instance.new("ColorCorrectionEffect")
	cc.TintColor = color
	cc.Saturation = -0.2
	cc.Parent = game:GetService("Lighting")
	tween(cc, dur or 0.4, { TintColor = WHITE, Saturation = 0 })
	Debris:AddItem(cc, (dur or 0.4) + 0.1)
end

return FX
