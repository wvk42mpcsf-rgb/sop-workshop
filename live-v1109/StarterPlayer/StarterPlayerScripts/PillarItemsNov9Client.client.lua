-- PillarItemsNov9Client (assistant, Nov 9 2026 overnight, SOP Test). The client side of the NOV 9 ITEM SET
-- (ReplicatedStorage.ItemSystem.ExtraDefs_Nov9; server SSS.PillarItemsNov9Server). Owner: "the vfx needs to all be
-- insanely good" + hits need IMPACT. This script:
--   * fires the items (LabItemsClient's Lab.ext hooks: click / tap / ITEM button), with aim previews that show exactly what
--     will happen: the pillar you'll land on, the bridge's path, the pad's arc, the soap's pillar, the shockwave's reach;
--   * flies YOUR body when the server launches you (Shockwave Orb, Bounce Pad): an exact arc onto the pillar top;
--   * slides you on a soapy pillar;
--   * draws every effect for everyone (Nov9ItemsFX): shockwave rings, spring glove, fishing line + hook, bubbles, soap foam,
--     bridge dust, pad boing, fort walls; and on every knock: a white hit flash, an impact burst + ring, a streak behind the
--     one sent flying, a big sound, and screen shake + an impact frame for the hitter AND the one hit.
-- Built from parts, built-in shapes, the place's own particle textures and its own sounds; Nov 9 p2: the flying glove,
-- pufferfish, soap bar and the breaching whale use Blender meshes from ReplicatedStorage.N9Meshes (parts are the fallback).
-- Respects Settings: Camera Shake off / Reduced Motion -> no shake; Low Detail / Visual Effects off -> fewer particles.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer

local IS = RS:WaitForChild("ItemSystem")
local Defs = require(IS:WaitForChild("ItemDefs"))
local FX = require(IS:WaitForChild("LabFX"))
local Lab
for _ = 1, 600 do
	Lab = _G.SOPLabClient
	if Lab and Lab.H and Lab.api and Lab.api.send and Lab.ext then break end
	task.wait(0.1)
end
if not (Lab and Lab.api and Lab.api.send and Lab.ext) then warn("[Nov9Client] LabItemsClient is not running") return nil end
local api = Lab.api
local fxEv = RS:WaitForChild("Nov9ItemsFX", 60)
if not fxEv then warn("[Nov9Client] no Nov9ItemsFX") return nil end

local NC = { stats = { sent = 0, fx = {}, flights = 0, slides = 0 } }
_G.SOPItemsNov9Client = NC
-- Nov 11 item VFX switch (RS.ItemFXNov11 = true): the new look for the five Nov 11 items lives in ItemSystem.ItemFXNov11;
-- false (or the module missing) = this script's own v1044 look, unchanged.
NC.n12fx = function() -- Nov 12 item VFX (RS.ItemFXNov12 = true): ItemSystem.ItemFXNov12; false = this script's own look, unchanged
	local v = RS:FindFirstChild("ItemFXNov12")
	if not (v and v:IsA("BoolValue") and v.Value == true) then return nil end
	local mod = IS:FindFirstChild("ItemFXNov12")
	if not mod then return nil end
	local ok, N = pcall(require, mod)
	if ok and type(N) == "table" and N.ready then return N end
	return nil
end
NC.n11fx = function()
	local v = RS:FindFirstChild("ItemFXNov11")
	if not (v and v:IsA("BoolValue") and v.Value == true) then return nil end
	local mod = IS:FindFirstChild("ItemFXNov11")
	if not mod then return nil end
	local ok, N = pcall(require, mod)
	if ok and type(N) == "table" and N.ready then return N end
	return nil
end
local C = Color3.fromRGB
local WHITE, GOLD, NAVY, PEARL = Color3.new(1, 1, 1), C(245, 183, 59), C(30, 42, 74), C(243, 246, 251)
local CYAN, PINK, SKY, RED, WOOD = C(54, 214, 231), C(255, 77, 109), C(150, 220, 255), C(230, 40, 60), C(176, 120, 72)
local COL = {
	ShockwaveOrb = CYAN, BridgeRoll = WOOD, BouncePad = PINK, BoxingGlove = RED,
	BubbleTrap = SKY, SoapBar = C(255, 170, 210), ReelRod = C(61, 139, 255), PopUpFort = GOLD,
	GrapplePlunger = RED, Pufferfish = C(255, 196, 64), PartyBalloon = C(162, 89, 255), WhaleCall = C(61, 139, 255),
}
local TEX = FX.TEX or {}
local function now() return os.clock() end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude > 0.05 then return f.Unit end return fb or Vector3.new(0, 0, -1) end
local function low() return FX.lowFx and FX.lowFx() or false end
local function rootOf(m) return m and m:FindFirstChild("HumanoidRootPart") end
local function myChar() return player.Character end
local function myRoot() return rootOf(player.Character) end
local function isMe(m) return m ~= nil and m == player.Character end
local function sound(name, at, vol, pitch, len) pcall(FX.sound, name, at, vol, pitch, len) end
local function tw(o, t, props, style, dir)
	local x = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	x:Play()
	return x
end
local function fxFolder() return FX.folder() end
local function P(props)
	local p = Instance.new("Part")
	p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	local ball = props.Shape == Enum.PartType.Ball
	for k, v in pairs(props) do if k ~= "Parent" and not (ball and k == "Shape") then p[k] = v end end
	if ball then
		-- a Ball part is always a perfect sphere; a sphere mesh on a block follows Size on every axis (ellipsoids, squash)
		local sm = Instance.new("SpecialMesh")
		sm.MeshType = Enum.MeshType.Sphere
		sm.Parent = p
	end
	p.Parent = props.Parent or fxFolder()
	return p
end
-- Nov 9 p2: Blender meshes (approved uploads) for the effects; each carries Off = its centre from the design origin.
-- The importer turns a mesh 180 deg about Y, so every placement adds CFrame.Angles(0, pi, 0).
local MESHLIB = RS:FindFirstChild("N9Meshes")
local TURN = CFrame.Angles(0, math.pi, 0)
local function meshClone(key, scale)
	local src = MESHLIB and MESHLIB:FindFirstChild(key)
	if not (src and src:IsA("MeshPart")) then return nil end
	local ok, m = pcall(function() return src:Clone() end)
	if not ok or not m then return nil end
	m.Name = "N9Mesh"
	m.Anchored = true m.CanCollide = false m.CanQuery = false m.CanTouch = false m.CastShadow = false
	m.Size = src.Size * (scale or 1)
	m:SetAttribute("K", scale or 1)
	m.Parent = fxFolder()
	return m
end
local function meshAt(m, cf, k)
	local off = m:GetAttribute("Off") or Vector3.zero
	return cf * CFrame.new(off * (k or m:GetAttribute("K") or 1)) * TURN
end
local function NS(a, b) return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b) }) end
-- one particle burst at a point (pos or cf), from the place's own textures
local function burst(pos, o)
	o = o or {}
	local n = o.n or 12
	if low() then n = math.max(1, math.ceil(n * 0.35)) end
	local a = Instance.new("Attachment")
	if o.cf then a.CFrame = o.cf else a.Position = pos end
	a.Parent = Workspace.Terrain
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = o.tex or TEX.glow or ""
	pe.Color = ColorSequence.new(o.c1 or WHITE, o.c2 or o.c1 or WHITE)
	pe.LightEmission = o.light or 0.7
	pe.LightInfluence = 0
	pe.Size = NS(o.s0 or 1, o.s1 or 0)
	pe.Transparency = NS(o.t0 or 0, 1)
	local life = o.life or 0.5
	pe.Lifetime = NumberRange.new(life * 0.7, life * 1.3)
	local sp = o.speed or 30
	pe.Speed = NumberRange.new(sp * 0.45, sp)
	pe.SpreadAngle = Vector2.new(o.spread or 180, o.spread or 180)
	pe.Acceleration = o.accel or Vector3.zero
	pe.Drag = o.drag or 3
	pe.Rotation = NumberRange.new(0, 360)
	pe.RotSpeed = NumberRange.new(-200, 200)
	pe.EmissionDirection = o.dir or Enum.NormalId.Top
	pe.ZOffset = o.z or 0.5
	pe.Rate = 0
	pe.Enabled = false
	pe.Parent = a
	if n > 0 then pe:Emit(n) end
	if not o.keep then Debris:AddItem(a, life * 1.4 + 0.4) end
	return a
end
-- a flat neon ring (thin cylinder) that grows and fades
local function ring(pos, color, r0, r1, dur, cf, thick, mat)
	local c = cf or CFrame.new(pos)
	local p = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(thick or 0.3, r0 * 2, r0 * 2), CFrame = c * CFrame.Angles(0, 0, math.rad(90)), Color = color, Transparency = 0.05, Material = mat or Enum.Material.Neon })
	tw(p, dur, { Size = Vector3.new((thick or 0.3) * 0.4, r1 * 2, r1 * 2), Transparency = 1 })
	Debris:AddItem(p, dur + 0.05)
	return p
end
local function light(pos, color, bright, range, dur)
	local a = Instance.new("Attachment")
	a.Position = pos
	a.Parent = Workspace.Terrain
	local l = Instance.new("PointLight")
	l.Color = color l.Brightness = bright l.Range = range l.Shadows = false
	l.Parent = a
	tw(l, dur, { Brightness = 0 })
	Debris:AddItem(a, dur + 0.05)
