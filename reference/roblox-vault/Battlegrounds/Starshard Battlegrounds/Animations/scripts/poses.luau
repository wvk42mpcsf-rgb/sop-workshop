--!strict
-- Starshard Battlegrounds: original R15 pose tables (Roblox Dev, 2026-10-22). Blockout quality: made from
-- pose tables, not hand-animated, so every clip needs a playtest and polish in Studio's Animation Editor.
--
-- Conventions (R15, character faces -Z, angles in degrees, positions in studs, applied as
-- CFrame.new(p) * CFrame.Angles(rx, ry, rz) on each joint's Pose):
--   +rx on an UpperArm/UpperLeg swings the limb forward; +rx on a LowerArm bends the elbow;
--   -rx on a LowerLeg bends the knee; -rx on LowerTorso/UpperTorso leans forward; +ry turns left.
-- Times are the design times at pace 1. build.luau remaps them so the "Hit" marker lands exactly on the
-- move's hits[1].at from the game data and the clip ends on the move's duration.
-- Keys list only the joints that differ from the clip's stance; every written keyframe is full-body.

export type Joint = { r: { number }, p: { number }? }
export type Key = {
	t: number,
	ease: string?, -- PoseEasingStyle: "Linear" | "Constant" | "CubicV2" (default CubicV2)
	dir: string?, -- PoseEasingDirection: "In" | "Out" | "InOut" (default Out)
	pose: { [string]: Joint }?, -- nil = marker-only keyframe
	markers: { { string } }?, -- { name, value }
}
export type Clip = {
	name: string,
	kind: string, -- key into spec.luau
	priority: string,
	stance: { [string]: Joint },
	keys: { Key },
}

local function J(rx: number, ry: number, rz: number, px: number?, py: number?, pz: number?): Joint
	if px or py or pz then
		return { r = { rx, ry, rz }, p = { px or 0, py or 0, pz or 0 } }
	end
	return { r = { rx, ry, rz } }
end

-- Fighting stance: weight low, left side forward, fists up near the chin.
local STANCE: { [string]: Joint } = {
	LowerTorso = J(0, -15, 0, 0, -0.2, 0),
	UpperTorso = J(-6, -5, 0),
	Head = J(4, 18, 0),
	LeftUpperArm = J(60, 0, -10),
	LeftLowerArm = J(95, 0, 0),
	LeftHand = J(0, 0, 0),
	RightUpperArm = J(45, 0, 10),
	RightLowerArm = J(105, 0, 0),
	RightHand = J(0, 0, 0),
	LeftUpperLeg = J(22, 0, -4),
	LeftLowerLeg = J(-32, 0, 0),
	LeftFoot = J(10, 0, 0),
	RightUpperLeg = J(-8, 0, 4),
	RightLowerLeg = J(-28, 0, 0),
	RightFoot = J(36, 0, 0),
}

-- Airborne stance for the downslam (legs tucked).
local AIR: { [string]: Joint } = table.clone(STANCE)
AIR.LowerTorso = J(0, 0, 0)
AIR.LeftUpperLeg = J(40, 0, -4)
AIR.LeftLowerLeg = J(-70, 0, 0)
AIR.LeftFoot = J(20, 0, 0)
AIR.RightUpperLeg = J(20, 0, 4)
AIR.RightLowerLeg = J(-80, 0, 0)
AIR.RightFoot = J(30, 0, 0)

local Clips: { Clip } = {}

-- M1 1: lead jab (left). Windup 0-0.06, smear 0.09, hit 0.12, hold to 0.16, recover, overshoot, settle.
local JAB_HIT = {
	LowerTorso = J(0, 2, 0, 0, -0.26, -0.25),
	UpperTorso = J(-12, 10, 0),
	Head = J(6, 8, 0),
	LeftUpperArm = J(90, -12, -2),
	LeftLowerArm = J(4, 0, 0),
	RightUpperArm = J(40, 0, 14),
}
table.insert(Clips, {
	name = "SSRD_M1_1_LeadJab",
	kind = "M1_1",
	priority = "Action",
	stance = STANCE,
	keys = {
		{ t = 0, markers = { { "Windup", "1" } }, dir = "In" },
		{
			t = 0.06,
			dir = "In",
			pose = {
				LowerTorso = J(0, -24, 0, 0, -0.26, 0.05),
				UpperTorso = J(-4, -10, 0),
				LeftUpperArm = J(52, 0, -14),
				LeftLowerArm = J(110, 0, 0),
			},
		},
		{
			t = 0.09,
			ease = "Linear",
			markers = { { "SmearOn", "LeftHand" } },
			pose = {
				LowerTorso = J(0, -8, 0, 0, -0.24, -0.12),
				UpperTorso = J(-10, 4, 0),
				LeftUpperArm = J(80, -8, -6),
				LeftLowerArm = J(40, 0, 0),
			},
		},
		{ t = 0.12, ease = "Constant", markers = { { "Hit", "1" } }, pose = JAB_HIT },
		{ t = 0.15, markers = { { "SmearOff", "LeftHand" } } },
		{ t = 0.16, dir = "Out", pose = JAB_HIT },
		{
			t = 0.24,
			markers = { { "Recover", "chain" } },
			pose = {
				LowerTorso = J(0, -10, 0, 0, -0.22, -0.1),
				UpperTorso = J(-8, 0, 0),
				LeftUpperArm = J(68, 0, -8),
				LeftLowerArm = J(80, 0, 0),
			},
		},
		{ t = 0.29, pose = { LowerTorso = J(0, -15, 0, 0, -0.2, 0.04), LeftUpperArm = J(57, 0, -10) } },
		{ t = 0.32, pose = {} },
	},
})

-- M1 2: rear cross (right), hips drive it, back heel pivots.
local CROSS_HIT = {
	LowerTorso = J(0, 18, 0, 0, -0.28, -0.28),
	UpperTorso = J(-14, 18, 0),
	Head = J(6, -10, 0),
	RightUpperArm = J(90, 14, 2),
	RightLowerArm = J(4, 0, 0),
	LeftUpperArm = J(55, 0, -16),
	LeftLowerArm = J(110, 0, 0),
	RightUpperLeg = J(-14, 0, 4),
	RightLowerLeg = J(-20, 0, 0),
	RightFoot = J(34, 0, 0),
}
table.insert(Clips, {
	name = "SSRD_M1_2_RearCross",
	kind = "M1_2",
	priority = "Action",
	stance = STANCE,
	keys = {
		{ t = 0, markers = { { "Windup", "2" } }, dir = "In" },
		{
			t = 0.06,
			dir = "In",
			pose = {
				LowerTorso = J(0, -26, 0, 0, -0.27, 0.06),
				UpperTorso = J(-4, -12, 0),
				RightUpperArm = J(40, 0, 18),
				RightLowerArm = J(115, 0, 0),
				RightUpperLeg = J(-12, 0, 4),
			},
		},
		{
			t = 0.09,
			ease = "Linear",
			markers = { { "SmearOn", "RightHand" } },
			pose = {
				LowerTorso = J(0, 0, 0, 0, -0.25, -0.1),
				UpperTorso = J(-10, 10, 0),
				RightUpperArm = J(78, 10, 8),
				RightLowerArm = J(45, 0, 0),
			},
		},
		{ t = 0.12, ease = "Constant", markers = { { "Hit", "1" } }, pose = CROSS_HIT },
		{ t = 0.15, markers = { { "SmearOff", "RightHand" } } },
		{ t = 0.16, dir = "Out", pose = CROSS_HIT },
		{
			t = 0.24,
			markers = { { "Recover", "chain" } },
			pose = {
				LowerTorso = J(0, 0, 0, 0, -0.23, -0.1),
				UpperTorso = J(-8, 4, 0),
				RightUpperArm = J(62, 6, 8),
				RightLowerArm = J(80, 0, 0),
			},
		},
		{ t = 0.29, pose = { LowerTorso = J(0, -17, 0, 0, -0.2, 0.04), RightUpperArm = J(43, 0, 11) } },
		{ t = 0.32, pose = {} },
	},
})

-- M1 3: lead hook (left), arm horizontal, swept across by the torso.
local HOOK_HIT = {
	LowerTorso = J(0, 22, 0, 0, -0.3, -0.2),
	UpperTorso = J(-10, 16, -4),
	Head = J(4, -8, 0),
	LeftUpperArm = J(0, -50, -80),
	LeftLowerArm = J(90, 0, 0),
	RightUpperArm = J(50, 0, 14),
	RightLowerArm = J(110, 0, 0),
}
table.insert(Clips, {
	name = "SSRD_M1_3_LeadHook",
	kind = "M1_3",
	priority = "Action",
	stance = STANCE,
	keys = {
		{ t = 0, markers = { { "Windup", "3" } }, dir = "In" },
		{
			t = 0.06,
			dir = "In",
			pose = {
				LowerTorso = J(0, -34, 0, 0, -0.3, 0.04),
				UpperTorso = J(-6, -14, 0),
				LeftUpperArm = J(0, 20, -80),
				LeftLowerArm = J(95, 0, 0),
			},
		},
		{
			t = 0.09,
			ease = "Linear",
			markers = { { "SmearOn", "LeftHand" } },
			pose = {
				LowerTorso = J(0, -5, 0, 0, -0.3, -0.08),
				UpperTorso = J(-8, 2, -2),
				LeftUpperArm = J(0, -15, -80),
				LeftLowerArm = J(92, 0, 0),
			},
		},
		{ t = 0.12, ease = "Constant", markers = { { "Hit", "1" } }, pose = HOOK_HIT },
		{ t = 0.15, markers = { { "SmearOff", "LeftHand" } } },
		{ t = 0.16, dir = "Out", pose = HOOK_HIT },
		{
			t = 0.24,
			markers = { { "Recover", "chain" } },
			pose = {
				LowerTorso = J(0, 0, 0, 0, -0.24, -0.08),
				UpperTorso = J(-8, 4, 0),
				LeftUpperArm = J(40, -20, -40),
				LeftLowerArm = J(95, 0, 0),
			},
		},
		{ t = 0.29, pose = { LowerTorso = J(0, -13, 0, 0, -0.2, 0.04) } },
		{ t = 0.32, pose = {} },
	},
})

-- M1 4: chain finisher, a stepping heavy straight (right). Big wind-up, long hold for the knockback.
local FINISH_HIT = {
	LowerTorso = J(0, 28, 0, 0, -0.42, -0.75),
	UpperTorso = J(-20, 20, 0),
	Head = J(10, -14, 0),
	RightUpperArm = J(92, 18, 0),
	RightLowerArm = J(0, 0, 0),
	LeftUpperArm = J(30, 0, -25),
	LeftLowerArm = J(110, 0, 0),
	LeftUpperLeg = J(48, 0, -4),
	LeftLowerLeg = J(-60, 0, 0),
	LeftFoot = J(12, 0, 0),
	RightUpperLeg = J(-30, 0, 4),
	RightLowerLeg = J(-10, 0, 0),
	RightFoot = J(40, 0, 0),
}
table.insert(Clips, {
	name = "SSRD_M1_4_StepStraight",
	kind = "M1_4",
	priority = "Action",
	stance = STANCE,
	keys = {
		{ t = 0, markers = { { "Windup", "4" } }, dir = "In" },
		{
			t = 0.09,
			dir = "In",
			markers = { { "VFXStart", "ChargeGlint" } },
			pose = {
				LowerTorso = J(0, -40, 0, 0, -0.45, 0.25),
				UpperTorso = J(4, -18, 0),
				RightUpperArm = J(-25, 0, 30),
				RightLowerArm = J(110, 0, 0),
				LeftUpperArm = J(80, 0, -10),
				LeftLowerArm = J(30, 0, 0),
				LeftUpperLeg = J(30, 0, -4),
				LeftLowerLeg = J(-50, 0, 0),
				LeftFoot = J(20, 0, 0),
				RightUpperLeg = J(-15, 0, 4),
				RightLowerLeg = J(-45, 0, 0),
				RightFoot = J(60, 0, 0),
			},
		},
		{
			t = 0.12,
			ease = "Linear",
			markers = { { "SmearOn", "RightHand" } },
			pose = {
				LowerTorso = J(0, -5, 0, 0, -0.4, -0.3),
				UpperTorso = J(-12, 6, 0),
				RightUpperArm = J(70, 10, 12),
				RightLowerArm = J(50, 0, 0),
				LeftUpperArm = J(40, 0, -20),
				LeftLowerArm = J(100, 0, 0),
				LeftUpperLeg = J(40, 0, -4),
				LeftLowerLeg = J(-55, 0, 0),
				LeftFoot = J(15, 0, 0),
				RightUpperLeg = J(-22, 0, 4),
				RightLowerLeg = J(-25, 0, 0),
				RightFoot = J(47, 0, 0),
			},
		},
		{ t = 0.16, ease = "Constant", markers = { { "Hit", "1" }, { "VFXStart", "ImpactRing" } }, pose = FINISH_HIT },
		{ t = 0.22, markers = { { "SmearOff", "RightHand" } } },
		{ t = 0.24, dir = "Out", pose = FINISH_HIT },
		{
			t = 0.34,
			markers = { { "Recover", "end" } },
			pose = {
				LowerTorso = J(0, 8, 0, 0, -0.32, -0.4),
				UpperTorso = J(-10, 8, 0),
				RightUpperArm = J(62, 6, 8),
				RightLowerArm = J(70, 0, 0),
				LeftUpperLeg = J(36, 0, -4),
				LeftLowerLeg = J(-46, 0, 0),
				LeftFoot = J(10, 0, 0),
				RightUpperLeg = J(-18, 0, 4),
				RightLowerLeg = J(-20, 0, 0),
				RightFoot = J(38, 0, 0),
			},
		},
		{ t = 0.44, pose = { LowerTorso = J(0, -15, 0, 0, -0.18, 0.05) } },
		{ t = 0.5, pose = {} },
	},
})

-- Launcher: crouch, then a rising uppercut (right) that lifts the body onto the toes.
local LAUNCH_HIT = {
	LowerTorso = J(0, 20, 0, 0, 0.15, -0.2),
	UpperTorso = J(8, 14, 0),
	Head = J(-10, -8, 0),
	RightUpperArm = J(165, 10, 8),
	RightLowerArm = J(20, 0, 0),
	LeftUpperArm = J(30, 0, -20),
	LeftLowerArm = J(100, 0, 0),
	LeftUpperLeg = J(10, 0, -4),
	LeftLowerLeg = J(-10, 0, 0),
	LeftFoot = J(0, 0, 0),
	RightUpperLeg = J(-20, 0, 4),
	RightLowerLeg = J(-30, 0, 0),
	RightFoot = J(55, 0, 0),
}
table.insert(Clips, {
	name = "SSRD_M1_Launcher_RisingUpper",
	kind = "Launcher",
	priority = "Action",
	stance = STANCE,
	keys = {
		{ t = 0, markers = { { "Windup", "L" } }, dir = "In" },
		{
			t = 0.08,
			dir = "In",
			pose = {
				LowerTorso = J(0, -25, 0, 0, -0.6, 0.1),
				UpperTorso = J(-18, -10, 0),
				RightUpperArm = J(-10, 0, 20),
				RightLowerArm = J(100, 0, 0),
				LeftUpperLeg = J(45, 0, -4),
				LeftLowerLeg = J(-75, 0, 0),
				LeftFoot = J(30, 0, 0),
				RightUpperLeg = J(10, 0, 4),
				RightLowerLeg = J(-70, 0, 0),
				RightFoot = J(60, 0, 0),
			},
		},
		{
			t = 0.11,
			ease = "Linear",
			markers = { { "SmearOn", "RightHand" } },
			pose = {
				LowerTorso = J(0, 0, 0, 0, -0.3, -0.05),
				UpperTorso = J(-6, 6, 0),
				RightUpperArm = J(90, 8, 10),
				RightLowerArm = J(80, 0, 0),
				LeftUpperLeg = J(28, 0, -4),
				LeftLowerLeg = J(-40, 0, 0),
				LeftFoot = J(12, 0, 0),
			},
		},
		{ t = 0.15, ease = "Constant", markers = { { "Hit", "1" }, { "VFXStart", "LiftGust" } }, pose = LAUNCH_HIT },
		{ t = 0.2, markers = { { "SmearOff", "RightHand" } } },
		{ t = 0.21, dir = "Out", pose = LAUNCH_HIT },
		{
			t = 0.32,
			markers = { { "Recover", "end" } },
			pose = {
				LowerTorso = J(0, 0, 0, 0, -0.15, -0.1),
				UpperTorso = J(-4, 4, 0),
				RightUpperArm = J(80, 4, 10),
				RightLowerArm = J(90, 0, 0),
			},
		},
		{ t = 0.45, pose = {} },
	},
})

-- Downslam (airborne): two-handed overhead hammer driving the target into the floor.
local SLAM_HIT = {
	LowerTorso = J(-10, 0, 0, 0, -0.3, -0.2),
	UpperTorso = J(-35, 0, 0),
	Head = J(15, 0, 0),
	LeftUpperArm = J(30, 0, -10),
	LeftLowerArm = J(10, 0, 0),
	RightUpperArm = J(30, 0, 10),
	RightLowerArm = J(10, 0, 0),
}
table.insert(Clips, {
	name = "SSRD_M1_Downslam_Hammer",
	kind = "Slam",
	priority = "Action",
	stance = AIR,
	keys = {
		{ t = 0, markers = { { "Windup", "S" } }, dir = "In" },
		{
			t = 0.08,
			dir = "In",
			pose = {
				UpperTorso = J(12, 0, 0),
				Head = J(-6, 0, 0),
				LeftUpperArm = J(170, 0, -15),
				LeftLowerArm = J(30, 0, 0),
				RightUpperArm = J(170, 0, 15),
				RightLowerArm = J(30, 0, 0),
			},
		},
		{
			t = 0.11,
			ease = "Linear",
			markers = { { "SmearOn", "BothHands" } },
			pose = {
				UpperTorso = J(-15, 0, 0),
				LeftUpperArm = J(100, 0, -12),
				LeftLowerArm = J(20, 0, 0),
				RightUpperArm = J(100, 0, 12),
				RightLowerArm = J(20, 0, 0),
			},
		},
		{ t = 0.15, ease = "Constant", markers = { { "Hit", "1" }, { "VFXStart", "GroundCrack" } }, pose = SLAM_HIT },
		{ t = 0.2, markers = { { "SmearOff", "BothHands" } } },
		{ t = 0.21, dir = "Out", pose = SLAM_HIT },
		{
			t = 0.32,
			markers = { { "Recover", "end" } },
			pose = {
				LowerTorso = J(-4, 0, 0, 0, -0.15, -0.1),
				UpperTorso = J(-15, 0, 0),
				LeftUpperArm = J(50, 0, -10),
				LeftLowerArm = J(70, 0, 0),
				RightUpperArm = J(45, 0, 10),
				RightLowerArm = J(80, 0, 0),
			},
		},
		{ t = 0.45, pose = STANCE },
	},
})

-- Front dash: low forward lean through the slide (i-frames 0-0.15), chamber, then the dash strike at the end.
local DASH_LEAN = {
	LowerTorso = J(-25, 0, 0, 0, -0.35, 0),
	UpperTorso = J(-10, 0, 0),
	Head = J(25, 0, 0),
	LeftUpperArm = J(-40, 0, -15),
	LeftLowerArm = J(30, 0, 0),
	RightUpperArm = J(-30, 0, 15),
	RightLowerArm = J(40, 0, 0),
	LeftUpperLeg = J(40, 0, -4),
	LeftLowerLeg = J(-60, 0, 0),
	LeftFoot = J(20, 0, 0),
	RightUpperLeg = J(-35, 0, 4),
	RightLowerLeg = J(-40, 0, 0),
	RightFoot = J(75, 0, 0),
}
local DASH_HIT = {
	LowerTorso = J(-10, 20, 0, 0, -0.3, -0.4),
	UpperTorso = J(-12, 14, 0),
	Head = J(10, -12, 0),
	RightUpperArm = J(90, 12, 0),
	RightLowerArm = J(0, 0, 0),
	LeftUpperArm = J(40, 0, -25),
	LeftLowerArm = J(110, 0, 0),
	LeftUpperLeg = J(40, 0, -4),
	LeftLowerLeg = J(-50, 0, 0),
	LeftFoot = J(10, 0, 0),
	RightUpperLeg = J(-25, 0, 4),
	RightLowerLeg = J(-20, 0, 0),
	RightFoot = J(55, 0, 0),
}
table.insert(Clips, {
	name = "SSRD_Dash_Front_Strike",
	kind = "FrontDash",
	priority = "Action2",
	stance = STANCE,
	keys = {
		{ t = 0, ease = "Linear", markers = { { "VFXStart", "DashDust" } }, pose = DASH_LEAN },
		{
			t = 0.12,
			ease = "CubicV2",
			dir = "In",
			pose = (function()
				local p = table.clone(DASH_LEAN)
				p.LowerTorso = J(-20, -25, 0, 0, -0.35, 0)
				p.UpperTorso = J(-8, -10, 0)
				p.RightUpperArm = J(-20, 0, 25)
				p.RightLowerArm = J(110, 0, 0)
				return p
			end)(),
		},
		{ t = 0.15, markers = { { "IFramesEnd", "0.15" } } },
		{
			t = 0.17,
			ease = "Linear",
			markers = { { "SmearOn", "RightHand" } },
			pose = {
				LowerTorso = J(-14, 0, 0, 0, -0.32, -0.2),
				UpperTorso = J(-10, 4, 0),
				Head = J(15, 0, 0),
				RightUpperArm = J(60, 8, 12),
				RightLowerArm = J(60, 0, 0),
				LeftUpperArm = J(20, 0, -20),
				LeftLowerArm = J(80, 0, 0),
				LeftUpperLeg = J(40, 0, -4),
				LeftLowerLeg = J(-55, 0, 0),
				LeftFoot = J(15, 0, 0),
				RightUpperLeg = J(-30, 0, 4),
				RightLowerLeg = J(-30, 0, 0),
				RightFoot = J(60, 0, 0),
			},
		},
		{ t = 0.22, ease = "Constant", markers = { { "Hit", "1" } }, pose = DASH_HIT },
		{ t = 0.26, markers = { { "SmearOff", "RightHand" } } },
		{ t = 0.27, dir = "Out", pose = DASH_HIT },
		{
			t = 0.32,
			markers = { { "Recover", "end" } },
			pose = {
				LowerTorso = J(-4, 0, 0, 0, -0.24, -0.15),
				UpperTorso = J(-8, 2, 0),
				RightUpperArm = J(60, 4, 10),
				RightLowerArm = J(80, 0, 0),
			},
		},
		{ t = 0.37, pose = {} },
	},
})

-- Hit reaction (front, light): the first frame is the strongest, then overshoot, then a slow return to guard.
local REACT = {
	LowerTorso = J(14, -15, 0, 0, -0.12, 0.35),
	UpperTorso = J(18, 0, 0),
	Head = J(22, 0, 0),
	LeftUpperArm = J(30, 0, -35),
	LeftLowerArm = J(40, 0, 0),
	RightUpperArm = J(20, 0, 35),
	RightLowerArm = J(50, 0, 0),
	LeftUpperLeg = J(8, 0, -4),
	LeftLowerLeg = J(-24, 0, 0),
	LeftFoot = J(16, 0, 0),
}
table.insert(Clips, {
	name = "SSRD_HitReact_Front",
	kind = "HitReact",
	priority = "Action3",
	stance = STANCE,
	keys = {
		{ t = 0, ease = "Constant", markers = { { "Impact", "Front" } }, pose = REACT },
		{ t = 0.05, dir = "Out", pose = REACT },
		{
			t = 0.12,
			pose = {
				LowerTorso = J(18, -15, 0, 0, -0.16, 0.42),
				UpperTorso = J(14, 0, 0),
				Head = J(10, 0, 0),
				LeftUpperArm = J(40, 0, -28),
				LeftLowerArm = J(60, 0, 0),
				RightUpperArm = J(30, 0, 28),
				RightLowerArm = J(70, 0, 0),
				LeftUpperLeg = J(10, 0, -4),
				LeftLowerLeg = J(-28, 0, 0),
				LeftFoot = J(18, 0, 0),
			},
		},
		{
			t = 0.3,
			markers = { { "Recover", "end" } },
			pose = {
				LowerTorso = J(4, -15, 0, 0, -0.2, 0.12),
				UpperTorso = J(0, -4, 0),
				Head = J(6, 14, 0),
				LeftUpperArm = J(55, 0, -12),
				LeftLowerArm = J(95, 0, 0),
				RightUpperArm = J(42, 0, 12),
				RightLowerArm = J(100, 0, 0),
			},
		},
		{ t = 0.4, pose = {} },
	},
})

-- Getup: from a one-knee kneel (where the ragdoll leaves the rig upright) back to stance, with a push off the floor.
table.insert(Clips, {
	name = "SSRD_Getup_KneelRise",
	kind = "Getup",
	priority = "Action3",
	stance = STANCE,
	keys = {
		{
			t = 0,
			markers = { { "VFXStart", "GetupDust" } },
			pose = {
				LowerTorso = J(-20, 0, 0, 0, -1.3, 0),
				UpperTorso = J(-10, 0, 0),
				Head = J(10, 0, 0),
				LeftUpperArm = J(40, 0, -20),
				LeftLowerArm = J(20, 0, 0),
				RightUpperArm = J(30, 0, 10),
				RightLowerArm = J(60, 0, 0),
				RightUpperLeg = J(90, 0, 4),
				RightLowerLeg = J(-95, 0, 0),
				RightFoot = J(5, 0, 0),
				LeftUpperLeg = J(-10, 0, -4),
				LeftLowerLeg = J(-100, 0, 0),
				LeftFoot = J(20, 0, 0),
			},
		},
		{
			t = 0.18,
			pose = {
				LowerTorso = J(-25, 0, 0, 0, -0.8, 0),
				UpperTorso = J(-12, 0, 0),
				Head = J(12, 0, 0),
				LeftUpperArm = J(20, 0, -15),
				LeftLowerArm = J(10, 0, 0),
				RightUpperArm = J(35, 0, 10),
				RightLowerArm = J(70, 0, 0),
				RightUpperLeg = J(60, 0, 4),
				RightLowerLeg = J(-75, 0, 0),
				RightFoot = J(15, 0, 0),
				LeftUpperLeg = J(-5, 0, -4),
				LeftLowerLeg = J(-70, 0, 0),
				LeftFoot = J(40, 0, 0),
			},
		},
		{
			t = 0.32,
			pose = {
				LowerTorso = J(-8, -10, 0, 0, -0.35, 0),
				UpperTorso = J(-8, -4, 0),
				LeftUpperArm = J(50, 0, -12),
				LeftLowerArm = J(90, 0, 0),
			},
		},
		{ t = 0.4, markers = { { "Recover", "end" } } },
		{ t = 0.44, pose = { LowerTorso = J(0, -15, 0, 0, -0.15, 0) } },
		{ t = 0.5, pose = {} },
	},
})

return Clips
