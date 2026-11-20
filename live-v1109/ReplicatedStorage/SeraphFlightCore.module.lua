-- SeraphFlightCore (Nov 10 2026, assistant task deafae32; the owner 10:34 AM "her PASSIVE should be that she floats down ... her ability
-- should be she floats up fastly in the air and has a cooldown like swimmer or keyboard warrior and she can fly freely ... her
-- flying should feel fluid and easy to control"). Shared numbers + pure maths for Seraph's flight v2 (switch RS.SeraphV2).
-- Used by StarterPlayerScripts.SeraphFlightV2 (client controller), ServerScriptService.SeraphFlightServer (meter authority)
-- and StarterPlayerScripts.SeraphFlightFX (looks). No instances, no state: every function is pure, so it is unit-testable.
local C = {}

-- ===== the flight meter (seconds of flight) =====
C.METER_MAX = 6        -- a full meter = 6 s of flight
C.START_MIN = 1        -- she needs at least 1 s in the meter to take off
C.DRAIN = 1            -- per second while flying
C.REFILL_DELAY = 1     -- refilling starts 1 s after she stops flying
C.REFILL_RATE = 0.75   -- per second (empty -> full in 8 s, plus the 1 s delay)
C.HIT_LOCK = 1         -- a knock mid-flight ends the flight; she can take off again 1 s later

-- ===== flying =====
C.TAKEOFF_SPEED = 110  -- studs/s straight up the moment she takes off ("shoots up fast")
C.TAKEOFF_TIME = 0.45  -- the burst eases out over this long (she rises ~35-40 studs with no input)
C.TAKEOFF_RATE = 2.2   -- vertical easing during the burst (1/s)
C.CRUISE = 48          -- studs/s flat-out (walk is 23)
C.UP = 36              -- studs/s climbing (jump / Space / A held)
C.DOWN = 44            -- studs/s diving (C / B held, or the phone's down button)
C.ACCEL = 5            -- speeding up / turning (1/s, exponential: ~90% of the way in 0.46 s)
C.DECEL = 3.2          -- slowing to a hover with no input (~90% in 0.72 s)
C.VERT_ACCEL = 7       -- up / down respond a bit quicker than turning (~90% in 0.33 s)
C.PITCH_DEAD = 18      -- degrees of camera pitch that still fly level (the default camera looks down a little)
C.PITCH_MAX = 70       -- the steepest climb / dive the camera pitch gives
C.BANK_MAX = 24        -- degrees she leans into a turn
C.LEAN_MAX = 28        -- degrees she leans forward at full speed
C.LAND_DIST = 3.4      -- root-to-ground distance that counts as landed when coming down
C.LAND_MIN_TIME = 0.6  -- no auto-landing in the first 0.6 s (the take-off burst)

-- ===== the passive glide (automatic, no button) =====
C.GLIDE_FALL = 12      -- studs/s: the slowest she falls while gliding (a normal fall reaches 100+)
C.GLIDE_RATE = 6       -- how fast a fast fall eases to the glide speed (1/s): ~0.4 s from a hard fall
C.GLIDE_MIN_DROP = 9   -- only when the ground below is farther than this (a hop on a pillar never glides)
C.GLIDE_KEEP_DROP = 3  -- once gliding, she keeps gliding until the ground is this close
C.GLIDE_TRIGGER_VY = -6 -- and only once she is really falling

-- ===== the arena box (read from Workspace.Arena.ArenaBarrier at run time when present; these are the v990 values) =====
C.CEILING_BOTTOM = 449 -- underside of ArenaBarrier.Ceiling
C.HEAD_ROOM = 6        -- the root stays this far under the ceiling (her head top is ~3 above the root)
C.WALL = { minX = -154, maxX = 554, minZ = -354, maxZ = 354 } -- inner faces of Wall_W/E/N/S
C.WALL_PAD = 4
C.SOFT = 14            -- within this many studs of a limit she is eased to a stop (no bonk, no jitter)

local function expo(rate, dt) return 1 - math.exp(-rate * dt) end
C.expo = expo

function C.approach(v, target, dt, rate)
	return v + (target - v) * expo(rate, dt)
end

-- the box from the arena's own barrier parts (falls back to the numbers above)
function C.boxFrom(arena)
	local box = { top = C.CEILING_BOTTOM - C.HEAD_ROOM, minX = C.WALL.minX + C.WALL_PAD, maxX = C.WALL.maxX - C.WALL_PAD,
		minZ = C.WALL.minZ + C.WALL_PAD, maxZ = C.WALL.maxZ - C.WALL_PAD }
	local ok = pcall(function()
		local ab = arena and arena:FindFirstChild("ArenaBarrier")
		if not ab then return end
		local function face(name, axis, side)
			local p = ab:FindFirstChild(name)
			if not (p and p:IsA("BasePart")) then return nil end
			local c, s = p.CFrame.Position, p.Size
			return c[axis] + side * s[axis] / 2
		end
		local ceil = face("Ceiling", "Y", -1)
		if ceil then box.top = ceil - C.HEAD_ROOM end
		local w = face("Wall_W", "X", 1) if w then box.minX = w + C.WALL_PAD end
		local e = face("Wall_E", "X", -1) if e then box.maxX = e - C.WALL_PAD end
		local n = face("Wall_N", "Z", 1) if n then box.minZ = n + C.WALL_PAD end
		local s = face("Wall_S", "Z", -1) if s then box.maxZ = s - C.WALL_PAD end
	end)
	if not ok then
		box.top = C.CEILING_BOTTOM - C.HEAD_ROOM
	end
	return box
end

-- camera pitch (radians) -> the pitch she flies at: level inside the dead zone, then up to PITCH_MAX
function C.flightPitch(lookY)
	local p = math.deg(math.asin(math.clamp(lookY, -1, 1)))
	local a = math.abs(p)
	if a <= C.PITCH_DEAD then return 0 end
	local t = (a - C.PITCH_DEAD) / (90 - C.PITCH_DEAD)
	return math.rad(math.sign(p) * math.min(C.PITCH_MAX, t * 90 * 1.15))
end

-- desired velocity. look = camera LookVector, fwd/side = move input (-1..1, forward positive), vert = +1 up / -1 down / 0
function C.desired(look, fwd, side, vert)
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 1e-3 then flat = Vector3.new(0, 0, -1) end
	flat = flat.Unit
	local right = Vector3.new(-flat.Z, 0, flat.X)
	local pitch = C.flightPitch(look.Y)
	local fwdDir = flat * math.cos(pitch) + Vector3.new(0, math.sin(pitch), 0)
	local dir = fwdDir * fwd + right * side
	local m = dir.Magnitude
	if m > 1 then dir = dir / m end
	local v = dir * C.CRUISE
	if vert > 0 then
		v = Vector3.new(v.X, math.max(v.Y, C.UP), v.Z)
	elseif vert < 0 then
		v = Vector3.new(v.X, math.min(v.Y, -C.DOWN), v.Z)
	end
	return v
end

-- ease the velocity to zero toward any limit of the box (soft wall); never pushes her INTO a limit
function C.limit(pos, vel, box)
	local x, y, z = vel.X, vel.Y, vel.Z
	local function cap(v, room) -- v toward the limit, room = studs left
		if room <= 0 then return math.min(v, -math.min(8, -room * 4 + 2)) end -- past it (knocked up / lag): drift back in
		if v <= 0 then return v end
		if room < C.SOFT then return math.min(v, room * 4) end
		return v
	end
	y = cap(y, box.top - pos.Y)
	x = cap(x, box.maxX - pos.X)
	x = -cap(-x, pos.X - box.minX)
	z = cap(z, box.maxZ - pos.Z)
	z = -cap(-z, pos.Z - box.minZ)
	return Vector3.new(x, y, z)
end

-- one flight step: returns the new commanded velocity
-- t = seconds since take-off; input = { fwd, side, vert }
function C.step(vel, pos, look, input, dt, t, box)
	local target = C.desired(look, input.fwd or 0, input.side or 0, input.vert or 0)
	local moving = (math.abs(input.fwd or 0) + math.abs(input.side or 0) + math.abs(input.vert or 0)) > 0.05
	local rate = moving and C.ACCEL or C.DECEL
	local nx = C.approach(vel.X, target.X, dt, rate)
	local nz = C.approach(vel.Z, target.Z, dt, rate)
	local ny
	if t < C.TAKEOFF_TIME and (input.vert or 0) >= 0 then
		ny = C.approach(vel.Y, math.max(target.Y, 0), dt, C.TAKEOFF_RATE)
	else
		ny = C.approach(vel.Y, target.Y, dt, ((input.vert or 0) ~= 0) and C.VERT_ACCEL or rate)
	end
	return C.limit(pos, Vector3.new(nx, ny, nz), box)
end

-- facing + lean: yaw from horizontal velocity (or the camera when slow / holding an item), banks into turns, and leans the way
-- she is moving in her own frame (forward = nose down, sideways = a roll), so a strafe never looks like a dive
function C.facing(vel, look, prevYaw, dt, faceCamera)
	local flat = Vector3.new(vel.X, 0, vel.Z)
	local yaw
	if faceCamera or flat.Magnitude < 4 then
		yaw = math.atan2(-look.X, -look.Z)
	else
		yaw = math.atan2(-flat.X, -flat.Z)
	end
	local d = (yaw - prevYaw + math.pi) % (2 * math.pi) - math.pi
	local step = d * expo(10, dt)
	local newYaw = prevYaw + step
	local turnRate = (dt > 0) and (step / dt) or 0
	local fwdDir = Vector3.new(-math.sin(newYaw), 0, -math.cos(newYaw))
	local rightDir = Vector3.new(-fwdDir.Z, 0, fwdDir.X)
	local f = math.clamp(flat:Dot(fwdDir) / C.CRUISE, -1, 1)
	local s = math.clamp(flat:Dot(rightDir) / C.CRUISE, -1, 1)
	local speedA = math.clamp(flat.Magnitude / C.CRUISE, 0, 1)
	local bank = math.clamp(-turnRate * 0.35, -1, 1) * math.rad(C.BANK_MAX) * speedA - s * math.rad(C.BANK_MAX)
	bank = math.clamp(bank, -math.rad(C.BANK_MAX * 1.4), math.rad(C.BANK_MAX * 1.4))
	local lean = -math.rad(C.LEAN_MAX) * f + math.clamp(vel.Y / 60, -1, 1) * math.rad(-10)
	return newYaw, bank, lean
end

-- meter: returns the new meter value (gliding: she is in her passive glide in the air; only read while TuneNov10b is on)
function C.meter(m, dt, flying, sinceStop, gliding)
	if flying then return math.max(0, m - C.DRAIN * dt) end
	if C.tuned then
		-- TuneNov10b: no refill while she is gliding in the air (fly 9 s -> glide down -> land -> refill), so fly / glide / fly can't
		-- keep her up forever; and the meter can never sit above a full one
		if gliding or sinceStop < C.REFILL_DELAY then return math.min(m, C.METER_MAX) end
		return math.min(C.METER_MAX, m + C.TUNE_B.REFILL_RATE * dt)
	end
	if sinceStop < C.REFILL_DELAY then return m end
	return math.min(C.METER_MAX, m + C.REFILL_RATE * dt)
end

-- passive glide: the vertical speed to set after this physics step (nil = leave it alone). g = workspace gravity: the next step
-- takes g*dt off again, so adding it back holds her at exactly -GLIDE_FALL instead of sagging below it
function C.glideVy(vy, dt, g)
	if vy >= -C.GLIDE_FALL + 0.5 then return nil end
	return C.approach(vy, -C.GLIDE_FALL, dt, C.GLIDE_RATE) + (g or 196.2) * dt
end

-- ===== TUNE Nov 10b (the owner 4:44 PM Nov 10: "she has to have maybe like 2-3 seconds more on her flying thing ... make her slow
-- feather like flying thing less broken, rn the slower fall is way too damn slow make it fall down faster") =====
-- SWITCH: ReplicatedStorage.TuneNov10b (BoolValue), read on the server AND on every client. true = the numbers below; false = the
-- v1001 numbers above, instantly. (RS.BalanceNov10 still owns REFILL_RATE for the switch-off case.)
C.TUNE_B = {
	METER_MAX = 9,     -- a full meter = 9 s of flight (was 6)
	REFILL_RATE = 0.9, -- per second, after the same 1 s wait: empty -> full in 10 s (v1001: 0.65/s -> 9.2 s); none while gliding
	GLIDE_FALL = 24,   -- studs/s while gliding (was 12): a pillar top (146) to the water (~20) in ~5.5 s instead of ~10.6 s
	                   -- (real client, 9-25 FPS: 26 here measured 29.4 studs/s, so 24 lands her at ~27)
}
C.BASE_A = { METER_MAX = C.METER_MAX, GLIDE_FALL = C.GLIDE_FALL }
C.tuned = false
function C.setTune(on)
	on = on == true
	C.tuned = on
	C.METER_MAX = on and C.TUNE_B.METER_MAX or C.BASE_A.METER_MAX
	C.GLIDE_FALL = on and C.TUNE_B.GLIDE_FALL or C.BASE_A.GLIDE_FALL
	return on
end
pcall(function()
	local RS = game:GetService("ReplicatedStorage")
	local function upd()
		local b = RS:FindFirstChild("TuneNov10b")
		C.setTune(b ~= nil and b:IsA("BoolValue") and b.Value == true)
	end
	upd()
	task.spawn(function()
		local b = RS:FindFirstChild("TuneNov10b") or RS:WaitForChild("TuneNov10b", 30)
		if b then upd() b:GetPropertyChangedSignal("Value"):Connect(upd) end
	end)
end)

return C