end
local function shake(mag, dur) pcall(FX.shake, mag, dur) end
local fovT = 0
local function fovPunch(add, dur)
	local cam = Workspace.CurrentCamera
	if not cam or player:GetAttribute("ReducedMotion") == true or player:GetAttribute("CameraShake") == false then return end -- v97x: + Camera Shake off
	if now() - fovT < 0.25 then return end
	fovT = now()
	local base = cam.FieldOfView
	tw(cam, 0.06, { FieldOfView = math.clamp(base + add, 30, 110) }).Completed:Connect(function()
		tw(cam, dur or 0.25, { FieldOfView = base }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
	end)
end
local function impactFrame(strength, tint)
	local cam = Workspace.CurrentCamera
	if not cam or player:GetAttribute("ReducedMotion") == true or player:GetAttribute("ScreenFlash") == false then return end -- v97x: + Screen Flash off
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "N9Impact"
	cc.Brightness = 0.22 * strength
	cc.Contrast = 0.25 * strength
	cc.Saturation = -0.15 * strength
	cc.TintColor = tint or WHITE
	cc.Parent = cam
	tw(cc, 0.16, { Brightness = 0, Contrast = 0, Saturation = 0, TintColor = WHITE })
	Debris:AddItem(cc, 0.2)
end
local flashes = 0
local function hitFlash(model, color)
	if not model or flashes > 8 then return end
	flashes += 1
	local h = Instance.new("Highlight")
	h.FillColor = color or WHITE
	h.OutlineColor = WHITE
	h.FillTransparency = 0.05
	h.OutlineTransparency = 0
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Adornee = model
	h.Parent = model
	task.delay(0.07, function() tw(h, 0.18, { FillTransparency = 1, OutlineTransparency = 1 }) end)
	task.delay(0.3, function() flashes -= 1 h:Destroy() end)
end
-- a bright streak behind a fighter while they fly (knocked off, or launched)
local function streak(model, color, dur)
	local root = rootOf(model)
	if not root then return end
	local old = root:FindFirstChild("N9Streak") if old then old:Destroy() end
	local f = Instance.new("Folder") f.Name = "N9Streak" f.Parent = root
	local a0 = Instance.new("Attachment") a0.Position = Vector3.new(0, 1.3, 0) a0.Parent = root
	local a1 = Instance.new("Attachment") a1.Position = Vector3.new(0, -1.3, 0) a1.Parent = root
	local tr = Instance.new("Trail")
	tr.Attachment0 = a0 tr.Attachment1 = a1
	tr.Color = ColorSequence.new(WHITE, color)
	tr.Transparency = NS(0.05, 1)
	tr.Lifetime = 0.42
	tr.LightEmission = 0.8
	tr.FaceCamera = true
	tr.MinLength = 0.05
	tr.WidthScale = NS(1, 0.15)
	tr.Parent = f
	a0.Parent = f.Parent a1.Parent = f.Parent
	task.delay(dur, function() tr.Enabled = false end)
	Debris:AddItem(f, dur + 0.6) Debris:AddItem(a0, dur + 0.6) Debris:AddItem(a1, dur + 0.6)
end

-- ===================== pillars (same maths as the server) =====================
local pc, pcT = nil, 0
local function pillars()
	if pc and now() - pcT < 0.5 then return pc end
	local out = {}
	local arena = Workspace:FindFirstChild("Arena")
	if arena then
		for _, m in ipairs(arena:GetChildren()) do
			local cap = m:IsA("Model") and m:FindFirstChild("capital_geom")
			if cap and cap:IsA("BasePart") then
				local c = cap.Position
				local prm = RaycastParams.new()
				prm.FilterType = Enum.RaycastFilterType.Include
				prm.FilterDescendantsInstances = { m }
				local r = Workspace:Raycast(Vector3.new(c.X, c.Y + 120, c.Z), Vector3.new(0, -260, 0), prm)
				local top = r and r.Position.Y or (c.Y + cap.Size.Y / 2)
				table.insert(out, { model = m, center = Vector3.new(c.X, top, c.Z), r = math.min(cap.Size.X, cap.Size.Z) / 2 })
			end
		end
	end
	pc, pcT = out, now()
	return out
end
local function pillarUnder(pos, slack)
	local best, by = nil, -math.huge
	for _, p in ipairs(pillars()) do
		local d = flat(pos - p.center).Magnitude
		if d <= p.r + (slack or 1.5) and pos.Y >= p.center.Y - 3 and p.center.Y > by then best, by = p, p.center.Y end
	end
	return best
end
local function facingPillar(pos, dir, maxD, exclude)
	local f = unitFlat(dir)
	local best, bs = nil, math.huge
	for _, p in ipairs(pillars()) do
		if not exclude or p.model ~= exclude.model then
			local to = flat(p.center - pos)
			local d = to.Magnitude
			if d > p.r * 0.6 and d <= maxD then
				local dot = to.Unit:Dot(f)
				if dot > 0.8 then
					local s = d * (1 + (1 - dot) * 7)
					if s < bs then best, bs = p, s end
				end
			end
		end
	end
	return best
end
local function aimRay()
	local MC = _G.SOPMovementClient
	if MC and MC.aimRay then
		local ok, o, d = pcall(MC.aimRay)
		if ok and typeof(o) == "Vector3" and typeof(d) == "Vector3" then return o, d end
	end
	local cam = Workspace.CurrentCamera
	return cam.CFrame.Position, cam.CFrame.LookVector
end

-- ===================== aim previews (only the holder sees them) =====================
local prev = { parts = {}, shownAt = 0 }
local function prevPart(i, props)
	local p = prev.parts[i]
	if not (p and p.Parent) then
		p = P({ Name = "N9Prev", Transparency = 1, Size = Vector3.new(1, 1, 1) })
		prev.parts[i] = p
	end
	for k, v in pairs(props) do p[k] = v end
	return p
end
local function hidePrev(from)
	for i = from or 1, #prev.parts do local p = prev.parts[i] if p then p.Transparency = 1 end end
end
RunService.Heartbeat:Connect(function() if now() - prev.shownAt > 0.2 then hidePrev(1) end end)
local function circle(startI, center, r, color, segs, transp)
	segs = segs or 24
	local seg = 2 * math.pi * r / segs
	for k = 1, segs do
		local a = (k - 0.5) / segs * math.pi * 2
		local q = center + Vector3.new(math.cos(a) * r, 0.12, math.sin(a) * r)
		prevPart(startI + k - 1, { Shape = Enum.PartType.Block, Size = Vector3.new(0.35, 0.12, seg * 0.62), CFrame = CFrame.lookAt(q, q + Vector3.new(-math.sin(a), 0, math.cos(a))), Color = color, Transparency = transp or 0.25 })
	end
	return startI + segs
end
local function arcDots(startI, from, to, T, color, n)
	local g = Workspace.Gravity
	local v0 = Vector3.new((to.X - from.X) / T, (to.Y - from.Y + 0.5 * g * T * T) / T, (to.Z - from.Z) / T)
	n = n or 16
	for k = 1, n do
		local t = T * k / (n + 1)
		local q = from + v0 * t - Vector3.new(0, 0.5 * g * t * t, 0)
		prevPart(startI + k - 1, { Shape = Enum.PartType.Ball, Size = Vector3.new(0.7, 0.7, 0.7), CFrame = CFrame.new(q), Color = color, Transparency = 0.2 + 0.4 * (k / n) })
	end
	return startI + n
end
local function landingOn(p, from)
	local back = unitFlat(from - p.center, Vector3.new(1, 0, 0))
	return p.center + back * math.min(p.r * 0.25, 6)
end
local function flightT(from, to) return math.clamp(0.6 + flat(to - from).Magnitude / 120, 0.75, 1.9) end
local AIM = {}
AIM.n9_shock = function(c, root)
	local _, dir = aimRay()
	local i = circle(1, root.Position - Vector3.new(0, 2.9, 0), c.def.lab.radius, CYAN, 28, 0.45)
	local under = pillarUnder(root.Position)
	local t = facingPillar(root.Position, dir, c.def.lab.selfRange, under)
	if t then
		local to = landingOn(t, root.Position)
		i = circle(i, to, 3.2, GOLD, 16, 0.1)
		i = arcDots(i, root.Position - Vector3.new(0, 2.5, 0), to + Vector3.new(0, 0.5, 0), flightT(root.Position, to), WHITE, 14)
	end
	hidePrev(i)
end
AIM.n9_bridge = function(c, root)
	local _, dir = aimRay()
	local under = pillarUnder(root.Position, 2)
	local t = facingPillar(root.Position, dir, c.def.lab.range, under)
	if not t then
		local i = circle(1, root.Position - Vector3.new(0, 2.9, 0) + unitFlat(dir) * 6, 1.6, C(200, 80, 80), 10, 0.3)
		hidePrev(i)
		return
	end
	local A = under and (under.center + unitFlat(t.center - under.center) * (under.r - 1.5)) or (root.Position - Vector3.new(0, 3, 0))
	local B = t.center - unitFlat(t.center - A) * (t.r - 1.5)
	local span = B - A
	local n = math.clamp(math.floor(span.Magnitude / 6), 2, 30)
	local fwd = span.Unit
	for k = 1, n do
		local q = A + span * ((k - 0.5) / n) + Vector3.new(0, 0.2, 0)
		prevPart(k, { Shape = Enum.PartType.Block, Size = Vector3.new(c.def.lab.width or 7, 0.15, 2.2), CFrame = CFrame.lookAt(q, q + fwd), Color = (k % 2 == 0) and WHITE or GOLD, Transparency = 0.5 })
	end
	hidePrev(n + 1)
end
AIM.n9_pad = function(c, root)
	local _, dir = aimRay()
	local f = unitFlat(dir, unitFlat(root.CFrame.LookVector))
	local feet = root.Position - Vector3.new(0, 3, 0)
	local spot = feet + f * 5
	local i = circle(1, spot, 3.6, PINK, 16, 0.2)
	local under = pillarUnder(spot + Vector3.new(0, 1, 0), 2)
	local t = facingPillar(spot, f, c.def.lab.range, under)
	if t then
		local to = landingOn(t, spot)
		i = circle(i, to, 3.2, GOLD, 16, 0.1)
		i = arcDots(i, spot + Vector3.new(0, 3, 0), to + Vector3.new(0, 1, 0), flightT(spot, to), WHITE, 18)
	end
	hidePrev(i)
end
AIM.n9_soap = function(c, root)
	local o, d = aimRay()
	local prm = RaycastParams.new()
	prm.FilterType = Enum.RaycastFilterType.Exclude
	prm.FilterDescendantsInstances = { player.Character, fxFolder() }
	local r = Workspace:Raycast(o, d * (c.def.lab.range + 40), prm)
	local pl = r and pillarUnder(r.Position + Vector3.new(0, 0.5, 0), 2)
	if pl then hidePrev(circle(1, pl.center, pl.r - 1, C(255, 170, 210), 32, 0.3)) else hidePrev(1) end
end
AIM.n9_fort = function(c, root)
	hidePrev(circle(1, root.Position - Vector3.new(0, 2.9, 0), c.def.lab.radius, GOLD, 20, 0.35))
end

-- the pillar the aim points at (the ray's pillar, else the one you face)
local function aimPillar(range)
	local o, d = aimRay()
	local root = myRoot()
	if not root then return nil end
	local under = pillarUnder(root.Position, 2)
	local prm = RaycastParams.new()
	prm.FilterType = Enum.RaycastFilterType.Exclude
	prm.FilterDescendantsInstances = { player.Character, fxFolder() }
	local r = Workspace:Raycast(o, d * (range + 40), prm)
	local p = r and pillarUnder(r.Position + Vector3.new(0, 0.5, 0), 2)
	if p and under and p.model == under.model then p = nil end
	return p or facingPillar(root.Position, d, range, under), r and r.Position
end
AIM.n9_grapple = function(c, root)
	local p, hp = aimPillar(c.def.lab.range)
	if not p then hidePrev(circle(1, root.Position - Vector3.new(0, 2.9, 0) + unitFlat(select(2, aimRay())) * 6, 1.6, C(200, 80, 80), 10, 0.3)) return end
	local to = p.center + unitFlat(root.Position - p.center, Vector3.new(1, 0, 0)) * math.max(2, p.r - 5)
	local i = circle(1, to, 3, RED, 16, 0.1)
	local span = (to + Vector3.new(0, 2, 0)) - root.Position
	for k = 1, 10 do
		local q = root.Position + span * (k / 11) + Vector3.new(0, math.sin(k / 11 * math.pi) * math.clamp(span.Magnitude * 0.08, 3, 12), 0)
		i = (function(j) prevPart(j, { Shape = Enum.PartType.Ball, Size = Vector3.new(0.5, 0.5, 0.5), CFrame = CFrame.new(q), Color = WHITE, Transparency = 0.3 }) return j + 1 end)(i)
	end
	hidePrev(i)
end
AIM.n9_puffer = function(c, root)
	local _, d = aimRay()
	local L = c.def.lab
	local start = root.Position + Vector3.new(0, 1.5, 0) + unitFlat(d) * 2 + Vector3.new(0, 0.5, 0)
	local vel = d * L.speed + Vector3.new(0, 18, 0)
	local prm = RaycastParams.new()
	prm.FilterType = Enum.RaycastFilterType.Exclude
	prm.FilterDescendantsInstances = { player.Character, fxFolder() }
	local last, land = start, nil
	local i = 1
	for k = 1, 22 do
		local t = k / 22 * L.maxT
		local p = start + vel * t - Vector3.new(0, 0.5 * L.grav * t * t, 0)
		local r = Workspace:Raycast(last, p - last, prm)
		if r then land = r.Position break end
		if k % 2 == 0 then prevPart(i, { Shape = Enum.PartType.Ball, Size = Vector3.new(0.45, 0.45, 0.45), CFrame = CFrame.new(p), Color = COL.Pufferfish, Transparency = 0.25 }) i += 1 end
		last = p
		land = p
	end
	if land then i = circle(i, land + Vector3.new(0, 0.2, 0), L.radius, COL.Pufferfish, 24, 0.45) end
	hidePrev(i)
end
AIM.n9_balloon = function(c, root)
	local _, d = aimRay()
	local under = pillarUnder(root.Position, 1)
	local t = facingPillar(root.Position, d, c.def.lab.range, under)
	if t then
		local to = landingOn(t, root.Position)
		hidePrev(circle(1, to, 3.2, COL.PartyBalloon, 16, 0.1))
	else hidePrev(1) end
end
AIM.n9_whale = function(c, root)
	local p = aimPillar(c.def.lab.range)
	if p then hidePrev(circle(1, p.center + Vector3.new(0, 0.3, 0), p.r - 0.5, COL.WhaleCall, 32, 0.25)) else hidePrev(1) end
end

-- ===================== firing (the hooks LabItemsClient calls) =====================
local lastGlove = 0
local gloveFx -- (defined below)
local function send(c, extra)
	local origin, dir = aimRay()
	local root = myRoot()
	local a = { phase = "release", dir = dir, origin = origin, pos = root and root.Position or nil }
	if extra then for k, v in pairs(extra) do a[k] = v end end
	NC.stats.sent += 1
	api.send(c.id, a)
end
local function hook(mech, onFire)
	Lab.ext[mech] = {
		fire = function(c)
			local root = myRoot()
			if not root then return end
			pcall(api.playSwing, c)
			if onFire then pcall(onFire, c, root) end
			send(c)
		end,
		aim = function(c, root, ok)
			local f = AIM[mech]
			if f and ok then prev.shownAt = now() pcall(f, c, root) end
		end,
		equip = function() end,
		unequip = function() hidePrev(1) end,
	}
end
hook("n9_shock", function(c) sound("Whoosh", api.handleOf(c.tool), 0.6, 0.7) end)
hook("n9_bridge", function(c) sound("Pickup", api.handleOf(c.tool), 0.8, 0.8) end)
hook("n9_pad", function(c) sound("Pickup", api.handleOf(c.tool), 0.8, 1.0) end)
hook("n9_glove", function(c, root)
	local _, dir = aimRay()
	lastGlove = now()
	if gloveFx then gloveFx(player.Character, unitFlat(dir, unitFlat(root.CFrame.LookVector)), c.tool) end
end)
hook("n9_bubble", function(c) sound("Bubbles", api.handleOf(c.tool), 0.9, 1.2) end)
hook("n9_soap", function(c) sound("Throw", api.handleOf(c.tool), 0.8, 1.1) end)
hook("n9_reel", function(c) sound("Whip", api.handleOf(c.tool), 0.9, 1.0) end)
hook("n9_fort", nil)
hook("n9_grapple", function(c) sound("BowFire", api.handleOf(c.tool), 0.9, 0.8) end)
hook("n9_puffer", function(c) sound("Throw", api.handleOf(c.tool), 0.9, 0.9) end)
hook("n9_balloon", function(c) sound("Squeak", api.handleOf(c.tool), 0.7, 1.3) end)
hook("n9_whale", function(c) sound("Wind", api.handleOf(c.tool), 1.0, 0.45) end)

-- ===================== effects (server -> everyone) =====================
local H = {}
-- Nov 10 (assistant, the owner "Bet do all 3"): the 8 items that all used the plain Pow get their own hit sound, the way the Boxing Glove,
-- Shockwave Orb, Reel Rod and Pop-Up Fort already do: { signature sound, its volume x, its pitch, Pow volume x, Pow pitch }. The Pow
-- stays under every one so a hit is still that same punchy "I hit someone" crack; only the top layer changes. Every sound is one the
-- place already uses (ItemDefs.Sounds, no uploads) and goes through FX.sound -> SOP_SFX, so the sound settings / mute still apply.
-- SWITCH: ReplicatedStorage.ItemHitSoundsNov10 (BoolValue). false = the plain Pow for all 8, as before.
local N10HIT = {
	BridgeRoll = { "Drum", 1.6, 0.8, 0.65, 0.95 }, -- wooden tom thud (plank bridge)
	BouncePad = { "Boing", 1.5, 1.0, 0.65, 1.05 }, -- spring boing
	BubbleTrap = { "Bubbles", 1.2, 1.1, 0.6, 1.1 }, -- bubble burst
	SoapBar = { "Squeak", 1.2, 1.15, 0.65, 1.0 }, -- squeaky-clean slip
	GrapplePlunger = { "Chain", 1.3, 1.1, 0.65, 0.9 }, -- grapple line rattle
	Pufferfish = { "Boom", 1.0, 1.3, 0.6, 0.9 }, -- the puff blast
	PartyBalloon = { "BubblePop", 1.3, 1.0, 0.65, 1.05 }, -- balloon pop
	WhaleCall = { "Splat", 1.2, 0.7, 0.7, 0.75 }, -- big deep water splash
}
local hitSwitch = nil
local function hitSoundsOn()
	if not (hitSwitch and hitSwitch.Parent) then hitSwitch = RS:FindFirstChild("ItemHitSoundsNov10") end
	return hitSwitch ~= nil and hitSwitch:IsA("BoolValue") and hitSwitch.Value == true
end
-- every knock that lands
H.n9hit = function(id, model, pos, ownerId, dir, power, kind)
	local col = COL[id] or WHITE
	local root = rootOf(model)
	local p = root and root.Position or pos
	dir = typeof(dir) == "Vector3" and dir or Vector3.new(0, 0, -1)
	local big = (power or 0) >= 90
	local N12 = NC.n12fx()
	if N12 then
		-- Nov 12: a 1-frame flash, a flare at the contact, a ring squashed along the knock (which way they fly), 3 shards
		N12.flash(model)
		streak(model, col, 1.1)
		pcall(N12.hitLook, model, p, dir, col, big)
	else
	hitFlash(model, WHITE)
	streak(model, col, 1.1)
	local cf = CFrame.lookAt(p, p + dir + Vector3.new(0, 0.35, 0))
	burst(p, { cf = cf, tex = TEX.glow, c1 = WHITE, c2 = col, n = big and 30 or 20, speed = big and 75 or 55, life = 0.38, s0 = 1.3, spread = 40, dir = Enum.NormalId.Front })
	burst(p, { tex = TEX.streak or TEX.glow, c1 = WHITE, c2 = col, n = 10, speed = 45, life = 0.25, s0 = 2.2, spread = 180 })
	burst(p, { tex = TEX.smoke or TEX.glow, c1 = PEARL, c2 = col, n = 8, speed = 14, life = 0.6, s0 = 3, s1 = 5, light = 0.1, t0 = 0.35 })
	ring(p, WHITE, 1, big and 9 or 7, 0.22, CFrame.lookAt(p, p + dir) * CFrame.Angles(math.rad(90), 0, 0), 0.25)
	ring(p, col, 0.6, big and 6 or 5, 0.3, CFrame.lookAt(p, p + dir) * CFrame.Angles(math.rad(90), 0, 0), 0.4)
	light(p, col, 6, 22, 0.3)
	end
	if id == "BoxingGlove" then
		sound("Punch", p, 1.6, 0.9) sound("BatHit", p, 0.9, 1.1) sound("Pow", p, 1.0, 0.85)
	elseif id == "ShockwaveOrb" then
		sound("Pow", p, 1.0, 0.75)
	elseif id == "ReelRod" then
		sound("Sling", p, 1.2, 0.9) sound("Pow", p, 0.7, 1.0)
	elseif id == "PopUpFort" then
		sound("Pan", p, 0.6, 1.2) sound("Pow", p, 0.6, 1.0)
	elseif N10HIT[id] and hitSoundsOn() then
		local L = N10HIT[id]
		sound(L[1], p, L[2], L[3]) sound("Pow", p, L[4], L[5])
	else
		sound("Pow", p, 1.0, 1.0)
	end
	if isMe(model) then
		shake(big and 7 or 5, 0.42)
		fovPunch(12, 0.35)
		impactFrame(1.2, C(255, 228, 228))
		sound("Wind", nil, 0.9, 1.15, 2.2)
	end
	if ownerId == player.UserId and not isMe(model) then
		shake(big and 3.2 or 2.2, 0.18)
		fovPunch(-5, 0.2)
		impactFrame(0.8, WHITE)
		sound("HitMarker", nil, 1.6, 1.0)
		local ch = myChar()
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if hum then pcall(FX.hitstop, hum, 0.07) end
	end
end
H.n9block = function(id, model, pos)
	burst(pos, { tex = TEX.glow, c1 = C(140, 210, 255), c2 = WHITE, n = 18, speed = 30, life = 0.35 })
	ring(pos, C(140, 210, 255), 1, 6, 0.25)
	sound("ShieldBlock", pos, 1.0, 1.0)
end
H.n9refuse = function(id, text)
	NC.lastRefuse = text
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then return end
	local g = pg:FindFirstChild("N9Toast")
	if not g then
		g = Instance.new("ScreenGui") g.Name = "N9Toast" g.ResetOnSpawn = false g.DisplayOrder = 60 g.IgnoreGuiInset = true g.Parent = pg
		local f = Instance.new("Frame") f.Name = "Pill" f.AnchorPoint = Vector2.new(0.5, 1) f.Position = UDim2.new(0.5, 0, 0.78, 0) f.Size = UDim2.fromOffset(260, 40)
		f.BackgroundColor3 = WHITE f.Parent = g
		local cr = Instance.new("UICorner") cr.CornerRadius = UDim.new(1, 0) cr.Parent = f
		local st = Instance.new("UIStroke") st.Color = GOLD st.Thickness = 2 st.Parent = f
		local l = Instance.new("TextLabel") l.Name = "T" l.BackgroundTransparency = 1 l.Size = UDim2.fromScale(1, 1) l.Font = Enum.Font.FredokaOne l.TextScaled = true
		l.TextColor3 = NAVY l.Parent = f
		local pd = Instance.new("UIPadding") pd.PaddingTop = UDim.new(0, 7) pd.PaddingBottom = UDim.new(0, 7) pd.PaddingLeft = UDim.new(0, 14) pd.PaddingRight = UDim.new(0, 14) pd.Parent = l
	end
	local f = g.Pill
	f.T.Text = tostring(text or "Not now!")
	f.Visible = true
	local tok = {}
	NC.toastTok = tok
	task.delay(1.3, function() if NC.toastTok == tok then f.Visible = false end end)
	sound("Squeak", nil, 0.5, 0.8)
end

-- SHOCKWAVE ORB
H.n9shock = function(char, pos, radius)
	local N12 = NC.n12fx()
	if N12 and pcall(N12.shock, char, pos, radius) then
		if isMe(char) then fovPunch(10, 0.35) impactFrame(0.8, C(220, 250, 255)) end
		return
	end
	local g = pos - Vector3.new(0, 2.8, 0)
	sound("Boom", pos, 1.5, 0.75) sound("Thunder", pos, 1.2, 1.3) sound("Wind", pos, 0.9, 0.8)
	ring(g, CYAN, 1, radius * 1.25, 0.38, nil, 0.5)
	task.delay(0.05, function() ring(g + Vector3.new(0, 0.3, 0), WHITE, 1, radius * 1.05, 0.3, nil, 0.25) end)
	task.delay(0.12, function() ring(g + Vector3.new(0, 0.15, 0), CYAN, 1, radius * 0.8, 0.35, nil, 0.8, Enum.Material.ForceField) end)
	local dome = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(3, 3, 3), CFrame = CFrame.new(pos), Color = CYAN, Material = Enum.Material.ForceField, Transparency = 0 })
	tw(dome, 0.35, { Size = Vector3.new(radius * 2.1, radius * 2.1, radius * 2.1), Transparency = 1 })
	Debris:AddItem(dome, 0.4)
	local core = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(4, 4, 4), CFrame = CFrame.new(pos), Color = WHITE, Transparency = 0 })
	tw(core, 0.2, { Size = Vector3.new(9, 9, 9), Transparency = 1 })
	Debris:AddItem(core, 0.25)
	local col = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(60, 3.5, 3.5), CFrame = CFrame.new(g + Vector3.new(0, 30, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = CYAN, Transparency = 0.15 })
	tw(col, 0.3, { Size = Vector3.new(70, 0.2, 0.2), Transparency = 1 })
	Debris:AddItem(col, 0.35)
	burst(g + Vector3.new(0, 0.5, 0), { tex = TEX.smoke or TEX.glow, c1 = PEARL, c2 = C(200, 235, 245), n = 26, speed = 55, life = 0.8, s0 = 3, s1 = 7, light = 0.05, t0 = 0.3, spread = 85, drag = 4 })
	burst(pos, { tex = TEX.glow, c1 = WHITE, c2 = CYAN, n = 40, speed = 85, life = 0.45, s0 = 1.1, spread = 180 })
	burst(pos, { tex = TEX.streak or TEX.glow, c1 = WHITE, c2 = CYAN, n = 16, speed = 70, life = 0.3, s0 = 2.6, spread = 180 })
	light(pos, CYAN, 9, 50, 0.45)
	local r = myRoot()
	if r then
		local d = (r.Position - pos).Magnitude
		if d < 70 then shake(8 * (1 - d / 70) + (isMe(char) and 2 or 0), 0.45) end
		if isMe(char) then fovPunch(14, 0.45) impactFrame(1, C(220, 250, 255)) end
	end
