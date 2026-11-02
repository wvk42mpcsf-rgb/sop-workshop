-- codex/fx-cull (R355 Performance Hotspot Read #2, obsidian pro): 16 players in 8 separate 1v1 fights spread over
-- the map. HitFx / MoveFx / WallPin reach the two fighters of each fight and players within
-- Config.Vfx.Relevance.ServerRadius, never the far side of the map; KO feed / Poof / Surge / projectiles stay FireAll.
-- Combat itself is untouched (the same hits land), only who receives the cosmetic packets.
local Boot = require("./harness/Boot")
local roblox = require("@lune/roblox")

local CFrame = roblox.CFrame
local v = Boot.v
local SPACING = 150
local HEROES = { "Shield", "Ember", "Stone", "Prism" }

local cases = {}

local function setup(world: any)
	local s = Boot.server(world)
	local spots = {}
	for gx = -1, 1 do
		for gz = -1, 1 do
			if gx ~= 0 or gz ~= 0 then
				table.insert(spots, v(gx * SPACING, 3, gz * SPACING))
			end
		end
	end
	local players, fighters = {}, {}
	for i = 1, 16 do
		local spot = spots[(i - 1) // 2 + 1]
		local side = if i % 2 == 1 then -1 else 1
		local hero = HEROES[(i - 1) % #HEROES + 1]
		players[i], fighters[i] = Boot.player(s, `F{i}`, 4000 + i, hero, spot + v(side * 2, 0, 0), v(-side, 0, 0), 0.05)
	end
	return s, players, fighters, spots
end

local function within(a: any, b: any, r: number): boolean
	return (a - b).Magnitude <= r
end

cases["fx-cull: 8 fights, 16 players: each HitFx / MoveFx goes to its fighters and nearby players only"] = function(
	world
)
	local s, players, fighters = setup(world)
	local radius = s.Config.Vfx.Relevance.ServerRadius
	table.clear(world.sent)
	for _ = 1, 40 do
		for i = 1, 16 do
			local other = fighters[if i % 2 == 1 then i + 1 else i - 1]
			local off = other.root.Position - fighters[i].root.Position
			local aim = v(off.X, 0, off.Z)
			Boot.useMove(s, players[i], 0, if aim.Magnitude > 1e-3 then aim.Unit else v(0, 0, -1))
		end
		world.advance(0.25)
	end
	local hits, moves, farSkipped = 0, 0, 0
	for _, p in world.sent do
		if p.event == "HitFx" or p.event == "MoveFx" or p.event == "WallPin" then
			assert(type(p.to) == "table" and p.to.except == nil and p.to.ClassName == nil, `{p.event} is a FireList`)
			local origin = if p.event == "HitFx"
				then p.data.Position
				elseif p.event == "WallPin" then p.data.Point
				else p.data.Fighter:FindFirstChild("HumanoidRootPart").Position
			local set = {}
			for _, who in p.to do
				set[who] = true
			end
			for i = 1, 16 do
				local f = s.Registry.fromPlayer(players[i])
				local mine = f and (p.data.Fighter == f.model or p.data.Victim == f.model or p.data.Attacker == f.model)
				if mine then
					assert(set[players[i]], `{p.event}: involved F{i} always receives it`)
				elseif f and not within(f.root.Position, origin, radius) then
					assert(not set[players[i]], `{p.event}: F{i} is beyond {radius} studs and must not receive it`)
					farSkipped += 1
				end
			end
			if p.event == "HitFx" then
				hits += 1
			elseif p.event == "MoveFx" then
				moves += 1
			end
		end
	end
	assert(hits >= 40, `the fights landed hits ({hits})`)
	assert(moves >= 100, `the fights started moves ({moves})`)
	assert(farSkipped > hits, `far players were culled ({farSkipped})`)
	assert(#world.errors == 0, `no errors: {world.errors[1]}`)
end

cases["fx-cull: a far player's own hit still reaches them, and server-wide events stay FireAll"] = function(world)
	local s, players, fighters = setup(world)
	table.clear(world.sent)
	-- KO one fighter (the server's own path): the KO feed and the Poof go to everyone.
	local victim = fighters[1]
	local move = { id = "TestHit", kind = "Melee", duration = 0.2, hits = {} }
	for _ = 1, 30 do
		if victim.state.ko then
			break
		end
		s.CombatService.applyHit(
			fighters[2],
			victim,
			{ at = 0, damage = 30, stun = 0.2 },
			move,
			fighters[2].root.Position,
			false
		)
		world.advance(0.7)
	end
	assert(victim.state.ko, "the victim was knocked out")
	world.advance(s.Config.Fighter.KoRagdollTime + 0.2)
	local ko, hit = {}, {}
	for _, p in world.sent do -- (world.sentOf returns payloads; the recipients are on the packet)
		if p.event == "KoFeed" then
			table.insert(ko, p)
		elseif p.event == "HitFx" then
			table.insert(hit, p)
		end
	end
	assert(#ko >= 1 and ko[1].to == "all", "KoFeed is FireAll")
	assert(#hit >= 1, "the hit went out")
	local to = hit[1].to
	assert(table.find(to, players[1]) and table.find(to, players[2]), "both fighters get their own hit")
	-- F16 sits on the far corner (diagonal ~424 studs away): culled.
	assert(table.find(to, players[16]) == nil, "the far corner never hears about it")
end

return cases
