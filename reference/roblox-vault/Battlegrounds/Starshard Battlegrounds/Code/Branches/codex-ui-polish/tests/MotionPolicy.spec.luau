-- codex/ui-polish: ReducedMotion / Camera Motion / Low rules for captions, the showcase pedestal and menus.
local Config = require("../src/shared/Config")
local MotionPolicy = require("../src/shared/Logic/MotionPolicy")
local Palette = require("../src/shared/Visual/Palette")
local expect = require("./lib/expect")

local cases = {}

local function prefs(over: { [string]: any }?): MotionPolicy.Prefs
	local p: any = { tier = "High", reducedMotion = false, cameraMotion = 1, reducedEffects = false }
	for k, v in over or {} do
		p[k] = v
	end
	return p
end

cases["captions go static on ReducedMotion or Camera Motion 0, never on the Surge Cinematic setting"] = function()
	expect.equal(MotionPolicy.caption(prefs()), "slide")
	expect.equal(MotionPolicy.caption(prefs({ reducedMotion = true })), "static")
	expect.equal(MotionPolicy.caption(prefs({ cameraMotion = 0 })), "static")
	expect.equal(MotionPolicy.caption(prefs({ surgeCinematic = false })), "slide", "R192: not the Surge setting")
end

cases["Low pedestal has no animated aura; ReducedMotion stops spin and bob"] = function()
	local low = MotionPolicy.pedestal(prefs({ tier = "Low" }))
	expect.truthy(not low.spin and not low.bob and not low.particles, "Low = 0 animated auras")
	local still = MotionPolicy.pedestal(prefs({ reducedMotion = true }))
	expect.truthy(not still.spin and not still.bob, "ReducedMotion = static")
	expect.equal(MotionPolicy.pedestal(prefs({ cameraMotion = 0 })).spin, false)
	expect.equal(MotionPolicy.pedestal(prefs({ reducedEffects = true })).particles, false)
	local full = MotionPolicy.pedestal(prefs())
	expect.truthy(full.spin and full.bob and full.particles, "High default animates")
end

cases["closing a hidden menu never touches Visible (R192 must-fix)"] = function()
	local step = MotionPolicy.menu(false, false, false, Config.Ui.MenuPop)
	expect.equal(step.setVisible, nil)
	expect.equal(step.tween, nil)
	expect.equal(step.scale, 1)
end

cases["menus snap under ReducedMotion and pop otherwise"] = function()
	local snapOpen = MotionPolicy.menu(true, false, true, Config.Ui.MenuPop)
	expect.equal(snapOpen.setVisible, true)
	expect.equal(snapOpen.tween, nil)
	expect.equal(snapOpen.scale, 1)
	local snapClose = MotionPolicy.menu(false, true, true, Config.Ui.MenuPop)
	expect.equal(snapClose.setVisible, false)
	local open = MotionPolicy.menu(true, false, false, Config.Ui.MenuPop)
	expect.equal(open.tween, "open")
	expect.equal(open.scale, Config.Ui.MenuPop)
	local close = MotionPolicy.menu(false, true, false, Config.Ui.MenuPop)
	expect.equal(close.tween, "close")
	expect.equal(close.setVisible, nil, "hidden only when the tween completes")
end

cases["a 46 px menu target stays at least 44 px at the smallest pop scale"] = function()
	expect.truthy(Config.Ui.MenuTargetMin * Config.Ui.MenuPop >= Config.Ui.MinTouch, "46 x 0.96 >= 44")
end

cases["enemy Surge gets a steady outline on Low or Reduced Effects only"] = function()
	expect.equal(MotionPolicy.surgeCue(false, "Low", false), "outline")
	expect.equal(MotionPolicy.surgeCue(false, "High", true), "outline")
	expect.equal(MotionPolicy.surgeCue(false, "High", false), "none")
	expect.equal(MotionPolicy.surgeCue(true, "Low", true), "none")
end

cases["Camera Motion attribute defaults to 1 and clamps"] = function()
	expect.equal(MotionPolicy.cameraMotion(nil), 1)
	expect.equal(MotionPolicy.cameraMotion("x"), 1)
	expect.equal(MotionPolicy.cameraMotion(0 / 0), 1)
	expect.equal(MotionPolicy.cameraMotion(-2), 0)
	expect.equal(MotionPolicy.cameraMotion(0.5), 0.5)
end

cases["UI tokens: slate text on gold passes WCAG AA, pale on gold does not"] = function()
	expect.truthy(Palette.contrast(Palette.slate, Palette.gold) >= 4.5, "slate on gold")
	expect.truthy(Palette.contrast(Palette.pale, Palette.gold) < 3, "pale on gold fails")
	expect.truthy(Palette.contrast(Palette.pale, Palette.slate) >= 7, "pale on slate")
	expect.truthy(Palette.contrast(Palette.subdued, Palette.slate) >= 4.5, "subdued on slate")
	expect.truthy(Palette.contrast(Palette.surgeText, Palette.slate) >= 4.5, "surge text on slate")
	expect.truthy(Palette.contrast(Palette.pale, Palette.raised) >= 4.5, "ghost buttons")
	expect.equal(Palette.hex(Palette.gold), "#EDBC72")
end

return cases
