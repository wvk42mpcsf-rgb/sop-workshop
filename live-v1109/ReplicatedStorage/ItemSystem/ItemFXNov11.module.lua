-- ItemFXNov11 (assistant, Nov 11 2026, SOP Test): the polished look + sound for the five Nov 11 item models
-- (Soap Bar, Hover Board, Decoy Duck, Bridge Roll, Rolling Log). Behind ReplicatedStorage.ItemFXNov11 (BoolValue):
-- true = these effects; false = every caller falls back to its own v1044 code, exactly.
-- Called from the item clients (PillarItemsNov9Client, MovementItemsClient, PillarItems11CClient, PillarItems11DClient) and
-- from ItemFXNov11Client (held-item equip pop + idle bob). LOOK + SOUND ONLY: no gameplay value is read or changed here.
-- Built only from textures already in the place (bubble, feather, burst, ring, foam ring, sparkle, puff, glow, streak),
-- plain parts, and the game's own sound library (ItemDefs.Sounds). Short, chunky, sunny: low LightEmission so colours stay
-- clean under the arena's bright light, ZOffset kept small so nothing sits over the damage % tags.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local IS = RS:WaitForChild("ItemSystem")
local FX = require(IS:WaitForChild("LabFX"))

local M = {}
local C = Color3.fromRGB
local WHITE, NAVY, GOLD, PEARL = Color3.new(1, 1, 1), C(30, 42, 74), C(245, 183, 59), C(243, 246, 251)
local AQUA, AQUA2, CYAN, CYANHOT = C(170, 236, 242), C(120, 214, 232), C(54, 214, 231), C(205, 250, 255)
local WOOD, WOOD2, WOODLT, BARK, DUST, DUST2 = C(176, 120, 72), C(140, 92, 56), C(236, 206, 152), C(120, 78, 46), C(244, 234, 214), C(214, 196, 168)
M.TEX = {
	glow = "rbxassetid://115262059642167", streak = "rbxassetid://97065097549905", smoke = "rbxassetid://96133699881625",
	bubble = "rbxassetid://81434648127336", feather = "rbxassetid://93624976240149", burst = "rbxassetid://122297289894991",
	ring = "rbxassetid://96543115647296", star4 = "rbxassetid://99065666106233", softglow = "rbxassetid://92572439839617",
	foamring = "rbxassetid://99331804061302", ripple = "rbxassetid://108341852418180", sparkle = "rbxassetid://112381050041303",
	drop = "rbxassetid://102205518711597",
}
local T = M.TEX
M.stats = { fx = {} }

function M.on()
	local v = RS:FindFirstChild("ItemFXNov11")
	return v ~= nil and v:IsA("BoolValue") and v.Value == true
end
local function low() return FX.lowFx and FX.lowFx() or false end
local function now() return os.clock() end
local function count(k) M.stats.fx[k] = (M.stats.fx[k] or 0) + 1 end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude > 0.05 then return f.Unit end return fb or Vector3.new(0, 0, -1) end
local function sound(name, at, vol, pitch, len) pcall(FX.sound, name, at, vol, pitch, len) end
local function tw(o, t, props, style, dir, rep, rev)
	local x = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out, rep or 0, rev or false), props)
	x:Play()
	return x
end
local function folder() local ok, f = pcall(FX.folder) if ok and f then return f end return Workspace end
local function NS(...)
	local a = { ... }
	if #a == 2 then return NumberSequence.new({ NumberSequenceKeypoint.new(0, a[1]), NumberSequenceKeypoint.new(1, a[2]) }) end
	local k = {}
	for i = 1, #a, 2 do table.insert(k, NumberSequenceKeypoint.new(a[i], a[i + 1])) end
	return NumberSequence.new(k)
end
local function CS(a, b) return ColorSequence.new(a, b or a) end
local function P(props)
	local p = Instance.new("Part")
	p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	local ball = props.Shape == Enum.PartType.Ball
	for k, v in pairs(props) do if k ~= "Parent" and not (ball and k == "Shape") then p[k] = v end end
	if ball then local sm = Instance.new("SpecialMesh") sm.MeshType = Enum.MeshType.Sphere sm.Parent = p end
	p.Parent = props.Parent or folder()
	return p
end
M.P = P

-- one particle emitter, configured from a small table; emits n at once (or keeps a rate when o.rate is given)
local function emitter(parent, o)
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = o.tex or T.glow
	pe.Color = o.cs or CS(o.c1 or WHITE, o.c2 or o.c1 or WHITE)
	pe.LightEmission = o.light or 0
	pe.LightInfluence = o.inf or 0
	pe.Size = o.size or NS(o.s0 or 1, o.s1 or 0)
	pe.Transparency = o.tr or NS(o.t0 or 0, 1)
	local life = o.life or 0.5
	pe.Lifetime = NumberRange.new(life * 0.7, life * 1.3)
	local sp = o.speed or 10
	pe.Speed = NumberRange.new(sp * (o.spMin or 0.45), sp)
	pe.SpreadAngle = Vector2.new(o.spread or 180, o.spread or 180)
	pe.Acceleration = o.accel or Vector3.zero
	pe.Drag = o.drag or 3
	pe.Rotation = o.rot or NumberRange.new(0, 360)
	pe.RotSpeed = o.rotSpeed or NumberRange.new(-120, 120)
	pe.EmissionDirection = o.dir or Enum.NormalId.Top
	pe.ZOffset = o.z or 0.3
	if o.orient then pe.Orientation = o.orient end
	if o.squash then pe.Squash = o.squash end
	if o.locked then pe.LockedToPart = true end
	if o.shape then pe.Shape = o.shape end
	pe.Rate = 0
	pe.Enabled = false
	pe.Parent = parent
	if o.rate then pe.Rate = low() and o.rate * 0.4 or o.rate pe.Enabled = true end
	return pe
