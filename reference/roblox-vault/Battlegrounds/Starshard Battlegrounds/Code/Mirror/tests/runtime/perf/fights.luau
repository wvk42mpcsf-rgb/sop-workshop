-- codex/fx-cull (R355 read #2): 8 separate 1v1 fights on a 16-player fake server, before / after relevance culling.
--   lune run tests/runtime/perf/fights.luau [seconds] [spacing] [mode]
--   mode "after" (default) = this branch (HitFx / MoveFx / WallPin FireList to nearby players)
--   mode "before"          = the same run with those three sent FireAll again (the perf-pass behaviour)
-- Fights sit on a 3 x 3 grid without the centre, `spacing` studs apart (default 150, i.e. spread over the map; the
-- plaza-to-district distance is ~195). Same seed in both modes, and culling never changes the server's combat, so
-- both runs fight the same fight. Reports server -> client packets / KB/s (schema estimate, like brawl.luau) and
-- per-client "effects played": every HitFx / MoveFx / WallPin each client receives, run through the client
-- backstop (FxRelevance.decide) with a modelled camera (12.5 studs behind the fighter, looking at the opponent,
-- on-screen = within 50 deg horizontally). Desktop and phone radii are reported separately. Claim caps / Reduced
-- Effects cut further on real clients; they are not modelled here.
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local World = require("../harness/World")
local Boot = require("../harness/Boot")
local FxRelevance = require("../../../src/shared/Logic/FxRelevance")

local Vector3 = roblox.Vector3
local CFrame = roblox.CFrame

local SECONDS = tonumber(process.args[1]) or 60
local SPACING = tonumber(process.args[2]) or 150
local MODE = process.args[3] or "after"
local PLAYERS = 16
local HEROES = { "Shield", "Ember", "Stone", "Prism", "Tenfold", "Talonix", "Ferrovane", "Hexcharge" }
local CULLED = { HitFx = true, MoveFx = true, WallPin = true }

local world = World.new()
local s = Boot.server(world)
local relevance = s.Config.Vfx.Relevance

if MODE == "before" then
	local Net = world.require("ServerScriptService.Server.Net")
	for name in CULLED do
		local event = Net[name]
		event.FireList = function(_list, data)
			event.FireAll(data)
		end
	end
end

local SPOTS = {}
for gx = -1, 1 do
	for gz = -1, 1 do
		if gx ~= 0 or gz ~= 0 then
			table.insert(SPOTS, Vector3.new(gx * SPACING, 3, gz * SPACING))
		end
	end
end
assert(#SPOTS == 8)

local players, fightOf = {}, {}
for i = 1, PLAYERS do
	local fight = (i - 1) // 2 + 1
	local side = if i % 2 == 1 then -1 else 1
	local spot = SPOTS[fight]
	local pos = spot + Vector3.new(side * 2, 0, 0)
	local hero = HEROES[(i - 1) % #HEROES + 1]
	local owned = s.HeroRegistry.byId[hero] ~= nil
	local player = Boot.player(s, `P{i}`, 3000 + i, if owned then hero else nil, pos, Vector3.new(-side, 0, 0), 0.08)
	players[i], fightOf[i] = player, fight
end
local function partner(i: number): number
	return if i % 2 == 1 then i + 1 else i - 1
end

local function aimAt(i: number): any
	local me = s.Registry.fromPlayer(players[i])
	local other = s.Registry.fromPlayer(players[partner(i)])
	if not me or not other then
		return Vector3.new(0, 0, -1)
	end
	local off = other.root.Position - me.root.Position
	off = Vector3.new(off.X, 0, off.Z)
	return if off.Magnitude > 1e-3 then off.Unit else Vector3.new(0, 0, -1)
end

local function regroup()
	for i = 1, PLAYERS do
		local f = s.Registry.fromPlayer(players[i])
		if f and f.model.Parent then
			local spot = SPOTS[fightOf[i]]
			local p = f.root.Position
			if Vector3.new(p.X - spot.X, 0, p.Z - spot.Z).Magnitude > 8 or p.Y < -5 then
				local side = if i % 2 == 1 then -1 else 1
				local at = spot + Vector3.new(side * 2, 0, 0)
				s.CombatService.placeFighter(f, CFrame.lookAt(at, spot))
			end
		end
	end
end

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
		for _, v in value do
			n += sizeOf(v, d + 1)
		end
		return n
	end
	return 1
end

local function recipients(to: any): { any }
	if to == "all" then
		return players
	elseif type(to) == "table" and to.except ~= nil then
		local out = {}
		for _, p in players do
			if p ~= to.except then
				table.insert(out, p)
			end
		end
		return out
	elseif type(to) == "table" and to.ClassName == nil then
		return to
	end
	return { to }
end

local indexOf = {}
for i, p in players do
	indexOf[p] = i
end

-- Modelled camera for player i at send time: 12.5 studs behind the fighter (away from the opponent), 4 up.
local function camera(i: number): (any, any)
	local f = s.Registry.fromPlayer(players[i])
	if not f then
		return nil, nil
	end
	local look = aimAt(i)
	local at = f.root.Position - look * 12.5 + Vector3.new(0, 4, 0)
	return at, look
end
local HALF_FOV = math.rad(50)

local function effectPosition(p: any): any?
	local d = p.data
	if p.event == "HitFx" then
		return d.Position
	elseif p.event == "WallPin" then
		return d.Point
	elseif p.event == "MoveFx" then
		local m = d.Fighter
		local root = m and m:FindFirstChild("HumanoidRootPart")
		return if root then root.Position else nil
	end
	return nil
end
local function involvedIn(p: any, i: number): boolean
	local mine = s.Registry.fromPlayer(players[i])
	if not mine then
		return false
	end
	local d = p.data
	return d.Fighter == mine.model or d.Victim == mine.model or d.Attacker == mine.model
end

local packets, bytes = {}, {}
local received = { HitFx = 0, MoveFx = 0, WallPin = 0 }
local played = {
	desktop = { full = 0, audio = 0, skip = 0 },
	phone = { full = 0, audio = 0, skip = 0 },
}
local sentOnce = { HitFx = 0, MoveFx = 0, WallPin = 0 }
local function tally()
	for _, p in world.sent do
		local list = recipients(p.to)
		local n = #list
		packets[p.event] = (packets[p.event] or 0) + n
		bytes[p.event] = (bytes[p.event] or 0) + n * (sizeOf(p.data) + 2)
		if CULLED[p.event] then
			sentOnce[p.event] += 1
			local pos = effectPosition(p)
			for _, who in list do
				local i = indexOf[who]
				if i then
					received[p.event] += 1
					local camAt, look = camera(i)
					local involved = involvedIn(p, i)
					local onScreen, distance = false, math.huge
					if camAt and pos then
						local off = pos - camAt
						distance = off.Magnitude
						local flat = Vector3.new(off.X, 0, off.Z)
						onScreen = flat.Magnitude > 1e-3
							and math.acos(math.clamp(flat.Unit:Dot(look), -1, 1)) <= HALF_FOV
					end
					for kind, isPhone in { desktop = false, phone = true } do
						local radius = FxRelevance.clientRadius(isPhone, "High", relevance)
						local decision = if MODE == "before"
							then "full" -- perf-pass clients play every packet they receive
							else FxRelevance.decide(involved, onScreen, distance, radius, relevance)
						played[kind][decision] += 1
					end
				end
			end
		end
	end
	table.clear(world.sent)
end
tally()

local rng = world.globals.Random.new(355)
local FRAME = 1 / 60
local nextAct = {}
for i = 1, PLAYERS do
	nextAct[i] = { m1 = rng:NextNumber(0, 0.3), skill = rng:NextNumber(1, 3), dash = rng:NextNumber(0.5, 2.5) }
end
local startT = world.now
local frames = 0
local clock0 = os.clock()
while world.now - startT < SECONDS do
	local t = world.now - startT
	for i = 1, PLAYERS do
		local player = players[i]
		local f = s.Registry.fromPlayer(player)
		if f and f.model.Parent and not f.state.ko then
			local a = nextAct[i]
			if t >= a.m1 then
				world.client("UseMove", player, { Slot = 0, Aim = aimAt(i), Jump = rng:NextNumber() < 0.15 })
				a.m1 = t + rng:NextNumber(0.12, 0.3)
			end
			if t >= a.skill then
				world.client("UseMove", player, { Slot = rng:NextInteger(1, 4), Aim = aimAt(i), Jump = false })
				a.skill = t + rng:NextNumber(1.5, 4)
			end
			if t >= a.dash then
				world.client("Dash", player, { Direction = rng:NextInteger(0, 3), Aim = aimAt(i) })
				a.dash = t + rng:NextNumber(1.5, 3)
			end
			if f.state.evasive and f.state.evasive >= s.Config.Evasive.Max and f.state.stunUntil > world.now then
				world.client("BreakFree", player, {})
			end
		end
	end
	world.advance(FRAME)
	frames += 1
	tally() -- every frame, so the modelled cameras sample where the fighters were when the packet went out
	if frames % 60 == 0 then
		regroup()
	end
end
tally()

print(
	string.format(
		"fights [%s]: 16 players, 8 fights %d studs apart, %d s simulated, errors %d, real %.1f s",
		MODE,
		SPACING,
		SECONDS,
		#world.errors,
		os.clock() - clock0
	)
)
local names = {}
for name in packets do
	table.insert(names, name)
end
table.sort(names, function(a, b)
	return bytes[a] > bytes[b]
end)
local total, culledTotal = 0, 0
for _, name in names do
	total += bytes[name]
	if CULLED[name] then
		culledTotal += bytes[name]
	end
	print(string.format("  %-20s %7.1f pkt/s  %7.2f KB/s", name, packets[name] / SECONDS, bytes[name] / SECONDS / 1024))
end
print(
	string.format(
		"  TOTAL %.2f KB/s (per player %.2f KB/s); HitFx+MoveFx+WallPin %.2f KB/s",
		total / SECONDS / 1024,
		total / SECONDS / 1024 / PLAYERS,
		culledTotal / SECONDS / 1024
	)
)
print(
	string.format(
		"  events sent (once each): HitFx %d, MoveFx %d, WallPin %d; deliveries: HitFx %d, MoveFx %d, WallPin %d",
		sentOnce.HitFx,
		sentOnce.MoveFx,
		sentOnce.WallPin,
		received.HitFx,
		received.MoveFx,
		received.WallPin
	)
)
for _, kind in { "desktop", "phone" } do
	local p = played[kind]
	print(
		string.format(
			"  effects played per %s client (avg over 16): full %.1f/s, audio-only %.1f/s, skipped %.1f/s",
			kind,
			p.full / PLAYERS / SECONDS,
			p.audio / PLAYERS / SECONDS,
			p.skip / PLAYERS / SECONDS
		)
	)
end
for i, e in world.errors do
	if i <= 3 then
		print("ERROR", e)
	end
end
