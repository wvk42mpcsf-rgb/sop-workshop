--!strict

export type AnimationIDs = { [string]: number }

-- v336 (assistant): the Seraph's own flight animations (hover + forward flight). Only the Seraph flies. 0 = no animation (procedural pose).
local AnimationIDs: AnimationIDs = {
	FlyForward = 99783545562837,
	FlyIdle = 75946249870857,
}

return AnimationIDs
