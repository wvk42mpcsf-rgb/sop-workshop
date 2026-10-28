-- R115 (Claude's re-check of 396a347). Knock grants follow what the victim's client really does:
--   * a knock's horizontal path is available only as fast as the knock really carries the victim
--     (min(distance, flatSpeed x elapsed)); dashes and lunges stay ungated (the mover predicts those);
--   * a stun-only hit (zero velocity, no ragdoll) no longer cancels the jump in progress (the client keeps it);
--   * a ragdoll knock sets velocity once (no 0.12 s drive), so its rise is the plain ballistic arc;
--   * grant clocks run min(ping, 0.3) behind server time: an honest client shows the knock about one round trip
--     late, so this only removes a lagging spoofer's head start.
-- Each must-fail case failed on 396a347; the controls pass before and after.
local Boot = require("./harness/Boot")
local CFrame = require("@lune/roblox").CFrame

local v = Boot.v
local FORWARD = v(0, 0, -1)
local GRAVITY = 196.2

local cases = {}

-- Ember Fire Ring (non-ender: follow-ups expected), Ember Comet Dive, the M1 Launcher, and an M1 hit 1-3.
local FIRE_RING = { at = 0, damage = 11, stun = 0, knockback = 55, lift = 20, ragdoll = 0.8 }
local COMET_DIVE = { at = 0, damage = 12, stun = 0, knockback = 30, lift = 36, ragdoll = 1.0 }
local LAUNCHER = { at = 0, damage = 4, stun = 0.9, lift = 58 }
local M1 = { at = 0, damage = 3, stun = 0.4 }

local MOVE = { id = "Test.Hit", name = "Hit", kind = "Melee", hint = "", duration = 0.1, cooldown = 0 }

-- Ava (the victim) at the origin; the hit comes from 6 studs behind her (+z), so a knock carries her toward -z.
local function setup(world, ping: number?)
	local s = Boot.server(world)
	local player, ava = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD, ping)
	local source = Boot.dummy(s, "Stone", v(0, 3, 6), FORWARD)
	world.advance(1)
	return s, player, ava, source
end

local function hitWith(s, source, victim, hit)
	s.CombatService.applyHit(source, victim, hit, MOVE :: any, source.root.Position, false)
end

-- Where an honest client's root is `dt` after it STARTED applying a knock of `velocity` (ragdoll: set once;
-- otherwise driven for 0.12 s), from `from`; it stops moving sideways when it lands.
local function knockPath(from, velocity, ragdoll: boolean, dt: number)
	if dt <= 0 then
		return from
	end
	local flat = v(velocity.X, 0, velocity.Z)
	local up = velocity.Y
	local drive = if ragdoll then 0 else 0.12
	local driven = math.min(dt, drive)
	local free = math.max(0, dt - drive)
	local y = from.Y + up * driven + up * free - GRAVITY / 2 * free * free
	local airtime = drive + (if up > 0 then 2 * (up + 0) / GRAVITY else 0)
	local moving = math.min(dt, math.max(airtime, drive))
	return v(from.X, 0, from.Z) + flat * moving + v(0, math.max(from.Y, y), 0)
end

-- Plays `seconds` with the victim's client asserting `client(dt)` each frame (dt since the hit); reports the
-- most strikes and the largest `measure(trusted, dt)` seen.
local function play(
	world,
	s,
	ava,
	start: number,
	seconds: number,
	client: (number) -> any,
	measure: ((any, number) -> number)?
)
	local strikes, worst = 0, -math.huge
	for _ = 1, math.floor(seconds * 60 + 0.5) do
		local dt = world.now - start
		local at = client(dt)
		ava.model:PivotTo(CFrame.lookAt(at, at + FORWARD))
		world.advance(1 / 60)
		strikes = math.max(strikes, ava.strikes)
		if measure then
			-- Compared with the client position it asserted this frame (the same dt).
			worst = math.max(worst, measure(s.Fighter.trustedPosition(ava, world.now), dt))
		end
	end
	return strikes, worst
