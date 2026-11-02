-- Lead Dev's Codex, 2026-10-23. Copy beside LayoutProbe into disposable checkout tests/.
-- Names there: review-r267-layout.luau and review-r267-probe.luau.
local P = require("./review-r267-probe")
local L = require("../src/shared/Logic/HudLayout")
local M = require("../src/shared/Logic/MotionPolicy")
local sizes = { { 320, 568 }, { 340, 640 }, { 360, 640 }, { 390, 700 }, { 844, 320 }, { 568, 320 }, { 640, 360 } }
local settingsChecks, hudChecks = 0, 0
local function demand(safe, targets, required, label)
	local report = P.inspect(safe, targets, required)
	for _, issue in report.issues do
		print("GEOMETRY_ISSUE", label, issue.id, issue.reason)
	end
	assert(report.ok, label)
end
for _, size in sizes do
	local w, h = size[1], size[2]
	local safe = { x = 0, y = 0, w = w, h = h }
	local s = L.settingsPanel(w, h, 4)
	assert(L.inside(s.panel, w, h))
	-- Exact Settings.luau row/frame/group coordinates. Each row is scrolled fully into view separately.
	for _, scale in { 0.96, 1, 1.004 } do
		local function transform(r)
			return {
				x = s.panel.x + s.panel.w / 2 + (r.x - s.panel.w / 2) * scale,
				y = s.panel.y + s.panel.h / 2 + (r.y - s.panel.h / 2) * scale,
				w = r.w * scale,
				h = r.h * scale,
			}
		end
		local close = transform(s.close)
		-- Guarded Theme.hover press, including worst remaining menu shrink.
		local press = M.pressScale(46 * scale, math.min(1, 0.96 / scale), 44, 0.94)
		close.x += (close.w - close.w * press) / 2
		close.y += (close.h - close.h * press) / 2
		close.w *= press
		close.h *= press
		demand(safe, { { id = "close", rect = close } }, { "close" }, `Settings {w}x{h} scale{scale}`)
		settingsChecks += 1
		for row = 1, 4 do
			local rowY = 8 + (row - 1) * (s.rowH + 8)
			local scrollY = math.clamp(rowY, 0, math.max(0, s.canvas - s.scroll.h))
			local frameW = s.scroll.w - 8
			local cx = s.scroll.x + frameW
			local cy = s.scroll.y + rowY - scrollY + (if s.stacked then s.rowH - 6 - 46 / 2 else s.rowH / 2)
			local targets = {}
			for id, right in { plus = 9, minus = 9 + 46 + 78 } do
				local r = transform({ x = cx - right - 46, y = cy - 23, w = 46, h = 46 })
				r.x += (r.w - r.w * press) / 2
				r.y += (r.h - r.h * press) / 2
				r.w *= press
				r.h *= press
				table.insert(targets, { id = id, rect = r, clips = { transform(s.scroll) } })
			end
			demand(safe, targets, { "plus", "minus" }, `Settings row{row} {w}x{h} scale{scale}`)
			settingsChecks += 1
		end
	end
	local hud = L.hud(w, h, true)
	local targets =
		{ { id = "gear", rect = hud.settings }, { id = "heroes", rect = hud.heroes }, { id = "shop", rect = hud.shop } }
	local block = L.barsBlock(true)
	if block.surgeHit then -- r2 only (fix commit still uses r1 bars)
		local function inStack(r)
			return {
				x = hud.bars.x + r.x * hud.barsScale,
				y = hud.bars.y + r.y * hud.barsScale,
				w = r.w * hud.barsScale,
				h = r.h * hud.barsScale,
			}
		end
		table.insert(targets, { id = "surge", rect = inStack(block.surgeHit) })
		for i, r in block.slots do
			table.insert(targets, { id = `skill{i}`, rect = inStack(r) })
		end
	end
	for _, b in hud.buttons do
		table.insert(targets, { id = b.action, rect = L.buttonRect(b) })
	end
	demand(safe, targets, { "gear" }, `HUD {w}x{h}`)
	hudChecks += 1
	print("PHONE_LAYOUT_PASS", w, h, "gear", hud.settings.x, hud.settings.x + hud.settings.w)
end
print("R269_PHONE_PROBE_PASS", settingsChecks, "settings captures", hudChecks, "HUD captures")
