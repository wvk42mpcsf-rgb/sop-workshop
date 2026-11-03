-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v635, 2026-11-02.
-- Instance: ReplicatedStorage.ItemSystem.ItemVFX (ModuleScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- ItemVFX (ReplicatedStorage.ItemSystem, ModuleScript) - overnight job B, vfx lane, Nov 2 2026.
-- ONE shared, budgeted toolkit for item effects (the owner, Nov 1: "improve the vfx of every item to make it crazier").
-- CLIENT LOOK ONLY: nothing here is read by the server, changes a number, or replicates (every part is made locally under
-- Workspace.SOPItemVFX and removed by Debris). On the server every function is a harmless no-op.
-- Textures: Roblox built-ins (rbxasset://textures/particles/sparkles_main|fire_main|smoke_main.dds, already used by this place)
-- and the item lab's own uploaded textures/meshes (ItemSystem.LabFX.TEX, ItemSystem.LabAssets Ring) - nothing new.
-- Budget: every effect AND every moment (all effects started in the same frame) is capped (60 particles on phones,
-- 90 per effect / 120 per moment on PC, half that in low mode) and the module keeps a running count of its
-- own live particles (cap 160 phones / low, 360 PC): past it, extra layers are dropped, never queued. Low mode = Settings Low
-- Detail / Particles Low / graphics 1-3 / frame rate under 35 (the same rule SOPPerfGuard uses): 40% particles, no debris,
-- no lights. Settings > Disable Visual Effects = none of these extras at all. Camera shake obeys Camera Shake off / Reduced
-- Motion, is tiny, never stacks, and goes through ItemFeel's creep-safe camera step.
-- API (documented in the vfx lane's VFX-API.md):
--   V.burst(pos, color, size, opts)        spark + glow burst (size 1 = a normal hit)
--   V.ring(pos, radius, color, opts)       expanding shockwave ring (flat on the ground unless opts.cf / opts.normal)
--   V.shockwave(pos, radius, color, dir)   ground ring + an upright ring facing dir + a quick dome
--   V.flash(pos, color, size)              hot core pop + light flash
--   V.sparks(pos, color, n, dir, opts)     falling sparks (gravity), optionally a cone along dir
--   V.debris(pos, color, n, size, opts)    small chunks thrown up that fall and fade
--   V.smoke(pos, color, size, opts)        soft puffs
--   V.trail(part, color, opts) -> Trail    bright trail on a moving part (removed with it)
--   V.rays(pos, color, size, opts)         anime impact lines out of a hit point
--   V.cracks(pos, radius, color, n)        neon ground cracks that flash and fade
--   V.beam(a, b, color, width, dur)        straight energy beam that flashes and thins
--   V.dust(pos, color, size)               landing / launch dust + ring
--   V.muzzle(pos, dir, color, size)        launch burst: cone of streaks + ring + flash
--   V.charge(target, color, opts) -> stop  energy sucked in to a part/attachment until stop() (or opts.dur)
--   V.hitFeedback(model, color, power)     victim: white blink, ring around them, sparks
--   V.impact(pos, color, weight, opts)     preset: "light" | "medium" | "heavy" | "huge" (layers + shake)
--   V.explosion(pos, radius, color, opts)  big preset for bombs / slams
--   V.shake(intensity, pos, radius)        light camera shake (0.2 tiny .. 1.5 big), falls off with distance from pos
--   V.sound(name, at, vol, pitch)          a Defs.Sounds sound at a point/part
--   V.colors(itemId) -> main, hot          the item's palette (ItemFeel / LabFX / Defs colours)
--   V.low(), V.off(), V.stats()
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local UIS = game:GetService("UserInputService")

local V = { VERSION = "ovnB-vfx-1" }
local IS = script.Parent
local isClient = RunService:IsClient()
local player = isClient and Players.LocalPlayer or nil
local WHITE = Color3.new(1, 1, 1)

local Defs = nil
local function defs()
	if Defs == nil then Defs = false pcall(function() Defs = require(IS:WaitForChild("ItemDefs", 5)) end) end
	return Defs or nil
end
local FX, Feel = nil, nil
local function labfx()
	if FX == nil then FX = false pcall(function() local m = IS:FindFirstChild("LabFX") if m then FX = require(m) end end) end
	return FX or nil
end
local function feel()
	if Feel == nil then Feel = false pcall(function() local m = IS:FindFirstChild("ItemFeel") if m then Feel = require(m) end end) end
	return Feel or nil
end

V.TEX = {
	spark = "rbxasset://textures/particles/sparkles_main.dds",
	fire = "rbxasset://textures/particles/fire_main.dds",
	smoke = "rbxasset://textures/particles/smoke_main.dds",
	-- the item lab's uploaded textures (already in this place, LabFX.TEX); fall back to built-ins if LabFX is missing
	glow = "rbxassetid://115262059642167", star = "rbxassetid://124784219008813", streak = "rbxassetid://97065097549905",
	snow = "rbxassetid://74317651776869", puff = "rbxassetid://96133699881625",
}

-- ===================== settings / perf =====================
local mobile = isClient and UIS.TouchEnabled and not UIS.KeyboardEnabled
V.mobile = mobile
V.CAP_EFFECT = mobile and 60 or 90
V.CAP_TOTAL = mobile and 160 or 360
local fpsLow = false
local stats = { live = 0, effects = 0, dropped = 0, emitted = 0, parts = 0 }
V._stats = stats
local function attr(n) return player and player:GetAttribute(n) end
function V.off() return isClient == false or attr("DisableVisualEffects") == true end
local function quality()
	local ok, q = pcall(function() return UserSettings().GameSettings.SavedQualityLevel.Value end)
	return ok and q or 0
end
function V.low()
	if attr("LowDetailMode") == true or attr("ParticleQuality") == "Low" or fpsLow then return true end
	local q = quality()
	return q >= 1 and q <= 3
end
function V.motionOff() return attr("CameraShake") == false or attr("ReducedMotion") == true end
function V.stats() return table.clone(stats) end
if isClient then
	local frames, acc, slow, fast = 0, 0, 0, 0
	RunService.Heartbeat:Connect(function(dt)
		frames += 1 acc += dt
		if acc < 2 then return end
		local fps = frames / acc
		frames, acc = 0, 0
		if fps < 35 then slow += 1 fast = 0 elseif fps > 50 then fast += 1 slow = 0 end
		if slow >= 2 then fpsLow = true elseif fast >= 3 then fpsLow = false end
	end)
end

-- an effect's particle allowance: E = budget(); grant(E, n, life) -> how many of n may be emitted now
-- one moment (everything started in the same ~1/60 s, e.g. a firework's 4 bursts) shares V.CAP_MOMENT particles
V.CAP_MOMENT = mobile and 60 or 120
local moment = { key = -1, left = 0 }
local function budget()
	stats.effects += 1
	return { left = V.CAP_EFFECT * (V.low() and 0.5 or 1) }
end
local function grant(E, n, life)
	n = math.floor(n + 0.5)
	if V.low() then n = math.ceil(n * 0.4) end
	local mk = math.floor(os.clock() * 60)
	if mk ~= moment.key then moment.key = mk moment.left = V.CAP_MOMENT * (V.low() and 0.5 or 1) end
	local room = math.min(E.left, V.CAP_TOTAL - stats.live, moment.left)
	if n > room then stats.dropped += n - math.max(room, 0) n = math.max(0, math.floor(room)) end
	if n <= 0 then return 0 end
	E.left -= n
	moment.left -= n
	stats.live += n
	stats.emitted += n
	task.delay(life or 0.5, function() stats.live = math.max(0, stats.live - n) end)
	return n
end
V._grant, V._budget = grant, budget

-- ===================== instances =====================
local folder
function V.folder()
	if folder and folder.Parent then return folder end
	folder = Workspace:FindFirstChild("SOPItemVFX")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "SOPItemVFX"
		folder.Parent = Workspace
	end
	return folder
end
local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end
V.tween = tween
-- vfx3: a global cap on live effect parts (a chaotic round on a phone can't pile up hundreds of neon parts): past it, a new
-- part is made but never parented (invisible, no render cost; callers' "if p.Parent" checks skip their tweens)
V.CAP_PARTS = mobile and 120 or 260
stats.liveParts, stats.partsDropped, stats.maxLiveParts = 0, 0, 0
local function part(props, life)
	if not props.Parent and stats.liveParts >= V.CAP_PARTS * (V.low() and 0.5 or 1) then
		stats.partsDropped += 1
		local q = Instance.new("Part")
		q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false
		for k, v in pairs(props) do if k ~= "Parent" then pcall(function() q[k] = v end) end end
		Debris:AddItem(q, life or 1)
		return q
	end
	stats.liveParts += 1
	if stats.liveParts > stats.maxLiveParts then stats.maxLiveParts = stats.liveParts end
	task.delay(life or 1, function() stats.liveParts = math.max(0, stats.liveParts - 1) end)
	local p = Instance.new("Part")
	p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	for k, v in pairs(props) do if k ~= "Parent" then p[k] = v end end
	p.Parent = props.Parent or V.folder()
	stats.parts += 1
	Debris:AddItem(p, life or 1)
	return p
end
V.part = part
local function holder(cf, life)
	return part({ Transparency = 1, CFrame = cf, Name = "VFXHolder" }, life)
end
local function seq(a, b) return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b) }) end
-- one emitter on h, emits up to o.n (budgeted)
local function emit(h, E, o)
	local life = o.life or 0.4
	local n = grant(E, o.n or 10, life)
	if n <= 0 then return nil end
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = V.TEX[o.tex or "spark"] or o.tex
	pe.Color = ColorSequence.new(o.color or WHITE, o.color2 or o.color or WHITE)
	pe.LightEmission = o.light or 1
	pe.LightInfluence = 0
	pe.Size = o.sizeSeq or seq(o.size or 0.6, o.size1 or 0)
	pe.Transparency = o.transSeq or NumberSequence.new({ NumberSequenceKeypoint.new(0, o.t0 or 0), NumberSequenceKeypoint.new(0.6, math.min(1, (o.t0 or 0) + 0.2)), NumberSequenceKeypoint.new(1, 1) })
	pe.Lifetime = NumberRange.new(life * 0.55, life)
	pe.Speed = NumberRange.new((o.speed or 20) * (o.speedMin or 0.45), o.speed or 20)
	pe.SpreadAngle = Vector2.new(o.spread or 180, o.spread or 180)
	pe.Drag = o.drag or 5
	pe.Acceleration = o.accel or Vector3.zero
	pe.Rotation = NumberRange.new(0, 360)
	pe.RotSpeed = NumberRange.new(-(o.rot or 160), o.rot or 160)
	pe.EmissionDirection = Enum.NormalId.Front
	pe.Orientation = o.orient or Enum.ParticleOrientation.FacingCamera
	pe.ZOffset = o.z or 0.5
	if o.squash then pe.Squash = NumberSequence.new(o.squash) end
	pe.Rate = 0
	pe.Enabled = false
	pe.Parent = h
	pe:Emit(n)
	return pe
end
V._emit = emit
-- CFrame.lookAt with a safe up vector (a straight-up / straight-down look with the default up is degenerate)
local function lookAt(pos, dir)
	local u = dir.Unit
	if math.abs(u.Y) > 0.98 then return CFrame.lookAt(pos, pos + u, Vector3.new(1, 0, 0)) end
	return CFrame.lookAt(pos, pos + u)
end
V.lookAt = lookAt
local function cfAt(pos, dir)
	if typeof(dir) == "Vector3" and dir.Magnitude > 0.01 then return lookAt(pos, dir) end
	return CFrame.new(pos)
end
local function okPos(p) return typeof(p) == "Vector3" and p.X == p.X and p.Y == p.Y and p.Z == p.Z and p.Magnitude < 1e6 end
local function hotOf(c) return c:Lerp(WHITE, 0.65) end
local function wr(fn) -- every public effect: client only, settings-aware, never throws into the caller
	return function(...)
		if not isClient or V.off() then return nil end
		local ok, r = pcall(fn, ...)
		if not ok then stats.errors = (stats.errors or 0) + 1 stats.lastError = tostring(r) return nil end
		return r
	end
end

-- ===================== colours =====================
function V.colors(itemId)
	local f = feel()
	local main = (f and f.COLOR and f.COLOR[itemId or ""])
	local lab = labfx()
	local lc = lab and lab.COL and lab.COL[itemId or ""]
	if lc then main = main or lc.main end
	if not main then
		local d = defs()
		local it = d and d.Items and d.Items[itemId or ""]
		main = (it and typeof(it.color) == "Color3") and it.color or nil
	end
	main = main or Color3.fromRGB(255, 220, 120)
	return main, (lc and lc.hot) or hotOf(main)
end

-- ===================== effects =====================
V.flash = wr(function(pos, color, size)
	if not okPos(pos) then return end
	size = size or 1
	color = color or WHITE
	local core = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * (1.0 * size), CFrame = CFrame.new(pos), Color = hotOf(color), Transparency = 0.2 }, 0.4)
	tween(core, 0.14, { Size = Vector3.one * (3 * size), Transparency = 1 })
	local halo = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * (2 * size), CFrame = CFrame.new(pos), Color = color, Transparency = 0.55 }, 0.5)
	halo.Material = Enum.Material.ForceField
	tween(halo, 0.28, { Size = Vector3.one * (6 * size), Transparency = 1 })
	if not V.low() then
		local l = Instance.new("PointLight")
		l.Color = color l.Brightness = 4 + 2 * size l.Range = math.clamp(10 * size, 8, 40) l.Shadows = false
		l.Parent = core
		tween(l, 0.3, { Brightness = 0 })
	end
	return core
