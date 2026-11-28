# v1387 source pack 21

Dated Nov 28, 2026 reference, exported Nov 28. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0221-part-1

Path: `ServerScriptService/PillarItemsNov9Server.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `2717b77263dccf21bf6b7f6ee0ca55f0a7d0be8dceb5dc38dc85e22e7ca4e6b5`.

````lua
local function deferredItemGuardOn()
 local f=game:GetService('ReplicatedStorage'):FindFirstChild('ItemDeferredGuardCandidate')
 return f and f:IsA('BoolValue')and f.Value==true
end
local function deferredItemActorActive(char,root,player)
 if not char or not char.Parent or not root or root.Parent~=char or char:FindFirstChild('HumanoidRootPart')~=root then return false end
 local hum=char:FindFirstChildOfClass('Humanoid')
 if not hum or hum.Health<=0 then return false end
 if player and(not player.Parent or player.Character~=char or player:GetAttribute('InRound')~=true)then return false end
 return true
end
local function prelaunchDevToolsOn()
 local f=game:GetService("ReplicatedStorage"):FindFirstChild("PrelaunchDevToolsNov13")
 return f and f:IsA("BoolValue")and f.Value==true
end
local function aimFeelOn()
 local v=game:GetService("ReplicatedStorage"):FindFirstChild("AimFeelNov12")
 return v and v:IsA("BoolValue") and v.Value==true
end
-- PillarItemsNov9Server (Tab, Nov 9 2026 overnight, SOP Test). The server side of the NOV 9 ITEM SET
-- (ReplicatedStorage.ItemSystem.ExtraDefs_Nov9). Owner, Nov 8 11:00 PM: items must work every time, hit with IMPACT
-- (send people flying), insane VFX, real-looking models. Pillars-genre set: crossing items + knock items.
--   Shockwave Orb  slam: everyone near you is blasted up and away, and YOU are launched to the pillar you face
--   Bridge Roll    a plank bridge rolls out from your pillar to the pillar you face (9 s, then it crumbles)
--   Bounce Pad     drop a spring pad: anyone who steps on it is flung to the pillar it points at (10 s)
--   Boxing Glove   a spring glove punches whoever's in front clean off (2 punches; a miss costs nothing)
--   Bubble Trap    throw a bubble: it traps a rival and floats them out over the water (a hit pops it)
--   Soap Bar       throw it at a pillar: the whole top goes slippery for 6 s and knocks there hit 1.6x
--   Reel Rod       hook the rival you aim at and yank them off their pillar (a miss costs nothing)
--   Pop-Up Fort    walls burst up around you for 5 s, shoving everyone out; inside you can't be knocked
-- Plugs into LabItemsServer's HANDLERS (ItemHandler's gating runs first: round / GO! / frozen / rate limit). Every push goes
-- through ItemHandler.pushItem (shields, Tank, kill credit, every modifier = the game's own). No HP damage. Bots use them too
-- (ExtraDefs_Nov9 bot.use). Effects ride ReplicatedStorage.Nov9ItemsFX (PillarItemsNov9Client draws them). Locked scripts untouched.
-- ROLLBACK: Disabled = true (the 8 items then do nothing) or move their Tools out of ServerStorage.Items.
local task = (function() local ok, W = pcall(function() return require(game:GetService("ServerScriptService"):WaitForChild("SOPWorldClock", 10)) end) return ok and type(W) == "table" and W.task or task end)()
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local Lab
for _ = 1, 900 do
	Lab = _G.SOPLabItems
	if Lab and Lab.HANDLERS and Lab.consume and Lab.setCd then break end
	task.wait(0.1)
end
if not (Lab and Lab.HANDLERS) then warn("[Nov9Items] LabItemsServer not running; Nov 9 items inert") return nil end
local CombatUtil = require(SSS:WaitForChild("CombatUtil"))
local KnockTag = nil
pcall(function() KnockTag = require(SSS:WaitForChild("KnockTag", 5)) end)

local fxEv = RS:FindFirstChild("Nov9ItemsFX")
if not fxEv then fxEv = Instance.new("RemoteEvent") fxEv.Name = "Nov9ItemsFX" fxEv.Parent = RS end
local N9 = { version = 1, stats = { uses = {}, hits = {}, refused = 0, misses = 0, launches = 0 } }
_G.SOPItemsNov9 = N9
local function now() return os.clock() end
local function fxAll(...) fxEv:FireAllClients(...) end
local function fxTo(p, ...) if p then fxEv:FireClient(p, ...) end end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude > 0.05 then return f.Unit end return fb or Vector3.new(0, 0, -1) end
local function finite(v)
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z and math.abs(v.X) < 1e6 and math.abs(v.Y) < 1e6 and math.abs(v.Z) < 1e6
end
local C = Color3.fromRGB
local function isUse(a) return a.phase == "release" or a.phase == "swing" or a.phase == "use" end
local function folder()
	local f = Workspace:FindFirstChild("Nov9Items")
	if not f then f = Instance.new("Folder") f.Name = "Nov9Items" f.Parent = Workspace end
	return f
end
local function log(s) if prelaunchDevToolsOn()then print("[Nov9] " .. s)end end
local DBG_ALT = 11820914401
local function dbg(player, msg)
	if game.PlaceId == <place id> and player and player.UserId == DBG_ALT then pcall(function() fxEv:FireClient(player, "n9testStats", "DBG " .. msg) end) end
end
local function who(char, player) return player and player.Name or (char and char.Name) or "?" end

local function refuse(player, id, text)
	N9.stats.refused += 1
	fxTo(player, "n9refuse", id, text)
	return false
end
local function spend(char, def, player, tool, delay)
	Lab.setCd(char, def.id, def.lab.cooldown or def.cooldown or 0.8, player)
	Lab.consume(tool, def, delay or 0.4)
	N9.stats.uses[def.id] = (N9.stats.uses[def.id] or 0) + 1
	log(def.id .. " used by " .. who(char, player))
end
local function softCd(char, def, player, t) Lab.setCd(char, def.id, t or 0.45, player) end

-- the aim: a player's crosshair ray (a.dir, a.origin), a bot's dir toward its target; else the body's facing
local function aimOf(char, root, a)
	local head = char:FindFirstChild("Head")
	local hp = head and head.Position or (root.Position + Vector3.new(0, 1.5, 0))
	local dir = (finite(a.dir) and a.dir.Magnitude > 0.3) and a.dir.Unit or root.CFrame.LookVector
	local origin = (finite(a.origin) and (a.origin - hp).Magnitude < 140) and a.origin or hp
	return origin, dir, hp
end

-- one knock through the game's own push. Returns true when it landed.
local function hit(e, dir, power, lift, knocker, ownerId, id, kind, gainPower)
	local ih = _G.SOPItemHandler
	if not ih or not ih.push then return false end
	local ipush = ih.pushItem or ih.push
	if CombatUtil.isProtected(e.model) then
		pcall(ipush, e.root, dir, power, lift, knocker)
		fxAll("n9block", id, e.model, e.root.Position)
		return false
	end
	-- KNOCKFIX Nov 10c (Tab, the owner 10:18 PM Nov 10 'fix 2 1 and 3'; switch ReplicatedStorage.KnockFixNov10c, false = v1012 exactly)
	-- gainPower = the hit's v1012 strength: the shove is smaller, but it still ADDS the same % as before (and keeps its big hit look)
	local kfG = (gainPower and CombatUtil.kfOn and CombatUtil.kfOn() and CombatUtil.dmgGain) and CombatUtil.dmgGain(gainPower) or nil
	if kfG then CombatUtil._nextGain = kfG end
	local okP, ok = pcall(ipush, e.root, dir, power, lift, knocker)
	if kfG then CombatUtil._nextGain = nil end
	if okP and ok then
		e.model:SetAttribute("LastItemHit", now())
		N9.stats.hits[id] = (N9.stats.hits[id] or 0) + 1
		fxAll("n9hit", id, e.model, e.root.Position, ownerId, unitFlat(dir), (kfG and gainPower) or power, kind)
		return true
	end
	return false
end
N9.hit = hit

-- ===================== pillars =====================
local pc, pcT = nil, 0
local function waterY()
	local PX = _G.SOPPillarExtras
	if PX and PX.waterY then local ok, y = pcall(PX.waterY) if ok and type(y) == "number" then return y end end
	return 0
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
N9.pillars, N9.pillarUnder, N9.facingPillar = pillars, pillarUnder, facingPillar

-- ===================== flights (a client flies its own body; the server flies bots) =====================
local function standH(char, root)
	local hum = char:FindFirstChildOfClass("Humanoid")
	local ok, h = pcall(function()
		if hum.RigType == Enum.HumanoidRigType.R6 then return 3 end
		return hum.HipHeight + root.Size.Y / 2
	end)
	return (ok and type(h) == "number" and h > 0.8 and h < 20) and h or 3
end
local function landingOn(p, from)
	local back = unitFlat(from - p.center, Vector3.new(1, 0, 0))
	return p.center + back * math.min(p.r * 0.25, 6)
end
local function flightT(from, to) return math.clamp(0.6 + flat(to - from).Magnitude / 120, 0.75, 1.9) end
local function ballistic(from, to, T)
	local g = Workspace.Gravity
	return Vector3.new((to.X - from.X) / T, (to.Y - from.Y + 0.5 * g * T * T) / T, (to.Z - from.Z) / T)
end
N9.ballistic = ballistic
-- an arc path of height h (a float / a zip): position s in 0..1 is lerp(from, to, s) + up * 4h s(1 - s)
local function arcVel(from, to, T, h, t)
	local s = math.clamp(t / T, 0, 1)
	return (to - from) / T + Vector3.new(0, 4 * h * (1 - 2 * s) / T, 0)
end
N9.arcVel = arcVel
local function fly(char, root, player, toFeet, T, id, h)
 if deferredItemGuardOn()and not deferredItemActorActive(char,root,player)then return end
	N9.stats.launches += 1
	local to = toFeet + Vector3.new(0, standH(char, root), 0)
	char:SetAttribute("N9FlyUntil", now() + T + 0.5)
	fxAll("n9trail", char, T + 0.4, id)
	if player then
  if deferredItemGuardOn()then fxTo(player,"n9fly",to,T,id,h,char,true)else
		fxTo(player, "n9fly", to, T, id, h)
  end
		return
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local old = root:FindFirstChild("N9Fly") if old then old:Destroy() end
	local from = root.Position
	local v0 = h and arcVel(from, to, T, h, 0) or ballistic(from, to, T)
	local bv = Instance.new("BodyVelocity")
	bv.Name = "N9Fly"
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.P = 1e4
	bv.Velocity = v0
	bv.Parent = root
	if hum then pcall(function() hum:ChangeState(Enum.HumanoidStateType.Freefall) end) end
	local t0, g = now(), Workspace.Gravity
	local cn
	cn = RunService.Heartbeat:Connect(function()
		local t = now() - t0
		local landed = t > 0.3 and hum and hum.FloorMaterial ~= Enum.Material.Air
		if not bv.Parent or not root.Parent or root:FindFirstChild("SOPItemKnock") or t > T + 0.5 or landed then
			cn:Disconnect()
			if bv.Parent then bv:Destroy() end
			if root.Parent and not root:FindFirstChild("SOPItemKnock") then
				local v = root.AssemblyLinearVelocity
				pcall(function() root.AssemblyLinearVelocity = Vector3.new(v.X * 0.25, math.min(v.Y, 0), v.Z * 0.25) end)
			end
			return
		end
		bv.Velocity = h and arcVel(from, to, T, h, t) or (v0 - Vector3.new(0, g * t, 0))
	end)
end
N9.fly = fly

local whaleRoundGeneration=0
local Hn = {}
-- ===================== 1. SHOCKWAVE ORB =====================
function Hn.n9_shock(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local pos = root.Position
	local _, dir = aimOf(char, root, a)
	if isBot then
		local e = CombatUtil.nearest(pos, char, 60)
		if e then dir = e.root.Position - pos end
	end
	spend(char, def, player, tool, 0.3)
	fxAll("n9shock", char, pos, L.radius)
	local n = 0
	for _, e in ipairs(CombatUtil.inRadius(pos, char, L.radius)) do
		local away = flat(e.root.Position - pos)
		local k = 1 - 0.3 * math.clamp(away.Magnitude / L.radius, 0, 1)
		local kfP = CombatUtil.kfNum and CombatUtil.kfNum("OrbPower", 56) -- KNOCKFIX Nov 10c: 98 -> 56 (same % added)
		if hit(e, unitFlat(away, unitFlat(dir)), (kfP or L.power) * k, L.lift, knocker, ownerId, def.id, "shock", kfP and L.power * k) then n += 1 end
	end
	-- the user rides the blast: onto the pillar they face, else a big hop forward
	local under = pillarUnder(pos)
	local target = facingPillar(pos, dir, L.selfRange, under)
	local feet = pos - Vector3.new(0, standH(char, root), 0)
	local to, T
	if target then
		to = landingOn(target, pos)
		T = flightT(feet, to)
	else
		to = feet -- no pillar in front: a big safe hop straight up (aim at a pillar to ride the blast over)
		T = 1.15
	end
	task.delay(0.06, function() if char.Parent and root.Parent then fly(char, root, player, to, T, def.id) end end)
	log(("shock hit %d, self -> %s"):format(n, target and target.model.Name or "hop"))
	return true
end

-- ===================== 2. BOXING GLOVE =====================
function Hn.n9_glove(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir, unitFlat(root.CFrame.LookVector))
	-- whoever is in front: within reach (flat), |dy| < 8, inside a wide cone of the aim OR the body's facing; nearest first
	local e, bd = nil, math.huge
	local body = unitFlat(root.CFrame.LookVector, look)
	local near, nd, ndot = nil, math.huge, 0
	for _, x in ipairs(CombatUtil.getTargets(char)) do
		local v = x.root.Position - root.Position
		local f = flat(v)
		local d = f.Magnitude
		local dot = d > 0.5 and math.max(f.Unit:Dot(look), f.Unit:Dot(body)) or 1
		if d < nd then near, nd, ndot = x, d, dot end
		if d <= L.reach and math.abs(v.Y) < 8 and dot >= (L.dot or 0.35) and d < bd then e, bd = x, d end
	end
	if not e then dbg(player, ("glove miss: nearest %s at %.1f studs dot %.2f"):format(near and near.model.Name or "none", nd, ndot)) end
	if not e then
		softCd(char, def, player, 0.45)
		N9.stats.misses += 1
		fxAll("n9glove", char, look, nil)
		return true
	end
	local to = unitFlat(e.root.Position - root.Position, look)
	local hd = (to + look).Magnitude > 0.1 and (to + look).Unit or look
	spend(char, def, player, tool, 0.45)
	fxAll("n9glove", char, look, e.model)
	task.delay(0.07, function()
		local kfP = CombatUtil.kfNum and CombatUtil.kfNum("GlovePower", 58) -- KNOCKFIX Nov 10c: 118 -> 58 (same % added)
		if e.root.Parent then hit(e, hd, kfP or L.power, L.lift, knocker, ownerId, def.id, "glove", kfP and L.power) end
	end)
	return true
end

-- ===================== 3. REEL ROD =====================
local function rayExclChars()
	local prm = RaycastParams.new()
	prm.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { folder() }
	for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(ex, pl.Character) end end
	local bots = Workspace:FindFirstChild("Bots") if bots then table.insert(ex, bots) end
	local lf = Workspace:FindFirstChild("LabFX") if lf then table.insert(ex, lf) end
	local mi = Workspace:FindFirstChild("MovementItems") if mi then table.insert(ex, mi) end
	prm.FilterDescendantsInstances = ex
	return prm
end
local function aimTarget(char, origin, dir, range, assist)
	local best, bs = nil, math.huge
	for _, e in ipairs(CombatUtil.getTargets(char)) do
		local v = e.root.Position - origin
		local along = v:Dot(dir)
		if along > 2 and along < range then
			local perp = (v - dir * along).Magnitude
			if perp <= 3.5 + along * (assist or 0.07) then
				local s = perp / math.max(along, 1) + along * 0.0015
				if s < bs then
					local r = Workspace:Raycast(origin, v, rayExclChars())
					if not r then best, bs = e, s end
				end
			end
		end
	end
	return best
end
function Hn.n9_reel(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local origin, dir, hp = aimOf(char, root, a)
	local e = aimTarget(char, hp, dir, L.range, 0.08)
	if not e and origin ~= hp then e = aimTarget(char, origin, dir, L.range + 20, 0.06) end
	if not e then
		softCd(char, def, player, 0.6)
		N9.stats.misses += 1
		fxAll("n9reel", char, dir, nil, L.range)
		return true
	end
	spend(char, def, player, tool, 0.9)
	fxAll("n9reel", char, dir, e.model, L.range)
	task.delay(L.hookTime or 0.22, function()
		if not (e.root.Parent and root.Parent) then return end
		local to = flat(root.Position - e.root.Position)
		local d = to.Magnitude
		local pw, lift
		if d < (L.near or 30) then
			pw, lift = L.nearPower or 105, 0.55 -- close: over your shoulder and off the far side
		else
			pw, lift = math.clamp(d * 0.72, 62, 108), 0.42 -- across a gap: yanked out into it
		end
		local gp = nil -- KNOCKFIX Nov 10c: close 105 -> 56, across a gap 62..108 -> 62 (the longest yanks, 86+ studs away, no longer go past 62) (same % added)
		if CombatUtil.kfOn and CombatUtil.kfOn() and CombatUtil.kfNum then
			gp = pw
			if d < (L.near or 30) then
				pw = CombatUtil.kfNum("ReelNearPower", 56)
			else
				local lo = CombatUtil.kfNum("ReelFarMin", 62)
				pw = math.clamp(d * 0.72, lo, math.max(lo, CombatUtil.kfNum("ReelFarMax", 62)))
			end
		end
		if hit(e, unitFlat(to, dir), pw, lift, knocker, ownerId, def.id, "reel", gp) then fxAll("n9reelYank", char, e.model) end
	end)
	return true
end

-- ===================== 4. BUBBLE TRAP =====================
local shotN = 0
-- Only these legacy item flights register here; round reset disconnects before another hit query.
local flightConns={}
local function flightStep(fn)
 local cn
 cn=RunService.Heartbeat:Connect(function(...) if flightConns[cn] then fn(...) end end)
 flightConns[cn]=true
 return {Disconnect=function() flightConns[cn]=nil;cn:Disconnect() end}
end
local function clearFlights()
 for cn in pairs(flightConns) do cn:Disconnect() end
 table.clear(flightConns)
end

local bubbled = setmetatable({}, { __mode = "k" })
local bubbleEnd=setmetatable({},{__mode="k"})
local function trap(e, fromPos, def, knocker, ownerId)
	local L = def.lab
	if CombatUtil.isProtected(e.model) then fxAll("n9block", def.id, e.model, e.root.Position) return false end
 if bubbleEnd[e.model] then bubbleEnd[e.model](false,true) end
	local old = e.root:FindFirstChild("SOPBubble") if old then old:Destroy() end
	local bp = Instance.new("BodyPosition")
	bp.Name = "SOPBubble" -- (a knock that lands destroys SOPBubble: a hit pops the bubble, the game's own rule)
	bp.MaxForce = Vector3.new(6e4, 6e4, 6e4)
	bp.P = 9000
	bp.D = 650
	local p0 = e.root.Position
	bp.Position = p0
	bp.Parent = e.root
	if knocker and KnockTag and not CombatUtil.isSelfKnock(e.model, knocker) then pcall(function() KnockTag:tag(e.model, knocker) end) end
	e.model:SetAttribute("LabBubbled", true)
	e.model:SetAttribute("N9BubbleUntil", now() + L.hold)
	e.model:SetAttribute("LastItemHit", now())
	local away = unitFlat(p0 - fromPos)
	-- float out toward the nearest open water: away from the thrower, bent outward from the pillar's middle
	local pl = pillarUnder(p0, 3)
	if pl then
		local out = unitFlat(p0 - pl.center, away)
		away = (away + out * 1.2).Unit
		away = unitFlat(away)
	end
	local tok = {}
	bubbled[e.model] = tok
	N9.stats.hits[def.id] = (N9.stats.hits[def.id] or 0) + 1
	fxAll("n9bubbleTrap", e.model, L.hold)
	log("bubble trapped " .. e.model.Name)
	-- Nov 10 2026 DAMAGE %: being bubbled counts as a hit (+% like a 72 push = 14 %) and the float-out drift is x(1 + %/100)
	local dmgM = 1
	if CombatUtil.dmgHit then
		local okD, mD = pcall(CombatUtil.dmgHit, e.model, L.dmgPower or 72)
		if okD and type(mD) == "number" and mD == mD and mD > 0 then dmgM = mD end
	end
	local t0 = now()
	local cn
	local ended=false
	local function finish(popped,silent)
  if ended then return end;ended=true
		if cn then cn:Disconnect() cn = nil end
		if bubbled[e.model] == tok then
   bubbled[e.model]=nil;bubbleEnd[e.model]=nil
   e.model:SetAttribute("LabBubbled",nil);e.model:SetAttribute("N9BubbleUntil",nil)
  end
		if bp.Parent then bp:Destroy() end
		if not silent then fxAll("n9bubblePop", e.model, e.root.Position, popped) end
	end
 bubbleEnd[e.model]=finish
	cn = RunService.Heartbeat:Connect(function()
		local t = now() - t0
		if e.model:FindFirstChild("HumanoidRootPart")~=e.root then finish(false,true) return end
		if not bp.Parent or not e.root.Parent or bubbled[e.model] ~= tok then finish(true) return end
		local hum = e.model:FindFirstChildOfClass("Humanoid")
		if (hum and hum.Health <= 0) or t >= L.hold then finish(false) return end
		local s = t / L.hold
		local rise = math.min(1, t / 0.6) * L.rise
		local drift = L.drift * dmgM * (s * s * (3 - 2 * s))
		bp.Position = p0 + away * drift + Vector3.new(0, rise + math.sin(t * 5) * 0.6, 0)
	end)
	return true
end
function Hn.n9_bubble(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local origin, dir, hp = aimOf(char, root, a)
	-- a player aims with the camera ray: the bubble flies from the hand toward where that ray points
	local aimPt = origin + dir * 90
	local r = Workspace:Raycast(origin, dir * 160, rayExclChars())
	if r then aimPt = r.Position end
	local start = hp + unitFlat(dir) * 2
	local v = aimPt - start
	if v.Magnitude < 1 then v = dir end
	local vel = v.Unit * L.speed + Vector3.new(0, 4, 0)
	spend(char, def, player, tool, 0.4)
	shotN += 1
	local id = shotN
	local G = L.grav or 14
	local maxT = L.range / L.speed
	fxAll("n9bubbleShot", id, char, start, vel, G, maxT)
	local t0 = now()
	local last = start
	local prm = rayExclChars()
	local cn
	cn = flightStep(function()
		local t = now() - t0
		local p = start + vel * t - Vector3.new(0, 0.5 * G * t * t, 0)
		local seg = p - last
		local wall = seg.Magnitude > 0.01 and Workspace:Raycast(last, seg, prm)
		local found
		for _, e in ipairs(CombatUtil.getTargets(char)) do
			local c = e.root.Position
			-- distance from the segment last..p
			local ab = p - last
			local s = ab.Magnitude > 0.01 and math.clamp((c - last):Dot(ab) / ab:Dot(ab), 0, 1) or 1
			if (last + ab * s - c).Magnitude <= L.radius then found = e break end
		end
		last = p
		if found then
			cn:Disconnect()
			fxAll("n9bubbleEnd", id, found.root.Position, found.model)
			trap(found, root.Position, def, knocker, ownerId)
		elseif wall or t >= maxT then
			cn:Disconnect()
			N9.stats.misses += 1
			fxAll("n9bubbleEnd", id, wall and wall.Position or p, nil)
		end
	end)
	return true
end

-- ===================== 5. SOAP BAR =====================
local soaped = {} -- [pillarModel] = untilT
function Hn.n9_soap(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local origin, dir, hp = aimOf(char, root, a)
	local pl
	if isBot then
		local e = aimTarget(char, hp, dir, L.range, 0.2)
		pl = e and pillarUnder(e.root.Position, 2)
	else
		local r = Workspace:Raycast(origin, dir * (L.range + 40), rayExclChars())
		if r then pl = pillarUnder(r.Position + Vector3.new(0, 0.5, 0), 2) end
		if not pl and not aimFeelOn() then
			-- aim assist: the pillar top closest to the aim ray
			local bs = math.huge
			for _, p in ipairs(pillars()) do
				local v = p.center - origin
				local along = v:Dot(dir)
				if along > 5 and along < L.range + 40 then
					local perp = (v - dir * along).Magnitude
					if perp < p.r + 6 and perp < bs then pl, bs = p, perp end
				end
			end
		end
	end
	if not pl then softCd(char, def, player, 0.3) return refuse(player, def.id, "Aim at a pillar!") end
	spend(char, def, player, tool, 0.4)
	local land = pl.center + unitFlat(hp - pl.center) * math.min(pl.r * 0.3, 7)
	local T = math.clamp(0.35 + (land - hp).Magnitude / 140, 0.4, 1.1)
	fxAll("n9soapThrow", char, hp + unitFlat(dir) * 1.5, land, T)
	local m = pl.model
 local soapAcceptedGeneration=whaleRoundGeneration
 local soapGuarded=deferredItemGuardOn()
 task.delay(T, function()
  if soapGuarded and(soapAcceptedGeneration~=whaleRoundGeneration or not m.Parent)then return end
  local untilT = now() + L.life
		soaped[m] = untilT
		m:SetAttribute("N9SoapUntil", Workspace:GetServerTimeNow() + L.life)
		fxAll("n9soap", m, pl.center, pl.r, L.life)
		log("soap on " .. m.Name)
	end)
	return true
end
-- soapy pillars: knocks on anyone standing there hit 1.6x (the game's own SOPKnockVuln hook), bots slide (players slide in their client)
local slideBV = setmetatable({}, { __mode = "k" })
local soapAcc = 0
RunService.Heartbeat:Connect(function(dt)
	soapAcc += dt
	if soapAcc < 0.1 then return end
	local step = soapAcc
	soapAcc = 0
	local any = false
	for m, u in pairs(soaped) do
		if now() > u or not m.Parent then soaped[m] = nil m:SetAttribute("N9SoapUntil", nil) else any = true end
	end
	if not any and next(slideBV) == nil then return end
	local list = CombatUtil.getTargets(nil)
	for _, e in ipairs(list) do
		local pl = any and pillarUnder(e.root.Position, 0.5)
		local on = pl and soaped[pl.model] and e.root.Position.Y - pl.center.Y < 8
		if on then
			e.model:SetAttribute("SOPKnockVulnUntil", now() + 0.35)
			e.model:SetAttribute("SOPKnockVuln", 1.6)
			e.model:SetAttribute("N9Soaped", true)
			if e.isBot then
				local bv = slideBV[e.model]
				if not (bv and bv.Parent) then
					bv = Instance.new("BodyVelocity")
					bv.Name = "N9Slide"
					bv.P = 3000
					bv.MaxForce = Vector3.new(9000, 0, 9000)
					bv.Velocity = flat(e.root.AssemblyLinearVelocity)
					bv.Parent = e.root
					slideBV[e.model] = bv
				end
				local out = unitFlat(e.root.Position - pl.center, Vector3.new(1, 0, 0))
				local want = e.hum.MoveDirection * e.hum.WalkSpeed
				local v = bv.Velocity
				v = v + (want - v) * (1 - math.exp(-0.8 * step)) + out * 9 * step
				if v.Magnitude > 30 then v = v.Unit * 30 end
				bv.Velocity = v
				bv.MaxForce = e.root:FindFirstChild("SOPItemKnock") and Vector3.zero or Vector3.new(9000, 0, 9000)
			end
		else
			if e.model:GetAttribute("N9Soaped") then e.model:SetAttribute("N9Soaped", nil) end
			local bv = slideBV[e.model]
			if bv then slideBV[e.model] = nil if bv.Parent then bv:Destroy() end end
		end
	end
	for mdl, bv in pairs(slideBV) do if not mdl.Parent or not bv.Parent then slideBV[mdl] = nil if bv.Parent then bv:Destroy() end end end
end)

-- ===================== 6. BRIDGE ROLL =====================
local WOOD, WOOD2, ROPE, GOLD, NAVY = C(176, 120, 72), C(150, 98, 58), C(232, 214, 176), C(245, 183, 59), C(30, 42, 74)
local function mk(cls, props, parent)
	local p = Instance.new(cls)
	for k, v in pairs(props) do p[k] = v end
	if p:IsA("BasePart") then
		p.Anchored = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
	end
	p.Parent = parent
	return p
end
local function crumble(model, dir)
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			p.CanCollide = false
			p.Anchored = false
			pcall(function()
				p.AssemblyLinearVelocity = Vector3.new(math.random(-8, 8), math.random(-4, 6), math.random(-8, 8))
				p.AssemblyAngularVelocity = Vector3.new(math.random(-6, 6), math.random(-6, 6), math.random(-6, 6))
			end)
			TweenService:Create(p, TweenInfo.new(1.4), { Transparency = 1 }):Play()
		end
	end
	Debris:AddItem(model, 1.6)
end
function Hn.n9_bridge(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local _, dir = aimOf(char, root, a)
	local pos = root.Position
	local under = pillarUnder(pos, 2)
	local target = facingPillar(pos, dir, L.range, under)
	if not target then softCd(char, def, player, 0.3) return refuse(player, def.id, "Face another pillar!") end
	local A
	local f = unitFlat(target.center - pos)
	if under then
		A = under.center + unitFlat(target.center - under.center) * (under.r - 1.5)
	else
		A = pos - Vector3.new(0, standH(char, root), 0)
	end
	local B = target.center - unitFlat(target.center - A, f) * (target.r - 1.5)
	local span = B - A
	local len = span.Magnitude
	if len < 4 then softCd(char, def, player, 0.3) return refuse(player, def.id, "Already there!") end
	spend(char, def, player, tool, 0.4)
	local m = Instance.new("Model")
	m.Name = "N9Bridge"
	m.Parent = folder()
	local fwd = span.Unit
	local right = fwd:Cross(Vector3.new(0, 1, 0))
	if right.Magnitude < 0.1 then right = Vector3.new(1, 0, 0) end
	right = right.Unit
	local up = right:Cross(fwd).Unit
	local W, STEP = L.width or 7, 2.1
	local n = math.max(2, math.ceil(len / STEP))
	local rollT = math.clamp(len / 140, 0.35, 0.9)
	fxAll("n9bridge", m, A, B, rollT, L.life, W)
	log(("bridge %d planks to %s"):format(n, target.model.Name))
	task.spawn(function()
		local t0 = now()
		local post = 0
		for i = 0, n - 1 do
			local s = (i + 0.5) / n
			local c = A + span * s - up * 0.35
			local cf = CFrame.fromMatrix(c, right, up, -fwd)
			local tone = (i % 3 == 0) and WOOD2 or WOOD
			local plank = mk("Part", { Name = "Plank", Size = Vector3.new(W, 0.55, STEP * 0.86), CFrame = cf * CFrame.Angles(0, math.rad((i % 2 == 0) and 0.8 or -0.8), 0),
				Color = tone, Material = Enum.Material.WoodPlanks, CanCollide = true, CanQuery = true, CanTouch = true }, m)
			-- two dark nail strips and gold end caps: a cartoon plank, not a slab
			local strap = mk("Part", { Name = "Strap", Size = Vector3.new(W + 0.3, 0.6, 0.3), CFrame = cf * CFrame.new(0, 0.03, 0), Color = C(110, 72, 44), Material = Enum.Material.Wood, CanCollide = false, CanQuery = false, CanTouch = false }, m)
			-- Nov 12 (ART-B): visual-only Blender plank (RS.ItemModelsNov12Lib.BridgePlank) while RS.ItemModelsNov12 is true.
			-- The collision Plank keeps its exact size/CFrame/CanCollide and just goes invisible; the mesh is named "Plank" too so the
			-- client's crumble-warning shiver (LocalTransparencyModifier on parts named Plank) still reaches it.
			do
				local on = RS:FindFirstChild("ItemModelsNov12")
				local lib = RS:FindFirstChild("ItemModelsNov12Lib")
				local src = lib and lib:FindFirstChild("BridgePlank")
				if on and on.Value == true and src then
					local okV = pcall(function()
						local v = src:Clone()
						v.Name = "Plank"
						v.Size = plank.Size v.CFrame = plank.CFrame
						v.Anchored = true v.CanCollide = false v.CanQuery = false v.CanTouch = false v.CastShadow = true
						v:SetAttribute("N12Visual", true)
						v.Parent = m
					end)
					if okV then plank.Transparency = 1 strap.Transparency = 1 end
				end
			end
			if i % 4 == 0 then
				post += 1
				for _, sd in ipairs({ -1, 1 }) do
					local pc0 = cf * CFrame.new(sd * (W / 2 + 0.1), 1.6, 0)
					mk("Part", { Name = "Post", Size = Vector3.new(0.55, 3.6, 0.55), CFrame = pc0, Color = WOOD2, Material = Enum.Material.Wood, CanCollide = false, CanQuery = false, CanTouch = false }, m)
					mk("Part", { Name = "PostCap", Shape = Enum.PartType.Ball, Size = Vector3.new(0.8, 0.8, 0.8), CFrame = pc0 * CFrame.new(0, 1.9, 0), Color = GOLD, Material = Enum.Material.Metal, CanCollide = false, CanQuery = false, CanTouch = false }, m)
				end
			end
			local due = t0 + rollT * (i + 1) / n
			local wait = due - now()
			if wait > 0.02 then task.wait(wait) end
			if not m.Parent then return end
		end
		-- rope rails, end to end
		for _, sd in ipairs({ -1, 1 }) do
			local mid = A + span / 2 + right * sd * (W / 2 + 0.1) + up * 2.9
			mk("Part", { Name = "Rail", Shape = Enum.PartType.Cylinder, Size = Vector3.new(len, 0.35, 0.35),
				CFrame = CFrame.fromMatrix(mid, fwd, up), Color = ROPE, Material = Enum.Material.Fabric, CanCollide = false, CanQuery = false, CanTouch = false }, m)
		end
	end)
	task.delay(L.life, function() if m.Parent then crumble(m, fwd) fxAll("n9bridgeBreak", A, B) end end)
	return true
end

-- ===================== 7. BOUNCE PAD =====================
local pads = {}
local function buildPad(cf)
	local m = Instance.new("Model")
	m.Name = "N9BouncePad"
	local base = mk("Part", { Name = "Base", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.7, 7.2, 7.2), CFrame = cf * CFrame.new(0, 0.35, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = NAVY, Material = Enum.Material.SmoothPlastic, CanCollide = true, CanQuery = true }, m)
	mk("Part", { Name = "Rim", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 7.6, 7.6), CFrame = cf * CFrame.new(0, 0.55, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = GOLD, Material = Enum.Material.Metal, CanCollide = false, CanQuery = false, CanTouch = false }, m)
	for i = 0, 2 do -- the spring coils
		mk("Part", { Name = "Coil", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.35, 5.6 - i * 0.3, 5.6 - i * 0.3), CFrame = cf * CFrame.new(0, 0.95 + i * 0.32, 0) * CFrame.Angles(0, 0, math.rad(90)),
			Color = C(220, 226, 236), Material = Enum.Material.Metal, CanCollide = false, CanQuery = false, CanTouch = false }, m)
	end
	local top = mk("Part", { Name = "Top", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.45, 6.2, 6.2), CFrame = cf * CFrame.new(0, 2.0, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = C(255, 77, 109), Material = Enum.Material.SmoothPlastic, CanCollide = true, CanQuery = true }, m)
	mk("Part", { Name = "TopRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 4.4, 4.4), CFrame = cf * CFrame.new(0, 2.03, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = C(255, 255, 255), Material = Enum.Material.SmoothPlastic, CanCollide = false, CanQuery = false, CanTouch = false }, m)
	mk("Part", { Name = "TopDot", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.55, 2.6, 2.6), CFrame = cf * CFrame.new(0, 2.06, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = C(255, 77, 109), Material = Enum.Material.Neon, CanCollide = false, CanQuery = false, CanTouch = false }, m)
	for k = 0, 1 do -- two glowing chevrons that point where it flings
		for sd = -1, 1, 2 do
			mk("Part", { Name = "Chevron", Size = Vector3.new(0.35, 0.2, 1.5), CFrame = cf * CFrame.new(sd * 0.5, 2.32, -1.0 - k * 1.1) * CFrame.Angles(0, math.rad(sd * 40), 0),
				Color = GOLD, Material = Enum.Material.Neon, CanCollide = false, CanQuery = false, CanTouch = false }, m)
		end
	end
	m.PrimaryPart = base
	return m, top
end
function Hn.n9_pad(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local _, dir = aimOf(char, root, a)
	local f = unitFlat(dir, unitFlat(root.CFrame.LookVector))
	local feet = root.Position - Vector3.new(0, standH(char, root), 0)
	local spot = isBot and feet or (feet + f * 5)
	local prm = rayExclChars()
	local g = Workspace:Raycast(spot + Vector3.new(0, 4, 0), Vector3.new(0, -14, 0), prm)
	if not g then
		g = Workspace:Raycast(feet + Vector3.new(0, 2, 0), Vector3.new(0, -8, 0), prm)
		if not g then softCd(char, def, player, 0.3) return refuse(player, def.id, "Needs ground!") end
	end
	if isBot then -- a bot only drops a pad that points at another pillar (never one that flings it into the sea)
		local under = pillarUnder(g.Position + Vector3.new(0, 1, 0), 2)
		if not facingPillar(g.Position, f, L.range or 200, under) then return false end
	end
	spend(char, def, player, tool, 0.4)
	local cf = CFrame.lookAt(g.Position, g.Position + f)
	local m, top = buildPad(cf)
	m.Parent = folder()
	local pad = { model = m, top = top, cf = cf, untilT = now() + L.life, last = setmetatable({}, { __mode = "k" }), owner = char, L = L }
	table.insert(pads, pad)
	fxAll("n9padDrop", m, cf, L.life)
	log("pad dropped by " .. who(char, player))
	task.delay(L.life, function() pad.dead = true if m.Parent then fxAll("n9padGone", cf.Position) m:Destroy() end end)
	return true
end
local function padLaunch(pad, e)
	local pos = pad.cf.Position
	local under = pillarUnder(pos + Vector3.new(0, 1, 0), 2)
	local target = facingPillar(pos, pad.cf.LookVector, pad.L.range or 200, under)
	local to
	if target then to = landingOn(target, pos) else to = pos + pad.cf.LookVector * 40 end
	local T = target and flightT(pos, to) or 1.1
	fxAll("n9padBoing", pad.model, e.model)
	fly(e.model, e.root, e.player, to, T, "BouncePad")
end
RunService.Heartbeat:Connect(function()
	if #pads == 0 then return end
	local t = now()
	local list = CombatUtil.getTargets(nil)
	for i = #pads, 1, -1 do
		local pad = pads[i]
		if pad.dead or t > pad.untilT or not pad.model.Parent then
			table.remove(pads, i)
		else
			local c = pad.cf.Position
			for _, e in ipairs(list) do
				local d = flat(e.root.Position - c).Magnitude
				local dy = e.root.Position.Y - c.Y
				if d < 3.9 and dy > 0.5 and dy < 7.5 and (pad.last[e.model] or 0) < t - 1.2 and (e.model:GetAttribute("N9FlyUntil") or 0) < t then
					pad.last[e.model] = t
					pcall(padLaunch, pad, e)
				end
			end
		end
	end
end)

-- ===================== 8. POP-UP FORT =====================
function Hn.n9_fort(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local feet = root.Position - Vector3.new(0, standH(char, root), 0)
	local g = Workspace:Raycast(root.Position, Vector3.new(0, -12, 0), rayExclChars())
	if g then feet = g.Position end
	spend(char, def, player, tool, 0.4)
	-- shove everyone near you out first (the walls come up where they stood)
	for _, e in ipairs(CombatUtil.inRadius(root.Position, char, L.radius + 3)) do
		-- ITEM REHAUL Nov 11 (RS.ItemRehaulNov11): the fort shove 72 -> 56 (it was 20.1 emulator studs at 0%, over the 17 rule), same +14%
		local rhv = game:GetService("ReplicatedStorage"):FindFirstChild("ItemRehaulNov11")
		local rhOn = rhv ~= nil and rhv.Value == true
		hit(e, unitFlat(e.root.Position - root.Position, unitFlat(root.CFrame.LookVector)), rhOn and 56 or L.shove, 0.4, knocker, ownerId, def.id, "fort", rhOn and L.shove or nil)
	end
	local m = Instance.new("Model")
	m.Name = "N9Fort"
	m.Parent = folder()
	local N, R, H = 10, L.radius, L.height
	local seg = 2 * R * math.tan(math.pi / N) + 0.25
	local parts = {}
	for i = 0, N - 1 do
		local ang = (i + 0.5) / N * math.pi * 2
		local out = Vector3.new(math.cos(ang), 0, math.sin(ang))
		local c = feet + out * R
		local cf = CFrame.lookAt(c, c + out)
		local wall = mk("Part", { Name = "Wall", Size = Vector3.new(seg, H, 1.3), CFrame = cf * CFrame.new(0, H / 2, 0), Color = C(243, 246, 251), Material = Enum.Material.SmoothPlastic, CanCollide = true, CanQuery = true }, m)
		table.insert(parts, wall)
		table.insert(parts, mk("Part", { Name = "Trim", Size = Vector3.new(seg + 0.05, 0.5, 1.5), CFrame = cf * CFrame.new(0, H - 0.25, 0), Color = GOLD, Material = Enum.Material.Metal, CanCollide = false, CanQuery = false, CanTouch = false }, m))
		table.insert(parts, mk("Part", { Name = "Base", Size = Vector3.new(seg + 0.05, 0.8, 1.6), CFrame = cf * CFrame.new(0, 0.4, 0), Color = NAVY, Material = Enum.Material.SmoothPlastic, CanCollide = false, CanQuery = false, CanTouch = false }, m))
		table.insert(parts, mk("Part", { Name = "Merlon", Size = Vector3.new(seg * 0.45, 1.3, 1.3), CFrame = cf * CFrame.new(0, H + 0.6, 0), Color = C(243, 246, 251), Material = Enum.Material.SmoothPlastic, CanCollide = true, CanQuery = true }, m))
		table.insert(parts, mk("Part", { Name = "Gem", Shape = Enum.PartType.Ball, Size = Vector3.new(0.7, 0.7, 0.7), CFrame = cf * CFrame.new(0, H * 0.55, -0.7), Color = C(54, 214, 231), Material = Enum.Material.Neon, CanCollide = false, CanQuery = false, CanTouch = false }, m))
	end
	-- rise from the floor
	for _, p in ipairs(parts) do
		local goal = p.CFrame
		p.CFrame = goal * CFrame.new(0, -H - 1.5, 0)
		TweenService:Create(p, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = goal }):Play()
	end
	local ff
	pcall(function() ff = CombatUtil.addShield(char, L.life) end)
	ff = char:FindFirstChild(CombatUtil.SHIELD_NAME)
	if ff and ff:IsA("ForceField") then ff.Visible = false ff:SetAttribute("N9Fort", true) end
	fxAll("n9fort", m, feet, R, H, L.life, char)
	log("fort up for " .. who(char, player))
	-- leave the fort and the shield goes (it covers you inside the walls)
	task.spawn(function()
		local t0 = now()
		while now() - t0 < L.life do
			task.wait(0.15)
			if not root.Parent then break end
			if flat(root.Position - feet).Magnitude > R + 1.5 or root.Position.Y < feet.Y - 6 then
				local f2 = char:FindFirstChild(CombatUtil.SHIELD_NAME)
				if f2 and f2:GetAttribute("N9Fort") then f2:Destroy() end
				break
			end
		end
	end)
	task.delay(L.life, function()
		if m.Parent then
			fxAll("n9fortDown", feet, R)
			for _, p in ipairs(m:GetDescendants()) do
				if p:IsA("BasePart") then
					p.CanCollide = false
					TweenService:Create(p, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = p.CFrame * CFrame.new(0, -H - 2, 0), Transparency = 1 }):Play()
				end
			end
			Debris:AddItem(m, 0.5)
		end
	end)
	return true
end

-- ===================== 9. GRAPPLE PLUNGER =====================
local function pillarOfPart(part)
	local arena = Workspace:FindFirstChild("Arena")
	local m = part
	while m and m.Parent and m.Parent ~= arena do m = m.Parent end
	if m and m.Parent == arena then
		for _, p in ipairs(pillars()) do if p.model == m then return p end end
	end
	return nil
end
local function aimedPillar(char, root, a, range)
	local origin, dir = aimOf(char, root, a)
	local under = pillarUnder(root.Position, 2)
	local r = Workspace:Raycast(origin, dir * (range + 40), rayExclChars())
	local p = r and (pillarOfPart(r.Instance) or pillarUnder(r.Position + Vector3.new(0, 0.5, 0), 2))
	if p and under and p.model == under.model then p = nil end
	if not p and (not aimFeelOn() or not Players:GetPlayerFromCharacter(char)) then p = facingPillar(root.Position, dir, range, under) end
	return p, r and r.Position or nil, dir
end
function Hn.n9_grapple(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local p, hitPos = aimedPillar(char, root, a, L.range)
	if not p then softCd(char, def, player, 0.3) return refuse(player, def.id, "Aim at another pillar!") end
	local to = p.center + unitFlat(root.Position - p.center, Vector3.new(1, 0, 0)) * math.max(2, p.r - 5)
	local d = (to - root.Position).Magnitude
	if d < 8 then softCd(char, def, player, 0.3) return refuse(player, def.id, "Too close!") end
	spend(char, def, player, tool, 0.5)
	local stick = hitPos or (p.center + unitFlat(root.Position - p.center) * p.r + Vector3.new(0, -2, 0))
	local shotT = math.clamp(d / 260, 0.12, 0.45)
	fxAll("n9grapple", char, stick, shotT, to)
	local T = math.clamp(0.35 + d / 120, 0.55, 1.6)
	task.delay(shotT,function()
 if deferredItemGuardOn()then
  if deferredItemActorActive(char,root,player)then fly(char,root,player,to,T,def.id,math.clamp(d*.08,3,12))end
 else if root.Parent then fly(char,root,player,to,T,def.id,math.clamp(d*.08,3,12))end end
end)
	return true
end

-- ===================== 10. PUFFERFISH =====================
function Hn.n9_puffer(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local origin, dir, hp = aimOf(char, root, a)
	local start = hp + unitFlat(dir) * 2 + Vector3.new(0, 0.5, 0)
	local vel = dir * L.speed + Vector3.new(0, 18, 0)
	do
		local e = aimTarget(char, origin, dir, 110, isBot and 0.25 or 0.14) or (origin ~= hp and aimTarget(char, hp, dir, 100, isBot and 0.25 or 0.14))
		if e then
			local to = e.root.Position - Vector3.new(0, 2, 0)
			local T = math.clamp((to - start).Magnitude / L.speed, 0.35, 1.4)
			vel = Vector3.new((to.X - start.X) / T, (to.Y - start.Y + 0.5 * L.grav * T * T) / T, (to.Z - start.Z) / T)
		end
	end
	spend(char, def, player, tool, 0.4)
	shotN += 1
	local id = shotN
	fxAll("n9pufferShot", id, char, start, vel, L.grav, L.maxT)
	local t0, last, prm = now(), start, rayExclChars()
	local cn
	local function boom(at)
		cn:Disconnect()
		fxAll("n9pufferPop", id, at, L.radius)
		local n = 0
		for _, e in ipairs(CombatUtil.inRadius(at, char, L.radius)) do
			local away = e.root.Position - at
			local k = 1 - 0.35 * math.clamp(away.Magnitude / L.radius, 0, 1)
			local kfP = CombatUtil.kfNum and CombatUtil.kfNum("PufferPower", 56) -- KNOCKFIX Nov 10c: 100 -> 56 (same % added)
			if hit(e, unitFlat(away, unitFlat(dir)), (kfP or L.power) * k, L.lift, knocker, ownerId, def.id, "puffer", kfP and L.power * k) then n += 1 end
		end
		log(("puffer popped, %d hit"):format(n))
	end
	cn = RunService.Heartbeat:Connect(function()
		local t = now() - t0
		local p = start + vel * t - Vector3.new(0, 0.5 * L.grav * t * t, 0)
		local seg = p - last
		local wall = seg.Magnitude > 0.01 and Workspace:Raycast(last, seg, prm)
		local near
		for _, e in ipairs(CombatUtil.getTargets(char)) do
			if (e.root.Position - p).Magnitude < 3.6 then near = e break end
		end
		last = p
		if near then boom(near.root.Position)
		elseif wall then boom(wall.Position + wall.Normal * 1.5)
		elseif t >= L.maxT or p.Y < waterY() - 2 then boom(p) end
	end)
	return true
end

-- ===================== 11. PARTY BALLOON =====================
function Hn.n9_balloon(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local _, dir = aimOf(char, root, a)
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
	end
	if not target then softCd(char, def, player, 0.3) return refuse(player, def.id, "No pillar to float to!") end
	spend(char, def, player, tool, 0.4)
	local to = landingOn(target, pos)
	local d = flat(to - pos).Magnitude
	local T = math.clamp(L.time * (0.6 + d / 220), 1.6, 3.4)
	char:SetAttribute("N9BalloonUntil", now() + T)
	fxAll("n9balloon", char, T)
	fly(char, root, player, to, T, def.id, math.clamp(10 + d * 0.06, 10, 22))
	return true
end

-- ===================== 12. WHALE CALL =====================
local function whaleDeferredGuardOn()
 local f=RS:FindFirstChild('ItemDeferredGuardCandidate')
 return f and f:IsA('BoolValue')and f.Value==true
end
function Hn.n9_whale(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local p
	if isBot then
		local _, dir, hp = aimOf(char, root, a)
		local e = aimTarget(char, hp, dir, L.range, 0.25)
		p = e and pillarUnder(e.root.Position, 2)
		local mine = pillarUnder(root.Position, 2)
		if p and mine and p.model == mine.model then p = nil end
		if not p then return false end
	else
		p = aimedPillar(char, root, a, L.range)
	end
	if not p then softCd(char, def, player, 0.3) return refuse(player, def.id, "Aim at another pillar!") end
	spend(char, def, player, tool, 0.5)
	local side = unitFlat(p.center - Vector3.new(200, 0, 0), unitFlat(p.center - root.Position)) -- the whale rises on the pillar's outer side
	fxAll("n9whaleWarn", p.model, p.center, p.r, waterY(), L.warn, side)
	log("whale called on " .. p.model.Name)
 local whaleAcceptedGeneration=whaleRoundGeneration
 local whaleGuarded=whaleDeferredGuardOn()
 task.delay(L.warn, function()
  if whaleGuarded and whaleAcceptedGeneration~=whaleRoundGeneration then return end
		fxAll("n9whale", p.model, p.center, p.r, waterY(), side)
		task.wait(0.28)
  if whaleGuarded and whaleAcceptedGeneration~=whaleRoundGeneration then return end
		local n = 0
		for _, e in ipairs(CombatUtil.getTargets(nil)) do
			local d = flat(e.root.Position - p.center).Magnitude
			local dy = e.root.Position.Y - p.center.Y
			if d <= p.r + 3 and dy > -2 and dy < 14 then
				local out = unitFlat(e.root.Position - p.center, -side)
				-- (Tab, Nov 10 code health) was `e.model == char and nil or knocker`, which is always knocker: a caller standing on the target
				-- pillar was credited with knocking himself off. Now the caller's own launch carries no knocker, as intended.
				local kfP = CombatUtil.kfNum and CombatUtil.kfNum("WhalePower", 56) -- KNOCKFIX Nov 10c: 85 -> 56 (same % added)
				if hit(e, (out - side * 0.5).Unit, kfP or L.power, L.lift, if e.model == char then nil else knocker, ownerId, def.id, "whale", kfP and L.power) then n += 1 end
			end
		end
		log(("whale launched %d"):format(n))
	end)
	return true
end

for k, fn in pairs(Hn) do
	Lab.HANDLERS[k] = function(...)
		local ok, res = pcall(fn, ...)
		if not ok then warn("[Nov9] " .. k .. ": " .. tostring(res)) return false end
		return res
	end
end
N9.HANDLERS = Hn
-- a new round: clear left-over bridges / pads / forts
local rse = SSS:FindFirstChild("RoundStateEvent") or SSS:WaitForChild("RoundStateEvent", 10)
if rse then
	rse.Event:Connect(function(state)
		if state == "Intermission" or state == "RoundStart" then
            whaleRoundGeneration+=1
            clearFlights()
            for _,finish in pairs(bubbleEnd) do finish(false,true) end
            table.clear(bubbleEnd);table.clear(bubbled)
            fxAll("n9bubbleClear")
			local f = Workspace:FindFirstChild("Nov9Items")
			if f then f:ClearAllChildren() end
			table.clear(pads)
			for m in pairs(soaped) do pcall(function() m:SetAttribute("N9SoapUntil", nil) end) end
			table.clear(soaped)
		end
	end)
end
-- ===================== PLAYTEST helper (SOP Test only; the creator + the test alt), like SOPTestItemGiver =====================
--   /n9 bot      brings the nearest bot onto your pillar, 9 studs in front of you, facing you (to try the knock items)
--   /n9 face     turns your camera to the nearest other pillar (to try Bridge Roll / Bounce Pad / Shockwave Orb)
--   /n9 stats    prints the use / hit / refuse counts
if prelaunchDevToolsOn()and game.PlaceId == <place id> then
	local TCS = game:GetService("TextChatService")
	local ALT = 11820914401
	local function allowed(p)
		if not p then return false end
		if p.UserId == ALT then return true end
		return game.CreatorType == Enum.CreatorType.User and p.UserId == game.CreatorId
	end

	-- AUTO PLAYTEST (the test alt only, SOP Test only): each round the alt is in, it is handed every Nov 9 item in turn, ~10 s each,
	-- with a bot brought in front (knock items) or the camera turned to the next pillar (movement items), so a scripted client can
	-- click and film each one without typing in chat. Nobody else is ever touched. Off with workspace attribute N9AutoOff = true.
	local AUTO = { { "Shockwave Orb", "bot" }, { "Boxing Glove", "bot" }, { "Reel Rod", "bot" }, { "Bubble Trap", "bot" },
		{ "Pufferfish", "bot" }, { "Pop-Up Fort", "bot" }, { "Soap Bar", "face" }, { "Whale Call", "face" }, { "Bridge Roll", "face" },
		{ "Bounce Pad", "face" }, { "Grapple Plunger", "face" }, { "Party Balloon", "face" }, { "Hover Board", "face" } }
	local ensureOnPillar
	local function nearestBotTo(p)
		if ensureOnPillar then ensureOnPillar(p) end
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if not root then return end
		local e = CombatUtil.nearest(root.Position, p.Character, 1e5, function(x) return x.isBot end)
		if not e then return end
		local look = unitFlat(root.CFrame.LookVector)
		local under = pillarUnder(root.Position, 2)
		local at = root.Position + look * 7
		if under and flat(at - under.center).Magnitude > under.r - 3 then at = under.center + unitFlat(at - under.center) * (under.r - 4) + Vector3.new(0, root.Position.Y - under.center.Y, 0) end
		e.root.CFrame = CFrame.lookAt(at, Vector3.new(root.Position.X, at.Y, root.Position.Z))
		pcall(function() e.root.AssemblyLinearVelocity = Vector3.zero end)
		fxTo(p, "n9testFace", e.root.Position)
		-- (test only) keep the bot standing there for ~2.5 s, until something knocks it
		local hold = e.root.CFrame
		task.spawn(function()
			for _ = 1, 12 do
				task.wait(0.2)
				if not e.root.Parent or e.root:FindFirstChild("SOPItemKnock") or e.root:FindFirstChild("N9Fly") then break end
				if (e.root.Position - hold.Position).Magnitude > 1.5 and not e.root:FindFirstChildWhichIsA("BodyVelocity") then e.root.CFrame = hold pcall(function() e.root.AssemblyLinearVelocity = Vector3.zero end) end
			end
		end)
	end
	-- (test only) the alt back on top of a pillar if it was knocked down (bots hit it too)
	function ensureOnPillar(p)
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if not root then return nil end
		local under = pillarUnder(root.Position, 1)
		if under then return under, root end
		local mine, md = nil, math.huge
		for _, pl in ipairs(pillars()) do local d = flat(pl.center - root.Position).Magnitude if d < md then mine, md = pl, d end end
		if mine then
			local at = mine.center + Vector3.new(0, standH(p.Character, root) + 0.5, 0)
			root.CFrame = CFrame.new(at) * (root.CFrame - root.CFrame.Position)
			pcall(function() root.AssemblyLinearVelocity = Vector3.zero end)
			task.wait(0.25)
		end
		return mine, root
	end
	local function facePillar(p)
		local mine, root = ensureOnPillar(p)
		if not (mine and root) then
			local arena = Workspace:FindFirstChild("Arena")
			local caps = 0
			if arena then for _, d in ipairs(arena:GetDescendants()) do if d.Name == "capital_geom" then caps += 1 end end end
			fxTo(p, "n9testStats", ("DBG face: no pillar (%d pillars, arena %s, %d capital_geom, water %.1f)"):format(#pillars(), tostring(arena ~= nil), caps, waterY()))
			return
		end
		local best, bd = nil, math.huge
		for _, pl in ipairs(pillars()) do
			if pl.model ~= mine.model then
				local d = flat(pl.center - mine.center).Magnitude
				if d < bd then best, bd = pl, d end
			end
		end
		if not best then fxTo(p, "n9testStats", "DBG face: no other pillar (" .. #pillars() .. " pillars)") return end
		local f = unitFlat(best.center - mine.center)
		local at = mine.center + f * math.max(2, mine.r - 6) + Vector3.new(0, standH(p.Character, root), 0)
		root.CFrame = CFrame.lookAt(at, at + f)
		pcall(function() root.AssemblyLinearVelocity = Vector3.zero end)
		fxTo(p, "n9testFace", best.center)
		return best, root
	end
	-- (46611d9e, test only) Whale Call check: face the nearest other pillar and stand the nearest bot on it, facing you
	local function whaleSetup(p)
		local best, root = facePillar(p)
		if not (best and root) then return end
		local e = CombatUtil.nearest(root.Position, p.Character, 1e5, function(x) return x.isBot end)
		if not e then fxTo(p, "n9testStats", "DBG whale: no bot") return end
		local at = best.center + Vector3.new(0, standH(e.model, e.root) + 0.3, 0)
		e.root.CFrame = CFrame.lookAt(at, Vector3.new(root.Position.X, at.Y, root.Position.Z))
		pcall(function() e.root.AssemblyLinearVelocity = Vector3.zero end)
		fxTo(p, "n9testStats", ("DBG whale: bot %s on target pillar, %.0f studs away"):format(e.model.Name, (e.root.Position - root.Position).Magnitude))
		local hold = e.root.CFrame
		task.spawn(function()
			for _ = 1, 25 do
				task.wait(0.2)
				if not e.root.Parent or e.root:FindFirstChild("SOPItemKnock") or e.root:FindFirstChild("N9Fly") then break end
				if (e.root.Position - hold.Position).Magnitude > 1.5 and not e.root:FindFirstChildWhichIsA("BodyVelocity") then e.root.CFrame = hold pcall(function() e.root.AssemblyLinearVelocity = Vector3.zero end) end
			end
		end)
	end
	local autoRunning = {}
	local autoNext = 0
	local autoOn = {} -- [player] = true once the alt's client asked (F8 x3)
	local autoOnly = {} -- [player] = item name: (46611d9e) F7 x3 runs only that item (alternating with Grapple Plunger)
	local function autoRun(p)
		if autoRunning[p] then return end
		autoRunning[p] = true
		task.wait(7)
		local items = game:GetService("ServerStorage"):FindFirstChild("Items")
		-- Nov 9 p2: each round resumes where the last one stopped (short rounds never reached the later items)
		local only = autoOnly[p]
		for pass = 1, 2 do
			for step = 0, (only and 5 or #AUTO) - 1 do
				local idx = (autoNext + step) % #AUTO + 1
				local it = AUTO[idx]
				if only then it = (step % 2 == 0) and { only, "whale" } or { "Grapple Plunger", "face" } end
				if Workspace:GetAttribute("N9AutoOff") or not autoOn[p] or not p.Parent or not p:GetAttribute("InRound") then break end
				local char = p.Character
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				local t = items and items:FindFirstChild(it[1])
				if hum and hum.Health > 0 and t then
					for _, cont in ipairs({ p:FindFirstChildOfClass("Backpack"), char }) do
						if cont then for _, x in ipairs(cont:GetChildren()) do if x:IsA("Tool") then x:Destroy() end end end
					end
					local cl = t:Clone()
					cl.Parent = char
					pcall(function() hum:EquipTool(cl) end)
					task.wait(0.6)
					if it[2] == "bot" then nearestBotTo(p) elseif it[2] == "whale" then whaleSetup(p) else facePillar(p) end
					task.wait(0.3)
					fxTo(p, "n9testStats", "AUTO " .. it[1] .. " pass " .. pass)
					log("auto test: " .. p.Name .. " holds " .. it[1])
					if not only then autoNext = idx % #AUTO end
					task.wait(only and 8 or 10)
				end
			end
		end
		autoRunning[p] = nil
	end
	-- OFF unless the alt's client asks for it (the Nov 9 test driver presses F8 three times); other workers share the alt account
	fxEv.OnServerEvent:Connect(function(p, what)
		if p.UserId ~= ALT then return end
		if what == "n9autoOn" then
			autoOn[p] = true
			autoOnly[p] = nil
			pcall(function()
				local names = {}
				for _, x in ipairs(game:GetService("ServerStorage"):FindFirstChild("Items"):GetChildren()) do table.insert(names, x.Name) end
				table.sort(names)
				fxTo(p, "n9testStats", "POOL " .. #names .. ": " .. table.concat(names, ", "))
			end)
			fxTo(p, "n9testStats", "AUTOON")
			if p:GetAttribute("InRound") then task.spawn(autoRun, p) end
		elseif what == "n9autoWhale" then
			autoOn[p] = true
			autoOnly[p] = "Whale Call"
			fxTo(p, "n9testStats", "AUTOON whale")
			if p:GetAttribute("InRound") then task.spawn(autoRun, p) end
		elseif what == "n9autoOff" then autoOn[p] = nil autoOnly[p] = nil end
	end)
	local function watchAuto(p)
		if p.UserId ~= ALT then return end
		p:GetAttributeChangedSignal("InRound"):Connect(function()
			if autoOn[p] and p:GetAttribute("InRound") then task.spawn(autoRun, p) end
		end)
	end
	Players.PlayerAdded:Connect(watchAuto)
	Players.PlayerRemoving:Connect(function(p) autoOn[p] = nil autoOnly[p] = nil end)
	for _, p in ipairs(Players:GetPlayers()) do watchAuto(p) end
	local cmd = Instance.new("TextChatCommand")
	cmd.Name = "Nov9TestCommand"
	cmd.PrimaryAlias = "/n9"
	cmd.Parent = TCS
	cmd.Triggered:Connect(function(src, text)
		local p = src and Players:GetPlayerByUserId(src.UserId)
		if not allowed(p) then return end
		local arg = string.lower(string.match(text or "", "^/n9%s+(%S+)") or "")
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if not root then return end
		if arg == "bot" then
			local e = CombatUtil.nearest(root.Position, p.Character, 1e5, function(x) return x.isBot end)
			if e then
				local look = unitFlat(root.CFrame.LookVector)
				local under = pillarUnder(root.Position, 2)
				local at = root.Position + look * 9
				if under and flat(at - under.center).Magnitude > under.r - 3 then at = under.center + unitFlat(at - under.center) * (under.r - 4) + Vector3.new(0, root.Position.Y - under.center.Y, 0) end
				e.root.CFrame = CFrame.lookAt(at, Vector3.new(root.Position.X, at.Y, root.Position.Z))
				pcall(function() e.root.AssemblyLinearVelocity = Vector3.zero end)
				log("test: bot " .. e.model.Name .. " brought in front of " .. p.Name)
				fxTo(p, "n9testFace", e.root.Position)
			end
		elseif arg == "face" then
			local under = pillarUnder(root.Position, 2)
			local best, bd = nil, math.huge
			for _, pl in ipairs(pillars()) do
				if not under or pl.model ~= under.model then
					local d = flat(pl.center - root.Position).Magnitude
					if d < bd then best, bd = pl, d end
				end
			end
			if best then fxTo(p, "n9testFace", best.center) end
		elseif arg == "stats" then
			local function dump(t) local o = {} for k, v in pairs(t) do table.insert(o, k .. "=" .. tostring(v)) end table.sort(o) return table.concat(o, " ") end
			fxTo(p, "n9testStats", "uses " .. dump(N9.stats.uses) .. " | hits " .. dump(N9.stats.hits) .. " | refused " .. N9.stats.refused .. " misses " .. N9.stats.misses .. " launches " .. N9.stats.launches)
		end
	end)
end

log("ready: " .. (function() local s = {} for k in pairs(Hn) do table.insert(s, k) end table.sort(s) return table.concat(s, " ") end)())
return nil
````

## s0222-part-1

Path: `ServerScriptService/PillarMotionNov15.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `a1bf517bbb4fb7cc1ba308e630e14714d973b4b8ea4d3cb8dca490982ac4561e`.

