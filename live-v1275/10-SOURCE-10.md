# v1275 source pack 10

Dated Nov 19, 2026 reference, exported Nov 20. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0154-part-1

Path: `ServerScriptService/CombatItemsServer.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `d8af1b31e7080025c205b8fa314a44e1db3724b3f9c37d402ffa012496770fe3`.

````lua
-- CombatItemsServer (overnight job B, lane itemsC, Nov 2 2026): the server side of the new combat + unique items in
-- ReplicatedStorage.ItemSystem.ExtraDefs_Combat. Same extension pattern as LabItemsR4Server: it adds its mechanics to
-- LabItemsServer's handler table (_G.SOPLabItems.HANDLERS), so ItemHandler.perform -> v2Perform -> LabItemsServer.perform runs
-- them with the game's own gating (in round, after GO!, frozen / silenced / sticky hands, tool held, not used up).
-- Server-authoritative: the client only says "release" + where it looks (and, for the anvil, the ground point under its
-- crosshair, which is range-clamped and re-found here). Every push goes through Lab.hit -> ItemHandler.push (protection,
-- parry, kill credit, Tank 35 %, shatter ...). CombatUtil.inRadius never returns the owner, so nothing here hits its owner.
--   SHOCKWAVE DRUM  a ground ring rolls out to 18 studs; anyone ON THE GROUND when it passes is knocked away (jump = dodge)
--   ANVIL DROP      a shadow marks the aimed ground point; 0.85 s later an anvil slams down there
--   TORNADO JAR     a slow tornado drifts the way you aimed; whoever it touches is caught, spun up and flung
--   BOWLING BALL    (r2) rolls along the floor from your feet, hops narrow gaps, knocks everyone it rolls into (jump = dodge)
--   KICK ME SIGN    (r2) slap a sign on the fighter in front: 7 s of 1.5x knockback taken (ItemHandler's SOPMarked hook)
--   IRON ANCHOR     (r2) 6 s heavy: knockback taken x0.4 (ItemHandler's SOPKnockResist hook), walk speed x0.75
--   LIFE BUOY       (r2) worn for 25 s: the first real fall off a pillar is caught and you are lifted back onto the nearest top
--   LASSO           (r3) the first fighter on your aim line (32 studs) is yanked ~10 studs toward you (over a gap = they drop)
--   WRECKING BALL   (r3) a 0.9 s shadow lane, then a giant ball sweeps 28 studs straight away from you, knocking everyone in it
--   GLUE BOTTLE     (r3) a sticky puddle at the aimed spot for 8 s: walk at 45 %, no jumping while you stand in it
--   STICKY BOMB     (itemsC2) sticks to whoever it lands on (else the floor) and blows up 1.8 s later
--   BUMPER POST     (itemsC2) a pinball bumper planted at the aimed spot for 12 s: enemies who touch it are boinged away
--   BEAR TRAP       (itemsC2) a trap at the aimed spot: the first enemy to step on it can't move or jump for 1.4 s
--   THUNDER CLOUD   (itemsC2 r2) a cloud over the aimed spot creeps after the nearest enemy, then lightning strikes under it
--   SMOKE BOMB      (itemsC2 r2) a thick smoke cloud at your feet for 6 s + a 2.5 s speed burst to slip away
--   BOLA            (itemsC2 r2) the first fighter on your aim line is tangled: half speed, no jumping for 2.5 s
--   FRYING PAN      (itemsC2 r3) a 0.6 s parry window: the next hit on you is cancelled and its attacker blown away
--   FLASH BOMB      (itemsC2 r3) a blinding flash at the aimed spot: everyone who sees it is whited out for a moment
--   GRABBY HAND     (itemsC2 r3) grab the fighter in front of you, hoist them overhead, throw them where you aim
--   SPUD BOMB       (itemsC2 r4) a ticking potato: whoever holds it at the bang is blasted; touch someone to pass it on
--   WIND-UP CHOMPER (itemsC2 r4) a wind-up teeth toy that waddles after the nearest enemy and chomps them
--   CACTUS SUIT     (itemsC2 r4) 6 s of spikes: anyone who comes close is pricked and bounced away
--   WHOOPEE CUSHION (day, Nov 2) a hidden cushion at the aimed spot: the first enemy to step on it is launched up (PFFFT)
--   TRIP WIRE       (itemsC2 r7) a wire along the floor: anyone who runs across it trips and is thrown forward
--   SNOW PLOW       (itemsC2 r7) 3 s charge behind a plow blade that shoves everyone ahead of you, then a final heave
local task = (function() local ok, W = pcall(function() return require(game:GetService("ServerScriptService"):WaitForChild("SOPWorldClock", 10)) end) return ok and type(W) == "table" and W.task or task end)() -- (Chronos's freeze holds these timers, like every lab item)
local Players = game:GetService("Players")
local SSS = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CombatUtil = require(SSS:WaitForChild("CombatUtil"))
local KnockTag = nil
pcall(function() KnockTag = require(SSS:WaitForChild("KnockTag", 5)) end)

local Lab = _G.SOPLabItems
for _ = 1, 600 do
	if Lab and Lab.HANDLERS then break end
	task.wait(0.1)
	Lab = _G.SOPLabItems
end
if not (Lab and Lab.HANDLERS) then warn("[CombatItems] LabItemsServer is not running; the combat items stay inert") return nil end

local CI = { version = 8, stats = { drums = 0, drumHits = 0, dodges = 0, anvils = 0, anvilHits = 0, tornados = 0, caught = 0, flung = 0 } }
local function now() return os.clock() end
-- a Frying Pan / parry window is up on them (ItemHandler.push cancels the hit and blows the attacker back): grabs, loops,
-- tangles and catches that do not go through push treat it like a block, so the hit we then send IS parried
local function parrying(m) return (m:GetAttribute("SOPParryUntil") or 0) > now() end
local function fxAll(...) Lab.fx:FireAllClients(...) end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function finite(v)
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z
		and math.abs(v.X) < 1e6 and math.abs(v.Y) < 1e6 and math.abs(v.Z) < 1e6
end
local onCd, setCd, consume, lookDir, hit = Lab.onCd, Lab.setCd, Lab.consume, Lab.lookDir, Lab.hit
local function isRelease(a) return a.phase == "release" or a.phase == "swing" or a.phase == "use" end -- "use" = BotAI's self-item call

local function rayParams(char)
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	local ex = {}
	if char then table.insert(ex, char) end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then table.insert(ex, bots) end
	for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(ex, pl.Character) end end
	for _, n in ipairs({ "LabFX", "SOPItemVFX", "CombatFX" }) do
		local f = Workspace:FindFirstChild(n)
		if f then table.insert(ex, f) end
	end
	p.FilterDescendantsInstances = ex
	return p
end
CI.rayParams = rayParams
-- the floor under a point: from `up` above down to `down` below; only walkable tops (no walls)
local function floorAt(p, up, down)
	local r = Workspace:Raycast(p + Vector3.new(0, up, 0), Vector3.new(0, -(up + down), 0), rayParams(nil))
	if r and r.Normal.Y > 0.55 then return r.Position end
	return nil
end
CI.floorAt = floorAt
-- standing on something? (the root of an R6 character sits ~3 studs over its feet)
local function grounded(e, gap)
	local r = Workspace:Raycast(e.root.Position, Vector3.new(0, -(gap or 4.2), 0), rayParams(e.model))
	return r ~= nil
end
CI.grounded = grounded
-- bots send no aim point: the nearest enemy along their facing (a bot convenience; players always aim themselves)
local function botSpot(char, root, look, range)
	local best, bd = nil, range
	for _, e in ipairs(CombatUtil.inRadius(root.Position, char, range)) do
		local f = flat(e.root.Position - root.Position)
		if f.Magnitude > 2 and f.Unit:Dot(look) > 0.9 and f.Magnitude < bd then best, bd = e, f.Magnitude end
	end
	return best and (best.root.Position - Vector3.new(0, 3, 0)) or (root.Position + look * math.min(range, 20) - Vector3.new(0, 3, 0))
end

-- Nov 2 day pass (the owner: "doesn't lock in on players ... a real aiming system"): melee picks follow the AIM LINE, not
-- "the nearest one in a cone": the fighter closest to the line you aim down (within `width` studs of it, `reach` along it).
local function aimLinePick(root, char, look, reach, width, skip)
	local best, bs = nil, math.huge
	for _, e in ipairs(CombatUtil.inRadius(root.Position, char, reach + 3)) do
		if not (skip and skip[e.model]) then
			local off = e.root.Position - root.Position
			local f = flat(off)
			if math.abs(off.Y) < 6 then
				local along = f:Dot(look)
				local side = (f - look * along).Magnitude
				if f.Magnitude < 1.5 or (along > 0 and along <= reach and side <= width) then
					local score = side + along * 0.05
					if score < bs then best, bs = e, score end
				end
			end
		end
	end
	return best
end
CI.aimLinePick = aimLinePick

-- ============================================================================================================
-- 1. SHOCKWAVE DRUM
-- ============================================================================================================
local waves = {} -- [token] = wave
local seq = 0
CI.waves = waves
local function drum(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if not isRelease(a) then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	setCd(char, id, T.cooldown, player)
	Lab.stats.swings += 1
	CI.stats.drums += 1
	local c = root.Position
	local g = floorAt(c, 1, 8)
	local floorY = g and g.Y or (c.Y - 3)
	seq += 1
	waves[seq] = { id = id, T = T, char = char, knocker = knocker, ownerId = ownerId, c = Vector3.new(c.X, floorY, c.Z),
		t0 = now() + T.delay, done = {}, look = lookDir(root, a) }
	consume(tool, def, T.delay + T.radius / T.speed + 0.2)
	fxAll("cdrum", id, char, Vector3.new(c.X, floorY, c.Z), T.radius, T.speed, T.delay, seq)
	return true
end
function CI.stepWaves()
	local t = now()
	for tok, w in pairs(waves) do
		local T = w.T
		local r = (t - w.t0) * T.speed
		if r >= 0 then
			for _, e in ipairs(CombatUtil.inRadius(w.c, w.char, T.radius + T.dy + 4)) do
				if not w.done[e.model] then
					local f = flat(e.root.Position - w.c)
					local d = f.Magnitude
					if d <= math.min(r, T.radius) then
						w.done[e.model] = true
						local feetY = e.root.Position.Y - 3
						if math.abs(feetY - w.c.Y) <= T.dy then
							if grounded(e, T.groundGap) then
								local k = math.clamp(d / T.radius, 0, 1)
								local dir = d > 0.4 and f.Unit or w.look
								CI.stats.drumHits += 1
								hit(e, dir, T.knockNear + (T.knockFar - T.knockNear) * k, T.lift, w.knocker, w.ownerId, w.id, "wave")
							else
								CI.stats.dodges += 1
								fxAll("cdrumDodge", w.id, e.model, e.root.Position)
							end
						end
					end
				end
			end
			if r >= T.radius then waves[tok] = nil end
		end
	end
end

-- ============================================================================================================
-- 2. ANVIL DROP
-- ============================================================================================================
local anvils = {} -- [token] = pending anvil
CI.anvils = anvils
-- where the anvil lands: the aimed point clamped to range (flat), then the floor under it (else the aimed height: a splash)
function CI.anvilSpot(char, root, look, pos, T)
	local o = root.Position
	local p = (pos and finite(pos)) and pos or (o + look * 20 - Vector3.new(0, 3, 0))
	local f = flat(p - o)
	if f.Magnitude > T.range then
		p = Vector3.new(o.X, p.Y, o.Z) + f.Unit * T.range
	end
	p = Vector3.new(p.X, math.clamp(p.Y, o.Y - 80, o.Y + 40), p.Z)
	local top = math.max(p.Y, o.Y) + 30
	local r = Workspace:Raycast(Vector3.new(p.X, top, p.Z), Vector3.new(0, -(top - p.Y) - 40, 0), rayParams(char))
	if r and r.Normal.Y > 0.5 then return r.Position, true end
	return p, false
end
local function anvil(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if not isRelease(a) then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	local look = lookDir(root, a)
	local want = a.pos
	if isBot and not finite(want) then want = botSpot(char, root, look, T.range) end
	local spot, solid = CI.anvilSpot(char, root, look, want, T)
	setCd(char, id, T.cooldown, player)
	Lab.stats.swings += 1
	CI.stats.anvils += 1
	seq += 1
	anvils[seq] = { id = id, T = T, char = char, knocker = knocker, ownerId = ownerId, spot = spot, at = now() + T.delay, look = look }
	consume(tool, def, T.delay + 0.3)
	fxAll("canvilMark", id, char, spot, T.radius, T.delay, seq, solid)
	return true
end
function CI.stepAnvils()
	local t = now()
	for tok, A in pairs(anvils) do
		if t >= A.at then
			anvils[tok] = nil
			local T = A.T
			fxAll("canvilHit", A.id, A.spot, T.radius, tok)
			for _, e in ipairs(CombatUtil.inRadius(A.spot, A.char, T.outer + T.height)) do
				local f = flat(e.root.Position - A.spot)
				local d = f.Magnitude
				local dy = e.root.Position.Y - A.spot.Y
				if dy > -2 and dy < T.height and d <= T.outer then
					local dir = d > 0.4 and f.Unit or A.look
					CI.stats.anvilHits += 1
					if d <= T.radius then
						hit(e, dir, T.knock, T.lift, A.knocker, A.ownerId, A.id, "anvil")
					else
						hit(e, dir, T.shove, T.shoveLift, A.knocker, A.ownerId, A.id, "anvilEdge")
					end
				end
			end
		end
	end
end

-- ============================================================================================================
-- 3. TORNADO JAR
-- ============================================================================================================
local tornados = {} -- [token] = tornado
local spinning = setmetatable({}, { __mode = "k" }) -- [model] = spin
CI.tornados, CI.spinning = tornados, spinning
local function tornado(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if not isRelease(a) then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	setCd(char, id, T.cooldown, player)
	Lab.stats.swings += 1
	CI.stats.tornados += 1
	local dir = lookDir(root, a)
	local start = root.Position + dir * T.ahead
	local g = floorAt(start, 4, 10)
	local baseY = g and g.Y or (root.Position.Y - 3)
	seq += 1
	tornados[seq] = { id = id, T = T, char = char, knocker = knocker, ownerId = ownerId, dir = dir, token = seq,
		pos = Vector3.new(start.X, baseY, start.Z), t0 = now(), caught = {} }
	consume(tool, def, 0.4)
	fxAll("ctornado", id, char, Vector3.new(start.X, baseY, start.Z), dir, T.speed, T.life, T.radius, seq)
	return true
end
local function release(model, sp, fling)
	if spinning[model] ~= sp then return end
	spinning[model] = nil
	if sp.bv.Parent then sp.bv:Destroy() end
	if model.Parent then model:SetAttribute("CTornadoCaught", nil) end
	if fling and sp.root.Parent then
		local T = sp.tor.T
		local out = flat(sp.root.Position - sp.tor.pos)
		local dir = sp.tor.dir + (out.Magnitude > 0.2 and out.Unit * 0.6 or Vector3.zero)
		dir = flat(dir).Magnitude > 0.1 and flat(dir).Unit or sp.tor.dir
		CI.stats.flung += 1
		hit(sp.e, dir, T.knock, T.lift, sp.tor.knocker, sp.tor.ownerId, sp.tor.id, "fling")
		fxAll("ctornadoFling", sp.tor.id, model, sp.root.Position, dir)
		-- recapture grace: a just-flung rival can't be vacuumed straight back in (any tornado, not just this one)
		model:SetAttribute("CTornadoGraceUntil", now() + (T.grace or 1.6))
	end
end
CI.release = release
local function catch(tor, e)
	local T = tor.T
	if (e.model:GetAttribute("CTornadoGraceUntil") or 0) > now() then return end -- flung a blink ago: grace, not caught (no charge involved - catching is the tornado's, not the target's)
	local held = 0
	for _, sp in pairs(spinning) do if sp.tor == tor then held += 1 end end
	if held >= (T.maxCaught or 3) then return end -- limited capture: the funnel is full
	tor.caught[e.model] = true
	if CombatUtil.isProtected(e.model) or parrying(e.model) then -- a Shield / protection / parry: the wind bounces off (block FX + the Shield's meter cost)
		hit(e, tor.dir, T.knock, T.lift, tor.knocker, tor.ownerId, tor.id, "fling")
		return
	end
	if spinning[e.model] then return end
	local root = e.root
	for _, nm in ipairs({ "SOPItemKnock", "LabBubbleBV", "LabLeapBV", "CTornadoBV" }) do
		local o = root:FindFirstChild(nm)
		if o then o:Destroy() end
	end
	if KnockTag and tor.knocker then pcall(function() KnockTag:tag(e.model, tor.knocker) end) end
	local bv = Instance.new("BodyVelocity")
	bv.Name = "CTornadoBV"
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.P = 3000
	bv.Velocity = Vector3.new(0, T.rise / T.spinTime, 0)
	bv.Parent = root
	local off = flat(root.Position - tor.pos)
	local sp = { bv = bv, root = root, e = e, tor = tor, t0 = now(), ang = math.atan2(off.Z, off.X), y0 = root.Position.Y }
	spinning[e.model] = sp
	e.model:SetAttribute("CTornadoCaught", true)
	e.model:SetAttribute("LastItemHit", now())
	CI.stats.caught += 1
	fxAll("ctornadoCatch", tor.id, e.model, tor.token, T.spinTime, tor.ownerId)
end
function CI.stepTornados(dt)
	local t = now()
	for tok, tor in pairs(tornados) do
		local T = tor.T
		local age = t - tor.t0
		if age >= T.life or not tor.char.Parent then
			tornados[tok] = nil
			for model, sp in pairs(spinning) do if sp.tor == tor then release(model, sp, true) end end
			fxAll("ctornadoEnd", tor.id, tok, tor.pos)
		else
			local p = tor.pos + tor.dir * T.speed * dt
			-- hug the floor: from 8 above down to 12 below the current base (pillar to pillar); over a gap keep the height
			local g = floorAt(p, 8, 12)
			tor.pos = Vector3.new(p.X, g and g.Y or tor.pos.Y, p.Z)
			for _, e in ipairs(CombatUtil.inRadius(tor.pos + Vector3.new(0, T.height / 2, 0), tor.char, T.radius + T.height)) do
				if not tor.caught[e.model] then
					local d = flat(e.root.Position - tor.pos).Magnitude
					local dy = e.root.Position.Y - tor.pos.Y
					if d <= T.radius and dy > -2 and dy < T.height then catch(tor, e) end
				end
			end
		end
	end
	for model, sp in pairs(spinning) do
		local T = sp.tor.T
		local age = t - sp.t0
		local hum = model:FindFirstChildOfClass("Humanoid")
		if not model.Parent or not sp.root.Parent or not hum or hum.Health <= 0 or not sp.bv.Parent then
			release(model, sp, false)
		elseif sp.root:FindFirstChild("SOPItemKnock") then
			release(model, sp, false) -- someone else's hit landed on them mid-spin: theirs wins, no extra fling
		elseif age >= T.spinTime then
			release(model, sp, true)
		else
			sp.ang += T.spinRate * dt
			local k = age / T.spinTime
			local want = sp.tor.pos + Vector3.new(math.cos(sp.ang) * T.orbit, 2.5 + T.rise * k, math.sin(sp.ang) * T.orbit)
			local v = (want - sp.root.Position) / 0.12
			if v.Magnitude > 70 then v = v.Unit * 70 end
			sp.bv.Velocity = v + sp.tor.dir * T.speed
		end
	end
end

-- ============================================================================================================
-- 4. BOWLING BALL (r2)  a heavy ball rolls along the floor from your feet; everyone it rolls into is knocked along its path
-- ============================================================================================================
local balls = {} -- [token] = ball
CI.balls = balls
local function bowl(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if not isRelease(a) then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	local look = lookDir(root, a)
	local g = floorAt(root.Position, 1, 8)
	if not g then return false end -- in the air: nothing to roll on (no use spent)
	setCd(char, id, T.cooldown, player)
	Lab.stats.swings += 1
	CI.stats.balls = (CI.stats.balls or 0) + 1
	local start = Vector3.new(root.Position.X, g.Y + T.ballR, root.Position.Z) + look * 2.5
	seq += 1
	balls[seq] = { id = id, T = T, char = char, knocker = knocker, ownerId = ownerId, pos = start, dir = look, t0 = now() + T.delay,
		air = 0, done = {}, pins = 0, token = seq }
	consume(tool, def, T.delay + T.life + 0.2)
	fxAll("cbowl", id, char, start, look, T.speed, T.life, T.ballR, T.gapHop, T.delay, seq)
	return true
end
local function endBall(tok, b, why)
	balls[tok] = nil
	fxAll("cbowlEnd", b.id, tok, b.pos, why, b.pins)
end
function CI.stepBalls(dt)
	local t = now()
	for tok, b in pairs(balls) do
		local T = b.T
		if t >= b.t0 then
			local age = t - b.t0
			if age >= T.life or not b.char.Parent then
				endBall(tok, b, "stop")
			else
				local step = T.speed * dt
				-- a wall in the way: bonk, stop
				local wall = Workspace:Raycast(b.pos, b.dir * (step + T.ballR), rayParams(b.char))
				if wall and wall.Normal.Y < 0.55 then
					b.pos = wall.Position - b.dir * T.ballR
					endBall(tok, b, "wall")
				else
					local p = b.pos + b.dir * step
					local g = floorAt(Vector3.new(p.X, b.pos.Y - T.ballR, p.Z), 2.5, 4)
					if g then
						b.air = 0
						p = Vector3.new(p.X, g.Y + T.ballR, p.Z)
					else
						b.air += dt -- over a gap: it keeps its height for gapHop s (hops a narrow gap), then drops away
					end
					b.pos = p
					if b.air > T.gapHop then
						endBall(tok, b, "fall")
					else
						for _, e in ipairs(CombatUtil.inRadius(b.pos, b.char, T.radius + 4)) do
							if not b.done[e.model] then
								local off = flat(e.root.Position - b.pos)
								local dy = e.root.Position.Y - b.pos.Y
								if off.Magnitude <= T.radius and dy > -1.5 and dy < T.jumpClear then
									b.done[e.model] = true
									local side = off.Magnitude > 0.2 and off.Unit or Vector3.zero
									local dir = (b.dir * 0.8 + side * 0.35)
									dir = dir.Magnitude > 0.05 and dir.Unit or b.dir
									if hit(e, dir, T.knock, T.lift, b.knocker, b.ownerId, b.id, "bowl") then
										b.pins += 1
										CI.stats.ballHits = (CI.stats.ballHits or 0) + 1
										e.model:SetAttribute("LastItemHit", now())
										fxAll("cbowlHit", b.id, e.model, e.root.Position, dir, b.pins)
									end
								end
							end
						end
					end
				end
			end
		end
	end
end

-- ============================================================================================================
-- 5. KICK ME SIGN (r2)  slap a sign on the fighter in front of you: for 7 s every hit on them knocks 1.5x as far
-- ============================================================================================================
local signs = {} -- [model] = { untilT, by }
CI.signs = signs
local function kickme(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if not isRelease(a) then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	local look = flat(lookDir(root, a))
	look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
	local best = aimLinePick(root, char, look, T.reach, T.width or 3)
	if not best then
		setCd(char, id, T.missCd, player) -- a whiff costs a moment, not the sign
		fxAll("ckickmeMiss", id, char, root.Position + look * 3)
		return true
	end
	setCd(char, id, T.cooldown, player)
	Lab.stats.swings += 1
	local dir = flat(best.root.Position - root.Position)
	dir = dir.Magnitude > 0.1 and dir.Unit or look
	-- the slap itself is a light tap; protected (Shield ...) = blocked, no sign
	if not hit(best, dir, T.tap, 0, knocker, ownerId, id, "slap") then
		fxAll("ckickmeBlock", id, char, best.model, best.root.Position)
		return true
	end
	local untilT = now() + T.duration
	local m = best.model
	m:SetAttribute("SOPKickUntil", math.max(m:GetAttribute("SOPKickUntil") or 0, untilT)) -- revamp: dedicated attrs, never touching Spyglass's shared mark
	m:SetAttribute("SOPKickMult", math.max(m:GetAttribute("SOPKickMult") or 1, T.mult))
	m:SetAttribute("SOPKickStrongMin", T.strongMin or 30)
	signs[m] = { untilT = untilT, by = char }
	consume(tool, def, 0.3)
	CI.stats.signs = (CI.stats.signs or 0) + 1
	fxAll("ckickme", id, char, m, T.duration, T.mult)
	return true
end
function CI.stepSigns()
	local t = now()
	for m, s in pairs(signs) do
		if not m.Parent or t >= s.untilT then
			signs[m] = nil
			if m.Parent and (m:GetAttribute("SOPKickUntil") or 0) <= s.untilT + 0.01 then
				m:SetAttribute("SOPKickUntil", nil)
				m:SetAttribute("SOPKickMult", nil)
				m:SetAttribute("SOPKickStrongMin", nil)
			end
			fxAll("ckickmeEnd", "KickMeSign", m)
		elseif (m:GetAttribute("SOPKickUntil") or 0) < t then -- consumed by a strong knock (or cleansed)
			m:SetAttribute("SOPKickMult", nil)
			m:SetAttribute("SOPKickStrongMin", nil)
			signs[m] = nil
			fxAll("ckickmeEnd", "KickMeSign", m)
		end
	end
end

-- ============================================================================================================
-- 6. IRON ANCHOR (r2)  drop anchor: 6 s heavy, knockback on you cut to 40 %, but you walk 25 % slower
-- ============================================================================================================
local anchors = {} -- [char] = untilT
CI.anchors = anchors
local function anchor(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if not isRelease(a) then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	if (anchors[char] or 0) > now() then return false end
	setCd(char, id, T.cooldown, player)
	local untilT = now() + T.duration
	char:SetAttribute("SOPKnockResistUntil", math.max(char:GetAttribute("SOPKnockResistUntil") or 0, untilT))
	char:SetAttribute("SOPKnockResist", math.min(char:GetAttribute("SOPKnockResist") or 1, T.resist))
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then pcall(CombatUtil.setMod, hum, "citem_anchor", { mult = T.slow }, T.duration) end
	anchors[char] = untilT
	consume(tool, def, 0.3)
	CI.stats.anchors = (CI.stats.anchors or 0) + 1
	fxAll("canchor", id, char, T.duration)
	return true
end
function CI.stepAnchors()
	local t = now()
	for char, untilT in pairs(anchors) do
		if not char.Parent or t >= untilT then
			anchors[char] = nil
			if char.Parent and (char:GetAttribute("SOPKnockResistUntil") or 0) <= untilT + 0.01 then
				char:SetAttribute("SOPKnockResistUntil", nil)
				char:SetAttribute("SOPKnockResist", nil)
			end
			fxAll("canchorEnd", "IronAnchor", char)
		end
	end
end

-- ============================================================================================================
-- 7. LIFE BUOY (r2)  put it on: for 25 s, the first time you fall off (well below where you last stood, falling fast,
--    nothing under you) the buoy yanks you back up onto the nearest pillar top. One save.
-- ============================================================================================================
local buoys = {} -- [char] = { untilT, last = Vector3 (last ground spot), saving = { bv, target, t0, phase } }
CI.buoys = buoys
local function buoy(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if not isRelease(a) then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	if buoys[char] then return false end -- already wearing one
	setCd(char, id, T.cooldown, player)
	local g = floorAt(root.Position, 1, 8)
	buoys[char] = { id = id, T = T, root = root, untilT = now() + T.duration, last = g, player = player }
	char:SetAttribute("CBuoyUntil", now() + T.duration)
	consume(tool, def, 0.3)
	CI.stats.buoys = (CI.stats.buoys or 0) + 1
	fxAll("cbuoy", id, char, T.duration)
	return true
end
-- the nearest standable floor to the fall: the last spot first (if it still exists), then rings around it, then around you
-- OFFLINE TRIAL (Life Buoy): a rescue lands only on a SAFE top: not water/terrain, not a pillar that is crumbling or already gone
-- (the locked PillarCollapse system sets SOPCollapsing / SOPCollapsed on the pillar model; read only here), and never a fighter
-- (rayParams already excludes characters). Uses the same ray as floorAt, so an unsafe hit counts as "no floor here".
local function unsafeSurface(inst, material)
	if material == Enum.Material.Water or (inst and inst:IsA("Terrain")) then return true end
	local m = inst
	while m and m ~= Workspace do
		if m:GetAttribute("SOPCollapsing") or m:GetAttribute("SOPCollapsed") then return true end
		m = m.Parent
	end
	return false
end
local function safeFloorAt(p, up, down)
	local r = Workspace:Raycast(p + Vector3.new(0, up, 0), Vector3.new(0, -(up + down), 0), rayParams(nil))
	if r and r.Normal.Y > 0.55 and not unsafeSurface(r.Instance, r.Material) then return r.Position end
	return nil
end
CI.safeFloorAt = safeFloorAt
-- support-local memory of the last spot you stood on: if that pillar moved (Closing Pillars), the rescue aims at where that spot is NOW
local function lastSpotNow(b)
	local part = b.lastPart
	if not part or not part.Parent or not part:IsDescendantOf(Workspace) or not part:IsA("BasePart") or not part.CanCollide or part.CFrame.UpVector.Y < 0.6 then return nil end
	local w = part.CFrame:PointToWorldSpace(b.lastLocal)
	if w.X ~= w.X or w.Y ~= w.Y or w.Z ~= w.Z then return nil end
	return w
end
-- destination clearance + occupancy: 5 studs of headroom (the same ray set as floorAt, so fighters are not "ceilings"), and no OTHER fighter standing there
local function landingClear(g, selfChar)
	if Workspace:Raycast(g + Vector3.new(0, 1, 0), Vector3.new(0, 5, 0), rayParams(nil)) then return false end
	for _, e in ipairs(CombatUtil.inRadius(g + Vector3.new(0, 3, 0), selfChar, 3.4)) do
		if math.abs(e.root.Position.Y - (g.Y + 3)) < 5 then return false end
	end
	return true
end
local function rescueSpot(b, pos, T)
	local selfChar = b.root and b.root.Parent
	local function at(p)
		local g = safeFloorAt(p, 30, 60)
		if g and landingClear(g, selfChar) then return g end
		return nil
	end
	-- a found edge point is moved a little further onto that top (the first floor found from outside is its rim)
	local function inward(g, fromP)
		local d = flat(g - fromP)
		if d.Magnitude < 0.1 then return g end
		for _, k in ipairs({ 3, 2, 1 }) do
			local q = at(Vector3.new(g.X, g.Y + 1, g.Z) + d.Unit * k)
			if q and math.abs(q.Y - g.Y) < 1.5 then return q end
		end
		return g
	end
	local nowSpot = lastSpotNow(b) -- the remembered pillar, wherever it is now
	if nowSpot then
		local g = at(nowSpot)
		if g and math.abs(g.Y - nowSpot.Y) < 3 then return inward(g, pos) end
	end
	if b.last then
		local g = at(b.last)
		if g and math.abs(g.Y - b.last.Y) < 3 then return inward(g, pos) end
	end
	local best, bd, bc = nil, math.huge, nil
	local centres = { b.last or pos, pos }
	for _, c in ipairs(centres) do
		for r = 4, T.search, 4 do
			local n = math.max(8, math.floor(r / 1.5))
			for k = 0, n - 1 do
				local ang = (k / n) * math.pi * 2
				local p = Vector3.new(c.X + math.cos(ang) * r, (b.last and b.last.Y or pos.Y + 10), c.Z + math.sin(ang) * r)
				local g = at(p)
				if g then
					local d = (flat(g - pos)).Magnitude + math.abs(g.Y - pos.Y) * 0.3
					if d < bd then best, bd, bc = g, d, c end
				end
			end
			if best then return inward(best, bc) end
		end
	end
	return best
end
local function startSave(char, b)
	local T, root = b.T, b.root
	local target = rescueSpot(b, root.Position, T)
	if not target then return false end
	for _, nm in ipairs({ "SOPItemKnock", "LabBubbleBV", "LabLeapBV", "CTornadoBV" }) do
		local o = root:FindFirstChild(nm)
		if o then o:Destroy() end
	end
	local bv = Instance.new("BodyVelocity")
	bv.Name = "CBuoyBV"
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.P = 4000
	bv.Velocity = Vector3.new(0, T.riseSpeed, 0)
	bv.Parent = root
	b.saving = { bv = bv, target = target, t0 = now() }
	char:SetAttribute("CBuoyUntil", nil)
	CI.stats.saves = (CI.stats.saves or 0) + 1
	fxAll("cbuoySave", b.id, char, root.Position, target)
	return true
end
local function endBuoy(char, b, why)
	buoys[char] = nil
	if b.saving and b.saving.bv then b.saving.bv:Destroy() end
	if char.Parent then char:SetAttribute("CBuoyUntil", nil) end
	fxAll("cbuoyEnd", b.id, char, why)
end
function CI.stepBuoys(dt)
	local t = now()
	for char, b in pairs(buoys) do
		local T, root = b.T, b.root
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not char.Parent or not root.Parent or not hum or hum.Health <= 0 then
			endBuoy(char, b, "gone")
		elseif b.saving then
			local s = b.saving
			local age = t - s.t0
			local p = root.Position
			local want = s.target + Vector3.new(0, T.over, 0)
			local horiz = flat(want - p)
			if age > T.saveMax or not s.bv.Parent then
				endBuoy(char, b, "saved")
			elseif p.Y < want.Y - 1 then -- phase 1: straight up the side of the pillar (a little drift toward it)
				local h = horiz.Magnitude > 0.1 and horiz.Unit * math.min(horiz.Magnitude, 6) or Vector3.zero
				s.bv.Velocity = Vector3.new(h.X, T.riseSpeed, h.Z)
			elseif horiz.Magnitude > 1 then -- phase 2: over the top toward the spot
				local v = horiz.Unit * math.min(T.flySpeed, horiz.Magnitude / 0.12)
				s.bv.Velocity = Vector3.new(v.X, math.clamp((want.Y - p.Y) * 4, -10, 10), v.Z)
			else
				s.bv.Velocity = Vector3.new(0, -4, 0) -- arrived: let go gently
				endBuoy(char, b, "saved")
			end
		elseif t >= b.untilT then
			endBuoy(char, b, "expired")
		else
			local p = root.Position
			local below = Workspace:Raycast(p, Vector3.new(0, -4.2, 0), rayParams(char))
			if below and below.Normal.Y > 0.55 then
				b.last = below.Position
				if below.Instance and below.Instance:IsA("BasePart") and not unsafeSurface(below.Instance, below.Material) then
					b.lastPart, b.lastLocal = below.Instance, below.Instance.CFrame:PointToObjectSpace(below.Position)
				else
					b.lastPart, b.lastLocal = nil, nil -- standing on water/terrain/a crumbling pillar: don't remember it as a safe home
				end
			else
				local vy = root.AssemblyLinearVelocity.Y
				local refY = b.last and b.last.Y or (p.Y + 1e6)
				if vy < -T.fallSpeed and p.Y < refY - T.drop and not Workspace:Raycast(p, Vector3.new(0, -T.clear, 0), rayParams(char)) then
					startSave(char, b)
				end
			end
		end
	end
end

-- ============================================================================================================
-- 8. LASSO (r3)  throw a loop down your aim line: the first fighter on it (32 studs) is yanked ~10 studs toward you
-- ============================================================================================================
local yanks = {} -- [model] = { bv, t0, dur, by }
CI.yanks = yanks
local function rayDist(o, d, p) -- distance from point p to the ray o + d*t (t >= 0), and t
	local t = (p - o):Dot(d)
	if t < 0 then return (p - o).Magnitude, t end
	return (p - (o + d * t)).Magnitude, t
end
local function lasso(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if not isRelease(a) then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	local o = root.Position + Vector3.new(0, 1.2, 0)
	local d = nil
	if typeof(a.dir) == "Vector3" and finite(a.dir) and a.dir.Magnitude > 0.1 then d = a.dir.Unit end
	if finite(a.pos) and (a.pos - o).Magnitude > 2 then d = (a.pos - o).Unit end -- the crosshair's world point wins
	if not d then d = lookDir(root, a) end
	if d.Y > 0.6 or d.Y < -0.8 then d = Vector3.new(d.X, math.clamp(d.Y, -0.8, 0.6), d.Z).Unit end
	local best, bt = nil, math.huge
	for _, e in ipairs(CombatUtil.inRadius(o, char, T.range + 2)) do
		local dist, t = rayDist(o, d, e.root.Position)
		local slack = T.width + (isBot and 3 or 0) -- bots aim with their body; a little slack
		if t > 1 and t <= T.range and dist <= slack and t < bt then best, bt = e, t end
	end
	if best then -- a wall between: the loop catches on the wall
		local hitW = Workspace:Raycast(o, best.root.Position - o, rayParams(char))
		if hitW and not (hitW.Instance and hitW.Instance:IsDescendantOf(best.model)) then best = nil end
	end
	if not best then
		setCd(char, id, T.missCd, player) -- a miss costs a moment, not the rope
		fxAll("classoMiss", id, char, o, d, T.range)
		return true
	end
	setCd(char, id, T.cooldown, player)
	Lab.stats.swings += 1
	CI.stats.lassos = (CI.stats.lassos or 0) + 1
	consume(tool, def, 0.4)
	local e = best
	if CombatUtil.isProtected(e.model) or parrying(e.model) then -- Shield / parry etc: the loop slides off
		hit(e, flat(root.Position - e.root.Position), 0, 0, knocker, ownerId, id, "lasso")
		fxAll("classoBlock", id, char, e.model, e.root.Position)
		return true
	end
	local toMe = flat(root.Position - e.root.Position)
	local dist = toMe.Magnitude
	local travel = math.clamp(dist - T.stopShort, 0, T.pull)
	if travel < 1 then
		fxAll("classo", id, char, e.model, 0)
		return true
	end
	local dirH = toMe.Unit
	for _, nm in ipairs({ "SOPItemKnock", "LabBubbleBV", "LabLeapBV", "CTornadoBV" }) do
		local ob = e.root:FindFirstChild(nm)
		if ob then ob:Destroy() end
	end
	local old = yanks[e.model]
	if old and old.bv then old.bv:Destroy() end
	if KnockTag and knocker then pcall(function() KnockTag:tag(e.model, knocker) end) end
	local dur = travel / T.speed
	local bv = Instance.new("BodyVelocity")
	bv.Name = "CLassoBV"
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.P = 3000
	bv.Velocity = dirH * T.speed + Vector3.new(0, T.up, 0)
	bv.Parent = e.root
	yanks[e.model] = { bv = bv, t0 = now(), dur = dur, by = char, root = e.root }
	e.model:SetAttribute("LastItemHit", now())
	CI.stats.yanked = (CI.stats.yanked or 0) + 1
	fxAll("classo", id, char, e.model, dur)
	return true
end
function CI.stepYanks()
	local t = now()
	for m, y in pairs(yanks) do
		local hum = m:FindFirstChildOfClass("Humanoid")
		if not m.Parent or not y.root.Parent or not y.bv.Parent or not hum or hum.Health <= 0
			or y.root:FindFirstChild("SOPItemKnock") or t - y.t0 >= y.dur then
			yanks[m] = nil
			if y.bv.Parent then y.bv:Destroy() end
			fxAll("classoEnd", "Lasso", m)
		end
	end
end

-- ============================================================================================================
-- 9. WRECKING BALL (r3)  a shadow lane marks the path for 0.9 s, then a giant ball on a chain swings down out of the sky
--    behind you and sweeps the lane (28 studs) away from you: everyone in it is knocked along the sweep (40)
-- ============================================================================================================
local wrecks = {}
CI.wrecks = wrecks
local function wreck(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if not isRelease(a) then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	setCd(char, id, T.cooldown, player)
	Lab.stats.swings += 1
	CI.stats.wrecks = (CI.stats.wrecks or 0) + 1
	local look = lookDir(root, a)
	local g = floorAt(root.Position, 1, 8)
	local fy = g and g.Y or (root.Position.Y - 3)
	local start = Vector3.new(root.Position.X, fy, root.Position.Z) + look * T.startAhead
	seq += 1
	wrecks[seq] = { id = id, T = T, char = char, knocker = knocker, ownerId = ownerId, start = start, dir = look, fy = fy,
		t0 = now() + T.warn, done = {}, token = seq, s = 0 }
	consume(tool, def, T.warn + T.sweep + 0.3)
	fxAll("cwreck", id, char, start, look, T.length, T.width, T.warn, T.sweep, T.ballR, seq)
	return true
end
function CI.stepWrecks()
	local t = now()
	for tok, w in pairs(wrecks) do
		local T = w.T
		if t >= w.t0 then
			local s = math.clamp((t - w.t0) / T.sweep, 0, 1)
			local s0 = w.s
			w.s = s
			-- sample the swept segment so a fast frame never skips anyone
			local n = math.max(1, math.ceil((s - s0) * T.length / 2))
			for k = 1, n do
				local ss = s0 + (s - s0) * k / n
				local c = w.start + w.dir * (T.length * ss) + Vector3.new(0, T.ballR, 0)
				for _, e in ipairs(CombatUtil.inRadius(c, w.char, T.ballR + T.width + 4)) do
					if not w.done[e.model] then
						local off = flat(e.root.Position - c)
						local dy = e.root.Position.Y - w.fy
						if off.Magnitude <= T.width and dy > -3 and dy < T.reachUp then
							w.done[e.model] = true
							if hit(e, w.dir, T.knock, T.lift, w.knocker, w.ownerId, w.id, "wreck") then
								CI.stats.wreckHits = (CI.stats.wreckHits or 0) + 1
								e.model:SetAttribute("LastItemHit", now())
								fxAll("cwreckHit", w.id, e.model, e.root.Position, w.dir)
							end
						end
					end
				end
			end
			if s >= 1 or not w.char.Parent then
				wrecks[tok] = nil
				fxAll("cwreckEnd", w.id, tok)
			end
		end
	end
end

-- ============================================================================================================
-- 10. GLUE BOTTLE (r3)  lob it at a spot (30 studs): a sticky puddle (6 studs) for 8 s; anyone standing in it walks at
--     45 % and can't jump (CombatUtil.setMod, re-applied while they stand in it, gone 0.4 s after they leave)
-- ============================================================================================================
local puddles = {}
CI.puddles = puddles
local function glue(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if not isRelease(a) then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	local look = lookDir(root, a)
	local want = a.pos
	if isBot and not finite(want) then want = botSpot(char, root, look, T.range) end
	local spot, solid = CI.anvilSpot(char, root, look, want, T)
	setCd(char, id, T.cooldown, player)
	Lab.stats.swings += 1
	CI.stats.glues = (CI.stats.glues or 0) + 1
	consume(tool, def, T.flight + 0.3)
	seq += 1
	puddles[seq] = { id = id, T = T, char = char, spot = spot, solid = solid, t0 = now() + T.flight, t1 = now() + T.flight + T.life,
		tick = 0, stuck = {}, token = seq }
	fxAll("cglue", id, char, root.Position + Vector3.new(0, 1.5, 0), spot, T.flight, T.radius, T.life, solid, seq)
	return true
end
function CI.stepPuddles()
	local t = now()
	for tok, P in pairs(puddles) do
		local T = P.T
		if t >= P.t1 or not P.solid then
			if t >= P.t0 then
				puddles[tok] = nil
				fxAll("cglueEnd", P.id, tok)
			end
		elseif t >= P.t0 and t >= P.tick then
			P.tick = t + 0.2
			for _, e in ipairs(CombatUtil.inRadius(P.spot + Vector3.new(0, 3, 0), P.char, T.radius + 1)) do
				local off = flat(e.root.Position - P.spot)
				local dy = e.root.Position.Y - P.spot.Y
				if off.Magnitude <= T.radius and dy > 0 and dy < T.height and not CombatUtil.isProtected(e.model) then
					local hum = e.model:FindFirstChildOfClass("Humanoid")
					if hum then
						local ok = pcall(CombatUtil.setMod, hum, "citem_glue", { mult = T.slow, jumpMult = T.jumpMult or 0.4 }, T.hold) -- v729: glue keeps a small hop (was noJump: a corner trap)
						if ok and not P.stuck[e.model] then
							P.stuck[e.model] = true
							CI.stats.glued = (CI.stats.glued or 0) + 1
							fxAll("cglueStuck", P.id, e.model, e.root.Position)
						end
					end
				end
			end
		end
	end
end

-- ============================================================================================================
-- 11. STICKY BOMB (itemsC2 r1)  lob it at a spot (34 studs): it STICKS to the first fighter within 3.5 studs of where it
--     lands (else to the floor) and blows up 1.8 s later: everyone within 7 studs is blasted away from it (34 -> 20);
--     the one wearing it is blasted the way the bomb flew (36). Into the gap = it sinks, no blast. Never the thrower.
-- ============================================================================================================
local stickies = {}
CI.stickies = stickies
local function sticky(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if not isRelease(a) then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	local look = lookDir(root, a)
	local want = a.pos
	if isBot and not finite(want) then want = botSpot(char, root, look, T.range) end
	local spot, solid = CI.anvilSpot(char, root, look, want, T)
	setCd(char, id, T.cooldown, player)
	Lab.stats.swings += 1
	CI.stats.stickies = (CI.stats.stickies or 0) + 1
	consume(tool, def, T.flight + T.fuse + 0.3)
	seq += 1
	local throwDir = flat(spot - root.Position)
	stickies[seq] = { id = id, T = T, char = char, knocker = knocker, ownerId = ownerId, spot = spot, solid = solid,
		land = now() + T.flight, boom = now() + T.flight + T.fuse, landed = false, on = nil,
		dir = throwDir.Magnitude > 0.5 and throwDir.Unit or look, token = seq }
	fxAll("csticky", id, char, root.Position + Vector3.new(0, 1.5, 0), spot, T.flight, T.fuse, T.radius, solid, seq)
	return true
end
function CI.stepStickies()
	local t = now()
	for tok, B in pairs(stickies) do
		local T = B.T
		if not B.landed and t >= B.land then
			B.landed = true
			-- the nearest fighter to the landing spot (feet within reach) wears it
			local best, bd = nil, T.stickR
			for _, e in ipairs(CombatUtil.inRadius(B.spot + Vector3.new(0, 3, 0), B.char, T.stickR + 3)) do
				local d = flat(e.root.Position - B.spot).Magnitude
				local dy = e.root.Position.Y - B.spot.Y
				if d <= bd and dy > -2 and dy < 7 then best, bd = e, d end
			end
			if best then
				B.on = best
				fxAll("cstickyOn", B.id, tok, best.model, best.root.Position)
			elseif not B.solid then
				stickies[tok] = nil
				fxAll("cstickyEnd", B.id, tok, B.spot, false)
			end
		end
		if stickies[tok] and B.landed and t >= B.boom then
			stickies[tok] = nil
			local c = B.spot
			if B.on then
				if B.on.root.Parent and B.on.model.Parent then c = B.on.root.Position - Vector3.new(0, 1, 0) else B.on = nil end
			end
			CI.stats.stickyBooms = (CI.stats.stickyBooms or 0) + 1
			fxAll("cstickyEnd", B.id, tok, c, true, T.radius)
			for _, e in ipairs(CombatUtil.inRadius(c, B.char, T.radius + 3)) do
				local f = flat(e.root.Position - c)
				local d = (e.root.Position - c).Magnitude
				if B.on and e.model == B.on.model then
					hit(e, B.dir, T.knockOn, T.lift, B.knocker, B.ownerId, B.id, "sticky")
				elseif d <= T.radius then
					local k = math.clamp(d / T.radius, 0, 1)
					hit(e, f.Magnitude > 0.3 and f.Unit or B.dir, T.knockNear + (T.knockFar - T.knockNear) * k, T.lift, B.knocker, B.ownerId, B.id, "blast")
				end
			end
		end
	end
end

-- ============================================================================================================
-- 12. BUMPER POST (itemsC2 r1)  plant a pinball bumper on the ground at the crosshair (16 studs) for 12 s: any enemy who
--     comes within 3.4 studs of it is BOINGED away (30, lift 0.35; 0.7 s per person). Never you. 2 alive per owner max.
-- ============================================================================================================
local bumpers = {}
CI.bumpers = bumpers
local function bumper(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if not isRelease(a) then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	local look = lookDir(root, a)
	local want = a.pos
	if isBot and not finite(want) then want = botSpot(char, root, look, T.range) end
	local spot, solid = CI.anvilSpot(char, root, look, want, T)
	if not solid then
		setCd(char, id, T.missCd, player)
		fxAll("cbumperNo", id, char, spot)
		return false -- nothing to stand it on: no post spent
	end
	setCd(char, id, T.cooldown, player)
	Lab.stats.swings += 1
	CI.stats.bumpers = (CI.stats.bumpers or 0) + 1
	consume(tool, def, T.rise + 0.3)
	-- at most T.maxAlive per owner: the oldest goes
	local mine = {}
	for tok, P in pairs(bumpers) do if P.char == char then table.insert(mine, tok) end end
	table.sort(mine)
	while #mine >= T.maxAlive do
		local old = table.remove(mine, 1)
		bumpers[old] = nil
		fxAll("cbumperEnd", id, old)
	end
	seq += 1
	bumpers[seq] = { id = id, T = T, char = char, knocker = knocker, ownerId = ownerId, spot = spot, t0 = now() + T.rise,
		t1 = now() + T.rise + T.life, cd = {}, token = seq }
	fxAll("cbumper", id, char, spot, T.rise, T.life, T.radius, seq)
	return true
end
function CI.stepBumpers()
	local t = now()
	for tok, P in pairs(bumpers) do
		local T = P.T
		if t >= P.t1 or not P.char.Parent then
			bumpers[tok] = nil
			fxAll("cbumperEnd", P.id, tok)
		elseif t >= P.t0 then
			for _, e in ipairs(CombatUtil.inRadius(P.spot + Vector3.new(0, 3, 0), P.char, T.radius + T.height)) do
				local f = flat(e.root.Position - P.spot)
				local dy = e.root.Position.Y - P.spot.Y
				if f.Magnitude <= T.radius and dy > -1 and dy < T.height and (P.cd[e.model] or 0) <= t then
					P.cd[e.model] = t + T.perCd
					local dir = f.Magnitude > 0.2 and f.Unit or flat(e.root.CFrame.LookVector * -1)
					if dir.Magnitude < 0.1 then dir = Vector3.new(1, 0, 0) end
					CI.stats.boings = (CI.stats.boings or 0) + 1
					local ok = hit(e, dir.Unit, T.knock, T.lift, P.knocker, P.ownerId, P.id, "bumper")
					fxAll("cbumperHit", P.id, tok, e.model, P.spot, ok ~= false)
				end
			end
		end
	end
end

-- ============================================================================================================
-- 13. BEAR TRAP (itemsC2 r1)  set a trap on the ground at the crosshair (12 studs). It arms after 0.6 s and waits 25 s.
--     The first enemy who steps on it (2.3 studs) is SNAPPED: can't move or jump for 1.4 s (knockback still works on
--     them). Shields / immunity walk over it. Never you. 2 set per owner max.
-- ============================================================================================================
local traps = {}
CI.traps = traps
local function beartrap(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if not isRelease(a) then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	local look = lookDir(root, a)
	local want = a.pos
	if isBot and not finite(want) then want = botSpot(char, root, look, T.range) end
	local spot, solid = CI.anvilSpot(char, root, look, want, T)
	if not solid then
		setCd(char, id, T.missCd, player)
		fxAll("ctrapNo", id, char, spot)
		return false
	end
	setCd(char, id, T.cooldown, player)
	Lab.stats.swings += 1
	CI.stats.traps = (CI.stats.traps or 0) + 1
	consume(tool, def, T.arm + 0.3)
	local mine = {}
	for tok, P in pairs(traps) do if P.char == char then table.insert(mine, tok) end end
	table.sort(mine)
	while #mine >= T.maxAlive do
		local old = table.remove(mine, 1)
		traps[old] = nil
		fxAll("ctrapEnd", id, old, false)
	end
	seq += 1
	traps[seq] = { id = id, T = T, char = char, knocker = knocker, spot = spot, t0 = now() + T.arm, t1 = now() + T.arm + T.life, token = seq }
	fxAll("ctrap", id, char, spot, T.arm, T.life, seq)
	return true
end
function CI.stepTraps()
	local t = now()
	for tok, P in pairs(traps) do
		local T = P.T
		if t >= P.t1 or not P.char.Parent then
			traps[tok] = nil
			fxAll("ctrapEnd", P.id, tok, false)
		elseif t >= P.t0 then
			for _, e in ipairs(CombatUtil.inRadius(P.spot + Vector3.new(0, 3, 0), P.char, T.radius + 4)) do
				local f = flat(e.root.Position - P.spot)
				local feet = e.root.Position.Y - 3 - P.spot.Y
				if traps[tok] and f.Magnitude <= T.radius and feet > -1.5 and feet < T.height and not CombatUtil.isProtected(e.model) then
					local hum = e.model:FindFirstChildOfClass("Humanoid")
					local ok = hum and pcall(CombatUtil.setMod, hum, "citem_trap", { freeze = true, noJump = true, noExtend = true }, T.hold)
					traps[tok] = nil
					CI.stats.snaps = (CI.stats.snaps or 0) + 1
					if KnockTag and P.knocker then pcall(function() KnockTag:tag(e.model, P.knocker) end) end
					fxAll("ctrapSnap", P.id, tok, e.model, P.spot, T.hold)
					fxAll("ctrapCount", P.id, e.model, T.hold) -- v730: the visible escape countdown
				end
			end
		end
	end
end

-- ============================================================================================================
-- 14. THUNDER CLOUD (itemsC2 r2; Nov 2 day: rolls straight onto the aimed spot, no hunting)  a storm cloud forms near the crosshair spot (40 studs), drifts toward the nearest enemy
--     under it (16 studs) at 11 studs/s for 2.4 s (you can outrun it: walking is 16), then a lightning bolt strikes the
--     ground under it: everyone within 5.5 studs is blasted away from the strike (34, lift 0.6). Never you.
-- ============================================================================================================
local clouds = {}
CI.clouds = clouds
local function thundercloud(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if not isRelease(a) then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	local look = lookDir(root, a)
	local want = a.pos
	if isBot and not finite(want) then want = botSpot(char, root, look, T.range) end
	local spot = CI.anvilSpot(char, root, look, want, T)
	-- Nov 2 day pass: no hunting. The cloud forms a little SHORT of the aimed spot and rolls straight onto it, so the
	-- lightning lands exactly where you aimed when the time is up (its shadow shows the way; anyone can step out).
	local d = flat(spot - root.Position)
	if d.Magnitude < 0.1 then d = flat(look) end
	d = d.Magnitude > 0.1 and d.Unit or Vector3.new(0, 0, -1)
	local st = spot - d * ((T.drift or 3) * T.hunt)
	local g = floorAt(st, 10, 14)
	local startPos = Vector3.new(st.X, g and g.Y or spot.Y, st.Z)
	setCd(char, id, T.cooldown, player)
	Lab.stats.swings += 1
	CI.stats.clouds = (CI.stats.clouds or 0) + 1
	consume(tool, def, T.form + T.hunt + 0.3)
	seq += 1
	clouds[seq] = { id = id, T = T, char = char, knocker = knocker, ownerId = ownerId, pos = startPos, start = startPos, goal = spot,
		from = root.Position, t0 = now() + T.form, t1 = now() + T.form + T.hunt, last = now(), token = seq }
	fxAll("ccloud", id, char, startPos, T.height, T.form, T.hunt, T.radius, seq)
	return true
end
function CI.stepClouds(dt)
	local t = now()
	for tok, Cl in pairs(clouds) do
		local T = Cl.T
		local step = math.min(t - Cl.last, 0.1)
		Cl.last = t
		if t >= Cl.t0 and t < Cl.t1 then
			-- Nov 2 day pass: a straight, steady roll from where it formed onto the aimed spot (no hunting anyone)
			local k = math.clamp((t - Cl.t0) / math.max(T.hunt, 0.05), 0, 1)
			local np = Cl.start:Lerp(Cl.goal, k)
			local g = floorAt(np, 10, 14)
			Cl.pos = Vector3.new(np.X, g and g.Y or Cl.pos.Y, np.Z)
			if t >= (Cl.nextSend or 0) then -- 5 updates a second for everyone's cloud (clients glide between them)
				Cl.nextSend = t + 0.2
				fxAll("ccloudPos", Cl.id, tok, Cl.pos)
			end
		elseif t >= Cl.t1 then
			clouds[tok] = nil
			CI.stats.strikes = (CI.stats.strikes or 0) + 1
			if Cl.goal then Cl.pos = Cl.goal end -- Nov 2 day: the bolt lands exactly on the aimed spot
			local c = Cl.pos
			fxAll("ccloudStrike", Cl.id, tok, c, T.radius, T.height)
			for _, e in ipairs(CombatUtil.inRadius(c + Vector3.new(0, 3, 0), Cl.char, T.radius + 6)) do
				local f = flat(e.root.Position - c)
				local dy = e.root.Position.Y - c.Y
				if f.Magnitude <= T.radius and dy > -2 and dy < T.height then
					local dir = f.Magnitude > 0.4 and f.Unit or flat(c - Cl.from)
					if dir.Magnitude < 0.1 then dir = Vector3.new(1, 0, 0) end
					hit(e, dir.Unit, T.knock, T.lift, Cl.knocker, Cl.ownerId, Cl.id, "zap")
				end
			end
		end
	end
end

-- ============================================================================================================
-- 15. SMOKE BOMB (itemsC2 r2)  slam it at your feet: a thick smoke cloud (9 studs) hangs there for 6 s (nobody outside can
--     see in; inside you can see out) and you get a 2.5 s burst of speed (x1.3) to slip away. Escape tool.
-- ============================================================================================================
local smokes = {}
CI.smokes = smokes
local function smokebomb(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if not isRelease(a) then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	setCd(char, id, T.cooldown, player)
	Lab.stats.swings += 1
	CI.stats.smokes = (CI.stats.smokes or 0) + 1
	consume(tool, def, 0.3)
	local g = floorAt(root.Position, 1, 10)
	local spot = g or (root.Position - Vector3.new(0, 3, 0))
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then pcall(CombatUtil.setMod, hum, "citem_smoke", { mult = T.speedMult }, T.speedTime) end
	seq += 1
	smokes[seq] = { id = id, char = char, spot = spot, t1 = now() + T.life, radius = T.radius }
	fxAll("csmoke", id, char, spot, T.radius, T.life, T.speedTime, seq)
	return true
end
-- bots lose anyone standing in a smoke cloud: BotAI drops / never picks a target with FlashCloak = true (the Lightning Cloak
-- blessing's flag; nothing else reads it and players see nothing from it). We only clear the flag on fighters WE flagged.
local smokeHidden = setmetatable({}, { __mode = "k" })
CI.smokeHidden = smokeHidden
function CI.stepSmokes()
	local t = now()
	local inside = {}
	for tok, S2 in pairs(smokes) do
		if t >= S2.t1 then smokes[tok] = nil
		else
			for _, e in ipairs(CombatUtil.inRadius(S2.spot + Vector3.new(0, 2.5, 0), nil, S2.radius or 9)) do inside[e.model] = true end
		end
	end
	for m in pairs(inside) do
		if not smokeHidden[m] and not m:GetAttribute("FlashCloak") then
			smokeHidden[m] = true
			m:SetAttribute("FlashCloak", true)
		end
	end
	for m in pairs(smokeHidden) do
		if not inside[m] then
			smokeHidden[m] = nil
			if m.Parent and m:GetAttribute("FlashCloak") == true then m:SetAttribute("FlashCloak", nil) end
		end
	end
end

-- ============================================================================================================
-- 16. BOLA (itemsC2 r2)  whirl and throw it down your aim line (30 studs): the first fighter it reaches is TANGLED for 2.5 s
--     (half speed, no jumping) and nudged along the throw (8). A wall stops it; Shields block it; a miss keeps the bola.
-- ============================================================================================================
local function bola(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if not isRelease(a) then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	local o = root.Position + Vector3.new(0, 1.2, 0)
	local d = nil
	if typeof(a.dir) == "Vector3" and finite(a.dir) and a.dir.Magnitude > 0.1 then d = a.dir.Unit end
	if finite(a.pos) and (a.pos - o).Magnitude > 2 then d = (a.pos - o).Unit end
	if not d then d = lookDir(root, a) end
	if d.Y > 0.6 or d.Y < -0.8 then d = Vector3.new(d.X, math.clamp(d.Y, -0.8, 0.6), d.Z).Unit end
	local best, bt = nil, math.huge
	for _, e in ipairs(CombatUtil.inRadius(o, char, T.range + 2)) do
		local dist, tt = rayDist(o, d, e.root.Position)
		local slack = T.width + (isBot and 3 or 0)
		if tt > 1 and tt <= T.range and dist <= slack and tt < bt then best, bt = e, tt end
	end
	if best then
		local hitW = Workspace:Raycast(o, best.root.Position - o, rayParams(char))
		if hitW and not (hitW.Instance and hitW.Instance:IsDescendantOf(best.model)) then best = nil end
	end
	if not best then
		setCd(char, id, T.missCd, player)
		fxAll("cbolaMiss", id, char, o, d, T.range)
		return true
	end
	local e = best
	-- OFFLINE TRIAL (roster: Bola): a target still scrambling from the last wrap REFUSES the throw: no charge
	-- spent, only the short miss cooldown, blocked feedback. Recovery window, not a helpless combo.
	if (e.model:GetAttribute("SOPBolasRecovUntil") or 0) > os.clock() then
		setCd(char, id, T.missCd, player)
		fxAll("cbolaBlock", id, char, e.model, e.root.Position, 0)
		return true
	end
	setCd(char, id, T.cooldown, player)
	Lab.stats.swings += 1
	CI.stats.bolas = (CI.stats.bolas or 0) + 1
	consume(tool, def, 0.4)
	local fly = bt / T.speed
	if CombatUtil.isProtected(e.model) or parrying(e.model) then
		hit(e, flat(d), 0, 0, knocker, ownerId, id, "bola")
		fxAll("cbolaBlock", id, char, e.model, e.root.Position, fly)
		return true
	end
	local hum = e.model:FindFirstChildOfClass("Humanoid")
	local ok = hum and pcall(CombatUtil.setMod, hum, "citem_bola", { mult = T.slow, noJump = true }, T.hold + fly)
	if KnockTag and knocker then pcall(function() KnockTag:tag(e.model, knocker) end) end
	local fd = flat(d)
	hit(e, fd.Magnitude > 0.1 and fd.Unit or lookDir(root, a), T.knock, T.lift, knocker, ownerId, id, "bola")
	CI.stats.tangled = (CI.stats.tangled or 0) + 1
	fxAll("cbola", id, char, e.model, fly, T.hold)
	-- OFFLINE TRIAL (roster: Bola): the wrap breaks on the first NEW strong knock after it lands (the landing
	-- knock itself, already on the root when this watcher starts, does not count). Either way, once the wrap
	-- ends a 1.5 s recovery grace refuses an instant re-wrap (handled above, before the charge is spent).
	if ok and hum then
		local eroot = e.root
		local model = e.model
		local preKnock = eroot:FindFirstChild("SOPItemKnock")
		task.spawn(function()
			local t0 = os.clock()
			local broke = false
			while os.clock() - t0 < T.hold + fly do
				if not (hum.Parent and eroot.Parent) then break end
				local k2 = eroot:FindFirstChild("SOPItemKnock")
				if k2 and k2 ~= preKnock then broke = true break end
				task.wait(0.1)
			end
			if broke and hum.Parent then
				pcall(CombatUtil.clearMod, hum, "citem_bola")
				fxAll("cbolaFree", id, char, model)
			end
			if model.Parent then
				model:SetAttribute("SOPBolasRecovUntil", os.clock() + 1.5)
			end
		end)
	end
	return true
end

-- ============================================================================================================
-- 17. FRYING PAN (itemsC2 r3)  raise it for a 0.6 s PARRY window: any hit on you in that window (a punch, a slam, an arrow)
--     is cancelled and the attacker is blown away (38). Uses the game's own parry path (ItemHandler.push -> SOPParryUntil ->
--     LabItemsServer's Lab.onParry: PARRY! effect, short cooldown on a landed parry). 3 raises.
-- ============================================================================================================
local function fryingpan(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if not isRelease(a) then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	setCd(char, id, T.cooldown, player) -- cut to T.parryCooldown by Lab.onParry when a parry lands
	Lab.stats.swings += 1
	CI.stats.pans = (CI.stats.pans or 0) + 1
	consume(tool, def, T.window + 0.1)
	local token = (char:GetAttribute("SOPParryTok") or 0) + 1
	char:SetAttribute("SOPParryTok", token)
	char:SetAttribute("SOPParryKnock", T.reflectKnock)
	char:SetAttribute("SOPParryLift", T.reflectLift)
	char:SetAttribute("SOPParryUntil", now() + T.window)
	if Lab.parryInfo then Lab.parryInfo[char] = { id = id, T = T, player = player, token = token, landed = false } end
	fxAll("cpan", id, char, T.window)
	task.delay(T.window + 0.05, function()
		if char.Parent and char:GetAttribute("SOPParryTok") == token then char:SetAttribute("SOPParryUntil", nil) end
	end)
	return true
end

-- ============================================================================================================
-- 18. FLASH BOMB (itemsC2 r3)  lob it at the crosshair spot (30 studs): it pops in a blinding flash 0.5 s later. Everyone
--     within 16 studs who can see it (no wall between) is whited out: 1.8 s if they were facing it, 0.8 s if not; anyone
--     within 4 studs also gets a small pop (12). Never you. (The whiteout is drawn on the victim's own screen.)
-- ============================================================================================================
local flashes = {}
CI.flashes = flashes
local function flashbomb(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if not isRelease(a) then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	local look = lookDir(root, a)
	local want = a.pos
	if isBot and not finite(want) then want = botSpot(char, root, look, T.range) end
	local spot = CI.anvilSpot(char, root, look, want, T)
	setCd(char, id, T.cooldown, player)
	Lab.stats.swings += 1
	CI.stats.flashes = (CI.stats.flashes or 0) + 1
	consume(tool, def, T.flight + 0.3)
	seq += 1
	flashes[seq] = { id = id, T = T, char = char, knocker = knocker, ownerId = ownerId, spot = spot, at = now() + T.flight, token = seq }
	fxAll("cflash", id, char, root.Position + Vector3.new(0, 1.5, 0), spot, T.flight, seq)
	return true
end
function CI.stepFlashes()
	local t = now()
	for tok, F in pairs(flashes) do
		if t >= F.at then
			flashes[tok] = nil
			local T = F.T
			local c = F.spot + Vector3.new(0, 1, 0)
			local blind = {}
			for _, e in ipairs(CombatUtil.inRadius(c, F.char, T.radius)) do
				local to = e.root.Position + Vector3.new(0, 1.5, 0)
				local wall = Workspace:Raycast(c, to - c, rayParams(F.char))
				local seen = not wall or (wall.Instance and wall.Instance:IsDescendantOf(e.model))
				if seen and not CombatUtil.isProtected(e.model) then
					local f = flat(c - e.root.Position)
					local lk = flat(e.root.CFrame.LookVector)
					local facing = f.Magnitude < 2 or (lk.Magnitude > 0.1 and f.Unit:Dot(lk.Unit) > 0.25)
					local dur = facing and T.blindFull or T.blindSide
					table.insert(blind, { e.model, dur })
					CI.stats.blinded = (CI.stats.blinded or 0) + 1
					if (e.root.Position - c).Magnitude <= T.popR then
						local fd = flat(e.root.Position - c)
						hit(e, fd.Magnitude > 0.3 and fd.Unit or Vector3.new(1, 0, 0), T.pop, T.popLift, F.knocker, F.ownerId, F.id, "flash")
					end
				end
			end
			fxAll("cflashPop", F.id, tok, c, T.radius, blind)
		end
	end
end

-- ============================================================================================================
-- 19. GRABBY HAND (itemsC2 r3)  a big foam hand snaps out 9 studs in front of you (60 degree cone): it GRABS the nearest
--     fighter there, hoists them over your head for 0.6 s, then THROWS them the way you are aiming (38, lift 0.5). A wall
--     between = no grab; Shields block it; a hit on you or them mid-hold drops them. A whiff keeps the hand.
-- ============================================================================================================
local grabs = {} -- [victim model] = grab
CI.grabs = grabs
local function grabby(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if not isRelease(a) then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	local look = lookDir(root, a)
	local fl = flat(look)
	fl = fl.Magnitude > 0.1 and fl.Unit or Vector3.new(0, 0, -1)
	local best = aimLinePick(root, char, fl, T.reach, T.width or 3, grabs)
	if best then
		local w = Workspace:Raycast(root.Position, best.root.Position - root.Position, rayParams(char))
		if w and not (w.Instance and w.Instance:IsDescendantOf(best.model)) then best = nil end
	end
	if not best then
		setCd(char, id, T.missCd, player)
		fxAll("cgrabMiss", id, char, look, T.reach)
		return true
	end
	setCd(char, id, T.cooldown, player)
	Lab.stats.swings += 1
	CI.stats.grabs = (CI.stats.grabs or 0) + 1
	consume(tool, def, T.hold + 0.3)
	local e = best
	if CombatUtil.isProtected(e.model) or parrying(e.model) then
		hit(e, look, 0, 0, knocker, ownerId, id, "grab")
		fxAll("cgrabBlock", id, char, e.model, e.root.Position)
		return true
	end
	for _, nm in ipairs({ "SOPItemKnock", "LabBubbleBV", "LabLeapBV", "CTornadoBV", "CLassoBV", "CGrabBV" }) do
		local o = e.root:FindFirstChild(nm)
		if o then o:Destroy() end
	end
	if KnockTag and knocker then pcall(function() KnockTag:tag(e.model, knocker) end) end
	local bv = Instance.new("BodyVelocity")
	bv.Name = "CGrabBV"
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.P = 3000
	bv.Velocity = Vector3.new(0, 20, 0)
	bv.Parent = e.root
	grabs[e.model] = { id = id, T = T, e = e, bv = bv, char = char, root = root, knocker = knocker, ownerId = ownerId, t0 = now(),
		look = look, aimDir = a.dir, aimPos = a.pos }
	e.model:SetAttribute("LastItemHit", now())
	fxAll("cgrab", id, char, e.model, T.hold)
	return true
end
local function throwDir(G)
	-- the aim at the moment of the grab: the crosshair point if it gave one, else the look direction; flat
	local d = nil
	if finite(G.aimPos) then d = flat(G.aimPos - G.root.Position) end
	if (not d or d.Magnitude < 1) and typeof(G.aimDir) == "Vector3" and finite(G.aimDir) then d = flat(G.aimDir) end
	if not d or d.Magnitude < 0.1 then d = G.look end
	return d.Unit
end
function CI.stepGrabs()
	local t = now()
	for m, G in pairs(grabs) do
		local T = G.T
		local hum = m:FindFirstChildOfClass("Humanoid")
		local ohum = G.char:FindFirstChildOfClass("Humanoid")
		local broke = not m.Parent or not G.e.root.Parent or not G.bv.Parent or not hum or hum.Health <= 0
			or not G.char.Parent or not G.root.Parent or not ohum or ohum.Health <= 0
			or G.e.root:FindFirstChild("SOPItemKnock") or G.root:FindFirstChild("SOPItemKnock")
		if broke then
			grabs[m] = nil
			if G.bv.Parent then G.bv:Destroy() end
			fxAll("cgrabEnd", G.id, m, false)
		elseif t - G.t0 >= T.hold then
			grabs[m] = nil
			if G.bv.Parent then G.bv:Destroy() end
			local d = throwDir(G)
			CI.stats.thrown = (CI.stats.thrown or 0) + 1
			hit(G.e, d, T.knock, T.lift, G.knocker, G.ownerId, G.id, "throw")
			fxAll("cgrabEnd", G.id, m, true, d)
		else
			local want = G.root.Position + Vector3.new(0, T.up, 0) + G.look * 0.6
			local v = (want - G.e.root.Position) / 0.12
			if v.Magnitude > 60 then v = v.Unit * 60 end
			G.bv.Velocity = v + flat(G.root.AssemblyLinearVelocity or Vector3.zero)
		end
	end
end

-- itemsC2 r4 shared: the first fighter on a throw line (the Bola's pick: crosshair line, slack, a wall in between blocks)
local function linePick(char, root, a, T, isBot)
	local o = root.Position + Vector3.new(0, 1.2, 0)
	local d = nil
	if typeof(a.dir) == "Vector3" and finite(a.dir) and a.dir.Magnitude > 0.1 then d = a.dir.Unit end
	if finite(a.pos) and (a.pos - o).Magnitude > 2 then d = (a.pos - o).Unit end
	if not d then d = lookDir(root, a) end
	if d.Y > 0.6 or d.Y < -0.8 then d = Vector3.new(d.X, math.clamp(d.Y, -0.8, 0.6), d.Z).Unit end
	local best, bt = nil, math.huge
	for _, e in ipairs(CombatUtil.inRadius(o, char, T.range + 2)) do
		local dist, tt = rayDist(o, d, e.root.Position)
		local slack = T.width + (isBot and 3 or 0)
		if tt > 1 and tt <= T.range and dist <= slack and tt < bt then best, bt = e, tt end
	end
	if best then
		local hitW = Workspace:Raycast(o, best.root.Position - o, rayParams(char))
		if hitW and not (hitW.Instance and hitW.Instance:IsDescendantOf(best.model)) then best = nil end
	end
	return best, bt, o, d
end

-- ============================================================================================================
-- 20. SPUD BOMB (itemsC2 r4; was "Hot Potato", renamed r10: a blessing has that name)  throw it down your aim line (30 studs): the first fighter it reaches is HOLDING THE POTATO.
--     It explodes 4 s later and blasts whoever holds it then (40). The holder can PASS it by touching anyone else (3.5 studs;
--     not straight back to who gave it for 1 s, and never to you). Shield at the bang blocks it. A miss keeps the potato.
-- ============================================================================================================
local potatoes = {} -- [token] = potato
CI.potatoes = potatoes
local function holding(model)
	for _, p in pairs(potatoes) do if p.holder.model == model then return true end end
	return false
end
local function hotpotato(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if not isRelease(a) then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	local best, bt, o, d = linePick(char, root, a, T, isBot)
	if best and holding(best.model) then best = nil end
	if not best then
		setCd(char, id, T.missCd, player)
		fxAll("cpotatoMiss", id, char, o, d, T.range)
		return true
	end
	setCd(char, id, T.cooldown, player)
	Lab.stats.swings += 1
	CI.stats.potatoes = (CI.stats.potatoes or 0) + 1
	consume(tool, def, 0.4)
	local fly = bt / T.speed
	if CombatUtil.isProtected(best.model) or parrying(best.model) then
		hit(best, flat(d).Magnitude > 0.1 and flat(d).Unit or lookDir(root, a), 0, 0, knocker, ownerId, id, "potato")
		fxAll("cpotatoBlock", id, char, best.model, best.root.Position, fly)
		return true
	end
	seq += 1
	potatoes[seq] = { id = id, T = T, char = char, knocker = knocker, ownerId = ownerId, holder = best, prev = char,
		lastPass = now() + fly, boom = now() + fly + T.fuse, token = seq, passes = 0 }
	if KnockTag and knocker then pcall(function() KnockTag:tag(best.model, knocker) end) end
	fxAll("cpotato", id, char, best.model, fly, T.fuse, seq)
	return true
end
function CI.stepPotatoes()
	local t = now()
	for tok, p in pairs(potatoes) do
		local T = p.T
		local h = p.holder
		local hum = h.model:FindFirstChildOfClass("Humanoid")
		if not h.model.Parent or not h.root.Parent or not hum or hum.Health <= 0 then
			potatoes[tok] = nil
			fxAll("cpotatoEnd", p.id, tok, "drop")
		elseif t >= p.boom then
			potatoes[tok] = nil
			local from = (p.prev and p.prev.Parent and p.prev:FindFirstChild("HumanoidRootPart")) and p.prev.HumanoidRootPart.Position or nil
			local dir = from and flat(h.root.Position - from) or Vector3.zero
			if dir.Magnitude < 0.3 then
				local lk = flat(h.root.CFrame.LookVector)
				dir = lk.Magnitude > 0.1 and -lk or Vector3.new(1, 0, 0)
			end
			CI.stats.potatoBooms = (CI.stats.potatoBooms or 0) + 1
			hit(h, dir.Unit, T.knock, T.lift, p.knocker, p.ownerId, p.id, "potato")
			fxAll("cpotatoEnd", p.id, tok, "boom", h.model, h.root.Position)
		elseif t - p.lastPass >= T.passCd then
			-- bots don't know to run at people with it, so a bot holder passes from a bit farther away
			local pr = T.passR + ((Players:GetPlayerFromCharacter(h.model) == nil) and (T.botPassBonus or 0) or 0)
			local best, bd = nil, pr + 0.01
			for _, e in ipairs(CombatUtil.inRadius(h.root.Position, h.model, pr + 1)) do
				local okTo = e.model ~= p.char and not holding(e.model) and not (e.model == p.prev and t - p.lastPass < T.backCd)
				local dd = (e.root.Position - h.root.Position).Magnitude
				if okTo and dd <= pr and dd < bd then best, bd = e, dd end
			end
			if best then
				p.prev = h.model
				p.holder = best
				p.lastPass = t
				p.passes += 1
				CI.stats.potatoPasses = (CI.stats.potatoPasses or 0) + 1
				fxAll("cpotatoPass", p.id, tok, h.model, best.model, p.boom - t)
			end
		end
	end
end

-- ============================================================================================================
-- 21. WIND-UP CHOMPER (itemsC2 r4; Nov 2 day: marches straight, no seeking)  set down a clattering wind-up teeth toy: it waddles forward (13 studs/s), turns toward the
--     nearest enemy within 14 studs and CHOMPS the first one it reaches (30). Walls turn it round; it walks off edges (and
--     falls in the water). Runs 6 s. Never you. Shield blocks the chomp.
-- ============================================================================================================
local chompers = {}
CI.chompers = chompers
local function chomper(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if not isRelease(a) then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	local look = lookDir(root, a)
	local g = floorAt(root.Position + look * 2.5, 2, 8)
	if not g then return false end -- nothing to put it down on (no use spent)
	setCd(char, id, T.cooldown, player)
	Lab.stats.swings += 1
	CI.stats.chompers = (CI.stats.chompers or 0) + 1
	consume(tool, def, T.life + 0.3)
	seq += 1
	chompers[seq] = { id = id, T = T, char = char, knocker = knocker, ownerId = ownerId, pos = Vector3.new(g.X, g.Y, g.Z), dir = look,
		t0 = now(), sent = 0, fall = nil, token = seq }
	fxAll("cchomp", id, char, chompers[seq].pos, look, T.life, seq)
	return true
end
function CI.stepChompers(dt)
	local t = now()
	for tok, c in pairs(chompers) do
		local T = c.T
		if t - c.t0 >= T.life or not c.char.Parent then
			chompers[tok] = nil
			fxAll("cchompEnd", c.id, tok, c.pos, "stop")
		elseif c.fall then
			c.pos += Vector3.new(0, -30 * dt, 0) + c.dir * 4 * dt
			if t - c.fall > 1.2 then chompers[tok] = nil fxAll("cchompEnd", c.id, tok, c.pos, "fell") end
		else
			-- Nov 2 day pass (no homing): it marches straight the way you aimed; only walls turn it
			-- chomp anyone right at its teeth
			local bitten = nil
			for _, e in ipairs(CombatUtil.inRadius(c.pos + Vector3.new(0, 2, 0), c.char, T.bite + 2)) do
				local f = flat(e.root.Position - c.pos)
				local dy = e.root.Position.Y - c.pos.Y
				if f.Magnitude <= T.bite and dy > -1 and dy < 5 then bitten = e break end
			end
			if bitten then
				chompers[tok] = nil
				CI.stats.chomps = (CI.stats.chomps or 0) + 1
				local fd = flat(bitten.root.Position - c.pos)
				local dir = (c.dir + (fd.Magnitude > 0.2 and fd.Unit or Vector3.zero))
				dir = flat(dir).Magnitude > 0.1 and flat(dir).Unit or c.dir
				hit(bitten, dir, T.knock, T.lift, c.knocker, c.ownerId, c.id, "chomp")
				fxAll("cchompEnd", c.id, tok, c.pos, "chomp", bitten.model)
			else
				local step = T.speed * dt
				local wall = Workspace:Raycast(c.pos + Vector3.new(0, 0.8, 0), c.dir * (step + 0.8), rayParams(c.char))
				if wall and wall.Normal and math.abs(wall.Normal.Y) < 0.5 then
					local n = flat(wall.Normal)
					c.dir = n.Magnitude > 0.1 and flat(c.dir - 2 * c.dir:Dot(n.Unit) * n.Unit).Unit or -c.dir
				else
					local p = c.pos + c.dir * step
					local g = floorAt(p, 1.5, 3)
					if g then c.pos = Vector3.new(p.X, g.Y, p.Z)
					else
						c.pos = p
						c.fall = t
						fxAll("cchompFall", c.id, tok, c.pos, c.dir)
					end
				end
				if t - c.sent >= 0.2 then
					c.sent = t
					fxAll("cchompPos", c.id, tok, c.pos, c.dir)
				end
			end
		end
	end
end

-- ============================================================================================================
-- 22. CACTUS SUIT (itemsC2 r4)  pull on a spiky cactus suit for 6 s: anyone who comes within 3.6 studs of you is pricked and
--     bounced away (24; each person at most once every 0.9 s). Counters rushers, grabbers and close-up punchers. Never hurts
--     you; Shields block a prick.
-- ============================================================================================================
local cacti = {}
CI.cacti = cacti
local function cactussuit(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if not isRelease(a) then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	setCd(char, id, T.cooldown, player)
	Lab.stats.swings += 1
	CI.stats.cacti = (CI.stats.cacti or 0) + 1
	consume(tool, def, T.life + 0.2)
	cacti[char] = { id = id, T = T, root = root, knocker = knocker, ownerId = ownerId, t1 = now() + T.life, last = {} }
	char:SetAttribute("CCactusUntil", now() + T.life)
	fxAll("ccactus", id, char, T.life)
	return true
end
function CI.stepCacti()
	local t = now()
	for char, c in pairs(cacti) do
		local T = c.T
		local hum = char:FindFirstChildOfClass("Humanoid")
		if t >= c.t1 or not char.Parent or not c.root.Parent or not hum or hum.Health <= 0 then
			cacti[char] = nil
			if char.Parent then char:SetAttribute("CCactusUntil", nil) end
			fxAll("ccactusEnd", c.id, char)
		else
			for _, e in ipairs(CombatUtil.inRadius(c.root.Position, char, T.radius)) do
				if t - (c.last[e.model] or -99) >= T.everyEach then
					c.last[e.model] = t
					local f = flat(e.root.Position - c.root.Position)
					local dir = f.Magnitude > 0.2 and f.Unit or flat(c.root.CFrame.LookVector).Unit
					CI.stats.pricks = (CI.stats.pricks or 0) + 1
					hit(e, dir, T.knock, T.lift, c.knocker, c.ownerId, c.id, "prick")
					fxAll("ccactusPrick", c.id, char, e.model, e.root.Position)
				end
			end
		end
	end
end

-- ============================================================================================================
-- 23. TRIP WIRE (itemsC2 r7)  string a wire along the floor from your feet to the spot you aim at (up to 14 studs). After
--     0.5 s it is armed for 15 s: anyone who RUNS across it trips: thrown forward the way they were going (20, low) and can't
--     jump for 0.8 s. Standing or walking slowly over it does nothing; 3 trips and it snaps. Never you.
-- ============================================================================================================
local wires = {}
CI.wires = wires
local function segDist(p, a, b)
	local ab = flat(b - a)
	local ap = flat(p - a)
	local L2 = ab:Dot(ab)
	local k = L2 > 1e-6 and math.clamp(ap:Dot(ab) / L2, 0, 1) or 0
	return (ap - ab * k).Magnitude, k
end
local function tripwire(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if not isRelease(a) then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	local look = lookDir(root, a)
	local A = floorAt(root.Position, 1, 8)
	if not A then return false end -- in the air: nothing to tie it to
	local want = a.pos
	if isBot and not finite(want) then want = A + look * T.range end
	if not finite(want) then want = A + look * T.range end
	local f = flat(want - A)
	if f.Magnitude > T.range then f = f.Unit * T.range end
	if f.Magnitude < T.minLen then f = (f.Magnitude > 0.1 and f.Unit or look) * T.minLen end
	local Bp = floorAt(A + f + Vector3.new(0, 3, 0), 1, 8)
	if not Bp or math.abs(Bp.Y - A.Y) > 3 then
		-- the far end has no floor at about the same height: shorten to the last floor point along the line
		Bp = nil
		for i = 9, 1, -1 do
			local q = floorAt(A + f * (i / 10) + Vector3.new(0, 3, 0), 1, 8)
			if q and math.abs(q.Y - A.Y) <= 3 and (f * (i / 10)).Magnitude >= T.minLen then Bp = q break end
		end
		if not Bp then return false end
	end
	setCd(char, id, T.cooldown, player)
	Lab.stats.swings += 1
	CI.stats.wires = (CI.stats.wires or 0) + 1
	consume(tool, def, 0.4)
	seq += 1
	wires[seq] = { id = id, T = T, char = char, knocker = knocker, ownerId = ownerId, a = A, b = Bp, armAt = now() + T.arm,
		t1 = now() + T.arm + T.life, trips = 0, last = {}, token = seq }
	fxAll("cwire", id, char, A, Bp, T.arm, T.life, seq)
	return true
end
function CI.stepWires()
	local t = now()
	for tok, w in pairs(wires) do
		local T = w.T
		if t >= w.t1 or w.trips >= T.maxTrips or not w.char.Parent then
			wires[tok] = nil
			fxAll("cwireEnd", w.id, tok, w.trips >= T.maxTrips)
		elseif t >= w.armAt then
			local mid = (w.a + w.b) / 2
			local half = flat(w.b - w.a).Magnitude / 2
			for _, e in ipairs(CombatUtil.inRadius(mid, w.char, half + 6)) do
				local feetY = e.root.Position.Y - 3
				local d = segDist(e.root.Position, w.a, w.b)
				local wy = (w.a.Y + w.b.Y) / 2
				local v = e.root.AssemblyLinearVelocity or Vector3.zero
				local sp = flat(v)
				if d <= T.width and feetY > wy - 1.5 and feetY < wy + 1.5 and sp.Magnitude >= T.minSpeed
					and t - (w.last[e.model] or -99) >= T.again then
					w.last[e.model] = t
					w.trips += 1
					CI.stats.trips = (CI.stats.trips or 0) + 1
					local dir = sp.Unit
					if not CombatUtil.isProtected(e.model) then
						local hum = e.model:FindFirstChildOfClass("Humanoid")
						if hum then pcall(CombatUtil.setMod, hum, "citem_trip", { noJump = true }, T.noJump) end
					end
					hit(e, dir, T.knock, T.lift, w.knocker, w.ownerId, w.id, "trip")
					fxAll("ctripped", w.id, tok, e.model, e.root.Position, dir)
					if w.trips >= T.maxTrips then break end
				end
			end
		end
	end
end

-- ============================================================================================================
-- 24. SNOW PLOW (itemsC2 r7)  for 3 s you charge (x1.3 speed) behind a big plow blade: everyone the blade meets (3.4 studs in
--     front) is SHOVED ahead of you again and again (16 every 0.2 s), and when the 3 s are up everyone still on the blade
--     gets a final heave (30). Push a crowd off the edge. Never you; Shields block.
-- ============================================================================================================
local plows = {}
CI.plows = plows
local bladeHits -- v731: snowplow calls it for the early release, so forward-declare
local function snowplow(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if not isRelease(a) then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) or plows[char] then
		-- v731 (design CSV SnowPlow: "give voluntary early release"): pressing again while the plow is still out
		-- ends the charge right now with the final heave. No extra use is spent.
		local P = plows[char]
		if P and isRelease(a) then
			plows[char] = nil
			char:SetAttribute("SOPPlowUntil", nil)
			local hum2 = char:FindFirstChildOfClass("Humanoid")
			if hum2 then pcall(CombatUtil.clearMod, hum2, "citem_plow") end -- the speed boost ends with the plow
			local es, look = bladeHits(P, char)
			for _, e in ipairs(es) do
				hit(e, look, P.T.final, P.T.finalLift, P.knocker, P.ownerId, P.id, "plow")
				CI.stats.heaves = (CI.stats.heaves or 0) + 1
			end
			fxAll("cplowEnd", P.id, char, #es > 0)
		end
		return false
	end
	setCd(char, id, T.cooldown, player)
	Lab.stats.swings += 1
	CI.stats.plows = (CI.stats.plows or 0) + 1
	consume(tool, def, T.time + 0.2)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then pcall(CombatUtil.setMod, hum, "citem_plow", { mult = T.speed }, T.time) end
	plows[char] = { id = id, T = T, root = root, knocker = knocker, ownerId = ownerId, t1 = now() + T.time, last = {}, shoved = 0 }
	char:SetAttribute("SOPPlowUntil", now() + T.time) -- v731: the owner's client lets an early-release press through while this is set
	fxAll("cplow", id, char, T.time)
	return true
end
bladeHits = function(P, char)
	local look = flat(P.root.CFrame.LookVector)
	look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
	local out = {}
	for _, e in ipairs(CombatUtil.inRadius(P.root.Position + look * (P.T.reach / 2), char, P.T.reach + 2)) do
		local f = flat(e.root.Position - P.root.Position)
		local fwd = f:Dot(look)
		local side = (f - look * fwd).Magnitude
		local dy = e.root.Position.Y - P.root.Position.Y
		if fwd > 0 and fwd <= P.T.reach and side <= P.T.halfWidth and math.abs(dy) < 4 then table.insert(out, e) end
	end
	return out, look
end
function CI.stepPlows()
	local t = now()
	for char, P in pairs(plows) do
		local T = P.T
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not char.Parent or not P.root.Parent or not hum or hum.Health <= 0 then
			plows[char] = nil
			if char.Parent then char:SetAttribute("SOPPlowUntil", nil) end
			fxAll("cplowEnd", P.id, char)
		elseif t >= P.t1 then
			plows[char] = nil
			char:SetAttribute("SOPPlowUntil", nil)
			local es, look = bladeHits(P, char)
			for _, e in ipairs(es) do
				hit(e, look, T.final, T.finalLift, P.knocker, P.ownerId, P.id, "plow")
				CI.stats.heaves = (CI.stats.heaves or 0) + 1
			end
			fxAll("cplowEnd", P.id, char, #es > 0)
		else
			local es, look = bladeHits(P, char)
			for _, e in ipairs(es) do
				if t - (P.last[e.model] or -99) >= T.every then
					P.last[e.model] = t
					P.shoved += 1
					CI.stats.shoves = (CI.stats.shoves or 0) + 1
					hit(e, look, T.tick, T.tickLift, P.knocker, P.ownerId, P.id, "plow")
					fxAll("cplowShove", P.id, char, e.model, e.root.Position)
				end
			end
		end
	end
end

-- ============================================================================================================
-- DAY PASS (Nov 2 2026, lane day). WHOOPEE CUSHION  hide a cushion on the ground at the crosshair (12 studs). It arms
--     after 0.5 s and waits 25 s. The first enemy who steps on it (2.4 studs) is launched high into the air with a
--     PFFFT (power 16, lift 2.4: mostly UP, they come down close by). Shields / immunity walk over it. Never you. 2 per owner.
-- ============================================================================================================
local cushions = {}
CI.cushions = cushions
local function whoopee(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if not isRelease(a) then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	local look = lookDir(root, a)
	local want = a.pos
	if isBot and not finite(want) then want = botSpot(char, root, look, T.range) end
	local spot, solid = CI.anvilSpot(char, root, look, want, T)
	if not solid then
		setCd(char, id, T.missCd, player)
		fxAll("cwhoopNo", id, char, spot)
		return false
	end
	setCd(char, id, T.cooldown, player)
	Lab.stats.swings += 1
	CI.stats.cushions = (CI.stats.cushions or 0) + 1
	consume(tool, def, T.arm + 0.3)
	local mine = {}
	for tok, P in pairs(cushions) do if P.char == char then table.insert(mine, tok) end end
	table.sort(mine)
	while #mine >= T.maxAlive do
		local old = table.remove(mine, 1)
		cushions[old] = nil
		fxAll("cwhoopEnd", id, old)
	end
	seq += 1
	cushions[seq] = { id = id, T = T, char = char, knocker = knocker, ownerId = ownerId, spot = spot, t0 = now() + T.arm,
		t1 = now() + T.arm + T.life, token = seq }
	fxAll("cwhoop", id, char, spot, T.arm, T.life, seq)
	return true
end
function CI.stepCushions()
	local t = now()
	for tok, P in pairs(cushions) do
		local T = P.T
		if t >= P.t1 or not P.char.Parent then
			cushions[tok] = nil
			fxAll("cwhoopEnd", P.id, tok)
		elseif t >= P.t0 then
			for _, e in ipairs(CombatUtil.inRadius(P.spot + Vector3.new(0, 3, 0), P.char, T.radius + 4)) do
				local f = flat(e.root.Position - P.spot)
				local feet = e.root.Position.Y - 3 - P.spot.Y
				if cushions[tok] and f.Magnitude <= T.radius and feet > -1.5 and feet < T.height and not CombatUtil.isProtected(e.model) then
					cushions[tok] = nil
					local dir = f.Magnitude > 0.3 and f.Unit or flat(e.root.CFrame.LookVector)
					if dir.Magnitude < 0.1 then dir = Vector3.new(0, 0, 1) else dir = dir.Unit end
					local ok = hit(e, dir, T.knock, T.lift, P.knocker, P.ownerId, P.id, "launch")
					CI.stats.whoops = (CI.stats.whoops or 0) + 1
					fxAll("cwhoopPop", P.id, tok, e.model, P.spot, ok == true)
				end
			end
		end
	end
end

Lab.HANDLERS.cdrum = drum
Lab.HANDLERS.canvil = anvil
Lab.HANDLERS.ctornado = tornado
Lab.HANDLERS.cbowl = bowl
Lab.HANDLERS.ckickme = kickme
Lab.HANDLERS.canchor = anchor
Lab.HANDLERS.cbuoy = buoy
Lab.HANDLERS.classo = lasso
Lab.HANDLERS.cwreck = wreck
Lab.HANDLERS.cglue = glue
Lab.HANDLERS.csticky = sticky
Lab.HANDLERS.cbumper = bumper
Lab.HANDLERS.cbeartrap = beartrap
Lab.HANDLERS.cwhoopee = whoopee
Lab.HANDLERS.ccloud = thundercloud
Lab.HANDLERS.csmokebomb = smokebomb
Lab.HANDLERS.cbola = bola
Lab.HANDLERS.cpan = fryingpan
Lab.HANDLERS.cflash = flashbomb
Lab.HANDLERS.cgrab = grabby
Lab.HANDLERS.cpotato = hotpotato
Lab.HANDLERS.cchomp = chomper
Lab.HANDLERS.ccactus = cactussuit
Lab.HANDLERS.cwire = tripwire
Lab.HANDLERS.cplow = snowplow
-- ============================================================================================================
-- GULL CALL (Nov 5): a seagull swoops in, circles once over you, then DIVE-BOMBS the nearest enemy (the bird itself
-- is client FX; the server owns the timing and the hit, like the chomper / the tornado)
-- ============================================================================================================
local function gullcall(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if not isRelease(a) then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	-- the nearest enemy in range (nobody close: no call spent, a beat of cooldown so it can't be spammed)
	local best, bd = nil, T.range
	for _, e in ipairs(CombatUtil.inRadius(root.Position, char, T.range)) do
		local d = (e.root.Position - root.Position).Magnitude
		if d < bd then best, bd = e, d end
	end
	if not best then
		setCd(char, id, 0.8, player)
		fxAll("cgullNone", id, char, root.Position)
		return true
	end
	setCd(char, id, T.cooldown, player)
	consume(tool, def, 0.4)
	CI.stats.gulls = (CI.stats.gulls or 0) + 1
	local lockTo = best.root.Position + Vector3.new(0, 1, 0) -- revamp: commit to the last seen spot NOW; the dive does not track
	fxAll("cgull", id, char, T.warn) -- every client orbits its own gull over the owner for the warn beat
	fxAll("cgullMark", id, best.model, T.warn) -- the target sees the ring + SQUAWK
	task.delay(T.warn or 0.9, function()
		if not char.Parent then return end
		local ang = (T.warn or 0.9) * 5 -- matches the client orbit, so the dive starts where the bird is drawn
		local from = root.Position + Vector3.new(math.cos(ang) * 3, 10, math.sin(ang) * 3)
		local to = lockTo -- committed at the call; strafing during the warn + dive beats it
		fxAll("cgullDive", id, char, from, to, T.diveTime)
		task.delay((T.diveTime or 0.5) + 0.05, function()
			if not char.Parent then return end
			local divedir = flat(to - from)
			for _, e in ipairs(CombatUtil.inRadius(to, char, T.radius or 4)) do
				local f = flat(e.root.Position - from)
				hit(e, f.Magnitude > 0.2 and f.Unit or (divedir.Magnitude > 0.1 and divedir.Unit or Vector3.new(1, 0, 0)), T.knock, T.lift, knocker, ownerId, id, "gull")
			end
			fxAll("cgullHit", id, char, to)
		end)
	end)
	return true
end
Lab.HANDLERS.cgull = gullcall -- Nov 10 (Tab): Gull Call was only in CI.HANDLERS below, which nothing dispatches from, so it did nothing. Dormant while shelved.

CI.HANDLERS = { cgull = gullcall, cdrum = drum, canvil = anvil, ctornado = tornado, cbowl = bowl, ckickme = kickme, canchor = anchor, cbuoy = buoy, classo = lasso, cwreck = wreck, cglue = glue, csticky = sticky, cbumper = bumper, cbeartrap = beartrap, ccloud = thundercloud, csmokebomb = smokebomb, cbola = bola, cpan = fryingpan, cflash = flashbomb, cgrab = grabby, cpotato = hotpotato, cchomp = chomper, ccactus = cactussuit, cwire = tripwire, cplow = snowplow }

RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt, 0.1)
	local ok, err = pcall(CI.stepWaves)
	if not ok then warn("[CombatItems] drum: " .. tostring(err)) end
	ok, err = pcall(CI.stepAnvils)
	if not ok then warn("[CombatItems] anvil: " .. tostring(err)) end
	ok, err = pcall(CI.stepTornados, dt)
	if not ok then warn("[CombatItems] tornado: " .. tostring(err)) end
	ok, err = pcall(CI.stepBalls, dt)
	if not ok then warn("[CombatItems] bowl: " .. tostring(err)) end
	ok, err = pcall(CI.stepSigns)
	if not ok then warn("[CombatItems] kickme: " .. tostring(err)) end
	ok, err = pcall(CI.stepAnchors)
	if not ok then warn("[CombatItems] anchor: " .. tostring(err)) end
	ok, err = pcall(CI.stepBuoys, dt)
	if not ok then warn("[CombatItems] buoy: " .. tostring(err)) end
	ok, err = pcall(CI.stepYanks)
	if not ok then warn("[CombatItems] lasso: " .. tostring(err)) end
	ok, err = pcall(CI.stepWrecks)
	if not ok then warn("[CombatItems] wreck: " .. tostring(err)) end
	ok, err = pcall(CI.stepPuddles)
	if not ok then warn("[CombatItems] glue: " .. tostring(err)) end
	ok, err = pcall(CI.stepStickies)
	if not ok then warn("[CombatItems] sticky: " .. tostring(err)) end
	ok, err = pcall(CI.stepBumpers)
	if not ok then warn("[CombatItems] bumper: " .. tostring(err)) end
	ok, err = pcall(CI.stepTraps)
	if not ok then warn("[CombatItems] trap: " .. tostring(err)) end
	ok, err = pcall(CI.stepCushions)
	if not ok then warn("[CombatItems] cushion: " .. tostring(err)) end
	ok, err = pcall(CI.stepClouds, dt)
	if not ok then warn("[CombatItems] cloud: " .. tostring(err)) end
	ok, err = pcall(CI.stepSmokes)
	if not ok then warn("[CombatItems] smoke: " .. tostring(err)) end
	ok, err = pcall(CI.stepFlashes)
	if not ok then warn("[CombatItems] flash: " .. tostring(err)) end
	ok, err = pcall(CI.stepGrabs)
	if not ok then warn("[CombatItems] grab: " .. tostring(err)) end
	ok, err = pcall(CI.stepPotatoes)
	if not ok then warn("[CombatItems] potato: " .. tostring(err)) end
	ok, err = pcall(CI.stepChompers, dt)
	if not ok then warn("[CombatItems] chomper: " .. tostring(err)) end
	ok, err = pcall(CI.stepCacti)
	if not ok then warn("[CombatItems] cactus: " .. tostring(err)) end
	ok, err = pcall(CI.stepWires)
	if not ok then warn("[CombatItems] wire: " .. tostring(err)) end
	ok, err = pcall(CI.stepPlows)
	if not ok then warn("[CombatItems] plow: " .. tostring(err)) end
end)
-- nothing is held across rounds: every wave/anvil/tornado/ball ends on its own within ~4 s, signs/anchors/buoys at their timer
-- (7 / 6 / 25 s), and gone characters drop out
_G.SOPCombatItems = CI
return nil
````

## s0155-part-1

Path: `ServerScriptService/CombatUtil.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `85cf612579bd75210648c9be70ca5b41c1a6de58122addbcb4dbbe6c35b4f9b6`.