end)

V.ring = wr(function(pos, radius, color, opts)
	if not okPos(pos) then return end
	opts = opts or {}
	radius = math.clamp(radius or 4, 0.5, 60)
	local cf = opts.cf
	if not cf and typeof(opts.normal) == "Vector3" and opts.normal.Magnitude > 0.01 then
		cf = lookAt(pos, opts.normal) * CFrame.Angles(math.rad(90), 0, 0)
	end
	cf = cf or CFrame.new(pos)
	local dur = opts.dur or 0.35
	local thick = opts.thick or 0.35
	local lab = labfx()
	local m
	if lab and lab.mesh then
		m = lab.mesh("Ring", Vector3.new(radius * 0.5, thick, radius * 0.5), cf, color or WHITE, opts.t0 or 0.05)
		Debris:AddItem(m, dur + 0.1)
	else -- no lab mesh: a thin neon disc (cylinder lying flat)
		m = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(thick * 0.3, radius * 0.5, radius * 0.5), CFrame = cf * CFrame.Angles(0, 0, math.rad(90)), Color = color or WHITE, Transparency = 0.3 }, dur + 0.1)
	end
	tween(m, dur, { Size = Vector3.new(radius * 2, thick * 0.3, radius * 2), Transparency = 1 }, Enum.EasingStyle.Quart)
	return m
