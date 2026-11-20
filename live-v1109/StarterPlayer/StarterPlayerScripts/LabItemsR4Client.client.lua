-- LabItemsR4Client (assistant items lab, lane B, round 4, Oct 15 2026): the client side of the 3 round-4 lab weapons.
-- It plugs into LabItemsClient (same input path: ITEM button / X key / click, same cooldown ring, same FX module) through its
-- extension hooks (_G.SOPLabClient.ext) and adds its own FX handlers to the shared LabItemsFX event table (Lab.H).
-- Look-only: every hit is decided on the server. Low Detail / Visual Effects Off / Particles Low cut the extras.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local IS = RS:WaitForChild("ItemSystem")
local Defs = require(IS:WaitForChild("ItemDefs"))
local Anims = require(IS:WaitForChild("ItemAnims"))
local FX = require(IS:WaitForChild("LabFX"))

local Lab = _G.SOPLabClient
for _ = 1, 600 do
	if Lab and Lab.H and Lab.api and Lab.api.send then break end
	task.wait(0.1)
	Lab = _G.SOPLabClient
end
if not (Lab and Lab.H and Lab.api and Lab.api.send) then warn("[LabItemsR4Client] LabItemsClient is not running") return nil end
local api, H = Lab.api, Lab.H
local WHITE = Color3.new(1, 1, 1)
FX.COL.BubbleWand = { main = Color3.fromRGB(255, 122, 217), hot = Color3.fromRGB(255, 236, 250), edge = Color3.fromRGB(120, 230, 255) }
FX.COL.CometGauntlet = { main = Color3.fromRGB(255, 179, 26), hot = Color3.fromRGB(255, 246, 220), edge = Color3.fromRGB(96, 72, 230) } -- v284: rev3 gold + indigo (was orange/red)
FX.COL.SpringGlove = { main = Color3.fromRGB(255, 70, 70), hot = Color3.fromRGB(255, 236, 150), edge = Color3.fromRGB(255, 200, 60) }
local COL = FX.COL
local R4 = { bubbles = {}, traps = {}, gloves = {}, leaps = {} }
_G.SOPLabR4Client = R4 -- (test handle)
local function now() return os.clock() end
local flat, rootOf, isMe, handleOf = api.flat, api.rootOf, api.isMe, api.handleOf
local function lowFx() return FX.lowFx() end
local function fewer() return lowFx() or player:GetAttribute("ParticleQuality") == "Low" end
local function calm() return player:GetAttribute("ReducedMotion") == true end
local function assets() return IS:FindFirstChild("LabAssets") end

-- a ball part (bubbles): glassy body + an iridescent ForceField shimmer shell (the shell is skipped on low detail)
local function ball(size, color, parent)
	local m = Instance.new("Model")
	m.Name = "LabBubble"
	local b = FX.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(size, size, size), Color = color, Transparency = 0.62, Parent = m })
	b.Material = Enum.Material.Glass
	b.Reflectance = 0.2
	b.Name = "Body"
	local rim = FX.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(size * 0.28, size * 0.28, size * 0.28), Color = WHITE, Transparency = 0.25, Parent = m })
	rim.Name = "Shine"
	if not lowFx() then
		local sh = FX.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(size * 1.04, size * 1.04, size * 1.04), Color = COL.BubbleWand.main, Transparency = 0, Parent = m })
		sh.Material = Enum.Material.ForceField
		sh.Name = "Shimmer"
		local l = Instance.new("PointLight")
		l.Color = COL.BubbleWand.edge l.Brightness = 1.2 l.Range = size * 2.2 l.Shadows = false
		l.Parent = b
	end
	m.Parent = parent or FX.folder()
	return m
end
local function placeBall(m, pos, size, t)
	local wob = calm() and 0 or 0.06
	local sx = size * (1 + wob * math.sin(t * 9))
	local sy = size * (1 - wob * math.sin(t * 9))
	for _, p in ipairs(m:GetChildren()) do
		if p:IsA("BasePart") then
			if p.Name == "Shine" then
				p.CFrame = CFrame.new(pos + Vector3.new(-size * 0.22, size * 0.24, 0))
			else
				local k = p.Name == "Shimmer" and 1.04 or 1
				p.Size = Vector3.new(sx * k, sy * k, sx * k)
				p.CFrame = CFrame.new(pos)
			end
		end
	end
end

