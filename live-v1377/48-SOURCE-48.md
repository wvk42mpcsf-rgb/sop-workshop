# v1377 source pack 48

Dated Nov 26, 2026 reference, exported Nov 26. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0487-part-1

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

## s0488-part-1

Path: `StarterPlayer/StarterPlayerScripts/PillarItemsNov12Client.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `276832bd9882c6c31842acc76d10e182152c6cb13e45f2942a27350dff59201f`.

````lua
local function itemActiveRideGuardOn()
 local f=game:GetService('ReplicatedStorage'):FindFirstChild('ItemActiveRideGuardCandidate')
 return f and f:IsA('BoolValue')and f.Value==true
end
local function boundedItemTurn(heading,want,maxRadians)
 local RS=game:GetService('ReplicatedStorage')
 local flag=RS:FindFirstChild('ItemSteeringCandidate')
 if not(flag and flag:IsA('BoolValue')and flag.Value==true)then return nil end
 local is=RS:FindFirstChild('ItemSystem');local mod=is and is:FindFirstChild('ItemSteeringCandidate')
 if not mod then return nil end
 local ok,M=pcall(require,mod)
 if not(ok and type(M)=='table'and type(M.turn)=='function')then return nil end
 local worked,v=pcall(M.turn,heading,want,maxRadians)
 if worked and typeof(v)=='Vector3'and v.X==v.X and v.Y==v.Y and v.Z==v.Z and v.Magnitude>.5 and v.Magnitude<1.5 then return v end
 return nil
end
local Line=require(game:GetService("ReplicatedStorage"):WaitForChild("ItemSystem"):WaitForChild("ItemAimLine"))
local function prelaunchDevToolsOn()
 local f=game:GetService("ReplicatedStorage"):FindFirstChild("PrelaunchDevToolsNov13")
 return f and f:IsA("BoolValue")and f.Value==true
end
local AimFeel=require(game:GetService("ReplicatedStorage"):WaitForChild("ItemSystem"):WaitForChild("AimFeelCore"))
-- PillarItemsNov12Client (Tab, Nov 12 2026 overnight, SOP Test, helper NEW-D). The client side of ExtraDefs_Nov12 (server SSS.PillarItemsNov12Server):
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
-- Persistent item drawings share the server's freeze, including their cleanup and bite cue timers.
local worldTimers = {}
local function worldDelay(seconds, fn)
	table.insert(worldTimers, { left = seconds, fn = fn })
end
local function worldDebris(inst, seconds)
	worldDelay(seconds, function() if inst and inst.Parent then inst:Destroy() end end)
end
RunService.Heartbeat:Connect(function(dt)
	if Workspace:GetAttribute("R11CFrozen") == true then return end
	for i = #worldTimers, 1, -1 do
		local timer = worldTimers[i]
		timer.left -= dt
		if timer.left <= 0 then table.remove(worldTimers, i) pcall(timer.fn) end
	end
end)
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
	local col = AimFeel.on() and (land and Color3.new(1,1,1) or Color3.fromRGB(255,70,70)) or (land and VIOLET or GREY)
	local i = 1
	for k, q in ipairs(pts) do
		if not Line.on() and k % 2 == 0 then prevPart(i, { Shape = Enum.PartType.Ball, Size = Vector3.new(0.35, 0.35, 0.35), CFrame = CFrame.new(q), Color = col, Transparency = 0.3 }) i += 1 end
	end
	if Line.on()then
  local linePoints={start};for _,p in ipairs(pts)do table.insert(linePoints,p)end
  if hitAt then table.insert(linePoints,hitAt)end
  Line.draw("pearl",linePoints,col)
 end
	if land then
		i = circle(i, land, 1.3, AimFeel.on() and col or VIOLET, 14, 0.15)
		i = circle(i, land, L.pop or 5.5, AimFeel.on() and col or LILAC, 22, 0.55)
	elseif hitAt then
		i = circle(i, hitAt, 0.9, AimFeel.on() and col or GREY, 10, 0.35)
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
		if g and g.Normal.Y < 0.5 and g.Position.Y > wy then
   local f=RS:FindFirstChild('ItemFishPreviewCandidate')
   local wallOffset
   if f and f:IsA('BoolValue')and f.Value==true then
    wallOffset=unitFlat(g.Normal,unitFlat(-vel))*0.7
   else wallOffset=flat(g.Normal).Unit*0.7 end
   hitAt,wet=Vector3.new(g.Position.X,wy+0.3,g.Position.Z)+wallOffset,true
   if Line.on()then table.insert(pts,g.Position);table.insert(pts,g.Position+wallOffset)end
   break
  end -- flight ends at contact, then drops vertically beside the wall
		if g then hitAt = g.Position break end
		if q.Y <= wy + 0.3 then hitAt, wet = Vector3.new(q.X, wy + 0.3, q.Z), true break end
		table.insert(pts, q)
		last = q
	end
	local col = wet and C(63, 169, 245) or GREY
	local i = 1
	for k, q in ipairs(pts) do
		if not Line.on() and k % 2 == 0 then prevPart(i, { Shape = Enum.PartType.Ball, Size = Vector3.new(0.3, 0.3, 0.3), CFrame = CFrame.new(q), Color = col, Transparency = 0.35 }) i += 1 end
	end
	if Line.on()then
  local linePoints={start};for _,p in ipairs(pts)do table.insert(linePoints,p)end
  if hitAt then table.insert(linePoints,hitAt)end
  Line.draw("fishing",linePoints,col)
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
   Line.hide("pearl");Line.hide("fishing");
		end,
		aim = function(c, root, ok)
			local f = AIM[mech]
			if f and ok and on() then prev.shownAt = now() pcall(f, c, root) end
		end,
		equip = function() end,
		unequip = function() Line.hide("pearl");Line.hide("fishing"); hidePrev(1) end,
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
	worldDebris(p, maxT + 0.6)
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
H.n12tp = function(dest, face, expectedCharacter, guardedDelivery)
 -- A server-approved arrival belongs to its original character, not a respawn during message delivery.
 if guardedDelivery and expectedCharacter~=player.Character then return end
	local root = myRoot()
	if not (root and typeof(dest) == "Vector3") then return end
	for _, nm in ipairs({ "SOPItemKnock", "LabLeapBV", "N9Fly", "N12Ride", "N12RideGyro" }) do local o = root:FindFirstChild(nm) if o then o:Destroy() end end
	local f = unitFlat(typeof(face) == "Vector3" and face or root.CFrame.LookVector, unitFlat(root.CFrame.LookVector))
	root.CFrame = CFrame.lookAt(dest, dest + f)
	root.AssemblyLinearVelocity = Vector3.zero
end
RunService.RenderStepped:Connect(function(dt)
	local frozen = Workspace:GetAttribute("R11CFrozen") == true
	for id, r in pairs(pearls) do
		if not r.p.Parent then pearls[id] = nil
		elseif frozen then r.t0 += dt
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
local glide = nil
local function clearGlide()
	if glide then
		for _, inst in ipairs(glide) do if inst.Parent then inst:Destroy() end end
		glide = nil
	end
end
local function stopDrive(why, back)
	clearGlide()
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
		elseif why == "jump" or why == "fuel" then
			-- hop off: carry some speed forward, then a short glide (gravity eased for a moment)
			root.AssemblyLinearVelocity = d.heading * d.L.speed * 0.55 + Vector3.new(0, 12, 0)
			local att = Instance.new("Attachment") att.Name = "N12GlideAtt" att.Parent = root
			local vf = Instance.new("VectorForce") vf.Name = "N12Glide" vf.Attachment0 = att vf.RelativeTo = Enum.ActuatorRelativeTo.World vf.ApplyAtCenterOfMass = true
			vf.Force = Vector3.new(0, root.AssemblyMass * Workspace.Gravity * 0.55, 0) vf.Parent = root
			glide = { vf, att }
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
  if itemActiveRideGuardOn()and(player.Character~=char or player:GetAttribute('InRound')~=true or root.Parent~=char or char:FindFirstChild('HumanoidRootPart')~=root or hum.Health<=0)then stopDrive('gone')return end
		if not root.Parent or not bv.Parent then stopDrive("gone") return end
		if root:FindFirstChild("SOPItemKnock") then off("knocked") return end
		local frozen = Workspace:GetAttribute("R11CFrozen") == true
		if frozen then d.t0 += dt bv.Velocity = Vector3.zero return end
		local t = now() - d.t0
		fuelBar(true, 1 - t / d.dur)
		if t >= d.dur then off("fuel") return end
		local want = moveDir(hum)
		if want then
   local bounded=boundedItemTurn(d.heading,want,math.rad(L.turn or 120)*dt)
   if bounded then d.heading=bounded else
			local ang = math.acos(math.clamp(d.heading:Dot(want), -1, 1))
			local maxA = math.rad(L.turn or 120) * dt
			if ang > 1e-3 then
				local k = math.min(1, maxA / ang)
				local h = d.heading:Lerp(want, k)
				if h.Magnitude < 0.05 then h = (d.heading + root.CFrame.RightVector * 0.2) end
				d.heading = unitFlat(h, d.heading)
			end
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
	worldDebris(m, dur + 2) -- safety, using the same paused time as the ride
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
	worldDebris(r.m, 12)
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
	worldDelay(math.max((waitT or 1.4) - 0.45, 0.05), function()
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
RunService.RenderStepped:Connect(function(dt)
	local frozen = Workspace:GetAttribute("R11CFrozen") == true
	for id, r in pairs(bobs) do
		if not r.m.Parent then bobs[id] = nil
		elseif frozen then
			r.t0 += dt
			if r.biteT then r.biteT += dt end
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
	table.clear(worldTimers)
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
player:GetAttributeChangedSignal("InRound"):Connect(function() if player:GetAttribute("InRound") ~= true then stopDrive("round") fuelBar(false) end end)
RunService.Heartbeat:Connect(function()
	for ch, r in pairs(rockets) do
		if not ch.Parent or not rootOf(ch) then rocketPop(ch, "gone", nil) end
	end
end)

-- ===================== SOP Test auto playtest (owner / test alt only, keypad 9 pressed 3x) =====================
-- Real-client proof for the Nov 12 items: asks the server for each tool, aims/steers by code, and prints [N12AUTO] lines + GLT_SHOT marks.
if prelaunchDevToolsOn()and game.PlaceId == <place id> and player.UserId == 11820914401 then -- the test alt only (never the owner: it clears the tester's items)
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
````

## s0489-part-1

Path: `StarterPlayer/StarterPlayerScripts/PillarItemsNov9Client.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `1d9b4b979a2899556312504d52c8bf3d4d31138483f7dd9132112d697e7ccd3a`.

