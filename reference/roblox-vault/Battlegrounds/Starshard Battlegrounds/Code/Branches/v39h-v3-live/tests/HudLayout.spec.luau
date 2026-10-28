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
			hp = hud.hp,
			hpText = hud.hpText,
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
		solid({
			topRow = hud.topRow,
			hp = hud.hp,
			hpText = hud.hpText,
			hint = hud.hint,
			bars = hud.bars,
			feed = hud.feed,
			combo = hud.combo,
		}, w, h, `{w}x{h}`)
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

-- codex/ui-roster-combined: the 15-hero roster lays out cleanly
cases["15 heroes: desktop shows every tile without scrolling and keeps the 3D stage open"] = function()
	for _, size in { { 1920, 1080 }, { 1600, 900 }, { 1366, 768 }, { 1280, 720 }, { 1280, 600 } } do
		local w, h = size[1], size[2]
		local label = `picker15 {w}x{h}`
		local p = HudLayout.picker(w, h, 15)
		expect.truthy(p.columns >= 3 and p.columns <= 5, `{label}: 3..5 columns ({p.columns})`)
		local need = HudLayout.canvasHeight(15, p.columns, p.cell.y)
		expect.truthy(need <= p.list.h, `{label}: all 15 tiles fit ({need} <= {p.list.h})`)
		local stage = p.details.x - (p.list.x + p.list.w)
		expect.truthy(stage >= w * HudLayout.PICKER_STAGE_MIN - 8, `{label}: stage stays open ({stage})`)
		expect.truthy(p.list.w >= p.columns * p.cell.x, `{label}: columns fit the list`)
	end
	-- 9 heroes keep the r2 three-column grid
	expect.equal(HudLayout.picker(1280, 720, 9).columns, 3)
	expect.equal(HudLayout.picker(1280, 720).columns, 3)
end

cases["15 heroes: phones keep three columns and the list scrolls to the last hero"] = function()
	for _, size in { { 912, 421 }, { 844, 390 }, { 800, 360 } } do
		local w, h = size[1], size[2]
		local p = HudLayout.picker(w, h, 15)
		expect.truthy(p.columns <= 3, `{w}x{h}: at most 3 columns ({p.columns})`)
		expect.equal(HudLayout.canvasHeight(15, p.columns, p.cell.y) > 0, true)
		expect.truthy(p.list.h >= p.cell.y, `{w}x{h}: a full row shows`)
	end
	expect.equal(HudLayout.canvasHeight(15, 3, 120), 5 * 120 + 4 * 10)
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

