-- PillarItemsNov12Client (assistant, Nov 12 2026 overnight, SOP Test, helper NEW-D). The client side of ExtraDefs_Nov12 (server SSS.PillarItemsNov12Server):
--   Warp Pearl : the aim preview (the server's own throw maths: dots along the arc, a ring where you will land, grey when it will fizzle),
--                the pearl in flight (everyone sees it), the blink (a streak from where you were to where you land) and the arrival pop.
--   Rocket Ride: the firework under the rider's feet (everyone sees it), the rider's own flight (this client flies its own body, like
--                Big Gust / N9.fly: move stick / WASD steers at a gentle turn rate, the flight is flat, Jump hops off with a short glide),
--                the fuel bar, and the pop when it ends. The ram's hit feedback is the server's confirmed hit (Nov9ItemsFX n9hit + n12rideEnd).
-- Every sequence: input -> windup (throw / hop-on clip) -> release -> travel -> impact or miss -> recovery -> cleanup (round end, death,
-- unequip and the server's end all clean up; nothing loops after it). Low Detail -> fewer particles (LabFX). Existing sounds only.
-- SWITCH: ReplicatedStorage.NewItemsNov12 (BoolValue). false = nothing here runs.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer

local sw = RS:WaitForChild("NewItemsNov12", 30)
local function on() return sw ~= nil and sw:IsA("BoolValue") and sw.Value == true end
if not on() then return nil end
local IS = RS:WaitForChild("ItemSystem")
local FX = require(IS:WaitForChild("LabFX"))
local Defs = require(IS:WaitForChild("ItemDefs"))
local Lab
for _ = 1, 600 do
	Lab = _G.SOPLabClient
	if Lab and Lab.api and Lab.api.send and Lab.ext then break end
	task.wait(0.1)
end
if not (Lab and Lab.api and Lab.api.send and Lab.ext) then warn("[N12Client] LabItemsClient is not running") return nil end
local api = Lab.api
local fxEv = RS:WaitForChild("N12ItemsFX", 60)
local actEv = RS:WaitForChild("N12ItemsAct", 60)
if not (fxEv and actEv) then warn("[N12Client] no N12 remotes") return nil end
local Sh = require(RS:WaitForChild("R11CShared"))

local N = { stats = { sent = 0, fx = {}, rides = 0, pearls = 0 } }
_G.SOPItemsNov12Client = N
local C = Color3.fromRGB
local WHITE, NAVY, PEARL = Color3.new(1, 1, 1), C(30, 42, 74), C(243, 246, 251)
local VIOLET, LILAC, PINK, GOLD, RED, SKY, GREY = C(140, 110, 255), C(205, 190, 255), C(255, 120, 190), C(255, 205, 80), C(255, 77, 109), C(150, 220, 255), C(150, 150, 165)
local TEX = FX.TEX or {}
local function now() return os.clock() end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude > 0.05 then return f.Unit end return fb or Vector3.new(0, 0, -1) end
local function low() return FX.lowFx and FX.lowFx() or false end
local function rootOf(m) return m and m:FindFirstChild("HumanoidRootPart") end
local function myRoot() return rootOf(player.Character) end
local function isMe(m) return m ~= nil and m == player.Character end
local function sound(name, at, vol, pitch, len) local ok, s = pcall(FX.sound, name, at, vol, pitch, len) return ok and s or nil end
local function shake(mag, dur) pcall(FX.shake, mag, dur) end
local function tw(o, t, props, style, dir)
	local x = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	x:Play()
	return x
end
local function fxFolder()
	local g = Workspace:FindFirstChild("N12FX")
	if not g then g = Instance.new("Folder") g.Name = "N12FX" g.Parent = Workspace end
	return g
end
local function P(props)
	local p = Instance.new("Part")
	p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do if k ~= "Parent" then p[k] = v end end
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
	pe.LightEmission = o.light or 0.35
	pe.LightInfluence = 0
	pe.Size = NS(o.s0 or 1, o.s1 or 0)
	pe.Transparency = NS(o.t0 or 0, 1)
	local life = o.life or 0.5
	pe.Lifetime = NumberRange.new(life * 0.7, life * 1.3)
	local sp = o.speed or 30
	pe.Speed = NumberRange.new(math.min(sp * 0.45, sp), math.max(sp * 0.45, sp)) -- (a negative speed = an implode; the range must stay min<=max)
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
-- a flat ring that grows and fades (cylinder on its side), in plain colour (the arena has almost no bloom)
local function ring(pos, color, r0, r1, dur, cf, thick)
	local c = cf or CFrame.new(pos)
	local p = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(thick or 0.3, r0 * 2, r0 * 2), CFrame = c * CFrame.Angles(0, 0, math.rad(90)), Color = color, Transparency = 0.05, Material = Enum.Material.SmoothPlastic })
	tw(p, dur, { Size = Vector3.new((thick or 0.3) * 0.4, r1 * 2, r1 * 2), Transparency = 1 })
	Debris:AddItem(p, dur + 0.05)
	return p
end
local function flashModel(m, dur) pcall(FX.flash, m, WHITE, dur or 0.12) end
local function pop(pos, color, size, dur)
	local p = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(size * 0.35, size * 0.35, size * 0.35), CFrame = CFrame.new(pos), Color = color or WHITE, Material = Enum.Material.Neon, Transparency = 0 })
	tw(p, dur or 0.14, { Size = Vector3.new(size, size, size), Transparency = 1 })
	Debris:AddItem(p, (dur or 0.14) + 0.05)
end
-- a 4-point star flare (two thin crossed slabs that pop and shrink): the bbstudios "flash frame" shape, short so it never hides the body
local function star(pos, color, size, dur)
	local cam = Workspace.CurrentCamera
	local look = cam and CFrame.lookAt(pos, cam.CFrame.Position) or CFrame.new(pos)
	for _, rot in ipairs({ 0, 90 }) do
		local p = P({ Size = Vector3.new(size * 0.12, size, 0.05), CFrame = look * CFrame.Angles(0, 0, math.rad(rot + 45)), Color = color or WHITE, Material = Enum.Material.Neon, Transparency = 0 })
		tw(p, dur or 0.2, { Size = Vector3.new(0.02, size * 0.25, 0.02), Transparency = 1 })
		Debris:AddItem(p, (dur or 0.2) + 0.05)
	end
end
local function streak(a, b, color, w, dur)
	local d = (b - a).Magnitude
	if d < 0.5 then return end
	local p = P({ Size = Vector3.new(w or 0.5, w or 0.5, d), CFrame = CFrame.lookAt((a + b) / 2, b), Color = color, Material = Enum.Material.Neon, Transparency = 0.2 })
	tw(p, dur or 0.3, { Size = Vector3.new(0.05, 0.05, d), Transparency = 1 })
	Debris:AddItem(p, (dur or 0.3) + 0.05)
