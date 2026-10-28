--!strict
-- R415 (Claude, 2026-10-24): the pure half of Vfx/NeonImpact, the neon shock rings, core pop and launcher pillar
-- that sit on top of HitVfx's flash and sparks (the look Lead Dev picked: RyNox UGC TikTok ZTfuGCRnV). plan() turns a
-- style plus the player's prefs into a list of pieces; Vfx/NeonImpact only draws them. Values are PROPOSALS
-- (Config.Feel.NeonImpact when CRD adds it, else DEFAULTS). Client-only cosmetics, no asset ids.
local NeonImpactLogic = {}

export type Style = "Light" | "Heavy" | "Ender" | "Launch" | "Slam"
export type Axis = "facing" | "up"
export type Tint = "glow" | "accent" | "white"
export type Piece = {
	kind: "ring" | "core" | "pillar",
	axis: Axis,
	tint: Tint,
	delay: number, -- seconds after contact
	life: number,
	r0: number, -- start radius (studs)
	r1: number, -- end radius
	thick: number, -- ring wall (studs); pillars use it as the height
	ground: boolean, -- drawn at the victim's feet instead of the contact point
}
export type Prefs = { tier: string, reducedEffects: boolean, reducedMotion: boolean }
export type NeonConfig = {
	Enabled: boolean,
	AccentHueShift: number,
	ReducedMotionLife: number,
	ReducedMotionSize: number,
	Styles: { [string]: { Piece } },
}

local function ring(tint: Tint, r1: number, life: number, delay: number?, ground: boolean?): Piece
	return {
		kind = "ring",
		axis = if ground then "up" else "facing",
		tint = tint,
		delay = delay or 0,
		life = life,
		r0 = r1 * 0.2,
		r1 = r1,
		thick = math.max(0.12, r1 * 0.09),
		ground = ground == true,
	}
end

local function core(r0: number, life: number): Piece
	return {
		kind = "core",
		axis = "facing",
		tint = "white",
		delay = 0,
		life = life,
		r0 = r0,
		r1 = r0 * 0.15,
		thick = 0,
		ground = false,
	}
end

local function pillar(height: number, radius: number, life: number): Piece
	return {
		kind = "pillar",
		axis = "up",
		tint = "glow",
		delay = 0,
		life = life,
		r0 = radius,
		r1 = radius * 0.08,
		thick = height,
		ground = true,
	}
end

NeonImpactLogic.DEFAULTS = table.freeze({
	Enabled = false, -- flag OFF until Lead Dev has seen it side by side
	AccentHueShift = 0.45, -- the second ring: the hero glow's near-complement (cyan glow -> magenta accent)
	ReducedMotionLife = 0.6, -- shorter, and...
	ReducedMotionSize = 0.7, -- ...no growth: drawn at 70% of the end size and only fades
	Styles = {
		Light = { ring("glow", 2.0, 0.14), core(0.6, 0.07) },
		Heavy = { ring("glow", 2.6, 0.17), core(0.75, 0.08) },
		Ender = {
			ring("glow", 3.6, 0.24),
			ring("accent", 2.4, 0.2, 0.03),
			ring("glow", 4.5, 0.28, 0.02, true),
			core(1.1, 0.1),
		},
		Launch = { pillar(22, 0.7, 0.32), ring("glow", 2.5, 0.2, 0, true), core(0.9, 0.08) },
		Slam = {
			ring("accent", 5.5, 0.3, 0, true),
			ring("glow", 3.2, 0.24, 0.03, true),
			ring("white", 1.8, 0.12, 0, true),
			core(1.1, 0.1),
		},
	},
}) :: NeonConfig

-- What to draw for one landed contact. Reduced Effects: nothing. Low tier: the first piece and the core only.
-- Reduced Motion: no growth (fixed 70% size), shorter life, no pillar (a tall moving beam is the most motion).
function NeonImpactLogic.plan(style: Style, prefs: Prefs, config: NeonConfig?): { Piece }
	local cfg = config or NeonImpactLogic.DEFAULTS
	if not cfg.Enabled or prefs.reducedEffects then
		return {}
	end
	local pieces = cfg.Styles[style]
	if not pieces then
		return {}
	end
	local out: { Piece } = {}
	for index, piece in pieces do
		local keep = prefs.tier ~= "Low" or index == 1 or piece.kind == "core"
		if prefs.reducedMotion and piece.kind == "pillar" then
			keep = false
		end
		if keep then
			local p = table.clone(piece)
			if prefs.reducedMotion then
				local size = p.r1 * cfg.ReducedMotionSize
				if p.kind == "core" then
					size = p.r0 * cfg.ReducedMotionSize
				end
				p.r0, p.r1 = size, size
				p.life *= cfg.ReducedMotionLife
			end
			table.insert(out, p)
		end
	end
	return out
end

-- The one concurrent-effect claim covers the whole burst, so it must last as long as the slowest piece.
function NeonImpactLogic.burstLife(pieces: { Piece }): number
	local life = 0
	for _, p in pieces do
		life = math.max(life, p.delay + p.life)
	end
	return life
end

-- The style CombatFx should ask for: the move's own tag wins (launcher / downslam), else the hit weight.
function NeonImpactLogic.styleFor(weight: string, launcher: boolean?, downslam: boolean?): Style
	if downslam then
		return "Slam"
	elseif launcher then
		return "Launch"
	elseif weight == "Ender" then
		return "Ender"
	elseif weight == "Heavy" then
		return "Heavy"
	end
	return "Light"
end

-- v39d (CRD review): on with Config.Feel.NeonImpact.Enabled, or a Workspace attribute that is a boolean true.
function NeonImpactLogic.active(enabled: boolean, attribute: any): boolean
	return enabled == true or attribute == true
end

-- v39d (CRD review): the style for one HitFx, nil = draw nothing. Only a LANDED hit (HitFx Kind 0) draws: a
-- blocked / perfect / guard-break / counter / safe HitFx still names its Move + Hit, so the server-named hit alone
-- is not enough. The pillar is for the hero's own M1 launcher only: the M1 finisher and ~45 skill hits also carry
-- `lift`, and a lift test would put a 22-stud pillar on every one of them.
function NeonImpactLogic.styleForContact(kind: number, weight: string, m1Launcher: boolean, downslam: boolean): Style?
	if kind ~= 0 then
		return nil
	end
	return NeonImpactLogic.styleFor(weight, m1Launcher, downslam)
end

-- The accent ring's colour: the glow's hue shifted, same saturation, full value (so every hero keeps a 2-tone look).
function NeonImpactLogic.accentHue(h: number, shift: number): number
	return (h + shift) % 1
end

return NeonImpactLogic
