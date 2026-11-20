-- PillarItems11DClient (assistant, Nov 11 2026, SOP Test). The client side of ITEM REHAUL helper D's items (ReplicatedStorage.ItemSystem.ExtraDefs_Nov11D;
-- server SSS.PillarItems11DServer): Fishing Net, Copycat Mask, Decoy Duck. Fires each item through LabItemsClient's Lab.ext hooks (click /
-- tap / ITEM button / console button: one press = one use), shows the holder an aim preview (the net's arc + landing ring, the duck's spot),
-- and draws every effect for everyone over R11DFX: the slow net in the air with its shadow ring on the ground (everyone can see where it
-- comes down and sidestep it), the net draped over whoever it caught, the mask on its wearer and the gold streak when it copies, the duck
-- and its pop. Built from parts, built-in shapes, the place's own particle textures and its own sounds (no uploads). Respects Settings
-- (Low Detail / Visual Effects off -> fewer particles via LabFX.lowFx; Camera Shake off -> no shake).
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
if not (Lab and Lab.api and Lab.api.send and Lab.ext) then warn("[R11DClient] LabItemsClient is not running") return nil end
local api = Lab.api
local fxEv = RS:WaitForChild("R11DFX", 60)
if not fxEv then warn("[R11DClient] no R11DFX") return nil end
local n9Ev = RS:FindFirstChild("Nov9ItemsFX") or RS:WaitForChild("Nov9ItemsFX", 30)

