--!strict
-- Author: Lead Dev's Codex. Must execute BEFORE service/Net requires in the sole server entry point.
local Config = require(script.Parent.Config)
local Policy = require(script.Parent.Policy)
local Credit = require(script.Parent.OwnerCredit)
local BootGate = {}
function BootGate.allow(): boolean
	local allowed = Policy.allowed(Config, game.PlaceId, game.GameId)
	if not allowed then
		warn("[Starshard] Place protection denied gameplay boot.")
		-- No remotes, data writes, purchases, or gameplay services may start after this result.
		return false
	end
	if Config.CreditsEnabled then
		game:GetService("ReplicatedStorage"):SetAttribute("StarshardOwnerCredit", Credit.Display)
	end
	return true
end
return BootGate
