-- codex/perf-pass (R340 / R345): a 3-minute 4-player brawl on the fake server (tests/runtime/harness), run with
--   lune run tests/runtime/perf/brawl.luau [seconds] [players]
-- Measures what Lune can: server CPU per frame and per hit (REAL os.clock around the fake frame; Lune's Luau VM
-- without Roblox's engine, so treat ms as an ESTIMATE of script cost only), remote packets and estimated bytes
-- per second (Blink batches per frame; sizes are a schema estimate), and growth of server-side tables, queued
-- tasks, workspace instances and the Lua heap over the fight (the leak check). Client FPS, phone FPS and real
-- server memory need Studio / a device (Claude's checklist).
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local World = require("../harness/World")
local Boot = require("../harness/Boot")
local Inst = require("../harness/Instance")

local Vector3 = roblox.Vector3
local CFrame = roblox.CFrame

local SECONDS = tonumber(process.args[1]) or 180
local PLAYERS = tonumber(process.args[2]) or 4
local REACH = process.args[3] == "reach" -- slow: walks every reachable table each sample
local HEROES = { "Shield", "Ember", "Stone", "Prism", "Tenfold", "Talonix", "Ferrovane", "Hexcharge" }

local world = World.new()
local s = Boot.server(world)

-- Count hits and time CombatService.applyHit (every caller goes through the table field).
local hitCount, hitTime = 0, 0
local realApply = s.CombatService.applyHit
s.CombatService.applyHit = function(...)
	local t0 = os.clock()
	local a, b, c = realApply(...)
	hitTime += os.clock() - t0
	hitCount += 1
	return a, b, c
end

-- Inclusive time per module function, for calls that go through a module table (cross-module calls; a module's
-- calls to its own locals are inside its caller's time). Workspace spatial queries are the harness's Lua geometry,
-- not Roblox's engine, so they are listed separately and are NOT a game cost estimate.
local prof: { [string]: { n: number, t: number } } = {}
local function wrapModule(label: string, mod: any)
	if table.isfrozen(mod) then
		return
	end
	for name, fn in mod do
		if type(fn) == "function" and not (label == "CombatService" and name == "applyHit") then
			local key = `{label}.{name}`
			mod[name] = function(...)
				local t0 = os.clock()
				local r = table.pack(fn(...))
				local e = prof[key] or { n = 0, t = 0 }
				e.n += 1
				e.t += os.clock() - t0
				prof[key] = e
				return table.unpack(r, 1, r.n)
			end
		end
	end
end
for _, label in { "Hitboxes", "Projectiles", "Fighter", "Registry", "FighterState", "MoveLookup" } do
	wrapModule(label, s[label])
end
for _, label in { "HeroService", "DataService" } do
	wrapModule(label, s[label])
end
wrapModule("Behaviors", world.require("ServerScriptService.Server.Heroes.Behaviors"))
wrapModule("ServerFx", world.require("ServerScriptService.Server.Combat.ServerFx"))
wrapModule("Ragdoll", world.require("ServerScriptService.Server.Combat.Ragdoll"))

local fighters, players = {}, {}
for i = 1, PLAYERS do
	local angle = (i - 1) / PLAYERS * math.pi * 2
	local pos = Vector3.new(math.cos(angle) * 3, 3, math.sin(angle) * 3)
	local hero = HEROES[(i - 1) % #HEROES + 1]
	local owned = s.HeroRegistry.byId[hero] ~= nil
	local player, fighter = Boot.player(s, `P{i}`, 2000 + i, if owned then hero else nil, pos, -pos.Unit, 0.08)
	players[i], fighters[i] = player, fighter
end

local function aimAt(i: number): any
	local me = s.Registry.fromPlayer(players[i])
	if not me then
		return Vector3.new(0, 0, -1)
	end
	local best, bestD = nil, math.huge
	for j = 1, PLAYERS do
		local other = s.Registry.fromPlayer(players[j])
		if j ~= i and other and other.model.Parent then
			local d = (other.root.Position - me.root.Position).Magnitude
			if d < bestD then
				best, bestD = other, d
			end
		end
	end
	if not best then
		return Vector3.new(0, 0, -1)
	end
	local off = best.root.Position - me.root.Position
	off = Vector3.new(off.X, 0, off.Z)
	return if off.Magnitude > 1e-3 then off.Unit else Vector3.new(0, 0, -1)
end

-- Keep the brawl together: anyone farther than 8 studs from the center walks (is placed) back in, like players
-- chasing each other. Done through CombatService.placeFighter, the sanctioned path.
local function regroup()
	for i = 1, PLAYERS do
		local f = s.Registry.fromPlayer(players[i])
		if f and f.model.Parent then
			local p = f.root.Position
			if Vector3.new(p.X, 0, p.Z).Magnitude > 8 or p.Y < -5 then
				local angle = (i - 1) / PLAYERS * math.pi * 2
				local at = Vector3.new(math.cos(angle) * 3, 3, math.sin(angle) * 3)
				s.CombatService.placeFighter(f, CFrame.lookAt(at, Vector3.new(0, 3, 0)))
			end
		end
	end
end

-- ───────── sizes (schema estimate, bytes) ─────────
local function sizeOf(value: any, depth: number?): number
	local d = depth or 0
	local t = typeof(value)
	if t == "number" then
		return 4
	elseif t == "boolean" then
		return 1
	elseif t == "string" then
		return #value + 2
	elseif t == "Vector3" then
		return 12
	elseif t == "CFrame" then
		return 24
	elseif t == "Instance" or (t == "table" and value.ClassName ~= nil) then
		return 4 -- Blink sends an instance as a reference slot
	elseif t == "table" and d < 4 then
		local n = 1
		for _, v in value do
			n += sizeOf(v, d + 1)
		end
		return n
	end
	return 1
end

local function fanout(to: any): number
	if to == "all" then
		return PLAYERS
	elseif type(to) == "table" and to.except ~= nil then
		return PLAYERS - 1
	elseif type(to) == "table" and to.ClassName == nil then
		return #to
	end
	return 1
end

-- ───────── leak probes ─────────
local function countDescendants(root: any): number
	return #root:GetDescendants()
end

-- Live (still Connected) signal connections across every instance in the DataModel, plus RunService.Heartbeat
-- on its own: a steady climb means something connects per hit / per spawn and never disconnects.
local function liveConnections(): (number, number)
	local total = 0
	local function count(inst: any)
		local data = rawget(inst, "__")
		if data and data.signals then
			for _, signal in data.signals do
				for _, c in signal.handlers do
					if c.Connected then
						total += 1
					end
				end
			end
		end
	end
	count(world.game)
	for _, d in world.game:GetDescendants() do
		count(d)
	end
	local hb = 0
	for _, c in Inst.signalOf(world.game:GetService("RunService"), "Heartbeat").handlers do
		if c.Connected then
			hb += 1
		end
	end
	return total, hb
end

local function serverTables(): { [string]: number }
	local allow, walk, hist, follow = 0, 0, 0, 0
	for _, f in s.Registry.all() do
		allow += #f.allowances
		walk += #f.walkLog
		local h = f.history
		hist += if type(h) == "table" and h.times then #h.times else 0
		for _ in f.state.followUps do
			follow += 1
		end
	end
	local conns, hb = liveConnections()
	return {
		connections = conns,
		heartbeatConns = hb,
		fighters = #s.Registry.all(),
		allowances = allow,
		walkLog = walk,
		history = hist,
		followUps = follow,
		queuedTasks = #world.queue,
	}
end

-- Reachable table entries from a root (visited-set walk; Instances are counted but not entered, so game state
-- and the harness's own instance store are measured apart). A root that climbs fight-long is retained growth.
local function reach(root: any, enterInstances: boolean?): number
	local seen = {}
	local n = 0
	local stack = { root }
	while #stack > 0 do
		local v = table.remove(stack)
		if type(v) == "table" and not seen[v] then
			seen[v] = true
			if enterInstances or not Inst.isInstance(v) then
				for k, x in v do
					n += 1
					if type(k) == "table" then
						table.insert(stack, k)
					end
					if type(x) == "table" then
						table.insert(stack, x)
					end
				end
			end
		end
	end
	return n
end
local function reachReport(): string
	local parts = {}
	local fighterN = 0
	for _, f in s.Registry.all() do
		fighterN += reach(f)
	end
	table.insert(parts, `fighters={fighterN}`)
	for _, label in { "CombatService", "Hitboxes", "Projectiles", "DataService", "HeroService", "MonetizationService" } do
		table.insert(parts, `{label}={reach(s[label])}`)
	end
	table.insert(parts, `world={reach(world, true)}`)
	return table.concat(parts, " ")
end

-- ───────── the brawl ─────────
local rng = world.globals.Random.new(340)
local FRAME = 1 / 60
local frameTimes = {}
local packets: { [string]: number } = {}
local bytes: { [string]: number } = {}
local inPackets, inBytes = 0, 0
local samples = {}
local nextAct = {}
for i = 1, PLAYERS do
	nextAct[i] = { m1 = rng:NextNumber(0, 0.3), skill = rng:NextNumber(1, 3), dash = rng:NextNumber(0.5, 2.5) }
end
local function intent(event: string, player: any, data: any)
	inPackets += 1
	inBytes += sizeOf(data)
	world.client(event, player, data)
end

local function tally()
	for _, p in world.sent do
		local n = fanout(p.to)
		packets[p.event] = (packets[p.event] or 0) + n
		bytes[p.event] = (bytes[p.event] or 0) + n * (sizeOf(p.data) + 2)
	end
	table.clear(world.sent)
end

tally() -- drop join traffic
local function wsNames(): { [string]: number }
	local m = {}
	for _, d in world.workspace:GetDescendants() do
		local k = `{d.ClassName}:{d.Name}@{d.Parent and d.Parent.Name or "?"}`
		m[k] = (m[k] or 0) + 1
	end
	return m
end
local namesStart = wsNames()
local heapStart = collectgarbage("count")
local startT = world.now
local surged = false
local hitsAtStart = hitCount
hitTime = 0
local hitsCounted = 0

while world.now - startT < SECONDS do
	local t = world.now - startT
	for i = 1, PLAYERS do
		local player = players[i]
		local f = s.Registry.fromPlayer(player)
		if f and f.model.Parent and not f.state.ko then
			local a = nextAct[i]
			if t >= a.m1 then
				intent("UseMove", player, { Slot = 0, Aim = aimAt(i), Jump = rng:NextNumber() < 0.15 })
				a.m1 = t + rng:NextNumber(0.12, 0.3) -- mashing (faster than the chain allows)
			end
			if t >= a.skill then
				intent("UseMove", player, { Slot = rng:NextInteger(1, 4), Aim = aimAt(i), Jump = false })
				a.skill = t + rng:NextNumber(1.5, 4)
			end
			if t >= a.dash then
				intent("Dash", player, { Direction = rng:NextInteger(0, 3), Aim = aimAt(i) })
				a.dash = t + rng:NextNumber(1.5, 3)
			end
			if rng:NextNumber() < 0.004 then
				intent("SetBlock", player, { Down = true })
				world.globals.task.delay(0.4, function()
					world.client("SetBlock", player, { Down = false })
				end)
			end
			if f.state.evasive and f.state.evasive >= s.Config.Evasive.Max and f.state.stunUntil > world.now then
				intent("BreakFree", player, {})
			end
		end
	end
	if not surged and t > 60 then
		local f = s.Registry.fromPlayer(players[1])
		if f then
			f.state.surge = s.Config.Surge.Max -- one Surge, as in the checklist (Studio: StarshardDev.SetSurge)
			intent("ActivateSurge", players[1], {})
			surged = true
		end
	end
	local t0 = os.clock()
	world.advance(FRAME)
	table.insert(frameTimes, os.clock() - t0)
	hitsCounted = hitCount - hitsAtStart
	if #frameTimes % 60 == 0 then
		regroup()
		tally()
	end
	if #frameTimes % (60 * 15) == 0 then
		local row = serverTables()
		row.t = math.floor(t + 0.5)
		row.workspace = countDescendants(world.workspace)
		row.heapKB = math.floor(collectgarbage("count"))
		table.insert(samples, row)
		if REACH then
			print(`  reach t={row.t}: {reachReport()}`)
		end
	end
end
tally()

-- ───────── report ─────────
table.sort(frameTimes)
local sum = 0
for _, x in frameTimes do
	sum += x
end
local function pct(p: number): number
	return frameTimes[math.max(1, math.ceil(#frameTimes * p))] * 1000
end
local over = 0
for _, x in frameTimes do
	if x > FRAME then
		over += 1
	end
end
print(`brawl: {PLAYERS} players, {SECONDS} s simulated, {#frameTimes} frames, errors {#world.errors}`)
print(
	string.format(
		"server frame ms (Lune estimate): mean %.3f  p50 %.3f  p99 %.3f  max %.3f  frames>16.67ms %d",
		sum / #frameTimes * 1000,
		pct(0.5),
		pct(0.99),
		frameTimes[#frameTimes] * 1000,
		over
	)
)
print(
	string.format(
		"est. heartbeat if the script were the only cost: %.1f",
		math.min(60, 1 / math.max(pct(0.99) / 1000, FRAME))
	)
)
print(
	string.format(
		"hits: %d (%.1f/s), applyHit mean %.3f ms",
		hitsCounted,
		hitsCounted / SECONDS,
		if hitsCounted > 0 then hitTime / hitsCounted * 1000 else 0
	)
)
local totalP, totalB = 0, 0
local names = {}
for name in packets do
	table.insert(names, name)
end
table.sort(names, function(a, b)
	return bytes[a] > bytes[b]
end)
print("server -> clients (all players summed; per player = / players):")
for _, name in names do
	totalP += packets[name]
	totalB += bytes[name]
	print(string.format("  %-20s %7.1f pkt/s  %7.2f KB/s", name, packets[name] / SECONDS, bytes[name] / SECONDS / 1024))
end
print(
	string.format(
		"  TOTAL %.1f pkt/s, %.2f KB/s; per player receive %.2f KB/s (payload estimate, + Roblox overhead)",
		totalP / SECONDS,
		totalB / SECONDS / 1024,
		totalB / SECONDS / 1024 / PLAYERS
	)
)
print(
	string.format(
		"clients -> server: %.1f pkt/s total, per player send %.3f KB/s",
		inPackets / SECONDS,
		inBytes / SECONDS / 1024 / PLAYERS
	)
)
print("growth samples (every 15 s):")
for _, r in samples do
	print(
		string.format(
			"  t=%4d fighters=%d workspace=%d allowances=%d walkLog=%d history=%d followUps=%d tasks=%d conns=%d hb=%d heapKB=%d",
			r.t,
			r.fighters,
			r.workspace,
			r.allowances,
			r.walkLog,
			r.history,
			r.followUps,
			r.queuedTasks,
			r.connections,
			r.heartbeatConns,
			r.heapKB
		)
	)
end
print(string.format("heap start %d KB", math.floor(heapStart)))
local profKeys = {}
for k in prof do
	table.insert(profKeys, k)
end
table.sort(profKeys, function(a, b)
	return prof[a].t > prof[b].t
end)
print("top module functions by inclusive time (ms per simulated second, calls per second):")
for i = 1, math.min(16, #profKeys) do
	local e = prof[profKeys[i]]
	print(
		string.format(
			"  %-40s %7.3f ms/s  %7.1f calls/s  %.3f ms/call",
			profKeys[i],
			e.t * 1000 / SECONDS,
			e.n / SECONDS,
			e.t * 1000 / e.n
		)
	)
end
local namesEnd = wsNames()
for k, n in namesEnd do
	if n ~= (namesStart[k] or 0) then
		print(`  instance delta {k}: {namesStart[k] or 0} -> {n}`)
	end
end
for k, n in namesStart do
	if namesEnd[k] == nil then
		print(`  instance delta {k}: {n} -> 0`)
	end
end
for i, e in world.errors do
	if i <= 3 then
		print("ERROR", e)
	end
end
