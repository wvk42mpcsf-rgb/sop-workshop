# v1275 source pack 47

Dated Nov 19, 2026 reference, exported Nov 20. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0485-part-1

Path: `StarterPlayer/StarterPlayerScripts/PillarItems11BClient.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `ea212b994828bc0728cf8047f4a341e321eb55e7941664d5ea7d170e5a2b7660`.

````lua
-- PillarItems11BClient (Tab, Nov 11 2026, SOP Test). The client side of ITEM REHAUL NOV 11 GROUP B: MOVEMENT + RECOVERY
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
````

## s0486-part-1

Path: `StarterPlayer/StarterPlayerScripts/PillarItems11CClient.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `77bec2bac0c9855cdc664e4eea2037306f70906d904eea7cb9dddff46f09e860`.

````lua
-- PillarItems11CClient (Tab, Nov 11 2026, SOP Test, item rehaul helper C). The client side of the 13 section-C items
-- (ReplicatedStorage.ItemSystem.ExtraDefs_Nov11C; server SSS.PillarItems11CServer): traps, defence, utility and the four big moments.
-- Fires each item through LabItemsClient's Lab.ext hooks (click / tap / ITEM button / console button: one press = one use), shows an aim
-- preview where it helps (Grab Bag: the rival the server will rob + how many items they hold, read from the server's own rule in
-- R11CShared; Honey Pot: where the pot lands; Rolling Log: the pillar; traps: the spot), draws every effect for everyone (R11CFX),
-- puts up the big warning banner before every moment, and moves the local player's own body for Big Gust / Snow Globe (the server
-- moves bots). Wind and ice hold while Chronos's freeze is on (Workspace attribute R11CFrozen, set by the server), never push anyone
-- closer than the edge margin, skip protected fighters and scale with Metal Box. Built from parts, built-in shapes, the place's own
-- particle textures and its own sounds (no uploads, no text on models). Respects Settings via LabFX: Low Detail -> fewer particles.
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
if not (Lab and Lab.api and Lab.api.send and Lab.ext) then warn("[R11CClient] LabItemsClient is not running") return nil end
local api = Lab.api
local fxEv = RS:WaitForChild("R11CFX", 60)
if not fxEv then warn("[R11CClient] no R11CFX") return nil end
local n9Ev = RS:FindFirstChild("Nov9ItemsFX") or RS:WaitForChild("Nov9ItemsFX", 30)

local BC = { stats = { sent = 0, fx = {}, hits = 0, gust = 0, ice = 0 } }
_G.SOPItems11CClient = BC
-- Nov 11 item VFX switch (RS.ItemFXNov11 = true): the new look for the five Nov 11 items lives in ItemSystem.ItemFXNov11;
-- false (or the module missing) = this script's own v1044 look, unchanged.
BC.n12fx = function() -- Nov 12 item VFX (RS.ItemFXNov12 = true): ItemSystem.ItemFXNov12; false = this script's own look, unchanged
	local v = RS:FindFirstChild("ItemFXNov12")
	if not (v and v:IsA("BoolValue") and v.Value == true) then return nil end
	local mod = IS:FindFirstChild("ItemFXNov12")
	if not mod then return nil end
	local ok, N = pcall(require, mod)
	if ok and type(N) == "table" and N.ready then return N end
	return nil
