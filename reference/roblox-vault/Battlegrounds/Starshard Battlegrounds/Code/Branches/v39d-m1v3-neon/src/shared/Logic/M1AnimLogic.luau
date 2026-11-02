--!strict
-- v39c/v39d (codex/v39-m1-anim, codex/v39d-m1v3-neon): which authored M1 clip plays for a move, whether clips are on, and the playback speed.
-- Pure; Client/Vfx/M1Anim plays the published clips. Config.Feel.M1Anim documents the flag and the ids.
-- Clip names are the KeyframeSequence names in every set (v2 now, v3 later): a new set keeps these six names.
local Types = require("../Data/Types")

local M1AnimLogic = {}

export type ClipRef = { id: string, length: number }
-- v39d: a Studio-only review set (KeyframeSequenceProvider temp ids from ReplicatedStorage.StudioAnims.<Set>),
-- picked over the published ids while the Workspace bool attribute <Attribute> is true. Never outside Studio.
export type ReviewConfig = { Set: string, Attribute: string }
export type AnimConfig = {
	Enabled: boolean,
	Attribute: string,
	Set: string,
	Clips: { [string]: ClipRef },
	Review: ReviewConfig,
	FadeIn: number,
	FadeOut: number,
}

M1AnimLogic.CHAIN = { "SSB_M1_1_Straight", "SSB_M1_2_Hook", "SSB_M1_3_BodyShot", "SSB_M1_4_Finisher" }
M1AnimLogic.LAUNCHER = "SSB_M1_Launcher"
M1AnimLogic.SLAM = "SSB_M1_Downslam"
M1AnimLogic.MARKER = "Hit"

-- The clip for one of the hero's own M1 moves, nil for anything else. The chain's last hit is always the
-- finisher; earlier hits cycle Straight / Hook / BodyShot (every hero has 4 today).
function M1AnimLogic.clipFor(hero: Types.Hero, move: Types.Move): string?
	local m1 = hero.m1
	if move.id == m1.launcher.id then
		return M1AnimLogic.LAUNCHER
	elseif move.id == m1.slam.id then
		return M1AnimLogic.SLAM
	end
	local chain = m1.chain
	for index, entry in chain do
		if entry.id == move.id then
			if index == #chain then
				return M1AnimLogic.CHAIN[4]
			end
			return M1AnimLogic.CHAIN[(index - 1) % 3 + 1]
		end
	end
	return nil
end

-- Clips play with the config flag on, or with the Workspace attribute a boolean true.
function M1AnimLogic.active(cfg: AnimConfig, attribute: any): boolean
	return cfg.Enabled == true or attribute == true
end

-- v39d: the Studio-only review set plays instead of the published ids only in Studio with a boolean true attribute.
function M1AnimLogic.reviewOn(isStudio: boolean, attribute: any): boolean
	return isStudio == true and attribute == true
end

-- A usable published Animation id: "rbxassetid://" and digits only, nothing else.
function M1AnimLogic.validId(id: any): boolean
	return type(id) == "string" and string.match(id, "^rbxassetid://%d+$") ~= nil
end

-- Play speed that fits the clip into the move's own (pace-scaled) duration; 1 when either is unusable.
function M1AnimLogic.speed(clipLength: number, duration: number): number
	if clipLength ~= clipLength or duration ~= duration or clipLength <= 0 or duration <= 0 then
		return 1
	end
	return clipLength / duration
end

return M1AnimLogic
