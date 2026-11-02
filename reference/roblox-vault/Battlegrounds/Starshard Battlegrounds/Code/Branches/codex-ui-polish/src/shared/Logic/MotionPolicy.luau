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

-- The Camera Motion setting from an attribute value (missing / bad = 1, clamped 0..1).
function MotionPolicy.cameraMotion(value: any): number
	return if type(value) == "number" and value == value then math.clamp(value, 0, 1) else 1
end

return table.freeze(MotionPolicy)
