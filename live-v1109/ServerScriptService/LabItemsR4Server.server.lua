-- LabItemsR4Server (assistant items lab, lane B, round 4, Oct 15 2026): three more lab weapons in the SAME framework as the six.
-- It adds their mechanics to LabItemsServer's handler table (_G.SOPLabItems.HANDLERS), so ItemHandler.perform -> v2Perform ->
-- LabItemsServer.perform runs them exactly like the others: server-authoritative hits, every push through ItemHandler.push
-- (protection, kill credit, the game's own knockback formula), owner never hit (CombatUtil.inRadius leaves the owner out).
--   BUBBLE WAND    a slow wobbly bubble; whoever it touches is trapped, lifted and floated away for 1.5 s, then POP.
--   COMET GAUNTLET leap to the farthest solid ground along your aim (never into the water while ground is ahead) and crash:
--                  a shockwave blasts everyone around the landing spot outward.
--   SPRING GLOVE   a boxing glove on a spring punches along a straight line, up to 16 studs (across the gap), 2 targets max.
local task = (function() local ok, W = pcall(function() return require(game:GetService("ServerScriptService"):WaitForChild("SOPWorldClock", 10)) end) return ok and type(W) == "table" and W.task or task end)() -- v395: Chronos's freeze holds this script's timers (SOPWorldClock)
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CombatUtil = require(SSS:WaitForChild("CombatUtil"))
local KnockTag = nil
pcall(function() KnockTag = require(SSS:WaitForChild("KnockTag", 5)) end)

local Lab = _G.SOPLabItems
for _ = 1, 600 do
	if Lab then break end
	task.wait(0.1)
	Lab = _G.SOPLabItems
end
if not Lab then warn("[LabItemsR4] LabItemsServer is not running; the round 4 lab items stay inert") return nil end

local R4 = { version = 1, stats = { bubbles = 0, traps = 0, pops = 0, leaps = 0, crashes = 0, punches = 0 } }
local function now() return os.clock() end
local function fxAll(...) Lab.fx:FireAllClients(...) end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function finite(v)
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z
		and math.abs(v.X) < 1e6 and math.abs(v.Y) < 1e6 and math.abs(v.Z) < 1e6
end
local onCd, setCd, consume, lookDir, hit = Lab.onCd, Lab.setCd, Lab.consume, Lab.lookDir, Lab.hit

local function rayParams(char)
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { char }
	local bots = Workspace:FindFirstChild("Bots")
	if bots then table.insert(ex, bots) end
	for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(ex, pl.Character) end end
	local fx = Workspace:FindFirstChild("LabFX")
	if fx then table.insert(ex, fx) end
	p.FilterDescendantsInstances = ex
	return p
end
-- the aimed direction with a little up/down allowed (pillars sit at different heights)
local function aimDir(root, a, maxY)
	local look = lookDir(root, a)
	if finite(a.dir) and a.dir.Magnitude > 0.5 then
		local y = math.clamp(a.dir.Unit.Y, -maxY, maxY)
		return (look * math.sqrt(1 - y * y) + Vector3.new(0, y, 0)).Unit, look
	end
	return look, look
end
local function isLabPhase(a) return a.phase == "release" or a.phase == "swing" end

-- ============================================================================================================
-- 1. BUBBLE WAND (a travelling bubble -> trap + float -> pop)
-- ============================================================================================================
local bubbles = {} -- [token] = flying bubble
local trapped = setmetatable({}, { __mode = "k" }) -- [model] = trap
local seq = 0
R4.bubbles, R4.trapped = bubbles, trapped
local function bubbleWand(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if not isLabPhase(a) then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	setCd(char, id, T.cooldown, player)
	Lab.stats.swings += 1
	R4.stats.bubbles += 1
	local dir, look = aimDir(root, a, 0.25)
	seq += 1
	local b = { id = id, T = T, char = char, knocker = knocker, ownerId = ownerId, dir = dir, token = seq,
		pos = root.Position + Vector3.new(0, 1, 0) + look * 2.5, t0 = now() + T.castDelay, travelled = 0 }
	bubbles[seq] = b
	consume(tool, def, T.castDelay + 0.3)
	fxAll("bubbleShot", id, char, b.pos, dir, T.speed, T.range, seq, T.castDelay)
	return true
end
local function releaseTrap(model, tr, pop)
	if trapped[model] ~= tr then return end
	trapped[model] = nil
	if tr.bv.Parent then tr.bv:Destroy() end
	if model.Parent then model:SetAttribute("LabBubbled", nil) end
	local T = tr.b.T
	fxAll("bubblePop", tr.b.id, model, tr.root.Position, tr.b.ownerId)
	if pop and tr.root.Parent then
		R4.stats.pops += 1
		hit(tr.e, tr.drift, T.popKnock, T.popLift, tr.b.knocker, tr.b.ownerId, tr.b.id, "pop")
	end
end
R4.releaseTrap = releaseTrap
local function trap(b, e)
	local T = b.T
	if CombatUtil.isProtected(e.model) then -- a Shield / protection: the bubble bursts on it (block FX + the Shield's meter cost)
		hit(e, flat(b.dir).Magnitude > 0.1 and flat(b.dir).Unit or Vector3.new(0, 0, -1), T.popKnock, T.popLift, b.knocker, b.ownerId, b.id, "pop")
		fxAll("bubbleEnd", b.id, b.token, b.pos, true)
		return
	end
	local root, model = e.root, e.model
	for _, nm in ipairs({ "SOPItemKnock", "LabBubbleBV", "LabLeapBV" }) do
		local o = root:FindFirstChild(nm)
		if o then o:Destroy() end
	end
	if KnockTag and b.knocker then pcall(function() KnockTag:tag(model, b.knocker) end) end
	local drift = flat(b.dir)
	drift = drift.Magnitude > 0.1 and drift.Unit or Vector3.new(0, 0, -1)
	local bv = Instance.new("BodyVelocity")
	bv.Name = "LabBubbleBV"
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.P = 3000
	bv.Velocity = drift * T.drift + Vector3.new(0, T.rise, 0)
	bv.Parent = root
	local tr = { bv = bv, model = model, root = root, e = e, b = b, t0 = now(), drift = drift, risen = false }
	trapped[model] = tr
	model:SetAttribute("LabBubbled", true)
	model:SetAttribute("LastItemHit", now())
	R4.stats.traps += 1
	fxAll("bubbleEnd", b.id, b.token, b.pos, true)
	fxAll("bubbleTrap", b.id, model, T.trapTime, b.token, b.ownerId)
end
function R4.stepBubbles(dt)
	local t = now()
	for tok, b in pairs(bubbles) do
		if t >= b.t0 then
			if not b.char.Parent then
				bubbles[tok] = nil
				fxAll("bubbleEnd", b.id, tok, b.pos, false)
			else
				local step = b.dir * b.T.speed * dt
				local r = Workspace:Raycast(b.pos, step, rayParams(b.char))
				if r then
					bubbles[tok] = nil
					fxAll("bubbleEnd", b.id, tok, r.Position, false)
				else
					b.pos += step
					b.travelled += step.Magnitude
					local best, bd = nil, math.huge
					for _, e in ipairs(CombatUtil.inRadius(b.pos, b.char, b.T.hitRadius + 2)) do
						local d = (e.root.Position - b.pos).Magnitude
						if d <= b.T.hitRadius and d < bd and not trapped[e.model] then best, bd = e, d end
					end
					if best then
						bubbles[tok] = nil
						trap(b, best)
					elseif b.travelled >= b.T.range then
						bubbles[tok] = nil
						fxAll("bubbleEnd", b.id, tok, b.pos, false)
					end
				end
			end
		end
	end
end
function R4.stepTraps(dt)
	local t = now()
	for model, tr in pairs(trapped) do
		local T = tr.b.T
		local hum = model:FindFirstChildOfClass("Humanoid")
		local age = t - tr.t0
		if not model.Parent or not tr.root.Parent or not hum or hum.Health <= 0 then
			releaseTrap(model, tr, false)
		elseif tr.root:FindFirstChild("SOPItemKnock") or not tr.bv.Parent then
			releaseTrap(model, tr, false) -- someone else's hit landed (or the bubble was removed): it bursts early, no extra push
		elseif age >= T.trapTime then
			releaseTrap(model, tr, true)
		else
			if not tr.risen and age >= T.riseTime then tr.risen = true end
			-- v733: the trapped fighter can lean against the drift (their MoveDirection * escape): a steerable escape, not a free ride
			local md = hum.MoveDirection
			local steer = Vector3.new(md.X, 0, md.Z) * (T.escape or 0)
			tr.bv.Velocity = tr.drift * T.drift + steer + Vector3.new(0, tr.risen and 0.6 or T.rise, 0)
		end
	end
end

-- ============================================================================================================
-- 2. COMET GAUNTLET (leap to solid ground along the aim -> crash shockwave)
-- ============================================================================================================
local leaping = setmetatable({}, { __mode = "k" }) -- [char] = leap
R4.leaping = leaping
-- solid ground under a point: from upTol above down to downTol below the fighter's feet
local function groundAt(char, p, feetY, upTol, downTol)
	local top = Vector3.new(p.X, feetY + upTol, p.Z)
	local r = Workspace:Raycast(top, Vector3.new(0, -(upTol + downTol), 0), rayParams(char))
	if r and r.Normal.Y > 0.6 then return r.Position end
	return nil
end
R4.groundAt = groundAt
function R4.cometTarget(char, root, look, T)
	local feetY = root.Position.Y - 3
	local d = T.maxDist
	while d >= T.minDist do
		local g = groundAt(char, root.Position + look * d, feetY, T.upTol, T.downTol)
		if g then return g, d end
		d -= T.stepDist
	end
	local here = groundAt(char, root.Position, feetY, 2, 12)
	return here or Vector3.new(root.Position.X, feetY, root.Position.Z), 0
end
local function leapVel(L, s)
	local horiz = (L.to - L.from) / L.T
	return Vector3.new(horiz.X, horiz.Y + 4 * L.h * (1 - 2 * s) / L.T, horiz.Z)
end
R4.leapVel = leapVel
local function comet(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if not isLabPhase(a) then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) or leaping[char] then return false end
	if char:GetAttribute("LabBubbled") then return false end
	setCd(char, id, T.cooldown, player)
	Lab.stats.swings += 1
	R4.stats.leaps += 1
	local look = lookDir(root, a)
	local spot, dist = R4.cometTarget(char, root, look, T)
	local to = spot + Vector3.new(0, 3, 0)
	local L = { id = id, T = T.flight + T.flightPerStud * dist, h = T.apex + T.apexPerStud * dist, from = root.Position, to = to,
		t0 = now(), char = char, root = root, look = look, def = def, knocker = knocker, ownerId = ownerId }
	for _, nm in ipairs({ "LabLeapBV", "LabDash" }) do local o = root:FindFirstChild(nm) if o then o:Destroy() end end
	local bv = Instance.new("BodyVelocity")
	bv.Name = "LabLeapBV"
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.P = 1e4
	bv.Velocity = leapVel(L, 0)
	bv.Parent = root
	L.bv = bv
	leaping[char] = L
	char:SetAttribute("LabLeaping", true)
	if T.dash then L.dash = true end -- v361 COMET DASH: a flat rocket (tiny hop), the first person you crash into is punched
	consume(tool, def, L.T + 0.5)
	fxAll("leap", id, char, L.from, to, L.T, L.h, dist, T.radius, T.dash == true)
	return true
end
local function crash(char, L, landed)
	if leaping[char] ~= L then return end
	leaping[char] = nil
	if L.bv.Parent then L.bv:Destroy() end
	if char.Parent then char:SetAttribute("LabLeaping", nil) end
	if not landed then return end
	local T = L.def.lab
	local root = L.root
	local c = root.Position
	local g = Lab.groundBelow(char, c, 8)
	local floorY = g and g.Y or c.Y - 3
	R4.stats.crashes += 1
	fxAll("crash", L.id, char, Vector3.new(c.X, floorY, c.Z), T.radius)
	for _, e in ipairs(CombatUtil.inRadius(c, char, T.radius + 2)) do
		local to = e.root.Position - c
		local fl = flat(to)
		if fl.Magnitude <= T.radius and math.abs(to.Y) < T.height and e.model ~= L.punched then
			local dir = fl.Magnitude > 0.3 and fl.Unit or L.look
			-- the closer to the crater, the harder: full knock inside half the radius, 75% at the rim
			local k = fl.Magnitude <= T.radius * 0.5 and 1 or 0.75
			hit(e, dir, T.knock * k, T.lift, L.knocker, L.ownerId, L.id, k == 1 and "crash" or "crashRim")
		end
	end
end
R4.crash = crash
function R4.stepLeaps(dt)
	local t = now()
	for char, L in pairs(leaping) do
		local hum = char:FindFirstChildOfClass("Humanoid")
		local age = t - L.t0
		local s = age / L.T
		if not char.Parent or not L.root.Parent or not hum or hum.Health <= 0 or not L.bv.Parent then
			crash(char, L, false)
		elseif s >= 1 or age >= L.def.lab.maxFlight then
			crash(char, L, true)
		else
			if L.dash and not L.punched then -- v361: the dash punches the first fighter it reaches
				local T = L.def.lab
				for _, e in ipairs(CombatUtil.inRadius(L.root.Position, char, T.punchRadius or 3.6)) do
					if math.abs(e.root.Position.Y - L.root.Position.Y) < 5 then
						L.punched = e.model
						hit(e, L.look, T.punchKnock or 40, T.punchLift or 0.45, L.knocker, L.ownerId, L.id, "punch")
						break
					end
				end
			end
			if s > (L.dash and 0.97 or 0.55) then -- coming down: crash the moment the feet are on something
				local r = Workspace:Raycast(L.root.Position, Vector3.new(0, -3.6, 0), rayParams(char))
				if r then crash(char, L, true) continue end
			end
			L.bv.Velocity = leapVel(L, s)
		end
	end
end

-- ============================================================================================================
-- 3. SPRING GLOVE (a straight-line punch on a spring, reaches across the gap)
-- ============================================================================================================
-- OFFLINE CANDIDATE: one pending windup per fighter, direction captured once.
local glovePending = {}
local gloveSerial = 0
local GLOVE_WINDUP = 0.25
local function gloveValid(p)
	local ih = _G.SOPItemHandler
	if not ih or ih ~= p.ih or ih.roundGen ~= p.gen then return false end
	if not p.char.Parent or p.root.Parent ~= p.char or p.char:FindFirstChild("HumanoidRootPart") ~= p.root or p.tool.Parent ~= p.char or p.hum.Health <= 0 then return false end
	if p.player and (p.player.Character ~= p.char or p.player:GetAttribute("InRound") ~= true) then return false end
	if not p.player then local bots = Workspace:FindFirstChild("Bots") if not bots or p.char.Parent ~= bots then return false end end
	return true
end
local function gloveFinish(p, cancelled)
	if glovePending[p.char] ~= p then return end
	glovePending[p.char] = nil
	for _,c in ipairs(p.connections) do c:Disconnect() end
	fxAll("gloveWindEnd", p.id, p.char, p.token, cancelled == true)
end
local function gloveCancelAll()
	local list = {} for _,p in pairs(glovePending) do table.insert(list,p) end
	for _,p in ipairs(list) do gloveFinish(p,true) end
end
local gloveRound = SSS:FindFirstChild("RoundStateEvent")
if gloveRound then gloveRound.Event:Connect(function(s)
	if s == "RoundStart" or s == "Intermission" then gloveCancelAll() end
end) end
R4.glovePending = glovePending
local function springGlove(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if a.phase == "cancel" then local p = glovePending[char] if p then gloveFinish(p,true) end return true end
	if not isLabPhase(a) then return a.phase == "start" end
	if onCd(char, id) or glovePending[char] then return false end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local ih = _G.SOPItemHandler
	if not hum or not ih or not tool then return false end
	local p = {char=char,root=root,hum=hum,tool=tool,player=player,ih=ih,gen=ih.roundGen,id=id,connections={}}
	if not gloveValid(p) then return false end
	local dir = aimDir(root, a, 0.3) -- immutable world-space direction; walking carries the origin, turning cannot steer
	gloveSerial += 1 p.token = gloveSerial
	glovePending[char] = p
	table.insert(p.connections, tool.AncestryChanged:Connect(function() if tool.Parent ~= char then gloveFinish(p,true) end end))
	table.insert(p.connections, hum.Died:Connect(function() gloveFinish(p,true) end))
	setCd(char, id, T.cooldown, player) -- same activation-to-activation cooldown, including existing grace
	Lab.stats.swings += 1 R4.stats.punches += 1
	fxAll("gloveWind",id,char,dir,GLOVE_WINDUP,p.token,tool)
	task.delay(GLOVE_WINDUP, function() -- existing SOPWorldClock-aware timer, not client timing
		if glovePending[char] ~= p then return end
		if not gloveValid(p) then gloveFinish(p,true) return end
		local from = root.Position + Vector3.new(0, 0.6, 0) + flat(dir).Unit * 1.4
		local reach = T.reach
		local wall = Workspace:Raycast(from, dir * reach, rayParams(char))
		if wall then reach = math.max(1, (wall.Position - from).Magnitude) end
		fxAll("gloveWindEnd",id,char,p.token)
		fxAll("punch", id, char, from, dir, reach, T.outTime, T.holdTime, T.backTime, wall ~= nil, true, p.token)
		consume(tool, def, T.outTime + T.holdTime + T.backTime + 0.1)
		local push = flat(dir)
		push = push.Magnitude > 0.1 and push.Unit or lookDir(root, a)
		task.delay(T.outTime * 0.8, function()
			if glovePending[char] ~= p then return end
			if not gloveValid(p) then gloveFinish(p,true) return end
			local hits = {}
			for _, e in ipairs(CombatUtil.inRadius(from + dir * (reach / 2), char, reach / 2 + T.width + 2)) do
				local rel = e.root.Position - from
				local along = rel:Dot(dir)
				if along > -0.5 and along <= reach + 1 then
					local closest = from + dir * math.clamp(along, 0, reach)
					if (e.root.Position - closest).Magnitude <= T.width then e.along = along table.insert(hits, e) end
				end
			end
			table.sort(hits, function(x,y) return x.along < y.along end)
			for i = 1, math.min(#hits,T.maxTargets) do
				hit(hits[i],push,i == 1 and T.knock or T.knock2,T.lift,knocker,ownerId,id,i == 1 and "punch" or "punch2")
			end
			gloveFinish(p)
		end)
	end)
	return true
end

Lab.HANDLERS.bubblewand = bubbleWand
Lab.HANDLERS.comet = comet
Lab.HANDLERS.springglove = springGlove
R4.HANDLERS = { bubblewand = bubbleWand, comet = comet, springglove = springGlove }

RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt, 0.1)
	for _,p in pairs(glovePending) do if not gloveValid(p) then gloveFinish(p,true) end end
	local ok, err = pcall(R4.stepBubbles, dt)
	if not ok then warn("[LabItemsR4] bubbles: " .. tostring(err)) end
	ok, err = pcall(R4.stepTraps, dt)
	if not ok then warn("[LabItemsR4] traps: " .. tostring(err)) end
	ok, err = pcall(R4.stepLeaps, dt)
	if not ok then warn("[LabItemsR4] leaps: " .. tostring(err)) end
end)
-- a round ending / a fighter leaving: nothing is held (every bubble, trap and leap ends on its own within ~2 s, and a gone
-- character drops out of the weak tables)
_G.SOPLabItemsR4 = R4
return nil