end

local function knockVelocity(world, player)
	local sent = world.sentOf("Knockback", player)
	return sent[#sent].Velocity
end

-- ───────── Red: a knock's horizontal path, gated ─────────

cases["knock: a Fire Ring victim spoofing 30 studs down the knock path is not trusted there"] = function(world)
	local s, player, ava, source = setup(world)
	hitWith(s, source, ava, FIRE_RING)
	local start = world.now
	local velocity = knockVelocity(world, player)
	local _, ahead = play(world, s, ava, start, 0.15, function(dt)
		local honest = knockPath(v(0, 3, 0), velocity, true, dt)
		return if dt >= 0.05 then v(0, honest.Y, -30) else honest
	end, function(trusted, dt)
		-- How far past the honest body (along -z) the trusted spot sits.
		return knockPath(v(0, 3, 0), velocity, true, dt).Z - trusted.Z
	end)
	assert(ahead < 6, `the trusted spot ran {ahead} studs ahead of the knocked body`)
end

cases["knock: a chase M1 lands on a Fire Ring victim who spoofs to the end of the knock path"] = function(world)
	local s, player, ava, source = setup(world)
	local ben = Boot.player(s, "Ben", 1002, nil, v(0, 3, -9), v(0, 0, 1))
	world.advance(0.5)
	hitWith(s, source, ava, FIRE_RING)
	local start = world.now
	local velocity = knockVelocity(world, player)
	Boot.useMove(s, ben, 0, v(0, 0, 1))
	play(world, s, ava, start, 0.4, function(dt)
		local honest = knockPath(v(0, 3, 0), velocity, true, dt)
		return if dt >= 0.05 then v(0, honest.Y, -38) else honest
	end)
	assert(#Boot.hitsOn(s, ava, start + 1e-3) >= 1, "the chase M1 missed a victim spoofing down the knock path")
end

cases["knock (control): an honest Fire Ring victim at 150 ms ping is never struck"] = function(world)
	local s, player, ava, source = setup(world, 0.15)
	hitWith(s, source, ava, FIRE_RING)
	local start = world.now
	local velocity = knockVelocity(world, player)
	local strikes, behind = play(world, s, ava, start, 1, function(dt)
		return knockPath(v(0, 3, 0), velocity, true, dt - 0.15)
	end, function(trusted, dt)
		return (trusted - knockPath(v(0, 3, 0), velocity, true, dt - 0.15)).Magnitude
	end)
	assert(strikes == 0, `an honest lagging knocked victim took {strikes} strike(s)`)
	assert(behind < 1, `the trusted spot left the honest body by {behind} studs`)
end

-- ───────── Yellow 1: stun-only hits keep the jump ─────────

local function jumpY(dt: number): number
	return math.max(3, 3 + 50 * dt - GRAVITY / 2 * dt * dt)
end

cases["knock: an M1 (stun only) 0.05 s into a jump doesn't strike the rest of the jump"] = function(world)
	local s, _, ava, source = setup(world)
	local start = world.now
	local hit = false
	local strikes, off = 0, 0
	for _ = 1, 42 do
		local dt = world.now - start
		if not hit and dt >= 0.05 then
			hitWith(s, source, ava, M1)
			hit = true
		end
		local y = jumpY(dt)
		ava.model:PivotTo(CFrame.lookAt(v(0, y, 0), v(0, y, -1)))
		world.advance(1 / 60)
		strikes = math.max(strikes, ava.strikes)
		off = math.max(off, math.abs(s.Fighter.trustedPosition(ava, world.now).Y - jumpY(world.now - start)))
	end
	assert(strikes == 0, `an honest jump took {strikes} strike(s) after a stun-only M1`)
	assert(off < 2.5, `the trusted height left the honest jump by {off} studs`)
end

cases["knock (control): an M1 (stun only) on a grounded player is never struck"] = function(world)
	local s, _, ava, source = setup(world)
	hitWith(s, source, ava, M1)
	local strikes = play(world, s, ava, world.now, 1, function()
		return v(0, 3, 0)
	end)
	assert(strikes == 0, `a grounded stunned player took {strikes} strike(s)`)
end

-- ───────── Yellow 2: ragdoll knocks are set-once (no drive) ─────────

cases["knock: a Comet Dive (lift 36, ragdoll) victim spoofing to the modeled peak stays near the real arc"] = function(
	world
)
	local s, player, ava, source = setup(world)
	hitWith(s, source, ava, COMET_DIVE)
	local start = world.now
	local velocity = knockVelocity(world, player)
	local _, above = play(world, s, ava, start, 0.4, function(dt)
		local honest = knockPath(v(0, 3, 0), velocity, true, dt)
		return v(honest.X, 3 + 8.4, honest.Z)
	end, function(trusted, dt)
		-- Over the rise only (peak at 36 / g = 0.18 s): holding the peak afterwards is the deferred air-walk item.
		return if dt <= 0.18 then trusted.Y - knockPath(v(0, 3, 0), velocity, true, dt).Y else -math.huge
	end)
	assert(above < 2.6, `the trusted height ran {above} studs above the real ragdoll arc`)
end

cases["knock (control): an honest Comet Dive victim follows its arc with no strikes"] = function(world)
	local s, player, ava, source = setup(world)
	hitWith(s, source, ava, COMET_DIVE)
	local start = world.now
	local velocity = knockVelocity(world, player)
	local strikes, off = play(world, s, ava, start, 1, function(dt)
		return knockPath(v(0, 3, 0), velocity, true, dt)
	end, function(trusted, dt)
		return (trusted - knockPath(v(0, 3, 0), velocity, true, dt)).Magnitude
	end)
	assert(strikes == 0, `an honest ragdolled victim took {strikes} strike(s)`)
	assert(off < 1, `the trusted spot left the honest body by {off} studs`)
end

-- ───────── Yellow 3: grant clocks behind by the round trip ─────────

cases["knock: a Launcher victim at 150 ms ping can't sit a round trip ahead of its real arc"] = function(world)
	local s, player, ava, source = setup(world, 0.15)
	hitWith(s, source, ava, LAUNCHER)
	local start = world.now
	local velocity = knockVelocity(world, player)
	local _, above = play(world, s, ava, start, 0.35, function()
		return v(0, 3 + 15, 0)
	end, function(trusted, dt)
		return trusted.Y - knockPath(v(0, 3, 0), velocity, false, dt - 0.15).Y
	end)
	assert(above < 5, `the trusted height ran {above} studs above the lagged real arc`)
end

cases["knock (control): an honest Launcher victim at 150 ms ping (arc a round trip late) is never struck"] = function(
	world
)
	local s, player, ava, source = setup(world, 0.15)
	hitWith(s, source, ava, LAUNCHER)
	local start = world.now
	local velocity = knockVelocity(world, player)
	local strikes, below = play(world, s, ava, start, 1, function(dt)
		return knockPath(v(0, 3, 0), velocity, false, dt - 0.15)
	end, function(trusted, dt)
		return knockPath(v(0, 3, 0), velocity, false, dt - 0.15).Y - trusted.Y
	end)
	assert(strikes == 0, `an honest lagging launched victim took {strikes} strike(s)`)
	assert(below < 0.5, `the trusted height fell {below} studs below the honest body`)
end

cases["knock (control): an honest Launcher victim at 300 ms ping is never struck"] = function(world)
	local s, player, ava, source = setup(world, 0.3)
	hitWith(s, source, ava, LAUNCHER)
	local start = world.now
	local velocity = knockVelocity(world, player)
	local strikes = play(world, s, ava, start, 1.2, function(dt)
		return knockPath(v(0, 3, 0), velocity, false, dt - 0.3)
	end)
	assert(strikes == 0, `an honest 300 ms launched victim took {strikes} strike(s)`)
end

return cases
