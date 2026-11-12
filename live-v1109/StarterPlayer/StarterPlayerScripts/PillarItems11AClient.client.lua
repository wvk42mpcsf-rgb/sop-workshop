-- PillarItems11AClient (assistant, Nov 11 2026, SOP Test). The client side of ITEM REHAUL helper A's 16 HIT items
-- (ReplicatedStorage.ItemSystem.ExtraDefs_Nov11A; server SSS.PillarItems11AServer). Fires each item through LabItemsClient's Lab.ext
-- hooks (click / tap / ITEM button / console button: one press = one use; the Foam Bat charges while the press is held and a tap is a
-- quick swing), shows a small aim preview where aiming matters (the Horn's line, the Car's lane, the Bomb's landing ring, the Ball's
-- lane, the Magnet's ring, the Pepper puff, the Blower's lane, the Bee's target), and draws every effect for everyone (R11AFX). On every
-- hit the Nov 9 hit effect already plays (flash, burst, streak, the Pow); this adds the item's own colour + its own sound on top.
-- It also moves YOUR OWN body when the server says so (a Magnet pulling you, Toss Mitts holding you, your Bounce Cap bouncing you):
-- a server-only velocity on a player's character is dropped by their client, so the client does it, like N9.fly.
-- Built from parts, built-in shapes, the place's own particle textures and its own sounds (no uploads). Respects Settings: Camera Shake
-- off / Reduced Motion -> no shake; Low Detail / Visual Effects off -> fewer particles (LabFX.lowFx).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer

local IS = RS:WaitForChild("ItemSystem")
local FX = require(IS:WaitForChild("LabFX"))
local Lab
for _ = 1, 600 do
	Lab = _G.SOPLabClient
	if Lab and Lab.api and Lab.api.send and Lab.ext then break end
	task.wait(0.1)
end
if not (Lab and Lab.api and Lab.api.send and Lab.ext) then warn("[R11AClient] LabItemsClient is not running") return nil end
local api = Lab.api
local fxEv = RS:WaitForChild("R11AFX", 60)
if not fxEv then warn("[R11AClient] no R11AFX") return nil end
local n9Ev = RS:FindFirstChild("Nov9ItemsFX") or RS:WaitForChild("Nov9ItemsFX", 30)

local AC = { stats = { sent = 0, fx = {}, hits = 0, moved = {} } }
_G.SOPItems11AClient = AC
AC.n12fx = function() -- Nov 12 item VFX (RS.ItemFXNov12 = true): ItemSystem.ItemFXNov12; false = this script's own look, unchanged
	local v = RS:FindFirstChild("ItemFXNov12")
	if not (v and v:IsA("BoolValue") and v.Value == true) then return nil end
	local mod = IS:FindFirstChild("ItemFXNov12")
	if not mod then return nil end
	local ok, N = pcall(require, mod)
	if ok and type(N) == "table" and N.ready then return N end
	return nil
end
local C = Color3.fromRGB
local WHITE, GOLD, NAVY, PEARL = Color3.new(1, 1, 1), C(245, 183, 59), C(30, 42, 74), C(243, 246, 251)
local PINK, BLUE, PURPLE, CYAN, SKY = C(255, 77, 109), C(61, 139, 255), C(162, 89, 255), C(54, 214, 231), C(150, 220, 255)
local COL = {
	R11A_FoamBat = BLUE, R11A_LeafBlower = CYAN, R11A_HomingBee = GOLD, R11A_Magnet = PINK, R11A_CreamPie = PEARL, R11A_Dodgeball = PINK,
	R11A_PartyBomb = PURPLE, R11A_ToyCar = BLUE, R11A_UppercutMitt = GOLD, R11A_PartyHorn = PINK, R11A_PepperShaker = SKY, R11A_TossMitts = PURPLE,
	R11A_Pin = PINK, R11A_TickleFeather = PURPLE, R11A_BounceCap = PINK, R11A_MegaBeachBall = GOLD,
}
-- each item's own sound on top of the Pow: { sound, volume x, pitch } (every name is in ItemDefs.Sounds; no uploads)
local SIG = {
	R11A_FoamBat = { "BatHit", 1.3, 1.25 }, R11A_LeafBlower = { "Wind", 0.8, 1.3 }, R11A_HomingBee = { "BubblePop", 1.2, 1.5 },
	R11A_CreamPie = { "Splat", 1.5, 1.0 }, R11A_Dodgeball = { "Boing", 1.4, 1.25 }, R11A_PartyBomb = { "Boom", 0.9, 1.25 },
	R11A_ToyCar = { "Boing", 1.3, 0.8 }, R11A_UppercutMitt = { "Punch", 1.5, 0.85 }, R11A_PartyHorn = { "Squeak", 1.5, 0.7 },
	R11A_PepperShaker = { "Pow", 0.8, 1.4 }, R11A_TossMitts = { "Whip", 1.3, 0.9 }, R11A_Pin = { "BubblePop", 1.5, 1.2 },
	R11A_TickleFeather = { "Squeak", 1.2, 1.7 }, R11A_BounceCap = { "Boing", 1.6, 1.1 }, R11A_MegaBeachBall = { "Boing", 1.6, 0.6 },
}
local TEX = FX.TEX or {}
local function now() return os.clock() end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude > 0.05 then return f.Unit end return fb or Vector3.new(0, 0, -1) end
local function low() return FX.lowFx and FX.lowFx() or false end
local function rootOf(m) return m and m:FindFirstChild("HumanoidRootPart") end
local function myRoot() return rootOf(player.Character) end
local function isMe(m) return m ~= nil and m == player.Character end
local function sound(name, at, vol, pitch, len) pcall(FX.sound, name, at, vol, pitch, len) end
local function tw(o, t, props, style, dir)
	local x = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	x:Play()
	return x
end
local function fxFolder() -- the shared LabFX folder (one place for every item's local effects)
	local ok, f = pcall(FX.folder)
	if ok and f then return f end
	local g = Workspace:FindFirstChild("R11AFXLocal")
	if not g then g = Instance.new("Folder") g.Name = "R11AFXLocal" g.Parent = Workspace end
	return g
end
local function P(props)
	local p = Instance.new("Part")
	p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	local sph = props.Sphere
	for k, v in pairs(props) do if k ~= "Parent" and k ~= "Sphere" then p[k] = v end end
	if sph then local sm = Instance.new("SpecialMesh") sm.MeshType = Enum.MeshType.Sphere sm.Parent = p end
	p.Parent = props.Parent or fxFolder()
	return p
end
local function NS(a, b) return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b) }) end
local function burst(pos, o)
	o = o or {}
	local n = o.n or 12
	if low() then n = math.max(1, math.ceil(n * 0.35)) end
	local a = Instance.new("Attachment")
	if o.cf then a.CFrame = o.cf else a.Position = pos end
	a.Parent = Workspace.Terrain
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = o.tex or TEX.glow or ""
	pe.Color = o.seq or ColorSequence.new(o.c1 or WHITE, o.c2 or o.c1 or WHITE)
	pe.LightEmission = o.light or 0.6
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
	pe.Rate = 0
	pe.Enabled = false
	pe.Parent = a
	if n > 0 then pe:Emit(n) end
	Debris:AddItem(a, life * 1.4 + 0.4)
	return a
end
local function ring(pos, color, r0, r1, dur, cf, thick, mat, t0)
	local c = cf or CFrame.new(pos)
	local p = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(thick or 0.3, r0 * 2, r0 * 2), CFrame = c * CFrame.Angles(0, 0, math.rad(90)), Color = color, Transparency = t0 or 0.05, Material = mat or Enum.Material.Neon })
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
local CONFETTI = ColorSequence.new({ ColorSequenceKeypoint.new(0, GOLD), ColorSequenceKeypoint.new(0.25, PINK), ColorSequenceKeypoint.new(0.5, BLUE),
	ColorSequenceKeypoint.new(0.75, PURPLE), ColorSequenceKeypoint.new(1, WHITE) })