end
BC.n11fx = function()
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
local PINK, BLUE, PURPLE, CYAN, SKY, YEL = C(255, 77, 109), C(61, 139, 255), C(162, 89, 255), C(54, 214, 231), C(150, 220, 255), C(255, 214, 64)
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
	local g = Workspace:FindFirstChild("R11CFX")
	if not g then g = Instance.new("Folder") g.Name = "R11CFX" g.Parent = Workspace end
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
	h.Name = "R11C" .. kind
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
	for _, n in ipairs({ "Bots", "LabFX", "MovementItems", "Nov9Items", "B1Items", "R11CItems", "R11CFX" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	prm.FilterDescendantsInstances = ex
	return prm
end


local Sh = require(RS:WaitForChild("R11CShared"))
local function pivot(m)
	if not m then return nil end
	local ok, cf = pcall(function() return m:GetPivot() end)
	if ok and typeof(cf) == "CFrame" then return cf end
	local pp = m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart")
	return pp and pp.CFrame or nil
end
local GOLD2, HONEY, ICE = C(255, 205, 80), C(255, 190, 60), C(200, 236, 255)
local function frozen() return Workspace:GetAttribute("R11CFrozen") == true end
local function defOf(c) return c and c.def and c.def.lab or {} end
local function standOffset() local ch = player.Character local h = ch and ch:FindFirstChildOfClass("Humanoid") local r = myRoot() if h and r then local ok, v = pcall(function() return h.HipHeight + r.Size.Y / 2 end) if ok and type(v) == "number" and v > 0.8 and v < 20 then return v end end return 3 end
local function pills() return Sh.pillarsFrom(Workspace:FindFirstChild("Arena")) end
local function pillAt(pos) for _, p in ipairs(pills()) do if Sh.onTop(p, pos, 0.5) then return p end end return nil end
local function protectedMe() return Sh.isProtected(player.Character, player) end

-- ===================== aim previews (only the holder sees them) =====================
local prev = { parts = {}, shownAt = 0 }
local function prevPart(i, props)
	local p = prev.parts[i]
	if not (p and p.Parent) then
		p = P({ Name = "R11CPrev", Transparency = 1, Size = Vector3.new(1, 1, 1), Material = Enum.Material.Neon })
		prev.parts[i] = p
	end
	for k, v in pairs(props) do p[k] = v end
	return p
end
local function hidePrev(from)
	for i = from or 1, #prev.parts do local p = prev.parts[i] if p then p.Transparency = 1 end end
end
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
local grabHL = nil
local function grabMark(model)
	if model then
		if not (grabHL and grabHL.Parent) then grabHL = Instance.new("Highlight") grabHL.Name = "R11CGrabAim" grabHL.FillColor = GOLD grabHL.OutlineColor = WHITE grabHL.FillTransparency = 0.55 grabHL.DepthMode = Enum.HighlightDepthMode.Occluded grabHL.Parent = fxFolder() end
		grabHL.Adornee = model
		grabHL.Enabled = true
	elseif grabHL then grabHL.Enabled = false grabHL.Adornee = nil end
end
RunService.Heartbeat:Connect(function() if now() - prev.shownAt > 0.2 then hidePrev(1) grabMark(nil) BC.grabAim = nil end end)

local function aimLook(root) local _, d = aimRay() return unitFlat(d, unitFlat(root.CFrame.LookVector)) end
local function spotAhead(root, ahead)
	local g = Workspace:Raycast(root.Position + aimLook(root) * ahead + Vector3.new(0, 2, 0), Vector3.new(0, -14, 0), excl())
	return g and g.Position or nil
end
-- the Grab Bag's target, by the server's own rule (R11CShared.grabPick) on the same numbers the server publishes (R11CSteal)
local function grabCands()
	local out = {}
	local function add(m)
		local h = m:FindFirstChildOfClass("Humanoid")
		local r = rootOf(m)
		if h and r and m ~= player.Character then table.insert(out, { model = m, root = r, alive = h.Health > 0, steal = m:GetAttribute(Sh.ATTR_STEAL) or 0 }) end
	end
	for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then add(pl.Character) end end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then for _, m in ipairs(bots:GetChildren()) do if m:IsA("Model") then add(m) end end end
	return out
end
local function sight(o, v) return Workspace:Raycast(o, v, excl()) == nil end
function BC.grabPreview(range)
	local o, d = aimRay()
	return Sh.grabPick(o, d, range or 110, grabCands(), sight)
end
local AIM = {}
AIM.r11c_grab = function(c)
	local t = BC.grabPreview(defOf(c).range)
	BC.grabAim = t and t.model or nil
	grabMark(t and t.model)
	hidePrev(1)
end
local function trapAim(c, root, r, color)
	local L = defOf(c)
	local g = spotAhead(root, L.ahead or 5)
	if g then circle(1, g, r, color, 20, 0.3) hidePrev(21) else hidePrev(1) end
end
AIM.r11c_marbles = function(c, root) trapAim(c, root, defOf(c).half or 5, PEARL) end
AIM.r11c_bumper = function(c, root) trapAim(c, root, defOf(c).reach or 3.4, GOLD) end
AIM.r11c_sprinkler = function(c, root)
	local g = Workspace:Raycast(root.Position + Vector3.new(0, 1, 0), Vector3.new(0, -8, 0), excl())
	if g then circle(1, g.Position, defOf(c).radius or 10, SKY, 28, 0.45) hidePrev(29) else hidePrev(1) end
end
AIM.r11c_fence = function(c, root)
	local p = pillAt(root.Position - Vector3.new(0, standOffset(), 0))
	if not p then hidePrev(1) return end
	local L = defOf(c)
	local ccf = p.cap.CFrame * CFrame.new(0, p.cap.Size.Y / 2, 0)
	local lf = ccf:VectorToObjectSpace(aimLook(root))
	local ax = math.abs(lf.X) >= math.abs(lf.Z) and Vector3.new(lf.X >= 0 and 1 or -1, 0, 0) or Vector3.new(0, 0, lf.Z >= 0 and 1 or -1)
	local lp = ccf:PointToObjectSpace(root.Position)
	local along = ax.X ~= 0 and Vector3.new(0, 0, math.clamp(lp.Z, -p.half + (L.len or 14) / 2, p.half - (L.len or 14) / 2)) or Vector3.new(math.clamp(lp.X, -p.half + (L.len or 14) / 2, p.half - (L.len or 14) / 2), 0, 0)
	local at = ccf * CFrame.new(ax * (p.half - 0.7) + along)
	prevPart(1, { Shape = Enum.PartType.Block, Size = (ax.X ~= 0) and Vector3.new(0.5, 0.2, L.len or 14) or Vector3.new(L.len or 14, 0.2, 0.5), CFrame = at * CFrame.new(0, 0.15, 0), Color = GOLD, Transparency = 0.3 })
	hidePrev(2)
end
local function logPreviewCandidateOn()
 local f=RS:FindFirstChild('ItemPillarPreviewCandidate')
 return f and f:IsA('BoolValue')and f.Value==true
end
local function logPreviewPillar(c,root,origin,dir,r)
 local wy=0
 pcall(function()local px=_G.SOPPillarExtrasClient;local y=px and px.waterY and px.waterY();if type(y)=='number'then wy=y end end)
 local all={}
 for _,p in ipairs(pills())do if p.center.Y>wy+1 then table.insert(all,p)end end
 local function under(pos)
  local best,by=nil,-math.huge
  for _,p in ipairs(all)do if Sh.onTop(p,pos,1)and p.center.Y>by then best,by=p,p.center.Y end end
  return best
 end
 local range=defOf(c).range or 220
 local p=r and under(r.Position+Vector3.new(0,.5,0))
 if p then return p end
 if AimFeel.on()then return nil end
 local own=under(root.Position);local f=unitFlat(dir);local best,bs=nil,math.huge
 for _,q in ipairs(all)do
  if not own or q.model~=own.model then
   local to=flat(q.center-root.Position);local dd=to.Magnitude
   if dd>q.half*.6 and dd<=range then local dot=to.Unit:Dot(f);if dot>.8 then local score=dd*(1+(1-dot)*7);if score<bs then best,bs=q,score end end end
  end
 end
 return best or own
end
AIM.r11c_log = function(c)
	local L = defOf(c)
	local o, d = aimRay()
	local r = Workspace:Raycast(o, d * ((L.range or 220) + 40), excl())
	local p = r and pillAt(r.Position + Vector3.new(0, 0.5, 0))
 if logPreviewCandidateOn()then local root=myRoot();p=root and logPreviewPillar(c,root,o,d,r)or nil end
	if p then
		local ccf = p.cap.CFrame * CFrame.new(0, p.cap.Size.Y / 2, 0)
		local h = p.half
		local i = 1
		for _, e in ipairs({ { Vector3.new(h, 0, 0), Vector3.new(0.4, 0.2, h * 2) }, { Vector3.new(-h, 0, 0), Vector3.new(0.4, 0.2, h * 2) }, { Vector3.new(0, 0, h), Vector3.new(h * 2, 0.2, 0.4) }, { Vector3.new(0, 0, -h), Vector3.new(h * 2, 0.2, 0.4) } }) do
			prevPart(i, { Shape = Enum.PartType.Block, Size = e[2], CFrame = ccf * CFrame.new(e[1] + Vector3.new(0, 0.2, 0)), Color = C(196, 140, 90), Transparency = 0.25 })
			i += 1
		end
		hidePrev(i)
	else hidePrev(1) end
end
-- the Honey Pot's landing point, with the server's own throw maths
AIM.r11c_honey = function(c, root)
	local L = defOf(c)
	local o, d = aimRay()
	local ch = player.Character
	local head = ch and ch:FindFirstChild("Head")
	local hp = head and head.Position or (root.Position + Vector3.new(0, 1.5, 0))
	local range, speed, G = L.range or 95, L.speed or 80, L.grav or 40
	local aimPt = o + d * range
	local r = Workspace:Raycast(o, d * (range + 40), excl())
	if r then aimPt = r.Position end
	local start = hp + unitFlat(d) * 2
	local v = aimPt - start
	if v.Magnitude > range then v = v.Unit * range end
	if v.Magnitude < 1 then v = unitFlat(d) * 4 end
	local T = math.max(v.Magnitude / speed, 0.25)
	local vel = v / T + Vector3.new(0, 0.5 * G * T, 0)
	local last, hitAt = start, nil
	local i = 1
	for k = 1, 30 do
		local t = math.min(T + 1.2, 3) * k / 30
		local q = start + vel * t - Vector3.new(0, 0.5 * G * t * t, 0)
		local g = Workspace:Raycast(last, q - last, excl())
		if g then hitAt = g.Position break end
		if k % 3 == 0 then prevPart(i, { Shape = Enum.PartType.Ball, Size = Vector3.new(0.4, 0.4, 0.4), CFrame = CFrame.new(q), Color = HONEY, Transparency = 0.35 }) i += 1 end
		last = q
	end
	if hitAt and pillAt(hitAt + Vector3.new(0, 0.5, 0)) then i = circle(i, hitAt, L.radius or 7, HONEY, 20, 0.25) end
	hidePrev(i)
end

local function send(c, extra)
	local origin, dir = aimRay()
	local root = myRoot()
	local a = { phase = "release", dir = dir, origin = origin, pos = root and root.Position or nil }
	if extra then for k, v in pairs(extra) do a[k] = v end end
	BC.stats.sent += 1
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
		unequip = function() hidePrev(1) grabMark(nil) end,
	}
end
local function hnd(c) local ok, h = pcall(api.handleOf, c.tool) return ok and h or nil end
hook("r11c_marbles", function(c) sound("Pickup", hnd(c), 0.8, 1.4) end)
hook("r11c_log", function(c) sound("Throw", hnd(c), 0.8, 0.7) end)
hook("r11c_sprinkler", function(c) sound("Pickup", hnd(c), 0.8, 1.0) end)
hook("r11c_fence", function(c) sound("Pan", hnd(c), 0.5, 1.2) end)
hook("r11c_wrap", function(c) sound("ShieldUp", hnd(c), 0.9, 1.35) end)
hook("r11c_grab", function(c) sound("Whoosh", hnd(c), 0.8, 1.2) end)
hook("r11c_box", function(c) sound("Pickup", hnd(c), 1.0, 0.85) end)
hook("r11c_stars", function(c) sound("PowerUp", hnd(c), 1.0, 1.2) end)
hook("r11c_gust", function(c) sound("Whoosh", hnd(c), 1.0, 0.6) end)
hook("r11c_honey", function(c) sound("Throw", hnd(c), 0.8, 1.0) end)
hook("r11c_bumper", function(c) sound("Boing", hnd(c), 0.7, 1.2) end)
hook("r11c_ice", function(c) sound("PowerUp", hnd(c), 0.9, 0.8) end)
hook("r11c_shuffle", function(c) sound("Warp", hnd(c), 0.8, 0.9) end)

-- ===================== banners / toasts (GUI text only, never on models) =====================
local function gui(name, order)
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then return nil end
	local g = pg:FindFirstChild(name)
	if not g then g = Instance.new("ScreenGui") g.Name = name g.ResetOnSpawn = false g.DisplayOrder = order g.IgnoreGuiInset = true g.Parent = pg end
	return g
end
local function toast(text)
	BC.lastRefuse = text
	local g = gui("R11CToast", 60)
	if not g then return end
	local f = g:FindFirstChild("Pill")
	if not f then
		f = Instance.new("Frame") f.Name = "Pill" f.AnchorPoint = Vector2.new(0.5, 1) f.Position = UDim2.new(0.5, 0, 0.78, 0) f.Size = UDim2.fromOffset(280, 40)
		f.BackgroundColor3 = WHITE f.Parent = g
		local cr = Instance.new("UICorner") cr.CornerRadius = UDim.new(1, 0) cr.Parent = f
		local st = Instance.new("UIStroke") st.Color = GOLD st.Thickness = 2 st.Parent = f
		local l = Instance.new("TextLabel") l.Name = "T" l.BackgroundTransparency = 1 l.Size = UDim2.fromScale(1, 1) l.Font = Enum.Font.FredokaOne l.TextScaled = true
		l.TextColor3 = NAVY l.Parent = f
		local pd = Instance.new("UIPadding") pd.PaddingTop = UDim.new(0, 7) pd.PaddingBottom = UDim.new(0, 7) pd.PaddingLeft = UDim.new(0, 14) pd.PaddingRight = UDim.new(0, 14) pd.Parent = l
	end
	f.T.Text = tostring(text or "Not now!")
	f.Visible = true
	local tok = {}
	BC.toastTok = tok
	task.delay(1.6, function() if BC.toastTok == tok then f.Visible = false end end)
end
local function bugfixNov11() local v = game:GetService("ReplicatedStorage"):FindFirstChild("BugfixNov11") return v ~= nil and v:IsA("BoolValue") and v.Value == true end -- Nov 11 bugfix switch (false = v1041)
-- v(Nov 11 bugfix 1): the moment banner (SHUFFLE! / STAR SHOWER! / BIG GUST! / SNOW GLOBE!) sat right on top of the
-- "PILLARS CLOSING IN 3/2/1" countdown (ClosingPillarsClient, top centre). With BugfixNov11 on, while that countdown shows the
-- banner glides down to sit just under it (both readable), and glides back up when it is gone. Off: as before.
local BANNER_Y = 0.13
local bannerFollow = nil
local function cdRect()
	local pg = player:FindFirstChildOfClass("PlayerGui")
	local g = pg and pg:FindFirstChild("ClosingPillarsCountdown")
	local l = g and g:FindFirstChild("Countdown")
	if not (l and l.Visible and g.Enabled ~= false) then return nil end
	local p, z = l.AbsolutePosition, l.AbsoluteSize
	if z.Y <= 1 then return nil end
	return p.Y, p.Y + z.Y
end
local function followCountdown(f)
	if bannerFollow then bannerFollow:Disconnect() bannerFollow = nil end
	if not bugfixNov11() then f.Position = UDim2.new(0.5, 0, BANNER_Y, 0) return end
	local cur = nil
	bannerFollow = RunService.RenderStepped:Connect(function(dt)
		if not f.Parent or not f.Visible then
			f.Position = UDim2.new(0.5, 0, BANNER_Y, 0)
			if bannerFollow then bannerFollow:Disconnect() bannerFollow = nil end
			return
		end
		local par = f.Parent.AbsoluteSize.Y
		if par <= 1 then return end
		local home = BANNER_Y * par
		local target = home
		local top, bottom = cdRect()
		if top and home < bottom + 6 and home + f.AbsoluteSize.Y > top - 6 then target = bottom + 8 end
		cur = cur or (f.AbsolutePosition.Y - f.Parent.AbsolutePosition.Y)
		cur = cur + (target - cur) * math.clamp(dt * 14, 0, 1)
		if math.abs(target - cur) < 0.5 then cur = target end
		f.Position = UDim2.new(0.5, 0, 0, math.floor(cur + 0.5))
	end)
end
local MOMENT = {
	stars = { title = "STAR SHOWER!", sub = "Watch for shadows - move!", col = GOLD },
	gust = { title = "BIG GUST!", sub = "Wind incoming - walk against it!", col = SKY },
	ice = { title = "SNOW GLOBE!", sub = "Ice incoming - it gets slippery!", col = ICE },
	shuffle = { title = "SHUFFLE!", sub = "Everyone swaps spots in...", col = C(162, 89, 255) },
}
local okHP_, HP_ = pcall(function() return require(game:GetService("ReplicatedStorage"):WaitForChild("HudPlan", 10)) end)
local function gfx11c() return okHP_ and HP_ ~= nil and HP_.on() end -- GuiFixNov11b (task e3b33d95): the HUD screen plan (ReplicatedStorage.HudPlan)
local function banner(kind, warnT, ownerIsMe)
	local info = MOMENT[kind]
	if not info then return end
	local g = gui("R11CBanner", 70)
	if not g then return end
	local f = g:FindFirstChild("Box")
	if not f then
		f = Instance.new("Frame") f.Name = "Box" f.AnchorPoint = Vector2.new(0.5, 0) f.Position = UDim2.new(0.5, 0, 0.13, 0) f.Size = UDim2.new(0.62, 0, 0.15, 0)
		f.BackgroundColor3 = NAVY f.BackgroundTransparency = 0.08 f.Parent = g
		local ar = Instance.new("UIAspectRatioConstraint") ar.AspectRatio = 4.6 ar.Parent = f
		local cr = Instance.new("UICorner") cr.CornerRadius = UDim.new(0.25, 0) cr.Parent = f
		local st = Instance.new("UIStroke") st.Name = "S" st.Thickness = 3 st.Parent = f
		local t = Instance.new("TextLabel") t.Name = "T" t.BackgroundTransparency = 1 t.Size = UDim2.fromScale(1, 0.58) t.Position = UDim2.fromScale(0, 0.04) t.Font = Enum.Font.FredokaOne t.TextScaled = true t.Parent = f
		local s = Instance.new("TextLabel") s.Name = "Sub" s.BackgroundTransparency = 1 s.Size = UDim2.fromScale(0.92, 0.32) s.Position = UDim2.fromScale(0.04, 0.6) s.Font = Enum.Font.FredokaOne s.TextScaled = true s.TextColor3 = WHITE s.Parent = f
	end
	f.T.Text = info.title f.T.TextColor3 = info.col f.S.Color = info.col
	f.Sub.Text = ownerIsMe and "You used it!" or info.sub
	f.Visible = true
	-- GuiFixNov11b: the event banner joins the shared top-centre lane (it sat on the round status row and under the
	-- PILLARS CLOSING count on a phone, real client 874x402); the lane stacks it with the other round banners
	if gfx11c() then HP_.join("announce", f, 2) else pcall(followCountdown, f) end -- v(Nov 11 bugfix 1)
	local tok = {}
	BC.bannerTok = tok
	BC.lastBanner = kind
	sound(kind == "stars" and "PowerUp" or kind == "shuffle" and "Warp" or "Whoosh", nil, 1.0, 0.9)
	if kind == "shuffle" then
		task.spawn(function()
			local t0 = now()
			while BC.bannerTok == tok and now() - t0 < warnT do
				if not ownerIsMe then f.Sub.Text = "Everyone swaps spots in " .. math.max(1, math.ceil(warnT - (now() - t0))) .. "..." end
				task.wait(0.1)
			end
			if BC.bannerTok == tok then f.Visible = false end
		end)
	else
		task.delay(math.max(warnT, 1.2) + 0.4, function() if BC.bannerTok == tok then f.Visible = false end end)
	end
end

-- ===================== effects (server -> everyone) =====================
local H = {}
H.r11cRefuse = function(text) toast(text) sound("Squeak", nil, 0.5, 0.8) end
H.r11cMarbles = function(model, half, life)
	local p = model and (pivot(model) or CFrame.new()).Position
	if p then burst(p + Vector3.new(0, 0.5, 0), { tex = TEX.glow, c1 = WHITE, c2 = PEARL, n = 10, speed = 14, life = 0.35, s0 = 0.6 }) sound("Pickup", p, 0.9, 1.6) end
end
H.r11cSlip = function(model, pos)
	burst(pos, { tex = TEX.star or TEX.glow, c1 = WHITE, c2 = GOLD, n = 8, speed = 16, life = 0.5, s0 = 0.7 })
	sound("Squeak", pos, 0.9, 1.4)
	if isMe(model) then shake(2, 0.2) end
end
local pots = {}
H.r11cPot = function(n, start, vel, G, maxT)
	local b = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.3, 1.3, 1.3), CFrame = CFrame.new(start), Color = HONEY, Material = Enum.Material.Glass, Transparency = 0.1, Reflectance = 0.2 })
	local lid = P({ Shape = Enum.PartType.Block, Size = Vector3.new(1.1, 0.25, 1.1), CFrame = CFrame.new(start), Color = WHITE })
	local t0 = now()
	local st = { parts = { b, lid } }
	pots[n] = st
	st.cn = RunService.RenderStepped:Connect(function()
		local t = now() - t0
		if t > maxT + 0.3 or not b.Parent then st.cn:Disconnect() b:Destroy() lid:Destroy() pots[n] = nil return end
		local q = start + vel * t - Vector3.new(0, 0.5 * G * t * t, 0)
		b.CFrame = CFrame.new(q) * CFrame.Angles(t * 6, t * 3, 0)
		lid.CFrame = b.CFrame * CFrame.new(0, 0.7, 0)
	end)
