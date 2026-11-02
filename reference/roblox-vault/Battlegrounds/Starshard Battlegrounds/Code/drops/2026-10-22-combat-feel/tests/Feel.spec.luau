--!strict
local expect = require("./lib/expect")
local Logic = require("../shared/FeelLogic")
local Config = require("../shared/ConfigFeel").Feel
local cases = {}
cases["shake falloff is full near and zero far"] = function()
	expect.equal(Logic.shakeFalloff(20, 20, 120), 1)
	expect.equal(Logic.shakeFalloff(120, 20, 120), 0)
	expect.equal(Logic.shakeFalloff(70, 20, 120), 0.5)
end
cases["hit stop scales with damage and caps at ender"] = function()
	local light = Logic.hitStopForDamage(1, 0, false, Config)
	local heavy = Logic.hitStopForDamage(20, 0, false, Config)
	local ender = Logic.hitStopForDamage(100, 0, true, Config)
	expect.truthy(heavy > light)
	expect.equal(ender, Config.HitStopEnder)
end
cases["debris budget follows quality tier"] = function()
	expect.equal(Logic.debrisBudget("Low", Config), 0)
	expect.equal(Logic.debrisBudget("Medium", Config), 6)
	expect.equal(Logic.debrisBudget("High", Config), 12)
end
cases["Rubblefist M1 chain uses 40, 90, and 140 ms hit-stop tiers"] = function()
	expect.equal(Logic.rubblefistM1HitStop(1, Config), 0.04)
	expect.equal(Logic.rubblefistM1HitStop(2, Config), 0.04)
	expect.equal(Logic.rubblefistM1HitStop(3, Config), 0.09)
	expect.equal(Logic.rubblefistM1HitStop(4, Config), 0.14)
end
return cases
