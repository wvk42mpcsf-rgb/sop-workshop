-- PillarItems11CClient (assistant, Nov 11 2026, SOP Test, item rehaul helper C). The client side of the 13 section-C items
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
AIM.r11c_log = function(c)
	local L = defOf(c)
	local o, d = aimRay()
	local r = Workspace:Raycast(o, d * ((L.range or 220) + 40), excl())
	local p = r and pillAt(r.Position + Vector3.new(0, 0.5, 0))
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
H.r11cLog = function(cap, rel, half, warnT, time, dia)
	if not (cap and rel) then return end
	local len = half * 2
	local shadow = P({ Shape = Enum.PartType.Block, Size = Vector3.new(len, 0.12, dia), Color = NAVY, Transparency = 0.55 })
	local log = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(len, dia, dia), Color = C(196, 140, 90), Transparency = 1 })
	local capL = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, dia * 0.8, dia * 0.8), Color = PEARL, Transparency = 1 })
	local capR = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, dia * 0.8, dia * 0.8), Color = PEARL, Transparency = 1 })
	local st = { cap = cap, rel = rel, half = half, warn = warnT, time = time, dia = dia, age = 0, parts = { shadow, log, capL, capR }, rolled = false }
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
H.r11cStar = function(cap, rel, shadowT, radius)
	if not (cap and rel) then return end
	local sh = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, 1, 1), Color = NAVY, Transparency = 0.6 })
	local s = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(2.2, 2.2, 2.2), Color = GOLD, Material = Enum.Material.Neon, Transparency = 1 })
	local N12s = BC.n12fx()
	local starM = N12s and N12s.starPart()
	if starM then s:Destroy() s = starM s:SetAttribute("N12Spin", true)
	elseif N12s then s.Material = Enum.Material.SmoothPlastic s.Color = C(255, 196, 46) end -- no star shape in the lib: at least not a neon ball
	if N12s then s:SetAttribute("N12Star", true) end
	table.insert(stars, { cap = cap, rel = rel, shadow = shadowT, radius = radius, age = 0, parts = { sh, s } })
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
H.r11cRecEnd = function() end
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
