-- Author: Lead Dev's Codex. Runs under BOTH default and flag-on runners; owns a separate opt-in world.
local Harness = require("./harness/OwnerAckHarness")
local Boot = require("./harness/Boot")
local forward = Boot.v(0, 0, -1)
local cases = {}
local function fixture()
	local world = Harness.new()
	local s = Boot.server(world)
	assert(s.Config.OwnerAck.Enabled == true)
	local player, fighter = Boot.player(s, "OwnerAckFixture", 1001, nil, Boot.v(0, 3, 0), forward)
	return world, s, player, fighter
end
local function clean(world)
	assert(#world.errors == 0, table.concat(world.errors, "\n"))
end
cases["R434 flag-on adapter adds current rig and ids without mutating source"] = function()
	local world, _, player, fighter = fixture()
	local input = { Slot = 0, Aim = forward, Jump = false }
	world.client("UseMove", player, input)
	local replies = world.sentOf("MoveResult", player)
	assert(#replies == 1 and replies[1].Ok and replies[1].RequestId == 1)
	assert(replies[1].Rig == fighter.model and input.RequestId == nil and input.Rig == nil)
	world.client("UseMove", player, input)
	replies = world.sentOf("MoveResult", player)
	assert(#replies == 2 and replies[2].RequestId == 2 and not replies[2].Ok)
	assert(world.ownerAckInputs.adapted == 2)
	clean(world)
end
cases["R434 raw missing and partial identity controls are never silently repaired"] = function()
	local world, _, player, fighter = fixture()
	world.rawClient("UseMove", player, { Slot = 0, Aim = forward, Jump = false })
	world.client("UseMove", player, { Slot = 0, Aim = forward, Jump = false, RequestId = 1 })
	-- A foreign Rig is rejected before the missing RequestId reaches numeric comparison.
	-- Missing RequestId with a VALID rig is a decoder-invalid packet, not a supported handler input.
	world.client("UseMove", player, { Slot = 0, Aim = forward, Jump = false, Rig = world.makeRig() })
	assert(#world.sentOf("MoveResult", player) == 0 and fighter.state.chainIndex == 1)
	assert(world.ownerAckInputs.adapted == 0 and world.ownerAckInputs.explicit == 2)
	clean(world)
end
cases["R434 foreign and duplicate identities retain server rejection controls"] = function()
	local world, _, player, fighter = fixture()
	world.client("UseMove", player, { Slot = 0, Aim = forward, Jump = false, RequestId = 1, Rig = world.makeRig() })
	assert(#world.sentOf("MoveResult", player) == 0)
	local input = { Slot = 0, Aim = forward, Jump = false, RequestId = 2, Rig = fighter.model }
	world.client("UseMove", player, input)
	world.client("UseMove", player, input)
	assert(#world.sentOf("MoveResult", player) == 1)
	assert(world.ownerAckInputs.adapted == 0)
	clean(world)
end
cases["R434 explicit id high-water mark prevents auto request reuse"] = function()
	local world, _, player, fighter = fixture()
	world.client("UseMove", player, { Slot = 0, Aim = forward, Jump = false, RequestId = 25, Rig = fighter.model })
	world.client("UseMove", player, { Slot = 0, Aim = forward, Jump = false })
	local replies = world.sentOf("MoveResult", player)
	assert(#replies == 2 and replies[1].RequestId == 25 and replies[2].RequestId == 26)
	clean(world)
end
return cases