end
local function excl()
	local prm = RaycastParams.new()
	prm.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { fxFolder() }
	for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(ex, pl.Character) end end
	for _, n in ipairs({ "Bots", "LabFX", "MovementItems", "Nov9Items", "B1Items", "R11CItems", "R11CFX", "N12Items" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	prm.FilterDescendantsInstances = ex
	return prm
end
local function aimRay()
	if N.autoAim then -- SOP Test auto playtest only (owner/alt, keypad 9 x3): aim straight at the chosen spot
		local ch = player.Character local hd = ch and ch:FindFirstChild("Head")
		local o = (hd and hd.Position or Workspace.CurrentCamera.CFrame.Position) + Vector3.new(0, 1, 0)
		return o, (N.autoAim - o).Unit
	end
	local MC = _G.SOPMovementClient
	if MC and MC.aimRay then
		local ok, o, d = pcall(MC.aimRay)
		if ok and typeof(o) == "Vector3" and typeof(d) == "Vector3" then return o, d end
	end
	local cam = Workspace.CurrentCamera
	return cam.CFrame.Position, cam.CFrame.LookVector
end
local function pills() return Sh.pillarsFrom(Workspace:FindFirstChild("Arena")) end
local function pillAt(pos, slack) for _, p in ipairs(pills()) do if Sh.onTop(p, pos, slack or 0.5) then return p end end return nil end
local function insideTop(p, pos, inset)
	local ccf = p.cap.CFrame * CFrame.new(0, p.cap.Size.Y / 2, 0)
	local lp = ccf:PointToObjectSpace(pos)
	local lim = math.max(p.half - inset, 0.5)
	return (ccf * CFrame.new(math.clamp(lp.X, -lim, lim), 0, math.clamp(lp.Z, -lim, lim))).Position
end
local function ledgeOf(at, snapH)
	for _, p in ipairs(pills()) do
		local ccf = p.cap.CFrame * CFrame.new(0, p.cap.Size.Y / 2, 0)
		local lp = ccf:PointToObjectSpace(at)
		if lp.Y <= 0.2 and lp.Y >= -snapH and math.abs(lp.X) <= p.half + 1.2 and math.abs(lp.Z) <= p.half + 1.2 then return insideTop(p, at, 1.6) end
	end
	return nil
end
local function lib(name)
	local f = RS:FindFirstChild("NewItemsNov12Lib")
	local m = f and f:FindFirstChild(name)
	return m
end

-- ===================== toast + fuel bar (GUI text only, never on models) =====================
local function gui(name, order)
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then return nil end
	local g = pg:FindFirstChild(name)
	if not g then g = Instance.new("ScreenGui") g.Name = name g.ResetOnSpawn = false g.DisplayOrder = order g.IgnoreGuiInset = true g.Parent = pg end
	return g
end
local toastTok = 0
local function toast(text, color)
	N.lastToast = text
	local g = gui("N12Toast", 60)
	if not g then return end
	local l = g:FindFirstChild("T")
	if not l then
		l = Instance.new("TextLabel") l.Name = "T" l.AnchorPoint = Vector2.new(0.5, 0) l.Position = UDim2.fromScale(0.5, 0.16) l.Size = UDim2.fromScale(0.5, 0.06)
		l.BackgroundTransparency = 1 l.Font = Enum.Font.FredokaOne l.TextScaled = true l.TextColor3 = WHITE l.TextStrokeTransparency = 0.2 l.TextStrokeColor3 = NAVY
		l.Parent = g
	end
	l.Text = text
	l.TextColor3 = color or WHITE
	l.Visible = true
	toastTok += 1
	local tk = toastTok
	task.delay(1.6, function() if toastTok == tk then l.Visible = false end end)
end
local fuel = nil
local function fuelBar(show, frac)
	local g = gui("N12Fuel", 55)
	if not g then return end
	if not fuel or not fuel.bg.Parent then
		local bg = Instance.new("Frame") bg.Name = "Bar" bg.AnchorPoint = Vector2.new(0.5, 1) bg.Position = UDim2.fromScale(0.5, 0.3) bg.Size = UDim2.new(0.26, 0, 0, 18)
		bg.BackgroundColor3 = NAVY bg.BackgroundTransparency = 0.15 bg.BorderSizePixel = 0 bg.Parent = g
		local cr = Instance.new("UICorner") cr.CornerRadius = UDim.new(1, 0) cr.Parent = bg
		local st = Instance.new("UIStroke") st.Color = WHITE st.Thickness = 2 st.Transparency = 0.2 st.Parent = bg
		local fill = Instance.new("Frame") fill.Name = "Fill" fill.Size = UDim2.fromScale(1, 1) fill.BackgroundColor3 = WHITE fill.BorderSizePixel = 0 fill.Parent = bg
		local cr2 = Instance.new("UICorner") cr2.CornerRadius = UDim.new(1, 0) cr2.Parent = fill
		local gr = Instance.new("UIGradient") gr.Color = ColorSequence.new(RED, GOLD) gr.Parent = fill
		local lb = Instance.new("TextLabel") lb.Name = "L" lb.BackgroundTransparency = 1 lb.AnchorPoint = Vector2.new(0.5, 1) lb.Position = UDim2.new(0.5, 0, 0, -2) lb.Size = UDim2.new(1, 0, 0, 18)
		lb.Font = Enum.Font.FredokaOne lb.TextScaled = true lb.Text = "FUEL  ·  move to steer  ·  jump to hop off" lb.TextColor3 = WHITE lb.TextStrokeTransparency = 0.3 lb.TextStrokeColor3 = NAVY lb.Parent = bg
		fuel = { bg = bg, fill = fill }
	end
	fuel.bg.Visible = show
	if show then fuel.fill.Size = UDim2.fromScale(math.clamp(frac or 1, 0, 1), 1) end
end

-- ===================== aim previews (only the holder sees them) =====================
local prev = { parts = {}, shownAt = 0 }
local function prevPart(i, props)
	local p = prev.parts[i]
	if not (p and p.Parent) then
		p = P({ Name = "N12Prev", Transparency = 1, Size = Vector3.new(1, 1, 1), Material = Enum.Material.Neon })
		prev.parts[i] = p
	end
	for k, v in pairs(props) do p[k] = v end
	return p
end
local function hidePrev(from) for i = from or 1, #prev.parts do local p = prev.parts[i] if p then p.Transparency = 1 end end end
local function circle(startI, center, r, color, segs, transp)
	segs = segs or 20
	local seg = 2 * math.pi * r / segs
	for k = 1, segs do
		local a = (k - 0.5) / segs * math.pi * 2
		local q = center + Vector3.new(math.cos(a) * r, 0.15, math.sin(a) * r)
		prevPart(startI + k - 1, { Shape = Enum.PartType.Block, Size = Vector3.new(0.3, 0.12, seg * 0.62), CFrame = CFrame.lookAt(q, q + Vector3.new(-math.sin(a), 0, math.cos(a))), Color = color, Transparency = transp or 0.25 })
	end
	return startI + segs
end
RunService.Heartbeat:Connect(function() if now() - prev.shownAt > 0.2 then hidePrev(1) end end)
local function defOf(c) return c and c.def and c.def.lab or {} end
-- the pearl's path with the server's own maths (PillarItemsNov12Server.throwPearl + stepShots)
local function pearlPath(L, root)
	local o, d = aimRay()
	local ch = player.Character
	local head = ch and ch:FindFirstChild("Head")
	local hp = head and head.Position or (root.Position + Vector3.new(0, 1.5, 0))
	local range, speed, G = L.range or 85, L.speed or 95, L.grav or 55
	local aimPt = o + d * range
	local r = Workspace:Raycast(o, d * (range + 40), excl())
	if r then aimPt = r.Position end
	local start = hp + unitFlat(d) * 1.5
	local v = aimPt - start
	if v.Magnitude > range then v = v.Unit * range end
	if v.Magnitude < 1 then v = unitFlat(d) * 4 end
	local T = math.max(v.Magnitude / speed, 0.22)
	local vel = v / T + Vector3.new(0, 0.5 * G * T, 0)
	return start, vel, G, math.min(T + 1.4, 3.2)
end
N.pearlPath = pearlPath
local AIM = {}
AIM.n12_pearl = function(c, root)
	local L = defOf(c)
	local start, vel, G, maxT = pearlPath(L, root)
	local last, land, hitAt = start, nil, nil
	local pts = {}
	local wy = -1e9
	pcall(function() local PX = _G.SOPPillarExtrasClient local y = PX and PX.waterY and PX.waterY() if type(y) == "number" then wy = y end end)
	for k = 1, 40 do
		local t = maxT * k / 40
		local q = start + vel * t - Vector3.new(0, 0.5 * G * t * t, 0)
		local g = Workspace:Raycast(last, q - last, excl())
		if g then
			hitAt = g.Position
			if g.Normal.Y > 0.6 then local p = pillAt(g.Position + Vector3.new(0, 0.5, 0), 0.6) if p then land = insideTop(p, g.Position, 1.2) end end
			if not land then land = ledgeOf(g.Position, L.snap or 4) end
			break
		end
		if q.Y < wy - 1 then hitAt = q break end
		table.insert(pts, q)
		last = q
	end
	local col = land and VIOLET or GREY
	local i = 1
	for k, q in ipairs(pts) do
		if k % 2 == 0 then prevPart(i, { Shape = Enum.PartType.Ball, Size = Vector3.new(0.35, 0.35, 0.35), CFrame = CFrame.new(q), Color = col, Transparency = 0.3 }) i += 1 end
	end
	if land then
		i = circle(i, land, 1.3, VIOLET, 14, 0.15)
		i = circle(i, land, L.pop or 5.5, LILAC, 22, 0.55)
	elseif hitAt then
		i = circle(i, hitAt, 0.9, GREY, 10, 0.35)
	end
	hidePrev(i)
	N.pearlWillLand = land ~= nil
end

AIM.n12_fish = function(c, root)
	local L = defOf(c)
	local _, d = aimRay()
	local ch = player.Character
	local head = ch and ch:FindFirstChild("Head")
	local hp = head and head.Position or (root.Position + Vector3.new(0, 1.5, 0))
	local fwd = unitFlat(d, unitFlat(root.CFrame.LookVector))
	local start = hp + fwd * 2 + Vector3.new(0, 1.5, 0)
	local vel = fwd * (L.out or 16) + Vector3.new(0, L.up or 22, 0)
	local G = L.grav or 60
	local wy = 0
	pcall(function() local PX = _G.SOPPillarExtrasClient local y = PX and PX.waterY and PX.waterY() if type(y) == "number" then wy = y end end)
	local last, pts, hitAt, wet = start, {}, nil, false
	for k = 1, 48 do
		local t = 4 * k / 48
		local q = start + vel * t - Vector3.new(0, 0.5 * G * t * t, 0)
		local g = Workspace:Raycast(last, q - last, excl())
		if g and g.Normal.Y < 0.5 and g.Position.Y > wy then hitAt, wet = Vector3.new(g.Position.X, wy + 0.3, g.Position.Z) + flat(g.Normal).Unit * 0.7, true break end -- slides down the wall
		if g then hitAt = g.Position break end
		if q.Y <= wy + 0.3 then hitAt, wet = Vector3.new(q.X, wy + 0.3, q.Z), true break end
		table.insert(pts, q)
		last = q
	end
	local col = wet and C(63, 169, 245) or GREY
	local i = 1
	for k, q in ipairs(pts) do
		if k % 2 == 0 then prevPart(i, { Shape = Enum.PartType.Ball, Size = Vector3.new(0.3, 0.3, 0.3), CFrame = CFrame.new(q), Color = col, Transparency = 0.35 }) i += 1 end
	end
	if hitAt then i = circle(i, hitAt, wet and 1.6 or 0.9, col, 14, 0.2) end
	hidePrev(i)
end
local function send(c, extra)
	local origin, dir = aimRay()
	local root = myRoot()
	local a = { phase = "release", dir = dir, origin = origin, pos = root and root.Position or nil }
	if extra then for k, v in pairs(extra) do a[k] = v end end
	N.stats.sent += 1
	api.send(c.id, a)
end
local function hnd(c) local ok, h = pcall(api.handleOf, c.tool) return ok and h or nil end
local function hook(mech, onFire)
	Lab.ext[mech] = {
		fire = function(c)
			if not on() then return end
			local root = myRoot()
			if not root then return end
			pcall(api.playSwing, c)
			if onFire then pcall(onFire, c, root) end
			send(c)
		end,
		aim = function(c, root, ok)
			local f = AIM[mech]
			if f and ok and on() then prev.shownAt = now() pcall(f, c, root) end
		end,
		equip = function() end,
		unequip = function() hidePrev(1) end,
	}
end
hook("n12_pearl", function(c) sound("Throw", hnd(c), 0.8, 1.25) end)
hook("n12_ride", function(c) sound("Fuse", hnd(c), 0.6, 1.3, 0.6) end)
hook("n12_fish", function(c) sound("Throw", hnd(c), 0.7, 0.9) end)

-- ===================== FX handlers =====================
local H = {}
-- WARP PEARL in flight: everyone sees the pearl on the server's arc (same maths), with a short lilac trail
local pearls = {}
local function makePearl(at)
	local m = lib("PearlWorld")
	local p
	if m then
		p = m:Clone() p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CFrame = CFrame.new(at) p.Parent = fxFolder()
	else
		p = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(at), Color = VIOLET, Material = Enum.Material.SmoothPlastic })
	end
	local a0 = Instance.new("Attachment") a0.Position = Vector3.new(0, 0.3, 0) a0.Parent = p
	local a1 = Instance.new("Attachment") a1.Position = Vector3.new(0, -0.3, 0) a1.Parent = p
	local tr = Instance.new("Trail") tr.Attachment0 = a0 tr.Attachment1 = a1 tr.Lifetime = low() and 0.15 or 0.28 tr.Color = ColorSequence.new(WHITE, VIOLET)
	tr.Transparency = NS(0.1, 1) tr.WidthScale = NS(1, 0.2) tr.LightEmission = 0.3 tr.FaceCamera = true tr.Parent = p
	if not low() then
		local pe = Instance.new("ParticleEmitter") pe.Texture = TEX.star or TEX.glow or "" pe.Color = ColorSequence.new(WHITE, LILAC) pe.LightEmission = 0.3 pe.LightInfluence = 0
		pe.Size = NS(0.45, 0) pe.Lifetime = NumberRange.new(0.25, 0.4) pe.Rate = 18 pe.Speed = NumberRange.new(1, 3) pe.SpreadAngle = Vector2.new(180, 180) pe.Parent = a0
	end
	return p
