-- Author: Lead Dev's Codex. Real server path in the existing runtime harness; UNRUN on PC.
local Boot = require("./harness/Boot")
local forward = Boot.v(0, 0, -1)
local cases = {}
local function setup(world)
	local s = Boot.server(world)
	s.Config.OwnerAck.Enabled = true
	local player, fighter = Boot.player(s, "ProtocolFixture", 1001, nil, Boot.v(0, 3, 0), forward)
	return s, player, fighter
end
local function send(world, player, fighter, id, aim)
	world.client(
		"UseMove",
		player,
		{ Slot = 0, Aim = aim or forward, Jump = false, RequestId = id, Rig = fighter.model }
	)
end

cases["R430 server: accept owner-only once; reject busy; discard duplicate request"] = function(world)
	local s, player, fighter = setup(world)
	send(world, player, fighter, 1)
	local packets = world.sentOf("MoveResult", player)
	assert(#packets == 1 and packets[1].Ok and packets[1].RequestId == 1)
	assert(packets[1].Sequence == 1 and packets[1].Rig == fighter.model)
	assert(packets[1].Move == fighter.hero.m1.chain[1].id and packets[1].Chain == 2)
	assert(packets[1].BusyAt > world.workspace:GetServerTimeNow())
	assert(#world.sentOf("MoveResult") == 1, "only the owner gets the reliable result")
	send(world, player, fighter, 1)
	assert(#world.sentOf("MoveResult", player) == 1, "duplicate request neither runs nor replies")
	send(world, player, fighter, 2)
	packets = world.sentOf("MoveResult", player)
	assert(#packets == 2 and not packets[2].Ok and packets[2].RequestId == 2)
	assert(packets[2].Sequence == 1, "refusal does not allocate an action sequence")
end
cases["R430 server: foreign rig never starts or acknowledges an attack"] = function(world)
	local _, player, fighter = setup(world)
	local foreign = world.makeRig()
	world.client("UseMove", player, { Slot = 0, Aim = forward, Jump = false, RequestId = 1, Rig = foreign })
	assert(#world.sentOf("MoveResult", player) == 0)
	assert(fighter.state.chainIndex == 1)
end
cases["R430 server: rejected flood consumes existing action bucket; replies stay bounded"] = function(world)
	local _, player, fighter = setup(world)
	for id = 1, 100 do
		send(world, player, fighter, id, Boot.v(0, 0, 0))
	end
	local replies = world.sentOf("MoveResult", player)
	assert(#replies > 0 and #replies < 100, "no unlimited reflection of rejected traffic")
	for _, r in replies do
		assert(not r.Ok and r.Sequence == 0)
	end
	assert(fighter.state.chainIndex == 1)
end
cases["R430 server: AI request needs no client id and preserves observer MoveFx"] = function(world)
	local s = setup(world)
	local dummy = Boot.dummy(s, "Stone", Boot.v(0, 3, -4), forward)
	assert(s.CombatService.requestMove(dummy, 0, forward, false))
	assert(dummy.state.chainIndex == 2)
	assert(#world.sentOf("MoveResult") == 0)
	local fx = world.sentOf("MoveFx")
	assert(#fx > 0 and fx[#fx].Fighter == dummy.model)
end
return cases