````lua
local M = {}
-- Visual motion only. Gameplay warning, collision and sink timing stay elsewhere.
function M.warning(home, elapsed, duration, phase)
	local u = math.clamp(elapsed / math.max(duration, 0.001), 0, 1)
	local envelope = math.sin(math.pi * u)
	local amp = (0.12 + 0.28 * u) * envelope
	local t = elapsed * 2 * math.pi
	local x = math.sin(t * 7 + phase) * amp
	local z = math.sin(t * 5.5 + phase * 0.7) * amp * 0.7
	local roll = math.sin(t * 6 + phase) * math.rad(0.3) * envelope
	return home * CFrame.new(x, 0, z) * CFrame.Angles(roll * 0.6, 0, roll)
end
return M
````

## s0223-part-1

Path: `ServerScriptService/PolicyGate.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `54b7607f2a9e9cbb576cef53bf9a535c8facbef8cfe052f5dd3722b6c5ded99a`.

````lua
-- PolicyGate (Nov 4): paid-random-items regional compliance (create.roblox.com/docs/production/monetization/paid-random-items).
-- Tags each player with PaidRandomRestricted from PolicyService; the shop blocks paid random-item purchases for
-- restricted users (rolls, the Robux cash that buys rolls, and paid luck boosts - "probability modifier items").
-- Restricted users keep the free earnable roll path (starter/daily/codes/invites/in-game grants).
-- Failure handling: fail CLOSED (treated as restricted, purchases blocked) but bounded-retry while the player is
-- in game; PaidRandomCheckFailed distinguishes "lookup unavailable" from a real regional restriction so the UI
-- can say "try again" instead of "not available in your region".
local PolicyService = game:GetService("PolicyService")
local Players = game:GetService("Players")

local RETRY_DELAYS = { 10, 30, 60, 120 }

local function tag(player)
	local attempt = 0
	while player.Parent == Players do
		local ok, info = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(player)
		end)
		if ok and type(info) == "table" and info.ArePaidRandomItemsRestricted ~= nil then
			player:SetAttribute("PaidRandomRestricted", info.ArePaidRandomItemsRestricted == true)
			player:SetAttribute("PaidRandomCheckFailed", false)
			return
		end
		player:SetAttribute("PaidRandomRestricted", true)
		player:SetAttribute("PaidRandomCheckFailed", true)
		attempt += 1
		local delay = RETRY_DELAYS[attempt]
		if not delay then return end -- bounded: stay fail-closed after retries
		task.wait(delay)
	end
end

Players.PlayerAdded:Connect(function(player)
	task.spawn(tag, player)
end)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(tag, player)
end
````

## s0224-part-1

Path: `ServerScriptService/PotionManager.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `6dd9b1d92bf528bd446571034446578d7d204678c3fac8becee73a32f4d5acf2`.

