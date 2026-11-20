-- LabItemsNov15Server (ServerScriptService Script, Nov 15 2026 overnight, content lane): server side of the 30 new
-- items from ReplicatedStorage.ItemSystem.ExtraDefs_OvernightNov15. Same framework contract as LabItemsR4Server /
-- PillarItemsNov12Server: this script ONLY adds mechanics to _G.SOPLabItems.HANDLERS, so ItemHandler.perform's gating
-- (in-round, GO!, frozen/silenced/sticky-hands, rate limit) runs first and every push goes through
-- _G.SOPItemsNov9.hit -> ItemHandler.pushItem (Shield barrier, protection, kill credit, Tank/Berserker scale intact).
-- Status effects compose through CombatUtil.setMod with n15_* ids and durations (auto-restore, no direct
-- WalkSpeed/Jump writes). No core/shared source edited. SWITCH: the Tools (ReplicatedStorage.NewItemsNov15).
local task = (function() local ok, Wc = pcall(function() return require(game:GetService("ServerScriptService"):WaitForChild("SOPWorldClock", 10)) end) return ok and type(Wc) == "table" and Wc.task or task end)()
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")

local Lab, N9
for _ = 1, 900 do
	Lab, N9 = _G.SOPLabItems, _G.SOPItemsNov9
	if Lab and Lab.HANDLERS and Lab.consume and Lab.setCd and Lab.onCd and N9 and N9.hit and N9.pillars then break end
	task.wait(0.1)
end
if not (Lab and Lab.HANDLERS and N9 and N9.hit) then warn("[N15] LabItemsServer / Nov9 items not running; Nov 15 items inert") return nil end
local CombatUtil = require(SSS:WaitForChild("CombatUtil"))
local IS = RS:WaitForChild("ItemSystem")
local Sh = require(IS:WaitForChild("N15Shared"))
local Phase1 = require(IS:WaitForChild("ItemPhase1"))
local WC = nil
pcall(function() WC = require(SSS:WaitForChild("SOPWorldClock", 5)) end)

local gen = 0 -- effect generation: clearRound bumps it; every delayed callback captures it and dies with it
local tetherSeq, projSeq = 0, 0
-- the live switch (ReplicatedStorage.NewItemsNov15, owned by NewItemsNov15ToolsBoot): off = every use refuses.
-- Truthful control: handlers gate on it live; parked Tools only matter for the NEXT startup's pool snapshot.
local function liveOn()
	local sw = RS:FindFirstChild("NewItemsNov15")
	return sw == nil or sw.Value ~= false
