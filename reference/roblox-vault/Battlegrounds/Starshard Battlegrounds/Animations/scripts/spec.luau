--!strict
-- What each clip must match, read from the live game data so a Config or move change shows up here.
-- Lengths and Hit times are at pace 1 (Common.m1 with no `speed`). Heroes with another pace play the same clip
-- at AnimationTrack speed = clip length / move duration, which keeps Hit on hits[1].at (validate.luau checks it).
local Config = require("../../src/shared/Config")
local Common = require("../../src/shared/Data/Heroes/Common")

export type Spec = {
	priority: string,
	length: number,
	maxLength: number?, -- optional cap instead of an exact length
	hit: number?, -- expected Hit marker time (one Hit per clip in this set)
	markers: { string }, -- required markers, in time order
}

local base = Common.m1({ prefix = "Spec", names = {} })
local function hitAt(move: any): number
	return move.hits[1].at
end

local ATTACK = { "Windup", "SmearOn", "Hit", "SmearOff", "Recover" }

local Spec: { [string]: Spec } = {
	M1_1 = { priority = "Action", length = base.chain[1].duration, hit = hitAt(base.chain[1]), markers = ATTACK },
	M1_2 = { priority = "Action", length = base.chain[2].duration, hit = hitAt(base.chain[2]), markers = ATTACK },
	M1_3 = { priority = "Action", length = base.chain[3].duration, hit = hitAt(base.chain[3]), markers = ATTACK },
	M1_4 = {
		priority = "Action",
		length = base.chain[4].duration,
		hit = hitAt(base.chain[4]),
		markers = { "Windup", "VFXStart", "SmearOn", "Hit", "SmearOff", "Recover" },
	},
	Launcher = {
		priority = "Action",
		length = base.launcher.duration,
		hit = hitAt(base.launcher),
		markers = { "Windup", "SmearOn", "Hit", "SmearOff", "Recover" },
	},
	Slam = {
		priority = "Action",
		length = base.slam.duration,
		hit = hitAt(base.slam),
		markers = { "Windup", "SmearOn", "Hit", "SmearOff", "Recover" },
	},
	-- The dash strike fires when the slide ends (CombatService.dash); ComboSim gives it 0.15 s of recovery.
	FrontDash = {
		priority = "Action2",
		length = Config.Dash.Duration + 0.15,
		hit = Config.Dash.Duration,
		markers = { "VFXStart", "IFramesEnd", "SmearOn", "Hit", "SmearOff", "Recover" },
	},
	-- Hit-stun of M1 hits 1-3: the reaction ends exactly when the victim can act.
	HitReact = { priority = "Action3", length = Config.Stun.M1, markers = { "Impact", "Recover" } },
	-- Getting up must not outlast the wake-up stun immunity, or the player is locked while still "protected".
	Getup = {
		priority = "Action3",
		length = 0.5,
		maxLength = Config.Stun.WakeImmunity,
		markers = { "VFXStart", "Recover" },
	},
}

return Spec
