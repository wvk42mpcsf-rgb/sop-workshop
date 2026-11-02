--!strict
-- R472 (Claude, 2026-10-24): every keyframed Starshard clip, by name. Ids stay 0 until Lead Dev/Owner's upload yes in
-- CRD's chat; a clip with id 0 is "not available" and callers keep their procedural pose (PoseCurve / Motion).
-- Lengths and Hit times match the .rbxmx files in the vault (Animations/claude-m1-v3, -v3.1, claude-react-v1,
-- claude-move-v1) and the move data they were timed to (Common.m1, Config.Dash, Feel flinch shapes, WakeImmunity).
local AnimationLibrary = {}

export type Clip = {
	id: number,
	length: number,
	hit: number?, -- seconds from start to the "Hit" keyframe marker
	priority: "Action" | "Action2" | "Action3",
	looped: boolean,
}

local function clip(length: number, priority: "Action" | "Action2" | "Action3", hit: number?, looped: boolean?): Clip
	return { id = 0, length = length, hit = hit, priority = priority, looped = looped == true }
end

AnimationLibrary.Enabled = false -- flag: Lead Dev A/Bs the clips against the procedural poses before it goes on

AnimationLibrary.Clips = {
	M1_1 = clip(0.32, "Action", 0.12),
	M1_2 = clip(0.32, "Action", 0.12),
	M1_3 = clip(0.32, "Action", 0.12),
	M1_4 = clip(0.50, "Action", 0.16), -- v3.2 Finisher (toe fix, second pass); v3.1 119088272875640 is the fallback
	Launcher = clip(0.45, "Action", 0.15),
	Downslam = clip(0.45, "Action", 0.15),
	ReactLightFromLeft = clip(0.27, "Action2"),
	ReactLightFromRight = clip(0.27, "Action2"),
	ReactHeavy = clip(0.41, "Action2"),
	-- claude-react-v2 (2026-10-25)
	ReactLightFront = clip(0.27, "Action2"),
	ReactGuardBreak = clip(1.00, "Action2"), -- Config GuardBreakStun 1.0; markers Impact 0, Recover 0.85
	ReactKnockbackAir = clip(0.50, "Action2", nil, true),
	Getup = clip(0.50, "Action3"),
	DashSideLeft = clip(0.30, "Action2"),
	DashSideRight = clip(0.30, "Action2"),
	DashBack = clip(0.30, "Action2"),
	DashFrontStrike = clip(0.30, "Action2", 0.20),
	BlockHold = clip(0.60, "Action", nil, true),
	BlockPerfectCounter = clip(0.25, "Action2", 0.10),
	BreakFree = clip(0.35, "Action3"),
} :: { [string]: Clip }

-- The clip for an M1 chain step (1..4) or its extenders; nil when that step has no clip.
function AnimationLibrary.m1(chainIndex: number?, launcher: boolean?, downslam: boolean?): string?
	if downslam then
		return "Downslam"
	elseif launcher then
		return "Launcher"
	elseif chainIndex and chainIndex >= 1 and chainIndex <= 4 then
		return `M1_{chainIndex}`
	end
	return nil
end

-- True when the flag is on and this clip has an uploaded id.
function AnimationLibrary.available(name: string): boolean
	local c = AnimationLibrary.Clips[name]
	return AnimationLibrary.Enabled and c ~= nil and c.id > 0
end

-- Playback speed so the Hit marker lands on the move's own (pace-scaled) contact time.
function AnimationLibrary.speedFor(name: string, contactAt: number?): number
	local c = AnimationLibrary.Clips[name]
	if not c or not c.hit or not contactAt or contactAt <= 0 then
		return 1
	end
	return math.clamp(c.hit / contactAt, 0.5, 2)
end

return AnimationLibrary
