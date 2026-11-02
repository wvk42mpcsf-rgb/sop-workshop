-- TemporalStasisConfig (Tab, SOP Test v391 candidate, Oct 22 2026): CHRONOS's Q blessing "TEMPORAL STASIS" v2 - numbers + pure logic.
-- v397 (Tab, Oct 22; the owner 10:12 AM: "make the time stop 7 seconds not 4.5", no "CHRONOS HAS FROZEN TIME" banner, a custom hourglass
-- countdown everyone sees): DURATION 4.5 -> 7, BANNER removed, + Config.countdown() for the hourglass number.
-- The owner's spec (Oct 21, 11:15 PM; replaces the v390 35-stud dial): 0.6 s windup (he rises 6 studs and snaps his fingers), then time
-- stops for EVERYONE else (global) for 7 s (v397; was 4.5) while he keeps moving and attacking. 25 s cooldown. No interrupt (the spec has none).
-- Shared by ServerScriptService.TemporalStasisServer (authority) and StarterPlayerScripts.TemporalStasis (looks only). No Roblox
-- services are used here, so the state machine and the helpers are tested off-line (tests/test_config.luau).
local Config = {}

Config.KIT = "Chronos"
Config.CAST_TIME = 0.6           -- s windup: levitation + the finger snap (time stops on the snap)
Config.DURATION = 7              -- s everyone else stays frozen (v397: The owner Oct 22 10:12 AM, was 4.5)
Config.COOLDOWN = 25             -- s, counted from the snap
Config.LEVITATE = 6              -- studs he rises during the windup
Config.HOVER_AFTER = 0.35        -- s he hangs in the air after the snap before gravity takes him again
Config.SATURATION = -0.8         -- the frozen world's colour (ColorCorrectionEffect.Saturation)
Config.RING_RADIUS = 520         -- studs: the shockwave ring sweeps past the whole arena (pillars end ~195 from the centre)
Config.RING_TIME = 0.9           -- s for the ring to reach RING_RADIUS
Config.DOME_RADIUS = 260         -- studs: the inverted time-stop dome (expands, then collapses back into him)
Config.WATER_CLEARANCE = 3       -- studs: a frozen body is kept at least this far above the rising water's kill line
Config.MAX_THAW_HIT = 150        -- studs/s: hits landed on a frozen body are stored and land when time resumes (capped)
Config.CYAN = { 0, 240, 255 }    -- #00F0FF
Config.GOLD = { 212, 175, 55 }   -- #D4AF37

-- one Chronos player's ability state: idle -> casting (0.6 s) -> stasis (7 s) -> idle; cooldown runs from the snap
local State = {}
State.__index = State
function Config.newState()
	return setmetatable({ phase = "idle", castStart = nil, stasisEnd = nil, readyAt = 0 }, State)
end
-- press: start a cast if ready (not while casting or while his own stasis is still running)
function State:begin(now)
	if self.phase ~= "idle" then return false, "busy" end
	if now < self.readyAt then return false, "cooldown" end
	self.phase = "casting"
	self.castStart = now
	return true
end
-- per-frame: "fire" exactly once when the windup completes, "release" exactly once when the 7 s are up
function State:tick(now)
	if self.phase == "casting" and now - self.castStart >= Config.CAST_TIME then
		self.phase = "stasis"
		self.stasisEnd = self.castStart + Config.CAST_TIME + Config.DURATION
		self.readyAt = self.castStart + Config.CAST_TIME + Config.COOLDOWN
		self.castStart = nil
		return "fire"
	end
	if self.phase == "stasis" and now >= self.stasisEnd then
		self.phase = "idle"
		self.stasisEnd = nil
		return "release"
	end
	return nil
end
-- death / leaving / morph / round end: a cast is dropped with no cooldown; a running stasis ends NOW (cooldown stays)
-- returns "cast", "stasis" or nil (what was running)
function State:cancel()
	local was = (self.phase == "casting" and "cast") or (self.phase == "stasis" and "stasis") or nil
	self.phase = "idle"
	self.castStart = nil
	self.stasisEnd = nil
	return was
end
-- round reset: ready again
function State:reset()
	self:cancel()
	self.readyAt = 0
end
function State:remaining(now)
	return math.max(0, self.readyAt - now)
end

-- the height a frozen body is held at so the rising water can never reach it: killY = the water's kill line (RoundSystem kills
-- when root.Y < killY), y = where the body is frozen. Returns y unchanged when the water is still far enough below.
function Config.safeY(y, killY)
	if type(killY) ~= "number" or killY ~= killY then return y end
	return math.max(y, killY + Config.WATER_CLEARANCE)
end
-- hits stored on a frozen body (velocities of the knockbacks that tried to land), summed and capped
function Config.thawHit(list)
	local x, y, z = 0, 0, 0
	for _, v in ipairs(list or {}) do x += v.X y += v.Y z += v.Z end
	local m = math.sqrt(x * x + y * y + z * z)
	if m > Config.MAX_THAW_HIT then local k = Config.MAX_THAW_HIT / m x *= k y *= k z *= k m = Config.MAX_THAW_HIT end
	return x, y, z, m
end
-- the hourglass sand: 1 = top bulb full (the snap), 0 = empty (time resumes). left = seconds of stasis left.
function Config.sandTop(left)
	if type(left) ~= "number" or left ~= left then return 0 end
	return math.clamp(left / Config.DURATION, 0, 1)
end
-- v397: the whole number the hourglass countdown shows with `left` seconds of stasis left: 7 at the snap, ticking down once a
-- second, 0 when time resumes (never above DURATION, never negative)
function Config.countdown(left)
	if type(left) ~= "number" or left ~= left then return 0 end
	return math.clamp(math.ceil(left - 1e-6), 0, math.ceil(Config.DURATION))
end
-- ring radius at time t after the snap (fast out, eases at the edge)
function Config.ringRadius(t)
	local a = math.clamp(t / Config.RING_TIME, 0, 1)
	return Config.RING_RADIUS * (1 - (1 - a) ^ 3)
end
-- dome radius at time t after the snap: out to DOME_RADIUS in 0.55 s, holds 0.15 s, collapses back by 1.1 s (the anime time-stop beat)
function Config.domeRadius(t)
	if t <= 0 then return 0 end
	if t < 0.55 then local a = t / 0.55 return Config.DOME_RADIUS * (1 - (1 - a) ^ 2) end
	if t < 0.7 then return Config.DOME_RADIUS end
	if t < 1.1 then local a = (t - 0.7) / 0.4 return Config.DOME_RADIUS * (1 - a * a) end
	return 0
end

return Config