````lua
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local ServerUtil = require(SSS:WaitForChild("ServerUtil", 5))

local usePotionEvent = RS:WaitForChild("UsePotion", 5)
local potionUpdateEvent = RS:WaitForChild("PotionUpdate", 5)

local potions = {
	{id="CashPotion", name="Cash Potion", desc="Instantly grants $500 cash.", effect="cash", amount=500},
	{id="XPPotion", name="XP Potion", desc="Instantly grants 300 Battle Pass XP.", effect="xp", amount=300},
	{id="LuckPotion", name="Luck Potion", desc="Next roll: guaranteed EPIC.", effect="luck", rarity="EPIC"},
	{id="LegendaryLuckPotion", name="Legendary Potion", desc="Next roll: guaranteed LEGENDARY.", effect="luck", rarity="LEGENDARY"},
	{id="MythicLuckPotion", name="Mythic Potion", desc="Next roll: guaranteed MYTHICAL.", effect="luck", rarity="MYTHICAL"},
	{id="CelestialPotion", name="Celestial Potion", desc="Next roll: GUARANTEED CELESTIAL blessing.", effect="luck", rarity="CELESTIAL"},
}

local function ensurePotionData(player)
	for _, p in ipairs(potions) do
		if player:GetAttribute("Potion_" .. p.id) == nil then
			player:SetAttribute("Potion_" .. p.id, 0)
		end
	end
end

local function getPotionCount(player, id)
	ensurePotionData(player)
	return player:GetAttribute("Potion_" .. id) or 0
end

local function setPotionCount(player, id, count)
	ensurePotionData(player)
	player:SetAttribute("Potion_" .. id, math.max(0, count))
end

local function sendPotions(player)
	ensurePotionData(player)
	local payload = {}
	for _, p in ipairs(potions) do
		table.insert(payload, {
			id = p.id,
			name = p.name,
			desc = p.desc,
			effect = p.effect,
			amount = p.amount,
			rarity = p.rarity,
			count = getPotionCount(player, p.id),
		})
	end
	potionUpdateEvent:FireClient(player, payload)
end

local function addPotion(player, id, amount)
	amount = amount or 1
	local cur = getPotionCount(player, id)
	setPotionCount(player, id, cur + amount)
	sendPotions(player)
end

if usePotionEvent then
	usePotionEvent.OnServerEvent:Connect(function(player, potionId)
		if not AntiCheat:isSane(player) then return end
		if not AntiCheat:rateLimit(player, "UsePotion", 3, 1) then return end

		local potion = nil
		for _, p in ipairs(potions) do
			if p.id == potionId then
				potion = p
				break
			end
		end
		if not potion then return end

		local count = getPotionCount(player, potionId)
		if count <= 0 then return end
		-- v35 (Tab): only one luck potion can wait on the next roll. Using a second one used to overwrite the first
		-- (a Celestial could be replaced by a plain Luck potion), wasting it. Now it's refused and kept.
		if potion.effect == "luck" and player:GetAttribute("RollLuck") ~= nil then return end

		setPotionCount(player, potionId, count - 1)

		if potion.effect == "cash" then
			ServerUtil:addCoins(player, potion.amount)
		elseif potion.effect == "xp" then
			ServerUtil:addAttribute(player, "BattlePassXP", potion.amount, 0)
		elseif potion.effect == "luck" then
			player:SetAttribute("RollLuck", potion.rarity)
		end

		sendPotions(player)
	end)
end

-- v68: the old SpendRoll listener (cleared RollLuck 1 s after ANY SpendRoll fire) is gone. No client fires SpendRoll any
-- more, and a real roll already uses up the luck potion itself (KitHandler PerformRoll), so the listener could only ever
-- erase a waiting Celestial/Mythic luck potion. The remote object stays (KitHandler keeps it for old clients).

-- Initialize existing players
for _, player in ipairs(Players:GetPlayers()) do
	ensurePotionData(player)
	task.delay(1, function() sendPotions(player) end)
end
Players.PlayerAdded:Connect(function(player)
	ensurePotionData(player)
	task.delay(1, function() sendPotions(player) end)
end)

local DataLoadedEvent = SSS:FindFirstChild("DataLoadedEvent")
if DataLoadedEvent then
	DataLoadedEvent.Event:Connect(function(player)
		ensurePotionData(player)
		sendPotions(player)
	end)
end

-- Expose addPotion for other scripts via BindableFunction
local addPotionFunction = Instance.new("BindableFunction")
addPotionFunction.Name = "AddPotion"
addPotionFunction.Parent = script
addPotionFunction.OnInvoke = function(player, id, amount)
	addPotion(player, id, amount)
	return true
end
````

## s0225-part-1

Path: `ServerScriptService/PurchaseHandler.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `f8376d242a776fdb031591e31dc37419d37d63396c45d8c8a41c9eedfd38833e`.

````lua
-- ===== SHOP PURCHASE HANDLER =====
-- Processes coin purchases from the shop UI

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local SSS = game:GetService("ServerScriptService")
local purchaseEvent = RS:FindFirstChild("PurchaseTrail")
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))

if not purchaseEvent then return end

-- Store player purchases
local playerPurchases = {}  -- [userId] = {trails = {}, killEffects = {}}

-- ===== SERVER-SIDE PRICE CATALOG =====
-- The server NEVER trusts a price sent by the client. Only items listed here can be bought,
-- at exactly these prices. Add new sellable items here (name = price in coins).
local PRICE_CATALOG = {
	-- Trails
	["RainbowTrail"] = 500,
	["FireTrail"] = 400,
	["IceTrail"] = 400,
	["GalaxyTrail"] = 750,
	-- Kill effects
	["ExplosionEffect"] = 600,
	["LightningEffect"] = 800,
	["ConfettiEffect"] = 300,
}

purchaseEvent.OnServerEvent:Connect(function(player, itemName, _clientPrice)
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "PurchaseTrail", 3, 2) then return end
	if type(itemName) ~= "string" then return end

	-- Look the price up server-side; ignore whatever the client sent.
	local price = PRICE_CATALOG[itemName]
	if not price then
		warn("[PurchaseHandler] " .. player.Name .. " tried to buy unknown item: " .. tostring(itemName))
		return
	end

	-- Get player's coins
	local coins = player:FindFirstChild("leaderstats") and player.leaderstats:FindFirstChild("Coins")
	if not coins then
		print("[PurchaseHandler] " .. player.Name .. " has no coins leaderstat")
		return
	end
	
	if coins.Value >= price then
		coins.Value = coins.Value - price
		
		-- Store purchase
		if not playerPurchases[player.UserId] then
			playerPurchases[player.UserId] = {trails = {}, killEffects = {}}
		end
		
		if itemName:find("Trail") then
			table.insert(playerPurchases[player.UserId].trails, itemName)
		elseif itemName:find("Effect") or itemName:find("Explosion") then
			table.insert(playerPurchases[player.UserId].killEffects, itemName)
		end
		
		print("[PurchaseHandler] " .. player.Name .. " bought " .. itemName .. " for " .. price .. " coins")
		
		-- Notify client of successful purchase
		local roundEvent = RS:FindFirstChild("RoundUIEvent")
		if roundEvent then
			roundEvent:FireClient(player, "PurchaseSuccess", "Purchased " .. itemName .. "!")
		end
	else
		print("[PurchaseHandler] " .. player.Name .. " can't afford " .. itemName .. " (" .. coins.Value .. " < " .. price .. ")")
	end
end)

-- Get player's owned items
function getPlayerPurchases(userId)
	return playerPurchases[userId] or {trails = {}, killEffects = {}}
end
````

## s0226-part-1

Path: `ServerScriptService/Roster20Loot.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `dff4d1547195a8939db74a4a9684caa58017d4f773cd84702152b1fc023c3dc6`.

````lua
-- Roster20Loot. The locked centre spawner still rolls a uniform tool and wires its touch.
-- This script rewrites that tool in place so the claim keeps working and the roll is weighted.
-- It does not replace CenterLootSpawner.
local ServerStorage = game:GetService("ServerStorage")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Roster = require(RS:WaitForChild("ItemSystem"):WaitForChild("ItemRoster20"))
local Combat = require(RS:WaitForChild("ItemSystem"):WaitForChild("ItemCombat"))

local function rosterOn()
	local sw = RS:FindFirstChild("ItemRoster24")
	return sw and sw:IsA("BoolValue") and sw.Value == true
end