end
H.n9trail = function(char, dur, id)
	streak(char, COL[id] or WHITE, dur or 1)
	local r = rootOf(char)
	if r then sound("Whoosh", r, 1.2, 0.85) end
end

-- BOXING GLOVE: a red glove on a steel spring shoots out of the hand and snaps back
local function buildGlove()
	local m = Instance.new("Model")
	m.Name = "N9GloveFx"
	local gm = meshClone("glovefist", 1.75)
	if gm then gm.Parent = m m.Parent = fxFolder() return m end
	local fist = P({ Name = "Fist", Shape = Enum.PartType.Ball, Size = Vector3.new(2.6, 2.4, 2.8), Color = RED, Material = Enum.Material.SmoothPlastic, Parent = m })
	P({ Name = "Knuckle", Shape = Enum.PartType.Ball, Size = Vector3.new(2.2, 1.4, 1.6), Color = C(245, 70, 85), Material = Enum.Material.SmoothPlastic, Parent = m })
	P({ Name = "Thumb", Shape = Enum.PartType.Ball, Size = Vector3.new(0.9, 1.4, 1.0), Color = RED, Material = Enum.Material.SmoothPlastic, Parent = m })
	P({ Name = "Cuff", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.0, 2.1, 2.1), Color = WHITE, Material = Enum.Material.SmoothPlastic, Parent = m })
	P({ Name = "Band", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.35, 2.2, 2.2), Color = GOLD, Material = Enum.Material.Metal, Parent = m })
	P({ Name = "Shine", Shape = Enum.PartType.Ball, Size = Vector3.new(0.6, 0.35, 0.9), Color = WHITE, Material = Enum.Material.Neon, Transparency = 0.2, Parent = m })
	m.Parent = fxFolder()
	return m
