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
	-- R264 (Codex review of r1): the narrowest phone portrait and a short landscape safe area.
	{ 320, 568 },
	{ 844, 320 },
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
		solid({
			topRow = hud.topRow,
			hint = hud.hint,
			cluster = hud.cluster,
			bars = hud.bars,
			feed = hud.feed,
			combo = hud.combo,
			thumb = hud.thumb,
		}, w, h, label)
		expect.truthy(HudLayout.inside(hud.jump, w, h), `{label}: jump inside`)
		for name, r in { bars = hud.bars, combo = hud.combo, feed = hud.feed, hint = hud.hint } do
			expect.truthy(not HudLayout.overlaps(r, hud.jump), `{label}: {name} clear of jump`)
		end
		-- r2: no action button sits on Roblox's jump button or in the thumbstick corner.
		for _, b in hud.buttons do
			local r = HudLayout.buttonRect(b)
			expect.truthy(not HudLayout.overlaps(r, hud.jump), `{label}: {b.action} clear of jump`)
			expect.truthy(not HudLayout.overlaps(r, hud.thumb), `{label}: {b.action} clear of the thumbstick`)
		end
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
		solid(
			{ topRow = hud.topRow, hint = hud.hint, bars = hud.bars, feed = hud.feed, combo = hud.combo },
			w,
			h,
			`{w}x{h}`
		)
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