local function entries()
	local folder = ServerStorage:FindFirstChild("Items")
	if not folder then
		return {}
	end
	local out = {}
	for _, item in ipairs(Roster.ITEMS) do
		local tool = folder:FindFirstChild(item.tool)
		if tool and tool:IsA("Tool") then
			out[#out + 1] = { name = item.tool, tier = item.tier }
		end
	end
	return out
end

local function retarget(tool, template, orb)
	local handle = tool:FindFirstChild("Handle")
	if not (handle and handle:IsA("BasePart")) then
		return false
	end
	for _, child in ipairs(tool:GetChildren()) do
		if child ~= handle then
			child:Destroy()
		end
	end
	local srcHandle = template:FindFirstChild("Handle")
	for _, child in ipairs(template:GetChildren()) do
		if child:IsA("BasePart") and child ~= srcHandle and srcHandle and srcHandle:IsA("BasePart") then
			local clone = child:Clone()
			for _, joint in ipairs(clone:GetDescendants()) do
				if joint:IsA("WeldConstraint") or joint:IsA("Weld") or joint:IsA("Motor6D") then
					joint:Destroy()
				end
			end
			clone.CFrame = handle.CFrame * srcHandle.CFrame:ToObjectSpace(child.CFrame)
			clone.Parent = tool
			local w = Instance.new("WeldConstraint")
			w.Part0 = handle
			w.Part1 = clone
			w.Parent = handle
		elseif not child:IsA("BasePart") then
			child:Clone().Parent = tool
		end
	end
	if srcHandle and srcHandle:IsA("BasePart") then
		handle.Size = srcHandle.Size
		handle.Transparency = srcHandle.Transparency
		handle.Color = srcHandle.Color
	end
	handle.CFrame = orb.CFrame
	handle.Anchored = true
	tool.Name = template.Name
	tool.ToolTip = template.ToolTip
	tool.Grip = template.Grip
	tool.CanBeDropped = template.CanBeDropped
	for attr, val in pairs(template:GetAttributes()) do
		tool:SetAttribute(attr, val)
	end
	return true
end

local function reroll(orb)
	if orb:GetAttribute("R20Loot") == true or not rosterOn() then
		return
	end
	local list = entries()
	-- Batch 30 (v1354): the centre prize is always Epic. The spawner calls it "legendary"
	-- but the tier-weighted roll made it a Common ~61% of the time (6 Common x10, 7 Rare x5,
	-- 2 Epic x2 = 4/99 Epic), so nobody had a reason to fight for the centre. The live
	-- Epics are Stomp Boots and Tornado Fan; both weigh 2, so this is a coin flip between
	-- them. Fallback to the old weighted roll if no Epic tool is in the folder, so the
	-- orb is never left empty.
	local epics = {}
	for _, e in ipairs(list) do
		if e.tier == "Epic" then
			epics[#epics + 1] = e
		end
	end
	local name = Combat.weightedPick(#epics > 0 and epics or list, math.random)
	if not name then
		return
	end
	local folder = ServerStorage:FindFirstChild("Items")
	local template = folder and folder:FindFirstChild(name)
	if not (template and template:IsA("Tool")) then
		return
	end
	local tool = nil
	for _, child in ipairs(orb:GetChildren()) do
		if child:IsA("Tool") then
			tool = child
			break
		end
	end
	if not tool then
		return
	end
	if retarget(tool, template, orb) then
		orb:SetAttribute("R20Loot", true)
		orb:SetAttribute("R20LootTool", name)
		-- Batch 30: announce the prize. The orb used to appear with no message at all,
		-- so only players already looking at the centre knew it was there. RoundUIEvent
		-- is the existing round-UI channel (RoundSystem fires it); the client shows the
		-- existing centre popup. A missing event means no announcement, nothing breaks.
		pcall(function()
			local ev = RS:WaitForChild("RoundUIEvent", 5)
			if ev then
				ev:FireAllClients("CenterLoot", name)
			end
		end)
	end
end

local function watch(child)
	if child.Name ~= "CenterLoot" then
		return
	end
	task.defer(function()
		if child.Parent then
			reroll(child)
		end
	end)
end

Workspace.ChildAdded:Connect(watch)
for _, child in ipairs(Workspace:GetChildren()) do
	watch(child)
end
````

## s0227-part-1

Path: `ServerScriptService/Roster20Server.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `2be01038369371fb4d30fb4ac69bb14e5f8fa94e7885109f3bd45e214507f85c`.

````lua
-- Roster20Server. Gameplay for the roster items whose mech is r20_*.
-- Bonk Hammer, Rocket Dash, Snap Trap and Meteor Strike keep their old mechs
-- (n15_foambat, n15_dash, n15_snaptrap, n15_comet) so the Phase 1 hit, trap and
-- strike-cancel fixes still run. This script adds the rest, and wraps knockback
-- and hits for Giant Potion and Bubble Shield.
-- Hits go through N9.hit (Shield, %, kill credit). Clients only draw Roster20FX.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local fxEv = RS:FindFirstChild("Roster20FX")
if not fxEv then
	fxEv = Instance.new("RemoteEvent")
	fxEv.Name = "Roster20FX"
	fxEv.Parent = RS
end

local animEv = RS:FindFirstChild("Roster20Anim")
if not animEv then
	animEv = Instance.new("RemoteEvent")
	animEv.Name = "Roster20Anim"
	animEv.Parent = RS
end
local function preloadVfxModels()
	local ok, manifest = pcall(function()
		return require(RS:WaitForChild("ItemSystem"):WaitForChild("VfxAssets"))
	end)
	if not ok or type(manifest) ~= "table" or type(manifest.models) ~= "table" then
		return
	end
	local cache = RS:FindFirstChild("Roster20VfxTemplates")
	if not cache then
		cache = Instance.new("Folder")
		cache.Name = "Roster20VfxTemplates"
		cache.Parent = RS
	end
	-- POLISH: InsertService:LoadAsset is SERVER-ONLY. The server loads every VFX mesh once into this replicated folder and
	-- clients only ever clone from it. Each model gets 4 tries (a first-boot LoadAsset can fail while the engine warms up),
	-- and the folder's "Total" / "Ready" attributes tell clients when they may stop waiting.
	local InsertService = game:GetService("InsertService")
	local total, ready, done = 0, 0, 0
	for name, id in pairs(manifest.models) do
		if type(id) == "number" and id > 0 then total += 1 end
	end
	cache:SetAttribute("Total", total)
	cache:SetAttribute("Ready", 0)
	cache:SetAttribute("Done", 0)
	for name, id in pairs(manifest.models) do
		if type(id) == "number" and id > 0 then
			if cache:FindFirstChild(name) then
				ready += 1
				done += 1
				cache:SetAttribute("Ready", ready)
				cache:SetAttribute("Done", done)
			else
				task.spawn(function()
					local got = false
					for attempt = 1, 4 do
						local loadedOk, loaded = pcall(function()
							return InsertService:LoadAsset(id)
						end)
						if loadedOk and typeof(loaded) == "Instance" then
							local mesh = loaded:IsA("MeshPart") and loaded or loaded:FindFirstChildWhichIsA("MeshPart", true)
							if mesh and not cache:FindFirstChild(name) then
								local copy = mesh:Clone()
								copy.Name = name
								copy.Anchored = true
								copy.CanCollide = false
								copy.CanQuery = false
								copy.CanTouch = false
								copy.Parent = cache
								got = true
							elseif mesh then
								got = true
							end
							loaded:Destroy()
							if got then break end
						else
							warn("[Roster20] VFX model " .. tostring(name) .. " (" .. tostring(id) .. ") load try " .. attempt .. " failed: " .. tostring(loaded))
						end
						task.wait(1.5 * attempt)
					end
					if got then ready += 1 end
					done += 1
					cache:SetAttribute("Ready", ready)
					cache:SetAttribute("Done", done)
				end)
			end
		end
	end
end
preloadVfxModels()

local lastAnim = {}
Players.PlayerRemoving:Connect(function(player) lastAnim[player] = nil end)
animEv.OnServerEvent:Connect(function(player, action)
	if typeof(player) ~= "Instance" or type(action) ~= "string" then return end
	if #action < 1 or #action > 24 then return end
	if string.find(action, "[^%w_]") then return end
	local t = os.clock()
	if lastAnim[player] and t - lastAnim[player] < 0.12 then return end
	lastAnim[player] = t
	local char = player.Character
	if not char then return end
	for _, pl in ipairs(Players:GetPlayers()) do
		if pl ~= player then
			fxEv:FireClient(pl, "anim", char, action)
		end
	end
end)

local Lab, N9
for _ = 1, 900 do
	Lab, N9 = _G.SOPLabItems, _G.SOPItemsNov9
	if Lab and Lab.HANDLERS and Lab.consume and Lab.setCd and Lab.onCd and N9 and N9.hit then break end
	task.wait(0.1)
end
if not (Lab and Lab.HANDLERS and N9 and N9.hit) then
	warn("[Roster20] lab item system is not running")
	return
end

local CombatUtil = require(SSS:WaitForChild("CombatUtil"))
local WorldClock = require(SSS:WaitForChild("SOPWorldClock"))
local Roster = require(RS:WaitForChild("ItemSystem"):WaitForChild("ItemRoster20"))
local Combat = require(RS:WaitForChild("ItemSystem"):WaitForChild("ItemCombat"))

local function now()
	return os.clock()
end

-- Manual queues use real timestamps. Carry every deadline forward by exactly the
-- stopped time for that effect, without blocking casts created during the stop.
local function effectHeld(e)
 local held = WorldClock.heldSince(e.clockStarted or now())
 local delta = held - (e.clockHeld or 0)
 e.clockHeld = held
 if delta > 0 then
  for _, key in ipairs({ "til", "armed", "fuseAt", "t0" }) do
   if type(e[key]) == "number" then e[key] += delta end
  end
  for _, key in ipairs({ "lock", "credit" }) do
   if e[key] then for model, deadline in pairs(e[key]) do e[key][model] = deadline + delta end end
  end
 end
 return e.clockStarted ~= nil and WorldClock.isHeld(e.clockStarted)
end

local function fxAll(...)
	fxEv:FireAllClients(...)
end

local function fxTo(player, ...)
	if player then fxEv:FireClient(player, ...) end
end

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

local function unitFlat(v)
	local f = flat(v)
	if f.Magnitude > 0.05 then return f.Unit end
	return Vector3.new(0, 0, -1)
end

local function isUse(a)
	return type(a) == "table" and (a.phase == "use" or a.phase == "release" or a.phase == "swing")
end

local function alive(model)
	local hum = model and model.Parent and model:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0 and model:FindFirstChild("HumanoidRootPart") ~= nil
end

local function humOf(model)
	return model and model:FindFirstChildOfClass("Humanoid")
end

local function attackerModel(knocker)
	if typeof(knocker) ~= "Instance" then return nil end
	if knocker:IsA("Player") then return knocker.Character end
	if knocker:IsA("Model") then return knocker end
	return nil
end

local function spend(char, def, player, tool)
	Lab.setCd(char, def.id, def.lab.cooldown or def.cooldown or 0.8, player)
	Lab.consume(tool, def, 0.35)
end

local function aimOf(char, root, a)
	local head = char:FindFirstChild("Head")
	local hp = head and head.Position or (root.Position + Vector3.new(0, 1.5, 0))
	local v = type(a) == "table" and a.dir or nil
	local finite = typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z
		and math.abs(v.X) < 1e6 and math.abs(v.Y) < 1e6 and math.abs(v.Z) < 1e6
	local dir = (finite and v.Magnitude > 0.3) and v.Unit or root.CFrame.LookVector
	return hp, dir
end

local function rayExcl(ownerChar)
	local prm = RaycastParams.new()
	prm.FilterType = Enum.RaycastFilterType.Exclude
	local ex = {}
	for _, pl in ipairs(Players:GetPlayers()) do
		if pl.Character then ex[#ex + 1] = pl.Character end
	end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then ex[#ex + 1] = bots end
	local folder = Workspace:FindFirstChild("Roster20World")
	if folder then ex[#ex + 1] = folder end
	if ownerChar then ex[#ex + 1] = ownerChar end
	prm.FilterDescendantsInstances = ex
	return prm
end

-- Grapple must be able to hit another character. World FX stays out of the ray.
local function rayHook(ownerChar)
	local prm = RaycastParams.new()
	prm.FilterType = Enum.RaycastFilterType.Exclude
	local ex = {}
	if ownerChar then ex[#ex + 1] = ownerChar end
	local folder = Workspace:FindFirstChild("Roster20World")
	if folder then ex[#ex + 1] = folder end
	local fx = Workspace:FindFirstChild("Roster20FX")
	if fx then ex[#ex + 1] = fx end
	prm.FilterDescendantsInstances = ex
	return prm
end

local function characterFrom(inst)
	local m = inst
	while m and m ~= Workspace do
		if m:IsA("Model") and m:FindFirstChildOfClass("Humanoid") then
			return m
		end
		m = m.Parent
	end
	return nil
end

local worldFolder
local function world()
	if worldFolder and worldFolder.Parent then return worldFolder end
	worldFolder = Workspace:FindFirstChild("Roster20World")
	if not worldFolder then
		worldFolder = Instance.new("Folder")
		worldFolder.Name = "Roster20World"
		worldFolder.Parent = Workspace
	end
	return worldFolder
end

local HITSTOP = 0.06
local hitStops = setmetatable({}, { __mode = "k" })

local function launch(e, dir, power, lift)
	local root = e.root
	if not (root and root.Parent) then return end
	local flatDir = flat(dir)
	local horiz = Vector3.new()
	local up
	if flatDir.Magnitude < 0.2 then
		up = math.clamp(power or 64, 48, 90)
	else
		horiz = flatDir.Unit * math.clamp(power or 42, 36, 70)
		up = math.clamp((lift or 0.75) * 46, 24, 78)
	end
	root.AssemblyLinearVelocity = horiz + Vector3.new(0, up, 0)
	local hum = humOf(e.model)
	if hum then
		-- Overlapping hits share the ORIGINAL state; a later hit must not remember our temporary true as its baseline.
		local state = hitStops[hum]
		if not state then
			state = { was = hum.PlatformStand, seq = 0 }
			hitStops[hum] = state
		end
		state.seq += 1
		local seq = state.seq
		hum.PlatformStand = true
		task.delay(HITSTOP, function()
			if hitStops[hum] ~= state or state.seq ~= seq then return end
			hitStops[hum] = nil
			if hum.Parent then
				hum.PlatformStand = state.was
			end
		end)
	end
end

local function hit(e, dir, power, lift, knocker, ownerId, id)
	if not (e and e.root and alive(e.model)) then return false end
	local ok = N9.hit(e, dir, power, lift, knocker, ownerId, id, "r20") == true
	if ok and (power or 0) >= 16 then
		launch(e, dir, power, lift)
	end
	return ok
end

local function bodiesNear(pos, radius, exclude)
	local seen = {}
	local out = {}
	local function add(model)
		if not model or model == exclude or seen[model] or not alive(model) then return end
		local root = model:FindFirstChild("HumanoidRootPart")
		if not root then return end
		seen[model] = true
		out[#out + 1] = { model = model, root = root }
	end
	if CombatUtil and CombatUtil.inRadius then
		for _, e in ipairs(CombatUtil.inRadius(pos, exclude, radius)) do
			add(e.model)
		end
	end
	local ok, parts = pcall(function()
		return Workspace:GetPartBoundsInRadius(pos, radius)
	end)
	if ok and type(parts) == "table" then
		for _, p in ipairs(parts) do
			add(characterFrom(p))
		end
	end
	return out
end

local function ahead(char, pos, look, range, dot)
	if not Lab.inFront then return nil end
	local list = Lab.inFront(char, pos, look, range, dot, 8)
	return list and list[1]
end

-- Giant hits harder. A bubble swallows the next knockback from any source and bounces the attacker.
local BODY_SCALES = { "BodyWidthScale", "BodyHeightScale", "BodyDepthScale", "HeadScale" }

local function popBubble(model, root, knocker, reflect)
	if not (model and model:GetAttribute("R20Bubble") == true and root) then
		return false
	end
	model:SetAttribute("R20Bubble", nil)
	local bub = model:FindFirstChild("R20Bubble")
	if bub then bub:Destroy() end
	fxAll("bubblePop", model, root.Position)
	if reflect then
		local atk = attackerModel(knocker)
		local ar = atk and atk:FindFirstChild("HumanoidRootPart")
		if atk and ar and atk ~= model and alive(atk) then
			local d = flat(ar.Position - root.Position)
			local away = d.Magnitude > 0.2 and d.Unit or Vector3.new(0, 0.2, -1)
			reflect(ar, away, atk)
		end
	end
	return true
end

local origHit = N9.hit
N9.hit = function(e, dir, power, lift, knocker, ownerId, id, kind, gainPower)
	if e and Combat.bubbleBlocks("N9.hit") and popBubble(e.model, e.root, knocker, function(ar, away, atk)
		N9.hit({ model = atk, root = ar }, away, 34, 0.6, e.model, ownerId, "R20_BubbleShield", "reflect", nil)
	end) then
		return false
	end
	local atk = attackerModel(knocker)
	local mult = 1
	if atk then
		local untilT = atk:GetAttribute("R20GiantUntil")
		if type(untilT) == "number" and untilT > now() then
			mult = atk:GetAttribute("R20HitMult") or 1.35
		end
	end
	local gain = gainPower
	if type(gain) == "number" then gain = gain * mult end
	return origHit(e, dir, (power or 0) * mult, lift, knocker, ownerId, id, kind, gain)
end

local prevScale = CombatUtil.knockbackScale
if type(prevScale) == "function" then
	function CombatUtil.knockbackScale(model)
		local s = prevScale(model)
		if typeof(model) == "Instance" then
			local untilT = model:GetAttribute("R20GiantUntil")
			if type(untilT) == "number" and untilT > now() then
				s *= model:GetAttribute("R20KbMult") or 0.55
			end
		end
		return s
	end
end

local gloves, gloveSequence = {}, 0
local gloveStateElapsed, hadGloveState = 0, false
local bombs = {}
local bombSequence = 0
local bombStateElapsed, hadBombState = 0, false
local IS = RS:WaitForChild("ItemSystem")
local DeployableSupport = require(IS:WaitForChild("DeployableSupport"))
local DeployablePlacement = require(IS:WaitForChild("DeployablePlacement"))
local placed = {}
local watches = {}
local pulls = {}
local fans = {}
local roundGeneration = 0

-- ItemHandler.push and pushItem are the knockback entries blessings and older items use.
-- N9.hit is only the roster item path. Both go through the same bubble.
task.spawn(function()
	for _ = 1, 900 do
		local ih = _G.SOPItemHandler
		if ih and type(ih.push) == "function" and type(ih.pushItem) == "function" and ih.__r20Bubble ~= true then
			local origPush = ih.push
			local origPushItem = ih.pushItem
			ih.__r20Bubble = true
			local function wrap(source, orig)
				return function(root, dir, power, lift, knocker, ignoreShield)
					local model = typeof(root) == "Instance" and root.Parent or nil
					if Combat.bubbleBlocks(source) and popBubble(model, root, knocker, function(ar, away)
						ih.push(ar, away, 34, 0.6, model, true)
					end) then
						return false
					end
					return orig(root, dir, power, lift, knocker, ignoreShield)
				end
			end
			ih.push = wrap("push", origPush)
			ih.pushItem = wrap("pushItem", origPushItem)
			break
		end
		task.wait(0.1)
	end
end)

local function placePart(name, size, cf, color, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Parent = world()
	return p
end

-- Presentation carriers only: non-colliding/non-queryable and destroyed with the owning world effect.
local DangerTags = game:GetService("CollectionService")
local function paintDanger(ring, trap)
	ring:SetAttribute("SOPDangerTrap", trap)
	ring:SetAttribute("SOPDangerFill", 0)
	DangerTags:AddTag(ring, "SOPDangerRing")
end
local function setDanger(ring, deadline, length, isArm)
	if not (ring and ring.Parent) or ring:GetAttribute("SOPDangerFill") == 1 then return end
	local left = deadline - now()
	local alpha = math.clamp(1 - left / math.max(length, 0.001), 0, 1)
	local amount = isArm and left <= 0 and 1 or math.floor(math.min(alpha,.999)*8)/8
	if ring:GetAttribute("SOPDangerFill") ~= amount then ring:SetAttribute("SOPDangerFill", amount) end
end

local function markTrap(part, player, title, color, radius, groundCenter, drawRadius)
	if not (part and part.Parent) then return end
	part:SetAttribute("R20Owner", player and player.UserId or 0)
	part:SetAttribute("R20Title", title)
	part:SetAttribute("R20Radius", radius or 4)
	part:SetAttribute("R20Deploy", true)
	-- POLISH (the owner, playtest clip): no floating text labels on traps and pads (the pink "LAUNCH" boxes stacked three
	-- deep). A trap is marked ONCE per part: any older label or ring from an earlier call is removed first, so a handler that
	-- runs twice cannot stack a second ring. The owner still gets the ground ring; there is no BillboardGui any more.
	for _, old in ipairs(part:GetChildren()) do
		if old.Name == "TrapLabel" or old.Name == "TrapDecal" then old:Destroy() end
	end
	local ring = Instance.new("Part")
	ring.Name = "TrapDecal"
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.Transparency = 1
	local wide = math.max((radius or 4) * 2, 4)
	ring.Size = Vector3.new(wide, 0.08, wide)
	ring.CFrame = CFrame.new(part.Position.X, part.Position.Y - part.Size.Y * 0.5 + 0.08, part.Position.Z)
	if groundCenter then
		local reach = drawRadius or radius
		ring.Size = Vector3.new(reach * 2, 0.025, reach * 2)
		ring.CFrame = CFrame.new(groundCenter + Vector3.new(0, 0.075, 0))
		ring.Color = color ring.CastShadow = false ring.Parent = part
		paintDanger(ring, true)
		return ring
	end
	ring.Parent = part
	local dec = Instance.new("Decal")
	dec.Name = "Ring"
	dec.Face = Enum.NormalId.Top
	dec.Texture = "rbxassetid://116412073988279"
	dec.Color3 = color
	dec.Transparency = 0.15
	dec.Parent = ring
end

local function nearList(pos, radius, exclude, ySlack)
	local out = {}
	for _, e in ipairs(CombatUtil.inRadius(pos, exclude, radius)) do
		if e.root and math.abs(e.root.Position.Y - pos.Y) <= (ySlack or 6) and alive(e.model) then
			out[#out + 1] = e
		end
	end
	return out
end

local function blastReach(radius) return (radius or 8) + 2 end
local function blast(pos, radius, power, lift, char, knocker, ownerId, id)
	local reach = blastReach(radius)
	for _, e in ipairs(bodiesNear(pos, reach, char)) do
		if alive(e.model) then
			local d = flat(e.root.Position - pos)
			local dir = d.Magnitude > 0.4 and d.Unit or Vector3.new(0, 0.3, -1)
			hit(e, dir, power, lift, knocker, ownerId, id)
		end
	end
end

-- ---------- handlers ----------
local Hn = {}

function Hn.r20_boom(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local T = def.lab
	spend(char, def, player, tool)
	local origin, dir = aimOf(char, root, a)
	local speed = T.speed or 46
	bombSequence += 1
	bombs[#bombs + 1] = {
        netId = bombSequence,
        clockStarted = now(), clockHeld = 0,
		pos = origin + dir * 1.2,
		vel = dir * speed + Vector3.new(0, speed * 0.45, 0),
		grav = T.grav or 70,
		bounces = T.bounces or 2,
		char = char,
		def = def,
		knocker = knocker,
		ownerId = ownerId,
		til = now() + 4.5,
		fuseAt = nil,
	}
	fxAll("boomThrow", bombs[#bombs].pos, bombs[#bombs].vel, bombSequence)
	return true
end

function Hn.r20_glove(char, root, def, a, knocker, ownerId, player, tool)
 if not isUse(a) or Lab.onCd(char, def.id) or not alive(char) then return false end
 if player and (player.Character ~= char or player:GetAttribute("InRound") ~= true) then return false end
 local T = def.lab
 local _, dir = aimOf(char, root, a)
 local look = unitFlat(dir) -- committed once; no selected victim and no homing
 spend(char, def, player, tool)
 gloveSequence += 1
 local origin = root.Position + Vector3.new(0,1.2,0)
 gloves[#gloves+1] = {
  netId=gloveSequence, char=char, root=root, player=player, pos=origin, origin=origin,
  look=look, remaining=math.max(T.range or 18,16), power=T.power, lift=T.lift,
  knocker=knocker, ownerId=ownerId, id=def.id, generation=roundGeneration,
  clockStarted=now(), clockHeld=0,
 }
 fxAll("gloveStart",gloveSequence,origin,look)
 return true
end

function Hn.r20_thunder(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local T = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir)
	local e = ahead(char, root.Position, look, math.max(T.range or 38, 28), math.min(T.dot or 0.6, 0.25))
	if not (e and e.root) then
		local near = bodiesNear(root.Position + look * 14, 9, char)
		e = near[1]
	end
	if not (e and e.root) then
		Lab.setCd(char, def.id, 0.35, player)
		-- batch 20: carry the reason - the client renders it in the deny toast.
		-- Before this the bare "whiff" arrived with no client branch at all.
		fxTo(player, "whiff", "No one in range")
		return false
	end
	spend(char, def, player, tool)
	local to = e.root.Position -- immutable strike center, never follows the chosen body
 local victim, vroot = e.model, e.root
 local ground = Workspace:Raycast(to, Vector3.new(0,-12,0), rayExcl(char))
 local mark = ground and ground.Position or (to-Vector3.new(0,3,0))
 local castGeneration = roundGeneration
 local originalVictimPlayer = Players:GetPlayerFromCharacter(victim)
 fxAll("thunderTell", mark, Combat.THUNDER_WARN, Combat.THUNDER_RADIUS, Workspace:GetServerTimeNow())
 task.delay(Combat.THUNDER_WARN, function()
  if castGeneration ~= roundGeneration then return end
  if not alive(victim) or not alive(char) or not root.Parent or not vroot.Parent then return end
  if victim:FindFirstChild("HumanoidRootPart") ~= vroot then return end
  if player and (player.Character ~= char or player:GetAttribute("InRound") ~= true) then return end
  if originalVictimPlayer and (originalVictimPlayer.Character ~= victim or originalVictimPlayer:GetAttribute("InRound") ~= true) then return end
  -- The bolt lands on the same marked spot even when its original target has escaped.
  fxAll("thunderHit", root.Position + Vector3.new(0,2,0), mark)
  if not Combat.thunderContains(to.X,to.Y,to.Z,vroot.Position.X,vroot.Position.Y,vroot.Position.Z) then return end
  local d = flat(to-root.Position)
  local push = d.Magnitude > 0.4 and d.Unit or look
  if hit({ model = victim, root = vroot }, push, T.power, T.lift, knocker, ownerId, def.id) then
   local hum = humOf(victim)
   if hum then CombatUtil.setMod(hum, "r20_stun", { mult = 0 }, T.stun or 0.55) end
  end
 end)
	return true
end

function Hn.r20_stomp(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local T = def.lab
	spend(char, def, player, tool)
	local hop = T.hop or 62
	fxAll("stompHop", char)
	fxTo(player, "selfHop", hop)
	if player == nil then
		root.AssemblyLinearVelocity = Vector3.new(0, hop, 0)
	end
	local castGeneration = roundGeneration
	WorldClock.task.delay(T.air or 0.42, function()
		if castGeneration ~= roundGeneration then return end
		if not alive(char) or root.Parent ~= char or char:FindFirstChild("HumanoidRootPart") ~= root then return end
		if player and (player.Character ~= char or player:GetAttribute("InRound") ~= true) then return end
		local pos = root.Position
		local params = rayExcl(char)
		local ground = Workspace:Raycast(pos, Vector3.new(0, -30, 0), params)
		local spot = ground and ground.Position or (pos - Vector3.new(0, 3, 0))
		blast(spot, T.radius or 15, T.power, T.lift, char, knocker, ownerId, def.id)
		fxAll("stompSlam", spot, T.radius or 15)
	end)
	return true
end

local function pullModel(model, body, dest, dur)
	if not (model and body) then return end
	local pl = Players:GetPlayerFromCharacter(model)
	if pl then
		fxTo(pl, "selfZip", dest, dur)
	end
	-- One movement writer per body. A newer grapple replaces its older pull.
	for i = #pulls, 1, -1 do
		if pulls[i].root == body then table.remove(pulls, i) end
	end
	pulls[#pulls + 1] = {
        clockStarted = now(), clockHeld = 0,
		root = body, model = model, generation = roundGeneration, from = body.Position, dest = dest, t0 = now(), dur = dur, player = pl,
	}
end

function Hn.r20_grapple(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local T = def.lab
	local origin, dir = aimOf(char, root, a)
	local range = T.range or 180
	local hitR = Workspace:Raycast(origin, dir * range, rayHook(char))
	if not hitR then
		local miss = Combat.grapplePlan("miss")
		Lab.setCd(char, def.id, 0.35, player)
		-- batch 20: carry the reason - the client renders it in the deny toast.
		fxTo(player, "whiff", "Nothing to grapple")
		return miss.ok
	end
	local victim = characterFrom(hitR.Instance)
	local kind = (victim and victim ~= char and alive(victim)) and "player" or "surface"
	local plan = Combat.grapplePlan(kind)
	if kind == "player" and CombatUtil.isProtected(victim, root.Position) then
		Lab.setCd(char, def.id, 0.35, player)
		-- batch 20: carry the reason - the client renders it in the deny toast.
		-- isProtected covers shield ForceField / barrier, SlothImmune, BellyFlopAir, PhantomPhase.
		fxTo(player, "whiff", "That player is protected")
		return false
	end
	spend(char, def, player, tool)
	local n = hitR.Normal
	local px, py, pz = Combat.grapplePoint(hitR.Position.X, hitR.Position.Y, hitR.Position.Z, n.X, n.Y, n.Z, plan.standoff)
	if plan.mode == "yank" then
		local vroot = victim:FindFirstChild("HumanoidRootPart")
		local face = unitFlat(root.CFrame.LookVector)
		local dest = root.Position + face * plan.standoff + Vector3.new(0, 1, 0)
		fxAll("grapple", origin, hitR.Position, dest, "yank")
		pullModel(victim, vroot, dest, 0.4)
	else
		local dest = Vector3.new(px, py, pz)
		fxAll("grapple", origin, hitR.Position, dest, "pull")
		pullModel(char, root, dest, 0.4)
	end
	return plan.ok
end

function Hn.r20_bounce(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local T = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir)
	local spot, ground = DeployablePlacement.plan("r20_bounce", root.Position, look, function(origin, delta)
        return Workspace:Raycast(origin, delta, rayExcl(char))
    end)
	spend(char, def, player, tool)
	-- POLISH: one live pad per owner. A new pad replaces the old one (no stacked pads and no stacked pad pops).
	for i = #placed, 1, -1 do
		local old = placed[i]
		if old.kind == "pad" and old.owner == char then
			if old.part and old.part.Parent then old.part:Destroy() end
			table.remove(placed, i)
		end
	end
	local part = placePart("BouncePad", Vector3.new(5.5, 0.5, 5.5), CFrame.new(spot + Vector3.new(0, 0.28, 0)), Color3.fromRGB(255, 92, 168))
	part.Material = Enum.Material.SmoothPlastic
	placed[#placed + 1] = {
        clockStarted = now(), clockHeld = 0,
        support = DeployableSupport.capture(ground and ground.Instance, spot, part.CFrame),
		kind = "pad", pos = spot, r = math.max(T.radius or 4.5, 5), up = T.up or 78,
		til = now() + (T.life or 10), part = part, owner = char, lock = {},
	}
	markTrap(part, player, "LAUNCH", Color3.fromRGB(255, 92, 168), math.max(T.radius or 4.5, 5))
	fxAll("pad", spot, math.max(T.radius or 4.5, 5))
	return true
end

function Hn.r20_blink(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local T = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir)
	local dist = T.dist or 18
	local cast = Workspace:Raycast(root.Position, look * dist, rayExcl(char))
	local travel = dist
	if cast then travel = math.max(0, (cast.Position - root.Position).Magnitude - 2.5) end
	if travel < 1.5 then
		-- batch 21: a blink this short moves nowhere (a wall is within 4 studs),
		-- so refuse it instead of spending a use + cooldown on a ~0-stud blink.
		-- The client hides its aim line below the same distance (Roster20Client
		-- blinkAim/showAim: line hides when travel < 1.55), so the press already
		-- reads as useless on screen. Same 0.35 s whiff cooldown + deny-toast
		-- reason as the batch-20 thunder/grapple whiffs.
		Lab.setCd(char, def.id, 0.35, player)
		fxTo(player, "whiff", "No room to blink")
		return false
	end
	spend(char, def, player, tool)
	local from = root.Position
	local dest = from + look * travel
	root.CFrame = CFrame.new(dest, dest + look)
	root.AssemblyLinearVelocity = Vector3.new()
	root.AssemblyAngularVelocity = Vector3.new()
	fxAll("blink", from, dest)
	return true
end

function Hn.r20_banana(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local T = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir)
	local spot, ground = DeployablePlacement.plan("r20_banana", root.Position, look, function(origin, delta)
        return Workspace:Raycast(origin, delta, rayExcl(char))
    end)
	spend(char, def, player, tool)
	local part = placePart("BananaPeel", Vector3.new(2.4, 0.4, 4.6), CFrame.new(spot + Vector3.new(0, 0.22, 0)), Color3.fromRGB(255, 214, 48))
	placed[#placed + 1] = {
        clockStarted = now(), clockHeld = 0,
        support = DeployableSupport.capture(ground and ground.Instance, spot, part.CFrame),
		kind = "banana", pos = spot, r = math.max(T.radius or 2.4, 4.2), slide = math.max(T.slide or 36, 48),
		til = now() + (T.life or 8), part = part, owner = char, armed = now() + 0.35,
	}
	markTrap(part, player, "SLIP", Color3.fromRGB(255, 214, 48), 4.2)
	fxAll("banana", spot, 4.2)
	return true
end

function Hn.r20_spring(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local T = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir)
	local spot, ground = DeployablePlacement.plan("r20_spring", root.Position, look, function(origin, delta)
        return Workspace:Raycast(origin, delta, rayExcl(char))
    end)
	spend(char, def, player, tool)
	local part = placePart("SpringMine", Vector3.new(4.4, 1.4, 4.4), CFrame.new(spot + Vector3.new(0, 0.7, 0)), Color3.fromRGB(150, 72, 220))
	local mine = {
        clockStarted = now(), clockHeld = 0,
        support = DeployableSupport.capture(ground and ground.Instance, spot, part.CFrame),
		kind = "spring", pos = spot, r = math.max(T.trig or 2.6, 4.5), up = math.max(T.upPower or 72, 78), lift = T.lift or 1.15,
		til = now() + (T.life or 18), part = part, owner = char, armed = now() + (T.arm or 0.35),
		knocker = knocker, ownerId = ownerId, id = def.id,
	}
	placed[#placed + 1] = mine
	mine.dangerLength = T.arm or 0.35
	mine.dangerRing = markTrap(part, player, "POP", Color3.fromRGB(150, 72, 220), mine.r, spot)
	return true
end

function Hn.r20_fake(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local T = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir)
	local spot, ground = DeployablePlacement.plan("r20_fake", root.Position, look, function(origin, delta)
        return Workspace:Raycast(origin, delta, rayExcl(char))
    end)
	spend(char, def, player, tool)
	local part = placePart("FakeItemBox", Vector3.new(4.8, 4.2, 4.8), CFrame.new(spot + Vector3.new(0, 2.1, 0)), Color3.fromRGB(255, 196, 48))
	part.Material = Enum.Material.SmoothPlastic
	placed[#placed + 1] = {
        clockStarted = now(), clockHeld = 0,
        support = DeployableSupport.capture(ground and ground.Instance, spot, part.CFrame),
		kind = "fake", pos = spot, r = 4.6, blastR = math.max(T.blastR or 8, 11), power = T.power or 36, lift = T.lift or 0.6,
		til = now() + (T.life or 16), part = part, owner = char, armed = now() + (T.grace or 0.8),
		knocker = knocker, ownerId = ownerId, id = def.id,
	}
	markTrap(part, player, "TRICK", Color3.fromRGB(255, 196, 48), 4.6)
	fxAll("fake", spot, 4.6)
	return true
end

local function writeBodyScale(char, scale, storeBase)
	local hum = humOf(char)
	if not hum then return end
	for _, name in ipairs(BODY_SCALES) do
		local nv = hum:FindFirstChild(name)
		if not nv then
			nv = Instance.new("NumberValue")
			nv.Name = name
			nv.Value = 1
			nv.Parent = hum
		end
		if storeBase and char:GetAttribute("R20Base" .. name) == nil then
			char:SetAttribute("R20Base" .. name, nv.Value)
		end
		nv.Value = scale
	end
end

local function applyGiantScale(char, base, factor)
	local plan = Combat.giantScale(base, factor, true)
	local ok = pcall(function()
		char:ScaleTo(plan.scale)
	end)
	local observed
	pcall(function()
		observed = char:GetScale()
	end)
	if ok and Combat.scaleStuck(plan.scale, observed) then
		char:SetAttribute("R20ScaleMethod", "ScaleTo")
		return
	end
	local body = Combat.giantScale(base, factor, false)
	writeBodyScale(char, body.scale, true)
	char:SetAttribute("R20ScaleMethod", "BodyScale")
end

local function restoreGiantScale(char)
	local method = char:GetAttribute("R20ScaleMethod")
	local base = char:GetAttribute("R20BaseScale") or 1
	if method == "BodyScale" then
		local hum = humOf(char)
		if hum then
			for _, name in ipairs(BODY_SCALES) do
				local nv = hum:FindFirstChild(name)
				local stored = char:GetAttribute("R20Base" .. name)
				if nv and type(stored) == "number" then
					nv.Value = stored
				end
				char:SetAttribute("R20Base" .. name, nil)
			end
		end
	else
		pcall(function()
			char:ScaleTo(base)
		end)
	end
	char:SetAttribute("R20ScaleMethod", nil)
end

local giants = {}

function Hn.r20_giant(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local T = def.lab
	spend(char, def, player, tool)
	local dur = T.time or 8
	local generation = roundGeneration
	giants[char] = true
	if char:GetAttribute("R20GiantUntil") == nil or char:GetAttribute("R20GiantUntil") < now() then
		local base = 1
		pcall(function()
			base = char:GetScale()
		end)
		if type(base) ~= "number" or base <= 0 then base = 1 end
		char:SetAttribute("R20BaseScale", base)
		applyGiantScale(char, base, T.scale or 1.45)
	end
	char:SetAttribute("R20GiantUntil", now() + dur)
	char:SetAttribute("R20HitMult", T.hitMult or 1.35)
	char:SetAttribute("R20KbMult", T.kbMult or 0.55)
	fxAll("giant", char, dur)
	task.delay(dur, function()
		if generation ~= roundGeneration then return end
		if not char.Parent then giants[char] = nil return end
		if (char:GetAttribute("R20GiantUntil") or 0) > now() + 0.05 then return end
		giants[char] = nil
		restoreGiantScale(char)
		char:SetAttribute("R20GiantUntil", nil)
		char:SetAttribute("R20HitMult", nil)
		char:SetAttribute("R20KbMult", nil)
	end)
	return true
end

function Hn.r20_bubble(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local T = def.lab
	spend(char, def, player, tool)
	char:SetAttribute("R20Bubble", true)
	local old = char:FindFirstChild("R20Bubble")
	if old then old:Destroy() end
	local bub = Instance.new("Part")
	bub.Name = "R20Bubble"
	bub.Shape = Enum.PartType.Ball
	bub.Size = Vector3.new(7, 7, 7)
	bub.Color = Color3.fromRGB(120, 220, 255)
	bub.Material = Enum.Material.Glass
	bub.Transparency = 0.45
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "Emitter"
	pe.Rate = 6
	pe.Lifetime = NumberRange.new(0.25, 0.4)
	pe.Speed = NumberRange.new(0.4, 1.2)
	pe.Size = NumberSequence.new(0.12)
	pe.Transparency = NumberSequence.new(0)
	pe.LightEmission = 1
	pe.Color = ColorSequence.new(bub.Color)
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Parent = bub
	bub.CanCollide = false
	bub.CanQuery = false
	bub.CanTouch = false
	bub.Massless = true
	bub.CFrame = root.CFrame
	bub.Parent = char
	local w = Instance.new("WeldConstraint")
	w.Part0 = root
	w.Part1 = bub
	w.Parent = bub
	fxAll("bubble", char, T.time or 8)
	task.delay(T.time or 8, function()
		if char:GetAttribute("R20Bubble") == true then
			char:SetAttribute("R20Bubble", nil)
			if bub.Parent then bub:Destroy() end
			fxAll("bubblePop", char, root.Position)
		end
	end)
	return true
end

function Hn.r20_speed(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local T = def.lab
	local hum = humOf(char)
	if not hum then return false end
	spend(char, def, player, tool)
	CombatUtil.setMod(hum, "r20_speed", { mult = T.mult or 1.7 }, T.time or 5)
	fxAll("speed", char, T.time or 5)
	return true
end

function Hn.r20_wings(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local T = def.lab
	spend(char, def, player, tool)
	watches[char] = {
        clockStarted = now(), clockHeld = 0,
		y = root.Position.Y, til = now() + (T.time or 12), drop = T.drop or 10, up = T.up or 74, used = false,
	}
	fxAll("wings", char, T.time or 12)
	return true
end

function Hn.r20_wall(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local T = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir)
	local aheadPos = root.Position + look * (T.ahead or 4.5) + Vector3.new(0, 4, 0)
	local ground = Workspace:Raycast(aheadPos, Vector3.new(0, -16, 0), rayExcl(char))
	local spot = ground and ground.Position or (root.Position + look * (T.ahead or 4.5))
	spend(char, def, player, tool)
	local wall = Instance.new("Part")
	wall.Name = "IceWall"
	wall.Size = Vector3.new(T.width or 10, T.height or 6.5, T.thick or 1.3)
	wall.CFrame = CFrame.new(spot + Vector3.new(0, wall.Size.Y / 2, 0), spot + look)
	wall.Color = Color3.fromRGB(186, 230, 248)
	wall.Material = Enum.Material.Ice
	wall.Transparency = 0
	wall.Anchored = true
	wall.CanCollide = true
	wall.CanQuery = true
	wall.CanTouch = false
	wall.Parent = world()
	fxAll("wall", wall.Position, look, T.life or 6)
	local breakAt = wall.Position
	Debris:AddItem(wall, T.life or 6)
	task.delay(T.life or 6, function()
		fxAll("wallBreak", breakAt)
	end)
	return true
end

function Hn.r20_fan(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local T = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir)
	spend(char, def, player, tool)
	local length = T.length or 24
	local mid = root.Position + look * (length * 0.5) + Vector3.new(0, 1.2, 0)
	local vol = placePart("WindVolume", Vector3.new(length * 0.45, 5, length), CFrame.lookAt(mid, mid + look), Color3.fromRGB(64, 200, 72), Enum.Material.Neon)
	vol.Transparency = 1
	fans[#fans + 1] = {
        clockStarted = now(), clockHeld = 0,
		char = char, root = root, player = player, generation = roundGeneration, look = look, length = length, dot = math.min(T.dot or 0.55, 0.32),
		power = math.max(T.power or 18, 28), lift = T.lift or 0.2, til = now() + (T.time or 1.6),
		knocker = knocker, ownerId = ownerId, id = def.id, vol = vol, credit = {},
	}
	fxAll("fan", root.Position, look, length, T.time or 1.6, vol)
	return true
end

for k, fn in pairs(Hn) do
	Lab.HANDLERS[k] = function(...)
		local ok, res = pcall(fn, ...)
		if not ok then
			warn("[Roster20] " .. k .. ": " .. tostring(res))
			return false
		end
		return res
	end
end

local function isRoster(def)
	return def and type(def.id) == "string" and string.sub(def.id, 1, 4) == "R20_"
end

-- The shared foam-bat swing launches mostly upward and uses a tight cone.
-- The hammer instead smashes everyone in a wide front arc sideways off the pillar.
-- These overrides must be installed AFTER the reused handlers are registered.
-- Script startup order is not a contract; otherwise the old initializer can replace the hammer/trap wrappers.
for _ = 1, 900 do
	local base = _G.SOPItemsNov15
	if base and base.HANDLERS then break end
	task.wait(0.1)
end
local prevBat = Lab.HANDLERS.n15_foambat
local hammerCasts = setmetatable({}, { __mode = "k" })
Lab.HANDLERS.n15_foambat = function(char, root, def, a, knocker, ownerId, player, tool)
	if not isRoster(def) then
		if prevBat then return prevBat(char, root, def, a, knocker, ownerId, player, tool) end
		return false
	end
	if not isUse(a) or Lab.onCd(char, def.id) or hammerCasts[char] then return false end
	if not alive(char) or (player and player:GetAttribute("InRound") ~= true) then return false end
	local T = def.lab or {}
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir)
	local generation = roundGeneration
	local state = {}; hammerCasts[char] = state
	spend(char, def, player, tool)
	fxAll("bonkTell", char, look, 0.28, math.max(T.range or 14, 12))
	WorldClock.task.delay(0.28, function()
		if hammerCasts[char] ~= state then return end
		hammerCasts[char] = nil
		if generation ~= roundGeneration or not alive(char) or not root.Parent then return end
		if player and (player.Character ~= char or player:GetAttribute("InRound") ~= true) then return end
		local reach = math.max(T.range or 14, 12)
		local list = bodiesNear(root.Position + look * (reach * 0.45), reach * 0.7, char)
		local hitAny, firstHit = false, nil
		for _, e in ipairs(list) do
			local to = flat(e.root.Position - root.Position)
			if to.Magnitude < 0.3 or to.Unit:Dot(look) > -0.15 then
				if hit(e, (to.Magnitude > 0.3) and to.Unit or look, T.power or 40, T.lift or 0.9, knocker, ownerId, def.id) then
					hitAny = true; firstHit = firstHit or e.model
				end
			end
		end
		if not hitAny then
			-- A whiff is a short commitment, not an added launch or stun on the victim.
			Lab.setCd(char, def.id, 0.65, player)
			local hum = humOf(char)
			if hum then CombatUtil.setMod(hum, "r20_hammer_recover", { mult = 0.65 }, 0.35) end
		end
		fxAll("bonk", char, root.Position + look * 3.5)
		fxAll("melee", def.id, char, firstHit)
	end)
	return true
end
local prevSnap = Lab.HANDLERS.n15_snaptrap
Lab.HANDLERS.n15_snaptrap = function(char, root, def, a, knocker, ownerId, player, tool)
	if not prevSnap then return false end
	local ok, part = prevSnap(char, root, def, a, knocker, ownerId, player, tool)
	if ok and isRoster(def) then
		if part and part:IsA("BasePart") then
			local trig = math.max((def.lab and def.lab.trig) or 4.5, 4.5)
			part.Size = Vector3.new(0.45, trig * 2, trig * 2)
			markTrap(part, player, "CLAMP", Color3.fromRGB(220, 48, 48), trig, part.Position - Vector3.new(0, 0.12, 0), def.lab.trig)
		end
	end
	return ok
end

-- First swept contact owns the punch, even if a defense rejects the hit. No return-pass damage.
local function stepGloves(dt)
 for i=#gloves,1,-1 do
  local g=gloves[i]
  if effectHeld(g) then continue end
  local invalid=g.generation~=roundGeneration or not alive(g.char) or not g.root.Parent
  if g.player and (g.player.Character~=g.char or g.player:GetAttribute("InRound")~=true) then invalid=true end
  if invalid then
   fxAll("gloveEnd",g.netId,g.pos,false)
   table.remove(gloves,i)
  else
   local travel=Combat.gloveAdvance(g.remaining,dt)
   local delta=g.look*travel
   local params=rayHook(g.char)
   local cast
   -- Shape casts omit bodies already intersecting the starting sphere. Check exact overlap once.
   if not g.started then
    g.started=true
    local probe=Instance.new("Part")
    probe.Name="GloveOverlapProbe" probe.Shape=Enum.PartType.Ball probe.Size=Vector3.one*(Combat.GLOVE_RADIUS*2)
    probe.Anchored=true probe.CanCollide=false probe.CanTouch=false probe.CanQuery=false probe.Transparency=1
    probe.CFrame=CFrame.new(g.pos) probe.Parent=world()
    local overlap=OverlapParams.new() overlap.FilterType=params.FilterType overlap.FilterDescendantsInstances=params.FilterDescendantsInstances
    local initial=Workspace:GetPartsInPart(probe,overlap)
    local nearest=math.huge
    for _,part in ipairs(initial)do
     local distance=(part.Position-g.pos).Magnitude
     if distance<nearest then nearest=distance cast={Distance=0,Instance=part} end
    end
    probe:Destroy()
   end
   cast=cast or Workspace:Spherecast(g.pos,Combat.GLOVE_RADIUS,delta,params)
   if cast then
    local center=g.pos+g.look*math.clamp(cast.Distance,0,travel)
    local model=characterFrom(cast.Instance)
    local vr=model and model:FindFirstChild("HumanoidRootPart")
    local landed=false
    if vr and model~=g.char and alive(model) then
     local vp=Players:GetPlayerFromCharacter(model)
     if (vp and vp:GetAttribute("InRound")==true) or (not vp and model.Parent==Workspace:FindFirstChild("Bots")) then
      landed=hit({model=model,root=vr},g.look,g.power,g.lift,g.knocker,g.ownerId,g.id)==true
     end
    end
    fxAll("gloveEnd",g.netId,center,landed)
    table.remove(gloves,i)
   else
    g.pos+=delta
    g.remaining-=travel
    if g.remaining<=0.0001 then
     fxAll("gloveEnd",g.netId,g.pos,false)
     table.remove(gloves,i)
    end
   end
  end
 end
end

local function markBombFuse(b)
	local r = blastReach(b.def.lab.blastR or 10)
	local ground = Workspace:Raycast(b.pos, Vector3.new(0,-10,0), rayExcl(b.char))
	local at = ground and ground.Position or b.pos
	local host = placePart("BoomWarning", Vector3.new(r*2,.025,r*2), CFrame.new(at + Vector3.new(0,.075,0)), Color3.fromRGB(255,178,75))
	host.Transparency = 1 host.CastShadow = false
	b.dangerRing = host
	paintDanger(host, false)
end
local function stepBombs(dt)
	for i = #bombs, 1, -1 do
		local b = bombs[i]
        if effectHeld(b) then continue end
		local dead = now() > b.til or not alive(b.char)
		if b.fuseAt then
			setDanger(b.dangerRing, b.fuseAt, b.def.lab.fuse or 0.5, false)
			if now() >= b.fuseAt then
				if b.dangerRing and b.dangerRing.Parent then b.dangerRing:Destroy() end
				local T = b.def.lab
				blast(b.pos, T.blastR or 10, T.power, T.lift, b.char, b.knocker, b.ownerId, b.def.id)
				fxAll("boomBlast", b.pos, T.blastR or 10, b.netId)
				table.remove(bombs, i)
			end
		elseif dead then
			table.remove(bombs, i)
		else
			b.vel = b.vel + Vector3.new(0, -(b.grav or 70) * dt, 0)
			local nxt = b.pos + b.vel * dt
			local cast = Workspace:Raycast(b.pos, nxt - b.pos, rayExcl(b.char))
			local victim = nil
			for _, e in ipairs(CombatUtil.inRadius(b.pos, b.char, 2.2)) do
				if alive(e.model) and math.abs(e.root.Position.Y - b.pos.Y) < 4 then
					victim = e
					break
				end
			end
			if victim then
				b.pos = victim.root.Position
				b.vel = Vector3.new()
				b.fuseAt = now() + (b.def.lab.fuse or 0.5)
				fxAll("boomFuse", b.pos, b.def.lab.fuse or 0.5)
				markBombFuse(b)
			elseif cast and cast.Normal.Y > 0.45 and b.bounces > 0 then
				b.hasLanded = true
				b.bounces -= 1
				b.pos = cast.Position + cast.Normal * 0.45
				b.vel = Vector3.new(b.vel.X * 0.72, math.abs(b.vel.Y) * 0.62, b.vel.Z * 0.72)
				fxAll("boomBounce", b.pos)
			elseif cast and cast.Normal.Y > 0.45 then
				b.pos = cast.Position + Vector3.new(0, 0.4, 0)
				b.vel = Vector3.new()
				b.fuseAt = now() + (b.def.lab.fuse or 0.5)
				fxAll("boomFuse", b.pos, b.def.lab.fuse or 0.5)
				markBombFuse(b)
			elseif cast and math.abs(cast.Normal.Y) <= 0.45 then
				-- Pillar/wall sides ricochet without using a floor bounce or starting the fuse.
				local normal = cast.Normal.Unit
				local inward = b.vel:Dot(normal)
				if inward < 0 then b.vel -= normal * (2 * inward) end
				b.pos = cast.Position + normal * 0.45
				fxAll("boomBounce", b.pos)
			else
				b.pos = nxt
			end
		end
	end
end

local function launchUp(e, power, player)
	if not (e and e.root) then return end
	e.root.AssemblyLinearVelocity = Vector3.new(e.root.AssemblyLinearVelocity.X * 0.2, power, e.root.AssemblyLinearVelocity.Z * 0.2)
	local pl = Players:GetPlayerFromCharacter(e.model)
	if pl then fxTo(pl, "selfHop", power) end
end

local function stepPlaced()
	for i = #placed, 1, -1 do
		local p = placed[i]
        if not DeployableSupport.step(p) then
            if p.part and p.part.Parent then p.part:Destroy() end
            table.remove(placed, i)
            continue
        end
        if effectHeld(p) then continue end
		if p.dangerRing then setDanger(p.dangerRing, p.armed, p.dangerLength, true) end
		if now() > p.til or (p.part and not p.part.Parent) then
			if p.part and p.part.Parent then p.part:Destroy() end
			table.remove(placed, i)
		elseif p.kind == "pad" then
			local popped = false
			for _, e in ipairs(nearList(p.pos, p.r, nil, 4)) do
				local lock = p.lock[e.model]
				if (not lock or lock < now()) and e.root.AssemblyLinearVelocity.Y < 8 then
					p.lock[e.model] = now() + 0.8
					launchUp(e, p.up)
					-- POLISH: one pop effect per pad per tick, however many bodies were launched
					if not popped then
						popped = true
						fxAll("padPop", p.pos)
					end
				end
			end
		elseif now() >= (p.armed or 0) then
			local exclude = (p.kind == "fake") and nil or p.owner
			-- banana, spring and the fake box can catch the owner after the arm delay
			if p.kind ~= "fake" then exclude = nil end
			for _, e in ipairs(nearList(p.pos, p.r, nil, 4)) do
				if e.model ~= p.owner or now() >= (p.armed or 0) then
					if p.kind == "banana" and not CombatUtil.isProtected(e.model, p.pos) then
						local look = unitFlat(e.root.CFrame.LookVector)
						e.root.AssemblyLinearVelocity = look * (p.slide or 36) + Vector3.new(0, 12, 0)
						e.root.AssemblyAngularVelocity = Vector3.new(0, 14, 0)
						local hum = humOf(e.model)
						if hum then CombatUtil.setMod(hum, "r20_slip", { mult = 0.35 }, 0.8) end
						fxAll("bananaSlip", p.pos, e.model)
						if p.part then p.part:Destroy() end
						p.til = 0
						break
					elseif p.kind == "spring" then
						if hit(e, Vector3.new(0, 1, 0), 22, 0.35, p.knocker, p.ownerId, p.id) then
							launchUp(e, p.up)
						end
						fxAll("springPop", p.pos)
						if p.part then p.part:Destroy() end
						p.til = 0
						break
					elseif p.kind == "fake" and e.model ~= p.owner then
						blast(p.pos, p.blastR, p.power, p.lift, p.owner, p.knocker, p.ownerId, p.id)
						fxAll("fakeBoom", p.pos, p.blastR)
						if p.part then p.part:Destroy() end
						p.til = 0
						break
					end
				end
			end
		end
	end
end

local function stepPulls()
	for i = #pulls, 1, -1 do
		local p = pulls[i]
		-- Cancel stale body/participant identities before a held pull can resume or write.
		local stale = p.generation ~= roundGeneration or not p.model or p.root.Parent ~= p.model
			or p.model:FindFirstChild("HumanoidRootPart") ~= p.root or not alive(p.model)
			or (p.player and (p.player.Character ~= p.model or p.player:GetAttribute("InRound") ~= true))
		if stale then
			table.remove(pulls, i)
			continue
		end
        if effectHeld(p) then continue end
		if not p.root.Parent or not alive(p.root.Parent) then
			table.remove(pulls, i)
		else
			local t = (now() - p.t0) / p.dur
			if p.player and t < 1 then
				-- The owning client lerps. The server agrees when the pull finishes.
			elseif t >= 1 then
				p.root.CFrame = CFrame.new(p.dest, p.dest + p.root.CFrame.LookVector)
				p.root.AssemblyLinearVelocity = Vector3.new()
				table.remove(pulls, i)
			else
				local s = 1 - (1 - t) * (1 - t)
				local at = p.from:Lerp(p.dest, s)
				p.root.CFrame = CFrame.new(at, p.dest)
			end
		end
	end
end

local function stepFans(dt)
	for i = #fans, 1, -1 do
		local f = fans[i]
        -- Body-owned fan casts must not resume on stale participant or root identities.
        local stale = f.generation ~= roundGeneration or f.root.Parent ~= f.char
            or f.char:FindFirstChild("HumanoidRootPart") ~= f.root or not alive(f.char)
            or (f.player and (f.player.Character ~= f.char or f.player:GetAttribute("InRound") ~= true))
        if stale then
            local endPos = f.root.Parent and f.root.Position or f.look
            if f.vol and f.vol.Parent then f.vol:Destroy() end
            fxAll("fanEnd", endPos)
            table.remove(fans, i)
            continue
        end
        if effectHeld(f) then continue end
		if now() > f.til or not alive(f.char) or not f.root.Parent then
			local endPos = f.root.Parent and f.root.Position or f.look
			if f.vol and f.vol.Parent then f.vol:Destroy() end
			fxAll("fanEnd", endPos)
			table.remove(fans, i)
		else
			local face = unitFlat(f.root.CFrame.LookVector.Magnitude > 0.2 and f.root.CFrame.LookVector or f.look)
			local origin = f.root.Position
			local mid = origin + face * (f.length * 0.5)
			if f.vol then
				f.vol.CFrame = CFrame.lookAt(mid + Vector3.new(0, 1.2, 0), mid + face)
			end
            -- One defensive swat of an incoming airborne Boom. Original owner/credit/self immunity stay.
            for _, b in ipairs(bombs) do
                if b.char ~= f.char and not b.fanSwatted and not b.fuseAt and not b.hasLanded and now() <= b.til and not effectHeld(b) then
                    local floor = Workspace:Raycast(b.pos, Vector3.new(0, -1.5, 0), rayExcl(b.char))
                    local vx, vz = Combat.fanSwat(origin.X, origin.Y, origin.Z, face.X, face.Z,
                        b.pos.X, b.pos.Y, b.pos.Z, b.vel.X, b.vel.Z, f.length, f.dot,
                        floor ~= nil, false, false)
                    if vx then
                        b.fanSwatted = true
                        b.vel = Vector3.new(vx, b.vel.Y, vz)
                    end
                end
            end
			local impulse = Combat.fanImpulse(f.power, dt)
			for _, e in ipairs(CombatUtil.inRadius(mid, f.char, f.length * 0.6, CombatUtil.notProtected)) do
				if alive(e.model) and not CombatUtil.isProtected(e.model, origin) and Combat.inCone(origin.X, origin.Y, origin.Z, face.X, face.Z, e.root.Position.X, e.root.Position.Y, e.root.Position.Z, f.length, f.dot, 6) then
					if e.model:GetAttribute("R20Bubble") == true then
						popBubble(e.model, e.root, f.knocker, function(ar, away)
							local ih = _G.SOPItemHandler
							if ih and ih.push then
								ih.push(ar, away, 34, 0.6, e.model, true)
							end
						end)
					else
						local v = e.root.AssemblyLinearVelocity
						e.root.AssemblyLinearVelocity = v + face * impulse + Vector3.new(0, impulse * f.lift, 0)
						local last = f.credit[e.model] or 0
						if now() - last >= 0.45 then
							f.credit[e.model] = now()
							hit(e, face, f.power * 0.25, f.lift, f.knocker, f.ownerId, f.id)
						end
					end
				end
			end
		end
	end
end

local function stepWings()
	for char, w in pairs(watches) do
        if effectHeld(w) then continue end
		local root = char:FindFirstChild("HumanoidRootPart")
		if w.used or now() > w.til or not alive(char) or not root then
			watches[char] = nil
		elseif root.Position.Y < w.y - w.drop then
			w.used = true
			root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X * 0.15, w.up, root.AssemblyLinearVelocity.Z * 0.15)
			local pl = Players:GetPlayerFromCharacter(char)
			if pl then fxTo(pl, "selfHop", w.up) end
			fxAll("wingsSave", char, root.Position)
			watches[char] = nil
		end
	end
end

-- RoundSystem can leave living characters in the world during reset. No old round effect may follow them.
local function clearRoundEffects()
	roundGeneration += 1
	for char in pairs(giants) do
		if char.Parent then
			restoreGiantScale(char)
			char:SetAttribute("R20GiantUntil", nil)
			char:SetAttribute("R20HitMult", nil)
			char:SetAttribute("R20KbMult", nil)
		end
	end
	table.clear(giants)
	table.clear(bombs)
    table.clear(gloves)
    fxAll("gloveState",{})
	for _, p in ipairs(placed) do if p.part and p.part.Parent then p.part:Destroy() end end
	table.clear(placed)
	for _, f in ipairs(fans) do if f.vol and f.vol.Parent then f.vol:Destroy() end end
	table.clear(fans)
	table.clear(pulls)
	table.clear(watches)
	if worldFolder and worldFolder.Parent then worldFolder:ClearAllChildren() end
end
local roundEvent = SSS:FindFirstChild("RoundStateEvent") or SSS:WaitForChild("RoundStateEvent", 10)
if roundEvent then
	roundEvent.Event:Connect(function(state)
		if state == "Intermission" or state == "RoundStart" then clearRoundEffects() end
	end)
end

-- Full keyed snapshots reuse the existing bomb visual; no client-authoritative projectile motion.
local function syncBombVisuals(dt)
 bombStateElapsed += dt
 if bombStateElapsed < 0.05 then return end
 bombStateElapsed = 0
 if #bombs == 0 and not hadBombState then return end
 local states = {}
 for _, b in ipairs(bombs) do
  table.insert(states, { id = b.netId, pos = b.pos })
 end
 hadBombState = #states > 0
 fxAll("boomState", states)
end

local function syncGloveVisuals(dt)
 gloveStateElapsed+=dt
 if gloveStateElapsed<0.05 then return end
 gloveStateElapsed=0
 if #gloves==0 and not hadGloveState then return end
 local states={}
 for _,g in ipairs(gloves)do table.insert(states,{id=g.netId,pos=g.pos,origin=g.origin})end
 hadGloveState=#states>0
 fxAll("gloveState",states)
end

RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt or 0.016, 0.05)
    stepGloves(dt)
	stepBombs(dt)
	stepPlaced()
	stepPulls()
	stepFans(dt)
	stepWings()
    syncBombVisuals(dt)
    syncGloveVisuals(dt)
end)

-- Roster is referenced so a missing module fails at boot, not mid-round.
if #Roster.ITEMS ~= 20 then
	warn("[Roster20] expected 20 items, got " .. tostring(#Roster.ITEMS))
end

print("[Roster20] " .. tostring(#Roster.ITEMS) .. " items, handlers live")
````

## s0228-part-1

Path: `ServerScriptService/Roster20Tools.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `a8cfe8380c39454a817ee9f833f579872f8e35ef625f90ca66a8826c9a4ebf85`.

````lua
-- Roster20Tools. Builds the 20 live Tools.
-- Empty meshId and MeshId: chunky Parts and one Neon accent. No outline hull and no black Highlight.
-- The FBX is Z-up, 1 unit tall, centred on the ground, with -Y forward.
-- POLISH v1162: the AI MeshPart (a GLB Model) imports upright and facing -Z, centred on its bounding box, so it is welded to the
-- Handle with no rotation and no hold offset. ItemModels.GRIP carries an explicit Tool.Grip for R15 and R6 (solved against the
-- hold pose), worn placements for Rocket Dash (back) and Stomp Boots (both feet), and the mesh is white SmoothPlastic with no
-- SurfaceAppearance so the texture is not darkened.
-- No idle ring and no halo on the held tool. Legendary items may carry a faint sparkle.
local Models = require(game:GetService("ReplicatedStorage"):WaitForChild("ItemSystem"):WaitForChild("ItemModels"))

local RS = game:GetService("ReplicatedStorage")
local EN = require(RS:WaitForChild("ItemSystem"):WaitForChild("EnabledItems"))

local M = {}
M._cache = {}

local SPARK = "rbxasset://textures/particles/sparkles_main.dds"

local function rad(d)
	return math.rad(d or 0)
end

local function cf(pos, rot)
	pos = pos or {}
	rot = rot or {}
	return CFrame.new(pos[1] or 0, pos[2] or 0, pos[3] or 0)
		* CFrame.Angles(rad(rot[1]), 0, 0)
		* CFrame.Angles(0, rad(rot[2]), 0)
		* CFrame.Angles(0, 0, rad(rot[3]))
end

local function nativeSize(shape, size)
	if shape == "Cylinder" then
		return Vector3.new(size[2], size[1], size[3]), CFrame.Angles(0, 0, math.rad(90))
	end
	return Vector3.new(size[1], size[2], size[3]), CFrame.new()
end

local function weld(handle, part)
	local w = Instance.new("WeldConstraint")
	w.Part0 = handle
	w.Part1 = part
	w.Parent = handle
end

local function prepare(part)
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
end

local function meshIdOf(spec)
	if type(spec.MeshId) == "string" and spec.MeshId ~= "" then
		return spec.MeshId
	end
	return spec.meshId or ""
end

local function textureIdOf(spec)
	if type(spec.TextureId) == "string" and spec.TextureId ~= "" then
		return spec.TextureId
	end
	return spec.textureId or ""
end

-- Z-up and -Y forward become Y-up and -Z forward.
local MESH_FIX = CFrame.Angles(math.rad(-90), math.rad(180), 0)

function M.preload(assets)
	local InsertService = game:GetService("InsertService")
	local SS = game:GetService("ServerStorage")
	local cacheFolder = SS:FindFirstChild("Roster20MeshCache")
	if not cacheFolder then
		cacheFolder = Instance.new("Folder")
		cacheFolder.Name = "Roster20MeshCache"
		cacheFolder.Parent = SS
	end
	if not (assets and assets.BY_TOOL) then
		return
	end
	for _, spec in pairs(assets.BY_TOOL) do
		local id = spec.ModelAssetId or 0
		if Models.shouldLoad(id) and M._cache[id] == nil then
			local found = nil
			local tries = 0
			-- the 15 enabled AI items must not fall back to procedural parts: retry a failed LoadAsset a few times
			local maxTries = EN.isEnabled(spec.slug) and 4 or 1
			while not found and tries < maxTries do
				tries += 1
				local ok, loaded = pcall(function()
					return InsertService:LoadAsset(id)
				end)
				if ok and typeof(loaded) == "Instance" then
					if loaded:IsA("MeshPart") then
						found = loaded
					else
						found = loaded:FindFirstChildWhichIsA("MeshPart", true)
					end
					if found then
						local template = found:Clone()
						template.Name = "CachedMesh"
						template.Parent = cacheFolder
						M._cache[id] = template
					end
					loaded:Destroy()
				end
				if not found and tries < maxTries then
					task.wait(1.5 * tries)
				end
			end
			if not found then
				M._cache[id] = false
				warn("[Roster20] model " .. tostring(id) .. " (" .. tostring(spec.slug) .. ") did not load; using the procedural tool")
			end
		end
	end
end

function M.cachedMesh(id)
	local cached = M._cache[id]
	if typeof(cached) == "Instance" then
		return cached
	end
	return nil
end

local function reweld(host, part)
	local root = part:FindFirstAncestorOfClass("Tool") or part.Parent
	if root then
		for _, d in ipairs(root:GetDescendants()) do
			if (d:IsA("WeldConstraint") or d:IsA("Weld")) and (d.Part0 == part or d.Part1 == part) then
				d:Destroy()
			end
		end
	end
	local w = Instance.new("WeldConstraint")
	w.Name = "R20Wear"
	w.Part0 = host
	w.Part1 = part
	w.Parent = part
end

-- Detach the part from every weld in its tool first, move it, then weld it to the host. Setting the CFrame of a part that is still
-- welded into the character's assembly would move the whole character.
local function attachAt(host, part, cf)
	local root = part:FindFirstAncestorOfClass("Tool") or part.Parent
	if root then
		for _, d in ipairs(root:GetDescendants()) do
			if (d:IsA("WeldConstraint") or d:IsA("Weld")) and (d.Part0 == part or d.Part1 == part) then
				d:Destroy()
			end
		end
	end
	part.CFrame = cf
	local w = Instance.new("WeldConstraint")
	w.Name = "R20Wear"
	w.Part0 = host
	w.Part1 = part
	w.Parent = part
end

local function visualParts(tool)
	local list = {}
	for _, child in ipairs(tool:GetChildren()) do
		if child:IsA("BasePart") and child.Name ~= "Handle" then
			list[#list + 1] = child
		end
	end
	return list
end

-- Boots weld one copy to each foot and leave the handle invisible.
-- Wings weld to the upper back. The hand grip is not used while they are worn.
local function bindWearLegacy(tool, handle, grip)
	if not grip or grip.attach == "hand" or grip.attach == nil then
		return
	end
	local parts = visualParts(tool)
	local rel = {}
	for _, p in ipairs(parts) do
		rel[p] = handle.CFrame:ToObjectSpace(p.CFrame)
	end
	local function place(host, cluster, mirror)
		if not (host and host:IsA("BasePart")) then
			return
		end
		local basis
		if grip.attach == "feet" then
			local foot = math.max(host.Size.X, host.Size.Y, host.Size.Z, 0.4)
			local want = foot * 1.6
			local longest = 0.05
			for _, p in ipairs(cluster) do
				if p:IsA("BasePart") then
					longest = math.max(longest, p.Size.X, p.Size.Y, p.Size.Z)
				end
			end
			local s = want / longest
			for _, p in ipairs(cluster) do
				if p:IsA("BasePart") then
					p.Size = Vector3.new(math.max(p.Size.X * s, 0.05), math.max(p.Size.Y * s, 0.05), math.max(p.Size.Z * s, 0.05))
				end
			end
			basis = host.CFrame * CFrame.new(0, -host.Size.Y * 0.55, -0.04) * CFrame.Angles(0, math.rad(mirror and 180 or 0), 0)
		else
			basis = host.CFrame * CFrame.new(0, 0.25, host.Size.Z * 0.55 + 0.25) * CFrame.Angles(0, math.rad(180), 0)
		end
		for _, p in ipairs(cluster) do
			local localCf = rel[p] or CFrame.new()
			p.CFrame = basis * localCf
			reweld(host, p)
		end
	end
	tool.Equipped:Connect(function()
		local char = tool.Parent
		if not (char and char:IsA("Model")) then
			return
		end
		handle.Transparency = 1
		if grip.attach == "feet" then
			local left = char:FindFirstChild("LeftFoot") or char:FindFirstChild("Left Leg")
			local right = char:FindFirstChild("RightFoot") or char:FindFirstChild("Right Leg")
			place(left, parts, false)
			if right and right:IsA("BasePart") and not tool:FindFirstChild("MeshR") then
				local folder = Instance.new("Folder")
				folder.Name = "MeshR"
				folder.Parent = tool
				local twins = {}
				for _, p in ipairs(parts) do
					local twin = p:Clone()
					twin.Parent = folder
					twins[#twins + 1] = twin
					rel[twin] = rel[p] or CFrame.new()
				end
				place(right, twins, true)
			end
		elseif grip.attach == "back" then
			local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
			place(torso, parts, false)
		end
	end)
	tool.Unequipped:Connect(function()
		local twin = tool:FindFirstChild("MeshR")
		if twin then
			twin:Destroy()
		end
		for _, p in ipairs(parts) do
			if p.Parent then
				p.CFrame = handle.CFrame * (rel[p] or CFrame.new())
				reweld(handle, p)
			end
		end
	end)
end

-- cfFrom turns the 12 numbers stored in ItemModels (x, y, z, r11 .. r33) into a CFrame.
local function cfFrom(t)
	return CFrame.new(t[1], t[2], t[3], t[4], t[5], t[6], t[7], t[8], t[9], t[10], t[11], t[12])
end

local function rigIsR6(char)
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.RigType == Enum.HumanoidRigType.R6
end

-- NOTE: Lua connections on a Tool in ServerStorage.Items are NOT copied by :Clone(), and every give is a clone. So nothing here
-- listens on the template. ItemHoldServer watches characters and calls M.onEquipped / M.onUnequipped on the real, cloned Tool.
local function aiSpec(tool)
	if tool:GetAttribute("R20Visual") ~= "ai" then
		return nil
	end
	return Models.GRIP[tostring(tool:GetAttribute("R20Slug") or "")]
end

local function placeWorn(tool, char, g)
	local handle = tool:FindFirstChild("Handle")
	local mesh = tool:FindFirstChild("Mesh")
	if not (handle and mesh) then
		return
	end
	handle.Transparency = 1
	local wornCf = cfFrom((rigIsR6(char) and g.worn6) or g.worn15)
	if g.attach == "back" then
		local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
		if torso and torso:IsA("BasePart") then
			attachAt(torso, mesh, torso.CFrame * wornCf)
		end
	elseif g.attach == "feet" then
		local left = char:FindFirstChild("LeftFoot") or char:FindFirstChild("Left Leg")
		local right = char:FindFirstChild("RightFoot") or char:FindFirstChild("Right Leg")
		if left and left:IsA("BasePart") then
			attachAt(left, mesh, left.CFrame * wornCf)
		end
		local old = tool:FindFirstChild("MeshR")
		if old then
			old:Destroy()
		end
		if right and right:IsA("BasePart") then
			local folder = Instance.new("Folder")
			folder.Name = "MeshR"
			folder.Parent = tool
			local twin = mesh:Clone()
			twin.Name = "MeshTwin"
			twin.Parent = folder
			attachAt(right, twin, right.CFrame * wornCf)
		end
	end
end

local function applyHeldGrip(tool, char, g)
	local want = cfFrom(rigIsR6(char) and g.grip6 or g.grip15)
	tool.Grip = want
	-- the engine builds the RightGrip weld from Tool.Grip; make sure an already-built weld carries the per-rig value too
	task.spawn(function()
		local hand = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
		for _ = 1, 10 do
			if tool.Parent ~= char then return end
			local w = hand and hand:FindFirstChild("RightGrip")
			if w and w:IsA("JointInstance") then
				w.C1 = want
				return
			end
			if tool.Parent ~= char then
				return
			end
			task.wait(0.05)
		end
	end)
end

-- Called (server) when a roster Tool becomes a child of a character, i.e. is equipped.
function M.onEquipped(tool)
	local char = tool.Parent
	if not (char and char:IsA("Model")) then
		return
	end
	local g = aiSpec(tool)
	if not g then
		return
	end
	if g.attach == "hand" then
		if g.grip15 and g.grip6 then
			applyHeldGrip(tool, char, g)
		end
	else
		placeWorn(tool, char, g)
	end
end

-- Called when the Tool leaves a character: worn parts go back onto the (hidden) Handle.
function M.onUnequipped(tool)
	local twin = tool:FindFirstChild("MeshR")
	if twin then
		twin:Destroy()
	end
	local handle = tool:FindFirstChild("Handle")
	local mesh = tool:FindFirstChild("Mesh")
	if handle and mesh and mesh:IsA("BasePart") and aiSpec(tool) and tool:GetAttribute("R20Attach") ~= "hand" then
		attachAt(handle, mesh, handle.CFrame)
	end
end

local function bindWear(tool, handle, grip)
	if not grip or grip.attach == "hand" or grip.attach == nil then
		return
	end
	if tool:GetAttribute("R20Visual") == "ai" and grip.worn15 then
		return -- ItemHoldServer places it on equip (see M.onEquipped)
	end
	bindWearLegacy(tool, handle, grip)
end

-- Tool.Grip. The AI items get a per-rig value in M.onEquipped; this sets the R15 value as the default.
local function applyGrip(tool, spec)
	local g = spec.modelGrip or {}
	if g.grip15 and g.grip6 and tool:GetAttribute("R20Visual") == "ai" then
		tool.Grip = cfFrom(g.grip15)
	else
		local pos = g.pos or (spec.grip and spec.grip.pos) or { 0, 0, 0 }
		local rot = g.rot or (spec.grip and spec.grip.rot) or { 0, 0, 0 }
		tool.Grip = cf(pos, rot)
	end
	tool:SetAttribute("R20Attach", g.attach or "hand")
	tool:SetAttribute("R20Pose", g.pose or "melee")
	tool:SetAttribute("R20Slug", spec.slug or "")
end

local function addNozzleFlames(mesh, g, scale)
	if not (g.nozzles and g.worn15) then
		return
	end
	local rot = cfFrom(g.worn15)
	rot = (rot - rot.Position):Inverse()
	for side, pos in pairs(g.nozzles) do
		local att = Instance.new("Attachment")
		att.Name = "R20Nozzle" .. side
		att.CFrame = CFrame.new(pos[1], pos[2], pos[3]) * rot
		att.Parent = mesh
		local pe = Instance.new("ParticleEmitter")
		pe.Name = "R20Flame"
		pe.Enabled = false
		pe.Rate = 90
		pe.Lifetime = NumberRange.new(0.22, 0.4)
		pe.Speed = NumberRange.new(9, 14)
		pe.SpreadAngle = Vector2.new(7, 7)
		pe.EmissionDirection = Enum.NormalId.Bottom
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55 * scale), NumberSequenceKeypoint.new(1, 0.05) })
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(1, 1) })
		pe.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 236, 150)),
			ColorSequenceKeypoint.new(0.45, Color3.fromRGB(255, 140, 40)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 40, 20)),
		})
		pe.LightEmission = 1
		pe.Texture = "rbxasset://textures/particles/fire_main.dds"
		pe.Parent = att
	end
