-- ItemAnims. Procedural poses for the roster. No animation assets.
-- Angles are degrees applied to Motor6D.Transform: RightShoulder, RightElbow, RightWrist, Waist.
-- A swing is anticipation, a 0.06 s snap, then follow-through. The client restores C0 after.
local M = {}

M.JOINTS = { "RightShoulder", "RightElbow", "RightWrist", "Waist" }

local function pose(shoulder, elbow, wrist, waist)
	return {
		RightShoulder = shoulder,
		RightElbow = elbow,
		RightWrist = wrist,
		Waist = waist,
	}
end

-- equip is the held idle. windup anticipates. snap is the hit. follow recovers.
M.STYLES = {
	heavy = {
		equip = pose({ -40, 15, 25 }, { -55, 0, 0 }, { 8, 0, 0 }, { 0, 14, 0 }),
		windup = pose({ -160, 25, 8 }, { -15, 0, 0 }, { -20, 0, 0 }, { -18, -10, 0 }),
		snap = pose({ 20, -15, 35 }, { -8, 0, 0 }, { 25, 0, 0 }, { 22, 20, 0 }),
		follow = pose({ -10, 0, 10 }, { -30, 0, 0 }, { 0, 0, 0 }, { 8, 6, 0 }),
	},
	melee = {
		equip = pose({ -25, 8, 20 }, { -40, 0, 0 }, { 6, 0, 0 }, { 0, 10, 0 }),
		windup = pose({ -100, 18, 6 }, { -20, 0, 0 }, { -10, 0, 0 }, { -8, -8, 0 }),
		snap = pose({ 10, -8, 28 }, { -12, 0, 0 }, { 16, 0, 0 }, { 14, 14, 0 }),
		follow = pose({ -8, 0, 10 }, { -24, 0, 0 }, { 0, 0, 0 }, { 4, 4, 0 }),
	},
	pistol = {
		equip = pose({ 80, -15, -10 }, { -20, 0, 0 }, { 5, 0, 8 }, { 0, 22, 0 }),
		windup = pose({ 86, -8, -4 }, { -6, 0, 0 }, { 10, 0, 0 }, { 0, 18, 0 }),
		snap = pose({ 48, -28, -18 }, { -48, 0, 0 }, { -16, 0, 0 }, { -8, 30, 0 }),
		follow = pose({ 74, -16, -8 }, { -24, 0, 0 }, { 0, 0, 4 }, { 0, 20, 0 }),
	},
	staff = {
		equip = pose({ -70, 8, 16 }, { -35, 0, 0 }, { 0, 0, 0 }, { 0, 8, 0 }),
		windup = pose({ -110, 12, 6 }, { -20, 0, 0 }, { -8, 0, 0 }, { -10, -6, 0 }),
		snap = pose({ -40, -6, 22 }, { -10, 0, 0 }, { 12, 0, 0 }, { 14, 12, 0 }),
		follow = pose({ -60, 4, 12 }, { -28, 0, 0 }, { 0, 0, 0 }, { 4, 4, 0 }),
	},
	throw = {
		equip = pose({ -20, 30, 10 }, { -40, 0, 0 }, { 0, 0, 0 }, { 0, 16, 0 }),
		windup = pose({ -80, 50, -10 }, { -70, 0, 0 }, { -15, 0, 0 }, { -8, -20, 0 }),
		snap = pose({ 30, -20, 20 }, { -10, 0, 0 }, { 20, 0, 0 }, { 16, 28, 0 }),
		follow = pose({ 10, 0, 8 }, { -20, 0, 0 }, { 0, 0, 0 }, { 6, 8, 0 }),
	},
	palm = {
		equip = pose({ -55, 20, 40 }, { -80, 0, 0 }, { 15, 0, 0 }, { 0, 6, 0 }),
		windup = pose({ -48, 16, 36 }, { -70, 0, 0 }, { 10, 0, 0 }, { 0, 4, 0 }),
		snap = pose({ -60, 24, 48 }, { -90, 0, 0 }, { 20, 0, 0 }, { 4, 8, 0 }),
		follow = pose({ -52, 18, 38 }, { -76, 0, 0 }, { 12, 0, 0 }, { 0, 4, 0 }),
	},
	drink = {
		equip = pose({ -50, 10, 30 }, { -70, 0, 0 }, { 10, 0, 0 }, { 0, 4, 0 }),
		windup = pose({ -90, 8, 20 }, { -110, 0, 0 }, { 25, 0, 0 }, { -6, 0, 0 }),
		snap = pose({ -100, 6, 16 }, { -120, 0, 0 }, { 35, 0, 0 }, { -8, 0, 0 }),
		follow = pose({ -46, 12, 28 }, { -60, 0, 0 }, { 0, 0, 0 }, { 2, 4, 0 }),
	},
	fan = {
		equip = pose({ -15, 40, 8 }, { -30, 0, 0 }, { 0, 0, 0 }, { 0, 18, 0 }),
		windup = pose({ -10, 48, 4 }, { -18, 0, 0 }, { 6, 0, 0 }, { 0, 14, 0 }),
		snap = pose({ -5, 20, 16 }, { -8, 0, 0 }, { 10, 0, 0 }, { 6, 24, 0 }),
		follow = pose({ -12, 36, 8 }, { -22, 0, 0 }, { 0, 0, 0 }, { 0, 16, 0 }),
	},
	stomp = {
		equip = pose({ 8, 0, 6 }, { -12, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }),
		windup = pose({ -30, 0, 40 }, { -20, 0, 0 }, { 0, 0, 0 }, { -22, 0, 0 }),
		snap = pose({ 15, 0, 50 }, { -8, 0, 0 }, { 0, 0, 0 }, { 28, 0, 0 }),
		follow = pose({ 4, 0, 12 }, { -14, 0, 0 }, { 0, 0, 0 }, { 6, 0, 0 }),
	},
	self = {
		equip = pose({ -20, 0, 70 }, { -15, 0, 0 }, { 0, 0, 0 }, { -8, 0, 0 }),
		windup = pose({ -40, 0, 80 }, { -10, 0, 0 }, { 0, 0, 0 }, { -14, 0, 0 }),
		snap = pose({ -10, 0, 60 }, { -8, 0, 0 }, { 0, 0, 0 }, { 8, 0, 0 }),
		follow = pose({ -16, 0, 66 }, { -12, 0, 0 }, { 0, 0, 0 }, { -4, 0, 0 }),
	},
}

