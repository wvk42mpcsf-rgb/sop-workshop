-- R179 regression case for the picker-confirm branch's spawn initialization gate.
-- Add this file to tests/runtime and run it with the repo runtime scenario runner.
local Boot = require("./harness/Boot")

local v = Boot.v
local FORWARD = v(0, 0, -1)

local cases = {}

local function ack(world: any, player: any, requestId: number): any?
	for _, packet in world.sentOf("HeroSelected", player) do
		if packet.RequestId == requestId then
			return packet
		end
	end
	return nil
end

cases["R179: serialized picker spawn holds its gate through delayed rig initialization"] = function(world)
	local s = Boot.server(world)
	local player = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local props = rawget(player, "__").props
	local realLoad = props.LoadCharacterAsync
	local loads = 0
	local waitEntered: { [number]: boolean } = {}

	-- Keep the real harness character loading, but make each new rig omit its Humanoid temporarily.
	-- The first load waits longer than the second so an unprotected implementation completes them
	-- in inverse order, reproducing duplicate registration of a stale character.
	props.LoadCharacterAsync = function(self)
		loads += 1
		local index = loads
		realLoad(self)
		local rig = self.Character
		assert(rig, `load {index} did not set Character`)
		local humanoid = rig:FindFirstChildOfClass("Humanoid")
		assert(humanoid, `load {index} has no test Humanoid`)
		humanoid.Parent = nil
		rawget(rig, "__").props.WaitForChild = function(instance, name, _timeout)
			if name == "Humanoid" then
				waitEntered[index] = true
				world.task.wait(if index == 1 then 0.8 else 0.2)
				humanoid.Parent = rig
				return humanoid
			end
			return instance:FindFirstChild(name)
		end
	end

	local firstBefore = #world.sentOf("HeroSelected", player)
	world.client("SelectHero", player, { Hero = "Ember", RequestId = 61 })
	world.advance(0.1)
	assert(loads == 1 and waitEntered[1], "first pick reached delayed Humanoid initialization")

	-- A second owned selection must be rejected while the first rig is still initializing.
	world.client("SelectHero", player, { Hero = "Stone", RequestId = 62 })
	world.advance(0.1)
	local loadsDuringOverlap = loads

	-- Drain both gates before asserting, so the broken implementation is exercised in inverse completion order.
	world.advance(1.0)
	local first = ack(world, player, 61)
	local second = ack(world, player, 62)
	assert(loadsDuringOverlap == 1, `expected one load while initializing, got {loadsDuringOverlap}`)
	assert(first and first.Ok == true and first.Hero == "Ember", "first request is the only successful pick")
	assert(second and second.Ok == false and second.Hero == "Stone", "overlapping pick is refused")
	assert(#world.sentOf("HeroSelected", player) == firstBefore + 2, "exactly one answer per request")

	local data = s.DataService.get(player)
	assert(data and data.Equipped == "Ember", "profile remains aligned with the accepted request")
	local playerFighters = {}
	for _, fighter in s.Registry.all() do
		if fighter.player == player then
			table.insert(playerFighters, fighter)
		end
	end
	assert(#playerFighters == 1, `expected one registered fighter, got {#playerFighters}`)
	assert(playerFighters[1].model == player.Character, "no abandoned rig is registered")
	assert(playerFighters[1].hero.id == data.Equipped, "registered hero matches the equipped profile")

	local profiles = world.sentOf("Profile", player)
	assert(
		#profiles > 0 and profiles[#profiles].Equipped == data.Equipped,
		"latest profile packet matches accepted hero"
	)
	world.assertClean("delayed picker rig race")
end

return cases