end
local function placeGlove(m, cf)
	local gm = m:FindFirstChild("N9Mesh")
	if gm then gm.CFrame = meshAt(gm, cf) return end
	m.Fist.CFrame = cf
	m.Knuckle.CFrame = cf * CFrame.new(0, 0.35, -0.75)
	m.Thumb.CFrame = cf * CFrame.new(-1.15, -0.15, -0.2) * CFrame.Angles(0, 0, math.rad(-20))
	m.Cuff.CFrame = cf * CFrame.new(0, 0, 1.45) * CFrame.Angles(0, math.rad(90), 0)
	m.Band.CFrame = cf * CFrame.new(0, 0, 1.0) * CFrame.Angles(0, math.rad(90), 0)
	m.Shine.CFrame = cf * CFrame.new(0.55, 0.85, -0.55)
end
gloveFx = function(char, look, tool)
	local root = rootOf(char)
	if not root then return end
	local hand = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm") or root
	local m = buildGlove()
	local coils = {}
	for k = 1, 7 do coils[k] = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.25, 1.1, 1.1), Color = C(205, 212, 224), Material = Enum.Material.Metal, Parent = m }) end
	sound("Whoosh", root, 1.2, 1.2) sound("Boing", root, 0.8, 1.4)
	local reach, t0 = 11, now()
	local OUT, HOLD, BACK = 0.07, 0.07, 0.16
	if tool then for _, p in ipairs(tool:GetDescendants()) do if p:IsA("BasePart") and p.Name ~= "Handle" then p.LocalTransparencyModifier = 1 end end end
	local cn
	cn = RunService.RenderStepped:Connect(function()
		local t = now() - t0
		local s
		if t < OUT then s = t / OUT elseif t < OUT + HOLD then s = 1 elseif t < OUT + HOLD + BACK then s = 1 - (t - OUT - HOLD) / BACK else s = 0 end
		s = math.clamp(s, 0, 1)
		local base = (hand.Parent and hand.Position or root.Position) + look * 0.8
		local tip = base + look * (0.5 + reach * (1 - (1 - s) ^ 3))
		local cf = CFrame.lookAt(tip, tip + look)
		placeGlove(m, cf)
		local span = (tip - base)
		for k, cp in ipairs(coils) do
			local q = base + span * ((k - 0.5) / #coils)
			cp.CFrame = CFrame.lookAt(q, q + look) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(math.rad((k % 2 == 0) and 18 or -18), 0, 0)
			cp.Transparency = s < 0.05 and 1 or 0
		end
		if t > OUT + HOLD + BACK + 0.02 then
			cn:Disconnect()
			m:Destroy()
			if tool then for _, p in ipairs(tool:GetDescendants()) do if p:IsA("BasePart") then p.LocalTransparencyModifier = 0 end end end
		end
	end)
	task.delay(OUT, function()
		local tip = root.Position + look * (reach + 1)
		burst(tip, { cf = CFrame.lookAt(tip, tip + look), tex = TEX.streak or TEX.glow, c1 = WHITE, c2 = RED, n = 8, speed = 35, life = 0.2, s0 = 1.6, spread = 25, dir = Enum.NormalId.Front })
	end)
end
H.n9glove = function(char, look, target)
	if isMe(char) and now() - lastGlove < 0.6 then return end -- (already drawn the moment you clicked)
	local tool = char and char:FindFirstChildOfClass("Tool")
	gloveFx(char, typeof(look) == "Vector3" and look or Vector3.new(0, 0, -1), tool)
end

-- REEL ROD: a gold hook on a white line flies out; on a hit the line goes tight and yanks
local function rodTip(char)
	local t = char and char:FindFirstChildOfClass("Tool")
	local tip = t and t:FindFirstChild("Tip", true)
	if tip and tip:IsA("BasePart") then return tip end
	return (char and (char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm"))) or rootOf(char)
end
local reels = setmetatable({}, { __mode = "k" }) -- SOAK (Nov 10): weak keys, so old characters are not kept in memory after a respawn
H.n9reel = function(char, dir, target, range)
	local tipP = rodTip(char)
	if not tipP then return end
	dir = typeof(dir) == "Vector3" and dir.Unit or Vector3.new(0, 0, -1)
	if not isMe(char) then sound("Whip", tipP, 0.9, 1.0) end
	local hookP = P({ Name = "Hook", Shape = Enum.PartType.Ball, Size = Vector3.new(0.9, 0.9, 0.9), Color = GOLD, Material = Enum.Material.Metal, CFrame = tipP.CFrame })
	local barb = P({ Name = "Barb", Size = Vector3.new(0.25, 0.9, 0.25), Color = C(200, 205, 215), Material = Enum.Material.Metal })
	local a0 = Instance.new("Attachment") a0.Parent = tipP
	local a1 = Instance.new("Attachment") a1.Parent = hookP
	local line = Instance.new("Beam")
	line.Attachment0 = a0 line.Attachment1 = a1 line.Color = ColorSequence.new(WHITE) line.Width0 = 0.12 line.Width1 = 0.12
	line.FaceCamera = true line.LightEmission = 0.4 line.Segments = 12 line.CurveSize0 = 0 line.CurveSize1 = 0 line.Parent = hookP
	local tr = target and rootOf(target)
	local t0 = now()
	local outT = 0.22
	local st = { done = false }
	reels[char] = st
	local cn
	cn = RunService.RenderStepped:Connect(function()
		local t = now() - t0
		local from = tipP.Parent and tipP.Position or hookP.Position
		local pos
		if tr and tr.Parent then
			local s = math.clamp(t / outT, 0, 1)
			pos = from:Lerp(tr.Position, s)
			if s >= 1 then pos = tr.Position + Vector3.new(0, 0.5, 0) end
			line.CurveSize0 = (s < 1) and 2 or 0
		else
			local s = t < outT * 1.6 and (t / (outT * 1.6)) or math.max(0, 1 - (t - outT * 1.6) / 0.25)
			pos = from + dir * (range or 80) * s - Vector3.new(0, 6 * s * s, 0)
			line.CurveSize0 = 3 * s
			if t > outT * 1.6 + 0.25 then st.done = true end
		end
		hookP.CFrame = CFrame.new(pos)
		barb.CFrame = CFrame.new(pos) * CFrame.new(0, -0.55, 0) * CFrame.Angles(0, 0, math.rad(25))
		if t > 1.0 or st.done then
			cn:Disconnect()
			if tr and tr.Parent then burst(hookP.Position, { tex = TEX.glow, c1 = WHITE, c2 = SKY, n = 10, speed = 20, life = 0.3 }) end
			hookP:Destroy() barb:Destroy() a0:Destroy()
		end
	end)
	if tr then
		task.delay(outT, function()
			if not tr.Parent then return end
			sound("Reel", tr, 1.2, 1.25)
			burst(tr.Position, { tex = TEX.glow, c1 = WHITE, c2 = C(61, 139, 255), n = 16, speed = 25, life = 0.35 })
			ring(tr.Position, GOLD, 0.5, 4, 0.2)
			hitFlash(target, C(120, 180, 255))
		end)
	end
end
H.n9reelYank = function(char, target)
	local tr = rootOf(target)
	if tr then
		sound("Chain", tr, 0.9, 1.3)
		local st = reels[char]
		if st then task.delay(0.3, function() st.done = true end) end
	end
end

-- BUBBLE TRAP
local shots = {}
local function bubbleBall(size, transp)
	local b = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(size, size, size), Color = C(205, 240, 255), Material = Enum.Material.Glass, Transparency = transp or 0.45, Reflectance = 0.2 })
	local sheen = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(size * 1.02, size * 1.02, size * 1.02), Color = C(255, 190, 235), Material = Enum.Material.ForceField, Transparency = 0.1 })
	local glint = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(size * 0.22, size * 0.12, size * 0.22), Color = WHITE, Transparency = 0.15 })
	local glint2 = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(size * 0.1, size * 0.06, size * 0.1), Color = WHITE, Transparency = 0.25 })
	return { b, sheen, glint, glint2 }, size
end
local function placeBubble(parts, size, pos, wob)
	local s = size * (wob or 1)
	parts[1].Size = Vector3.new(s, s * (2 - (wob or 1)), s)
	parts[2].Size = parts[1].Size * 1.02
	parts[1].CFrame = CFrame.new(pos)
	parts[2].CFrame = CFrame.new(pos)
	parts[3].CFrame = CFrame.new(pos + Vector3.new(-s * 0.22, s * 0.28, -s * 0.18))
	parts[4].CFrame = CFrame.new(pos + Vector3.new(-s * 0.06, s * 0.36, -s * 0.28))
end
local function popAt(pos, size)
	sound("BubblePop", pos, 1.4, 0.9)
	burst(pos, { tex = TEX.glow, c1 = WHITE, c2 = SKY, n = 34, speed = 38, life = 0.45, s0 = 0.7, accel = Vector3.new(0, -50, 0) })
	ring(pos, C(220, 245, 255), size * 0.4, size * 0.9, 0.22, CFrame.lookAt(pos, pos + (Workspace.CurrentCamera.CFrame.Position - pos)) * CFrame.Angles(math.rad(90), 0, 0), 0.2)
end
H.n9bubbleShot = function(id, char, start, vel, G, maxT)
	local parts, size = bubbleBall(2.6, 0.4)
	local em = burst(start, { n = 0, keep = true })
	local pe = em:FindFirstChildOfClass("ParticleEmitter")
	if pe then pe.Rate = low() and 8 or 30 pe.Enabled = true pe.Color = ColorSequence.new(WHITE, SKY) pe.Size = NS(0.45, 0) pe.Speed = NumberRange.new(1, 3) pe.Lifetime = NumberRange.new(0.4, 0.7) end
	local st = { parts = parts, em = em, t0 = now() }
	shots[id] = st
	if not isMe(char) then sound("Bubbles", start, 0.8, 1.2) end
	st.cn = RunService.RenderStepped:Connect(function()
		local t = now() - st.t0
		local p = start + vel * t - Vector3.new(0, 0.5 * G * t * t, 0)
		placeBubble(parts, size, p, 1 + math.sin(t * 22) * 0.06)
		em.Position = p
		if t > maxT + 0.4 then st.cn:Disconnect() for _, x in ipairs(parts) do x:Destroy() end em:Destroy() shots[id] = nil end
	end)
