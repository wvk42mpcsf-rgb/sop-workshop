-- Harness smoke checks: the real services boot, a player joins through the real path, and time moves.
local Boot = require("./harness/Boot")

local cases = {}

cases["services boot and a player spawns as a fighter"] = function(world)
	local s = Boot.server(world)
	local player, fighter = Boot.player(s, "Ava", 1001, nil, Boot.v(0, 3, 0))
	assert(fighter.player == player, "fighter owns the player")
	assert(#world.sentOf("Profile", player) >= 1, "profile sent")
	assert(#world.sentOf("FighterState", player) >= 1, "HUD state synced")
end

return cases
