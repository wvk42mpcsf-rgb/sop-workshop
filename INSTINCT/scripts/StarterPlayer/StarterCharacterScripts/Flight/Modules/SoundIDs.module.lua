-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterPlayer.StarterCharacterScripts.Flight.Modules.SoundIDs (ModuleScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

--!strict

export type SoundDefinition = {
	Id: number,
	Volume: number,
	PitchVariance: number?,
	MaxDistance: number?,
	Looped: boolean?,
}

export type SoundIDs = { [string]: SoundDefinition }

local SoundIDs: SoundIDs = {
	Wind = { Id = 596046130, Volume = 0.5, Looped = true, MaxDistance = 60 },
	Launch = { Id = 14950556619, Volume = 0.6 },
	Boost = { Id = 14950556619, Volume = 0.7 },
	Land = { Id = 14950556619, Volume = 0.45, PitchVariance = 0.06 },
}

return SoundIDs