end
H.n9bubbleEnd = function(id, pos, model)
	local st = shots[id]
	if st then
		st.cn:Disconnect()
		for _, x in ipairs(st.parts) do x:Destroy() end
		st.em:Destroy()
		shots[id] = nil
	end
	if not model then popAt(pos, 2.6) end
end
local traps = {}
H.n9bubbleTrap = function(model, hold)
	local root = rootOf(model)
	if not root then return end
	if traps[model] then traps[model].stop() end
	local parts, size = bubbleBall(8, 0.55)
	local em = burst(root.Position, { n = 0, keep = true })
	local pe = em:FindFirstChildOfClass("ParticleEmitter")
	if pe then pe.Rate = low() and 6 or 22 pe.Enabled = true pe.Color = ColorSequence.new(WHITE, SKY) pe.Size = NS(0.6, 0) pe.Speed = NumberRange.new(2, 5) pe.Lifetime = NumberRange.new(0.5, 0.9) pe.Acceleration = Vector3.new(0, 6, 0) end
	sound("Bubbles", root, 1.3, 0.9) sound("Squeak", root, 0.7, 1.3)
	ring(root.Position, SKY, 1, 6, 0.25)
	local t0 = now()
	local st = {}
	traps[model] = st
	local cn
	function st.stop()
		if cn then cn:Disconnect() cn = nil end
		for _, x in ipairs(parts) do x:Destroy() end
		em:Destroy()
		if traps[model] == st then traps[model] = nil end
	end
	cn = RunService.RenderStepped:Connect(function()
		local t = now() - t0
		if not root.Parent or t > hold + 1 then st.stop() return end
		local w = 1 + math.sin(t * 7) * 0.05
		placeBubble(parts, size, root.Position + Vector3.new(0, 0.4, 0), w)
		em.Position = root.Position
		local fade = (hold - t) < 0.8 and (math.floor(t * 12) % 2 == 0) -- blinks before it pops
		parts[1].Transparency = fade and 0.75 or 0.55
	end)
	if isMe(model) then shake(2, 0.3) fovPunch(6, 0.5) end
end
H.n9bubblePop = function(model, pos, popped)
	local st = traps[model]
	if st then st.stop() end
	popAt(pos, 8)
	if isMe(model) then shake(2.5, 0.2) end
end

-- SOAP BAR
local function soapBar()
	local m = {}
	local sm = meshClone("soap", 1.3)
	if sm then m[1] = sm m.mesh = true return m end
	m[1] = P({ Size = Vector3.new(1.8, 0.8, 1.2), Color = C(255, 170, 210), Material = Enum.Material.SmoothPlastic })
	local mesh = Instance.new("SpecialMesh") mesh.MeshType = Enum.MeshType.Sphere mesh.Parent = m[1]
	m[2] = P({ Size = Vector3.new(1.0, 0.5, 0.6), Color = WHITE, Material = Enum.Material.SmoothPlastic, Transparency = 0.1 })
	local mesh2 = Instance.new("SpecialMesh") mesh2.MeshType = Enum.MeshType.Sphere mesh2.Parent = m[2]
	return m
end
H.n9soapThrow = function(char, from, land, T)
	local N11 = NC.n11fx() if N11 then return N11.soapThrow(char, from, land, T) end
	local bar = soapBar()
	local g = Workspace.Gravity
	local v0 = Vector3.new((land.X - from.X) / T, (land.Y + 0.6 - from.Y + 0.5 * g * T * T) / T, (land.Z - from.Z) / T)
	local t0 = now()
	if not isMe(char) then sound("Throw", from, 0.8, 1.1) end
	local cn
	cn = RunService.RenderStepped:Connect(function()
		local t = math.min(now() - t0, T)
		local p = from + v0 * t - Vector3.new(0, 0.5 * g * t * t, 0)
		local cf = CFrame.new(p) * CFrame.Angles(t * 14, t * 9, 0)
		if bar.mesh then bar[1].CFrame = meshAt(bar[1], cf) else
			bar[1].CFrame = cf
			bar[2].CFrame = cf * CFrame.new(0, 0.3, 0)
		end
		if math.random() < 0.5 then burst(p, { tex = TEX.glow, c1 = WHITE, c2 = C(255, 200, 230), n = 1, speed = 2, life = 0.5, s0 = 0.5 }) end
		if now() - t0 >= T then
			cn:Disconnect()
			for _, x in ipairs(bar) do x:Destroy() end
			sound("Splat", land, 1.3, 1.1)
			burst(land + Vector3.new(0, 0.5, 0), { tex = TEX.glow, c1 = WHITE, c2 = C(255, 190, 225), n = 30, speed = 30, life = 0.6, s0 = 1.0, accel = Vector3.new(0, -40, 0), spread = 70 })
		end
	end)
end
local soapFx = {}
H.n9soap = function(model, center, r, life)
	local N11 = NC.n11fx() if N11 then if soapFx[model] then soapFx[model]() end return N11.soap(model, center, r, life) end
	if soapFx[model] then soapFx[model]() end
	sound("Bubbles", center, 1.4, 0.8)
	local disc = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.18, 2.2, 2.2), CFrame = CFrame.new(center + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = C(255, 228, 242), Material = Enum.Material.SmoothPlastic, Transparency = 0.35 })
	local sheen = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.22, 2.2, 2.2), CFrame = disc.CFrame * CFrame.new(0.03, 0, 0), Color = C(180, 230, 255), Material = Enum.Material.ForceField, Transparency = 0.1 })
	tw(disc, 0.35, { Size = Vector3.new(0.18, r * 2 - 0.5, r * 2 - 0.5) }, Enum.EasingStyle.Back)
	tw(sheen, 0.35, { Size = Vector3.new(0.22, r * 2 - 0.4, r * 2 - 0.4) }, Enum.EasingStyle.Back)
	local foam = {}
	for k = 1, 12 do
		local a = k / 12 * math.pi * 2
		local q = center + Vector3.new(math.cos(a) * (r - 1.2), 0.3, math.sin(a) * (r - 1.2))
		foam[k] = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.1, 0.1, 0.1), CFrame = CFrame.new(q), Color = WHITE, Material = Enum.Material.SmoothPlastic, Transparency = 0.05 })
		tw(foam[k], 0.4, { Size = Vector3.new(2.6, 1.4, 2.6) * (0.8 + math.random() * 0.5) }, Enum.EasingStyle.Back)
	end
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = TEX.glow or "" pe.Color = ColorSequence.new(WHITE, C(255, 200, 235)) pe.LightEmission = 0.5
	pe.Size = NS(0.7, 0) pe.Transparency = NS(0.1, 1) pe.Lifetime = NumberRange.new(0.8, 1.6) pe.Speed = NumberRange.new(2, 6)
	pe.SpreadAngle = Vector2.new(25, 25) pe.Acceleration = Vector3.new(0, 4, 0) pe.Rate = low() and 10 or 40 pe.EmissionDirection = Enum.NormalId.Right
	pe.Parent = sheen
	local dead = false
	local function stop()
		if dead then return end
		dead = true
		soapFx[model] = nil
		pe.Enabled = false
		for _, x in ipairs(foam) do tw(x, 0.4, { Size = Vector3.new(0.1, 0.1, 0.1), Transparency = 1 }) Debris:AddItem(x, 0.45) end
		tw(disc, 0.4, { Transparency = 1 }) tw(sheen, 0.4, { Transparency = 1 })
		Debris:AddItem(disc, 0.45) Debris:AddItem(sheen, 1.6)
	end
	soapFx[model] = stop
	task.delay(math.max(0, life - 1.2), function()
		for k = 1, 6 do
			if dead then return end
			disc.Transparency = (k % 2 == 1) and 0.7 or 0.35
			task.wait(0.2)
		end
	end)
	task.delay(life, stop)
end
-- you slide on a soapy pillar (your client moves your body)
local slide = { bv = nil, on = false, v = Vector3.zero }
RunService.Heartbeat:Connect(function(dt)
	local char = player.Character
	local root = rootOf(char)
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local on = false
	local pl
	if root and hum and hum.Health > 0 then
		pl = pillarUnder(root.Position, 0.5)
		on = pl ~= nil and (pl.model:GetAttribute("N9SoapUntil") or 0) > Workspace:GetServerTimeNow() and root.Position.Y - pl.center.Y < 8
	end
	if on then
		if not (slide.bv and slide.bv.Parent == root) then
			if slide.bv then slide.bv:Destroy() end
			slide.bv = Instance.new("BodyVelocity")
			slide.bv.Name = "N9Slide"
			slide.bv.P = 3000
			slide.v = flat(root.AssemblyLinearVelocity)
			slide.bv.Parent = root
			NC.stats.slides += 1
			sound("Squeak", root, 0.8, 1.2)
		end
		local want = hum.MoveDirection * hum.WalkSpeed
		local out = unitFlat(root.Position - pl.center, Vector3.new(1, 0, 0))
		slide.v = slide.v + (want - slide.v) * (1 - math.exp(-0.8 * dt)) + out * 9 * dt
		if slide.v.Magnitude > 30 then slide.v = slide.v.Unit * 30 end
		slide.bv.Velocity = slide.v
		local knocked = root:FindFirstChild("SOPItemKnock") or root:FindFirstChild("N9Fly")
		slide.bv.MaxForce = knocked and Vector3.zero or Vector3.new(9000, 0, 9000)
		if math.random() < dt * 6 then
			local N11 = NC.n11fx()
			if N11 then N11.slide(root.Position - Vector3.new(0, 2.8, 0)) else burst(root.Position - Vector3.new(0, 2.8, 0), { tex = TEX.glow, c1 = WHITE, c2 = C(255, 200, 235), n = 2, speed = 4, life = 0.5, s0 = 0.6 }) end
		end
	elseif slide.bv then
		slide.bv:Destroy()
		slide.bv = nil
	end
end)

-- BRIDGE ROLL
H.n9bridge = function(m, A, B, rollT, life, width)
	local N11 = NC.n11fx() if N11 then return N11.bridge(m, A, B, rollT, life, width) end
	sound("Pickup", A, 1.0, 0.7)
	local span = B - A
	local n = 8
	for k = 0, n do
		task.delay(rollT * k / n, function()
			local q = A + span * (k / n)
			burst(q + Vector3.new(0, 0.6, 0), { tex = TEX.smoke or TEX.glow, c1 = C(240, 225, 200), c2 = C(200, 170, 130), n = 5, speed = 10, life = 0.6, s0 = 2, s1 = 3.5, light = 0.05, t0 = 0.4 })
			burst(q + Vector3.new(0, 0.6, 0), { tex = TEX.glow, c1 = WHITE, c2 = GOLD, n = 4, speed = 16, life = 0.35, s0 = 0.7 })
			if k % 2 == 0 then sound("Drum", q, 0.9, 1.25 + k * 0.04) end
		end)
	end
	task.delay(rollT + 0.05, function()
		sound("PowerUp", B, 0.6, 1.3)
		local mid = A + span / 2
		local beam = P({ Size = Vector3.new(width or 7, 0.1, span.Magnitude), CFrame = CFrame.lookAt(mid + Vector3.new(0, 0.35, 0), B + Vector3.new(0, 0.35, 0)), Color = GOLD, Transparency = 0.2 })
		tw(beam, 0.4, { Transparency = 1 })
		Debris:AddItem(beam, 0.45)
	end)
	-- the last 1.5 s: the planks shiver (crumble warning)
	task.delay(math.max(0, life - 1.5), function()
		if not m or not m.Parent then return end
		for k = 1, 6 do
			if not m.Parent then return end
			for _, p in ipairs(m:GetChildren()) do if p:IsA("BasePart") and p.Name == "Plank" then p.LocalTransparencyModifier = (k % 2 == 1) and 0.35 or 0 end end
			task.wait(0.25)
		end
	end)
