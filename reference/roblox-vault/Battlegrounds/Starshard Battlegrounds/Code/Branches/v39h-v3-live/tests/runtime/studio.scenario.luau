-- R133: Claude's first Studio playtest saw "4 M1 clicks from 4 studs did no damage to the Standing Dummy" with
-- synthetic clicks. These cases run the whole real server (Main.server boot: the real map, the real
-- DummyService Standing Dummy on its pad) and trace UseMove -> CombatService -> Hitboxes -> dummy damage the way
-- Studio would, to separate a real bug from a test-setup artefact.
local roblox = require("@lune/roblox")

local Map = require("../../src/shared/Data/Map")

local Vector3 = roblox.Vector3
local CFrame = roblox.CFrame

local cases = {}

local SOUTH = Vector3.new(0, 0, 1) -- the Standing Dummy faces north (-Z), so an attacker north of it looks south

local function boot(world: any): any
	world.require("ServerScriptService.Server.Main")
	world.advance(0.5)
	local s: any = { world = world }
	s.Registry = world.require("ServerScriptService.Server.Combat.Registry")
	s.CombatService = world.require("ServerScriptService.Server.Services.CombatService")
	s.Config = world.require("ReplicatedStorage.Shared.Config")
	s.main = world.game:GetService("ServerScriptService").Server.Main
	assert(s.main:GetAttribute("BootOk") == true, "boot failed")
	return s
end

local function standingDummy(s: any): any
	local pad = Map.dummyPads[1]
	assert(pad.mode == "Standing", "pad 1 is the Standing Dummy")
	for _, fighter in s.Registry.all() do
		if fighter.dummy == "Standing" then
			return fighter, pad
		end
	end
	error("the Standing Dummy was never registered")
end

local function join(s: any): (any, any)
	local world = s.world
	local player = world.addPlayer("Lead Dev", 2001)
	world.advance(0.2)
	local fighter = s.Registry.fromPlayer(player)
	assert(fighter, "player never became a fighter")
	return player, fighter
end

local function m1s(s: any, player: any, aim: any, count: number)
	for _ = 1, count do
		s.world.client("UseMove", player, { Slot = 0, Aim = aim, Jump = false })
		s.world.advance(0.36)
	end
end

cases["studio M1: placed 4 studs from the real Standing Dummy (PlaceFighter), 4 clicks deal 13 and show on its Humanoid"] = function(
	world
)
	local s = boot(world)
	local dummy, pad = standingDummy(s)
	local player, fighter = join(s)
	world.advance(s.Config.Fighter.SpawnProtection)
	local spot = Vector3.new(pad.x, 3, pad.z - 4)
	local placed = world.game
		:GetService("ServerStorage").StarshardDev.PlaceFighter
		:Invoke(player, CFrame.lookAt(spot, spot + SOUTH))
	assert(placed == true, "Studio PlaceFighter hook refused")
	world.advance(0.3)
	local before = dummy.state.hp
	m1s(s, player, SOUTH, 4)
	assert(math.abs((before - dummy.state.hp) - 13) < 1e-6, `4 M1s dealt {before - dummy.state.hp}, want 13`)
	world.advance(0.1)
	assert(dummy.humanoid.Health < 100, "the dummy's Humanoid health bar never moved")
	assert((fighter.root.Position - spot).Magnitude < 1, "the guard moved a legally placed attacker")
	-- Training dummies heal to full after ~4 s alone: a health check long after the clicks reads 100/100.
	world.advance(9)
	assert(dummy.state.hp == 100, "the Standing Dummy heals when left alone")
	world.assertClean("studio M1")
end

cases["studio M1: walking up to the Standing Dummy legally, then 4 clicks, also lands"] = function(world)
	local s = boot(world)
	local dummy, pad = standingDummy(s)
	local player, fighter = join(s)
	local from = fighter.root.Position
	local target = Vector3.new(pad.x, from.Y, pad.z - 4)
	local speed = fighter.hero.walkSpeed * 0.95
	local walking = true
	table.insert(world.preStep, function(dt)
		if not walking then
			return
		end
		local position = fighter.root.Position
		local offset = Vector3.new(target.X - position.X, 0, target.Z - position.Z)
		if offset.Magnitude < speed * dt then
			walking = false
			fighter.model:PivotTo(CFrame.lookAt(target, target + SOUTH))
		else
			local nextPosition = position + offset.Unit * speed * dt
			fighter.model:PivotTo(CFrame.lookAt(nextPosition, nextPosition + offset.Unit))
		end
	end)
	world.advance((target - from).Magnitude / speed + 1)
	assert(not walking, "never arrived")
	assert(fighter.strikes == 0, "an honest walk drew guard strikes")
	local before = dummy.state.hp
	m1s(s, player, SOUTH, 4)
	assert(math.abs((before - dummy.state.hp) - 13) < 1e-6, `4 M1s dealt {before - dummy.state.hp}, want 13`)
	world.assertClean("walk + M1")