-- ===================== aim helpers (only while a round-4 item is in hand) =====================
local aimFolder = nil
local function aimPart(name, color)
	if not aimFolder or not aimFolder.Parent then
		aimFolder = Instance.new("Folder")
		aimFolder.Name = "LabR4Aim"
		aimFolder.Parent = Workspace.CurrentCamera or Workspace
	end
	local p = aimFolder:FindFirstChild(name)
	if not p then
		p = FX.part({ Size = Vector3.new(0.2, 0.05, 1), Color = color, Transparency = 1, Parent = aimFolder })
		p.Name = name
	end
	return p
end
local function hideAim()
	if aimFolder then aimFolder:Destroy() aimFolder = nil end
end
R4.hideAim = hideAim

-- the comet's landing spot: the same search as the server (farthest solid ground along the aim, else right here)
local function rayParams()
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	local ex = {}
	for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(ex, pl.Character) end end
	local bots = Workspace:FindFirstChild("Bots") if bots then table.insert(ex, bots) end
	local fx = Workspace:FindFirstChild("LabFX") if fx then table.insert(ex, fx) end
	if aimFolder then table.insert(ex, aimFolder) end
	p.FilterDescendantsInstances = ex
	return p
end
function R4.cometSpot(root, look, T)
	local feetY = root.Position.Y - 3
	local params = rayParams()
	local d = T.maxDist
	while d >= T.minDist do
		local q = root.Position + look * d
		local r = Workspace:Raycast(Vector3.new(q.X, feetY + T.upTol, q.Z), Vector3.new(0, -(T.upTol + T.downTol), 0), params)
		if r and r.Normal.Y > 0.6 then return r.Position, d end
		d -= T.stepDist
	end
	return Vector3.new(root.Position.X, feetY, root.Position.Z), 0
end

local function aimLook(root)
	local look = flat(api.camLook())
	return look.Magnitude > 0.1 and look.Unit or flat(root.CFrame.LookVector).Unit
end
local gloveCommitted = setmetatable({}, {__mode="k"})
local EXT = {}
EXT.bubblewand = {
	fire = function(c)
		api.playSwing(c)
		FX.sound("Bubbles", handleOf(c.tool), 0.8, 1.15)
		FX.aura(c.tool, true, 30)
		task.delay(0.4, function() FX.aura(c.tool, true, 6) end)
		api.send(c.id, { phase = "release", dir = api.camLook() })
	end,
	aim = function(c, root, ok)
		-- Nov 2: the bubble flies where the crosshair is; the shared crosshair is the aim (no coloured line)
		if api.aimDraw and api.aimDraw(c.id, c.def, root, ok) then return end
		local look = aimLook(root)
		local L = c.def.lab.range
		local line = aimPart("WandLine", COL.BubbleWand.main)
		line.Size = Vector3.new(0.18, 0.05, L)
		local a = root.Position - Vector3.new(0, 2.9, 0) + look * (L / 2 + 1.5)
		line.CFrame = CFrame.lookAt(a, a + look)
		line.Transparency = ok and 0.6 or 0.88
	end,
	unequip = hideAim,
}
EXT.comet = {
	fire = function(c)
		api.playSwing(c)
		FX.sound("Rocket", handleOf(c.tool), 0.7, 1.1)
		FX.aura(c.tool, true, 40)
		task.delay(0.9, function() FX.aura(c.tool, true, 6) end)
		api.send(c.id, { phase = "release", dir = api.camLook() })
	end,
	aim = function(c, root, ok)
		local T = c.def.lab
		local spot, d = R4.cometSpot(root, aimLook(root), T)
		if T.dash and api.aimDraw then -- v361 COMET DASH: the dash strip to where you stop + the stop box (AimIndicators)
			if api.aimDraw(c.id, c.def, root, ok, { dashLen = math.max(0.5, d) }) then return end
		end
		local ring = aimPart("CometSpot", COL.CometGauntlet.main)
		ring.Shape = Enum.PartType.Cylinder
		ring.Size = Vector3.new(0.12, T.radius * 2, T.radius * 2)
		ring.CFrame = CFrame.new(spot + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90))
		ring.Transparency = ok and (d > 0 and 0.72 or 0.86) or 0.93
		local dot = aimPart("CometDot", COL.CometGauntlet.hot)
		dot.Shape = Enum.PartType.Cylinder
		dot.Size = Vector3.new(0.14, 2.2, 2.2)
		dot.CFrame = CFrame.new(spot + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90))
		dot.Transparency = ok and 0.45 or 0.9
	end,
	unequip = hideAim,
}
EXT.springglove = {
	fire = function(c)
		api.playSwing(c)
		FX.sound("LabSwing", handleOf(c.tool), 0.6, 1.2)
		api.send(c.id, { phase = "release", dir = api.camLook() })
	end,
	aim = function(c, root, ok)
		local pending=gloveCommitted[player.Character]
		if pending then hideAim() if api.aimHide then api.aimHide() end return end
		-- Nov 2: the glove's reach as the shared thin white outline (AimIndicators "shortfat"), not a red line
		if api.aimDraw and api.aimDraw(c.id, c.def, root, ok) then return end
		local look = aimLook(root)
		local L = c.def.lab.reach
		local line = aimPart("GloveLine", COL.SpringGlove.main)
		line.Size = Vector3.new(0.22, 0.05, L)
		local a = root.Position - Vector3.new(0, 2.9, 0) + look * (L / 2 + 1.4)
		line.CFrame = CFrame.lookAt(a, a + look)
		line.Transparency = ok and 0.5 or 0.86
		local tip = aimPart("GloveTip", COL.SpringGlove.hot)
		tip.Size = Vector3.new(1.4, 0.06, 0.3)
		local b = root.Position - Vector3.new(0, 2.88, 0) + look * (L + 1.4)
		tip.CFrame = CFrame.lookAt(b, b + look)
		tip.Transparency = ok and 0.35 or 0.86
	end,
	unequip = hideAim,
}
for k, v in pairs(EXT) do Lab.ext[k] = v end
R4.EXT = EXT