end
H.r11cPotEnd = function(n, at, landed, model, radius)
	local st = pots[n]
	if st then st.cn:Disconnect() for _, p in ipairs(st.parts) do p:Destroy() end pots[n] = nil end
	if typeof(at) ~= "Vector3" then return end
	if landed then
		burst(at + Vector3.new(0, 0.4, 0), { tex = TEX.glow, c1 = HONEY, c2 = GOLD2, n = 16, speed = 18, life = 0.4, s0 = 0.9, accel = Vector3.new(0, -30, 0) })
		ring(at + Vector3.new(0, 0.2, 0), HONEY, 1, radius or 7, 0.3, nil, 0.3)
		sound("SnowHit", at, 1.0, 0.6)
	else
		burst(at, { tex = TEX.smoke or TEX.glow, c1 = WHITE, c2 = SKY, n = 12, speed = 16, life = 0.5, s0 = 1, accel = Vector3.new(0, -20, 0) })
		sound("SnowHit", at, 0.7, 1.2)
	end
end
H.r11cSticky = function(model, on)
	if on then glow(model, "Honey", HONEY, GOLD2, 0.6, false) if isMe(model) then toast("Sticky! You can't jump!") end end
end
H.r11cBumper = function(model) local p = model and (pivot(model) or CFrame.new()).Position if p then ring(p, GOLD, 0.5, 4, 0.25, nil, 0.3) sound("Boing", p, 0.8, 1.2) end end
H.r11cBoing = function(model, victim)
	local p = model and (pivot(model) or CFrame.new()).Position
	if p then burst(p + Vector3.new(0, 1.5, 0), { tex = TEX.star or TEX.glow, c1 = WHITE, c2 = GOLD, n = 12, speed = 24, life = 0.4, s0 = 0.8 }) sound("Boing", p, 1.4, 1.0) end
	local top = model and model:FindFirstChild("Dome")
	if top then local s0 = top.Size tw(top, 0.08, { Size = s0 * 1.25 }) task.delay(0.09, function() if top.Parent then tw(top, 0.15, { Size = s0 }) end end) end
	if isMe(victim) then shake(3, 0.2) end
end
-- SPRINKLER: the server owns the stand; the client spins a soft water jet the same way the server's angle does
local sprinklers = {}
H.r11cSprinkler = function(model, radius, period, life)
	if not model then return end
	local st = { model = model, radius = radius, period = period, ang = 0, t0 = now() }
	table.insert(sprinklers, st)
	sound("Pickup", (pivot(model) or CFrame.new()).Position, 0.7, 0.8)
end
H.r11cFence = function(model) local p = model and (pivot(model) or CFrame.new()).Position if p then burst(p + Vector3.new(0, 1.5, 0), { tex = TEX.glow, c1 = WHITE, c2 = GOLD, n = 10, speed = 12, life = 0.35 }) sound("Pan", p, 0.8, 1.1) end end
-- ROLLING LOG: a shadow stripe for the warning, then a pearl-and-gold log rolls across the top (it rides the pillar: cap.CFrame * rel)
local logs = {}
H.r11cLog = function(cap, rel, half, warnT, time, dia, lifecycleToken)
	if not (cap and rel) then return end
	local len = half * 2
	local shadow = P({ Shape = Enum.PartType.Block, Size = Vector3.new(len, 0.12, dia), Color = NAVY, Transparency = 0.55 })
	local log = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(len, dia, dia), Color = C(196, 140, 90), Transparency = 1 })
	local capL = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, dia * 0.8, dia * 0.8), Color = PEARL, Transparency = 1 })
	local capR = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, dia * 0.8, dia * 0.8), Color = PEARL, Transparency = 1 })
	local st = { logLifecycleToken = type(lifecycleToken)=='string'and lifecycleToken or nil, cap = cap, rel = rel, half = half, warn = warnT, time = time, dia = dia, age = 0, parts = { shadow, log, capL, capR }, rolled = false }
	table.insert(logs, st)
	sound("Throw", cap.Position, 0.8, 0.7)
	local N11 = BC.n11fx()
	if N11 then local okN, eN = pcall(N11.logStyle, st) if not okN then warn("[R11CClient] n11 log: " .. tostring(eN)) end end
	-- Nov 12 (ART-B): the Blender log mesh (RS.ItemModelsNov12Lib.RollingLogWorld) replaces the cylinder look while RS.ItemModelsNov12 is true.
	-- Visual only: the server's sweep numbers (half, dia) are unchanged; the old parts stay (hidden by LocalTransparencyModifier) so the N11 FX still runs.
	local okM, eM = pcall(function()
		local on = RS:FindFirstChild("ItemModelsNov12")
		local lib = RS:FindFirstChild("ItemModelsNov12Lib")
		local src = lib and lib:FindFirstChild("RollingLogWorld")
		if not (on and on.Value == true and src) then return end
		local m = src:Clone()
		m.Anchored = true m.CanCollide = false m.CanQuery = false m.CanTouch = false m.CastShadow = false m.Transparency = 1
		m.Size = Vector3.new(len, dia * 1.04, dia * 1.04) -- the mesh's bark bands stand 2% proud of the body; body diameter = dia
		m.Parent = log.Parent
		for _, p in ipairs({ log, capL, capR }) do
			p.LocalTransparencyModifier = 1
			for _, d in ipairs(p:GetDescendants()) do if d:IsA("BasePart") then d.LocalTransparencyModifier = 1 end end
		end
		for _, x in ipairs(st.extra or {}) do if typeof(x) == "Instance" and x:IsA("BasePart") then x.LocalTransparencyModifier = 1 end end
		st.n12 = m
		table.insert(st.parts, m) -- dropList destroys it with the rest
	end)
	if not okM then warn("[R11CClient] n12 log: " .. tostring(eM)) end
end
-- STAR SHOWER: a growing shadow where each star will land, then the star drops in
local stars = {}
H.r11cStar = function(cap, rel, shadowT, radius, lifecycleToken)
	if not (cap and rel) then return end
	local sh = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, 1, 1), Color = NAVY, Transparency = 0.6 })
	local s = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(2.2, 2.2, 2.2), Color = GOLD, Material = Enum.Material.Neon, Transparency = 1 })
	local N12s = BC.n12fx()
	local starM = N12s and N12s.starPart()
	if starM then s:Destroy() s = starM s:SetAttribute("N12Spin", true)
	elseif N12s then s.Material = Enum.Material.SmoothPlastic s.Color = C(255, 196, 46) end -- no star shape in the lib: at least not a neon ball
	if N12s then s:SetAttribute("N12Star", true) end
	table.insert(stars, { starLifecycleToken = type(lifecycleToken)=='string'and lifecycleToken or nil, cap = cap, rel = rel, shadow = shadowT, radius = radius, age = 0, parts = { sh, s } })
end
H.r11cWrap = function(char, hits)
	glow(char, "Wrap", ICE, WHITE, 12, false)
	local r = rootOf(char)
	if r then burst(r.Position, { tex = TEX.glow, c1 = WHITE, c2 = ICE, n = 14, speed = 12, life = 0.4 }) sound("ShieldUp", r, 0.9, 1.35) end
end
H.r11cWrapEnd = function(char)
	local g = glows[char] and glows[char].Wrap
	if g and g.Parent then g:Destroy() end
end
H.r11cPop = function(model, pos, left)
	local p = typeof(pos) == "Vector3" and pos or (rootOf(model) and rootOf(model).Position)
	if p then burst(p, { tex = TEX.glow, c1 = WHITE, c2 = ICE, n = 18, speed = 26, life = 0.3, s0 = 0.8 }) ring(p, WHITE, 0.5, 4, 0.2, nil, 0.25) sound("BubblePop", p, 1.4, 1.1) end
	if (left or 0) <= 0 then H.r11cWrapEnd(model) end
end
H.r11cGrab = function(char, victim, name)
	local a, b = rootOf(char), rootOf(victim)
	if a and b then
		local bag = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.1, 1.1, 1.1), CFrame = CFrame.new(b.Position), Color = GOLD })
		tw(bag, 0.45, { CFrame = CFrame.new(a.Position + Vector3.new(0, 1, 0)), Size = Vector3.new(0.5, 0.5, 0.5) })
		Debris:AddItem(bag, 0.5)
		burst(b.Position, { tex = TEX.star or TEX.glow, c1 = WHITE, c2 = GOLD, n = 12, speed = 18, life = 0.4 })
		sound("Pickup", a, 1.0, 1.3)
	end
	if isMe(char) then toast("Grabbed: " .. tostring(name)) end
end
H.r11cGrabMiss = function(char) local r = rootOf(char) if r then sound("Whoosh", r, 0.5, 0.8) end end
H.r11cBox = function(char)
	local r = rootOf(char)
	if r then burst(r.Position + Vector3.new(0, 2, 0), { tex = TEX.star or TEX.glow, c1 = GOLD, c2 = WHITE, n = 20, speed = 22, life = 0.5, s0 = 0.9 }) sound("PowerUp", r, 0.9, 1.3) end
