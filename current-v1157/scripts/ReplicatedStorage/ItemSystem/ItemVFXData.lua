-- ItemVFXData. Pure timings and shape lists for the 20 item effects.
-- The Roblox player is ItemVFX_Roster20 (ModuleScript). This file is what the Lune tests check.
-- Snap is 1–2 frames (~0.06 s). Dissipation is a shrink, at least 0.5 s.
-- Marked strikes (meteor) warn longer than the usual 0.2–0.5 s anticipation so you can leave the circle.
local M = {}

M.SNAP = 0.06
M.HOLD = 0.08
M.DISSIPATE = 0.55

local function comp(anticipation, shapes, palette, marked)
	return {
		anticipation = anticipation,
		snap = M.SNAP,
		hold = M.HOLD,
		dissipate = M.DISSIPATE,
		shapes = shapes,
		palette = palette,
		marked = marked == true,
		cast = shapes[1],
		impact = "flash",
		ending = "shrink",
	}
end

-- shapes: the first entries are meshes (volume). "sparks" / "embers" are the particle accents.
M.COMPOSITIONS = {
	bonk = comp(0.28, { "smash", "crack", "debris", "flash", "sparks" }, "orange-cyan", false),
	boom = comp(0.5, { "dome", "ring", "debris", "flash", "embers" }, "crimson-gold", false),
	glove = comp(0.22, { "glove", "disc", "debris", "flash", "sparks" }, "red-gold", false),
	thunder = comp(0.24, { "bolt", "rune", "debris", "flash", "sparks" }, "cyan-gold", false),
	stomp = comp(0.42, { "ring", "pillars", "debris", "flash", "sparks" }, "yellow-orange", false),
	rocket = comp(0.2, { "flames", "scorch", "debris", "flash", "embers" }, "white-orange", false),
	grapple = comp(0.2, { "rope", "rune", "debris", "flash", "sparks" }, "teal-gold", false),
	bounce = comp(0.2, { "coil", "ring", "debris", "flash", "sparks" }, "pink-yellow", false),
	blink = comp(0.2, { "crystals", "rune", "debris", "flash", "sparks" }, "purple-gold", false),
	banana = comp(0.2, { "peel", "ribbons", "debris", "flash", "sparks" }, "yellow-brown", false),
	snap = comp(0.6, { "jaws", "ring", "debris", "flash", "sparks" }, "steel-red", false),
	spring = comp(0.35, { "coil", "ring", "debris", "flash", "sparks" }, "purple-yellow", false),
	fake = comp(0.2, { "crate", "dome", "debris", "flash", "embers" }, "gold-pink", false),
	giant = comp(0.25, { "rune", "droplets", "flash", "sparks" }, "toxic-green", false),
	bubble = comp(0.2, { "bubble", "ring", "debris", "flash", "sparks" }, "cyan-white", false),
	speed = comp(0.2, { "lines", "ticks", "debris", "flash", "sparks" }, "red-cyan", false),
	wings = comp(0.3, { "wings", "rings", "debris", "flash", "sparks" }, "white-gold", false),
	wall = comp(0.25, { "bricks", "rune", "debris", "flash", "sparks" }, "ice-cyan", false),
	meteor = comp(1.2, { "meteor", "cracks", "debris", "flash", "embers" }, "lava-gold", true),
	fan = comp(0.25, { "funnel", "cubes", "ring", "flash", "sparks" }, "toxic-green", false),
}

function M.get(name)
	return M.COMPOSITIONS[name]
end

function M.timingOk(comp)
	if type(comp) ~= "table" then return false end
	if comp.snap ~= M.SNAP then return false end
	if comp.dissipate < 0.5 then return false end
	if comp.marked then
		if comp.anticipation < 1.0 then return false end
	elseif comp.anticipation < 0.2 or comp.anticipation > 0.8 then
		return false
	end
	if type(comp.shapes) ~= "table" or #comp.shapes < 3 then return false end
	if type(comp.cast) ~= "string" or type(comp.impact) ~= "string" or type(comp.ending) ~= "string" then
		return false
	end
	return true
end

return M