-- ===================== effects everyone sees (from the server) =====================
-- BUBBLE WAND: the flying bubble, the trap around the victim, the pop
H.bubbleShot = function(id, char, pos, dir, speed, range, token, delay)
	local m = ball(3.2, Color3.fromRGB(200, 245, 255))
	local b = { m = m, pos = pos, dir = dir, speed = speed, range = range, t0 = now() + (delay or 0), born = now(), travelled = 0, char = char }
	R4.bubbles[token] = b
	placeBall(m, pos, 0.6, 0)
	if not fewer() then
		local at = Instance.new("Attachment") at.Parent = m:FindFirstChild("Body")
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = FX.TEX.star pe.Color = ColorSequence.new(COL.BubbleWand.hot, COL.BubbleWand.edge)
		pe.LightEmission = 1 pe.Size = NumberSequence.new(0.35, 0) pe.Lifetime = NumberRange.new(0.3, 0.6)
		pe.Rate = 18 pe.Speed = NumberRange.new(0.5, 2) pe.SpreadAngle = Vector2.new(180, 180)
		pe.Parent = at
	end
	FX.sound("Bubbles", pos, 0.7, 1.1)
	Debris:AddItem(m, (delay or 0) + range / math.max(speed, 1) + 1.5)
end
H.bubbleEnd = function(id, token, pos, caught)
	local b = R4.bubbles[token]
	R4.bubbles[token] = nil
	if b and b.m.Parent then b.m:Destroy() end
	if not caught then
		FX.burst(pos, { color = COL.BubbleWand.hot, color2 = COL.BubbleWand.edge, n = 10, speed = 14, life = 0.3, size = 0.5, tex = "glow" })
		FX.ring(pos, COL.BubbleWand.edge, 0.8, 2.6, 0.22, CFrame.new(pos) * CFrame.Angles(math.rad(90), 0, 0), 0.25)
		FX.sound("BubblePop", pos, 0.6, 1.3)
	end
end
H.bubbleTrap = function(id, model, dur, token, ownerId)
	local root = rootOf(model)
	if not root then return end
	local old = R4.traps[model]
	if old and old.m.Parent then old.m:Destroy() end
	local m = ball(7, Color3.fromRGB(190, 240, 255))
	R4.traps[model] = { m = m, root = root, t0 = now(), dur = dur }
	placeBall(m, root.Position, 7, 0)
	FX.flash(model, COL.BubbleWand.main, 0.3)
	FX.pop(root.Position, COL.BubbleWand.hot, 8, 0.18)
	FX.burst(root.Position, { color = COL.BubbleWand.hot, color2 = COL.BubbleWand.main, n = 18, speed = 20, life = 0.4, size = 0.7, tex = "star" })
	FX.word(root, "BUBBLED!", COL.BubbleWand.main, true)
	FX.sound("Bubbles", root, 1, 0.9)
	if isMe(model) then FX.tint(Color3.fromRGB(255, 200, 245), 0.4) FX.shake(1.2, 0.2) end
	api.attackerFeel(ownerId, false)
	Debris:AddItem(m, (dur or 1.5) + 1)
