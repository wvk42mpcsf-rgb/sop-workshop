-- [!] PARKED VISUAL CANDIDATE - NOT LIVE. Held for the owner's preview verdict. The live game runs the stock version of this file; see CHANGELOG.md (v730) and ROSTER.md.
-- LabItemsServer (ServerScriptService Script) — Tab items lab (lane B), Oct 15 2026.
-- Five weapons made from Nguyen's low-poly weapon pack, each with its own mechanic (work/itemslab/HANDOFF.md):
--   Thunder Bat  hold to charge, let go to swing: a full charge calls lightning on the target + a shockwave ring + a chain
--   Frost Axe    throw it: it boomerangs back; on the way out it FREEZES (1 s), on the way back it smashes (shatter bonus)
--   Shadow Knife blink behind the nearest enemy in front of you and stab them back the way you came (no target = a dash)
--   Magma Wrench wind up and slam: a line of 4 fire geysers erupts in front of you and pops everyone up
--   Wind Sword   slash (close hit) that also sends a wide wind wave forward, shoving everyone it passes
-- How it plugs in: every lab item is v2 + lab in ItemDefs, so ItemHandler.perform (the engine, untouched) does its usual
-- gating (in round, after GO!, frozen / silenced / sticky hands, rate limit) and then hands the action to
-- ItemHandler.v2Perform, which this script wraps (lab items here, everything else to ItemsV2Server as before).
-- Server-authoritative: the client only says "start" / "release" + where it looks; the server times the charge, picks the
-- targets, checks range/angle/line of sight and runs every push through ItemHandler.push (protection, kill credit, the
-- Tank's 35 %, shatter, hex, etc. are exactly the game's). AOE never hits its owner (CombatUtil excludes the user).
local task = (function() local ok, W = pcall(function() return require(game:GetService("ServerScriptService"):WaitForChild("SOPWorldClock", 10)) end) return ok and type(W) == "table" and W.task or task end)() -- v395: Chronos's freeze holds this script's timers (SOPWorldClock)
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Defs = require(RS:WaitForChild("ItemSystem"):WaitForChild("ItemDefs"))
local CombatUtil = require(SSS:WaitForChild("CombatUtil"))
local KnockTag = nil
pcall(function() KnockTag = require(SSS:WaitForChild("KnockTag", 5)) end)

local Lab = { version = 1 }
local fxEv = RS:FindFirstChild("LabItemsFX")
if not fxEv then
	fxEv = Instance.new("RemoteEvent")
	fxEv.Name = "LabItemsFX"
	fxEv.Parent = RS
end
Lab.fx = fxEv
local cooldownEv = RS:FindFirstChild("ItemCooldown")

local function IH() return _G.SOPItemHandler end
local function now() return os.clock() end
local function fxAll(...) fxEv:FireAllClients(...) end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function finite(v)
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z
		and math.abs(v.X) < 1e6 and math.abs(v.Y) < 1e6 and math.abs(v.Z) < 1e6
end
local function knockerOf(char)
	local plr = Players:GetPlayerFromCharacter(char)
	return plr or char, plr and plr.UserId or 0
end

-- ===================== per-fighter state =====================
local cd = setmetatable({}, { __mode = "k" })      -- [char] = { [id] = readyAt }
local charging = setmetatable({}, { __mode = "k" }) -- [char] = { id = , t0 = }
local flying = setmetatable({}, { __mode = "k" })   -- [tool] = axe flight
Lab.cd, Lab.charging, Lab.flying = cd, charging, flying
Lab.stats = { hits = 0, blocks = 0, swings = 0 }

local function onCd(char, id)
	local c = cd[char]
	return c ~= nil and c[id] ~= nil and now() < c[id]
end
local function setCd(char, id, dur, player)
	cd[char] = cd[char] or {}
	-- a player's client times its own cooldown from when it SENT the action: a small grace like ItemHandler's
	local grace = player and math.min(0.1, dur * 0.2) or 0
	cd[char][id] = now() + dur - grace
	if player and cooldownEv then cooldownEv:FireClient(player, id, dur) end
end
Lab.setCd, Lab.onCd = setCd, onCd

local function consume(tool, def, delay)
	if not tool or (def.uses or 0) <= 0 then return end
	local left = (tool:GetAttribute("Uses") or def.uses) - 1
	tool:SetAttribute("Uses", math.max(0, left))
	if left <= 0 then
		tool:SetAttribute("UsedUp", true) -- (ItemsV2Server plays the used-up break for everyone)
		task.delay(delay or 0.4, function() if tool.Parent then tool:Destroy() end end)
	end
end
Lab.consume = consume

-- the aim: the client's look, flattened; never more than ~100 degrees off the body (no hitting behind you)
local function lookDir(root, a)
	local look = flat(root.CFrame.LookVector)
	look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
	if a and finite(a.dir) then
		local f = flat(a.dir)
		-- Nov 2 day pass (real client v612): the crosshair wins, even behind your back. The old "ignore an aim more than
		-- ~100 degrees off your body's facing" rule sent a Wrecking Ball / Kick / Lasso the OPPOSITE way to the crosshair
		-- whenever you had walked toward the camera (classic camera turns the body to face where you walk).
		if f.Magnitude > 0.1 then return f.Unit end
	end
	return look
