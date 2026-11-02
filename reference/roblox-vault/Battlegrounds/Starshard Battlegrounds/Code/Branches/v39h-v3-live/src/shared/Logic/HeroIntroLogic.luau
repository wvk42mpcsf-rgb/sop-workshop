--!strict
-- graphics-r1 item 8 (Claude's order): the hero intro card after a confirmed pick, the pure half.
-- UI/HeroIntro applies it: ~1.5 s, skippable by any input, a slow camera push-in toward the hero's face, the hero's
-- own name in its palette colour. Reduced Motion: no camera move and no slide (a still card). Flashing Lights does
-- not matter because the card never flashes (it only fades). Names, roles and colours are ours (IP-safe).
local HeroIntroLogic = {}

export type Plan = { duration: number, push: boolean, slide: boolean, fadeIn: number, fadeOut: number }

HeroIntroLogic.DURATION = 1.5
HeroIntroLogic.FROM = 9 -- studs in front of the face at the start of the push
HeroIntroLogic.TO = 5.5 -- studs at the end
HeroIntroLogic.LIFT = 0.6 -- studs above the head line

-- R287 MUST FIX: the camera push also needs Camera Motion > 0 (the shared motion prefs; nil = default 1). Camera
-- Motion 0 keeps the card (and its slide, which is UI not camera) but never holds or writes the camera.
function HeroIntroLogic.plan(reducedMotion: boolean, cameraMotion: number?): Plan
	return {
		duration = HeroIntroLogic.DURATION,
		push = not reducedMotion and (cameraMotion or 1) > 0,
		slide = not reducedMotion,
		fadeIn = if reducedMotion then 0 else 0.18,
		fadeOut = 0.2,
	}
end

-- A live motion-prefs change while the card runs (R287): the plan from here on. Turning Reduced Motion on drops the
-- push and the slide and settles the card fully shown; Camera Motion 0 drops only the push. Never re-enables a push
-- or slide that was already dropped (a change mid-card only ever calms it).
function HeroIntroLogic.reconcile(current: Plan, reducedMotion: boolean, cameraMotion: number?): Plan
	local wanted = HeroIntroLogic.plan(reducedMotion, cameraMotion)
	return {
		duration = current.duration,
		push = current.push and wanted.push,
		slide = current.slide and wanted.slide,
		fadeIn = if reducedMotion then 0 else current.fadeIn,
		fadeOut = current.fadeOut,
	}
end

-- Ease-out cubic, clamped.
function HeroIntroLogic.ease(t: number): number
	local x = math.clamp(t, 0, 1)
	return 1 - (1 - x) ^ 3
end

-- Camera distance in front of the face at `elapsed` seconds into the push.
function HeroIntroLogic.distance(elapsed: number): number
	local k = HeroIntroLogic.ease(elapsed / HeroIntroLogic.DURATION)
	return HeroIntroLogic.FROM + (HeroIntroLogic.TO - HeroIntroLogic.FROM) * k
end

-- Card opacity (0 = hidden, 1 = shown) at `elapsed` for `plan`.
function HeroIntroLogic.opacity(plan: Plan, elapsed: number): number
	if elapsed < 0 or elapsed >= plan.duration then
		return 0
	end
	if plan.fadeIn > 0 and elapsed < plan.fadeIn then
		return elapsed / plan.fadeIn
	end
	local left = plan.duration - elapsed
	if left < plan.fadeOut then
		return left / plan.fadeOut
	end
	return 1
end

-- Any of these skips the card (keyboard, mouse buttons, touch, gamepad buttons); mouse moves and wheel do not.
function HeroIntroLogic.skips(inputType: string): boolean
	return inputType == "Keyboard"
		or inputType == "MouseButton1"
		or inputType == "MouseButton2"
		or inputType == "Touch"
		or string.sub(inputType, 1, 7) == "Gamepad"
end

return HeroIntroLogic
