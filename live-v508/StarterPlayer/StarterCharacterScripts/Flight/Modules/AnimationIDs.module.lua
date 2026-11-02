--!strict

export type AnimationIDs = { [string]: number }

-- v336 (Tab): the Seraph's own flight animations (hover + forward flight). Only the Seraph flies. 0 = no animation (procedural pose).
local AnimationIDs: AnimationIDs = {
	FlyForward = 75193535662848,
	FlyIdle = 75946249870857,
}

return AnimationIDs