end

local function applyLoadedMesh(tool, handle, spec)
	local template = M.cachedMesh(spec.ModelAssetId)
	if not template then
		return false
	end
	local mesh = template:Clone()
	mesh.Name = "Mesh"
	for _, child in ipairs(mesh:GetChildren()) do
		if child:IsA("SurfaceAppearance") then
			child:Destroy()
		end
	end
	local g = spec.modelGrip or {}
	local native = mesh.Size
	local sx, sy, sz, scale = Models.fitSize(native, spec.targetLength or 2)
	if g.size then
		sx, sy, sz = g.size[1], g.size[2], g.size[3]
		scale = sx / math.max(native.X, 0.001)
	end
	mesh.Size = Vector3.new(sx, sy, sz)
	-- the mesh centre sits on the Handle origin, native orientation (upright, facing -Z); Tool.Grip does all the placing
	mesh.CFrame = handle.CFrame
	-- white SmoothPlastic, no reflectance: the baked texture is the only colour (the GLB default grey plastic darkened it)
	mesh.Color = Color3.new(1, 1, 1)
	mesh.Material = Enum.Material.SmoothPlastic
	mesh.Reflectance = 0
	mesh.CastShadow = true
	prepare(mesh)
	mesh.Parent = tool
	weld(handle, mesh)
	addNozzleFlames(mesh, g, scale)
	tool:SetAttribute("R20Visual", "ai")
	return true
