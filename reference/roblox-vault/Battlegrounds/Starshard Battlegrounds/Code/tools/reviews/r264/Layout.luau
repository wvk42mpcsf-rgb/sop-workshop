-- Lead Dev's Codex, 2026-10-23. Review evidence only, not registered game code.
-- Copy to tests/review-r264.luau in disposable ae2832b source and run with Lune.
local Layout = require("../src/shared/Logic/HudLayout")
for _, width in { 320, 360, 390 } do
	local plan = Layout.hud(width, 700, true)
	print(
		"HUD_SETTINGS_BOUNDS",
		width,
		plan.settings.x,
		plan.settings.x + plan.settings.w,
		Layout.inside(plan.settings, width, 700)
	)
end
-- Settings.luau authors a centred 520 x 380 panel, without viewport resizing.
-- Exact settled child rectangles, before optional hover/press transforms.
for _, size in { { 390, 700 }, { 844, 320 } } do
	local width, height = size[1], size[2]
	local x, y = (width - 520) / 2, (height - 380) / 2
	local close = { x = x + 520 - 12 - 46, y = y + 12, w = 46, h = 46 }
	local plus = { x = x + 20 + 480 - 9 - 46, y = y + 72 + 3 * 72 + 32 - 23, w = 46, h = 46 }
	print(
		"SETTINGS",
		width,
		height,
		"close",
		close,
		Layout.inside(close, width, height),
		"music_plus",
		plus,
		Layout.inside(plus, width, height)
	)
end
-- Defect evidence: these assertions pass only while the reviewed geometry is broken.
assert(not Layout.inside(Layout.hud(320, 700, true).settings, 320, 700))
print("R264_GEOMETRY_REPRODUCED")
