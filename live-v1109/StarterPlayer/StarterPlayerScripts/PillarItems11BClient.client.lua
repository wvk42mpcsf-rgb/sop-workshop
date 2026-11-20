-- PillarItems11BClient (assistant, Nov 11 2026, SOP Test). The client side of ITEM REHAUL NOV 11 GROUP B: MOVEMENT + RECOVERY
-- (ReplicatedStorage.ItemSystem.ExtraDefs_Nov11B; server SSS.PillarItems11BServer). Fires the 10 items through LabItemsClient's Lab.ext
-- hooks (click / tap / ITEM button / console button: one press = one use), moves MY OWN body when the server says so (a dash, a slide,
-- a twirl, a slow fall, a rope, a flap: the server validates, this client moves, like N9.fly), and draws every effect for everyone (R11BFX).
-- Flappy Wings: while they are on, the JUMP button in the air (space / the phone's jump button / the controller's A) is a flap.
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
if not (Lab and Lab.api and Lab.api.send and Lab.ext) then warn("[R11BClient] LabItemsClient is not running") return nil end
local api = Lab.api
local fxEv = RS:WaitForChild("R11BFX", 60)
if not fxEv then warn("[R11BClient] no R11BFX") return nil end
local n9Ev = RS:FindFirstChild("Nov9ItemsFX") or RS:WaitForChild("Nov9ItemsFX", 30)

local BC = { stats = { sent = 0, fx = {}, hits = 0, flaps = 0, moves = {} } }
_G.SOPItems11BClient = BC
local C = Color3.fromRGB
local WHITE, GOLD, NAVY, PEARL = Color3.new(1, 1, 1), C(245, 183, 59), C(30, 42, 74), C(243, 246, 251)
local PINK, BLUE, PURPLE, CYAN, SKY, YEL = C(255, 77, 109), C(61, 139, 255), C(162, 89, 255), C(54, 214, 231), C(150, 220, 255), C(255, 214, 64)
local COL = { R11B_BellySlide = CYAN, R11B_TwirlTop = PURPLE, R11B_GiantMode = GOLD }
-- the item's own sound on top of the Pow: { sound, volume x, pitch } (every name is in ItemDefs.Sounds; no uploads)
local SIG = { R11B_BellySlide = { "Splat", 1.2, 1.1 }, R11B_TwirlTop = { "Boing", 1.3, 1.25 }, R11B_GiantMode = { "Boom", 0.9, 0.7 } }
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
local function fxFolder()
	local ok, f = pcall(FX.folder)
	if ok and f then return f end
	local g = Workspace:FindFirstChild("R11BFX_Parts")
	if not g then g = Instance.new("Folder") g.Name = "R11BFX_Parts" g.Parent = Workspace end
	return g
end
local function P(props)
	local p = Instance.new("Part")
	p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	local ball = props.Shape == Enum.PartType.Ball
	for k, v in pairs(props) do if k ~= "Parent" and not (ball and k == "Shape") then p[k] = v end end
	if ball then
		local sm = Instance.new("SpecialMesh")
		sm.MeshType = Enum.MeshType.Sphere
		sm.Parent = p
	end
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
local CONFETTI = ColorSequence.new({ ColorSequenceKeypoint.new(0, GOLD), ColorSequenceKeypoint.new(0.25, PINK), ColorSequenceKeypoint.new(0.5, BLUE),
	ColorSequenceKeypoint.new(0.75, PURPLE), ColorSequenceKeypoint.new(1, WHITE) })
