--!strict
-- Author: Lead Dev's Codex. Server-only; IDs are public routing identifiers, never secrets.
return {
	Enabled = false,
	CreditsEnabled = false,
	AllowedPlaceIds = { [80233446656820] = true },
	-- Fill with the private place's actual game.GameId before enabling. Empty denies every universe.
	AllowedGameIds = {} :: { [number]: boolean },
	-- Add a future public PlaceId AND its GameId here only at the later authorized release.
}