end
H.n12pearl = function(id, char, start, vel, G, maxT)
	N.stats.pearls += 1
	local p = makePearl(start)
	local rec = { p = p, t0 = now(), start = start, vel = vel, G = G, maxT = maxT, char = char }
	pearls[id] = rec
	Debris:AddItem(p, maxT + 0.6)
	if char then
		local r = rootOf(char)
		if r then burst(start, { tex = TEX.glow, c1 = WHITE, c2 = LILAC, n = 6, speed = 8, life = 0.25, s0 = 0.6 }) end
	end
end
H.n12pearlEnd = function(id, char, at, ok, from, dest, ledge, pops)
	local rec = pearls[id]
	pearls[id] = nil
	if rec and rec.p.Parent then rec.p:Destroy() end
	if not ok then
		-- fizzle: a small dull puff where it ended, a soft pop, a word for the thrower only
		burst(at, { tex = TEX.smoke or TEX.glow, c1 = GREY, c2 = LILAC, n = 8, speed = 6, life = 0.6, s0 = 1.6, s1 = 2.4, light = 0, t0 = 0.3 })
		sound("BubblePop", at, 0.8, 0.7)
		if isMe(char) then toast("Pearl fizzled!", GREY) end
		return
	end
	-- the blink: where you left goes "in", a streak shows the way, the arrival pops "out" (flash frame -> star -> ring -> sparkles)
	if typeof(from) == "Vector3" then
		pop(from, LILAC, 4, 0.12)
		burst(from, { tex = TEX.glow, c1 = WHITE, c2 = VIOLET, n = 10, speed = -12, life = 0.25, s0 = 0.8 })
		if typeof(dest) == "Vector3" then streak(from, dest, LILAC, 0.6, 0.28) end
	end
	local feet = at + Vector3.new(0, 0.2, 0)
	if char then flashModel(char, 0.1) end
	star((typeof(dest) == "Vector3" and dest or feet + Vector3.new(0, 2.5, 0)), WHITE, 7, 0.18)
	ring(feet, WHITE, 1, 6, 0.22, nil, 0.25)
	ring(feet, VIOLET, 0.6, 4.6, 0.32, nil, 0.4)
	burst(feet, { tex = TEX.star or TEX.glow, c1 = WHITE, c2 = PINK, n = 14, speed = 22, life = 0.4, s0 = 0.9, spread = 70 })
	burst(feet, { tex = TEX.smoke or TEX.glow, c1 = PEARL, c2 = LILAC, n = 6, speed = 8, life = 0.55, s0 = 2, s1 = 3.5, light = 0, t0 = 0.4 })
	sound("Warp", feet, 1.0, 1.15)
	if (pops or 0) > 0 then sound("Boing", feet, 0.7, 1.3) end
	if isMe(char) then shake(2.2, 0.2) if ledge then toast("Ledge save!", LILAC) end end