-- a highlight on a fighter for a while (Metal Box silver, Super Star gold); one per fighter per kind
local glows = setmetatable({}, { __mode = "k" })
local function glow(model, kind, fill, outline, dur, pulse)
	if not model then return end
	glows[model] = glows[model] or {}
	local old = glows[model][kind]
	if old and old.Parent then old:Destroy() end
	local h = Instance.new("Highlight")
	h.Name = "R11B" .. kind
	h.FillColor = fill h.OutlineColor = outline
	h.FillTransparency = 0.35 h.OutlineTransparency = 0
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Adornee = model
	h.Parent = model
	glows[model][kind] = h
	if pulse then
		task.spawn(function()
			local t0 = now()
			while h.Parent and now() - t0 < dur do
				h.FillTransparency = 0.25 + 0.25 * math.sin((now() - t0) * 9)
				task.wait(0.05)
			end
		end)
	end
	task.delay(dur, function() if h.Parent then tw(h, 0.25, { FillTransparency = 1, OutlineTransparency = 1 }) Debris:AddItem(h, 0.3) end end)
	return h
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
	for _, n in ipairs({ "Bots", "LabFX", "MovementItems", "Nov9Items", "B1Items", "R11BItems" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	prm.FilterDescendantsInstances = ex
	return prm
end

-- ===================== aim previews (only the holder sees them) =====================
local prev = { parts = {}, shownAt = 0 }
local function prevPart(i, props)
	local p = prev.parts[i]
	if not (p and p.Parent) then
		p = P({ Name = "R11BPrev", Transparency = 1, Size = Vector3.new(1, 1, 1), Material = Enum.Material.Neon })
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
local function pillarUnder(pos)
	local best, by = nil, -math.huge
	for _, p in ipairs(pillars()) do
		if flat(pos - p.center).Magnitude <= p.r + 2 and pos.Y >= p.center.Y - 3 and p.center.Y > by then best, by = p, p.center.Y end
	end
	return best
end

local UIS = game:GetService("UserInputService")
local function myHum() local ch = player.Character return ch and ch:FindFirstChildOfClass("Humanoid") end
local function moveDir(hum) local ok, v = pcall(function() return hum.MoveDirection end) return (ok and typeof(v) == "Vector3") and v or Vector3.zero end
local function air(hum) local ok, m = pcall(function() return hum.FloorMaterial end) return ok and m == Enum.Material.Air end
local function knockedR(root) return root and root:FindFirstChild("SOPItemKnock") ~= nil end
local function torsoOf(m) return m and (m:FindFirstChild("UpperTorso") or m:FindFirstChild("Torso") or rootOf(m)) end
local function weldTo(part, base, c0)
	local w = Instance.new("Weld")
	w.Part0 = base w.Part1 = part w.C0 = c0 w.C1 = CFrame.new()
	w.Parent = part
	return w
end
-- a little part-built prop welded onto a fighter (wings, belt, canopy, top): Massless, no collisions, removed with its kind
local props = setmetatable({}, { __mode = "k" }) -- [char][kind] = { parts = {}, ... }
BC.props = props -- (read by the test harness)
local function propOf(char, kind) return props[char] and props[char][kind] end
local function dropProp(char, kind, fade)
	local pr = propOf(char, kind)
	if not pr then return end
	props[char][kind] = nil
	if pr.cn then pr.cn:Disconnect() end
	if pr.undo then pcall(pr.undo) end
	for _, p in ipairs(pr.parts) do
		if p.Parent then
			if fade and p:IsA("BasePart") then tw(p, 0.25, { Transparency = 1 }) Debris:AddItem(p, 0.3) else p:Destroy() end
		end
	end
end
local function newProp(char, kind)
	dropProp(char, kind)
	props[char] = props[char] or {}
	local pr = { parts = {} }
	props[char][kind] = pr
	return pr
end
local function propPart(pr, base, c0, spec)
	local p = Instance.new("Part")
	p.Anchored = false p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Massless = true p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = spec.mat or Enum.Material.SmoothPlastic
	p.Color = spec.color or WHITE
	p.Transparency = spec.tr or 0
	if spec.ball then
		p.Shape = Enum.PartType.Ball
		if not (math.abs(spec.size.X - spec.size.Y) < 0.01 and math.abs(spec.size.X - spec.size.Z) < 0.01) then
			p.Shape = Enum.PartType.Block
			local sm = Instance.new("SpecialMesh") sm.MeshType = Enum.MeshType.Sphere sm.Parent = p
		end
	elseif spec.cyl then p.Shape = Enum.PartType.Cylinder end
	p.Size = spec.size
	p.Name = "R11BProp"
	p.CFrame = base.CFrame * c0
	p.Parent = fxFolder()
	local w = weldTo(p, base, c0)
	table.insert(pr.parts, p)
	return p, w
end

-- ===================== my own movers (the owner's client moves its own body) =====================
local LOC = {} -- [id] = { kind, stop(quiet) }
local function stopLoc(id, quiet) local l = LOC[id] if l then LOC[id] = nil pcall(l.stop, quiet) end end
local function stopKind(kind) for id, l in pairs(LOC) do if l.kind == kind then stopLoc(id, true) end end end
BC.LOC = LOC
local function mover(root, name, vel, maxF)
	local old = root:FindFirstChild(name) if old then old:Destroy() end
	local bv = Instance.new("BodyVelocity")
	bv.Name = name
	bv.MaxForce = maxF
	bv.P = 1e4
	bv.Velocity = vel
	bv.Parent = root
	return bv
end
-- a timed mover: runs T seconds, ends on a knock (the knock owns the flight), death, or the server's stop
local function timedMove(id, kind, name, vel, maxF, T, onEnd)
	local root, hum = myRoot(), myHum()
	if not (root and hum) then return end
	stopKind(kind)
	BC.stats.moves[kind] = (BC.stats.moves[kind] or 0) + 1
	local bv = mover(root, name, vel, maxF)
	local t0 = now()
	local cn
	local l = { kind = kind }
	function l.stop(quiet)
		if cn then cn:Disconnect() cn = nil end
		if bv.Parent then bv:Destroy() end
		if LOC[id] == l then LOC[id] = nil end
		if onEnd and root.Parent and not knockedR(root) then pcall(onEnd, root, quiet) end
	end
	LOC[id] = l
	cn = RunService.Heartbeat:Connect(function()
		if not root.Parent or not bv.Parent or knockedR(root) or hum.Health <= 0 then l.stop(true) return end
		if now() - t0 >= T then l.stop(false) end
	end)
	return l
end
local function damp(k) return function(root) local v = root.AssemblyLinearVelocity root.AssemblyLinearVelocity = Vector3.new(v.X * k, v.Y, v.Z * k) end end

local H = {}
H.r11refuse = function(text)
	BC.lastRefuse = text
	local DT = nil
	pcall(function() DT = require(RS:FindFirstChild("SOPDenyToast")) end)
	if DT and DT.show then pcall(DT.show, tostring(text or "Not now!"), "r11b", nil) return end
	sound("Squeak", nil, 0.5, 0.8)
end
H.r11stop = function(id, kind, why) stopLoc(id, why ~= "time") end

-- 1. ROCKET SNEAKERS
H.r11dash = function(id, dir, speed, T, hop)
	local root, hum = myRoot(), myHum()
	if not (root and hum) or typeof(dir) ~= "Vector3" then return end
	if not air(hum) then pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end) end
	local v = root.AssemblyLinearVelocity
	root.AssemblyLinearVelocity = Vector3.new(v.X, math.max(v.Y, hop or 16), v.Z)
	timedMove(id, "dash", "R11Dash", flat(dir).Unit * speed, Vector3.new(1e5, 0, 1e5), T, damp(0.35))
end
H.r11dashFx = function(char, dir, T, id)
	local r = rootOf(char)
	if not r then return end
	sound("Rocket", r, 0.7, 1.35)
	sound("Whoosh", r, 0.8, 1.1)
	local back = -unitFlat(dir)
	burst(r.Position - Vector3.new(0, 2.6, 0), { tex = TEX.glow, c1 = GOLD, c2 = PINK, n = 16, speed = 22, life = 0.35, s0 = 0.8, dir = Enum.NormalId.Top, spread = 60 })
	ring(r.Position - Vector3.new(0, 2.8, 0), WHITE, 0.6, 3.2, 0.25, nil, 0.25)
	if low() then return end
	-- a short pink/gold streak behind the feet while the dash runs
	local a0 = Instance.new("Attachment") a0.Position = Vector3.new(0, -2.4, 0.4) a0.Parent = r
	local a1 = Instance.new("Attachment") a1.Position = Vector3.new(0, -1.6, 0.4) a1.Parent = r
	local trl = Instance.new("Trail") trl.Attachment0, trl.Attachment1 = a0, a1
	trl.Color = ColorSequence.new(GOLD, PINK) trl.Transparency = NS(0.15, 1) trl.Lifetime = 0.25 trl.LightEmission = 0.8 trl.FaceCamera = true
	trl.Parent = r
	task.delay(T + 0.1, function() trl.Enabled = false end)
	Debris:AddItem(trl, T + 0.5) Debris:AddItem(a0, T + 0.5) Debris:AddItem(a1, T + 0.5)
end

-- 2. FLAPPY WINGS
local function wingProp(char)
	local t = torsoOf(char)
	if not t then return end
	local pr = newProp(char, "wings")
	pr.welds = {}
	for _, s in ipairs({ -1, 1 }) do
		local base = CFrame.new(s * 0.55, 0.35, 0.62) * CFrame.Angles(0, 0, math.rad(s * -18))
		local root0, w = propPart(pr, t, base, { size = Vector3.new(0.5, 0.5, 0.5), ball = true, color = GOLD })
		table.insert(pr.welds, { w = w, base = base, s = s })
		-- three feather layers, white -> pearl, gold tips (welded to the shoulder ball so the whole wing flaps)
		for k, L in ipairs({ { 2.3, 0.95, 0.0 }, { 1.85, 0.75, -0.35 }, { 1.35, 0.6, -0.65 } }) do
			local f = propPart(pr, root0, CFrame.new(s * L[1] * 0.5, L[3] + 0.1, 0.05 * k) * CFrame.Angles(0, 0, math.rad(s * (8 + k * 10))),
				{ size = Vector3.new(L[1], L[2], 0.22), ball = true, color = k == 1 and WHITE or PEARL })
			propPart(pr, f, CFrame.new(s * L[1] * 0.42, 0, 0), { size = Vector3.new(0.36, 0.36, 0.24), ball = true, color = GOLD })
		end
	end
	return pr
end
local function flapAnim(char)
	local pr = propOf(char, "wings")
	if not (pr and pr.welds) then return end
	for _, x in ipairs(pr.welds) do
		local down = x.base * CFrame.Angles(0, math.rad(x.s * -12), math.rad(x.s * 38))
		local t1 = TweenService:Create(x.w, TweenInfo.new(0.09, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { C0 = down })
		t1:Play()
		task.delay(0.1, function() if x.w.Parent then TweenService:Create(x.w, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { C0 = x.base }):Play() end end)
	end
end
H.r11wings = function(char, T, flaps, id)
	local pr = wingProp(char)
	if not pr then return end
	local r = rootOf(char)
	sound("PowerUp", r, 0.8, 1.3)
	if r then burst(r.Position + Vector3.new(0, 0.5, 0), { tex = TEX.star or TEX.glow, c1 = WHITE, c2 = GOLD, n = 14, speed = 16, life = 0.5, s0 = 0.6 }) end
	-- a soft idle flutter so it reads as "wings on" from across the arena
	local t0 = now()
	pr.cn = RunService.Heartbeat:Connect(function()
		if not char.Parent then dropProp(char, "wings") return end
		local k = math.sin((now() - t0) * 5) * 6
		for _, x in ipairs(pr.welds) do if not x.busy then x.w.C0 = x.base * CFrame.Angles(0, 0, math.rad(x.s * k)) end end
	end)
end
local localFlapAt = 0
H.r11flap = function(char, left)
	if isMe(char) and now() - localFlapAt < 0.6 then return end -- (I already flapped on my own screen)
	flapAnim(char)
	local r = rootOf(char)
	if r then
		sound("Flap", r, 1.2, 1.1)
		burst(r.Position - Vector3.new(0, 1.5, 0), { tex = TEX.smoke or TEX.glow, c1 = WHITE, c2 = PEARL, n = 8, speed = 12, life = 0.45, s0 = 1.2, s1 = 2, light = 0.05, spread = 60, dir = Enum.NormalId.Bottom })
	end
	if left == 0 then task.delay(0.35, function() dropProp(char, "wings", true) end) end
end
H.r11wingsOn = function(id, T, flaps, vy)
	local root, hum = myRoot(), myHum()
	if not (root and hum) then return end
	stopKind("wings")
	local st = { kind = "wings", left = flaps, last = 0 }
	local cn
	function st.stop() if cn then cn:Disconnect() cn = nil end if LOC[id] == st then LOC[id] = nil end end
	LOC[id] = st
	cn = UIS.JumpRequest:Connect(function()
		local r, h = myRoot(), myHum()
		if not (r and h) or h.Health <= 0 or r ~= root then st.stop() return end
		if not air(h) or st.left <= 0 or now() - st.last < 0.3 or knockedR(r) then return end
		st.left -= 1
		st.last = now()
		localFlapAt = now()
		BC.stats.flaps += 1
		local v = r.AssemblyLinearVelocity
		r.AssemblyLinearVelocity = Vector3.new(v.X, math.max(v.Y, vy), v.Z)
		pcall(function() h:ChangeState(Enum.HumanoidStateType.Freefall) end)
		flapAnim(player.Character)
		sound("Flap", r, 1.3, 1.1)
		burst(r.Position - Vector3.new(0, 1.5, 0), { tex = TEX.smoke or TEX.glow, c1 = WHITE, c2 = PEARL, n = 8, speed = 12, life = 0.45, s0 = 1.2, s1 = 2, light = 0.05, spread = 60, dir = Enum.NormalId.Bottom })
		fxEv:FireServer("flap", id)
		if st.left <= 0 then st.stop() end
	end)
	task.delay(T, function() st.stop() end)
end

-- 3. BUNGEE BELT
H.r11bungee = function(char, T, id)
	local root = rootOf(char)
	if not root then return end
	local pr = newProp(char, "bungee")
	for k = 0, 9 do
		local a = k / 10 * math.pi * 2
		propPart(pr, root, CFrame.new(math.cos(a) * 1.15, -0.85, math.sin(a) * 0.72), { size = Vector3.new(0.42, 0.42, 0.42), ball = true, color = k % 2 == 0 and GOLD or WHITE })
	end
	propPart(pr, root, CFrame.new(0, -0.85, -0.78), { size = Vector3.new(0.7, 0.55, 0.3), ball = true, color = NAVY })
	propPart(pr, root, CFrame.new(0, -0.85, -0.92), { size = Vector3.new(0.3, 0.3, 0.12), ball = true, color = GOLD, mat = Enum.Material.Neon })
	-- the coiled cord at the back
	for k = 1, 4 do propPart(pr, root, CFrame.new(0, -0.85 - k * 0.22, 0.8) * CFrame.Angles(0, 0, math.rad(90)), { size = Vector3.new(0.12, 0.5, 0.5), cyl = true, color = k % 2 == 0 and PINK or GOLD }) end
	sound("Chain", root, 0.7, 1.4)
	ring(root.Position - Vector3.new(0, 0.85, 0), GOLD, 0.8, 3, 0.3, nil, 0.25)
end
H.r11bungeeSnap = function(char, to, id)
	local r = rootOf(char)
	if not (r and typeof(to) == "Vector3") then return end
	sound("Whip", r, 1.0, 1.1)
	sound("Boing", r, 1.0, 0.85)
	local from = r.Position
	local len = (to - from).Magnitude
	if len > 1 and len < 200 then
		local cord = P({ Size = Vector3.new(0.3, 0.3, len), CFrame = CFrame.lookAt((from + to) / 2, to), Color = GOLD, Material = Enum.Material.Neon, Transparency = 0.1 })
		tw(cord, 0.6, { Transparency = 1, Size = Vector3.new(0.08, 0.08, len) })
		Debris:AddItem(cord, 0.65)
	end
	ring(to + Vector3.new(0, 0.2, 0), GOLD, 4, 0.6, 0.35, nil, 0.3)
	burst(to + Vector3.new(0, 1, 0), { tex = TEX.star or TEX.glow, c1 = GOLD, c2 = WHITE, n = 16, speed = 22, life = 0.45, s0 = 0.8 })
	if isMe(char) then shake(1.2, 0.2) end
	task.delay(0.3, function() dropProp(char, "bungee", true) end)
end

-- 4. UMBRELLA
H.r11umbrella = function(char, T, id)
	local head = char:FindFirstChild("Head") or rootOf(char)
	if not head then return end
	local pr = newProp(char, "umbrella")
	local top = CFrame.new(0, 3.1, 0)
	propPart(pr, head, top, { size = Vector3.new(6.4, 2.4, 6.4), ball = true, color = PINK })
	propPart(pr, head, top * CFrame.new(0, 0.18, 0), { size = Vector3.new(4.2, 2.3, 4.2), ball = true, color = WHITE })
	propPart(pr, head, top * CFrame.new(0, 0.3, 0), { size = Vector3.new(1.8, 2.15, 1.8), ball = true, color = PINK })
	for k = 0, 7 do -- the scalloped rim
		local a = k / 8 * math.pi * 2
		propPart(pr, head, top * CFrame.new(math.cos(a) * 3.05, -0.35, math.sin(a) * 3.05), { size = Vector3.new(0.5, 0.5, 0.5), ball = true, color = k % 2 == 0 and GOLD or WHITE })
	end
	propPart(pr, head, top * CFrame.new(0, 1.35, 0), { size = Vector3.new(0.5, 0.5, 0.5), ball = true, color = GOLD })
	propPart(pr, head, CFrame.new(0.6, 1.4, 0) * CFrame.Angles(0, 0, math.rad(90)), { size = Vector3.new(3.4, 0.2, 0.2), cyl = true, color = NAVY })
	sound("Whoosh", head, 0.9, 0.8)
	sound("BubblePop", head, 0.8, 0.7)
	burst(head.Position + Vector3.new(0, 3, 0), { tex = TEX.glow, c1 = WHITE, c2 = PINK, n = 12, speed = 14, life = 0.4, s0 = 0.7 })
end
H.r11umbrellaOn = function(id, T, fall)
	local root, hum = myRoot(), myHum()
	if not (root and hum) then return end
	stopKind("umbrella")
	local st = { kind = "umbrella" }
	local cn
	local t0 = now()
	function st.stop() if cn then cn:Disconnect() cn = nil end if LOC[id] == st then LOC[id] = nil end end
	LOC[id] = st
	BC.stats.moves.umbrella = (BC.stats.moves.umbrella or 0) + 1
	cn = RunService.Heartbeat:Connect(function()
		if not root.Parent or hum.Health <= 0 or now() - t0 > T then st.stop() return end
		if knockedR(root) then st.stop() return end -- a hit closes it
		local v = root.AssemblyLinearVelocity
		if air(hum) and v.Y < -fall then root.AssemblyLinearVelocity = Vector3.new(v.X, -fall, v.Z) end
	end)
end

-- 5. POP PLATFORM
H.r11cloud = function(m, feet, life, size)
	if typeof(feet) ~= "Vector3" then return end
	sound("BubblePop", feet, 1.2, 0.75)
	sound("Boing", feet, 0.6, 1.4)
	ring(feet - Vector3.new(0, 0.4, 0), WHITE, 1, (size or 7) * 0.75, 0.3, nil, 0.4)
	burst(feet - Vector3.new(0, 0.5, 0), { tex = TEX.smoke or TEX.glow, c1 = WHITE, c2 = PEARL, n = 14, speed = 10, life = 0.6, s0 = 1.6, s1 = 2.4, light = 0.05 })
	-- the last second it blinks, so everyone can see it is about to go
	if typeof(m) == "Instance" then
		task.delay(math.max((life or 3) - 1, 0), function()
			for k = 1, 5 do
				if not m.Parent then return end
				for _, p in ipairs(m:GetChildren()) do if p:IsA("BasePart") and p.Name ~= "Floor" then p.LocalTransparencyModifier = (k % 2 == 1) and 0.6 or 0 end end
				task.wait(0.18)
			end
		end)
	end
end
H.r11cloudMine = function(feet, life, size)
	-- stand on it NOW (the server's cloud reaches this screen a moment later)
	local root = myRoot()
	if not root or typeof(feet) ~= "Vector3" then return end
	local p = Instance.new("Part")
	p.Name = "R11LocalCloud" p.Anchored = true p.CanCollide = true p.CanQuery = false p.CanTouch = false p.Transparency = 1
	p.Size = Vector3.new(size or 7, 1, size or 7) p.CFrame = CFrame.new(feet - Vector3.new(0, 0.5, 0))
	p.Parent = Workspace
	local v = root.AssemblyLinearVelocity
	if v.Y < 0 then root.AssemblyLinearVelocity = Vector3.new(v.X * 0.5, 0, v.Z * 0.5) end
	Debris:AddItem(p, life or 3)
	BC.lastLocalCloud = p
end
H.r11cloudPoof = function(m, feet)
	if typeof(feet) ~= "Vector3" then return end
	sound("BubblePop", feet, 1.0, 1.2)
	burst(feet - Vector3.new(0, 0.5, 0), { tex = TEX.smoke or TEX.glow, c1 = WHITE, c2 = SKY, n = 18, speed = 16, life = 0.5, s0 = 1.4, s1 = 2.4, light = 0.05 })
end

-- 6. BELLY SLIDE
H.r11slide = function(id, dir, speed, T)
	local root, hum = myRoot(), myHum()
	if not (root and hum) or typeof(dir) ~= "Vector3" then return end
	timedMove(id, "slide", "R11Slide", flat(dir).Unit * speed, Vector3.new(1e5, 0, 1e5), T, damp(0.2))
end
H.r11slideStop = function(id)
	local l = LOC[id]
	stopLoc(id, true)
	local root = myRoot()
	if l and root then local v = root.AssemblyLinearVelocity root.AssemblyLinearVelocity = Vector3.new(-v.X * 0.15, math.max(v.Y, 8), -v.Z * 0.15) end
end
H.r11slideFx = function(char, dir, T, id)
	local r = rootOf(char)
	if not r then return end
	sound("Whoosh", r, 1.0, 0.75)
	sound("Splat", r, 0.5, 1.4)
	if low() then return end
	local t0 = now()
	local cn
	cn = RunService.Heartbeat:Connect(function()
		if not r.Parent or now() - t0 > T then cn:Disconnect() return end
		burst(r.Position - Vector3.new(0, 2.5, 0), { tex = TEX.glow, c1 = WHITE, c2 = CYAN, n = 2, speed = 8, life = 0.35, s0 = 0.7, spread = 70 })
	end)
	ring(r.Position - Vector3.new(0, 2.8, 0), CYAN, 0.6, 3, 0.25, nil, 0.25)
end

-- 7. TWIRL TOP
H.r11twirl = function(id, T, rise)
	local root, hum = myRoot(), myHum()
	if not (root and hum) then return end
	pcall(function() hum:ChangeState(Enum.HumanoidStateType.Freefall) end)
	timedMove(id, "twirl", "R11Twirl", Vector3.new(0, rise, 0), Vector3.new(0, 1e5, 0), T, nil)
end
H.r11twirlFx = function(char, T, radius, id)
	local r = rootOf(char)
	if not r then return end
	local pr = newProp(char, "twirl")
	local disc, w = propPart(pr, r, CFrame.new(0, -1.2, 0) * CFrame.Angles(0, 0, math.rad(90)), { size = Vector3.new(0.45, 4.6, 4.6), cyl = true, color = PURPLE })
	local segs = {}
	for k = 0, 5 do
		local a = k / 6 * math.pi * 2
		local s = propPart(pr, r, CFrame.new(math.cos(a) * 2.3, -1.2, math.sin(a) * 2.3), { size = Vector3.new(0.6, 0.6, 0.6), ball = true, color = k % 2 == 0 and GOLD or WHITE })
		table.insert(segs, { a = a })
	end
	propPart(pr, r, CFrame.new(0, -0.9, 0), { size = Vector3.new(1.2, 0.5, 1.2), ball = true, color = GOLD })
	sound("Wind", r, 0.9, 1.4)
	sound("Whoosh", r, 1.0, 1.5)
	ring(r.Position - Vector3.new(0, 1.2, 0), PURPLE, 1, radius or 6.5, 0.35, nil, 0.35)
	local t0 = now()
	local welds = {}
	for i = 2, #pr.parts do local x = pr.parts[i]:FindFirstChildOfClass("Weld") if x then table.insert(welds, { w = x, c0 = x.C0 }) end end
	pr.cn = RunService.Heartbeat:Connect(function()
		local t = now() - t0
		if t > (T or 1.2) or not r.Parent then dropProp(char, "twirl", true) return end
		local spin = CFrame.Angles(0, t * 22, 0)
		for _, x in ipairs(welds) do x.w.C0 = spin * x.c0 end
		if not low() and math.random() < 0.5 then
			burst(r.Position - Vector3.new(0, 1.2, 0), { tex = TEX.glow, c1 = WHITE, c2 = PURPLE, n = 2, speed = 18, life = 0.3, s0 = 0.6, spread = 20, dir = Enum.NormalId.Front })
		end
	end)
end

-- 8. TETHER ROPE
H.r11tether = function(char, cap, off, T, id)
	local r = rootOf(char)
	if not (r and typeof(cap) == "Instance" and cap:IsA("BasePart") and typeof(off) == "Vector3") then return end
	local pr = newProp(char, "tether")
	local stake = Instance.new("Part")
	stake.Name = "R11Stake" stake.Anchored = false stake.CanCollide = false stake.CanQuery = false stake.CanTouch = false stake.Massless = true
	stake.Shape = Enum.PartType.Cylinder stake.Size = Vector3.new(1.4, 0.45, 0.45) stake.Color = GOLD stake.Material = Enum.Material.SmoothPlastic
	local scf = CFrame.new(off + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, 0, math.rad(90))
	stake.CFrame = cap.CFrame * scf
	stake.Parent = fxFolder()
	weldTo(stake, cap, scf)
	table.insert(pr.parts, stake)
	local knob = Instance.new("Part")
	knob.Name = "R11StakeKnob" knob.Anchored = false knob.CanCollide = false knob.CanQuery = false knob.CanTouch = false knob.Massless = true
	knob.Shape = Enum.PartType.Ball knob.Size = Vector3.new(0.6, 0.6, 0.6) knob.Color = NAVY knob.Material = Enum.Material.SmoothPlastic
	knob.CFrame = cap.CFrame * CFrame.new(off + Vector3.new(0, 1.35, 0)) knob.Parent = fxFolder()
	weldTo(knob, cap, CFrame.new(off + Vector3.new(0, 1.35, 0)))
	table.insert(pr.parts, knob)
	local a0 = Instance.new("Attachment") a0.Position = Vector3.new(0, 0.7, 0) a0.Parent = knob
	local a1 = Instance.new("Attachment") a1.Position = Vector3.new(0, -0.6, 0) a1.Parent = r
	local bm = Instance.new("Beam")
	bm.Attachment0, bm.Attachment1 = a0, a1
	bm.Color = ColorSequence.new(GOLD, C(255, 214, 120)) bm.Width0 = 0.28 bm.Width1 = 0.28 bm.FaceCamera = true bm.Segments = 12
	bm.CurveSize0 = -1.2 bm.CurveSize1 = 1.2 bm.LightEmission = 0.3 bm.Transparency = NumberSequence.new(0)
	bm.Parent = knob
	table.insert(pr.parts, a1)
	ring(cap.CFrame:PointToWorldSpace(off) + Vector3.new(0, 0.15, 0), GOLD, 0.6, 2.4, 0.3, nil, 0.25)
	sound("Chain", r, 0.8, 1.1)
	sound("Reel", r, 0.5, 1.4)
end
H.r11tetherOn = function(id, cap, off, len, winch, T)
	local root, hum = myRoot(), myHum()
	if not (root and hum and typeof(cap) == "Instance" and typeof(off) == "Vector3") then return end
	stopKind("tether")
	local st = { kind = "tether" }
	local cn
	local t0 = now()
	function st.stop() if cn then cn:Disconnect() cn = nil end if LOC[id] == st then LOC[id] = nil end end
	LOC[id] = st
	BC.stats.moves.tether = (BC.stats.moves.tether or 0) + 1
	local hipH = 3
	pcall(function() hipH = hum.RigType == Enum.HumanoidRigType.R6 and 3 or (hum.HipHeight + root.Size.Y / 2) end)
	cn = RunService.Heartbeat:Connect(function()
		if not root.Parent or not cap.Parent or hum.Health <= 0 or now() - t0 > T + 0.2 then st.stop() return end
		local anchor = cap.CFrame:PointToWorldSpace(off)
		local d = root.Position - anchor
		if d.Magnitude > len then
			local u = d.Unit
			root.CFrame = root.CFrame - u * (d.Magnitude - len)
			local v = root.AssemblyLinearVelocity
			local out = v:Dot(u)
			if out > 0 then root.AssemblyLinearVelocity = v - u * out * 1.4 end
		end
		if root.Position.Y < anchor.Y - 1.5 and not knockedR(root) then
			local to = (anchor + Vector3.new(0, hipH + 1, 0)) - root.Position
			if to.Magnitude > 0.5 then root.AssemblyLinearVelocity = to.Unit * winch + Vector3.new(0, 6, 0) end
		end
	end)
end

-- 9. GIANT MODE
H.r11giant = function(char, T, id, scale)
	local r = rootOf(char)
	if not r then return end
	glow(char, "giant", GOLD, C(255, 240, 200), T, false)
	sound("PowerUp", r, 1.0, 0.7)
	sound("Boom", r, 0.6, 0.6)
	ring(r.Position - Vector3.new(0, 2.8, 0), GOLD, 1, 9, 0.4, nil, 0.5)
	burst(r.Position, { tex = TEX.star or TEX.glow, c1 = GOLD, c2 = WHITE, n = 24, speed = 30, life = 0.5, s0 = 1 })
	if isMe(char) then shake(1.6, 0.35) end
	-- heavy footsteps while it lasts (a soft thump + dust ring every step)
	local pr = newProp(char, "giant")
	local t0, lastStep = now(), 0
	local hum = char:FindFirstChildOfClass("Humanoid")
	pr.cn = RunService.Heartbeat:Connect(function()
		if not r.Parent or now() - t0 > T then dropProp(char, "giant") return end
		if hum and moveDir(hum).Magnitude > 0.3 and now() - lastStep > 0.42 and not air(hum) then
			lastStep = now()
			sound("Drum", r, 0.55, 0.55)
			if not low() then ring(r.Position - Vector3.new(0, 4.2, 0), PEARL, 0.8, 4, 0.3, nil, 0.2) end
		end
	end)
end

-- 10. GHOST CAPE
H.r11ghost = function(char, T, id)
	local r = rootOf(char)
	if not r then return end
	local pr = newProp(char, "ghost")
	local touched = {}
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") or p:IsA("Decal") then touched[p] = p.LocalTransparencyModifier p.LocalTransparencyModifier = 0.62 end
	end
	pr.undo = function() for p, v in pairs(touched) do if p.Parent then p.LocalTransparencyModifier = v end end end
	glow(char, "ghost", C(232, 242, 255), SKY, T, true)
	sound("Whoosh", r, 1.0, 1.6)
	sound("Warp", r, 0.5, 1.5)
	burst(r.Position, { tex = TEX.smoke or TEX.glow, c1 = WHITE, c2 = SKY, n = 16, speed = 10, life = 0.6, s0 = 1.5, s1 = 2.5, light = 0.1 })
	task.delay(T, function() dropProp(char, "ghost") end)
end

-- the end of any effect: take its look off that fighter
H.r11end = function(kind, char, id, why)
	if typeof(char) ~= "Instance" then return end
	if kind == "wings" or kind == "umbrella" or kind == "bungee" or kind == "tether" then
		if kind == "umbrella" and why == "hit" then local r = rootOf(char) if r then sound("BubblePop", r, 1.0, 1.4) burst(r.Position + Vector3.new(0, 3, 0), { tex = TEX.glow, c1 = PINK, c2 = WHITE, n = 14, speed = 24, life = 0.35, s0 = 0.6 }) end end
		dropProp(char, kind, true)
	elseif kind == "ghost" or kind == "twirl" or kind == "giant" then
		dropProp(char, kind, false)
	end
	if isMe(char) then stopLoc(id, true) end
end
H.r11clear = function()
	for char, kinds in pairs(props) do for k in pairs(kinds) do dropProp(char, k) end end
	for id in pairs(LOC) do stopLoc(id, true) end
end

-- ===================== the items in hand: one press = one use =====================
local function send(c, extra)
	local origin, dir = aimRay()
	local root = myRoot()
	local hum = myHum()
	local a = { phase = "release", dir = dir, origin = origin, pos = root and root.Position or nil, move = hum and moveDir(hum) or nil }
	if extra then for k, v in pairs(extra) do a[k] = v end end
	BC.stats.sent += 1
	api.send(c.id, a)
end
local AIM = {}
AIM.r11b_dash = function(c, root)
	local hum = myHum()
	local _, d = aimRay()
	local look = (hum and moveDir(hum).Magnitude > 0.3) and unitFlat(moveDir(hum)) or unitFlat(d, unitFlat(root.CFrame.LookVector))
	local base = root.Position - Vector3.new(0, 2.85, 0)
	local i = 1
	for k = 1, 7 do
		local q = base + look * (k * c.def.lab.dist / 7)
		prevPart(i, { Shape = Enum.PartType.Ball, Size = Vector3.new(0.45, 0.45, 0.45), CFrame = CFrame.new(q + Vector3.new(0, 0.2, 0)), Color = PINK, Transparency = 0.3 })
		i += 1
	end
	hidePrev(i)
end
AIM.r11b_slide = function(c, root)
	local hum = myHum()
	local _, d = aimRay()
	local look = (hum and moveDir(hum).Magnitude > 0.3) and unitFlat(moveDir(hum)) or unitFlat(d, unitFlat(root.CFrame.LookVector))
	-- the same edge stop as the server
	local len = c.def.lab.dist
	local p = pillarUnder(root.Position)
	if p and hum and not air(hum) then
		local q = flat(root.Position) - flat(p.center)
		local R2 = math.max(p.r - 2, 0)
		local b = q:Dot(look)
		local disc = b * b - (q:Dot(q) - R2 * R2)
		len = disc < 0 and 0 or math.clamp(-b + math.sqrt(disc), 0, len)
	end
	local base = root.Position - Vector3.new(0, 2.85, 0)
	local i = 1
	local n = math.max(1, math.floor(len / 2.5))
	for k = 1, n do
		local q = base + look * (k * len / n)
		prevPart(i, { Shape = Enum.PartType.Ball, Size = Vector3.new(0.45, 0.45, 0.45), CFrame = CFrame.new(q + Vector3.new(0, 0.2, 0)), Color = len >= 3 and CYAN or PINK, Transparency = 0.3 })
		i += 1
	end
	hidePrev(i)
end
AIM.r11b_tether = function(c, root)
	local p = pillarUnder(root.Position)
	if p then circle(1, Vector3.new(root.Position.X, p.center.Y, root.Position.Z), c.def.lab.len, GOLD, 28, 0.55) hidePrev(29) end
end
AIM.r11b_twirl = function(c, root) circle(1, root.Position - Vector3.new(0, 2.85, 0), c.def.lab.radius, PURPLE, 20, 0.55) hidePrev(21) end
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
local function hnd(c) local ok, h = pcall(api.handleOf, c.tool) return ok and h or nil end
hook("r11b_dash", function(c) sound("Pickup", hnd(c), 0.5, 1.4) end)
hook("r11b_wings", function(c) sound("Flap", hnd(c), 0.8, 1.3) end)
hook("r11b_bungee", function(c) sound("Pickup", hnd(c), 0.7, 1.0) end)
hook("r11b_umbrella", function(c) end)
hook("r11b_cloud", function(c) end)
hook("r11b_slide", function(c) sound("Whoosh", hnd(c), 0.6, 0.9) end)
hook("r11b_twirl", function(c) end)
hook("r11b_tether", function(c) sound("Throw", hnd(c), 0.6, 1.1) end)
hook("r11b_giant", function(c) end)
hook("r11b_ghost", function(c) end)

fxEv.OnClientEvent:Connect(function(kind, ...)
	local f = H[kind]
	if f then
		BC.stats.fx[kind] = (BC.stats.fx[kind] or 0) + 1
		local ok, err = pcall(f, ...)
		if not ok then warn("[R11BClient] " .. tostring(kind) .. ": " .. tostring(err)) end
	end
end)
-- my respawn: whatever I had running is gone
player.CharacterAdded:Connect(function() for id in pairs(LOC) do stopLoc(id, true) end end)

-- every group-B bump: the Nov 9 hit effect (flash, burst, streak, Pow) already plays; add the item's colour + its own sound on top
if n9Ev then
	n9Ev.OnClientEvent:Connect(function(kind, id, model, pos, ownerId, dir, power)
		if kind ~= "n9hit" or type(id) ~= "string" or not COL[id] then return end
		BC.stats.hits += 1
		local ok, err = pcall(function()
			local r = rootOf(model)
			local p = r and r.Position or pos
			if typeof(p) ~= "Vector3" then return end
			local sig = SIG[id]
			if sig then sound(sig[1], p, sig[2], sig[3]) end
			burst(p, { tex = TEX.glow, c1 = WHITE, c2 = COL[id], n = 12, speed = 35, life = 0.35, s0 = 0.9 })
		end)
		if not ok then warn("[R11BClient] hit: " .. tostring(err)) end
	end)
end
return nil
