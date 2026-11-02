-- graphics-r1: pooled floor debris (Shared/Logic/FloorDebrisLogic), capped per tier, off under RM / RE.
local Logic = require("../src/shared/Logic/FloorDebrisLogic")
local expect = require("./lib/expect")

local cases = {}

local config: Logic.Config = {
	PoolMax = 24,
	MinGap = 0.4,
	Life = 1.2,
	FloorReach = 6,
	Counts = { Low = 0, Medium = 6, High = 12 },
}

local function gate(over: { [string]: any }): Logic.Gate
	local g: any = { weight = "Ender", kind = 0, tier = "High", reducedMotion = false, reducedEffects = false, now = 0 }
	for k, val in over do
		g[k] = val
	end
	return g
end

cases["floor debris: Low 0 / Medium 6 / High 12 for an Ender, half for a Heavy, none for Light or blocked"] = function()
	expect.equal(Logic.count(gate({ tier = "Low" }), config), 0)
	expect.equal(Logic.count(gate({ tier = "Medium" }), config), 6)
	expect.equal(Logic.count(gate({ tier = "High" }), config), 12)
	expect.equal(Logic.count(gate({ weight = "Heavy" }), config), 6)
	expect.equal(Logic.count(gate({ weight = "Light" }), config), 0)
	expect.equal(Logic.count(gate({ kind = 1 }), config), 0, "blocked")
	expect.equal(Logic.count(gate({ kind = 3, weight = nil }), config), 12, "guard break")
end

cases["floor debris: off under Reduced Motion and Reduced Effects"] = function()
	expect.equal(Logic.count(gate({ reducedMotion = true }), config), 0)
	expect.equal(Logic.count(gate({ reducedEffects = true }), config), 0)
end

cases["floor debris: the pool never grows past PoolMax, reuses idle chunks and respects MinGap"] = function()
	local pool = Logic.newPool()
	expect.equal(#Logic.take(pool, 12, 0, config), 12)
	expect.equal(#Logic.take(pool, 12, 0.2, config), 0, "inside MinGap")
	expect.equal(#Logic.take(pool, 12, 0.5, config), 12)
	expect.equal(pool.built, 24)
	expect.equal(#Logic.take(pool, 12, 1.0, config), 0, "all 24 busy, nothing stolen mid-flight")
	expect.equal(Logic.busy(pool, 1.0), 24)
	local again = Logic.take(pool, 12, 1.3, config)
	expect.equal(#again, 12, "the first 12 are idle again")
	expect.equal(pool.built, 24, "reused, not rebuilt")
	for _, i in again do
		expect.truthy(i <= 12, "reuses the idle ones")
	end
	Logic.clear(pool)
	expect.equal(Logic.busy(pool, 1.3), 0)
end

cases["floor debris: source never builds a Part per hit and is wired from Feel.onHit"] = function()
	local fs = require("@lune/fs")
	local code = string.gsub(fs.readFile("src/client/Vfx/FloorDebris.luau"), "%-%-[^\n]*", "")
	local _, news = string.gsub(code, 'Instance%.new%("Part"%)', "")
	expect.equal(news, 1, "one Instance.new in the pool builder only")
	expect.truthy(string.find(code, "Logic.take(", 1, true) ~= nil)
	expect.equal(string.find(code, "Debris", 1, true) ~= nil and string.find(code, "AddItem", 1, true) ~= nil, false)
	local feel = string.gsub(fs.readFile("src/client/Vfx/Feel.luau"), "%-%-[^\n]*", "")
	expect.truthy(string.find(feel, "FloorDebris.onHit(", 1, true) ~= nil)
end

return cases