end
M.emitter = emitter
-- a one-shot burst at a point (Vector3 or CFrame)
local function burst(at, o)
	o = o or {}
	local n = o.n or 10
	if low() then n = math.max(1, math.ceil(n * 0.4)) end
	local a = Instance.new("Attachment")
	if typeof(at) == "CFrame" then a.WorldCFrame = at else a.WorldPosition = at end
	a.Parent = Workspace.Terrain
	local pe = emitter(a, o)
	if n > 0 then pe:Emit(n) end
	Debris:AddItem(a, (o.life or 0.5) * 1.4 + 0.3)
	return a
end
M.burst = burst
-- a flat textured ring on the ground that grows and fades (one particle, so it is always round and soft-edged)
local function groundRing(pos, o)
	o = o or {}
	local a = Instance.new("Attachment")
	a.WorldPosition = pos + Vector3.new(0, 0.12, 0)
	a.Parent = Workspace.Terrain
	local pe = emitter(a, { tex = o.tex or T.ring, c1 = o.c or WHITE, size = NS(0, o.r0 or 1, 1, o.r1 or 6), tr = NS(0, o.t0 or 0.15, 0.6, o.t0 and math.min(1, o.t0 + 0.25) or 0.4, 1, 1),
		life = o.life or 0.35, speed = 0, spread = 0, drag = 0, rot = NumberRange.new(0, 360), rotSpeed = NumberRange.new(0, 0), light = o.light or 0, z = 0 })
	pe.Lifetime = NumberRange.new(o.life or 0.35)
	pe.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	pe.Speed = NumberRange.new(0.001)
	pe.EmissionDirection = Enum.NormalId.Top
	pe.SpreadAngle = Vector2.new(0, 0)
	pe:Emit(1)
	Debris:AddItem(a, (o.life or 0.35) + 0.3)
end
M.groundRing = groundRing
local function light(pos, color, bright, range, dur)
	local a = Instance.new("Attachment")
	a.WorldPosition = pos
	a.Parent = Workspace.Terrain
	local l = Instance.new("PointLight")
	l.Color = color l.Brightness = bright l.Range = range l.Shadows = false
	l.Parent = a
	tw(l, dur, { Brightness = 0 })
	Debris:AddItem(a, dur + 0.05)
