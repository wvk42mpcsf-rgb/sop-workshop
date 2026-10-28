-- codex/dash-cap: a dash ends at its own distance. Studio v35 measured the front dash from standing at 23.1-23.7
-- studs (spec 18) and the back dash at 23.3 (spec 16): the 81.8 studs/s push kept coasting after its mover was
-- destroyed. Controllers/Motion now caps the horizontal speed at WalkSpeed when the push ends (DashCap.release).
local Config = require("../src/shared/Config")
local Dash = require("../src/shared/Logic/Dash")
local DashCap = require("../src/shared/Logic/DashCap")
local expect = require("./lib/expect")

local cases = {}

local WALK = 16 -- every hero's base WalkSpeed (Config.Heroes walkSpeed); attack / block phases are slower
local TOLERANCE = 1.1 -- the spec: within 10% of Config.Dash's distance
-- The v35 back dash (72.7 studs/s) coasted 7.3 studs, a softer brake (~360) than the front fit: the bounds below
-- also hold at this slowest brake.
local SLOWEST_BRAKE = 350

local function travel(direction: number, moveSpeed: number, capped: boolean, brake: number?): number
	return DashCap.travel(Dash.distance(direction, 100, 100), Config.Dash.Duration, WALK, moveSpeed, capped, brake)
end

cases["release caps the horizontal speed at WalkSpeed, same direction, Y kept"] = function()
	local x, y, z = DashCap.release(0, 7, -81.8, 16)
	expect.truthy(math.abs(x) < 1e-9 and math.abs(z + 16) < 1e-9, `front push capped to 16, got {x},{z}`)
	expect.equal(y, 7, "vertical kept (a hop still falls normally)")
	x, y, z = DashCap.release(30, -4, 40, 10) -- 50 studs/s diagonal
	expect.truthy(math.abs(math.sqrt(x * x + z * z) - 10) < 1e-9, "diagonal capped to 10")
	expect.truthy(math.abs(x / z - 30 / 40) < 1e-9, "direction kept")
	expect.equal(y, -4)
end

cases["release leaves walking speed alone and treats bad walk speeds as 0"] = function()
	local x, y, z = DashCap.release(3, 1, -9, 16)
	expect.truthy(x == 3 and y == 1 and z == -9, "already under WalkSpeed: untouched")
	x, y, z = DashCap.release(0, 2, -80, 0)
	expect.truthy(x == 0 and y == 2 and z == 0, "WalkSpeed 0 (stunned): stops flat, keeps Y")
	x, _, z = DashCap.release(0, 0, -80, -5)
	expect.truthy(x == 0 and z == 0, "negative WalkSpeed counts as 0")
	x, _, z = DashCap.release(0, 0, -80, 0 / 0)
	expect.truthy(x == 0 and z == 0, "NaN WalkSpeed counts as 0")
end

cases["travel model reproduces the v35 overshoot without the cap (control)"] = function()
	-- Studio v35: front 23.1-23.7, back 23.3 from standing; each sits between the two brake fits.
	local front = travel(Dash.FORWARD, 0, false)
	expect.truthy(front > 22.5 and front < 24.5, `uncapped front from standing ~23.4 (Studio), model {front}`)
	local backFast, backSlow = travel(Dash.BACK, 0, false), travel(Dash.BACK, 0, false, SLOWEST_BRAKE)
	expect.truthy(backFast <= 23.3 and backSlow >= 23.3, `uncapped back 23.3 (Studio) in [{backFast}, {backSlow}]`)
	expect.truthy(backFast > 16 * TOLERANCE, "uncapped back overshoots 16 + 10% at either brake")
	expect.truthy(travel(Dash.FORWARD, WALK, false) > 18 * TOLERANCE, "uncapped front from running overshoots too")
end

cases["front dash <= 18 + 10% from standing and from running"] = function()
	local limit = Config.Dash.FrontDistance * TOLERANCE
	for _, brake in { DashCap.BRAKE, SLOWEST_BRAKE } do
		local standing = travel(Dash.FORWARD, 0, true, brake)
		local running = travel(Dash.FORWARD, WALK, true, brake)
		expect.truthy(standing <= limit, `front from standing {standing} > {limit}`)
		expect.truthy(running <= limit, `front from running {running} > {limit}`)
		expect.truthy(standing >= Config.Dash.FrontDistance, "still the full 18 (no short dash)")
		expect.truthy(running >= Config.Dash.FrontDistance, "still the full 18 (no short dash)")
	end