local glows = setmetatable({}, { __mode = "k" })
local function glow(model, kind, fill, outline, dur, pulse)
	if not model then return end
	glows[model] = glows[model] or {}
	local old = glows[model][kind]
	if old and old.Parent then old:Destroy() end
	local h = Instance.new("Highlight")
	h.Name = "R11A" .. kind
	h.FillColor = fill h.OutlineColor = outline
	h.FillTransparency = 0.45 h.OutlineTransparency = 0
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Adornee = model
	h.Parent = model
	glows[model][kind] = h
	if pulse then
		task.spawn(function()
			local t0 = now()
			while h.Parent and now() - t0 < dur do
				if not pcall(function() h.FillTransparency = 0.35 + 0.25 * math.sin((now() - t0) * pulse) end) then break end
				task.wait(0.05)
			end
		end)
	end
	task.delay(dur, function()
		for k = 1, 5 do
			if not h.Parent or not pcall(function() h.FillTransparency = 0.45 + 0.11 * k h.OutlineTransparency = 0.2 * k end) then break end
			task.wait(0.05)
		end
		if h.Parent then h:Destroy() end
	end)
	return h
end
local function unglow(model, kind)
	local g = glows[model] and glows[model][kind]
	if g and g.Parent then g:Destroy() end
end
-- things that live a while (loops, follow parts): one list so a new round / r11clear removes them all
local live = {}
local function keep(x) table.insert(live, x) return x end
local function clearLive()
	for _, x in ipairs(live) do
		if typeof(x) == "Instance" then pcall(function() x:Destroy() end)
		elseif typeof(x) == "RBXScriptConnection" then x:Disconnect() end
	end
	table.clear(live)
end
local function every(dur, fn) -- run fn(t, dt) every frame for dur seconds (or until it returns false)
	local t0 = now()
	local cn
	cn = RunService.Heartbeat:Connect(function(dt)
		local t = now() - t0
		local ok, more = pcall(fn, t, dt)
		if not ok or more == false or t >= dur then cn:Disconnect() end
	end)
	keep(cn)
	return cn
end

-- ===================== pillars (same maths as the server) =====================
local function pillars()
	local out = {}
	local arena = Workspace:FindFirstChild("Arena")
	if not arena then return out end
	for _, m in ipairs(arena:GetChildren()) do
		local cap = m:IsA("Model") and (m:FindFirstChild("capital_geom") or m:FindFirstChild("capital_geom", true))
		if cap and cap:IsA("BasePart") then
			local c = cap.Position
			table.insert(out, { model = m, center = Vector3.new(c.X, c.Y + cap.Size.Y / 2, c.Z), r = math.min(cap.Size.X, cap.Size.Z) / 2 })
		end
	end
	return out
end
local function pillarUnder(pos)
	local best, by = nil, -math.huge
	for _, p in ipairs(pillars()) do
		if flat(pos - p.center).Magnitude <= p.r + 1.5 and pos.Y >= p.center.Y - 3 and p.center.Y > by then best, by = p, p.center.Y end
	end
	return best
