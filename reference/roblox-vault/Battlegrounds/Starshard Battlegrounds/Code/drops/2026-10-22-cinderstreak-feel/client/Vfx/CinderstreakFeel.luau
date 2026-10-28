--!strict
-- Cinderstreak-only anticipation adapter. CombatFx should call only if its generic
-- startup cue did not already cover this move; hit-stop/audio stay in the shared path.
local Feel = require(script.Parent.Feel)

local CinderstreakFeel = {}
local EMBER = Color3.fromRGB(255, 153, 54)

function CinderstreakFeel.windup(model: Model, moveId: string, firstImpact: number)
	if moveId == "CometDive" and firstImpact > 0 then
		Feel.windup(model, firstImpact, EMBER)
	end
end

return CinderstreakFeel

