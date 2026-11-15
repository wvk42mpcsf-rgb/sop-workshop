-- ItemCombat. Pure decisions for the roster gaps. No game services.
-- Roster20Server applies these. Lune tests call them directly.
local M = {}

-- A surface pulls the caster to a stand-off along the normal.
-- A character hit yanks that character toward the caster.
M.GRAPPLE_STANDOFF = 3.5
M.YANK_STANDOFF = 4

function M.grapplePlan(kind)
	if kind == "player" then
		return { ok = true, mode = "yank", standoff = M.YANK_STANDOFF }
	end
	if kind == "surface" then
		return { ok = true, mode = "pull", standoff = M.GRAPPLE_STANDOFF }
	end
	return { ok = false, mode = "miss" }
end

function M.grapplePoint(hx, hy, hz, nx, ny, nz, standoff)
	local n = math.sqrt(nx * nx + ny * ny + nz * nz)
	if n < 1e-6 then
		return hx, hy, hz
	end
	local s = (standoff or M.GRAPPLE_STANDOFF) / n
	return hx + nx * s, hy + ny * s, hz + nz * s
end

-- Flat cone in front of the fan. Continuous: a body inside the cone is pushed every step.
function M.inCone(ox, oy, oz, fx, fz, px, py, pz, length, dotMin, ySlack)
	local dx, dz = px - ox, pz - oz
	local dist = math.sqrt(dx * dx + dz * dz)
	if dist < 0.5 or dist > (length or 24) then
		return false
	end
	if math.abs(py - oy) > (ySlack or 6) then
		return false
	end
	local face = math.sqrt(fx * fx + fz * fz)
	if face < 1e-6 then
		return false
	end
	local dot = (dx * fx + dz * fz) / (dist * face)
	return dot >= (dotMin or 0.55)
end

-- Power is studs of push per second, spread across the wind's lifetime. Not a burst of full hits.
function M.fanImpulse(power, dt)
	if type(power) ~= "number" or type(dt) ~= "number" then
		return 0
	end
	if dt <= 0 then
		return 0
	end
	return power * math.min(dt, 0.05)
end

-- Any knockback entry point is blocked. The old wrap only saw N9.hit.
M.KNOCK_SOURCES = { "N9.hit", "push", "pushItem", "melee", "blessing", "velocity" }

function M.bubbleBlocks(source)
	if source == nil then
		return true
	end
	return type(source) == "string"
end

-- ScaleTo is preferred. R15 without a working ScaleTo uses the four BodyScale values.
function M.giantScale(base, factor, canScaleTo)
	local b = (type(base) == "number" and base > 0) and base or 1
	local f = (type(factor) == "number" and factor > 0) and factor or 1.45
	local scale = b * f
	if canScaleTo then
		return { method = "ScaleTo", scale = scale }
	end
	return {
		method = "BodyScale",
		scale = scale,
		BodyWidthScale = scale,
		BodyHeightScale = scale,
		BodyDepthScale = scale,
		HeadScale = scale,
	}
end

-- After a ScaleTo attempt, a mismatch means the call did not stick (typical of some R15 rigs).
function M.scaleStuck(requested, observed)
	if type(observed) ~= "number" then
		return false
	end
	return math.abs(observed - requested) < 0.05
end

M.LOOT_WEIGHT = { Common = 10, Rare = 5, Epic = 2, Legendary = 1 }

function M.lootWeight(tier)
	return M.LOOT_WEIGHT[tier] or 1
end

function M.weightedPick(entries, rng)
	if type(entries) ~= "table" or #entries == 0 then
		return nil
	end
	local total = 0
	for _, e in ipairs(entries) do
		total += M.lootWeight(e.tier)
	end
	if total <= 0 then
		return entries[1].name
	end
	local roll = (rng or math.random)() * total
	local acc = 0
	for _, e in ipairs(entries) do
		acc += M.lootWeight(e.tier)
		if roll < acc then
			return e.name
		end
	end
	return entries[#entries].name
end

return M