end
local function pillarOf(model)
	for _, p in ipairs(pillars()) do if p.model == model then return p end end
	return nil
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
local function excl()
	local prm = RaycastParams.new()
	prm.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { fxFolder() }
	for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(ex, pl.Character) end end
	for _, n in ipairs({ "Bots", "LabFX", "MovementItems", "Nov9Items", "B1Items", "B1FX", "R11AItems" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	prm.FilterDescendantsInstances = ex
	return prm
end
local function rivals()
	local t = {}
	for _, pl in ipairs(Players:GetPlayers()) do if pl ~= player and pl.Character and rootOf(pl.Character) then table.insert(t, pl.Character) end end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then for _, m in ipairs(bots:GetChildren()) do if m:IsA("Model") and rootOf(m) then local h = m:FindFirstChildOfClass("Humanoid") if h and h.Health > 0 then table.insert(t, m) end end end end
	return t
end

-- ===================== aim previews (only the holder sees them) =====================
local prev = { parts = {}, shownAt = 0 }
local function prevPart(i, props)
	local p = prev.parts[i]
	if not (p and p.Parent) then
		p = P({ Name = "R11APrev", Transparency = 1, Size = Vector3.new(1, 1, 1), Material = Enum.Material.Neon })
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
		local q = center + Vector3.new(math.cos(a) * r, 0.15, math.sin(a) * r)
		prevPart(startI + k - 1, { Shape = Enum.PartType.Block, Size = Vector3.new(0.35, 0.12, seg * 0.62), CFrame = CFrame.lookAt(q, q + Vector3.new(-math.sin(a), 0, math.cos(a))), Color = color, Transparency = transp or 0.25 })
	end
	return startI + segs
end
-- a flat strip on the ground: from `a` along `dir` for `len`, `w` wide (dashes)
local function lane(startI, a, dir, len, w, color, transp, dashes)
	dashes = dashes or 8
	local i = startI
	for k = 0, dashes - 1 do
		local s0 = len * k / dashes
		local q = a + dir * (s0 + len / dashes * 0.35)
		prevPart(i, { Shape = Enum.PartType.Block, Size = Vector3.new(w, 0.1, len / dashes * 0.6), CFrame = CFrame.lookAt(q + Vector3.new(0, 0.12, 0), q + dir + Vector3.new(0, 0.12, 0)), Color = color, Transparency = transp or 0.45 })
		i += 1
	end
	return i
end
local function feetOf(root) return root.Position - Vector3.new(0, 2.85, 0) end
local function lookOf(root) local _, d = aimRay() return unitFlat(d, unitFlat(root.CFrame.LookVector)) end
local AIM = {}
AIM.r11a_horn = function(c, root) hidePrev(lane(1, feetOf(root), lookOf(root), c.def.lab.length, 0.5, PINK, 0.35, 8)) end
AIM.r11a_car = function(c, root) hidePrev(lane(1, feetOf(root), lookOf(root), 30, 1.6, BLUE, 0.5, 10)) end
AIM.r11a_blow = function(c, root) hidePrev(lane(1, feetOf(root), unitFlat(root.CFrame.LookVector), c.def.lab.length, c.def.lab.half * 2, CYAN, 0.6, 8)) end
AIM.r11a_ball = function(c, root)
	local L = c.def.lab
	hidePrev(lane(1, feetOf(root), lookOf(root), L.speed * L.time, L.size, GOLD, 0.7, 10))
end
AIM.r11a_magnet = function(c, root) hidePrev(circle(1, feetOf(root), c.def.lab.radius, PINK, 28, 0.45)) end
AIM.r11a_pepper = function(c, root)
	local L = c.def.lab
	hidePrev(circle(1, feetOf(root) + lookOf(root) * L.ahead, L.radius, SKY, 18, 0.35))
end
-- the bomb: where the throw lands (the same aim ray the server uses), with the blast ring
AIM.r11a_bomb = function(c, root)
	local L = c.def.lab
	local o, d = aimRay()
	local r = Workspace:Raycast(o, d * (L.range + 40), excl())
	local at = r and r.Position or nil
	if at and (at - root.Position).Magnitude > L.range + 6 then at = nil end
	if at then hidePrev(circle(1, at, L.radius, PINK, 28, 0.4)) else hidePrev(1) end
end
-- the bee: a ring under the rival it will chase (the same pick as the server: nearest, a bit in front)
AIM.r11a_bee = function(c, root)
	local L = c.def.lab
	local look = lookOf(root)
	local best, bs = nil, math.huge
	for _, m in ipairs(rivals()) do
		local v = rootOf(m).Position - root.Position
		local d = v.Magnitude
		if d <= L.range then
			local s = d * (1.5 - 0.5 * (d > 0.5 and unitFlat(v):Dot(look) or 1))
			if s < bs then best, bs = m, s end
		end
	end
	if best then hidePrev(circle(1, feetOf(rootOf(best)), 2.6, GOLD, 14, 0.2)) else hidePrev(1) end
end

-- ===================== using the items =====================
local function send(c, extra)
	local origin, dir = aimRay()
	local root = myRoot()
	local a = { phase = "release", dir = dir, origin = origin, pos = root and root.Position or nil }
	if extra then for k, v in pairs(extra) do a[k] = v end end
	AC.stats.sent += 1
	api.send(c.id, a)
end
local function hnd(c) local ok, h = pcall(api.handleOf, c.tool) return ok and h or nil end
local function hook(mech, onFire, custom)
	Lab.ext[mech] = {
		fire = custom or function(c)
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
-- FOAM BAT: the press starts the charge (the server times it); letting go (or 1 s, full) swings. A tap = the quick swing.
local batBusy = false
hook("r11a_bat", nil, function(c)
	local root = myRoot()
	if not root or batBusy then return end
	batBusy = true
	send(c, { phase = "start" })
	local h = hnd(c)
	sound("Whoosh", h, 0.4, 0.7)
	local T = c.def.lab.chargeTime
	local t0 = now()
	local a = nil
	if h then
		a = Instance.new("Attachment") a.Name = "R11ACharge" a.Parent = h
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = TEX.glow or "" pe.Color = ColorSequence.new(WHITE, BLUE) pe.LightEmission = 0.8 pe.LightInfluence = 0
		pe.Size = NS(0.6, 0) pe.Transparency = NS(0.1, 1) pe.Lifetime = NumberRange.new(0.2, 0.4) pe.Speed = NumberRange.new(2, 5)
		pe.SpreadAngle = Vector2.new(180, 180) pe.Rate = 10 pe.Parent = a
	end
	task.spawn(function()
		while c.holding and now() - t0 < T + 0.03 and Lab.current and Lab.current() == c do
			local k = math.clamp((now() - t0) / T, 0, 1)
			if a and a:FindFirstChildOfClass("ParticleEmitter") then a:FindFirstChildOfClass("ParticleEmitter").Rate = 10 + 50 * k end
			task.wait()
		end
		if a then a:Destroy() end
		batBusy = false
		if not (Lab.current and Lab.current() == c) then send(c, { phase = "cancel" }) return end
		pcall(api.playSwing, c)
		sound("Whoosh", hnd(c), 0.9, 0.8 + 0.4 * math.clamp((now() - t0) / T, 0, 1))
		send(c)
	end)
end)
hook("r11a_blow", function(c) sound("Wind", hnd(c), 0.6, 1.4) end)
hook("r11a_bee", function(c) sound("Throw", hnd(c), 0.7, 1.3) end)
hook("r11a_magnet", function(c) sound("GravHum", hnd(c), 0.8, 1.2) end)
hook("r11a_pie", function(c) sound("Throw", hnd(c), 0.8, 1.0) end)
hook("r11a_dodge", function(c) sound("Throw", hnd(c), 0.9, 1.25) end)
hook("r11a_bomb", function(c) sound("Throw", hnd(c), 0.8, 0.85) end)
hook("r11a_car", function(c) sound("Reel", hnd(c), 0.7, 1.6) end)
hook("r11a_upper", function(c) sound("Whoosh", hnd(c), 0.8, 0.75) end)
hook("r11a_horn", function(c) sound("Squeak", hnd(c), 1.0, 0.65) end)
hook("r11a_pepper", function(c) sound("Whoosh", hnd(c), 0.6, 1.5) end)
hook("r11a_toss", function(c) sound("Whoosh", hnd(c), 0.7, 0.9) end)
hook("r11a_pin", function(c) sound("Whoosh", hnd(c), 0.6, 1.6) end)
hook("r11a_tickle", function(c) sound("Whoosh", hnd(c), 0.5, 1.7) end)
hook("r11a_cap", function(c) sound("PowerUp", hnd(c), 0.9, 1.3) end)
hook("r11a_ball", function(c) sound("PowerUp", hnd(c), 1.0, 0.8) end)

-- ===================== effects (server -> everyone) =====================
local H = {}
H.r11refuse = function(text)
	AC.lastRefuse = text
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then return end
	local g = pg:FindFirstChild("N9Toast") or pg:FindFirstChild("B1Toast") or pg:FindFirstChild("R11AToast")
	if not g then
		g = Instance.new("ScreenGui") g.Name = "R11AToast" g.ResetOnSpawn = false g.DisplayOrder = 60 g.IgnoreGuiInset = true g.Parent = pg
		local f = Instance.new("Frame") f.Name = "Pill" f.AnchorPoint = Vector2.new(0.5, 1) f.Position = UDim2.new(0.5, 0, 0.78, 0) f.Size = UDim2.fromOffset(260, 40)
		f.BackgroundColor3 = WHITE f.Parent = g
		local cr = Instance.new("UICorner") cr.CornerRadius = UDim.new(1, 0) cr.Parent = f
		local st = Instance.new("UIStroke") st.Color = GOLD st.Thickness = 2 st.Parent = f
		local l = Instance.new("TextLabel") l.Name = "T" l.BackgroundTransparency = 1 l.Size = UDim2.fromScale(1, 1) l.Font = Enum.Font.FredokaOne l.TextScaled = true
		l.TextColor3 = NAVY l.Parent = f
		local pd = Instance.new("UIPadding") pd.PaddingTop = UDim.new(0, 7) pd.PaddingBottom = UDim.new(0, 7) pd.PaddingLeft = UDim.new(0, 14) pd.PaddingRight = UDim.new(0, 14) pd.Parent = l
	end
	local f = g:FindFirstChild("Pill")
	if not (f and f:FindFirstChild("T")) then return end
	f.T.Text = tostring(text or "Not now!")
	f.Visible = true
	local tok = {}
	AC.toastTok = tok
	task.delay(1.3, function() if AC.toastTok == tok then f.Visible = false end end)
	sound("Squeak", nil, 0.5, 0.8)
end

-- melee swings: an arc puff in the item's colour in front of the swinger
H.r11swing = function(id, char, look, charge)
	local r = rootOf(char)
	if not r then return end
	look = typeof(look) == "Vector3" and look or unitFlat(r.CFrame.LookVector)
	local p = r.Position + look * 4 + Vector3.new(0, 0.6, 0)
	local col = COL[id] or WHITE
	if id == "R11A_UppercutMitt" then
		task.delay(0.12, function()
			burst(p - Vector3.new(0, 1.5, 0), { tex = TEX.star or TEX.glow, c1 = WHITE, c2 = GOLD, n = 12, speed = 30, life = 0.45, s0 = 0.9, spread = 25, dir = Enum.NormalId.Top })
			ring(p - Vector3.new(0, 3.1, 0), GOLD, 1, 5, 0.25, nil, 0.3)
		end)
	elseif id == "R11A_FoamBat" then
		local k = tonumber(charge) or 0
		burst(p, { tex = TEX.glow, c1 = WHITE, c2 = BLUE, n = math.floor(8 + 12 * k), speed = 20 + 20 * k, life = 0.35, s0 = 0.8 + 0.6 * k, spread = 60 })
		if k >= 0.95 then light(p, BLUE, 4, 14, 0.25) end
	elseif id == "R11A_TickleFeather" then
		burst(p, { tex = TEX.smoke or TEX.glow, c1 = WHITE, c2 = PURPLE, n = 8, speed = 10, life = 0.6, s0 = 0.4, s1 = 0.2, light = 0.1, accel = Vector3.new(0, -2, 0) })
	elseif id == "R11A_TossMitts" then
		sound("Punch", r, 0.5, 1.4)
		burst(p, { tex = TEX.glow, c1 = WHITE, c2 = PURPLE, n = 8, speed = 14, life = 0.3, s0 = 0.7 })
	else
		burst(p, { tex = TEX.glow, c1 = WHITE, c2 = col, n = 6, speed = 16, life = 0.3, s0 = 0.6 })
	end
end
H.r11whiff = function(id, char, look)
	local r = rootOf(char)
	if r then burst(r.Position + (typeof(look) == "Vector3" and look or Vector3.zero) * 4, { tex = TEX.smoke or TEX.glow, c1 = WHITE, n = 4, speed = 6, life = 0.4, s0 = 0.6, light = 0.05 }) end
end
local charges = setmetatable({}, { __mode = "k" })
H.r11charge = function(char, T)
	local r = rootOf(char)
	if not r then return end
	if charges[char] then charges[char]:Destroy() end
	local p = P({ Name = "R11ACharge", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 3, 3), Color = BLUE, Material = Enum.Material.Neon, Transparency = 0.6 })
	charges[char] = p
	keep(p)
	local t0 = now()
	every(T + 1.5, function(t)
		if not p.Parent or not r.Parent then return false end
		local k = math.clamp(t / T, 0, 1)
		local s = 3 + 4 * k
		p.Size = Vector3.new(0.2, s, s)
		p.Transparency = 0.65 - 0.35 * k + (k >= 1 and 0.15 * math.sin(t * 20) or 0)
		p.CFrame = CFrame.new(r.Position - Vector3.new(0, 2.85, 0)) * CFrame.Angles(0, 0, math.rad(90))
		if k >= 1 and not p:GetAttribute("Full") then p:SetAttribute("Full", true) p.Color = WHITE sound("PowerUp", r, 0.5, 1.6) end
	end)
	task.delay(T + 1.5, function() if p.Parent then p:Destroy() end end)
end
H.r11chargeEnd = function(char) local p = charges[char] if p then charges[char] = nil p:Destroy() end end

-- LEAF BLOWER: a stream of air puffs + flecks out of the nozzle for its time; the wind sound keeps going
H.r11blow = function(char, T, len, look)
	local r = rootOf(char)
	if not r then return end
	look = typeof(look) == "Vector3" and look or unitFlat(r.CFrame.LookVector)
	local a = Instance.new("Attachment") a.Name = "R11ABlow" a.Parent = r
	local function aimA() a.WorldCFrame = CFrame.lookAt(r.Position + Vector3.new(0, 0.3, 0) + look * 2, r.Position + Vector3.new(0, 0.3, 0) + look * 3) end
	aimA()
	keep(a)
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = TEX.smoke or TEX.glow or "" pe.Color = ColorSequence.new(WHITE, SKY) pe.LightEmission = 0.2 pe.LightInfluence = 0
	pe.Size = NS(0.8, 2.6) pe.Transparency = NS(0.35, 1) pe.Lifetime = NumberRange.new(len / 45, len / 35) pe.Speed = NumberRange.new(38, 48)
	pe.SpreadAngle = Vector2.new(8, 8) pe.EmissionDirection = Enum.NormalId.Front pe.Rate = low() and 14 or 40 pe.Parent = a
	local pe2 = Instance.new("ParticleEmitter")
	pe2.Texture = TEX.star or TEX.glow or "" pe2.Color = ColorSequence.new(GOLD, PEARL) pe2.LightEmission = 0.4 pe2.LightInfluence = 0
	pe2.Size = NS(0.35, 0.2) pe2.Transparency = NS(0, 1) pe2.Lifetime = NumberRange.new(len / 40, len / 32) pe2.Speed = NumberRange.new(34, 44)
	pe2.SpreadAngle = Vector2.new(12, 12) pe2.EmissionDirection = Enum.NormalId.Front pe2.RotSpeed = NumberRange.new(-300, 300) pe2.Rate = low() and 4 or 12 pe2.Parent = a
	local N12 = AC.n12fx()
	if N12 then
		-- Nov 12: leaves (not gold stars) ride the stream, a swoosh pulses down the real push lane, and the blower stays in the hand
		pcall(N12.blowLeaves, pe2)
		local tool = char:FindFirstChildOfClass("Tool")
		if tool then pcall(N12.keepInHand, char, tool, T + 0.15) end
	end
	every(T, function(t, dt)
		if not a.Parent then return false end
		aimA() -- the wind lane stays where it was aimed (the server pushes along it)
		if N12 and math.floor(t / 0.32) ~= math.floor((t - dt) / 0.32) then pcall(N12.blowPulse, r, look, len) end
		if math.floor(t / 0.7) ~= math.floor((t - dt) / 0.7) then sound("Wind", r, 0.5, 1.35) end
	end)
	sound("Wind", r, 0.6, 1.35)
	a:SetAttribute("Owner", char.Name)
	task.delay(T, function() pe.Enabled = false pe2.Enabled = false Debris:AddItem(a, 1.2) end)
end
H.r11blowEnd = function(char)
	local r = rootOf(char)
	local a = r and r:FindFirstChild("R11ABlow")
	if a then for _, e in ipairs(a:GetChildren()) do if e:IsA("ParticleEmitter") then e.Enabled = false end end Debris:AddItem(a, 1) end
end

-- HOMING BEE: a sparkle trail + a buzz while it flies; a gold ring under the rival it's after
H.r11bee = function(m, target, life)
	local body = m and m:FindFirstChild("Body")
	if not body then return end
	local a0 = Instance.new("Attachment") a0.Position = Vector3.new(0, 0.3, 0.6) a0.Parent = body
	local a1 = Instance.new("Attachment") a1.Position = Vector3.new(0, -0.3, 0.6) a1.Parent = body
	local tr = Instance.new("Trail") tr.Attachment0 = a0 tr.Attachment1 = a1 tr.Color = ColorSequence.new(WHITE, GOLD) tr.LightEmission = 0.6
	tr.Transparency = NS(0.3, 1) tr.Lifetime = 0.35 tr.FaceCamera = true tr.Parent = body
	local wl, wr = m:FindFirstChild("WingL"), m:FindFirstChild("WingR")
	every(life + 0.2, function(t, dt)
		if not body.Parent then return false end
		if math.floor(t / 0.45) ~= math.floor((t - dt) / 0.45) then sound("GravHum", body, 0.5, 2.6, 0.4) end
		-- wings flutter (local only: the server only moves the whole bee)
		local f = math.sin(t * 60) * 0.5
		if wl and wl.Parent then wl.Transparency = 0.2 + 0.3 * math.abs(f) end
		if wr and wr.Parent then wr.Transparency = 0.2 + 0.3 * math.abs(f) end
	end)
	local tr0 = rootOf(target)
	if tr0 then
		local ringP = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.15, 4.4, 4.4), Color = GOLD, Material = Enum.Material.Neon, Transparency = 0.35 })
		keep(ringP)
		every(life, function()
			if not (ringP.Parent and tr0.Parent and body.Parent) then if ringP.Parent then ringP:Destroy() end return false end
			ringP.CFrame = CFrame.new(tr0.Position - Vector3.new(0, 2.8, 0)) * CFrame.Angles(0, 0, math.rad(90))
		end)
		task.delay(life, function() if ringP.Parent then ringP:Destroy() end end)
		if isMe(target) then sound("GravHum", nil, 0.6, 2.4, 0.5) end
	end