end)

V.burst = wr(function(pos, color, size, opts)
	if not okPos(pos) then return end
	opts = opts or {}
	size = math.clamp(size or 1, 0.2, 5)
	color = color or WHITE
	local hot = opts.hot or hotOf(color)
	local E = opts.E or budget()
	local h = holder(cfAt(pos, opts.dir), 1.4)
	local cone = opts.dir and (opts.spread or 50) or 180
	emit(h, E, { tex = "spark", n = 14 * size, color = hot, color2 = color, size = 0.55 * size, speed = 38 * size, life = 0.32, spread = cone, drag = 7 })
	emit(h, E, { tex = "glow", n = 6 * size, color = color, size = 1.5 * size, speed = 10 * size, life = 0.26, spread = 180, drag = 9, t0 = 0.1 })
	emit(h, E, { tex = "streak", n = 7 * size, color = hot, color2 = color, size = 1.1 * size, speed = 50 * size, life = 0.22, spread = cone, drag = 10,
		orient = Enum.ParticleOrientation.VelocityParallel })
	return h
end)

V.sparks = wr(function(pos, color, n, dir, opts)
	if not okPos(pos) then return end
	opts = opts or {}
	color = color or Color3.fromRGB(255, 200, 90)
	local E = opts.E or budget()
	local h = holder(cfAt(pos, dir or Vector3.new(0, 1, 0)), 2)
	emit(h, E, { tex = "spark", n = n or 12, color = hotOf(color), color2 = color, size = opts.size or 0.35, speed = opts.speed or 34, life = opts.life or 0.7,
		spread = dir and (opts.spread or 60) or 75, drag = 1.5, accel = Vector3.new(0, -60, 0), orient = Enum.ParticleOrientation.VelocityParallel,
		squash = { NumberSequenceKeypoint.new(0, -1.2), NumberSequenceKeypoint.new(1, -0.6) } })
	return h
end)

V.smoke = wr(function(pos, color, size, opts)
	if not okPos(pos) then return end
	opts = opts or {}
	size = size or 1
	local E = opts.E or budget()
	local h = holder(CFrame.new(pos), 2.2)
	emit(h, E, { tex = "smoke", n = opts.n or 7 * size, color = color or Color3.fromRGB(200, 200, 205), size = 2.4 * size, size1 = 4 * size, speed = 9 * size, life = opts.life or 1.1,
		spread = 180, drag = 4, accel = Vector3.new(0, 5, 0), light = 0, t0 = 0.35, rot = 40 })
	return h
end)

V.debris = wr(function(pos, color, n, size, opts)
	if not okPos(pos) or V.low() then return end
	opts = opts or {}
	n = math.clamp(math.floor(n or 6), 0, mobile and 6 or 10)
	n = math.min(n, (mobile and 12 or 28) - (stats.chunks or 0)) -- live chunks cap across all effects
	if n <= 0 then return end
	stats.chunks = (stats.chunks or 0) + n
	task.delay(1.3, function() stats.chunks = math.max(0, (stats.chunks or 0) - n) end)
	size = size or 0.45
	local made = {}
	for i = 1, n do
		local s = size * (0.6 + math.random() * 0.7)
		local p = part({ Size = Vector3.new(s, s, s), CFrame = CFrame.new(pos + Vector3.new(math.random() - 0.5, 0.3, math.random() - 0.5)) * CFrame.Angles(math.random() * 6, math.random() * 6, 0),
			Color = (i % 3 == 0) and hotOf(color or WHITE) or (color or WHITE), Material = (i % 2 == 0) and Enum.Material.Neon or Enum.Material.SmoothPlastic, Name = "VFXChunk" }, 1.3)
		p.Anchored = false
		p.Massless = true
		local a = math.random() * math.pi * 2
		local up = (opts.up or 28) * (0.7 + math.random() * 0.5)
		local out = (opts.out or 16) * (0.5 + math.random() * 0.7)
		p.AssemblyLinearVelocity = Vector3.new(math.cos(a) * out, up, math.sin(a) * out)
		p.AssemblyAngularVelocity = Vector3.new(math.random() * 20 - 10, math.random() * 20 - 10, math.random() * 20 - 10)
		task.delay(0.55, function() if p.Parent then tween(p, 0.6, { Transparency = 1, Size = p.Size * 0.3 }) end end)
		table.insert(made, p)
	end
	return made
end)

V.trail = wr(function(target, color, opts)
	opts = opts or {}
	if typeof(target) ~= "Instance" or not target:IsA("BasePart") then return nil end
	if target:FindFirstChild("VFXTrail") then return target.VFXTrail end
	local w = opts.width or 0.6
	local a0 = Instance.new("Attachment") a0.Name = "VFXTrailA" a0.Position = Vector3.new(0, w / 2, 0) a0.Parent = target
	local a1 = Instance.new("Attachment") a1.Name = "VFXTrailB" a1.Position = Vector3.new(0, -w / 2, 0) a1.Parent = target
	local tr = Instance.new("Trail")
	tr.Name = "VFXTrail"
	tr.Attachment0, tr.Attachment1 = a0, a1
	color = color or WHITE
	tr.Color = ColorSequence.new(hotOf(color), color)
	tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.5, 0.45), NumberSequenceKeypoint.new(1, 1) })
	tr.WidthScale = seq(1, 0.05)
	tr.Lifetime = (V.low() and 0.6 or 1) * (opts.life or 0.28)
	tr.LightEmission = 1
	tr.LightInfluence = 0
	tr.FaceCamera = true
	tr.MinLength = 0.05
	tr.Parent = target
	if opts.sparkle ~= false and not V.low() then -- a few glitter specks shed along the path (continuous, so very low rate)
		local pe = Instance.new("ParticleEmitter")
		pe.Name = "VFXTrailSparkle"
		pe.Texture = V.TEX.spark
		pe.Color = ColorSequence.new(hotOf(color), color)
		pe.LightEmission = 1 pe.LightInfluence = 0
		pe.Size = seq(0.35 * (opts.sparkSize or 1), 0)
		pe.Lifetime = NumberRange.new(0.15, 0.3)
		pe.Speed = NumberRange.new(0.5, 2)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Rate = opts.rate or 22 -- at most ~7 alive at once
		pe.Parent = a0
	end
	return tr
end)

V.muzzle = wr(function(pos, dir, color, size)
	if not okPos(pos) then return end
	size = math.clamp(size or 1, 0.2, 4)
	color = color or WHITE
	local E = budget()
	local d = (typeof(dir) == "Vector3" and dir.Magnitude > 0.01) and dir.Unit or Vector3.new(0, 0, -1)
	local h = holder(lookAt(pos, d), 1)
	emit(h, E, { tex = "streak", n = 8 * size, color = hotOf(color), color2 = color, size = 0.9 * size, speed = 40 * size, life = 0.18, spread = 22, drag = 12,
		orient = Enum.ParticleOrientation.VelocityParallel })
	emit(h, E, { tex = "spark", n = 8 * size, color = hotOf(color), color2 = color, size = 0.4 * size, speed = 26 * size, life = 0.25, spread = 35, drag = 6 })
	emit(h, E, { tex = "glow", n = 3, color = color, size = 1.6 * size, speed = 2, life = 0.14, spread = 10 })
	V.ring(pos + d * 0.6, 1.4 * size, color, { normal = d, dur = 0.18, thick = 0.25 })
	if not V.low() then
		local l = Instance.new("PointLight")
		l.Color = color l.Brightness = 3 l.Range = 9 * size l.Shadows = false l.Parent = h
		tween(l, 0.15, { Brightness = 0 })
	end
	return h
end)