local AC = { stats = { sent = 0, fx = {}, hits = 0 } }
_G.SOPItems11DClient = AC
-- Nov 11 item VFX switch (RS.ItemFXNov11 = true): the new look for the five Nov 11 items lives in ItemSystem.ItemFXNov11;
-- false (or the module missing) = this script's own v1044 look, unchanged.
AC.n11fx = function()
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
local PINK, BLUE, PURPLE, CYAN, SKY = C(255, 77, 109), C(61, 139, 255), C(162, 89, 255), C(54, 214, 231), C(150, 220, 255)
local COL = { R11D_FishingNet = BLUE, R11D_CopycatMask = GOLD, R11D_DecoyDuck = GOLD }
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
	local g = Workspace:FindFirstChild("R11DFXLocal")
	if not g then g = Instance.new("Folder") g.Name = "R11DFXLocal" g.Parent = Workspace end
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
	h.Name = "R11D" .. kind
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
	for _, n in ipairs({ "Bots", "LabFX", "MovementItems", "Nov9Items", "B1Items", "B1FX", "R11AItems", "R11BItems", "R11CItems", "R11DItems", "SOPPlaced" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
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
		p = P({ Name = "R11DPrev", Transparency = 1, Size = Vector3.new(1, 1, 1), Material = Enum.Material.Neon })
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

-- ===================== aim previews =====================
local AIM = {}
-- the net: the same throw the server makes (aim ray -> landing, at most `range` flat, at least 0.75 s up), drawn as dots + the landing ring
local function netPath(L, root)
	local o, d = aimRay()
	local r = Workspace:Raycast(o, d * (L.range + 40), excl())
	local aimPt = r and r.Position or (o + d * L.range)
	local head = player.Character and player.Character:FindFirstChild("Head")
	local hp = head and head.Position or root.Position + Vector3.new(0, 1.5, 0)
	local start = hp + unitFlat(d) * 2
	local v = aimPt - start
	if flat(v).Magnitude > L.range then local f = flat(v).Unit * L.range v = Vector3.new(f.X, v.Y, f.Z) end
	if v.Magnitude < 1 then v = unitFlat(d) * 4 - Vector3.new(0, 3, 0) end
	local T = math.max(flat(v).Magnitude / L.speed, 0.75)
	local vel = v / T + Vector3.new(0, 0.5 * L.grav * T, 0)
	return start, vel, L.grav, T, start + v
end
AIM.r11d_net = function(c, root)
	local L = c.def.lab
	local start, vel, G, T, land = netPath(L, root)
	local i = 1
	for k = 1, 10 do
		local t = T * k / 11
		local q = start + vel * t - Vector3.new(0, 0.5 * G * t * t, 0)
		prevPart(i, { Shape = Enum.PartType.Ball, Size = Vector3.new(0.35, 0.35, 0.35), CFrame = CFrame.new(q), Color = WHITE, Transparency = 0.35 })
		i += 1
	end
	local onPillar = pillarUnder(land + Vector3.new(0, 0.5, 0)) ~= nil
	i = circle(i, land, L.radius, onPillar and BLUE or SKY, 24, onPillar and 0.3 or 0.7)
	hidePrev(i)
end
AIM.r11d_duck = function(c, root)
	local L = c.def.lab
	local q = feetOf(root) + lookOf(root) * L.ahead
	hidePrev(circle(1, q, L.bumpR, GOLD, 18, 0.45))
end
local function send(c, extra)
	local origin, dir = aimRay()
	local root = myRoot()
	local a = { phase = "release", dir = dir, origin = origin, pos = root and root.Position or nil }
	if extra then for k, v in pairs(extra) do a[k] = v end end
	AC.stats.sent += 1
	api.send(c.id, a)
end
local function hnd(c) local ok, h = pcall(api.handleOf, c.tool) return ok and h or nil end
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
hook("r11d_net", function(c) sound("Throw", hnd(c), 0.8, 0.8) end)
hook("r11d_mask", function(c) sound("PowerUp", hnd(c), 0.8, 1.4) end)
hook("r11d_duck", function(c) sound("Squeak", hnd(c), 0.9, 0.55) end)

-- ===================== effects =====================
local H = {}
H.r11dRefuse = function(text)
	AC.lastRefuse = text
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then return end
	local g = pg:FindFirstChild("N9Toast") or pg:FindFirstChild("B1Toast") or pg:FindFirstChild("R11DToast")
	if not g then
		g = Instance.new("ScreenGui") g.Name = "R11DToast" g.ResetOnSpawn = false g.DisplayOrder = 60 g.IgnoreGuiInset = true g.Parent = pg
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


-- the net: a round rope net (white ropes, navy rim, gold floats). flat = in the air; dome = draped over someone
local function buildNet(r, dome)
	local parts = {}
	local m = Instance.new("Model") m.Name = "R11DNet"
	local function add(props, off)
		local p = P(props) p.Parent = m
		table.insert(parts, { p = p, off = off })
		return p
	end
	local segs = 14
	local h = dome and r * 0.55 or 0.4
	for k = 1, segs do -- the rim
		local a0, a1 = (k - 1) / segs * math.pi * 2, k / segs * math.pi * 2
		local q0 = Vector3.new(math.cos(a0) * r, 0, math.sin(a0) * r)
		local q1 = Vector3.new(math.cos(a1) * r, 0, math.sin(a1) * r)
		local mid = (q0 + q1) / 2
		add({ Shape = Enum.PartType.Cylinder, Size = Vector3.new((q1 - q0).Magnitude + 0.1, 0.28, 0.28), Color = NAVY }, CFrame.lookAt(mid, mid + (q1 - q0)) * CFrame.Angles(0, math.rad(90), 0))
		if k % 2 == 0 then add({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.6, 0.6, 0.6), Color = GOLD, Reflectance = 0.15 }, CFrame.new(q0)) end
	end
	local ribs = 8
	for k = 1, ribs do -- ropes from the rim over the top (a dome) or across (flat)
		local a = (k - 0.5) / ribs * math.pi * 2
		local rim = Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		local top = Vector3.new(0, h, 0)
		for s = 0, 1 do
			local f0, f1 = s / 2, (s + 1) / 2
			local q0 = rim:Lerp(top, f0) + Vector3.new(0, dome and math.sin(f0 * math.pi * 0.5) * h * 0.4 or 0, 0)
			local q1 = rim:Lerp(top, f1) + Vector3.new(0, dome and math.sin(f1 * math.pi * 0.5) * h * 0.4 or 0, 0)
			local mid = (q0 + q1) / 2
			add({ Shape = Enum.PartType.Cylinder, Size = Vector3.new((q1 - q0).Magnitude + 0.05, 0.14, 0.14), Color = WHITE }, CFrame.lookAt(mid, mid + (q1 - q0)) * CFrame.Angles(0, math.rad(90), 0))
		end
	end
	for _, f in ipairs({ 0.5 }) do -- an inner ring
		local rr = r * f
		local y = dome and h * 0.62 or 0.2
		for k = 1, 10 do
			local a0, a1 = (k - 1) / 10 * math.pi * 2, k / 10 * math.pi * 2
			local q0 = Vector3.new(math.cos(a0) * rr, y, math.sin(a0) * rr)
			local q1 = Vector3.new(math.cos(a1) * rr, y, math.sin(a1) * rr)
			local mid = (q0 + q1) / 2
			add({ Shape = Enum.PartType.Cylinder, Size = Vector3.new((q1 - q0).Magnitude + 0.05, 0.14, 0.14), Color = WHITE }, CFrame.lookAt(mid, mid + (q1 - q0)) * CFrame.Angles(0, math.rad(90), 0))
		end
	end
	m.Parent = fxFolder()
	local function place(cf) for _, x in ipairs(parts) do x.p.CFrame = cf * x.off end end
	return m, place
end
local flying = {} -- [id] = { model, start, vel, G, t0, maxT, shadow }
AC.flying = flying
H.r11dNet = function(id, char, start, vel, G, maxT, land, radius)
	if typeof(start) ~= "Vector3" or typeof(vel) ~= "Vector3" then return end
	local m, place = buildNet(2.6, false)
	keep(m)
	-- everyone sees where it will come down: a shadow ring that tightens as it falls
	local shadow = nil
	if typeof(land) == "Vector3" then
		shadow = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, radius * 2, radius * 2), CFrame = CFrame.new(land + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = NAVY, Transparency = 0.75 })
		keep(shadow)
	end
	local f = { model = m, place = place, start = start, vel = vel, G = G, t0 = now(), maxT = maxT, shadow = shadow }
	flying[id] = f
	sound("Whoosh", start, 0.6, 0.7)
	every(maxT + 0.2, function(t)
		if flying[id] ~= f then return false end
		local q = start + vel * t - Vector3.new(0, 0.5 * G * t * t, 0)
		local v = vel - Vector3.new(0, G * t, 0)
		place(CFrame.new(q) * CFrame.Angles(0, t * 4, 0) * CFrame.Angles(math.clamp(v.Y / 60, -0.4, 0.4), 0, 0))
		if shadow and shadow.Parent then shadow.Transparency = 0.75 - 0.35 * math.clamp(t / maxT, 0, 1) end
	end)