end
H.r11beeEnd = function(m, at, why)
	if typeof(at) ~= "Vector3" then return end
	if why == "bonk" then
		burst(at, { tex = TEX.star or TEX.glow, c1 = WHITE, c2 = GOLD, n = 14, speed = 26, life = 0.4, s0 = 0.8 })
	else
		burst(at, { tex = TEX.smoke or TEX.glow, c1 = WHITE, c2 = GOLD, n = 8, speed = 8, life = 0.5, s0 = 0.7, light = 0.1 })
		sound("BubblePop", at, 0.6, 1.4)
	end
end

-- MAGNET: the warning ring (pink, pulsing), then pull lines to each rival caught
H.r11magWarn = function(char, R, warn)
	local r = rootOf(char)
	if not r then return end
	sound("GravHum", r, 0.9, 1.0)
	local g = r.Position - Vector3.new(0, 2.85, 0)
	local p = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, R * 2, R * 2), CFrame = CFrame.new(g) * CFrame.Angles(0, 0, math.rad(90)), Color = PINK, Material = Enum.Material.Neon, Transparency = 0.75 })
	keep(p)
	every(warn + 0.1, function(t)
		if not (p.Parent and r.Parent) then return false end
		p.CFrame = CFrame.new(r.Position - Vector3.new(0, 2.85, 0)) * CFrame.Angles(0, 0, math.rad(90))
		local k = math.clamp(t / warn, 0, 1)
		p.Size = Vector3.new(0.2, R * 2 * (1 - 0.15 * k), R * 2 * (1 - 0.15 * k))
		p.Transparency = 0.75 - 0.35 * k
	end)
	task.delay(warn + 0.1, function() if p.Parent then tw(p, 0.2, { Transparency = 1 }) Debris:AddItem(p, 0.25) end end)