````lua
local function itemActiveRideGuardOn()
 local f=game:GetService('ReplicatedStorage'):FindFirstChild('ItemActiveRideGuardCandidate')
 return f and f:IsA('BoolValue')and f.Value==true
end
local Line=require(game:GetService("ReplicatedStorage"):WaitForChild("ItemSystem"):WaitForChild("ItemAimLine"))
local function grappleCleanupOn() local f=game:GetService("ReplicatedStorage"):FindFirstChild("ItemActiveRideGuardCandidate") return f and f:IsA("BoolValue")and f.Value==true end
local AimFeel=require(game:GetService("ReplicatedStorage"):WaitForChild("ItemSystem"):WaitForChild("AimFeelCore"))
-- PillarItemsNov9Client (Tab, Nov 9 2026 overnight, SOP Test). The client side of the NOV 9 ITEM SET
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
local fovActive = nil
local function fovPunch(add, dur)
 local cam = Workspace.CurrentCamera
 if not cam or player:GetAttribute("ReducedMotion") == true or player:GetAttribute("CameraShake") == false then return end
 if now() - fovT < 0.25 then return end
 fovT = now()
 local previous = fovActive
 local base = cam.FieldOfView
 -- An overlapping punch must return to the original baseline, not the unfinished return.
 if previous and previous.cam == cam and previous.tween.PlaybackState ~= Enum.PlaybackState.Cancelled then
  base = previous.base
 end
 fovActive = nil
 if previous then
  if previous.connection then previous.connection:Disconnect() previous.connection = nil end
  previous.tween:Cancel()
 end
 local state = { cam = cam, base = base }
 fovActive = state
 local peak = TweenService:Create(cam, TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
  FieldOfView = math.clamp(base + add, 30, 110),
 })
 state.tween = peak
 state.connection = peak.Completed:Connect(function(playback)
  if fovActive ~= state then return end
  state.connection:Disconnect() state.connection = nil
  if playback ~= Enum.PlaybackState.Completed or Workspace.CurrentCamera ~= cam then fovActive = nil return end
  local back = TweenService:Create(cam, TweenInfo.new(dur or 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = base })
  state.tween = back
  state.connection = back.Completed:Connect(function()
   if fovActive == state then fovActive = nil end
   if state.connection then state.connection:Disconnect() state.connection = nil end
  end)
  back:Play()
 end)
 peak:Play()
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
local function hitFlash(model, color)
	if not model then return nil end
	local Feel = require(IS:WaitForChild("ItemFeel"))
	return Feel.flash(model, color or WHITE, 0.18, 0.07, { outlineColor = WHITE, outlineTransparency = 0, fillTransparency = 0.05 })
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
 if Line.on()then
  local g=Workspace.Gravity
  local v0=Vector3.new((to.X-from.X)/T,(to.Y-from.Y+0.5*g*T*T)/T,(to.Z-from.Z)/T)
  local pts={from}
  for k=1,(n or 16)+1 do
   local t=T*k/((n or 16)+1);table.insert(pts,from+v0*t-Vector3.new(0,0.5*g*t*t,0))
  end
  Line.draw("shockwave",pts,color);return startI
 end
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
local currentPreviewUnder,currentPreviewFacing,currentPreviewBalloon,currentPreviewPad
local function pillarPreviewCatalogCandidate()
 local f=RS:FindFirstChild('ItemPillarPreviewCandidate')
 return f and f:IsA('BoolValue')and f.Value==true and currentPreviewUnder and currentPreviewFacing
