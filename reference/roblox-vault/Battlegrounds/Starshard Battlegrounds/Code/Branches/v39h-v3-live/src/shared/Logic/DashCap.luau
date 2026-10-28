--!strict
-- codex/dash-cap: a lunge (dash, rush, M1 step) ends at its own distance. Controllers/Motion drives a lunge with an
-- unlimited-force LinearVelocity at distance / duration (front dash 18 / 0.22 = 81.8 studs/s). When that mover was
-- destroyed the root KEPT the 81.8 studs/s and coasted on while the Humanoid braked: Studio v35 measured a front
-- dash from standing at 23.1-23.7 studs (spec 18) and a back dash at 23.3 (spec 16). Now the moment the push ends
-- the horizontal speed is capped at the Humanoid's WalkSpeed (the vertical part is kept, so a hop still falls).
-- The server's grant (Fighter.allowSpeed: speed x (duration + Movement.PushMomentum)) already allows less than
-- the old coast, so a capped dash only lands further inside it.
local DashCap = {}

-- Humanoid ground braking (studs/s^2) fitted to the v35 Studio runs: 81.8 studs/s coasted 5.1-5.7 studs. Used
-- only by the travel model below (tests), never at runtime. The lower end of the fit, so the model over-estimates.
DashCap.BRAKE = 580

-- The velocity a lunge leaves behind when its push ends: horizontal speed at most `walkSpeed`, same direction,
-- vertical untouched. A negative or NaN walk speed counts as 0.
function DashCap.release(x: number, y: number, z: number, walkSpeed: number): (number, number, number)
	local cap = if walkSpeed == walkSpeed then math.max(0, walkSpeed) else 0
	local flat = math.sqrt(x * x + z * z)
	if flat <= cap or flat ~= flat then
		if flat ~= flat then
			return 0, y, 0
		end
		return x, y, z
	end
	local k = if flat > 0 then cap / flat else 0
	return x * k, y, z * k
end

-- A dash's own travel along its direction (studs): the driven part (the mover holds distance / duration exactly,
-- whatever the player was doing), plus the coast the Humanoid brakes away after the push ends, measured above the
-- speed the player keeps moving at (`moveSpeed`: 0 from standing, WalkSpeed when running the same way).
-- `capped` = the codex/dash-cap release; false = the old behaviour (the full push speed coasts).
function DashCap.travel(
	distance: number,
	duration: number,
	walkSpeed: number,
	moveSpeed: number,
	capped: boolean,
	brake: number?
): number
	local push = if duration > 0 then distance / duration else 0
	local left = push
	if capped then
		left = select(1, DashCap.release(push, 0, 0, walkSpeed))
	end
	local over = math.max(0, left - math.max(0, moveSpeed))
	local a = brake or DashCap.BRAKE
	return distance + over * over / (2 * a)
end

-- codex/dash-distance: Studio v36 still measured the front dash at 20.1-20.8 studs with no coast: the push itself ran
-- past 0.22 s (the timer resumes on a later frame). So Controllers/Motion also stops a lunge's push by the distance
-- it has covered, checked every Heartbeat (the timer stays as the backstop). Below this many studs left it stops.
DashCap.STOP_EPSILON = 0.05

-- The horizontal speed to push at for the coming frame, or nil to stop the push now. `travelled` = studs covered
-- along the push so far, `distance` = speed x duration, `dt` = the last frame's length (the best guess for the
-- next). Full speed until less than one frame of travel is left, then just enough to land on the distance.
function DashCap.pushSpeed(travelled: number, distance: number, speed: number, dt: number): number?
	local left = distance - travelled
	if left ~= left or left <= DashCap.STOP_EPSILON then
		return nil
	end
	if dt ~= dt or dt <= 0 then
		return speed
	end
	return math.min(speed, left / dt)
end

-- codex/dash-blocked: Studio v37 (A6 replay) reproduced the v36 "run #7" 130 studs/s jump: a front Lunge driven into a
-- Grove hedge. No server snap (no scripted CFrame set on the server); the mover kept pushing at ~82 studs/s into the
-- hedge until the late timer (~0.28 s), the physics spiked to 104-133 studs/s and the fighter tumbled into Freefall.
-- A push whose frame covered less than this share of what it was told to move counts as blocked; Motion ends it
-- after BLOCKED_FRAMES such frames in a row.
DashCap.BLOCKED_RATIO = 0.35
DashCap.BLOCKED_FRAMES = 2

-- Was this frame blocked? `moved` = studs covered along the push this frame, `commanded` = the push speed set for it.
function DashCap.blocked(moved: number, commanded: number, dt: number): boolean
	if dt ~= dt or dt <= 0 or commanded ~= commanded or commanded <= 1 then
		return false
	end
	return not (moved >= commanded * dt * DashCap.BLOCKED_RATIO)
end

-- codex/dash-blocked (Studio v38c): stopping after the contact still left the body sunk into the hedge, and the
-- physics threw it back out at 114-150 studs/s (FallingDown). So the push also looks ahead each frame and slows to
-- stop this far (studs, root centre to the surface) short of anything solid in its path, never touching it at speed.
DashCap.WALL_GAP = 1.5

-- How far ahead (studs) to look this frame: two frames of travel at `speed`, plus the gap.
function DashCap.lookahead(speed: number, dt: number): number
	local frame = if dt == dt and dt > 0 then dt else 1 / 60
	return math.max(0, speed) * frame * 2 + DashCap.WALL_GAP
end

-- The speed for the coming frame with a solid surface `hitDistance` studs ahead, or nil to stop the push now.
function DashCap.wallSpeed(speed: number, hitDistance: number, dt: number): number?
	local room = hitDistance - DashCap.WALL_GAP
	if room ~= room or room <= DashCap.STOP_EPSILON then
		return nil
	end
	if dt ~= dt or dt <= 0 then
		return speed
	end
	return math.min(speed, room / dt)
end

return table.freeze(DashCap)
