-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterPlayer.StarterCharacterScripts.Flight.Modules.AnimationIDs (ModuleScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

--!strict

export type AnimationIDs = { [string]: number }

-- v336 (Tab): the Seraph's own flight animations (hover + forward flight). Only the Seraph flies. 0 = no animation (procedural pose).
local AnimationIDs: AnimationIDs = {
	FlyForward = 99783545562837,
	FlyIdle = 75946249870857,
}

return AnimationIDs