end
H.n9bridgeBreak = function(A, B)
	local N11 = NC.n11fx() if N11 then return N11.bridgeBreak(A, B) end
	sound("SnowHit", A:Lerp(B, 0.5), 1.2, 0.7)
	for k = 0, 5 do
		local q = A:Lerp(B, k / 5)
		burst(q, { tex = TEX.smoke or TEX.glow, c1 = C(230, 210, 180), c2 = C(170, 130, 90), n = 6, speed = 12, life = 0.8, s0 = 2.5, s1 = 4, light = 0.05, t0 = 0.4, accel = Vector3.new(0, -10, 0) })
	end
end

-- BOUNCE PAD
H.n9padDrop = function(m, cf, life)
	local p = cf.Position
	sound("TrapSnap", p, 0.6, 1.4) sound("Boing", p, 0.5, 0.8)
	burst(p + Vector3.new(0, 0.4, 0), { tex = TEX.smoke or TEX.glow, c1 = PEARL, c2 = C(255, 200, 210), n = 10, speed = 18, life = 0.55, s0 = 2, s1 = 3.5, light = 0.05, t0 = 0.4, spread = 80 })
	ring(p + Vector3.new(0, 0.2, 0), PINK, 1, 6, 0.3)
	task.spawn(function() -- the chevrons pulse while it's live
		local t0 = now()
		while m and m.Parent and now() - t0 < life do
			local s = (math.sin((now() - t0) * 8) + 1) / 2
			for _, c in ipairs(m:GetChildren()) do if c.Name == "Chevron" then c.LocalTransparencyModifier = s * 0.6 end end
			task.wait(0.05)
		end
	end)
end
H.n9padBoing = function(m, who)
	local top = m and m:FindFirstChild("Top")
	local p = top and top.Position or (rootOf(who) and rootOf(who).Position) or Vector3.zero
	sound("Boing", p, 1.6, 0.9) sound("Sling", p, 0.7, 1.2)
	ring(p, PINK, 1.5, 9, 0.3) ring(p + Vector3.new(0, 0.2, 0), WHITE, 1, 6, 0.22)
	burst(p, { tex = TEX.glow, c1 = WHITE, c2 = PINK, n = 26, speed = 60, life = 0.4, spread = 35, s0 = 1.1 })
	burst(p, { tex = TEX.streak or TEX.glow, c1 = WHITE, c2 = GOLD, n = 8, speed = 70, life = 0.3, spread = 15, s0 = 2.4 })
	if top then
		for _, c in ipairs(m:GetChildren()) do
			if c:IsA("BasePart") and (c.Name == "Top" or c.Name == "TopRing" or c.Name == "TopDot" or c.Name == "Chevron") then
				local cf0 = c.CFrame
				c.CFrame = cf0 * CFrame.new(-0.5, 0, 0) -- (cylinders lie on X: squash down)
				if c.Name == "Chevron" then c.CFrame = cf0 * CFrame.new(0, -0.5, 0) end
				tw(c, 0.35, { CFrame = cf0 }, Enum.EasingStyle.Elastic)
			end
		end
	end
	if isMe(who) then fovPunch(16, 0.6) shake(2.5, 0.25) end
end
H.n9padGone = function(p) burst(p + Vector3.new(0, 1, 0), { tex = TEX.smoke or TEX.glow, c1 = PEARL, c2 = PINK, n = 10, speed = 10, life = 0.5, s0 = 2, s1 = 3, light = 0.05, t0 = 0.4 }) sound("BubblePop", p, 0.6, 0.7) end

-- POP-UP FORT
H.n9fort = function(m, feet, R, Hh, life, owner)
	sound("Boom", feet, 0.9, 1.3) sound("ShieldUp", feet, 1.2, 0.9) sound("Pan", feet, 0.5, 0.7)
	ring(feet + Vector3.new(0, 0.3, 0), GOLD, R * 0.5, R * 1.6, 0.35, nil, 0.6)
	ring(feet + Vector3.new(0, Hh, 0), WHITE, R, R * 1.25, 0.3, nil, 0.2)
	for k = 1, 10 do
		local a = k / 10 * math.pi * 2
		local q = feet + Vector3.new(math.cos(a) * R, 0.6, math.sin(a) * R)
		burst(q, { tex = TEX.smoke or TEX.glow, c1 = PEARL, c2 = C(220, 210, 190), n = 4, speed = 16, life = 0.6, s0 = 2.2, s1 = 3.5, light = 0.05, t0 = 0.4, spread = 60 })
	end
	burst(feet + Vector3.new(0, Hh, 0), { tex = TEX.glow, c1 = WHITE, c2 = GOLD, n = 24, speed = 30, life = 0.5, s0 = 0.9 })
	light(feet + Vector3.new(0, 3, 0), GOLD, 5, 24, 0.5)
	if isMe(owner) then fovPunch(-6, 0.3) end
	task.delay(math.max(0, life - 1.0), function()
		for k = 1, 5 do
			if not m or not m.Parent then return end
			for _, p in ipairs(m:GetChildren()) do if p:IsA("BasePart") and p.Name == "Gem" then p.LocalTransparencyModifier = (k % 2 == 1) and 1 or 0 end end
			task.wait(0.2)
		end
	end)
end
H.n9fortDown = function(feet, R)
	sound("SnowHit", feet, 0.8, 1.2)
	for k = 1, 8 do
		local a = k / 8 * math.pi * 2
		burst(feet + Vector3.new(math.cos(a) * R, 0.5, math.sin(a) * R), { tex = TEX.smoke or TEX.glow, c1 = PEARL, c2 = C(200, 200, 210), n = 3, speed = 8, life = 0.6, s0 = 2, s1 = 3, light = 0.05, t0 = 0.4 })
	end
end

-- ===================== GRAPPLE PLUNGER =====================
H.n9grapple = function(char, stick, shotT, to)
	local root = rootOf(char)
	if not root then return end
	local hand = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm") or root
	local cup = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 1.3, 1.3), Color = RED, Material = Enum.Material.SmoothPlastic })
	local stickP = P({ Size = Vector3.new(0.25, 0.25, 1.6), Color = WOOD, Material = Enum.Material.SmoothPlastic })
	local rope = P({ Size = Vector3.new(0.12, 0.12, 1), Color = WHITE, Material = Enum.Material.Neon, Transparency = 0.1 })
	local N12g = NC.n12fx()
	if N12g then rope.Material = Enum.Material.SmoothPlastic rope.Color = C(250, 250, 255) rope.Transparency = 0 end
	sound("BowFire", root, 1.0, 0.75)
	local t0 = now()
	local stuck = false
	local cn
	cn = RunService.RenderStepped:Connect(function()
		local t = now() - t0
		if not hand.Parent or t > shotT + 2.2 then cn:Disconnect() cup:Destroy() stickP:Destroy() rope:Destroy() return end
		local from = hand.Position
		local tip
		if t < shotT then tip = from:Lerp(stick, t / shotT) else
			tip = stick
			if not stuck then
				stuck = true
				sound("Splat", stick, 1.2, 0.8)
				sound("Reel", root, 1.0, 1.4)
				if N12g then pcall(N12g.plungerStick, stick, from) else
				burst(stick, { c1 = WHITE, c2 = RED, n = 18, speed = 26, life = 0.35, s0 = 0.8 })
				ring(stick, RED, 0.5, 3.5, 0.25, CFrame.lookAt(stick, from) * CFrame.Angles(math.rad(90), 0, 0), 0.2)
				end
				if isMe(char) then shake(0.35, 0.2) fovPunch(10, 0.5) end
			end
		end
		local dir = (tip - from)
		if dir.Magnitude < 0.05 then return end
		cup.CFrame = CFrame.lookAt(tip, tip + dir) * CFrame.Angles(0, math.rad(90), 0)
		stickP.CFrame = CFrame.lookAt(tip - dir.Unit * 1.0, tip)
		rope.Size = Vector3.new(0.12, 0.12, dir.Magnitude)
		rope.CFrame = CFrame.lookAt(from + dir / 2, tip)
		if stuck and (root.Position - to).Magnitude < 5 then cn:Disconnect() cup:Destroy() stickP:Destroy() rope:Destroy()
			burst(to, { tex = TEX.smoke or TEX.glow, c1 = PEARL, c2 = PEARL, n = 10, speed = 14, life = 0.45, s0 = 1.8, s1 = 3, light = 0.05, t0 = 0.4 })
		end
	end)
end

-- ===================== PUFFERFISH =====================
local function puffModel(scale)
	local s = scale
	local pm = meshClone("puffer", 1.07 * s)
	if pm then
		local base = pm.Size
		local mm = { mesh = pm }
		function mm.place(cf, k)
			k = k or 1
			pm.Size = base * k
			pm.CFrame = meshAt(pm, cf, 1.07 * s * k)
		end
		function mm.destroy() pm:Destroy() end
		return mm
	end
	local body = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.6, 1.4, 1.6) * s, Color = COL.Pufferfish, Material = Enum.Material.SmoothPlastic })
	local belly = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.3, 1.1, 1.3) * s, Color = C(255, 240, 200), Material = Enum.Material.SmoothPlastic })
	local eyeL = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.38, 0.38, 0.38) * s, Color = WHITE, Material = Enum.Material.SmoothPlastic })
	local eyeR = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.38, 0.38, 0.38) * s, Color = WHITE, Material = Enum.Material.SmoothPlastic })
	local pupL = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.18, 0.18, 0.18) * s, Color = C(20, 20, 26), Material = Enum.Material.SmoothPlastic })
	local pupR = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.18, 0.18, 0.18) * s, Color = C(20, 20, 26), Material = Enum.Material.SmoothPlastic })
	local tail = P({ Size = Vector3.new(0.12, 0.7, 0.6) * s, Color = C(240, 140, 40), Material = Enum.Material.SmoothPlastic })
	local spikes = {}
	for k = 1, 10 do
		table.insert(spikes, P({ Size = Vector3.new(0.12, 0.12, 0.45) * s, Color = C(200, 120, 30), Material = Enum.Material.SmoothPlastic }))
	end
	local m = { body = body, belly = belly, eyeL = eyeL, eyeR = eyeR, pupL = pupL, pupR = pupR, tail = tail, spikes = spikes }
	function m.place(cf, k)
		k = k or 1
		body.Size = Vector3.new(1.6, 1.4, 1.6) * s * k body.CFrame = cf
		belly.Size = Vector3.new(1.3, 1.1, 1.3) * s * k belly.CFrame = cf * CFrame.new(0, -0.15 * s * k, 0)
		eyeL.CFrame = cf * CFrame.new(-0.45 * s * k, 0.25 * s * k, -0.6 * s * k) eyeR.CFrame = cf * CFrame.new(0.45 * s * k, 0.25 * s * k, -0.6 * s * k)
		pupL.CFrame = cf * CFrame.new(-0.47 * s * k, 0.25 * s * k, -0.76 * s * k) pupR.CFrame = cf * CFrame.new(0.47 * s * k, 0.25 * s * k, -0.76 * s * k)
		tail.CFrame = cf * CFrame.new(0, 0, 0.95 * s * k)
		for i, sp in ipairs(spikes) do
			local a = i / #spikes * math.pi * 2
			local dir = Vector3.new(math.cos(a), math.sin(a * 2) * 0.5, math.sin(a)).Unit
			sp.Size = Vector3.new(0.12, 0.12, 0.45 * k) * s
			sp.CFrame = CFrame.lookAt(cf.Position + dir * 0.8 * s * k, cf.Position + dir * 2 * s * k)
		end
	end
	function m.destroy() for _, v in pairs(m) do if typeof(v) == "Instance" then v:Destroy() end end for _, sp in ipairs(spikes) do sp:Destroy() end end
	return m
end
local puffs = {}
H.n9pufferShot = function(id, char, start, vel, G, maxT)
	local m = puffModel(1)
	local st = { m = m, t0 = now() }
	puffs[id] = st
	if not isMe(char) then sound("Throw", start, 0.8, 0.9) end
	st.cn = RunService.RenderStepped:Connect(function()
		local t = now() - st.t0
		local p = start + vel * t - Vector3.new(0, 0.5 * G * t * t, 0)
		local v = vel - Vector3.new(0, G * t, 0)
		m.place(CFrame.lookAt(p, p + v) * CFrame.Angles(0, 0, t * 9), 1)
		if t > maxT + 0.5 then st.cn:Disconnect() m.destroy() puffs[id] = nil end
	end)