V.charge = function(target, color, opts)
	local noop = function() end
	if not isClient or V.off() then return noop end
	opts = opts or {}
	local base, at
	if typeof(target) == "Instance" and target:IsA("Attachment") and target.Parent and target.Parent:IsA("BasePart") then base, at = target.Parent, target.WorldPosition
	elseif typeof(target) == "Instance" and target:IsA("BasePart") then base, at = target, target.Position + (opts.offset or Vector3.zero)
	else return noop end
	color = color or WHITE
	local sz = math.clamp(opts.size or 1, 0.3, 5)
	-- an invisible ball around the point: particles are born on its surface and fly INWARD to the centre (energy sucked in)
	local orb = Instance.new("Part")
	orb.Name = "VFXChargeOrb"
	orb.Shape = Enum.PartType.Ball
	orb.Size = Vector3.one * (3 * sz)
	orb.Transparency = 1
	orb.CanCollide = false orb.CanQuery = false orb.CanTouch = false orb.CastShadow = false orb.Massless = true
	orb.CFrame = CFrame.new(at)
	if base.Anchored then orb.Anchored = true
	else
		orb.Anchored = false
		local wc = Instance.new("WeldConstraint") wc.Part0 = orb wc.Part1 = base wc.Parent = orb
	end
	orb.Parent = V.folder()
	stats.parts += 1
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "VFXCharge"
	pe.Texture = V.TEX.spark
	pe.Color = ColorSequence.new(color, hotOf(color))
	pe.LightEmission = 1 pe.LightInfluence = 0
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12 * sz), NumberSequenceKeypoint.new(0.7, 0.35 * sz), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.1), NumberSequenceKeypoint.new(1, 0.3) })
	pe.Lifetime = NumberRange.new(0.26, 0.3)
	pe.Speed = NumberRange.new(4.8 * sz, 5.4 * sz) -- radius / lifetime: they arrive at the centre as they die
	pe.SpreadAngle = Vector2.new(0, 0)
	pe.Shape = Enum.ParticleEmitterShape.Sphere
	pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	pe.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
	pe.Orientation = Enum.ParticleOrientation.VelocityParallel
	pe.LockedToPart = true
	pe.Rate = V.low() and 14 or 34 -- ~10 alive at once (x2 when full)
	pe.Parent = orb
	local glow = Instance.new("ParticleEmitter")
	glow.Name = "VFXChargeGlow"
	glow.Texture = V.TEX.glow
	glow.Color = ColorSequence.new(color)
	glow.LightEmission = 1 glow.LightInfluence = 0
	glow.Size = seq(0.6 * sz, 1.3 * sz)
	glow.Transparency = seq(0.35, 1)
	glow.Lifetime = NumberRange.new(0.2)
	glow.Speed = NumberRange.new(0)
	glow.Shape = Enum.ParticleEmitterShape.Box
	glow.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	glow.Rate = 10
	glow.LockedToPart = true
	local core = Instance.new("Attachment") core.Name = "VFXChargeCore" core.Parent = orb -- the glow sits at the centre, not over the ball
	glow.Parent = core
	local light
	if not V.low() then
		light = Instance.new("PointLight") light.Color = color light.Brightness = 0.5 light.Range = 6 light.Shadows = false light.Parent = orb
	end
	local t0 = os.clock()
	local done = false
	local function stop(fire)
		if done then return end
		done = true
		pe.Enabled = false glow.Enabled = false
		if light then light.Enabled = false end
		if fire and orb.Parent then V.burst(orb.Position, color, 0.6 * sz) end
		Debris:AddItem(orb, 0.35)
	end
	task.spawn(function() -- it builds: faster and brighter the longer it is held (full at opts.full seconds), gold when full
		local full = math.max(opts.full or 1, 0.05)
		while not done and orb.Parent and base.Parent do
			local k = math.clamp((os.clock() - t0) / full, 0, 1)
			pe.Rate = (V.low() and 14 or 34) * (1 + k)
			if light then light.Brightness = 0.5 + 2.5 * k end
			if k >= 1 and not opts.noFullColor then glow.Color = ColorSequence.new(Color3.fromRGB(255, 215, 90)) end
			if opts.dur and os.clock() - t0 >= opts.dur then break end
			if os.clock() - t0 > 12 then break end -- never leak
			task.wait(0.1)
		end
		stop(false)
	end)
	return stop
end

V.shake = function(intensity, pos, radius)
	if not isClient or V.motionOff() then return false end
	intensity = math.clamp(tonumber(intensity) or 0.4, 0, 1.5)
	if typeof(pos) == "Vector3" then
		local cam = Workspace.CurrentCamera
		local ch = player and player.Character
		local r = ch and ch:FindFirstChild("HumanoidRootPart")
		local from = (r and r.Position) or (cam and cam.Focus.Position)
		if not from then return false end
		local d = (from - pos).Magnitude
		radius = radius or 30
		if d >= radius then return false end
		intensity *= (1 - d / radius)
	end
	if intensity < 0.05 then return false end
	local f = feel()
	if f and f.victimShake then return f.victimShake(intensity) end
	local lab = labfx()
	if lab and lab.shake then lab.shake(intensity, 0.14) return true end
	return false
end

V.sound = function(name, at, vol, pitch)
	if not isClient then return nil end
	local lab = labfx()
	if lab and lab.sound then
		local ok, s = pcall(lab.sound, name, at, vol, pitch)
		return ok and s or nil
	end
	return nil
end

V.hitFeedback = wr(function(model, color, power)
	if typeof(model) ~= "Instance" then return end
	local root = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChildWhichIsA("BasePart")
	if not root then return end
	color = color or WHITE
	local f = feel()
	if f and f.flash and not V.low() then pcall(f.flash, model, WHITE, 0.12) end
	local big = (tonumber(power) or 0) >= 45
	V.ring(root.Position - Vector3.new(0, 0.4, 0), big and 4.2 or 3, color, { dur = 0.25, thick = 0.3 })
	local E = budget()
	local h = holder(CFrame.new(root.Position), 1)
	emit(h, E, { tex = "star", n = big and 10 or 6, color = hotOf(color), color2 = color, size = 0.7, speed = 18, life = 0.35, spread = 180, drag = 6 })
end)

local WEIGHT = {
	light = { size = 0.9, ring = 2.8, shake = 0.15, debris = 0, sparks = 8, rays = 6 },
	medium = { size = 1.2, ring = 4, shake = 0.3, debris = 3, sparks = 12, rays = 8 },
	heavy = { size = 1.55, ring = 5.5, shake = 0.55, debris = 5, sparks = 16, rays = 10 },
	huge = { size = 2, ring = 7.5, shake = 0.8, debris = 7, sparks = 22, rays = 12 },
}
V.WEIGHT = WEIGHT
V.impact = wr(function(pos, color, weight, opts)
	if not okPos(pos) then return end
	opts = opts or {}
	local w = WEIGHT[weight or "medium"] or WEIGHT.medium
	color = color or WHITE
	local E = budget()
	V.flash(pos, color, w.size * 0.5)
	V.rays(pos, color, w.size * 0.8, { E = E, n = w.rays })
	V.burst(pos, color, w.size, { E = E, dir = opts.dir })
	V.ring(pos, w.ring, color, { normal = opts.dir, dur = 0.3, thick = 0.4 })
	if w.sparks > 0 then V.sparks(pos, color, w.sparks * 0.6, opts.dir and opts.dir + Vector3.new(0, 0.6, 0), { E = E }) end
	if w.debris > 0 and opts.debris ~= false then V.debris(pos, opts.debrisColor or color, w.debris, 0.35 + 0.1 * w.size) end
	if opts.shake ~= false then V.shake(w.shake * (opts.shakeMul or 1), pos, opts.shakeRadius or 22) end
end)