end
H.n12tp = function(dest, face)
	local root = myRoot()
	if not (root and typeof(dest) == "Vector3") then return end
	for _, nm in ipairs({ "SOPItemKnock", "LabLeapBV", "N9Fly", "N12Ride", "N12RideGyro" }) do local o = root:FindFirstChild(nm) if o then o:Destroy() end end
	local f = unitFlat(typeof(face) == "Vector3" and face or root.CFrame.LookVector, unitFlat(root.CFrame.LookVector))
	root.CFrame = CFrame.lookAt(dest, dest + f)
	root.AssemblyLinearVelocity = Vector3.zero
end
RunService.RenderStepped:Connect(function()
	for id, r in pairs(pearls) do
		if not r.p.Parent then pearls[id] = nil
		else
			local t = math.min(now() - r.t0, r.maxT)
			local q = r.start + r.vel * t - Vector3.new(0, 0.5 * r.G * t * t, 0)
			r.p.CFrame = CFrame.new(q) * CFrame.Angles(t * 9, t * 6, 0)
		end
	end
end)

-- ROCKET RIDE: the firework under a rider's feet (everyone draws it), welded to the rider's root
local rockets = {} -- [char] = { model, sound, t0 }
local function buildRocket(root)
	local m = Instance.new("Model") m.Name = "N12Rocket"
	local base = root.CFrame * CFrame.new(0, -3.75, -0.4)
	local mesh = lib("RocketWorld")
	local parts = {}
	if mesh then
		local p = mesh:Clone() p.Anchored = false p.Massless = true p.CanCollide = false p.CanQuery = false p.CanTouch = false
		local off = mesh:GetAttribute("RideOffset") -- the mesh's own pose under the feet (set by the build)
		p.CFrame = base * (typeof(off) == "CFrame" and off or CFrame.new())
		p.Parent = m
		table.insert(parts, p)
	else
		local function mk(props) local p = Instance.new("Part") p.Anchored = false p.Massless = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false p.Material = Enum.Material.SmoothPlastic for k, v in pairs(props) do p[k] = v end p.Parent = m table.insert(parts, p) return p end
		mk({ Name = "Body", Shape = Enum.PartType.Cylinder, Size = Vector3.new(4.2, 1.5, 1.5), CFrame = base * CFrame.Angles(0, math.rad(90), 0), Color = RED })
		mk({ Name = "Band", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.7, 1.58, 1.58), CFrame = base * CFrame.Angles(0, math.rad(90), 0), Color = WHITE })
		mk({ Name = "Nose", Shape = Enum.PartType.Ball, Size = Vector3.new(1.5, 1.5, 1.5), CFrame = base * CFrame.new(0, 0, -2.1), Color = GOLD })
		for k = 0, 2 do
			local a = math.rad(k * 120)
			mk({ Name = "Fin" .. k, Size = Vector3.new(0.18, 0.9, 1.0), CFrame = base * CFrame.new(0, 0, 1.75) * CFrame.Angles(0, 0, a) * CFrame.new(0, 0.85, 0), Color = SKY })
		end
	end
	local main = parts[1]
	for _, p in ipairs(parts) do
		local w = Instance.new("WeldConstraint") w.Part0 = root w.Part1 = p w.Parent = p
	end
	-- the nozzle: a short flame trail + sparks, at the back of the rocket
	local nz = Instance.new("Attachment") nz.Name = "Nozzle" nz.Parent = main
	nz.WorldPosition = (base * CFrame.new(0, -0.2, 2.75)).Position
	local a2 = Instance.new("Attachment") a2.Parent = main a2.WorldPosition = (base * CFrame.new(0, 0.05, 2.75)).Position
	local a3 = Instance.new("Attachment") a3.Parent = main a3.WorldPosition = (base * CFrame.new(0, -0.45, 2.75)).Position
	local tr = Instance.new("Trail") tr.Attachment0 = a2 tr.Attachment1 = a3 tr.Lifetime = low() and 0.12 or 0.2 tr.Color = ColorSequence.new(WHITE, GOLD)
	tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) }) tr.WidthScale = NS(1, 0.1) tr.LightEmission = 0.3 tr.Parent = main
	local pe = Instance.new("ParticleEmitter") pe.Texture = TEX.star or TEX.glow or "" pe.Color = ColorSequence.new(WHITE, GOLD) pe.LightEmission = 0.4 pe.LightInfluence = 0
	pe.Size = NS(0.6, 0) pe.Lifetime = NumberRange.new(0.2, 0.35) pe.Rate = low() and 10 or 32 pe.Speed = NumberRange.new(6, 12) pe.SpreadAngle = Vector2.new(25, 25)
	pe.EmissionDirection = Enum.NormalId.Back pe.Parent = nz
	local sm = Instance.new("ParticleEmitter") sm.Texture = TEX.smoke or TEX.glow or "" sm.Color = ColorSequence.new(PEARL) sm.LightEmission = 0 sm.LightInfluence = 0.6
	sm.Size = NS(0.8, 2.4) sm.Transparency = NS(0.35, 1) sm.Lifetime = NumberRange.new(0.4, 0.7) sm.Rate = low() and 4 or 12 sm.Speed = NumberRange.new(1, 3) sm.Parent = nz
	m.Parent = fxFolder()
	return m, nz