end
H.bubblePop = function(id, model, pos, ownerId)
	local tr = R4.traps[model]
	R4.traps[model] = nil
	if tr and tr.m.Parent then tr.m:Destroy() end
	local col = COL.BubbleWand
	FX.pop(pos, col.hot, 9, 0.16)
	FX.ring(pos, col.edge, 2, 7, 0.28, CFrame.new(pos) * CFrame.Angles(math.rad(90), 0, 0), 0.35)
	FX.ring(pos, col.main, 1.5, 6, 0.3, nil, 0.3)
	FX.burst(pos, { color = col.hot, color2 = col.edge, n = 26, speed = 30, life = 0.45, size = 0.6, spread = 180, tex = "glow" })
	FX.light(pos, col.edge, 5, 14, 0.25)
	FX.sound("BubblePop", pos, 1, 0.95)
end

-- COMET GAUNTLET: the comet trail while flying, a warning marker where it lands, then the crash
H.leap = function(id, char, from, to, T, h, dist, rad, isDash)
	local root = rootOf(char)
	local col = COL.CometGauntlet
	local feet = from - Vector3.new(0, 3, 0)
	FX.ring(feet + Vector3.new(0, 0.3, 0), col.hot, 1, 5, 0.3, nil, 0.4)
	FX.burst(feet, { color = col.hot, color2 = col.main, n = 14, speed = 20, life = 0.35, size = 0.8, spread = 70, tex = "smoke",
		cf = CFrame.new(feet) * CFrame.Angles(math.rad(90), 0, 0) })
	FX.sound("Rocket", root or from, 0.8, 1.05, 2)
	-- the landing warning: an orange disc on the ground that closes in as the comet comes down (everyone sees it)
	local spot = to - Vector3.new(0, 3, 0)
	local dd = (tonumber(rad) or 9) * 2 -- v361: the disc is the real blast size (the dash's is small)
	local warnDisc = FX.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, dd, dd), Color = col.edge, Transparency = 0.6,
		CFrame = CFrame.new(spot + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90)) })
	FX.tween(warnDisc, T, { Size = Vector3.new(0.12, 3, 3), Transparency = 0.25 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Debris:AddItem(warnDisc, T + 0.1)
	if not root then return end
	local a0 = Instance.new("Attachment") a0.Name = "LabCometA0" a0.Position = Vector3.new(0, 1.2, 0) a0.Parent = root
	local a1 = Instance.new("Attachment") a1.Name = "LabCometA1" a1.Position = Vector3.new(0, -1.2, 0) a1.Parent = root
	local tr = Instance.new("Trail")
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.Color = ColorSequence.new(col.hot, col.edge)
	tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	tr.LightEmission = 1 tr.LightInfluence = 0 tr.Lifetime = 0.35 tr.FaceCamera = true
	tr.Parent = a0
	local list = { a0, a1 }
	if not fewer() then
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = FX.TEX.glow pe.Color = ColorSequence.new(col.hot, col.edge) pe.LightEmission = 1
		pe.Size = NumberSequence.new(1.6, 0) pe.Lifetime = NumberRange.new(0.25, 0.45) pe.Rate = 60
		pe.Speed = NumberRange.new(1, 3) pe.SpreadAngle = Vector2.new(25, 25)
		pe.Parent = a1
		local l = Instance.new("PointLight") l.Color = col.main l.Brightness = 3 l.Range = 14 l.Shadows = false l.Parent = a0
	end
	R4.leaps[char] = list
	task.delay(T + 0.15, function()
		if R4.leaps[char] == list then R4.leaps[char] = nil end
		for _, o in ipairs(list) do if o.Parent then o:Destroy() end end
	end)
end
H.crash = function(id, char, pos, radius)
	local col = COL.CometGauntlet
	local list = R4.leaps[char]
	if list then
		R4.leaps[char] = nil
		for _, o in ipairs(list) do if o.Parent then o:Destroy() end end
	end
	if isMe(char) then
		local hum = char:FindFirstChildOfClass("Humanoid")
		local d = Defs.Items[id]
		if hum and d and d.anims and d.anims.slam then
			pcall(function() Anims.stop(hum, d.anims.swing[1], 0.02) end)
			Anims.play(hum, d.anims.slam, 0.02, 1)
		end
	end
	local g = pos + Vector3.new(0, 0.25, 0)
	FX.pop(g, col.hot, 10, 0.18)
	FX.ring(g, col.hot, 1.5, radius + 3, 0.34, nil, 0.7)
	task.delay(0.05, function() FX.ring(g + Vector3.new(0, 0.1, 0), col.edge, 1, radius + 1, 0.42, nil, 0.4) end)
	task.delay(0.1, function() FX.ring(g + Vector3.new(0, 0.2, 0), WHITE, 1, radius * 0.6, 0.3, nil, 0.25) end)
	FX.burst(g, { color = col.hot, color2 = col.main, n = 30, speed = 48, life = 0.45, size = 1.1, spread = 75, tex = "streak",
		cf = CFrame.new(g) * CFrame.Angles(math.rad(90), 0, 0), orient = Enum.ParticleOrientation.VelocityParallel })
	FX.burst(g, { color = Color3.fromRGB(255, 220, 190), n = 14, speed = 14, life = 0.7, size = 2.4, spread = 85, tex = "smoke",
		cf = CFrame.new(g) * CFrame.Angles(math.rad(90), 0, 0) })
	FX.light(g, col.main, 10, radius * 3, 0.35)
	FX.sound("Boom", g, 0.9, 1.1, 3)
	FX.sound("LabPow", g, 0.8, 0.8)
	FX.word(g + Vector3.new(0, 2, 0), "CRASH!", col.main, true)
	local me = rootOf(api.myChar())
	if me then
		local dd = (me.Position - g).Magnitude
		if isMe(char) then FX.shake(2.0, 0.3) elseif dd < 40 then FX.shake(math.clamp(2.6 - dd / 16, 0.6, 2.4), 0.3) end
	end
end

-- SPRING GLOVE: the glove flies out on its stretching spring and snaps back; the one in the hand hides meanwhile
local GLOVE_KEYS = { "_glove_", "_cuff_", "_seam_", "_star_", "_spring_" }
local function isGlovePart(p)
	for _, k in ipairs(GLOVE_KEYS) do if string.find(p.Name, k, 1, true) then return true end end
	return false
end
local function showHeldGlove(tool, on)
	if not tool then return end
	for _, p in ipairs(tool:GetDescendants()) do
		if p:IsA("BasePart") and isGlovePart(p) then p.LocalTransparencyModifier = on and 0 or 1 end
	end
end
R4.showHeldGlove = showHeldGlove
local function easeOutBack(k) local c1 = 1.9 local c3 = c1 + 1 return 1 + c3 * (k - 1) ^ 3 + c1 * (k - 1) ^ 2 end
H.punch = function(id, char, from, dir, reach, outT, holdT, backT, wall, committed, token)
	local tool = api.toolOf(char)
	local col = COL.SpringGlove
	local A = assets()
	local tpl = A and A:FindFirstChild("SpringGloveHead")
	local m = Instance.new("Model")
	m.Name = "LabGlove"
	local parts = {}
	local spring = nil
	if tpl then
		local pivot = tpl:FindFirstChild("Pivot")
		for _, p in ipairs(tpl:GetChildren()) do
			if p:IsA("BasePart") and p ~= pivot then
				local q = p:Clone()
				q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false
				for _, ch in ipairs(q:GetChildren()) do if not ch:IsA("SpecialMesh") then ch:Destroy() end end
				q.Parent = m
				if string.find(p.Name, "_spring_", 1, true) then spring = { part = q, rel = pivot.CFrame:Inverse() * p.CFrame, size = p.Size }
				else table.insert(parts, { part = q, rel = pivot.CFrame:Inverse() * p.CFrame }) end
			end
		end
	end
	if #parts == 0 then -- (no template: a plain red ball stands in)
		local q = FX.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.2, 1.2, 1.2), Color = col.main, Transparency = 0, Parent = m })
		q.Material = Enum.Material.SmoothPlastic
		table.insert(parts, { part = q, rel = CFrame.new() })
	end
	local glow = FX.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.6, 1.6, 1.6), Color = col.hot, Transparency = 0.7, Parent = m })
	table.insert(parts, { part = glow, rel = CFrame.new(0, 0, -0.5) })
	m.Parent = FX.folder()
	showHeldGlove(tool, false)
	FX.sound("Boing", from, 0.8, 1.15)
	R4.gloves[m] = { m = m, parts = parts, spring = spring, char = char, tool = tool, from = from, dir = dir.Unit, reach = reach,
		committed = committed, token = token, t0 = now(), outT = outT, holdT = holdT, backT = backT, wall = wall, bonked = false }
	Debris:AddItem(m, outT + holdT + backT + 1)