V.shockwave = wr(function(pos, radius, color, dir)
	if not okPos(pos) then return end
	radius = radius or 8
	color = color or WHITE
	V.ring(pos, radius, color, { dur = 0.4, thick = 0.6 })
	V.ring(pos + Vector3.new(0, 0.25, 0), radius * 0.6, hotOf(color), { dur = 0.28, thick = 0.35 })
	if typeof(dir) == "Vector3" and dir.Magnitude > 0.01 then
		V.ring(pos + Vector3.new(0, 2, 0), radius * 0.45, color, { normal = dir, dur = 0.3, thick = 0.3 })
	end
	local dome = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * radius * 0.4, CFrame = CFrame.new(pos), Color = color, Transparency = 0.6, Material = Enum.Material.ForceField }, 0.5)
	tween(dome, 0.35, { Size = Vector3.one * radius * 1.6, Transparency = 1 })
end)

V.explosion = wr(function(pos, radius, color, opts)
	if not okPos(pos) then return end
	opts = opts or {}
	radius = math.clamp(radius or 8, 2, 40)
	color = color or Color3.fromRGB(255, 130, 40)
	local s = math.clamp(radius / 8, 0.6, 2.2)
	local E = budget()
	V.flash(pos, color, s * 1.3)
	V.shockwave(pos - Vector3.new(0, opts.groundDrop or 0, 0), radius * 1.1, color)
	local h = holder(CFrame.new(pos), 2.2)
	emit(h, E, { tex = opts.fire == false and "glow" or "fire", n = 14 * s, color = hotOf(color), color2 = color, size = 2.6 * s, size1 = 0.5, speed = 22 * s, life = 0.45, spread = 180, drag = 5, accel = Vector3.new(0, 14, 0) })
	emit(h, E, { tex = "spark", n = 16 * s, color = hotOf(color), color2 = color, size = 0.5, speed = 60 * s, life = 0.5, spread = 180, drag = 3, accel = Vector3.new(0, -40, 0),
		orient = Enum.ParticleOrientation.VelocityParallel })
	emit(h, E, { tex = "smoke", n = 8 * s, color = opts.smoke or Color3.fromRGB(70, 66, 72), size = 3 * s, size1 = 6 * s, speed = 10 * s, life = 1.2, spread = 180, drag = 3, accel = Vector3.new(0, 7, 0), light = 0, t0 = 0.3, rot = 40 })
	if opts.fire ~= false then
		local col = holder(lookAt(pos, Vector3.new(0, 1, 0)), 2)
		emit(col, E, { tex = "fire", n = 8 * s, color = hotOf(color), color2 = color, size = 3 * s, size1 = 1, speed = 26 * s, life = 0.55, spread = 18, drag = 4, accel = Vector3.new(0, 10, 0) })
	end
	V.rays(pos, color, s, { E = E, n = 12 })
	task.delay(0.08, function() V.ring(pos, radius * 1.6, hotOf(color), { dur = 0.45, thick = 0.3 }) end)
	V.debris(pos, opts.debrisColor or color, 6 + math.floor(2 * s), 0.6 * s, { up = 40, out = 22 * s })
	V.shake(opts.shake or (0.5 + 0.3 * s), pos, radius * 3.5)
end)

-- anime impact lines: a few thick bright streaks shooting straight out of the hit point (very readable, cheap)
V.rays = wr(function(pos, color, size, opts)
	if not okPos(pos) then return end
	opts = opts or {}
	size = math.clamp(size or 1, 0.3, 4)
	local E = opts.E or budget()
	local h = holder(cfAt(pos, opts.dir), 0.8)
	emit(h, E, { tex = "streak", n = (opts.n or 9) * math.min(size, 1.6), color = WHITE, color2 = color or WHITE, size = 2.2 * size, size1 = 0.4 * size,
		speed = 70 * size, speedMin = 0.8, life = 0.14, spread = opts.dir and (opts.spread or 70) or 180, drag = 14,
		orient = Enum.ParticleOrientation.VelocityParallel, squash = { NumberSequenceKeypoint.new(0, -2.5), NumberSequenceKeypoint.new(1, -1.2) } })
	return h
end)

-- ground cracks: thin neon lines radiating over the floor from pos that flash and fade (slams, crashes, big landings)
V.cracks = wr(function(pos, radius, color, n)
	if not okPos(pos) then return end
	radius = math.clamp(radius or 6, 1, 30)
	n = math.clamp(n or 7, 3, mobile and 6 or 9)
	color = color or WHITE
	local a0 = math.random() * math.pi * 2
	for i = 1, n do
		local a = a0 + (i / n) * math.pi * 2 + (math.random() - 0.5) * 0.4
		local len = radius * (0.55 + math.random() * 0.45)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local mid = pos + dir * (len / 2) + Vector3.new(0, 0.06, 0)
		local p = part({ Size = Vector3.new(0.22, 0.08, len), CFrame = CFrame.lookAt(mid, mid + dir), Color = hotOf(color), Transparency = 0.05, Name = "VFXCrack" }, 0.9)
		tween(p, 0.12, { Color = color })
		task.delay(0.25, function() if p.Parent then tween(p, 0.5, { Transparency = 1, Size = Vector3.new(0.05, 0.05, len) }) end end)
	end
end)

-- a straight energy beam a -> b (neon core + colour glow) that flashes and thins out
V.beam = wr(function(a, b, color, width, dur)
	if not okPos(a) or not okPos(b) then return end
	local d = (b - a).Magnitude
	if d < 0.05 or d > 600 then return end
	width = width or 0.35
	dur = dur or 0.18
	color = color or WHITE
	local cf = lookAt((a + b) / 2, b - a)
	local core = part({ Size = Vector3.new(width * 0.45, width * 0.45, d), CFrame = cf, Color = hotOf(color), Transparency = 0 }, dur + 0.1)
	local glow = part({ Size = Vector3.new(width * 1.6, width * 1.6, d), CFrame = cf, Color = color, Transparency = 0.45 }, dur + 0.1)
	tween(core, dur, { Size = Vector3.new(0.02, 0.02, d), Transparency = 1 })
	tween(glow, dur, { Size = Vector3.new(0.05, 0.05, d), Transparency = 1 })
	return core
end)

-- a short ground-dust puff + ring where something lands / launches
V.dust = wr(function(pos, color, size)
	if not okPos(pos) then return end
	size = size or 1
	local E = budget()
	local h = holder(lookAt(pos, Vector3.new(0, 1, 0)), 1.6)
	emit(h, E, { tex = "smoke", n = 8 * size, color = color or Color3.fromRGB(220, 215, 205), size = 1.4 * size, size1 = 3 * size, speed = 14 * size, life = 0.7, spread = 85, drag = 6, light = 0, t0 = 0.3, rot = 60 })
	V.ring(pos + Vector3.new(0, 0.1, 0), 3.2 * size, color or WHITE, { dur = 0.3, thick = 0.25 })
end)