end
local AIM = {}
local function previewStandHeight(root)
 local char=player.Character
 local hum=char and char:FindFirstChildOfClass("Humanoid")
 local ok,h=pcall(function()
  if hum.RigType==Enum.HumanoidRigType.R6 then return 3 end
  return hum.HipHeight+root.Size.Y/2
 end)
 return(ok and type(h)=="number"and h>0.8 and h<20)and h or 3
end
AIM.n9_shock = function(c, root) -- Scope only these previews, leaving other effects/selection paths and the OFF lookup untouched.
 local pillarUnder,facingPillar=pillarUnder,facingPillar
 if pillarPreviewCatalogCandidate()then pillarUnder,facingPillar=currentPreviewUnder,currentPreviewFacing end
 if Line.on()then
  local _,dir=aimRay()
  local i=circle(1,root.Position-Vector3.new(0,2.9,0),c.def.lab.radius,CYAN,28,0.45)
  local under=pillarUnder(root.Position)
  local target=facingPillar(root.Position,dir,c.def.lab.selfRange,under)
  local feet=root.Position-Vector3.new(0,previewStandHeight(root),0)
  local to=target and landingOn(target,root.Position)or feet
  local T=target and flightT(feet,to)or 1.15
  if target then i=circle(i,to,3.2,GOLD,16,0.1)end
  i=arcDots(i,root.Position,to+Vector3.new(0,previewStandHeight(root),0),T,WHITE,28)
  hidePrev(i);return
 end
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
AIM.n9_bridge = function(c, root) -- Scope only these previews, leaving other effects/selection paths and the OFF lookup untouched.
 local pillarUnder,facingPillar=pillarUnder,facingPillar
 if pillarPreviewCatalogCandidate()then pillarUnder,facingPillar=currentPreviewUnder,currentPreviewFacing end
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
 local flag=RS:FindFirstChild('ItemPadPreviewCandidate')
 if flag and flag:IsA('BoolValue')and flag.Value==true and currentPreviewPad then
  local _,dir=aimRay()
  local spot,target=currentPreviewPad(root,c.def.lab,dir)
  Line.hide('shockwave') -- No exact bounce arc: launch root and target can change before contact.
  if not spot then hidePrev(circle(1,root.Position-Vector3.new(0,previewStandHeight(root),0)+unitFlat(dir)*5,1.6,C(200,80,80),10,.3));return end
  local i=circle(1,spot,3.6,PINK,16,.2)
  if target then i=circle(i,target,3.2,GOLD,16,.1)end
  hidePrev(i);return
 end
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
local soapPreviewPillarUnder
AIM.n9_soap = function(c, root)
	local o, d = aimRay()
	local prm = RaycastParams.new()
	prm.FilterType = Enum.RaycastFilterType.Exclude
	prm.FilterDescendantsInstances = { player.Character, fxFolder() }
 -- Soap preview must ignore the same body/effect roots as the server's soap target ray.
 -- Never exclude arena geometry or add aim assist here.
 local flag=RS:FindFirstChild('ItemSoapAimCandidate')
 if flag and flag:IsA('BoolValue')and flag.Value==true then
  local ex={}
  for _,pl in ipairs(Players:GetPlayers())do if pl.Character then table.insert(ex,pl.Character)end end
  for _,name in ipairs({'Nov9Items','Bots','LabFX','MovementItems'})do local node=Workspace:FindFirstChild(name)if node then table.insert(ex,node)end end
  prm.FilterDescendantsInstances=ex
 end
	local r = Workspace:Raycast(o, d * (c.def.lab.range + 40), prm)
	local pl
 if r then
  local flag=RS:FindFirstChild('ItemSoapAimCandidate')
  local selectUnder=(flag and flag:IsA('BoolValue')and flag.Value==true and soapPreviewPillarUnder)or pillarUnder
  pl=selectUnder(r.Position+Vector3.new(0,.5,0),2)
 end
	if pl then hidePrev(circle(1, pl.center, pl.r - 1, AimFeel.on() and WHITE or C(255, 170, 210), 32, 0.3)) else hidePrev(1) end
end
AIM.n9_fort = function(c, root)
	hidePrev(circle(1, root.Position - Vector3.new(0, 2.9, 0), c.def.lab.radius, GOLD, 20, 0.35))
end

-- Nov12: Grapple/Whale preview uses current server selection rules. Client streaming can still differ.
local previewPillar
 do
local pc, pcT = nil, 0
local function waterY()
 if Workspace:GetAttribute("SOPWaterPct") == nil then return 0 end
 local wc = Workspace:FindFirstChild("WaterController", true)
 local kp = (wc and wc:FindFirstChild("KillPlane", true)) or Workspace:FindFirstChild("KillPlane", true)
 return kp and math.max(0, kp.Position.Y - 1) or 0
end
local function pillars()
	if pc and now() - pcT < 0.4 then return pc end
	local out = {}
	local arena = Workspace:FindFirstChild("Arena")
	if arena then
		local wy = waterY()
		for _, m in ipairs(arena:GetChildren()) do
			local cap = m:IsA("Model") and (m:FindFirstChild("capital_geom") or m:FindFirstChild("capital_geom", true))
			if cap and cap:IsA("BasePart") then
				local c = cap.Position
				local prm = RaycastParams.new()
				prm.FilterType = Enum.RaycastFilterType.Include
				prm.FilterDescendantsInstances = { m }
				local r = Workspace:Raycast(Vector3.new(c.X, c.Y + 120, c.Z), Vector3.new(0, -260, 0), prm)
				local top = r and r.Position.Y or (c.Y + cap.Size.Y / 2)
				-- (a pillar counts unless its top is under the water; the flood line can sit above the old sea level mid-round)
				if top > wy - 2 or top > 20 then
					table.insert(out, { model = m, center = Vector3.new(c.X, top, c.Z), r = math.min(cap.Size.X, cap.Size.Z) / 2 })
				end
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
		if p ~= exclude and (not exclude or p.model ~= exclude.model) then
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
local function pillarOfPart(part)
	local arena = Workspace:FindFirstChild("Arena")
	local m = part
	while m and m.Parent and m.Parent ~= arena do m = m.Parent end
	if m and m.Parent == arena then
		for _, p in ipairs(pillars()) do if p.model == m then return p end end
	end
	return nil
end
local function rayExclChars()
	local prm = RaycastParams.new()
	prm.FilterType = Enum.RaycastFilterType.Exclude
	local ex = {}
 local nf = Workspace:FindFirstChild("Nov9Items") if nf then table.insert(ex, nf) end
	for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(ex, pl.Character) end end
	local bots = Workspace:FindFirstChild("Bots") if bots then table.insert(ex, bots) end
	local lf = Workspace:FindFirstChild("LabFX") if lf then table.insert(ex, lf) end
	local mi = Workspace:FindFirstChild("MovementItems") if mi then table.insert(ex, mi) end
	prm.FilterDescendantsInstances = ex
	return prm
