--!strict
-- A tiny fake map for Lune: axis-aligned boxes and a raycast with the same shape as the server's map cast
-- (first hit position and surface normal, fighters never included). Used by the traversal tests.
local Traverse = require("../../src/shared/Logic/Traverse")

type V3 = Traverse.V3
export type Box = { min: V3, max: V3 }

local world = {}

function world.box(x0: number, y0: number, z0: number, x1: number, y1: number, z1: number): Box
	return {
		min = Traverse.v(math.min(x0, x1), math.min(y0, y1), math.min(z0, z1)),
		max = Traverse.v(math.max(x0, x1), math.max(y0, y1), math.max(z0, z1)),
	}
end

-- A 200 x 200 floor whose top is y = 0 (optionally only up to z <= floorEndZ: a ledge).
function world.floor(floorEndZ: number?): Box
	return world.box(-100, -2, -100, 100, 0, floorEndZ or 100)
end

local AXES = { "x", "y", "z" }

-- Ray vs boxes (slab method). Returns the nearest hit within the segment and its face normal.
function world.cast(boxes: { Box }): (Traverse.Cast, { number })
	local calls = { 0 }
	local function cast(origin: V3, direction: V3): (V3?, V3?)
		calls[1] += 1
		local best: number? = nil
		local bestNormal: V3? = nil
		for _, b in boxes do
			local tmin, tmax = 0, 1
			local normal: V3? = nil
			local ok = true
			for _, axis in AXES do
				local o = (origin :: any)[axis] :: number
				local d = (direction :: any)[axis] :: number
				local lo = (b.min :: any)[axis] :: number
				local hi = (b.max :: any)[axis] :: number
				if math.abs(d) < 1e-9 then
					if o < lo or o > hi then
						ok = false
						break
					end
				else
					local t1, t2 = (lo - o) / d, (hi - o) / d
					local sign = -1
					if t1 > t2 then
						t1, t2 = t2, t1
						sign = 1
					end
					if t1 > tmin then
						tmin = t1
						local n = Traverse.v(0, 0, 0);
						(n :: any)[axis] = sign
						normal = n
					end
					tmax = math.min(tmax, t2)
					if tmin > tmax then
						ok = false
						break
					end
				end
			end
			if ok and normal and (best == nil or tmin < best) then
				best, bestNormal = tmin, normal
			end
		end
		if best then
			return Traverse.v(
				origin.x + direction.x * best,
				origin.y + direction.y * best,
				origin.z + direction.z * best
			),
				bestNormal
		end
		return nil, nil
	end
	return cast, calls
end

return world