end
function R4.placeGlove(g, t)
	local k
	if t < g.outT then k = easeOutBack(t / g.outT)
	elseif t < g.outT + g.holdT then k = 1
	else k = 1 - math.clamp((t - g.outT - g.holdT) / g.backT, 0, 1) ^ 2 end
	k = math.max(0, k)
	local muzzle = g.from
	local h = g.tool and handleOf(g.tool)
	if not g.committed and h and g.tool.Parent then
		for _, p in ipairs(g.tool:GetChildren()) do
			if p:IsA("BasePart") and string.find(p.Name, "_muzzle_", 1, true) then muzzle = p.Position break end
		end
	end
	local tip = muzzle + g.dir * (g.reach * k)
	local cf = CFrame.lookAt(tip, tip + g.dir)
	for _, q in ipairs(g.parts) do q.part.CFrame = cf * q.rel end
	if g.spring then
		local len = math.max(0.3, (tip - muzzle).Magnitude)
		local mid = muzzle + (tip - muzzle) / 2
		g.spring.part.Size = Vector3.new(g.spring.size.X, g.spring.size.Y, len)
		g.spring.part.CFrame = CFrame.lookAt(mid, mid + g.dir)
	end
	return tip, k
end

-- OFFLINE CANDIDATE: bounded local built-in compression cue, max 12 reusable slots / 36 Parts.
local gloveCues = {}
local function cueClear(s)
	s.char=nil s.token=nil s.tool=nil
	if s.parts then for _,p in ipairs(s.parts) do if p.Parent then p.Transparency=1 end end end