end
H.r11magPull = function(char, models, T)
	local r = rootOf(char)
	if not r or type(models) ~= "table" then return end
	if #models > 0 then sound("Reel", r, 0.8, 1.3) end
	for _, m in ipairs(models) do
		local mr = rootOf(m)
		if mr then
			local ln = P({ Size = Vector3.new(0.2, 0.2, 1), Color = PINK, Material = Enum.Material.Neon, Transparency = 0.3 })
			keep(ln)
			glow(m, "Mag", PINK, WHITE, T, 14)
			every(T, function()
				if not (ln.Parent and mr.Parent and r.Parent) then if ln.Parent then ln:Destroy() end return false end
				local a, b = r.Position, mr.Position
				local len = (b - a).Magnitude
				ln.Size = Vector3.new(0.18, 0.18, math.max(len, 0.1))
				ln.CFrame = CFrame.lookAt((a + b) / 2, b)
			end)
			task.delay(T, function() if ln.Parent then ln:Destroy() end end)
		end
	end
end

-- ===================== your own body (only the client can move it) =====================
-- MAGNET on you: pulled toward the magnet for its time; walking away beats it; never off your pillar top; stops 4 studs short
H.r11pull = function(byChar, T, pull, stop, pillarModel)
	local br = rootOf(byChar)
	local me = myRoot()
	if not (br and me) then return end
	AC.stats.moved.pull = (AC.stats.moved.pull or 0) + 1
	every(T, function(t, dt)
		local r = myRoot()
		if not (r and br.Parent) or r:FindFirstChild("SOPItemKnock") then return false end
		local to = flat(br.Position - r.Position)
		if to.Magnitude <= stop then return end
		local np = r.Position + to.Unit * math.min(pull * dt, to.Magnitude - stop)
		local pl = pillarOf(pillarModel)
		if pl and flat(np - pl.center).Magnitude > pl.r - 1.2 then return end
		r.CFrame = r.CFrame + (np - r.Position)
	end)
end
-- TOSS MITTS on you: held in front of the grabber (kept on their pillar top) until the toss
H.r11held = function(byChar, T, ahead, lockLook)
	local br = rootOf(byChar)
	if not br then return end
	AC.stats.moved.held = (AC.stats.moved.held or 0) + 1
	every(T + 0.05, function()
		local r = myRoot()
		if not (r and br.Parent) then return false end
		local look = typeof(lockLook) == "Vector3" and lockLook or unitFlat(br.CFrame.LookVector)
		local p = br.Position + look * ahead
		local pl = pillarUnder(br.Position)
		if pl then
			local off = flat(p - pl.center)
			local lim = math.max(pl.r - 1.8, 0.5)
			if off.Magnitude > lim then p = Vector3.new(pl.center.X, p.Y, pl.center.Z) + off.Unit * lim end
		end
		r.CFrame = CFrame.lookAt(p, p - look)
		r.AssemblyLinearVelocity = Vector3.zero
	end)
end
-- BOUNCE CAP: you landed on a head: boing up
H.r11bounce = function(vy)
	local r = myRoot()
	if not r then return end
	AC.stats.moved.bounce = (AC.stats.moved.bounce or 0) + 1
	local v = r.AssemblyLinearVelocity
	r.AssemblyLinearVelocity = Vector3.new(v.X, tonumber(vy) or 60, v.Z)
	shake(1.5, 0.12)
end

-- ===================== thrown things (Pie, Dodgeball, Party Bomb): the same arc the server flies =====================
local shots = {}
local function shotModel(kind)
	local m = Instance.new("Model")
	m.Name = "R11AShot"
	local parts = {}
	local function add(props, off) local p = P(props) p.Parent = m table.insert(parts, { p = p, off = off or CFrame.new() }) return p end
	if kind == "pie" then
		add({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 2.0, 2.0), Color = GOLD }, CFrame.Angles(0, 0, math.rad(90)))
		add({ Size = Vector3.new(1.8, 0.9, 1.8), Color = WHITE, Sphere = true }, CFrame.new(0, 0.3, 0))
		add({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.5, 0.5, 0.5), Color = PINK }, CFrame.new(0, 0.8, 0))
	elseif kind == "dodge" then
		add({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.6, 1.6, 1.6), Color = PINK })
		add({ Size = Vector3.new(1.66, 1.66, 0.3), Color = WHITE, Sphere = true })
	else
		add({ Shape = Enum.PartType.Ball, Size = Vector3.new(2.0, 2.0, 2.0), Color = PEARL })
		add({ Size = Vector3.new(2.06, 2.06, 0.38), Color = PURPLE, Sphere = true })
		add({ Size = Vector3.new(0.38, 2.06, 2.06), Color = PURPLE, Sphere = true })
		add({ Size = Vector3.new(0.8, 0.45, 0.45), Color = GOLD, Sphere = true }, CFrame.new(0, 1.1, 0))
		add({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.36, 0.36, 0.36), Color = GOLD, Material = Enum.Material.Neon }, CFrame.new(0, 1.6, 0))
	end
	m.Parent = fxFolder()
	return m, parts
end
local function placeShot(parts, cf) for _, x in ipairs(parts) do x.p.CFrame = cf * x.off end end
H.r11shot = function(kind, id, char, start, vel, G, maxT)
	if typeof(start) ~= "Vector3" or typeof(vel) ~= "Vector3" then return end
	local m, parts = shotModel(kind)
	keep(m)
	local s = { m = m, kind = kind }
	shots[id] = s
	local spin = 0
	every(maxT + 0.2, function(t, dt)
		if not m.Parent or shots[id] ~= s then return false end
		local p = start + vel * t - Vector3.new(0, 0.5 * G * t * t, 0)
		local v = vel - Vector3.new(0, G * t, 0)
		spin += dt * (kind == "pie" and 2 or 12)
		local f = unitFlat(v, Vector3.new(0, 0, -1))
		local cf = CFrame.lookAt(p, p + f)
		if kind == "pie" then cf = cf * CFrame.Angles(math.rad(-15), spin, 0) else cf = cf * CFrame.Angles(-spin, 0, 0) end
		placeShot(parts, cf)
	end)
	task.delay(maxT + 0.25, function() if m.Parent then m:Destroy() end shots[id] = nil end)