end
local function endFlying(id)
	local f = flying[id]
	flying[id] = nil
	if f then
		if f.model.Parent then f.model:Destroy() end
		if f.shadow and f.shadow.Parent then f.shadow:Destroy() end
	end
end
local draped = {} -- [model] = { net, conn }
local function undrape(m)
	local d = draped[m]
	draped[m] = nil
	if d then
		if d.conn then d.conn:Disconnect() end
		if d.net and d.net.Parent then
			local net = d.net
			for _, p in ipairs(net:GetDescendants()) do if p:IsA("BasePart") then tw(p, 0.25, { Transparency = 1 }) end end
			Debris:AddItem(net, 0.3)
		end
	end
end
H.r11dNetLand = function(id, pos, radius, caught, slipped, hold)
	endFlying(id)
	if typeof(pos) ~= "Vector3" then return end
	sound("TrapSnap", pos, 1.0, 1.1)
	ring(pos + Vector3.new(0, 0.15, 0), BLUE, 1, radius or 5, 0.35, nil, 0.25)
	burst(pos + Vector3.new(0, 0.5, 0), { tex = TEX.smoke or TEX.glow, c1 = WHITE, c2 = SKY, n = 8, speed = 10, life = 0.5, s0 = 1.2, s1 = 0.4, light = 0.05 })
	for _, m in ipairs(type(caught) == "table" and caught or {}) do
		local r = rootOf(m)
		if r then
			undrape(m)
			local net, place = buildNet(2.3, true)
			local hum = m:FindFirstChildOfClass("Humanoid")
			local hh = (hum and hum.HipHeight or 2) + r.Size.Y / 2
			local d = { net = net }
			draped[m] = d
			keep(net)
			d.conn = RunService.Heartbeat:Connect(function()
				if not (r.Parent and net.Parent) then undrape(m) return end
				local lk = unitFlat(r.CFrame.LookVector) local q = r.Position - Vector3.new(0, hh, 0) place(CFrame.lookAt(q, q + lk))
			end)
			keep(d.conn)
			glow(m, "Net", SKY, NAVY, hold or 1.2)
			sound("Squeak", r, 0.6, 0.8)
			if isMe(m) then shake(0.8, 0.15) end
			task.delay((hold or 1.2) + 0.6, function() if draped[m] == d then undrape(m) end end)
		end
	end
	for _, m in ipairs(type(slipped) == "table" and slipped or {}) do
		local r = rootOf(m)
		if r then burst(r.Position, { tex = TEX.star or TEX.glow, c1 = WHITE, c2 = GOLD, n = 8, speed = 14, life = 0.35, s0 = 0.6 }) end
	end