end
local function rocketPop(char, why, pos)
	local r = rockets[char]
	rockets[char] = nil
	local at = pos
	if r then
		if r.snd then pcall(function() r.snd:Stop() r.snd:Destroy() end) end
		if r.model and r.model.Parent then
			local pp = r.model:FindFirstChildWhichIsA("BasePart")
			if pp then at = pp.Position end
			r.model:Destroy()
		end
	end
	if typeof(at) ~= "Vector3" then return end
	-- the pop: one flash frame, a confetti-colour burst and a ring; smaller when it just ran out of fuel
	local big = why == "crash" or why == "wall"
	pop(at, WHITE, big and 6 or 4, 0.12)
	star(at, WHITE, big and 9 or 6, 0.2)
	ring(at, GOLD, 1, big and 8 or 5.5, 0.28, CFrame.lookAt(at, at + Vector3.new(0, 1, 0)) * CFrame.Angles(math.rad(90), 0, 0), 0.35)
	local conf = ColorSequence.new({ ColorSequenceKeypoint.new(0, GOLD), ColorSequenceKeypoint.new(0.33, PINK), ColorSequenceKeypoint.new(0.66, SKY), ColorSequenceKeypoint.new(1, WHITE) })
	burst(at, { tex = TEX.star or TEX.glow, seq = conf, n = big and 26 or 16, speed = big and 34 or 22, life = 0.55, s0 = 1.0, accel = Vector3.new(0, -25, 0) })
	burst(at, { tex = TEX.smoke or TEX.glow, c1 = PEARL, c2 = GREY, n = 6, speed = 6, life = 0.7, s0 = 2, s1 = 4, light = 0, t0 = 0.35 })
	sound(big and "Boom" or "BubblePop", at, big and 0.55 or 0.9, big and 1.25 or 0.8, 2)
end
-- the rider's own flight (only on the rider's client)
local drive = nil
local function moveDir(hum)
	if N.autoSteer then local ok, v = pcall(N.autoSteer) if ok and typeof(v) == "Vector3" then return unitFlat(v) end end
	local md = hum.MoveDirection
	if md.Magnitude > 0.15 then return unitFlat(md) end
	local ok, mv = pcall(function()
		local pm = require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule"))
		return pm:GetControls():GetMoveVector()
	end)
	if ok and typeof(mv) == "Vector3" and mv.Magnitude > 0.15 then
		local cam = Workspace.CurrentCamera
		local f, r = unitFlat(cam.CFrame.LookVector), unitFlat(cam.CFrame.RightVector)
		return unitFlat(f * -mv.Z + r * mv.X)
	end
	return nil
end
local function stopDrive(why, back)
	local d = drive
	if not d then return end
	drive = nil
	for _, cn in ipairs(d.conns) do cn:Disconnect() end
	fuelBar(false)
	if d.track then pcall(function() d.track:Stop(0.15) end) end
	local root, hum = d.root, d.hum
	if root.Parent then
		for _, nm in ipairs({ "N12Ride", "N12RideGyro" }) do local o = root:FindFirstChild(nm) if o then o:Destroy() end end
		pcall(function() hum.PlatformStand = false hum:ChangeState(Enum.HumanoidStateType.Freefall) end)
		if root:FindFirstChild("SOPItemKnock") then return end -- a knock already owns the body
		if why == "crash" or why == "wall" then
			-- the follow-through: a small bounce back off what you hit
			local b = unitFlat(typeof(back) == "Vector3" and back or -d.heading)
			root.AssemblyLinearVelocity = b * 14 + Vector3.new(0, 24, 0)
		elseif why ~= "round" and why ~= "gone" then
			-- hop off: carry some speed forward, then a short glide (gravity eased for a moment)
			root.AssemblyLinearVelocity = d.heading * d.L.speed * 0.55 + Vector3.new(0, 12, 0)
			local att = Instance.new("Attachment") att.Name = "N12GlideAtt" att.Parent = root
			local vf = Instance.new("VectorForce") vf.Name = "N12Glide" vf.Attachment0 = att vf.RelativeTo = Enum.ActuatorRelativeTo.World vf.ApplyAtCenterOfMass = true
			vf.Force = Vector3.new(0, root.AssemblyMass * Workspace.Gravity * 0.55, 0) vf.Parent = root
			Debris:AddItem(vf, d.L.glide or 0.8) Debris:AddItem(att, (d.L.glide or 0.8) + 0.05)
		end
	end
end
N.stopDrive = stopDrive
local function startDrive(dur, heading, def)
	local char = player.Character
	local root, hum = rootOf(char), char and char:FindFirstChildOfClass("Humanoid")
	if not (root and hum) then return end
	stopDrive("replaced")
	local L = def and def.lab or { speed = 30, turn = 120, rise = 2.5, sink = 5, time = dur }
	local d = { root = root, hum = hum, t0 = now(), dur = dur, heading = unitFlat(heading, unitFlat(root.CFrame.LookVector)), L = L, conns = {}, sent = false }
	drive = d
	N.stats.rides += 1
	local bv = Instance.new("BodyVelocity") bv.Name = "N12Ride" bv.MaxForce = Vector3.new(1e5, 1e5, 1e5) bv.P = 1e4 bv.Velocity = d.heading * L.speed bv.Parent = root
	local bg = Instance.new("BodyGyro") bg.Name = "N12RideGyro" bg.MaxTorque = Vector3.new(4e5, 4e5, 4e5) bg.P = 2e4 bg.D = 500 bg.CFrame = CFrame.lookAt(root.Position, root.Position + d.heading) bg.Parent = root
	d.bv, d.bg = bv, bg
	pcall(function() hum.PlatformStand = true end)
	-- the stance: the ridden-board loop (feet planted, knees bent, arms out for balance)
	pcall(function()
		local anims = Defs.Anims and (hum.RigType == Enum.HumanoidRigType.R6 and Defs.Anims.R6 or Defs.Anims.R15) or nil
		local idv = anims and (anims.N12RocketRide or anims.N11BoardRide)
		local animator = hum:FindFirstChildOfClass("Animator")
		if idv and animator then
			local a = Instance.new("Animation") a.AnimationId = idv
			local t = animator:LoadAnimation(a) t.Priority = Enum.AnimationPriority.Action4 t.Looped = true t:Play(0.1)
			d.track = t
		end
	end)
	local function off(why)
		if drive ~= d then return end
		if not d.sent then d.sent = true pcall(function() actEv:FireServer("rideOff", why) end) end
		stopDrive(why, -d.heading)
	end
	table.insert(d.conns, UIS.JumpRequest:Connect(function() if now() - d.t0 > 0.2 then off("jump") end end))
	table.insert(d.conns, hum.Died:Connect(function() stopDrive("gone") end))
	table.insert(d.conns, RunService.Heartbeat:Connect(function(dt)
		if drive ~= d then return end
		if not root.Parent or not bv.Parent then stopDrive("gone") return end
		if root:FindFirstChild("SOPItemKnock") then off("knocked") return end
		local frozen = Workspace:GetAttribute("R11CFrozen") == true
		if frozen then d.t0 += dt bv.Velocity = Vector3.zero return end
		local t = now() - d.t0
		fuelBar(true, 1 - t / d.dur)
		if t >= d.dur then off("fuel") return end
		local want = moveDir(hum)
		if want then
			local ang = math.acos(math.clamp(d.heading:Dot(want), -1, 1))
			local maxA = math.rad(L.turn or 120) * dt
			if ang > 1e-3 then
				local k = math.min(1, maxA / ang)
				local h = d.heading:Lerp(want, k)
				if h.Magnitude < 0.05 then h = (d.heading + root.CFrame.RightVector * 0.2) end
				d.heading = unitFlat(h, d.heading)
			end
		end
		local vy = 0
		if t < 0.35 then vy = (L.rise or 2.5) / 0.35 elseif t > d.dur - 0.6 then vy = -(L.sink or 5) end
		-- a pillar edge just under the rocket: hop over it; a wall at body height: crash
		local prm = excl()
		local hiWall = Workspace:Raycast(root.Position, d.heading * 3.2, prm)
		if hiWall and hiWall.Normal.Y < 0.5 then off("wall") return end
		local loWall = Workspace:Raycast(root.Position - Vector3.new(0, 3.4, 0), d.heading * 3.4, prm)
		if loWall then vy = math.max(vy, 14) end
		bv.Velocity = d.heading * (L.speed or 30) + Vector3.new(0, vy, 0)
		bg.CFrame = CFrame.lookAt(root.Position, root.Position + d.heading)
	end))
	toast("Steer with move! Jump to hop off", GOLD)