cases["graphics-r1 stack: Surge label over the gold pill over four boxes, evasive pip left of box 1"] = function()
	for _, touch in { true, false } do
		local b = HudLayout.barsBlock(touch)
		local d = if touch then HudLayout.BARS_TOUCH else HudLayout.BARS_DESKTOP
		local label = if touch then "touch stack" else "desktop stack"
		local parts: { [string]: HudLayout.Rect } = { surgeLabel = b.surgeLabel, surge = b.surge, evasive = b.evasive }
		for i, slot in b.slots do
			parts[`slot{i}`] = slot
			if not touch then
				parts[`number{i}`] = b.numbers[i]
			end
		end
		solid(parts, d.x, d.y, label)
		expect.equal(#b.slots, 4)
		expect.equal(b.surge.h, 10)
		expect.truthy(b.surgeLabel.y + b.surgeLabel.h <= b.surge.y, `{label}: label above the pill`)
		for i, slot in b.slots do
			expect.equal(slot.w, slot.h, `{label}: box {i} is square`)
			expect.truthy(b.surge.y + b.surge.h <= slot.y, `{label}: Surge sits above box {i}`)
			local n = b.numbers[i]
			expect.truthy(math.abs((n.x + n.w / 2) - (slot.x + slot.w / 2)) < 1e-6, `{label}: number {i} centred`)
			if touch then
				expect.truthy(n.y >= slot.y and n.y + n.h <= slot.y + slot.h / 2, `{label}: number {i} in the box top`)
			else
				expect.truthy(n.y + n.h <= slot.y and n.y >= b.surge.y + b.surge.h, `{label}: number {i} above box`)
			end
			if i > 1 then
				expect.truthy(slot.x > b.slots[i - 1].x, `{label}: boxes run 1 to 4 left to right`)
			end
		end
		expect.truthy(b.evasive.x + b.evasive.w <= b.slots[1].x, `{label}: evasive pip left of box 1`)
		expect.equal(b.evasive.h, b.slots[1].h)
		local hit = b.surgeHit
		expect.truthy(hit.y <= b.surge.y and hit.y + hit.h >= b.surge.y + b.surge.h, `{label}: band holds Surge`)
		expect.truthy(hit.y + hit.h <= b.slots[1].y, `{label}: band clear of the boxes`)
	end
	-- UI Study 4.1: 72 px desktop boxes / 8 px gaps (312 px), 56 px phone boxes / 6 px gaps (242 px).
	local desk, phone = HudLayout.barsBlock(false), HudLayout.barsBlock(true)
	expect.equal(desk.slots[1].w, 72)
	expect.equal(desk.slots[4].x + 72 - desk.slots[1].x, 312)
	expect.equal(phone.slots[1].w, HudLayout.TOUCH_SLOT)
	expect.equal(phone.slots[4].x + 56 - phone.slots[1].x, 242)
end

cases["graphics-r1 phone: boxes and the Surge band stay >= 44 px at every phone's stack scale"] = function()
	for _, size in PHONES do
		local w, h = size[1], size[2]
		local hud = HudLayout.hud(w, h, true, Config.Ui.MinTouch)
		local b = HudLayout.barsBlock(true)
		expect.truthy(hud.barsScale >= HudLayout.SLOT_MIN_SCALE - 1e-9, `{w}x{h}: scale {hud.barsScale}`)
		expect.truthy(b.slots[1].w * hud.barsScale >= Config.Ui.MinTouch - 1e-6, `{w}x{h}: box size`)
		expect.truthy(b.surgeHit.h * hud.barsScale >= Config.Ui.MinTouch - 1e-6, `{w}x{h}: Surge band height`)
		expect.truthy(hud.bars.w <= w and hud.bars.x >= 0, `{w}x{h}: stack inside`)
	end
	for _, b in HudLayout.TOUCH_BUTTONS do
		expect.truthy(string.sub(b.action, 1, 5) ~= "Skill" and b.action ~= "Surge", b.action)
	end
end

cases["graphics-r1 P0: the phone stack stays in the bottom 28% of a landscape phone"] = function()
	for _, size in { { 844, 390 }, { 735, 413 }, { 800, 360 }, { 750, 369 }, { 667, 375 } } do
		local w, h = size[1], size[2]
		local hud = HudLayout.hud(w, h, true, Config.Ui.MinTouch)
		expect.truthy(hud.bars.y >= 0.72 * h - 1e-6, `{w}x{h}: stack top {hud.bars.y} >= {0.72 * h}`)
	end
	local desk = HudLayout.hud(1280, 720, false)
	expect.truthy(desk.bars.y >= 0.8 * 720, `desktop stack top {desk.bars.y}`)
end

cases["graphics-r1 top: icon chips 44 x 44, slim HP top-right, hint top centre, feed holds 3 rows"] = function()
	for _, size in PHONES do
		local w, h = size[1], size[2]
		local hud = HudLayout.hud(w, h, true, Config.Ui.MinTouch)
		for name, r in { heroes = hud.heroes, shop = hud.shop, settings = hud.settings } do
			expect.equal(r.w, 44, `{w}x{h}: {name} chip`)
			expect.equal(r.h, 44, `{w}x{h}: {name} chip`)
		end
		expect.truthy(hud.hp.h <= 8 and hud.hp.w <= 296, `{w}x{h}: slim HP`)
		expect.truthy(math.abs(hud.hp.x + hud.hp.w - (w - 10)) < 1e-6, `{w}x{h}: HP right-aligned`)
		expect.truthy(hud.hp.y < 80, `{w}x{h}: HP at the top`)
		expect.truthy(math.abs(hud.hint.x + hud.hint.w / 2 - w / 2) < 1e-6, `{w}x{h}: hint centred`)
		expect.truthy(hud.feed.h <= 3 * 28 + 8, `{w}x{h}: feed 3 rows`)
		expect.truthy(not HudLayout.overlaps(hud.guard, hud.feed), `{w}x{h}: guard clear of the feed`)
	end
	local desk = HudLayout.hud(1280, 720, false)
	expect.equal(desk.hp.w, 296)
	expect.equal(desk.hp.h, 8)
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
	expect.truthy(m1.x < hud.jump.x and m1.size >= 76, "a big HIT button just left of jump (84 design px)")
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

cases["graphics-r1 MUST FIX: the Shop fits the safe area on phones (title, close and scrolling rows inside)"] = function()
	for _, size in
		{
			{ 735, 393 },
			{ 640, 360 },
			{ 800, 360 },
			{ 844, 390 },
			{ 390, 844 },
			{ 1280, 720 },
			{ 1920, 1080 },
			{ 320, 568 }, -- R274: 320 / 390 widths and 320-high landscape
			{ 844, 320 },
			{ 568, 320 },
			{ 390, 700 },
		}
	do
		local w, h = size[1], size[2]
		local label = `shop {w}x{h}`
		local s = HudLayout.shopPanel(w, h)
		expect.truthy(HudLayout.inside(s.panel, w, h), `{label}: panel inside the safe area`)
		expect.truthy(s.title.y >= 0 and s.title.y + s.title.h <= s.header, `{label}: title inside the header`)
		expect.truthy(s.subtitle.y + s.subtitle.h <= s.header, `{label}: subtitle inside the header`)
		expect.truthy(s.title.x + s.title.w <= s.close.x, `{label}: title clear of the close button`)
		expect.truthy(s.close.x + s.close.w <= s.panel.w and s.close.y + s.close.h <= s.header, `{label}: close`)
		expect.truthy(s.close.w >= Config.Ui.MenuTargetMin, `{label}: close target`)
		expect.truthy(s.scroll.y >= s.header and s.scroll.y + s.scroll.h <= s.panel.h, `{label}: scroll inside`)
		expect.truthy(s.scroll.h >= 54 + 8, `{label}: at least one whole pass row visible`)
	end
	local desktop = HudLayout.shopPanel(1920, 1080)
	expect.truthy(desktop.panel.w == 640 and desktop.panel.h == 500, "desktop keeps the full 640 x 500 panel")
end

cases["picker confirm line sits right above PLAY inside the details panel"] = function()
	for _, size in { { 800, 360 }, { 844, 390 }, { 390, 844 }, { 360, 800 }, { 1280, 720 }, { 1920, 1080 } } do
		local p = HudLayout.picker(size[1], size[2])
		expect.truthy(p.confirm.y >= 0 and p.confirm.y + p.confirm.h <= p.play.y, `{size[1]}x{size[2]}: confirm`)
		expect.truthy(p.confirm.h >= 20, "confirm readable")
		expect.equal(p.cell.x, HudLayout.CARD.x)
	end
end

-- codex/release-fixes-r1 (release test 1.7): the SE's real safe area is ~568 x 300 (568 x 320 minus the status
-- strip). The tutorial card takes the tight layout there (never the old full-width fallback) and covers none of HIT,
-- Block, Dash, the skills / Surge bar stack, the thumb pad or the top row.
cases["tutorial card: tight layout on short phones never covers HIT, skills, Surge bar or Block"] = function()
	local Onboarding = require("../src/shared/Logic/OnboardingLogic")
	local sizes = { { 568, 320 }, { 568, 300 }, { 568, 296 }, { 600, 300 }, { 640, 300 }, { 667, 320 }, { 706, 339 } }
	local sawTight = false
	for _, size in sizes do
		local w, h = size[1], size[2]
		local label = `{w}x{h}`
		local hud = HudLayout.hud(w, h, true, Config.Ui.MinTouch)
		local r = Onboarding.card(w, h, hud)
		sawTight = sawTight or r.tight
		expect.truthy(HudLayout.inside(r, w, h), `{label}: inside`)
		expect.truthy(r.w >= Onboarding.CARD_MIN_W, `{label}: at least {Onboarding.CARD_MIN_W} wide ({r.w})`)
		expect.truthy(not HudLayout.overlaps(r, hud.bars), `{label}: clear of the skills / Surge bar stack`)
		expect.truthy(not HudLayout.overlaps(r, hud.cluster), `{label}: clear of the action cluster`)
		expect.truthy(not HudLayout.overlaps(r, hud.thumb), `{label}: clear of the thumb pad`)
		expect.truthy(not HudLayout.overlaps(r, hud.topRow), `{label}: clear of the top row`)
		for _, b in hud.buttons do
			expect.truthy(not HudLayout.overlaps(r, HudLayout.buttonRect(b)), `{label}: clear of {b.action}`)
		end
		local m = Onboarding.metrics(r.tight)
		expect.equal(r.h, m.h)
		expect.truthy(m.skip.h >= Config.Ui.MinTouch, `{label}: SKIP stays a 44 px target`)
		expect.truthy(m.skip.inset + m.skip.h <= m.rows.detail, `{label}: detail row under SKIP`)
		expect.truthy(m.rows.detail + m.rows.detailH <= r.h, `{label}: detail row inside`)
		expect.truthy(m.text.min >= 12, `{label}: no text under 12 px`)
		expect.truthy((r.w - 24) / (m.text.min * 0.6) >= Onboarding.DETAIL_MAX.Touch, `{label}: detail fits`)
	end
	expect.truthy(sawTight, "the 568 x 300 safe area uses the tight card")
	local se = Onboarding.card(568, 300, HudLayout.hud(568, 300, true, Config.Ui.MinTouch))
	expect.truthy(se.tight and se.h == Onboarding.CARD_TIGHT_H, "SE: tight card")
