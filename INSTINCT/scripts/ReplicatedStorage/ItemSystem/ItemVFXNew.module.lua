-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v635, 2026-11-02.
-- Instance: ReplicatedStorage.ItemSystem.ItemVFXNew (ModuleScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- ItemVFXNew (ReplicatedStorage.ItemSystem, ModuleScript) - overnight job B, lane vfx3, Nov 2 2026.
-- The owner (Nov 1): "work on the effects and improve the vfx of every item to make it crazier". This adds ONE distinct
-- signature moment to each of tonight's new items (lanes itemsM/itemsM2 = movement, itemsC/itemsC2 = combat + unique), on top
-- of the looks their own clients (MovementItemsClient / CombatItemsClient) already draw. LOOK ONLY: it listens to the same
-- LabItemsFX broadcasts the servers already send (through ItemVFXBoost's dispatcher, Boost.LabH), sends nothing, changes no
-- number, and every part it makes is local, budgeted by ItemVFX (8 parts/call phones, 11 PC, half in low mode; 60 particles per
-- moment on phones) and gone in ~1.5 s. Settings > Disable Visual Effects = none of it; Camera Shake off / Reduced Motion = no
-- shake; low mode = fewer layers. Nothing big or opaque is ever put near the local camera (the Smoke Bomb lesson): looping
-- effects only run within VIEW studs of the camera and never on the local player's own body for the see-through-blocking kinds.
-- Usage (ItemVFXBoost, last lines): require(ItemSystem.ItemVFXNew)(Boost, V). ROLLBACK: delete this ModuleScript.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")

local UP = Vector3.new(0, 1, 0)
local WHITE = Color3.new(1, 1, 1)
local C = Color3.fromRGB
local GOLD = C(255, 205, 70)
local VIEW = 160 -- looping effects only near the camera

return function(Boost, V)
	local LabH = Boost.LabH
	assert(type(LabH) == "table", "ItemVFXBoost.LabH missing")
	local player = Players.LocalPlayer
	local N = { VERSION = "vfx3-r9", counts = {}, kinds = {} }
	Boost.New = N
	local function count(k) N.counts[k] = (N.counts[k] or 0) + 1 end
	local function col(id) local c = V.colors(id) return c or WHITE end
	local function v3(p) return typeof(p) == "Vector3" and p.X == p.X and p.Y == p.Y and p.Z == p.Z and p or nil end
	local function rootOf(m) return typeof(m) == "Instance" and m:FindFirstChild("HumanoidRootPart") or nil end
	local function posOf(m) local r = rootOf(m) return r and r.Position or nil end
	local function headOf(m) return typeof(m) == "Instance" and (m:FindFirstChild("Head") or m:FindFirstChild("HumanoidRootPart")) or nil end
	local function feetOf(m) local r = rootOf(m) return r and (r.Position - Vector3.new(0, 2.9, 0)) or nil end
	local function isMe(char) return player ~= nil and char ~= nil and player.Character == char end
	local function flat(d) d = v3(d) if not d then return nil end d = Vector3.new(d.X, 0, d.Z) return d.Magnitude > 1e-3 and d.Unit or nil end
	local function camPos() local cam = Workspace.CurrentCamera return cam and cam.CFrame.Position or nil end
	local function near(pos, r)
		local c = camPos()
		return pos ~= nil and (c == nil or (c - pos).Magnitude <= (r or VIEW))
	end
	local function shake(i, pos, r) V.shake(i, pos, r or 18) end
	-- every character that can ride a trampoline / vent: players + the round's bots (Workspace.Bots, BotManager's folder)
	local function fighters()
		local out = {}
		for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(out, p.Character) end end
		local bf = Workspace:FindFirstChild("Bots")
		if bf then for _, m in ipairs(bf:GetChildren()) do if m:IsA("Model") then table.insert(out, m) end end end
		return out
	end
	N.fighters = fighters
	local function mine(pos, r) local me = posOf(player and player.Character) return me ~= nil and pos ~= nil and (me - pos).Magnitude <= (r or 20) end
	-- every handler is wrapped: counted, never throws into the dispatcher, chains to whatever was already there
	local function on(kind, fn)
		local prev = LabH[kind]
		N.kinds[kind] = true
		LabH[kind] = function(...)
			if prev then pcall(prev, ...) end
			count(kind)
			local ok, e = pcall(fn, ...)
			if not ok then N.lastError = kind .. ": " .. tostring(e) count("errors") end
		end
	end
	N.on = on
	-- WHERE DID THAT COME FROM (feel2 r4's chevron) for the new combat items: when the local player is the one shoved,
	-- point at the source: the attacker when the event names them, else the spot the push came from
	local function hitMe(model, from)
		if not (player and model and model == player.Character) then return end
		if typeof(from) == "Instance" then from = posOf(from) end
		if typeof(from) ~= "Vector3" then return end
		if Boost.hitDir then pcall(Boost.hitDir, from) count("hitDir") end
	end
	N.hitMe = hitMe
	-- a quick launch pop at the thrower's hand toward where it is going (thrown combat items)
	local function throwPop(id, char, from, spot)
		from, spot = v3(from), v3(spot)
		local r = rootOf(char)
		from = from or (r and r.Position + UP * 1.5)
		if not from or not spot or not near(from) then return end
		local d = spot - from
		if d.Magnitude < 0.1 then return end
		V.muzzle(from, d.Unit, col(id), 0.6)
	end
	N.throwPop = throwPop
	-- a few timed beats (a looping effect without a per-frame script); stops early when alive() says so
	local function beats(n, gap, fn, alive)
		for i = 1, n do
			task.delay((i - 1) * gap, function()
				if alive and not alive() then return end
				pcall(fn, i)
			end)
		end
	end
	N.beats = beats
	-- BOUNCE WATCH: while a ride / window lasts, every sharp upward kick of this character (a pogo bounce, an air jump,
	-- a trampoline bounce) calls cb(nth, vy, feet). One Heartbeat connection per character, gone when it ends.
	local watching = setmetatable({}, { __mode = "k" })
	local function watchBounce(char, dur, cb, tag)
		local r = rootOf(char)
		if not r then return end
		local key = char
		if watching[key] then watching[key].stop() end
		local last = nil
		local nth, t0 = 0, os.clock()
		local lastKick = -1
		local conn
		local st = {}
		st.stop = function() if conn then conn:Disconnect() conn = nil end if watching[key] == st then watching[key] = nil end end
		watching[key] = st
		conn = RunService.Heartbeat:Connect(function()
			local t = os.clock() - t0
			if t > (dur or 8) or not r.Parent then st.stop() return end
			local vy = r.AssemblyLinearVelocity.Y
			if last and vy - last > 24 and vy > 18 and os.clock() - lastKick > 0.2 then
				lastKick = os.clock()
				nth += 1
				if near(r.Position) then pcall(cb, nth, vy, r.Position - Vector3.new(0, 2.9, 0)) end
			end
			last = vy
		end)
		return st
	end
	N.watchBounce = watchBounce
	-- LANDING: after a flight, the first hard touch-down (falling fast, then stopped) gets a dust ring sized by the fall
	-- speed (+ a tiny shake for your own landing). One Heartbeat check per flying character, gone at the landing or maxT.
	local landing = setmetatable({}, { __mode = "k" })
	local function watchLand(char, maxT, color, minFall)
		local r = rootOf(char)
		if not r then return end
		if landing[char] then landing[char]() end
		local t0, last, peak = os.clock(), nil, 0
		local conn
		local function stop() if conn then conn:Disconnect() conn = nil end if landing[char] == stop then landing[char] = nil end end
		landing[char] = stop
		conn = RunService.Heartbeat:Connect(function()
			if os.clock() - t0 > (maxT or 4) or not r.Parent then stop() return end
			local vy = r.AssemblyLinearVelocity.Y
			if vy < peak then peak = vy end
			if last and last < -(minFall or 28) and vy > -6 then
				stop()
				if not near(r.Position) then return end
				local f = r.Position - Vector3.new(0, 2.9, 0)
				local k = math.clamp((-peak - 28) / 40, 0, 1)
				V.ring(f, 4 + 4 * k, color or WHITE, { dur = 0.3, thick = 0.35 + 0.25 * k })
				V.dust(f, C(215, 205, 190), 0.6 + 0.6 * k)
				if k > 0.5 then V.cracks(f, 3 + 2 * k, color or WHITE, 5) end
				if isMe(char) then shake(0.12 + 0.2 * k, f) end
				count("landing")
			end
			last = vy
		end)
		return stop
	end
	N.watchLand = watchLand

	-- =========================================================================================================
	-- MOVEMENT (lanes itemsM + itemsM2)
	-- =========================================================================================================
	-- BLINK CRYSTAL: a violet IMPLOSION where you leave (the air collapses into a point) and a crystal EXPLOSION where
	-- you appear (glass shards + an upright ring), a crack of lightning between them
	on("mvBlink", function(id, char, from, to)
		from, to = v3(from), v3(to)
		if not from or not to then return end
		local c = col(id)
		local hot = C(235, 205, 255)
		V.collapse(from, 6, hot, { dur = 0.18, thick = 0.4 })
		V.vortex(from, c, 4, 0.25, { n = 6, pop = false })
		task.delay(0.06, function()
			V.shards(to, hot, 7, { glass = true, size = 1.1, dist = 7 })
			local d = flat(to - from) or Vector3.new(0, 0, -1)
			V.ring(to, 4.5, c, { normal = d, dur = 0.3, thick = 0.35 })
			V.ring(to - Vector3.new(0, 2.8, 0), 6, WHITE, { dur = 0.35, thick = 0.25 })
		end)
		if (to - from).Magnitude > 3 then V.bolt(from, to, hot, { segs = 6, width = 0.25, jag = 1.2 }) end
		if isMe(char) then shake(0.2, to) end
	end)
	-- the flights (Spring Boots, Dash Boots, Jetpack, Balloons, Frog Charm, Pillar Cannon, Pogo, Claws, Moon Milk,
	-- Hover Board, Swing Hook, Zipline ride ...) all arrive as mvUse with the flight's kind
	local USE = {}
	-- SPRING BOOTS: the spring COILS (rings squash down) then a white shock ring blasts out of the ground as you launch
	USE.spring = function(id, char, root, c, dur, dir)
		local f = root.Position - Vector3.new(0, 2.9, 0)
		V.collapse(f + Vector3.new(0, 0.3, 0), 4, c, { dur = 0.12 })
		task.delay(0.08, function()
			V.ring(f, 7, WHITE, { dur = 0.3, thick = 0.5 })
			V.ringColumn(f, c, 4, 7, { radius = 1.8 })
			V.rays(f + Vector3.new(0, 0.5, 0), WHITE, 0.9, { dir = UP, spread = 25, n = 6 })
		end)
		Boost.rootTrail(char, c, math.min(tonumber(dur) or 1, 1.4), 1.2)
		if isMe(char) then shake(0.2, f) end
	end
	-- DASH BOOTS: a sonic BOOM ring standing up where you burst off + streaks behind you + a speed trail
	USE.dash = function(id, char, root, c, dur, dir)
		local d = flat(dir) or flat(root.CFrame.LookVector) or Vector3.new(0, 0, -1)
		V.ring(root.Position + d * 1.5, 3.2, WHITE, { normal = d, dur = 0.22, thick = 0.3 })
		task.delay(0.05, function() V.ring(root.Position, 5, c, { normal = d, dur = 0.3, thick = 0.25 }) end)
		V.rays(root.Position, c, 1.3, { dir = -d, spread = 14, n = 8 })
		Boost.rootTrail(char, c, math.min(tonumber(dur) or 0.4, 0.8) + 0.2, 2)
	end
	-- JETPACK: an ignition BLAST under you + a long flame trail + smoke puffs left in the air along the path
	USE.jet = function(id, char, root, c, dur, dir)
		local f = root.Position - Vector3.new(0, 3, 0)
		local flame = C(255, 140, 40)
		V.flash(f, C(255, 220, 140), 0.9)
		V.ring(f, 5.5, flame, { dur = 0.3, thick = 0.45 })
		V.sparks(f, C(255, 190, 80), 10, -UP, { speed = 30, spread = 35 })
		Boost.rootTrail(char, flame, math.clamp(tonumber(dur) or 1, 0.3, 3), 1.4)
		if not isMe(char) and not V.low() then -- puffs left in the air behind someone else (never in your own camera's face)
			beats(4, 0.22, function()
				local r = rootOf(char)
				if r and near(r.Position, 100) then V.smoke(r.Position - Vector3.new(0, 2.5, 0), C(90, 90, 100), 0.5, { n = 3, life = 0.8 }) end
			end)
		end
		if isMe(char) then shake(0.25, f) end
	end
	-- BALLOON BUNDLE: a confetti pop as the balloons tie on, and a soft ring column lifting you
	USE.float = function(id, char, root, c, dur, dir)
		V.confetti(root.Position + Vector3.new(0, 6, 0), 12)
		V.ringColumn(root.Position - Vector3.new(0, 2.8, 0), C(255, 150, 200), 3, 5, { radius = 2.2 })
	end
	-- FROG CHARM: a lily-pad green splat under you; every air jump in its window kicks off a green ring + droplets
	USE.airjump = function(id, char, root, c, dur, dir)
		local green = C(110, 220, 90)
		V.splat(root.Position - Vector3.new(0, 2.9, 0), green, 1, UP, { drops = 5 })
		watchBounce(char, math.clamp(tonumber(dur) or 6, 1, 20), function(nth, vy, f)
			V.ring(f, 3.5, green, { dur = 0.25, thick = 0.3 })
			V.bubbles(f, green, 5, { size = 0.5, rise = 2 })
		end)
	end
	-- PILLAR CANNON: a cannon BOOM (flash + a ring of smoke puffs rolling out on the ground + a big shock ring), speed lines
	-- pointing where you fly, a fire trail on you, and a dust crater where you land
	USE.arc = function(id, char, root, c, dur, dir)
		local f = root.Position - Vector3.new(0, 3, 0)
		local d = flat(dir) or flat(root.CFrame.LookVector) or Vector3.new(0, 0, -1)
		local fire = C(255, 150, 50)
		V.flash(f + UP, C(255, 220, 150), 1.4)
		V.ring(f, 9, WHITE, { dur = 0.35, thick = 0.6 })
		if not V.low() then
			for i = 0, 5 do
				local a = i * math.pi / 3
				V.smoke(f + Vector3.new(math.cos(a) * 3.5, 0.6, math.sin(a) * 3.5), C(150, 145, 140), 0.55, { n = 2, life = 0.9 })
			end
		end
		V.rays(root.Position, WHITE, 1.4, { dir = (d + UP * 0.8).Unit, spread = 16, n = 8 })
		Boost.rootTrail(char, fire, math.clamp(tonumber(dur) or 1, 0.4, 3), 1.8)
		if mine(f, 30) then shake(0.45, f, 30) end
		task.delay(math.clamp(tonumber(dur) or 1, 0.3, 4), function()
			local r = rootOf(char)
			if not r or not near(r.Position) then return end
			local g = r.Position - Vector3.new(0, 2.9, 0)
			V.ring(g, 6, WHITE, { dur = 0.3, thick = 0.4 })
			V.cracks(g, 4, fire, 5)
			V.debris(g, C(130, 125, 120), 5, 0.6)
			if isMe(char) then shake(0.3, g) end
		end)
	end
	-- POGO STICK: every bounce gets its own BOING ring, bigger each time; from the 4th bounce on a white star pops too
	USE.pogo = function(id, char, root, c, dur, dir)
		watchBounce(char, math.clamp(tonumber(dur) or 8, 1, 12), function(nth, vy, f)
			local k = math.min(nth, 6)
			V.ring(f, 2.5 + k * 0.6, c, { dur = 0.25, thick = 0.3 })
			if nth % 2 == 0 then V.dust(f, C(220, 210, 190), 0.6) end
			if nth >= 4 then V.pow(f + Vector3.new(0, 1, 0), WHITE, 0.6 + k * 0.05, { points = 6 }) end
		end)
	end
	-- CLIMBING CLAWS: a triple claw SWIPE (three parallel slashes) + metal glints as they snap on
	USE.claws = function(id, char, root, c, dur, dir)
		local d = flat(root.CFrame.LookVector) or Vector3.new(0, 0, -1)
		local p = root.Position + d * 2
		for i = -1, 1 do
			task.delay((i + 1) * 0.04, function()
				V.slash(p + root.CFrame.RightVector * i * 0.7, d, i == 0 and WHITE or c, 0.7, { roll = 70, arc = 90 })
			end)
		end
		V.shards(p, C(210, 215, 225), 4, { size = 0.5, dist = 3 })
	end
	-- MOON MILK: you go weightless: a slow silver ring column floating up around you + drifting bubbles
	USE.moon = function(id, char, root, c, dur, dir)
		local silver = C(225, 225, 255)
		V.ringColumn(root.Position - Vector3.new(0, 2.8, 0), silver, 4, 8, { radius = 2.6 })
		V.bubbles(root.Position, silver, 8, { size = 0.6, rise = 4, life = 1.4 })
		V.collapse(root.Position, 5, c, { dur = 0.2 })
	end
	-- HOVER BOARD: a cyan thruster ring + a low cyan trail along the ride
	USE.board = function(id, char, root, c, dur, dir)
		local cyan = C(120, 240, 255)
		local f = root.Position - Vector3.new(0, 3.2, 0)
		V.ring(f, 5, cyan, { dur = 0.3, thick = 0.35 })
		V.sparks(f, cyan, 8, -UP, { speed = 18, spread = 70, size = 0.25 })
		Boost.rootTrail(char, cyan, math.clamp(tonumber(dur) or 6, 0.5, 8), 1)
	end
	-- SWING HOOK: a whip crack of speed lines + a trail on the swing
	USE.swing = function(id, char, root, c, dur, dir)
		local d = flat(dir) or flat(root.CFrame.LookVector) or Vector3.new(0, 0, -1)
		V.rays(root.Position + UP * 2, WHITE, 1, { dir = (d + UP).Unit, spread = 20, n = 6 })
		-- the swing's arc drawn as a big crescent in the swing plane, then a whip crack ring at the hand
		V.slash(root.Position + d * 6 + UP * 4, d, c, 1.6, { arc = 150, roll = 90 })
		V.ring(root.Position + UP * 3, 2.4, WHITE, { normal = d, dur = 0.2, thick = 0.25 })
		Boost.rootTrail(char, c, math.clamp(tonumber(dur) or 1.5, 0.5, 3), 1.4)
	end
	-- the zipline ride (if the server names it with a flight) gets a spark trail
	USE.zip = function(id, char, root, c, dur, dir)
		Boost.rootTrail(char, c, math.clamp(tonumber(dur) or 1.5, 0.5, 4), 1.2)
		V.sparks(root.Position + UP * 2.5, C(255, 220, 140), 8, nil, { size = 0.25 })
	end
	N.USE = USE
	on("mvUse", function(id, char, kind, dur, dir)
		local root = rootOf(char)
		if not root then return end
		local f = USE[kind]
		if not f then return end
		if not near(root.Position) then return end
		f(id, char, root, col(id), dur, dir)
		-- a landing thump after the flights that end in a fall (not the pogo / board / claws, which have their own rhythm)
		if kind == "spring" or kind == "dash" or kind == "jet" or kind == "swing" or kind == "zip" or kind == "float" or kind == "moon" or kind == "airjump" then
			local T = math.clamp(tonumber(dur) or 1, 0.3, 10)
			task.delay(math.min(0.25, T * 0.5), function() watchLand(char, T + 4, col(id), kind == "moon" and 20 or 28) end)
		end
	end)
	-- CLOUD IN A BOTTLE: the cloud POOFS into being: a soft white ring, puffs and a sparkle crown
	on("mvCloud", function(id, char, part, top, size, life)
		local p = v3(top) or (typeof(part) == "Instance" and part:IsA("BasePart") and part.Position) or nil
		if not p or not near(p) then return end
		local s = math.clamp(tonumber(size) or 8, 4, 16)
		V.ring(p, s * 0.8, WHITE, { dur = 0.35, thick = 0.5 })
		V.bubbles(p + UP, C(235, 245, 255), 8, { size = 0.9, rise = 3 })
		V.sparks(p + UP * 1.5, C(200, 235, 255), 8, UP, { speed = 20, spread = 60, size = 0.25 })
	end)
	on("mvCloudEnd", function(id, part)
		local p = typeof(part) == "Instance" and part:IsA("BasePart") and part.Position or nil
		if p and near(p) then V.ring(p, 4, WHITE, { dur = 0.25 }) end
	end)
	-- PLANK BRIDGE: the planks SLAM down one after another from you to the far side (a dust puff + a thud ring rolling
	-- across), wood chips at the far end
	on("mvBridge", function(id, char, model, from, to, life, warn, reached)
		from, to = v3(from), v3(to)
		if not from or not to or not near((from + to) / 2, VIEW + 40) then return end
		local wood = C(190, 140, 80)
		local n = V.low() and 3 or 5
		beats(n, 0.07, function(i)
			local p = from:Lerp(to, (i - 0.5) / n)
			V.dust(p, C(210, 185, 150), 0.5)
			V.ring(p, 3, wood, { dur = 0.22, thick = 0.25 })
		end)
		task.delay(n * 0.07, function() V.debris(to, wood, 5, 0.45) end)
	end)
	-- RECALL BELL: the mark rings out (gold ripples), the chime charges, and the recall is a gold implosion at the old
	-- spot + a column of rings at the mark
	on("mvMark", function(id, char, pos)
		pos = v3(pos) if not pos or not near(pos) then return end
		V.ring(pos, 5, GOLD, { dur = 0.4, thick = 0.4 })
		task.delay(0.12, function() V.ring(pos, 7, WHITE, { dur = 0.4, thick = 0.25 }) end)
		V.sparks(pos + UP, GOLD, 8, UP, { speed = 18, spread = 40, size = 0.25 })
	end)
	on("mvChime", function(id, char, windup)
		local r = rootOf(char) if not r or not near(r.Position) then return end
		local w = math.clamp(tonumber(windup) or 0.5, 0.1, 2)
		V.vortex(r.Position, GOLD, 4, w, { n = 8, pop = false })
	end)
	on("mvRecall", function(id, char, from, to)
		from, to = v3(from), v3(to)
		if from and near(from) then V.collapse(from, 5, GOLD, { dur = 0.16 }) end
		if to and near(to) then
			V.ringColumn(to - Vector3.new(0, 2.8, 0), GOLD, 4, 7, { radius = 2.2 })
			V.pow(to + UP, C(255, 235, 150), 0.8, { points = 8 })
		end
		if isMe(char) and to then shake(0.15, to) end
	end)
	-- SKY STAIRS: a glint runs up the staircase step by step as it builds, a sparkle crown on the landing
	local function stepParts(model)
		local out = {}
		if typeof(model) ~= "Instance" then return out end
		for _, q in ipairs(model:GetDescendants()) do if q:IsA("BasePart") then table.insert(out, q) end end
		table.sort(out, function(a, b) return a.Position.Y < b.Position.Y end)
		return out
	end
	on("mvStairs", function(id, char, model, n)
		local steps = stepParts(model)
		if #steps == 0 or not near(steps[1].Position) then return end
		local c = col(id)
		local pick = {}
		local want = V.low() and 4 or 7
		for i = 1, want do pick[i] = steps[math.max(1, math.floor(#steps * i / want + 0.5))] end
		beats(#pick, 0.09, function(i)
			local s = pick[i]
			if s and s.Parent then V.flash(s.Position + UP * 0.4, c, 0.35) end
		end)
		task.delay(#pick * 0.09, function()
			local top = steps[#steps]
			if top and top.Parent then V.ring(top.Position + UP * 0.3, 4, WHITE, { dur = 0.35 }) V.sparks(top.Position + UP, c, 8, UP, { speed = 16, size = 0.25 }) end
		end)
	end)
	on("mvStairsEnd", function(id, model)
		local steps = stepParts(model)
		local mid = steps[math.max(1, math.floor(#steps / 2))]
		if mid and near(mid.Position) then V.shards(mid.Position, C(200, 235, 255), 6, { glass = true, size = 0.9 }) end
	end)
	-- ZIPLINE GUN: the line SHOOTS across: muzzle blast, a flash along the whole line, the far anchor bites in (metal chips)
	on("mvZip", function(id, char, model, a, b)
		a, b = v3(a), v3(b)
		if not a or not b or not near((a + b) / 2, VIEW + 40) then return end
		local c = col(id)
		local d = (b - a).Magnitude > 0.1 and (b - a).Unit or Vector3.new(0, 0, -1)
		V.muzzle(a, d, c, 0.9)
		V.beam(a, b, WHITE, 0.35, 0.2)
		task.delay(0.12, function()
			V.shards(b, C(210, 215, 225), 6, { dir = -d, size = 0.6, dist = 4 })
			V.ring(b, 3, c, { normal = d, dur = 0.25 })
		end)
	end)
	-- WARP PADS: both pads light up with a ring column; every warp = a portal collapse where you go in and a burst of
	-- rings where you come out
	on("mvWarpPads", function(id, char, model, gA, gB)
		for _, g in ipairs({ v3(gA), v3(gB) }) do
			if g and near(g) then V.ringColumn(g, col(id), 3, 5, { radius = 2.4 }) end
		end
	end)
	on("mvWarp", function(id, who, from, to)
		from, to = v3(from), v3(to)
		local c = col(id)
		if from and near(from) then V.collapse(from, 4, c, { dur = 0.14 }) V.vortex(from, c, 3, 0.2, { n = 5, pop = false }) end
		if to and near(to) then V.ring(to, 5, WHITE, { normal = UP, dur = 0.3, thick = 0.4 }) V.sparks(to + UP, c, 10, UP, { speed = 22, size = 0.25 }) end
	end)
	-- UPDRAFT VENT: wind rings rising up the column every second while it blows (only near your camera)
	on("mvVent", function(id, char, model, spot, life)
		spot = v3(spot) if not spot then return end
		local L = math.clamp(tonumber(life) or 9, 1, 15)
		local alive = function() return typeof(model) ~= "Instance" or model.Parent ~= nil end
		V.ring(spot, 6, WHITE, { dur = 0.35, thick = 0.4 })
		beats(math.floor(L / 1.1), 1.1, function()
			if not near(spot, 120) then return end
			V.ringColumn(spot, C(220, 245, 255), 3, 12, { radius = 3.2 })
			-- anyone riding the wind gets streaks rushing up past them (max 3 riders per beat)
			local n = 0
			for _, ch in ipairs(fighters()) do
				local r = rootOf(ch)
				if r and n < 3 then
					local dp = r.Position - spot
					if Vector2.new(dp.X, dp.Z).Magnitude < 5.5 and dp.Y > 1 and dp.Y < 24 then
						n += 1
						V.rays(r.Position - Vector3.new(0, 2.5, 0), WHITE, 0.8, { dir = UP, spread = 12, n = 5 })
						count("ventRider")
					end
				end
			end
		end, alive)
	end)
	-- TRAMPOLINE: it pops up with a BOING ring; every bounce on it fires a ring column (bigger with each bounce in a row)
	on("mvTramp", function(id, char, model, g, life)
		g = v3(g) if not g then return end
		local c = col(id)
		if near(g) then V.ring(g, 5, c, { dur = 0.3 }) V.pow(g + UP * 1.5, WHITE, 0.6, { points = 6 }) end
		local L = math.clamp(tonumber(life) or 12, 1, 20)
		local t0 = os.clock()
		local last = {}
		local lastKick = {}
		local conn
		conn = RunService.Heartbeat:Connect(function()
			if os.clock() - t0 > L or (typeof(model) == "Instance" and not model.Parent) then conn:Disconnect() return end
			if not near(g, 140) then return end
			for _, ch in ipairs(fighters()) do
				local r = rootOf(ch)
				if r then
					local d = r.Position - g
					local vy = r.AssemblyLinearVelocity.Y
					local lv = last[r]
					last[r] = vy
					if lv and Vector2.new(d.X, d.Z).Magnitude < 7 and d.Y < 10 and vy - lv > 24 and vy > 18 and os.clock() - (lastKick[r] or -1) > 0.25 then
						lastKick[r] = os.clock()
						local k = math.clamp((vy - 60) / 12, 0, 4)
						V.ringColumn(g + UP * 0.5, c, 2 + math.floor(k / 2), 5 + k * 2, { radius = 2.4 })
						V.ring(g + UP * 0.3, 4 + k, WHITE, { dur = 0.25, thick = 0.3 })
						count("trampBounce")
					end
				end
			end
		end)
	end)
	-- ROPE LADDER: the ladder UNROLLS down the side: a dust puff at the edge, then little flashes running down its length
	on("mvLadder", function(id, char, model, edgeP, n, len)
		edgeP = v3(edgeP) if not edgeP or not near(edgeP) then return end
		local c = C(200, 160, 100)
		V.dust(edgeP, C(210, 190, 160), 0.7)
		local L = math.clamp(tonumber(len) or 30, 6, 60)
		local k = V.low() and 3 or 5
		beats(k, 0.08, function(i) V.flash(edgeP - Vector3.new(0, L * i / k, 0), c, 0.3) end)
	end)
	on("mvSwingEnd", function(id, model)
		if typeof(model) ~= "Instance" then return end
		local p = model:FindFirstChildWhichIsA("BasePart", true)
		if p and near(p.Position) then V.shards(p.Position, C(210, 215, 225), 4, { size = 0.5, dist = 3 }) end
	end)

	-- IN-FLIGHT TRAILS for the thrown combat items: CombatItemsClient flies its own prop (glue bottle, flash can, sticky bomb,
	-- spud, bola, falling anvil) inside Workspace.CombatFX; the newest matching prop gets a bright trail for its flight
	local recent = {}
	local function watchFolder(f)
		f.ChildAdded:Connect(function(c)
			table.insert(recent, 1, { i = c, t = os.clock() })
			if #recent > 12 then table.remove(recent) end
		end)
	end
	do
		local f = Workspace:FindFirstChild("CombatFX")
		if not f then f = Instance.new("Folder") f.Name = "CombatFX" f.Parent = Workspace end -- same name: CombatItemsClient reuses it
		watchFolder(f)
		N.combatFolder = f
	end
	local function newest(pred)
		local now = os.clock()
		for _, e in ipairs(recent) do
			if now - e.t > 0.15 then break end
			if e.i.Parent and pred(e.i) then return e.i end
		end
		return nil
	end
	local function mainPart(i)
		if i:IsA("BasePart") then return i end
		if i:IsA("Model") then return i.PrimaryPart or i:FindFirstChildWhichIsA("BasePart", true) end
		return nil
	end
	local function trailOn(pred, color, dur, width)
		task.delay(0.03, function() -- after CombatItemsClient's own handler made the prop (the two listeners run in any order)
			local i = newest(pred)
			local p = i and mainPart(i)
			if not p or not near(p.Position) then return end
			local tr = V.trail(p, color, { width = width or 0.6, life = 0.25, rate = 14 })
			if not tr then return end
			count("flightTrail")
			task.delay(math.clamp(tonumber(dur) or 0.6, 0.1, 3), function()
				if tr.Parent then tr.Enabled = false end
				local a0 = tr.Attachment0
				local sp = a0 and a0:FindFirstChild("VFXTrailSparkle") if sp then sp.Enabled = false end
			end)
		end)
	end
	N.trailOn = trailOn
	local function named(n) return function(i) return i.Name == n end end
	local function cyl(mat) return function(i) return i:IsA("BasePart") and i.Shape == Enum.PartType.Cylinder and i.Material == mat end end

	-- HUD: the hit-direction chevron for the new combat items (runs even with Visual Effects off, like the old items' hits)
	Boost.HUD = Boost.HUD or {}
	local HUD = Boost.HUD
	local function back(pos, dir, k) pos = v3(pos) local d = v3(dir) if not pos then return nil end if not d or d.Magnitude < 1e-3 then return nil end return pos - d.Unit * (k or 8) end
	HUD.cwreckHit = function(id, model, pos, dir) hitMe(model, back(pos, dir, 10)) end
	HUD.cbowlHit = function(id, model, pos, dir) hitMe(model, back(pos, dir, 8)) end
	HUD.cbumperHit = function(id, token, model, spot, ok) if ok ~= false then hitMe(model, v3(spot)) end end
	HUD.ctripped = function(id, token, model, pos, dir) hitMe(model, back(pos, dir, 6)) end
	HUD.cplowShove = function(id, char, model) hitMe(model, char) end
	HUD.ccactusPrick = function(id, char, model) hitMe(model, char) end
	HUD.ctornadoFling = function(id, model, pos, dir) hitMe(model, back(pos, dir, 5)) end
	HUD.cgrab = function(id, char, model) hitMe(model, char) end
	HUD.classo = function(id, char, target, dur) if (tonumber(dur) or 0) <= 0 then hitMe(target, char) end end
	HUD.cbola = function(id, char, model) hitMe(model, char) end
	HUD.cpotato = function(id, char, model) hitMe(model, char) end
	HUD.ctornadoCatch = function(id, model, token, spinTime, ownerId)
		if tonumber(ownerId) and player and model == player.Character and Boost.hitDir then pcall(Boost.hitDir, tonumber(ownerId)) count("hitDir") end
	end
	N.HUD = HUD
	local clouds = {} -- Thunder Cloud token -> { pos, h } (telegraph, see below)
	-- SPUD BOMB telegraph: the last ~0.7 s of the fuse, the potato FIZZES on whoever is holding it (hot sparks spraying up)
	local spuds = {}
	local function spudFuse(token, holder, left)
		local rec = { holder = holder }
		spuds[token] = rec
		local L = tonumber(left)
		if not L then return end
		for _, dt in ipairs({ 0.7, 0.45, 0.2 }) do
			if L > dt then
				task.delay(L - dt, function()
					if spuds[token] ~= rec then return end
					local h = headOf(rec.holder)
					if h and near(h.Position) then count("fizz") V.sparks(h.Position + UP * 1.5, C(255, 170, 60), 6, UP, { speed = 16, spread = 40, size = 0.22 }) end
				end)
			end
		end
	end
	N.spuds = spuds

	-- =========================================================================================================
	-- COMBAT + UNIQUE (lanes itemsC + itemsC2)
	-- =========================================================================================================
	-- SHOCKWAVE DRUM: a drum BOOM (a star on the drum), two thick rings chasing the server's wave, ground cracks
	on("cdrum", function(id, char, center, radius, speed, delay)
		center = v3(center) if not center or not near(center) then return end
		local c = col(id)
		local R = math.clamp(tonumber(radius) or 18, 4, 40)
		local dl = math.clamp(tonumber(delay) or 0.12, 0, 1)
		local r = rootOf(char)
		V.pow((r and r.Position + UP * 1.5) or center + UP * 3, GOLD, 1, { points = 8 })
		task.delay(dl, function()
			V.cracks(center, math.min(R * 0.4, 7), c, 6)
			V.ring(center, R * 0.6, WHITE, { dur = 0.3, thick = 0.6 })
			task.delay(0.1, function() V.ring(center, R, c, { dur = 0.45, thick = 0.45 }) end)
			shake(0.35, center, R + 6)
		end)
	end)
	-- a dodge (jumped over the wave): a little white "whiff" ring + sparkles
	on("cdrumDodge", function(id, model, pos)
		pos = v3(pos) if not pos or not near(pos) then return end
		V.ring(pos - Vector3.new(0, 2.6, 0), 2.6, WHITE, { dur = 0.25 })
		V.sparks(pos, C(200, 255, 220), 6, UP, { speed = 14, size = 0.25 })
	end)
	-- ANVIL DROP: a DUST CRATER: ground cracks, a fat shockwave ring, chunks of floor kicked up, a gold CLANG star
	on("canvilHit", function(id, spot, radius)
		spot = v3(spot) if not spot or not near(spot) then return end
		local R = math.clamp(tonumber(radius) or 5.5, 2, 14)
		V.cracks(spot + UP * 0.1, R * 1.2, C(255, 160, 60), 7)
		V.ring(spot + UP * 0.2, R * 1.8, C(225, 215, 195), { dur = 0.4, thick = 0.7 })
		V.debris(spot + UP * 0.5, C(150, 140, 125), 7, 0.7, { up = 30, out = 18 })
		V.pow(spot + UP * 3, C(255, 230, 120), 1.2, { points = 9 })
		shake(0.45, spot, 26)
	end)
	-- TORNADO JAR: a debris SWIRL spinning along with the tornado (motes spiralling in + chunks thrown round), a fling =
	-- streaks along the throw, the end = the funnel bursts apart
	on("ctornado", function(id, char, start, dir, speed, life)
		start = v3(start) if not start then return end
		local d = v3(dir) or Vector3.new(0, 0, -1)
		local sp = tonumber(speed) or 10
		local L = math.clamp(tonumber(life) or 5, 0.5, 12)
		local t0 = os.clock()
		local gap = V.low() and 0.9 or (V.mobile and 0.8 or 0.55) -- phones: fewer, lighter beats (r9 budget trim)
		local k = 0
		beats(math.floor(L / gap), gap, function()
			local p = start + d * sp * (os.clock() - t0)
			if not near(p, 130) then return end
			k += 1
			V.vortex(p + UP * 3, C(200, 230, 245), 4.5, 0.45, { n = V.mobile and 4 or 6, pop = false })
			if not V.low() and (not V.mobile or k % 2 == 1) then V.debris(p + UP * 1.5, C(150, 135, 110), 3, 0.4, { up = 18, out = 10 }) end
		end)
	end)
	on("ctornadoFling", function(id, model, pos, dir)
		pos = v3(pos) if not pos or not near(pos) then return end
		local d = v3(dir) or UP
		V.rays(pos, WHITE, 1.2, { dir = d, spread = 20, n = 7 })
		V.ring(pos, 3.5, col(id), { normal = d, dur = 0.25 })
	end)
	on("ctornadoEnd", function(id, token, pos)
		pos = v3(pos) if not pos or not near(pos) then return end
		V.ring(pos + UP, 7, C(220, 240, 250), { dur = 0.4, thick = 0.4 })
		V.debris(pos + UP * 2, C(150, 135, 110), 5, 0.45)
	end)
	-- BOWLING BALL: STRIKE: a POW star, the "pins" (white shards) flying along the roll, confetti on a 2+ pin strike
	on("cbowlHit", function(id, model, pos, dir, pins)
		pos = v3(pos) if not pos or not near(pos) then return end
		local d = flat(dir) or UP
		V.pow(pos + UP, WHITE, 1.1, { points = 7 })
		V.shards(pos, C(245, 245, 250), 6, { dir = d, size = 0.8, dist = 8 })
		V.rays(pos, col(id), 1.1, { dir = d, spread = 30, n = 6 })
		shake(0.3, pos)
	end)
	on("cbowlEnd", function(id, token, pos, why, pins)
		pos = v3(pos) if not pos or not near(pos) then return end
		if (tonumber(pins) or 0) >= 2 then V.confetti(pos + UP * 4, 16) end
	end)
	-- KICK ME SIGN: a red BULLSEYE pulses around the marked player (two rings + a POW), a block = a shield dome
	on("ckickme", function(id, char, target, duration)
		local r = rootOf(target) if not r or not near(r.Position) then return end
		local red = C(230, 40, 40)
		V.ring(r.Position, 3, red, { normal = UP, dur = 0.35, thick = 0.4 })
		task.delay(0.12, function() V.ring(r.Position, 5, WHITE, { dur = 0.35, thick = 0.3 }) end)
		task.delay(0.24, function() V.ring(r.Position, 7, red, { dur = 0.35, thick = 0.4 }) end)
		local h = headOf(target)
		V.pow((h and h.Position or r.Position) + UP * 2, red, 0.7, { points = 6 })
	end)
	on("ckickmeBlock", function(id, char, target, pos)
		pos = v3(pos) or posOf(target) if pos and near(pos) then V.dome(pos, C(180, 230, 255), 1) end
	end)
	-- IRON ANCHOR: a heavy THUD: cracks round your feet, a low grey shock ring, dust
	on("canchor", function(id, char)
		local f = feetOf(char) if not f or not near(f) then return end
		V.cracks(f + UP * 0.1, 4.5, C(140, 150, 170), 6)
		V.ring(f, 6, C(120, 130, 150), { dur = 0.35, thick = 0.7 })
		V.dust(f, C(170, 165, 155), 0.9)
		shake(0.3, f, 16)
	end)
	-- LIFE BUOY: the save: a water SPLASH where you were pulled out (blue splat + bubbles), a red/white ring column where
	-- you land, and a confetti pop
	on("cbuoy", function(id, char)
		local r = rootOf(char) if not r or not near(r.Position) then return end
		V.ring(r.Position - Vector3.new(0, 1, 0), 2.8, C(255, 90, 70), { dur = 0.3, thick = 0.4 })
	end)
	on("cbuoySave", function(id, char, pos, target)
		pos, target = v3(pos), v3(target)
		if pos and near(pos) then
			V.splat(pos, C(80, 170, 255), 1.3, UP, { drops = 8 })
			V.bubbles(pos, C(150, 210, 255), 10, { size = 0.7, rise = 5 })
		end
		if target and near(target) then
			V.ringColumn(target - Vector3.new(0, 2.8, 0), C(255, 90, 70), 3, 6, { radius = 2.4 })
			V.ring(target - Vector3.new(0, 2.6, 0), 5, WHITE, { dur = 0.35 })
			task.delay(0.15, function() V.confetti(target + UP * 3, 10) end)
		end
	end)
	-- LASSO: the loop TIGHTENS round the caught player (a ring collapsing on them) + a whip crack of lines
	on("classo", function(id, char, target, dur)
		local r = rootOf(target) if not r or not near(r.Position) then return end
		if (tonumber(dur) or 0) <= 0 then
			V.collapse(r.Position, 6, C(230, 190, 120), { dur = 0.18, thick = 0.45 })
			task.delay(0.08, function() V.collapse(r.Position + UP * 0.8, 4.5, WHITE, { dur = 0.15, thick = 0.3 }) end)
			V.rays(r.Position, WHITE, 0.9, { n = 6 })
			V.pow(r.Position + UP * 3, C(255, 220, 120), 0.7, { points = 6 })
		end
	end)
	on("classoMiss", function(id, char, o, d, range)
		o = v3(o) local dd = v3(d)
		if o and dd and near(o) then V.dust(o + dd.Unit * math.clamp(tonumber(range) or 30, 4, 60), C(210, 190, 150), 0.5) end
	end)
	-- WRECKING BALL: IMPACT: a POW, metal debris + rock chunks along the swing, streaks, a hard shake near you
	on("cwreckHit", function(id, model, pos, dir)
		pos = v3(pos) if not pos or not near(pos) then return end
		local d = flat(dir) or UP
		V.pow(pos + UP, C(255, 220, 90), 1.5, { points = 9 })
		V.ring(pos, 5, WHITE, { normal = d, dur = 0.28, thick = 0.5 })
		V.debris(pos, C(110, 110, 120), 7, 0.9, { up = 24, out = 26 })
		V.shards(pos, C(200, 205, 215), 6, { dir = d, size = 1.1, dist = 9 })
		V.rays(pos, WHITE, 1.5, { dir = d, spread = 25, n = 8 })
		shake(0.45, pos, 22)
	end)
	-- GLUE BOTTLE: a gooey SPLAT where it lands (after its flight) + goo bubbles on anyone stuck
	on("cglue", function(id, char, from, spot, flight, radius)
		throwPop(id, char, from, spot)
		trailOn(cyl(Enum.Material.Glass), C(255, 240, 170), flight, 0.55)
		spot = v3(spot) if not spot then return end
		local R = math.clamp(tonumber(radius) or 6, 2, 14)
		task.delay(math.clamp(tonumber(flight) or 0.5, 0, 3), function()
			if not near(spot) then return end
			V.splat(spot + UP * 0.1, C(250, 235, 160), R / 4, UP, { drops = 8 })
			V.ring(spot, R, C(255, 245, 200), { dur = 0.3 })
		end)
	end)
	on("cglueStuck", function(id, model, pos)
		pos = v3(pos) or posOf(model) if not pos or not near(pos) then return end
		V.bubbles(pos - Vector3.new(0, 2, 0), C(250, 235, 160), 6, { size = 0.6, rise = 2 })
	end)
	-- STICKY BOMB: a red blink ring when it sticks to someone; the blast leaves a scorch mark + rays + chunks
	on("csticky", function(id, char, from, spot, flight) throwPop(id, char, from, spot) trailOn(named("CombatSticky"), C(255, 90, 80), flight, 0.6) end)
	on("cflash", function(id, char, from, spot, flight) throwPop(id, char, from, spot) trailOn(cyl(Enum.Material.Neon), WHITE, flight, 0.55) end)
	on("cpotato", function(id, char, model, fly, fuse, token)
		local r, t = rootOf(char), posOf(model)
		if r and t then throwPop(id, char, r.Position + UP * 1.5, t + UP) end
		if token ~= nil then spudFuse(token, model, (tonumber(fly) or 0) + (tonumber(fuse) or 0)) end
		trailOn(named("CombatPotato"), C(255, 170, 70), fly, 0.7)
	end)
	on("canvilMark", function(id, char, spot, radius, delay)
		trailOn(named("CombatAnvil"), C(230, 235, 245), math.clamp(tonumber(delay) or 0.85, 0.2, 2), 1.2)
	end)
	on("cstickyOn", function(id, token, model, pos)
		pos = v3(pos) or posOf(model) if not pos or not near(pos) then return end
		V.ring(pos, 2.5, C(255, 60, 60), { normal = UP, dur = 0.25 })
		V.pow(pos + UP * 2.5, C(255, 80, 80), 0.6, { points = 5 })
	end)
	on("cstickyEnd", function(id, token, pos, blew, radius)
		pos = v3(pos) if not pos or not blew or not near(pos) then return end
		local R = math.clamp(tonumber(radius) or 8, 3, 16)
		V.splat(pos - Vector3.new(0, 1, 0), C(40, 30, 30), R / 4, UP, { drops = 0 })
		V.rays(pos, C(255, 180, 80), 1.4, { n = 9 })
		V.debris(pos, C(90, 80, 75), 5, 0.5)
		shake(0.4, pos, R + 10)
	end)
	-- BUMPER POST: BOING: the post springs up with a ring column; a bounce off it = concentric pink rings + a POW
	on("cbumper", function(id, char, spot)
		spot = v3(spot) if not spot or not near(spot) then return end
		V.ringColumn(spot, col(id), 3, 5, { radius = 2 })
	end)
	on("cbumperHit", function(id, token, model, spot, ok)
		local p = posOf(model) or v3(spot) if not p or not near(p) or ok == false then return end
		local c = col(id)
		V.ring(p, 3, WHITE, { normal = UP, dur = 0.2, thick = 0.35 })
		task.delay(0.07, function() V.ring(p, 5, c, { dur = 0.25 }) end)
		V.pow(p + UP, c, 0.9, { points = 7 })
	end)
	-- BEAR TRAP: SNAP: steel jaws spike up round the foot, sparks fly, a white POW, a jolt for the trapped player
	on("ctrapSnap", function(id, token, model, spot)
		local f = feetOf(model) or v3(spot) if not f or not near(f) then return end
		V.spikes(f, C(200, 205, 215), 7, 1.6, { height = 2.4, max = 8 })
		V.sparks(f + UP, C(255, 230, 150), 12, UP, { speed = 30, spread = 50, size = 0.3 })
		V.pow(f + UP * 2.5, WHITE, 0.9, { points = 8 })
		if isMe(model) then shake(0.35, f) end
	end)
	-- THUNDER CLOUD: the STRIKE: a forked bolt out of the cloud (and a second thinner fork), a white flash, scorch cracks
	on("ccloudStrike", function(id, token, pos, radius, height)
		if token ~= nil then clouds[token] = nil end
		pos = v3(pos) if not pos or not near(pos, VIEW + 40) then return end
		local h = math.clamp(tonumber(height) or 14, 6, 40)
		local R = math.clamp(tonumber(radius) or 6, 2, 14)
		local yel = C(255, 240, 120)
		V.bolt(pos + UP * h, pos, yel, { segs = 8, width = 0.5, jag = 1.6 })
		task.delay(0.05, function()
			local off = Vector3.new((math.random() - 0.5) * R, 0, (math.random() - 0.5) * R)
			V.bolt(pos + UP * h, pos + off, WHITE, { segs = 6, width = 0.25 })
		end)
		V.flash(pos + UP, C(240, 245, 255), 1.4)
		V.cracks(pos + UP * 0.1, R, yel, 7)
		shake(0.4, pos, R + 14)
	end)
	-- THUNDER CLOUD telegraph: the last ~0.6 s before the strike, the cloud CRACKLES (thin white sparks jumping inside it +
	-- falling sparks) so everyone under it can read "it's about to hit". Follows the cloud's hunted position (ccloudPos).
	on("ccloud", function(id, char, spot, height, form, hunt, radius, token)
		spot = v3(spot) if not spot or token == nil then return end
		local h = math.clamp(tonumber(height) or 11, 4, 40)
		local tStrike = (tonumber(form) or 0.5) + (tonumber(hunt) or 2.4)
		local rec = { pos = spot, h = h }
		clouds[token] = rec
		for _, dt in ipairs({ 0.6, 0.32 }) do
			task.delay(math.max(0, tStrike - dt), function()
				if clouds[token] ~= rec or not near(rec.pos) then return end
				local top = rec.pos + UP * rec.h
				local a = top + Vector3.new((math.random() - 0.5) * 4, -0.5, (math.random() - 0.5) * 4)
				local b = top + Vector3.new((math.random() - 0.5) * 4, -1.8, (math.random() - 0.5) * 4)
				count("crackle")
				V.bolt(a, b, WHITE, { segs = 4, width = 0.15, jag = 0.8 })
				V.sparks(top - UP * 1.5, C(255, 245, 160), 6, -UP, { speed = 14, spread = 30, size = 0.2 })
			end)
		end
		task.delay(tStrike + 1, function() if clouds[token] == rec then clouds[token] = nil end end)
	end)
	on("ccloudPos", function(id, token, pos) local rec = clouds[token] pos = v3(pos) if rec and pos then rec.pos = pos end end)

	-- BLOCKED (a shield / parry stopped a new combat item): the same force-field dome + hex chips the old items show on a block
	local function blocked(id, char, model, pos)
		pos = v3(pos) or posOf(model)
		if pos and near(pos) then V.dome(pos, C(180, 230, 255), 1) count("block") end
	end
	for _, k in ipairs({ "classoBlock", "cbolaBlock", "cgrabBlock", "cpotatoBlock" }) do on(k, blocked) end
	-- TORNADO catch: the caught player spins: dizzy stars + a ring whipping round them
	on("ctornadoCatch", function(id, model, token, spinTime)
		local h = headOf(model)
		local r = rootOf(model)
		if not r or not near(r.Position) then return end
		if h then V.dizzy(h, C(220, 240, 255), math.clamp(tonumber(spinTime) or 1, 0.4, 2.5)) end
		V.ring(r.Position, 3.2, WHITE, { dur = 0.3, thick = 0.3 })
	end)
	-- ARMED: a Bear Trap / Trip Wire glints once when it arms (readable: "this is live now"); the wire flashes end to end
	on("ctrap", function(id, char, spot, arm)
		spot = v3(spot) if not spot then return end
		task.delay(math.clamp(tonumber(arm) or 0.6, 0, 3), function()
			if near(spot) then V.flash(spot + UP * 0.5, C(255, 240, 200), 0.4) V.ring(spot + UP * 0.2, 2.2, C(255, 220, 120), { dur = 0.25, thick = 0.2 }) count("armed") end
		end)
	end)
	on("cwire", function(id, char, a, b, arm)
		a, b = v3(a), v3(b) if not a or not b then return end
		task.delay(math.clamp(tonumber(arm) or 0.6, 0, 3), function()
			if near((a + b) / 2) then V.beam(a + UP * 0.6, b + UP * 0.6, C(255, 240, 200), 0.18, 0.2) count("armed") end
		end)
	end)
	-- WIND-UP CHOMPER: it's wound up and set down: a little spring of sparkles + a ring as it starts walking
	on("cchomp", function(id, char, pos)
		pos = v3(pos) if not pos or not near(pos) then return end
		V.ring(pos, 2.4, col(id), { dur = 0.25 })
		V.sparks(pos + UP, C(255, 230, 150), 6, UP, { speed = 14, size = 0.22 })
	end)

	-- SMOKE BOMB: a ninja POOF ring low on the ground + sparks (nothing opaque: the cloud itself is the item's own look)
	on("csmoke", function(id, char, spot, radius)
		spot = v3(spot) if not spot or not near(spot) then return end
		local R = math.clamp(tonumber(radius) or 10, 3, 20)
		V.ring(spot + UP * 0.2, R, WHITE, { dur = 0.4, thick = 0.4 })
		V.collapse(spot + UP * 1.2, R * 0.6, C(150, 150, 170), { dur = 0.14, thick = 0.3 })
		V.rays(spot + UP * 0.8, C(220, 220, 235), 1.1, { dir = UP, spread = 85, n = 8 })
		V.sparks(spot + UP, C(200, 200, 210), 8, UP, { speed = 18, spread = 80, size = 0.25 })
	end)
	-- BOLA: the cords WRAP: two small rings whip round the caught player's legs + metal chips
	on("cbola", function(id, char, model, fly)
		local fl = math.clamp(tonumber(fly) or 0.3, 0, 2)
		trailOn(named("CombatBola"), C(230, 190, 120), fl, 0.5)
		task.delay(fl, function()
			local f = feetOf(model) if not f or not near(f) then return end
			V.collapse(f + UP * 1, 4.5, C(240, 200, 120), { dur = 0.16, thick = 0.4 })
			task.delay(0.06, function() V.collapse(f + UP * 1.8, 4, C(170, 120, 70), { dur = 0.16, thick = 0.4 }) end)
			V.shards(f + UP, C(160, 160, 170), 5, { size = 0.5, dist = 4 })
			V.pow(f + UP * 3.5, C(255, 220, 120), 0.7, { points = 6 })
		end)
	end)
	-- FRYING PAN: a gold GLINT on the pan as the parry window opens (an upright ring + a sparkle star)
	on("cpan", function(id, char)
		local r = rootOf(char) if not r or not near(r.Position) then return end
		local d = flat(r.CFrame.LookVector) or Vector3.new(0, 0, -1)
		V.ring(r.Position + d * 2, 3.4, GOLD, { normal = d, dur = 0.3, thick = 0.4 })
		task.delay(0.06, function() V.ring(r.Position + d * 2.4, 2.2, WHITE, { normal = d, dur = 0.22, thick = 0.25 }) end)
		V.pow(r.Position + d * 2 + UP, C(255, 235, 140), 0.75, { points = 4 })
	end)
	-- FLASH BOMB: a starburst of white rays + a sharp ring (the blinding itself is the item's own screen effect)
	on("cflashPop", function(id, token, pos, radius)
		pos = v3(pos) if not pos or not near(pos) then return end
		local R = math.clamp(tonumber(radius) or 12, 3, 24)
		V.rays(pos, WHITE, 1.6, { n = 10 })
		V.ring(pos, R * 0.7, WHITE, { dur = 0.3, thick = 0.4 })
		V.collapse(pos, 3, C(255, 250, 200), { dur = 0.1 })
	end)
	-- GRABBY HAND: a POW on the grab; the throw = streaks + a trail on the thrown player
	on("cgrab", function(id, char, model)
		local p = posOf(model) if not p or not near(p) then return end
		V.pow(p + UP, col(id), 0.8, { points = 6 })
		V.collapse(p, 3.5, WHITE, { dur = 0.15 })
	end)
	on("cgrabEnd", function(id, model, thrown, dir)
		local p = posOf(model) if not p or not thrown or not near(p) then return end
		local d = v3(dir) or UP
		V.rays(p, WHITE, 1.1, { dir = -d, spread = 18, n = 6 })
		Boost.rootTrail(model, col(id), 0.9, 1.4)
	end)
	-- SPUD BOMB: every pass = a hot spark hop; the BOOM = a scorch, potato chunks flying, a POW and a hard shake
	on("cpotatoPass", function(id, token, from, to, left)
		if token ~= nil then spudFuse(token, to, left) end
		local a, b = posOf(from), posOf(to)
		if b and near(b) then V.sparks(b + UP * 2, C(255, 160, 60), 8, UP, { speed = 16, size = 0.25 }) end
		if a and b and near(b) then V.beam(a + UP, b + UP, C(255, 190, 90), 0.2, 0.15) end
	end)
	on("cpotatoEnd", function(id, token, why, model, pos)
		if token ~= nil then spuds[token] = nil end
		if why ~= "boom" then return end
		pos = v3(pos) or posOf(model) if not pos or not near(pos) then return end
		V.splat(pos - Vector3.new(0, 2.8, 0), C(50, 35, 25), 1.4, UP, { drops = 0 })
		V.debris(pos, C(200, 160, 90), 7, 0.6, { up = 30, out = 16 })
		V.pow(pos + UP * 1.5, C(255, 200, 80), 1.2, { points = 9 })
		shake(0.5, pos, 24)
	end)
	-- WIND-UP CHOMPER: CHOMP: a ring of teeth (white spikes) snaps up round the bitten player + a POW
	on("cchompEnd", function(id, token, pos, why, model)
		pos = v3(pos) if not pos or not near(pos) then return end
		if why == "chomp" then
			local f = feetOf(model) or pos
			V.spikes(f, WHITE, 6, 1.5, { height = 2, max = 7 })
			V.pow(f + UP * 3, C(255, 100, 100), 0.9, { points = 7 })
		elseif why == "fell" then
			V.splat(pos, C(80, 170, 255), 0.9, UP, { drops = 6 })
		else
			V.debris(pos, C(200, 60, 60), 4, 0.4)
		end
	end)
	-- CACTUS SUIT: green spikes burst out all round you as you put it on; a prick = green needles + a small POW
	on("ccactus", function(id, char)
		local f = feetOf(char) if not f or not near(f) then return end
		V.spikes(f, C(90, 190, 80), V.mobile and 5 or 7, 2.2, { height = 3, max = V.mobile and 5 or 8 })
	end)
	on("ccactusPrick", function(id, char, model, pos)
		pos = v3(pos) or posOf(model) if not pos or not near(pos) then return end
		local r = posOf(char)
		local d = r and (pos - r).Magnitude > 0.1 and (pos - r).Unit or nil
		V.shards(pos, C(110, 210, 90), V.mobile and 3 or 5, { dir = d, size = 0.5, dist = 4 })
		V.pow(pos + UP, C(160, 240, 120), 0.6, { points = 6 })
	end)
	-- TRIP WIRE: TWANG: a slash along the wire + dizzy stars on whoever tripped
	on("ctripped", function(id, token, model, pos, dir)
		pos = v3(pos) or posOf(model) if not pos or not near(pos) then return end
		local d = flat(dir) or Vector3.new(0, 0, -1)
		V.slash(pos - Vector3.new(0, 1.5, 0), d, WHITE, 0.8, { roll = 0, arc = 120 })
		V.pow(pos + UP * 1.5, C(255, 230, 120), 0.7, { points = 6 })
		local h = headOf(model)
		if h then V.dizzy(h, C(255, 230, 100), 1) end
		task.delay(0.35, function() V.dust(pos + d * 3 - Vector3.new(0, 2.6, 0), C(215, 205, 190), 0.7) end) -- the faceplant
	end)
	on("cwireEnd", function(id, token, snapped)
		-- a snapped wire has no position in the event; nothing extra
	end)
	-- SNOW PLOW: a snow spray trail on the plow; every shove throws snow chunks + a white ring; a heave = a snow dust cloud
	on("cplow", function(id, char, time)
		local r = rootOf(char) if not r or not near(r.Position) then return end
		Boost.rootTrail(char, C(235, 245, 255), math.clamp(tonumber(time) or 2, 0.4, 5), 1.6)
	end)
	on("cplowShove", function(id, char, model, pos)
		pos = v3(pos) or posOf(model) if not pos or not near(pos) then return end
		local r = posOf(char)
		local d = r and flat(pos - r) or nil
		V.debris(pos, C(240, 248, 255), 6, 0.5, { up = 20, out = 14 })
		V.rays(pos, WHITE, 1, { dir = d, spread = 30, n = 6 })
	end)
	on("cplowEnd", function(id, char, heaved)
		if not heaved then return end
		local r = rootOf(char) if not r or not near(r.Position) then return end
		local d = flat(r.CFrame.LookVector) or Vector3.new(0, 0, -1)
		V.dust(r.Position + d * 4 - Vector3.new(0, 2.8, 0), C(240, 248, 255), 1.1)
	end)
	return N
end
