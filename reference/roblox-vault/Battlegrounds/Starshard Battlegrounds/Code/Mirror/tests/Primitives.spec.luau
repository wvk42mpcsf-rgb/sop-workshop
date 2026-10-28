-- Hitboxes, lag-compensation history, movement and rate limits, validation, rewards and saves.
local Config = require("../src/shared/Config")
local Cooldowns = require("../src/shared/Logic/Cooldowns")
local Dash = require("../src/shared/Logic/Dash")
local GraphicsTier = require("../src/shared/Logic/GraphicsTier")
local History = require("../src/shared/Logic/History")
local Hitbox = require("../src/shared/Logic/Hitbox")
local HeroRegistry = require("../src/shared/Data/HeroRegistry")
local Meters = require("../src/shared/Logic/Meters")
local MoveGuard = require("../src/shared/Logic/MoveGuard")
local Profile = require("../src/shared/Logic/Profile")
local RateLimiter = require("../src/shared/Logic/RateLimiter")
local Rewards = require("../src/shared/Logic/Rewards")
local Validate = require("../src/shared/Logic/Validate")
local expect = require("./lib/expect")

local cases = {}

cases["cooldowns: start only extends; clear refunds"] = function()
	local c = Cooldowns.new()
	Cooldowns.start(c, "S1", 10, 8)
	Cooldowns.start(c, "S1", 10, 0) -- a zero-length start can't shorten it (why refunds use clear)
	expect.equal(Cooldowns.ready(c, "S1", 10.1), false)
	Cooldowns.clear(c, "S1")
	expect.equal(Cooldowns.ready(c, "S1", 10.1), true)
end

cases["hitbox: in front hits, behind and NaN miss"] = function()
	local box = { x = 5, y = 6, z = 6, forward = 3.5 }
	expect.truthy(Hitbox.touches(box, 0, 0, -4, 2.6), "front")
	expect.truthy(not Hitbox.touches(box, 0, 0, 12, 2.6), "behind")
	expect.truthy(not Hitbox.touches(box, 0 / 0, 0, -4, 2.6), "NaN")
	expect.truthy(not Hitbox.touches(box, 0, 0, -20, 2.6), "too far")
end

cases["lag compensation rewinds by half ping, capped"] = function()
	local cap, extra = Config.Hitbox.LagCompensationCap, Config.Hitbox.RewindExtra
	expect.truthy(math.abs(History.rewindTime(10, 0.1, cap, extra) - 9.9) < 1e-9, "ping/2 + 50 ms")
	expect.equal(History.rewindTime(10, 0 / 0, cap, extra), 10)
	expect.equal(History.rewindTime(10, 5, Config.Hitbox.LagCompensationCap), 10 - Config.Hitbox.LagCompensationCap)
	expect.equal(History.rewindTime(10, -1, Config.Hitbox.LagCompensationCap), 10)
end

cases["history interpolates between samples and clamps"] = function()
	local h = History.new(8)
	History.push(h, 0, 0)
	History.push(h, 1, 10)
	local mid = History.at(h, 0.5)
	expect.truthy(mid ~= nil and mid.alpha == 0.5, "alpha")
	local old = History.at(h, -5)
	expect.truthy(old ~= nil and old.older == 0, "clamped old")
end

cases["movement guard: walking ok, teleport and NaN rejected"] = function()
	local rules = Config.Movement
	expect.truthy(MoveGuard.isLegal(rules, 4, 0.25, 16), "walk")
	expect.truthy(not MoveGuard.isLegal(rules, 200, 0.25, 16), "teleport")
	expect.truthy(not MoveGuard.isLegal(rules, 0 / 0, 0.25, 16), "NaN")
end

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-6
end