end
currentPreviewBalloon = function(root,L,dir)
	local pos = root.Position
	local under = pillarUnder(pos, 1)
	local target = facingPillar(pos, dir, L.range, under)
	if not target then
		-- nearest pillar (your own if you're falling off it)
		local bd = math.huge
		for _, p in ipairs(pillars()) do
			local d = flat(p.center - pos).Magnitude
			if (not under or p.model ~= under.model or pos.Y < p.center.Y + 1) and d < bd then target, bd = p, d end
		end
		if under and pos.Y >= under.center.Y - 1 and target == under then
			-- standing on a pillar and not facing one: float to the nearest OTHER pillar
			target = nil
			local bd2 = math.huge
			for _, p in ipairs(pillars()) do
				local d = flat(p.center - pos).Magnitude
				if p.model ~= under.model and d < bd2 and d <= L.range then target, bd2 = p, d end
			end
		end
	end return target
end
currentPreviewPad = function(root,L,dir)
 local f=unitFlat(dir,unitFlat(root.CFrame.LookVector))
 local feet=root.Position-Vector3.new(0,previewStandHeight(root),0)
 local spot=feet+f*5
 local prm=rayExclChars()
 local g=Workspace:Raycast(spot+Vector3.new(0,4,0),Vector3.new(0,-14,0),prm)
 if not g then g=Workspace:Raycast(feet+Vector3.new(0,2,0),Vector3.new(0,-8,0),prm)end
 if not g then return nil end
 local pos=g.Position
 local under=pillarUnder(pos+Vector3.new(0,1,0),2)
 local target=facingPillar(pos,f,L.range or 200,under)
 local to=target and landingOn(target,pos)or pos+f*40
 return pos,to
end
soapPreviewPillarUnder = pillarUnder
currentPreviewUnder,currentPreviewFacing=pillarUnder,facingPillar
previewPillar = function(range)
 local o, d = aimRay()
 local root = myRoot()
 if not root then return nil end
 local under = pillarUnder(root.Position, 2)
 local r = Workspace:Raycast(o, d * (range + 40), rayExclChars())
 local p = r and (pillarOfPart(r.Instance) or pillarUnder(r.Position + Vector3.new(0, 0.5, 0), 2))
 if p and under and p.model == under.model then p = nil end
 if not p and not AimFeel.on() then p = facingPillar(root.Position, d, range, under) end
 return p, r and r.Position
end
end
local function aimPillar(range) return previewPillar(range) end
AIM.n9_grapple = function(c, root)
 if Line.on()then
  local p=aimPillar(c.def.lab.range)
  if not p then Line.hide("grapple");hidePrev(circle(1,root.Position-Vector3.new(0,2.9,0)+unitFlat(select(2,aimRay()))*6,1.6,C(200,80,80),10,0.3));return end
  local to=p.center+unitFlat(root.Position-p.center,Vector3.new(1,0,0))*math.max(2,p.r-5)
  local d=(to-root.Position).Magnitude
  local i=circle(1,to,3,AimFeel.on()and WHITE or RED,16,0.1)
  if d<8 then Line.hide("grapple");hidePrev(i);return end
  local dest=to+Vector3.new(0,previewStandHeight(root),0)
  local h=math.clamp(d*0.08,3,12);local points={root.Position}
  for k=1,24 do local t=k/24;table.insert(points,root.Position:Lerp(dest,t)+Vector3.new(0,4*h*t*(1-t),0))end
  Line.draw("grapple",points,WHITE);hidePrev(i);return
 end
	local p, hp = aimPillar(c.def.lab.range)
	if not p then hidePrev(circle(1, root.Position - Vector3.new(0, 2.9, 0) + unitFlat(select(2, aimRay())) * 6, 1.6, C(200, 80, 80), 10, 0.3)) return end
	local to = p.center + unitFlat(root.Position - p.center, Vector3.new(1, 0, 0)) * math.max(2, p.r - 5)
	local i = circle(1, to, 3, AimFeel.on() and WHITE or RED, 16, 0.1)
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
 local _,d=aimRay()
 local t
 if pillarPreviewCatalogCandidate()and currentPreviewBalloon then
  t=currentPreviewBalloon(root,c.def.lab,d)
 else
  local under=pillarUnder(root.Position,1)
  t=facingPillar(root.Position,d,c.def.lab.range,under)
 end
	if t then
		local to = landingOn(t, root.Position)
		hidePrev(circle(1, to, 3.2, COL.PartyBalloon, 16, 0.1))
	else hidePrev(1) end
end
AIM.n9_whale = function(c, root)
	local p = aimPillar(c.def.lab.range)
	if p then hidePrev(circle(1, p.center + Vector3.new(0, 0.3, 0), p.r - 0.5, AimFeel.on() and WHITE or COL.WhaleCall, 32, 0.25)) else hidePrev(1) end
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
   Line.hide("shockwave");Line.hide("grapple");
		end,
		aim = function(c, root, ok)
			local f = AIM[mech]
			if f and ok then prev.shownAt = now() pcall(f, c, root) end
		end,
		equip = function() end,
		unequip = function() Line.hide("shockwave");Line.hide("grapple"); hidePrev(1) end,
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
-- Nov 10 (Tab, the owner "Bet do all 3"): the 8 items that all used the plain Pow get their own hit sound, the way the Boxing Glove,
-- Shockwave Orb, Reel Rod and Pop-Up Fort already do: { signature sound, its volume x, its pitch, Pow volume x, Pow pitch }. The Pow
-- stays under every one so a hit is still that same punchy "I hit someone" crack; only the top layer changes. Every sound is one the
-- place already uses (ItemDefs.Sounds, no uploads) and goes through FX.sound -> SOP_SFX, so the sound settings / mute still apply.
-- SWITCH: ReplicatedStorage.ItemHitSoundsNov10 (BoolValue). false = the plain Pow for all 8, as before.
-- Batch 24 (Nov 24): same table, same switch, same layering for the 6 live Roster20 items whose roster hit clip is
-- not Pow — their knocks all land through N9.hit with these ids (Roster20Server hit/blast/fan/trip paths) and today
-- every one of them plays the plain Pow. Punch Glove / Stomp Boots / Bubble Shield reflect stay out: their roster
-- hit clip IS Pow, so an entry would change nothing. Grapple / Bounce Pad / Banana / Snap Trap / Blink / buffs
-- never reach n9hit (pull / launch / slip / freeze / teleport / self-buff), so they have no hit sound to layer.
local N10HIT = {
	BridgeRoll = { "Drum", 1.6, 0.8, 0.65, 0.95 }, -- wooden tom thud (plank bridge)
	BouncePad = { "Boing", 1.5, 1.0, 0.65, 1.05 }, -- spring boing
	BubbleTrap = { "Bubbles", 1.2, 1.1, 0.6, 1.1 }, -- bubble burst
	SoapBar = { "Squeak", 1.2, 1.15, 0.65, 1.0 }, -- squeaky-clean slip
	GrapplePlunger = { "Chain", 1.3, 1.1, 0.65, 0.9 }, -- grapple line rattle
	Pufferfish = { "Boom", 1.0, 1.3, 0.6, 0.9 }, -- the puff blast
	PartyBalloon = { "BubblePop", 1.3, 1.0, 0.65, 1.05 }, -- balloon pop
	WhaleCall = { "Splat", 1.2, 0.7, 0.7, 0.75 }, -- big deep water splash
	R20_BonkHammer = { "BatHit", 1.4, 1.1, 0.65, 0.9 }, -- bat crack (roster hit clip)
	R20_BoomBlaster = { "Boom", 1.0, 1.0, 0.6, 0.9 }, -- explosion (roster hit clip)
	R20_ThunderStaff = { "Thunder", 1.3, 1.0, 0.65, 0.95 }, -- thunder crack (roster hit clip)
	R20_SpringMine = { "Boing", 1.5, 1.0, 0.65, 1.05 }, -- spring boing (roster hit clip)
	R20_FakeBox = { "Boom", 1.0, 1.3, 0.6, 0.9 }, -- the fake-box blast (roster hit clip)
	R20_TornadoFan = { "Wind", 1.2, 1.0, 0.65, 1.0 }, -- fan gust (roster hit clip)
}
local hitSwitch = nil
local function hitSoundsOn()
	if not (hitSwitch and hitSwitch.Parent) then hitSwitch = RS:FindFirstChild("ItemHitSoundsNov10") end
	return hitSwitch ~= nil and hitSwitch:IsA("BoolValue") and hitSwitch.Value == true
end
-- Batch 27 (Nov 24): hitstop scales with hit weight (research 4a: BlockPunchKick /
-- Makone / Smash — light hits freeze briefly, heavy hits freeze longer, so each
-- weapon lands with its own weight). ItemFeel has these exact classes (light 40ms /
-- medium 55 / heavy 68 / huge 80) but its HIT table holds only the old ItemsV2
-- roster, so every live R20 item fell through to "medium" — and this path never
-- called Feel.hit anyway. Until now every live knock got the same flat 0.07 s
-- freeze, shake 2.2 and FOV -5, and `big` (power >= 90) never fired for live
-- items (roster powers top out at 50). Classes below are the ItemFeel.CLASS
-- values; powers from ItemRoster20 cards + Roster20Server trip paths.
-- freeze = attacker hitstop (s), shake = attacker camera shake, vshake = victim
-- shake, fov = attacker FOV punch (negative = punch in), vfov = victim FOV punch.
-- Ids not listed here (old items) keep the exact pre-batch-27 behaviour below.
local R20_WEIGHT = {
	R20_BonkHammer = { freeze = 0.068, shake = 2.8, vshake = 6, fov = -6, vfov = 14 }, -- power 40
	R20_BoomBlaster = { freeze = 0.068, shake = 2.8, vshake = 6, fov = -6, vfov = 14 }, -- power 40
	R20_PunchGlove = { freeze = 0.068, shake = 2.8, vshake = 6, fov = -6, vfov = 14 }, -- power 46
	R20_ThunderStaff = { freeze = 0.055, shake = 2.2, vshake = 5, fov = -5, vfov = 12 }, -- power 34
	R20_StompBoots = { freeze = 0.08, shake = 3.2, vshake = 7, fov = -7, vfov = 16 }, -- power 50
	R20_RocketDash = { freeze = 0.055, shake = 2.2, vshake = 5, fov = -5, vfov = 12 }, -- power 36
	R20_SpringMine = { freeze = 0.068, shake = 2.8, vshake = 6, fov = -6, vfov = 14 }, -- trip power 22 + up 72 sky-launch
	R20_FakeBox = { freeze = 0.055, shake = 2.2, vshake = 5, fov = -5, vfov = 12 }, -- power 36
	R20_TornadoFan = { freeze = 0.04, shake = 1.6, vshake = 4, fov = -4, vfov = 8 }, -- ticks at power 7
	R20_BubbleShield = { freeze = 0.055, shake = 2.2, vshake = 5, fov = -5, vfov = 12 }, -- reflect power 34
}
-- every knock that lands
H.n9hit = function(id, model, pos, ownerId, dir, power, kind)
	local w = R20_WEIGHT[id] -- nil for old items: the flat values below are unchanged for them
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
		shake(w and w.vshake or (big and 7 or 5), 0.42)
		fovPunch(w and w.vfov or 12, 0.35)
		impactFrame(1.2, C(255, 228, 228))
		sound("Wind", nil, 0.9, 1.15, 2.2)
	end
	if ownerId == player.UserId and not isMe(model) then
		shake(w and w.shake or (big and 3.2 or 2.2), 0.18)
		fovPunch(w and w.fov or -5, 0.2)
		impactFrame(0.8, WHITE)
		sound("HitMarker", nil, 1.6, 1.0)
		local ch = myChar()
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		-- Batch 27: weight-scaled hitstop; ReducedMotion / CameraShake off = no
		-- freeze (ItemFeel's own contract — FX.shake / fovPunch already gate the same way)
		if hum and not (player:GetAttribute("ReducedMotion") == true or player:GetAttribute("CameraShake") == false) then
			pcall(FX.hitstop, hum, w and w.freeze or 0.07)
		end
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
H.n9bubbleClear=function()
 for id,st in pairs(shots) do
  if st.cn then st.cn:Disconnect() end
  for _,x in ipairs(st.parts) do x:Destroy() end
  st.em:Destroy();shots[id]=nil
 end
 for _,st in pairs(traps) do st.stop() end
 table.clear(traps)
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
local function legacyGrapple(char, stick, shotT, to)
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

-- Existing server-confirmed flight visuals. One presentation per character, no Tool or flight authority.
local grappleVisuals={}
local function clearGrapple(g)
 if g.closed then return end
 g.closed=true
 if grappleVisuals[g.char]==g then grappleVisuals[g.char]=nil end
 if g.cn then g.cn:Disconnect()end
 for _,p in ipairs(g.parts)do p:Destroy()end
end
H.n9grapple=function(char,stick,shotT,to)
 if not grappleCleanupOn()then return legacyGrapple(char,stick,shotT,to)end
 if not char or typeof(stick)~="Vector3"or typeof(to)~="Vector3"or type(shotT)~="number"or shotT~=shotT or shotT<.12 or shotT>.45 then return end
 local root=rootOf(char);local hum=char:FindFirstChildOfClass("Humanoid")
 if not(root and hum and hum.Health>0)then return end
 local hand=char:FindFirstChild("RightHand")or char:FindFirstChild("Right Arm")or root
 local prior=grappleVisuals[char];if prior then clearGrapple(prior)end
 local g={char=char,root=root,hum=hum,hand=hand,owner=Players:GetPlayerFromCharacter(char),parts={},at=now(),stuck=false}
 local function valid()
  return grappleCleanupOn()and char.Parent and root.Parent==char and hum.Parent==char and hum.Health>0 and hand:IsDescendantOf(char)and (not g.owner or(g.owner.Character==char and g.owner:GetAttribute("InRound")==true))
 end
 if not valid()then return end
 local ok=pcall(function()
  local cup=P({Shape=Enum.PartType.Cylinder,Size=Vector3.new(.5,1.3,1.3),Color=RED,Material=Enum.Material.SmoothPlastic});table.insert(g.parts,cup)
  local shaft=P({Size=Vector3.new(.25,.25,1.6),Color=WOOD,Material=Enum.Material.SmoothPlastic});table.insert(g.parts,shaft)
  local rope=P({Size=Vector3.new(.12,.12,1),Color=WHITE,Material=Enum.Material.Neon,Transparency=.1});table.insert(g.parts,rope)
  local n12=NC.n12fx()
  if n12 then rope.Material=Enum.Material.SmoothPlastic;rope.Color=C(250,250,255);rope.Transparency=0 end
  sound("BowFire",root,1,.75)
  g.cn=RunService.RenderStepped:Connect(function()
   local t=now()-g.at
   if not valid()or t>shotT+2.2 or not cup.Parent or not shaft.Parent or not rope.Parent then clearGrapple(g);return end
   local from=hand.Position;local tip
   if t<shotT then tip=from:Lerp(stick,t/shotT)
   else
    tip=stick
    if not g.stuck then
     g.stuck=true
     sound("Splat",stick,1.2,.8);sound("Reel",root,1,1.4)
     if n12 then pcall(n12.plungerStick,stick,from)
     else
      burst(stick,{c1=WHITE,c2=RED,n=18,speed=26,life=.35,s0=.8})
      ring(stick,RED,.5,3.5,.25,CFrame.lookAt(stick,from)*CFrame.Angles(0,math.rad(90),0),.2)
     end
     -- Movement feedback uses the shared movement policy (zero camera displacement), never a second FOV owner.
    end
   end
   local dir=tip-from
   if dir.Magnitude>=.05 then
    cup.CFrame=CFrame.lookAt(tip,tip+dir)*CFrame.Angles(0,math.rad(90),0)
    shaft.CFrame=CFrame.lookAt(tip-dir.Unit,tip)
    rope.Size=Vector3.new(.12,.12,dir.Magnitude);rope.CFrame=CFrame.lookAt(from+dir/2,tip)
   end
   if g.stuck and(root.Position-to).Magnitude<5 then
    clearGrapple(g)
    burst(to,{tex=TEX.smoke or TEX.glow,c1=PEARL,c2=PEARL,n=10,speed=14,life=.45,s0=1.8,s1=3,light=.05,t0=.4})
   end
  end)
 end)
 if not ok then clearGrapple(g);return end
 grappleVisuals[char]=g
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
		if not logged and t > RISE + 0.2 and game.PlaceId == <place id> then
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
H.n9fly = function(to, T, id, h, expectedCharacter, guardedDelivery)
 -- Bind candidate launch delivery to its original body, never a replacement character.
 if guardedDelivery and expectedCharacter~=player.Character then return end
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
  if itemActiveRideGuardOn()and(player.Character~=char or player:GetAttribute('InRound')~=true or root.Parent~=char or char:FindFirstChild('HumanoidRootPart')~=root)then st.stop(true)return end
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
if game.PlaceId == <place id> then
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
	if game.PlaceId == <place id> and kind ~= "n9trail" then print("[Nov9Client] fx " .. kind) end
	local ok, err = pcall(f, ...)
	if not ok then warn("[Nov9Client] " .. tostring(kind) .. ": " .. tostring(err)) end
end)
NC.H = H
print("[Nov9Client] ready")
return nil
````

## s0490-part-1

Path: `StarterPlayer/StarterPlayerScripts/PreviewDensityLab_UNVERIFIED.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `a31280faee4e0ee5b5238cf0ade69a459de7a2a039ee6d73aab116c7cc3e670c`.

````lua
-- UNPUBLISHED COMPARISON LAB ONLY. No claim of improved quality.
-- Original BlessingsView and every asset remain unchanged.
-- Owner-only, opt-in button. Captures one actual selected rig into frozen matched views.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
if game.CreatorType ~= Enum.CreatorType.User or player.UserId ~= game.CreatorId then return end
local pg = player:WaitForChild("PlayerGui")
local gui = Instance.new("ScreenGui")
gui.Name = "SOPPreviewDensityLab_UNVERIFIED"
gui.ResetOnSpawn = false
gui.DisplayOrder = 1000
gui.IgnoreGuiInset = false
local function make(class, props, parent)
 local o = Instance.new(class)
 for k,v in pairs(props) do o[k] = v end
 o.Parent = parent
 return o
end
local function label(text, parent)
 return make("TextLabel", {BackgroundColor3=Color3.fromRGB(18,24,38),BackgroundTransparency=0,TextColor3=Color3.new(1,1,1),Text=text,TextSize=16,Font=Enum.Font.SourceSans,TextWrapped=true,BorderSizePixel=0}, parent)
end
local function button(text, parent)
 return make("TextButton", {BackgroundColor3=Color3.fromRGB(35,74,120),TextColor3=Color3.new(1,1,1),Text=text,TextSize=16,Font=Enum.Font.SourceSansBold,BorderSizePixel=0,AutoButtonColor=true}, parent)
end
local launch = button("Preview quality lab (unverified)", gui)
launch.AnchorPoint = Vector2.new(0.5,1)
launch.Position = UDim2.new(0.5,0,1,-8)
launch.Size = UDim2.fromOffset(260,32)
local lab = make("Frame", {Name="Lab",BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Visible=false}, gui)
local title = label("Frozen same rig/view. A: ScreenGui. B: SurfaceGui. No quality claim.", lab)
local leftTitle = label("A: current ScreenGui renderer",lab)
local rightTitle = label("B: SurfaceGui canvas 1x",lab)
local info = label("Native check required: painted detail, alignment, clipping, performance.",lab)
local densityButton = button("B canvas: 1x (tap for 2x)",lab)
local close = button("Close lab / restore Blessings",lab)
local aHolder = make("Frame", {Name="Baseline",BackgroundTransparency=1,BorderSizePixel=0},lab)
local bHolder = make("Frame", {Name="SurfaceTarget",BackgroundTransparency=1,BorderSizePixel=0},lab)
-- Opaque masks surround, never under, either test rectangle. No ScreenGui backdrop obscures B.
local masks = {}
for i=1,5 do masks[i]=make("Frame",{BackgroundColor3=Color3.fromRGB(18,24,38),BorderSizePixel=0},lab) end
local plane, surface, aView, bView, originalGui
local wasEnabled = false
local modelA, modelB, relativePivot, camA, camB
local density = 1
local capturedAspect = 1
local frameConnection
local canvasW,canvasH = 0,0
local frameMs = 0
local function layout()
 local s=lab.AbsoluteSize
 if s.X<100 or s.Y<100 then return end
 local gap=18
 local availableW=math.max(48,(s.X-48-gap)/2)
 local availableH=math.max(48,s.Y-162)
 local h=math.floor(math.min(availableH,availableW/capturedAspect))
 local w=math.max(24,math.floor(h*capturedAspect))
 local x=math.floor((s.X-2*w-gap)/2)
 local y=76
 aHolder.Position=UDim2.fromOffset(x,y) aHolder.Size=UDim2.fromOffset(w,h)
 bHolder.Position=UDim2.fromOffset(x+w+gap,y) bHolder.Size=UDim2.fromOffset(w,h)
 title.Position=UDim2.fromOffset(12,4) title.Size=UDim2.new(1,-24,0,36)
 leftTitle.Position=UDim2.fromOffset(x,40) leftTitle.Size=UDim2.fromOffset(w,32)
 rightTitle.Position=UDim2.fromOffset(x+w+gap,40) rightTitle.Size=UDim2.fromOffset(w,32)
 info.Position=UDim2.fromOffset(12,y+h+4) info.Size=UDim2.new(1,-24,0,38)
 densityButton.Position=UDim2.fromOffset(x,y+h+44) densityButton.Size=UDim2.fromOffset(w,34)
 close.Position=UDim2.fromOffset(x+w+gap,y+h+44) close.Size=UDim2.fromOffset(w,34)
 local rects={{0,0,s.X,y},{0,y,x,h},{x+w,y,gap,h},{x+2*w+gap,y,s.X-x-2*w-gap,h},{0,y+h,s.X,s.Y-y-h}}
 for i,r in ipairs(rects)do masks[i].Position=UDim2.fromOffset(r[1],r[2]) masks[i].Size=UDim2.fromOffset(math.max(0,r[3]),math.max(0,r[4])) masks[i].ZIndex=1 end
 for _,o in ipairs({title,leftTitle,rightTitle,info,densityButton,close})do o.ZIndex=4 end
end
local function cleanup()
 if frameConnection then frameConnection:Disconnect() frameConnection=nil end
 if aView then aView:Destroy() aView=nil end
 if surface then surface:Destroy() surface=nil end
 if plane then plane:Destroy() plane=nil end
 modelA,modelB,camA,camB=nil,nil,nil,nil
 lab.Visible=false launch.Visible=true
 if originalGui and originalGui.Parent then originalGui.Enabled=wasEnabled end
 originalGui=nil
end
local function cloneView(source, parent)
 local v=source:Clone()
 v.Name="CapturedViewport"
 v.AnchorPoint=Vector2.zero v.Position=UDim2.fromOffset(0,0) v.Size=UDim2.fromScale(1,1)
 v.Rotation=0 v.Visible=true v.BorderSizePixel=0
 -- Equal opaque matte in BOTH samples, isolating density instead of transparency edge bleed.
 v.BackgroundColor3=source.BackgroundColor3 v.BackgroundTransparency=0
 for _,d in ipairs(v:GetDescendants())do
  if d:IsA("LuaSourceContainer")then d:Destroy()
  elseif d:IsA("BasePart")then d.Anchored=true d.CanCollide=false d.CanTouch=false d.CanQuery=false end
 end
 v.Parent=parent
 local wm=v:FindFirstChildOfClass("WorldModel")
 local model=wm and wm:FindFirstChildOfClass("Model")
 local cam=Instance.new("Camera")
 cam.Name="IndependentCapturedCamera" cam.FieldOfView=source.CurrentCamera.FieldOfView cam.CFrame=source.CurrentCamera.CFrame cam.Parent=v v.CurrentCamera=cam
 if not model then v:Destroy() error("Captured viewport lacks rig")end
 return v,model,cam
end
local function pointAtDepth(camera, x,y, depth)
 local ray=camera:ScreenPointToRay(x,y)
 local localDir=camera.CFrame:VectorToObjectSpace(ray.Direction)
 return camera.CFrame:PointToWorldSpace(localDir*(depth/math.max(0.001,-localDir.Z)))
end
local function update(dt)
 local camera=workspace.CurrentCamera
 if not(camera and plane and surface and modelA and modelB)then return end
 local p,s=bHolder.AbsolutePosition,bHolder.AbsoluteSize
 if s.X<2 or s.Y<2 then return end
 local topLeft=pointAtDepth(camera,p.X,p.Y,2)
 local topRight=pointAtDepth(camera,p.X+s.X,p.Y,2)
 local bottomLeft=pointAtDepth(camera,p.X,p.Y+s.Y,2)
 local center=(topRight+bottomLeft)/2
 plane.Size=Vector3.new((topRight-topLeft).Magnitude,(bottomLeft-topLeft).Magnitude,0.01)
 plane.CFrame=CFrame.lookAt(center,center+camera.CFrame.LookVector*-1,camera.CFrame.UpVector)
 local w,h=math.max(1,math.floor(s.X*density+0.5)),math.max(1,math.floor(s.Y*density+0.5))
 if w~=canvasW or h~=canvasH then canvasW,canvasH=w,h surface.CanvasSize=Vector2.new(w,h)end
 -- Match both snapshots and keep both near the real camera for equal streaming context.
 local viewCF=camera.CFrame*CFrame.new(0,0,-1)
 camA.CFrame=viewCF camB.CFrame=viewCF
 modelA:PivotTo(viewCF*relativePivot) modelB:PivotTo(viewCF*relativePivot)
 frameMs=frameMs*0.94+dt*1000*0.06
 info.Text=string.format("Frozen identical view; B requested canvas %dx%d. Frame interval %.1fms (not a benchmark). Check native pixels; resolution gain UNVERIFIED.",w,h,frameMs)
end
local function capture()
 local blessings=pg:FindFirstChild("BlessingsGUI")
 local source=blessings and blessings:FindFirstChild("RigView",true)
 if not(blessings and blessings.Enabled and source and source:IsA("ViewportFrame") and source.Visible and source.CurrentCamera)then
  launch.Text="Open a loaded 3D blessing preview first"
  task.delay(3,function()if launch.Parent then launch.Text="Preview quality lab (unverified)"end end)
  return
 end
 local ok,err=pcall(function()
  capturedAspect=source.AbsoluteSize.X/math.max(1,source.AbsoluteSize.Y)
  originalGui=blessings wasEnabled=blessings.Enabled
  aView,modelA,camA=cloneView(source,aHolder)
  relativePivot=camA.CFrame:ToObjectSpace(modelA:GetPivot())
  plane=make("Part",{Name="SOPPreviewDensityLab_LocalPlane",Anchored=true,Transparency=1,CanCollide=false,CanTouch=false,CanQuery=false,CastShadow=false,Size=Vector3.new(1,1,0.01)},workspace)
  surface=make("SurfaceGui",{Name="SOPPreviewDensityLab_LocalSurface",Adornee=plane,Face=Enum.NormalId.Front,AlwaysOnTop=true,LightInfluence=0,SizingMode=Enum.SurfaceGuiSizingMode.FixedSize,CanvasSize=Vector2.new(256,256),ClipsDescendants=true,ResetOnSpawn=false},pg)
  bView,modelB,camB=cloneView(source,surface)
  lab.Visible=true launch.Visible=false
  layout()
  -- Hide only the original menu while lab is active; restore exact previous state on close.
  blessings.Enabled=false
  canvasW,canvasH=0,0
  update(1/60)
  frameConnection=RunService.PreRender:Connect(function(dt)
   local pass,problem=pcall(update,dt)
   if not pass then cleanup() warn("[PreviewDensityLab] stopped safely: "..tostring(problem))end
  end)
 end)
 if not ok then cleanup() warn("[PreviewDensityLab] "..tostring(err)) launch.Text="Lab failed; original restored (check output)"end
end
launch.Activated:Connect(capture)
close.Activated:Connect(cleanup)
densityButton.Activated:Connect(function()
 density=density==1 and 2 or 1
 densityButton.Text="B canvas: "..density.."x (tap for "..(density==1 and 2 or 1).."x)"
 rightTitle.Text="B: SurfaceGui canvas "..density.."x"
end)
lab:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
player.CharacterAdded:Connect(function()if lab.Visible then cleanup()end end)
script.Destroying:Connect(function()cleanup()gui:Destroy()end)
gui.Parent=pg
````

## s0491-part-1

Path: `StarterPlayer/StarterPlayerScripts/ResultsChatClear.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `d61be5626f36f25273f52a4cac500ee1f6c1c5fad740e168df3b1ef7f1c719b6`.

````lua
-- ResultsChatClear (Tab, Nov 9 2026 overnight bug fix). On PC the Roblox chat window can sit in the bottom-right corner
-- (ChatPlacement's fallback when it doesn't fit under the lobby buttons), and there it covered the right half of the
-- ROUND RESULTS card (the Battle Pass XP bar and "Next round in Ns" were hidden under the chat; seen in the real client).
-- Now, only while the results card is on screen AND the chat window actually overlaps it, the chat window is hidden;
-- the moment the card goes away it comes back exactly as it was.
-- v2 (same night): the same for the open QUESTS drawer (real client: the chat lines were drawn over the bottom quest's
-- reward chips and CLAIM row, and Roblox's chat window takes the clicks under it on PC). Closed drawer = off screen = no overlap. Phones / tablets / consoles and any chat that doesn't
-- touch the card are left alone. Look-only: no game data, no other script changed.
-- ROLLBACK: disable or delete StarterPlayer.StarterPlayerScripts.ResultsChatClear.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local okT, TCS = pcall(function() return game:GetService("TextChatService") end)
if not okT or not TCS then return end
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

local okDP, DP = pcall(function() return require(RS:WaitForChild("DeviceProfile", 10)) end)
local function isPC()
	if okDP and DP and DP.IsTouch ~= nil then return not DP.IsTouch and not DP.IsConsole end
	return UIS.KeyboardEnabled and UIS.MouseEnabled and not UIS.TouchEnabled
end
local okPH, PanelHud = pcall(function() return require(RS:WaitForChild("PanelHud", 10)) end)
local function panelHiding()
	if not (okPH and PanelHud and PanelHud.state) then return false end
	local ok, st = pcall(PanelHud.state)
	return ok and type(st) == "table" and st.hidden ~= nil
end

local cfg = TCS:FindFirstChildOfClass("ChatWindowConfiguration") or TCS:WaitForChild("ChatWindowConfiguration", 10)
if not cfg then return end

local hiddenByUs = false
local function chatRect()
	local ok, p, s = pcall(function() return cfg.AbsolutePosition, cfg.AbsoluteSize end)
	if not ok or typeof(p) ~= "Vector2" or typeof(s) ~= "Vector2" or s.X < 2 or s.Y < 2 then return nil end
	return p, s
end
local function cardRect_unused(gui)
	local h = gui:FindFirstChild("Holder")
	local face = h and h:FindFirstChild("Face", true)
	local o = face or h
	if not (o and o:IsA("GuiObject")) then return nil end
	local p, s = o.AbsolutePosition, o.AbsoluteSize
	if s.X < 2 or s.Y < 2 then return nil end
	return p, s
end
local function overlap(p1, s1, p2, s2)
	return p1.X < p2.X + s2.X and p2.X < p1.X + s1.X and p1.Y < p2.Y + s2.Y and p2.Y < p1.Y + s1.Y
end

-- what the chat must not cover: each returns the on-screen frame while it is showing, else nil
local TARGETS = {
	function()
		local gui = pg:FindFirstChild("RoundResultsGUI")
		if not (gui and gui:IsA("ScreenGui") and gui.Enabled) then return nil end
		local h = gui:FindFirstChild("Holder")
		return h and (h:FindFirstChild("Face", true) or h)
	end,
	function()
		local gui = pg:FindFirstChild("QuestsGUI")
		if not (gui and gui:IsA("ScreenGui") and gui.Enabled) then return nil end
		local cont = gui:FindFirstChild("Container")
		if not (cont and cont:IsA("GuiObject") and cont.Visible) then return nil end
		return cont:FindFirstChild("Panel", true) or cont
	end,
}
-- Only a drawn card may suppress chat. Hidden ancestors keep their old screen rectangle.
local function targetVisible(o)
 if not (o and o:IsA("GuiObject")) then return false end
 local current=o
 while current and current~=pg do
  if current:IsA("GuiObject") and not current.Visible then return false end
  if current:IsA("ScreenGui") and not current.Enabled then return false end
  current=current.Parent
 end
 return current==pg
end
local function covered(cp, cs)
	local inset = game:GetService("GuiService"):GetGuiInset()
	for _, f in ipairs(TARGETS) do
		local ok, o = pcall(f)
		if ok and targetVisible(o) then
			local kp, ks = o.AbsolutePosition, o.AbsoluteSize
			if ks.X > 2 and ks.Y > 2 and (overlap(cp + Vector2.new(0, inset.Y), cs, kp, ks) or overlap(cp, cs, kp, ks)) then
				return true
			end
		end
	end
	return false
end

local function step()
	if not hiddenByUs then
		if isPC() and cfg.Enabled and not panelHiding() then
			local cp, cs = chatRect()
			if cp and covered(cp, cs) then
				hiddenByUs = true
				cfg.Enabled = false
			end
		end
	else
		if panelHiding() then return end -- a game panel switched chat off meanwhile; it puts it back itself
		-- chat is off, so its rect is the last one it had; re-test with that rect
		local cp, cs = chatRect()
		if cp and covered(cp, cs) then return end
		if not cp and (function() for _, f in ipairs(TARGETS) do local ok, o = pcall(f) if ok and targetVisible(o) then return true end end return false end)() then return end
		hiddenByUs = false
		if cfg.Enabled == false then cfg.Enabled = true end
	end
end

task.spawn(function()
	while true do
		task.wait(0.25)
		pcall(step)
	end
end)
````