end

-- What the playtest most likely did: moved the character with a raw PivotTo (command bar / tool). To the
-- server that is a teleport it did not grant: hits keep coming from the last legal spot, and the guard puts the
-- character back after MaxStrikes samples. Working as designed (R080); use StarshardDev.PlaceFighter instead.
cases["studio M1: a raw PivotTo next to the dummy is an ungranted teleport, so those clicks miss (by design)"] = function(
	world
)
	local s = boot(world)
	local dummy, pad = standingDummy(s)
	local player, fighter = join(s)
	world.advance(s.Config.Fighter.SpawnProtection)
	local home = fighter.root.Position
	local spot = Vector3.new(pad.x, 3, pad.z - 4)
	fighter.model:PivotTo(CFrame.lookAt(spot, spot + SOUTH))
	local before = dummy.state.hp
	m1s(s, player, SOUTH, 4)
	assert(dummy.state.hp == before, `an ungranted teleport landed hits ({before - dummy.state.hp} damage)`)
	assert((fighter.root.Position - home).Magnitude < 1, "the guard did not put the character back")
	world.assertClean("raw pivot")
end

-- Aim is the CAMERA's flat look (Controllers/Input.aim), not the character's facing. A camera left looking
-- elsewhere (e.g. after a scripted move that doesn't turn the camera) sends the box the other way. The box is
-- wide (5 studs + the 2.6-stud target radius), so a target 4 studs to the SIDE is still hit; behind is not.
cases["studio M1: aim is the camera look; aimed away from the dummy, the box misses"] = function(world)
	local s = boot(world)
	local dummy, pad = standingDummy(s)
	local player = join(s)
	world.advance(s.Config.Fighter.SpawnProtection)
	local spot = Vector3.new(pad.x, 3, pad.z - 4)
	world.game:GetService("ServerStorage").StarshardDev.PlaceFighter:Invoke(player, CFrame.lookAt(spot, spot + SOUTH))
	world.advance(0.3)
	local before = dummy.state.hp
	m1s(s, player, Vector3.new(0, 0, -1), 3)
	assert(dummy.state.hp == before, "an aim away from the dummy still hit")
	world.assertClean("aim")
end

-- R133 UI: the dummy pad labels covered the Training Grove entrance sign from the spawn. graphics-r1: they are now a
-- small placard per pad (SurfaceGui, MaxDistance <= 60) at the pad's edge: no floating BillboardGui over the dummy's
-- own Humanoid name tag.
cases["studio UI: dummy pad labels are small placards, not billboards over the dummy"] = function(world)
	boot(world)
	local grove = world.workspace.StarshardCity.Grove
	local labels = 0
	for _, item in grove:GetDescendants() do
		assert(item.ClassName ~= "BillboardGui", `a billboard is back in the Grove: {item:GetFullName()}`)
		if
			item.ClassName == "SurfaceGui"
			and item.Parent
			and string.match(item.Parent.Name, "^DummyPad_%d+_Placard$")
		then
			labels += 1
			assert(item.MaxDistance > 0 and item.MaxDistance <= 60, `a pad label draws out to {item.MaxDistance} studs`)
			local placard = item.Parent :: any
			assert(placard.Size.X <= 8 and placard.Size.Y <= 2, "a pad placard is larger than its pad")
			assert(placard.CanCollide == false and placard.CanQuery == false, "a pad placard blocks movement or hits")
		end
	end
	assert(labels == #Map.dummyPads, `found {labels} pad labels`)
	world.assertClean("pad labels")
end

-- R133: StreamingEnabled is on, so a spawn asks the client to stream the spawn area first.
cases["studio spawn: the server requests streaming around the spawn point before placing the character"] = function(
	world
)
	local s = boot(world)
	local _, fighter = join(s)
	local requests = world.streamRequests or {}
	assert(#requests >= 1, "no RequestStreamAroundAsync before the spawn")
	local first = Map.firstSpawn
	assert((requests[1].position - Vector3.new(first.x, first.y, first.z)).Magnitude < 1e-3, "streamed the wrong spot")
	assert((fighter.root.Position - requests[1].position).Magnitude < 4, "spawned away from the streamed spot")
end

return cases