-- ===================== feel2 r2 (Nov 2 2026): signature-moment shapes =====================
-- So each item's big moment has its OWN look (not the same burst recoloured): crystal shards, ground spikes, a forked
-- lightning bolt, a comic POW star, an inward vortex, a crescent slash, confetti, bubbles, feathers, a squashy splat and a
-- collapsing ring. Same rules as everything above: client only, never throws, particles budgeted, parts capped
-- (8 on phones / 11 on PC per call, half in low mode), everything removed by Debris within ~1.5 s.
V.VERSION = "ovnB-vfx3-2"
local function pcap(n)
	local c = mobile and n or math.floor(n * 1.4)
	if V.low() then c = math.max(2, math.floor(c * 0.5)) end
	return c
end
V._pcap = pcap
local function camFacing(pos)
	local cam = Workspace.CurrentCamera
	local f = cam and (cam.CFrame.Position - pos) or Vector3.new(0, 0, 1)
	if f.Magnitude < 0.01 then f = Vector3.new(0, 0, 1) end
	return lookAt(pos, f)
end
V.camFacing = camFacing

-- crystal / ice / glass shards flying out and tumbling (FreezeRay, MirrorDecoy, Hookshot clamp)
V.shards = wr(function(pos, color, n, opts)
	if not okPos(pos) then return end
	opts = opts or {}
	color = color or WHITE
	local s = opts.size or 1
	n = math.min(pcap(opts.max or 8), math.max(1, math.floor(n or 8)))
	local mat = opts.glass and Enum.Material.Glass or Enum.Material.Neon
	local a0 = math.random() * math.pi * 2
	for i = 1, n do
		local a = a0 + (i / n) * math.pi * 2 + (math.random() - 0.5) * 0.5
		local dir = Vector3.new(math.cos(a), (opts.up or 0.45) * (0.3 + math.random()), math.sin(a)).Unit
		if typeof(opts.dir) == "Vector3" and opts.dir.Magnitude > 0.01 then dir = (dir * 0.7 + opts.dir.Unit).Unit end
		local len = s * (0.9 + math.random() * 0.9)
		local w = s * (0.16 + math.random() * 0.12)
		local p = part({ Size = Vector3.new(w, w * 0.6, len), CFrame = lookAt(pos, dir), Color = (i % 2 == 0) and hotOf(color) or color,
			Transparency = opts.glass and 0.25 or 0.05, Material = mat, Name = "VFXShard" }, 0.9)
		local fly = (opts.dist or 6) * s * (0.6 + math.random() * 0.6)
		local endPos = pos + dir * fly + Vector3.new(0, -fly * 0.25, 0)
		tween(p, 0.55, { CFrame = lookAt(endPos, dir) * CFrame.Angles(math.random() * 3, math.random() * 3, 0), Transparency = 1, Size = Vector3.new(w * 0.4, w * 0.3, len * 0.5) })
	end
end)

-- crystal spikes erupting out of the floor in a ring, holding a beat, then sinking (FrostAxe, MagmaWrench)
V.spikes = wr(function(pos, color, n, radius, opts)
	if not okPos(pos) then return end
	opts = opts or {}
	color = color or WHITE
	radius = math.clamp(radius or 3, 0.5, 20)
	n = math.min(pcap(opts.max or 7), math.max(1, math.floor(n or 7)))
	local h0 = opts.height or 3.2
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + math.random() * 0.4
		local r = radius * (0.55 + math.random() * 0.45)
		local base = pos + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		local tilt = CFrame.Angles(math.rad(-12 + math.random() * 24), 0, math.rad(-18 + math.random() * 36))
		local hh = h0 * (0.6 + math.random() * 0.6)
		local w = 0.35 + math.random() * 0.35
		local cf0 = CFrame.new(base) * tilt
		local p = part({ Size = Vector3.new(w, 0.1, w), CFrame = cf0, Color = (i % 2 == 0) and hotOf(color) or color, Transparency = 0.1,
			Material = opts.glass and Enum.Material.Glass or Enum.Material.Neon, Name = "VFXSpike" }, 1.3)
		tween(p, 0.09, { Size = Vector3.new(w, hh, w), CFrame = cf0 * CFrame.new(0, hh / 2, 0) }, Enum.EasingStyle.Back)
		task.delay(0.45 + math.random() * 0.1, function()
			if p.Parent then tween(p, 0.35, { Size = Vector3.new(w * 0.4, 0.1, w * 0.4), CFrame = cf0, Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end
		end)
	end
end)

-- a forked lightning bolt a -> b: jagged neon segments that flicker twice and fade (ThunderBat)
V.bolt = wr(function(a, b, color, opts)
	if not okPos(a) or not okPos(b) then return end
	opts = opts or {}
	color = color or Color3.fromRGB(140, 200, 255)
	local d = b - a
	if d.Magnitude < 0.5 or d.Magnitude > 400 then return end
	local segs = math.min(pcap(opts.segs or 7), 9)
	local side = d:Cross(Vector3.new(0, 1, 0))
	if side.Magnitude < 0.01 then side = Vector3.new(1, 0, 0) end
	side = side.Unit
	local side2 = d.Unit:Cross(side).Unit
	local jag = math.min(d.Magnitude * 0.08, 3) * (opts.jag or 1)
	local pts = { a }
	for i = 1, segs - 1 do
		local t = i / segs
		table.insert(pts, a + d * t + side * (math.random() - 0.5) * 2 * jag + side2 * (math.random() - 0.5) * 2 * jag)
	end
	table.insert(pts, b)
	local made = {}
	local w = opts.width or 0.32
	for i = 1, #pts - 1 do
		local p0, p1 = pts[i], pts[i + 1]
		local len = (p1 - p0).Magnitude
		local p = part({ Size = Vector3.new(w, w, len + w), CFrame = lookAt((p0 + p1) / 2, p1 - p0), Color = hotOf(color), Transparency = 0, Name = "VFXBolt" }, 0.6)
		table.insert(made, p)
	end
	-- one short fork off the middle
	if not V.low() and #pts >= 4 then
		local m = pts[math.floor(#pts / 2)]
		local fe = m + (side * (math.random() > 0.5 and 1 or -1) + d.Unit * 0.6).Unit * math.min(d.Magnitude * 0.25, 8)
		local len = (fe - m).Magnitude
		table.insert(made, part({ Size = Vector3.new(w * 0.7, w * 0.7, len), CFrame = lookAt((m + fe) / 2, fe - m), Color = color, Transparency = 0.1, Name = "VFXBolt" }, 0.6))
	end
	task.spawn(function()
		for k = 1, 2 do
			task.wait(0.04)
			for _, p in ipairs(made) do if p.Parent then p.Transparency = 0.85 end end
			task.wait(0.03)
			for _, p in ipairs(made) do if p.Parent then p.Transparency = 0 p.Color = (k == 2) and color or hotOf(color) end end
		end
		for _, p in ipairs(made) do if p.Parent then tween(p, 0.22, { Transparency = 1, Size = Vector3.new(0.05, 0.05, p.Size.Z) }) end end
	end)
end)

-- a comic "POW" star facing the camera: spikes that punch out, spin a little and pop (SpringGlove, BananaPeel, SlamHammer)
V.pow = wr(function(pos, color, size, opts)
	if not okPos(pos) then return end
	opts = opts or {}
	size = math.clamp(size or 1, 0.3, 3)
	color = color or Color3.fromRGB(255, 220, 60)
	local n = math.min(pcap(opts.points or 6), 8)
	local cf = camFacing(pos)
	local a0 = math.random() * math.pi
	for i = 1, n do
		local a = a0 + (i / n) * math.pi * 2
		local len = size * ((i % 2 == 0) and 2.2 or 1.5)
		local dir = cf:VectorToWorldSpace(Vector3.new(math.cos(a), math.sin(a), 0))
		local p = part({ Size = Vector3.new(0.5 * size, 0.12, 0.2), CFrame = lookAt(pos + dir * 0.4 * size, dir), Color = (i % 2 == 0) and color or WHITE, Transparency = 0, Name = "VFXPow" }, 0.6)
		local e = pos + dir * (len * 0.5 + 0.8 * size)
		tween(p, 0.1, { Size = Vector3.new(0.5 * size, 0.12, len), CFrame = lookAt(e, dir) }, Enum.EasingStyle.Back)
		task.delay(0.14, function() if p.Parent then tween(p, 0.2, { Size = Vector3.new(0.05, 0.05, len * 0.3), Transparency = 1, CFrame = lookAt(e + dir * len * 0.4, dir) }) end end)
	end
	local core = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.6 * size, CFrame = CFrame.new(pos), Color = WHITE, Transparency = 0 }, 0.4)
	tween(core, 0.16, { Size = Vector3.one * 2.4 * size, Transparency = 1 })
end)

-- dizzy stars circling a point (a head) for `dur` s (BananaPeel slip, SlamHammer bonk). Tween legs (no per-frame script):
-- each 0.12 s leg re-reads the head, so the ring follows them while they fly.
V.dizzy = wr(function(at, color, dur, opts)
	opts = opts or {}
	local n = math.min(pcap(opts.n or 4), 5)
	dur = math.clamp(dur or 1.2, 0.2, 3)
	local function centre()
		if typeof(at) == "Instance" then return at.Parent and at.Position or nil end
		return okPos(at) and at or nil
	end
	local c0 = centre()
	if not c0 then return end
	local LEG = 0.12
	local legs = math.floor(dur / LEG)
	for i = 1, n do
		local ph = (i / n) * math.pi * 2
		local function spot(c, k) local a = ph + k * LEG * 7 return CFrame.new(c + Vector3.new(math.cos(a) * 1.3, 1.4 + math.sin(k + i) * 0.15, math.sin(a) * 1.3)) end
		local s = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.45, CFrame = spot(c0, 0), Color = (i % 2 == 0) and WHITE or (color or Color3.fromRGB(255, 225, 90)), Transparency = 0, Name = "VFXDizzy" }, dur + 0.5)
		task.spawn(function()
			for k = 1, legs do
				local c = centre()
				if not c or not s.Parent then break end
				tween(s, LEG, { CFrame = spot(c, k) }, Enum.EasingStyle.Linear)
				task.wait(LEG)
			end
			if s.Parent then tween(s, 0.2, { Transparency = 1, Size = Vector3.one * 0.1 }) end
		end)
	end
end)