end
Lab.lookDir = lookDir

-- one push through the engine. Returns true if it landed. A protected target = the block FX (+ Shield meter cost in push)
local function hit(e, dir, power, lift, knocker, ownerId, id, tag)
	local ih = IH()
	if not ih or not ih.push then return false end
	local ipush = ih.pushItem or ih.push -- CANDIDATE: item path confirms "+knockback"
	if CombatUtil.isProtected(e.model) then
		ipush(e.root, dir, power, lift, knocker) -- (push itself refuses and charges the Shield meter)
		Lab.stats.blocks += 1
		fxAll("block", id, e.model, e.root.Position)
		return false
	end
	local ok = ipush(e.root, dir, power, lift, knocker)
	if ok then
		Lab.stats.hits += 1
		e.model:SetAttribute("LastItemHit", now())
		fxAll("hit", id, e.model, e.root.Position, ownerId, power, tag)
	end
	return ok == true
end
Lab.hit = hit

-- fighters in front of `pos` along `look` within `range` (flat cone: dot >= minDot), |dy| < dy. Owner excluded.
local function inFront(char, pos, look, range, minDot, dy)
	local out = {}
	for _, e in ipairs(CombatUtil.inRadius(pos, char, range)) do
		local to = e.root.Position - pos
		local f = flat(to)
		if math.abs(to.Y) < (dy or 7) and (f.Magnitude < 1.5 or f.Unit:Dot(look) >= minDot) then
			e.dist = f.Magnitude
			table.insert(out, e)
		end
	end
	table.sort(out, function(a, b) return a.dist < b.dist end)
	return out
end
Lab.inFront = inFront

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
local function clearLine(char, a, b)
	local r = Workspace:Raycast(a, b - a, rayParams(char))
	return r == nil
end
local function groundBelow(char, pos, depth)
	local r = Workspace:Raycast(pos + Vector3.new(0, 4, 0), Vector3.new(0, -(depth or 14), 0), rayParams(char))
	return r and r.Position or nil
end
Lab.groundBelow = groundBelow