end
H.r11cBoxGot = function() end
H.r11cMomentWarn = function(kind, owner, warnT, time, extra)
	BC.moment = { kind = kind, owner = owner, at = now(), warn = warnT, time = time }
	banner(kind, warnT or 1.5, isMe(owner))
	if kind == "gust" and typeof(extra) == "Vector3" then
		-- the arrow: a row of pearl chevrons across the arena in the wind's direction
		local ctr = Vector3.zero
		local ps = pills()
		for _, p in ipairs(ps) do ctr += p.center end
		if #ps > 0 then ctr /= #ps end
		local dir = unitFlat(extra)
		for k = -3, 3 do
			local q = ctr + dir * (k * 18) + Vector3.new(0, 8, 0)
			local a = P({ Shape = Enum.PartType.Block, Size = Vector3.new(6, 0.6, 1.2), CFrame = CFrame.lookAt(q, q + dir) * CFrame.Angles(0, math.rad(35), 0), Color = PEARL, Material = Enum.Material.Neon, Transparency = 0.2 })
			local b = P({ Shape = Enum.PartType.Block, Size = Vector3.new(6, 0.6, 1.2), CFrame = CFrame.lookAt(q, q + dir) * CFrame.Angles(0, math.rad(-35), 0), Color = PEARL, Material = Enum.Material.Neon, Transparency = 0.2 })
			if BC.n12fx() then a.Material = Enum.Material.SmoothPlastic b.Material = Enum.Material.SmoothPlastic a.Transparency = 0.1 b.Transparency = 0.1 end
			for _, x in ipairs({ a, b }) do tw(x, (warnT or 1.4) + (time or 3), { Transparency = 1 }) Debris:AddItem(x, (warnT or 1.4) + (time or 3) + 0.1) end
		end
	end
end

H.r11cGustGo = function(owner, dir, speed, maxSpeed, edge, time)
	BC.gust = { owner = owner, dir = unitFlat(dir), speed = speed, max = maxSpeed, edge = edge, left = time }
	sound("Whoosh", nil, 1.2, 0.5)
	local N12 = BC.n12fx()
	if N12 then pcall(N12.gust, dir, time) end
end
H.r11cGustEnd = function() BC.gust = nil local N12 = BC.n12fx() if N12 then pcall(N12.gustEnd) end end
H.r11cIceGo = function(owner, time, grip)
	BC.ice = { owner = owner, grip = grip, left = time, vel = nil }
	if not isMe(owner) then toast("It's icy! Slide carefully!") end
	sound("PowerUp", nil, 0.8, 0.7)
	-- a frosty sheen on every pillar top for the ice's time
	for _, p in ipairs(pills()) do
		local ccf = p.cap.CFrame * CFrame.new(0, p.cap.Size.Y / 2 + 0.06, 0)
		local s = P({ Shape = Enum.PartType.Block, Size = Vector3.new(p.half * 2, 0.1, p.half * 2), CFrame = ccf, Color = ICE, Material = Enum.Material.Glass, Transparency = 0.45, Reflectance = 0.3 })
		BC.iceSheets = BC.iceSheets or {}
		table.insert(BC.iceSheets, { part = s, cap = p.cap, rel = p.cap.CFrame:ToObjectSpace(ccf) })
	end
	local N12 = BC.n12fx()
	if N12 then pcall(N12.snowOn, TEX.snow) end -- Nov 12: the snow falls around you (the old emitter sat at the world origin)
	if not low() and not N12 then
		local a = Instance.new("Attachment") a.Name = "R11CSnow" a.Parent = Workspace.Terrain
		BC.snowAt = a
		local pe = Instance.new("ParticleEmitter") pe.Texture = TEX.snow or TEX.glow or "" pe.Rate = 40 pe.Lifetime = NumberRange.new(3, 4)
		pe.Speed = NumberRange.new(4, 8) pe.SpreadAngle = Vector2.new(180, 30) pe.Size = NS(0.5, 0.3) pe.Color = ColorSequence.new(WHITE) pe.LightEmission = 0.3
		pe.EmissionDirection = Enum.NormalId.Bottom pe.Parent = a
	end
end
local function iceOff()
	BC.ice = nil
	for _, s in ipairs(BC.iceSheets or {}) do if s.part and s.part.Parent then tw(s.part, 0.3, { Transparency = 1 }) Debris:AddItem(s.part, 0.35) end end
	BC.iceSheets = {}
	if BC.snowAt then BC.snowAt:Destroy() BC.snowAt = nil end
	local N12 = IS:FindFirstChild("ItemFXNov12") and BC.n12fx()
	if N12 then pcall(N12.snowOff) end
end
H.r11cIceEnd = iceOff
H.r11cShuffleFizzle = function() toast("Shuffle fizzled - not enough fighters!") end
H.r11cShuffleEnd = function() end
H.r11cShuffled = function(pairsOut)
	if type(pairsOut) ~= "table" then return end
	for _, pq in ipairs(pairsOut) do
		local from, to = pq[2], pq[3]
		if typeof(from) == "Vector3" and typeof(to) == "Vector3" then
			burst(from, { tex = TEX.glow, c1 = WHITE, c2 = C(162, 89, 255), n = 14, speed = 22, life = 0.35, s0 = 1 })
			local N12 = BC.n12fx()
			if N12 then pcall(N12.shuffled, pq[1], from, to) else
			ring(to - Vector3.new(0, 2.8, 0), C(162, 89, 255), 0.5, 5, 0.3, nil, 0.4)
			burst(to, { tex = TEX.star or TEX.glow, c1 = WHITE, c2 = GOLD, n = 14, speed = 22, life = 0.35, s0 = 0.9 })
			end
		end
		if isMe(pq[1]) then shake(2, 0.25) sound("Swap", nil, 0.9, 1.0) end
	end
	sound("Warp", nil, 1.0, 1.1)
	BC.stats.shuffled = (BC.stats.shuffled or 0) + 1
end
H.r11cMomentEnd = function(kind)
	BC.moment = nil
	if kind == "gust" or kind == nil then BC.gust = nil local N12 = BC.n12fx() if N12 then pcall(N12.gustEnd) end end
	if kind == "ice" then iceOff() end
	local g = gui("R11CBanner", 70)
	local f = g and g:FindFirstChild("Box")
	if f then f.Visible = false end
	BC.bannerTok = nil
end
local function dropList(list, pred)
	for i = #list, 1, -1 do
		local st = list[i]
		if pred(st) then for _, p in ipairs(st.parts or {}) do if p.Parent then p:Destroy() end end table.remove(list, i) end
	end
end
H.r11cGone = function(kind, model, pos)
	if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 0.6, 0), { tex = TEX.smoke or TEX.glow, c1 = WHITE, c2 = PEARL, n = 8, speed = 10, life = 0.4, s0 = 0.8, light = 0.1 }) end
	if kind == "sprinkler" then dropList(sprinklers, function(st) return st.model == model end) end
end
H.r11cRecEnd = function(kind, recordId, lifecycleToken)
 if type(lifecycleToken)~='string'then return end
 if kind=='log'then dropList(logs,function(st)return st.logLifecycleToken==lifecycleToken end)
 elseif kind=='star'then dropList(stars,function(st)return st.starLifecycleToken==lifecycleToken end)end
end
H.r11cClear = function()
	dropList(sprinklers, function() return true end)
	dropList(logs, function() return true end)
	dropList(stars, function() return true end)
	for n, st in pairs(pots) do st.cn:Disconnect() for _, p in ipairs(st.parts) do p:Destroy() end pots[n] = nil end
	BC.gust = nil
	iceOff()
	H.r11cMomentEnd(nil)
end

-- ===================== the one render loop: jets, logs, stars, wind and ice =====================
local jets = setmetatable({}, { __mode = "k" })
RunService.RenderStepped:Connect(function(dt)
	dt = math.min(dt, 0.1)
	local hold = frozen()
	-- sprinkler jets (the server's angle, published on the stand)
	for i = #sprinklers, 1, -1 do
		local st = sprinklers[i]
		local m = st.model
		if not (m and m.Parent) then
			for _, p in ipairs(st.parts or {}) do p:Destroy() end
			table.remove(sprinklers, i)
		else
			local ang = m:GetAttribute("R11CAng") or 0
			local cf = pivot(m)
			if not cf then cf = CFrame.new() end
			local bar = cf:VectorToWorldSpace(Vector3.new(math.cos(ang), 0, math.sin(ang)))
			if not st.parts then
				st.parts = {}
				local n = low() and 4 or 8
				for k = 1, n do st.parts[k] = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.9, 0.9, 0.9), Color = SKY, Material = Enum.Material.Glass, Transparency = 0.35 }) end
				st.ring = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.08, st.radius * 2, st.radius * 2), Color = SKY, Transparency = 0.85 })
				table.insert(st.parts, st.ring)
			end
			local n = #st.parts - 1
			for k = 1, n do
				local d = st.radius * k / n
				local h = 1.9 + math.sin(k / n * math.pi) * 1.2
				st.parts[k].CFrame = cf * CFrame.new(0, 0, 0) + bar * d + cf.UpVector * h
			end
			st.ring.CFrame = cf * CFrame.new(0, 0.08, 0) * CFrame.Angles(0, 0, math.rad(90))
		end
	end
	-- rolling logs: shadow for the warning, then the roll (local -Z of cap.CFrame * rel is the roll direction)
	for i = #logs, 1, -1 do
		local st = logs[i]
		if not st.cap.Parent then dropList(logs, function(x) return x == st end) else
			if not hold then st.age += dt end
			local cf = st.cap.CFrame * st.rel
			local shadow, log, cl, cr = st.parts[1], st.parts[2], st.parts[3], st.parts[4]
			local toAxis = CFrame.Angles(0, math.rad(90), 0) -- the log lies across the roll (its length along local X)
			if st.age < st.warn then
				local x = -(st.half + 1)
				shadow.CFrame = cf * CFrame.new(0, 0.08, -x)
				shadow.Size = Vector3.new(st.half * 2, 0.12, st.dia)
				shadow.Transparency = 0.35 + 0.25 * math.sin(st.age * 18)
			elseif st.age < st.warn + st.time then
				if not st.rolled then st.rolled = true sound("Drum", cf.Position, 1.2, 0.6) end
				local s = (st.age - st.warn) / st.time
				local x = -(st.half + 1) + (2 * st.half + 2) * s
				local spin = CFrame.Angles(-(x / (st.dia / 2)), 0, 0)
				local at = cf * CFrame.new(0, st.dia / 2, -x)
				log.Transparency = 0 cl.Transparency = 0 cr.Transparency = 0
				log.CFrame = at * spin * CFrame.new() * CFrame.Angles(0, 0, 0)
				if st.n12 then st.n12.CFrame = log.CFrame st.n12.Transparency = 0 end
				cl.CFrame = at * CFrame.new(-st.half - 0.15, 0, 0) * spin
				cr.CFrame = at * CFrame.new(st.half + 0.15, 0, 0) * spin
				shadow.CFrame = cf * CFrame.new(0, 0.08, -x)
				shadow.Transparency = 0.6
			else
				dropList(logs, function(x) return x == st end)
			end
		end
	end
	-- star shower: shadow grows for `shadow` s, then the star drops in and bursts
	for i = #stars, 1, -1 do
		local st = stars[i]
		if not st.cap.Parent then dropList(stars, function(x) return x == st end) else
			if not hold then st.age += dt end
			local cf = st.cap.CFrame * st.rel
			local sh, s = st.parts[1], st.parts[2]
			local k = math.clamp(st.age / st.shadow, 0, 1)
			sh.Size = Vector3.new(0.12, st.radius * 2 * (0.4 + 0.6 * k), st.radius * 2 * (0.4 + 0.6 * k))
			sh.CFrame = cf * CFrame.new(0, 0.07, 0) * CFrame.Angles(0, 0, math.rad(90))
			sh.Transparency = 0.7 - 0.3 * k
			if k > 0.35 then s.Transparency = 0 s.CFrame = cf * CFrame.new(0, 2 + 40 * (1 - (k - 0.35) / 0.65), 0) end
			if k > 0.35 and s:GetAttribute("N12Spin") then s.CFrame = s.CFrame * CFrame.Angles(0, st.age * 11, 0) * CFrame.Angles(math.rad(90), 0, 0) end
			if st.age >= st.shadow then
				local N12 = s:GetAttribute("N12Star") and BC.n12fx()
				if N12 then pcall(N12.starLand, cf.Position, st.radius) else
				burst(cf.Position + Vector3.new(0, 1, 0), { tex = TEX.star or TEX.glow, c1 = WHITE, c2 = GOLD, n = 16, speed = 30, life = 0.4, s0 = 1 })
				ring(cf.Position + Vector3.new(0, 0.2, 0), GOLD, 1, st.radius, 0.25, nil, 0.3)
				sound("Boom", cf.Position, 0.5, 1.6)
				end
				dropList(stars, function(x) return x == st end)
			end
		end
	end
	-- ice sheets ride their pillars
	for _, s in ipairs(BC.iceSheets or {}) do if s.part.Parent and s.cap.Parent then s.part.CFrame = s.cap.CFrame * s.rel end end
	-- my own body: the wind and the ice (bots are moved by the server)
	local root = myRoot()
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if not (root and hum and hum.Health > 0) or hold then return end
	local knocked = root:FindFirstChild("SOPItemKnock") ~= nil
	local g = BC.gust
	if g and not isMe(g.owner) and not protectedMe() and not knocked then
		g.left -= dt
		local dmgOn = RS:FindFirstChild("DamagePercent")
		local mult = (dmgOn and dmgOn:IsA("BoolValue") and dmgOn.Value) and (1 + math.clamp(ch:GetAttribute("SOPDamagePct") or 0, 0, 999) / 100) or 1
		local sp = g.speed * mult
		if (ch:GetAttribute("SOPKnockResistUntil") or 0) > 0 and ch:GetAttribute("SOPKnockResist") then sp *= math.clamp(ch:GetAttribute("SOPKnockResist"), 0.2, 1) end
		sp = math.min(sp, g.max)
		local step = Sh.safeStep(pills(), root.Position - Vector3.new(0, standOffset(), 0), g.dir * sp * dt, g.edge)
		if step.Magnitude > 0 then root.CFrame = root.CFrame + step BC.stats.gust += step.Magnitude end
		if g.left <= 0 then BC.gust = nil end
	end
	local ice = BC.ice
	if ice and not isMe(ice.owner) and not protectedMe() then
		ice.left -= dt
		local okV, v = pcall(function() return root.AssemblyLinearVelocity end)
		if not okV or typeof(v) ~= "Vector3" then v = Vector3.zero end
		local prevV = ice.vel or Vector3.new(v.X, 0, v.Z)
		local k = 1 - (1 - ice.grip) ^ (math.max(dt, 1 / 240) * 60)
		local nv = prevV:Lerp(Vector3.new(v.X, 0, v.Z), k)
		local feet = root.Position - Vector3.new(0, standOffset(), 0)
		local room = Sh.safeStep(pills(), feet, nv * 0.3, 1.5).Magnitude > 0.05 or nv.Magnitude < 0.5
		if room and not knocked then
			pcall(function() root.AssemblyLinearVelocity = Vector3.new(nv.X, v.Y, nv.Z) end)
			ice.vel = nv
			BC.stats.ice += 1
		else
			ice.vel = Vector3.new(v.X, 0, v.Z)
		end
		if ice.left <= 0 then iceOff() end
	end