end
H.r11dNetFree = function(m, why)
	local d = draped[m]
	if d and d.net and d.net.Parent then
		local r = rootOf(m)
		if r then burst(r.Position, { tex = TEX.glow, c1 = WHITE, c2 = SKY, n = 8, speed = 16, life = 0.3, s0 = 0.5 }) sound("Whip", r, 0.5, 1.3) end
	end
	undrape(m)
	unglow(m, "Net")
end
H.r11dNetSink = function(id, pos)
	endFlying(id)
	if typeof(pos) ~= "Vector3" then return end
	sound("Splat", pos, 0.9, 0.9)
	burst(pos, { tex = TEX.smoke or TEX.glow, c1 = WHITE, c2 = SKY, n = 12, speed = 14, life = 0.6, s0 = 1.0, s1 = 0.3, light = 0.05, accel = Vector3.new(0, -25, 0), spread = 35 })
	ring(pos + Vector3.new(0, 0.2, 0), WHITE, 1, 5, 0.6, nil, 0.2, nil, 0.4)
end

-- COPYCAT MASK: a pearl eye mask with sky glass lenses, gold trim and two little cat ears, on the wearer's face for everyone to see
local masksOn = {}
local function maskOff(char)
	local parts = masksOn[char]
	masksOn[char] = nil
	if parts then for _, p in ipairs(parts) do if p.Parent then p:Destroy() end end end
	unglow(char, "Mask")
