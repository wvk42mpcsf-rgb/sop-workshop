-- TemporalStasisConfig (Tab, SOP Test v390 candidate, Oct 21 2026): CHRONOS's Q blessing "TEMPORAL STASIS" - numbers + pure logic.
-- The owner's spec (Oct 21, 2:31 PM; replaces Time Warp): 1.5 s cast (he thumbs his pocket watch open, a deep grandfather-clock chime),
-- then a 35-stud clock dial on the floor around him: every enemy inside is frozen in complete stasis for 3.5 s (no moving, jumping or
-- items; monochrome grey with cyan ticking). 40 s cooldown. If he is hit during the cast, it is cancelled and Q waits 8 s instead.
-- Shared by ServerScriptService.TemporalStasisServer (authority) and StarterPlayerScripts.TemporalStasis (looks only). No Roblox
-- services are used here, so the state machine is tested off-line (tests/test_stasis.luau).
local Config = {}

Config.KIT = "Chronos"
Config.CAST_TIME = 1.5           -- s from the press to the dial
Config.DIAMETER = 35             -- studs across (the spec's "35-stud dial")
Config.RADIUS = Config.DIAMETER / 2
Config.STASIS_TIME = 3.5         -- s frozen
Config.COOLDOWN = 40             -- s, counted from the moment the dial lands
Config.INTERRUPT_COOLDOWN = 8    -- s when a hit cancels the cast
Config.SHOVE_DRIFT = 4           -- studs: pushed this far during the cast (without a recorded hit) also counts as interrupted
Config.HEIGHT_REACH = 14         -- studs above / below the dial that still count as "on it" (pillars are stacked at different heights)
Config.TANK_SCALE_APPLIES = true -- a Tank is frozen for STASIS_TIME * CombatUtil.knockbackScale (0.5 = half, like every knockback)
Config.CHIME_RANGE = 400         -- studs: the chime carries across the whole arena

-- one Chronos player's ability state
local State = {}
State.__index = State
function Config.newState()
	return setmetatable({ phase = "idle", castStart = nil, readyAt = 0 }, State)
end
-- press: start a cast if ready
function State:begin(now)
	if self.phase ~= "idle" then return false, "busy" end
	if now < self.readyAt then return false, "cooldown" end
	self.phase = "casting"
	self.castStart = now
	return true
end
-- per-frame: "fire" exactly once when the cast completes
function State:tick(now)
	if self.phase == "casting" and now - self.castStart >= Config.CAST_TIME then
		self.phase = "idle"
		self.castStart = nil
		self.readyAt = now + Config.COOLDOWN
		return "fire"
	end
	return nil
end
-- hit during the cast: cancelled, 8 s penalty (returns true only if a cast was actually running)
function State:interrupt(now)
	if self.phase ~= "casting" then return false end
	self.phase = "idle"
	self.castStart = nil
	self.readyAt = now + Config.INTERRUPT_COOLDOWN
	return true
end
-- death / morph / round end during the cast: dropped, no penalty
function State:cancel()
	local was = self.phase == "casting"
	self.phase = "idle"
	self.castStart = nil
	return was
end
-- round reset: ready again
function State:reset()
	self.phase = "idle"
	self.castStart = nil
	self.readyAt = 0
end
function State:remaining(now)
	return math.max(0, self.readyAt - now)
end

-- is a fighter at `pos` caught by a dial centred at `center`? (flat distance, plus a height band)
function Config.inDial(center, pos)
	local dx, dz = pos.X - center.X, pos.Z - center.Z
	if dx * dx + dz * dz > Config.RADIUS * Config.RADIUS then return false end
	return math.abs(pos.Y - center.Y) <= Config.HEIGHT_REACH
end
-- how long this target stays frozen (scale = CombatUtil.knockbackScale: 1, or 0.5 for a Tank)
function Config.stasisTime(scale)
	if type(scale) ~= "number" or scale ~= scale or scale <= 0 then scale = 1 end
	if not Config.TANK_SCALE_APPLIES then scale = 1 end
	return Config.STASIS_TIME * math.clamp(scale, 0.25, 1)
end

return Config
