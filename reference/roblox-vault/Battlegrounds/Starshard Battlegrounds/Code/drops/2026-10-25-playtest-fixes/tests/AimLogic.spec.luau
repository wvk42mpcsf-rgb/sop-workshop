-- Free aim (playtest 2026-10-25): pitch is kept, clamped per state, and the result is always a unit vector.
local AimLogic = require("../src/shared/Logic/AimLogic")
local Config = require("../src/shared/Config")

local limits = Config.Aim
local forward = { x = 0, y = 0, z = -1 }

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-3
end

local function unit(v): boolean
	return near(math.sqrt(v.x * v.x + v.y * v.y + v.z * v.z), 1)
end

local function at(degrees: number)
	local r = math.rad(degrees)
	return { x = 0, y = math.sin(r), z = -math.cos(r) }
end

local cases = {}

cases["a flat aim stays flat"] = function()
	local out = AimLogic.pitched(forward, forward, false, limits)
	assert(near(out.y, 0) and near(out.z, -1), "flat aim changed")
end

cases["on the ground, looking down is clamped to GroundDown"] = function()
	local out = AimLogic.pitched(at(-60), forward, false, limits)
	assert(near(AimLogic.pitchOf(out), -limits.GroundDown), `ground pitch {AimLogic.pitchOf(out)}`)
	assert(unit(out), "not unit")
end

cases["in the air, looking down 60 degrees is kept"] = function()
	local out = AimLogic.pitched(at(-60), forward, true, limits)
	assert(near(AimLogic.pitchOf(out), -60), `air pitch {AimLogic.pitchOf(out)}`)
	assert(unit(out), "not unit")
end

cases["straight down in the air clamps to AirDown and keeps the facing yaw"] = function()
	local out = AimLogic.pitched({ x = 0, y = -1, z = 0 }, { x = 1, y = 0, z = 0 }, true, limits)
	assert(near(AimLogic.pitchOf(out), -limits.AirDown), `pitch {AimLogic.pitchOf(out)}`)
	assert(out.x > 0 and near(out.z, 0), "lost the facing yaw")
end

cases["looking up is clamped in both states"] = function()
	assert(near(AimLogic.pitchOf(AimLogic.pitched(at(80), forward, false, limits)), limits.GroundUp), "ground up")
	assert(near(AimLogic.pitchOf(AimLogic.pitched(at(80), forward, true, limits)), limits.AirUp), "air up")
end

return cases