end)

fxEv.OnClientEvent:Connect(function(kind, ...)
	local f = H[kind]
	if f then
		BC.stats.fx[kind] = (BC.stats.fx[kind] or 0) + 1
		local ok, err = pcall(f, ...)
		if not ok then warn("[R11CClient] " .. tostring(kind) .. ": " .. tostring(err)) end
	end
end)

-- every helper-C hit: the Nov 9 hit effect (flash, burst, streak, Pow) already plays; add the item's colour + its own sound on top
local COL = { R11C_Marbles = PEARL, R11C_RollingLog = C(196, 140, 90), R11C_Sprinkler = SKY, R11C_Bumper = GOLD, R11C_StarShower = GOLD }
local SIG = { R11C_Marbles = { "Squeak", 1.2, 1.4 }, R11C_RollingLog = { "Drum", 1.4, 0.7 }, R11C_Sprinkler = { "SnowHit", 1.2, 1.3 }, R11C_Bumper = { "Boing", 1.5, 1.0 }, R11C_StarShower = { "PowerUp", 1.0, 1.6 } }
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
			burst(p, { tex = (id == "R11C_StarShower") and (TEX.star or TEX.glow) or TEX.glow, c1 = WHITE, c2 = COL[id], n = 12, speed = 32, life = 0.35, s0 = 0.9 })
		end)
		if not ok then warn("[R11CClient] hit: " .. tostring(err)) end
	end)
end
return nil
````

## s0487-part-1

Path: `StarterPlayer/StarterPlayerScripts/PillarItems11DClient.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `cd3cf0ab68a77b30e1c4f325b83de72e9db3a3452e9bc9fefa22dd810b8b6055`.

````lua
-- PillarItems11DClient (Tab, Nov 11 2026, SOP Test). The client side of ITEM REHAUL helper D's items (ReplicatedStorage.ItemSystem.ExtraDefs_Nov11D;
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
````

## s0488-part-1

Path: `StarterPlayer/StarterPlayerScripts/PillarItemsB1Client.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `2e6be641c2e2decdd0b94982d01fabae0d1f4ed04940f55bdecc0af0f653ae76`.

