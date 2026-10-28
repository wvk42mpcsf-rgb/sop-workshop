-- R050 Hexcharge: chip state is server-only. Caps, expiry, the arm delay and one hit per fighter per press.
local Charges = require("../src/shared/Logic/Charges")
local expect = require("./lib/expect")

local cases = {}

cases["chips are capped per owner (oldest dropped)"] = function()
	local owner = Charges.new()
	for i = 1, Charges.MAX + 3 do
		Charges.add(owner, nil, i, 0, 0, 10)
	end
	expect.equal(Charges.live(owner, 10), Charges.MAX)
	expect.equal(owner.list[1].x, 4, "oldest three dropped")
end

cases["chips expire after their lifetime"] = function()
	local owner = Charges.new()
	Charges.add(owner, "v1", 0, 0, 0, 10)
	expect.equal(Charges.live(owner, 10 + Charges.LIFETIME - 0.01), 1)
	expect.equal(Charges.live(owner, 10 + Charges.LIFETIME + 0.01), 0)
	expect.equal(#Charges.detonate(owner, 10 + Charges.LIFETIME + 0.5), 0, "expired chips never fire")
end

cases["a fresh chip can't detonate the same instant (arm delay)"] = function()
	local owner = Charges.new()
	Charges.add(owner, nil, 0, 0, 0, 10)
	expect.equal(#Charges.detonate(owner, 10.05), 0, "not armed yet")
	expect.equal(Charges.live(owner, 10.05), 1, "kept for later")
	expect.equal(#Charges.detonate(owner, 10 + Charges.ARM_DELAY), 1)
	expect.equal(Charges.live(owner, 10.5), 0, "detonated chips are gone")
end

cases["detonation fires only once per chip"] = function()
	local owner = Charges.new()
	Charges.add(owner, "v1", 0, 0, 0, 10)
	expect.equal(#Charges.detonate(owner, 11), 1)
	expect.equal(#Charges.detonate(owner, 11.1), 0, "second press finds nothing")
end

cases["each fighter takes one detonation hit however many chips"] = function()
	local ids = Charges.victimsOnce({ { "a", "b" }, { "a" }, { "c", "a", "b" } })
	expect.equal(#ids, 3)
end

cases["NaN positions are refused"] = function()
	local owner = Charges.new()
	Charges.add(owner, nil, 0 / 0, 0, 0, 10)
	expect.equal(Charges.live(owner, 10), 0)
end

cases["chips stuck to a fighter who is gone are dropped (respawn, R067)"] = function()
	local owner = Charges.new()
	Charges.add(owner, "7", 0, 3, 0, 0)
	Charges.add(owner, nil, 1, 0, 1, 0)
	Charges.add(owner, "8", 2, 3, 2, 0)
	expect.equal(Charges.dropVictim(owner, "7"), 1)
	expect.equal(Charges.live(owner, 1), 2)
	for _, charge in Charges.detonate(owner, 1) do
		expect.truthy(charge.victim ~= "7", "the dropped chip never detonates")
	end
end

return cases