end
H.r11shotEnd = function(id, pos, model, normal)
	local s = shots[id]
	shots[id] = nil
	if s and s.m.Parent then s.m:Destroy() end
	if typeof(pos) ~= "Vector3" then return end
	local kind = s and s.kind
	if kind == "pie" then
		burst(pos, { tex = TEX.smoke or TEX.glow, c1 = WHITE, c2 = PEARL, n = 16, speed = 20, life = 0.6, s0 = 1.0, s1 = 0.4, light = 0.05, accel = Vector3.new(0, -25, 0) })
		if not model then sound("Splat", pos, 0.9, 1.1) end
	elseif kind == "dodge" then
		if not model then sound("Boing", pos, 0.6, 1.4) burst(pos, { tex = TEX.glow, c1 = WHITE, c2 = PINK, n = 6, speed = 10, life = 0.3 }) end
	end
end
-- CREAM PIE on someone: a dollop of cream on their head for a while (everyone sees it)
H.r11pieHit = function(model, T)
	local head = model and model:FindFirstChild("Head")
	if not head then return end
	local parts = {}
	for k, o in ipairs({ { 0, 0.5, -0.45, 1.3 }, { 0.45, 0.2, -0.5, 0.8 }, { -0.5, 0.35, -0.42, 0.75 }, { 0.1, 0.85, -0.1, 0.9 } }) do
		local p = P({ Name = "R11ACream", Shape = Enum.PartType.Ball, Size = Vector3.new(o[4], o[4], o[4]), Color = k == 4 and PEARL or WHITE, Anchored = false, Massless = true })
		p.CFrame = head.CFrame * CFrame.new(o[1], o[2], o[3])
		local w = Instance.new("WeldConstraint") w.Part0 = head w.Part1 = p w.Parent = p
		p.Parent = model
		table.insert(parts, p)
		keep(p)
	end
	local cherry = P({ Name = "R11ACream", Shape = Enum.PartType.Ball, Size = Vector3.new(0.4, 0.4, 0.4), Color = PINK, Anchored = false, Massless = true })
	cherry.CFrame = head.CFrame * CFrame.new(0.1, 1.35, -0.1)
	local w = Instance.new("WeldConstraint") w.Part0 = head w.Part1 = cherry w.Parent = cherry
	cherry.Parent = model
	table.insert(parts, cherry) keep(cherry)
	task.delay(T, function() for _, p in ipairs(parts) do if p.Parent then tw(p, 0.3, { Transparency = 1 }) Debris:AddItem(p, 0.35) end end end)
end
-- CREAM PIE on YOU: cream blobs in the four corners of your screen (the middle stays clear, no blur)
H.r11splat = function(T)
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then return end
	local old = pg:FindFirstChild("R11ASplat") if old then old:Destroy() end
	local g = Instance.new("ScreenGui") g.Name = "R11ASplat" g.ResetOnSpawn = false g.IgnoreGuiInset = true g.DisplayOrder = 5 g.Parent = pg
	AC.stats.moved.splat = (AC.stats.moved.splat or 0) + 1
	local blobs = {}
	local spots = { { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } }
	for i, s in ipairs(spots) do
		for j = 1, 3 do
			local f = Instance.new("Frame")
			local sz = (j == 1) and 0.3 or (j == 2 and 0.17 or 0.12)
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			local ox = (j == 1) and 0 or (j == 2 and 0.16 or 0.06)
			local oy = (j == 1) and 0 or (j == 2 and 0.04 or 0.17)
			f.Position = UDim2.fromScale(s[1] == 0 and ox or 1 - ox, s[2] == 0 and oy or 1 - oy)
			f.Size = UDim2.fromScale(sz, sz)
			local ar = Instance.new("UIAspectRatioConstraint") ar.AspectRatio = 1 ar.DominantAxis = Enum.DominantAxis.Height ar.Parent = f
			f.BackgroundColor3 = (j == 2) and PEARL or WHITE
			f.BackgroundTransparency = 0.05
			f.BorderSizePixel = 0
			local cr = Instance.new("UICorner") cr.CornerRadius = UDim.new(0.5, 0) cr.Parent = f
			f.Parent = g
			table.insert(blobs, f)
		end
	end
	sound("Splat", nil, 0.8, 0.95)
	task.delay(T, function()
		for _, f in ipairs(blobs) do if f.Parent then tw(f, 0.35, { BackgroundTransparency = 1 }) end end
		Debris:AddItem(g, 0.4)
	end)
end
-- DODGEBALL: the bounce on to the next rival
H.r11dodgeBounce = function(from, model, fly)
	local tr = rootOf(model)
	if typeof(from) ~= "Vector3" or not tr then return end
	local m, parts = shotModel("dodge")
	keep(m)
	sound("Boing", from, 1.0, 1.3)
	every(fly, function(t)
		if not (m.Parent and tr.Parent) then return false end
		local k = math.clamp(t / fly, 0, 1)
		local p = from:Lerp(tr.Position, k) + Vector3.new(0, 4 * k * (1 - k) * 3, 0)
		placeShot(parts, CFrame.new(p) * CFrame.Angles(t * 12, 0, 0))
	end)
	task.delay(fly + 0.03, function() if m.Parent then m:Destroy() end end)
end