````lua
local Line=require(game:GetService("ReplicatedStorage"):WaitForChild("ItemSystem"):WaitForChild("ItemAimLine"))
local AimFeel=require(game:GetService("ReplicatedStorage"):WaitForChild("ItemSystem"):WaitForChild("AimFeelCore"))
-- PillarItemsB1Client (Tab, Nov 10 2026, SOP Test). The client side of ITEMS BATCH 1 (ReplicatedStorage.ItemSystem.ExtraDefs_Nov10B;
-- server SSS.PillarItemsB1Server). Fires the 12 items through LabItemsClient's Lab.ext hooks (click / tap / ITEM button / console
-- button: one press = one use), shows a small aim preview where it helps (the Spinner's pillar, the Swap target, the Box spot), and draws
-- every effect for everyone (B1ItemsFX). On every batch-1 hit the Nov 9 hit effect already plays (white flash, burst, streak, the Pow);
-- this adds the item's own colour burst + its own signature sound on top, so each item sounds like itself while the Pow stays.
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
if not (Lab and Lab.api and Lab.api.send and Lab.ext) then warn("[B1Client] LabItemsClient is not running") return nil end
local api = Lab.api
local fxEv = RS:WaitForChild("B1ItemsFX", 60)
if not fxEv then warn("[B1Client] no B1ItemsFX") return nil end
local n9Ev = RS:FindFirstChild("Nov9ItemsFX") or RS:WaitForChild("Nov9ItemsFX", 30)

local BC = { stats = { sent = 0, fx = {}, hits = 0 } }
_G.SOPItemsB1Client = BC
BC.n12fx = function() -- Nov 12 item VFX (RS.ItemFXNov12 = true): ItemSystem.ItemFXNov12; false = this script's own look, unchanged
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
local PINK, BLUE, PURPLE, CYAN, SKY, YEL = C(255, 77, 109), C(61, 139, 255), C(162, 89, 255), C(54, 214, 231), C(150, 220, 255), C(255, 214, 64)
local COL = {
	B1Pillow = PEARL, B1Snowballs = SKY, B1Boomerang = GOLD, B1SqueakyHammer = PINK, B1ConfettiPopper = PURPLE, B1Spinner = CYAN,
	B1JackBox = C(255, 196, 64), B1Lightning = YEL, B1Mirror = SKY, B1MetalBox = C(200, 208, 220), B1SuperStar = GOLD, B1Swap = BLUE,
}
-- the item's own sound on top of the Pow: { sound, volume x, pitch }  (every name is in ItemDefs.Sounds; no uploads)
local SIG = {
	B1Pillow = { "Flap", 1.4, 0.75 }, B1Snowballs = { "SnowHit", 1.3, 1.05 }, B1Boomerang = { "Drum", 1.5, 1.35 },
	B1SqueakyHammer = { "Squeak", 1.6, 0.85 }, B1ConfettiPopper = { "BubblePop", 1.4, 0.8 }, B1Spinner = { "BatHit", 1.0, 1.2 },
	B1JackBox = { "Boing", 1.6, 0.9 }, B1Lightning = { "Zap", 1.2, 1.1 }, B1Mirror = { "ShieldBlock", 1.3, 1.2 }, B1SuperStar = { "Boing", 1.3, 1.45 },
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
local function fxFolder()
	local ok, f = pcall(FX.folder)
	if ok and f then return f end
	local g = Workspace:FindFirstChild("B1FX")
	if not g then g = Instance.new("Folder") g.Name = "B1FX" g.Parent = Workspace end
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
	h.Name = "B1" .. kind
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
	for _, n in ipairs({ "Bots", "LabFX", "MovementItems", "Nov9Items", "B1Items" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	prm.FilterDescendantsInstances = ex
	return prm
end

-- ===================== aim previews (only the holder sees them) =====================
local prev = { parts = {}, shownAt = 0 }
local function prevPart(i, props)
	local p = prev.parts[i]
	if not (p and p.Parent) then
		p = P({ Name = "B1Prev", Transparency = 1, Size = Vector3.new(1, 1, 1), Material = Enum.Material.Neon })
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
local function targetPillar(range)
	local o, d = aimRay()
	local root = myRoot()
	local r = Workspace:Raycast(o, d * (range + 40), excl())
	local p = r and pillarUnder(r.Position + Vector3.new(0, 0.5, 0))
	if p then return p end
	if not root then return nil end
	local under = pillarUnder(root.Position)
	local f = unitFlat(d)
	local best, bs = nil, math.huge
	for _, q in ipairs(pillars()) do
		if not under or q.model ~= under.model then
			local to = flat(q.center - root.Position)
			local dd = to.Magnitude
			if dd > q.r * 0.6 and dd <= range then
				local dot = to.Unit:Dot(f)
				if dot > 0.8 then local s = dd * (1 + (1 - dot) * 7) if s < bs then best, bs = q, s end end
			end
		end
	end
	return best or under
end
local function aimedRival(range)
	local o, d = aimRay()
	local best, bs = nil, math.huge
	local cands = {}
	for _, pl in ipairs(Players:GetPlayers()) do if pl ~= player and pl.Character then table.insert(cands, pl.Character) end end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then for _, m in ipairs(bots:GetChildren()) do if m:IsA("Model") then table.insert(cands, m) end end end
	for _, m in ipairs(cands) do
		local r = rootOf(m)
		local hum = m:FindFirstChildOfClass("Humanoid")
		if r and hum and hum.Health > 0 then
			local v = r.Position - o
			local along = v:Dot(d)
			if along > 2 and along < range + 20 then
				local perp = (v - d * along).Magnitude
				if perp <= 3.5 + along * 0.06 then
					local s = perp / math.max(along, 1) + along * 0.0015
					if s < bs then best, bs = m, s end
				end
			end
		end
	end
	return best
end
local AIM = {}
AIM.b1_boom=function(c,root)
 local _,d=aimRay();local f=unitFlat(d,unitFlat(root.CFrame.LookVector))
 local side=Vector3.new(-f.Z,0,f.X)
 local head=player.Character and player.Character:FindFirstChild("Head")
 local hp=head and head.Position or root.Position+Vector3.new(0,1.5,0)
 local start=hp+f*1.5-Vector3.new(0,.6,0)
 local out=c.def.lab.out;local dy=math.clamp(d.Y,-.35,.35)*out
 local i=1
 local points={start}
 for k=1,32 do
  local wave=math.sin(math.pi*k/32)
  local q=start+f*(out*wave)+side*(out*.18*wave*wave)+Vector3.new(0,dy*wave,0)
  table.insert(points,q)
  if not Line.on()then prevPart(i,{Shape=Enum.PartType.Ball,Size=Vector3.new(.2,.2,.2),CFrame=CFrame.new(q),Color=WHITE,Transparency=.2+.4*k/32});i+=1 end
 end
 if Line.on()then Line.draw("boomerang",points,WHITE)end
 hidePrev(i)
end
AIM.b1_spin = function(c, root)
	local p = targetPillar(c.def.lab.range)
	if p then circle(1, p.center, math.max(4, p.r - 0.5), CYAN, 28, 0.3) hidePrev(29) end
end
local SwapRule = nil
pcall(function() SwapRule = require(IS:WaitForChild("B1SwapRule", 10)) end)
AIM.b1_swap = function(c, root)
	if not SwapRule then return end
	-- Nov 11: the SAME rule the server uses (B1SwapRule): range, line of sight, shield, water. Blue ring = you will swap with them;
	-- a small grey ring = you are aiming at them but the server would refuse (shielded / over the water).
	local o, d = aimRay()
	local prm = excl()
	local e, why, cand = SwapRule.pick(o, d, c.def.lab.range, { exclude = player.Character, waterY = SwapRule.waterY(), myY = root.Position.Y,
		raycast = function(from, v) return Workspace:Raycast(from, v, prm) end })
	local r = e and e.root
	if r then circle(1, r.Position - Vector3.new(0, 2.9, 0), 2.6, AimFeel.on() and WHITE or BLUE, 16, 0.2) hidePrev(17)
	elseif cand and cand.root and (why == "shielded" or why == "water") then circle(1, cand.root.Position - Vector3.new(0, 2.9, 0), 1.6, C(154, 168, 191), 12, 0.45) hidePrev(13) end
end
AIM.b1_jack = function(c, root)
	local _, d = aimRay()
	local look = unitFlat(d, unitFlat(root.CFrame.LookVector))
	local g = Workspace:Raycast(root.Position + look * c.def.lab.ahead + Vector3.new(0, 2, 0), Vector3.new(0, -14, 0), excl())
	if g then circle(1, g.Position, 1.6, C(255, 196, 64), 12, 0.25) circle(13, g.Position, c.def.lab.trigger, WHITE, 24, 0.7) hidePrev(37) end
end
AIM.b1_popper = function(c, root)
	local _, d = aimRay()
	local look = unitFlat(d, unitFlat(root.CFrame.LookVector))
	local base = root.Position - Vector3.new(0, 2.85, 0)
	local R = c.def.lab.range
	local half = math.acos(c.def.lab.dot)
	local i = 1
	for k = 0, 8 do
		local a = -half + (2 * half) * k / 8
		local dir = CFrame.fromAxisAngle(Vector3.yAxis, a):VectorToWorldSpace(look)
		local q = base + dir * R
		prevPart(i, { Shape = Enum.PartType.Ball, Size = Vector3.new(0.5, 0.5, 0.5), CFrame = CFrame.new(q + Vector3.new(0, 0.2, 0)), Color = PURPLE, Transparency = 0.3 })
		i += 1
	end
	hidePrev(i)
end

local function send(c, extra)
	local origin, dir = aimRay()
	local root = myRoot()
	local a = { phase = "release", dir = dir, origin = origin, pos = root and root.Position or nil }
	if extra then for k, v in pairs(extra) do a[k] = v end end
	BC.stats.sent += 1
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
   Line.hide("boomerang");
		end,
		aim = function(c, root, ok)
			local f = AIM[mech]
			if f and ok then prev.shownAt = now() pcall(f, c, root) end
		end,
		equip = function() end,
		unequip = function() Line.hide("boomerang"); hidePrev(1) end,
	}
end
local function hnd(c) local ok, h = pcall(api.handleOf, c.tool) return ok and h or nil end
hook("b1_pillow", function(c) sound("Whoosh", hnd(c), 0.8, 1.25) end)
hook("b1_snow", function(c) sound("Throw", hnd(c), 0.8, 1.2) end)
hook("b1_boom", function(c) sound("Whoosh", hnd(c), 0.9, 0.9) end)
hook("b1_hammer", function(c) sound("Squeak", hnd(c), 0.6, 1.3) sound("Whoosh", hnd(c), 0.8, 0.7) end)
hook("b1_popper", function(c) end)
hook("b1_spin", function(c) sound("Pickup", hnd(c), 0.8, 0.9) end)
hook("b1_jack", function(c) sound("Pickup", hnd(c), 0.8, 1.1) end)
hook("b1_bolt", function(c) sound("Thunder", hnd(c), 0.5, 1.4) end)
hook("b1_mirror", function(c) sound("ShieldUp", hnd(c), 1.0, 1.2) end)
hook("b1_metal", function(c) sound("Pan", hnd(c), 0.7, 0.7) end)
hook("b1_star", function(c) sound("PowerUp", hnd(c), 1.0, 1.15) end)
hook("b1_swap", function(c) sound("Warp", hnd(c), 0.6, 1.3) end)

-- ===================== effects (server -> everyone) =====================
local H = {}
H.b1refuse = function(text)
	BC.lastRefuse = text
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then return end
	local g = pg:FindFirstChild("N9Toast") or pg:FindFirstChild("B1Toast")
	if not g then
		g = Instance.new("ScreenGui") g.Name = "B1Toast" g.ResetOnSpawn = false g.DisplayOrder = 60 g.IgnoreGuiInset = true g.Parent = pg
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
	BC.toastTok = tok
	task.delay(1.3, function() if BC.toastTok == tok then f.Visible = false end end)
	sound("Squeak", nil, 0.5, 0.8)
end

-- the melee swing: a soft arc in the item's colour in front of the swinger (Pillow feathers / Hammer stars)
H.b1swing = function(id, char, look, target)
	local r = rootOf(char)
	if not r then return end
	look = typeof(look) == "Vector3" and look or unitFlat(r.CFrame.LookVector)
	local p = r.Position + look * 4 + Vector3.new(0, 0.6, 0)
	local col = COL[id] or WHITE
	if id == "B1SqueakyHammer" then
		sound("Squeak", r, 1.0, target and 0.9 or 1.2)
		task.delay(0.22, function()
			ring(p - Vector3.new(0, 3.2, 0), PINK, 1, 7, 0.3, nil, 0.4)
			burst(p - Vector3.new(0, 2.5, 0), { tex = TEX.glow, c1 = WHITE, c2 = GOLD, n = 14, speed = 30, life = 0.35, s0 = 1.1, spread = 70 })
			if target then shake(isMe(char) and 3 or 0, 0.2) end
		end)
	else
		sound("Whoosh", r, 0.7, 1.3)
		burst(p, { tex = TEX.smoke or TEX.glow, c1 = WHITE, c2 = col, n = target and 14 or 6, speed = 18, life = 0.55, s0 = 0.9, s1 = 0.2, light = 0.1, spread = 60, accel = Vector3.new(0, -6, 0) })
	end
	if not target and not isMe(char) then return end
end

-- SNOWBALLS: a white ball on the server's arc, a soft trail, a snow burst at the end
local balls = {}
H.b1ball = function(id, n, char, start, vel, G, maxT)
	local col = COL[id] or WHITE
	local b = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.1, 1.1, 1.1), CFrame = CFrame.new(start), Color = WHITE })
	local a0 = Instance.new("Attachment") a0.Position = Vector3.new(0, 0.35, 0) a0.Parent = b
	local a1 = Instance.new("Attachment") a1.Position = Vector3.new(0, -0.35, 0) a1.Parent = b
	local tr = Instance.new("Trail") tr.Attachment0 = a0 tr.Attachment1 = a1 tr.Lifetime = 0.25 tr.Color = ColorSequence.new(WHITE, col)
	tr.Transparency = NS(0.3, 1) tr.LightEmission = 0.4 tr.FaceCamera = true tr.Parent = b
	local t0 = now()
	local st = { part = b }
	balls[n] = st
	st.cn = RunService.RenderStepped:Connect(function()
		local t = now() - t0
		if t > maxT + 0.2 or not b.Parent then st.cn:Disconnect() if b.Parent then b:Destroy() end balls[n] = nil return end
		b.CFrame = CFrame.new(start + vel * t - Vector3.new(0, 0.5 * G * t * t, 0))
	end)
end
H.b1ballEnd = function(id, n, pos, model)
	local st = balls[n]
	if st then if st.cn then st.cn:Disconnect() end if st.part and st.part.Parent then st.part:Destroy() end balls[n] = nil end
	burst(pos, { tex = TEX.smoke or TEX.glow, c1 = WHITE, c2 = SKY, n = model and 18 or 10, speed = 22, life = 0.5, s0 = 1.2, s1 = 0.3, light = 0.15, accel = Vector3.new(0, -20, 0) })
	if not model then sound("SnowHit", pos, 0.6, 1.2) end
end

-- BOOMERANG: a spinning gold V along the server's path
local booms = {}
local function boomModel()
	local m = {}
	local function add(props, off) local p = P(props) table.insert(m, { p = p, off = off }) return p end
	for _, s in ipairs({ -1, 1 }) do
		add({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.7, 0.24, 2.3), Color = GOLD }, CFrame.Angles(0, s * math.rad(52), 0) * CFrame.new(0, 0, -1.0))
		add({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.64, 0.28, 0.58), Color = WHITE }, CFrame.Angles(0, s * math.rad(52), 0) * CFrame.new(0, 0, -2.0))
	end
	add({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.8, 0.26, 0.8), Color = GOLD }, CFrame.new())
	add({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.24, 0.3, 1.9), Color = NAVY }, CFrame.Angles(0, math.rad(52), 0) * CFrame.new(0, 0, -1.0))
	return m
end
local function boomPos(start, f, side, out, s)
	local k = math.sin(math.pi * s)
	return start + f * (out * k) + side * (out * 0.18 * k * k)
end
H.b1boom = function(n, char, start, f, side, out, T, dy)
	local m = boomModel()
	local t0 = now()
	local whir = 0
	local N12 = BC.n12fx()
	if N12 and m[5] and m[5].p then pcall(N12.boomTrail, m[5].p) end
	local st = { m = m }
	booms[n] = st
	st.cn = RunService.RenderStepped:Connect(function()
		local t = now() - t0
		local s = math.clamp(t / T, 0, 1)
		if s >= 1 or not m[1].p.Parent then
			st.cn:Disconnect() for _, e in ipairs(m) do e.p:Destroy() end booms[n] = nil
			local r = rootOf(char) if r then sound("Pickup", r, 0.6, 1.4) end
			return
		end
		local p = boomPos(start, f, side, out, s) + Vector3.new(0, (dy or 0) * math.sin(math.pi * s), 0)
		local cf = CFrame.new(p) * CFrame.Angles(0, t * 22, 0) * CFrame.Angles(math.rad(8), 0, 0)
		for _, e in ipairs(m) do e.p.CFrame = cf * e.off end
		if now() - whir > (N12 and 0.34 or 0.22) then whir = now() sound("Whoosh", p, N12 and 0.25 or 0.35, N12 and (1.25 + 0.5 * s) or 1.5) end
	end)
end
H.b1boomEnd = function(n)
 local st=booms[n];if not st then return end
 if st.cn then st.cn:Disconnect() end
 for _,e in ipairs(st.m) do e.p:Destroy() end
 booms[n]=nil
end

