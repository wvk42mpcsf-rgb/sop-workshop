--!strict
-- Author: Lead Dev's Codex. Server-only; IDs are public routing identifiers, never secrets.
return {
	Enabled = false,
	CreditsEnabled = false,
	AllowedPlaceIds = { [80233446656820] = true },
	-- Private place 80233446656820 belongs to universe 10772660600 (read-only lookup, 2026-10-24:
	-- apis.roblox.com/universes/v1/places/80233446656820/universe). Re-confirm with game.GameId in the
	-- private session before turning Enabled on. Empty denies every universe.
	AllowedGameIds = { [10772660600] = true } :: { [number]: boolean },
	-- Add a future public PlaceId AND its GameId here only at the later authorized release.
}