end
-- round state: the real broadcast (RoundSystem lines 19-23): ServerScriptService.RoundStateEvent fires
-- "Intermission" (resetToLobby) and "RoundStart" (GO!). Same listener pattern as PillarItemsNov9Server: clear on
-- EITHER value, generation bumped BEFORE cleanup so no delayed blast outlives its round.
-- direct (non-N9.hit) effects respect the same defenses the game's push does: the Shield's FRONT barrier and
-- PhantomPhase (isProtected with the attacker's position), and the Tank/Berserker knockback scale for raw velocity.
local function blocked(model, fromPos) return CombatUtil.isProtected(model, fromPos) end
local function kScale(model) return CombatUtil.knockbackScale and CombatUtil.knockbackScale(model) or 1 end
local N15 = { version = 1, stats = { uses = {}, hits = {}, saves = 0, refused = 0, grants = 0 } }
_G.SOPItemsNov15 = N15
local function now() return os.clock() end
local function fxAll(...) Lab.fx:FireAllClients("n15", ...) end
local function fxTo(p, ...) if p then Lab.fx:FireClient(p, "n15", ...) end end
local flat, unitFlat, finite = Sh.flat, Sh.unitFlat, Sh.finite
local function isUse(a) return a.phase == "use" or a.phase == "release" or a.phase == "swing" end
local function stopped() return WC ~= nil and WC.stopped and WC.stopped() end
local function refuse(player, text)
	N15.stats.refused += 1
	fxTo(player, "refuse", text)
	return false
end
local function spend(char, def, player, tool, delay)
	Lab.setCd(char, def.id, def.lab.cooldown or def.cooldown or 0.8, player)
	Lab.consume(tool, def, delay or 0.4)
	N15.stats.uses[def.id] = (N15.stats.uses[def.id] or 0) + 1
end
local function hit(e, dir, power, lift, knocker, ownerId, id, kind)
	local ok = N9.hit(e, dir, power, lift, knocker, ownerId, id, kind)
	if ok then N15.stats.hits[id] = (N15.stats.hits[id] or 0) + 1 end
	return ok
end
local function aimOf(char, root, a)
	local head = char:FindFirstChild("Head")
	local hp = head and head.Position or (root.Position + Vector3.new(0, 1.5, 0))
	local dir = (finite(a.dir) and a.dir.Magnitude > 0.3) and a.dir.Unit or root.CFrame.LookVector
	-- the origin is ALWAYS the character's head: a forged a.origin never spawns a shot past a wall or a victim
	return hp, dir, hp
end
local function alive(m)
	local hum = m and m.Parent and m:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0 and m:FindFirstChild("HumanoidRootPart") ~= nil
end
local function humOf(m) return m and m.Parent and m:FindFirstChildOfClass("Humanoid") end
-- an effect's owner still counts: alive, parented, and (for players) actually in the round
local function charActive(char)
	if not alive(char) then return false end
	local pl = Players:GetPlayerFromCharacter(char)
	if pl then return pl:GetAttribute("InRound") == true end
	return char.Parent ~= nil -- bots: BotManager:clearBots() removes them at round end
end

local function waterY()
	local PX = _G.SOPPillarExtras
	if PX and PX.waterY then local ok, y = pcall(PX.waterY) if ok and type(y) == "number" then return y end end
	return 0
end
local n15Folder = nil
local function worldFolder()
	if not n15Folder or not n15Folder.Parent then
		n15Folder = Workspace:FindFirstChild("N15Items")
		if not n15Folder then n15Folder = Instance.new("Folder") n15Folder.Name = "N15Items" n15Folder.Parent = Workspace end
	end
	return n15Folder
end
-- rays see the arena and ice walls, never fighters or other items
local function rayExcl(ownerChar)
	local prm = RaycastParams.new()
	prm.FilterType = Enum.RaycastFilterType.Exclude
	local ex = {}
	for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(ex, pl.Character) end end
	for _, n in ipairs({ "Bots", "LabFX", "MovementItems", "Nov9Items", "B1Items", "R11CItems", "N12Items" }) do
		local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end
	end
	if ownerChar then table.insert(ex, ownerChar) end
	prm.FilterDescendantsInstances = ex
	return prm
end
local function groundAt(pos, depth, ownerChar)
	local r = Workspace:Raycast(pos + Vector3.new(0, 4, 0), Vector3.new(0, -(depth or 14), 0), rayExcl(ownerChar))
	return r and r.Position or nil, r
end
-- pillar model of a hit instance (Arena child), for anchor validation
local function pillarOfInst(inst)
	local arena = Workspace:FindFirstChild("Arena")
	local i = inst
	while i and arena and i.Parent ~= arena do i = i.Parent end
	return (i and arena and i.Parent == arena) and i or nil
end
local function pillarGone(m)
	return (not m) or (not m.Parent) or m:GetAttribute("SOPCollapsing") == true or m:GetAttribute("SOPCollapsed") == true
end

-- ===================== projectiles (server-simmed, client-drawn) =====================
local projs = {}
local projStep = nil
-- Spawns during stepProjs are queued (Firework Jar used to insert into `projs` mid-pairs).
local function queueProj(p)
	if projStep then Phase1.noteSpawn(projStep, p) else projs[p] = true end
end
-- cfg: speed, grav, radius, life, onFighter(p,e)->stop?, onLand(p,ray)->stop?, onStep(p,dt), onExpire(p), noFighters
local function spawnProj(char, root, def, a, cfg)
	local origin, dir = aimOf(char, root, a)
	local o, v0 = Sh.solveV0(origin, dir, cfg.speed)
	local p = { char = char, def = def, pos = o, vel = v0, grav = cfg.grav or 60, radius = cfg.radius or 0.7,
		til = now() + (cfg.life or 3), cfg = cfg, id = def.id, dist = 0 }
	projSeq += 1
	p.token = def.id .. "#" .. projSeq
	queueProj(p)
	fxAll("shot", def.id, o, v0, p.grav, cfg.life or 3, cfg.radius or 0.7, p.token)
	return p
end
local function killProj(p, why)
	if projs[p] == nil then return end
	projs[p] = nil
	fxAll("shotEnd", p.token, p.pos, why or "gone") -- the client's visual cancels HERE, never flies on
end
local function stepProjs(dt)
	local step = Phase1.beginStep(projs)
	projStep = step
	for _, p in ipairs(step.keys) do
		if projs[p] then
		if not p.char.Parent or stopped() then killProj(p, "gone")
		else
			local steps = 2
			local dt2 = dt / steps
			local dead = false
			for _ = 1, steps do
				if dead then break end
				p.vel = p.vel + Vector3.new(0, -p.grav * dt2, 0)
				local move = p.vel * dt2
				-- nearer contact wins: the world ray first, then only a fighter closer than the wall can be hit
				local r = Workspace:Raycast(p.pos, move, rayExcl(p.char))
				local travel = r and (r.Position - p.pos).Magnitude or move.Magnitude
				if not p.cfg.noFighters then
					local mid = p.pos + move * (math.min(travel, move.Magnitude) / math.max(move.Magnitude, 1e-4)) * 0.5
					-- barrier-aware: a shot coming FROM mid respects the Shield's front wall, not just PhantomPhase
					local e = CombatUtil.nearest(mid, p.char, math.min(p.radius + 2.0, travel + p.radius), function(en) return not CombatUtil.isProtected(en.model, mid) end)
					if e and alive(e.model) then
						-- LOS: the sweep sphere reaches around thin walls; a world ray from the shot to the target decides
						local losParams = RaycastParams.new()
						losParams.FilterType = Enum.RaycastFilterType.Exclude
						-- Same exclusion list as the movement ray (Bots, LabFX, item folders) plus the target.
						-- Ice walls live in N15Items, which is not excluded, so they still block the shot.
						losParams.FilterDescendantsInstances = Phase1.losExclude(rayExcl(p.char).FilterDescendantsInstances, e.model)
						local losHit = Workspace:Raycast(p.pos, e.root.Position - p.pos, losParams)
						if not losHit then
							if p.cfg.onFighter and p.cfg.onFighter(p, e) ~= false then dead = true killProj(p, "hit") end
							if dead then break end
						end
					end
				end
				p.dist += move.Magnitude
				if r then
					p.pos = r.Position
					if p.cfg.onLand and p.cfg.onLand(p, r) ~= false then dead = true killProj(p, "land") end
					if dead then break end
				else
					p.pos = p.pos + move
				end
				if p.cfg.onStep then p.cfg.onStep(p, dt2) end
				if p.cfg.track then fxAll("shotPos", p.token, p.pos, p.radius * 2.5) end -- steered/grounded: the SERVER owns the path
				if p.pos.Y < waterY() - 10 then
					fxAll("splash", p.id, p.pos)
					dead = true killProj(p, "water")
					break
				end
				if now() > p.til then
					if p.cfg.onExpire then p.cfg.onExpire(p) end
					dead = true killProj(p, "life")
					break
				end
			end
		end
		end
	end
	projStep = nil
	Phase1.endStep(projs, step)
end

-- ===================== zones / traps / tethers / anchors / marks =====================
local zones = {}   -- { pos, r, til, tick(z,dt), onEnd(z), id }
local traps = {}   -- { pos, r, armAt, til, owner, id, onTrip(z,e), part }
local tethers = {} -- { a, b, til, max, pull, id, lastA, lastB }
local anchors = {} -- [char] = { pos, pillar, til, id, player }
local marks = {}   -- [char] = { pos, t }
local springWatch = {} -- [char] = { jumpsLeft, conn, hum }
local charConns = setmetatable({}, { __mode = "k" }) -- per-char connections (balloon bot rides etc); declared BEFORE clearRound
local switchLive = true -- switch edge detector: OFF clears pending state exactly once
local cancelsByChar = {} -- [char] = { fn, ... } immediate FX cleanup when the owner dies or the round ends

local function ownCancel(char, fn)
	if not char or not fn then return end
	local l = cancelsByChar[char]
	if not l then l = {} cancelsByChar[char] = l end
	table.insert(l, fn)
end
local function releaseCancel(char, fn)
	local l = char and cancelsByChar[char]
	if not l then return end
	for i, f in ipairs(l) do
		if f == fn then table.remove(l, i) return end
	end
end
local function runCharCancels(char)
	local l = cancelsByChar[char]
	cancelsByChar[char] = nil
	if l then for _, f in ipairs(l) do pcall(f) end end
end
local function runAllCancels()
	local copy = cancelsByChar
	cancelsByChar = {}
	for _, l in pairs(copy) do
		for _, f in ipairs(l) do pcall(f) end
	end
end

local function clearRound()
	runAllCancels() -- telegraphs and the boombox box go away with the round, not after the delay
	for p in pairs(projs) do killProj(p, "round") end
	for z in pairs(zones) do if z.onEnd then pcall(z.onEnd, z, true) end zones[z] = nil end -- fromCleanup: no damage
	for t in pairs(traps) do if t.part and t.part.Parent then t.part:Destroy() end traps[t] = nil end
	for t in pairs(tethers) do tethers[t] = nil if t.token then fxAll("tetherEnd", t.id, t.token) end end
	for c in pairs(anchors) do anchors[c] = nil end
	for c, m in pairs(marks) do marks[c] = nil if m.pad and m.pad.Parent then m.pad:Destroy() end end
	for c, s in pairs(springWatch) do
		springWatch[c] = nil
		if s.conn then s.conn:Disconnect() end
		CombatUtil.clearMod(s.hum, "n15_spring") -- the double jump does NOT survive the round
	end
	for c, l in pairs(charConns) do -- effect-scoped conns only (balloon bot rides); permanent listeners survive
		for _, cn in ipairs(l) do if cn then cn:Disconnect() end end
		charConns[c] = nil
	end
	local f = Workspace:FindFirstChild("N15Items") if f then f:ClearAllChildren() end
end

local function stepZonesTraps(dt)
	for z in pairs(zones) do
		if now() > z.til or stopped() then
			if z.onEnd then pcall(z.onEnd, z, false) end
			zones[z] = nil
		elseif z.tick then
			pcall(z.tick, z, dt)
		end
	end
	for t in pairs(traps) do
		if now() > t.til or stopped() or (t.owner and not t.owner.Parent) then
			if t.part and t.part.Parent then t.part:Destroy() end
			traps[t] = nil
		elseif now() >= t.armAt then
			local e = CombatUtil.nearest(t.pos, t.owner, t.r, CombatUtil.notProtected)
			if e and alive(e.model) and math.abs(e.root.Position.Y - t.pos.Y) < 4 then
				-- Trip first. A Shield block returns false and the trap stays armed (it used to be destroyed first).
				local okTrip, tripRet = pcall(t.onTrip, t, e)
				local rejected = okTrip and tripRet == false
				if Phase1.trapShouldConsume(rejected) then
					if t.part and t.part.Parent then t.part:Destroy() end
					traps[t] = nil
				end
			end
		end
	end
	for t in pairs(tethers) do
		local aR = t.a and t.a:FindFirstChild("HumanoidRootPart")
		local bR = t.b and t.b:FindFirstChild("HumanoidRootPart")
		local bad = now() > t.til or stopped() or not alive(t.a) or not alive(t.b)
		if not bad and t.lastA and t.lastB then
			-- teleport break: either fighter moved > 40 studs in one step
			if (aR.Position - t.lastA).Magnitude > 40 or (bR.Position - t.lastB).Magnitude > 40 then bad = true end
		end
		if bad then
			tethers[t] = nil
			fxAll("tetherEnd", t.id, t.token)
		else
			local va, vb = Sh.tetherPull(aR.Position, bR.Position, t.max, t.pull)
			-- dt-bounded: at most t.pull studs/s of added velocity, whatever the step rate; barrier + Tank/Berserker scale
			local function applyPull(root, v, model, fromPos)
				local m = v.Magnitude
				-- fromPos = the OTHER endpoint (the pull's source): the front-barrier check needs the attack direction
				if m < 1e-4 or blocked(model, fromPos) then return end
				root.AssemblyLinearVelocity = root.AssemblyLinearVelocity + v.Unit * math.min(m, t.pull * dt) * kScale(model)
			end
			applyPull(aR, va, t.a, bR.Position)
			applyPull(bR, vb, t.b, aR.Position)
			t.lastA, t.lastB = aR.Position, bR.Position
		end
	end
	for char, an in pairs(anchors) do
		if now() > an.til or stopped() or not alive(char) or pillarGone(an.pillar) then
			if alive(char) and (pillarGone(an.pillar)) then fxAll("anchorGone", char) end
			anchors[char] = nil
		else
			local root = char:FindFirstChild("HumanoidRootPart")
			if root and root.Position.Y < an.pos.Y - 8 then
				local f = flat(root.Position - an.pos)
				if f.Magnitude < 60 then
					-- the save: the line back must be clear
					local from = root.Position
					local to = an.pos + Vector3.new(0, 2.5, 0)
					local r = Workspace:Raycast(from, to - from, rayExcl(char))
					if r then
						fxAll("anchorFizzle", char, from) -- a wall ate the line
					else
						root.CFrame = CFrame.new(to)
						root.AssemblyLinearVelocity = Vector3.new()
						root.AssemblyAngularVelocity = Vector3.new()
						N15.stats.saves += 1
						fxAll("anchorSave", char, to)
					end
					anchors[char] = nil
				end
			end
		end
	end
end

-- delayed strike scheduler (respects the world clock's task wrapper)
-- onCancel runs immediately if the owner dies or the round ends, and again only once.
local function after(sec, fn, char, onCancel)
	local g = gen
	local strike = Phase1.newStrike()
	local function cleanup()
		Phase1.cancelStrike(strike, onCancel)
	end
	ownCancel(char, cleanup)
	task.delay(sec, function()
		local decision = Phase1.releaseStrike(strike, {
			stopped = stopped(),
			genMatch = g == gen,
			liveOn = liveOn(),
			hasOwner = char ~= nil,
			ownerActive = char ~= nil and charActive(char) or false,
			onCancel = onCancel,
		})
		releaseCancel(char, cleanup)
		if decision == "fire" then pcall(fn) end
	end)
end

-- ===================== handlers =====================
local permConns = {} -- permanent listeners (heartbeat, round event, Died hooks): NEVER swept by clearRound
local function addConn(conn) table.insert(permConns, conn) end
local function addCharConn(char, conn) -- effect-scoped: swept on death/round
	local l = charConns[char]
	if not l then l = {} charConns[char] = l end
	table.insert(l, conn)
end
local function targetsAhead(char, pos, look, range, dot, dy)
	local out = Lab.inFront(char, pos, look, range, dot, dy)
	return out
end
local function throwCfg(def, extra)
	local T = def.lab
	local cfg = { speed = T.speed, grav = T.grav, radius = T.radius, life = T.life }
	if extra then for k, v in pairs(extra) do cfg[k] = v end end
	return cfg
end

-- 1. FOAM BAT: bop straight up
local function hFoamBat(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir)
	local e = targetsAhead(char, root.Position, look, T.range, T.dot, 7)[1]
	spend(char, def, player, tool)
	if not e then fxAll("whiff", def.id, char) return true end
	local to = flat(e.root.Position - root.Position)
	local d = (to.Magnitude > 0.5 and to.Unit or look) * 0.35 + Vector3.new(0, 1, 0)
	hit(e, d.Unit, T.power, T.lift, knocker, ownerId, def.id, "bop")
	fxAll("melee", def.id, char, e.model)
	return true
end

-- 2. METEOR MITT: lunge + crater punch
local function hMeteorMitt(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local isBot = player == nil
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir)
	local e = targetsAhead(char, root.Position, look, T.dash + T.reach, 0.5, 7)[1]
	local dashLen = T.dash
	if e then dashLen = math.clamp(flat(e.root.Position - root.Position).Magnitude - 2.2, 2, T.dash) end
	spend(char, def, player, tool)
	local startPos = root.Position -- capture BEFORE bot movement, matching the player lane
	fxAll("dash", char, look, dashLen, def.id)
	if isBot then
		local to = root.Position + look * dashLen
		local g = groundAt(to, 8, char)
		if g then root.CFrame = CFrame.new(g + Vector3.new(0, 3, 0)) end
	else
		fxTo(player, "dashMove", look, dashLen) -- the owning client flies its own body (network ownership)
	end
	after(0.12, function()
		if not alive(char) or not root.Parent then return end
		local list = Lab.inFront(char, startPos + look * (dashLen * 0.5), look, T.reach + dashLen * 0.5, 0.4, 7)
		local t = list[1]
		if t then
			local dd = flat(t.root.Position - root.Position)
			local d = dd.Magnitude > 0.5 and dd.Unit or look
			hit(t, d, T.power, T.lift, knocker, ownerId, def.id, "meteor")
		end
		fxAll("crater", def.id, startPos + look * dashLen, T.reach)
	end, char)
	return true
end

-- 3. TIDE TRIDENT: long narrow shove
local function hTideTrident(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir)
	local e = targetsAhead(char, root.Position, look, T.range, T.dot, 5)[1]
	spend(char, def, player, tool)
	fxAll("thrust", def.id, char, look, T.range)
	if not e then return true end
	hit(e, look, T.power, T.lift, knocker, ownerId, def.id, "trident")
	return true
end

-- 4. STORM ROD: zap + chain
local function hStormRod(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	local _, dir = aimOf(char, root, a)
	local e = targetsAhead(char, root.Position, unitFlat(dir), T.range, T.dot, 8)[1]
	if not e then return refuse(player, "no one in range") end
	spend(char, def, player, tool)
	local d1 = flat(e.root.Position - root.Position)
	hit(e, (d1.Magnitude > 0.5 and d1.Unit or unitFlat(dir)) + Vector3.new(0, 0.15, 0), T.power, T.lift, knocker, ownerId, def.id, "zap")
	fxAll("zap", def.id, root.Position + Vector3.new(0, 2, 0), e.root.Position, e.model)
	local best, bd = nil, nil
	for _, o in ipairs(CombatUtil.inRadius(e.root.Position, char, T.chain, CombatUtil.notProtected)) do
		if o.model ~= e.model and alive(o.model) then
			local d = (o.root.Position - e.root.Position).Magnitude
			if not bd or d < bd then best, bd = o, d end
		end
	end
	if best then
		local d2 = flat(best.root.Position - e.root.Position)
		hit(best, (d2.Magnitude > 0.5 and d2.Unit or Vector3.new(0, 0, -1)) + Vector3.new(0, 0.15, 0), T.chainPower, T.lift, knocker, ownerId, def.id, "chain")
		fxAll("zap", def.id, e.root.Position, best.root.Position, best.model)
	end
	return true
end

-- 5. COCO CANNON: flat fast shot
local function hCocoCannon(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	spend(char, def, player, tool)
	spawnProj(char, root, def, a, throwCfg(def, {
		onFighter = function(p, e)
			local d = unitFlat(p.vel)
			hit(e, d, T.power, T.lift, knocker, ownerId, def.id, "coco")
			fxAll("blast", def.id, e.root.Position, T.splashR, def.color)
			return true
		end,
		onLand = function(p, r)
			for _, e in ipairs(CombatUtil.inRadius(p.pos, char, T.splashR, CombatUtil.notProtected)) do
				if alive(e.model) then hit(e, Sh.blastDir(p.pos, e.root.Position), T.splashPower, T.lift, knocker, ownerId, def.id, "cocoSplash") end
			end
			fxAll("blast", def.id, p.pos, T.splashR, def.color)
			return true
		end,
	}))
	return true
end

-- 6. CHERRY BOMB: arc throw, burst on landing
local function blastAt(char, pos, def, radius, power, lift, knocker, ownerId, tag)
	for _, e in ipairs(CombatUtil.inRadius(pos, char, radius, CombatUtil.notProtected)) do
		if alive(e.model) then hit(e, Sh.blastDir(pos, e.root.Position), power, lift, knocker, ownerId, def.id, tag) end
	end
	fxAll("blast", def.id, pos, radius, def.color)
end
local function hCherryBomb(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	spend(char, def, player, tool)
	spawnProj(char, root, def, a, throwCfg(def, {
		onFighter = function(p, e) blastAt(char, e.root.Position, def, T.blastR, T.power, T.lift, knocker, ownerId, "cherry") return true end,
		onLand = function(p) blastAt(char, p.pos, def, T.blastR, T.power, T.lift, knocker, ownerId, "cherry") return true end,
	}))
	return true
end

-- 7. ZIPPY BEE: homing sting
local function hZippyBee(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	local target = CombatUtil.nearest(root.Position, char, T.seek, CombatUtil.notProtected)
	if not target then return refuse(player, "no one to chase") end
	spend(char, def, player, tool)
	spawnProj(char, root, def, a, {
		speed = T.speed, grav = 0, radius = T.stingR - 2.0, life = T.life, track = true,
		onStep = function(p, dt)
			if not (target.root and target.root.Parent and alive(target.model)) then
				target = CombatUtil.nearest(p.pos, char, T.seek, CombatUtil.notProtected) or target
				if not (target and target.root and target.root.Parent) then return end
			end
			p.vel = Sh.beeSteer(p.pos, p.vel, target.root.Position + Vector3.new(0, 1, 0), T.speed, T.turn, dt)
		end,
		onFighter = function(p, e)
			hit(e, Vector3.new(0, 1, 0), T.power, T.lift, knocker, ownerId, def.id, "sting")
			fxAll("sting", def.id, e.model, e.root.Position)
			return true
		end,
		onLand = function(p) fxAll("fizzle", def.id, p.pos) return true end,
	})
	return true
end

-- 8./10. traps (Jack Box launcher, Snap Trap rooter)
local function placeTrap(char, root, def, a, player, tool, trig, life, arm, onTrip)
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir)
	local spot = groundAt(root.Position + look * 2.5 + Vector3.new(0, 3, 0), 10, char)
	if not spot then return refuse(player, "no ground there") end
	spend(char, def, player, tool)
	local marker = Instance.new("Part")
	marker.Name = def.id .. "Trap"
	marker.Shape = Enum.PartType.Cylinder
	marker.Size = Vector3.new(0.25, trig * 2, trig * 2)
	marker.CFrame = CFrame.new(spot + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90))
	marker.Color = def.color
	marker.Transparency = 0.35
	marker.Material = Enum.Material.SmoothPlastic
	marker.Anchored = true marker.CanCollide = false marker.CanQuery = false marker.CanTouch = false marker.CastShadow = false
	marker.Parent = worldFolder()
	traps[{ pos = spot, r = trig, armAt = now() + arm, til = now() + life, owner = char, id = def.id, part = marker, onTrip = onTrip }] = true
	fxAll("place", def.id, spot)
	return true
end
local function hJackBox(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	return placeTrap(char, root, def, a, player, tool, T.trig, T.life, T.arm, function(t, e)
		local ok = hit(e, Vector3.new(0, 1, 0), T.upPower, 1.0, knocker, ownerId, def.id, "spring")
		fxAll("spring", def.id, t.pos, e.model)
		return ok == true
	end)
end
local function hSnapTrap(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	return placeTrap(char, root, def, a, player, tool, T.trig, T.life, T.arm, function(t, e)
		if blocked(e.model, t.pos) then fxAll("whiff", def.id, e.model) return false end
		local h = humOf(e.model)
		if h then CombatUtil.freeze(h, e.root, T.root) end
		fxAll("snap", def.id, t.pos, e.model, T.root)
		return true
	end)
end

-- 9. SLIME PUDDLE: sticky zone
local function hSlimePuddle(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	spend(char, def, player, tool)
	spawnProj(char, root, def, a, throwCfg(def, {
		noFighters = true,
		onLand = function(p)
			local z
			z = { pos = p.pos, r = T.zoneR, til = now() + T.zoneLife, id = def.id, owner = char, tick = function(zz)
				for _, e in ipairs(CombatUtil.inRadius(zz.pos, char, zz.r)) do
					local h = humOf(e.model)
					if h and alive(e.model) and math.abs(e.root.Position.Y - zz.pos.Y) < 4 and not blocked(e.model, zz.pos) then
						CombatUtil.setMod(h, "n15_slime", { mult = T.mult, noJump = true }, 0.4)
					end
				end
			end }
			zones[z] = true
			fxAll("zone", "slime", def.id, z.pos, z.r, T.zoneLife)
			return true
		end,
	}))
	return true
end

-- 11. TORNADO TOTEM: pull vortex, pop at the end
local function hTornadoTotem(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir)
	local spot = groundAt(root.Position + look * 2.5 + Vector3.new(0, 3, 0), 10, char)
	if not spot then return refuse(player, "no ground there") end
	spend(char, def, player, tool)
	local marker = Instance.new("Part")
	marker.Name = "N15Totem"
	marker.Size = Vector3.new(1.2, 4, 1.2)
	marker.CFrame = CFrame.new(spot + Vector3.new(0, 2, 0))
	marker.Color = def.color marker.Material = Enum.Material.SmoothPlastic
	marker.Anchored = true marker.CanCollide = false marker.CanQuery = false marker.CanTouch = false marker.CastShadow = false
	marker.Parent = worldFolder()
	local z
	z = { pos = spot, r = T.zoneR, til = now() + T.life, id = def.id, owner = char, tick = function(zz, dt)
		for _, e in ipairs(CombatUtil.inRadius(zz.pos, char, zz.r, CombatUtil.notProtected)) do
			-- direct pull (not a push): respects the barrier and the Tank/Berserker knockback scale
			if alive(e.model) and not blocked(e.model, zz.pos) then
				local to = flat(zz.pos - e.root.Position)
				local v = e.root.AssemblyLinearVelocity
				if to.Magnitude > 1.5 and flat(v).Magnitude < 30 then
					e.root.AssemblyLinearVelocity = v + to.Unit * math.min(T.pull * dt * 4, 20) * kScale(e.model)
				end
			end
		end
	end, onEnd = function(zz, fromCleanup)
		if marker.Parent then marker:Destroy() end
		if stopped() or fromCleanup then return end -- round cleanup never deals damage
		for _, e in ipairs(CombatUtil.inRadius(zz.pos, char, zz.r, CombatUtil.notProtected)) do
			if alive(e.model) then hit(e, Sh.blastDir(zz.pos, e.root.Position), T.popPower, T.popLift, knocker, ownerId, def.id, "totemPop") end
		end
		fxAll("totemPop", def.id, zz.pos, zz.r)
	end }
	zones[z] = true
	fxAll("zone", "totem", def.id, z.pos, z.r, T.life)
	return true
end

-- 12. SMOKE PUFF: cloud that blinds (bots read InSmokeUntil: BotAI refuses ranged aim)
local function hSmokePuff(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	spend(char, def, player, tool)
	spawnProj(char, root, def, a, throwCfg(def, {
		noFighters = true,
		onLand = function(p)
			local z
			z = { pos = p.pos, r = T.zoneR, til = now() + T.zoneLife, id = def.id, owner = char, tick = function(zz)
				for _, e in ipairs(CombatUtil.inRadius(zz.pos, nil, zz.r)) do
					if alive(e.model) then e.model:SetAttribute("InSmokeUntil", now() + 0.5) end
				end
			end }
			zones[z] = true
			fxAll("zone", "smoke", def.id, z.pos, z.r, T.zoneLife)
			return true
		end,
	}))
	return true
end

-- 13. SPRING BOOTS: 3 double jumps (CombatUtil.setMod jumpMult; restored by recompute, never overwrites kit jumps)
local function hSpringBoots(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	local hum = humOf(char)
	if not hum then return false end
	if springWatch[char] then CombatUtil.clearMod(hum, "n15_spring") springWatch[char].conn:Disconnect() springWatch[char] = nil end
	spend(char, def, player, tool)
	CombatUtil.setMod(hum, "n15_spring", { jumpMult = T.jumpMult }, T.time)
	local s = { jumpsLeft = T.jumps, hum = hum }
	s.conn = hum.StateChanged:Connect(function(_, new)
		if new ~= Enum.HumanoidStateType.Jumping then return end
		local cur = springWatch[char]
		if not cur or cur ~= s then return end
		s.jumpsLeft -= 1
		if s.jumpsLeft <= 0 then
			springWatch[char] = nil
			s.conn:Disconnect()
			CombatUtil.clearMod(hum, "n15_spring")
		end
	end)
	springWatch[char] = s
	after(T.time, function()
		if springWatch[char] == s then springWatch[char] = nil s.conn:Disconnect() CombatUtil.clearMod(hum, "n15_spring") end
	end, char)
	fxAll("buff", def.id, char, T.time)
	return true
end

-- 14. ANCHOR LINE: sticks to a pillar, one fall save
local function hAnchorLine(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	spend(char, def, player, tool)
	spawnProj(char, root, def, a, throwCfg(def, {
		noFighters = true,
		onLand = function(p, r)
			local pm = pillarOfInst(r.Instance)
			if not pm or pillarGone(pm) then
				fxAll("anchorFizzle", char, p.pos)
				return true
			end
			anchors[char] = { pos = p.pos + Vector3.new(0, 1.5, 0), pillar = pm, til = now() + T.tether, id = def.id }
			fxAll("anchorSet", char, p.pos, T.tether)
			return true
		end,
	}))
	return true
end

-- 15. BALLOON BUDDY: gentle rise (the owner's client flies its own body; the server flies bots)
local function hBalloonBuddy(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local isBot = player == nil
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	spend(char, def, player, tool)
	if isBot then
		local t0 = now()
		local conn
		conn = RunService.Heartbeat:Connect(function()
			if now() - t0 > T.time or not alive(char) or stopped() then conn:Disconnect() return end
			if root.Parent then
				local v = root.AssemblyLinearVelocity
				root.AssemblyLinearVelocity = Vector3.new(v.X * 0.7, T.rise * kScale(char), v.Z * 0.7)
			end
		end)
		addCharConn(char, conn)
	else
		fxTo(player, "balloon", T.rise, T.time)
	end
	fxAll("balloonUp", char, T.time)
	return true
end

-- 16. ECHO BELL: ring to mark, ring again to snap back
local function hEchoBell(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	local m = marks[char]
	if m and now() - m.t <= T.window then
		marks[char] = nil
		if not Sh.echoOk(m.pos, root.Position, T.maxDist) then return refuse(player, "the mark is gone") end
		local g = groundAt(m.pos + Vector3.new(0, 3, 0), 30, char)
		if not g then fxAll("echoFizzle", char) return true end
		spend(char, def, player, tool)
		root.CFrame = CFrame.new(g + Vector3.new(0, 2, 0))
		root.AssemblyLinearVelocity = Vector3.new()
		root.AssemblyAngularVelocity = Vector3.new()
		fxAll("echoBack", char, g)
		return true
	end
	marks[char] = { pos = root.Position, t = now() }
	Lab.setCd(char, def.id, 0.3, player) -- a quick second ring; the mark itself costs nothing yet
	fxAll("echoMark", char, root.Position, T.window)
	return true
end

-- 17. DASH SNEAKERS: dash through, bumping everyone in the lane
local function hDashSneakers(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local isBot = player == nil
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir)
	spend(char, def, player, tool)
	local startPos = root.Position -- every target is tested against the lane actually traveled
	fxAll("dash", char, look, T.dist, def.id)
	if isBot then
		local g = groundAt(root.Position + look * T.dist, 8, char)
		if g then root.CFrame = CFrame.new(g + Vector3.new(0, 3, 0)) end
	else
		fxTo(player, "dashMove", look, T.dist)
	end
	for _, e in ipairs(CombatUtil.inRadius(startPos + look * (T.dist / 2), char, T.dist / 2 + 4, CombatUtil.notProtected)) do
		if alive(e.model) and Sh.inLane(startPos, look, T.dist, e.root.Position, T.width) then
			hit(e, look + Vector3.new(0, 0.15, 0), T.power, T.lift, knocker, ownerId, def.id, "dash")
		end
	end
	return true
end

-- 18. POGO STICK: boing up + shove the crowd
local function hPogoStick(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local isBot = player == nil
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	spend(char, def, player, tool)
	if isBot then
		root.AssemblyLinearVelocity = Vector3.new(0, T.up, 0)
	else
		fxTo(player, "hop", T.up)
	end
	for _, e in ipairs(CombatUtil.inRadius(root.Position, char, T.shockR, CombatUtil.notProtected)) do
		if alive(e.model) then hit(e, Sh.blastDir(root.Position, e.root.Position), T.shockPower, T.shockLift, knocker, ownerId, def.id, "pogo") end
	end
	fxAll("pogo", char, T.up)
	return true
end

-- 19./20. aimed delayed strikes (Comet Caller blast, Geyser Whistle launch)
local function pickSpot(char, root, a, range)
	local origin, dir = aimOf(char, root, a)
	local r = Workspace:Raycast(origin, dir * range, rayExcl(char))
	if r and r.Normal.Y > 0.6 then return r.Position end
	local look = unitFlat(dir)
	for d = range, 10, -4 do
		local g = groundAt(root.Position + look * d, 30, char)
		if g then return g end
	end
	return nil
end
local function hCometCaller(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	local spot = pickSpot(char, root, a, T.range)
	if not spot then return refuse(player, "no ground to mark") end
	spend(char, def, player, tool)
	projSeq += 1
	local token = def.id .. "#mark" .. projSeq
	fxAll("cometMark", def.id, spot, T.blastR, T.delay, token)
	after(T.delay, function()
		for _, e in ipairs(CombatUtil.inRadius(spot, char, T.blastR, CombatUtil.notProtected)) do
			if alive(e.model) then hit(e, Sh.blastDir(spot, e.root.Position), T.power, T.lift, knocker, ownerId, def.id, "comet") end
		end
		fxAll("cometHit", def.id, spot, T.blastR)
	end, char, function()
		fxAll("strikeCancel", token)
	end)
	return true
end
local function hGeyserWhistle(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	local spot = pickSpot(char, root, a, T.range)
	if not spot then return refuse(player, "no ground to mark") end
	spend(char, def, player, tool)
	projSeq += 1
	local token = def.id .. "#mark" .. projSeq
	fxAll("geyserMark", def.id, spot, T.r, T.delay, token)
	after(T.delay, function()
		for _, e in ipairs(CombatUtil.inRadius(spot, char, T.r, CombatUtil.notProtected)) do
			if alive(e.model) then hit(e, Vector3.new(0, 1, 0), T.power, T.lift, knocker, ownerId, def.id, "geyser") end
		end
		fxAll("geyser", def.id, spot, T.r)
	end, char, function()
		fxAll("strikeCancel", token)
	end)
	return true
end

-- 21. SNOWBALL ROLL: ground-hugging roller that grows
local function hSnowballRoll(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	spend(char, def, player, tool)
	spawnProj(char, root, def, a, {
		speed = T.speed, grav = 0, radius = T.r0 * 0.4, life = T.life, track = true,
		onStep = function(p)
			local size = Sh.snowballSize(p.dist, T.r0, T.r1, T.growDist)
			p.radius = size * 0.4
			local g = groundAt(p.pos + Vector3.new(0, 2, 0), 9, p.char)
			if g then p.pos = g + Vector3.new(0, size * 0.5, 0)
			else p.cfg.onLand(p, nil) killProj(p, "ground") end
		end,
		onFighter = function(p, e)
			local size = Sh.snowballSize(p.dist, T.r0, T.r1, T.growDist)
			local k = (size - T.r0) / math.max(T.r1 - T.r0, 0.01)
			hit(e, unitFlat(p.vel), T.powerMin + (T.powerMax - T.powerMin) * k, T.lift, knocker, ownerId, def.id, "snowball")
			fxAll("snowBreak", def.id, e.root.Position, size)
			return true
		end,
		onLand = function(p) fxAll("snowBreak", def.id, p.pos, Sh.snowballSize(p.dist, T.r0, T.r1, T.growDist)) return true end,
	})
	return true
end

-- 22. BOOMBOX: the bass drops on everyone nearby
local function hBoombox(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	local spot = groundAt(root.Position + Vector3.new(0, 3, 0), 10, char)
	if not spot then return refuse(player, "no ground here") end
	spend(char, def, player, tool)
	local box = Instance.new("Part")
	box.Name = "N15Boombox" box.Size = Vector3.new(2.4, 1.5, 1)
	box.CFrame = CFrame.new(spot + Vector3.new(0, 0.75, 0))
	box.Color = def.color box.Material = Enum.Material.SmoothPlastic
	box.Anchored = true box.CanCollide = false box.CanQuery = false box.CanTouch = false
	box.Parent = worldFolder()
	fxAll("boomboxSet", def.id, spot, T.delay)
	after(T.delay, function()
		if box.Parent then box:Destroy() end
		if stopped() then return end
		for _, e in ipairs(CombatUtil.inRadius(spot, char, T.blastR, CombatUtil.notProtected)) do
			if alive(e.model) then hit(e, Sh.blastDir(spot, e.root.Position), T.power, T.lift, knocker, ownerId, def.id, "bass") end
		end
		-- "you too if close": the owner's own shove, no credit, through the same push
		if alive(char) then
			local ih = _G.SOPItemHandler
			local d = flat(root.Position - spot)
			if ih and ih.pushItem and root.Parent and d.Magnitude < T.blastR then
				pcall(ih.pushItem, root, d.Magnitude > 0.5 and d.Unit or Vector3.new(0, 0.3, -1), T.selfPower, 0.5, nil)
			end
		end
		fxAll("bassDrop", def.id, spot, T.blastR)
	end, char, function()
		if box.Parent then box:Destroy() end
	end)
	return true
end

-- 23. FROST SHARD: freeze on contact
local function hFrostShard(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	spend(char, def, player, tool)
	spawnProj(char, root, def, a, throwCfg(def, {
		onFighter = function(p, e)
			if blocked(e.model, p.pos) then fxAll("fizzle", def.id, p.pos) return true end
			local h = humOf(e.model)
			if h then CombatUtil.freeze(h, e.root, T.freeze) end
			fxAll("freeze", def.id, e.model, T.freeze)
			return true
		end,
		onLand = function(p) fxAll("fizzle", def.id, p.pos) return true end,
	}))
	return true
end

-- 24. WEB SHOT: straight line slow + no-jump
local function hWebShot(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	local origin, dir = aimOf(char, root, a)
	local e = targetsAhead(char, origin, unitFlat(dir), T.range, T.dot, T.dy)[1]
	if not e then fxAll("whiff", def.id, char) Lab.setCd(char, def.id, 0.4, player) return true end
	if blocked(e.model, origin) then fxAll("whiff", def.id, char) Lab.setCd(char, def.id, 0.4, player) return true end -- Shield / front barrier eats the web
	local r = Workspace:Raycast(origin, e.root.Position - origin, rayExcl(char))
	if r then fxAll("whiff", def.id, char) Lab.setCd(char, def.id, 0.4, player) return true end -- a wall ate the web
	spend(char, def, player, tool)
	local h = humOf(e.model)
	if h then CombatUtil.setMod(h, "n15_web", { mult = T.mult, noJump = true }, T.time) end
	fxAll("web", def.id, origin, e.root.Position, e.model, T.time)
	return true
end

-- 25. GUM WAD: sticky jumps
local function hGumWad(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	spend(char, def, player, tool)
	spawnProj(char, root, def, a, throwCfg(def, {
		onFighter = function(p, e)
			if blocked(e.model, p.pos) then fxAll("fizzle", def.id, p.pos) return true end
			local h = humOf(e.model)
			if h then CombatUtil.setMod(h, "n15_gum", { jumpMult = T.jumpMult, mult = T.mult }, T.time) end
			fxAll("gum", def.id, e.model, T.time)
			return true
		end,
		onLand = function(p) fxAll("fizzle", def.id, p.pos) return true end,
	}))
	return true
end

-- 26. TETHER BALL: 4 s leash
local function hTetherBall(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	spend(char, def, player, tool)
	spawnProj(char, root, def, a, throwCfg(def, {
		onFighter = function(p, e)
			if blocked(e.model, p.pos) then fxAll("fizzle", def.id, p.pos) return true end
			for t in pairs(tethers) do if t.a == char then tethers[t] = nil fxAll("tetherEnd", t.id, t.token) end end
			tetherSeq += 1
			local t = { a = char, b = e.model, til = now() + T.time, max = T.max, pull = T.pull, id = def.id, token = def.id .. "#" .. tetherSeq }
			tethers[t] = true
			fxAll("tetherStart", def.id, char, e.model, T.time, t.token) -- per-cast token: two leashes never share a beam
			return true
		end,
		onLand = function(p) fxAll("fizzle", def.id, p.pos) return true end,
	}))
	return true
end

-- 27. MAGNET MITT: yank the nearest loose ground item into your hand (moves the instance; never clones)
local function hMagnetMitt(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	local best, bd = nil, nil
	for _, c in ipairs(Workspace:GetChildren()) do
		if c:IsA("Tool") then
			local hnd = c:FindFirstChild("Handle")
			if hnd then
				local d = (hnd.Position - root.Position).Magnitude
				if d <= T.range and (not bd or d < bd) then best, bd = c, d end
			end
		end
	end
	if not best then return refuse(player, "no loose items near") end
	spend(char, def, player, tool)
	local from = best.Handle.Position
	if player then
		best.Parent = player.Backpack -- ItemCap puts an overflow pick back on the ground by itself
	else
		best.Parent = char -- bots: parenting equips it (their heldTools scan the model); never cloned
	end
	N15.stats.grants += 1
	fxAll("magnet", def.id, char, from)
	return true
end

-- 28. ICE WALL: a real blocker where it lands
local function hIceWall(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	spend(char, def, player, tool)
	spawnProj(char, root, def, a, throwCfg(def, {
		noFighters = true,
		onLand = function(p)
			local dirF = unitFlat(p.vel)
			local base = Vector3.new(p.pos.X, p.pos.Y + T.wallH / 2 - 0.2, p.pos.Z)
			local wall = Instance.new("Part")
			wall.Name = "N15IceWall"
			wall.Size = Vector3.new(T.wallW, T.wallH, T.wallT)
			-- face the throw direction: thickness runs along it, wallW spans ACROSS the lane
			wall.CFrame = CFrame.new(base, base + dirF)
			wall.Color = Color3.fromRGB(190, 225, 245)
			wall.Material = Enum.Material.Glass
			wall.Transparency = 0.15
			wall.Anchored = true wall.CanCollide = true wall.CanQuery = true wall.CanTouch = false wall.CastShadow = true
			wall.Parent = worldFolder()
			fxAll("wallUp", def.id, base, dirF, T.wallLife)
			after(T.wallLife, function() if wall.Parent then wall:Destroy() end end, char, function()
				if wall.Parent then wall:Destroy() end
			end)
			return true
		end,
	}))
	return true
end

-- 29. PARTY POPPER: confetti + tiny shove
local function hPartyPopper(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	spend(char, def, player, tool)
	for _, e in ipairs(CombatUtil.inRadius(root.Position, char, T.blastR, CombatUtil.notProtected)) do
		if alive(e.model) then hit(e, Sh.blastDir(root.Position, e.root.Position), T.power, T.lift, knocker, ownerId, def.id, "party") end
	end
	fxAll("confetti", def.id, root.Position + Vector3.new(0, 2, 0), T.blastR)
	return true
end

-- 30. FIREWORK JAR: bursts into 5 mini-rockets
local function hFireworkJar(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	spend(char, def, player, tool)
	local function burst(p)
		fxAll("blast", def.id, p.pos, 3, def.color)
		for i = 1, T.minis do
			local ang = (i / T.minis) * math.pi * 2 + math.random() * 0.6
			local d = Vector3.new(math.cos(ang), 0.35, math.sin(ang)).Unit
			local sp = T.miniSpeedMin + math.random() * (T.miniSpeedMax - T.miniSpeedMin)
			projSeq += 1
			local mini = { char = char, def = def, pos = p.pos + d * 0.8 + Vector3.new(0, 0.5, 0), vel = d * sp,
				grav = T.miniGrav, radius = 0.4, til = now() + 1.6, id = def.id, dist = 0, token = def.id .. "#" .. projSeq, cfg = {
					onFighter = function(m, e)
						hit(e, unitFlat(m.vel), T.miniPower, T.miniLift, knocker, ownerId, def.id, "mini")
						fxAll("miniPop", def.id, e.root.Position)
						return true
					end,
					onLand = function(m) fxAll("miniPop", def.id, m.pos) return true end,
				} }
			queueProj(mini)
			fxAll("mini", def.id, mini.pos, mini.vel, T.miniGrav, 1.6, mini.token)
		end
	end
	spawnProj(char, root, def, a, throwCfg(def, {
		onFighter = function(p) burst(p) return true end,
		onLand = function(p) burst(p) return true end,
	}))
	return true
end

-- ---------------------------------------------------------------- registry
local Hn = {
	n15_foambat = hFoamBat, n15_meteormitt = hMeteorMitt, n15_tidetrident = hTideTrident,
	n15_stormrod = hStormRod, n15_cococannon = hCocoCannon, n15_cherrybomb = hCherryBomb,
	n15_zippybee = hZippyBee, n15_jackbox = hJackBox, n15_snaptrap = hSnapTrap,
	n15_slime = hSlimePuddle, n15_totem = hTornadoTotem, n15_smoke = hSmokePuff,
	n15_spring = hSpringBoots, n15_anchor = hAnchorLine, n15_balloon = hBalloonBuddy,
	n15_echo = hEchoBell, n15_dash = hDashSneakers, n15_pogo = hPogoStick,
	n15_comet = hCometCaller, n15_geyser = hGeyserWhistle, n15_snowball = hSnowballRoll,
	n15_boombox = hBoombox, n15_frost = hFrostShard, n15_web = hWebShot,
	n15_gum = hGumWad, n15_tether = hTetherBall, n15_magnet = hMagnetMitt,
	n15_icewall = hIceWall, n15_party = hPartyPopper, n15_firework = hFireworkJar,
}
for k, f in pairs(Hn) do Lab.HANDLERS[k] = f end
N15.HANDLERS = Hn -- exposed for offline fixture coverage checks (no runtime use)
N15._state = { tethers = tethers, projs = projs, zones = zones, springWatch = springWatch } -- offline fixture introspection only (no runtime use)

-- ------------------------------------------------------------ main loops
local hbAcc = 0
addConn(RunService.Heartbeat:Connect(function(dt)
	if not liveOn() then
		if switchLive then
			switchLive = false
			gen += 1 -- invalidate pending strikes
			clearRound() -- honest disable: nothing lingers frozen to fire later
		end
		return
	end
	switchLive = true
	dt = math.min(dt or 0.016, 0.05)
	hbAcc += dt
	if hbAcc < 1 / 20 then return end
	local step = hbAcc hbAcc = 0

	if stopped() then return end
	stepProjs(step)
	stepZonesTraps(step) -- zones, traps, tethers, anchors all step here
end))

-- leaving players take their stuff with them
local function clearChar(char)
	local m = marks[char]
	if m and m.pad and m.pad.Parent then m.pad:Destroy() end
	marks[char] = nil
	anchors[char] = nil
	local sw = springWatch[char]
	if sw then sw.conn:Disconnect() CombatUtil.clearMod(sw.hum, "n15_spring") springWatch[char] = nil end
	for pr in pairs(projs) do if pr.char == char then killProj(pr, "death") end end -- central cancel: clients get shotEnd
	for t in pairs(traps) do
		if t.owner == char then
			if t.part and t.part.Parent then t.part:Destroy() end
			traps[t] = nil
		end
	end
	for t in pairs(tethers) do
		if t.a == char or t.b == char then tethers[t] = nil fxAll("tetherEnd", t.id, t.token) end
	end
	local cc = charConns[char]
	if cc then for _, c in ipairs(cc) do c:Disconnect() end charConns[char] = nil end
	local zlist = {}
	for z in pairs(zones) do zlist[#zlist + 1] = z end
	for _, i in ipairs(Phase1.ownedIndexes(zlist, char)) do
		local z = zlist[i]
		if z.onEnd then pcall(z.onEnd, z, true) end -- fromCleanup: a totem must not pop-credit a dead owner
		zones[z] = nil
	end
	runCharCancels(char) -- comet/geyser marks and the boombox box, immediately
end
addConn(Players.PlayerRemoving:Connect(function(p) if p.Character then clearChar(p.Character) end end))
-- deaths free the leash: hook every humanoid that appears
local function hookChar(char)
	local h = char:WaitForChild("Humanoid", 5)
	if not h then return end
	addConn(h.Died:Connect(function() clearChar(char) end))
end
local function botModels()
	local bots = {}
	local folder = Workspace:FindFirstChild("Bots")
	if folder then
		for _, b in ipairs(folder:GetChildren()) do
			if b:IsA("Model") then bots[#bots + 1] = b end
		end
	end
	return bots
end
local function playerChars()
	local chars = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then chars[#chars + 1] = p.Character end
	end
	return chars
end
for _, m in ipairs(Phase1.bodiesToHook(playerChars(), botModels())) do
	task.spawn(hookChar, m)
end
for _, p in ipairs(Players:GetPlayers()) do
	addConn(p.CharacterAdded:Connect(hookChar))
end
addConn(Players.PlayerAdded:Connect(function(p) addConn(p.CharacterAdded:Connect(hookChar)) end))
local function hookBotFolder(folder)
	if not folder or folder:GetAttribute("N15BotHook") then return end
	folder:SetAttribute("N15BotHook", true)
	addConn(folder.ChildAdded:Connect(function(b)
		if b:IsA("Model") then task.spawn(hookChar, b) end
	end))
end
local botsFolder = Workspace:FindFirstChild("Bots")
if botsFolder then hookBotFolder(botsFolder) end
addConn(Workspace.ChildAdded:Connect(function(c)
	if c.Name == "Bots" then hookBotFolder(c) end
end))

-- round lifecycle: the existing RoundStateEvent (no invented globals)
local rse = SSS:FindFirstChild("RoundStateEvent") or SSS:WaitForChild("RoundStateEvent", 10)
if rse then
	rse.Event:Connect(function(state)
		if state == "Intermission" or state == "RoundStart" then
			gen += 1 -- invalidate every pending delayed callback FIRST
			clearRound()
		end
	end)
else
	warn("[N15] RoundStateEvent missing; round cleanup disabled")
end

print(("[LabItemsNov15] %d overnight items online (Nov 15 batch)"):format(30))