end

cases["back dash <= 16 + 10% from standing and from running"] = function()
	local limit = Config.Dash.BackDistance * TOLERANCE
	for _, brake in { DashCap.BRAKE, SLOWEST_BRAKE } do
		local standing = travel(Dash.BACK, 0, true, brake)
		local running = travel(Dash.BACK, WALK, true, brake)
		expect.truthy(standing <= limit, `back from standing {standing} > {limit}`)
		expect.truthy(running <= limit, `back from running {running} > {limit}`)
		expect.truthy(standing >= Config.Dash.BackDistance, "still the full 16")
	end
end

cases["side dashes stay inside 12 + 10% too"] = function()
	local limit = Config.Dash.SideDistance * TOLERANCE
	expect.truthy(travel(Dash.LEFT, 0, true) <= limit, "side from standing")
	expect.truthy(travel(Dash.RIGHT, WALK, true) <= limit, "side from running")
end

cases["the server's dash grant still covers the capped travel (speed x (duration + PushMomentum))"] = function()
	for _, direction in { Dash.FORWARD, Dash.BACK, Dash.LEFT } do
		local distance = Dash.distance(direction, 100, 100)
		local speed = distance / Config.Dash.Duration
		local grant = speed * (Config.Dash.Duration + Config.Movement.PushMomentum)
		local worst = travel(direction, 0, true, SLOWEST_BRAKE)
		expect.truthy(worst <= grant, `dash {direction}: capped travel {worst} past the grant {grant}`)
	end
end

-- codex/dash-distance: a push simulated frame by frame. The mover moves the body at the current speed for each
-- frame; on each Heartbeat after it DashCap.pushSpeed picks the next frame's speed or stops. `timerAt` = when the
-- backstop timer actually lands (Studio v36: the push ended ~0.28 s after the press, not 0.22). `byDistance`
-- false = the v36 behaviour (only the timer). Returns the studs the push covered.
local function push(distance: number, frames: { number }, timerAt: number, byDistance: boolean): number
	local speed = distance / Config.Dash.Duration
	local travelled, now, current = 0, 0, speed
	for _, dt in frames do
		travelled += current * dt
		now += dt
		if now >= timerAt - 1e-9 then
			break
		end
		if byDistance then
			local nextSpeed = DashCap.pushSpeed(travelled, distance, speed, dt)
			if not nextSpeed then
				break
			end
			current = nextSpeed
		end
	end
	return travelled
end

local function steady(fps: number): { number }
	local frames = {}
	for i = 1, math.ceil(fps) do
		frames[i] = 1 / fps
	end
	return frames
end

local function jittery(): { number }
	local frames, seed = {}, 36
	for i = 1, 120 do
		seed = (seed * 1103515245 + 12345) % 2147483648 -- fixed LCG (Lune has no Random)
		frames[i] = 1 / (30 + 45 * seed / 2147483648) -- 30-75 FPS, every frame different
	end
	return frames
end

local STUDIO_TIMER = 0.283 -- Studio v36: the push mover was still there 0.283 s after the press

cases["push control: a late timer alone overshoots (Studio v36 front 20.1-20.8)"] = function()
	local front = push(Config.Dash.FrontDistance, steady(60), STUDIO_TIMER, false)
	expect.truthy(front > Config.Dash.FrontDistance * TOLERANCE, `timer-only front at 0.283 s: {front}`)
end

cases["push stops by distance: front 18 / back 16 / side 12 within +10% at 30-144 FPS and jitter"] = function()
	for _, direction in { Dash.FORWARD, Dash.BACK, Dash.LEFT } do
		local distance = Dash.distance(direction, 100, 100)
		for _, frames in { steady(30), steady(60), steady(144), jittery() } do
			local covered = push(distance, frames, STUDIO_TIMER, true)
			expect.truthy(covered <= distance * TOLERANCE, `dash {direction}: {covered} > {distance} + 10%`)
			expect.truthy(covered >= distance - 0.1, `dash {direction}: only {covered} of {distance}`)
		end
	end
end

