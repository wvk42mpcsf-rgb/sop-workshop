-- R340 / R345 performance pass (codex/perf-pass; Claude's Playtest and Performance Checklist 2026-10-23): a
-- 90 s, 4-player seeded brawl on the fake server that pins the budgets the harness CAN check, so a regression
-- fails check.sh instead of a playtest. No wall-clock timing here (that would flake): CPU numbers come from the
-- profiler tests/runtime/perf/brawl.luau, and FPS / real memory need Studio or a device.
--   * network: per-player receive < 60 KB/s and send < 10 KB/s (the checklist), plus a tighter regression guard
--     (receive < 6 KB/s, about 6x today's ~1 KB/s payload estimate; Roblox's per-packet overhead comes on top)
--   * leaks: workspace instances, signal connections, per-fighter tables and queued tasks stay bounded across
--     KOs and respawns; every fighter-keyed server table is emptied when its fighter goes.
local Boot = require("./harness/Boot")
local roblox = require("@lune/roblox")

local CFrame = roblox.CFrame

local v = Boot.v
local PLAYERS = 4
local SECONDS = 90
local HEROES = { "Shield", "Ember", "Stone", "Prism" }
local MAX_GRANTS = 8 -- MoveGuard's grant cap per fighter
local HISTORY = 64 -- Fighter's HISTORY_SAMPLES ring

local cases = {}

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
		return 4
	elseif t == "table" and d < 4 then
		local n = 1
		for _, x in value do
			n += sizeOf(x, d + 1)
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

local function liveConnections(world): number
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
	return total
end

cases["perf: a 90 s 4-player brawl stays inside the network budget and leaks nothing across KOs"] = function(world)
	local s = Boot.server(world)
	local rng = world.globals.Random.new(345)
	local players = {}
	for i = 1, PLAYERS do
		local angle = (i - 1) / PLAYERS * math.pi * 2
		local pos = v(math.cos(angle) * 3, 3, math.sin(angle) * 3)
		players[i] = Boot.player(s, `B{i}`, 4500 + i, HEROES[i], pos, -pos.Unit, 0.08)
	end
	local function aimAt(i: number): any
		local me = s.Registry.fromPlayer(players[i])
		local best, bestD = nil, math.huge
		for j = 1, PLAYERS do
			local other = s.Registry.fromPlayer(players[j])
			if me and j ~= i and other and other.model.Parent then
				local d = (other.root.Position - me.root.Position).Magnitude
				if d < bestD then
					best, bestD = other, d
				end
			end
		end
		if not me or not best then
			return v(0, 0, -1)
		end
		local off = best.root.Position - me.root.Position
		off = v(off.X, 0, off.Z)
		return if off.Magnitude > 1e-3 then off.Unit else v(0, 0, -1)
	end

	table.clear(world.sent) -- join traffic is not fight traffic
	local workspaceStart = #world.workspace:GetDescendants()
	local connectionsStart = liveConnections(world)
	local sendBytes, recvBytes, kos = 0, 0, 0
	local maxWalk, maxQueued, maxWorkspace = 0, 0, 0
	local seen: { [any]: boolean } = {} -- every fighter that ever existed (respawns make new ones)
	local nextAct = {}
	for i = 1, PLAYERS do
		nextAct[i] = { m1 = rng:NextNumber(0, 0.3), skill = rng:NextNumber(1, 3), dash = rng:NextNumber(0.5, 2.5) }
	end
	local function intent(event: string, player: any, data: any)
		sendBytes += sizeOf(data) + 2
		world.client(event, player, data)
	end

	local start = world.now
	local frame = 0
	while world.now - start < SECONDS do
		local t = world.now - start
		for i = 1, PLAYERS do
			local f = s.Registry.fromPlayer(players[i])
			if f and f.model.Parent and not f.state.ko then
				seen[f] = true
				local a = nextAct[i]
				if t >= a.m1 then
					intent("UseMove", players[i], { Slot = 0, Aim = aimAt(i), Jump = rng:NextNumber() < 0.15 })
					a.m1 = t + rng:NextNumber(0.12, 0.3)
				end
				if t >= a.skill then
					intent("UseMove", players[i], { Slot = rng:NextInteger(1, 4), Aim = aimAt(i), Jump = false })
					a.skill = t + rng:NextNumber(1.5, 4)
				end
				if t >= a.dash then
					intent("Dash", players[i], { Direction = rng:NextInteger(0, 3), Aim = aimAt(i) })
					a.dash = t + rng:NextNumber(1.5, 3)
				end
			end
		end
		world.advance(1 / 60)
		frame += 1
		for _, p in world.sent do
			recvBytes += fanout(p.to) * (sizeOf(p.data) + 2)
			if p.event == "KoFeed" then
				kos += 1
			end
		end
		table.clear(world.sent)
		maxQueued = math.max(maxQueued, #world.queue)
		if frame % 60 == 0 then
			for i = 1, PLAYERS do -- keep the fight together (the sanctioned placement path)
				local f = s.Registry.fromPlayer(players[i])
				if f and f.model.Parent then
					local p = f.root.Position
					if v(p.X, 0, p.Z).Magnitude > 8 or p.Y < -5 then
						local angle = (i - 1) / PLAYERS * math.pi * 2
						local at = v(math.cos(angle) * 3, 3, math.sin(angle) * 3)
						s.CombatService.placeFighter(f, CFrame.lookAt(at, v(0, 3, 0)))
					end
				end
			end
			maxWorkspace = math.max(maxWorkspace, #world.workspace:GetDescendants())
			for _, f in s.Registry.all() do
				maxWalk = math.max(maxWalk, #f.walkLog)
				assert(#f.allowances <= MAX_GRANTS, `allowances capped at {MAX_GRANTS} ({#f.allowances})`)
				assert(f.history.count <= HISTORY and #f.history.times <= HISTORY, "history ring stays bounded")
			end
		end
	end
	world.assertClean("perf brawl")

	-- The fight was a real one: KOs and respawns happened, so the cleanup paths were exercised.
	assert(kos >= 1, `at least one KO in {SECONDS} s (got {kos})`)
	local respawned = 0
	for _ in seen do
		respawned += 1
	end
	assert(respawned > PLAYERS, `respawns made new fighters ({respawned} seen)`)

	-- Network (payload estimate; checklist send < 10, receive < 60 KB/s per player).
	local recvPerPlayer = recvBytes / SECONDS / 1024 / PLAYERS
	local sendPerPlayer = sendBytes / SECONDS / 1024 / PLAYERS
	assert(recvPerPlayer < 60, `checklist: receive {recvPerPlayer} KB/s per player < 60`)
	assert(sendPerPlayer < 10, `checklist: send {sendPerPlayer} KB/s per player < 10`)
	assert(recvPerPlayer < 6, `regression guard: receive {recvPerPlayer} KB/s per player < 6 (today ~1)`)
	assert(sendPerPlayer < 1, `regression guard: send {sendPerPlayer} KB/s per player < 1 (today ~0.08)`)

	-- Leaks: nothing grows with fight length.
	assert(maxWorkspace <= workspaceStart + 40, `workspace instances bounded ({workspaceStart} -> peak {maxWorkspace})`)
	assert(
		#world.workspace:GetDescendants() <= workspaceStart + 16,
		`workspace back near start after the fight ({workspaceStart} -> {#world.workspace:GetDescendants()})`
	)
	local connectionsEnd = liveConnections(world)
	assert(
		connectionsEnd <= connectionsStart + 4,
		`live signal connections flat ({connectionsStart} -> {connectionsEnd})`
	)
	assert(maxWalk <= 64, `walkLog keeps ~3 s per fighter (peak {maxWalk})`)
	assert(maxQueued <= 16 * PLAYERS, `queued tasks bounded (peak {maxQueued})`)
	assert(#s.Registry.all() <= PLAYERS, `one fighter per player at most ({#s.Registry.all()})`)
	-- Old fighters are gone from the registry (respawns replace, never stack).
	local live: { [any]: boolean } = {}
	for _, f in s.Registry.all() do
		live[f] = true
	end
	local dead = 0
	for f in seen do
		if not live[f] then
			dead += 1
			assert(s.Registry.fromModel(f.model) ~= f, "a replaced fighter left the registry")
		end
	end
	assert(dead >= 1, "some fighters were replaced")
end

return cases
