--!strict
-- Motion and readability rules for UI and showcase presentation (codex/ui-polish; Claude R192 must/should-fixes).
-- Pure; the client reads Roblox's ReducedMotionEnabled, the Camera Motion setting attribute and the tier through
-- Vfx/VfxBudget and asks here. Nothing here moves the camera: SurgeCamera stays the only owner of FOV and shake.
--
--   caption(prefs)          banners and the district arrival: "slide" or "static". ReducedMotion or Camera
--                           Motion 0 is static; the Surge Cinematic setting is NOT part of this (R192).
--   pedestal(prefs)         the picker's world-stage aura: Low = 0 animated auras; ReducedMotion = no spin/bob.
--   menu(open, visible, reduced, popScale)  Polish.menu's step; closing a hidden panel never touches Visible.
--   surgeCue(isLocal, tier, reducedEffects)  "outline" = a steady Highlight on an enemy in Surge (Low / Reduced).
--   pickerZoom(prefs, replaced)  the picker's 70 -> 50 zoom: "snap" under ReducedMotion OR Camera Motion 0 (it is a
--                           camera motion) or on a replaced camera; else "tween". (R-review 2026-10-23, finding 1.)
--   menuSettle / popupSettle / bannerSettle / surgeCueSettle  what an effect that is ALREADY running does when a
--                           setting changes (R-review finding 2): finish still, freeze, add or remove; never restart.
--
--   pressScale(restPx, chain, minTouch, squash)  Theme.hover's press scale (R232 MUST FIX): the full squash only
--                           while the composed pressed size (rest x worst outer scale x press) stays >= MinTouch.
--
-- Setting scope (explicit, R-review): Camera Motion 0 is a CAMERA setting. It stills the picker zoom, captions /
-- banners and the pedestal (still()). Panel pops, button hover and damage popups are UI motion and follow Roblox
-- Reduced Motion only. Tier and Reduced Effects drive the pedestal (Low) and the enemy Surge cue.
export type Prefs = {
	tier: string,
	reducedMotion: boolean, -- GuiService.ReducedMotionEnabled
	cameraMotion: number, -- Set_CameraMotion 0..1 (default 1)
	reducedEffects: boolean,
	surgeCinematic: boolean?, -- accepted and ignored on purpose (see caption)
}

export type Pedestal = { spin: boolean, bob: boolean, particles: boolean }

export type MenuStep = {
	setVisible: boolean?, -- nil = leave Visible alone
	scale: number?, -- snap the UIScale to this first (nil = leave it)
	tween: ("open" | "close")?,
}

local MotionPolicy = {}

function MotionPolicy.still(prefs: Prefs): boolean
	return prefs.reducedMotion or prefs.cameraMotion <= 0
end

function MotionPolicy.caption(prefs: Prefs): "slide" | "static"
	return if MotionPolicy.still(prefs) then "static" else "slide"
end

function MotionPolicy.pedestal(prefs: Prefs): Pedestal
	if prefs.tier == "Low" then
		return { spin = false, bob = false, particles = false }
	end
	local still = MotionPolicy.still(prefs)
	return { spin = not still, bob = not still, particles = not prefs.reducedEffects }
end

function MotionPolicy.menu(open: boolean, visible: boolean, reduced: boolean, popScale: number): MenuStep
	if not open and not visible then
		return { setVisible = nil, scale = 1, tween = nil } -- R192 must-fix: no one-frame flash of a hidden panel
	end
	if reduced then
		return { setVisible = open, scale = 1, tween = nil }
	end
	if open then
		return { setVisible = true, scale = if visible then nil else popScale, tween = "open" }
	end
	return { setVisible = nil, scale = nil, tween = "close" } -- hidden when the close tween completes
end

function MotionPolicy.surgeCue(isLocal: boolean, tier: string, reducedEffects: boolean): "outline" | "none"
	if isLocal then
		return "none" -- your own Surge already has the HUD bar and banner
	end
	return if tier == "Low" or reducedEffects then "outline" else "none"
end