````lua
-- CombatUtil (Tab, v43 Oct 10 2026): shared server-side targeting for kit abilities and round items.
-- Bots are part of the real game (the owner 10:04 AM Oct 10: "give the items stuff and powers yes"), so every
-- ability/item that hits "other players" now hits bots (Workspace.Bots) too, with the same server-side checks.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local CombatUtil = {}

-- Every living fighter except the one whose model is excludeModel.
-- Entry: { model = Model, root = BasePart, hum = Humanoid, player = Player|nil, isBot = bool }
function CombatUtil.getTargets(excludeModel)
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local char = p.Character
		if char and char ~= excludeModel and p:GetAttribute("InRound") then
			local root = char:FindFirstChild("HumanoidRootPart")
			local hum = char:FindFirstChildOfClass("Humanoid")
			if root and hum and hum.Health > 0 then
				table.insert(list, { model = char, root = root, hum = hum, player = p, isBot = false })
			end
		end
	end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then
		for _, m in ipairs(bots:GetChildren()) do
			if m:IsA("Model") and m ~= excludeModel then
				local root = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
				local hum = m:FindFirstChildOfClass("Humanoid")
				if root and hum and hum.Health > 0 then
					table.insert(list, { model = m, root = root, hum = hum, player = nil, isBot = true })
				end
			end
		end
	end
	return list