end
M.light = light
-- a puff of chunky cartoon dust (the place's puff texture), soft and sunlit
local function dust(pos, k, c1, c2, n)
	k = k or 1
	burst(pos, { tex = T.smoke, c1 = c1 or DUST, c2 = c2 or DUST2, n = n or 6, size = NS(0, 1.2 * k, 0.4, 2.6 * k, 1, 3.4 * k), tr = NS(0, 0.15, 0.6, 0.45, 1, 1),
		life = 0.65, speed = 9 * k, spread = 75, drag = 4, accel = Vector3.new(0, 3, 0), inf = 0.35, rotSpeed = NumberRange.new(-40, 40), z = 0 })
end
M.dust = dust
-- small wood chips: a few tiny local parts tossed by physics (client-only, gone in under a second)
local chipsAlive = 0
local function chips(pos, dir, n, color)
	if low() then n = math.ceil(n * 0.4) end
	for _ = 1, n do
		if chipsAlive > 24 then return end
		chipsAlive += 1
		local s = 0.18 + math.random() * 0.22
		local p = Instance.new("Part")
		p.Size = Vector3.new(s * 1.8, s * 0.5, s)
		p.Color = (math.random() < 0.5) and (color or WOOD) or WOODLT
		p.Material = Enum.Material.SmoothPlastic
		p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false p.Massless = true
		p.CFrame = CFrame.new(pos) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
		p.Parent = folder()
		local side = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 14
		p.AssemblyLinearVelocity = (dir or Vector3.zero) * 6 + side + Vector3.new(0, 14 + math.random() * 10, 0)
		p.AssemblyAngularVelocity = Vector3.new(math.random(-15, 15), math.random(-15, 15), math.random(-15, 15))
		task.delay(0.55, function() if p.Parent then tw(p, 0.2, { Transparency = 1, Size = p.Size * 0.4 }) end end)
		task.delay(0.8, function() chipsAlive -= 1 if p.Parent then p:Destroy() end end)
	end
end
M.chips = chips
local function sparkles(pos, c, n, r)
	burst(pos, { tex = T.star4, c1 = WHITE, c2 = c or GOLD, n = n or 5, size = NS(0, 0.2, 0.25, (r or 1) * 0.9, 1, 0), tr = NS(0, 0, 0.7, 0.1, 1, 1), life = 0.45, speed = 9 * (r or 1), spread = 180, drag = 5, rotSpeed = NumberRange.new(-60, 60), light = 0.15, z = 0.4 })
end
M.sparkles = sparkles

-- ===================== SOAP BAR =====================
-- held -> thrown: a spinning soap with a stream of real-looking bubbles and a soft aqua glint behind it; on landing a sudsy
-- splash (bubbles + foam puffs + a foam ring) and a squishy squeak. The soapy pillar: a glossy aqua puddle with a foam rim
-- that wobbles, bubbles rising off it, a sparkle glint now and then; it blinks out at the end.
local function soapMesh()
	local lib = RS:FindFirstChild("N9Meshes")
	local src = lib and lib:FindFirstChild("soap")
	if src and src:IsA("MeshPart") then
		local ok, m = pcall(function() return src:Clone() end)
		if ok and m then
			m.Anchored = true m.CanCollide = false m.CanQuery = false m.CanTouch = false m.CastShadow = false
			m.Parent = folder()
			return m, src:GetAttribute("Off") or Vector3.zero
		end
	end
	local p = P({ Size = Vector3.new(1.5, 0.9, 1.1), Color = AQUA, Shape = Enum.PartType.Ball })
	return p, Vector3.zero
end
function M.soapThrow(char, from, land, Tt)
	count("soapThrow")
	local bar, off = soapMesh()
	local s0 = bar.Size
	local g = Workspace.Gravity
	local v0 = Vector3.new((land.X - from.X) / Tt, (land.Y + 0.6 - from.Y + 0.5 * g * Tt * Tt) / Tt, (land.Z - from.Z) / Tt)
	local t0 = now()
	local me = char == Players.LocalPlayer.Character
	sound("Throw", from, me and 0.7 or 0.9, 1.15)
	sound("Squeak", from, 0.35, 1.5)
	-- bubbles stream off the bar (LockedToPart off, so they hang in the air behind it)
	local a = Instance.new("Attachment") a.Parent = bar
	local trailBub = emitter(a, { tex = T.bubble, c1 = WHITE, c2 = AQUA, size = NS(0, 0.25, 0.3, 0.55, 1, 0.1), tr = NS(0, 0.05, 0.75, 0.15, 1, 1), life = 0.55, speed = 2.5, spread = 180, drag = 2,
		accel = Vector3.new(0, 3, 0), rotSpeed = NumberRange.new(-30, 30), rate = 26, z = 0.2 })
	local a2 = Instance.new("Attachment") a2.Parent = bar
	local glint = emitter(a2, { tex = T.softglow, c1 = AQUA, size = NS(1.5, 0.5), tr = NS(0.55, 1), life = 0.18, speed = 0, spread = 0, rate = 30, light = 0.25, z = -0.2 })
	burst(from, { tex = T.bubble, c1 = WHITE, c2 = AQUA, n = 5, size = NS(0, 0.3, 0.4, 0.5, 1, 0.1), tr = NS(0, 0.05, 0.8, 0.2, 1, 1), life = 0.45, speed = 8, spread = 60, drag = 3 })
	local cn
	cn = RunService.RenderStepped:Connect(function()
		local t = math.min(now() - t0, Tt)
		local p = from + v0 * t - Vector3.new(0, 0.5 * g * t * t, 0)
		local k = t / Tt
		-- squash-and-stretch along the flight: stretched leaving the hand, round at the top, stretched again coming down
		local st = 1 + 0.18 * math.abs(math.cos(k * math.pi))
		bar.Size = Vector3.new(s0.X * st, s0.Y / st, s0.Z / math.sqrt(st))
		bar.CFrame = CFrame.new(p) * CFrame.Angles(t * 13, t * 8, 0) * CFrame.new(off) * CFrame.Angles(0, math.pi, 0)
		if now() - t0 >= Tt then
			cn:Disconnect()
			trailBub.Enabled = false glint.Enabled = false
			bar.Transparency = 1
			a.Parent = Workspace.Terrain a.WorldPosition = p a2:Destroy()
			Debris:AddItem(a, 1)
			Debris:AddItem(bar, 0.05)
			M.soapSplash(land)
		end
	end)
end
function M.soapSplash(land)
	local at = land + Vector3.new(0, 0.4, 0)
	sound("Splat", land, 0.85, 1.25)
	sound("Bubbles", land, 0.9, 1.1)
	burst(at, { tex = T.bubble, c1 = WHITE, c2 = AQUA, n = 16, size = NS(0, 0.35, 0.25, 0.9, 1, 0.2), tr = NS(0, 0, 0.8, 0.2, 1, 1), life = 0.8, speed = 22, spread = 70, drag = 4, accel = Vector3.new(0, -10, 0), rotSpeed = NumberRange.new(-30, 30) })
	burst(at, { tex = T.smoke, c1 = WHITE, c2 = AQUA, n = 7, size = NS(0, 1.0, 0.35, 2.4, 1, 2.8), tr = NS(0, 0.05, 0.6, 0.35, 1, 1), life = 0.5, speed = 14, spread = 85, drag = 6, inf = 0.2, rotSpeed = NumberRange.new(-40, 40) })
	groundRing(land, { tex = T.foamring, c = WHITE, r0 = 2, r1 = 9, life = 0.45 })
	sparkles(at + Vector3.new(0, 0.6, 0), AQUA, 4, 1.1)
end
local soapFx = {}
function M.soap(model, center, r, life)
	count("soap")
	if soapFx[model] then soapFx[model]() end
	local top = center + Vector3.new(0, 0.09, 0)
	local rr = math.max(2, r - 0.6)
	local dead = false
	local parts = {}
	-- the puddle: a pale aqua film + a glossy sheen on top (it catches the sun), wiped open from the middle
	local disc = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.14, 2, 2), CFrame = CFrame.new(top) * CFrame.Angles(0, 0, math.rad(90)), Color = C(214, 246, 250), Material = Enum.Material.SmoothPlastic, Transparency = 0.32, Reflectance = 0.15 })
	local gloss = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.16, 1.6, 1.6), CFrame = CFrame.new(top + Vector3.new(0, 0.02, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = WHITE, Material = Enum.Material.Glass, Transparency = 0.55, Reflectance = 0.3 })
	table.insert(parts, disc) table.insert(parts, gloss)
	tw(disc, 0.35, { Size = Vector3.new(0.14, rr * 2, rr * 2) }, Enum.EasingStyle.Back)
	tw(gloss, 0.4, { Size = Vector3.new(0.16, rr * 1.7, rr * 1.7) }, Enum.EasingStyle.Back)
	-- the foam rim: chunky white suds blobs around the edge (they bounce in, then breathe gently)
	local n = low() and 8 or 14
	for k = 1, n do
		local ang = k / n * math.pi * 2 + math.random() * 0.2
		local q = center + Vector3.new(math.cos(ang) * (rr - 0.4), 0.35, math.sin(ang) * (rr - 0.4))
		local s = 0.9 + math.random() * 0.7
		local b = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.1, 0.1, 0.1), CFrame = CFrame.new(q), Color = (k % 3 == 0) and C(226, 248, 252) or WHITE, Material = Enum.Material.SmoothPlastic })
		table.insert(parts, b)
		task.delay(k * 0.012, function()
			if dead then return end
			tw(b, 0.35, { Size = Vector3.new(1.9, 1.05, 1.9) * s }, Enum.EasingStyle.Back).Completed:Connect(function()
				if dead then return end
				tw(b, 0.9 + math.random() * 0.4, { Size = Vector3.new(1.7, 1.2, 1.7) * s }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
			end)
		end)
	end
	-- bubbles rising off the puddle + a sparkle glint now and then
	local emitPart = P({ Size = Vector3.new(rr * 1.6, 0.1, rr * 1.6), CFrame = CFrame.new(top + Vector3.new(0, 0.25, 0)), Transparency = 1 })
	table.insert(parts, emitPart)
	local bub = emitter(emitPart, { tex = T.bubble, c1 = WHITE, c2 = AQUA, size = NS(0, 0.15, 0.2, 0.6, 0.85, 0.75, 1, 0), tr = NS(0, 0.05, 0.85, 0.15, 1, 1), life = 1.3, speed = 2.2, spread = 25, drag = 0.6,
		accel = Vector3.new(0, 2.2, 0), rotSpeed = NumberRange.new(-20, 20), rate = 9, z = 0.1 })
	local glints = emitter(emitPart, { tex = T.star4, c1 = WHITE, size = NS(0, 0, 0.5, 0.7, 1, 0), tr = NS(0, 0), life = 0.35, speed = 0, spread = 0, rate = 2.5, rotSpeed = NumberRange.new(0, 0), z = 0.2 })
	sound("Bubbles", center, 1.1, 0.85)
	groundRing(center, { tex = T.ripple, c = WHITE, r0 = 2, r1 = rr * 2.1, life = 0.5, t0 = 0.2 })
	local function stop()
		if dead then return end
		dead = true
		soapFx[model] = nil
		bub.Enabled = false glints.Enabled = false
		for _, x in ipairs(parts) do
			if x ~= emitPart then tw(x, 0.35, { Transparency = 1, Size = x.Size * Vector3.new(1, 0.3, 1) }) end
			Debris:AddItem(x, 1.4)
		end
		burst(center + Vector3.new(0, 0.5, 0), { tex = T.bubble, c1 = WHITE, c2 = AQUA, n = 8, size = NS(0, 0.4, 1, 0), tr = NS(0.1, 1), life = 0.5, speed = 10, spread = 70, drag = 3 })
		sound("BubblePop", center, 0.4, 1.4)
	end
	soapFx[model] = stop
	-- the last 1.2 s: the film blinks so players can see it is about to dry up
	task.delay(math.max(0, life - 1.2), function()
		for k = 1, 6 do
			if dead then return end
			disc.Transparency = (k % 2 == 1) and 0.7 or 0.32
			gloss.Transparency = (k % 2 == 1) and 0.85 or 0.55
			task.wait(0.2)
		end
	end)
	task.delay(life, stop)
end
-- while you slide on soap: a few bubbles + a suds puff at your feet (replaces the generic glow dot)
function M.slide(pos)
	burst(pos, { tex = T.bubble, c1 = WHITE, c2 = AQUA, n = 2, size = NS(0, 0.25, 0.3, 0.45, 1, 0.1), tr = NS(0, 0.1, 0.8, 0.2, 1, 1), life = 0.55, speed = 4, spread = 60, drag = 2, accel = Vector3.new(0, 3, 0) })
end

-- ===================== HOVER BOARD (ridden) =====================
-- the old blue glow rings + cores sat in the middle of the new board's thruster pods (and poked through its sides), so with
-- this switch on they are hidden; each pod gets a clean cyan nozzle glow, a short downward thrust jet and a soft halo; wind
-- streaks + a cyan ribbon trail show speed; hop-on is a burst (ring + puff + sparkles + a brief light), hop-off a puff.
function M.boardRide(m, char, root, dur, parts, glows, shimmer, bm)
	count("boardRide")
	local deck = parts[1] and parts[1].p
	if not deck then return end
	-- hide the old rings/cores and their shimmer
	local hide = {}
	for _, g in ipairs(glows or {}) do hide[g] = true end
	for _, q in ipairs(parts) do if hide[q.p] then q.tr = 1 q.p.Transparency = 1 end end
	for _, pe in ipairs(shimmer or {}) do pe.Enabled = false pe:Destroy() end
	if shimmer then table.clear(shimmer) end
	local lowfx = low()
	local yN = bm and -1.24 or -0.55 -- just under the new mesh's thruster pods (their bottoms sit ~1.2 below the deck line)
	local live = {}
	for _, z in ipairs({ -1.55, 1.55 }) do
		-- nozzle glow disc (rides with the board through the shared parts list)
		local d = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.06, 0.95, 0.95), Color = CYANHOT, Material = Enum.Material.Neon, Transparency = 1, Parent = m })
		table.insert(parts, { p = d, off = CFrame.new(0, yN, z) * CFrame.Angles(0, 0, math.rad(90)), tr = 0.08 })
		local ring2 = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.05, 1.25, 1.25), Color = CYAN, Material = Enum.Material.Neon, Transparency = 1, Parent = m })
		table.insert(parts, { p = ring2, off = CFrame.new(0, yN + 0.02, z) * CFrame.Angles(0, 0, math.rad(90)), tr = 0.45 })
		-- thrust jet: a short soft cone of cyan light pushed straight down, plus a halo (both locked to the nozzle)
		local jet = emitter(d, { tex = T.glow, cs = ColorSequence.new({ ColorSequenceKeypoint.new(0, CYANHOT), ColorSequenceKeypoint.new(1, CYAN) }), size = NS(0, 0.75, 1, 0.1), tr = NS(0, 0.15, 1, 1),
			life = 0.16, speed = 11, spread = 6, drag = 0, light = 0.6, rate = lowfx and 0 or 38, z = 0 })
		jet.EmissionDirection = Enum.NormalId.Left -- the disc's axis points down after the 90 deg turn
		local halo = emitter(d, { tex = T.softglow, c1 = CYAN, size = NS(2.1, 1.6), tr = NS(0.62, 1), life = 0.12, speed = 0, spread = 0, rate = 24, light = 0.35, locked = true, z = -0.3, rotSpeed = NumberRange.new(0, 0) })
		table.insert(live, jet) table.insert(live, halo)
	end
	-- wind streaks (speed lines): a box of space around the rider that leaves short white streaks flying backwards
	local box = P({ Size = Vector3.new(4.5, 3.5, 3), Transparency = 1, Parent = m })
	table.insert(parts, { p = box, off = CFrame.new(0, 2.6, -0.5), tr = 1 })
	local wind = emitter(box, { tex = T.streak, c1 = WHITE, size = NS(0, 0.55, 1, 0.3), tr = NS(0, 1, 0.25, 0.5, 1, 1), life = 0.22, speed = 18, spMin = 0.8, spread = 2, drag = 0, z = 0.1,
		orient = Enum.ParticleOrientation.VelocityParallel, rotSpeed = NumberRange.new(0, 0), rot = NumberRange.new(0, 0) })
	wind.EmissionDirection = Enum.NormalId.Back
	-- cyan ribbon off the tail (one trail, wider and cleaner than the two thin ones)
	local t0a = Instance.new("Attachment") local t1a = Instance.new("Attachment")
	t0a.Parent = deck t1a.Parent = deck
	local tr = Instance.new("Trail")
	tr.Attachment0, tr.Attachment1 = t0a, t1a
	tr.Color = ColorSequence.new(CYANHOT, CYAN)
	tr.Transparency = NS(0, 0.35, 1, 1)
	tr.WidthScale = NS(1, 0.2)
	tr.Lifetime = 0.32 tr.LightEmission = 0.35 tr.LightInfluence = 0 tr.FaceCamera = false tr.MinLength = 0.05
	tr.Enabled = false
	tr.Parent = deck
	-- the trail spans the board's width at its tail (in the deck's own space: the shared loop moves the deck)
	local tailOff
	for _, q in ipairs(parts) do if q.p == deck then tailOff = q.off end end
	local function place()
		local inv = (tailOff or CFrame.new()):Inverse()
		t0a.CFrame = inv * CFrame.new(-0.9, -0.55, 2.7)
		t1a.CFrame = inv * CFrame.new(0.9, -0.55, 2.7)
	end
	place()
	-- hop on
	task.defer(function()
		local p = deck.Position
		groundRing(p - Vector3.new(0, 0.9, 0), { tex = T.ring, c = CYAN, r0 = 1.5, r1 = 10, life = 0.35, light = 0.2 })
		burst(p, { tex = T.smoke, c1 = WHITE, c2 = C(214, 240, 248), n = 6, size = NS(0, 1, 0.4, 2.3, 1, 2.8), tr = NS(0, 0.2, 0.6, 0.5, 1, 1), life = 0.45, speed = 12, spread = 80, drag = 5, inf = 0.2 })
		sparkles(p + Vector3.new(0, 0.6, 0), CYAN, 6, 1.4)
		light(p, CYAN, 3, 12, 0.35)
		sound("Warp", p, 0.45, 1.6)
	end)
	local t0 = now()
	local last = deck.Position
	local cn
	cn = RunService.Heartbeat:Connect(function(dt)
		if not (m.Parent and deck.Parent) then cn:Disconnect() return end
		local t = now() - t0
		local fading = deck.Transparency > 0.5
		local spd = flat(deck.Position - last).Magnitude / math.max(dt, 1 / 240)
		last = deck.Position
		local on = not fading and t > 0.15
		tr.Enabled = on and spd > 8
		wind.Rate = (on and spd > 18 and not lowfx) and math.min(26, (spd - 18) * 1.3) or 0
		wind.Enabled = wind.Rate > 0
		for _, e in ipairs(live) do e.Enabled = on end
	end)
	m.Destroying:Connect(function() if cn then cn:Disconnect() end end)
	-- hop off: a soft puff where the board was (the board's own loop fades it)
	local function off()
		if deck.Parent then
			local p = deck.Position
			burst(p, { tex = T.smoke, c1 = WHITE, c2 = C(214, 240, 248), n = 5, size = NS(0, 0.8, 0.5, 2, 1, 2.4), tr = NS(0, 0.25, 1, 1), life = 0.4, speed = 8, spread = 90, drag = 5, inf = 0.2 })
			sound("Whoosh", p, 0.45, 1.3)
		end
	end
	task.delay((dur or 6) - 0.05, off)
end

-- ===================== DECOY DUCK =====================
-- it plops down with a squash-and-stretch, a puff ring + a few feathers; it wobbles side to side while it stands; when it
-- pops it swells for a beat, then bursts into a comic pop burst, feathers in the duck's colour, confetti-sparkles and a ring.
local ducks = {}
local function duckMesh(m) return m and (m:FindFirstChild("DuckMesh") or m.PrimaryPart) end
local function feathers(at, color, n, k)
	burst(at, { tex = T.feather, cs = ColorSequence.new(WHITE, (color or WHITE):Lerp(WHITE, 0.45)), n = n, size = NS(0, 0.55 * k, 1, 0.45 * k), tr = NS(0, 0, 0.75, 0, 1, 1), life = 1.1, speed = 16 * k, spread = 180, drag = 3.5,
		accel = Vector3.new(0, -6, 0), rotSpeed = NumberRange.new(-160, 160), z = 0.1 })
end
function M.duck(m, spot, Tt)
	count("duck")
	local dm = duckMesh(m)
	sound("Boing", spot, 0.7, 1.05)
	sound("Squeak", spot, 0.9, 0.75)
	groundRing(spot, { tex = T.ring, c = WHITE, r0 = 1, r1 = 8, life = 0.35, t0 = 0.1 })
	dust(spot + Vector3.new(0, 0.4, 0), 0.8, WHITE, DUST, 6)
	local col = dm and dm.Color or GOLD
	feathers(spot + Vector3.new(0, 2.5, 0), col, 4, 1)
	sparkles(spot + Vector3.new(0, 3, 0), GOLD, 4, 1.2)
	if not (dm and dm:IsA("BasePart") and dm.Name == "DuckMesh") then return end
	local base = dm.Size
	local H = base.Y
	local t0 = now()
	local st = { m = m, dm = dm, alive = true, baseCf = dm.CFrame, lastSet = dm.CFrame }
	ducks[m] = st
	local cn
	cn = RunService.RenderStepped:Connect(function()
		if not (m.Parent and dm.Parent and st.alive) then cn:Disconnect() return end
		-- the server moves the duck only when its pillar moves: take its new spot (mesh centre at full height)
		if (dm.CFrame.Position - st.lastSet.Position).Magnitude > 0.002 then st.baseCf = dm.CFrame end
		local t = now() - t0
		local sx, sy = 1, 1
		if t < 0.55 then
			-- drop in: tiny -> stretched -> squashed -> settled (an elastic plop)
			local k = t / 0.55
			local e = 1 - (1 - k) ^ 3
			local w = math.sin(k * math.pi * 2.6) * (1 - k)
			sy = (0.2 + 0.8 * e) * (1 + 0.28 * w)
			sx = (0.2 + 0.8 * e) * (1 - 0.18 * w)
		end
		local u = math.max(0, t - 0.55)
		local wob = (t >= 0.55) and math.sin(u * 4.2) * math.rad(5) * math.min(1, u * 3) or 0
		local br = (t >= 0.55) and (1 + 0.03 * math.sin(u * 8.4)) or 1
		dm.Size = Vector3.new(base.X * sx / math.sqrt(br), base.Y * sy * br, base.Z * sx / math.sqrt(br))
		-- feet stay on the pillar: rock and squash around the bottom, not the middle
		dm.CFrame = st.baseCf * CFrame.new(0, -H / 2, 0) * CFrame.Angles(0, 0, wob) * CFrame.new(0, dm.Size.Y / 2, 0)
		st.lastSet = dm.CFrame
	end)
	st.cn = cn
end
function M.duckPop(m, at, why)
	count("duckPop")
	local st = ducks[m]
	ducks[m] = nil
	local dm = (st and st.dm) or duckMesh(m)
	local col = (dm and dm:IsA("BasePart")) and dm.Color or GOLD
	if st then st.alive = false if st.cn then st.cn:Disconnect() end end
	local big = (why == "bonk" or why == "bee")
	-- a local stand-in swells then vanishes into the pop (the server removes the real one right away)
	if dm and dm:IsA("BasePart") and dm.Name == "DuckMesh" then
		local ok, ghost = pcall(function() return dm:Clone() end)
		if ok and ghost then
			ghost.Anchored = true ghost.CanCollide = false ghost.CanQuery = false ghost.CanTouch = false
			ghost.Parent = folder()
			local s = ghost.Size
			tw(ghost, big and 0.1 or 0.14, { Size = s * Vector3.new(1.18, 1.22, 1.18) }, Enum.EasingStyle.Back)
			task.delay(big and 0.1 or 0.14, function()
				if ghost.Parent then
					tw(ghost, 0.08, { Size = s * 0.2, Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
					Debris:AddItem(ghost, 0.1)
				end
			end)
		end
	end
	local delay = big and 0.1 or 0.14
	task.delay(delay, function()
		if typeof(at) ~= "Vector3" then return end
		local c = at + Vector3.new(0, 1.2, 0)
		if big then
			sound("BubblePop", at, 1.1, 0.8)
			sound("Squeak", at, 0.9, 0.5)
			burst(c, { tex = T.burst, c1 = WHITE, size = NS(0, 1.5, 0.35, 6.5, 1, 7.5), tr = NS(0, 0, 0.55, 0.05, 1, 1), life = 0.22, speed = 0, spread = 0, n = 1, rot = NumberRange.new(-15, 15), rotSpeed = NumberRange.new(0, 0), z = 0 })
			feathers(c, col, 14, 1.25)
			burst(c, { tex = T.star4, cs = ColorSequence.new({ ColorSequenceKeypoint.new(0, GOLD), ColorSequenceKeypoint.new(0.5, C(255, 120, 160)), ColorSequenceKeypoint.new(1, C(90, 180, 255)) }), n = 14,
				size = NS(0, 0.5, 1, 0.2), tr = NS(0, 0, 0.7, 0, 1, 1), life = 0.7, speed = 30, spread = 180, drag = 4, accel = Vector3.new(0, -16, 0), z = 0.2 })
			groundRing(at, { tex = T.ring, c = WHITE, r0 = 2, r1 = 11, life = 0.32 })
			light(c, C(255, 230, 160), 2, 12, 0.25)
		else
			sound("BubblePop", at, 0.75, 1.1)
			feathers(c, col, 8, 1)
			groundRing(at, { tex = T.ring, c = WHITE, r0 = 1.5, r1 = 7, life = 0.3, t0 = 0.2 })
		end
		dust(at + Vector3.new(0, 0.6, 0), 1, WHITE, PEARL, 5)
	end)
end
function M.duckClear() for m, st in pairs(ducks) do st.alive = false if st.cn then st.cn:Disconnect() end ducks[m] = nil end end

-- ===================== BRIDGE ROLL =====================
-- the rolled-up bridge (the item's own model) tumbles out from your pillar to the target and unrolls as it goes: each plank
-- lands with a wood thunk, a dust puff off both edges and a few chips; the rope snaps taut at the far end with a puff and a
-- shine sweep; the planks shiver before they crumble; the crumble is a dusty plank shower.
local function bridgeMesh()
	local lib = RS:FindFirstChild("ItemFXNov11Lib")
	local src = lib and lib:FindFirstChild("BridgeRoll")
	if src and src:IsA("MeshPart") then
		local ok, m = pcall(function() return src:Clone() end)
		if ok and m then m.Anchored = true m.CanCollide = false m.CanQuery = false m.CanTouch = false m.CastShadow = false m.Parent = folder() return m end
	end
	return nil
end
function M.bridge(m, A, B, rollT, life, width)
	count("bridge")
	local span = B - A
	local len = span.Magnitude
	local fwd = span.Unit
	local right = fwd:Cross(Vector3.new(0, 1, 0))
	if right.Magnitude < 0.1 then right = Vector3.new(1, 0, 0) end
	right = right.Unit
	width = width or 7
	sound("Whoosh", A, 0.6, 0.9)
	sound("Chain", A, 0.35, 1.5)
	dust(A + Vector3.new(0, 0.6, 0), 1, DUST, DUST2, 5)
	-- the roll itself
	local roll = bridgeMesh()
	local s0 = roll and roll.Size
	local t0 = now()
	local nSteps = math.max(4, math.min(12, math.ceil(len / 4.2)))
	local done = 0
	local cn
	cn = RunService.RenderStepped:Connect(function()
		local t = now() - t0
		local k = math.clamp(t / rollT, 0, 1)
		if roll then
			local sc = 1.35 - 0.75 * k
			roll.Size = s0 * sc
			local radius = s0.Y * sc * 0.5
			local p = A + span * k + Vector3.new(0, radius + 0.15, 0)
			roll.CFrame = CFrame.fromMatrix(p, right, Vector3.new(0, 1, 0)) * CFrame.Angles(-k * len / math.max(radius, 0.5), 0, 0) * CFrame.Angles(0, math.rad(90), 0)
		end
		while done < math.floor(k * nSteps + 1e-6) do
			done += 1
			local q = A + span * (done / nSteps)
			local side = right * (width / 2)
			dust(q + side + Vector3.new(0, 0.3, 0), 0.6, DUST, DUST2, 2)
			dust(q - side + Vector3.new(0, 0.3, 0), 0.6, DUST, DUST2, 2)
			if done % 2 == 1 then chips(q + Vector3.new(0, 0.4, 0), fwd, 3, WOOD) end
			if done % 2 == 0 or done == nSteps then sound("Drum", q, 0.55, 1.15 + done * 0.05) end
		end
		if k >= 1 then
			cn:Disconnect()
			if roll then
				tw(roll, 0.12, { Size = s0 * 0.1, Transparency = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
				Debris:AddItem(roll, 0.15)
			end
		end
	end)
	task.delay(rollT + 0.05, function()
		-- the rope goes taut: a snap, a puff at the far end, a quick shine sweeping back along the deck
		sound("Whip", B, 0.45, 1.25)
		sound("PowerUp", B, 0.35, 1.5)
		dust(B + Vector3.new(0, 0.6, 0), 1.1, DUST, DUST2, 6)
		sparkles(B + Vector3.new(0, 2.2, 0), GOLD, 5, 1.2)
		local mid = A + span / 2
		local sheen = P({ Size = Vector3.new(width * 0.95, 0.06, 1.2), CFrame = CFrame.lookAt(B + Vector3.new(0, 0.05, 0), B + Vector3.new(0, 0.05, 0) - fwd) , Color = C(255, 236, 190), Material = Enum.Material.Neon, Transparency = 0.45 })
		tw(sheen, 0.32, { CFrame = CFrame.lookAt(A + Vector3.new(0, 0.05, 0), A + Vector3.new(0, 0.05, 0) - fwd), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(sheen, 0.35)
		local _ = mid
	end)
	-- the last 1.5 s: the planks shiver (crumble warning), same timing as before
	task.delay(math.max(0, life - 1.5), function()
		if not m or not m.Parent then return end
		for k = 1, 6 do
			if not m.Parent then return end
			for _, p in ipairs(m:GetChildren()) do if p:IsA("BasePart") and p.Name == "Plank" then p.LocalTransparencyModifier = (k % 2 == 1) and 0.35 or 0 end end
			if k == 1 then sound("Drum", A:Lerp(B, 0.5), 0.35, 0.7) end
			task.wait(0.25)
		end
	end)
end
function M.bridgeBreak(A, B)
	count("bridgeBreak")
	sound("SnowHit", A:Lerp(B, 0.5), 0.9, 0.75)
	sound("BatHit", A:Lerp(B, 0.5), 0.35, 0.65)
	local n = 5
	for k = 0, n do
		local q = A:Lerp(B, k / n)
		dust(q, 1.1, DUST, DUST2, 4)
		if k % 2 == 0 then chips(q, Vector3.zero, 3, WOOD) end
	end
end

-- ===================== ROLLING LOG =====================
-- warning: the shadow stripe plus a low rumble and dust kicking up at the start edge; the log itself is wood (bark body,
-- pale end caps with growth rings and a thin dark rim, like the item model's outline); while it rolls: a rolling thump,
-- a dust cloud dragging behind it, wood chips spitting off, a puff where it drops off the far edge.
function M.logStyle(st)
	count("log")
	local shadow, log, cl, cr = st.parts[1], st.parts[2], st.parts[3], st.parts[4]
	if not (shadow and log and cl and cr) then return end
	local dia = st.dia or 3
	log.Color = C(150, 100, 60) log.Material = Enum.Material.Wood
	shadow.Color = NAVY
	for _, c in ipairs({ cl, cr }) do
		c.Color = WOODLT c.Material = Enum.Material.SmoothPlastic
		c.Size = Vector3.new(0.34, dia * 0.94, dia * 0.94)
		-- growth rings + a dark rim (welded to the cap, so they ride its CFrame)
		local function deco(sz, color, xo)
			local d = P({ Shape = Enum.PartType.Cylinder, Size = sz, Color = color, Transparency = 1, Parent = c })
			d.Anchored = false d.Massless = true
			d.CFrame = c.CFrame * CFrame.new(xo, 0, 0)
			local w = Instance.new("WeldConstraint") w.Part0 = c w.Part1 = d w.Parent = d
			table.insert(st.extra, d)
			return d
		end
		st.extra = st.extra or {}
		deco(Vector3.new(0.3, dia * 1.0, dia * 1.0), C(46, 34, 30), 0)
		deco(Vector3.new(0.38, dia * 0.62, dia * 0.62), C(214, 168, 112), 0)
		deco(Vector3.new(0.4, dia * 0.3, dia * 0.3), C(196, 146, 92), 0)
	end
	-- bark stripes: a few darker rings along the body so the spin reads
	st.extra = st.extra or {}
	local half = st.half or 5
	local nb = math.max(2, math.floor(half * 2 / 3.2))
	for i = 1, nb do
		local x = -half + (i - 0.5) * (half * 2 / nb)
		local b = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.35, dia * 1.03, dia * 1.03), Color = BARK, Material = Enum.Material.Wood, Transparency = 1, Parent = log })
		b.Anchored = false b.Massless = true
		b.CFrame = log.CFrame * CFrame.new(x, 0, 0)
		local w = Instance.new("WeldConstraint") w.Part0 = log w.Part1 = b w.Parent = b
		table.insert(st.extra, b)
	end
	-- dust off the contact line (emits from the moving shadow strip, which does not spin)
	st.dustPe = emitter(shadow, { tex = T.smoke, c1 = DUST, c2 = DUST2, size = NS(0, 1.1, 0.5, 2.6, 1, 3.2), tr = NS(0, 0.3, 0.6, 0.55, 1, 1), life = 0.7, speed = 5, spread = 60, drag = 3,
		accel = Vector3.new(0, 4, 0), inf = 0.35, rotSpeed = NumberRange.new(-40, 40), z = 0 })
	st.n11 = { last = 0, thump = 0, chip = 0, rolled = false, warned = false, ended = false }
	-- watch the log for its whole (short) life: the 11C loop moves the parts, this adds the life around them
	local t0 = now()
	local cn
	cn = RunService.Heartbeat:Connect(function()
		local t = now() - t0
		local s = st.n11
		local gone = not (log.Parent and st.cap and st.cap.Parent)
		if gone or t > (st.warn or 0.8) + (st.time or 4) + 0.3 then
			cn:Disconnect()
			if st.dustPe then st.dustPe.Enabled = false end
			if not s.ended and s.rolled and s.lastPos then
				-- it tumbles off the far edge: one dusty puff + a soft thud where it was last seen
				s.ended = true
				dust(s.lastPos - Vector3.new(0, dia * 0.3, 0), 1.3, DUST, DUST2, 6)
				sound("SnowHit", s.lastPos, 0.5, 0.7)
			end
			for _, x in ipairs(st.extra or {}) do if x.Parent then x:Destroy() end end
			return
		end
		local inRoll = log.Transparency < 0.5
		for _, x in ipairs(st.extra or {}) do x.Transparency = inRoll and 0 or 1 end
		if not inRoll then
			if not s.warned then
				s.warned = true
				sound("Drum", shadow.Position, 0.5, 0.45)
			end
			if t - s.chip > 0.2 then
				s.chip = t
				local edge = shadow.CFrame * CFrame.new((math.random() - 0.5) * shadow.Size.X, 0.2, 0)
				dust(edge.Position, 0.45, DUST, DUST2, 1)
			end
			return
		end
		s.lastPos = log.Position
		if not s.rolled then
			s.rolled = true
			st.dustPe.Rate = low() and 8 or 22 st.dustPe.Enabled = true
			dust(log.Position - Vector3.new(0, dia * 0.4, 0), 1.2, DUST, DUST2, 6)
		end
		if t - s.thump > 0.42 then
			s.thump = t
			sound("Drum", log.Position, 0.45, 0.5 + math.random() * 0.06)
		end
		if t - s.chip > 0.16 then
			s.chip = t
			local q = log.Position - Vector3.new(0, dia * 0.45, 0) + (log.CFrame.RightVector * (math.random() - 0.5) * (st.half or 5) * 1.6)
			chips(q, Vector3.zero, 1, C(150, 100, 60))
		end
	end)
end

M.ready = true
return M