function MotionPolicy.pickerZoom(prefs: Prefs, replaced: boolean): "snap" | "tween"
	return if replaced or MotionPolicy.still(prefs) then "snap" else "tween"
end

-- A menu pop/close tween that is running when Reduced Motion turns on: finish it at its end state now.
-- nil = leave it running (no tween, or motion still allowed).
function MotionPolicy.menuSettle(tween: ("open" | "close")?, reduced: boolean): MenuStep?
	if tween == nil or not reduced then
		return nil
	end
	return { setVisible = tween == "open", scale = 1, tween = nil }
end

export type PopupSettle = { stopBounce: boolean, stopRise: boolean }

-- A live popup when the motion setting changes: drop its bounce (scale to 1) / freeze its rise when the new style
-- has none. Turning motion back on never restarts a live popup (no jump); the next popup uses the new style.
function MotionPolicy.popupSettle(style: { bounce: boolean, rise: number }): PopupSettle
	return { stopBounce = not style.bounce, stopRise = style.rise <= 0 }
end

-- A sliding banner when the setting changes: "snap" to where the slide was going (or off-screen when hiding).
function MotionPolicy.bannerSettle(prefs: Prefs, sliding: boolean): "snap" | "keep"
	return if sliding and MotionPolicy.still(prefs) then "snap" else "keep"
end

-- An enemy Surge that is still running (remaining = seconds left of the server-confirmed Surge) when the tier or
-- Reduced Effects changes: add the steady outline, remove it, or keep what is there.
function MotionPolicy.surgeCueSettle(
	want: "outline" | "none",
	has: boolean,
	remaining: number
): "add" | "remove" | "keep"
	if not (remaining > 0) then
		return if has then "remove" else "keep"
	end
	if want == "outline" and not has then
		return "add"
	end
	if want == "none" and has then
		return "remove"
	end
	return "keep"
end

-- The Camera Motion setting from an attribute value (missing / bad = 1, clamped 0..1).
function MotionPolicy.cameraMotion(value: any): number
	return if type(value) == "number" and value == value then math.clamp(value, 0, 1) else 1
end

-- R232 MUST FIX (Codex R-review 2026-10-23, integration): a press used to squash every hover target to 0.94, so a
-- 46 px menu entry measured 46 x 0.94 x 0.96 = 41.51 px mid-pop. restPx is the target's smaller side at press scale
-- 1 with its ancestors at their CURRENT scale; chain is the extra worst-case outer factor still to come (the menu
-- pop's 0.96 when the target sits in a panel that may be popping, else 1). The press keeps the full squash on big
-- buttons and shrinks less (never grows) on small ones, so the pressed hit area stays >= minTouch. A target that is
-- already below minTouch at rest gets no squash at all (1): pressing never makes it smaller.
function MotionPolicy.pressScale(restPx: number, chain: number, minTouch: number, squash: number): number
	local room = restPx * chain
	if room <= 0 or room <= minTouch then
		return 1
	end
	return math.clamp(math.max(squash, minTouch / room), squash, 1)
end

-- R240 MUST FIX (Codex R238 fix review 2026-10-23): Back.Out overshoots PAST its destination, so a shrinking tween
-- (press, hover -> press, hover leave) dipped below the guarded pressScale destination mid-animation (about 43.8 px
-- on a 46 px button). Any tween that shrinks a touch target uses the monotonic Quad.Out, whose every sample lies
-- between its start and its destination; growing tweens keep Back's playful overshoot (it only ever overshoots up).
export type ResizeEase = "Back" | "Quad"

function MotionPolicy.resizeEase(from: number, to: number): ResizeEase
	return if to < from then "Quad" else "Back"
end

-- The Out easing curves Theme.hover uses (Roblox EasingStyle Back / Quad, direction Out), for the tests.
local BACK = 1.70158
function MotionPolicy.easeOut(style: ResizeEase, t: number): number
	t = math.clamp(t, 0, 1)
	if style == "Back" then
		local u = t - 1
		return 1 + (BACK + 1) * u * u * u + BACK * u * u
	end
	return 1 - (1 - t) * (1 - t)
end

return table.freeze(MotionPolicy)
