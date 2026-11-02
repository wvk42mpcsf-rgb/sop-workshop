--!strict
-- R295 fix 2, combo (Owner, after the R294 Studio receipts) MUST FIX closures on codex/graphics-r1:
--   1. Shop and Settings hide the whole HUD (chip row + fight HUD) and block combat input like the picker; their
--      panels (so their headers) are opaque.
--   2. On phones the combo counter ("N HITS") leaves the screen centre for the top-left, under the chip row.
--   3. Deterministic contrast: every audited control's text / icon against its own fill AND the surface around it,
--      from the same UiTheme tokens UI/Theme paints, >= 4.5:1 in every state; the +/- steppers are 4 px bars.
-- Sizes: the Acceptance spec sizes 360x640, 640x360, 812x375 and the R294 simulator sizes 666x374, 801x413.
local HudLayout = require("../src/shared/Logic/HudLayout")
local expect = require("./lib/expect")

local cases = {}

local SIZES = { { 360, 640 }, { 640, 360 }, { 812, 375 }, { 666, 374 }, { 801, 413 } }

cases["phone combo counter: out of the centre zone, top-left, clear of every other HUD block"] = function()
	for _, size in SIZES do
		local w, h = size[1], size[2]
		local label = `{w}x{h}`
		local hud = HudLayout.hud(w, h, true, 44)
		expect.truthy(HudLayout.comboClearOfCentre(hud, w, h), `{label}: combo clear of the centre zone`)
		expect.truthy(HudLayout.inside(hud.combo, w, h), `{label}: combo inside`)
		expect.truthy(hud.combo.x + hud.combo.w / 2 < w / 2, `{label}: left half`)
		expect.truthy(hud.combo.y + hud.combo.h <= h * 0.45, `{label}: upper part ({hud.combo.y})`)
		for name, r in
			{
				topRow = hud.topRow,
				hp = hud.hp,
				hint = hud.hint,
				feed = hud.feed,
				bars = hud.bars,
				cluster = hud.cluster,
				thumb = hud.thumb,
				jump = hud.jump,
			}
		do
			expect.truthy(not HudLayout.overlaps(hud.combo, r), `{label}: combo vs {name}`)
		end
		-- the feed keeps its 54230f5 height (640x360 was already 58.9 = two 28 px lines, floored by the cluster)
		expect.truthy(hud.feed.h >= 56, `{label}: feed keeps 2 lines ({hud.feed.h})`)
	end
end

cases["desktop combo counter stays centred above the stack"] = function()
	local hud = HudLayout.hud(1280, 720, false)
	expect.truthy(math.abs(hud.combo.x + hud.combo.w / 2 - 640) < 1)
	expect.truthy(hud.combo.y + hud.combo.h <= hud.bars.y)
end

return cases