end

function M.buildTool(item, spec)
	local tool = Instance.new("Tool")
	tool.Name = item.tool
	tool.RequiresHandle = true
	tool.CanBeDropped = false
	local shout = item.shout or item.verb or item.tool
	tool.ToolTip = item.tool .. " — " .. shout
	tool:SetAttribute("Roster20", true)
	tool:SetAttribute("Rarity", item.tier)
	tool:SetAttribute("ItemId", item.id)
	tool:SetAttribute("R20Id", item.id)
	tool:SetAttribute("R20Shout", shout)
	tool:SetAttribute("R20Cooldown", item.cooldown or 0.8)
	tool:SetAttribute("R20Category", item.category)
	tool:SetAttribute("R20Mesh", tostring(spec.ModelAssetId or 0) .. ":" .. meshIdOf(spec))
	local accent = spec.accent or { 255, 220, 120 }
	tool:SetAttribute("R20Accent", Color3.fromRGB(accent[1], accent[2], accent[3]))

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.2, 0.2, 0.2)
	handle.Transparency = 1
	handle.CastShadow = false
	prepare(handle)
	handle.Parent = tool

	tool:SetAttribute("R20Visual", "procedural")
	local meshId = meshIdOf(spec)
	local plan = Models.visualPlan(spec.ModelAssetId or 0, M.cachedMesh(spec.ModelAssetId) ~= nil, meshId)
	if plan == "model" and applyLoadedMesh(tool, handle, spec) then
		applyGrip(tool, spec)
		bindWear(tool, handle, spec.modelGrip)
		return tool
	end
	if plan == "mesh" and meshId ~= "" then
		local mesh = Instance.new("MeshPart")
		mesh.Name = "Mesh"
		mesh.MeshId = meshId
		local textureId = textureIdOf(spec)
		if textureId ~= "" then
			mesh.TextureID = textureId
		end
		local s = spec.meshSize or { 2, 2, 2 }
		mesh.Size = Vector3.new(s[1], s[2], s[3])
		mesh.CastShadow = true
		prepare(mesh)
		mesh.CFrame = MESH_FIX
		mesh.Parent = tool
		weld(handle, mesh)
	else
		local motesHost = nil
		for _, ps in ipairs(spec.parts or {}) do
			local part
			if ps.shape == "Wedge" then
				part = Instance.new("WedgePart")
			else
				part = Instance.new("Part")
				part.Shape = Enum.PartType[ps.shape or "Block"]
			end
			part.Name = ps.name or "Part"
			local nsize, nfix = nativeSize(ps.shape or "Block", ps.size)
			part.Size = nsize
			part.Color = Color3.fromRGB(ps.color[1], ps.color[2], ps.color[3])
			part.Material = Enum.Material[ps.material or "SmoothPlastic"]
			part.CastShadow = ps.material ~= "Neon"
			prepare(part)
			part.CFrame = cf(ps.pos, ps.rot) * nfix
			part.Parent = tool
			weld(handle, part)
			if ps.material == "Neon" and not motesHost then
				motesHost = part
			end
		end
		if motesHost and item.tier == "Legendary" then
			local pe = Instance.new("ParticleEmitter")
			pe.Name = "PickupGlow"
			pe.Rate = 2
			pe.Lifetime = NumberRange.new(0.4, 0.7)
			pe.Speed = NumberRange.new(0.2, 0.6)
			pe.Size = NumberSequence.new(0.08)
			pe.Transparency = NumberSequence.new(0.35)
			pe.LightEmission = 0.25
			pe.Color = ColorSequence.new(motesHost.Color)
			pe.Texture = SPARK
			pe.Parent = motesHost
		end
	end

	applyGrip(tool, spec)
	bindWear(tool, handle, spec.modelGrip)
	return tool
end

