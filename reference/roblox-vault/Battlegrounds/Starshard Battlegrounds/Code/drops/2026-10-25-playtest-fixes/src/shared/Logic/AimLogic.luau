--!strict
-- Free aim (Lead Dev's playtest 2026-10-25: "when you fly, maybe use your powers to shoot down instead of just shooting
-- straight"). The fighter still turns on the flat yaw, but projectiles keep the camera's pitch, and airborne melee /
-- rush moves follow it too. The pitch is clamped per state (Config.Aim): on the ground a shot can't go into your own
-- feet, in the air it can aim almost straight down. Pure math on plain numbers so Lune tests can read it; the server
-- clamps whatever the client sends.
local AimLogic = {}

export type V3 = { x: number, y: number, z: number }
export type Limits = { GroundDown: number, GroundUp: number, AirDown: number, AirUp: number }

-- Pitch of `aim` in degrees (+ up, - down).
function AimLogic.pitchOf(aim: V3): number
	local flatLength = math.sqrt(aim.x * aim.x + aim.z * aim.z)
	return math.deg(math.atan2(aim.y, math.max(flatLength, 1e-6)))
end

-- `aim` with its pitch clamped to this state's limits, as a unit vector. The yaw is kept; an aim with no yaw (straight
-- up or down) uses `facing`'s yaw instead.
function AimLogic.pitched(aim: V3, facing: V3, airborne: boolean, limits: Limits): V3
	local flatLength = math.sqrt(aim.x * aim.x + aim.z * aim.z)
	local fx, fz = 0, -1
	if flatLength > 1e-3 then
		fx, fz = aim.x / flatLength, aim.z / flatLength
	else
		local facingLength = math.sqrt(facing.x * facing.x + facing.z * facing.z)
		if facingLength > 1e-3 then
			fx, fz = facing.x / facingLength, facing.z / facingLength
		end
	end
	local low = if airborne then -limits.AirDown else -limits.GroundDown
	local high = if airborne then limits.AirUp else limits.GroundUp
	local pitch = math.rad(math.clamp(AimLogic.pitchOf(aim), low, high))
	local c = math.cos(pitch)
	return { x = fx * c, y = math.sin(pitch), z = fz * c }
end

return AimLogic
