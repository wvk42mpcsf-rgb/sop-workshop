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
Lab.HANDLERS.cgull = gullcall -- Nov 10 (assistant): Gull Call was only in CI.HANDLERS below, which nothing dispatches from, so it did nothing. Dormant while shelved.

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