end
H.n12rideStart = function(char, dur, heading)
	local root = rootOf(char)
	if not root then return end
	if rockets[char] then rocketPop(char, "replaced", nil) end
	local m, nz = buildRocket(root)
	local snd = sound("Rocket", nz, 0.55, 1.15, dur + 0.6)
	rockets[char] = { model = m, snd = snd, t0 = now() }
	Debris:AddItem(m, dur + 2) -- safety: never outlives its ride
	burst(root.Position - Vector3.new(0, 3, 0), { tex = TEX.smoke or TEX.glow, c1 = PEARL, c2 = GOLD, n = 10, speed = 14, life = 0.45, s0 = 1.4, s1 = 2.4, light = 0, spread = 80 })
	ring(root.Position - Vector3.new(0, 2.9, 0), GOLD, 0.8, 4.5, 0.25, nil, 0.3)
	sound("Whoosh", root, 0.8, 0.85)
	if isMe(char) then
		local def = Defs.Items and Defs.Items.N12_RocketRide
		startDrive(dur, heading, def)
		shake(1.6, 0.2)
	end
end
H.n12rideOff = function(why, back)
	if drive then
		drive.sent = true
		stopDrive(why, back)
	end
end
H.n12rideEnd = function(char, why, pos, victim)
	rocketPop(char, why, pos)
	if isMe(char) and drive then drive.sent = true stopDrive(why, nil) end
	if why == "crash" then
		-- the ram: the server's confirmed hit (the victim's flash / burst / sound ride Nov9ItemsFX n9hit); here the rider's side of it
		if isMe(char) then
			shake(3.5, 0.25)
			local hum = char:FindFirstChildOfClass("Humanoid")
			pcall(FX.hitstop, hum, 0.08)
		end
		if typeof(pos) == "Vector3" and victim then
			local vr = rootOf(victim)
			if vr then
				local dir = unitFlat(vr.Position - pos)
				burst(vr.Position, { cf = CFrame.lookAt(vr.Position, vr.Position + dir), tex = TEX.streak or TEX.glow, c1 = WHITE, c2 = GOLD, n = 14, speed = 60, life = 0.3, s0 = 1.6, spread = 25, dir = Enum.NormalId.Front })
			end
		end
	end
end
H.n12refuse = function(text) toast(text or "Not now!", C(255, 140, 140)) sound("Squeak", myRoot(), 0.4, 0.8) end

-- FISHING ROD: everyone sees the bobber fly on the server's arc with a line back to the rod tip, splash, bob, "!" on the bite,
-- then the catch pops out of the water and zips to the angler
local BLUE = C(63, 169, 245)
local bobs = {} -- [id] = rec
local function rodTip(char)
	local t = char and char:FindFirstChildOfClass("Tool")
	local h = t and (t:FindFirstChild("N12Mesh") or t:FindFirstChild("Handle"))
	if h then return h, (h.CFrame * CFrame.new(0, 0, -h.Size.Z * 0.48)).Position end
	local r = rootOf(char)
	return r, r and (r.Position + Vector3.new(0, 2, 0)) or nil
end
local function makeBob(at, char)
	local m = Instance.new("Model") m.Name = "N12Bobber"
	local top = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.75, 0.75, 0.75), CFrame = CFrame.new(at), Color = RED })
	local bot = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.72, 0.72, 0.72), CFrame = CFrame.new(at - Vector3.new(0, 0.12, 0)), Color = WHITE })
	top.Parent, bot.Parent = m, m
	local a1 = Instance.new("Attachment") a1.Parent = top
	local holder, tip = rodTip(char)
	local beam
	if holder and tip then
		local a0 = Instance.new("Attachment") a0.Name = "N12LineAtt" a0.Parent = holder a0.WorldPosition = tip
		beam = Instance.new("Beam") beam.Attachment0 = a0 beam.Attachment1 = a1 beam.Width0 = 0.07 beam.Width1 = 0.07 beam.FaceCamera = true
		beam.Color = ColorSequence.new(WHITE) beam.Transparency = NumberSequence.new(0.15) beam.LightInfluence = 0.5 beam.Segments = 12 beam.CurveSize0 = 0 beam.CurveSize1 = -1.5
		beam.Parent = top
		Debris:AddItem(a0, 8)
	end
	m.Parent = fxFolder()
	return { m = m, top = top, bot = bot, a0 = beam and beam.Attachment0 }
end
local function bobAt(r, q) r.top.CFrame = CFrame.new(q) r.bot.CFrame = CFrame.new(q - Vector3.new(0, 0.12, 0)) end
local function clearBob(id)
	local r = bobs[id]
	bobs[id] = nil
	if r then if r.m.Parent then r.m:Destroy() end if r.a0 and r.a0.Parent then r.a0:Destroy() end if r.bang then r.bang:Destroy() end end
	return r
end
H.n12fishCast = function(id, char, start, vel, G)
	local r = makeBob(start, char)
	r.t0, r.start, r.vel, r.G, r.char, r.phase = now(), start, vel, G, char, "fly"
	bobs[id] = r
	Debris:AddItem(r.m, 12)
	sound("Whoosh", start, 0.6, 1.4)
end
H.n12fishSplash = function(id, char, at, waitT)
	local r = bobs[id]
	if not r then r = makeBob(at, char) r.char = char bobs[id] = r end
	r.phase, r.at, r.t0, r.biteIn = "wait", at, now(), waitT or 1.4
	bobAt(r, at)
	ring(at + Vector3.new(0, 0.1, 0), WHITE, 0.5, 3.2, 0.35, nil, 0.3)
	burst(at, { tex = TEX.glow, c1 = WHITE, c2 = SKY, n = 10, speed = 14, life = 0.35, s0 = 0.5, spread = 40 })
	sound("BubblePop", at, 0.8, 1.1)
	-- the "!" a moment before the catch
	task.delay(math.max((waitT or 1.4) - 0.45, 0.05), function()
		if bobs[id] ~= r or not r.m.Parent then return end
		local bg = Instance.new("BillboardGui") bg.Size = UDim2.fromOffset(60, 60) bg.StudsOffsetWorldSpace = Vector3.new(0, 2.2, 0) bg.AlwaysOnTop = true bg.Adornee = r.top
		local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "!" tl.TextScaled = true tl.Font = Enum.Font.FredokaOne
		tl.TextColor3 = GOLD tl.TextStrokeTransparency = 0 tl.TextStrokeColor3 = NAVY tl.Parent = bg
		bg.Parent = r.top r.bang = bg
		r.biteT = now()
		sound("Pow", r.top, 0.5, 1.6)
		if isMe(r.char) then shake(0.8, 0.12) end
	end)