end
H.n9pufferPop = function(id, at, radius)
	local st = puffs[id]
	if st then st.cn:Disconnect() puffs[id] = nil end
	local m = st and st.m or puffModel(1)
	-- PUFF: it inflates to a huge spiky ball for a beat, then bursts
	sound("Boing", at, 1.3, 0.55)
	local cf0 = CFrame.new(at + Vector3.new(0, 1.5, 0))
	local t0 = now()
	local cn
	cn = RunService.RenderStepped:Connect(function()
		local t = now() - t0
		local k = 1 + math.min(t / 0.16, 1) * 4.5
		m.place(cf0 * CFrame.Angles(0, t * 4, 0), k)
		if t > 0.24 then
			cn:Disconnect()
			m.destroy()
			sound("Pow", at, 1.4, 0.8)
			sound("Boom", at, 0.8, 1.3)
			burst(at, { c1 = COL.Pufferfish, c2 = C(255, 120, 40), n = 46, speed = 70, life = 0.5, s0 = 1.4 })
			burst(at, { tex = TEX.streak or TEX.glow, c1 = WHITE, c2 = COL.Pufferfish, n = 22, speed = 90, life = 0.3, s0 = 0.8 })
			burst(at, { tex = TEX.smoke or TEX.glow, c1 = PEARL, c2 = C(255, 230, 180), n = 14, speed = 22, life = 0.8, s0 = 3, s1 = 6, light = 0.05, t0 = 0.4 })
			ring(at + Vector3.new(0, 0.4, 0), COL.Pufferfish, 1, radius, 0.35, nil, 0.4)
			ring(at + Vector3.new(0, 0.6, 0), WHITE, 0.5, radius * 0.75, 0.28, nil, 0.2)
			light(at, COL.Pufferfish, 6, radius * 1.6, 0.4)
			local r = myRoot()
			if r and (r.Position - at).Magnitude < radius * 3 then shake(0.9 * (1 - (r.Position - at).Magnitude / (radius * 3)), 0.35) end
		end
	end)
end

-- ===================== PARTY BALLOON =====================
local BAL = { C(255, 77, 109), C(162, 89, 255), C(54, 214, 231), C(245, 183, 59), C(90, 220, 120) }
H.n9balloon = function(char, T)
	local root = rootOf(char)
	if not root then return end
	local hand = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm") or root
	local bs = {}
	for k = 1, 5 do
		local col = BAL[k]
		local b = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(2.2, 2.6, 2.2), Color = col, Material = Enum.Material.Glass, Transparency = 0.15, Reflectance = 0.15 })
		local shine = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.5, 0.7, 0.5), Color = WHITE, Transparency = 0.2 })
		local knot = P({ Size = Vector3.new(0.3, 0.3, 0.3), Color = col, Material = Enum.Material.SmoothPlastic })
		local str = P({ Size = Vector3.new(0.05, 0.05, 1), Color = WHITE, Material = Enum.Material.SmoothPlastic })
		table.insert(bs, { b = b, shine = shine, knot = knot, str = str, off = Vector3.new(math.cos(k * 1.26) * 1.6, 6.2 + (k % 2) * 1.1, math.sin(k * 1.26) * 1.6), ph = k })
	end
	sound("Squeak", root, 0.9, 1.4)
	burst(root.Position + Vector3.new(0, 6, 0), { c1 = PINK, c2 = COL.PartyBalloon, n = 20, speed = 18, life = 0.6, s0 = 0.5 })
	local t0 = now()
	local cn
	local function pop()
		cn:Disconnect()
		for _, q in ipairs(bs) do
			local p = q.b.Position
			burst(p, { c1 = q.b.Color, c2 = WHITE, n = 8, speed = 24, life = 0.35, s0 = 0.5 })
			for _, x in pairs(q) do if typeof(x) == "Instance" then x:Destroy() end end
		end
		sound("BubblePop", root, 1.2, 0.7)
	end
	cn = RunService.RenderStepped:Connect(function()
		local t = now() - t0
		if not root.Parent or t > T + 0.15 or (t > 0.4 and root:FindFirstChild("SOPItemKnock")) then pop() return end
		for _, q in ipairs(bs) do
			local top = root.Position + q.off + Vector3.new(math.sin(t * 2 + q.ph) * 0.3, math.sin(t * 3 + q.ph) * 0.25, 0)
			q.b.CFrame = CFrame.new(top)
			q.shine.CFrame = CFrame.new(top + Vector3.new(-0.5, 0.6, -0.5))
			q.knot.CFrame = CFrame.new(top - Vector3.new(0, 1.4, 0))
			local h = hand.Position
			local d = (top - Vector3.new(0, 1.4, 0)) - h
			q.str.Size = Vector3.new(0.05, 0.05, d.Magnitude)
			q.str.CFrame = CFrame.lookAt(h + d / 2, h + d)
		end
	end)
end

-- ===================== WHALE CALL =====================
H.n9whaleWarn = function(model, center, r, wy, warnT, side)
	local at = Vector3.new(center.X, wy + 0.3, center.Z) + side * (r + 9)
	sound("Wind", at, 1.4, 0.35)
	sound("Bubbles", at, 1.3, 0.6)
	-- a dark shape and bubbles boiling up in the water + a warning ring on the pillar top
	local shadow = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 10, 10), CFrame = CFrame.new(at) * CFrame.Angles(0, 0, math.rad(90)), Color = C(10, 30, 60), Material = Enum.Material.SmoothPlastic, Transparency = 0.6 })
	tw(shadow, warnT, { Size = Vector3.new(0.2, 30, 30), Transparency = 0.25 })
	Debris:AddItem(shadow, warnT + 0.3)
	local em = burst(at, { tex = TEX.glow, c1 = WHITE, c2 = SKY, n = 0, keep = true, speed = 22, life = 0.6, s0 = 1.2, spread = 25 })
	local pe = em:FindFirstChildOfClass("ParticleEmitter")
	if pe then pe.Rate = low() and 12 or 50 pe.Enabled = true end
	Debris:AddItem(em, warnT + 0.4)
	local top = center + Vector3.new(0, 0.3, 0)
	for k = 0, 2 do task.delay(k * warnT / 3, function() ring(top, COL.WhaleCall, r, r * 0.4, warnT / 3, nil, 0.4) end) end
	local me = myRoot()
	if me and flat(me.Position - center).Magnitude < r + 3 and math.abs(me.Position.Y - center.Y) < 14 then
		shake(0.25, warnT)
		pcall(function()
			local hit = H.n9refuse
			if hit then hit("WhaleCall", "A WHALE is coming!") end
		end)
	end
end
H.n9whale = function(model, center, r, wy, side)
	-- Nov 9 fix (46611d9e): the whale breaches on the side of the target pillar that THIS client's camera sees
	-- (the old fixed "outer side" often put it behind the pillar or out of frame), big, right beside the target,
	-- up in front of the camera for ~1.2 s, with water spraying off it and a splash ring at the pillar top.
	local cam = Workspace.CurrentCamera
	local camPos = cam and cam.CFrame.Position or (center + side * 60)
	local toCam = unitFlat(camPos - center, side)
	local sideways = unitFlat(Vector3.new(0, 1, 0):Cross(toCam), side)
	local camR = cam and cam.CFrame.RightVector
	if camR and sideways:Dot(camR) < 0 then sideways = -sideways end -- always rise to the right of the target on screen
	local dir = (toCam * 0.7 + sideways * 0.72).Unit
	-- bigger the further the camera is, so it always reads as a whale on a phone screen (~53-79 studs long)
	local SC = math.clamp(12 + (camPos - center).Magnitude * 0.06, 16, 24)
	local base = Vector3.new(center.X, center.Y, center.Z) + dir * (r + 10)
	local BLUE, BELLY = C(52, 92, 160), C(220, 228, 240)
	local mdl = {}
	local function add(props, off) local p = P(props) table.insert(mdl, { p = p, off = off }) return p end
	-- the whale stands up out of the water, head first (its local -Z points up)
	local wm = meshClone("whalebig", SC)
	local len = 33 * SC / 10
	if wm then
		len = math.max(wm.Size.X, wm.Size.Y, wm.Size.Z)
		table.insert(mdl, { p = wm, off = CFrame.new((wm:GetAttribute("Off") or Vector3.zero) * SC) * TURN })
		-- a white cartoon outline so the blue whale pops against the blue sky and sea
		pcall(function()
			local hl = Instance.new("Highlight")
			hl.FillTransparency = 1
			hl.OutlineColor = WHITE
			hl.OutlineTransparency = 0.1
			hl.DepthMode = Enum.HighlightDepthMode.Occluded
			hl.Adornee = wm
			hl.Parent = wm
		end)
	else
	local s = SC / 10
	add({ Shape = Enum.PartType.Ball, Size = Vector3.new(14, 12, 26) * s, Color = BLUE, Material = Enum.Material.SmoothPlastic }, CFrame.new(0, 0, 0))
	add({ Shape = Enum.PartType.Ball, Size = Vector3.new(11, 7, 22) * s, Color = BELLY, Material = Enum.Material.SmoothPlastic }, CFrame.new(0, -3.4 * s, -0.5 * s))
	add({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.6, 1.6, 1.6) * s, Color = WHITE, Material = Enum.Material.SmoothPlastic }, CFrame.new(-5.6 * s, 1.5 * s, -8 * s))
	add({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.6, 1.6, 1.6) * s, Color = WHITE, Material = Enum.Material.SmoothPlastic }, CFrame.new(5.6 * s, 1.5 * s, -8 * s))
	add({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.8, 0.8, 0.8) * s, Color = C(15, 15, 20), Material = Enum.Material.SmoothPlastic }, CFrame.new(-6.2 * s, 1.5 * s, -8.3 * s))
	add({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.8, 0.8, 0.8) * s, Color = C(15, 15, 20), Material = Enum.Material.SmoothPlastic }, CFrame.new(6.2 * s, 1.5 * s, -8.3 * s))
	add({ Size = Vector3.new(8, 0.8, 4) * s, Color = BLUE, Material = Enum.Material.SmoothPlastic }, CFrame.new(-7.5 * s, -2 * s, -2 * s) * CFrame.Angles(0, 0, math.rad(-30)))
	add({ Size = Vector3.new(8, 0.8, 4) * s, Color = BLUE, Material = Enum.Material.SmoothPlastic }, CFrame.new(7.5 * s, -2 * s, -2 * s) * CFrame.Angles(0, 0, math.rad(30)))
	add({ Size = Vector3.new(12, 0.8, 4) * s, Color = BLUE, Material = Enum.Material.SmoothPlastic }, CFrame.new(0, 0, 14 * s))
	end
	-- peak: the body is centred just above the pillar top (in the middle of the shot), it starts well under the top
	local peakY = center.Y + len * 0.12
	local lowY = math.min(center.Y - len * 0.9, math.max(wy, center.Y - 90))
	-- side-on to the camera (its profile faces you), the top of its head toward the target, so the arc reads on screen
	local look = CFrame.lookAt(Vector3.zero, Vector3.new(0, 1, 0), -sideways)
	sound("Boom", base, 1.8, 0.5)
	sound("Thunder", base, 1.0, 0.7)
	sound("Splat", base, 1.8, 0.4)
	local top = center + Vector3.new(0, 0.6, 0)
	local spl = base + Vector3.new(0, 0.5, 0) - dir * 2
	-- the breach splash, at the pillar-top level where the camera is looking (plus the old one down at the water)
	burst(spl, { tex = TEX.glow, c1 = WHITE, c2 = SKY, n = low() and 40 or 90, speed = 85, life = 1.0, s0 = 2.6, accel = Vector3.new(0, -70, 0), spread = 40 })
	burst(spl, { tex = TEX.smoke or TEX.glow, c1 = WHITE, c2 = SKY, n = 22, speed = 30, life = 1.3, s0 = 6, s1 = 11, light = 0.1, t0 = 0.25 })
	ring(spl, WHITE, 4, 30, 0.7, nil, 0.6)
	ring(spl, SKY, 3, 22, 0.55, nil, 0.4)
	if wy and wy < center.Y - 6 then
		local wb = Vector3.new(base.X, wy + 0.3, base.Z)
		burst(wb, { tex = TEX.glow, c1 = WHITE, c2 = SKY, n = low() and 20 or 40, speed = 70, life = 0.9, s0 = 2.2, accel = Vector3.new(0, -60, 0), spread = 35 })
		ring(wb, WHITE, 4, 26, 0.6, nil, 0.5)
	end
	-- spray streaming off the body while it is up
	local sprayA = Instance.new("Attachment")
	sprayA.WorldPosition = base
	sprayA.Parent = Workspace.Terrain
	local spray = Instance.new("ParticleEmitter")
	spray.Texture = TEX.glow or "rbxasset://textures/particles/sparkles_main.dds"
	spray.Color = ColorSequence.new(WHITE, SKY)
	spray.LightEmission = 0.4
	spray.Size = NS(2.2, 0.4)
	spray.Transparency = NS(0.05, 1)
	spray.Lifetime = NumberRange.new(0.6, 0.9)
	spray.Speed = NumberRange.new(18, 34)
	spray.SpreadAngle = Vector2.new(60, 60)
	spray.Acceleration = Vector3.new(0, -70, 0)
	spray.Rate = low() and 40 or 120
	spray.Parent = sprayA
	Debris:AddItem(sprayA, 2.6)
	local RISE, HANG, SINK = 0.28, 1.25, 0.45
	local t0 = now()
	local done = false
	local cn
	local logged = false
	cn = RunService.RenderStepped:Connect(function()
		local t = now() - t0
		local k, tilt
		if t < RISE then k = 1 - (1 - t / RISE) ^ 2 tilt = 0
		elseif t < RISE + HANG then
			local u = (t - RISE) / HANG
			k = 1 + math.sin(u * math.pi) * 0.06 tilt = u
		else k = math.max(0, 1 - ((t - RISE - HANG) / SINK) ^ 2) tilt = 1 end
		local y = lowY + (peakY - lowY) * k
		local pos = Vector3.new(base.X, y, base.Z)
		-- it arcs over toward the pillar as it hangs (a breach), then slides back down
		local cf = CFrame.new(pos) * look * CFrame.Angles(math.rad(10 + 30 * tilt), 0, 0)
		for _, q in ipairs(mdl) do q.p.CFrame = cf * q.off end
		sprayA.WorldPosition = pos - Vector3.new(0, len * 0.25, 0)
		if not logged and t > RISE + 0.2 and game.PlaceId == 0 --[[ID]] then
			logged = true
			local c2 = Workspace.CurrentCamera
			if c2 then
				local v, on = c2:WorldToViewportPoint(pos)
				print(("[Nov9Client] WHALEDBG pos %.0f,%.0f,%.0f mesh %s len %.0f onscreen %s vp %.0f,%.0f depth %.0f cam %.0f,%.0f,%.0f"):format(pos.X, pos.Y, pos.Z, tostring(wm ~= nil), len, tostring(on), v.X, v.Y, v.Z, c2.CFrame.Position.X, c2.CFrame.Position.Y, c2.CFrame.Position.Z))
			end
		end
		if t > RISE + HANG + 0.12 and spray.Enabled then
			spray.Enabled = false
			burst(spl, { tex = TEX.glow, c1 = WHITE, c2 = SKY, n = 50, speed = 55, life = 0.8, s0 = 2.0, accel = Vector3.new(0, -60, 0), spread = 45 })
			ring(spl, WHITE, 3, 24, 0.5, nil, 0.4)
			sound("Splat", base, 1.4, 0.5)
		end
		if t > RISE + HANG + SINK and not done then
			done = true
			cn:Disconnect()
			for _, q in ipairs(mdl) do q.p:Destroy() end
		end
	end)
	task.delay(0.28, function()
		ring(top, COL.WhaleCall, 2, r + 6, 0.4, nil, 0.6)
		burst(top, { tex = TEX.glow, c1 = WHITE, c2 = SKY, n = 40, speed = 60, life = 0.6, s0 = 1.4, accel = Vector3.new(0, -60, 0) })
		light(top, SKY, 6, r * 2, 0.5)
	end)
	local me = myRoot()
	if me then
		local d = (me.Position - base).Magnitude
		if d < 160 then shake(0.9 * (1 - d / 160) + 0.15, 0.6) end
	end
