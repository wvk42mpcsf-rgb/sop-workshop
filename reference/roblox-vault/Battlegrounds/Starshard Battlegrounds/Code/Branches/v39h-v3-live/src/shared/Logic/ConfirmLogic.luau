--!strict
-- Gap 8 (Claude's Feel Gap Review 2026-10-23, codex/block-vfx-fix): the Surge confirm beat, the pure half.
-- The server decides `Finisher` from its own move data (serverFinisher); the client never guesses from a move name.
-- Client side (Vfx/ConfirmBeat): only the attacker and the victim get the beat, one per Dedupe window; the camera
-- part goes through SurgeCamera's punch channel ("Confirm", Config.Camera.Punch.Confirm), the vignette is gated
-- here. Presentation only: nothing on the server waits, slows or pauses for it.
local Types = require("../Data/Types")

local ConfirmLogic = {}

export type ConfirmConfig = {
	Duration: number,
	Dedupe: number,
	VignetteAlpha: number,
	VignetteFadeIn: number,
	VignetteFadeOut: number,
	VignetteDepth: number,
}
export type State = { lastAt: number? }
export type Prefs = {
	tier: string,
	reducedEffects: boolean,
	reducedMotion: boolean,
	cameraMotion: number,
}

-- SERVER: a landed Surge-skill ender. The move must be one of the hero's own Surge skills (by identity or id) and
-- the hit must be flagged `ender`; only a clean Hit counts (never blocked, parried, countered or immune).
function ConfirmLogic.serverFinisher(hero: Types.Hero, move: Types.Move, hit: Types.Hit, result: string): boolean
	if result ~= "Hit" or hit.ender ~= true then
		return false
	end
	for _, skill in hero.surge.skills do
		if skill == move or skill.id == move.id then
			return true
		end
	end
	return false
end

-- CLIENT: does this HitFx give the local player a beat? Finisher + Kind 0 + you are the attacker or the victim.
function ConfirmLogic.involved(finisher: boolean?, kind: number, mineAttacker: boolean, mineVictim: boolean): boolean
	return finisher == true and kind == 0 and (mineAttacker or mineVictim)
end

function ConfirmLogic.newState(): State
	return { lastAt = nil }
end

-- One beat per Dedupe window: true (and the window moves) for the first, false for a repeat inside it.
function ConfirmLogic.accept(state: State, now: number, config: ConfirmConfig): boolean
	local last = state.lastAt
	if last ~= nil and now - last < config.Dedupe then
		return false
	end
	state.lastAt = now
	return true
end

-- Which parts play: the camera (none under Reduced Motion / Camera Motion 0 / Reduced Effects; SurgeCamera's own
-- punch amplitude applies the same rule again) and the vignette (none on Low or under Reduced Effects).
function ConfirmLogic.parts(prefs: Prefs): (boolean, boolean)
	local camera = not prefs.reducedMotion and not prefs.reducedEffects and prefs.cameraMotion > 0
	local vignette = prefs.tier ~= "Low" and not prefs.reducedEffects
	return camera, vignette
end

-- Vignette opacity `elapsed` s into the beat: fades in, holds at VignetteAlpha, fades out, exactly 0 from Duration.
function ConfirmLogic.vignetteAlpha(elapsed: number, config: ConfirmConfig): number
	if elapsed ~= elapsed or elapsed <= 0 or elapsed >= config.Duration then
		return 0
	end
	local peak = math.clamp(config.VignetteAlpha, 0, 1)
	local fadeIn = if config.VignetteFadeIn > 0 then math.clamp(elapsed / config.VignetteFadeIn, 0, 1) else 1
	local left = config.Duration - elapsed
	local fadeOut = if config.VignetteFadeOut > 0 then math.clamp(left / config.VignetteFadeOut, 0, 1) else 1
	return peak * math.min(fadeIn, fadeOut)
end

-- A cut is needed when the local fighter's Surge has just ended or its hero changed (respawn / death are hooked
-- on the character directly).
function ConfirmLogic.cutOnFighter(wasSurge: boolean?, isSurge: boolean?, wasHero: string?, isHero: string?): boolean
	if wasSurge == true and isSurge ~= true then
		return true
	end
	return wasHero ~= nil and isHero ~= wasHero
end

-- R232 (Codex R-review, block-vfx-fix MUST FIX 1): a Finisher that gives the local player the confirm beat OWNS
-- that hit's camera. The ordinary punch the same HitFx would earn (the attacker's "Ender") is dropped, so the
-- attacker reads exactly the Confirm curve (64 at 0.10 s, not 67.375) and attacker and victim see the same beat.
-- Every other hit keeps its ordinary punch unchanged. Applies whether or not this beat was deduped or its camera
-- part gated off (one beat per finisher moment, never a second FOV kick on top).
function ConfirmLogic.ordinaryPunch<P>(
	finisher: boolean?,
	kind: number,
	mineAttacker: boolean,
	mineVictim: boolean,
	ordinary: P?
): P?
	if ConfirmLogic.involved(finisher, kind, mineAttacker, mineVictim) then
		return nil
	end
	return ordinary
end

return ConfirmLogic