end
H.r11dMask = function(char, T, range)
	local head = char and char:FindFirstChild("Head")
	if not head then return end
	maskOff(char)
	local parts = {}
	local function add(props, off)
		local p = P(props) p.Anchored = false p.Massless = true
		p.CFrame = head.CFrame * off
		local w = Instance.new("WeldConstraint") w.Part0 = head w.Part1 = p w.Parent = p
		p.Name = "R11DMask" p.Parent = char
		table.insert(parts, p) keep(p)
	end
	add({ Size = Vector3.new(1.3, 0.45, 0.25), Color = PEARL, Sphere = true, Reflectance = 0.12 }, CFrame.new(0, 0.12, -0.55))
	add({ Size = Vector3.new(0.38, 0.26, 0.12), Color = SKY, Material = Enum.Material.Glass, Transparency = 0.25, Sphere = true }, CFrame.new(-0.3, 0.13, -0.66))
	add({ Size = Vector3.new(0.38, 0.26, 0.12), Color = SKY, Material = Enum.Material.Glass, Transparency = 0.25, Sphere = true }, CFrame.new(0.3, 0.13, -0.66))
	add({ Size = Vector3.new(1.36, 0.08, 0.27), Color = GOLD, Reflectance = 0.2 }, CFrame.new(0, 0.36, -0.55))
	add({ Size = Vector3.new(0.32, 0.42, 0.2), Color = PEARL, Sphere = true }, CFrame.new(-0.42, 0.82, -0.05) * CFrame.Angles(0, 0, math.rad(18)))
	add({ Size = Vector3.new(0.32, 0.42, 0.2), Color = PEARL, Sphere = true }, CFrame.new(0.42, 0.82, -0.05) * CFrame.Angles(0, 0, math.rad(-18)))
	add({ Size = Vector3.new(0.18, 0.24, 0.22), Color = GOLD, Sphere = true }, CFrame.new(-0.42, 0.8, -0.07) * CFrame.Angles(0, 0, math.rad(18)))
	add({ Size = Vector3.new(0.18, 0.24, 0.22), Color = GOLD, Sphere = true }, CFrame.new(0.42, 0.8, -0.07) * CFrame.Angles(0, 0, math.rad(-18)))
	masksOn[char] = parts
	glow(char, "Mask", GOLD, WHITE, T or 8, 4)
	sound("PowerUp", head, 0.8, 1.3)
	burst(head.Position, { tex = TEX.star or TEX.glow, c1 = WHITE, c2 = GOLD, n = 10, speed = 12, life = 0.5, s0 = 0.6 })
	-- the wearer sees how far the mask reaches: a gold dashed ring around them for a moment
	if isMe(char) and range then
		local r = rootOf(char)
		if r then
			local cn
			local t0 = now()
			cn = RunService.Heartbeat:Connect(function()
				if now() - t0 > 1.2 or not r.Parent then hidePrev(1) cn:Disconnect() return end
				prev.shownAt = now()
				hidePrev(circle(1, feetOf(r), range, GOLD, 40, 0.35 + 0.5 * (now() - t0) / 1.2))
			end)
			keep(cn)
		end
	end
	task.delay((T or 8) + 0.3, function() if masksOn[char] == parts then maskOff(char) end end)
end
H.r11dMaskEnd = function(char, why) maskOff(char) end
H.r11dCopied = function(char, rival, name)
	local a, b = rootOf(rival), rootOf(char)
	maskOff(char)
	if not (a and b) then return end
	sound("Swap", b, 0.9, 1.25)
	sound("PowerUp", b, 0.7, 1.6)
	-- a gold streak from the rival to the copycat
	local from, to = a.Position + Vector3.new(0, 1, 0), b.Position + Vector3.new(0, 1, 0)
	local orb = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(from), Color = GOLD, Material = Enum.Material.Neon, Transparency = 0.1 })
	keep(orb)
	every(0.45, function(t)
		if not orb.Parent then return false end
		local k = math.clamp(t / 0.4, 0, 1)
		local q = from:Lerp(b.Position + Vector3.new(0, 1, 0), k) + Vector3.new(0, math.sin(k * math.pi) * 4, 0)
		orb.CFrame = CFrame.new(q)
		if k >= 1 then orb:Destroy() return false end
	end)
	task.delay(0.42, function()
		if b.Parent then
			burst(b.Position + Vector3.new(0, 1, 0), { tex = TEX.star or TEX.glow, c1 = WHITE, c2 = GOLD, n = 16, speed = 22, life = 0.5, s0 = 0.8 })
			ring(b.Position - Vector3.new(0, 2.8, 0), GOLD, 1, 6, 0.35, nil, 0.25)
			glow(char, "Copied", GOLD, WHITE, 0.6)
		end
	end)
	burst(from, { tex = TEX.glow, c1 = WHITE, c2 = GOLD, n = 8, speed = 12, life = 0.35, s0 = 0.6 })