end

-- YOUR FLIGHT: the server launched you onto a pillar (Shockwave Orb / Bounce Pad); fly the exact arc
local flight = nil
H.n9fly = function(to, T, id, h)
	local char = player.Character
	local root = rootOf(char)
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (root and hum) or typeof(to) ~= "Vector3" then return end
	if flight then flight.stop(true) end
	NC.stats.flights += 1
	local g = Workspace.Gravity
	local from = root.Position
	local v0 = Vector3.new((to.X - from.X) / T, (to.Y - from.Y + 0.5 * g * T * T) / T, (to.Z - from.Z) / T)
	local function arcV(t) local s = math.clamp(t / T, 0, 1) return (to - from) / T + Vector3.new(0, 4 * h * (1 - 2 * s) / T, 0) end
	if h then v0 = arcV(0) end
	pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
	local bv = Instance.new("BodyVelocity")
	bv.Name = "N9Fly"
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.P = 1e4
	bv.Velocity = v0
	bv.Parent = root
	local t0 = now()
	local st = {}
	flight = st
	local cn
	function st.stop(quiet)
		if cn then cn:Disconnect() cn = nil end
		if bv.Parent then bv:Destroy() end
		if flight == st then flight = nil end
		if not quiet and root.Parent and not root:FindFirstChild("SOPItemKnock") then
			local v = root.AssemblyLinearVelocity
			pcall(function() root.AssemblyLinearVelocity = Vector3.new(v.X * 0.2, math.min(v.Y, 0), v.Z * 0.2) end)
			burst(root.Position - Vector3.new(0, 2.8, 0), { tex = TEX.smoke or TEX.glow, c1 = PEARL, c2 = PEARL, n = 8, speed = 14, life = 0.45, s0 = 1.8, s1 = 3, light = 0.05, t0 = 0.4, spread = 80 })
			sound("Drum", root, 0.6, 0.8)
		end
	end
	cn = RunService.Heartbeat:Connect(function()
		local t = now() - t0
		if not root.Parent or not bv.Parent or root:FindFirstChild("SOPItemKnock") or hum.Health <= 0 then st.stop(true) return end
		if (t > 0.25 and hum.FloorMaterial ~= Enum.Material.Air) or t > T + 0.5 then st.stop(false) return end
		bv.Velocity = h and arcV(t) or (v0 - Vector3.new(0, g * t, 0))
	end)
end

-- ===================== HOVER BOARD extra VFX (the ride look lives in MovementItemsClient; this only adds to it) =====================
-- a blue boost ring + spark burst when the board appears, wide glowing hover trails off the two rings, a spark spray off the tail
local function boardFx(m)
	task.wait()
	if NC.n11fx() then return end -- Nov 11: the ridden board's look + effects come from ItemFXNov11 (via MovementItemsClient)
	local deck
	local rings = {}
	for _, p in ipairs(m:GetChildren()) do
		if p:IsA("BasePart") then
			if not deck then deck = p end
			if p.Material == Enum.Material.Neon and p.Shape == Enum.PartType.Cylinder and p.Size.Y > 1.5 then table.insert(rings, p) end
		end
	end
	if not deck then return end
	local pos = deck.Position
	ring(pos - Vector3.new(0, 0.6, 0), C(60, 175, 255), 1, 7, 0.35, nil, 0.25)
	burst(pos, { c1 = C(170, 230, 255), c2 = C(60, 175, 255), n = 24, speed = 30, life = 0.4, s0 = 0.6 })
	sound("LabZap", pos, 0.5, 1.4)
	if low() then return end
	for _, r in ipairs(rings) do
		local a0 = Instance.new("Attachment") a0.Position = Vector3.new(0, 0, 0.9) a0.Parent = r
		local a1 = Instance.new("Attachment") a1.Position = Vector3.new(0, 0, -0.9) a1.Parent = r
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Color = ColorSequence.new(C(170, 230, 255), C(60, 175, 255))
		tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
		tr.Lifetime = 0.3 tr.LightEmission = 1 tr.FaceCamera = false tr.MinLength = 0.05
		tr.Parent = r
	end
	local a = Instance.new("Attachment") a.Position = Vector3.new(0, -0.1, 2.1) a.Parent = deck
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = TEX.glow or "" pe.Color = ColorSequence.new(WHITE, C(60, 175, 255)) pe.LightEmission = 1 pe.LightInfluence = 0
	pe.Size = NS(0.35, 0) pe.Lifetime = NumberRange.new(0.15, 0.3) pe.Speed = NumberRange.new(6, 12) pe.SpreadAngle = Vector2.new(25, 25)
	pe.EmissionDirection = Enum.NormalId.Back pe.Drag = 4 pe.Acceleration = Vector3.new(0, -20, 0) pe.Rate = 0
	pe.Parent = a
	local last = deck.Position
	local cn
	cn = RunService.Heartbeat:Connect(function(dt)
		if not m.Parent or not deck.Parent then cn:Disconnect() return end
		local spd = (deck.Position - last).Magnitude / math.max(dt, 1 / 240)
		last = deck.Position
		pe.Rate = (deck.Transparency < 0.5 and spd > 10) and math.min(60, spd * 1.2) or 0
	end)
end
Workspace.ChildAdded:Connect(function(ch)
	if ch.Name == "MvHoverBoard" and ch:IsA("Model") then task.spawn(boardFx, ch) end
end)

-- (SOP Test only) the Nov 9 test driver turns the server's AUTO playtest on with F8 x3 (only the test alt is listened to)
if game.PlaceId == 0 --[[ID]] then
	local UIS = game:GetService("UserInputService")
	local presses = {}
	local wpress = {}
	UIS.InputBegan:Connect(function(inp)
		if inp.KeyCode == Enum.KeyCode.F8 then
			table.insert(presses, now())
			while #presses > 3 do table.remove(presses, 1) end
			if #presses == 3 and presses[3] - presses[1] < 2 then presses = {} pcall(function() fxEv:FireServer("n9autoOn") end) end
		elseif inp.KeyCode == Enum.KeyCode.F6 then
			-- (46611d9e) F6 x3 (F7 is the perf overlay's key): AUTO playtest with Whale Call only, a bot on the target pillar
			table.insert(wpress, now())
			while #wpress > 3 do table.remove(wpress, 1) end
			if #wpress == 3 and wpress[3] - wpress[1] < 2 then wpress = {} pcall(function() fxEv:FireServer("n9autoWhale") end) end
		end
	end)
end

-- playtest helpers (the server only sends these to the creator / test alt on SOP Test)
H.n9testFace = function(pos)
	local cam = Workspace.CurrentCamera
	local r = myRoot()
	if not (cam and r and typeof(pos) == "Vector3") then return end
	local f = unitFlat(pos - r.Position)
	pcall(function() r.CFrame = CFrame.lookAt(r.Position, r.Position + f) end)
	local eye = r.Position - f * 14 + Vector3.new(0, 6, 0)
	cam.CFrame = CFrame.lookAt(eye, pos + Vector3.new(0, 2, 0))
	print("[Nov9Client] test face " .. tostring(pos))
end
H.n9testStats = function(text) print("[Nov9Client] STATS " .. tostring(text)) end
player:GetAttributeChangedSignal("InRound"):Connect(function() print("[Nov9Client] InRound " .. tostring(player:GetAttribute("InRound"))) end)

fxEv.OnClientEvent:Connect(function(kind, ...)
	local f = H[kind]
	if not f then return end
	NC.stats.fx[kind] = (NC.stats.fx[kind] or 0) + 1
	if game.PlaceId == 0 --[[ID]] and kind ~= "n9trail" then print("[Nov9Client] fx " .. kind) end
	local ok, err = pcall(f, ...)
	if not ok then warn("[Nov9Client] " .. tostring(kind) .. ": " .. tostring(err)) end
end)
NC.H = H
print("[Nov9Client] ready")
return nil
