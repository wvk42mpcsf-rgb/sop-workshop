local Harness = require("./ServerHarness")
local cases = {}
cases["same hero PLAY gets a correlated success without respawning"] = function()
	local h = Harness.new()
	h.request("Shield", 11)
	assert(h.last().Accepted and h.last().RequestId == 11 and h.last().Hero == "Shield")
	assert(h.spawnCount == 0)
end
cases["owned hero swap acknowledges only after spawn returns"] = function()
	local h = Harness.new()
	h.spawnHook = function()
		assert(#h.replies == 0, "ack sent before spawn")
	end
	h.request("Ember", 12)
	assert(h.last().Accepted and h.last().RequestId == 12 and h.data.Equipped == "Ember")
	assert(h.spawnCount == 1)
end
cases["unowned hero rejection cannot change equipment"] = function()
	local h = Harness.new()
	h.request("Talonix", 13)
	assert(not h.last().Accepted and h.last().Hero == "Talonix" and h.last().RequestId == 13)
	assert(h.data.Equipped == "Shield" and h.spawnCount == 0)
end
cases["invalid hero rejection cannot change equipment"] = function()
	local h = Harness.new()
	h.request("NoSuchHero", 14)
	assert(not h.last().Accepted and h.data.Equipped == "Shield")
end
cases["combat lock stays enforced and receives a negative acknowledgement"] = function()
	local h = Harness.new()
	h.fighter.state.phase = "Attacking"
	h.request("Ember", 15)
	assert(not h.last().Accepted and h.data.Equipped == "Shield" and h.spawnCount == 0)
end
cases["same equipped hero remains a no-op during combat"] = function()
	local h = Harness.new()
	h.fighter.state.phase = "Attacking"
	h.request("Shield", 16)
	assert(h.last().Accepted and h.spawnCount == 0)
end
cases["KO choice is confirmed for the next respawn without bypassing KO"] = function()
	local h = Harness.new()
	h.fighter.state.ko = true
	h.request("Ember", 17)
	assert(h.last().Accepted and h.data.Equipped == "Ember" and h.spawnCount == 0)
	assert(h.fighter.state.ko)
end
cases["failed spawn is never reported as success"] = function()
	local h = Harness.new()
	h.spawnOk = false
	h.request("Ember", 18)
	assert(not h.last().Accepted and #h.notices == 1)
end
cases["actual LoadCharacterAsync failure returns false and releases spawning gate"] = function()
	local h = Harness.new()
	h.failActualLoad()
	h.request("Ember", 19)
	assert(not h.last().Accepted)
	h.request("Ember", 20)
	assert(not h.last().Accepted and h.last().RequestId == 20)
	assert(h.notices[2].Text == "Hero could not load. Please try Play again.", "spawning gate was not released")
end
cases["rate-limited requests do not bypass the budget or amplify replies"] = function()
	local h = Harness.new()
	for id = 1, 20 do
		h.request("Shield", id)
	end
	assert(#h.replies == 3 and h.last().RequestId == 3)
end
cases["missing profile produces failure after an initialized session"] = function()
	local h = Harness.new()
	h.noData = true
	h.request("Ember", 21)
	assert(not h.last().Accepted and h.spawnCount == 0)
end
cases["departed player receives no late acknowledgement"] = function()
	local h = Harness.new()
	h.spawnHook = function()
		h.leave()
	end
	h.request("Ember", 22)
	assert(#h.replies == 0)
end
return cases