end

-- DECOY DUCK: it pops up with a bounce + a squeak; it bobs while it stands; POP (confetti + feathers of white) when it ends
local ducksOn = {}
H.r11dDuck = function(m, spot, T)
	if not (m and typeof(spot) == "Vector3") then return end
	local N11 = AC.n11fx()
	if N11 then N11.duck(m, spot, T) else
	sound("Squeak", spot, 1.3, 0.5)
	sound("Boing", spot, 0.8, 0.9)
	ring(spot + Vector3.new(0, 0.15, 0), GOLD, 1, 5, 0.3, nil, 0.25)
	burst(spot + Vector3.new(0, 2, 0), { tex = TEX.glow, c1 = WHITE, c2 = GOLD, n = 12, speed = 18, life = 0.4, s0 = 0.8 })
	end
	ducksOn[m] = true
	local q = 0
	every(T or 5, function(t)
		if not m.Parent then return false end
		local beat = math.floor(t / 1.25)
		if beat ~= q then q = beat sound("Squeak", m.PrimaryPart, N11 and 0.35 or 0.5, 0.6) end
	end)
end
H.r11dDuckPop = function(m, at, why)
	ducksOn[m] = nil
	local N11 = AC.n11fx()
	if N11 then return N11.duckPop(m, at, why) end
	if typeof(at) ~= "Vector3" then return end
	if why == "bonk" or why == "bee" then
		sound("BubblePop", at, 1.4, 0.7)
		sound("Squeak", at, 1.2, 0.45)
		sound("Boing", at, 1.0, 1.1)
		burst(at, { tex = TEX.glow, seq = CONFETTI, n = 24, speed = 30, life = 0.6, s0 = 0.8, s1 = 0.4, light = 0.2, accel = Vector3.new(0, -18, 0) })
	else
		sound("BubblePop", at, 0.9, 1.0)
	end
	burst(at, { tex = TEX.smoke or TEX.glow, c1 = WHITE, c2 = GOLD, n = 10, speed = 14, life = 0.5, s0 = 2.0, s1 = 0.8, light = 0.05 })
end
H.r11dBeeTurn = function(bee, m)
	local p = m and m.PrimaryPart
	if p then ring(p.Position + Vector3.new(0, 3, 0), GOLD, 1, 3, 0.3, nil, 0.2) end
end
H.r11dClear = function()
	for id in pairs(flying) do endFlying(id) end
	for m in pairs(draped) do undrape(m) end
	for ch in pairs(masksOn) do maskOff(ch) end
	table.clear(ducksOn)
	do local N11 = AC.n11fx() if N11 then pcall(N11.duckClear) end end
	clearLive()
	hidePrev(1)
end

fxEv.OnClientEvent:Connect(function(kind, ...)
	local f = H[kind]
	if f then
		AC.stats.fx[kind] = (AC.stats.fx[kind] or 0) + 1
		local ok, err = pcall(f, ...)
		if not ok then warn("[R11DClient] " .. tostring(kind) .. ": " .. tostring(err)) end
	end
end)
-- the duck's bonk: the Nov 9 hit effect already plays (flash, burst, Pow); add a squeaky boing on top
if n9Ev then
	n9Ev.OnClientEvent:Connect(function(kind, id, model, pos)
		if kind ~= "n9hit" or type(id) ~= "string" or not COL[id] then return end
		AC.stats.hits += 1
		local r = rootOf(model)
		local p = r and r.Position or pos
		if typeof(p) == "Vector3" then sound("Boing", p, 1.3, 0.75) sound("Squeak", p, 1.0, 0.5) end
	end)
end
return nil