cases["move guard walk distance: slowdowns count late, speed-ups at once (R097)"] = function()
	expect.truthy(near(MoveGuard.walkDistance({}, 0, 1, 0.1, 16, 0), 16), "fallback speed")
	local log = { { at = 0, speed = 16 }, { at = 0.5, speed = 0 } }
	-- 16 studs/s until 0.5 + 0.1 lag, then nothing.
	expect.truthy(near(MoveGuard.walkDistance(log, 0, 1, 0.1, 16, 0), 9.6), "stun honored after the lag")
	expect.truthy(near(MoveGuard.walkDistance(log, 0, 1, 0.1, 16, 4), 9.6 + 1.6), "floor while stunned")
	local fast = { { at = 0, speed = 0 }, { at = 0.5, speed = 16 } }
	expect.truthy(near(MoveGuard.walkDistance(fast, 0, 1, 0.1, 0, 0), 8), "speed-up counts at once")
	expect.equal(MoveGuard.walkDistance(log, 1, 0, 0.1, 16, 0), 0)
	expect.equal(MoveGuard.walkDistance(log, 0 / 0, 1, 0.1, 16, 0), 0)
end

cases["move guard grants: directional, capped, pruned and bounded (R096)"] = function()
	local grants = {}
	MoveGuard.grant(grants, 3, 4, 10000, -5, 0, 1, 0)
	expect.truthy(near(grants[1].dirX, 0.6) and near(grants[1].dirZ, 0.8), "unit direction")
	expect.equal(grants[1].distance, MoveGuard.MAX_GRANT_DISTANCE)
	expect.equal(grants[1].rise, 0) -- a downward part grants no rise
	MoveGuard.grant(grants, 0 / 0, 0, 10, 0, 0, 1, 0)
	MoveGuard.grant(grants, 1, 0, 10, 0, 1, 1, 0) -- empty window
	MoveGuard.grant(grants, 0, 0, 10, 0, 0, 1, 0) -- no direction and no rise: nothing to follow
	expect.equal(#grants, 1)
	for index = 1, 20 do
		MoveGuard.grant(grants, 1, 0, 10, 0, index, index + 1, 0)
	end
	expect.equal(#grants, MoveGuard.MAX_GRANTS)
	MoveGuard.grant(grants, 1, 0, 10, 0, 100, 101, 50) -- everything that ended before t = 50 is dropped
	expect.equal(#grants, 1)
end

cases["move guard horizontal fit: a grant only carries along its own direction (R096)"] = function()
	local grants = {}
	MoveGuard.grant(grants, 0, -1, 18, 0, 0, 1, 0) -- an 18-stud front dash toward -z
	local _, _, excess = MoveGuard.fitHorizontal(grants, 0, 0.5, 1, 4, 0, -20)
	expect.truthy(near(excess, 0), "dash path plus a little walk")
	local _, _, side = MoveGuard.fitHorizontal(grants, 0, 0.5, 1, 4, 18, 0)
	expect.truthy(near(side, 14), "sideways gets the walk disc only")
	local _, _, back = MoveGuard.fitHorizontal(grants, 0, 0.5, 1, 4, 0, 10)
	expect.truthy(near(back, 6), "backwards gets the walk disc only")
	local _, _, outside = MoveGuard.fitHorizontal(grants, 2, 3, 1, 4, 0, -20)
	expect.truthy(near(outside, 16), "outside its window it carries nothing")
	-- Used distance is consumed: the same path can't be spent twice.
	local _, _, _, uses = MoveGuard.fitHorizontal(grants, 0, 0.5, 1, 0, 0, -18)
	MoveGuard.consume(grants, uses, {})
	local _, _, again = MoveGuard.fitHorizontal(grants, 0.5, 1, 1, 0, 0, -18)
	expect.truthy(near(again, 18), "spent")
	local fx, fz, nan = MoveGuard.fitHorizontal(grants, 0, 1, 1, 4, 0 / 0, 0)
	expect.truthy(fx == 0 and fz == 0 and nan == math.huge, "NaN")
end

cases["move guard rise: one jump arc plus ballistic upward grants (R094/R101)"] = function()
	-- A jump at 50 under 200 gravity peaks at 0.25 s, 6.25 studs up, however long the window is.
	expect.truthy(near(MoveGuard.ballisticRise(50, 200, 0.1), 4), "rising")
	expect.truthy(near(MoveGuard.ballisticRise(50, 200, 1), 6.25), "peak")
	expect.truthy(MoveGuard.ballisticRise(0 / 0, 200, 1) == 0, "NaN")
	local grants = {}
	MoveGuard.grant(grants, 1, 0, 20, 0, 0, 1, 0) -- a flat dash adds no rise
	local _, dash = MoveGuard.fitRise(grants, 0, 1, 1, 6, 10)
	expect.truthy(near(dash, 4), "dash adds no rise")
	MoveGuard.grant(grants, 0, 0, 0, 3, 0, 1, 0) -- a launch whose arc rises 3
	local fitted, launch, uses = MoveGuard.fitRise(grants, 0, 1, 1, 6, 10)
	expect.truthy(near(launch, 1) and near(fitted, 9), "launch adds its arc only")
	MoveGuard.consume(grants, {}, uses)
	local _, spent = MoveGuard.fitRise(grants, 0, 1, 1, 6, 10)
	expect.truthy(near(spent, 4), "a used rise can't lift twice")
	local _, below = MoveGuard.fitRise({}, 0, 1, 1, -2, 0)
	expect.truthy(near(below, 2), "past the arc's budget even holding altitude is over")
	local _, falling = MoveGuard.fitRise({}, 0, 1, 1, 0, -50)
	expect.equal(falling, 0)
end

cases["move guard rise: a launch's rise is reached along its arc, not on the first frame (R105)"] = function()
	local grants = {}
	-- Up at 40 driven for 0.1 s (4 studs), then ballistic under 200 (peak 4 more at 0.2 s after the drive).
	MoveGuard.grant(grants, 0, 0, 0, 8, 0, 1, 0, 40, 0.1, 200)
	local launch = grants[1]
	expect.equal(MoveGuard.availableRise(launch, 0), 0)
	expect.truthy(near(MoveGuard.availableRise(launch, 0.05), 2), "driven")
	expect.truthy(near(MoveGuard.availableRise(launch, 0.2), 4 + 3), "ballistic")
	expect.truthy(near(MoveGuard.availableRise(launch, 1), 8), "peak")
	local _, early = MoveGuard.fitRise(grants, 0, 0.05, 1, 0, 8)
	expect.truthy(near(early, 6), "only 2 of 8 studs on the way up at 0.05 s")
	local flat = {}
	MoveGuard.grant(flat, 0, 0, 0, 5, 0, 1, 0)
	expect.equal(MoveGuard.availableRise(flat[1], 0.01), 5) -- no upSpeed: the old all-at-once behavior
end

cases["move guard knock paths: available as fast as the knock carries, read a round trip late (R115)"] = function()
	local grants = {}
	MoveGuard.grant(grants, 0, -1, 40, 0, 0, 1, 0, 0, 0, 0, 50) -- a knock at 50 studs/s toward -z, 40 studs
	expect.equal(MoveGuard.availableDistance(grants[1], 0), 0)
	expect.truthy(near(MoveGuard.availableDistance(grants[1], 0.1), 5), "linear")
	expect.equal(MoveGuard.availableDistance(grants[1], 2), 40)
	local _, _, early = MoveGuard.fitHorizontal(grants, 0, 0.1, 1, 0, 0, -30)
	expect.truthy(near(early, 25), "only 5 of the 40 studs after 0.1 s")
	local _, _, lagged = MoveGuard.fitHorizontal(grants, 0, 0.2, 1, 0, 0, -10, 0.1)
	expect.truthy(near(lagged, 5), "the clock read at 0.1 s, not 0.2 s")
	local dash = {}
	MoveGuard.grant(dash, 0, -1, 18, 0, 0, 1, 0) -- a dash: no flatSpeed, all of it at once
	local _, _, ungated = MoveGuard.fitHorizontal(dash, 0, 0.01, 1, 0, 0, -18)
	expect.truthy(near(ungated, 0), "dashes stay ungated")
end

cases["rate limiter stops spam then refills"] = function()
	local bucket = RateLimiter.new(Config.Rate.ActionBurst, Config.Rate.ActionPerSecond, 0)
	local allowed = 0
	for _ = 1, 100 do
		if RateLimiter.take(bucket, 0) then
			allowed += 1
		end
	end
	expect.equal(allowed, Config.Rate.ActionBurst)
	expect.truthy(RateLimiter.take(bucket, 1), "refilled")
end

cases["aim must be finite and unit-ish"] = function()
	expect.truthy(Validate.aim(0, 0, -1), "unit")
	expect.truthy(not Validate.aim(0 / 0, 0, -1), "NaN")
	expect.truthy(not Validate.aim(math.huge, 0, 0), "inf")
	expect.truthy(not Validate.aim(0, 0, 0), "zero")
	expect.truthy(not Validate.aim(50, 0, 0), "huge")
end

cases["hero select requires a known, owned hero"] = function()
	local owned = { Shield = true }
	expect.equal((Validate.heroId("Shield", HeroRegistry.byId, owned)), true)
	expect.equal(select(2, Validate.heroId("Prism", HeroRegistry.byId, owned)), "not_owned")
	expect.equal(select(2, Validate.heroId("Nope", HeroRegistry.byId, owned)), "unknown_hero")
	expect.equal(select(2, Validate.heroId(string.rep("x", 200), HeroRegistry.byId, owned)), "bad_id")
end

cases["meters: low health and crowds fill evasive faster"] = function()
	local base = Meters.evasiveFromTaken(10, 80, false)
	expect.equal(Meters.evasiveFromTaken(10, 30, false), base * Config.Evasive.LowHealthMultiplier)
	expect.equal(Meters.evasiveFromTaken(10, 80, true), base * Config.CrowdGuard.EvasiveMultiplier)
	expect.equal(Meters.surgeFromDealt(Config.Surge.DamageForFull), Config.Surge.Max)
	expect.equal(Meters.add(50, 0 / 0, 100), 50)
	expect.equal(Meters.add(90, 50, 100), 100)
end

cases["dash distances"] = function()
	expect.equal(Dash.distance(Dash.LEFT, 100, 100), Config.Dash.SideDistance)
	expect.equal(Dash.distance(Dash.RIGHT, 0, 100), Config.Dash.SideDistance * Config.Dash.LowHealthDistanceFactor)
	expect.equal(Dash.cooldownKey(Dash.FORWARD), "DashFrontBack")
end

cases["rewards split by damage share; same-pair farming blocked"] = function()
	local split = Rewards.split({ A = 75, B = 25, C = 0 / 0 }, 10)
	expect.equal(split.A, 7)
	expect.equal(split.B, 2)
	expect.equal(split.C, nil)
	expect.truthy(not Rewards.pairAllowed(100, 130), "too soon")
	expect.truthy(Rewards.pairAllowed(100, 161), "ok later")
	expect.truthy(Rewards.pairAllowed(nil, 0), "first time")
end

cases["profile sanitize repairs bad data"] = function()
	local data = Profile.template()
	expect.equal(data.Equipped, HeroRegistry.defaultId)
	local bad: any = { Shards = -5, Owned = { Fake = true, Prism = "yes" }, Equipped = "Fake", Stats = { Kos = 0 / 0 } }
	Profile.sanitize(bad)
	expect.equal(bad.Shards, 0)
	expect.equal(bad.Owned.Fake, nil)
	expect.equal(bad.Owned.Prism, true)
	expect.equal(bad.Equipped, HeroRegistry.defaultId)
	expect.equal(bad.Stats.Kos, 0)
	expect.equal(bad.Version, Config.Data.Version)
end

cases["graphics tiers"] = function()
	expect.equal(GraphicsTier.pick(2, false, 1080), "Low")
	expect.equal(GraphicsTier.pick(nil, true, 400), "Low")
	expect.equal(GraphicsTier.pick(nil, false, 1080), "High")
end

return cases