-- sparks / motes spiralling INTO a point over `dur` s, then (opts.pop ~= false) a dark pop (BlackHoleBomb). Tween legs, no per-frame script.
V.vortex = wr(function(pos, color, radius, dur, opts)
	if not okPos(pos) then return end
	opts = opts or {}
	radius = math.clamp(radius or 8, 1, 40)
	dur = math.clamp(dur or 0.6, 0.15, 3)
	color = color or Color3.fromRGB(150, 90, 255)
	local n = math.min(pcap(opts.n or 7), 10)
	local LEGS = 5
	for i = 1, n do
		local a0 = (i / n) * math.pi * 2
		local r0 = radius * (0.75 + math.random() * 0.35)
		local y0 = (math.random() - 0.3) * radius * 0.35
		local function at(t) local k = 1 - t * t local a = a0 + t * 9 return CFrame.new(pos + Vector3.new(math.cos(a) * r0 * k, y0 * k, math.sin(a) * r0 * k)) end
		local m = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.3, CFrame = at(0), Color = (i % 2 == 0) and hotOf(color) or color, Transparency = 0.1, Name = "VFXMote" }, dur + 0.3)
		task.spawn(function()
			for L = 1, LEGS do
				if not m.Parent then return end
				local t = L / LEGS
				tween(m, dur / LEGS, { CFrame = at(t), Size = Vector3.one * (0.3 + 0.5 * t) }, Enum.EasingStyle.Linear)
				task.wait(dur / LEGS)
			end
			if m.Parent then m:Destroy() end
		end)
	end
	if opts.pop ~= false then
		task.delay(dur, function()
			local core = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 1.2, CFrame = CFrame.new(pos), Color = Color3.fromRGB(12, 6, 24), Transparency = 0, Material = Enum.Material.SmoothPlastic }, 0.6)
			tween(core, 0.25, { Size = Vector3.one * radius * 0.5, Transparency = 1 })
		end)
	end
end)