-- PARTY BOMB: the ring on the ground (rides the bomb), blinks faster and faster, then the POP
H.r11bombSet = function(m, at, R, fuse)
	if not (m and typeof(at) == "Vector3") then return end
	sound("Boing", at, 0.6, 0.9)
	local rp = P({ Name = "R11ABombRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.15, R * 2, R * 2), Color = PINK, Material = Enum.Material.Neon, Transparency = 0.7 })
	local edge = P({ Name = "R11ABombRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.18, R * 2 + 0.6, R * 2 + 0.6), Color = WHITE, Material = Enum.Material.Neon, Transparency = 0.8 })
	keep(rp) keep(edge)
	local spark = m:FindFirstChild("Spark")
	local nextBlink, n = 0, 0
	every(fuse + 0.3, function(t)
		if not (rp.Parent and m.Parent) then if rp.Parent then rp:Destroy() edge:Destroy() end return false end
		local pv = m:GetPivot().Position - Vector3.new(0, 1.05, 0)
		rp.CFrame = CFrame.new(pv + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90))
		edge.CFrame = CFrame.new(pv + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90))
		if t >= nextBlink then
			n += 1
			local gap = math.max(0.1, 0.42 * (1 - t / fuse))
			nextBlink = t + gap
			rp.Transparency = 0.35 edge.Transparency = 0.4
			tw(rp, gap * 0.8, { Transparency = 0.75 }) tw(edge, gap * 0.8, { Transparency = 0.85 })
			sound("Drum", pv, 0.4, 1.6 + math.min(t / fuse, 1) * 0.5, 0.4)
			if spark and spark.Parent then spark.Color = (n % 2 == 0) and GOLD or WHITE end
		end
	end)
end
H.r11bombBoom = function(at, R)
	if typeof(at) ~= "Vector3" then return end
	for _, x in ipairs(fxFolder():GetChildren()) do
		if x.Name == "R11ABombRing" and x:IsA("BasePart") and (x.Position - at).Magnitude < 2.5 then x:Destroy() end
	end
	sound("Boom", at, 0.9, 1.25)
	sound("BubblePop", at, 1.2, 0.7)
	burst(at + Vector3.new(0, 1.5, 0), { tex = TEX.glow, seq = CONFETTI, n = 40, speed = 45, life = 0.8, s0 = 0.8, s1 = 0.4, light = 0.3, accel = Vector3.new(0, -25, 0) })
	burst(at + Vector3.new(0, 1, 0), { tex = TEX.smoke or TEX.glow, c1 = WHITE, c2 = PEARL, n = 14, speed = 20, life = 0.7, s0 = 2.5, s1 = 1.0, light = 0.05 })
	ring(at + Vector3.new(0, 0.2, 0), PINK, 1.5, R + 1, 0.3, nil, 0.4)
	ring(at + Vector3.new(0, 0.3, 0), WHITE, 1, R, 0.25, nil, 0.25)
	light(at + Vector3.new(0, 2, 0), PINK, 6, R * 2.5, 0.35)
	local me = myRoot()
	if me and (me.Position - at).Magnitude < R * 2.5 then shake(3, 0.25) end
end
H.r11bombFizzle = function(at)
	if typeof(at) ~= "Vector3" then return end
	burst(at, { tex = TEX.smoke or TEX.glow, c1 = WHITE, c2 = SKY, n = 10, speed = 8, life = 0.7, s0 = 1.2, light = 0.05 })
	sound("Bubbles", at, 0.6, 1.2)
end

-- TOY CAR: a wind-up whirr, a little sparkle trail behind it
H.r11car = function(m, at, look)
	local body = m and m:FindFirstChild("Body")
	if not body then return end
	sound("Reel", body, 0.8, 1.8, 1.5)
	local a0 = Instance.new("Attachment") a0.Position = Vector3.new(0.6, -0.2, 1.3) a0.Parent = body
	local a1 = Instance.new("Attachment") a1.Position = Vector3.new(-0.6, -0.2, 1.3) a1.Parent = body
	local tr = Instance.new("Trail") tr.Attachment0 = a0 tr.Attachment1 = a1 tr.Color = ColorSequence.new(WHITE, SKY) tr.LightEmission = 0.4
	tr.Transparency = NS(0.4, 1) tr.Lifetime = 0.25 tr.Parent = body
	local key = m:FindFirstChild("KeyLoop")
	every(2, function(t, dt)
		if not body.Parent then return false end
		if math.floor(t / 0.5) ~= math.floor((t - dt) / 0.5) then sound("Reel", body, 0.35, 2.2, 0.5) end
		if key and key.Parent then key.Transparency = 0 end
	end)
end
H.r11carEnd = function(m, at, why)
	if typeof(at) ~= "Vector3" then return end
	if why == "bump" then burst(at + Vector3.new(0, 1, 0), { tex = TEX.star or TEX.glow, c1 = WHITE, c2 = BLUE, n = 14, speed = 22, life = 0.4 })
	elseif why == "sea" then burst(at, { tex = TEX.smoke or TEX.glow, c1 = WHITE, c2 = SKY, n = 10, speed = 10, life = 0.5, s0 = 1 }) sound("Bubbles", at, 0.6, 1.2)
	else burst(at + Vector3.new(0, 0.6, 0), { tex = TEX.glow, c1 = WHITE, c2 = BLUE, n = 8, speed = 10, life = 0.35 }) sound("BubblePop", at, 0.6, 1.3) end
end

-- PARTY HORN: the curl unrolls straight out (pink and white stripes), then rolls back
H.r11horn = function(char, look, len, didHit)
	local r = rootOf(char)
	if not (r and typeof(look) == "Vector3") then return end
	local o = r.Position + Vector3.new(0, 0.6, 0) + look * 1.2
	local segs = {}
	local N = 8
	for k = 1, N do
		local p = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 0.55, 0.55), Color = (k % 2 == 0) and WHITE or PINK, Transparency = 0 })
		table.insert(segs, p)
		keep(p)
	end
	local tip = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.75, 0.75, 0.75), Color = GOLD })
	keep(tip)
	every(0.5, function(t)
		local out = t < 0.15 and t / 0.15 or (t < 0.3 and 1 or math.max(0, 1 - (t - 0.3) / 0.2))
		local L = len * out
		local base = r.Parent and (r.Position + Vector3.new(0, 0.6, 0) + look * 1.2) or o
		for k, p in ipairs(segs) do
			local s0, s1 = L * (k - 1) / N, L * k / N
			local mid = base + look * ((s0 + s1) / 2)
			p.Size = Vector3.new(math.max(s1 - s0, 0.05), 0.55, 0.55)
			p.CFrame = CFrame.lookAt(mid, mid + look) * CFrame.Angles(0, math.rad(90), 0)
		end
		tip.CFrame = CFrame.new(base + look * (L + 0.2))
	end)
	task.delay(0.52, function() for _, p in ipairs(segs) do p:Destroy() end tip:Destroy() end)
	sound("Squeak", r, 0.9, 0.62)
	if didHit then task.delay(0.15, function() burst(o + look * len, { tex = TEX.glow, seq = CONFETTI, n = 12, speed = 22, life = 0.45, s0 = 0.6, light = 0.2 }) end) end
end

-- PEPPER SHAKER: a puff with dark flecks; the sneezers wobble, then ACHOO x3
H.r11pepper = function(char, at, R)
	if typeof(at) ~= "Vector3" then return end
	sound("Whoosh", at, 0.8, 1.5)
	sound("Bubbles", at, 0.5, 1.8)
	burst(at, { tex = TEX.smoke or TEX.glow, c1 = PEARL, c2 = SKY, n = 22, speed = R * 1.6, life = 1.2, s0 = 2.2, s1 = 1.2, light = 0.05, drag = 4, spread = 180 })
	burst(at, { tex = TEX.glow, c1 = NAVY, c2 = NAVY, n = 18, speed = R * 2, life = 0.9, s0 = 0.25, s1 = 0.15, light = 0, drag = 4 })
	local p = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, R * 2, R * 2), CFrame = CFrame.new(at - Vector3.new(0, 2.8, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = SKY, Material = Enum.Material.Neon, Transparency = 0.6 })
	tw(p, 1.2, { Transparency = 1 })
	Debris:AddItem(p, 1.25)
end
H.r11sniff = function(model, T)
	glow(model, "Sniff", SKY, WHITE, T + 0.1, 18)
end
H.r11sneeze = function(model, k)
	local head = model and model:FindFirstChild("Head")
	if not head then return end
	local f = head.CFrame.LookVector
	sound("Whoosh", head, 0.9, 1.3 + 0.1 * (k or 1))
	sound("Squeak", head, 0.5, 1.9)
	burst(head.Position + f * 0.8, { tex = TEX.smoke or TEX.glow, c1 = WHITE, c2 = SKY, n = 10, speed = 18, life = 0.5, s0 = 0.9, s1 = 0.4, light = 0.05, spread = 30, cf = CFrame.lookAt(head.Position + f * 0.8, head.Position + f * 3) * CFrame.Angles(math.rad(-90), 0, 0) })
end

-- TOSS MITTS: the grab (purple glow on the held one), the toss
H.r11grab = function(model, byChar, T)
	glow(model, "Grab", PURPLE, WHITE, T + 0.1, 20)
	local r = rootOf(model)
	if r then sound("Punch", r, 0.8, 0.8) burst(r.Position, { tex = TEX.glow, c1 = WHITE, c2 = PURPLE, n = 10, speed = 12, life = 0.3 }) end
end
H.r11release = function(model, byChar, toss)
	unglow(model, "Grab")
	local r = rootOf(model)
	if r and toss then sound("Whoosh", r, 1.0, 0.8) burst(r.Position, { tex = TEX.streak or TEX.glow, c1 = WHITE, c2 = PURPLE, n = 10, speed = 30, life = 0.3 }) end
end

-- PIN: the shield POP
H.r11pop = function(model, pos, n)
	if typeof(pos) ~= "Vector3" then return end
	if (n or 0) > 0 then
		sound("BubblePop", pos, 1.4, 0.9)
		sound("ShieldBlock", pos, 0.8, 1.4)
		ring(pos, PINK, 1, 7, 0.3, CFrame.new(pos), 0.3)
		burst(pos, { tex = TEX.glow, c1 = WHITE, c2 = SKY, n = 22, speed = 30, life = 0.4, s0 = 0.8 })
	else
		burst(pos, { tex = TEX.glow, c1 = WHITE, c2 = PINK, n = 6, speed = 10, life = 0.25, s0 = 0.5 })
	end
