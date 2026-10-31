-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: ReplicatedStorage.TemporalStasisConfig (ModuleScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- v407 CHRONOS PASS 3 (Tab, Oct 22; the owner's 3:32 PM "a helper" directive): the apex is TargetCFrame = Torso.CFrame * CFrame.new(0, 18, -10)
-- (18 studs up, 10 forward along his LookVector), the hand casts it: an R6 right-arm keyframe track on the Right Shoulder Motor6D (reach
-- back to the spine relic 0-0.25 s, thrust up 0.25-0.4 s as the hourglass leaves the hand, locked finger-snap pose at chest height
-- 0.5-0.75 s, the snap lands at 0.75 s with the flip + freeze). The hourglass leaves the hand at 0.25 s and glides spawn -> apex over
-- 0.5 s (Quad/Out, 0.25-0.75 s); the 180-degree flip is its last 0.25 s (0.5-0.75 s, Back/Out). The 25 s cooldown now starts when the
-- stasis ends (7.75 s): 7 s freeze + 25 s = a 32 s cycle between casts.
-- TemporalStasisConfig (Tab, SOP Test v391 candidate, Oct 22 2026): CHRONOS's Q blessing "TEMPORAL STASIS" v2 - numbers + pure logic.
-- v397 (Tab, Oct 22; the owner 10:12 AM: "make the time stop 7 seconds not 4.5", no "CHRONOS HAS FROZEN TIME" banner, a custom hourglass
-- countdown everyone sees): DURATION 4.5 -> 7, BANNER removed, + Config.countdown() for the hourglass number.
-- the owner's spec (Oct 21, 11:15 PM; replaces the v390 35-stud dial): 0.6 s windup (he rises 6 studs and snaps his fingers), then time
-- stops for EVERYONE else (global) for 7 s (v397; was 4.5) while he keeps moving and attacking. 25 s cooldown. No interrupt (the spec has none).
-- Shared by ServerScriptService.TemporalStasisServer (authority) and StarterPlayerScripts.TemporalStasis (looks only). No Roblox
-- services are used here, so the state machine and the helpers are tested off-line (tests/test_config.luau).
-- v400 SKY HOURGLASS (Tab, Oct 22; the owner 11:05 AM + his "a helper" directive): the HUD badge is gone. Chronos's own hourglass relic
-- leaves his spine, launches 28 studs straight up while it grows to 14 studs tall (0.0-0.6 s), snaps a 180-degree flip at the apex
-- (0.6-0.8 s, Back/Out) and time freezes the moment the flip lands (0.8 s). The giant hourglass drains its neon-cyan sand over exactly
-- 7.0 s (0.8-7.8 s, Linear) with a clock tick every second, then shatters and the relic is back on his spine. CAST_TIME 0.6 -> 0.8.
-- v405 HOURGLASS POLISH (Tab, Oct 22; the owner's 12:45 PM "a helper" overhaul directive + 12:47 PM "make the sand more noticeable and good ...
-- Not too bright or neon though"): launch 0.0-0.5 s from Torso + (0, 4, 0) to Torso + (0, 32, 0) while it grows to 12 studs (Quad/Out),
-- a 180-degree local-Z snap flip 0.5-0.75 s (Back/Out), and the freeze fires the moment the flip lands (CAST_TIME 0.75). The drain is
-- 7.0 s (0.75-7.75 s) with a slow 0.5 rad/s spin and 6 clock ticks (1 per second); the shatter is at 7.75 s. The frozen world's grade is
-- Saturation -0.65, Contrast +0.25, Tint (225, 245, 255).
local Config = {}

Config.KIT = "Chronos"
Config.CAST_TIME = 0.75          -- s windup (v405): launch 0.5 s + flip 0.25 s; time stops the moment the flip lands (v400 0.8, was 0.6)
Config.DURATION = 7              -- s everyone else stays frozen (v397: the owner Oct 22 10:12 AM, was 4.5)
Config.COOLDOWN = 25             -- s, counted from the END of the stasis (v407: 7.75 s after the cast began; 32 s cycle)
Config.LEVITATE = 6              -- studs he rises during the windup
Config.HOVER_AFTER = 0.35        -- s he hangs in the air after the snap before gravity takes him again
Config.SATURATION = -0.65        -- the frozen world's colour (ColorCorrectionEffect.Saturation; v405 a helper directive, was -0.8)
Config.CONTRAST = 0.25           -- v405: ColorCorrectionEffect.Contrast while frozen
Config.TINT = { 225, 245, 255 }  -- v405: ColorCorrectionEffect.TintColor while frozen (crisp, not a heavy blue wash)
Config.RING_RADIUS = 520         -- studs: the shockwave ring sweeps past the whole arena (pillars end ~195 from the centre)
Config.RING_TIME = 0.9           -- s for the ring to reach RING_RADIUS
Config.DOME_RADIUS = 260         -- studs: the inverted time-stop dome (expands, then collapses back into him)
Config.WATER_CLEARANCE = 3       -- studs: a frozen body is kept at least this far above the rising water's kill line
Config.MAX_THAW_HIT = 150        -- studs/s: hits landed on a frozen body are stored and land when time resumes (capped)
Config.CYAN = { 0, 240, 255 }    -- #00F0FF
Config.GOLD = { 212, 175, 55 }   -- #D4AF37
-- v400 the sky hourglass (a helper directive, Oct 22)
Config.UNHOLSTER_AT = 0.25       -- v407: s after the cast began: his hand reaches the relic on his spine and the hourglass leaves the hand
Config.LAUNCH_TIME = 0.5         -- s: spawn -> apex + grow (v407: 0.25-0.75 s, Quad/Out); UNHOLSTER_AT + LAUNCH_TIME == CAST_TIME
Config.FLIP_TIME = 0.25          -- s: the 180-degree flip (v407: 0.5-0.75 s, the last 0.25 s of the glide); ends at CAST_TIME
Config.SKY_SPAWN = 4             -- v405: studs above his Torso where it appears (Torso.Position + (0, 4, 0))
Config.SKY_RISE = 15             -- studs above his Torso (v529: 15 + forward 32 so the whole giant stands in front of his camera; v528 30/14 left it above the screen top; v407 18)
Config.SKY_FORWARD = 32          -- studs forward along his LookVector (v529 32; v528 14; v407 10)
Config.SKY_HEIGHT = 24           -- studs tall at full size (v527: 24, the owner "super super big"; v405 12, v400 14)
Config.SKY_GROW = 1.6            -- v529: it keeps growing through the 7 s freeze to 1.6x (24 -> ~38 studs tall; v528 1.8)
Config.BACK_BLING = { "HourglassBackBling" } -- v527: his back-bling hourglass (the ONE hourglass: grabbed off his back, grows, comes back)
Config.SKY_SPIN = 0.5            -- v405: rad/s slow Y spin while the sand drains (seen from every camera angle)
Config.TICKS = 6                 -- v405: clock ticks during the drain, 1 per second (at 1..6 s; chime at 0, shatter at 7)
Config.RELIC = { "HourglassRelic", "HourglassGlass", "HourglassSand" } -- the relic's parts on his spine (KitRigs.Chronos)

-- one Chronos player's ability state: idle -> casting (0.75 s) -> stasis (7 s) -> idle; v407: the 25 s cooldown runs from the end of the stasis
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
		self.readyAt = self.stasisEnd + Config.COOLDOWN -- v407: the cooldown starts when the stasis ends (7.75 s)
		self.castStart = nil
		return "fire"
	end
	if self.phase == "stasis" and now >= self.stasisEnd then
		self.phase = "idle"
		self.readyAt = self.stasisEnd + Config.COOLDOWN -- v407: 25 s from the end of the stasis
		self.stasisEnd = nil
		return "release"
	end
	return nil
end
-- death / leaving / morph / round end: a cast is dropped with no cooldown; a running stasis ends NOW (v407: and its 25 s cooldown starts
-- now, when `now` is given) - returns "cast", "stasis" or nil (what was running)
function State:cancel(now)
	local was = (self.phase == "casting" and "cast") or (self.phase == "stasis" and "stasis") or nil
	if was == "stasis" and type(now) == "number" then self.readyAt = math.min(self.readyAt, now + Config.COOLDOWN) end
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
-- v400/v405: where the sky hourglass is at time t after the cast began (seconds). Returns rise (0..1 of the spawn -> apex path), scale
-- (accessory size -> 1 = SKY_HEIGHT), flip (0..1 of the 180-degree turn), sand (1 = top bulb full .. 0 = empty; 1 until the freeze
-- starts) and spin (radians of the slow Y turn during the drain). The client plays these as TweenService tracks with the same styles
-- (v405); this pure version is what the tests check. ease(alpha, style, dir) = TweenService:GetValue. s0 = accessory height / SKY_HEIGHT.
function Config.skyPose(t, s0, ease)
	ease = ease or function(a) return a end
	s0 = s0 or 0.13
	local a = math.clamp((t - Config.UNHOLSTER_AT) / Config.LAUNCH_TIME, 0, 1) -- v407: it leaves his hand at 0.25 s
	local rise = ease(a, "Quad", "Out")
	local scale = s0 + (1 - s0) * ease(a, "Quad", "Out")
	local f0 = Config.CAST_TIME - Config.FLIP_TIME -- 0.5 s
	local f = math.clamp((t - f0) / Config.FLIP_TIME, 0, 1)
	local flip = (t <= f0) and 0 or ease(f, "Back", "Out")
	local d = math.clamp((t - Config.CAST_TIME) / Config.DURATION, 0, 1)
	local sand = 1 - d -- Linear over exactly DURATION
	local spin = Config.SKY_SPIN * Config.DURATION * d
	return rise, scale, flip, sand, spin
end
-- v407: the apex in his Torso's frame: Torso.CFrame * CFrame.new(0, SKY_RISE, -SKY_FORWARD) (Roblox: -Z = his LookVector)
function Config.apexOffset()
	return 0, Config.SKY_RISE, -Config.SKY_FORWARD
end
-- v407 THE HAND: the R6 right-arm cast track. Each key = { t, ax, ay, az }: CFrame.Angles(ax, ay, az) on the Right Shoulder Motor6D's
-- Transform (its joint frame: az raises the arm forward - pi/2 = straight forward, pi = straight up, past pi = up and back over the
-- shoulder; ax / ay swing and twist it). Keys from the owner's 3:32 PM directive: 0.0-0.25 s the arm sweeps up and the hand reaches
-- back over his shoulder to the relic on his spine; 0.25-0.4 s it thrusts straight up at the sky (the cast / flick) as the hourglass
-- leaves the hand; 0.4-0.5 s it comes down into the "finger snap" pose; 0.5-0.75 s locked rigid at chest height; 0.75 s the snap
-- lands (a quick cock + snap, with the flip, the thump and the freeze); held, then handed back to his own animations by 1.3 s.
Config.ARM_KEYS = {
	{ 0.00, 0, 0, 0 },              -- his own pose (blended in over ARM_BLEND_IN)
	{ 0.25, -0.55, -0.8, 4.15 },    -- reach: hand behind his neck, on top of the relic
	{ 0.40, -0.12, 0, 3.1 },        -- thrust: straight up at the sky
	{ 0.50, 1.1, 0.4, 1.2 },        -- the finger-snap pose, hand at chest height in front of him
	{ 0.68, 1.1, 0.4, 1.2 },        -- held rigid
	{ 0.73, 1.2, 0.4, 1.38 },       -- cocks for the snap
	{ 0.75, 1.05, 0.4, 1.08 },      -- SNAP (lands with the flip + freeze)
	{ 1.05, 1.05, 0.4, 1.08 },      -- held
}
Config.ARM_BLEND_IN = 0.06       -- s: from his own pose into the track
Config.ARM_END = 1.3             -- s: back to his own animations (blended out from the last key)
Config.ARM_SNAP = 0.75           -- s: the snap (== CAST_TIME)
-- the arm at time t after the cast began: ax, ay, az (radians) + w (0..1: how much the track overrides his own animation)
local function smooth(a) return a * a * (3 - 2 * a) end
function Config.armPose(t)
	local K = Config.ARM_KEYS
	if type(t) ~= "number" or t ~= t or t < 0 or t >= Config.ARM_END then return 0, 0, 0, 0 end
	local last = K[#K]
	local w = 1
	if t < Config.ARM_BLEND_IN then w = smooth(t / Config.ARM_BLEND_IN) end
	if t > last[1] then
		w = 1 - smooth(math.clamp((t - last[1]) / (Config.ARM_END - last[1]), 0, 1))
		return last[2], last[3], last[4], w
	end
	for i = 1, #K - 1 do
		local k0, k1 = K[i], K[i + 1]
		if t >= k0[1] and t <= k1[1] then
			local span = k1[1] - k0[1]
			local a = span > 0 and (t - k0[1]) / span or 1
			-- the thrust and the snap are fast (ease out); the rest eases in and out
			if k1[1] == 0.40 or k1[1] == 0.75 then a = 1 - (1 - a) * (1 - a) else a = smooth(a) end
			return k0[2] + (k1[2] - k0[2]) * a, k0[3] + (k1[3] - k0[3]) * a, k0[4] + (k1[4] - k0[4]) * a, w
		end
	end
	return last[2], last[3], last[4], w
end
-- v405: the clock ticks (seconds after the freeze began): one every 1.0 s while the sand runs, 6 in all (1 .. 6); the freeze itself
-- starts on the chime (0) and the shatter is at 7
function Config.tickTimes()
	local t = {}
	for k = 1, Config.TICKS do table.insert(t, k) end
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

-- ===== v414 CHRONOS CLASSIC R6 (Tab, Oct 22 2026; the owner's 7:13 PM "a helper" directive) =====
-- The stasis itself is unchanged: CAST_TIME 0.75 s + DURATION 7 s = STASIS_DURATION 7.75 s from the press to the thaw, and the 25 s
-- COOLDOWN starts only when that has fully elapsed (State: readyAt = stasisEnd + COOLDOWN). New: the classic blocky R6 body's poses.
Config.STASIS_DURATION = Config.CAST_TIME + Config.DURATION -- 7.75 s
Config.RELIC = {} -- v414: the hourglass stays on his back for the cast (it spins + bursts there); nothing is hidden any more
Config.HOVER = 0.5               -- studs his HumanoidRootPart floats (the rig's Humanoid.HipHeight)
Config.BOB_AMP = 0.12            -- studs: the gentle floating sine bob on top of the hover (RootJoint, every screen)
Config.BOB_HZ = 0.55             -- bobs per second
Config.IDLE_LEFT_RAISE = 0.55    -- rad: idle, his left arm held slightly raised forward (Left Shoulder; the right arm hangs relaxed)
-- the cast on his R6 joints: CFrame.Angles(ax, ay, az) on each Motor6D.Transform. Shoulders (both sides, checked on the rig's
-- own C0/C1): ax = -pi/2 swings the arm straight out level to the side; az raises it forward (right +, left -). Neck: ax tilts the head (negative = looking up). Keys: { t, rs = {ax, az}, ls = {ax, az}, neck }
Config.CAST_KEYS = {
	{ 0.00, 0, 0, 0, 0, 0 },
	{ 0.30, -1.62, 0, -1.62, 0, -0.42 },   -- arms swing out level to the sides, head tilts up (Back/Out-ish: a little past level)
	{ 0.75, -1.57, 0, -1.57, 0, -0.45 },   -- held through the snap (the freeze lands here)
	{ 1.35, -1.57, 0, -1.57, 0, -0.45 },   -- held
}
Config.CAST_BLEND_IN = 0.05      -- s: from his own pose into the cast pose
Config.CAST_END = 1.75           -- s: back to his own pose (blended out from the last key)
Config.HG_SPIN_TURNS = 2         -- full turns the back hourglass spins on its vertical axis during the cast
Config.HG_SPIN_TIME = Config.CAST_TIME -- s: the spin runs 0 -> CAST_TIME (eases out, lands square with the snap)
local function smooth2(a) return a * a * (3 - 2 * a) end
-- the cast pose at time t after the cast began: w (0..1 how much it overrides his own pose), rs, ls = { ax, ay, az }, neck = { ax, 0, 0 }
function Config.castPose(t)
	local K = Config.CAST_KEYS
	if type(t) ~= "number" or t ~= t or t < 0 or t >= Config.CAST_END then return 0, { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 } end
	local w = 1
	if t < Config.CAST_BLEND_IN then w = smooth2(t / Config.CAST_BLEND_IN) end
	local last = K[#K]
	local k = last
	if t > last[1] then
		w = 1 - smooth2(math.clamp((t - last[1]) / (Config.CAST_END - last[1]), 0, 1))
	else
		for i = 1, #K - 1 do
			local k0, k1 = K[i], K[i + 1]
			if t >= k0[1] and t <= k1[1] then
				local span = k1[1] - k0[1]
				local a = span > 0 and smooth2((t - k0[1]) / span) or 1
				k = {}
				for n = 1, 6 do k[n] = k0[n] + (k1[n] - k0[n]) * a end
				break
			end
		end
	end
	return w, { k[2], 0, k[3] }, { k[4], 0, k[5] }, { k[6], 0, 0 }
end
-- the back hourglass's spin (radians about his Torso's up axis) at time t after the cast began: HG_SPIN_TURNS turns, eased out, then square
function Config.hourglassSpin(t)
	if type(t) ~= "number" or t ~= t or t <= 0 then return 0 end
	local a = math.clamp(t / Config.HG_SPIN_TIME, 0, 1)
	return 2 * math.pi * Config.HG_SPIN_TURNS * (1 - (1 - a) * (1 - a))
end
-- the hover bob (studs, added to the RootJoint) at clock time t
function Config.bob(t)
	if type(t) ~= "number" or t ~= t then return 0 end
	return Config.BOB_AMP * math.sin(2 * math.pi * Config.BOB_HZ * t)
end

return Config
