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

-- codex/ui-overhaul-r1
cases["the settings gear joins the top row at touch size on every screen"] = function()
	for _, size in PHONES do
		local w, h = size[1], size[2]
		local hud = HudLayout.hud(w, h, true)
		expect.truthy(hud.settings.w >= Config.Ui.MinTouch and hud.settings.h >= Config.Ui.MinTouch, `{w}x{h}: gear`)
		expect.truthy(HudLayout.inside(hud.settings, w, h), `{w}x{h}: gear inside`)
		expect.truthy(not HudLayout.overlaps(hud.settings, hud.shop), `{w}x{h}: gear clear of SHOP`)
		expect.truthy(hud.settings.x + hud.settings.w <= hud.topRow.x + hud.topRow.w + 1e-6, `{w}x{h}: gear in row`)
		expect.truthy(not HudLayout.overlaps(hud.topRow, hud.feed), `{w}x{h}: row clear of the feed`)
	end
	for _, size in DESKTOPS do
		local hud = HudLayout.hud(size[1], size[2], false)
		expect.truthy(not HudLayout.overlaps(hud.topRow, hud.feed), `desktop {size[1]}: row clear of the feed`)
		expect.truthy(HudLayout.inside(hud.topRow, size[1], size[2]), `desktop {size[1]}: row inside`)
	end
end

cases["the bars block keeps its parts apart and inside the design frame"] = function()
	for _, touch in { true, false } do
		local b = HudLayout.barsBlock(touch)
		local d = if touch then HudLayout.BARS_TOUCH else HudLayout.BARS_DESKTOP
		local parts: { [string]: HudLayout.Rect } =
			{ name = b.name, hpText = b.hpText, hp = b.hp, guard = b.guard, evasive = b.evasive, surge = b.surge }
		for i, slot in b.slots do
			parts[`slot{i}`] = slot
		end
		solid(parts, d.x, d.y, if touch then "touch bars" else "desktop bars")
		expect.truthy(b.hp.h >= b.surge.h and b.hp.h >= b.guard.h, "health is the boldest bar")
		expect.truthy(b.hp.w == d.x and b.surge.w == d.x, "health and Surge span the block")
	end
	local desk = HudLayout.barsBlock(false)
	expect.equal(#desk.slots, 5)
	for i, slot in desk.slots do
		expect.equal(slot.w, slot.h, `slot {i} is square (round sweep)`)
		expect.truthy(slot.w >= 72, `slot {i} big enough for glyph, name and number`)
	end
	expect.equal(#HudLayout.barsBlock(true).slots, 0)
end

cases["phone skill buttons are 68 px design so name and number fit"] = function()
	for _, b in HudLayout.TOUCH_BUTTONS do
		if string.sub(b.action, 1, 5) == "Skill" then
			expect.equal(b.size, 68, b.action)
		end
	end
	local hud = HudLayout.hud(667, 375, true)
	for _, b in hud.buttons do
		expect.truthy(b.size >= Config.Ui.MinTouch, `{b.action} >= 44 on a small phone`)
	end
end

cases["picker confirm line sits right above PLAY inside the details panel"] = function()
	for _, size in { { 800, 360 }, { 844, 390 }, { 390, 844 }, { 360, 800 }, { 1280, 720 }, { 1920, 1080 } } do
		local p = HudLayout.picker(size[1], size[2])
		expect.truthy(p.confirm.y >= 0 and p.confirm.y + p.confirm.h <= p.play.y, `{size[1]}x{size[2]}: confirm`)
		expect.truthy(p.confirm.h >= 20, "confirm readable")
		expect.equal(p.cell.x, HudLayout.CARD.x)
	end
end

return cases