end
local function cueParts(s)
	if s.parts and s.parts[1].Parent then return end
	if s.parts then for _,p in ipairs(s.parts) do p:Destroy() end end
	s.parts={}
	for i=1,3 do
		local p=Instance.new("Part") p.Name="GloveCompression" p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false
		p.Material=Enum.Material.SmoothPlastic p.Color=COL.SpringGlove.hot p.Transparency=1 p.Size=Vector3.new(0.65,0.65,0.12)
		p.Parent=FX.folder() table.insert(s.parts,p)
	end
end
H.gloveWind=function(id,char,dir,duration,token,tool)
	if id~="SpringGlove" or not rootOf(char) or typeof(dir)~="Vector3" or dir.Magnitude<0.5 then return end
	if gloveCommitted[char] and gloveCommitted[char].token>=token then return end
	gloveCommitted[char]={token=token,t0=now(),tool=tool}
	if player:GetAttribute("DisableVisualEffects")==true then return end
	local cam=Workspace.CurrentCamera if cam and (cam.CFrame.Position-rootOf(char).Position).Magnitude>120 then return end
	local slot
	for _,s in ipairs(gloveCues) do if s.char==char then slot=s break elseif not s.char and not slot then slot=s end end
	if not slot and #gloveCues<12 then slot={} table.insert(gloveCues,slot) end
	if not slot then return end -- hard cap: never evict another user's active warning
	cueClear(slot) cueParts(slot)
	slot.char=char slot.dir=dir.Unit slot.t0=now() slot.duration=duration slot.token=token slot.tool=tool
end
H.gloveWindEnd=function(id,char,token,cancelled)
	if gloveCommitted[char] and gloveCommitted[char].token==token then gloveCommitted[char]=nil end
	for _,s in ipairs(gloveCues) do if s.char==char and s.token==token then cueClear(s) end end
	if cancelled then for m,g in pairs(R4.gloves) do if g.token==token and g.char==char then
		R4.gloves[m]=nil if m.Parent then m:Destroy() end showHeldGlove(g.tool,true)
	end end end