-- a ring that starts wide and COLLAPSES inward (implosions, gravity wells)
V.collapse = wr(function(pos, radius, color, opts)
	if not okPos(pos) then return end
	opts = opts or {}
	radius = math.clamp(radius or 6, 0.5, 60)
	local dur = opts.dur or 0.4
	local thick = opts.thick or 0.45
	local cf = CFrame.new(pos)
	local lab = labfx()
	local m
	if lab and lab.mesh then
		m = lab.mesh("Ring", Vector3.new(radius * 2, thick, radius * 2), cf, color or WHITE, 0.1)
		Debris:AddItem(m, dur + 0.1)
	else
		m = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(thick * 0.3, radius * 2, radius * 2), CFrame = cf * CFrame.Angles(0, 0, math.rad(90)), Color = color or WHITE, Transparency = 0.3 }, dur + 0.1)
	end
	tween(m, dur, { Size = (lab and lab.mesh) and Vector3.new(0.2, thick * 0.3, 0.2) or Vector3.new(thick * 0.3, 0.2, 0.2), Transparency = 0.6 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	return m
end)

-- a crescent slash: neon arc segments that sweep across in ~0.08 s and fade (WindSword, ShadowKnife, FrostAxe)
V.slash = wr(function(pos, dir, color, size, opts)
	if not okPos(pos) then return end
	opts = opts or {}
	size = math.clamp(size or 1, 0.3, 3)
	color = color or WHITE
	local fwd = (typeof(dir) == "Vector3" and dir.Magnitude > 0.01) and dir.Unit or Vector3.new(0, 0, -1)
	local base = lookAt(pos, fwd) * CFrame.Angles(0, 0, math.rad(opts.roll or (math.random() * 60 - 30)))
	local n = math.min(pcap(opts.segs or 8), 11)
	local R = 3 * size
	local arc = math.rad(opts.arc or 150)
	for i = 1, n do
		local a2 = -arc / 2 + arc * i / n
		local a1 = -arc / 2 + arc * (i - 1) / n
		local p0 = base:PointToWorldSpace(Vector3.new(math.sin(a1) * R, 0, -math.cos(a1) * R + R * 0.6))
		local p1 = base:PointToWorldSpace(Vector3.new(math.sin(a2) * R, 0, -math.cos(a2) * R + R * 0.6))
		local thick = 0.35 * size * math.sin(math.pi * (i - 0.5) / n) + 0.06
		local mid = (p0 + p1) / 2
		local out = (mid - pos)
		out = out.Magnitude > 0.01 and out.Unit or fwd
		task.delay((i - 1) * (0.08 / n), function() -- each segment appears in turn: the sweep
			local seg = part({ Size = Vector3.new(thick, 0.1, (p1 - p0).Magnitude + 0.05), CFrame = lookAt(mid, p1 - p0), Color = hotOf(color), Transparency = 0, Name = "VFXSlash" }, 0.6)
			tween(seg, 0.08, { Color = color })
			task.delay(0.06, function() if seg.Parent then tween(seg, 0.22, { Transparency = 1, CFrame = seg.CFrame + out * 1.2 * size, Size = Vector3.new(0.04, 0.04, seg.Size.Z) }) end end)
		end)
	end
end)

-- confetti: three colours of flakes that burst up and flutter down (FireworkRocket)
V.confetti = wr(function(pos, n, colors)
	if not okPos(pos) then return end
	colors = colors or { Color3.fromRGB(255, 80, 120), Color3.fromRGB(80, 210, 255), Color3.fromRGB(255, 225, 70) }
	local E = budget()
	local h = holder(CFrame.new(pos), 2.2)
	local each = (n or 24) / #colors
	for _, c in ipairs(colors) do
		emit(h, E, { tex = "glow", n = each, color = c, size = 0.45, size1 = 0.35, speed = 30, life = 1.6, spread = 180, drag = 2.5, accel = Vector3.new(0, -14, 0), rot = 400, light = 0.6,
			squash = { NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(0.5, -1.5), NumberSequenceKeypoint.new(1, 1.5) } })
	end
end)

-- soap bubbles that pop out and float up wobbling (BubbleWand, TurboSoda fizz)
V.bubbles = wr(function(pos, color, n, opts)
	if not okPos(pos) then return end
	opts = opts or {}
	local E = opts.E or budget()
	local h = holder(CFrame.new(pos), 2)
	emit(h, E, { tex = "glow", n = n or 12, color = WHITE, color2 = color or Color3.fromRGB(170, 230, 255), size = opts.size or 0.9, size1 = (opts.size or 0.9) * 1.4,
		speed = opts.speed or 12, life = opts.life or 1.1, spread = 180, drag = 3, accel = Vector3.new(0, opts.rise or 6, 0), light = 0.35, t0 = 0.25, rot = 30 })
	emit(h, E, { tex = "spark", n = (n or 12) * 0.5, color = WHITE, size = 0.35, speed = 16, life = 0.3, spread = 180, drag = 8 })
end)

-- feathers drifting down slowly, tumbling (PhoenixFeather)
V.feathers = wr(function(pos, color, n)
	if not okPos(pos) then return end
	local E = budget()
	local h = holder(CFrame.new(pos), 2.6)
	emit(h, E, { tex = "streak", n = n or 8, color = hotOf(color or Color3.fromRGB(255, 150, 60)), color2 = color, size = 0.9, size1 = 0.7, speed = 9, life = 1.8, spread = 180, drag = 4,
		accel = Vector3.new(0, -3, 0), rot = 220, light = 0.7, t0 = 0.1 })
end)

-- a squashy splat on a surface: a disc that slaps out and wobbles, plus droplets (JellyWall, BananaPeel, RubberBall)
V.splat = wr(function(pos, color, size, normal, opts)
	if not okPos(pos) then return end
	opts = opts or {}
	size = math.clamp(size or 1, 0.3, 4)
	color = color or Color3.fromRGB(120, 230, 120)
	local n = (typeof(normal) == "Vector3" and normal.Magnitude > 0.01) and normal.Unit or Vector3.new(0, 1, 0)
	-- cylinder axis (X) along the normal, built explicitly (vfx3: no lookAt special case for a straight-up normal)
	local tq = math.abs(n.Y) < 0.9 and Vector3.new(0, 1, 0) or Vector3.new(1, 0, 0)
	local cf = CFrame.fromMatrix(pos + n * 0.05, n, n:Cross(tq).Unit)
	local disc = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.15, 0.4 * size, 0.4 * size), CFrame = cf, Color = color, Transparency = 0.15,
		Material = opts.mat or Enum.Material.SmoothPlastic, Name = "VFXSplat" }, 1.2)
	tween(disc, 0.12, { Size = Vector3.new(0.12, 3.4 * size, 3.4 * size) }, Enum.EasingStyle.Back)
	task.delay(0.12, function() if disc.Parent then tween(disc, 0.14, { Size = Vector3.new(0.12, 2.6 * size, 2.9 * size) }, Enum.EasingStyle.Sine) end end)
	task.delay(0.3, function() if disc.Parent then tween(disc, 0.6, { Size = Vector3.new(0.05, 2.2 * size, 2.2 * size), Transparency = 1 }) end end)
	local drops = (opts.drops == 0) and 0 or math.min(pcap(opts.drops or 6), 8)
	local side = n:Cross(Vector3.new(0, 1, 0))
	if side.Magnitude < 0.01 then side = Vector3.new(1, 0, 0) end
	side = side.Unit
	local side2 = n:Cross(side).Unit
	for i = 1, drops do
		local a = (i / drops) * math.pi * 2 + math.random() * 0.4
		local out = side * math.cos(a) + side2 * math.sin(a)
		local d = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * (0.35 + math.random() * 0.25) * size, CFrame = CFrame.new(pos + n * 0.3), Color = (i % 2 == 0) and hotOf(color) or color,
			Transparency = 0.1, Material = opts.mat or Enum.Material.SmoothPlastic, Name = "VFXDrop" }, 0.9)
		local mid = pos + n * 1.6 * size + out * 1.8 * size
		local fin = pos + out * 3.2 * size - Vector3.new(0, 1.2 * size, 0)
		tween(d, 0.18, { CFrame = CFrame.new(mid) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		task.delay(0.18, function() if d.Parent then tween(d, 0.3, { CFrame = CFrame.new(fin), Transparency = 1, Size = d.Size * 0.5 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end end)
	end
end)

-- a shield dome that pulses out from a point (Shield block, Wind Sword parry)
V.dome = wr(function(pos, color, size, opts)
	if not okPos(pos) then return end
	opts = opts or {}
	size = math.clamp(size or 1, 0.3, 4)
	local d = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 2 * size, CFrame = CFrame.new(pos), Color = color or WHITE, Transparency = 0.25, Material = Enum.Material.ForceField, Name = "VFXDome" }, 0.7)
	tween(d, 0.35, { Size = Vector3.one * 6.5 * size, Transparency = 1 })
	local hexes = math.min(pcap(opts.n or 6), 8)
	for i = 1, hexes do
		local dir = Vector3.new(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5)
		dir = dir.Magnitude > 0.01 and dir.Unit or Vector3.new(0, 1, 0)
		local p = part({ Size = Vector3.new(0.9, 0.08, 0.9) * size, CFrame = lookAt(pos + dir * 2 * size, dir) * CFrame.Angles(math.rad(90), 0, math.rad(45)), Color = hotOf(color or WHITE), Transparency = 0.1, Name = "VFXHex" }, 0.6)
		tween(p, 0.32, { CFrame = p.CFrame + dir * 1.6 * size, Transparency = 1 })
	end
end)

-- a column of rings rising up (LaunchPad, spring launches)
V.ringColumn = wr(function(pos, color, n, height, opts)
	if not okPos(pos) then return end
	opts = opts or {}
	n = math.min(pcap(n or 4), 5)
	height = height or 10
	for i = 1, n do
		task.delay((i - 1) * 0.05, function()
			local r = (opts.radius or 3) * (1 - (i - 1) * 0.15)
			local m = V.ring(pos + Vector3.new(0, 0.3, 0), r, (i % 2 == 0) and hotOf(color or WHITE) or color, { dur = 0.45, thick = 0.3 })
			if m and m.Parent then
				local cf = m.CFrame
				tween(m, 0.45, { CFrame = cf + Vector3.new(0, height * (0.4 + 0.6 * i / n), 0) })
			end
		end)
	end
end)

return V