end

-- codex/release-fixes-r1 (release test 5.1): the role blurb was cut off on the SE ("Tough up close. Soaks hits,
-- wins trades." in a 214 px column). Every role blurb now fits (one line, wrapped, or the first sentence with the
-- full text in a tooltip) and the stack still clears the confirm line and PLAY.
cases["picker blurb: never cut off on the SE; wraps, shrinks or shortens with a tooltip"] = function()
	local HeroCard = require("../src/shared/Logic/HeroCard")
	local sizes = {
		{ 568, 320 },
		{ 568, 300 },
		{ 667, 375 },
		{ 706, 339 },
		{ 844, 320 },
		{ 800, 360 },
		{ 390, 844 },
		{ 1280, 720 },
	}
	for _, size in sizes do
		local p = HudLayout.picker(size[1], size[2])
		local w, h = p.details.w - 24, p.details.h - 24
		for role, text in HeroCard.ROLE_BLURBS do
			local label = `{size[1]}x{size[2]} {role}`
			local d = HudLayout.pickerDetailFor(w, h, text)
			if d.blurb then
				local b, fit = d.blurb, d.blurbFit :: HudLayout.BlurbFit
				expect.truthy(fit ~= nil, `{label}: fit`)
				expect.truthy(fit.textSize >= HudLayout.PICKER_BLURB.minSize, `{label}: >= 12 px`)
				-- shown text fits its box (textEm is an upper bound on the drawn width)
				expect.truthy(HudLayout.blurbLines(fit.text, b.w, fit.textSize) <= fit.lines, `{label}: lines`)
				expect.truthy(fit.lines * (fit.textSize + 3) <= b.h or fit.lines == 1, `{label}: wrapped height`)
				expect.truthy(not fit.truncated, `{label}: not truncated ("{fit.text}")`)
				if fit.text ~= text then
					expect.truthy(fit.tooltip, `{label}: shortened text has the full line in a tooltip`)
				end
				-- the stack: blurb above the stats / confirm / PLAY, nothing overlapping
				local rects = { blurb = b, confirm = d.confirm, play = d.play, stats = d.stats, title = d.title }
				if d.tagline then
					rects.tagline = d.tagline
				end
				for name, r in rects do
					expect.truthy(r.y >= 0 and r.y + r.h <= h + 0.001, `{label}: {name} inside`)
				end
				for _, name in { "confirm", "play", "stats" } do
					expect.truthy(not HudLayout.overlaps(b, rects[name]), `{label}: blurb overlaps {name}`)
				end
				expect.truthy(d.stats.y + d.stats.h <= d.confirm.y or d.statLine, `{label}: stats above confirm`)
				expect.truthy(d.statRow >= 15 or d.statLine, `{label}: stat rows readable`)
			end
		end
	end
	-- The reported case: the Bruiser line on the 568 x 320 SE is drawn whole.
	local se = HudLayout.picker(568, 320)
	local bruiser = HudLayout.pickerDetailFor(se.details.w - 24, se.details.h - 24, HeroCard.ROLE_BLURBS.Bruiser)
	local fit = bruiser.blurbFit :: HudLayout.BlurbFit
	expect.truthy(
		fit.text == HeroCard.ROLE_BLURBS.Bruiser and fit.wrapped and not fit.truncated,
		"SE Bruiser blurb whole"
	)
	-- Unit: a long line in a narrow box with no room shortens to its first sentence plus the tooltip.
	local short = HudLayout.pickerBlurb("Tough up close. Soaks hits, wins trades.", 150, 18)
	expect.truthy(short.text == "Tough up close." and short.tooltip and not short.truncated, "first sentence + tooltip")
end

return cases
