-- Lead Dev's Codex, 2026-10-23. Review-only, screen-independent geometry checks.
-- All rectangles must use the SAME rendered pixel coordinate system.
local Probe = {}
Probe.cases = {
	{ name = "portrait-320", w = 320, h = 700 },
	{ name = "portrait-390", w = 390, h = 700 },
	{ name = "landscape-320-high", w = 844, h = 320 },
}

local function valid(r)
	assert(type(r) == "table", "rectangle required")
	for _, key in { "x", "y", "w", "h" } do
		local n = r[key]
		assert(type(n) == "number" and n == n and math.abs(n) < math.huge, "finite rectangle required")
	end
	assert(r.w >= 0 and r.h >= 0, "negative rectangle size")
	return r
end

function Probe.intersect(a, b)
	valid(a)
	valid(b)
	local x, y = math.max(a.x, b.x), math.max(a.y, b.y)
	return {
		x = x,
		y = y,
		w = math.max(0, math.min(a.x + a.w, b.x + b.w) - x),
		h = math.max(0, math.min(a.y + a.h, b.y + b.h) - y),
	}
end

-- targets: {id, rect, clips={rect,...}, hidden?, unsupported?}.
-- Include every currently actionable control. Hidden controls do not count as coverage.
-- A required id must be visible and >=44px in BOTH axes, even inside a scroll view.
function Probe.inspect(safe, targets, required)
	valid(safe)
	assert(safe.w > 0 and safe.h > 0, "empty safe area")
	local result = { ok = true, checked = 0, hidden = 0, issues = {}, targets = {} }
	local seen, passed = {}, {}
	local function issue(id, reason)
		result.ok = false
		table.insert(result.issues, { id = id, reason = reason })
	end
	for _, target in targets do
		assert(type(target.id) == "string" and not seen[target.id], "unique target ids required")
		seen[target.id] = true
		if target.hidden then
			result.hidden += 1
			continue
		end
		result.checked += 1
		local visible = Probe.intersect(safe, valid(target.rect))
		for _, clip in target.clips or {} do
			visible = Probe.intersect(visible, clip)
		end
		-- Floating subtraction at a nonzero origin can represent an exact44 as43.99999999999999.
		local fits = visible.w + 1e-6 >= 44 and visible.h + 1e-6 >= 44 and not target.unsupported
		table.insert(result.targets, { id = target.id, visible = visible, ok = fits })
		passed[target.id] = fits
		if target.unsupported then
			issue(target.id, "unsupported geometry: " .. target.unsupported)
		elseif not fits then
			issue(target.id, string.format("visible %.3f x %.3f; requires >=44 x44", visible.w, visible.h))
		end
	end
	if result.checked == 0 then
		issue("screen", "no visible targets checked")
	end
	for _, id in required or {} do
		if not passed[id] then
			issue(id, "required control missing, hidden, clipped or unsupported")
		end
	end
	return result
end

-- build(case) returns safeRect, targets, requiredIds. Recompute layout per case;
-- reusing a snapshot at another viewport size cannot establish responsive behavior.
function Probe.matrix(build)
	local reports = {}
	for _, case in Probe.cases do
		local safe, targets, required = build(case)
		table.insert(reports, { name = case.name, result = Probe.inspect(safe, targets, required) })
	end
	return reports
end

return Probe
