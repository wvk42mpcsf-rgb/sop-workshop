-- PillarItemsB1Client (assistant, Nov 10 2026, SOP Test). The client side of ITEMS BATCH 1 (ReplicatedStorage.ItemSystem.ExtraDefs_Nov10B;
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
	if r then circle(1, r.Position - Vector3.new(0, 2.9, 0), 2.6, BLUE, 16, 0.2) hidePrev(17)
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
H.b1boomEnd = function(n) end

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