end
-- TICKLE FEATHER: purple wobble + giggles for its time
H.r11tickle = function(model, T)
	glow(model, "Tickle", PURPLE, WHITE, T, 24)
	local head = model and model:FindFirstChild("Head")
	if not head then return end
	every(T, function(t, dt)
		if not head.Parent then return false end
		if math.floor(t / 0.4) ~= math.floor((t - dt) / 0.4) then
			sound("Squeak", head, 0.45, 1.8 + math.random() * 0.4, 0.3)
			burst(head.Position + Vector3.new(0, 1.2, 0), { tex = TEX.star or TEX.glow, c1 = WHITE, c2 = PURPLE, n = 3, speed = 6, life = 0.4, s0 = 0.4, accel = Vector3.new(0, 4, 0) })
		end
	end)
end

-- BOUNCE CAP: a springy pink cap on their head while it lasts
local capsOn = setmetatable({}, { __mode = "k" })
H.r11cap = function(char, T)
	local head = char and char:FindFirstChild("Head")
	if not head then return end
	if capsOn[char] then for _, p in ipairs(capsOn[char]) do p:Destroy() end end
	local parts = {}
	local function add(props, off)
		local p = P(props) p.Anchored = false p.Massless = true
		p.CFrame = head.CFrame * off
		local w = Instance.new("WeldConstraint") w.Part0 = head w.Part1 = p w.Parent = p
		p.Name = "R11ACap" p.Parent = char
		table.insert(parts, p) keep(p)
	end
	add({ Size = Vector3.new(1.35, 0.85, 1.35), Color = PINK, Sphere = true }, CFrame.new(0, 0.6, 0))
	add({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, 1.5, 1.5), Color = WHITE }, CFrame.new(0, 0.45, -0.25) * CFrame.Angles(0, 0, math.rad(90)))
	add({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 0.35, 0.35), Color = GOLD }, CFrame.new(0, 1.15, 0) * CFrame.Angles(0, 0, math.rad(90)))
	add({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.45, 0.45, 0.45), Color = WHITE }, CFrame.new(0, 1.45, 0))
	capsOn[char] = parts
	sound("Boing", head, 0.7, 1.3)
	task.delay(T, function() if capsOn[char] == parts then capsOn[char] = nil for _, p in ipairs(parts) do if p.Parent then p:Destroy() end end end end)
end
H.r11capEnd = function(char)
	local parts = capsOn[char]
	if parts then capsOn[char] = nil for _, p in ipairs(parts) do if p.Parent then p:Destroy() end end end
end
H.r11stomp = function(model, pos, by)
	if typeof(pos) ~= "Vector3" then return end
	sound("Boing", pos, 1.4, 1.05)
	ring(pos, PINK, 0.8, 4, 0.25, nil, 0.25)
	burst(pos, { tex = TEX.star or TEX.glow, c1 = WHITE, c2 = GOLD, n = 12, speed = 18, life = 0.4, s0 = 0.7 })
	if isMe(by) or isMe(model) then shake(1.5, 0.15) end
end

-- MEGA BEACH BALL: the ghost ball puffs up where it will start + its lane on the ground (everyone sees it coming), then the roll
H.r11ballWarn = function(char, start, look, size, inflate, dist)
	if typeof(start) ~= "Vector3" or typeof(look) ~= "Vector3" then return end
	sound("PowerUp", start, 1.0, 0.7)
	local g = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(start), Color = GOLD, Material = Enum.Material.Neon, Transparency = 0.7 })
	tw(g, inflate, { Size = Vector3.new(size, size, size), Transparency = 0.85 })
	Debris:AddItem(g, inflate + 0.05)
	local feet = start - Vector3.new(0, size / 2, 0)
	local strip = P({ Size = Vector3.new(size, 0.1, dist), CFrame = CFrame.lookAt(feet + look * (dist / 2) + Vector3.new(0, 0.12, 0), feet + look * (dist + 1) + Vector3.new(0, 0.12, 0)), Color = GOLD, Material = Enum.Material.Neon, Transparency = 0.75 })
	keep(strip)
	tw(strip, inflate + 3, { Transparency = 1 })
	Debris:AddItem(strip, inflate + 3.05)
end
H.r11ball = function(m, T)
	local b = m and m:FindFirstChild("Ball")
	if not b then return end
	sound("Boing", b, 1.2, 0.55)
	every(T, function(t, dt)
		if not b.Parent then return false end
		if math.floor(t / 0.5) ~= math.floor((t - dt) / 0.5) then sound("Drum", b, 0.6, 0.6, 0.6) end
	end)
end
H.r11ballEnd = function(m, at, why)
	if typeof(at) ~= "Vector3" then return end
	sound("BubblePop", at, 1.4, 0.55)
	burst(at, { tex = TEX.glow, seq = CONFETTI, n = 30, speed = 35, life = 0.7, s0 = 1.0, light = 0.25, accel = Vector3.new(0, -20, 0) })
	burst(at, { tex = TEX.smoke or TEX.glow, c1 = WHITE, n = 10, speed = 18, life = 0.6, s0 = 3, s1 = 1, light = 0.05 })
end
H.r11clear = function()
	clearLive()
	table.clear(shots)
	hidePrev(1)
	local pg = player:FindFirstChildOfClass("PlayerGui")
	local sp = pg and pg:FindFirstChild("R11ASplat") if sp then sp:Destroy() end
end

fxEv.OnClientEvent:Connect(function(kind, ...)
	local f = H[kind]
	if f then
		AC.stats.fx[kind] = (AC.stats.fx[kind] or 0) + 1
		local ok, err = pcall(f, ...)
		if not ok then warn("[R11AClient] " .. tostring(kind) .. ": " .. tostring(err)) end
	end
end)

-- every helper-A hit: the Nov 9 hit effect (flash, burst, streak, Pow) already plays; add the item's colour + its own sound on top
if n9Ev then
	n9Ev.OnClientEvent:Connect(function(kind, id, model, pos, ownerId, dir, power)
		if kind ~= "n9hit" or type(id) ~= "string" or not COL[id] then return end
		AC.stats.hits += 1
		local ok, err = pcall(function()
			local r = rootOf(model)
			local p = r and r.Position or pos
			if typeof(p) ~= "Vector3" then return end
			local sig = SIG[id]
			if sig then sound(sig[1], p, sig[2], sig[3]) end
			if id == "R11A_PartyBomb" or id == "R11A_PartyHorn" then
				burst(p, { tex = TEX.glow, seq = CONFETTI, n = 16, speed = 28, life = 0.55, s0 = 0.6, s1 = 0.4, light = 0.2, accel = Vector3.new(0, -16, 0) })
			elseif id == "R11A_CreamPie" then
				burst(p, { tex = TEX.smoke or TEX.glow, c1 = WHITE, c2 = PEARL, n = 14, speed = 18, life = 0.6, s0 = 0.9, s1 = 0.3, light = 0.05, accel = Vector3.new(0, -20, 0) })
			elseif id == "R11A_UppercutMitt" or id == "R11A_BounceCap" or id == "R11A_HomingBee" then
				burst(p, { tex = TEX.star or TEX.glow, c1 = WHITE, c2 = COL[id], n = 12, speed = 30, life = 0.4, s0 = 0.9 })
			else
				burst(p, { tex = TEX.glow, c1 = WHITE, c2 = COL[id], n = 12, speed = 35, life = 0.35, s0 = 0.9 })
			end
		end)
		if not ok then warn("[R11AClient] hit: " .. tostring(err)) end
	end)
end
return nil