end

-- All targets within radius of pos (optional filter(entry) -> bool).
function CombatUtil.inRadius(pos, excludeModel, radius, filter)
	local out = {}
	for _, e in ipairs(CombatUtil.getTargets(excludeModel)) do
		if (e.root.Position - pos).Magnitude <= radius and (not filter or filter(e)) then table.insert(out, e) end
	end
	return out
end

-- Nearest target strictly closer than maxDist (optional filter). Returns entry, distance.
function CombatUtil.nearest(pos, excludeModel, maxDist, filter)
	local best, bestD = nil, maxDist
	for _, e in ipairs(CombatUtil.getTargets(excludeModel)) do
		local d = (e.root.Position - pos).Magnitude
		if d < bestD and (not filter or filter(e)) then best, bestD = e, d end
	end
	return best, bestD
end

-- ===== v44: protection (Shield item, Builderman Fortify, Sloth hibernation) =====
-- Our own shields are ForceFields named SHIELD_NAME (so a spawn ForceField doesn't count). A protected fighter is
-- immune to knockback, pull, swap, freeze, slow and Judas while it lasts.
CombatUtil.SHIELD_NAME = "SOPShield"
-- ===== Nov 12 2026 (Tab, overnight lead): the OG SHIELD's forward BARRIER (switch ReplicatedStorage.ShieldBarrierNov12) =====
-- A raised Shield is no longer an all-sides ForceField: it is a curved wall in FRONT of the holder (character attribute SOPBarrierUp,
-- the root's facing). barrierBlocks(model, fromPos) = true when a hit coming FROM fromPos would hit that wall:
--   inside the front arc (BARRIER_COS, about +-70 deg), not from steeply above/below, and not from someone standing INSIDE the wall
--   (closer than BARRIER_INSIDE studs: walk up close and you get around it). Every input replicates (attribute + root CFrame),
--   so the client preview (B1SwapRule) asks the same question.
CombatUtil.BARRIER_COS = math.cos(math.rad(62)) -- Nov 12: matches the Blender wall (120 deg arc + a little edge): what you see is what blocks
CombatUtil.BARRIER_INSIDE = 3.0
function CombatUtil.barrierBlocks(model, fromPos)
	if typeof(model) ~= "Instance" or typeof(fromPos) ~= "Vector3" then return false end
	if model:GetAttribute("SOPBarrierUp") ~= true then return false end
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	local v = fromPos - root.Position
	local flat = Vector3.new(v.X, 0, v.Z)
	local d = flat.Magnitude
	if d < CombatUtil.BARRIER_INSIDE then return false end
	if math.abs(v.Y) > d * 1.6 + 3 then return false end
	local lv = root.CFrame.LookVector
	local f = Vector3.new(lv.X, 0, lv.Z)
	if f.Magnitude < 0.05 then return false end
	return f.Unit:Dot(flat / d) >= CombatUtil.BARRIER_COS
end
function CombatUtil.isProtected(model, fromPos)
	if not model then return false end
	if fromPos ~= nil and CombatUtil.barrierBlocks(model, fromPos) then return true end
	if model:FindFirstChild(CombatUtil.SHIELD_NAME) then return true end
	if model:GetAttribute("SlothImmune") then return true end
	if model:GetAttribute("BellyFlopAir") then return true end
	if model:GetAttribute("PhantomPhase") then return true end -- task 4bf8c332 (Oct 23 2026): a phasing Phantom is a ghost, knockback passes through -- SOP v350: a Tank flying his Belly Flop can't be knocked off course
	local p = Players:GetPlayerFromCharacter(model)
	if p and p:GetAttribute("SlothImmune") then return true end
	return false
end
function CombatUtil.notProtected(e) return not CombatUtil.isProtected(e.model) end
-- add a visible shield for `duration` seconds (refreshes an existing one)
function CombatUtil.addShield(model, duration)
	local ff = model:FindFirstChild(CombatUtil.SHIELD_NAME)
	if not ff then
		ff = Instance.new("ForceField")
		ff.Name = CombatUtil.SHIELD_NAME
		ff.Visible = true
		ff.Parent = model
	end
	local token = {}
	CombatUtil._shieldTok = CombatUtil._shieldTok or setmetatable({}, { __mode = "k" })
	CombatUtil._shieldTok[ff] = token
	ff:SetAttribute("SOPShieldTimed", true) -- v278: a timed (Fortify / bubble) shield is running on this ForceField
	task.delay(duration, function()
		if CombatUtil._shieldTok[ff] == token and ff.Parent then
			ff:SetAttribute("SOPShieldTimed", nil)
			-- v278: a raised Shield item still holds this ForceField; it removes it when lowered
			if ff:GetAttribute("MeterItem") or ff:GetAttribute("MeterHeld") then return end
			ff:Destroy()
		end
	end)
	return ff
end

-- ===== v44: ONE speed system =====
-- Every speed/jump effect is a named, timed modifier on the Humanoid. The base WalkSpeed/JumpPower is captured when the first
-- modifier starts and restored when the last one ends, so effects can never overwrite each other's "saved" speed.
-- Speed = (base + sum of add) * product of mult; slows (mult < 1) never go below MIN_SLOWED; any freeze = 0.
-- Re-applying an active modifier refreshes its own timer (no stacking of the same effect); a freeze can't be extended.
CombatUtil.MIN_SLOWED = 6
local S = setmetatable({}, { __mode = "k" }) -- [Humanoid] = { base, baseJump, mods = { [id] = { spec, untilT, token } }, anchoredRoot }

-- (task d4ad5080, sweep) a body Chronos holds in Temporal Stasis stays anchored: letting go of our own hold (a Sloth waking up
-- mid-freeze) used to unanchor it until the stasis loop pinned it again. TemporalStasisServer lets it go itself when time resumes.
local function stasisHeld(root)
	local m = root.Parent
	return m ~= nil and type(m:GetAttribute("ChronosStasis")) == "number"
end
local function recompute(hum)
	local st = S[hum]
	if not st then return end
	local n = 0
	for _ in pairs(st.mods) do n += 1 end
	if n == 0 then
		if hum.Parent then
			hum.WalkSpeed = st.base
			hum.JumpPower = st.baseJump
			if st.baseJumpH then hum.JumpHeight = st.baseJumpH end -- v96: Energy Drink (jumpMult) restores the jump height
			if st.platformStand then hum.PlatformStand = false end
		end
		if st.anchoredRoot and st.anchoredRoot.Parent and not stasisHeld(st.anchoredRoot) then st.anchoredRoot.Anchored = false end
		S[hum] = nil
		hum:SetAttribute("SOP_SpeedMods", nil)
		return
	end
	local add, mult, jumpAdd, freeze, noJump, anchor, slowed, pstand = 0, 1, 0, false, false, nil, false, false
	local jumpMult = 1 -- v96: height multiplier (players use JumpHeight: StarterPlayer.CharacterUseJumpPower is false)
	for _, m in pairs(st.mods) do
		local s = m.spec
		add += s.add or 0
		if s.mult then mult *= s.mult if s.mult < 1 then slowed = true end end
		jumpAdd += s.jumpAdd or 0
		if s.jumpMult then jumpMult *= s.jumpMult end
		if s.freeze then freeze = true end
		if s.noJump then noJump = true end
		if s.anchor then anchor = s.anchor end
		if s.platformStand then pstand = true end
	end
	local speed = (st.base + add) * mult
	if slowed then speed = math.max(CombatUtil.MIN_SLOWED, speed) end
	if freeze then speed = 0 end
	hum.WalkSpeed = speed
	hum.JumpPower = noJump and 0 or ((st.baseJump + jumpAdd) * math.sqrt(jumpMult))
	if st.baseJumpH then hum.JumpHeight = noJump and 0 or (st.baseJumpH * jumpMult) end
	if pstand then hum.PlatformStand = true st.platformStand = true
	elseif st.platformStand then hum.PlatformStand = false st.platformStand = false end
	if anchor and anchor.Parent then
		anchor.Anchored = true
		st.anchoredRoot = anchor
	elseif st.anchoredRoot then
		if st.anchoredRoot.Parent and not stasisHeld(st.anchoredRoot) then st.anchoredRoot.Anchored = false end
		st.anchoredRoot = nil
	end
	hum:SetAttribute("SOP_SpeedMods", n)
end

-- spec: { add = n, mult = n, jumpAdd = n, jumpMult = n (v96, jump height x), freeze = bool, noJump = bool, anchor = BasePart, platformStand = bool, noExtend = bool }
-- duration nil = until clearMod. Returns false if refused (noExtend while active).
function CombatUtil.setMod(hum, id, spec, duration)
	if not hum or not hum.Parent then return false end
	do -- v163 Sombrero: siesta shade, nothing harmful sticks
		local ch = hum.Parent
		if ch and (ch:GetAttribute("SOPShadeUntil") or 0) > os.clock() and not CombatUtil.SHADE_OK[id]
			and (spec.freeze or spec.noJump or spec.platformStand or (spec.mult and spec.mult < 1)) then
			if CombatUtil.onShadeBlock then pcall(CombatUtil.onShadeBlock, ch, id) end
			return false
		end
	end
	local st = S[hum]
	if not st then
		st = { base = hum.WalkSpeed, baseJump = hum.JumpPower, baseJumpH = hum.JumpHeight, mods = {} }
		S[hum] = st
	end
	local existing = st.mods[id]
	if existing and spec.noExtend then return false end
	local token = {}
	st.mods[id] = { spec = spec, token = token }
	recompute(hum)
	if duration then
		task.delay(duration, function()
			local s2 = S[hum]
			if s2 and s2.mods[id] and s2.mods[id].token == token then
				s2.mods[id] = nil
				recompute(hum)
			end
		end)
	end
	return true
end
CombatUtil.SHADE_OK = { item_burrow = true, item_hat = true } -- (your own freezes: digging, hiding in the hat)
-- v163 Sombrero: drop every harmful modifier already on this humanoid
function CombatUtil.clearBad(hum)
	local st = hum and S[hum]
	if not st then return 0 end
	local n = 0
	for id, m in pairs(st.mods) do
		local sp = m.spec
		if not CombatUtil.SHADE_OK[id] and (sp.freeze or sp.noJump or sp.platformStand or (sp.mult and sp.mult < 1)) then st.mods[id] = nil n += 1 end
	end
	if n > 0 then recompute(hum) end
	return n
end
function CombatUtil.clearMod(hum, id)
	local st = hum and S[hum]
	if st and st.mods[id] then st.mods[id] = nil recompute(hum) end
end
function CombatUtil.hasMod(hum, id) local st = hum and S[hum] return st ~= nil and st.mods[id] ~= nil end
function CombatUtil.hasAnyMod(hum) return hum ~= nil and S[hum] ~= nil end
-- the WalkSpeed this humanoid returns to when every modifier has ended
function CombatUtil.baseSpeed(hum) local st = S[hum] return st and st.base or hum.WalkSpeed end
-- if something else legitimately changes the base (e.g. a kit is applied), record it
function CombatUtil.setBase(hum, speed, jump)
	local st = S[hum]
	if st then if speed then st.base = speed end if jump then st.baseJump = jump end recompute(hum)
	else if speed then hum.WalkSpeed = speed end if jump then hum.JumpPower = jump end end
end
-- drop every modifier now (round reset): unanchor what we anchored, leave WalkSpeed to the caller
function CombatUtil.clearAll(hum)
	local st = hum and S[hum]
	if not st then return end
	S[hum] = nil
	if st.anchoredRoot and st.anchoredRoot.Parent then st.anchoredRoot.Anchored = false end
	if st.platformStand and hum.Parent then hum.PlatformStand = false end
	hum:SetAttribute("SOP_SpeedMods", nil)
end
-- freeze: speed 0 + anchored root for `duration`; refused while already frozen (stacks never extend a freeze)
function CombatUtil.freeze(hum, root, duration)
	return CombatUtil.setMod(hum, "freeze", { freeze = true, anchor = root, noExtend = true }, duration)
end

-- v67 (the owner OK'd 3:27 PM Oct 10: "do Tank"): Tank is really heavy now. Every knockback/pull/launch velocity applied to
-- someone else goes through this scale: 0.65 (35% less) for a player whose kit is Tank, 1 for everyone else (bots have no kit).
-- SOP v347 (the owner, Oct 19 2:40 PM: "he super slow but tanky so he doesn't get knocked back a lot"): 0.5 = HALF the knockback
-- (items through ItemHandler.push, blessings, other Tanks' Belly Flops). A strong hit still moves him; water still kills him.
CombatUtil.TANK_KNOCKBACK = 0.5
-- v527 (the owner, Oct 27 10:38 PM: Berserker "2x less knockback" while his blessing runs): a body whose BerserkerRage attribute
-- (end time, os.clock, set by BerserkerRageServer) is still ahead takes CombatUtil.BERSERKER_KNOCKBACK (0.5) of it; stacks with Tank.
CombatUtil.BERSERKER_KNOCKBACK = CombatUtil.BERSERKER_KNOCKBACK or 0.5
function CombatUtil.knockbackScale(model)
	local pl = model and Players:GetPlayerFromCharacter(model)
	local s = 1
	if pl and pl:GetAttribute("CurrentKit") == "Tank" then s = CombatUtil.TANK_KNOCKBACK end
	if typeof(model) == "Instance" then
		local rage = model:GetAttribute("BerserkerRage")
		if type(rage) == "number" and rage > os.clock() then s *= CombatUtil.BERSERKER_KNOCKBACK end
	end
	return s
end

-- ===== v200 SELF-AFFECT (work/rbx/SELF-AFFECT-PLAN.md) =====
-- An item flagged in ItemDefs.SelfAffect can catch its own owner. These helpers return what to pass as excludeModel:
-- the owner (still immune) or nil (everyone, owner included). Items without the flag get exactly the old answer.
CombatUtil.SELF_GRACE = 1.0 -- s after placing before a placed thing can catch its owner (ItemDefs.SelfGrace)
CombatUtil.SELF_LEAVE_MIN, CombatUtil.SELF_LEAVE_MAX = 4, 12 -- studs the owner must get away from it once
CombatUtil.SELF_MIN_FLIGHT = 0.06 -- a shot that bursts on its first frames (released into a wall / your feet) never catches the thrower
function CombatUtil.selfLeaveR(e)
	if e.selfLeaveR then return e.selfLeaveR end
	local d = e.def or {}
	if d.selfLeaveR then return d.selfLeaveR end
	local p = d.place or d
	local r = p.radius or p.trigger or p.reach or p.range or p.popR or p.wallR or 4.5
	if type(r) ~= "number" then r = 4.5 end
	return math.clamp(r + 1.5, CombatUtil.SELF_LEAVE_MIN, CombatUtil.SELF_LEAVE_MAX)
end
-- placed / zone entry e = { owner, def, t0, pos [, selfLeaveR] }: who to leave out right now.
-- Stepping out during the first second counts too; a chaser ("hunter") runs off after enemies, so it only has the 1 s grace.
function CombatUtil.selfEx(e)
	if not e then return nil end
	local owner = e.owner
	local sa = e.def and e.def.selfAffect
	if not sa or not owner then return owner end
	if e.ownerFree then return nil end
	local lr = sa == "hunter" and 0 or CombatUtil.selfLeaveR(e)
	if lr > 0 and not e.ownerLeft then
		local r = owner.Parent and owner:FindFirstChild("HumanoidRootPart")
		local pos = e.pos
		if not r or typeof(pos) ~= "Vector3" then
			e.ownerLeft = true
		else
			local d = r.Position - pos
			if Vector3.new(d.X, 0, d.Z).Magnitude > lr then e.ownerLeft = true end
		end
	end
	if os.clock() - (e.t0 or 0) < (e.def.selfGrace or CombatUtil.SELF_GRACE) then return owner end
	if lr <= 0 or e.ownerLeft then e.ownerFree = true return nil end
	return owner -- still standing in it since it was placed: it waits until they've stepped out once
end
-- a self-made zone (Coconut palm, Thermos column, Corn kernels, glue, caltrops): the same rule as a placed thing
function CombatUtil.selfZone(owner, def, pos, t0, leaveR)
	return { owner = owner, def = def, pos = pos, t0 = t0 or os.clock(), selfLeaveR = leaveR }
end
-- projectile pr: the area part of a shot/throw (the direct hit still never hits the shooter)
function CombatUtil.blastEx(pr)
	if not pr then return nil end
	local sa = pr.def and pr.def.selfAffect
	if (sa == "blast" or sa == "grace") and os.clock() - (pr.t0 or 0) > CombatUtil.SELF_MIN_FLIGHT then return nil end
	return pr.shooter
end
-- an area the user makes away from themselves (Dynamite boom, Snowflake beams, Tambourine skips, Ladder)
function CombatUtil.selfBlast(def, char)
	if def and def.selfAffect == "blast" then return nil end
	return char
end
-- true when `knocker` (a Player or a fighter Model) is the fighter `model` itself: no credit for hitting yourself
function CombatUtil.isSelfKnock(model, knocker)
	if not model or not knocker or typeof(knocker) ~= "Instance" then return false end
	if knocker == model then return true end
	return knocker:IsA("Player") and knocker.Character == model
end

-- ===== DAMAGE % (Smash Bros style) - Tab, Nov 10 2026, the owner 12:42 + 12:47 PM ("1% is a 0.01x increase in knockback, 100% is 2x") =====
-- Every fighter (player character or bot model) carries a damage % (attribute SOPDamagePct, 0..999). Every knock that really
-- lands is multiplied by (1 + %/100) using the % they had BEFORE that hit (0% = exactly the old knockback), then the hit adds
-- round(4 + base push * 0.14) % (min 3, max 20): a 46 stomp adds 10, a 56 Belly Flop 12, an 88 Hot Potato blast 16, a 118 Boxing
-- Glove 21 -> 20. (push/4 hit the cap on most live items, which push 72-118, and reached 100% in 4-5 hits; this curve keeps big
-- hits adding more but takes a typical mix of items + blessings 6-9 hits to reach 100%.)
-- Callers: ItemHandler.push (every item, every blessing push that goes through it, bot items), Tank's Belly Flop and Infinity's
-- orb (their own pushes). Existing rules stay and stack (Tank / raging Berserker x0.5, Sloth asleep / mid-flop / shielded = no knock).
-- Resets (ServerScriptService.SOPDamagePercentServer): spawn, death (water), InRound change, round start / intermission.
-- SWITCH: ReplicatedStorage.DamagePercent (BoolValue). false = multiplier 1 and no % gained = the old knockback, instantly.
CombatUtil.DMG_ATTR = "SOPDamagePct"
CombatUtil.DMG_BASE, CombatUtil.DMG_PER_POWER = 4, 0.14
CombatUtil.DMG_MIN, CombatUtil.DMG_MAX, CombatUtil.DMG_CAP = 3, 20, 999
local RS_DMG = game:GetService("ReplicatedStorage")
function CombatUtil.dmgOn()
	local v = RS_DMG:FindFirstChild("DamagePercent")
	return v ~= nil and v:IsA("BoolValue") and v.Value == true
end
function CombatUtil.dmgPct(model)
	if typeof(model) ~= "Instance" then return 0 end
	local v = model:GetAttribute(CombatUtil.DMG_ATTR)
	if type(v) ~= "number" or v ~= v then return 0 end
	return math.clamp(v, 0, CombatUtil.DMG_CAP)
end
function CombatUtil.dmgMult(model)
	if not CombatUtil.dmgOn() then return 1 end
	return 1 + CombatUtil.dmgPct(model) / 100
end
-- % one hit of base strength `power` adds
function CombatUtil.dmgGain(power)
	local p = math.abs(tonumber(power) or 0)
	if p ~= p or p <= 0 or p == math.huge then return 0 end
	return math.clamp(math.floor(CombatUtil.DMG_BASE + p * CombatUtil.DMG_PER_POWER + 0.5), CombatUtil.DMG_MIN, CombatUtil.DMG_MAX)
end
-- call ONCE where a knock really lands: returns the knockback multiplier (from the % before this hit) and adds this hit's %
function CombatUtil.dmgHit(model, power)
	if typeof(model) ~= "Instance" or not CombatUtil.dmgOn() then return 1 end
	local before = CombatUtil.dmgPct(model)
	local add = CombatUtil.dmgGain(power)
	-- Nov 10 2026 TUNE (TuneNov10b): a caller may say how much % its NEXT hit adds (Necromancer skeletons: 5). Read once, cleared here.
	local ov = CombatUtil._nextGain
	CombatUtil._nextGain = nil
	if type(ov) == "number" and ov == ov and ov >= 0 and CombatUtil.tuneOn() then add = math.floor(ov + 0.5) end
	if add > 0 then model:SetAttribute(CombatUtil.DMG_ATTR, math.min(CombatUtil.DMG_CAP, before + add)) end
	return (1 + before / 100) * CombatUtil.kbScale()
end
-- Nov 10 2026 balance: add % with NO knock (Judas's backstab). Same switch, same cap; returns the new %.
function CombatUtil.dmgAdd(model, amount)
	if typeof(model) ~= "Instance" or not CombatUtil.dmgOn() then return 0 end
	local a = tonumber(amount) or 0
	if a ~= a or a <= 0 or a == math.huge then return CombatUtil.dmgPct(model) end
	local v = math.min(CombatUtil.DMG_CAP, CombatUtil.dmgPct(model) + math.floor(a + 0.5))
	model:SetAttribute(CombatUtil.DMG_ATTR, v)
	return v
end
-- ===== TUNE Nov 10b (the owner 4:44 PM Nov 10: "the knockback is WAYYYY too much ... the core gameplay has 100% changed for the better") =====
-- His formula stays: knockback = base x (1 + %/100). Only the BASE gets smaller: every knock that lands through dmgHit (every item, every
-- blessing push, bots, Belly Flop, Infinity, Bubble Trap) is multiplied by ONE number, ReplicatedStorage.KnockbackScale (NumberValue,
-- 0.1..2, his tuning knob). The % a hit adds is NOT scaled (it still comes from the hit's base strength).
-- SWITCH: ReplicatedStorage.TuneNov10b (BoolValue). false = scale 1 and the v1001 numbers, instantly.
CombatUtil.KB_SCALE_DEFAULT = 0.6
function CombatUtil.tuneOn()
	local v = RS_DMG:FindFirstChild("TuneNov10b")
	return v ~= nil and v:IsA("BoolValue") and v.Value == true
end
function CombatUtil.kbScale()
	if not CombatUtil.tuneOn() then return 1 end
	local v = RS_DMG:FindFirstChild("KnockbackScale")
	local n = (v and v:IsA("NumberValue")) and v.Value or CombatUtil.KB_SCALE_DEFAULT
	if type(n) ~= "number" or n ~= n then return 1 end
	return math.clamp(n, 0.1, 2)
end
-- KNOCKFIX Nov 10c (Tab, the owner 10:18 PM Nov 10 'fix 2 1 and 3'; switch ReplicatedStorage.KnockFixNov10c, false = v1012 exactly)
-- kfOn(): the switch. kfNum(name, default): a number from an attribute on the switch (the owner can tune it live, like KnockbackScale),
-- nil when the switch is off. kfFallbackMult(model, power, before): the % multiplier for a blessing's BACKUP push (the plain
-- BodyVelocity it uses only when ItemHandler.push is missing or errored). It used to ignore the %; now it scales with % and adds %
-- exactly like every other push. `before` = the % read before ItemHandler.push was tried: if that failed call already counted the
-- hit, only the multiplier is applied (no double %).
function CombatUtil.kfOn()
	local v = RS_DMG:FindFirstChild("KnockFixNov10c")
	return v ~= nil and v:IsA("BoolValue") and v.Value == true
end
function CombatUtil.kfNum(name, default)
	if not CombatUtil.kfOn() then return nil end
	local v = RS_DMG:FindFirstChild("KnockFixNov10c")
	local n = v and tonumber(v:GetAttribute(name))
	if type(n) ~= "number" or n ~= n or n <= 0 or n > 300 then n = default end
	return n
end
function CombatUtil.kfFallbackMult(model, power, before)
	if typeof(model) ~= "Instance" or not CombatUtil.kfOn() or not CombatUtil.dmgOn() then return 1 end
	if type(before) == "number" and CombatUtil.dmgPct(model) ~= before then
		CombatUtil._nextGain = nil
		return (1 + math.clamp(before, 0, CombatUtil.DMG_CAP) / 100) * CombatUtil.kbScale()
	end
	local ok, m = pcall(CombatUtil.dmgHit, model, power)
	if ok and type(m) == "number" and m == m and m > 0 then return m end
	return 1
end
function CombatUtil.dmgReset(model)
	if typeof(model) == "Instance" and model.Parent then model:SetAttribute(CombatUtil.DMG_ATTR, 0) end
end

return CombatUtil
````

## s0156-part-1

Path: `ServerScriptService/DailyQuestManager.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `c64486b63041c4370f8692d6db52dbd53b6ca4aa03ece9015b5fb392422c4750`.

````lua
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local ServerUtil = require(SSS:WaitForChild("ServerUtil", 5))

local updateEvent = RS:WaitForChild("DailyQuestUpdate", 5)
local claimEvent = RS:WaitForChild("ClaimDailyQuest", 5)
local PlayerEliminated = SSS:WaitForChild("PlayerEliminated", 30)
local RollSpent = SSS:FindFirstChild("RollSpent")
local RoundWon = SSS:FindFirstChild("RoundWon")
local Econ = nil -- Nov 10 economy (task c50d45ee): only the "Knock 3" quest's text, behind ReplicatedStorage.EconomyNov10
pcall(function() Econ = require(SSS:WaitForChild("EconomyNov10", 10)) end)

local quests = {
	{id="elim", name="Knock Out", desc="Knock 3 players off pillars", goal=3, rewardCash=150, rewardXP=300, rewardRolls=1},
	{id="roll", name="Roll Master", desc="Use the roll 3 times", goal=3, rewardCash=100, rewardXP=200, rewardRolls=1},
	{id="win", name="Champion", desc="Win 1 round", goal=1, rewardCash=250, rewardXP=500, rewardRolls=2},
}

local DAY_SECONDS = 86400

local function getDay()
	return math.floor(os.time() / DAY_SECONDS)
end

local function ensureDay(player)
	local day = getDay()
	if player:GetAttribute("QuestDay") ~= day then
		for _, q in ipairs(quests) do
			player:SetAttribute("Quest_" .. q.id, 0)
			player:SetAttribute("QuestClaimed_" .. q.id, false)
		end
		player:SetAttribute("QuestDay", day)
	end
end

local function getProgress(player, id)
	ensureDay(player)
	return player:GetAttribute("Quest_" .. id) or 0
end

local function setProgress(player, id, value)
	ensureDay(player)
	player:SetAttribute("Quest_" .. id, value)
end

local function isClaimed(player, id)
	ensureDay(player)
	return player:GetAttribute("QuestClaimed_" .. id) == true
end

local function setClaimed(player, id)
	ensureDay(player)
	player:SetAttribute("QuestClaimed_" .. id, true)
end

local function sendUpdate(player)
	ensureDay(player)
	local payload = {}
	for _, q in ipairs(quests) do
		table.insert(payload, {
			id = q.id,
			name = q.name,
			desc = (q.id == "elim" and Econ and Econ.on()) and Econ.QUEST_ELIM_DESC or q.desc, -- Nov 10: the text says bots count too
			progress = getProgress(player, q.id),
			goal = q.goal,
			rewardCash = q.rewardCash,
			rewardXP = q.rewardXP,
			rewardRolls = q.rewardRolls,
			claimed = isClaimed(player, q.id),
		})
	end
	updateEvent:FireClient(player, payload)
end

-- Hook: eliminations
if PlayerEliminated then
	PlayerEliminated.Event:Connect(function(targetPlayer, knockerPlayer)
		if knockerPlayer and knockerPlayer ~= targetPlayer then
			local cur = getProgress(knockerPlayer, "elim")
			if cur < 3 then
				setProgress(knockerPlayer, "elim", cur + 1)
				sendUpdate(knockerPlayer)
			end
		end
	end)
end

-- Hook: rolls spent
if RollSpent then
	RollSpent.Event:Connect(function(player)
		local cur = getProgress(player, "roll")
		if cur < 3 then
			setProgress(player, "roll", cur + 1)
			sendUpdate(player)
		end
	end)
end

-- Hook: wins
if RoundWon then
	RoundWon.Event:Connect(function(player)
		local cur = getProgress(player, "win")
		if cur < 1 then
			setProgress(player, "win", cur + 1)
			sendUpdate(player)
		end
	end)
end

-- Claiming
if claimEvent then
	claimEvent.OnServerEvent:Connect(function(player, id)
		if not AntiCheat:isSane(player) then return end
		if not AntiCheat:rateLimit(player, "ClaimQuest", 4, 5) then return end

		local q = nil
		for _, quest in ipairs(quests) do
			if quest.id == id then q = quest break end
		end
		if not q then return end
		-- v94: a refused claim re-sends the list. After the daily reset (00:00 UTC = 8 PM ET) the panel still showed
		-- yesterday's numbers and a "Claim" button that silently did nothing, because only a new KO / roll / win sent an update.
		if isClaimed(player, id) then sendUpdate(player) return end
		if getProgress(player, id) < q.goal then sendUpdate(player) return end

		setClaimed(player, id)

		-- Give cash, XP, rolls via shared helpers
		ServerUtil:addCoins(player, q.rewardCash)
		ServerUtil:addAttribute(player, "BattlePassXP", q.rewardXP, 0)
		ServerUtil:addAttribute(player, "Rolls", q.rewardRolls, 0)

		sendUpdate(player)
	end)
end

-- Initialize all players
for _, player in ipairs(Players:GetPlayers()) do
	ensureDay(player)
	task.delay(1, function() sendUpdate(player) end)
end
Players.PlayerAdded:Connect(function(player)
	task.delay(1, function() sendUpdate(player) end)
end)

-- v94: push the fresh quests to everyone in the server at the daily reset, so the panel shows 0/3 (and no stale Claim)
-- without waiting for the next KO / roll / win. Same reset rule as before (ensureDay); only players whose data has loaded.
task.spawn(function()
	local lastDay = getDay()
	while true do
		task.wait(20)
		local d = getDay()
		if d ~= lastDay then
			lastDay = d
			for _, p in ipairs(Players:GetPlayers()) do
				if p:GetAttribute("DataLoaded") == true then pcall(sendUpdate, p) end
			end
		end
	end
end)

local DataLoadedEvent = SSS:FindFirstChild("DataLoadedEvent")
if DataLoadedEvent then
	DataLoadedEvent.Event:Connect(function(player)
		ensureDay(player)
		sendUpdate(player)
	end)
end
````

## s0157-part-1

Path: `ServerScriptService/DailyRewardManager.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `a41058a00ab592880c7ad79d2425e4866601a80691b834c8cb42374ded0e5919`.

````lua
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local InventoryManager = require(ServerScriptService:WaitForChild("InventoryManager", 10))
local AntiCheat = require(ServerScriptService:WaitForChild("AntiCheat", 5))
local ServerUtil = require(ServerScriptService:WaitForChild("ServerUtil", 5))

local function grantPotion(player, potionId, amount)
	local potionScript = ServerScriptService:FindFirstChild("PotionManager")
	if not potionScript then return end
	local addPotion = potionScript:FindFirstChild("AddPotion")
	if addPotion and addPotion:IsA("BindableFunction") then
		addPotion:Invoke(player, potionId, amount or 1)
	end
end

local claimEvent = Instance.new("RemoteEvent")
claimEvent.Name = "ClaimDailyReward"
claimEvent.Parent = ReplicatedStorage

-- 7-day repeating calendar rewards.
local REWARDS = {
	{ coins = 250, label = "250 Coins" },
	{ rolls = 10, label = "10 Rolls" },
	{ potion = "LegendaryLuckPotion", amount = 1, label = "Free Legendary Potion" },
	{ rolls = 25, label = "25 Rolls" },
	{ coins = 500, label = "500 Coins" },
	{ rolls = 50, label = "Free 50 Rolls" },
	{ potion = "MythicLuckPotion", amount = 1, label = "Free Mythical Potion" },
}

local function grantReward(player, reward)
	if reward.coins then
		ServerUtil:addCoins(player, reward.coins)
	end
	if reward.rolls then
		ServerUtil:addAttribute(player, "Rolls", reward.rolls, 0)
	end
	if reward.kits then
		local kit = reward.kits[math.random(1, #reward.kits)]
		InventoryManager:addKit(player, kit)
	end
	if reward.potion then
		grantPotion(player, reward.potion, reward.amount or 1)
	end
end

local function getNextStreak(player)
	local today = os.date("%Y-%m-%d")
	local last = player:GetAttribute("DailyRewardLastClaimDate")
	local streak = player:GetAttribute("DailyRewardStreak") or 0

	if not last or last == "" then
		return 1
	end

	if last == today then
		return streak
	end

	local function parseDate(s)
		local y, m, d = string.match(s, "(%d+)%-(%d+)%-(%d+)")
		if not y then return nil end
		return os.time({ year = tonumber(y), month = tonumber(m), day = tonumber(d) })
	end

	local lastTime = parseDate(last)
	if not lastTime then return 1 end

	local now = os.time()
	local diffDays = math.floor((now - lastTime) / 86400 + 0.5)
	if diffDays <= 1 then
		return streak + 1
	end
	return 1
end

-- In-flight lock so a client can't fire the remote twice in the same tick
-- and pass the "last == today" check before the attribute is written.
local claiming = {}

claimEvent.OnServerEvent:Connect(function(player)
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "ClaimDailyReward", 4, 60) then return end
	-- v276: never claim on top of a profile that is not loaded yet (same rule as the Battle Pass claim). Before, a claim in the
	-- first seconds after joining paid into an empty profile (no Coins stat yet, so coins were silently dropped) and showed the
	-- "Claimed" toast, then DataManager's load overwrote the streak/date, so the claim was undone too.
	if player:GetAttribute("DataLoaded") ~= true then return end

	local uid = player.UserId
	if claiming[uid] then return end

	local today = os.date("%Y-%m-%d")
	local last = player:GetAttribute("DailyRewardLastClaimDate")
	if last == today then return end

	local nextStreak = getNextStreak(player)
	local dayIndex = ((nextStreak - 1) % #REWARDS) + 1
	local reward = REWARDS[dayIndex]
	if not reward then return end

	claiming[uid] = true

	-- Mark as claimed FIRST so a rapid second call can't double-grant,
	-- then roll the mark back only if granting actually fails.
	local prevStreak = player:GetAttribute("DailyRewardStreak")
	player:SetAttribute("DailyRewardStreak", nextStreak)
	player:SetAttribute("DailyRewardLastClaimDate", today)

	local ok = pcall(grantReward, player, reward)
	if not ok then
		player:SetAttribute("DailyRewardLastClaimDate", last or "")
		player:SetAttribute("DailyRewardStreak", prevStreak) -- v250: undo the streak step too (it used to stay +1 after a failed grant)
		claiming[uid] = nil
		return
	end

	claiming[uid] = nil
	claimEvent:FireClient(player, "Claimed", dayIndex, reward.label, nextStreak)
end)

Players.PlayerRemoving:Connect(function(player)
	claiming[player.UserId] = nil
end)
````

## s0158-part-1

Path: `ServerScriptService/DailySpinServer.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `6cf4190997c1d36d64b00c848a07d68fc03957ba22e60d874aea7192bda2c2ec`.

````lua
-- DailySpinServer (Tab, Nov 6 2026, SOP Test): the DAILY FREE SPIN wheel's server. The server decides everything.
-- * one free spin per rolling 24 h per player (Config.CooldownSeconds), saved in its OWN DataStore "SOP_DailySpin_v1"
--   (key "u_<UserId>", value { last = os.time(), streak = 0..7, bonus = n }). DataSaveCore / DataManager are untouched.
-- * v2 streak: a free spin within Config.StreakGraceSeconds (48 h) of the last one is the next day of the streak; day 7 adds
--   Config.StreakBonusSpins bonus spins (used straight away, no cooldown) and the next free spin starts again at day 1.
-- * the claim is an UpdateAsync check-and-set, so two servers (or a double tap) can never both pay out one spin.
-- * prizes go through the existing grant paths: coins -> ServerUtil:addCoins (DailyRewardManager's path),
--   rolls -> the Rolls attribute (InviteRewards' path; DataManager saves it), potion -> PotionManager.AddPotion (its own
--   hook; DataManager saves Potion_<id>), mythic -> InventoryManager:addKit of an unowned Mythical (+ KitManager:setKit
--   when it beats the equipped blessing; DataManager saves the kit list).
-- * the client only gets the slice index back to animate; it reads the attributes DailySpinNext, DailySpinStreak,
--   DailySpinStreakUntil and DailySpinBonus.
-- Testing in Studio (command bar, server side):
--   game.ServerScriptService.DailySpinServer.ResetCooldown:Invoke(game.Players:GetPlayers()[1])          -- spin ready again
--   game.ServerScriptService.DailySpinServer.ResetCooldown:Invoke(game.Players:GetPlayers()[1], 6)       -- ...and on day 6
-- Studio without API access keeps the record in memory only (resets when the test stops).
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")

local Config = require(RS:WaitForChild("DailySpinConfig"))
local ServerUtil = require(SSS:WaitForChild("ServerUtil", 10))
local COOLDOWN = tonumber(Config.CooldownSeconds) or 86400
local GRACE = tonumber(Config.StreakGraceSeconds) or (2 * COOLDOWN)
local DAYS = tonumber(Config.StreakDays) or 7
local BONUS = tonumber(Config.StreakBonusSpins) or 1
local IS_STUDIO = RunService:IsStudio()

local InventoryManager, KitManager
task.spawn(function()
	local inv = SSS:WaitForChild("InventoryManager", 30)
	local km = SSS:WaitForChild("KitManager", 30)
	if inv then local ok, m = pcall(require, inv) if ok then InventoryManager = m else warn("[DailySpin] InventoryManager: " .. tostring(m)) end end
	if km then local ok, m = pcall(require, km) if ok then KitManager = m else warn("[DailySpin] KitManager: " .. tostring(m)) end end
end)

local store
do
	local ok, s = pcall(function() return DataStoreService:GetDataStore(Config.DataStoreName or "SOP_DailySpin_v1") end)
	if ok then store = s else warn("[DailySpin] DataStore unavailable: " .. tostring(s)) end
end
local memStore = {} -- Studio fallback only: [userId] = record

local remote = Instance.new("RemoteFunction")
remote.Name = "DailySpinRemote"

-- v742 (owner-approved paid spins, Nov 6): LeaderboardManager's ProcessReceipt grants purchased bonus spins
-- through here so this record stays the single source of truth. Fail-closed: unknown/failed record or a failed
-- save means no grant (the receipt then stays unprocessed, so the buyer is never charged for nothing).
local grantFn = Instance.new("BindableFunction")
grantFn.Name = "GrantBonusSpins"
grantFn.Parent = script
remote.Parent = RS

local resetFn = Instance.new("BindableFunction") -- server-only test hook (Studio command bar / admin)
resetFn.Name = "ResetCooldown"
resetFn.Parent = script

local recs = {} -- [player] = { last, streak, bonus }; nil = not loaded yet
local loadFailed = {}
local inFlight = {}
local lastReq = {}

local function key(player) return "u_" .. player.UserId end
local function norm(d)
	d = type(d) == "table" and d or {}
	return {
		last = tonumber(d.last) or 0,
		streak = math.clamp(math.floor(tonumber(d.streak) or 0), 0, DAYS),
		bonus = math.clamp(math.floor(tonumber(d.bonus) or 0), 0, 99),
		receipts = (function() -- EVERY granted PurchaseId (v743): the durable idempotency key for paid spins.
			-- A map { [purchaseId] = true }, never evicted: a receipt replayed at any later time
			-- (restart, another server, Roblox's at-least-once redelivery) is still recognized.
			local t = type(d.receipts) == "table" and d.receipts or {}
			local out = {}
			for k, v in pairs(t) do
				if type(k) == "number" then out[tostring(v)] = true -- migrate the short-lived array form
				elseif v then out[tostring(k)] = true end
			end
			return out
		end)(),
	}
end
-- full copy INCLUDING the receipts map (the DataStore write must persist it; dropping it here
-- would silently erase idempotency on every write)
local function copy(r)
	local rc = {}
	for k, v in pairs(r.receipts or {}) do rc[k] = v end
	return { last = r.last, streak = r.streak, bonus = r.bonus, receipts = rc }
end

local refreshMythOwned
local function publish(player)
	local r = recs[player]
	if r == nil then return end
	player:SetAttribute("DailySpinNext", r.last + COOLDOWN) -- unix seconds; client compares with GetServerTimeNow()
	player:SetAttribute("DailySpinStreak", r.streak)
	player:SetAttribute("DailySpinStreakUntil", r.last > 0 and (r.last + GRACE) or 0)
	player:SetAttribute("DailySpinBonus", r.bonus)
	refreshMythOwned(player)
end

-- owned Mythical blessings, for the client's per-player numeric odds rows (odds disclosure).
-- Called on publish (join/spin/grant) AND on every client "status" request - the client asks
-- for status when the ODDS popup opens and before any buy prompt, so paid odds are never
-- knowingly shown stale even if another game system granted a blessing mid-session.
function refreshMythOwned(player)
	local ok, owned = pcall(function()
		local t = {}
		for _, name in ipairs(Config.MythicalBlessings or {}) do
			if InventoryManager and InventoryManager:hasKit(player, name) then t[#t + 1] = name end
		end
		return t
	end)
	if ok then player:SetAttribute("DailySpinMythOwned", table.concat(owned, ",")) end
end

local function useMemory() return IS_STUDIO and (store == nil or loadFailed.studioNoApi) end

local function load(player)
	if useMemory() then
		recs[player] = norm(memStore[player.UserId])
		publish(player)
		return
	end
	for attempt = 1, 3 do
		local ok, data = pcall(function() return store:GetAsync(key(player)) end)
		if ok then
			recs[player] = norm(data)
			loadFailed[player] = nil
			publish(player)
			return
		end
		warn("[DailySpin] load failed (" .. attempt .. "): " .. tostring(data))
		if IS_STUDIO and tostring(data):find("API") then loadFailed.studioNoApi = true return load(player) end
		task.wait(2 * attempt)
	end
	loadFailed[player] = true -- no spin until the record can be read (never pay out on an unknown clock)
end

local function pick()
	local total = 0
	for _, r in ipairs(Config.Rewards) do total += math.max(0, tonumber(r.weight) or 0) end
	if total <= 0 then return 1 end
	local roll = Random.new():NextNumber(0, total)
	local acc = 0
	for i, r in ipairs(Config.Rewards) do
		acc += math.max(0, tonumber(r.weight) or 0)
		if roll < acc then return i end
	end
	return #Config.Rewards
end

local function potionHook()
	local pm = SSS:FindFirstChild("PotionManager")
	local fn = pm and pm:FindFirstChild("AddPotion")
	return (fn and fn:IsA("BindableFunction")) and fn or nil
end

local function canGrant(player, r)
	if r.kind == "coins" then
		local stat = ServerUtil:getStat(player, "Coins")
		return stat ~= nil and stat:IsA("IntValue")
	elseif r.kind == "xp" then
  return player:GetAttribute("DataLoaded")==true and type(player:GetAttribute("BattlePassXP"))=="number"
 elseif r.kind == "spins" then
  local record=recs[player]
  return record~=nil and (record.bonus<99 or os.time()-record.last<COOLDOWN) -- claim enforces the existing99-spin cap
 elseif r.kind == "rolls" then
  return true
	elseif r.kind == "potion" then
		return type(r.potion) == "string" and potionHook() ~= nil
	elseif r.kind == "mythic" then
		return InventoryManager ~= nil
	elseif r.kind == "blessing" then -- one named blessing (the wheel's Judas slice); same addKit path as mythic
		return InventoryManager ~= nil and type(r.blessing) == "string"
	end
	return false
end

local function addRolls(player, n)
	player:SetAttribute("Rolls", (tonumber(player:GetAttribute("Rolls")) or 0) + n)
	return true
end

-- returns ok, label shown on the result card, extra fields for the client
local function grant(player, r)
	local amount = math.max(1, math.floor(tonumber(r.amount) or 1))
	if r.kind == "coins" then
		return ServerUtil:addCoins(player, amount), r.label
	elseif r.kind == "xp" then
  local before=tonumber(player:GetAttribute("BattlePassXP")) or 0
  ServerUtil:addAttribute(player,"BattlePassXP",amount,0)
  return player:GetAttribute("BattlePassXP")==before+amount,r.label
 elseif r.kind == "spins" then
  -- The spin prize is already part of the same atomic claim write. No second receipt/grant write.
  return true,r.label,{spinAward=amount}
 elseif r.kind == "rolls" then
  return addRolls(player, amount), r.label
	elseif r.kind == "potion" then
		local ok, res = pcall(function() return potionHook():Invoke(player, r.potion, amount) end)
		return ok and res == true, r.label
	elseif r.kind == "mythic" then
		local unowned = {}
		for _, name in ipairs(Config.MythicalBlessings or {}) do
			if not InventoryManager:hasKit(player, name) then table.insert(unowned, name) end
		end
		if #unowned == 0 then
			local n = math.max(1, math.floor(tonumber(Config.FallbackRolls) or 10))
			return addRolls(player, n), "+" .. n .. " Rolls (you own every Mythical!)", { fallback = true }
		end
		local name = unowned[Random.new():NextInteger(1, #unowned)]
		local ok = pcall(function() InventoryManager:addKit(player, name) end)
		if not ok or not InventoryManager:hasKit(player, name) then return false end
		local equipped = false
		if KitManager then
			pcall(function()
				local current = (KitManager.getKitName and KitManager:getKitName(player)) or player:GetAttribute("CurrentKit")
				local rank = (current == nil or current == "Default") and 0 or (Config.BlessingRank or {})[current]
				if rank ~= nil and rank < 5 then KitManager:setKit(player, name) equipped = true end
			end)
		end
		print("[DailySpin] " .. player.Name .. " won the Mythical blessing " .. name)
		return true, name, { blessing = name, equipped = equipped }
	elseif r.kind == "blessing" then
		-- one named blessing (Judas). Duplicate rule mirrors KitHandler's roll system exactly (its owner-built
		-- rule for a roll landing on an owned blessing): hasKit guard, no duplicate grant, spin consumed.
		-- No compensation payout is invented here; if the owner wants a dup payout that is a separate decision.
		local name = r.blessing
		if InventoryManager:hasKit(player, name) then
			return true, r.label or name, { blessing = name, owned = true }
		end
		local ok = pcall(function() InventoryManager:addKit(player, name) end)
		if not ok or not InventoryManager:hasKit(player, name) then return false end
		local equipped = false
		if KitManager then
			pcall(function()
				local current = (KitManager.getKitName and KitManager:getKitName(player)) or player:GetAttribute("CurrentKit")
				local rank = (current == nil or current == "Default") and 0 or (Config.BlessingRank or {})[current]
				local newRank = (Config.BlessingRank or {})[name]
				if rank ~= nil and newRank ~= nil and rank < newRank then KitManager:setKit(player, name) equipped = true end
			end)
		end
		print("[DailySpin] " .. player.Name .. " won the blessing " .. name)
		return true, r.label or name, { blessing = name, equipped = equipped }
	end
	return false
end

local function left(player)
	local r = recs[player]
	if r == nil then return nil end
	return math.max(0, r.last + COOLDOWN - os.time())
end

-- the claim rule, one place: returns the new record and how the spin was paid ("free" / "bonus"), or nil
local function nextRecord(old, now)
	-- receipts always carried through: any write that dropped them would silently erase
	-- paid-spin idempotency (a redelivered receipt would then double-grant)
	if now - old.last >= COOLDOWN then
		local streak = (old.last > 0 and now - old.last <= GRACE and old.streak < DAYS) and (old.streak + 1) or 1
		local bonus = old.bonus
		local gotBonus = false
		if streak >= DAYS then bonus += BONUS gotBonus = true end
		return { last = now, streak = streak, bonus = bonus, receipts = old.receipts }, "free", gotBonus
	elseif old.bonus > 0 then
		return { last = old.last, streak = old.streak, bonus = old.bonus - 1, receipts = old.receipts }, "bonus", false
	end
	return nil
end

-- atomically claim a spin; returns new record, how, gotBonus, prev record   (nil on a DataStore error, false = none)
local function claim(player, now, spinAward)
 local function award(new)
  if new and spinAward and spinAward>0 then
   if new.bonus+spinAward>99 then return nil end
   new.bonus+=spinAward
  end
  return new
 end
	if useMemory() then
		local old = norm(memStore[player.UserId])
		local new, how, gotBonus = nextRecord(old, now)
  new=award(new)
		if not new then return false, nil, nil, old end
		memStore[player.UserId] = new
		return new, how, gotBonus, old
	end
	local new, how, gotBonus, prev
	local ok, err = pcall(function()
		store:UpdateAsync(key(player), function(raw)
			prev = norm(raw)
			new, how, gotBonus = nextRecord(prev, now)
   new=award(new)
			if not new then return nil end -- nil = no write
			return copy(new)
		end)
	end)
	if not ok then warn("[DailySpin] claim failed: " .. tostring(err)) return nil end
	if not new then return false, nil, nil, prev end
	return new, how, gotBonus, prev
end

local function unclaim(player, prev, claimed)
	-- the prize could not be paid: put the clock / streak back the way it was.
	-- v8 fix (Nov 7 review): the old version wrote `prev` back blindly, so a paid Spin1/Spin10 grant that landed between
	-- the claim and this rollback (GrantBonusSpins, another server) lost its bonus spins AND its receipt id (a
	-- redelivered receipt would then grant again). Now the rollback reads the CURRENT record: every receipt in it is
	-- kept, and only the bonus spin this claim used (or added on day 7) is undone.
	local function merged(raw)
		local cur = norm(raw)
		local out = copy(prev)
		for k, v in pairs(cur.receipts) do out.receipts[k] = v end
		local delta = claimed and (cur.bonus - claimed.bonus) or 0 -- bonus spins granted since the claim
		out.bonus = math.clamp(prev.bonus + math.max(0, delta), 0, 99)
		return out
	end
	if useMemory() then memStore[player.UserId] = merged(memStore[player.UserId]) return memStore[player.UserId] end
	local final
	pcall(function() store:UpdateAsync(key(player), function(raw) final = merged(raw) return final end) end)
	return final
end

local function status(player)
	refreshMythOwned(player) -- live ownership check: the popup/buy flow asks status first
	local r = recs[player]
	return { ok = true, left = left(player), streak = r and r.streak, bonus = r and r.bonus,
		mythOwned = tostring(player:GetAttribute("DailySpinMythOwned") or "") }
end

remote.OnServerInvoke = function(player, action)
	if action == "status" then return status(player) end
	if action ~= "spin" then return { ok = false, message = "bad request" } end
	-- rate limit + one at a time
	local t = os.clock()
	if lastReq[player] and t - lastReq[player] < 1 then return { ok = false, message = "slow down" } end
	lastReq[player] = t
	if inFlight[player] then return { ok = false, message = "already spinning" } end
	if not player:GetAttribute("DataLoaded") then return { ok = false, message = "loading your data, try again in a moment" } end
	if player:GetAttribute("InRound") == true then return { ok = false, message = "spin in the lobby" } end
	if player:GetAttribute("StarterPickNeeded") == true then return { ok = false, message = "pick your first blessing first" } end
	if loadFailed[player] then task.spawn(load, player) return { ok = false, message = "couldn't reach the server, try again soon" } end
	local l = left(player)
	if l == nil then return { ok = false, message = "loading, try again in a moment" } end
	if l > 0 and (recs[player].bonus or 0) <= 0 then return { ok = false, left = l, message = "next free spin soon" } end

	inFlight[player] = true
	local result
	local ok, err = pcall(function()
		local idx = pick()
		local r = Config.Rewards[idx]
		if not canGrant(player, r) then result = { ok = false, message = "rewards not ready yet, try again in a moment" } return end
		local now = os.time()
		local new, how, gotBonus, prev = claim(player, now, r.kind=="spins" and math.max(1,math.floor(tonumber(r.amount)or 1))or 0)
		if new == nil then result = { ok = false, message = "couldn't reach the server, try again soon" } return end
		if new == false then
			if prev then recs[player] = prev end
			publish(player)
			result = { ok = false, left = left(player), message = "already used today's spin" }
			return
		end
		local paid, label, extra = grant(player, r)
		if not paid then
			local back = unclaim(player, prev, new)
			recs[player] = back and norm(back) or prev
			publish(player)
			result = { ok = false, message = "spin failed, try again" }
			return
		end
		recs[player] = new
		publish(player)
		result = { ok = true, index = idx, label = label or r.label, how = how, streak = new.streak,
			bonusGranted = gotBonus, bonus = new.bonus, left = left(player) }
		if type(extra) == "table" then for k, v in pairs(extra) do result[k] = v end end
	end)
	inFlight[player] = nil
	if not ok then warn("[DailySpin] spin error: " .. tostring(err)) return { ok = false, message = "spin failed, try again" } end
	return result
end

grantFn.OnInvoke = function(player, n, receiptId)
	if typeof(player) ~= "Instance" or not player:IsA("Player") then return false end
	n = math.floor(tonumber(n) or 0)
	if n < 1 or n > 99 then return false end
	receiptId = tostring(receiptId or "")
	if receiptId == "" then return false end
	if loadFailed[player] then return false end
	if recs[player] == nil then return false end
	local new, already
	if useMemory() then
		new = norm(memStore[player.UserId])
		if new.receipts[receiptId] then already = true end
		if not already then
			new.bonus = math.clamp(new.bonus + n, 0, 99)
			new.receipts[receiptId] = true
			memStore[player.UserId] = copy(new)
		end
	else
		local ok, err = pcall(function()
			store:UpdateAsync(key(player), function(raw)
				-- pure transform (no side effects): UpdateAsync may re-run it internally on
				-- conflict, and re-running only recomputes the same record. Dedup + grant land
				-- in ONE atomic write, so a redelivered receipt can never double-grant.
				new = norm(raw)
				if new.receipts[receiptId] then already = true return nil end -- granted before: no second write, no double grant
				new.bonus = math.clamp(new.bonus + n, 0, 99)
				new.receipts[receiptId] = true
				local out = copy(new)
				-- fail closed before the record could outgrow the 4MB DataStore value limit
				-- (each receipt ~45 bytes; ~80k purchases fit - unreachable in practice, but
				-- better a retried purchase than a silent lost-grant write failure)
				local encOk, enc = pcall(function() return HttpService:JSONEncode(out) end)
				if not encOk or #enc > 3800000 then new = nil return nil end
				return out
			end)
		end)
		if not ok then warn("[DailySpin] grant failed: " .. tostring(err)) return false end
		if not already and not new then warn("[DailySpin] grant failed: no write") return false end
	end
	if not already then recs[player] = new publish(player) end
	return true
end

resetFn.OnInvoke = function(player, streak)
	if typeof(player) ~= "Instance" or not player:IsA("Player") then return false end
	local r = norm(recs[player])
	-- spin ready now; an optional streak puts the player on that day (last spin 24 h ago so the streak stays alive)
	if tonumber(streak) then
		r.streak = math.clamp(math.floor(tonumber(streak)), 0, DAYS)
		r.last = r.streak > 0 and (os.time() - COOLDOWN) or 0
	else
		r.last = r.streak > 0 and (os.time() - COOLDOWN) or 0
	end
	if useMemory() then memStore[player.UserId] = copy(r) else
		local ok = pcall(function() store:SetAsync(key(player), copy(r)) end)
		if not ok then return false end
	end
	recs[player] = r
	publish(player)
	return true
end

Players.PlayerAdded:Connect(function(p) task.spawn(load, p) end)
for _, p in ipairs(Players:GetPlayers()) do task.spawn(load, p) end
Players.PlayerRemoving:Connect(function(p)
	recs[p] = nil loadFailed[p] = nil inFlight[p] = nil lastReq[p] = nil
end)
````

## s0159-part-1

Path: `ServerScriptService/DataManager.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `e3693b8b9184ff85080153de62dcd17d2aa0ecc4a3a0eca33afa78e901f3eb14`.

````lua
local function prelaunchDevToolsOn()
 local f=game:GetService("ReplicatedStorage"):FindFirstChild("PrelaunchDevToolsNov13")
 return f and f:IsA("BoolValue")and f.Value==true
end
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ServerScriptService = game:GetService("ServerScriptService")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local dataStore = DataStoreService:GetDataStore("SurviveOnPillars_PlayerData_v1")
-- SAVE-WIPE FIX (Tab, Oct 10 2026, SOP Test): load/save go through ServerScriptService.DataSaveCore (UpdateAsync, retries,
-- session lock). A failed load NEVER falls back to saveable defaults: saving is blocked for that session and the player is
-- asked to rejoin. Same store name, same key, same fields (plus a "_lock" field). Diagnosis: see DataSaveCore's header.
-- ROLLBACK: restore this script from surviveonpillars-TEST-presavefix.rbxl (DataSaveCore can stay; nothing else uses it).
local RunService = game:GetService("RunService")
local DataSaveCore = require(ServerScriptService:WaitForChild("DataSaveCore", 10))
local core = DataSaveCore.new(dataStore)
local LOAD_FAIL_KICK = "We couldn't load your save right now (Roblox data servers are busy). Your progress is safe - please rejoin!"

local function safeSetWithRetry(key, value, attempts)
	attempts = attempts or 3
	for _ = 1, attempts do
		local ok, err = pcall(function()
			dataStore:SetAsync(key, value)
		end)
		if ok then return true end
		task.wait(0.5)
	end
	return false
end

local InventoryManager = require(ServerScriptService:WaitForChild("InventoryManager", 10))
local KitManager = require(ServerScriptService:WaitForChild("KitManager", 10))

local POTION_IDS = {"CashPotion", "XPPotion", "LuckPotion", "LegendaryLuckPotion", "MythicLuckPotion", "CelestialPotion"}
local QUEST_IDS = {"elim", "roll", "win"}

local function getKey(player)
	return "Player_" .. player.UserId
end

local applySavedSettings, collectSettings, validRollLuck

-- ===== v47 (Tab, Oct 10 2026): saved Settings =====
-- The Settings panel's values (volume, camera shake, UI scale, reduced motion, ...) used to reset every join. The client sends
-- changes through RS.SettingsUpdate; only these keys, with these types/ranges, are kept (as server attributes) and saved in ONE
-- new field, data.settings.
local SAVED_SETTINGS = {
	GameVolume = { "number", 0, 1 }, MusicVolume = { "number", 0, 1 }, UIScaleSetting = { "number", 0.5, 1.5 },
	CameraShake = { "boolean" }, ReducedMotion = { "boolean" }, LowDetailMode = { "boolean" },
	DisableVisualEffects = { "boolean" }, DisableGlobalMessages = { "boolean" },
	TradeRequest = { "string", All = true, Friends = true, None = true },
	UISounds = { "boolean" }, -- v252: Settings "UI Sounds" (menu sounds on/off). Additive: older saves simply have no key (= on).
	-- v266 (lane A, Oct 15): Settings expansion. All ADDITIVE: older saves have none of these keys and load exactly as before
	-- (each one falls back to its default on the client); only these names / types / ranges are ever kept.
	SFXVolume = { "number", 0, 1 }, UIVolume = { "number", 0, 1 },
	Shadows = { "boolean" }, ParticleQuality = { "string", Low = true, High = true },
	ShowStats = { "boolean" },
	ButtonSize = { "string", Small = true, Normal = true, Big = true }, HotbarSize = { "string", Small = true, Normal = true, Big = true },
	ShiftLockButton = { "boolean" },
}
local function validSetting(name, v)
	local spec = SAVED_SETTINGS[name]
	if not spec or type(v) ~= spec[1] then return false end
	if spec[1] == "number" then return v == v and v >= spec[2] and v <= spec[3] end
	if spec[1] == "string" then return spec[v] == true end
	return true
end
-- kept server-side per player (NOT re-written as attributes after load, so a late echo can never overwrite a newer client value)
local savedSettings = setmetatable({}, { __mode = "k" })
applySavedSettings = function(player, t)
	local keep = {}
	if type(t) == "table" then
		for name, v in pairs(t) do
			if validSetting(name, v) then keep[name] = v player:SetAttribute(name, v) end
		end
	end
	savedSettings[player] = keep
end
collectSettings = function(player)
	local t = {}
	for name, v in pairs(savedSettings[player] or {}) do
		if validSetting(name, v) then t[name] = v end
	end
	return t
end
task.spawn(function()
	local RSx = game:GetService("ReplicatedStorage")
	local ev = RSx:WaitForChild("SettingsUpdate", 30)
	if not ev then return end
	local AC = nil
	pcall(function() AC = require(game:GetService("ServerScriptService"):WaitForChild("AntiCheat", 5)) end)
	ev.OnServerEvent:Connect(function(player, name, value)
		if type(name) ~= "string" or not SAVED_SETTINGS[name] then return end
		if not player:GetAttribute("DataLoaded") then return end
		if AC and not AC:rateLimit(player, "SettingsSave", 30, 10) then return end
		if validSetting(name, value) then
			savedSettings[player] = savedSettings[player] or {}
			savedSettings[player][name] = value
		end
	end)
end)

-- v280 (the owner OK'd, Oct 15): a used luck potion (PotionManager sets RollLuck, KitHandler clears it on the next roll) is
-- saved in ONE new optional field, data.rollLuck. Before, the potion was taken from the saved count at once but the waiting
-- luck lived only in an attribute, so leaving before rolling lost it. ADDITIVE: absent in older saves (= no potion waiting);
-- only the 4 luck potion tiers are ever kept.
local ROLL_LUCK_TIERS = { EPIC = true, LEGENDARY = true, MYTHICAL = true, CELESTIAL = true }
function validRollLuck(v)
	if type(v) == "string" and ROLL_LUCK_TIERS[v] then return v end
	return nil
end

local function defaultData()
	return {
		coins = 100,
		wins = 0,
		losses = 0,
		eliminations = 0,
		deaths = 0,
		roundsPlayed = 0,
		gameTime = 0,
		rolls = 10,
		totalRolls = 0,
		epicPityCounter = 0,
		mythicPityCounter = 0,
		legendaryPityCounter = 0, -- v39: new key (Legendary pity); older saves don't have it and load as 0
		dailyRollClaimedDate = "",
		dailyRewardStreak = 0,
		dailyRewardLastClaimDate = "",
		settings = {}, -- v47: NEW key, the player's saved Settings (empty = the game's defaults); older saves load as {}
		inviteRollsLastClaim = 0, -- v48: NEW key, os.time() of the last 10-roll Free Rolls claim (0 = never); older saves load as 0
		inviteSteps = {}, -- v48: NEW key, Free Rolls steps done once per account {invite, like, favorite}; older saves load as {}
		robuxSpent = 0,
		redeemedCodes = "",
		battlePassXP = 0,
		battlePassPremium = false,
		passes = { VIPPass = false, DoubleCoins = false, SuperLuck = false },
		currentKit = "Default",
		ownedKits = {"Default"},
		potions = {
			CashPotion = 0,
			XPPotion = 0,
			LuckPotion = 0,
			MythicLuckPotion = 0,
			CelestialPotion = 0,
		},
		quests = {
			day = 0,
			progress = {elim = 0, roll = 0, win = 0},
			claimed = {elim = false, roll = false, win = false},
		},
		bpClaims = {},
	}
end

local function notifyLoaded(player)
	task.delay(0.5, function()
		local ev = ServerScriptService:FindFirstChild("DataLoadedEvent")
		if ev then ev:Fire(player) end
	end)
end

local function applyData(player, data)
	-- Leaderstats
	local leaderstats = player:FindFirstChild("leaderstats")
	if not leaderstats then
		leaderstats = Instance.new("Folder")
		leaderstats.Name = "leaderstats"
		leaderstats.Parent = player
	end

	local coins = leaderstats:FindFirstChild("Coins")
	if not coins then
		coins = Instance.new("IntValue")
		coins.Name = "Coins"
		coins.Parent = leaderstats
	end
	coins.Value = data.coins or 100
	player:SetAttribute("Losses", data.losses or 0)
	player:SetAttribute("Eliminations", data.eliminations or 0)
	player:SetAttribute("Deaths", data.deaths or 0)
	player:SetAttribute("GameTime", data.gameTime or 0)
	player:SetAttribute("RoundsPlayed", data.roundsPlayed or 0)

	local wins = leaderstats:FindFirstChild("Wins")
	if not wins then
		wins = Instance.new("IntValue")
		wins.Name = "Wins"
		wins.Parent = leaderstats
	end
	wins.Value = data.wins or 0

	player:SetAttribute("Rolls", data.rolls or 10)
	player:SetAttribute("TotalRolls", data.totalRolls or 0)
	player:SetAttribute("EpicPityCounter", data.epicPityCounter or 0)
	player:SetAttribute("MythicPityCounter", data.mythicPityCounter or 0)
	player:SetAttribute("LegendaryPityCounter", data.legendaryPityCounter or 0)
	player:SetAttribute("DailyRollClaimedDate", data.dailyRollClaimedDate or "")
	player:SetAttribute("DailyRewardStreak", data.dailyRewardStreak or 0)
	player:SetAttribute("DailyRewardLastClaimDate", data.dailyRewardLastClaimDate or "")
	applySavedSettings(player, data.settings)
	-- v280: a used luck potion that was still waiting on the next roll when they left comes back (old saves: no key = none)
	player:SetAttribute("RollLuck", validRollLuck(data.rollLuck))
	-- v48: Free Rolls (InviteRewards): the 24 h clock and the once-per-account steps
	player:SetAttribute("InviteRollsLastClaim", tonumber(data.inviteRollsLastClaim) or 0)
	do
		local st = type(data.inviteSteps) == "table" and data.inviteSteps or {}
		player:SetAttribute("InviteStep_Invite", st.invite == true)
		player:SetAttribute("InviteStep_Like", st.like == true)
		player:SetAttribute("InviteStep_Favorite", st.favorite == true)
	end
	player:SetAttribute("RobuxSpent", data.robuxSpent or 0)
	player:SetAttribute("RedeemedCodes", data.redeemedCodes or "")
	player:SetAttribute("BattlePassXP", data.battlePassXP or 0)
	player:SetAttribute("BattlePassPremium", data.battlePassPremium == true)
	for passName, passValue in pairs(data.passes or {}) do
		player:SetAttribute("Pass_" .. passName, passValue == true)
	end
	pcall(function()
		KitManager:setKit(player, data.currentKit or "Default")
	end)

	for _, potionId in ipairs(POTION_IDS) do
		local count = (data.potions and data.potions[potionId]) or 0
		player:SetAttribute("Potion_" .. potionId, count)
	end

	for _, questId in ipairs(QUEST_IDS) do
		local progress = (data.quests and data.quests.progress and data.quests.progress[questId]) or 0
		local claimed = (data.quests and data.quests.claimed and data.quests.claimed[questId]) == true
		player:SetAttribute("Quest_" .. questId, progress)
		player:SetAttribute("QuestClaimed_" .. questId, claimed)
	end
	player:SetAttribute("QuestDay", (data.quests and data.quests.day) or 0)

	-- Clear then apply Battle Pass claim attributes.
	local bpAttrsToClear = {}
	for attrName in pairs(player:GetAttributes()) do
		if string.sub(attrName, 1, 3) == "BP_" then
			table.insert(bpAttrsToClear, attrName)
		end
	end
	for _, attrName in ipairs(bpAttrsToClear) do
		player:SetAttribute(attrName, nil)
	end
	for attrName, value in pairs(data.bpClaims or {}) do
		player:SetAttribute(attrName, value)
	end

	-- Apply kit use counts
	for attrName, value in pairs(data.kitUseCounts or {}) do
		player:SetAttribute(attrName, value)
	end

	-- Apply collection milestone claims (IndexMilestone_<n>)
	for attrName, value in pairs(data.indexMilestones or {}) do
		player:SetAttribute(attrName, value)
	end

	-- v250: the HUD "!" seen snapshot. NEW optional keys hudSeenKits / hudSeenPotions (strings, written by HudSeenServer when the
	-- player opens Blessings / Items). Older saves have neither: the attributes stay nil and the HUD uses its v249 per-session snapshot.
	player:SetAttribute("HudSeenKits", type(data.hudSeenKits) == "string" and string.sub(data.hudSeenKits, 1, 4000) or nil)
	player:SetAttribute("HudSeenPotions", type(data.hudSeenPotions) == "string" and string.sub(data.hudSeenPotions, 1, 1000) or nil)

	InventoryManager:setKits(player, data.ownedKits or {"Default"})
	player:SetAttribute("DataLoaded", true)
	notifyLoaded(player)
end

-- Re-check real gamepass ownership on join, so a pass is never lost if a save failed.
-- Only grants (never revokes): if Roblox says they own it, the attribute is set true.
local function verifyGamePasses(player)
	local products = ReplicatedStorage:FindFirstChild("ShopProducts")
	if not products then return end
	-- ShopProducts is a ModuleScript; require it safely
	local okMod, mod = pcall(function()
		return require(products)
	end)
	if not okMod or not mod or not mod.GamePasses then return end
	for _, def in pairs(mod.GamePasses) do
		local gid = def.gamepassId
		if gid and gid > 0 then
			local attr = "Pass_" .. def.pass
			if player:GetAttribute(attr) ~= true then
				local ok, owns = pcall(function()
					return MarketplaceService:UserOwnsGamePassAsync(player.UserId, gid)
				end)
				if ok and owns then
					player:SetAttribute(attr, true)
				end
			end
		end
	end
end

local function gatherData(player)
	local ownedKits = {}
	for kitName in pairs(InventoryManager:getKits(player)) do
		table.insert(ownedKits, kitName)
	end
	table.sort(ownedKits)

	local kitUseCounts = {}
	for attrName, value in pairs(player:GetAttributes()) do
		if string.sub(attrName, 1, 12) == "KitUseCount_" then
			kitUseCounts[attrName] = value
		end
	end

	local potions = {}
	for _, potionId in ipairs(POTION_IDS) do
		potions[potionId] = player:GetAttribute("Potion_" .. potionId) or 0
	end

	local questProgress = {}
	local questClaimed = {}
	for _, questId in ipairs(QUEST_IDS) do
		questProgress[questId] = player:GetAttribute("Quest_" .. questId) or 0
		questClaimed[questId] = player:GetAttribute("QuestClaimed_" .. questId) == true
	end

	local bpClaims = {}
	for attrName, value in pairs(player:GetAttributes()) do
		if string.sub(attrName, 1, 3) == "BP_" then
			bpClaims[attrName] = value
		end
	end

	local indexMilestones = {}
	for attrName, value in pairs(player:GetAttributes()) do
		if string.sub(attrName, 1, 15) == "IndexMilestone_" then
			indexMilestones[attrName] = value
		end
	end

	local coins = 100
	local wins = 0
	local leaderstats = player:FindFirstChild("leaderstats")
	if leaderstats then
		local coinObj = leaderstats:FindFirstChild("Coins")
		if coinObj then coins = coinObj.Value end
		local winsObj = leaderstats:FindFirstChild("Wins")
		if winsObj then wins = winsObj.Value end
	end

	return {
		coins = coins,
		wins = wins,
		losses = player:GetAttribute("Losses") or 0,
		eliminations = player:GetAttribute("Eliminations") or 0,
		deaths = player:GetAttribute("Deaths") or 0,
		roundsPlayed = player:GetAttribute("RoundsPlayed") or 0,
		gameTime = player:GetAttribute("GameTime") or 0,
		kitUseCounts = kitUseCounts,
		-- v250: optional, only present once the HUD has recorded what the player has looked at (absent = same as a v249 save)
		hudSeenKits = type(player:GetAttribute("HudSeenKits")) == "string" and player:GetAttribute("HudSeenKits") or nil,
		hudSeenPotions = type(player:GetAttribute("HudSeenPotions")) == "string" and player:GetAttribute("HudSeenPotions") or nil,
		-- v280: optional, only present while a used luck potion is still waiting on the next roll (absent = same as a v279 save)
		rollLuck = validRollLuck(player:GetAttribute("RollLuck")),
		rolls = player:GetAttribute("Rolls") or 10,
		totalRolls = player:GetAttribute("TotalRolls") or 0,
		epicPityCounter = player:GetAttribute("EpicPityCounter") or 0,
		mythicPityCounter = player:GetAttribute("MythicPityCounter") or 0,
		legendaryPityCounter = player:GetAttribute("LegendaryPityCounter") or 0,
		dailyRollClaimedDate = player:GetAttribute("DailyRollClaimedDate") or "",
		dailyRewardStreak = player:GetAttribute("DailyRewardStreak") or 0,
		dailyRewardLastClaimDate = player:GetAttribute("DailyRewardLastClaimDate") or "",
		settings = collectSettings(player),
		inviteRollsLastClaim = tonumber(player:GetAttribute("InviteRollsLastClaim")) or 0,
		inviteSteps = {
			invite = player:GetAttribute("InviteStep_Invite") == true,
			like = player:GetAttribute("InviteStep_Like") == true,
			favorite = player:GetAttribute("InviteStep_Favorite") == true,
		},
		robuxSpent = player:GetAttribute("RobuxSpent") or 0,
		battlePassXP = player:GetAttribute("BattlePassXP") or 0,
		battlePassPremium = player:GetAttribute("BattlePassPremium") == true,
		passes = (function()
			-- every pass in ShopProducts.SavedPasses (Tab, Oct 2026: new shop passes + legacy FastRoll)
			local t = {}
			local names = { "VIPPass", "DoubleCoins", "SuperLuck", "FastRoll", "AutoRoll", "FastRollPass", "Luck2x", "Global2xLuck" }
			pcall(function()
				local m = require(ReplicatedStorage:WaitForChild("ShopProducts", 2))
				if m and m.SavedPasses then names = m.SavedPasses end
			end)
			for _, n in ipairs(names) do t[n] = player:GetAttribute("Pass_" .. n) == true end
			return t
		end)(),
		redeemedCodes = player:GetAttribute("RedeemedCodes") or "",
		currentKit = player:GetAttribute("CurrentKit") or "Default",
		ownedKits = ownedKits,
		potions = potions,
		quests = {
			day = player:GetAttribute("QuestDay") or 0,
			progress = questProgress,
			claimed = questClaimed,
		},
		bpClaims = bpClaims,
		indexMilestones = indexMilestones,
	}
end

-- v73 (Tab night shift, Oct 11 2026): ONE write at a time per player. Before, the 60 s autosave, a DataSaveNow save and
-- the leave save could be in flight together; whichever UpdateAsync landed LAST won, so an older autosave snapshot could
-- land after the leave save (losing the last seconds, e.g. a purchase right before leaving) and re-stamp the session lock
-- (the next server then waited 20 s to load them). Now: the snapshot is gathered FIRST (synchronously, before any yield,
-- so the leave save still reads the player before other PlayerRemoving handlers clear their state), then the write waits
-- for any write already in flight, and an older snapshot is never written after a newer one has landed.
local saveBusy, saveSeq, savedSeq = {}, {}, {} -- [userId]
local function save(player, release)
	if not player:GetAttribute("DataLoaded") then return false end
	if player:GetAttribute("SaveBlocked") then return false end -- the load failed (or another server owns the save): never write
	if player:GetAttribute("SaveReleased") and not release then return false end -- the final save already ran
	local ok, result = pcall(function()
		return gatherData(player)
	end)
	if not ok then return false end
	local uid = player.UserId
	local seq = (saveSeq[uid] or 0) + 1
	saveSeq[uid] = seq
	local t0 = os.clock()
	while saveBusy[uid] and os.clock() - t0 < 25 do task.wait(0.1) end
	if not release and player:GetAttribute("SaveReleased") then return false end -- the final save got there first
	if (savedSeq[uid] or 0) > seq then return true end -- a newer snapshot already landed; this one is stale
	saveBusy[uid] = true
	local okS, saved, why = pcall(function() return core:save(getKey(player), result, release) end)
	saveBusy[uid] = nil
	if not okS then saved, why = false, saved end
	if saved then savedSeq[uid] = math.max(savedSeq[uid] or 0, seq) end
	if release then saveSeq[uid] = nil savedSeq[uid] = nil end -- session over (a rejoin starts a fresh sequence)
	if not saved then
		warn("[DataManager] save failed for " .. player.Name .. ": " .. tostring(why))
		if why == "locked by another server" then player:SetAttribute("SaveBlocked", true) end
	end
	return saved == true
end

local releasing = {} -- userId -> true while this server's final save for them is in flight
local function load(player)
	local key = getKey(player)
	-- rejoined this same server before their leave-save finished: let it land first, or we'd load the older copy
	local t0 = os.clock()
	while releasing[player.UserId] and os.clock() - t0 < 15 do task.wait(0.25) end
	local status, data, detail = core:load(key, function() return player.Parent == Players end)
	if status == "failed" then
		if detail == "left" then return end
		-- NEVER apply defaults as saveable data here: that is exactly what wiped saves before
		warn("[DataManager] load FAILED for " .. player.Name .. " (" .. tostring(detail) .. "): saving is blocked for this session")
		player:SetAttribute("SaveBlocked", true)
		if RunService:IsStudio() then
			applyData(player, defaultData()) -- Studio play-test only (e.g. API access off); never saved
		else
			pcall(function() player:Kick(LOAD_FAIL_KICK) end)
		end
		return
	end
	if player.Parent ~= Players then
		-- left while loading: hand the session lock straight back
		if status == "ok" and type(data) == "table" then task.spawn(function() pcall(function() core:save(key, data, true) end) end) end
		return
	end
	applyData(player, (status == "ok" and type(data) == "table") and data or defaultData())
	task.spawn(function() pcall(verifyGamePasses, player) end)
	print("[DataManager] Loaded data for " .. player.Name .. " (" .. status .. (detail and (", " .. detail) or "") .. ")")
end

local function reset(player)
	applyData(player, defaultData())
	pcall(function()
		dataStore:RemoveAsync(getKey(player))
	end)
	print("[DataManager] Reset data for " .. player.Name)
end

-- v41 (Tab, Oct 10 2026, the owner: "Lock /reset data to my account only"): only the owner (<owner account>) can use /resetdata.
local RESETDATA_OWNER_ID = <owner user id>

local function hookChat(player)
 if not prelaunchDevToolsOn()then return end
	pcall(function()
		if player.Chatted then
			player.Chatted:Connect(function(message)
				if string.lower(message) == "/resetdata" then
					if player.UserId ~= RESETDATA_OWNER_ID then
						warn("[DataManager] /resetdata refused for " .. player.Name .. " (" .. tostring(player.UserId) .. ")")
						return
					end
					reset(player)
					return
				end
				-- v70 (Tab, Oct 11 2026, the owner: "gimme just me like 100 celestial potions"): owner-only potion grant.
				-- Usage: /givepotion Celestial 100  (name = Cash, XP, Luck, Legendary, Mythic, Celestial; amount 1-1000, default 1)
				local lower = string.lower(message)
				if string.sub(lower, 1, 11) == "/givepotion" then
					if player.UserId ~= RESETDATA_OWNER_ID then
						warn("[DataManager] /givepotion refused for " .. player.Name .. " (" .. tostring(player.UserId) .. ")")
						return
					end
					if not player:GetAttribute("DataLoaded") then return end
					local name, amt = string.match(lower, "^/givepotion%s+(%a+)%s*(%d*)")
					if not name then return end
					local amount = math.clamp(tonumber(amt) or 1, 1, 1000)
					local alias = {cash = "CashPotion", xp = "XPPotion", luck = "LuckPotion", legendary = "LegendaryLuckPotion", legendaryluck = "LegendaryLuckPotion", mythic = "MythicLuckPotion", mythicluck = "MythicLuckPotion", celestial = "CelestialPotion"}
					local id = alias[name] or alias[string.gsub(name, "potion$", "")]
					if not id then
						for _, pid in ipairs(POTION_IDS) do
							if string.lower(pid) == name then id = pid end
						end
					end
					if not id then return end
					local pm = ServerScriptService:FindFirstChild("PotionManager")
					local fn = pm and pm:FindFirstChild("AddPotion")
					if fn then
						pcall(function() fn:Invoke(player, id, amount) end)
					else
						player:SetAttribute("Potion_" .. id, (player:GetAttribute("Potion_" .. id) or 0) + amount)
					end
					local sn = ServerScriptService:FindFirstChild("DataSaveNow")
					if sn then sn:Fire(player) end
					print("[DataManager] /givepotion " .. id .. " x" .. amount .. " for " .. player.Name)
				end
			end)
		end
	end)
end

for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(function()
		pcall(load, player)
	end)
	hookChat(player)
end

Players.PlayerAdded:Connect(function(player)
	task.spawn(function()
		pcall(load, player)
	end)
	hookChat(player)
end)

Players.PlayerRemoving:Connect(function(player)
	task.spawn(function()
		player:SetAttribute("SaveReleased", true) -- first, so a concurrent autosave can't re-take the lock
		releasing[player.UserId] = true
		pcall(save, player, true) -- final save releases the session lock
		releasing[player.UserId] = nil
	end)
end)

-- Save one player right now (Tab, Oct 2026): fired by the receipt handler and the codes server after a grant.
local saveNowEv = ServerScriptService:FindFirstChild("DataSaveNow")
if not saveNowEv then
	saveNowEv = Instance.new("BindableEvent")
	saveNowEv.Name = "DataSaveNow"
	saveNowEv.Parent = ServerScriptService
end
local lastSaveNow = {}
saveNowEv.Event:Connect(function(player)
	if typeof(player) ~= "Instance" or not player:IsA("Player") then return end
	local t = os.clock()
	if lastSaveNow[player] and t - lastSaveNow[player] < 6 then
		-- coalesce bursts (DataStore write budget); a deferred save picks up everything granted meanwhile
		if lastSaveNow[player] > t then return end
		lastSaveNow[player] = lastSaveNow[player] + 6
		task.delay(lastSaveNow[player] - t, function() if player.Parent then pcall(save, player) end end)
		return
	end
	lastSaveNow[player] = t
	task.spawn(function() pcall(save, player) end)
end)
Players.PlayerRemoving:Connect(function(p) lastSaveNow[p] = nil end)
-- v73: synchronous save for the purchase receipt handler (returns true once the write landed, false otherwise)
local saveSyncFn = ServerScriptService:FindFirstChild("DataSaveSync")
if not saveSyncFn then
	saveSyncFn = Instance.new("BindableFunction")
	saveSyncFn.Name = "DataSaveSync"
	saveSyncFn.Parent = ServerScriptService
end
saveSyncFn.OnInvoke = function(player)
	if typeof(player) ~= "Instance" or not player:IsA("Player") then return false end
	local ok, r = pcall(save, player)
	return ok and r == true
end

-- Autosave every 60 seconds for all loaded players.
task.spawn(function()
	while true do
		task.wait(60)
		for _, player in ipairs(Players:GetPlayers()) do
			if player:GetAttribute("DataLoaded") then
				pcall(save, player)
			end
		end
	end
end)
-- Save all loaded players on server shutdown: in parallel, releasing their locks, and wait for them (Roblox allows 30 s).
game:BindToClose(function()
	local pending = 0
	for _, player in ipairs(Players:GetPlayers()) do
		if player:GetAttribute("DataLoaded") and not player:GetAttribute("SaveReleased") then
			pending += 1
			task.spawn(function()
				player:SetAttribute("SaveReleased", true)
				pcall(save, player, true)
				pending -= 1
			end)
		end
	end
	local t0 = os.clock()
	-- v58: also wait for the leave-saves PlayerRemoving already started (they mark SaveReleased, so they weren't counted above)
	while (pending > 0 or next(releasing) ~= nil) and os.clock() - t0 < 25 do task.wait(0.1) end
end)
````

## s0160-part-1

Path: `ServerScriptService/DataSaveCore.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `76ff7e8eba716c726ae41b1998ee58b92f2cacf4a082015fefb5ceb0b37465ab`.

````lua
-- DataSaveCore (Tab, Oct 10 2026, SOP Test save-wipe fix). Used by ServerScriptService.DataManager.
-- WHY DATA WIPED: DataManager.load() did ONE GetAsync; if it errored (DataStore throttle / outage / slow start) it applied
-- defaultData() AND marked the player DataLoaded, so the 60 s autosave, DataSaveNow and the leave/shutdown saves then wrote
-- those defaults over the real save with SetAsync. One failed read = a wiped player. Also: SetAsync blindly overwrote, so a
-- server hop could let the old server's late save land on top of the new server's newer data.
-- FIX (same store name, same key "Player_<UserId>", same fields; the only addition is a "_lock" field old code ignores):
--  * load: UpdateAsync with retries + backoff. A missing record = a new player (defaults, saving allowed). An error after
--    every retry = "failed": the caller blocks saving for that session (and kicks in a live server), defaults are NEVER saved.
--  * session lock: load/save stamp _lock = {job = JobId, t = os.time()}. A save never writes over a FRESH lock held by
--    another server; a load waits for another server's lock to be released (leave save) and takes it over after lockWait
--    seconds or once it is stale (no save for lockStale seconds, e.g. a crashed server).
--  * the leave / shutdown save releases the lock.
local Core = {}
Core.__index = Core

function Core.new(store, opts)
	opts = opts or {}
	local self = setmetatable({}, Core)
	self.store = store
	self.job = opts.job or ((game.JobId ~= "" and game.JobId) or "studio")
	self.loadAttempts = opts.loadAttempts or 5
	self.backoff = opts.backoff or { 1, 2, 4, 8 }
	self.saveAttempts = opts.saveAttempts or 3
	self.lockStale = opts.lockStale or 150
	self.lockWait = opts.lockWait or 20
	self.lockRetry = opts.lockRetry or 4
	self.now = opts.now or os.time
	self.wait = opts.wait or task.wait
	return self
end

local function lockOf(v)
	if type(v) == "table" and type(v._lock) == "table" then return v._lock end
	return nil
end

-- returns status ("ok" | "new" | "failed"), data (table or nil), detail
-- alive(): optional, false stops waiting (player left)
function Core:load(key, alive)
	local waited, errors, lastErr = 0, 0, nil
	while true do
		if alive and not alive() then return "failed", nil, "left" end
		local blocked = false
		local steal = waited >= self.lockWait
		local ok, res = pcall(function()
			return self.store:UpdateAsync(key, function(old)
				blocked = false
				if old == nil then return nil end -- new player: nothing to write yet
				if type(old) ~= "table" then return nil end
				local l = lockOf(old)
				if l and l.job ~= self.job and (self.now() - (tonumber(l.t) or 0)) < self.lockStale and not steal then
					blocked = true
					return nil -- another server still holds this save: don't touch it
				end
				old._lock = { job = self.job, t = self.now() }
				return old
			end)
		end)
		if ok then
			if blocked then
				self.wait(self.lockRetry)
				waited += self.lockRetry
			elseif res == nil then
				return "new", nil, nil
			elseif type(res) == "table" then
				return "ok", res, steal and "lock taken over" or nil
			else
				return "failed", nil, "unexpected value type " .. typeof(res)
			end
		else
			errors += 1
			lastErr = tostring(res)
			if errors >= self.loadAttempts then return "failed", nil, lastErr end
			self.wait(self.backoff[math.min(errors, #self.backoff)] or 8)
		end
	end
end

-- data: the full gathered table (it is stamped with _lock). release: true on leave / shutdown.
-- returns ok, why
function Core:save(key, data, release)
	if type(data) ~= "table" then return false, "no data" end
	local lastErr
	for i = 1, self.saveAttempts do
		local refused = false
		local ok, err = pcall(function()
			self.store:UpdateAsync(key, function(old)
				refused = false
				local l = lockOf(old)
				if l and l.job ~= self.job and (self.now() - (tonumber(l.t) or 0)) < self.lockStale then
					refused = true
					return nil -- another server took this save over: never overwrite it from here
				end
				data._lock = (not release) and { job = self.job, t = self.now() } or nil
				return data
			end)
		end)
		if ok then
			if refused then return false, "locked by another server" end
			return true, nil
		end
		lastErr = tostring(err)
		if i < self.saveAttempts then self.wait(i) end
	end
	return false, lastErr
end

return Core
````

## s0161-part-1

Path: `ServerScriptService/DoozaTestGrant.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `7a3b792c4c629cd592f962af5851e857a4e7739cbd13c6c7f2b6ad25e376c63c`.

````lua
-- DOOZA TEST (Nov 20 2026, temporary): grants the test blessing "Dooza Test" to the owner only, once
-- DataManager has finished loading their save (it sets the DataLoaded attribute at the end of applyData).
-- This script only adds the blessing to the inventory; it does not touch coins, rolls or any saved field directly,
-- and DataManager's own leave save picks the kit up from InventoryManager like any other blessing.
-- To remove the test blessing: delete this script and the 5 marked entries, then publish again.
local Players = game:GetService("Players")
local SSS = game:GetService("ServerScriptService")
local InventoryManager = require(SSS:WaitForChild("InventoryManager", 10))

local OWNER_USER_ID = <owner user id> -- <owner account>
local TEST_KIT = "Dooza Test"

local function grant(player)
	if player.UserId ~= OWNER_USER_ID then return end
	local t0 = os.clock()
	while player.Parent and not player:GetAttribute("DataLoaded") and os.clock() - t0 < 25 do
		task.wait(0.5)
	end
	if not player.Parent or not player:GetAttribute("DataLoaded") then return end
	if InventoryManager:hasKit(player, TEST_KIT) then return end
	InventoryManager:addKit(player, TEST_KIT)
	print("[DoozaTestGrant] granted " .. TEST_KIT .. " to " .. player.Name)
end

Players.PlayerAdded:Connect(function(p) task.spawn(grant, p) end)
for _, p in ipairs(Players:GetPlayers()) do task.spawn(grant, p) end
````

## s0162-part-1

Path: `ServerScriptService/EconomyNov10.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `a945351bf2de970807efb0f5401dd605fbb4f4ad4a891749aeee04ecbd452a4c`.

````lua
-- EconomyNov10 (ModuleScript, Tab, Nov 10 2026, task c50d45ee): THE one place for every ROUND cash number.
-- the owner 3:29-3:30 PM Nov 10: "50 for a player KO, 50 for a bot too + 100 cash for 1st place etc, add onto it, make it all better"
-- + "a fully good economy system ... the numbers should correlate to each other and look pretty, like even numbers".
-- Switch: ReplicatedStorage.EconomyNov10 (BoolValue). false = the v1000 economy exactly (KO 50 with no time limit, win 100, nothing else).
-- Ladder (all multiples of 5, each step the one above halved):  1st 100  >  2nd 50 (= one KO)  >  3rd 25  >  play 10.
-- Read by CoinHandler (KO), SOPEconomyNov10Server (placements / play / draw) and DailyQuestManager (quest text).
-- Nothing here touches odds, pity, prices, Robux, passes, the Battle Pass or saved data keys; cash goes through ServerUtil:addCoins
-- (leaderstats.Coins, saved by DataManager exactly like every other cash reward).
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local M = {}
M.KO = 50               -- knock someone off, a player OR a bot (same as before)
M.KO_WINDOW = 15        -- KO cash only if your hit landed in the last 15 s before they went out (before: any time in that life)
M.FIRST = 100           -- 1st place: paid by RoundSystem (unchanged, not doubled); here only for the breakdown
M.SECOND = 50           -- NEW 2nd place (the last one knocked out before the winner)
M.THIRD = 25            -- NEW 3rd place
M.DRAW = 50             -- NEW draw (2+ still standing when the round ends): each real player standing gets the 2nd-place cash, no 1st
M.DRAW_MIN_SECONDS = 90 -- a real draw needs the full water rise; a round that stopped earlier (crash / safety stop) pays no draw cash
M.PLAY = 10             -- NEW: everyone who played the round, so nobody earns 0
M.PLAY_MIN_MOVE = 10    -- ...played = in the round at GO!, not AFK, and moved 10+ studs or got hit or knocked someone off
M.ROUND_TO = 5          -- Double Coins x2 / VIP x1.5 on the NEW rewards round to the nearest 5 (VIP 3rd = 40, not 37)
M.QUEST_ELIM_DESC = "Knock off 3 players or bots" -- the daily quest text (bots always counted; the old text said "players")

function M.on()
	local b = RS:FindFirstChild("EconomyNov10")
	return b ~= nil and b:IsA("BoolValue") and b.Value == true
end

-- the game's pass math (CoinHandler / RoundSystem: x2 Double Coins, then x1.5 VIP), rounded to the nearest 5
function M.passCash(player, base)
	local n = base
	if player:GetAttribute("Pass_DoubleCoins") then n *= 2 end
	if player:GetAttribute("Pass_VIPPass") then n *= 1.5 end
	return math.floor(n / M.ROUND_TO + 0.5) * M.ROUND_TO
end

-- exactly what RoundSystem pays the winner (for the breakdown line only; RoundSystem pays it)
function M.winCash(player)
	local n = M.FIRST
	if player:GetAttribute("Pass_DoubleCoins") then n *= 2 end
	if player:GetAttribute("Pass_VIPPass") then n = math.floor(n * 1.5) end
	return n
end

-- this round's cash, part by part, published as the player attribute RoundCashParts ("2ND 50|KO 100|PLAY 10", not saved)
-- for the end-of-round results card. Display only.
local ORDER = { "WIN", "2ND", "3RD", "DRAW", "KO", "PLAY" }
local parts = {}
function M.resetParts(player)
	parts[player] = nil
	if player:GetAttribute("RoundCashParts") ~= nil then player:SetAttribute("RoundCashParts", nil) end
end
function M.addPart(player, key, amount)
	if typeof(player) ~= "Instance" or not player:IsA("Player") or (amount or 0) <= 0 then return end
	local t = parts[player]
	if not t then t = {} parts[player] = t end
	t[key] = (t[key] or 0) + amount
	local out = {}
	for _, k in ipairs(ORDER) do if t[k] then table.insert(out, k .. " " .. t[k]) end end
	player:SetAttribute("RoundCashParts", table.concat(out, "|"))
end
function M.getParts(player) return parts[player] end
Players.PlayerRemoving:Connect(function(p) parts[p] = nil end)

return M
````

## s0163-part-1

Path: `ServerScriptService/FlashServer.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `46af6a7edbab258a405e9855be0b0eb06bd795a71447eab72e1515ff9b74f21a`.

````lua
-- FlashServer (Tab, SOP Test): FLASH's blessing "Lightning Dash".
-- v918 (the owner, Nov 9 2026 12:44 PM: "She isn't supposed to be invisible or nun it's just a dash no cloak" ... "make it a lil more
-- than 1 pillar gap js to make sure they don't fall while dashing and also don't make her faster after using the ability she should
-- js naturally be fast only her ability is dash"; 12:45 PM: "Also lighting bolt vfx when it happens a big thunderstorms lighting vfx"):
--   Press (Q / Y / the BLESSING button): a BIG thunderstorm lightning strike cracks down out of the sky onto the spot she leaves
--   (tall jagged bolt + flickers, a sky flash, ground flash, cracks, thunder) and she DASHES flat the way she is steering (her move
--   direction; where she faces with no input; the camera does not matter), CFG.DIST studs at CFG.SPEED with no gravity, a short
--   hang, then a clean stop that keeps a little speed. Works in the air. No invisibility, no speed boost, no push, no aim assist.
--   The dash itself runs on her own client (FlashClient "dashgo") so it is instant and exact. Cooldown 16 s from the press.
--   Her speed is her passive: KitManager Flash walkSpeedBonus 9 (walk 25 vs 16 default), unchanged.
--   (v527-v917 "Lightning Cloak" (invisible 5 s + 1.5x speed) removed; the v513-v526 camera Lightning Dash is in
--   ServerStorage.SOPv527_Removed.FlashServer_v526.)
-- Hooks: UseKitAbility beside KitAbilityHandler (kind "lightningdash" has no entry there). FlashEvent: "dashgo"/"dashstop" to her
-- client, "dash" to all (BlessingSignatureFX afterimages), client -> server "dashend" (her landing point, for the streak + spark).
-- Numbers: ReplicatedStorage.KitAbilities.Flash (cooldown, distance, speed).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local KIT = "Flash"
local KitManager = require(SSS:WaitForChild("KitManager", 10))
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local KitAbilities = require(RS:WaitForChild("KitAbilities", 10))
local CombatUtil, KnockTag = nil, nil
pcall(function() CombatUtil = require(SSS:WaitForChild("CombatUtil", 10)) end)
local DEF = KitAbilities[KIT] or {}
local CFG = {
	-- v918: the DASH. DIST = how far one dash carries her flat (the edge-to-edge gap between neighbouring pillars x ~1.3, so a dash
	-- from a pillar's edge lands well onto the next one and never reaches the one after), SPEED studs/s while dashing, HANG = a short
	-- float at the end (no gravity), KEEP = the little speed she keeps when it lets go (under her walk speed, so no boost).
	COOLDOWN = DEF.cooldown or 16, DIST = DEF.distance or 52, SPEED = DEF.speed or 120, HANG = 0.1, KEEP = 14,
	SKY = 150,
}
local SND = { zap = "rbxassetid://9125980435", crack = "rbxassetid://9117982785", whoosh = "rbxassetid://9126229490", thunder = "rbxassetid://9114277757" } -- (thunder: the lab thunder already used in the place)
local TEX = { spark = "rbxasset://textures/particles/sparkles_main.dds" }
local VOLT = Color3.fromRGB(255, 225, 0)
local WHITE = Color3.fromRGB(255, 255, 230)
local RED = Color3.fromRGB(235, 30, 20)
local CYAN = Color3.fromRGB(255, 200, 0) -- (v527: the bolt helpers' glow is saturated yellow now - the owner "stronger and more saturated")
local ORANGE = Color3.fromRGB(255, 120, 0)
local ANIM = { cast = "rbxassetid://113470000307414" } -- v529: the oct28 Flash avatar's LIGHTNING VANISH signature (was 138452366864704) -- her own signature (the dash pose), played short as the bolt hits
local N11A = (function() local f = game:GetService("ReplicatedStorage"):FindFirstChild("AnimsNov11") return f ~= nil and f:IsA("BoolValue") and f.Value == true end)() -- Nov 11 (Tab, the owner "improve the animations ... everything"): the Blender-keyed blessing animation behind RS.AnimsNov11 (read at server start); false = the old clip, speed and start point exactly
if N11A then ANIM.cast = "rbxassetid://99467862363050" end -- plays whole at x1 (was a slice of the old clip from 0.45 s at x1.8)

local abilityRemote = RS:WaitForChild("UseKitAbility", 30)
local fEvent = RS:FindFirstChild("FlashEvent")
if not fEvent then fEvent = Instance.new("RemoteEvent") fEvent.Name = "FlashEvent" fEvent.Parent = RS end
local function now() return os.clock() end

local active, readyAt = {}, {}
local Flash = { active = active, readyAt = readyAt, CFG = CFG }
_G.SOPFlash = Flash
local function sendCooldown(player, s, label) if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, s, true, label) end) end end
local function fail(player, msg) if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, 0, msg) end) end end
local function frozen(char) return char and (type(char:GetAttribute("ChronosStasis")) == "number" or (char:GetAttribute("SOPTimeStopUntil") or 0) > now()) end
local function alive(player, char)
	if not char or not char.Parent or player.Character ~= char then return nil end
	local root = char:FindFirstChild("HumanoidRootPart") local hum = char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return nil end
	return root, hum
end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude < 0.05 then return fb end return f.Unit end
local fxFolder = Workspace:FindFirstChild("FlashFX")
if not fxFolder then fxFolder = Instance.new("Folder") fxFolder.Name = "FlashFX" fxFolder.Parent = Workspace end
local function rayParams(char)
	local ex = { fxFolder }
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex, p.Character) end end
	for _, n in ipairs({ "Bots", "CenterLoot", "AbilityFX", "PhoenixFX", "JudasFX", "NecromancerFX", "SwimmerDashFX", "BerserkerRageFX" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	for _, m in ipairs(Workspace:GetChildren()) do if m.Name == "Skeleton" then table.insert(ex, m) end end
	if char then table.insert(ex, char) end
	local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Exclude rp.FilterDescendantsInstances = ex rp.IgnoreWater = true
	pcall(function() rp.RespectCanCollide = true end)
	return rp
end

-- ===== look =====
local function anchored(name, size, cf, color, transp, shape)
	local p = Instance.new("Part") p.Name = name p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false
	p.Size = size p.CFrame = cf p.Color = color p.Material = Enum.Material.Neon p.Transparency = transp or 0
	if shape then p.Shape = shape end
	p.Parent = fxFolder
	return p
end
local function soundAt(parent, id, vol, pitch)
	local s = Instance.new("Sound") s.SoundId = id s.Volume = vol or 0.6 s.PlaybackSpeed = pitch or 1 s.RollOffMaxDistance = 110 s.RollOffMinDistance = 10
	s.Parent = parent s:Play() Debris:AddItem(s, 4)
end
local function sparks(pos, n, speed)
	local a = anchored("FlashSpark", Vector3.new(1, 1, 1), CFrame.new(pos), VOLT, 1)
	local e = Instance.new("ParticleEmitter") e.Texture = TEX.spark e.Color = ColorSequence.new(WHITE, VOLT) e.LightEmission = 1
	e.Size = NumberSequence.new(0.7, 0) e.Lifetime = NumberRange.new(0.2, 0.4) e.Speed = NumberRange.new(speed * 0.5, speed) e.SpreadAngle = Vector2.new(180, 180)
	e.Rate = 0 e.Drag = 3 e.Parent = a e:Emit(n)
	Debris:AddItem(a, 0.6)
end
local function ring(pos, d0, d1, t, color)
	local p = anchored("FlashRing", Vector3.new(0.25, d0, d0), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), color, 0.1, Enum.PartType.Cylinder)
	TweenService:Create(p, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.08, d1, d1), Transparency = 1 }):Play()
	Debris:AddItem(p, t + 0.1)
end
-- a jagged lightning arc from a to b: a white-hot core inside an electric-blue glow (v441: v440's yellow-on-yellow vanished on the
-- yellow pillars), 3-8 kinked segments, gone in about 0.25 s
local function bolt(a, b, color, w, life, glowC, branches)
	w = w or 0.18
	local n = math.clamp(math.floor((b - a).Magnitude / 3), 3, 9)
	local prev = a
	local kink = math.clamp(w * 12, 2.2, 5)
	life = life or (0.2 + math.random() * 0.1)
	glowC = glowC or CYAN
	for i = 1, n do
		local u = i / n
		local p = a:Lerp(b, u)
		if i < n then p = p + Vector3.new((math.random() - 0.5) * kink, (math.random() - 0.5) * kink, (math.random() - 0.5) * kink) end
		local len = (p - prev).Magnitude
		if len > 0.05 then
			local cf = CFrame.lookAt(prev, p) * CFrame.new(0, 0, -len / 2)
			local seg = anchored("FlashBolt", Vector3.new(w, w, len + w * 0.5), cf, color or WHITE, 0)
			local glow = anchored("FlashBoltGlow", Vector3.new(w * 3.6, w * 3.6, len + w), cf, glowC, 0.5)
			local t = life * (0.85 + math.random() * 0.3)
			TweenService:Create(seg, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
			TweenService:Create(glow, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
			Debris:AddItem(seg, t + 0.05) Debris:AddItem(glow, t + 0.05)
			-- a fork off this kink
			if branches and branches > 0 and i < n and math.random() < 0.55 then
				local dirB = (p - prev).Unit + Vector3.new(math.random() - 0.5, math.random() - 0.3, math.random() - 0.5) * 1.6
				bolt(p, p + dirB.Unit * (2.5 + math.random() * 4), color, w * 0.55, life * 0.7, glowC, branches - 1)
			end
		end
		prev = p
	end
end
Flash.bolt = bolt
-- a solid white-blue streak along the path he just covered (reads as one bright line across the gap)
local function streak(a, b)
	local len = (b - a).Magnitude
	if len < 0.1 then return end
	local cf = CFrame.lookAt(a, b) * CFrame.new(0, 0, -len / 2)
	local core = anchored("FlashStreak", Vector3.new(0.8, 0.8, len + 0.6), cf, WHITE, 0)
	local glow = anchored("FlashStreakGlow", Vector3.new(3.2, 3.2, len + 1.2), cf, CYAN, 0.55)
	TweenService:Create(core, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1, Size = Vector3.new(0.1, 0.1, len + 0.6) }):Play()
	TweenService:Create(glow, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1, Size = Vector3.new(0.6, 0.6, len + 1.2) }):Play()
	Debris:AddItem(core, 0.65) Debris:AddItem(glow, 0.65)
end
local function afterimage(char)
	-- (VFX pass, task 1bcaddee: the owner 1:36 PM "Improve visuals for Flash") every body part, R6 or R15 (the old list only knew the
	-- R6 names, so a normal R15 avatar left no afterimage at all): a bright electric silhouette that fades yellow -> cyan
	for _, p in ipairs(char:GetChildren()) do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Transparency < 0.9 then
			local g = anchored("FlashGhost", p.Size * 1.08, p.CFrame, VOLT, 0.12)
			TweenService:Create(g, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 1, Color = CYAN, Size = p.Size * 1.25 }):Play()
			Debris:AddItem(g, 0.6)
		end
	end
end
local function scorch(pos)
	local s = anchored("FlashScorch", Vector3.new(0.12, 11, 11), CFrame.new(pos + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(30, 30, 40), 0.25, Enum.PartType.Cylinder)
	s.Material = Enum.Material.SmoothPlastic
	TweenService:Create(s, TweenInfo.new(1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
	Debris:AddItem(s, 1.7)
end
local function glowFlash(pos)
	local a = anchored("FlashGlowBall", Vector3.new(5, 5, 5), CFrame.new(pos), WHITE, 0.45, Enum.PartType.Ball)
	local l = Instance.new("PointLight") l.Color = CYAN l.Range = 34 l.Brightness = 8 l.Parent = a
	TweenService:Create(a, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 1, Size = Vector3.new(11, 11, 11) }):Play()
	TweenService:Create(l, TweenInfo.new(0.3), { Brightness = 0 }):Play()
	Debris:AddItem(a, 0.35)
end

local function dome(pos, d1, color, t)
	local a = anchored("FlashDome", Vector3.new(3, 3, 3), CFrame.new(pos), color, 0.35, Enum.PartType.Ball)
	a.Material = Enum.Material.ForceField
	TweenService:Create(a, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(d1, d1, d1), Transparency = 1 }):Play()
	Debris:AddItem(a, t + 0.05)
end
-- scorched electric cracks running out along the ground from the landing spot
local function cracks(g, n, len)
	for k = 1, n do
		local a = (k / n) * math.pi * 2 + math.random() * 0.5
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		local prev = g + Vector3.new(0, 0.12, 0)
		local segs = 4
		for i = 1, segs do
			local p = g + Vector3.new(0, 0.12, 0) + d * (len * i / segs) + Vector3.new((math.random() - 0.5) * 1.6, 0, (math.random() - 0.5) * 1.6)
			local l = (p - prev).Magnitude
			local cf = CFrame.lookAt(prev, p) * CFrame.new(0, 0, -l / 2)
			local c = anchored("FlashCrack", Vector3.new(0.45 - i * 0.07, 0.1, l), cf, CYAN, 0.1)
			TweenService:Create(c, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1, Color = VOLT }):Play()
			Debris:AddItem(c, 1.15)
			prev = p
		end
	end
end
local function playAnim(hum, id, fade, speed)
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then return nil end
	local ok, t = pcall(function()
		local a = Instance.new("Animation") a.AnimationId = id
		local tr = animator:LoadAnimation(a) tr.Priority = Enum.AnimationPriority.Action tr.Looped = false tr:Play(fade or 0.05, 1, speed or 1)
		return tr
	end)
	return ok and t or nil
end
local function groundUnder(char, root)
	local ok, hit = pcall(function() return Workspace:Raycast(root.Position, Vector3.new(0, -12, 0), rayParams(char)) end)
	if ok and hit then return hit.Position, true end
	return root.Position - Vector3.new(0, 3, 0), false
end
-- v918 storm cloud: a dark thundercloud blooms where the bolt comes out of the sky, lit from inside by the flash, gone in ~0.55 s
-- (world-space parts, so nobody's screen is whited out)
local function skyFlash(pos)
	for k = 1, 6 do
		local a = (k / 6) * math.pi * 2 + math.random() * 0.6
		local off = Vector3.new(math.cos(a) * (6 + math.random() * 8), (math.random() - 0.5) * 5, math.sin(a) * (6 + math.random() * 8))
		local d0 = 16 + math.random() * 10
		local p = anchored("FlashCloud", Vector3.new(d0, d0, d0), CFrame.new(pos + off), Color3.fromRGB(72, 80, 104), 0.3, Enum.PartType.Ball)
		p.Material = Enum.Material.SmoothPlastic
		TweenService:Create(p, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1, Size = Vector3.new(d0, d0, d0) * 1.35 }):Play()
		Debris:AddItem(p, 0.6)
	end
	local core = anchored("FlashCloudFlash", Vector3.new(14, 14, 14), CFrame.new(pos + Vector3.new(0, -3, 0)), Color3.fromRGB(235, 240, 255), 0.25, Enum.PartType.Ball)
	local l = Instance.new("PointLight") l.Color = Color3.fromRGB(220, 230, 255) l.Range = 60 l.Brightness = 10 l.Parent = core
	TweenService:Create(core, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 1, Size = Vector3.new(26, 26, 26) }):Play()
	TweenService:Create(l, TweenInfo.new(0.35), { Brightness = 0 }):Play()
	Debris:AddItem(core, 0.4)
end
-- the strike: small = the spark where she lands; big = v918 THUNDERSTORM strike where she dashes from: a thick tall jagged bolt
-- from high in the sky (white-hot core, saturated yellow glow, forks), two flickers, a sky flash, ground flash, cracks, thunder.
-- All of it is gone in about 0.5 s (the scorch mark fades a bit after).
local function strike(char, root, small, at)
	local g = at or groundUnder(char, root)
	local top = g + Vector3.new((math.random() - 0.5) * 12, small and 26 or CFG.SKY, (math.random() - 0.5) * 12)
	bolt(top, g + Vector3.new(0, 0.3, 0), WHITE, small and 0.3 or 2.4, small and 0.18 or 0.5, VOLT, small and 1 or 4)
	if not small then
		task.delay(0.06, function() bolt(top + Vector3.new(3, 0, -3), g + Vector3.new(0, 0.3, 0), WHITE, 1.4, 0.32, ORANGE, 3) end)
		task.delay(0.14, function() bolt(top + Vector3.new(-3, 0, 2), g + Vector3.new(0, 0.3, 0), WHITE, 0.8, 0.3, VOLT, 2) end)
		skyFlash(top + Vector3.new(0, 6, 0))
		cracks(g, 8, 8)
		scorch(g)
		ring(g + Vector3.new(0, 0.15, 0), 2, 24, 0.45, VOLT)
		ring(g + Vector3.new(0, 0.25, 0), 1, 15, 0.35, WHITE)
		soundAt(root, SND.crack, 0.9, 1.05)
		soundAt(root, SND.thunder, 0.75, 1)
	else
		ring(g + Vector3.new(0, 0.15, 0), 1, 9, 0.3, VOLT)
	end
	glowFlash(g + Vector3.new(0, 2.5, 0))
	sparks(g + Vector3.new(0, 1, 0), small and 14 or 34, small and 14 or 24)
	soundAt(root, SND.zap, small and 0.5 or 0.8, small and 1.3 or 1)
	return g
end
Flash.strike = strike

local function stop(player, why)
	local r = active[player]
	if not r then return end
	active[player] = nil
	r.stopped = why
	if r.char and r.char.Parent then r.char:SetAttribute("FlashDashing", nil) end
	if why ~= "time" and why ~= "landed" and player.Parent then pcall(function() fEvent:FireClient(player, "dashstop", player) end) end
end
Flash.stop = stop

local function press(player)
	if not player:GetAttribute("InRound") or player:GetAttribute("RoundFrozen") then return end
	if KitManager:getKitName(player) ~= KIT then return end
	local char = player.Character
	local root, hum = alive(player, char)
	if not root or frozen(char) or root.Anchored then return end
	local left = (readyAt[player] or 0) - now()
	if left > 0.05 then sendCooldown(player, left) return end
	if active[player] then return end
	readyAt[player] = now() + CFG.COOLDOWN
	if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, CFG.COOLDOWN) end) end -- normal cast message: counts down from the press
	local r = { player = player, char = char, root = root, hum = hum, t0 = now(), from = root.Position }
	active[player] = r
	Flash.last = r
	char:SetAttribute("FlashDashing", true)
	-- the dash goes first (her client moves her at once), the storm lands on the spot she leaves
	pcall(function() fEvent:FireClient(player, "dashgo", player, CFG.DIST, CFG.SPEED, CFG.KEEP, CFG.HANG) end)
	pcall(function() fEvent:FireAllClients("dash", player, root.Position) end) -- (BlessingSignatureFX: lightning afterimages)
	do -- her own signature (the dash pose), played short
		local tr = playAnim(hum, ANIM.cast, 0.05, N11A and 1 or 1.8)
		if tr and not N11A then pcall(function() tr.TimePosition = 0.45 end) end
	end
	local g, onGround = groundUnder(char, root)
	-- v923 THUNDERSTRIKE: every client draws the strike itself (FlashClient "storm": thick flickering bolt + forks, flashes, rings,
	-- cracks, sparks, thunder) so it is smooth everywhere and nothing replicates; the old server-built thin bolt (strike()) is unused
	pcall(function() fEvent:FireAllClients("storm", player, onGround and g or (root.Position - Vector3.new(0, 3, 0))) end)
	pcall(afterimage, char)
	task.delay(CFG.DIST / CFG.SPEED + CFG.HANG + 0.6, function() if active[player] == r then stop(player, "time") end end)
end
Flash.press = press

if abilityRemote then
	abilityRemote.OnServerEvent:Connect(function(player)
		if KitManager:getKitName(player) ~= KIT then return end
		if not AntiCheat:isSane(player) then return end
		if not AntiCheat:rateLimit(player, "FlashDash", 8, 1) then return end
		task.spawn(function()
			local ok, err = pcall(press, player)
			if not ok then warn("[FlashServer] " .. tostring(err)) pcall(stop, player, "error") end
		end)
	end)
end
-- her client says where the dash ended: a bright streak along the path + a small spark strike where she lands (looks only)
fEvent.OnServerEvent:Connect(function(player, what, endPos)
	if what ~= "dashend" then return end
	local r = active[player]
	if not r or typeof(endPos) ~= "Vector3" or endPos.X ~= endPos.X or endPos.Y ~= endPos.Y or endPos.Z ~= endPos.Z then return end
	if (endPos - r.from).Magnitude > CFG.DIST + 30 then stop(player, "landed") return end
	stop(player, "landed")
	-- v923: the crackle along the path + the landing bolt / spark burst, drawn on every client (FlashClient "stormland")
	local landAt = nil
	if r.root and r.root.Parent then
		local ok, hit = pcall(function() return Workspace:Raycast(endPos, Vector3.new(0, -8, 0), rayParams(r.char)) end)
		if ok and hit then landAt = hit.Position end
	end
	pcall(function() fEvent:FireAllClients("stormland", player, r.from, endPos, landAt) end)
end)
local function hook(player)
	player:GetAttributeChangedSignal("InRound"):Connect(function() if player:GetAttribute("InRound") ~= true then stop(player, "round") readyAt[player] = nil end end)
	player:GetAttributeChangedSignal("RoundFrozen"):Connect(function() if player:GetAttribute("RoundFrozen") then stop(player, "frozen") end end)
	player:GetAttributeChangedSignal("CurrentKit"):Connect(function() stop(player, "morph") end)
	player.CharacterRemoving:Connect(function() stop(player, "respawn") end)
	player.CharacterAdded:Connect(function(c) local h = c:WaitForChild("Humanoid", 10) if h then h.Died:Connect(function() stop(player, "died") end) end end)
end
Players.PlayerAdded:Connect(hook)
for _, p in ipairs(Players:GetPlayers()) do hook(p) end
Players.PlayerRemoving:Connect(function(player) stop(player, "left") readyAt[player] = nil end)
print("[FlashServer] Ready (v923 Lightning Dash + thunderstrike)")
````

## s0164-part-1

Path: `ServerScriptService/GlobalLuck.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `5668f33fda5e65ae2d97872dd722d34d2704778c710fe64df8b6c61b7a901f54`.

````lua
-- GlobalLuck (Tab, Oct 2026; v13): starts ServerScriptService.GlobalLuckService, which owns the world-wide
-- Global 2x Luck timer (developer product, +1 hour per buy, shared by every server via MemoryStore + MessagingService)
-- and sets workspace.GlobalLuck2x / GlobalLuckEndsAt + ReplicatedStorage.GlobalLuckEndsAt. See that module.
local SSS = game:GetService("ServerScriptService")
require(SSS:WaitForChild("GlobalLuckService")).start()
````

