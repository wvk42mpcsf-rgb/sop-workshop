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
local Phase1 = nil
pcall(function() Phase1 = require(RS:WaitForChild("ItemSystem"):WaitForChild("ItemPhase1", 5)) end)
local function phaseTuneOn()
	if not Phase1 then return false end
	local sw = RS:FindFirstChild("ItemPhase1Tune")
	if sw and sw:IsA("BoolValue") then return sw.Value == true end
	return true
end
-- KnockFixNov10c replaces the def power when it is on. The Phase 1 tune is halfway from THAT live
-- number to the plan, so a 56 knockfix is not raised back toward the old 98/85 def.
local function tunedHit(item, field, kfName, kfDefault, labPower)
	local kfP = CombatUtil.kfNum and CombatUtil.kfNum(kfName, kfDefault) or nil
	if phaseTuneOn() then
		return Phase1.blendToPlan(item, field, kfP)
	end
	return kfP or labPower
end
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
local DBG_ALT = 0
local function dbg(player, msg)
	if game.PlaceId == 0 and player and player.UserId == DBG_ALT then pcall(function() fxEv:FireClient(player, "n9testStats", "DBG " .. msg) end) end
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
		local shove = tunedHit("Shockwave Orb", "power", "OrbPower", 56, L.power) * k
		-- Tune on: % follows the new shove. Tune off: keep the knockfix split (smaller shove, old % from the def).
		local gain = phaseTuneOn() and shove or (kfP and L.power * k)
		if hit(e, unitFlat(away, unitFlat(dir)), shove, L.lift, knocker, ownerId, def.id, "shock", gain) then n += 1 end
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
				local shove = tunedHit("Whale Call", "power", "WhalePower", 56, L.power)
				local gain = phaseTuneOn() and shove or (kfP and L.power)
				if hit(e, (out - side * 0.5).Unit, shove, L.lift, if e.model == char then nil else knocker, ownerId, def.id, "whale", gain) then n += 1 end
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
if prelaunchDevToolsOn()and game.PlaceId == 0 then
	local TCS = game:GetService("TextChatService")
	local ALT = 0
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
