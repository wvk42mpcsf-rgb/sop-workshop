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
-- PillarItemsB1Server (Tab, Nov 10 2026, SOP Test). The server side of ITEMS BATCH 1 (ReplicatedStorage.ItemSystem.ExtraDefs_Nov10B).
-- the owner, Nov 10: items "aren't enough, they aren't good and they don't fit"; a simple loop that clicks for everyone. 12 new items, each
-- modelled on a proven party-game item, each ONE obvious thing:
--   Pillow          4 soft whacks on whoever is in front (Slap Battles slap)                         push 40 (+10%)
--   Snowballs       3 throws that reach the next pillar (Fortnite / Tower of Luck snowballs)           push 38 (+9%)
--   Boomerang       out and back, bonks anyone it passes both ways (Smash Bros / Mario Kart 8)        push 46 (+10%) each way
--   Squeaky Hammer  one big bonk in front, a miss keeps it (Smash Bros Hammer / Home-Run Bat)          push 60 (+12%)
--   Confetti Popper a cone blast in front of you, 2 pops (Smash Bros Fan / party popper)               push 56 (+12%)
--   Spinner         a bar spins across an aimed pillar for 7 s, jump it or get swept (Fall Guys)       push 44 (+10%)
--   Jack-in-the-Box set it down, the first rival who comes near is sprung up (Smash Motion-Sensor Bomb)push 50 (+11%)
--   Lightning       zaps every other fighter in the round at once (Mario Kart / Smash Lightning)       push 30 (+8%) each
--   Mirror          2 s: a hit on you bounces back and blasts the hitter (Smash Franklin Badge)        reflect 56 (+12%)
--   Metal Box       8 s: hits move you 40% as far, they still add % (Smash Bros Metal Box)             -
--   Super Star      5 s: can't be knocked, faster, anyone you touch is bumped (Mario Kart Super Star)  bump 44 (+10%)
--   Swap            swap places with the rival you aim at (Mario Party Warp Block)                     -
-- Balance rule (his): no batch item knocks a 0% player off a start pillar from the middle (emulator 0% travel <= ~17 studs; the pillar's
-- middle-to-edge is ~25). At ~100% the strong ones do.
-- Every knock goes through _G.SOPItemsNov9.hit -> ItemHandler.pushItem, where the damage-% helper (CombatUtil.dmgHit) multiplies it and
-- adds % (no new knock maths here). The Mirror uses push()'s own parry hook (SOPParryUntil), the Metal Box its knock-resist hook
-- (SOPKnockResist). Plugs into LabItemsServer HANDLERS (ItemHandler's gating runs first: round / GO! / frozen / rate limit). Bots use
-- them too (ExtraDefs_Nov10B bot.use). Effects ride ReplicatedStorage.B1ItemsFX (PillarItemsB1Client). Locked scripts untouched.
-- SWITCH: ReplicatedStorage.ItemsBatch1Nov10 (false = SOPItemsBatch1Switch takes the 12 Tools out of the pool; these handlers then idle).
local task = (function() local ok, W = pcall(function() return require(game:GetService("ServerScriptService"):WaitForChild("SOPWorldClock", 10)) end) return ok and type(W) == "table" and W.task or task end)()
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local Phase1 = nil
pcall(function() Phase1 = require(RS:WaitForChild("ItemSystem"):WaitForChild("ItemPhase1", 5)) end)

local Lab, N9
for _ = 1, 900 do
	Lab, N9 = _G.SOPLabItems, _G.SOPItemsNov9
	if Lab and Lab.HANDLERS and Lab.consume and Lab.setCd and N9 and N9.hit and N9.pillars then break end
	task.wait(0.1)
end
if not (Lab and Lab.HANDLERS and N9 and N9.hit) then warn("[B1Items] LabItemsServer / Nov9 items not running; batch 1 inert") return nil end
local CombatUtil = require(SSS:WaitForChild("CombatUtil"))
local KnockTag = nil
pcall(function() KnockTag = require(SSS:WaitForChild("KnockTag", 5)) end)

local fxEv = RS:FindFirstChild("B1ItemsFX")
if not fxEv then fxEv = Instance.new("RemoteEvent") fxEv.Name = "B1ItemsFX" fxEv.Parent = RS end
local B1 = { version = 1, stats = { uses = {}, hits = {}, misses = 0, refused = 0, reflects = 0, swaps = 0 } }
_G.SOPItemsB1 = B1
local function now() return os.clock() end
-- ITEM REHAUL Nov 11 switch (ReplicatedStorage.ItemRehaulNov11; false = v1014's items exactly, balance-wise)
local function rh() local v = RS:FindFirstChild("ItemRehaulNov11") return v ~= nil and v.Value == true end
B1.rh = rh
local function fxAll(...) fxEv:FireAllClients(...) end
local function fxTo(p, ...) if p then fxEv:FireClient(p, ...) end end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude > 0.05 then return f.Unit end return fb or Vector3.new(0, 0, -1) end
local function finite(v)
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z and math.abs(v.X) < 1e6 and math.abs(v.Y) < 1e6 and math.abs(v.Z) < 1e6
end
local function isUse(a) return a.phase == "release" or a.phase == "swing" or a.phase == "use" end
local function log(s) print("[B1] " .. s) end
local function who(char, player) return player and player.Name or (char and char.Name) or "?" end
local function folder()
	local f = Workspace:FindFirstChild("B1Items")
	if not f then f = Instance.new("Folder") f.Name = "B1Items" f.Parent = Workspace end
	return f
end
local function refuse(player, text)
	B1.stats.refused += 1
	fxTo(player, "b1refuse", text)
	return false
end
local function spend(char, def, player, tool, delay)
	Lab.setCd(char, def.id, def.lab.cooldown or def.cooldown or 0.8, player)
	if tool and tool.Parent then Lab.consume(tool, def, delay or 0.4) end -- (a tool already gone, e.g. dropped during a wind-up: nothing to spend)
	B1.stats.uses[def.id] = (B1.stats.uses[def.id] or 0) + 1
end
local function softCd(char, def, player, t) Lab.setCd(char, def.id, t or 0.4, player) end
local function hit(e, dir, power, lift, knocker, ownerId, id, kind)
	local ok = N9.hit(e, dir, power, lift, knocker, ownerId, id, kind)
	if ok then B1.stats.hits[id] = (B1.stats.hits[id] or 0) + 1 end
	return ok
end
B1.hit = hit
local function aimOf(char, root, a)
	local head = char:FindFirstChild("Head")
	local hp = head and head.Position or (root.Position + Vector3.new(0, 1.5, 0))
	local dir = (finite(a.dir) and a.dir.Magnitude > 0.3) and a.dir.Unit or root.CFrame.LookVector
	local origin = (finite(a.origin) and (a.origin - hp).Magnitude < 140) and a.origin or hp
	return origin, dir, hp
end
local function standH(char, root)
	local hum = char:FindFirstChildOfClass("Humanoid")
	local ok, h = pcall(function()
		if hum.RigType == Enum.HumanoidRigType.R6 then return 3 end
		return hum.HipHeight + root.Size.Y / 2
	end)
	return (ok and type(h) == "number" and h > 0.8 and h < 20) and h or 3
end
local function rayExcl()
	local prm = RaycastParams.new()
	prm.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { folder() }
	for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(ex, pl.Character) end end
	for _, n in ipairs({ "Bots", "LabFX", "MovementItems", "Nov9Items" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	prm.FilterDescendantsInstances = ex
	return prm
end
B1.rayExcl = rayExcl
-- whoever is in front: within reach (flat), |dy| < 8, in a wide cone of the aim OR the body's facing; nearest first
local function inFront(char, root, look, reach, dotMin)
	local body = unitFlat(root.CFrame.LookVector, look)
	local e, bd = nil, math.huge
	for _, x in ipairs(CombatUtil.getTargets(char)) do
		local v = x.root.Position - root.Position
		local f = flat(v)
		local dd = f.Magnitude
		local dot = dd > 0.5 and math.max(f.Unit:Dot(look), f.Unit:Dot(body)) or 1
		if dd <= reach and math.abs(v.Y) < 8 and dot >= dotMin and dd < bd then e, bd = x, dd end
	end
	return e
end
-- the rival nearest the aim ray, in sight
local function aimTarget(char, origin, dir, range, assist)
	local best, bs = nil, math.huge
	for _, e in ipairs(CombatUtil.getTargets(char)) do
		local v = e.root.Position - origin
		local along = v:Dot(dir)
		if along > 2 and along < range then
			local perp = (v - dir * along).Magnitude
			if perp <= 3.5 + along * (assist or 0.06) then
				local s = perp / math.max(along, 1) + along * 0.0015
				if s < bs then
					local r = Workspace:Raycast(origin, v, rayExcl())
					if not r then best, bs = e, s end
				end
			end
		end
	end
	return best
end
local function waterY()
	local PX = _G.SOPPillarExtras
	if PX and PX.waterY then local ok, y = pcall(PX.waterY) if ok and type(y) == "number" then return y end end
	return 0
end

local Hn = {}
-- ===================== 1. PILLOW (and the shared melee) =====================
local function melee(char, root, def, a, knocker, ownerId, player, tool, kind)
	local L = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir, unitFlat(root.CFrame.LookVector))
	local e = inFront(char, root, look, L.reach, L.dot or 0.3)
	if not e then
		softCd(char, def, player, L.cooldown or 0.4)
		B1.stats.misses += 1
		fxAll("b1swing", def.id, char, look, nil)
		return true
	end
	local windup = L.windup or 0.06
	fxAll("b1swing", def.id, char, look, e.model)
	-- Nov 11 (code-review finding, reproduced in the emulator): the hit used to land on whoever was in front at the CLICK, wherever they
	-- were at impact (a rival 20 studs away by then still got bonked). Now the swing lands on whoever is ACTUALLY in front when it
	-- connects (same reach + a little slack, same cone), from the swinger's position at that moment; nobody there = a miss.
	-- A miss keeps the item: the use is spent only when the hit really lands.
	if windup <= 0.1 then
		spend(char, def, player, tool, 0.35)
		task.delay(windup, function()
			if not (char.Parent and root.Parent) then return end
			local now2 = inFront(char, root, look, L.reach + 1.5, (L.dot or 0.3) - 0.1) or nil
			local tgt = now2
			if tgt and tgt.root.Parent then
				local to = unitFlat(tgt.root.Position - root.Position, look)
				local hd = (to + look).Magnitude > 0.1 and (to + look).Unit or look
				hit(tgt, hd, L.power, L.lift, knocker, ownerId, def.id, kind)
			else
				B1.stats.misses += 1
			end
		end)
		return true
	end
	softCd(char, def, player, windup + 0.15)
	task.delay(windup, function()
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not (char.Parent and root.Parent and hum and hum.Health > 0) then return end
		-- the swing still points where it was aimed at the click (inFront also accepts the body's facing)
		local aim2 = look
		local tgt = inFront(char, root, aim2, L.reach + 1.5, (L.dot or 0.3) - 0.1)
		if not (tgt and tgt.root.Parent) then
			B1.stats.misses += 1
			softCd(char, def, player, L.cooldown or 0.4)
			fxAll("b1swingMiss", def.id, char, aim2)
			return
		end
		spend(char, def, player, tool, 0.05)
		local to = unitFlat(tgt.root.Position - root.Position, aim2)
		local hd = (to + aim2).Magnitude > 0.1 and (to + aim2).Unit or aim2
		hit(tgt, hd, L.power, L.lift, knocker, ownerId, def.id, kind)
	end)
	return true
end
function Hn.b1_pillow(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	return melee(char, root, def, a, knocker, ownerId, player, tool, "pillow")
end
-- ===================== 4. SQUEAKY HAMMER (a wind-up, then the same melee) =====================
function Hn.b1_hammer(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	return melee(char, root, def, a, knocker, ownerId, player, tool, "hammer")
end

-- ===================== 2. SNOWBALLS / thrown balls =====================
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

local function throwBall(char, root, def, a, knocker, ownerId, onHit)
	local L = def.lab
	local origin, dir, hp = aimOf(char, root, a)
	local aimPt = origin + dir * L.range
	local r = Workspace:Raycast(origin, dir * (L.range + 40), rayExcl())
	if r then aimPt = r.Position end
	local start = hp + unitFlat(dir) * 2
	local v = aimPt - start
	if v.Magnitude < 1 then v = dir end
	local G = L.grav or 30
	local dist = v.Magnitude
	local T = math.max(dist / L.speed, 0.05)
	-- aim so the arc lands on the aim point (gravity compensated), never slower than the base speed
	local vel = v / T + Vector3.new(0, 0.5 * G * T, 0)
	shotN += 1
	local id = shotN
	local maxT = math.min(L.range / L.speed + 0.6, 2.5)
	fxAll("b1ball", def.id, id, char, start, vel, G, maxT)
	local t0 = now()
	local last = start
	local prm = rayExcl()
	local cn
	cn = flightStep(function()
		local t = now() - t0
		local p = start + vel * t - Vector3.new(0, 0.5 * G * t * t, 0)
		local seg = p - last
		local wall = seg.Magnitude > 0.01 and Workspace:Raycast(last, seg, prm)
		-- Nov 11 (code-review finding, reproduced): the ball used to count a rival within its radius even when a wall / fort / pillar
		-- stood between them in the same step. Now a rival only counts if the ball gets to them BEFORE any wall on this step, and
		-- nothing solid is between the ball and their body (cover works: hide behind a Pop-Up Fort or a pillar).
		local wallS = 2
		if wall then wallS = (wall.Position - last).Magnitude / math.max(seg.Magnitude, 1e-3) end
		local found, foundS = nil, math.huge
		for _, e in ipairs(CombatUtil.getTargets(char)) do
			local c = e.root.Position
			local ab = seg
			local s = ab.Magnitude > 0.01 and math.clamp((c - last):Dot(ab) / ab:Dot(ab), 0, 1) or 1
			local q = last + ab * s
			if (q - c).Magnitude <= L.radius and s <= wallS and s < foundS then
				local toBody = c - q
				local blocked = toBody.Magnitude > 0.3 and Workspace:Raycast(q, toBody, prm)
				if not blocked then found, foundS = e, s end
			end
		end
		local prevP = last
		last = p
		if found then
			cn:Disconnect()
			fxAll("b1ballEnd", def.id, id, found.root.Position, found.model)
			onHit(found, unitFlat(p - prevP, unitFlat(dir)))
		elseif wall or t >= maxT or p.Y < waterY() - 4 then
			cn:Disconnect()
			B1.stats.misses += 1
			fxAll("b1ballEnd", def.id, id, wall and wall.Position or p, nil)
		end
	end)
end
function Hn.b1_snow(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	spend(char, def, player, tool, 0.35)
	throwBall(char, root, def, a, knocker, ownerId, function(e, d)
		hit(e, d, L.power, L.lift, knocker, ownerId, def.id, "snow")
	end)
	return true
end

-- ===================== 3. BOOMERANG =====================
-- the path (s = t / T in 0..1): straight out along the aim, a curl to one side at the far end, and back the same way to where it was thrown
local function boomPos(start, f, side, out, s)
	local k = math.sin(math.pi * s)
	return start + f * (out * k) + side * (out * 0.18 * k * k)
end
B1.boomPos = boomPos
function Hn.b1_boom(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local _, dir, hp = aimOf(char, root, a)
	local f = unitFlat(dir, unitFlat(root.CFrame.LookVector))
	local side = Vector3.new(-f.Z, 0, f.X)
	local start = hp + f * 1.5 - Vector3.new(0, 0.6, 0)
	-- a bot aims at its target; it flies a little lower so it meets bodies on the next pillar too
	local dy = math.clamp(dir.Y, -0.35, 0.35) * L.out
	spend(char, def, player, tool, 0.4)
	shotN += 1
	local id = shotN
	fxAll("b1boom", id, char, start, f, side, L.out, L.time, dy)
	local t0 = now()
	local hitOut, hitBack = {}, {}
	local cn
	cn = flightStep(function()
		local t = now() - t0
		local s = math.clamp(t / L.time, 0, 1)
		local p = boomPos(start, f, side, L.out, s) + Vector3.new(0, dy * math.sin(math.pi * s), 0)
		local seen = s < 0.5 and hitOut or hitBack
		for _, e in ipairs(CombatUtil.getTargets(char)) do
			if not seen[e.model] and (e.root.Position - p).Magnitude <= L.radius then
				seen[e.model] = true
				local travel = boomPos(start, f, side, L.out, math.min(s + 0.03, 1)) - boomPos(start, f, side, L.out, s)
				local d = unitFlat(travel, f)
				d = unitFlat(d + unitFlat(e.root.Position - p, d) * 0.6, d)
				-- Phase 1 tune splits the legs (outPower / backPower). Missing fields keep the single L.power.
				local leg = (Phase1 and Phase1.boomerangPower(L, s)) or L.power
				hit(e, d, leg, L.lift, knocker, ownerId, def.id, "boom")
			end
		end
		if s >= 1 or not char.Parent then
			cn:Disconnect()
			fxAll("b1boomEnd", id)
		end
	end)
	return true
end

-- ===================== 5. CONFETTI POPPER =====================
function Hn.b1_popper(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir, unitFlat(root.CFrame.LookVector))
	spend(char, def, player, tool, 0.35)
	fxAll("b1pop", char, root.Position, look, L.range)
	local n = 0
	for _, e in ipairs(CombatUtil.getTargets(char)) do
		local v = e.root.Position - root.Position
		local fv = flat(v)
		local dd = fv.Magnitude
		if dd <= L.range and math.abs(v.Y) < 9 and (dd < 2.5 or fv.Unit:Dot(look) >= L.dot) then
			local k = 1 - 0.25 * math.clamp(dd / L.range, 0, 1)
			if hit(e, unitFlat(fv + look * 4, look), L.power * k, L.lift, knocker, ownerId, def.id, "pop") then n += 1 end
		end
	end
	if n == 0 then B1.stats.misses += 1 end
	return true
end

-- ===================== 6. SPINNER =====================
local spinners = {} -- list of { pl = pillar, t0, life, period, a0, owner, char, def, last = {} }
local function spinAngle(s, t) return s.a0 + (t / s.period) * math.pi * 2 end
function Hn.b1_spin(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local origin, dir = aimOf(char, root, a)
	local under = N9.pillarUnder(root.Position, 2)
	local target
	local r = Workspace:Raycast(origin, dir * (L.range + 40), rayExcl())
	if r then target = N9.pillarUnder(r.Position + Vector3.new(0, 0.5, 0), 3) end
	if not target then target = N9.facingPillar(root.Position, dir, L.range, under) end
	if not target then target = under end
	if not target then softCd(char, def, player, 0.4) return refuse(player, "Aim at a pillar!") end
	for _, s in ipairs(spinners) do
		if s.pl.model == target.model then softCd(char, def, player, 0.4) return refuse(player, "That pillar already has one!") end
	end
	spend(char, def, player, tool, 0.4)
	local s = { pl = target, t0 = now(), life = L.life, period = L.period, a0 = math.random() * math.pi * 2, owner = char, knocker = knocker,
		ownerId = ownerId, def = def, last = setmetatable({}, { __mode = "k" }) }
	-- Nov 11 (code-review finding, reproduced): the sweep used the pillar's centre from the moment it was placed, so on a pillar that
	-- slid (Closing Pillars) or sank it swept empty air. Now it follows the pillar's top part every step (and ends if it goes under).
	local cap = target.model:FindFirstChild("capital_geom") or target.model:FindFirstChild("capital_geom", true)
	if cap and cap:IsA("BasePart") then s.cap = cap s.topOff = target.center - cap.Position end
	table.insert(spinners, s)
	fxAll("b1spin", target.model, target.center, target.r, s.a0, s.period, s.life, Workspace:GetServerTimeNow())
	log("spinner on " .. target.model.Name .. " by " .. who(char, player))
	return true
end
local function stepSpinners()
	if #spinners == 0 then return end
	local t = now()
	local list = nil
	for i = #spinners, 1, -1 do
		local s = spinners[i]
		local age = t - s.t0
		local c0 = s.cap and s.cap.Parent and (s.cap.Position + s.topOff) or s.pl.center
		if age > s.life or not s.pl.model.Parent or c0.Y < waterY() + 0.3 then
			table.remove(spinners, i)
			if age <= s.life then fxAll("b1spinEnd", s.pl.model) end
		else
			list = list or CombatUtil.getTargets(nil)
			local ang = spinAngle(s, age)
			local bar = Vector3.new(math.cos(ang), 0, math.sin(ang))
			local spinDir = Vector3.new(-math.sin(ang), 0, math.cos(ang)) -- which way the bar is moving
			local c, R = c0, s.pl.r
			for _, e in ipairs(list) do
				if e.model ~= s.owner then
					local v = e.root.Position - c
					local fv = flat(v)
					local along = fv:Dot(bar)
					local perp = (fv - bar * along).Magnitude
					local h = v.Y - standH(e.model, e.root)
					-- on this top, against the bar (it is 3 studs tall: a jump clears it), not hit by it in the last 0.8 s
					if math.abs(along) <= R + 0.5 and perp <= 2.2 and h > -2.5 and h < 2.2 and (s.last[e.model] or 0) < t - 0.8 then
						s.last[e.model] = t
						local side = (fv:Dot(spinDir) >= 0) and 1 or -1
						local out = unitFlat(fv, spinDir)
						hit(e, unitFlat(spinDir * side * 1.0 + out * 0.6, out), s.def.lab.power, s.def.lab.lift, s.knocker, s.ownerId, s.def.id, "spin")
					end
				end
			end
		end
	end
end

-- ===================== 7. JACK-IN-THE-BOX =====================
local boxes = {} -- [model] = { at, armAt, untilT, owner, knocker, ownerId, def }
local C = Color3.fromRGB
local function mk(cls, props, parent)
	local p = Instance.new(cls)
	if p:IsA("BasePart") then
		p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = true
		p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	end
	for k, v in pairs(props) do p[k] = v end
	p.Parent = parent
	return p
end
local function buildBox(at, look)
	local m = Instance.new("Model")
	m.Name = "B1JackBox"
	local cf = CFrame.lookAt(at, at + look)
	local S = 2.6
	mk("Part", { Name = "Box", Size = Vector3.new(S, S, S), CFrame = cf * CFrame.new(0, S / 2, 0), Color = C(255, 255, 255), Material = Enum.Material.SmoothPlastic }, m)
	for i, off in ipairs({ Vector3.new(0, S / 2, -S / 2 - 0.02), Vector3.new(0, S / 2, S / 2 + 0.02) }) do
		mk("Part", { Name = "Stripe" .. i, Size = Vector3.new(S * 0.32, S + 0.04, 0.06), CFrame = cf * CFrame.new(off), Color = C(61, 139, 255), Material = Enum.Material.SmoothPlastic }, m)
	end
	for i, off in ipairs({ Vector3.new(-S / 2 - 0.02, S / 2, 0), Vector3.new(S / 2 + 0.02, S / 2, 0) }) do
		mk("Part", { Name = "Side" .. i, Size = Vector3.new(0.06, S + 0.04, S * 0.32), CFrame = cf * CFrame.new(off), Color = C(255, 77, 109), Material = Enum.Material.SmoothPlastic }, m)
	end
	mk("Part", { Name = "Lid", Size = Vector3.new(S + 0.3, 0.32, S + 0.3), CFrame = cf * CFrame.new(0, S + 0.16, 0), Color = C(245, 183, 59), Material = Enum.Material.SmoothPlastic }, m)
	mk("Part", { Name = "Knob", Shape = Enum.PartType.Ball, Size = Vector3.new(0.6, 0.6, 0.6), CFrame = cf * CFrame.new(0, S + 0.55, 0), Color = C(30, 42, 74), Material = Enum.Material.SmoothPlastic }, m)
	mk("Part", { Name = "Crank", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.9, 0.22, 0.22), CFrame = cf * CFrame.new(S / 2 + 0.45, S * 0.55, 0), Color = C(245, 183, 59), Material = Enum.Material.Metal }, m)
	mk("Part", { Name = "CrankKnob", Shape = Enum.PartType.Ball, Size = Vector3.new(0.42, 0.42, 0.42), CFrame = cf * CFrame.new(S / 2 + 0.9, S * 0.55 + 0.3, 0), Color = C(255, 77, 109), Material = Enum.Material.SmoothPlastic }, m)
	m.PrimaryPart = m:FindFirstChild("Box")
	m.Parent = folder()
	return m
end
function Hn.b1_jack(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir, unitFlat(root.CFrame.LookVector))
	local prm = rayExcl()
	local spot, under = nil, nil
	for _, k in ipairs({ L.ahead, L.ahead * 0.5, 0 }) do
		local g = Workspace:Raycast(root.Position + look * k + Vector3.new(0, 2, 0), Vector3.new(0, -14, 0), prm)
		if g and g.Position.Y > waterY() + 1 and g.Normal.Y > 0.6 then spot, under = g.Position, g.Instance break end
	end
	if not spot then softCd(char, def, player, 0.4) return refuse(player, "Stand on a pillar to set it!") end
	spend(char, def, player, tool, 0.4)
	local m = buildBox(spot, -look)
	m:SetAttribute("Owner", ownerId)
	boxes[m] = { at = spot, armAt = now() + L.arm, untilT = now() + L.life, owner = char, knocker = knocker, ownerId = ownerId, def = def }
	-- Nov 11 (code-review finding, reproduced): the box stayed where it was set even when its pillar slid (Closing Pillars) or sank.
	-- Now it rides the part it was set on: every step it keeps the same offset from that part; a pillar top that goes under the
	-- water takes the box with it (it is cleared).
	if typeof(under) == "Instance" and under:IsA("BasePart") then
		local b = boxes[m]
		b.anchor = under
		b.anchorCF = under.CFrame
		b.rel = {}
		for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then b.rel[p] = under.CFrame:ToObjectSpace(p.CFrame) end end
		b.atRel = under.CFrame:PointToObjectSpace(spot)
	end
	fxAll("b1jackSet", m, spot)
	log("jack-in-the-box set by " .. who(char, player))
	return true
end
local function stepBoxes()
	if next(boxes) == nil then return end
	local t = now()
	local list = nil
	for m, b in pairs(boxes) do
		if not m.Parent or t > b.untilT then
			boxes[m] = nil
			if m.Parent then fxAll("b1jackGone", m, b.at) Debris:AddItem(m, 0.3) end
		elseif b.anchor and (not b.anchor.Parent or (b.at.Y < waterY() + 0.3)) then
			-- its pillar is gone or under the water: the box goes too
			boxes[m] = nil
			fxAll("b1jackGone", m, b.at)
			Debris:AddItem(m, 0.3)
		elseif t >= b.armAt or b.anchor then
			if b.anchor then
				local cf = b.anchor.CFrame
				if (cf.Position - b.anchorCF.Position).Magnitude > 0.01 or cf.LookVector:Dot(b.anchorCF.LookVector) < 0.99999 then
					b.anchorCF = cf
					for p, rel in pairs(b.rel) do if p.Parent then p.CFrame = cf:ToWorldSpace(rel) end end
					b.at = cf:PointToWorldSpace(b.atRel)
				end
			end
			if t < b.armAt then continue end
			list = list or CombatUtil.getTargets(nil)
			-- (the box rides its pillar top: if the top moved, the box moves with the part under it)
			local box = m:FindFirstChild("Box")
			local at = b.at or (box and (box.Position - Vector3.new(0, box.Size.Y / 2, 0)))
			local victim = nil
			for _, e in ipairs(list) do
				if e.model ~= b.owner then
					local v = e.root.Position - at
					if flat(v).Magnitude <= b.def.lab.trigger and v.Y > -3 and v.Y < 9 then victim = e break end
				end
			end
			if victim then
				boxes[m] = nil
				fxAll("b1jackPop", m, at, victim.model)
				local d = unitFlat(victim.root.Position - at, unitFlat(victim.root.CFrame.LookVector))
				task.delay(0.12, function()
					if victim.root.Parent then hit(victim, d, b.def.lab.power, b.def.lab.lift, b.knocker, b.ownerId, b.def.id, "jack") end
				end)
				Debris:AddItem(m, 1.2)
			end
		end
	end
end

-- ===================== 8. LIGHTNING =====================
function Hn.b1_bolt(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local list = {}
	for _, e in ipairs(CombatUtil.getTargets(char)) do
		if (e.root.Position - root.Position).Magnitude <= L.range then table.insert(list, e) end
	end
	if #list == 0 then softCd(char, def, player, 0.4) return refuse(player, "Nobody to zap!") end
	spend(char, def, player, tool, 0.4)
	local models = {}
	for _, e in ipairs(list) do table.insert(models, e.model) end
	-- Nov 11 rework (readable counterplay): a longer warning ring under everyone (0.55 -> 0.95 s, "JUMP!" over your own head),
	-- and anyone in the AIR when it strikes dodges it. Mario Kart's lightning with a Smash-style dodge.
	local dly = rh() and 0.95 or L.delay
	fxAll("b1boltWarn", char, models, dly, rh())
	local from = root.Position
	task.delay(dly, function()
		local hitM = {}
		for _, e in ipairs(list) do
			if e.root.Parent and e.hum.Health > 0 then
				local air = false
				if rh() then
					pcall(function() air = e.hum.FloorMaterial == Enum.Material.Air end)
					if air then pcall(function() if e.hum:GetState() == Enum.HumanoidStateType.Seated then air = false end end) end
				end
				if air then
					fxAll("b1boltDodge", e.model)
				else
					local d = unitFlat(e.root.Position - from, Vector3.new(math.random() - 0.5, 0, math.random() - 0.5).Unit)
					hit(e, d, L.power, L.lift, knocker, ownerId, def.id, "bolt")
					table.insert(hitM, e.model)
				end
			end
		end
		fxAll("b1bolt", char, rh() and hitM or models)
	end)
	log(("lightning by %s: %d zapped"):format(who(char, player), #list))
	return true
end

-- ===================== 9. MIRROR (push()'s parry hook: the hit is cancelled and the hitter is blasted away) =====================
local mirrorTok = setmetatable({}, { __mode = "k" })
local mirrorInfo = setmetatable({}, { __mode = "k" })
function Hn.b1_mirror(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	if (char:GetAttribute("SOPParryUntil") or 0) > now() then softCd(char, def, player, 0.4) return refuse(player, "Already up!") end
	spend(char, def, player, tool, 0.4)
	local token = {}
	mirrorTok[char] = token
	-- push()'s own blow-back is set to nothing; the Mirror's onParry below does the real bounce through N9.hit (the damage % helper),
	-- so the hitter gets the % and the Pow like any item hit
	char:SetAttribute("SOPParryKnock", 0)
	char:SetAttribute("SOPParryLift", 0)
	char:SetAttribute("SOPParryUntil", now() + L.time)
	char:SetAttribute("B1MirrorUntil", now() + L.time)
	mirrorInfo[char] = { knock = L.knock, lift = L.lift, knocker = knocker, ownerId = ownerId, id = def.id }
	fxAll("b1mirror", char, L.time)
	task.delay(L.time + 0.05, function()
		if mirrorTok[char] == token and char.Parent then
			char:SetAttribute("SOPParryUntil", nil)
			char:SetAttribute("B1MirrorUntil", nil)
			mirrorTok[char] = nil
			mirrorInfo[char] = nil
		end
	end)
	return true
end
-- ItemHandler calls ih.onParry(model, attacker, attackerPos) on every parried hit; LabItemsServer installs Lab.onParry there (Wind
-- Sword's effect). A Mirror parry gets the Mirror's effect instead; everything else goes on to the original.
task.spawn(function()
	for _ = 1, 3000 do
		local ih = _G.SOPItemHandler
		local prevFn = ih and ih.onParry
		if prevFn and not (B1.parryWrap and prevFn == B1.parryWrap) then
			B1.parryWrap = function(model, attacker, attackerPos)
				if typeof(model) == "Instance" and (model:GetAttribute("B1MirrorUntil") or 0) > now() then
					if B1._reflecting then return end -- two Mirrors facing each other: one bounce, no ping-pong
					B1.stats.reflects += 1
					local r = model:FindFirstChild("HumanoidRootPart")
					fxAll("b1reflect", model, r and r.Position or attackerPos, attacker, attackerPos)
					local mi = mirrorInfo[model]
					local kr = typeof(attacker) == "Instance" and attacker:IsA("Model") and attacker ~= model and attacker:FindFirstChild("HumanoidRootPart")
					if mi and kr and r then
						local away = flat(kr.Position - r.Position)
						if away.Magnitude < 0.1 then away = flat(-r.CFrame.LookVector) end
						if away.Magnitude < 0.1 then away = Vector3.new(1, 0, 0) end
						B1._reflecting = true
						pcall(hit, { model = attacker, root = kr, hum = attacker:FindFirstChildOfClass("Humanoid") }, away.Unit, mi.knock, mi.lift, mi.knocker, mi.ownerId, mi.id, "mirror")
						B1._reflecting = false
					end
					return
				end
				return prevFn(model, attacker, attackerPos)
			end
			ih.onParry = B1.parryWrap
			return
		end
		task.wait(0.2)
	end
end)

-- ===================== 10. METAL BOX (push()'s knock-resist hook) =====================
local metalTok = setmetatable({}, { __mode = "k" })
function Hn.b1_metal(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	spend(char, def, player, tool, 0.4)
	local token = {}
	metalTok[char] = token
	char:SetAttribute("SOPKnockResist", L.resist)
	char:SetAttribute("SOPKnockResistUntil", now() + L.time)
	char:SetAttribute("B1MetalUntil", Workspace:GetServerTimeNow() + L.time)
	fxAll("b1metal", char, L.time)
	task.delay(L.time + 0.05, function()
		if metalTok[char] == token and char.Parent then
			char:SetAttribute("SOPKnockResist", nil)
			char:SetAttribute("SOPKnockResistUntil", nil)
			char:SetAttribute("B1MetalUntil", nil)
			metalTok[char] = nil
		end
	end)
	return true
end

-- ===================== 11. SUPER STAR =====================
local starTok = setmetatable({}, { __mode = "k" })
local stars = {} -- [char] = { untilT, knocker, ownerId, def, last = {} }
function Hn.b1_star(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	spend(char, def, player, tool, 0.4)
	local ff = nil
	pcall(function() ff = CombatUtil.addShield(char, L.time) end)
	ff = char:FindFirstChild(CombatUtil.SHIELD_NAME)
	if ff and ff:IsA("ForceField") then ff.Visible = false ff:SetAttribute("B1Star", true) end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		-- no duration on the mod itself: the Star takes its own speed back (only if no newer Star is on), so a fighter who is gone
		-- by then is just skipped
		local tok = {}
		starTok[char] = tok
		pcall(CombatUtil.setMod, hum, "b1_star", { mult = L.speed }, nil)
		task.delay(L.time, function()
			if starTok[char] == tok then starTok[char] = nil pcall(CombatUtil.clearMod, hum, "b1_star") end
		end)
	end
	stars[char] = { untilT = now() + L.time, knocker = knocker, ownerId = ownerId, def = def, last = setmetatable({}, { __mode = "k" }) }
	char:SetAttribute("B1StarUntil", Workspace:GetServerTimeNow() + L.time)
	fxAll("b1star", char, L.time)
	task.delay(L.time + 0.05, function() if char.Parent and stars[char] == nil then char:SetAttribute("B1StarUntil", nil) end end)
	return true
end
local function stepStars()
	if next(stars) == nil then return end
	local t = now()
	local list = nil
	for ch, s in pairs(stars) do
		local r = ch:FindFirstChild("HumanoidRootPart")
		local hum = ch:FindFirstChildOfClass("Humanoid")
		if not (r and ch.Parent and hum and hum.Health > 0) or t > s.untilT then
			stars[ch] = nil
			pcall(function() ch:SetAttribute("B1StarUntil", nil) end)
		else
			list = list or CombatUtil.getTargets(nil)
			local L = s.def.lab
			for _, e in ipairs(list) do
				if e.model ~= ch and (s.last[e.model] or 0) < t - L.again then
					local v = e.root.Position - r.Position
					if flat(v).Magnitude <= L.radius and math.abs(v.Y) < 6 then
						s.last[e.model] = t
						hit(e, unitFlat(v, unitFlat(r.CFrame.LookVector)), L.power, L.lift, s.knocker, s.ownerId, s.def.id, "star")
					end
				end
			end
		end
	end
end

-- ===================== 12. SWAP =====================
local SwapRule = require(RS:WaitForChild("ItemSystem"):WaitForChild("B1SwapRule"))
B1.SwapRule = SwapRule
function Hn.b1_swap(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local origin, dir = aimOf(char, root, a)
	-- Nov 11 (code-review finding, reproduced): the holder's preview used a looser rule than this server check. Both now use ONE
	-- rule (RS.ItemSystem.B1SwapRule): range, line of sight, shield, water. The ring you see is who you get.
	local prm = rayExcl()
	local list = CombatUtil.getTargets(char)
	local e, why, cand = SwapRule.pick(origin, dir, L.range, { list = list, assist = isBot and 0.12 or 0.06, waterY = waterY(), myY = root.Position.Y,
		raycast = function(o, v) return Workspace:Raycast(o, v, prm) end })
	if not e then
		softCd(char, def, player, 0.4)
		if why == "shielded" and cand then
			fxAll("b1swapBlock", cand.model, cand.root.Position)
			return refuse(player, "They're shielded!")
		elseif why == "water" then
			return refuse(player, "Not over the water!")
		end
		B1.stats.misses += 1
		fxAll("b1swapMiss", char, origin, dir)
		return refuse(player, "Aim at a player!")
	end
	e = { model = e.model, root = e.root, hum = e.model:FindFirstChildOfClass("Humanoid") }
	spend(char, def, player, tool, 0.3)
	local myFeet = root.Position - Vector3.new(0, standH(char, root), 0)
	local theirFeet = e.root.Position - Vector3.new(0, standH(e.model, e.root), 0)
	fxAll("b1swapGo", char, e.model, root.Position, e.root.Position)
 local deferredSwapTargetPlayer=Players:GetPlayerFromCharacter(e.model)
	task.delay(0.12, function()
  if deferredItemGuardOn()then
   local otherPlayer=deferredSwapTargetPlayer
   if not deferredItemActorActive(char,root,player)or not deferredItemActorActive(e.model,e.root,otherPlayer)then return end
  elseif not(root.Parent and e.root.Parent)then return end
		local myLook = unitFlat(root.CFrame.LookVector)
		local thLook = unitFlat(e.root.CFrame.LookVector)
		local myTo = theirFeet + Vector3.new(0, standH(char, root) + 0.2, 0)
		local thTo = myFeet + Vector3.new(0, standH(e.model, e.root) + 0.2, 0)
		pcall(function() root.CFrame = CFrame.lookAt(myTo, myTo + myLook) root.AssemblyLinearVelocity = Vector3.zero end)
		pcall(function() e.root.CFrame = CFrame.lookAt(thTo, thTo + thLook) e.root.AssemblyLinearVelocity = Vector3.zero end)
		char:SetAttribute("LastTeleport", os.clock())
		e.model:SetAttribute("LastTeleport", os.clock())
		-- they fall off your edge: you get the knockout
		if KnockTag and knocker then pcall(function() KnockTag:tag(e.model, knocker) end) end
		B1.stats.swaps += 1
		fxAll("b1swapped", char, e.model, myTo, thTo)
	end)
	return true
end

for k, fn in pairs(Hn) do
	Lab.HANDLERS[k] = function(...)
		local ok, res = pcall(fn, ...)
		if not ok then warn("[B1] " .. k .. ": " .. tostring(res)) return false end
		return res
	end
end
B1.HANDLERS = Hn
B1.spinners, B1.boxes, B1.stars = spinners, boxes, stars
RunService.Heartbeat:Connect(function()
	local ok, err = pcall(stepSpinners)
	if not ok then warn("[B1] spinners: " .. tostring(err)) end
	ok, err = pcall(stepBoxes)
	if not ok then warn("[B1] boxes: " .. tostring(err)) end
	ok, err = pcall(stepStars)
	if not ok then warn("[B1] stars: " .. tostring(err)) end
end)
-- a new round: clear left-over boxes / spinners / stars
local rse = SSS:FindFirstChild("RoundStateEvent") or SSS:WaitForChild("RoundStateEvent", 10)
if rse then
	rse.Event:Connect(function(state)
		if state == "Intermission" or state == "RoundStart" then
            clearFlights()
			local f = Workspace:FindFirstChild("B1Items")
			if f then f:ClearAllChildren() end
			table.clear(boxes)
			table.clear(spinners)
			table.clear(stars)
			fxAll("b1clear")
		end
	end)
end
log("ready")
return nil