-- Rebuild a roster tool when it is missing, still the old model, or the mesh id changed.
function M.ensure(roster, assets, parent)
	local built, errs = {}, {}
	if not (roster and roster.ITEMS and assets and parent) then
		return built, { "missing roster, assets, or folder" }
	end
	for _, item in ipairs(roster.ITEMS) do
		local spec = assets.get(item.tool)
		if not spec then
			errs[#errs + 1] = item.tool .. " has no asset"
		else
			local existing = parent:FindFirstChild(item.tool)
			local mesh = tostring(spec.ModelAssetId or 0) .. ":" .. meshIdOf(spec)
			local current = existing and existing:GetAttribute("Roster20") == true and existing:GetAttribute("R20Mesh") == mesh
			if not current then
				local ok, tool = pcall(M.buildTool, item, spec)
				if not ok or not tool then
					errs[#errs + 1] = item.tool .. " build failed: " .. tostring(tool)
				elseif parent:FindFirstChild(item.tool) ~= existing then
					tool:Destroy()
					errs[#errs + 1] = item.tool .. " changed during build"
				else
					local staged, err = pcall(function() tool.Parent = parent end)
					if not staged then
						tool:Destroy()
						errs[#errs + 1] = item.tool .. " staging failed: " .. tostring(err)
					else
						if existing then existing:Destroy() end
						built[#built + 1] = tool
					end
				end
			end
		end
	end
	return built, errs
end

-- Preparation only. Not wired into startup or any timer.
-- Caller must provide a source-grounded safe-phase predicate. One asset per call.
local recoveryAttempts, recoveryNext = {}, {}
function M.recoverOne(item, spec, parent, canReplace)
    local SS = game:GetService("ServerStorage")
    if type(canReplace) ~= "function" or not canReplace() then return false, "unsafe-phase" end
    if parent ~= SS:FindFirstChild("Items") then return false, "not-template-pool" end
    if not item or not spec or not EN.isEnabled(spec.slug) then return false, "disabled" end
    local id = spec.ModelAssetId
    if not Models.shouldLoad(id) then return false, "no-model" end
    local signature = tostring(id) .. ":" .. meshIdOf(spec)
    local existing = parent:FindFirstChild(item.tool)
    local function replaceable()
        return canReplace() and EN.isEnabled(spec.slug)
            and spec.ModelAssetId == id and tostring(id) .. ":" .. meshIdOf(spec) == signature
            and parent == SS:FindFirstChild("Items")
            and existing ~= nil and existing.Parent == parent
            and parent:FindFirstChild(item.tool) == existing
            and existing:GetAttribute("Roster20") == true
            and existing:GetAttribute("R20Mesh") == signature
            and existing:GetAttribute("R20Visual") == "procedural"
    end
    if not replaceable() then return false, "not-matching-fallback" end
    if not M.cachedMesh(id) and M._cache[id] ~= false then return false, "not-failed" end
    if (recoveryAttempts[id] or 0) >= 3 then return false, "attempt-cap" end
    if os.clock() < (recoveryNext[id] or 0) then return false, "backoff" end
    -- A failed build is work too. Cached art must not bypass the retry budget.
    recoveryAttempts[id] = (recoveryAttempts[id] or 0) + 1
    recoveryNext[id] = os.clock() + 60
    if not M.cachedMesh(id) then
        local ok, loaded = pcall(function() return game:GetService("InsertService"):LoadAsset(id) end)
        if not ok or typeof(loaded) ~= "Instance" then return false, "load-failed" end
        local found = loaded:IsA("MeshPart") and loaded or loaded:FindFirstChildWhichIsA("MeshPart", true)
        local template
        if found then
            local cloned, result = pcall(function() return found:Clone() end)
            if cloned then template = result end
        end
        loaded:Destroy()
        if not template then return false, "no-mesh" end
        local cacheFolder = SS:FindFirstChild("Roster20MeshCache")
        if not cacheFolder then
            cacheFolder = Instance.new("Folder")
            cacheFolder.Name = "Roster20MeshCache"
            cacheFolder.Parent = SS
        end
        template.Name = "CachedMesh"
        template.Parent = cacheFolder
        M._cache[id] = template
    end
    -- LoadAsset yields. A new round or a replacement template invalidates this swap.
    if not replaceable() then return false, "changed-during-load" end
    local ok, staged = pcall(M.buildTool, item, spec)
    if not ok or typeof(staged) ~= "Instance" then return false, "build-failed" end
    if staged:GetAttribute("R20Visual") ~= "ai"
        or staged:GetAttribute("R20Mesh") ~= signature
        or staged:GetAttribute("ItemId") ~= item.id or not replaceable() then
        staged:Destroy()
        return false, "staging-refused"
    end
    -- No yield between final validation and replacing this unheld template.
    existing:Destroy()
    staged.Parent = parent
    return true, "recovered-template-only"
end

return M
````

## s0229-part-1

Path: `ServerScriptService/RoundSystem.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `bdd2b4d57ed06c101bc5cc7b0543300ae7853b7d7433b144da6ee670e72b6a96`.

````lua
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local SS = game:GetService("ServerStorage")

local roundEvent = RS:FindFirstChild("RoundUIEvent")
local skipVoteEvent = RS:FindFirstChild("SkipVote")
-- v68: the CameraReset remote is no longer fired (no client ever listened; it only queued up warnings)

local settingsUpdate = RS:FindFirstChild("SettingsUpdate")
if not settingsUpdate then
	settingsUpdate = Instance.new("RemoteEvent")
	settingsUpdate.Name = "SettingsUpdate"
	settingsUpdate.Parent = RS
end

-- Round state broadcast (consumed by SpectatorHandler + CenterLootSpawner)
local RoundStateEvent = SSS:FindFirstChild("RoundStateEvent")
if not RoundStateEvent then
	RoundStateEvent = Instance.new("BindableEvent")
	RoundStateEvent.Name = "RoundStateEvent"
	RoundStateEvent.Parent = SSS
end

-- v47: required BEFORE the handler below (it used to be declared further down, so AntiCheat was always nil here: no AFK spam check)
local AntiCheat = nil
pcall(function() AntiCheat = require(SSS:WaitForChild("AntiCheat", 5)) end)

settingsUpdate.OnServerEvent:Connect(function(player, settingName, value)
	if AntiCheat and not AntiCheat:isSane(player) then return end
	if AntiCheat and not AntiCheat:rateLimit(player, "SettingsUpdate", 10, 5) then return end
	if settingName == "AFKMode" and typeof(value) == "boolean" then
		player:SetAttribute("AFKMode", value)
	end
end)

local TEST_MODE = true
local PILLARS_FOLDER_NAME = "Arena"
local INTERMISSION_TIME = 8 -- Nov 23 (shorten the wait between rounds): was 15. Skippable by majority vote (batch 37, research 3.9); 8 s is enough to roll/buy between rounds.
local MIN_PLAYERS = TEST_MODE and 1 or 2
local PLATFORM_OFFSET = Vector3.new(0, 5, 0)
local ITEM_INTERVAL = 10 -- v191 (the owner Oct 12): a new item every 10 s, players and bots (was 5)

local KitManager = nil
pcall(function() KitManager = require(SSS:WaitForChild("KitManager", 5)) end)

local BotManager = nil
pcall(function() BotManager = require(SSS:WaitForChild("BotManager", 5)) end)

local ServerUtil = nil
pcall(function() ServerUtil = require(SSS:WaitForChild("ServerUtil", 5)) end)

local WaterImmune = nil
pcall(function() WaterImmune = require(SSS:WaitForChild("WaterImmune", 5)) end)

local KnockTag = nil
pcall(function() KnockTag = require(SSS:WaitForChild("KnockTag", 5)) end)
local SuddenDeathPacing = nil -- v404 draw fix (the owner 11:06 AM): water +35% from 50%, Pillar Collapse from 70%, last one standing
pcall(function() SuddenDeathPacing = require(SSS:WaitForChild("SuddenDeathPacing", 5)) end)
-- v60: a fighter holds at most 20 items (ServerScriptService.ItemCap)
local ItemCap = nil
pcall(function() ItemCap = require(SSS:WaitForChild("ItemCap", 5)) end)

-- v45: Phoenix revive (PassiveKits) gets first call on a water kill
local function tryPhoenix(plr)
	local pk = SSS:FindFirstChild("PassiveKits")
	local bf = pk and pk:FindFirstChild("PhoenixRevive")
	if not bf then return false end
	local ok, r = pcall(function() return bf:Invoke(plr) end)
	return ok and r == true
end

local PlayerEliminated = nil
pcall(function() PlayerEliminated = SSS:WaitForChild("PlayerEliminated", 5) end)

local ItemsFolder = SS:FindFirstChild("Items")
local itemPool = {}
if ItemsFolder then
	for _, item in ipairs(ItemsFolder:GetChildren()) do
		if item:IsA("Tool") then itemPool[item.Name] = item end
	end
end

local function giveRandomItemToModel(model)
	if not model then return end -- v47: a participant with no body at that moment used to kill the item loop for the round
	local itemNames = {}
	-- ItemGate (v1162): only the AI-model items (EnabledItems) may be given. Read the live pool, the cache above can be stale.
	do
		local okG, G = pcall(function() return require(SSS:WaitForChild("ItemGate", 5)) end)
		if okG and type(G) == "table" and G.livePool then
			local live = G.livePool()
			if next(live) ~= nil then itemPool = live end
		end
	end
	for name in pairs(itemPool) do table.insert(itemNames, name) end
	if #itemNames == 0 then return end
	local picked = itemNames[math.random(1, #itemNames)]
	local itemTemplate = itemPool[picked]
	if not itemTemplate then return end
	local clone = itemTemplate:Clone()
	if model:GetAttribute("IsBot") then
		-- v61: a bot's item goes in its BotBackpack, like a player's Backpack; its brain equips one at a time
		local ok, BB = pcall(function() return require(SSS:WaitForChild("BotBackpack", 5)) end)
		local bp = ok and BB and BB.get(model, true)
		if bp then clone.Parent = bp else clone:Destroy() end
		return
	end
	clone.Parent = model
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		pcall(function() hum:EquipTool(clone) end)
	end
end

local function giveRandomItem(player)
	if ItemCap and ItemCap.isFull(player) then ItemCap.toast(player) return end -- v60: backpack full (20)
	giveRandomItemToModel(player.Character)
	if roundEvent then roundEvent:FireClient(player, "ItemReceived", "You got an item!") end
end

local function clearPlayerItems(player)
	for _, container in ipairs({player:FindFirstChild("Backpack"), player.Character}) do
		if container then for _, item in ipairs(container:GetChildren()) do if item:IsA("Tool") then item:Destroy() end end end
	end
end

local function getActiveRealPlayers()
	local active = {}
	for _, player in ipairs(Players:GetPlayers()) do
		if not player:GetAttribute("AFKMode") then
			table.insert(active, player)
		end
	end
	return active
end

-- v47: skip votes that still count = voters who are in the server and not AFK; returns votes, activeCount
local function countSkipVotes(skipVotes)
	local active = getActiveRealPlayers()
	local votes = 0
	for _, p in ipairs(active) do if skipVotes[p.UserId] then votes += 1 end end
	return votes, #active
end

local function getDummyModels()
	local dummies = {}
	for _, model in ipairs(Workspace:GetChildren()) do
		if model:IsA("Model") and model.Name:match("^Dummy_") then
			local hum = model:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then
				table.insert(dummies, model)
			end
		end
	end
	table.sort(dummies, function(a, b) return a.Name < b.Name end)
	return dummies
end

local dummyTemplates = SS:FindFirstChild("DummyTemplates")

local function prepareDummy(model)
	local hum = model and model:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.BreakJointsOnDeath = false
		hum.WalkSpeed = 0
		hum.JumpPower = 0
		model:SetAttribute("RoundActiveDummy", true)
	end
end

local function restoreDummy(model, data)
	if not model then return nil end
	local template = dummyTemplates and dummyTemplates:FindFirstChild(model.Name)
	if template then
		local name = model.Name
		model:Destroy()
		local fresh = template:Clone()
		fresh.Name = name
		fresh:SetAttribute("RoundActiveDummy", false)
		local hum = fresh:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.BreakJointsOnDeath = false
			hum.Health = hum.MaxHealth
			hum.WalkSpeed = data.walkSpeed
			hum.JumpPower = data.jumpPower
		end
		fresh.Parent = Workspace
		fresh:PivotTo(data.cframe)
		return fresh
	end

	model:SetAttribute("RoundActiveDummy", false)
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.BreakJointsOnDeath = false
		hum.WalkSpeed = data.walkSpeed
		hum.JumpPower = data.jumpPower
	end
	model:PivotTo(data.cframe)
	return model
end

local function getPillarPlatforms()
	local platforms = {}
	local folder = Workspace:FindFirstChild(PILLARS_FOLDER_NAME)
	if not folder then return platforms end
	for _, model in ipairs(folder:GetChildren()) do
		if model:IsA("Model") and model.Name:match("^Outer%d+$") then
			table.insert(platforms, model)
		end
	end
	return platforms
end

local function getPlatformTop(platform)
	local boxCFrame, boxSize = platform:GetBoundingBox()
	local topY = boxCFrame.Position.Y + (boxSize.Y / 2)
	return CFrame.new(boxCFrame.Position.X, topY + PLATFORM_OFFSET.Y, boxCFrame.Position.Z)
end

local function teleportPlayerToPlatform(player, platform)
	local char = player.Character
	if not char then return false end
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	root.CFrame = getPlatformTop(platform)
	return true
end

local function teleportModelToPlatform(model, platform)
	local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
	if not root then return false end
	root.CFrame = getPlatformTop(platform)
	return true
end

local function teleportToLobby(player)
	local char = player.Character
	if not char then return end
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local lobby = Workspace:FindFirstChild("LobbyHub")
	if lobby then
		local spawn = lobby:FindFirstChild("LobbySpawn")
		if spawn then root.CFrame = CFrame.new(spawn.CFrame.Position + Vector3.new(0, 3, 0)); return end
		local main = lobby:FindFirstChild("MainPlatform")
		if main then root.CFrame = CFrame.new(main.Position + Vector3.new(0, main.Size.Y/2 + 3, 0)) end
	end
end

print("[RoundSystem] Starting round loop")

local roundActive = false
local firstIteration = true
local baseGravity = Workspace.Gravity

-- v68 (crash-proof): one runtime error used to kill this loop and freeze the server (no more rounds).
-- guard() runs one step and only logs if it fails; a failed round is cleaned up and the next one starts.
local warned = {}
local function guard(what, f, ...)
	local ok, err = pcall(f, ...)
	if not ok then
		local key = what .. tostring(err)
		if not warned[key] or os.clock() - warned[key] > 30 then
			warned[key] = os.clock()
			warn("[RoundSystem] v68: " .. what .. " failed: " .. tostring(err))
		end
	end
	return ok, err
end
local roundSerial = 0 -- every round's helper threads stop as soon as this changes
-- v193 (the owner 11:19 AM Oct 12: "a timer ... that shows every player their next item in the seconds"):
-- SOPNextItemAt = server time (workspace:GetServerTimeNow()) of this player's next item give; nil = not getting items.
-- BackpackUI's "NEXT ITEM IN" pill counts down to it. Set every give cycle for each player still in the round; cleared
-- when they go out, when the round ends, on reset to lobby and on a crashed round. Bots get no attribute (no UI).
local NEXT_ITEM_ATTR = "SOPNextItemAt"
local function setNextItemAt(list, at)
	for _, p in ipairs(list) do
		if p.kind == "player" and p.player and p.player.Parent then
			guard("nextItemAt", function() p.player:SetAttribute(NEXT_ITEM_ATTR, at) end)
		end
	end
end
local function clearNextItemAt()
	for _, player in ipairs(Players:GetPlayers()) do
		guard("clearNextItemAt", function() player:SetAttribute(NEXT_ITEM_ATTR, nil) end)
	end
end

local function resetToLobby()
	if BotManager then guard("clearBots", function() BotManager:clearBots() end) end
	if RoundStateEvent then guard("Intermission event", function() RoundStateEvent:Fire("Intermission") end) end
	if roundEvent then guard("ResetToLobby", function() roundEvent:FireAllClients("ResetToLobby", "") end) end
	Workspace.Gravity = baseGravity
	for _, player in ipairs(Players:GetPlayers()) do
		guard("unfreeze", function()
			player:SetAttribute("InRound", false)
			player:SetAttribute("RoundFrozen", nil) -- v58
			player:SetAttribute(NEXT_ITEM_ATTR, nil) -- v193
		end)
		if not player:GetAttribute("AFKMode") then
			guard("teleportToLobby", teleportToLobby, player)
		end
		-- clear weapons/tools so nobody keeps items after the round ends
		guard("clearPlayerItems", clearPlayerItems, player)
		if KitManager then guard("resetStats", function() KitManager:resetStats(player) end) end
	end
	-- v59: items dropped with Backspace used to stay in the world (on pillars / in the lobby) forever
	guard("clearTools", function()
		for _, c in ipairs(Workspace:GetChildren()) do
			if c:IsA("Tool") then c:Destroy() end
		end
	end)
end

-- v68: put everything a crashed round touched back the way a normal round end leaves it
local function recoverRound(ctx)
	roundActive = false
	roundSerial += 1
	clearNextItemAt() -- v193
	for _, key in ipairs({ "voteConnection", "leavingConnection" }) do
		local c = ctx[key]
		if c then guard("disconnect", function() c:Disconnect() end) end
	end
	for _, key in ipairs({ "earlyConns", "deathConnections", "charConnections" }) do
		local t = ctx[key]
		if t then for _, c in pairs(t) do guard("disconnect", function() c:Disconnect() end) end end
	end
	if ctx.frozen then
		for p, data in pairs(ctx.frozen) do
			guard("unfreeze speed", function()
				local h = data.humanoid
				if p.kind == "player" and h and h.Parent then
					if h.WalkSpeed == 0 then h.WalkSpeed = (data.origSpeed and data.origSpeed > 0) and data.origSpeed or 16 end
					if h.JumpPower == 0 then h.JumpPower = (data.origJump and data.origJump > 0) and data.origJump or 50 end
					if h.JumpHeight == 0 and data.origJumpHeight ~= nil then h.JumpHeight = data.origJumpHeight end
				end
			end)
		end
	end
	if ctx.clearWater then guard("clearWater", ctx.clearWater) end
	if ctx.savedWave then
		guard("waves", function()
			workspace.Terrain.WaterWaveSize = ctx.savedWave[1]
			workspace.Terrain.WaterWaveSpeed = ctx.savedWave[2]
		end)
	end
	if roundEvent then guard("crash notice", function() roundEvent:FireAllClients("Winner", "Round ended early") end) end
	resetToLobby()
end

local function roundIteration(ctx)
	if firstIteration and TEST_MODE then
		if roundEvent then roundEvent:FireAllClients("Intermission", "Toggle AFK to spectate, or wait to fight.") end
		task.wait(3)
		firstIteration = false
	end

	local activeRealPlayers = getActiveRealPlayers()
	local startCondition = TEST_MODE and (#activeRealPlayers >= 1) or (#activeRealPlayers >= MIN_PLAYERS)

	while not startCondition do
		if roundEvent then
			if TEST_MODE then
				roundEvent:FireAllClients("Intermission", "Waiting for players...")
			else
				roundEvent:FireAllClients("Intermission", "Waiting for " .. MIN_PLAYERS .. "+ active players...")
			end
		end
		task.wait(2)
		activeRealPlayers = getActiveRealPlayers()
		startCondition = TEST_MODE and (#activeRealPlayers >= 1) or (#activeRealPlayers >= MIN_PLAYERS)
	end

	if roundEvent then roundEvent:FireAllClients("Intermission", "Get ready to fight!") end

	-- Batch 40 (draft augments, BedWars Arena Solos pattern): every 3rd round,
	-- each active player drafts 1 of 3 augments during the intermission. One
	-- active augment per player (SOPAug attribute: "power" / "guard" / "swift"),
	-- session-only (a plain attribute, never saved), replaced at the next draft.
	-- The pick rides the SkipVote connection below: it lives exactly for this
	-- intermission, so a pick can only land while the draft is open.
	local draftRound = ((roundSerial + 1) % 3 == 0)
	local draftOffered = {} -- [userId] = true while this intermission's draft is open
	local draftPicked = {} -- [userId] = true once they picked this draft
	if draftRound and roundEvent then
		for _, pl in ipairs(getActiveRealPlayers()) do
			draftOffered[pl.UserId] = true
			roundEvent:FireClient(pl, "AugmentDraft", "power", "guard", "swift")
		end
	end
	local skipVotes = {}
	local voteConnection = nil
	if skipVoteEvent then
		voteConnection = skipVoteEvent.OnServerEvent:Connect(function(player, arg1, arg2)
			if AntiCheat and not AntiCheat:isSane(player) then return end
			if AntiCheat and not AntiCheat:rateLimit(player, "SkipVote", 4, 10) then return end
			if player:GetAttribute("AFKMode") then return end -- v47: AFK players don't vote
			-- Batch 40 (draft augments): a pick is FireServer("augment", id).
			-- Validated: draft offered to them this intermission, not picked yet,
			-- id is one of the 3 offered. Sets the session-only SOPAug attribute.
			if arg1 == "augment" then
				if draftOffered[player.UserId] and not draftPicked[player.UserId]
					and (arg2 == "power" or arg2 == "guard" or arg2 == "swift") then
					draftPicked[player.UserId] = true
					player:SetAttribute("SOPAug", arg2)
				end
				return
			end
			if not skipVotes[player.UserId] then
				skipVotes[player.UserId] = true
				local votes, active = countSkipVotes(skipVotes)
				if roundEvent then roundEvent:FireAllClients("SkipVoteUpdate", votes .. "/" .. active) end
			end
		end)
	end

	for i = INTERMISSION_TIME, 1, -1 do
		if roundEvent then roundEvent:FireAllClients("Countdown", "Starting in " .. i .. "...") end
		-- v47: recount every second against who is here and not AFK right now (leavers / new AFKs used to block the skip)
		-- Batch 37 (research 3.9, The Hive Pillars "zero delay between rounds"):
		-- majority skips instead of unanimous, so one quiet active player no
		-- longer holds the round hostage. activeNow 1-2: one vote suffices (same
		-- as unanimous then); 3: 2 votes; 4: 2; 5: 3. AFK/leavers still cannot
		-- block it (v47 recount, unchanged) and cannot vote (v47 gate, unchanged).
		local totalVotes, activeNow = countSkipVotes(skipVotes)
		if activeNow > 0 and totalVotes >= math.ceil(activeNow / 2) then
			if roundEvent then roundEvent:FireAllClients("Countdown", "Round will start...") end
			task.wait(1)
			break
		end
		task.wait(1)
	end
	ctx.voteConnection = voteConnection
	if voteConnection then voteConnection:Disconnect() end
	Workspace.Gravity = baseGravity

	-- v498 (the owner 9:57 AM Oct 25 "Fix all of the bugs", bug 1): a player watching a roll cutscene is not yanked onto a pillar.
	-- SOPBlessingCutsceneServer keeps attribute SOPCutsceneUntil (server time) on a player while a cutscene is on their screen.
	-- The start waits while someone is in one: until they tap if everyone is, at most CUTSCENE_HOLD s if others are waiting;
	-- anyone still in a cutscene then sits this round out in the lobby (like AFK) and joins the next one.
	local CUTSCENE_HOLD = 20
	local function inCutscene(pl) return (tonumber(pl:GetAttribute("SOPCutsceneUntil")) or 0) > Workspace:GetServerTimeNow() end
	local holdT0 = os.clock()
	while true do
		local inCs, free = 0, 0
		for _, pl in ipairs(getActiveRealPlayers()) do if inCutscene(pl) then inCs += 1 else free += 1 end end
		if inCs == 0 or (free > 0 and os.clock() - holdT0 >= CUTSCENE_HOLD) then break end
		if roundEvent then roundEvent:FireAllClients("Countdown", "Waiting for a cutscene...") end
		task.wait(1)
	end
	activeRealPlayers = getActiveRealPlayers()
	for i = #activeRealPlayers, 1, -1 do if inCutscene(activeRealPlayers[i]) then table.remove(activeRealPlayers, i) end end
	if #activeRealPlayers == 0 then return end -- (a race: the only free player left) - start over with a new intermission

	local platforms = getPillarPlatforms()
	if #platforms == 0 then
		task.wait(3)
		return
	end

	local shuffledPlats = {}
	for _, p in ipairs(platforms) do table.insert(shuffledPlats, p) end
	for i = #shuffledPlats, 2, -1 do
		local j = math.random(1, i)
		shuffledPlats[i], shuffledPlats[j] = shuffledPlats[j], shuffledPlats[i]
	end

	local participants = {}
	local unplaced = {} -- v90: players who could not be put on a pillar (no body in time / left during placement)

	for _, player in ipairs(activeRealPlayers) do
		table.insert(participants, {kind = "player", player = player, model = nil})
	end

	roundActive = true
	roundSerial += 1
	local myRound = roundSerial
	local function live() return roundActive and roundSerial == myRound end -- v68: false once this round is over or crashed
	ctx.participants = participants
	print("[RoundSystem] ===== ROUND START =====")

	for _, player in ipairs(Players:GetPlayers()) do
		if player:GetAttribute("AFKMode") and roundEvent then
			roundEvent:FireClient(player, "Intermission", "You are AFK — spectating this round.")
		end
	end

	for i, p in ipairs(participants) do
		local plat = shuffledPlats[((i - 1) % #shuffledPlats) + 1]
		if p.kind == "player" then
			local player = p.player
			player:SetAttribute("InRound", true)
			player:SetAttribute("RoundFrozen", true) -- v58: no items / abilities until GO!
			player:SetAttribute("RoundsPlayed", (player:GetAttribute("RoundsPlayed") or 0) + 1)
			if not player.Character and player.Parent then pcall(function() player:LoadCharacter() end) end -- v90: a player who left a moment ago made LoadCharacter throw and crashed the whole round
			local t = os.clock()
			local char = player.Character
			while (not char or not char:FindFirstChild("HumanoidRootPart")) and os.clock() - t < 5 do
				task.wait(1)
				char = player.Character
			end
			p.model = char
			local placed = player.Parent ~= nil and teleportPlayerToPlatform(player, plat)
			if not placed then unplaced[p] = true end -- v90: checked after GO! below
			if placed then
				if KitManager then guard("applyKit", function() KitManager:applyKit(player) end) end
				-- reset this round's water-survival meter based on the player's kit
				if WaterImmune and KitManager then
					guard("resetForRound", function() WaterImmune:resetForRound(player, KitManager:getKitName(player)) end)
				end
				guard("firstItem", giveRandomItem, player)
			end
		end
	end

	-- v58: watch for leavers / deaths (Reset) during the bot fill + countdown. The round's own death / leave hooks are only
	-- connected after GO, so a player who left or reset in this window stayed "alive" and the real survivor got a DRAW.
	local earlyOut = {}
	local earlyConns = {}
	ctx.earlyConns = earlyConns
	for _, p in ipairs(participants) do
		if p.kind == "player" then
			local function hookDied(char)
				local h = char and char:FindFirstChildOfClass("Humanoid")
				if h then table.insert(earlyConns, h.Died:Connect(function() earlyOut[p] = earlyOut[p] or "" end)) end
			end
			hookDied(p.player.Character)
			table.insert(earlyConns, p.player.CharacterAdded:Connect(function(c) task.defer(hookDied, c) end))
		end
	end
	table.insert(earlyConns, Players.PlayerRemoving:Connect(function(pl)
		for _, p in ipairs(participants) do
			if p.kind == "player" and p.player == pl then earlyOut[p] = "left" end
		end
	end))
	task.wait(0.25) -- v58: let the deferred InRound handlers (kit morph) finish before the freeze

	if BotManager then
		local okB, bots = guard("fillEmptyPillars", function() return BotManager:fillEmptyPillars(activeRealPlayers) end)
		if not okB or type(bots) ~= "table" then bots = {} end
		for _, bot in ipairs(bots) do
			table.insert(participants, {kind = "bot", model = bot})
		end
	end

	for _, p in ipairs(participants) do
		local invModel = (p.kind == "player" and p.player.Character) or p.model
		if invModel then
			local invHum = invModel:FindFirstChildOfClass("Humanoid")
			if invHum then
				invHum.MaxHealth = 1e9
				invHum.Health = 1e9
			end
		end
	end

	local frozen = {}
	ctx.frozen = frozen
	for _, p in ipairs(participants) do
		local model = (p.kind == "player" and p.player.Character) or p.model
		if model then
			local hum = model:FindFirstChildOfClass("Humanoid")
			if hum then
				frozen[p] = {humanoid = hum, origSpeed = hum.WalkSpeed, origJump = hum.JumpPower, origJumpHeight = hum.JumpHeight}
				hum.WalkSpeed = 0
				hum.JumpPower = 0
				hum.JumpHeight = 0
			end
		end
	end

	if roundEvent then roundEvent:FireAllClients("RoundBanner", "FIGHT! Knock everyone off!") end
	for i = 3, 1, -1 do
		local beep = SS:FindFirstChild("CountdownBeep")
		if beep then
			local clone = beep:Clone()
			clone.Parent = Workspace
			clone:Play()
			game:GetService("Debris"):AddItem(clone, 2)
		end
		if roundEvent then roundEvent:FireAllClients("Countdown", tostring(i)) end
		task.wait(1)
	end
	-- Initialize server round listeners before combat can start. Keep the client RoundStart presentation below.
	if RoundStateEvent then RoundStateEvent:Fire("RoundStart") end
	task.wait() -- deferred listeners finish their reset before GO unlocks items and abilities
	if roundEvent then roundEvent:FireAllClients("Countdown", "GO!") end
	for _, p in ipairs(participants) do
		if p.kind == "player" then p.player:SetAttribute("RoundFrozen", nil) end
	end
	for p, data in pairs(frozen) do
		if data.humanoid and data.humanoid.Parent then
			if p.kind == "player" then
				data.humanoid.WalkSpeed = data.origSpeed
				data.humanoid.JumpPower = data.origJump
				data.humanoid.JumpHeight = data.origJumpHeight
			else
				data.humanoid.WalkSpeed = 16
				data.humanoid.JumpPower = 50
				data.humanoid.JumpHeight = data.origJumpHeight
			end
		end
	end
	ctx.frozen = nil -- v68: unfrozen; crash cleanup must not touch speeds after this
	if BotManager then guard("startBots", function() BotManager:startBots() end) end
	task.wait(1)
	if roundEvent then roundEvent:FireAllClients("Countdown", "") end
	if roundEvent then roundEvent:FireAllClients("RoundStart", "") end

	local aliveParticipants = {}
	for _, p in ipairs(participants) do table.insert(aliveParticipants, p) end
	if roundEvent then roundEvent:FireAllClients("AliveCount", #aliveParticipants .. " players remaining") end

	local ROUND_DURATION = 60
	local waterController = Workspace:FindFirstChild("Arena")
	waterController = waterController and waterController:FindFirstChild("WaterController")
	local waterParts = {}
	if waterController then
		for _, obj in ipairs(waterController:GetChildren()) do
			if obj:IsA("BasePart") and obj ~= waterController:FindFirstChild("KillPlane") then
				table.insert(waterParts, obj)
			end
		end
	end
	local baseWaterY = -15
	if waterController and waterController:FindFirstChild("KillPlane") then
		baseWaterY = waterController:FindFirstChild("KillPlane").Position.Y
	end
	-- KillPlane is a pure position marker (the drown check reads coordinates, NOT
	-- collision). It MUST stay non-collidable or players stand on the invisible
	-- plate just above the water instead of drowning.
	if waterController and waterController:FindFirstChild("KillPlane") then
		local kp = waterController:FindFirstChild("KillPlane")
		kp.CanCollide = false
		kp.CanTouch = false
		kp.CanQuery = false
	end
	local maxWaterY = 195
	local suddenDeath = false
	local DRAW_AFTER_RISE = 30 -- v43: seconds after the water stops rising before a 2+ survivor round ends as a draw
	local drawDeclared = false
	local Terrain = workspace.Terrain
	local function waterColumnTop()
		local r = Region3.new(Vector3.new(192, -160, -8), Vector3.new(208, 260, 8)):ExpandToGrid(4)
		local ok, mat = pcall(function() return Terrain:ReadVoxels(r, 4) end)
		if not ok or not mat then return 0 end
		local sz = mat.Size
		local cx = math.floor(sz.X / 2) + 1
		local cz = math.floor(sz.Z / 2) + 1
		local top = -160
		for y = 1, sz.Y do
			if mat[cx][y][cz] == Enum.Material.Water then top = -160 + y * 4 end
		end
		return top
	end
	local waterSurfaceBase = waterColumnTop()
	-- snap the base to the absolute 4-stud voxel grid so every slab we add lines up
	-- perfectly with the existing terrain (misaligned fills overlap and look chunky)
	waterSurfaceBase = math.floor(waterSurfaceBase / 4) * 4
	local waterVisualTop = waterSurfaceBase
	-- v199 (Tab, iPad perf; the owner OK'd Oct 12 4:50 PM): the rise used to fill a 724 x 724 terrain slab every 4 studs
	-- (32,761 voxels a step, and every device had to re-mesh all of it). Now real terrain water fills only the pillar area +
	-- margin (480 x 480 = 14,400 voxels a step; the outer pillars end 195 studs from the centre, this goes to 240), and the
	-- outer ring out to the SAME 724 x 724 edge is 4 water-coloured parts whose tops step up with the terrain (same 4-stud
	-- steps, same moment). Same water size, height and timing; the drown check, kill plane, % and timer are untouched.
	local RISE_CORE = 480
	local RISE_OUTER = 724
	local ringParts = nil
	local function setRing(top)
		if top <= waterSurfaceBase then
			if ringParts then
				for _, p in ipairs(ringParts) do pcall(function() p:Destroy() end) end
				ringParts = nil
			end
			return
		end
		if not ringParts then
			ringParts = {}
			local holder = Workspace:FindFirstChild("Arena") or Workspace
			for i = 1, 4 do
				local p = Instance.new("Part")
				p.Name = "RisingWaterRing"
				p.Anchored = true
				p.CanCollide = false
				p.CanTouch = false
				p.CanQuery = false
				p.CastShadow = false
				p.Locked = true
				p.Material = Enum.Material.SmoothPlastic
				p.Color = Terrain.WaterColor
				p.Transparency = 0.2
				p.Reflectance = 0.25
				p.TopSurface = Enum.SurfaceType.Smooth
				p.BottomSurface = Enum.SurfaceType.Smooth
				p.Parent = holder
				ringParts[i] = p
			end
		end
		local bottom = waterSurfaceBase - 2 -- tucked just under the sea surface so no seam line shows
		local h = top - bottom
		local band = (RISE_OUTER - RISE_CORE) / 2 -- 122
		local off = RISE_CORE / 2 + band / 2 -- 301 from the centre
		local cy = bottom + h / 2
		ringParts[1].Size = Vector3.new(RISE_OUTER, h, band) ringParts[1].CFrame = CFrame.new(200, cy, off)
		ringParts[2].Size = Vector3.new(RISE_OUTER, h, band) ringParts[2].CFrame = CFrame.new(200, cy, -off)
		ringParts[3].Size = Vector3.new(band, h, RISE_CORE) ringParts[3].CFrame = CFrame.new(200 + off, cy, 0)
		ringParts[4].Size = Vector3.new(band, h, RISE_CORE) ringParts[4].CFrame = CFrame.new(200 - off, cy, 0)
	end
	local function fillWaterTo(targetY)
		-- snap target down to the grid: water can only exist on 4-stud boundaries
		targetY = math.floor(targetY / 4) * 4
		if targetY <= waterVisualTop then return end
		local from = waterVisualTop
		while from < targetY do
			-- one full voxel row at a time, aligned to the grid
			Terrain:FillBlock(CFrame.new(200, from + 2, 0), Vector3.new(RISE_CORE, 4, RISE_CORE), Enum.Material.Water)
			from = from + 4
		end
		waterVisualTop = from
		setRing(waterVisualTop)
	end
	local function clearRiseWater()
		if waterVisualTop > waterSurfaceBase then
			local h = waterVisualTop - waterSurfaceBase
			Terrain:FillBlock(CFrame.new(200, waterSurfaceBase + h / 2, 0), Vector3.new(RISE_CORE, h, RISE_CORE), Enum.Material.Air)
		end
		waterVisualTop = waterSurfaceBase
		pcall(setRing, waterSurfaceBase)
	end
	ctx.clearWater = function()
		clearRiseWater()
		Workspace:SetAttribute("SOPWaterPct", nil) -- v404: round over -> PillarCollapse puts every pillar back
		if waterController and waterController:FindFirstChild("KillPlane") then
			waterController:FindFirstChild("KillPlane").Position = Vector3.new(200, baseWaterY, 0)
		end
	end
	local waterFailed = false -- v68: set if the water/timer thread dies, so the round still ends
	-- v395 (Tab, Oct 22; the owner 8:31 AM "Pause water too"): while Chronos has time frozen (Workspace.SOPTimeStoppedUntil, server
	-- time, set by TemporalStasisServer) the round clock stands still: timer, water rise and draw countdown carry on from the same
	-- spot after. Returns the seconds it held. Self-expiring + capped at 8 s, so it can never hang a round.
	local function timeStopHold()
		local t0 = os.clock()
		while live() and (tonumber(Workspace:GetAttribute("SOPTimeStoppedUntil")) or 0) > Workspace:GetServerTimeNow() and os.clock() - t0 < 8 do task.wait(0.05) end
		local held = os.clock() - t0
		ctx.timeStopHeld = (ctx.timeStopHeld or 0) + held
		return held
	end

	-- v43: the drown check runs during the rise AND keeps running after it (it used to stop when the rise ended,
	-- so anyone who survived the rise could swim in the risen water forever and the round never ended).
	local function drownCheck(currentY)
		local aliveSnapshot = {}
		for _, p in ipairs(aliveParticipants) do
			table.insert(aliveSnapshot, p)
		end
		local keeper = SuddenDeathPacing and SuddenDeathPacing.pickKeeper(aliveSnapshot, currentY) -- v404: all out at once -> the highest stays (last one standing)
		for _, p in ipairs(aliveSnapshot) do guard("drownCheck", function() -- v68: one bad body can't stop the others
			local model = (p.kind == "player" and p.player.Character) or p.model
			if model then
				local root = model:FindFirstChild("HumanoidRootPart")
				local hum = model:FindFirstChildOfClass("Humanoid")
				if root and hum and hum.Health > 0 and root.Position.Y < currentY + 1 then
					-- kits with a water meter (Swimmer) can survive using it
					local spared = false
					if p.kind == "player" and WaterImmune and WaterImmune:trySurvive(p.player, 0.1) then
						spared = true
						root.CFrame = CFrame.new(root.Position.X, currentY + 2, root.Position.Z)
					end
					if not spared and p.kind == "player" and tryPhoenix(p.player) then
						spared = true
					end
					if not spared and p == keeper then spared = true root.CFrame = CFrame.new(root.Position.X, currentY + 8, root.Position.Z) end -- v404
					if not spared then
					hum.Health = 0
					local name = (p.kind == "player") and p.player.Name or ((p.model and p.model:GetAttribute("BotName")) or p.model.Name)
					if roundEvent then roundEvent:FireAllClients("WaterDeath", name .. " drowned!") end
					local splashSound = SS:FindFirstChild("WaterSplash")
					if splashSound then
						local clone = splashSound:Clone()
						clone.Parent = model
						clone:Play()
						game:GetService("Debris"):AddItem(clone, 3)
					end
					end
				end
			end
		end) end
	end

	task.spawn(function() local okW, errW = xpcall(function() -- v68: a crash here ends the round instead of freezing it
		for t = ROUND_DURATION, 0, -1 do
			if not live() then break end
			if roundEvent then roundEvent:FireAllClients("TimerUpdate", t) end
			if t <= 10 and t > 0 then
				if roundEvent then roundEvent:FireAllClients("TimerWarning", t) end
			end
			task.wait(1)
			timeStopHold() -- v395
		end
		if live() then
			suddenDeath = true
			if roundEvent then roundEvent:FireAllClients("SuddenDeath", "SUDDEN DEATH!") end
			if roundEvent then roundEvent:FireAllClients("WaterRising", "WATER IS RISING!") end
			local riseStart = os.clock()
			local riseDuration = 120
			-- calm the waves during the rise (snapshot the player's current Terrain look, restore later)
			local savedWaveSize = Terrain.WaterWaveSize
			local savedWaveSpeed = Terrain.WaterWaveSpeed
			ctx.savedWave = { savedWaveSize, savedWaveSpeed }
			Terrain.WaterWaveSize = 0.35
			Terrain.WaterWaveSpeed = 12
			local lastRiseT -- v404
			while live() and (os.clock() - riseStart) < riseDuration do
				local held = timeStopHold() riseStart += held -- v395: the water waits out a freeze, then rises on from the same height
				if SuddenDeathPacing and lastRiseT then riseStart -= SuddenDeathPacing.riseBonus(ctx.riseProgress, os.clock() - lastRiseT - held) end -- v404: +35% from 50%
				lastRiseT = os.clock()
				local elapsed = os.clock() - riseStart
				local rawProgress = math.min(elapsed / riseDuration, 1)
				-- smoothstep: gentle at both ends, no sudden lurch at the finish
				local progress = rawProgress * rawProgress * (3 - 2 * rawProgress)
				ctx.riseProgress = progress Workspace:SetAttribute("SOPWaterPct", math.floor(progress * 100)) -- v404: the HUD's % (PillarCollapse reads it)
				-- continuous (sub-voxel) surface height - the smooth plane glides on this
				local surfaceY = waterSurfaceBase + (maxWaterY - waterSurfaceBase) * progress
				-- terrain body fills in 4-stud voxel steps (terrain physically cannot do finer)
				guard("fillWater", fillWaterTo, surfaceY) -- v68: a failed tick just tries again 0.1 s later
				local currentY = surfaceY
				guard("killPlane", function()
					if waterController and waterController:FindFirstChild("KillPlane") then
						waterController:FindFirstChild("KillPlane").Position = Vector3.new(200, currentY + 1, 0)
					end
				end)

				drownCheck(currentY)

				-- v74: send the % only when it changes (or once a second) instead of every 0.1 s: ~1,200 -> ~200 events per rise per player
				local pct = math.floor(progress * 100)
				if roundEvent and (pct ~= ctx.lastWaterPct or os.clock() - (ctx.lastWaterSent or 0) >= 1) then
					ctx.lastWaterPct, ctx.lastWaterSent = pct, os.clock()
					roundEvent:FireAllClients("WaterLevel", pct)
				end
				task.wait(0.1)
			end
			Terrain.WaterWaveSize = savedWaveSize
			Terrain.WaterWaveSpeed = savedWaveSpeed
			ctx.savedWave = nil
			-- v43: after the rise the water keeps killing; if 2+ are still alive DRAW_AFTER_RISE seconds later, it's a draw.
			local riseEnd = os.clock()
			local lastShown = -1
			while live() and #aliveParticipants > 1 do
				riseEnd += timeStopHold() -- v395
				drownCheck(maxWaterY)
				local left = DRAW_AFTER_RISE - (os.clock() - riseEnd)
				if left <= 0 then
					if #aliveParticipants > 1 then drawDeclared = true end
					break
				end
				local secs = math.ceil(left)
				if secs ~= lastShown then
					lastShown = secs
					if roundEvent then roundEvent:FireAllClients("TimerUpdate", secs) end
					if secs <= 10 and roundEvent then roundEvent:FireAllClients("TimerWarning", secs) end
				end
				task.wait(0.1)
			end
		end
	end, debug.traceback)
		if not okW then
			warn("[RoundSystem] v68: water/timer loop crashed, ending this round: " .. tostring(errW))
			if ctx.savedWave then
				pcall(function() Terrain.WaterWaveSize = ctx.savedWave[1]; Terrain.WaterWaveSpeed = ctx.savedWave[2] end)
				ctx.savedWave = nil
			end
			if live() then waterFailed = true end
		end
	end)

	local function removeParticipant(p, reason)
		guard("removeParticipant credit", function() -- v68: whatever fails here, the participant still goes out below
		if p.kind == "player" then
			p.player:SetAttribute("InRound", false)
			p.player:SetAttribute(NEXT_ITEM_ATTR, nil) -- v193: out = no more items, pill hides
			p.player:SetAttribute("Losses", (p.player:GetAttribute("Losses") or 0) + 1)
			clearPlayerItems(p.player)
			-- credit the knocker (whoever last pushed this player off) for the elimination
			if PlayerEliminated then
				local knocker = nil
				if KnockTag then
					-- v92: a Kangaroo / Tank / Seraph body respawns the instant it dies (KitMorph), so player.Character could already
					-- be the fresh lobby body with no knock record and whoever knocked them off got no KO coins / stat / quest step.
					-- Read the body that died first, then the current one, as before.
					local model = p.player.Character or p.model
					knocker = (p.deadBody and KnockTag:getLast(p.deadBody)) or KnockTag:getLast(model)
				end
				PlayerEliminated:Fire(p.player, knocker)
			end
		elseif p.kind == "bot" then
			-- v60 (the owner OK'd, Oct 10): knocking a bot off counts like knocking a player off for whoever pushed it last:
			-- the same PlayerEliminated listeners give the Eliminations stat, the KO coins and the "Knock 3" quest step.
			-- Target is nil (no Player), so nobody gets a Death and a bot can never be paid. Only once per bot.
			if PlayerEliminated and KnockTag and not p.v60Credited then
				p.v60Credited = true
				local knocker = KnockTag:getLast(p.model)
				if knocker then PlayerEliminated:Fire(nil, knocker, p.model) end
			end
			-- v67 (the owner OK'd #5): a bot going out gives every Necromancer in the round a skeleton charge, exactly like a
			-- player's death does. Once per bot. Bots themselves have no kit, so they never get charges.
			if not p.v67Necro then
				p.v67Necro = true
				local necro = SSS:FindFirstChild("Necromancer")
				local ev = necro and necro:FindFirstChild("BotEliminated")
				if ev then ev:Fire(p.model) end
			end
			-- bots are disposable: let the ragdoll show briefly, then clear the corpse so
			-- dead bots don't pile up on the arena during the round.
			local corpse = p.model
			if corpse and corpse.Parent then
				task.delay(2.5, function()
					if corpse and corpse.Parent then corpse:Destroy() end
				end)
			end
		end
		end)
		for i, entry in ipairs(aliveParticipants) do
			if entry == p then
				table.remove(aliveParticipants, i)
				break
			end
		end
		guard("killFeed", function()
			local name = (p.kind == "player") and p.player.Name or (p.model and (p.model:GetAttribute("BotName") or p.model.Name)) or "Unknown"
			if roundEvent then
				roundEvent:FireAllClients("KillFeed", name .. " was eliminated! " .. reason)
				roundEvent:FireAllClients("AliveCount", #aliveParticipants .. " players remaining")
			end
		end)
	end

	-- v58: apply what happened before GO (left / died / reset), then stop the early watchers
	for _, c in ipairs(earlyConns) do c:Disconnect() end
	-- v90: a player who left before the early watchers were hooked (during placement), or who never got onto a pillar,
	-- used to stay "alive" in the lobby for the whole round, so nobody could win it (it always ended as a draw).
	-- The same check as a reset below decides it: still alive on the arena = keeps fighting, otherwise out.
	for _, p in ipairs(participants) do
		if p.kind == "player" and not earlyOut[p] then
			if not p.player.Parent then earlyOut[p] = "left"
			elseif unplaced[p] then earlyOut[p] = "" end
		end
	end
	for _, p in ipairs(participants) do
		local reason = earlyOut[p]
		if reason and table.find(aliveParticipants, p) then
			local alive = false
			if reason ~= "left" and p.player.Parent then
				-- a morph replaces the body without a death; only count it if the CURRENT body is dead or gone
				local ch = p.player.Character
				local h = ch and ch:FindFirstChildOfClass("Humanoid")
				alive = h ~= nil and h.Health > 0 and ch:IsDescendantOf(Workspace) and p.player:GetAttribute("InRound") == true
					and (ch:FindFirstChild("HumanoidRootPart") ~= nil and ch.HumanoidRootPart.Position.Y < 300) -- the lobby is up at Y ~480
			end
			if not alive then removeParticipant(p, reason) end
		end
	end

	local deathConnections = {}
	local charConnections = {}
	ctx.deathConnections = deathConnections
	ctx.charConnections = charConnections
	for _, p in ipairs(participants) do
		local model = (p.kind == "player" and p.player.Character) or p.model
		if model then
			local hum = model:FindFirstChildOfClass("Humanoid")
			if hum then
				deathConnections[p] = hum.Died:Connect(function()
					p.deadBody = model -- v92: credit is read from the body that died (see removeParticipant)
					if table.find(aliveParticipants, p) then removeParticipant(p, "") end -- v58: never twice
				end)
			end
		end
	end

	-- v43: if a participant's body is replaced mid-round (kit morph), watch the new body's death too.
	for _, p in ipairs(participants) do
		if p.kind == "player" then
			table.insert(charConnections, p.player.CharacterAdded:Connect(function(newChar)
				if not live() or not table.find(aliveParticipants, p) then return end
				local hum = newChar:WaitForChild("Humanoid", 5)
				if not hum or not live() or not table.find(aliveParticipants, p) then return end
				if deathConnections[p] then deathConnections[p]:Disconnect() end
				p.model = newChar
				deathConnections[p] = hum.Died:Connect(function()
					p.deadBody = newChar -- v92
					if table.find(aliveParticipants, p) then removeParticipant(p, "") end
				end)
			end))
		end
	end

	local leavingConnection = Players.PlayerRemoving:Connect(function(player)
		for _, p in ipairs(aliveParticipants) do
			if p.kind == "player" and p.player == player then
				removeParticipant(p, "left")
				break
			end
		end
	end)
	ctx.leavingConnection = leavingConnection

	do
		task.spawn(function()
			while live() do
				-- v193: every player still in the round learns exactly when this give lands (their pill counts down to it)
				local nextAt = Workspace:GetServerTimeNow() + ITEM_INTERVAL
				setNextItemAt(aliveParticipants, nextAt)
				for i = ITEM_INTERVAL, 1, -1 do
					if not live() then break end
					-- v193: each step is still ~1 s, paced to the deadline so the give lands on nextAt (task.wait overshoot no longer adds up)
					task.wait(math.clamp(nextAt - (i - 1) - Workspace:GetServerTimeNow(), 0.03, 1))
				end
				if not live() then break end
				for _, p in ipairs(table.clone(aliveParticipants)) do
					guard("itemGrant", function() -- v68: one bad fighter can't stop everyone else's items
						if p.kind == "player" then
							giveRandomItem(p.player)
						elseif p.model and not (ItemCap and ItemCap.isModelFull(p.model)) then -- v60: bots stop at 20 too
							giveRandomItemToModel(p.model)
						end
					end)
				end
			end
		end)
	end

	-- v68: hard stop well past the longest normal round (60 s + 120 s rise + 30 s draw), in case the water thread is stuck
	local hardStop = os.clock() + ROUND_DURATION + 120 + DRAW_AFTER_RISE + 60
	while #aliveParticipants > 1 and not drawDeclared and not waterFailed and os.clock() - (ctx.timeStopHeld or 0) < hardStop do task.wait(0.05) end -- v404: ends the moment one is left (was 0.5)
	if #aliveParticipants > 1 and not drawDeclared then
		warn("[RoundSystem] v68: round ended by the safety stop (water thread failed or stuck)")
		drawDeclared = true
	end

	roundActive = false
	roundSerial += 1
	clearNextItemAt() -- v193: round over, no more items
	for _, conn in pairs(deathConnections) do conn:Disconnect() end
	for _, conn in ipairs(charConnections) do conn:Disconnect() end
	leavingConnection:Disconnect()

	guard("clearWater", ctx.clearWater)

	guard("roundResult", function()
	-- v93 (the owner OK'd 5:17 PM Oct 11): a round that started with nobody to beat (one real player, 0 bots, 0 other players,
	-- e.g. bots failed to spawn or a private server with 0 bots) gives no win, coins, BP XP, quest step or crown. It just
	-- ends as "no winner". Every other round is unchanged.
	local hadOpponents = #participants >= 2
	if #aliveParticipants == 1 and not drawDeclared and not hadOpponents then
		print("[RoundSystem] v93: no opponents this round (0 bots, 0 other players) - no win reward")
		if roundEvent then roundEvent:FireAllClients("Winner", "Draw / No Winner (no opponents)") end
	elseif #aliveParticipants == 1 and not drawDeclared then
		local winner = aliveParticipants[1]
		-- v64: let bots react (gg) to the round's end
		local bce = SSS:FindFirstChild("BotChatEvent")
		if bce then bce:Fire("RoundOver", winner.kind == "bot" and winner.model or nil) end
		if winner.kind == "player" then
			local plr = winner.player
			print("[RoundSystem] " .. plr.Name .. " won the round!")
			if ServerUtil then
				ServerUtil:addWins(plr, 1)
				local winCoins = 100
				if plr:GetAttribute("Pass_DoubleCoins") then winCoins *= 2 end
				if plr:GetAttribute("Pass_VIPPass") then winCoins = math.floor(winCoins * 1.5) end
				ServerUtil:addCoins(plr, winCoins)
				ServerUtil:addAttribute(plr, "BattlePassXP", 250, 0)
				-- Batch 39 (blessing mastery): the win feeds 25 XP to the
				-- winner's equipped blessing (100 XP = 1 level; -2% Q cooldown
				-- per 10 levels, cap -10% at level 50).
				if KitManager then
					local kitName = KitManager:getKitName(plr)
					if type(kitName) == "string" and kitName ~= "Default" and kitName ~= "" then
						local key = "MasteryXP_" .. string.gsub(kitName, "[^%w_]", "_")
						plr:SetAttribute(key, (tonumber(plr:GetAttribute(key)) or 0) + 25)
					end
				end
			end
			local roundWonHook = SSS:FindFirstChild("RoundWon")
			if roundWonHook then roundWonHook:Fire(plr) end
			if roundEvent then roundEvent:FireAllClients("Winner", plr.Name .. " won the round!") end
		else
			local botName = winner.model and (winner.model:GetAttribute("BotName") or winner.model.Name) or "Unknown"
			if roundEvent then roundEvent:FireAllClients("Winner", botName .. " won the round!") end
		end
		local fanfare = SS:FindFirstChild("WinnerFanfare")
		if fanfare then
			local c = fanfare:Clone()
			c.Parent = Workspace
			c:Play()
			game:GetService("Debris"):AddItem(c, 5)
		end
	else
		if drawDeclared then
			print("[RoundSystem] Draw: " .. #aliveParticipants .. " survivors after the water rose")
			if roundEvent then roundEvent:FireAllClients("Winner", "DRAW! Nobody won this round") end
		else
			if roundEvent then roundEvent:FireAllClients("Winner", "Draw / No Winner") end
		end
	end
	end)

	resetToLobby()
	task.wait(2)
	print("[RoundSystem] === ROUND OVER ===")
end

-- v68: the round loop itself. A round that errors is logged, cleaned up (players unfrozen, sent to the lobby) and the
-- next round starts as normal.
while true do
	local ctx = {}
	local ok, err = xpcall(roundIteration, debug.traceback, ctx)
	if not ok then
		warn("[RoundSystem] v68: round crashed, recovering: " .. tostring(err))
		guard("recoverRound", recoverRound, ctx)
		task.wait(5)
	end
end
````