-- ============================================================================================================
-- 1. THUNDER BAT
-- ============================================================================================================
local function thunderBat(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id = def.id
	local T = def.lab
	if a.phase == "start" then
		if onCd(char, id) then return false end
		charging[char] = { id = id, t0 = now() }
		fxAll("charge", id, char, true)
		return true
	elseif a.phase == "cancel" then
		if charging[char] and charging[char].id == id then charging[char] = nil fxAll("charge", id, char, false) end
		return true
	end
	if a.phase ~= "release" and a.phase ~= "swing" then return false end
	if onCd(char, id) then return false end
	local ch = charging[char]
	charging[char] = nil
	local charge
	if isBot then
		charge = math.clamp(tonumber(a.charge) or 0.7, 0, 1)
	else
		local held = (ch and ch.id == id) and (now() - ch.t0) or 0
		charge = math.clamp(held / T.chargeTime, 0, 1) -- the SERVER's clock decides how charged it is
	end
	local full = charge >= 0.95
	setCd(char, id, T.cooldown, player)
	Lab.stats.swings += 1
	-- v286 (Nguyen 4:05 PM Oct 15, "make misses use up ammo"): every swing costs one use, hit OR miss, like the Slam
	-- Hammer (was: only a landed hit / a lightning call). Spent at the swing, so swinging then switching away can't dodge
	-- it; the tool is removed only after the contact frame (T.impact) has played, so the last swing still lands.
	consume(tool, def, T.impact + 0.5)
	local look = lookDir(root, a)
	fxAll("swing", id, char, charge)
	if ch then fxAll("charge", id, char, false) end
	task.delay(T.impact, function() -- the swing's contact frame
		if not root.Parent or tool.Parent ~= char then return end
		local list = inFront(char, root.Position, look, T.range, T.arcDot, 7)
		local main = list[1]
		if not main then fxAll("whiff", id, char) return end
		local power = T.knockMin + (T.knockMax - T.knockMin) * charge
		local lift = T.liftMin + (T.liftMax - T.liftMin) * charge
		local dir = (flat(main.root.Position - root.Position).Magnitude > 0.5 and flat(main.root.Position - root.Position).Unit or look):Lerp(look, 0.5)
		local landed = hit(main, dir, power, lift, knocker, ownerId, id, full and "full" or "tap")
		if full then
			-- lightning from the sky onto the target, a shockwave ring around them, and a chain to the next enemy
			fxAll("bolt", id, char, main.model, main.root.Position)
			local done = { [main.model] = true }
			-- the shockwave ring: everyone close around the target
			for _, e in ipairs((T.ringKnock or 0) > 0 and CombatUtil.inRadius(main.root.Position, char, T.ringRadius) or {}) do -- v360: no ring when ringKnock is 0
				if not done[e.model] then
					done[e.model] = true
					local f = flat(e.root.Position - main.root.Position)
					hit(e, f.Magnitude > 0.3 and f.Unit or look, T.ringKnock, 0.5, knocker, ownerId, id, "ring")
				end
			end
			-- the chain: the lightning jumps on to the nearest enemy the ring didn't reach (extends your reach)
			local chainTo, cd2 = nil, T.chainRange
			for _, e in ipairs(CombatUtil.inRadius(main.root.Position, char, T.chainRange)) do
				local dd = (e.root.Position - main.root.Position).Magnitude
				if not done[e.model] and dd <= cd2 then chainTo, cd2 = e, dd end
			end
			if chainTo then
				done[chainTo.model] = true
				fxAll("chain", id, main.root.Position, chainTo.model)
				local f = flat(chainTo.root.Position - main.root.Position)
				hit(chainTo, f.Magnitude > 0.3 and f.Unit or look, T.chainKnock, 0.45, knocker, ownerId, id, "chain")
			end
			if (T.ringKnock or 0) > 0 then fxAll("ring", id, main.root.Position - Vector3.new(0, 2.6, 0), T.ringRadius) end
		end
		-- (v286: the use was already spent at the swing above; a whiff is no longer free)
	end)
	return true
end

-- ============================================================================================================
-- 2. FROST AXE (boomerang throw)
-- ============================================================================================================
local function axeCatch(tool, f)
	if flying[tool] ~= f then return end
	flying[tool] = nil
	fxAll("axeEnd", f.id, f.char, f.pos, f.token)
	for _, p in ipairs(tool:GetDescendants()) do
		if p:IsA("BasePart") and p:GetAttribute("LabBaseT") ~= nil then p.Transparency = p:GetAttribute("LabBaseT") end
	end
	if f.char.Parent and f.player then setCd(f.char, f.id, f.T.catchCooldown, f.player) end
	consume(tool, f.def, 0.3)
end
local axeSeq = 0
local function frostAxe(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if a.phase ~= "release" and a.phase ~= "swing" then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) or flying[tool] then return false end
	local look = lookDir(root, a)
	local dir = look
	if finite(a.dir) and a.dir.Magnitude > 0.5 then -- a little up/down aim is allowed (pillars sit at different heights)
		local y = math.clamp(a.dir.Unit.Y, -0.3, 0.3)
		dir = (look * math.sqrt(1 - y * y) + Vector3.new(0, y, 0)).Unit
	end
	axeSeq += 1
	local f = { id = id, def = def, T = T, char = char, root = root, tool = tool, player = player, knocker = knocker, ownerId = ownerId,
		pos = root.Position + Vector3.new(0, 1.2, 0) + look * 2, dir = dir, t0 = now(), out = true, hitOut = {}, hitBack = {}, token = axeSeq }
	flying[tool] = f
	setCd(char, id, T.maxFlight + T.catchCooldown, player) -- (cleared to the short cooldown when it's caught)
	Lab.stats.swings += 1
	for _, p in ipairs(tool:GetDescendants()) do -- the axe leaves the hand on everyone's screen
		if p:IsA("BasePart") then
			if p:GetAttribute("LabBaseT") == nil then p:SetAttribute("LabBaseT", p.Transparency) end
			p.Transparency = 1
		end
	end
	fxAll("axeThrow", id, char, f.pos, dir, T.speedOut, T.outTime, T.speedBack, f.token)
	return true
end
Lab.axeCatch = axeCatch
function Lab.stepAxes(dt)
	for tool, f in pairs(flying) do
		local t = now() - f.t0
		local done = false
		if not f.char.Parent or not f.root.Parent then
			done = true
		elseif f.out and t >= f.T.outTime then
			f.out = false
		end
		local prev = f.pos
		if not done then
			if f.out then
				f.pos = f.pos + f.dir * f.T.speedOut * dt
				-- a wall turns it around early
				local r = Workspace:Raycast(prev, f.pos - prev, rayParams(f.char))
				if r then f.pos = r.Position f.out = false fxAll("axeBounce", f.id, f.char, r.Position, f.token) end
			else
				local home = f.root.Position + Vector3.new(0, 1, 0)
				local to = home - f.pos
				if to.Magnitude < f.T.catchRadius or t > f.T.maxFlight then done = true
				else f.pos = f.pos + to.Unit * math.min(to.Magnitude, f.T.speedBack * dt) end
			end
		end
		if not done then
			-- everyone the spinning axe passed through this step (segment vs. body)
			local seg = f.pos - prev
			for _, e in ipairs(CombatUtil.inRadius(f.pos, f.char, f.T.hitRadius + seg.Magnitude + 2)) do
				local c = e.root.Position
				local tt = seg.Magnitude > 1e-4 and math.clamp((c - prev):Dot(seg) / seg:Dot(seg), 0, 1) or 0
				local d = (prev + seg * tt - c).Magnitude
				if d <= f.T.hitRadius then
					if f.out and not f.hitOut[e.model] then
						f.hitOut[e.model] = true
						if CombatUtil.isProtected(e.model) then
							hit(e, f.dir, 0, 0, f.knocker, f.ownerId, f.id, "out")
						elseif (f.T.freeze or 0) <= 0 then
							-- v361 pure boomerang: the way out knocks a little and CHILLS (slower for a moment), no freeze
							local d0 = flat(f.dir)
							d0 = d0.Magnitude > 0.1 and d0.Unit or flat(f.root.CFrame.LookVector).Unit
							if hit(e, d0, f.T.outKnock or 20, f.T.outLift or 0.15, f.knocker, f.ownerId, f.id, "out") and (f.T.chill or 0) > 0 then
								local hum = e.model:FindFirstChildOfClass("Humanoid")
								if hum and CombatUtil.setMod then pcall(CombatUtil.setMod, hum, "lab_frostaxe_chill", { mult = 1 - f.T.chill }, f.T.chillTime or 1.5) end
								local rr = RS:FindFirstChild("ItemRemotes") -- (itemFxEv is declared further down)
								local ev = rr and rr:FindFirstChild("ItemFX")
								if ev then pcall(function() ev:FireAllClients("frosty", e.model, "axe") end) end -- v509: "axe" = the Frost Axe chill (ItemClient shows the axe's own text, not the Snowman's)
							end
						else
							local ih = IH()
							if f.knocker and KnockTag then pcall(function() KnockTag:tag(e.model, f.knocker) end) end
							if ih and ih.freezeOn then ih.freezeOn(e.model, { duration = f.T.freeze, shatter = f.T.shatter }) end
							Lab.stats.hits += 1
							fxAll("hit", f.id, e.model, c, f.ownerId, 0, "freeze")
							fxAll("freeze", f.id, e.model, f.T.freeze)
						end
					elseif not f.out and not f.hitBack[e.model] then
						f.hitBack[e.model] = true
						local sdir = seg.Magnitude > 1e-3 and flat(seg) or f.dir
						if sdir.Magnitude < 0.1 then sdir = f.dir end
						hit(e, sdir.Unit, f.T.backKnock, f.T.backLift, f.knocker, f.ownerId, f.id, "back")
					end
				end
			end
		end
		if done then axeCatch(tool, f) end
	end
end

-- ============================================================================================================
-- 3. SHADOW KNIFE (blink strike)
-- ============================================================================================================
local function shadowKnife(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if a.phase ~= "release" and a.phase ~= "swing" then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	local look = lookDir(root, a)
	local head = char:FindFirstChild("Head") or root
	local target = nil
	for _, e in ipairs(inFront(char, root.Position, look, T.range, T.coneDot, 12)) do
		if e.dist > 1 and clearLine(char, head.Position, e.root.Position) then target = e break end
	end
	Lab.stats.swings += 1
	local from = root.Position
	if not target then
		-- nobody to strike: a short shadow dash where you look (mobility), cheaper cooldown
		setCd(char, id, T.dashCooldown, player)
		-- v286 (Nguyen 4:05 PM Oct 15, "make misses use up ammo"): the dash is the knife's miss, so it costs one use too
		-- (was: free). The dash itself still plays out; the tool goes after it.
		consume(tool, def, T.dashTime + 0.3)
		local old = root:FindFirstChild("LabDash") if old then old:Destroy() end
		local bv = Instance.new("BodyVelocity")
		bv.Name = "LabDash"
		bv.MaxForce = Vector3.new(1e5, 0, 1e5)
		bv.Velocity = look * T.dashSpeed
		bv.Parent = root
		game:GetService("Debris"):AddItem(bv, T.dashTime)
		fxAll("dash", id, char, from, look)
		return true
	end
	setCd(char, id, T.cooldown, player)
	local tp = target.root.Position
	local away = flat(tp - from)
	away = away.Magnitude > 0.3 and away.Unit or look
	-- land BEHIND them (the far side), on solid ground; if there's no ground there, land in front of them instead
	local dest = tp + away * T.behind
	local g = groundBelow(char, dest, 12)
	local behind = true
	if not g then
		dest = tp - away * T.behind
		behind = false
	end
	dest = Vector3.new(dest.X, tp.Y, dest.Z)
	local face = flat(tp - dest)
	face = face.Magnitude > 0.1 and face.Unit or -away
	root.CFrame = CFrame.lookAt(dest, dest + face)
	pcall(function() root.AssemblyLinearVelocity = Vector3.zero end)
	fxAll("blink", id, char, from, dest, target.model)
	task.delay(T.stabDelay, function()
		if not root.Parent or not target.root.Parent then return end
		-- the stab throws them back the way you came (from behind) / straight away from you (from the front)
		local sdir = behind and -away or away
		hit(target, sdir, T.knock, T.lift, knocker, ownerId, id, behind and "behind" or "front")
	end)
	consume(tool, def, 0.5)
	return true
end

-- ============================================================================================================
-- 4. MAGMA WRENCH (geyser line)
-- ============================================================================================================
local function magmaWrench(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if a.phase ~= "release" and a.phase ~= "swing" then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	setCd(char, id, T.cooldown, player)
	Lab.stats.swings += 1
	local look = lookDir(root, a)
	fxAll("windup", id, char, T.windup)
	consume(tool, def, T.windup + (T.warn or 0.45) + T.step * T.count + 0.3)
	task.delay(T.windup, function()
		if not root.Parent then return end
		local base = root.Position
		local floorY = base.Y - 3
		local g = groundBelow(char, base, 10)
		if g then floorY = g.Y end
		local hitSet = {}
		fxAll("slam", id, char, Vector3.new(base.X, floorY, base.Z))
		for i = 1, T.count do
			-- v733: each geyser shows its landing ring T.warn ahead, then bursts exactly there - a readable side route
			local c = base + look * (T.first + T.gap * (i - 1))
			local gy = groundBelow(char, Vector3.new(c.X, base.Y, c.Z), 10)
			local spot = Vector3.new(c.X, gy and gy.Y or floorY, c.Z)
			fxAll("geyserWarn", id, spot, T.radius, i, gy ~= nil)
			task.delay((T.warn or 0.45) + T.step * (i - 1), function()
				fxAll("geyser", id, spot, T.radius, i, gy ~= nil)
				for _, e in ipairs(CombatUtil.inRadius(spot + Vector3.new(0, 3, 0), char, T.radius + 2)) do
					local to = e.root.Position - spot
					if not hitSet[e.model] and flat(to).Magnitude <= T.radius and to.Y > -2 and to.Y < T.height then
						hitSet[e.model] = true
						local side = flat(to)
						local dir = (look * 0.65 + (side.Magnitude > 0.3 and side.Unit or look) * 0.35)
						hit(e, dir.Unit, T.knock, T.lift, knocker, ownerId, id, "geyser")
					end
				end
			end)
		end
	end)
	return true
end

-- ============================================================================================================
-- 5. WIND SWORD (slash + travelling wind wave)
-- ============================================================================================================
local waves = {}
Lab.waves = waves
local function windSword(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if a.phase ~= "release" and a.phase ~= "swing" then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	setCd(char, id, T.cooldown, player)
	Lab.stats.swings += 1
	local look = lookDir(root, a)
	fxAll("swing", id, char, 1)
	local already = {}
	task.delay(T.impact, function()
		if not root.Parent then return end
		local n = 0
		for _, e in ipairs(inFront(char, root.Position, look, T.range, T.arcDot, 7)) do
			if n >= T.maxTargets then break end
			n += 1
			already[e.model] = true
			hit(e, look, T.knock, T.lift, knocker, ownerId, id, "slash")
		end
		local w = { id = id, T = T, char = char, knocker = knocker, ownerId = ownerId, dir = look,
			pos = root.Position + look * 2, start = root.Position + look * 2, t0 = now(), hitSet = already }
		table.insert(waves, w)
		fxAll("wave", id, char, w.pos, look, T.waveSpeed, T.waveRange, T.waveHalfWidth)
	end)
	consume(tool, def, 0.6)
	return true
end
function Lab.stepWaves(dt)
	for i = #waves, 1, -1 do
		local w = waves[i]
		local prev = w.pos
		w.pos = w.pos + w.dir * w.T.waveSpeed * dt
		local travelled = (w.pos - w.start).Magnitude
		local blocked = Workspace:Raycast(prev + Vector3.new(0, 1, 0), w.pos - prev, rayParams(w.char))
		for _, e in ipairs(CombatUtil.inRadius(w.pos, w.char, w.T.waveHalfWidth + w.T.waveSpeed * dt + 3)) do
			if not w.hitSet[e.model] then
				local to = e.root.Position - prev
				local along = to:Dot(w.dir)
				local side = flat(to - w.dir * along).Magnitude
				if along >= -1.5 and along <= (w.pos - prev).Magnitude + 1.5 and side <= w.T.waveHalfWidth and math.abs(to.Y) < w.T.waveHeight then
					w.hitSet[e.model] = true
					hit(e, w.dir, w.T.waveKnock, w.T.waveLift, w.knocker, w.ownerId, w.id, "wave")
				end
			end
		end
		if travelled >= w.T.waveRange or blocked or not w.char.Parent then
			table.remove(waves, i)
			fxAll("waveEnd", w.id, w.char, blocked and blocked.Position or w.pos)
		end
	end
end

-- ============================================================================================================
-- ============================================================================================================
-- 6. CYCLONE MACHETE (spin twice: a cyclone grows around you in 3 pulses and blasts everyone outward)
-- ============================================================================================================
local function cycloneMachete(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if a.phase ~= "release" and a.phase ~= "swing" then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	setCd(char, id, T.cooldown, player)
	Lab.stats.swings += 1
	local total = T.first + T.pulseGap * (T.pulses - 1)
	fxAll("spin", id, char, total + 0.2)
	consume(tool, def, total + 0.4)
	local hitSet = {} -- each fighter is blasted at most once per spin
	for i = 1, T.pulses do
		task.delay(T.first + T.pulseGap * (i - 1), function()
			if not root.Parent then return end
			local c = root.Position
			local r = T.radius + T.grow * (i - 1)
			fxAll("pulse", id, char, c, r, i)
			for _, e in ipairs(CombatUtil.inRadius(c, char, r + 2)) do -- (inRadius leaves the owner out)
				local to = e.root.Position - c
				local fl = flat(to)
				if not hitSet[e.model] and fl.Magnitude <= r and math.abs(to.Y) < T.height then
					hitSet[e.model] = true
					local dir = fl.Magnitude > 0.3 and fl.Unit or lookDir(root, a)
					hit(e, dir, T.knock + 2 * (i - 1), T.lift, knocker, ownerId, id, "spin")
				end
			end
		end)
	end
	return true
end


-- ============================================================================================================
-- [ItemOverhaul v361] SHADOW KUNAI (aim + mark + blink) and WIND SWORD (parry). Plan: overnight-oct20/DESIGN-PLAN.md.
-- The old shadowKnife / windSword stay above for a def without the new flags (nothing uses them now).
-- ============================================================================================================
local itemFx = nil
local function itemFxEv()
	if itemFx == nil then
		local r = RS:FindFirstChild("ItemRemotes")
		itemFx = (r and r:FindFirstChild("ItemFX")) or false
	end
	return itemFx or nil
end
-- solid ground under a spot, never the sea: a CanCollide part (or terrain that is not water) above the water line
local function solidGround(char, pos, depth)
	local p = rayParams(char)
	pcall(function() p.RespectCanCollide = true end)
	local r = Workspace:Raycast(pos + Vector3.new(0, 4, 0), Vector3.new(0, -(depth or 14), 0), p)
	if not r or r.Normal.Y < 0.6 or r.Position.Y < 1.5 then return nil end
	if r.Instance and r.Instance:IsA("Terrain") and r.Material == Enum.Material.Water then return nil end
	return r.Position
end
Lab.solidGround = solidGround

local kunais = setmetatable({}, { __mode = "k" }) -- [char] = the kunai in flight / stuck
Lab.kunais = kunais
local kunaiSeq = 0
local function kunaiEnd(char, K, why)
	if kunais[char] ~= K then return end
	kunais[char] = nil
	fxAll("kunaiEnd", K.id, char, K.token, why)
	if char.Parent then setCd(char, K.id, K.T.cooldown, K.player) end
	consume(K.tool, K.def, 0.3) -- (the use goes when the kunai is done: the last kunai can still blink)
end
Lab.kunaiEnd = kunaiEnd
local function kunaiBlink(char, root, K)
	local T = K.T
	local from = root.Position
	local dest, face, victim, behind = nil, nil, K.victim, true
	if victim and victim.model.Parent and victim.root.Parent then
		local tp = victim.root.Position
		local away = flat(tp - from)
		away = away.Magnitude > 0.3 and away.Unit or flat(K.dir).Unit
		dest = tp + away * T.behind
		if not solidGround(char, dest, 14) then dest = tp - away * T.behind behind = false end
		if not solidGround(char, dest, 14) then dest = nil end -- v511: neither side has ground (victim over the gap / in the water): no blink into the sea
		if dest then
			dest = Vector3.new(dest.X, tp.Y, dest.Z)
			face = flat(tp - dest)
		end
	elseif K.stuckAt then
		dest = K.stuckAt
		face = flat(K.dir)
	end
	if not dest then kunaiEnd(char, K, "lost") return false end
	face = face.Magnitude > 0.1 and face.Unit or flat(root.CFrame.LookVector).Unit
	root.CFrame = CFrame.lookAt(dest, dest + face)
	pcall(function() root.AssemblyLinearVelocity = Vector3.zero end)
	Lab.stats.blinks = (Lab.stats.blinks or 0) + 1
	fxAll("blink", K.id, char, from, dest, victim and victim.model or nil)
	if victim then
		task.delay(T.stabDelay, function()
			if not root.Parent or not victim.root.Parent then return end
			local sdir = flat(victim.root.Position - root.Position)
			sdir = sdir.Magnitude > 0.2 and sdir.Unit or face
			hit(victim, sdir, T.stabKnock, T.stabLift, K.knocker, K.ownerId, K.id, behind and "behind" or "front")
		end)
	end
	kunaiEnd(char, K, "blink")
	return true
end
Lab.kunaiBlink = kunaiBlink
local function shadowKunai(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if not T.kunai then return shadowKnife(char, root, def, a, knocker, ownerId, player, tool, isBot) end
	if a.phase ~= "release" and a.phase ~= "swing" then return a.phase == "start" or a.phase == "cancel" end
	local K = kunais[char]
	if K then
		if K.stuck and K.tool == tool then return kunaiBlink(char, root, K) end
		return false -- (still flying)
	end
	if onCd(char, id) then return false end
	local look = lookDir(root, a)
	local dir = look
	if finite(a.dir) and a.dir.Magnitude > 0.5 then -- a little up/down aim (pillars sit at different heights)
		local y = math.clamp(a.dir.Unit.Y, -T.maxY, T.maxY)
		dir = (look * math.sqrt(1 - y * y) + Vector3.new(0, y, 0)).Unit
	end
	kunaiSeq += 1
	local start = root.Position + Vector3.new(0, 1.2, 0) + look * 1.5
	K = { id = id, def = def, T = T, char = char, root = root, tool = tool, player = player, knocker = knocker, ownerId = ownerId,
		isBot = isBot, pos = start, start = start, dir = dir, t0 = now(), token = kunaiSeq }
	kunais[char] = K
	setCd(char, id, T.rearm, player) -- the thrower may press again almost at once (the blink)
	Lab.stats.swings += 1
	fxAll("kunai", id, char, start, dir, T.speed, T.range, K.token)
	return true
end
Lab.shadowKunai = shadowKunai
function Lab.stepKunais(dt)
	local t = now()
	for char, K in pairs(kunais) do
		if not char.Parent or not K.root.Parent then
			kunaiEnd(char, K, "gone")
		elseif K.stuck then
			if t > K.stuckUntil then kunaiEnd(char, K, "expired")
			elseif K.victim and (not K.victim.model.Parent or not K.victim.root.Parent) then kunaiEnd(char, K, "lost")
			elseif K.isBot and t - K.stuckT >= 0.25 then kunaiBlink(char, K.root, K) end
		else
			local prev = K.pos
			local travelled = (prev - K.start).Magnitude
			local stepLen = math.min(K.T.speed * dt, math.max(0, K.T.range - travelled))
			local step = K.dir * stepLen
			local best, bt = nil, 2
			if stepLen > 1e-4 then
				local ss = step:Dot(step)
				for _, e in ipairs(CombatUtil.inRadius(prev + step / 2, char, stepLen / 2 + K.T.hitRadius + 2)) do
					local c = e.root.Position
					local tt = math.clamp((c - prev):Dot(step) / ss, 0, 1)
					if (prev + step * tt - c).Magnitude <= K.T.hitRadius and tt < bt then best, bt = e, tt end
				end
			end
			local wall = nil
			if stepLen > 1e-4 then
				local p = rayParams(char)
				pcall(function() p.RespectCanCollide = true end)
				wall = Workspace:Raycast(prev, step, p)
			end
			if wall and best and (wall.Position - prev).Magnitude < stepLen * bt then best = nil end
			if best then
				K.pos = prev + step * bt
				local fd = flat(K.dir)
				local landed = hit(best, fd.Magnitude > 0.1 and fd.Unit or flat(K.root.CFrame.LookVector).Unit, K.T.knock, K.T.lift, K.knocker, K.ownerId, K.id, "kunai")
				if landed then
					K.stuck, K.victim, K.stuckT, K.stuckUntil = true, best, t, t + K.T.window
					fxAll("kunaiStick", K.id, char, K.token, best.model, K.pos)
				else
					kunaiEnd(char, K, "blocked")
				end
			elseif wall then
				K.pos = wall.Position
				local spot = nil
				if wall.Normal.Y > 0.6 then
					local g = solidGround(char, wall.Position, 6)
					if g then spot = g + Vector3.new(0, 3, 0) end
				else
					local g = solidGround(char, wall.Position + wall.Normal * 2, 14)
					if g then spot = g + Vector3.new(0, 3, 0) end
				end
				if spot then
					K.stuck, K.stuckAt, K.stuckT, K.stuckUntil = true, spot, t, t + K.T.window
					fxAll("kunaiStick", K.id, char, K.token, nil, wall.Position, wall.Normal)
				else
					kunaiEnd(char, K, "miss")
				end
			else
				K.pos = prev + step
				if travelled + stepLen >= K.T.range - 1e-3 then kunaiEnd(char, K, "miss") end
			end
		end
	end
end

-- WIND SWORD PARRY: the guard window lives on the character (SOPParryUntil, os.clock); ItemHandler.push checks it, cancels the
-- hit, blows the attacker away and calls Lab.onParry (the short cooldown + the PARRY! effect)
local parryInfo = setmetatable({}, { __mode = "k" })
Lab.parryInfo = parryInfo
local function windParry(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if not T.parry then return windSword(char, root, def, a, knocker, ownerId, player, tool, isBot) end
	if a.phase ~= "release" and a.phase ~= "swing" then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	setCd(char, id, T.cooldown, player) -- (cut to the short cooldown when the parry lands)
	Lab.stats.swings += 1
	local token = (char:GetAttribute("SOPParryTok") or 0) + 1
	char:SetAttribute("SOPParryTok", token)
	char:SetAttribute("SOPParryKnock", T.reflectKnock)
	char:SetAttribute("SOPParryLift", T.reflectLift)
	char:SetAttribute("SOPParryUntil", now() + T.window)
	parryInfo[char] = { id = id, T = T, player = player, token = token, landed = false }
	fxAll("guard", id, char, T.window)
	task.delay(T.window + 0.05, function()
		if char.Parent and char:GetAttribute("SOPParryTok") == token then char:SetAttribute("SOPParryUntil", nil) end
	end)
	return true
end
Lab.windParry = windParry
function Lab.onParry(model, attacker, attackerPos)
	local P = parryInfo[model]
	local root = model and model:FindFirstChild("HumanoidRootPart")
	if P and not P.landed then
		P.landed = true
		Lab.stats.parries = (Lab.stats.parries or 0) + 1
		setCd(model, P.id, P.T.parryCooldown, P.player)
	end
	fxAll("parry", P and P.id or "WindSword", model, root and root.Position or attackerPos, attacker, attackerPos)
end
task.spawn(function()
	for _ = 1, 3000 do
		local ih = IH()
		if ih then ih.onParry = Lab.onParry return end
		task.wait(0.2)
	end
end)
-- ===================== [/ItemOverhaul v361] =====================

local HANDLERS = { thunderbat = thunderBat, frostaxe = frostAxe, shadowknife = shadowKunai, magmawrench = magmaWrench, windsword = windParry, cyclone = cycloneMachete }
Lab.HANDLERS = HANDLERS

function Lab.perform(key, player, char, knocker, id, a, tool, def)
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root or type(a) ~= "table" or type(a.phase) ~= "string" then return false end
	local fn = HANDLERS[def.lab and def.lab.mech or ""]
	if not fn then return false end
	if tool:GetAttribute("UsedUp") then return false end
	local isBot = player == nil
	local kn, ownerId = knockerOf(char)
	local ok, res = pcall(fn, char, root, def, a, knocker or kn, ownerId, player, tool, isBot)
	if not ok then warn("[LabItems] " .. tostring(id) .. ": " .. tostring(res)) return false end
	return res == true
end

function Lab.sweep()
	for ch, c in pairs(charging) do
		local hum = ch:FindFirstChildOfClass("Humanoid")
		if not ch.Parent or not hum or hum.Health <= 0 then
			charging[ch] = nil
			fxAll("charge", c.id, ch, false)
		end
	end
end
RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt, 0.1)
	pcall(Lab.sweep)
	local ok, err = pcall(Lab.stepAxes, dt)
	if not ok then warn("[LabItems] axes: " .. tostring(err)) end
	ok, err = pcall(Lab.stepWaves, dt)
	if not ok then warn("[LabItems] waves: " .. tostring(err)) end
	ok, err = pcall(Lab.stepKunais, dt) -- v361
	if not ok then warn("[LabItems] kunai: " .. tostring(err)) end
end)

-- cleanup: a fighter who dies / leaves loses any half-done charge; an axe in flight comes home (or vanishes) on its own
local function hookChar(ch)
	local hum = ch:FindFirstChildOfClass("Humanoid") or ch:WaitForChild("Humanoid", 5)
	if hum then hum.Died:Connect(function() charging[ch] = nil cd[ch] = nil end) end
end
for _, p in ipairs(Players:GetPlayers()) do if p.Character then task.spawn(hookChar, p.Character) end p.CharacterAdded:Connect(hookChar) end
Players.PlayerAdded:Connect(function(p) p.CharacterAdded:Connect(hookChar) end)

-- ===================== wiring: wrap ItemHandler.v2Perform (ItemsV2Server sets it; we sit in front of it) ==========
local wrapper
local inner = nil
wrapper = function(key, player, char, knocker, id, a, tool, def)
	if def and def.lab then return Lab.perform(key, player, char, knocker, id, a, tool, def) end
	if inner then return inner(key, player, char, knocker, id, a, tool, def) end
	return false
end
Lab.wrapper = wrapper
local ihRef = nil -- the ItemHandler this script wraps (captured once: never someone else's)
local function ensureWrapped()
	ihRef = ihRef or IH()
	local ih = ihRef
	if not ih then return false end
	local cur = ih.v2Perform
	if cur ~= wrapper then
		-- never take another lab wrapper as the inner one (a re-run of this script would loop forever)
		if cur ~= nil and _G.SOPLabWrappers and _G.SOPLabWrappers[cur] then return true end
		inner = cur -- (ItemsV2Server's, or nil if it isn't up yet: it will set its own and we re-wrap)
		ih.v2Perform = wrapper
	end
	return true
end
_G.SOPLabWrappers = _G.SOPLabWrappers or setmetatable({}, { __mode = "k" })
_G.SOPLabWrappers[wrapper] = true
Lab.ensureWrapped = ensureWrapped
task.spawn(function()
	for _ = 1, 3000 do -- keep re-wrapping for the first few minutes in case ItemsV2Server (re)sets it after us
		ensureWrapped()
		task.wait(0.2)
	end
	while true do ensureWrapped() task.wait(2) end
end)

_G.SOPLabItems = Lab
return nil

