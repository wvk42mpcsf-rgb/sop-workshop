--!strict
-- Claude (2026-10-25, R420 loop): per-hero Surge activation cinematics in the "charge -> burst -> hold" shape of
-- Lead Dev's reference (TikTok ZTfuGCRnV). Same 1.2 s total as Config.Camera.Surge so gameplay timing is unchanged;
-- only the camera beats and the neon pieces differ per hero. Beats use Config.Camera.Surge.Beats' format
-- { from s, to s, fovFrom, fovTo }. `fx` entries are NeonImpact styles fired at `at` seconds (Vfx/NeonImpact drop),
-- `where` = "self" (hero's feet / chest) or "ahead" (6 studs in front). Reduced Motion: SurgeCamera already
-- flattens beats; NeonImpact already drops growth and pillars. No asset ids.
export type Beat = { number }
export type Fx = { at: number, style: string, where: "self" | "ahead" }
export type Cinematic = { beats: { Beat }, revealAt: number, revealShake: number, fx: { Fx } }

local function c(beats: { Beat }, revealAt: number, revealShake: number, fx: { Fx }): Cinematic
	return { beats = beats, revealAt = revealAt, revealShake = revealShake, fx = fx }
end
-- Shared shapes: a slow push-in charge, a snap-out burst, a settle.
local PUSH = { { 0, 0.35, 0, -10 }, { 0.35, 0.5, -10, -12 }, { 0.5, 0.75, -12, 4 }, { 0.75, 1.2, 4, 0 } }
local SNAP = { { 0, 0.25, 0, -6 }, { 0.25, 0.4, -6, -14 }, { 0.4, 0.6, -14, 6 }, { 0.6, 1.2, 6, 0 } }
local HEAVY = { { 0, 0.45, 0, -12 }, { 0.45, 0.55, -12, -14 }, { 0.55, 0.85, -14, 3 }, { 0.85, 1.2, 3, 0 } }

return table.freeze({
	-- Golden Hour: sunrise. Gold ground ring charges, then a dawn pillar.
	Shield = c(PUSH, 0.5, 0.7, { { at = 0.1, style = "Light", where = "self" }, { at = 0.5, style = "Launch", where = "self" } }),
	-- Wildfire: flare-up. Two fast embers then an Ender burst.
	Ember = c(SNAP, 0.4, 0.6, { { at = 0.15, style = "Light", where = "self" }, { at = 0.28, style = "Light", where = "self" }, { at = 0.4, style = "Ender", where = "self" } }),
	-- Landslide: the ground answers. Long heavy charge, a Slam ripple.
	Stone = c(HEAVY, 0.55, 1.0, { { at = 0.2, style = "Heavy", where = "self" }, { at = 0.55, style = "Slam", where = "self" } }),
	-- Clear Sky: calm field. A soft ring, then a wide Ender ring (no shake spike).
	Prism = c(PUSH, 0.5, 0.4, { { at = 0.15, style = "Light", where = "self" }, { at = 0.5, style = "Ender", where = "self" } }),
	-- Spiral Gale: R034 rules, so no rings. Core pops only, spirals come from Auras.
	Tenfold = c(SNAP, 0.4, 0.6, {}),
	-- Overclock: drones lock on. Three quick Light pops ahead, then Ender.
	Talonix = c(SNAP, 0.4, 0.6, { { at = 0.1, style = "Light", where = "ahead" }, { at = 0.2, style = "Light", where = "ahead" }, { at = 0.4, style = "Ender", where = "self" } }),
	-- Polarity: the plate lifts. Heavy charge, Ender burst.
	Ferrovane = c(HEAVY, 0.55, 0.8, { { at = 0.25, style = "Heavy", where = "self" }, { at = 0.55, style = "Ender", where = "self" } }),
	-- Chain Reaction: chips pop in a chain, then the big one.
	Hexcharge = c(SNAP, 0.4, 0.7, { { at = 0.1, style = "Light", where = "ahead" }, { at = 0.18, style = "Light", where = "ahead" }, { at = 0.26, style = "Light", where = "ahead" }, { at = 0.4, style = "Ender", where = "ahead" } }),
	-- Blue Comet: blink-in. One Light, then a Launch streak.
	Hopscotch = c(SNAP, 0.4, 0.5, { { at = 0.15, style = "Light", where = "self" }, { at = 0.4, style = "Launch", where = "self" } }),
	-- Storm Crown: the sky opens. Long dark charge, then a sky pillar and a Slam.
	Storm = c(HEAVY, 0.55, 1.1, { { at = 0.3, style = "Heavy", where = "self" }, { at = 0.55, style = "Launch", where = "ahead" }, { at = 0.6, style = "Slam", where = "ahead" } }),
	-- Max Output: thrusters roar. A rising pillar under the hero.
	Steel = c(PUSH, 0.5, 0.8, { { at = 0.2, style = "Heavy", where = "self" }, { at = 0.5, style = "Launch", where = "self" } }),
	-- Star Chart: constellations. Three soft rings, then an Ender.
	Rift = c(PUSH, 0.5, 0.5, { { at = 0.1, style = "Light", where = "self" }, { at = 0.22, style = "Light", where = "self" }, { at = 0.34, style = "Light", where = "self" }, { at = 0.5, style = "Ender", where = "self" } }),
	-- Rune Crown: an edict. A Heavy glyph, then a Slam.
	Rune = c(HEAVY, 0.55, 0.9, { { at = 0.25, style = "Heavy", where = "self" }, { at = 0.55, style = "Slam", where = "self" } }),
	-- Wild Rush: a roar. A fast snap, then an Ender.
	Claw = c(SNAP, 0.4, 0.8, { { at = 0.2, style = "Heavy", where = "self" }, { at = 0.4, style = "Ender", where = "self" } }),
	-- Rooftop Run: a zip line. A Light pop ahead, then a Launch.
	Swing = c(SNAP, 0.4, 0.5, { { at = 0.2, style = "Light", where = "ahead" }, { at = 0.4, style = "Launch", where = "self" } }),
}) :: { [string]: Cinematic }
