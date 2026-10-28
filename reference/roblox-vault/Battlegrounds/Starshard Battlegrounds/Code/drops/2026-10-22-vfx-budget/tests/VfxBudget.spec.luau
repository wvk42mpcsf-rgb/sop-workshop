--!strict
local expect = require("./lib/expect")
local Logic = require("../shared/VfxBudgetLogic")
local cases = {}

cases["phone highlight pool stays within the 8 to 12 target"] = function()
	expect.equal(Logic.highlightCap(2, false), 8)
	expect.equal(Logic.highlightCap(5, false), 10)
	expect.equal(Logic.highlightCap(9, false), 12)
end

cases["local target wins highlight slot before distance and priority"] = function()
	local requests = {
		{ target = "far", distance = 90, priority = 10 },
		{ target = "local", distance = 200, priority = 0, isLocalTarget = true },
		{ target = "near", distance = 5, priority = 1 },
	}
	local selected = Logic.selectHighlights(requests, 1, false)
	expect.equal(selected[1].target, "local")
	expect.equal(#selected, 3)
end

cases["emitter rates cap at 100 and scale down for low quality"] = function()
	expect.equal(Logic.emitterRate(140, 8, false), 100)
	expect.equal(Logic.emitterRate(100, 2, false), 35)
	expect.equal(Logic.emitterRate(100, 5, false), 65)
end

cases["reduced effects trims particles, highlights, and shadows"] = function()
	expect.equal(Logic.emitterRate(100, 10, true), 10)
	expect.equal(Logic.highlightCap(10, true), 1)
	expect.equal(Logic.shadowsEnabled(10, true), false)
end

cases["shadows remain off below quality four"] = function()
	expect.equal(Logic.shadowsEnabled(3, false), false)
	expect.equal(Logic.shadowsEnabled(4, false), true)
end

return cases
