-- ItemAnims_Roster20. Exaggerated procedural poses for the roster.
-- The live place keeps its own ItemAnims. This module uses a different name.
-- Angles are degrees on Motor6D.Transform.
-- R15: RightShoulder, RightElbow, RightWrist, Waist, Root.
-- R6: "Right Shoulder", "Right Elbow", RootJoint. A missing wrist is skipped.
-- A swing winds up, snaps, holds for a hitstop, then overshoots and settles.
-- buildClip / spawnSequence describe a KeyframeSequence the client can register.
local M = {}

M.JOINTS = { "RightShoulder", "RightElbow", "RightWrist", "Waist", "RootJoint" }

M.ALIASES = {
	RightShoulder = { "RightShoulder", "Right Shoulder" },
	RightElbow = { "RightElbow", "Right Elbow" },
	RightWrist = { "RightWrist", "Right Wrist" },
	Waist = { "Waist" },
	RootJoint = { "Root", "RootJoint" },
}

local function pose(shoulder, elbow, wrist, waist, root)
	return {
		RightShoulder = shoulder,
		RightElbow = elbow,
		RightWrist = wrist,
		Waist = waist,
		RootJoint = root or { 0, 0, 0 },
	}
end

-- equip is the held idle. windup anticipates. snap is the hit. follow overshoots.
M.STYLES = {
	heavy = {
		equip = pose({ -78, 28, 42 }, { -88, 0, 0 }, { 18, 0, 0 }, { 0, 26, 0 }, { 10, 0, 0 }),
		windup = pose({ -168, 42, 18 }, { -18, 0, 0 }, { -36, 0, 0 }, { -28, -36, 0 }, { -34, 0, 0 }),
		snap = pose({ 72, -42, 58 }, { 18, 0, 0 }, { 42, 0, 0 }, { 36, 50, 0 }, { 44, 0, 0 }),
		follow = pose({ 96, -8, 22 }, { -48, 0, 0 }, { 8, 0, 0 }, { 12, 16, 0 }, { 16, 0, 0 }),
	},
	melee = {
		equip = pose({ -48, 18, 32 }, { -70, 0, 0 }, { 12, 0, 0 }, { 0, 18, 0 }, { 6, 0, 0 }),
		windup = pose({ -130, 30, 12 }, { -24, 0, 0 }, { -18, 0, 0 }, { -16, -22, 0 }, { -22, 0, 0 }),
		snap = pose({ 36, -22, 40 }, { -8, 0, 0 }, { 24, 0, 0 }, { 22, 32, 0 }, { 28, 0, 0 }),
		follow = pose({ 18, 0, 16 }, { -36, 0, 0 }, { 0, 0, 0 }, { 8, 8, 0 }, { 8, 0, 0 }),
	},
	pistol = {
		equip = pose({ 88, -22, -16 }, { -28, 0, 0 }, { 8, 0, 12 }, { 0, 28, 0 }, { 4, 0, 0 }),
		windup = pose({ 102, -6, -2 }, { -4, 0, 0 }, { 14, 0, 0 }, { 0, 16, 0 }, { -6, 0, 0 }),
		snap = pose({ 18, -58, -42 }, { -72, 0, 0 }, { -28, 0, 0 }, { -18, 46, 0 }, { -16, 0, 0 }),
		follow = pose({ 64, -20, -10 }, { -32, 0, 0 }, { 0, 0, 6 }, { 0, 22, 0 }, { 2, 0, 0 }),
	},
	staff = {
		equip = pose({ -92, 14, 22 }, { -48, 0, 0 }, { 0, 0, 0 }, { 0, 14, 0 }, { 6, 0, 0 }),
		windup = pose({ -142, 22, 8 }, { -16, 0, 0 }, { -14, 0, 0 }, { -18, -16, 0 }, { -24, 0, 0 }),
		snap = pose({ -18, -18, 36 }, { -6, 0, 0 }, { 20, 0, 0 }, { 22, 28, 0 }, { 30, 0, 0 }),
		follow = pose({ -48, 6, 14 }, { -36, 0, 0 }, { 0, 0, 0 }, { 6, 8, 0 }, { 8, 0, 0 }),
	},
	throw = {
		equip = pose({ -36, 48, 16 }, { -62, 0, 0 }, { 0, 0, 0 }, { 0, 22, 0 }, { 4, 0, 0 }),
		windup = pose({ -142, 72, -22 }, { -108, 0, 0 }, { -24, 0, 0 }, { -16, -42, 0 }, { -20, 0, 0 }),
		snap = pose({ 64, -46, 32 }, { -6, 0, 0 }, { 28, 0, 0 }, { 26, 48, 0 }, { 24, 0, 0 }),
		follow = pose({ 28, -8, 12 }, { -28, 0, 0 }, { 0, 0, 0 }, { 8, 12, 0 }, { 6, 0, 0 }),
	},
	palm = {
		equip = pose({ -72, 28, 52 }, { -96, 0, 0 }, { 18, 0, 0 }, { 0, 10, 0 }, { 4, 0, 0 }),
		windup = pose({ -58, 18, 40 }, { -78, 0, 0 }, { 10, 0, 0 }, { 0, -8, 0 }, { -8, 0, 0 }),
		snap = pose({ -96, 36, 64 }, { -118, 0, 0 }, { 28, 0, 0 }, { 8, 14, 0 }, { 12, 0, 0 }),
		follow = pose({ -64, 22, 46 }, { -84, 0, 0 }, { 12, 0, 0 }, { 0, 6, 0 }, { 2, 0, 0 }),
	},
	drink = {
		equip = pose({ -62, 16, 38 }, { -84, 0, 0 }, { 14, 0, 0 }, { 0, 6, 0 }, { -4, 0, 0 }),
		windup = pose({ -118, 12, 24 }, { -128, 0, 0 }, { 30, 0, 0 }, { -8, 0, 0 }, { -22, 0, 0 }),
		snap = pose({ -148, 8, 18 }, { -142, 0, 0 }, { 40, 0, 0 }, { -12, 0, 0 }, { -38, 0, 0 }),
		follow = pose({ -54, 14, 32 }, { -70, 0, 0 }, { 0, 0, 0 }, { 2, 4, 0 }, { -6, 0, 0 }),
	},
	fan = {
		equip = pose({ -22, 56, 12 }, { -40, 0, 0 }, { 0, 0, 0 }, { 0, 24, 0 }, { 4, 0, 0 }),
		windup = pose({ -8, 70, 4 }, { -16, 0, 0 }, { 10, 0, 0 }, { 0, 12, 0 }, { -8, 0, 0 }),
		snap = pose({ 8, 12, 24 }, { -4, 0, 0 }, { 16, 0, 0 }, { 10, 36, 0 }, { 14, 0, 0 }),
		follow = pose({ -14, 40, 10 }, { -26, 0, 0 }, { 0, 0, 0 }, { 0, 18, 0 }, { 4, 0, 0 }),
	},
	stomp = {
		equip = pose({ 12, 0, 10 }, { -16, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }, { 4, 0, 0 }),
		windup = pose({ -48, 0, 62 }, { -28, 0, 0 }, { 0, 0, 0 }, { -8, 0, 0 }, { -36, 0, 0 }),
		snap = pose({ 28, 0, 70 }, { -6, 0, 0 }, { 0, 0, 0 }, { 12, 0, 0 }, { 40, 0, 0 }),
		follow = pose({ 6, 0, 16 }, { -18, 0, 0 }, { 0, 0, 0 }, { 4, 0, 0 }, { 8, 0, 0 }),
	},
	self = {
		equip = pose({ -28, 0, 82 }, { -22, 0, 0 }, { 0, 0, 0 }, { -6, 0, 0 }, { -6, 0, 0 }),
		windup = pose({ -58, 0, 96 }, { -12, 0, 0 }, { 0, 0, 0 }, { -14, 0, 0 }, { -16, 0, 0 }),
		snap = pose({ -8, 0, 54 }, { -6, 0, 0 }, { 0, 0, 0 }, { 12, 0, 0 }, { 18, 0, 0 }),
		follow = pose({ -18, 0, 72 }, { -16, 0, 0 }, { 0, 0, 0 }, { -4, 0, 0 }, { -2, 0, 0 }),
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

-- Windup, snap, hitstop hold, then an overshoot follow-through.
M.SEQUENCE = {
	{ phase = "windup", dur = 0.16, ease = "QuintIn" },
	{ phase = "snap", dur = 0.05, ease = "BackOut" },
	{ phase = "hold", dur = 0.06, ease = "Linear" },
	{ phase = "follow", dur = 0.26, ease = "BackOut" },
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
	if phase == "hold" then
		return sheet.snap or sheet.equip
	end
	return sheet[phase] or sheet.equip
end

function M.ease(name, t)
	if t <= 0 then return 0 end
	if t >= 1 then return 1 end
	if name == "Linear" then
		return t
	end
	if name == "QuintIn" then
		return t * t * t * t * t
	end
	if name == "QuintOut" then
		local u = 1 - t
		return 1 - u * u * u * u * u
	end
	if name == "BackOut" then
		local c = 2.4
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
	local s = math.sin(time * 2.2) * 6
	for joint, ang in pairs(base) do
		local x = ang[1]
		if joint == "RightShoulder" then
			x += s
		end
		out[joint] = { x, ang[2], ang[3] }
	end
	return out
end

-- Pose list a KeyframeSequence is built from. Times are seconds from the swing start.
function M.buildClip(style)
	local frames = {}
	local t = 0
	frames[#frames + 1] = { time = 0, pose = M.angles(style, "equip") }
	for _, step in ipairs(M.SEQUENCE) do
		t += step.dur
		frames[#frames + 1] = { time = t, pose = M.angles(style, step.phase) }
	end
	return frames
end

-- Builds a KeyframeSequence. RegisterKeyframeSequence is called by the client when the service exists.
function M.spawnSequence(style)
	local ks = Instance.new("KeyframeSequence")
	ks.Name = "R20_" .. tostring(style)
	ks.Loop = false
	pcall(function()
		ks.Priority = Enum.AnimationPriority.Action
	end)
	for _, frame in ipairs(M.buildClip(style)) do
		local kf = Instance.new("Keyframe")
		kf.Time = frame.time
		local rootPose = Instance.new("Pose")
		rootPose.Name = "HumanoidRootPart"
		rootPose.Parent = kf
		for _, joint in ipairs(M.JOINTS) do
			local ang = frame.pose[joint]
			if ang then
				local node = Instance.new("Pose")
				node.Name = joint
				node.CFrame = CFrame.Angles(math.rad(ang[1]), math.rad(ang[2]), math.rad(ang[3]))
				node.Parent = rootPose
			end
		end
		kf.Parent = ks
	end
	return ks
end

return M