-- CONFETTI POPPER: a cone of confetti + a pop
H.b1pop = function(char, pos, look, range)
	local r = rootOf(char)
	local at = (r and r.Position or pos) + look * 2.2 + Vector3.new(0, 0.4, 0)
	sound("BubblePop", at, 1.4, 0.75) sound("Boom", at, 0.5, 1.6)
	burst(at, { cf = CFrame.lookAt(at, at + look), tex = TEX.glow, seq = CONFETTI, n = 46, speed = 60, life = 0.75, s0 = 0.7, s1 = 0.5, spread = 32, dir = Enum.NormalId.Front, light = 0.2, drag = 5, accel = Vector3.new(0, -14, 0) })
	burst(at, { cf = CFrame.lookAt(at, at + look), tex = TEX.streak or TEX.glow, c1 = WHITE, c2 = GOLD, n = 10, speed = 70, life = 0.25, s0 = 1.6, spread = 25, dir = Enum.NormalId.Front })
	ring(at, PURPLE, 0.8, 4.5, 0.25, CFrame.lookAt(at, at + look) * CFrame.Angles(math.rad(90), 0, 0), 0.25)
	light(at, PURPLE, 5, 16, 0.25)
	if isMe(char) then shake(2, 0.15) end
end

-- SPINNER: the sweeper bar on the pillar, spun from the server's clock so it matches the hits
local spins = {}
H.b1spin = function(model, center, R, a0, period, life, tStart)
	local parts = {}
	local function add(props, off) local p = P(props) table.insert(parts, { p = p, off = off }) return p end
	local L = R * 2 + 1
	add({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.6, 3.2, 3.2), Color = NAVY }, CFrame.new(0, 0.8, 0) * CFrame.Angles(0, 0, math.rad(90)))
	add({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 3.6, 3.6), Color = GOLD, Material = Enum.Material.Metal }, CFrame.new(0, 1.65, 0) * CFrame.Angles(0, 0, math.rad(90)))
	add({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.6, 1.6, 1.6), Color = GOLD }, CFrame.new(0, 2.0, 0))
	add({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(L, 1.3, 1.3), Color = WHITE }, CFrame.new(0, 1.2, 0))
	add({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(L * 0.8, 1.36, 1.36), Color = CYAN }, CFrame.new(0, 1.2, 0))
	for _, x in ipairs({ -1, 1 }) do
		add({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 1.6, 1.6), Color = GOLD }, CFrame.new(x * L / 2, 1.2, 0))
		add({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.4, 1.4, 1.4), Color = WHITE }, CFrame.new(x * (L / 2 + 0.4), 1.2, 0))
	end
	local base = CFrame.new(center)
	for _, e in ipairs(parts) do e.p.CFrame = base * e.off * CFrame.new(0, -4, 0) end
	sound("Pickup", center, 1.0, 0.7) sound("Swap", center, 0.6, 0.8)
	ring(center + Vector3.new(0, 0.2, 0), CYAN, 1, R, 0.4, nil, 0.4)
	local st = { parts = parts, model = model }
	table.insert(spins, st)
	-- Nov 11: follow the pillar's top part (it can slide with Closing Pillars or sink), like the server's sweep does
	local cap = model and (model:FindFirstChild("capital_geom") or model:FindFirstChild("capital_geom", true))
	local capOff = (cap and cap:IsA("BasePart")) and (center - cap.Position) or nil
	local tick0 = now()
	local whir = 0
	st.cn = RunService.RenderStepped:Connect(function()
		local age = Workspace:GetServerTimeNow() - (tStart or 0)
		if capOff and cap.Parent then center = cap.Position + capOff end
		if age > life or st.ended or not (model and model.Parent) then
			st.cn:Disconnect()
			for _, e in ipairs(parts) do tw(e.p, 0.3, { Transparency = 1, Size = e.p.Size * 0.6 }) Debris:AddItem(e.p, 0.35) end
			return
		end
		local ang = a0 + (age / period) * math.pi * 2
		local rise = math.clamp((now() - tick0) / 0.25, 0, 1)
		local cf = CFrame.new(center + Vector3.new(0, (rise - 1) * 4, 0))
		-- the server's bar points along (cos a, 0, sin a); a cylinder's length is its X axis
		local rot = CFrame.fromMatrix(Vector3.zero, Vector3.new(math.cos(ang), 0, math.sin(ang)), Vector3.yAxis)
		for i, e in ipairs(parts) do
			if i <= 3 then e.p.CFrame = cf * e.off else e.p.CFrame = cf * rot * e.off end
		end
		if now() - whir > period / 2 then whir = now() sound("Whoosh", center, 0.5, 0.75) end
	end)
end

-- JACK-IN-THE-BOX: the box is the server's; here the set-down puff, the pop (spring + a bouncy ball head) and the fade
H.b1jackSet = function(m, at)
	sound("Pickup", at, 0.9, 1.2)
	burst(at + Vector3.new(0, 0.4, 0), { tex = TEX.smoke or TEX.glow, c1 = PEARL, c2 = GOLD, n = 8, speed = 10, life = 0.5, s0 = 1.2, s1 = 0.3, light = 0.1 })
end
H.b1jackPop = function(m, at, victim)
	sound("Boing", at, 1.6, 0.9) sound("Squeak", at, 0.8, 1.3)
	local lid = m and m:FindFirstChild("Lid")
	if lid then tw(lid, 0.15, { CFrame = lid.CFrame * CFrame.new(0, 0.6, -1.2) * CFrame.Angles(math.rad(-80), 0, 0) }) end
	local top = at + Vector3.new(0, 2.7, 0)
	local coils = {}
	for k = 1, 5 do
		local c = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.28, 1.4, 1.4), CFrame = CFrame.new(top) * CFrame.Angles(0, 0, math.rad(90)), Color = GOLD, Material = Enum.Material.Metal })
		table.insert(coils, c)
		tw(c, 0.14, { CFrame = CFrame.new(top + Vector3.new(0, k * 0.75, 0)) * CFrame.Angles(0, 0, math.rad(90)) }, Enum.EasingStyle.Back)
	end
	local head = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(2.4, 2.4, 2.4), CFrame = CFrame.new(top), Color = PINK })
	local nose = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.9, 0.9, 0.9), CFrame = CFrame.new(top), Color = GOLD })
	tw(head, 0.14, { CFrame = CFrame.new(top + Vector3.new(0, 5, 0)) }, Enum.EasingStyle.Back)
	tw(nose, 0.14, { CFrame = CFrame.new(top + Vector3.new(0, 5, -1.1)) }, Enum.EasingStyle.Back)
	burst(top + Vector3.new(0, 2, 0), { tex = TEX.glow, seq = CONFETTI, n = 24, speed = 35, life = 0.6, s0 = 0.6, s1 = 0.4, light = 0.2, accel = Vector3.new(0, -16, 0) })
	ring(at + Vector3.new(0, 0.3, 0), C(255, 196, 64), 1, 7, 0.3, nil, 0.4)
	task.delay(0.8, function()
		for _, c in ipairs(coils) do tw(c, 0.3, { Transparency = 1 }) Debris:AddItem(c, 0.35) end
		tw(head, 0.3, { Transparency = 1 }) tw(nose, 0.3, { Transparency = 1 })
		Debris:AddItem(head, 0.35) Debris:AddItem(nose, 0.35)
	end)
end
H.b1jackGone = function(m, at)
	burst(at + Vector3.new(0, 1, 0), { tex = TEX.smoke or TEX.glow, c1 = PEARL, c2 = WHITE, n = 8, speed = 8, life = 0.5, s0 = 1.4, s1 = 0.3, light = 0.05 })
	if m then for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then tw(p, 0.25, { Transparency = 1 }) end end end
end

-- LIGHTNING: a warning ring under each target, then a bolt from the sky onto each
local function boltDown(top, bottom)
	local pts = { top }
	local n = 7
	for k = 1, n - 1 do
		local s = k / n
		local q = top:Lerp(bottom, s) + Vector3.new((math.random() - 0.5) * 3.5, 0, (math.random() - 0.5) * 3.5)
		table.insert(pts, q)
	end
	table.insert(pts, bottom)
	for k = 1, #pts - 1 do
		local a, b = pts[k], pts[k + 1]
		local len = (b - a).Magnitude
		local seg = P({ Size = Vector3.new(0.55, 0.55, len), CFrame = CFrame.lookAt((a + b) / 2, b), Color = YEL, Material = Enum.Material.Neon })
		local core = P({ Size = Vector3.new(0.22, 0.22, len), CFrame = CFrame.lookAt((a + b) / 2, b), Color = WHITE, Material = Enum.Material.Neon })
		tw(seg, 0.3, { Transparency = 1 }) tw(core, 0.3, { Transparency = 1 })
		Debris:AddItem(seg, 0.32) Debris:AddItem(core, 0.32)
	end
end
local function jumpCue(dur)
	-- over your own head while lightning is coming: jump to dodge it (only you see it)
	local ch = player.Character
	local head = ch and ch:FindFirstChild("Head")
	if not head then return end
	local bb = Instance.new("BillboardGui")
	bb.Name = "B1JumpCue" bb.Size = UDim2.fromOffset(150, 46) bb.StudsOffset = Vector3.new(0, 3.4, 0) bb.AlwaysOnTop = true
	bb.LightInfluence = 0 bb.ResetOnSpawn = false
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1) t.BackgroundTransparency = 1 t.Text = "JUMP!" t.TextScaled = true
	t.Font = Enum.Font.FredokaOne t.TextColor3 = YEL t.TextStrokeColor3 = NAVY t.TextStrokeTransparency = 0
	t.Parent = bb
	bb.Adornee = head
	bb.Parent = player:FindFirstChildOfClass("PlayerGui") or head
	tw(t, 0.18, { TextTransparency = 0 })
	task.delay(math.max(0.2, dur - 0.05), function() if bb.Parent then tw(t, 0.15, { TextTransparency = 1, TextStrokeTransparency = 1 }) Debris:AddItem(bb, 0.2) end end)
end
H.b1boltDodge = function(model)
	local r = rootOf(model)
	if not r then return end
	burst(r.Position - Vector3.new(0, 2.6, 0), { tex = TEX.glow, c1 = WHITE, c2 = YEL, n = 10, speed = 16, life = 0.35, s0 = 0.7, spread = 40 })
	sound("Zap", r, 0.5, 1.6)
end
H.b1boltWarn = function(char, models, delay, cue)
	local r0 = rootOf(char)
	if r0 then
		sound("Thunder", r0, 0.8, 1.1)
		burst(r0.Position + Vector3.new(0, 3, 0), { tex = TEX.glow, c1 = WHITE, c2 = YEL, n = 16, speed = 20, life = 0.4, s0 = 0.8 })
	end
	for _, m in ipairs(models or {}) do
		local r = rootOf(m)
		if r then
			local g = r.Position - Vector3.new(0, 2.9, 0)
			local rr = ring(g, YEL, 3.2, 1.2, delay or 0.55, nil, 0.25)
			rr.Transparency = 0.3
			if cue and isMe(m) then pcall(jumpCue, delay or 0.95) end
		end
	end
end
H.b1bolt = function(char, models)
	local cam = Workspace.CurrentCamera
	local nearMe = false
	for _, m in ipairs(models or {}) do
		local r = rootOf(m)
		if r then
			boltDown(r.Position + Vector3.new(math.random(-4, 4), 60, math.random(-4, 4)), r.Position)
			burst(r.Position, { tex = TEX.glow, c1 = WHITE, c2 = YEL, n = 18, speed = 40, life = 0.3, s0 = 1.2 })
			light(r.Position, YEL, 8, 26, 0.3)
			if isMe(m) then nearMe = true end
		end
	end
	sound("Thunder", cam and cam.CFrame.Position or nil, 1.0, 0.9)
	if nearMe then shake(4, 0.3) end