cases["push: the timer is still the backstop (blocked by a wall, distance never reached)"] = function()
	local speed = Config.Dash.FrontDistance / Config.Dash.Duration
	expect.truthy(DashCap.pushSpeed(0, Config.Dash.FrontDistance, speed, 1 / 60) == speed, "full speed at the start")
	expect.truthy(DashCap.pushSpeed(5, Config.Dash.FrontDistance, speed, 1 / 60) == speed, "full speed mid-push")
	expect.truthy(DashCap.pushSpeed(18, 18, speed, 1 / 60) == nil, "stops at the distance")
	expect.truthy(DashCap.pushSpeed(25, 18, speed, 1 / 60) == nil, "stops past it")
	local last = DashCap.pushSpeed(17.5, 18, speed, 1 / 60) :: number
	expect.truthy(math.abs(last - 30) < 1e-9, `last frame lands on the distance (0.5 studs in 1/60 s), got {last}`)
	expect.truthy(DashCap.pushSpeed(0 / 0, 18, speed, 1 / 60) == nil, "NaN travel stops")
	expect.truthy(DashCap.pushSpeed(1, 18, speed, 0) == speed, "a 0 dt keeps the speed (no divide by 0)")
end

-- codex/dash-blocked: Studio v37 replay of v36 run #7: a front Lunge into a Grove hedge (no server snap).
cases["blocked: a frame that covers under 35% of its commanded travel is blocked; normal frames never are"] = function()
	local speed = Config.Dash.FrontDistance / Config.Dash.Duration
	local dt = 1 / 60
	expect.truthy(not DashCap.blocked(speed * dt, speed, dt), "a full frame is not blocked")
	expect.truthy(not DashCap.blocked(speed * dt * 0.5, speed, dt), "half a frame (a slope, a bump) is not blocked")
	expect.truthy(DashCap.blocked(0.34, speed, dt), "Studio v37 hedge: 0.34 of 1.36 studs is blocked")
	expect.truthy(DashCap.blocked(-0.26, speed, dt), "pushed back is blocked")
	expect.truthy(DashCap.blocked(0 / 0, speed, dt), "NaN travel is blocked")
	expect.truthy(not DashCap.blocked(0, speed, 0), "a 0 dt is not judged")
	expect.truthy(not DashCap.blocked(0, 0.5, dt), "a near-zero push is not judged")
	-- the last frame is slowed to land on the distance: judged against what it was told to move
	expect.truthy(not DashCap.blocked(0.5, 30, dt), "the slowed last frame moving its 0.5 studs is fine")
end

cases["blocked: an unobstructed push never trips it (30-144 FPS and jitter, front / back / side)"] = function()
	for _, direction in { Dash.FORWARD, Dash.BACK, Dash.LEFT } do
		local distance = Dash.distance(direction, 100, 100)
		local speed = distance / Config.Dash.Duration
		for _, frames in { steady(30), steady(60), steady(144), jittery() } do
			local travelled, current = 0, speed
			for _, dt in frames do
				local moved = current * dt
				travelled += moved
				expect.truthy(
					not DashCap.blocked(moved, current, dt),
					`dash {direction}: a clear frame read as blocked`
				)
				local nextSpeed = DashCap.pushSpeed(travelled, distance, speed, dt)
				if not nextSpeed then
					break
				end
				current = nextSpeed
			end
		end
	end
end

cases["wall: the push slows to stop WALL_GAP short of a surface ahead, and looks two frames ahead"] = function()
	local speed = Config.Dash.FrontDistance / Config.Dash.Duration
	local dt = 1 / 60
	expect.truthy(
		math.abs(DashCap.lookahead(speed, dt) - (speed * dt * 2 + DashCap.WALL_GAP)) < 1e-9,
		"two frames + gap"
	)
	expect.truthy(DashCap.lookahead(speed, 0 / 0) > DashCap.WALL_GAP, "a NaN dt still looks ahead")
	expect.truthy(DashCap.wallSpeed(speed, 10, dt) == speed, "far away: full speed")
	local slowed = DashCap.wallSpeed(speed, DashCap.WALL_GAP + 0.5, dt) :: number
	expect.truthy(math.abs(slowed - 30) < 1e-9, `0.5 studs of room in 1/60 s = 30 studs/s, got {slowed}`)
	expect.truthy(DashCap.wallSpeed(speed, DashCap.WALL_GAP, dt) == nil, "at the gap: stop")
	expect.truthy(DashCap.wallSpeed(speed, 0.2, dt) == nil, "inside the gap: stop")
	expect.truthy(DashCap.wallSpeed(speed, 0 / 0, dt) == nil, "NaN distance: stop")
	expect.truthy(DashCap.wallSpeed(speed, 10, 0) == speed, "a 0 dt keeps the speed")
end

return cases
