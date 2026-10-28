--!strict
-- Hitbox geometry in the attacker's local space (x right, y up, -z forward, like Roblox CFrames).
-- The server converts world positions with CFrame:PointToObjectSpace and asks these pure questions,
-- so the maths is unit-tested without Roblox.
local Types = require("../Data/Types")

local Hitbox = {}

-- Centre of the box relative to the attacker root, in local space.
function Hitbox.center(box: Types.Box): (number, number, number)
	return 0, box.up or 0, -box.forward
end

-- Does a sphere of `radius` at local point (lx, ly, lz) touch the box? (Box-vs-sphere: clamp the point
-- into the box and compare the distance.)
function Hitbox.touches(box: Types.Box, lx: number, ly: number, lz: number, radius: number): boolean
	if lx ~= lx or ly ~= ly or lz ~= lz then
		return false
	end
	local cx, cy, cz = Hitbox.center(box)
	local dx, dy, dz = lx - cx, ly - cy, lz - cz
	local hx, hy, hz = box.x * 0.5, box.y * 0.5, box.z * 0.5
	local qx = dx - math.clamp(dx, -hx, hx)
	local qy = dy - math.clamp(dy, -hy, hy)
	local qz = dz - math.clamp(dz, -hz, hz)
	return qx * qx + qy * qy + qz * qz <= radius * radius
end

-- Farthest reach of a box in front of the attacker (used by the combo simulator and the AI dummies).
function Hitbox.reach(box: Types.Box): number
	return box.forward + box.z * 0.5
end

-- Is the attacker in the defender's front arc? `dot` = dot(defenderLook, unit(attacker - defender)).
function Hitbox.inFrontArc(dot: number, arcDot: number): boolean
	return dot == dot and dot > arcDot
end

-- Closest distance from point p to the segment a->b (projectile sweeps). Plain numbers for Lune.
function Hitbox.segmentDistance(
	ax: number,
	ay: number,
	az: number,
	bx: number,
	by: number,
	bz: number,
	px: number,
	py: number,
	pz: number
): number
	local abx, aby, abz = bx - ax, by - ay, bz - az
	local lengthSq = abx * abx + aby * aby + abz * abz
	local t = 0
	if lengthSq > 0 then
		t = math.clamp(((px - ax) * abx + (py - ay) * aby + (pz - az) * abz) / lengthSq, 0, 1)
	end
	local cx, cy, cz = ax + abx * t - px, ay + aby * t - py, az + abz * t - pz
	return math.sqrt(cx * cx + cy * cy + cz * cz)
end

return table.freeze(Hitbox)