M.SLUG_STYLE = {
	bonk_hammer = "heavy",
	boom_blaster = "throw",
	punch_glove_gun = "pistol",
	thunder_staff = "staff",
	stomp_boots = "stomp",
	rocket_dash = "pistol",
	grapple_hook = "throw",
	bounce_pad = "throw",
	blink_crystal = "palm",
	banana_peel = "throw",
	snap_trap = "throw",
	spring_mine = "throw",
	fake_item_box = "throw",
	giant_potion = "drink",
	bubble_shield = "self",
	speed_soda = "drink",
	angel_wings = "self",
	ice_wall = "throw",
	meteor_strike = "staff",
	tornado_fan = "fan",
}

M.ACTION_STYLE = {
	bonk = "heavy",
	melee = "heavy",
	boomThrow = "throw",
	boomBlast = "throw",
	glove = "pistol",
	thunderTell = "staff",
	thunderHit = "staff",
	stompHop = "stomp",
	stompSlam = "stomp",
	rocket = "pistol",
	dash = "pistol",
	grapple = "throw",
	pad = "throw",
	padPop = "throw",
	blink = "palm",
	banana = "throw",
	bananaSlip = "throw",
	snap = "throw",
	spring = "throw",
	springPop = "throw",
	fake = "throw",
	fakeBoom = "throw",
	giant = "drink",
	bubble = "self",
	speed = "drink",
	wings = "self",
	wingsSave = "self",
	wall = "throw",
	meteorTell = "staff",
	meteorHit = "staff",
	fan = "fan",
}

-- windup eases in, snap is one or two frames, follow eases out.
M.SEQUENCE = {
	{ phase = "windup", dur = 0.18, ease = "QuintIn" },
	{ phase = "snap", dur = 0.06, ease = "BackOut" },
	{ phase = "follow", dur = 0.22, ease = "QuintOut" },
}

function M.styleOf(slug)
	return M.SLUG_STYLE[slug] or "melee"
end

function M.styleForAction(action)
	if M.STYLES[action] then
		return action
	end
	return M.ACTION_STYLE[action]
end

function M.angles(style, phase)
	local sheet = M.STYLES[style] or M.STYLES.melee
	return sheet[phase] or sheet.equip
end

function M.ease(name, t)
	if t <= 0 then return 0 end
	if t >= 1 then return 1 end
	if name == "QuintIn" then
		return t * t * t * t * t
	end
	if name == "QuintOut" then
		local u = 1 - t
		return 1 - u * u * u * u * u
	end
	if name == "BackOut" then
		local c = 1.70158
		local u = t - 1
		return 1 + (c + 1) * u * u * u + c * u * u
	end
	return t
end

function M.blend(a, b, t)
	return {
		a[1] + (b[1] - a[1]) * t,
		a[2] + (b[2] - a[2]) * t,
		a[3] + (b[3] - a[3]) * t,
	}
end

function M.sway(style, time)
	local base = M.angles(style, "equip")
	local out = {}
	local s = math.sin(time * 2.2) * 4
	for joint, ang in pairs(base) do
		local x = ang[1]
		if joint == "RightShoulder" then
			x += s
		end
		out[joint] = { x, ang[2], ang[3] }
	end
	return out
end

return M