end
local function stepGloveCues(t)
	for ch,p in pairs(gloveCommitted) do local hum=ch:FindFirstChildOfClass("Humanoid") if not ch.Parent or not rootOf(ch) or not hum or hum.Health<=0 or not p.tool or p.tool.Parent~=ch then gloveCommitted[ch]=nil end end
	for _,s in ipairs(gloveCues) do if s.char then
		local root=rootOf(s.char) local hum=s.char:FindFirstChildOfClass("Humanoid")
		if not root or not hum or hum.Health<=0 or not s.tool or s.tool.Parent~=s.char
			or player:GetAttribute("DisableVisualEffects")==true then cueClear(s)
		else
			local k=math.clamp((t-s.t0)/math.max(s.duration,0.01),0,1)
			local base=root.Position+Vector3.new(0,0.6,0)+flat(s.dir).Unit*1.4
			local count=lowFx() and 1 or 3
			for i,p in ipairs(s.parts) do
				p.Transparency=i<=count and 0.2 or 1
				local spacing=calm() and 0.3 or (0.8-0.55*k)
				local pos=base+s.dir*(0.3+(i-1)*spacing)
				p.CFrame=CFrame.lookAt(pos,pos+s.dir)
			end
		end
	end end
end
R4.gloveCues=gloveCues

-- the R4 items' own impact words / sounds on top of LabItemsClient's shared hit (flash, pop, light, sparks)
local baseHit = H.hit
H.hit = function(id, model, pos, ownerId, power, tag)
	baseHit(id, model, pos, ownerId, power, tag)
	if id ~= "BubbleWand" and id ~= "CometGauntlet" and id ~= "SpringGlove" then return end
	local root = rootOf(model)
	local p = root and root.Position or pos
	local col = COL[id]
	if id == "BubbleWand" then
		FX.word(root or p, "POP!", col.main, true)
	elseif id == "CometGauntlet" then
		FX.sound("LabPow", p, 0.8, 0.9)
	elseif id == "SpringGlove" then
		FX.sound("Punch", p, 1, 1)
		FX.word(root or p, tag == "punch" and "KAPOW!" or "POW!", col.main, tag == "punch")
		FX.ring(p, col.edge, 1, 4.5, 0.2, CFrame.new(p) * CFrame.Angles(math.rad(90), 0, 0), 0.3)
	end
end
R4.baseHit = baseHit

-- moving things: bubbles (wobble + travel), traps (follow the victim), gloves (out, hold, back)
RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt, 0.1)
	local t = now()
	stepGloveCues(t)
	for token, b in pairs(R4.bubbles) do
		if not b.m.Parent then R4.bubbles[token] = nil
		else
			local grow = math.clamp((t - b.born) / math.max(0.05, b.t0 - b.born + 0.05), 0, 1)
			if t >= b.t0 then
				b.pos = b.pos + b.dir * b.speed * dt
				b.travelled += b.speed * dt
			end
			local bob = calm() and 0 or 0.25 * math.sin((t - b.born) * 6)
			placeBall(b.m, b.pos + Vector3.new(0, bob, 0), 0.6 + 2.6 * grow, t - b.born)
			if b.travelled > b.range + 4 then R4.bubbles[token] = nil b.m:Destroy() end
		end
	end
	for model, tr in pairs(R4.traps) do
		if not tr.m.Parent or not tr.root.Parent then
			R4.traps[model] = nil
			if tr.m.Parent then tr.m:Destroy() end
		else
			placeBall(tr.m, tr.root.Position + Vector3.new(0, 0.2, 0), 7, t - tr.t0)
		end
	end
	for m, g in pairs(R4.gloves) do
		local age = t - g.t0
		if not m.Parent or age >= g.outT + g.holdT + g.backT or (g.committed and (not g.char.Parent or not g.tool or g.tool.Parent ~= g.char or not rootOf(g.char))) then
			R4.gloves[m] = nil
			if m.Parent then m:Destroy() end
			showHeldGlove(g.tool, true)
		else
			local tip = R4.placeGlove(g, age)
			if g.wall and not g.bonked and age >= g.outT then
				g.bonked = true
				FX.burst(tip, { color = COL.SpringGlove.hot, n = 8, speed = 16, life = 0.25, size = 0.5, tex = "star" })
				FX.sound("LabClang", tip, 0.5, 1.4)
			end
		end
	end
end)

return nil