end
H.n12fishEnd = function(id, char, ok, what, at, rarity)
	local r = clearBob(id)
	local pos = (typeof(at) == "Vector3" and at) or (r and r.top and r.top.Position) or nil
	if not ok then
		if pos then burst(pos, { tex = TEX.smoke or TEX.glow, c1 = GREY, c2 = SKY, n = 6, speed = 6, life = 0.5, s0 = 1.2, s1 = 2, light = 0, t0 = 0.3 }) end
		return
	end
	local root = rootOf(char)
	if pos then
		local col = (rarity == "epic" and VIOLET) or (rarity == "rare" and SKY) or GOLD
		star(pos + Vector3.new(0, 1.5, 0), WHITE, 6, 0.18)
		ring(pos + Vector3.new(0, 0.1, 0), col, 0.8, 5, 0.3, nil, 0.35)
		burst(pos, { tex = TEX.star or TEX.glow, c1 = WHITE, c2 = col, n = 16, speed = 24, life = 0.45, s0 = 0.9, spread = 50 })
		burst(pos, { tex = TEX.glow, c1 = WHITE, c2 = SKY, n = 12, speed = 18, life = 0.4, s0 = 0.6, spread = 30 })
		-- the catch: a little glowing box arcs from the water to the angler
		if root then
			local box = P({ Size = Vector3.new(0.9, 0.9, 0.9), CFrame = CFrame.new(pos), Color = col, Material = Enum.Material.SmoothPlastic })
			box.Parent = fxFolder()
			local a0 = Instance.new("Attachment") a0.Position = Vector3.new(0, 0.3, 0) a0.Parent = box
			local a1 = Instance.new("Attachment") a1.Position = Vector3.new(0, -0.3, 0) a1.Parent = box
			local tr = Instance.new("Trail") tr.Attachment0 = a0 tr.Attachment1 = a1 tr.Lifetime = 0.25 tr.Color = ColorSequence.new(WHITE, col) tr.Transparency = NS(0.1, 1) tr.FaceCamera = true tr.Parent = box
			local t0 = now()
			local cn
			cn = RunService.RenderStepped:Connect(function()
				local t = math.min((now() - t0) / 0.55, 1)
				local dst = root.Parent and (root.Position + Vector3.new(0, 1, 0)) or pos
				local q = pos:Lerp(dst, t) + Vector3.new(0, math.sin(t * math.pi) * 9, 0)
				box.CFrame = CFrame.new(q) * CFrame.Angles(t * 8, t * 5, 0)
				if t >= 1 then cn:Disconnect() box:Destroy() pop(dst, col, 3, 0.12) end
			end)
		end
		sound("BubblePop", pos, 1, 0.8)
		sound("Boing", pos, 0.6, 1.4)
	end
	if isMe(char) then toast("Caught: " .. tostring(what) .. "!", GOLD) shake(1.6, 0.15) end
end
RunService.RenderStepped:Connect(function()
	for id, r in pairs(bobs) do
		if not r.m.Parent then bobs[id] = nil
		elseif r.phase == "fly" then
			local t = math.min(now() - r.t0, 4)
			bobAt(r, r.start + r.vel * t - Vector3.new(0, 0.5 * r.G * t * t, 0))
		elseif r.phase == "wait" and r.at then
			local t = now() - r.t0
			local dip = r.biteT and (math.sin((now() - r.biteT) * 30) * 0.25 - 0.25) or 0
			bobAt(r, r.at + Vector3.new(0, math.sin(t * 5) * 0.12 + dip, 0))
		end
	end
end)

H.n12clear = function()
	for id in pairs(bobs) do clearBob(id) end
	for id, r in pairs(pearls) do if r.p.Parent then r.p:Destroy() end pearls[id] = nil end
	for ch in pairs(rockets) do rocketPop(ch, "round", nil) end
	stopDrive("round")
	hidePrev(1)
end
fxEv.OnClientEvent:Connect(function(kind, ...)
	if not on() then return end
	local f = H[kind]
	if N.autoRunning then local a1 = ... print("[N12AUTO] fx", kind, typeof(a1) == "string" and a1 or "") end
	if f then
		N.stats.fx[kind] = (N.stats.fx[kind] or 0) + 1
		local ok, err = pcall(f, ...)
		if not ok then warn("[N12Client] " .. tostring(kind) .. ": " .. tostring(err)) end
	end
end)
-- a rider who leaves / respawns: their rocket goes
Players.PlayerRemoving:Connect(function(pl) if pl.Character and rockets[pl.Character] then rocketPop(pl.Character, "gone", nil) end end)
player.CharacterAdded:Connect(function() stopDrive("gone") fuelBar(false) end)
RunService.Heartbeat:Connect(function()
	for ch, r in pairs(rockets) do
		if not ch.Parent or not rootOf(ch) then rocketPop(ch, "gone", nil) end
	end
end)

