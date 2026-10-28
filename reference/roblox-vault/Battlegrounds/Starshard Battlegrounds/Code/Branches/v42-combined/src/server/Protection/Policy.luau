--!strict
-- Author: Lead Dev's Codex. Pure policy so boot behavior is independently testable.
local Policy = {}
export type Config = { Enabled: boolean, AllowedPlaceIds: { [number]: boolean }, AllowedGameIds: { [number]: boolean } }
function Policy.allowed(config: Config, placeId: number, gameId: number): boolean
	if not config.Enabled then
		return true
	end
	return placeId > 0
		and gameId > 0
		and config.AllowedPlaceIds[placeId] == true
		and config.AllowedGameIds[gameId] == true
end
return Policy
