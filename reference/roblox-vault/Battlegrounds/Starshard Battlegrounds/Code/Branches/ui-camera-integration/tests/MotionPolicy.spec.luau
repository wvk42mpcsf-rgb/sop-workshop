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

-- ── R-review 2026-10-23 (Camera UI Integration Review) ──

local fs = require("@lune/fs")
local function source(path: string): string
	return (string.gsub(fs.readFile(path), "%-%-[^\n]*", ""))
end

cases["R-review F1: the picker zoom snaps on Camera Motion 0 even with Reduced Motion off"] = function()
	expect.equal(MotionPolicy.pickerZoom(prefs(), false), "tween")
	expect.equal(MotionPolicy.pickerZoom(prefs({ cameraMotion = 0 }), false), "snap", "Camera Motion 0, RM false")
	expect.equal(MotionPolicy.pickerZoom(prefs({ reducedMotion = true }), false), "snap")
	expect.equal(MotionPolicy.pickerZoom(prefs(), true), "snap", "a replaced camera always snaps")
	expect.equal(MotionPolicy.pickerZoom(prefs({ cameraMotion = 0.4 }), false), "tween", "partial motion still tweens")
end

cases["R-review F1: CharacterSelect's zoom goes through pickerZoom, not Reduced Motion alone"] = function()
	local code = source("src/client/UI/CharacterSelect.luau")
	expect.truthy(
		string.find(code, 'MotionPolicy.pickerZoom(VfxBudget.motionPrefs(), replaced) == "snap"', 1, true),
		"the hold callback uses the combined policy"
	)
	expect.equal(string.find(code, "VfxBudget.reducedMotion()", 1, true), nil, "no Reduced-Motion-only gate is left")
end

cases["R-review F2: a running menu tween finishes at its end state when Reduced Motion turns on"] = function()
	expect.equal(MotionPolicy.menuSettle(nil, true), nil, "nothing running")
	expect.equal(MotionPolicy.menuSettle("open", false), nil, "motion still allowed: leave it running")
	local open = MotionPolicy.menuSettle("open", true)
	assert(open)
	expect.equal(open.setVisible, true)
	expect.equal(open.scale, 1)
	local close = MotionPolicy.menuSettle("close", true)
	assert(close)
	expect.equal(close.setVisible, false, "a closing panel ends hidden, not stuck at 0.98")
	expect.equal(close.scale, 1)
end

cases["R-review F2: live popups stop bouncing and rising under the new style, never restart"] = function()
	local still = MotionPolicy.popupSettle({ bounce = false, rise = 0 })
	expect.equal(still.stopBounce, true)
	expect.equal(still.stopRise, true)
	local full = MotionPolicy.popupSettle({ bounce = true, rise = 2 })
	expect.equal(full.stopBounce, false, "switching back on leaves the live popup alone (no jump)")
	expect.equal(full.stopRise, false)
end

cases["R-review F2: a sliding banner snaps when the camera setting goes still, and only while sliding"] = function()
	expect.equal(MotionPolicy.bannerSettle(prefs({ cameraMotion = 0 }), true), "snap")
	expect.equal(MotionPolicy.bannerSettle(prefs({ reducedMotion = true }), true), "snap")
	expect.equal(MotionPolicy.bannerSettle(prefs({ cameraMotion = 0 }), false), "keep", "nothing sliding")
	expect.equal(MotionPolicy.bannerSettle(prefs(), true), "keep", "switching back on: the slide carries on")
end

cases["R-review F2: an enemy Surge cue is added / removed mid-Surge for the time left, with no duplicates"] = function()
	expect.equal(MotionPolicy.surgeCueSettle("outline", false, 3), "add", "went Low / Reduced Effects mid-Surge")
	expect.equal(MotionPolicy.surgeCueSettle("outline", true, 3), "keep", "already shown: no duplicate")
	expect.equal(MotionPolicy.surgeCueSettle("none", true, 3), "remove", "back to High: drop the outline")
	expect.equal(MotionPolicy.surgeCueSettle("none", false, 3), "keep")
	expect.equal(MotionPolicy.surgeCueSettle("outline", false, 0), "keep", "an expired Surge never gets a new cue")
	expect.equal(MotionPolicy.surgeCueSettle("outline", true, -1), "remove", "a stale cue is cleared")
	-- the toggle round trip: Low -> High -> Low adds, removes, adds once each
	local has = false
	for _, want in { "outline", "none", "outline" } :: { "outline" | "none" } do
		local step = MotionPolicy.surgeCueSettle(want, has, 2)
		expect.truthy(step ~= "keep", `{want} changes state`)
		has = step == "add"
	end
	expect.equal(has, true)
end

cases["R-review F2: every live motion effect subscribes to onMotionChanged"] = function()
	local subscribers = {
		"src/client/UI/CharacterSelect.luau",
		"src/client/UI/Polish.luau",
		"src/client/UI/Hud.luau",
		"src/client/Controllers/CombatFx.luau",
	}
	for _, path in subscribers do
		expect.truthy(string.find(source(path), "VfxBudget.onMotionChanged(", 1, true), `{path} reconciles`)
	end
	local budget = source("src/client/Vfx/VfxBudget.luau")
	local _, e = string.find(budget, "local function motionChanged()", 1, true)
	assert(e, "motionChanged exists")
	expect.truthy(string.find(string.sub(budget, e, e + 120), "reconcilePopups()", 1, true), "popups settle")
	local combat = source("src/client/Controllers/CombatFx.luau")
	expect.truthy(string.find(combat, "MotionPolicy.surgeCueSettle(", 1, true), "Surge cue uses the retained expiry")
	expect.truthy(string.find(combat, "expiresAt", 1, true))
	local hud = source("src/client/UI/Hud.luau")
	expect.truthy(string.find(hud, "MotionPolicy.bannerSettle(", 1, true))
	local polish = source("src/client/UI/Polish.luau")
	expect.truthy(string.find(polish, "MotionPolicy.menuSettle(", 1, true))
	local picker = source("src/client/UI/CharacterSelect.luau")
	local _, p = string.find(picker, "VfxBudget.onMotionChanged(function()", 1, true)
	assert(p)
	local body = string.sub(picker, p, p + 500)
	expect.truthy(string.find(body, "showcase()", 1, true), "the pedestal is rebuilt (old one destroyed first)")
	expect.truthy(string.find(body, "cancelFov()", 1, true), "a running zoom is finished, not doubled")
end

cases["R-review should-fix: the Shop BUY button is at least the 46 px menu target"] = function()
	local code = source("src/client/UI/Shop.luau")
	local h = string.match(code, "Size = UDim2%.new%(0%.36, %-100, 0, (%d+)%)")
	assert(h, "BUY size found")
	expect.truthy(tonumber(h) :: number >= Config.Ui.MenuTargetMin, `BUY is {h} px`)
	local y = string.match(code, 'Position = UDim2%.new%(1, 0, 0, (%d+)%),%s*Text = "BUY"')
	assert(y, "BUY position found")
	expect.truthy((tonumber(y) :: number) + (tonumber(h) :: number) <= 54, "fits in the 54 px row")
end

return cases
