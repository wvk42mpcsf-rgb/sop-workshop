-- TemporalStasisConfig (Tab, SOP Test v391 candidate, Oct 22 2026): CHRONOS's Q blessing "TEMPORAL STASIS" v2 - numbers + pure logic.
-- v397 (Tab, Oct 22; the owner 10:12 AM: "make the time stop 7 seconds not 4.5", no "CHRONOS HAS FROZEN TIME" banner, a custom hourglass
-- countdown everyone sees): DURATION 4.5 -> 7, BANNER removed, + Config.countdown() for the hourglass number.
-- The owner's spec (Oct 21, 11:15 PM; replaces the v390 35-stud dial): 0.6 s windup (he rises 6 studs and snaps his fingers), then time
-- stops for EVERYONE else (global) for 7 s (v397; was 4.5) while he keeps moving and attacking. 25 s cooldown. No interrupt (the spec has none).
-- Shared by ServerScriptService.TemporalStasisServer (authority) and StarterPlayerScripts.TemporalStasis (looks only). No Roblox
-- services are used here, so the state machine and the helpers are tested off-line (tests/test_config.luau).
-- v400 SKY HOURGLASS (Tab, Oct 22; the owner 11:05 AM + his "Poke" directive): the HUD badge is gone. Chronos's own hourglass relic
-- leaves his spine, launches 28 studs straight up while it grows to 14 studs tall (0.0-0.6 s), snaps a 180-degree flip at the apex
-- (0.6-0.8 s, Back/Out) and time freezes the moment the flip lands (0.8 s). The giant hourglass drains its neon-cyan sand over exactly
-- 7.0 s (0.8-7.8 s, Linear) with a clock tick every second, then shatters and the relic is back on his spine. CAST_TIME 0.6 -> 0.8.
local Config = {}

Config.KIT = "Chronos"
Config.CAST_TIME = 0.8           -- s windup (v400): launch 0.6 s + flip 0.2 s; time stops the moment the flip lands (was 0.6)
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
-- v400 the sky hourglass (Poke directive, Oct 22)
Config.LAUNCH_TIME = 0.6         -- s: unholster + launch + grow (0.0-0.6 s)
Config.FLIP_TIME = 0.2           -- s: the 180-degree flip at the apex (0.6-0.8 s); LAUNCH_TIME + FLIP_TIME == CAST_TIME
Config.SKY_RISE = 28             -- studs straight up above Chronos (the launch point)
Config.SKY_HEIGHT = 14           -- studs tall at full size
Config.RELIC = { "HourglassRelic", "HourglassGlass", "HourglassSand" } -- the relic's parts on his spine (KitRigs.Chronos)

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
-- v400: where the sky hourglass is at time t after the cast began (seconds). Returns rise (0..1 of SKY_RISE), scale (accessory size
-- -> 1 = SKY_HEIGHT), flip (0..1 of the 180-degree turn) and sand (1 = top bulb full .. 0 = empty; 1 until the freeze starts).
-- ease(alpha, style, dir) is TweenService:GetValue on a client (off-line tests pass their own). s0 = accessory height / SKY_HEIGHT.
function Config.skyPose(t, s0, ease)
	ease = ease or function(a) return a end
	s0 = s0 or 0.13
	local a = math.clamp(t / Config.LAUNCH_TIME, 0, 1)
	local rise = ease(a, "Quad", "Out")
	local scale = s0 + (1 - s0) * ease(a, "Quart", "Out")
	local f = math.clamp((t - Config.LAUNCH_TIME) / Config.FLIP_TIME, 0, 1)
	local flip = (t <= Config.LAUNCH_TIME) and 0 or ease(f, "Back", "Out")
	local sand = 1 - math.clamp((t - Config.CAST_TIME) / Config.DURATION, 0, 1) -- Linear over exactly DURATION
	return rise, scale, flip, sand
end
-- v400: the clock ticks (seconds after the freeze began): one every 1.0 s while the sand runs (0, 1, ... 6); the shatter is at 7
function Config.tickTimes()
	local t = {}
	for k = 0, math.ceil(Config.DURATION) - 1 do table.insert(t, k) end
	return t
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