-- ===================== SOP Test auto playtest (owner / test alt only, keypad 9 pressed 3x) =====================
-- Real-client proof for the Nov 12 items: asks the server for each tool, aims/steers by code, and prints [N12AUTO] lines + GLT_SHOT marks.
if game.PlaceId == 0 --[[SOP_TEST_PLACE_ID]] and player.UserId == 0 --[[TEST_USER]] then -- the test alt only (never the owner: it clears the tester's items)
	local function A(...) print("[N12AUTO]", ...) end
	local running, presses = false, {}
	local function onTop()
		local r = myRoot() if not r then return nil end
		return pillAt(r.Position - Vector3.new(0, 3, 0), 1.5)
	end
	local function others(mine)
		local r = myRoot() local out = {}
		for _, p in ipairs(pills()) do
			if not (mine and p.model == mine.model) then
				local top = p.center
				local d = flat(top - r.Position).Magnitude
				table.insert(out, { p = p, top = top, d = d })
			end
		end
		table.sort(out, function(a, b) return a.d < b.d end)
		return out
	end
	local function grab(name)
		pcall(function() actEv:FireServer("autoGive", name) end)
		local bp = player:WaitForChild("Backpack")
		local t0 = now()
		while now() - t0 < 5 do
			local t = bp:FindFirstChild(name) or (player.Character and player.Character:FindFirstChild(name))
			if t then
				local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
				local t1 = now()
				while hum and t.Parent ~= player.Character and now() - t1 < 3 do hum:EquipTool(t) task.wait(0.3) end
				task.wait(0.6)
				A("grab", name, "equipped", t.Parent == player.Character)
				return t
			end
			task.wait(0.2)
		end
		return nil
	end
	local function waitTop(maxT, place)
		local t0, lastLog, asked = now(), 0, 0
		while now() - t0 < maxT do
			local inR = player:GetAttribute("InRound") == true and not player:GetAttribute("RoundFrozen")
			local p = inR and onTop() or nil
			if p then return p end
			local n = #pills()
			if now() - lastLog > 20 then lastLog = now() A("waiting for a live round on a pillar; arena pillars", n, "InRound", player:GetAttribute("InRound"), "Frozen", player:GetAttribute("RoundFrozen"), "AFK", player:GetAttribute("AFKMode")) end
			if not inR then t0 = math.min(t0 + 0.5, now()) end -- lobby time does not count against the wait
			-- in a round but not on a top (spawned in the air / lobby box): ask the server to put us on one
			if place and inR and n > 0 and now() - t0 > 8 and now() - asked > 6 then asked = now() pcall(function() actEv:FireServer("autoPlace") end) end
			task.wait(0.5)
		end
		return nil
	end
	local function run()
		running = true N.autoRunning = true
		A("start", "on", on())
		pcall(function() actEv:FireServer("autoAFK", "off") end)
		print("GLT_SHOT n12_start")
		for round = 1, 3 do
			local mine = waitTop(150, true)
			if not mine then A("not on a pillar, stop") break end
			task.wait(2)
			-- 1) WARP PEARL from standing: to the nearest pillar top 18-70 studs away
			local tool = grab("Warp Pearl")
			A("r" .. round, "pearl tool", tool ~= nil)
			local tg
			local os_ = others(mine)
			local ds = {} for k = 1, math.min(5, #os_) do ds[k] = math.floor(os_[k].d) end
			A("r" .. round, "my pillar", mine.model.Name, "half", mine.half, "pos", tostring(myRoot().Position), "others", table.concat(ds, ","))
			for _, o in ipairs(os_) do if o.d > 10 and o.d < 105 then tg = o break end end
			if tool and tg then
				local r0 = myRoot().Position
				N.autoAim = tg.top + Vector3.new(0, 0.1, 0)
				task.wait(0.3)
				local s0 = N.stats.sent
				A("r" .. round, "pearl fire: equipped", tool.Parent == player.Character, "InRound", player:GetAttribute("InRound"), "Frozen", player:GetAttribute("RoundFrozen"), "UsedUp", tool:GetAttribute("UsedUp"))
				tool:Activate() task.wait(0.05) tool:Deactivate()
				task.wait(0.2) A("r" .. round, "pearl sent", N.stats.sent - s0)
				task.wait(0.15) print("GLT_SHOT n12_pearl_fly" .. round)
				task.wait(1.6) print("GLT_SHOT n12_pearl_land" .. round)
				N.autoAim = nil
				local r1 = myRoot() and myRoot().Position
				A("r" .. round, "PEARL1 target", tg.d, "moved", r1 and flat(r1 - r0).Magnitude or -1, "distToTarget", r1 and flat(r1 - tg.top).Magnitude or -1, "onTop", (onTop() or {}).model == tg.p.model)
				task.wait(1.5)
				-- 2) mid-fall recovery: hop off the edge of the pillar we are on, then pearl back to the nearest top while falling
				local now1 = onTop()
				local r = myRoot()
				if now1 and r and tool.Parent then
					local hum = player.Character:FindFirstChildOfClass("Humanoid")
					if hum and tool.Parent ~= player.Character then hum:EquipTool(tool) task.wait(0.4) end
					local away = others(now1)[1]
					local outDir = unitFlat(r.Position - (away and away.top or r.Position + Vector3.new(0, 0, 5)))
					local half = now1.half
					r.CFrame = CFrame.new(r.Position + outDir * (half + 5) + Vector3.new(0, 6, 0))
					r.AssemblyLinearVelocity = Vector3.new(0, -5, 0)
					task.wait(0.45)
					local fallY = r.Position.Y
					local best = others(nil)[1]
					if best then
						N.autoAim = best.top + Vector3.new(0, 0.1, 0)
						task.wait(0.1)
						tool:Activate() task.wait(0.05) tool:Deactivate()
						task.wait(0.3) print("GLT_SHOT n12_pearl_fall" .. round)
						task.wait(1.6)
						N.autoAim = nil
						local ok2 = onTop() ~= nil
						A("r" .. round, "PEARL2 midfall throwY", fallY, "saved", ok2, "y", myRoot() and myRoot().Position.Y or -1)
						print("GLT_SHOT n12_pearl_saved" .. round)
					end
				end
			end
			if not waitTop(12, true) then A("r" .. round, "fell, waiting next round") task.wait(5) continue end
			task.wait(1.5)
			-- 3) ROCKET RIDE: ride at the nearest rival (a bot or player) and steer toward them
			local rt = grab("Rocket Ride")
			A("r" .. round, "rocket tool", rt ~= nil)
			if rt then
				local function target()
					local r = myRoot() if not r then return nil end
					local best, bd = nil, 1e9
					for _, m in ipairs(Workspace:GetDescendants()) do
						if m:IsA("Humanoid") and m.Health > 0 and m.Parent ~= player.Character then
							local hr = m.Parent:FindFirstChild("HumanoidRootPart")
							if hr then local d = (hr.Position - r.Position).Magnitude if d < bd and d < 90 then best, bd = hr, d end end
						end
					end
					return best, bd
				end
				local tr, td = target()
				if not tr then -- nobody near: ride at the nearest other pillar instead (still proves the ride + crash/hop)
					local o = others(onTop())[1]
					if o then tr = { Position = o.top, Parent = { Name = "pillar" } } td = o.d end
				end
				A("r" .. round, "rocket target", tr and tr.Parent.Name or "none", td)
				if tr then
					N.autoAim = tr.Position
					N.autoSteer = function() local r = myRoot() if r then return tr.Position - r.Position end end
					local before = N.stats.fx.n12rideHit or 0
					local hum0 = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
					task.wait(0.2)
					local s0 = N.stats.sent
					A("r" .. round, "rocket fire: equipped", rt.Parent == player.Character, "grounded", hum0 and hum0.FloorMaterial.Name)
					rt:Activate() task.wait(0.05) rt:Deactivate()
					task.wait(0.15) A("r" .. round, "rocket sent", N.stats.sent - s0)
					task.wait(0.7) print("GLT_SHOT n12_ride_a" .. round)
					task.wait(0.7) print("GLT_SHOT n12_ride_b" .. round)
					task.wait(2.2)
					N.autoAim, N.autoSteer = nil, nil
					A("r" .. round, "RIDE rides", N.stats.rides, "sent", N.stats.sent, "fx", game:GetService("HttpService"):JSONEncode(N.stats.fx))
					print("GLT_SHOT n12_ride_end" .. round)
				end
			end

			-- 4) FISHING ROD: step to the edge facing the water, cast outward, wait for the bite
			local fr = waitTop(12, true) and grab("Fishing Rod")
			A("r" .. round, "rod tool", fr ~= nil)
			local here = onTop()
			local r = myRoot()
			if fr and here and r then
				local away = others(here)[1]
				local outDir = unitFlat(r.Position - (away and away.top or (r.Position + Vector3.new(0, 0, 5))))
				-- pick the edge direction with the most open air (away from the nearest pillar)
				local edge = here.center + outDir * math.max(here.half - 1.5, 0.5)
				r.CFrame = CFrame.lookAt(edge + Vector3.new(0, 3.1, 0), edge + Vector3.new(0, 3.1, 0) + outDir)
				task.wait(0.6)
				N.autoAim = edge + outDir * 20 + Vector3.new(0, 4, 0)
				task.wait(0.2)
				local before = N.stats.fx.n12fishEnd or 0
				fr:Activate() task.wait(0.05) fr:Deactivate()
				task.wait(0.5) print("GLT_SHOT n12_fish_cast" .. round)
				task.wait(1.0) print("GLT_SHOT n12_fish_wait" .. round)
				local t0 = now()
				while now() - t0 < 4 and (N.stats.fx.n12fishEnd or 0) == before do task.wait(0.1) end
				task.wait(0.15) print("GLT_SHOT n12_fish_catch" .. round)
				N.autoAim = nil
				A("r" .. round, "FISH casts fx", game:GetService("HttpService"):JSONEncode(N.stats.fx))
			end
			task.wait(4)
		end
		pcall(function() actEv:FireServer("autoAFK", "restore") end)
		A("done") print("GLT_SHOT DONE")
		running = false N.autoRunning = false
	end
	UIS.InputBegan:Connect(function(inp)
		if inp.KeyCode ~= Enum.KeyCode.KeypadNine then return end
		table.insert(presses, now())
		while #presses > 3 do table.remove(presses, 1) end
		if #presses == 3 and presses[3] - presses[1] < 2.5 and not running then presses = {} task.spawn(function() local ok, e = pcall(run) if not ok then A("ERR", e) running = false end end) end
	end)
	A("armed")
end
print("[N12Client] ready")
return nil