cases["r2 stack: HP over Surge over four numbered boxes, inside the design frame"] = function()
	for _, touch in { true, false } do
		local b = HudLayout.barsBlock(touch)
		local d = if touch then HudLayout.BARS_TOUCH else HudLayout.BARS_DESKTOP
		local label = if touch then "touch stack" else "desktop stack"
		local parts: { [string]: HudLayout.Rect } =
			{ name = b.name, hpText = b.hpText, hp = b.hp, guard = b.guard, evasive = b.evasive, surge = b.surge }
		for i, slot in b.slots do
			parts[`slot{i}`] = slot
		end
		solid(parts, d.x, d.y, label)
		expect.truthy(b.hp.h >= b.surge.h and b.hp.h >= b.guard.h, "health is the boldest bar")
		expect.truthy(b.hp.w == d.x and b.surge.w == d.x, "health and Surge span the block")
		expect.equal(#b.slots, 4)
		for i, slot in b.slots do
			expect.equal(slot.w, slot.h, `{label}: box {i} is square (round sweep)`)
			expect.truthy(b.surge.y + b.surge.h <= slot.y, `{label}: Surge sits above box {i}`)
			expect.truthy(b.hp.y + b.hp.h <= b.surge.y, `{label}: HP sits above Surge`)
			if i > 1 then
				expect.truthy(slot.x > b.slots[i - 1].x, `{label}: boxes run 1 to 4 left to right`)
			end
		end
		-- The Surge tap band holds the whole Surge bar and stays clear of the boxes and the HP bar.
		local hit = b.surgeHit
		expect.truthy(hit.y <= b.surge.y and hit.y + hit.h >= b.surge.y + b.surge.h, `{label}: band holds Surge`)
		expect.truthy(hit.y >= b.hp.y + b.hp.h and hit.y + hit.h <= b.slots[1].y, `{label}: band clear`)
	end
	expect.truthy(HudLayout.barsBlock(false).slots[1].w >= 72, "desktop boxes fit glyph, name and number")
	expect.equal(HudLayout.barsBlock(true).slots[1].w, HudLayout.TOUCH_SLOT)
end

cases["r2 phone: hotbar boxes and the Surge band stay >= 44 px at every phone's stack scale"] = function()
	for _, size in PHONES do
		local w, h = size[1], size[2]
		local hud = HudLayout.hud(w, h, true, Config.Ui.MinTouch)
		local b = HudLayout.barsBlock(true)
		expect.truthy(hud.barsScale >= HudLayout.SLOT_MIN_SCALE - 1e-9, `{w}x{h}: scale {hud.barsScale}`)
		expect.truthy(b.slots[1].w * hud.barsScale >= Config.Ui.MinTouch - 1e-6, `{w}x{h}: box size`)
		expect.truthy(b.surgeHit.h * hud.barsScale >= Config.Ui.MinTouch - 1e-6, `{w}x{h}: Surge band height`)
		expect.truthy(hud.bars.w <= w and hud.bars.x >= 0, `{w}x{h}: stack inside`)
	end
	-- The four skills and Surge left the cluster (they are the hotbar and the ult bar now).
	for _, b in HudLayout.TOUCH_BUTTONS do
		expect.truthy(string.sub(b.action, 1, 5) ~= "Skill" and b.action ~= "Surge", b.action)
	end
end

cases["r2 phone: the cluster hugs the Roblox jump button (TouchJump geometry)"] = function()
	local small = HudLayout.jumpRect(844, 390)
	expect.equal(small.w, 70)
	expect.equal(small.x, 844 - (70 * 1.5 - 10))
	expect.equal(small.y, 390 - 70 - 20)
	local big = HudLayout.jumpRect(1024, 600)
	expect.equal(big.w, 120)
	expect.equal(big.y, 600 - 120 * 1.75)
	local hud = HudLayout.hud(844, 390, true)
	local m1: HudLayout.Button? = nil
	for _, b in hud.buttons do
		if b.action == "M1" then
			m1 = b
		end
	end
	assert(m1, "M1 button")
	expect.truthy(m1.x < hud.jump.x and m1.size >= 80, "a big HIT button just left of jump")
end

cases["R264 MUST FIX 2: the top row fits 320 px wide with the gear fully on screen"] = function()
	for _, size in { { 320, 640 }, { 320, 700 }, { 340, 640 }, { 360, 640 }, { 390, 700 } } do
		local w = size[1]
		local hud = HudLayout.hud(w, size[2], true, Config.Ui.MinTouch)
		expect.truthy(hud.settings.x + hud.settings.w <= w - 10 + 1e-6, `{w}: gear inside the margin`)
		for name, r in { heroes = hud.heroes, shop = hud.shop, settings = hud.settings } do
			expect.truthy(r.w >= Config.Ui.MinTouch and r.h >= Config.Ui.MinTouch, `{w}: {name} >= 44`)
		end
		expect.truthy(hud.shards.w >= 56, `{w}: Shards still readable`)
		expect.truthy(not HudLayout.overlaps(hud.heroes, hud.shards), `{w}: heroes/shards`)
		expect.truthy(not HudLayout.overlaps(hud.shards, hud.shop), `{w}: shards/shop`)
	end
end

local SETTINGS_SCREENS = {
	{ 390, 700 },
	{ 844, 320 },
	{ 320, 568 },
	{ 568, 320 },
	{ 1280, 720 },
	{ 360, 640 },
	{ 640, 360 },
}

cases["R264 MUST FIX 1: Settings reflows to the safe area in both orientations"] = function()
	for _, size in SETTINGS_SCREENS do
		local w, h = size[1], size[2]
		local label = `settings {w}x{h}`
		local s = HudLayout.settingsPanel(w, h, 4)
		expect.truthy(HudLayout.inside(s.panel, w, h), `{label}: panel inside the safe area`)
		local close = { x = s.panel.x + s.close.x, y = s.panel.y + s.close.y, w = s.close.w, h = s.close.h }
		expect.truthy(HudLayout.inside(close, w, h), `{label}: close reachable`)
		expect.truthy(close.w >= Config.Ui.MenuTargetMin and close.h >= Config.Ui.MenuTargetMin, `{label}: close`)
		expect.truthy(s.close.y + s.close.h <= s.header, `{label}: close in the header`)
		expect.truthy(s.scroll.h > 0 and s.scroll.y >= s.header, `{label}: rows below the header`)
		expect.truthy(s.scroll.y + s.scroll.h <= s.panel.h, `{label}: scroll inside`)
		-- Controls keep full size: stacked rows put them on their own line instead of squeezing the label.
		expect.truthy(s.controlsW + 14 <= s.scroll.w, `{label}: controls fit the row`)
		if not s.stacked then
			expect.truthy(s.scroll.w - s.controlsW >= 180, `{label}: label room beside controls`)
		end
		if s.scroll.h < s.canvas then
			expect.truthy(s.scroll.h >= s.rowH, `{label}: at least one whole row visible while scrolling`)
		end
	end
	-- Entry / press states: Polish.menu pops the panel from 0.96 around its centre, so the 46 px targets are still
	-- >= 44 px mid-pop, and a centred scale-down only moves children inward (never off the safe area).
	expect.truthy(Config.Ui.MenuTargetMin * 0.96 >= Config.Ui.MinTouch, "46 px targets stay >= 44 at 0.96")
	-- Rotation: the same panel recomputed for the rotated size stays valid (no stale 520 px frame).
	local portrait = HudLayout.settingsPanel(390, 700, 4)
	local landscape = HudLayout.settingsPanel(700, 390, 4)
	expect.truthy(portrait.panel.w <= 370 and portrait.stacked, "portrait narrows and stacks")
	expect.truthy(landscape.panel.w == 520 and not landscape.stacked, "landscape uses the full panel")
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