end

-- MIRROR: a shiny glass disc floating in front of you for the window; a flash + ring when a hit bounces back
local mirrors = setmetatable({}, { __mode = "k" })
H.b1mirror = function(char, dur)
	local r = rootOf(char)
	if not r then return end
	local old = mirrors[char]
	if old then for _, p in ipairs(old) do p:Destroy() end end
	local disc = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 5.6, 5.6), Color = C(205, 235, 255), Material = Enum.Material.Glass, Transparency = 0.35, Reflectance = 0.4 })
	local rim = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.14, 6.1, 6.1), Color = GOLD, Material = Enum.Material.Neon, Transparency = 0.2 })
	local bub = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(7.5, 7.5, 7.5), Color = SKY, Material = Enum.Material.ForceField, Transparency = 0.2 })
	mirrors[char] = { disc, rim, bub }
	sound("ShieldUp", r, 1.0, 1.25)
	local t0 = now()
	local cn
	cn = RunService.RenderStepped:Connect(function()
		local t = now() - t0
		if t > dur or not r.Parent or not disc.Parent then
			cn:Disconnect()
			for _, p in ipairs({ disc, rim, bub }) do if p.Parent then tw(p, 0.2, { Transparency = 1 }) Debris:AddItem(p, 0.25) end end
			return
		end
		local look = unitFlat(r.CFrame.LookVector)
		local at = r.Position + look * 2.6 + Vector3.new(0, 0.4, 0)
		local cf = CFrame.lookAt(at, at + look) * CFrame.Angles(0, math.rad(90), 0)
		disc.CFrame = cf rim.CFrame = cf * CFrame.new(-0.05, 0, 0)
		bub.CFrame = CFrame.new(r.Position)
		local k = 1 + 0.04 * math.sin(t * 14)
		bub.Size = Vector3.new(7.5, 7.5, 7.5) * k
	end)
end
H.b1reflect = function(model, pos, attacker, attackerPos)
	local r = rootOf(model)
	local p = r and r.Position or pos
	if typeof(p) ~= "Vector3" then return end
	sound("ShieldBlock", p, 1.4, 1.2) sound("Warp", p, 0.8, 1.4) sound("Pow", p, 0.9, 1.1)
	burst(p, { tex = TEX.glow, c1 = WHITE, c2 = SKY, n = 30, speed = 55, life = 0.35, s0 = 1.3 })
	ring(p, WHITE, 1, 9, 0.25, nil, 0.3)
	ring(p, SKY, 0.8, 7, 0.35, nil, 0.5)
	light(p, SKY, 8, 26, 0.3)
	if typeof(attackerPos) == "Vector3" then
		local len = (attackerPos - p).Magnitude
		if len > 1 and len < 120 then
			local beam = P({ Size = Vector3.new(0.4, 0.4, len), CFrame = CFrame.lookAt((p + attackerPos) / 2, attackerPos), Color = SKY, Material = Enum.Material.Neon })
			tw(beam, 0.25, { Transparency = 1, Size = Vector3.new(0.1, 0.1, len) })
			Debris:AddItem(beam, 0.3)
		end
	end
	if isMe(model) then shake(2.5, 0.2) end
end

-- METAL BOX: a shiny silver look + a clang; SUPER STAR: a pulsing gold glow, sparkles and a gold trail
H.b1metal = function(char, dur)
	local r = rootOf(char)
	glow(char, "Metal", C(205, 214, 228), WHITE, dur, false)
	if r then
		sound("Pan", r, 1.2, 0.6) sound("ShieldUp", r, 0.7, 0.7)
		burst(r.Position, { tex = TEX.glow, c1 = WHITE, c2 = C(200, 208, 220), n = 20, speed = 25, life = 0.45, s0 = 1 })
		ring(r.Position - Vector3.new(0, 2.8, 0), C(200, 208, 220), 1, 6, 0.3, nil, 0.4)
	end
end
H.b1star = function(char, dur)
	local r = rootOf(char)
	glow(char, "Star", GOLD, C(255, 240, 180), dur, true)
	if not r then return end
	sound("PowerUp", r, 1.2, 1.15) sound("Boing", r, 0.6, 1.5)
	ring(r.Position - Vector3.new(0, 2.8, 0), GOLD, 1, 8, 0.35, nil, 0.5)
	local a = Instance.new("Attachment") a.Name = "B1StarFX" a.Parent = r
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = TEX.glow or "" pe.Color = ColorSequence.new(WHITE, GOLD) pe.LightEmission = 0.8 pe.LightInfluence = 0
	pe.Size = NS(0.7, 0) pe.Transparency = NS(0.1, 1) pe.Lifetime = NumberRange.new(0.4, 0.7) pe.Speed = NumberRange.new(4, 9)
	pe.SpreadAngle = Vector2.new(180, 180) pe.Rate = low() and 10 or 28 pe.Parent = a
	local a0 = Instance.new("Attachment") a0.Position = Vector3.new(0, 1.2, 0) a0.Parent = r
	local a1 = Instance.new("Attachment") a1.Position = Vector3.new(0, -1.2, 0) a1.Parent = r
	local tr = Instance.new("Trail") tr.Attachment0 = a0 tr.Attachment1 = a1 tr.Color = ColorSequence.new(C(255, 240, 180), GOLD)
	tr.Transparency = NS(0.3, 1) tr.Lifetime = 0.35 tr.LightEmission = 0.7 tr.FaceCamera = true tr.Parent = a
	task.delay(dur, function() pe.Enabled = false tr.Enabled = false Debris:AddItem(a, 1) Debris:AddItem(a0, 1) Debris:AddItem(a1, 1) end)
end

-- SWAP: a blue swirl at both spots, a beam between them, then a flash where each one lands
H.b1swapMiss = function(char, origin, dir)
	local r = rootOf(char)
	if r then sound("Warp", r, 0.4, 0.8) end
end
H.b1swapBlock = function(model, pos)
	burst(pos, { tex = TEX.glow, c1 = C(140, 210, 255), c2 = WHITE, n = 18, speed = 30, life = 0.35 })
	ring(pos, C(140, 210, 255), 1, 6, 0.25)
	sound("ShieldBlock", pos, 1.0, 1.0)
end
H.b1swapGo = function(a, b, pa, pb)
	sound("Warp", pa, 1.0, 1.1) sound("Warp", pb, 1.0, 1.1)
	local N12 = BC.n12fx()
	if N12 and pcall(N12.swapGo, pa, pb) then return end
	for _, p in ipairs({ pa, pb }) do
		if typeof(p) == "Vector3" then
			local g = p - Vector3.new(0, 2.8, 0)
			ring(g, BLUE, 4, 0.5, 0.18, nil, 0.4)
			ring(g + Vector3.new(0, 0.2, 0), WHITE, 3, 0.3, 0.18, nil, 0.25)
			burst(p, { tex = TEX.glow, c1 = WHITE, c2 = BLUE, n = 16, speed = 18, life = 0.3, s0 = 1, spread = 180 })
		end
	end
	if typeof(pa) == "Vector3" and typeof(pb) == "Vector3" then
		local len = (pb - pa).Magnitude
		if len > 1 and len < 200 then
			local beam = P({ Size = Vector3.new(0.5, 0.5, len), CFrame = CFrame.lookAt((pa + pb) / 2, pb), Color = BLUE, Material = Enum.Material.Neon, Transparency = 0.2 })
			tw(beam, 0.25, { Transparency = 1, Size = Vector3.new(0.1, 0.1, len) })
			Debris:AddItem(beam, 0.3)
		end
	end
end
H.b1swapped = function(a, b, pa, pb)
	local N12 = BC.n12fx()
	if N12 and pcall(N12.swapped, a, b, pa, pb) then
		if isMe(a) or isMe(b) then shake(2, 0.2) sound("Swap", nil, 0.8, 1.2) end
		return
	end
	for _, p in ipairs({ pa, pb }) do
		if typeof(p) == "Vector3" then
			ring(p - Vector3.new(0, 2.8, 0), BLUE, 0.5, 5, 0.3, nil, 0.4)
			burst(p, { tex = TEX.glow, c1 = WHITE, c2 = BLUE, n = 20, speed = 30, life = 0.35, s0 = 1.1 })
			light(p, BLUE, 6, 20, 0.3)
		end
	end
	if isMe(a) or isMe(b) then shake(2, 0.2) sound("Swap", nil, 0.8, 1.2) end
end
H.b1spinEnd = function(model)
	for _, st in ipairs(spins) do if st.model == model then st.ended = true end end
end
H.b1swingMiss = function(id, char, look)
	local r = rootOf(char)
	if not r then return end
	look = typeof(look) == "Vector3" and look or unitFlat(r.CFrame.LookVector)
	local p = r.Position + look * 4 - Vector3.new(0, 2.4, 0)
	sound("Whoosh", r, 0.6, 0.8)
	burst(p, { tex = TEX.smoke or TEX.glow, c1 = WHITE, c2 = PEARL, n = 5, speed = 10, life = 0.4, s0 = 0.8, s1 = 0.2, light = 0.05, spread = 50 })
end
H.b1clear = function()
 for n,st in pairs(balls) do if st.cn then st.cn:Disconnect() end;if st.part then st.part:Destroy() end;balls[n]=nil end
 for n in pairs(booms) do H.b1boomEnd(n) end
	for _, st in ipairs(spins) do if st.cn then st.cn:Disconnect() end for _, e in ipairs(st.parts) do e.p:Destroy() end end
	table.clear(spins)
end

fxEv.OnClientEvent:Connect(function(kind, ...)
	local f = H[kind]
	if f then
		BC.stats.fx[kind] = (BC.stats.fx[kind] or 0) + 1
		local ok, err = pcall(f, ...)
		if not ok then warn("[B1Client] " .. tostring(kind) .. ": " .. tostring(err)) end
	end
end)

-- every batch-1 hit: the Nov 9 hit effect (flash, burst, streak, Pow) already plays; add the item's colour + its own sound on top
if n9Ev then
	n9Ev.OnClientEvent:Connect(function(kind, id, model, pos, ownerId, dir, power)
		if kind ~= "n9hit" or type(id) ~= "string" or not COL[id] then return end
		BC.stats.hits += 1
		local ok, err = pcall(function()
			local r = rootOf(model)
			local p = r and r.Position or pos
			if typeof(p) ~= "Vector3" then return end
			local col = COL[id]
			local sig = SIG[id]
			if sig then sound(sig[1], p, sig[2], sig[3]) end
			if id == "B1ConfettiPopper" or id == "B1JackBox" then
				burst(p, { tex = TEX.glow, seq = CONFETTI, n = 18, speed = 30, life = 0.6, s0 = 0.6, s1 = 0.4, light = 0.2, accel = Vector3.new(0, -16, 0) })
			elseif id == "B1Pillow" then
				burst(p, { tex = TEX.smoke or TEX.glow, c1 = WHITE, c2 = PEARL, n = 14, speed = 14, life = 0.9, s0 = 0.5, s1 = 0.3, light = 0.05, drag = 4, accel = Vector3.new(0, -3, 0) })
			elseif id == "B1Snowballs" then
				burst(p, { tex = TEX.smoke or TEX.glow, c1 = WHITE, c2 = SKY, n = 14, speed = 24, life = 0.5, s0 = 1.1, s1 = 0.3, light = 0.1, accel = Vector3.new(0, -20, 0) })
			else
				burst(p, { tex = TEX.glow, c1 = WHITE, c2 = col, n = 12, speed = 35, life = 0.35, s0 = 0.9 })
			end
		end)
		if not ok then warn("[B1Client] hit: " .. tostring(err)) end
	end)
end
return nil
````

