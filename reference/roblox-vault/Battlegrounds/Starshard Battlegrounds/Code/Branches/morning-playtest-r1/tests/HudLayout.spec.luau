-- codex/ui-polish: the compact HUD and the picker fit every target screen's safe area, touch targets are at
-- least 44 px (46 inside pop-open menus) and nothing overlaps.
local Config = require("../src/shared/Config")
local HudLayout = require("../src/shared/Logic/HudLayout")
local expect = require("./lib/expect")

local cases = {}

-- Safe-area sizes (ScreenInsets = CoreUISafeInsets): phones landscape and portrait, a notched phone after the
-- notch and home bar, a small tablet, desktop.
local PHONES = {
	{ 800, 360 },
	{ 844, 390 },
	{ 750, 369 },
	{ 667, 375 },
	{ 1024, 600 },
	{ 390, 844 },
	{ 360, 800 },
}
local DESKTOPS = { { 1280, 720 }, { 1920, 1080 }, { 1024, 600 }, { 800, 600 } }

local function solid(rects: { [string]: HudLayout.Rect }, w: number, h: number, label: string)
	local names = {}
	for name, r in rects do
		expect.truthy(HudLayout.inside(r, w, h), `{label}: {name} inside the safe area`)
		table.insert(names, name)
	end
	table.sort(names)
	for i = 1, #names do
		for j = i + 1, #names do
			local a, b = names[i], names[j]
			expect.truthy(not HudLayout.overlaps(rects[a], rects[b]), `{label}: {a} overlaps {b}`)
		end
	end
end

cases["touch HUD: buttons >= 44 px, inside the safe area, no overlaps"] = function()
	for _, size in PHONES do
		local w, h = size[1], size[2]
		local label = `{w}x{h}`
		local hud = HudLayout.hud(w, h, true, Config.Ui.MinTouch)
		expect.equal(#hud.buttons, #HudLayout.TOUCH_BUTTONS, label)
		for _, b in hud.buttons do
			expect.truthy(b.size >= Config.Ui.MinTouch, `{label}: {b.action} {b.size}px`)
			expect.truthy(HudLayout.inside(HudLayout.buttonRect(b), w, h), `{label}: {b.action} inside`)
		end
		for _, r in { hud.heroes, hud.shop } do
			expect.truthy(r.h >= Config.Ui.MinTouch and r.w >= Config.Ui.MinTouch, `{label}: top button`)
		end
		solid(
			{ topRow = hud.topRow, hint = hud.hint, cluster = hud.cluster, bars = hud.bars, feed = hud.feed },
			w,
			h,
			label
		)
		expect.truthy(hud.feed.h >= 60, `{label}: KO feed keeps at least two lines ({hud.feed.h})`)
	end
end

cases["touch buttons never overlap each other more than the authored layout"] = function()
	-- At full scale the authored cluster has no overlapping buttons; scaling with a 44 px floor keeps it so.
	for _, size in PHONES do
		local hud = HudLayout.hud(size[1], size[2], true)
		for i = 1, #hud.buttons do
			for j = i + 1, #hud.buttons do
				local a, b = hud.buttons[i], hud.buttons[j]
				local dist = math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2)
				expect.truthy(dist >= (a.size + b.size) / 2 - 2, `{size[1]}x{size[2]}: {a.action}/{b.action}`)
			end
		end
	end
end

cases["desktop HUD sits bottom-centre with skill cards and no touch cluster"] = function()
	for _, size in DESKTOPS do
		local w, h = size[1], size[2]
		local hud = HudLayout.hud(w, h, false)
		expect.equal(#hud.buttons, 0)
		expect.truthy(hud.skills, "skill cards on desktop")
		expect.truthy(math.abs(hud.bars.x + hud.bars.w / 2 - w / 2) < 1, `{w}x{h}: centred`)
		solid({ topRow = hud.topRow, hint = hud.hint, bars = hud.bars, feed = hud.feed }, w, h, `{w}x{h}`)
	end
end

cases["phone landscape keeps the bars bottom-centre-ish beside the cluster"] = function()
	local hud = HudLayout.hud(844, 390, true)
	expect.truthy(hud.bars.y + hud.bars.h > 390 - 20, "bars at the bottom")
	expect.truthy(hud.bars.x + hud.bars.w <= hud.cluster.x, "left of the cluster")
	local portrait = HudLayout.hud(390, 844, true)
	expect.truthy(portrait.bars.y + portrait.bars.h <= portrait.cluster.y, "portrait stacks bars above the cluster")
end

cases["picker fits phones and desktop with 46 px buttons"] = function()
	for _, size in
		{ { 800, 360 }, { 844, 390 }, { 750, 369 }, { 390, 844 }, { 360, 800 }, { 1280, 720 }, { 1920, 1080 } }
	do
		local w, h = size[1], size[2]
		local label = `picker {w}x{h}`
		local p = HudLayout.picker(w, h)
		expect.truthy(p.back.h >= Config.Ui.MenuTargetMin and p.back.w >= Config.Ui.MenuTargetMin, `{label}: BACK`)
		expect.truthy(p.play.h >= Config.Ui.MenuTargetMin, `{label}: PLAY`)
		expect.truthy(p.play.y >= 0 and p.play.y + p.play.h <= p.details.h, `{label}: PLAY inside details`)
		expect.truthy(p.list.w >= p.cell.x, `{label}: list holds a card`)
		expect.truthy(p.list.h >= p.cell.y, `{label}: list holds a row`)
		expect.truthy(p.details.h >= 200, `{label}: details tall enough ({p.details.h})`)
		solid({ title = p.title, back = p.back, list = p.list, details = p.details }, w, h, label)
	end
end

cases["the card list scrolls to every hero"] = function()
	expect.equal(HudLayout.canvasHeight(9, 2, 104), 5 * 104 + 4 * 10)
	expect.equal(HudLayout.canvasHeight(1, 2, 104), 104)
end

return cases
