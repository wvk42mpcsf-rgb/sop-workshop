-- codex/r309-polish (R309 cosmetic phone fixes): the hero picker details stack at 667x375 and 706x339, the Aura
-- Pack blurb at 360x719, and the Shop style chips' press squash. Pure layout math (HudLayout / MotionPolicy).
local Config = require("../src/shared/Config")
local HudLayout = require("../src/shared/Logic/HudLayout")
local Monetization = require("../src/shared/Data/Monetization")
local MotionPolicy = require("../src/shared/Logic/MotionPolicy")
local expect = require("./lib/expect")
local fs = require("@lune/fs")

local cases = {}

-- The R309 phones, as the raw window and after a 58 px top-bar inset, plus the R267/R279 probe sizes.
local PICKER_SIZES = {
	{ 667, 375 },
	{ 667, 317 },
	{ 706, 339 },
	{ 706, 281 },
	{ 568, 320 },
	{ 640, 360 },
	{ 812, 375 },
	{ 844, 390 },
	{ 844, 320 },
	{ 360, 640 },
	{ 390, 844 },
	{ 1280, 720 },
	{ 1920, 1080 },
	-- Roblox Dev's 3:05 PM safe-area table (raw screen minus the 58 px top bar and notch insets).
	{ 640, 302 },
	{ 724, 296 },
	{ 750, 311 },
	{ 844, 332 },
	{ 360, 582 },
	{ 390, 763 },
	{ 1024, 710 },
	{ 1180, 762 },
	{ 768, 966 },
}
-- r309-polish-2: every 320-tall landscape phone, raw (320) and after the 58 px top bar (262).
local TALL_320_WIDTHS = { 480, 568, 640, 667, 693, 724, 731, 750, 812, 844, 896, 926 }
for _, w in TALL_320_WIDTHS do
	table.insert(PICKER_SIZES, { w, 320 })
	table.insert(PICKER_SIZES, { w, 262 })
end

local ORDER = { "title", "pill", "blurb", "tagline", "stats", "moves", "confirm", "play" }

cases["R309: picker details never overlap at 667x375 / 706x339 (and the probe sizes); PLAY >= 46, confirm >= 20"] = function()
	for _, s in PICKER_SIZES do
		local tag = `{s[1]}x{s[2]}`
		local p = HudLayout.picker(s[1], s[2], 15)
		local d = p.detail
		local cw, ch = p.details.w - 24, p.details.h - 24
		local present: { HudLayout.Rect } = {}
		local names: { string } = {}
		for _, key in ORDER do
			local r = (d :: any)[key]
			if r then
				expect.truthy(r.x >= 0 and r.y >= 0, `{tag}: {key} inside (top-left)`)
				expect.truthy(r.x + r.w <= cw + 1e-6 and r.y + r.h <= ch + 1e-6, `{tag}: {key} inside the content box`)
				table.insert(present, r)
				table.insert(names, key)
			end
		end
		for i = 1, #present do
			for j = i + 1, #present do
				expect.equal(HudLayout.overlaps(present[i], present[j]), false, `{tag}: {names[i]} vs {names[j]}`)
			end
		end
		expect.truthy(d.play.h >= HudLayout.MENU_TARGET, `{tag}: PLAY {d.play.h} >= 46`)
		expect.truthy(d.confirm.h >= 20, `{tag}: confirm line readable`)
		expect.truthy(d.stats.y + d.stats.h <= d.play.y, `{tag}: stat bars end above PLAY`)
		expect.truthy(d.statRow >= 12, `{tag}: stat rows >= 12 px`)
		-- Roblox Dev 3:08 PM: bars under 15 px rows are unreadable on a phone; use the single text line instead.
		expect.truthy(d.statLine == true or d.statRow >= 15, `{tag}: bars only at >= 15 px rows ({d.statRow})`)
		-- the picker plan's PLAY / confirm are the detail rects shifted by the 12 px padding
		expect.equal(p.play.y, 12 + d.play.y)
		expect.equal(p.confirm.y, 12 + d.confirm.y)
		expect.equal(p.showMoves, d.moves ~= nil)
	end
end

cases["R309: the roomy layout keeps the old offsets (desktop unchanged)"] = function()
	local d = HudLayout.picker(1920, 1080, 15).detail
	expect.equal(d.compact, false)
	expect.equal(d.pill.y, 36)
	expect.equal(d.stats.y, 102)
	expect.equal(d.statRow, 18)
	expect.equal(d.play.h, 52)
	expect.truthy(d.moves ~= nil, "moves list shows on desktop")
end

cases["R309: every pass blurb fits its box at 360x719 (Aura Pack was cut at 'Surge and')"] = function()
	for _, s in { { 360, 719 }, { 320, 568 }, { 360, 640 }, { 844, 390 }, { 1280, 720 } } do
		local w = HudLayout.shopPanel(s[1], s[2]).scroll.w - 18
		for key, pass in Monetization.Passes do
			local tag = `{s[1]}x{s[2]} {key}`
			local plan = HudLayout.shopPassRow(w, nil, pass.blurb)
			local lines = HudLayout.blurbLines(pass.blurb, plan.blurb.w, HudLayout.PASS_BLURB.size)
			expect.truthy(plan.blurb.h >= lines * HudLayout.PASS_BLURB.line, `{tag}: {lines} lines fit`)
			expect.truthy(plan.blurb.y + plan.blurb.h <= plan.h + 1e-6, `{tag}: blurb inside the row`)
			expect.equal(HudLayout.overlaps(plan.blurb, plan.button), false, `{tag}: blurb clear of the button`)
			expect.equal(HudLayout.overlaps(plan.blurb, plan.price), false, `{tag}: blurb clear of the price`)
			expect.truthy(plan.button.h >= HudLayout.MIN_TOUCH, `{tag}: button still a target`)
		end
	end
	local w = HudLayout.shopPanel(360, 719).scroll.w - 18
	local aura = HudLayout.shopPassRow(w, nil, Monetization.Passes.AuraPack.blurb)
	expect.truthy(aura.blurb.h > HudLayout.PASS_BLURB.minH, "the Aura Pack blurb gets more than the old two lines")
	expect.equal(HudLayout.shopPassRow(w).blurb.h, HudLayout.PASS_BLURB.minH)
end

cases["R309: Shop style chips show a press squash inside the menu pop and stay >= 44 px pressed"] = function()
	local chip = HudLayout.SHOP_CHOICE
	local scale = MotionPolicy.pressScale(chip.h, Config.Ui.MenuPop, Config.Ui.MinTouch, Config.Ui.PressSquash)
	expect.truthy(scale <= 0.95, `visible squash ({scale})`)
	expect.truthy(chip.h * scale * Config.Ui.MenuPop >= Config.Ui.MinTouch, "pressed chip >= MinTouch")
	expect.truthy(chip.auraW >= Config.Ui.MenuTargetMin and chip.w >= Config.Ui.MenuTargetMin, "chip widths")
	local src = fs.readFile("src/client/UI/Shop.luau")
	expect.truthy(string.find(src, "HudLayout.SHOP_CHOICE", 1, true) ~= nil, "Shop uses SHOP_CHOICE")
	expect.equal(string.find(src, "130, 46)", 1, true), nil)
end

cases["r309-polish-2: 320-tall phones use the tight step (pill on the name line, one stat line, >= 26 px to PLAY)"] = function()
	for _, w in TALL_320_WIDTHS do
		local tag = `{w}x262`
		local p = HudLayout.picker(w, 262, 15)
		local d = p.detail
		expect.equal(d.tight, true, `{tag}: tight`)
		expect.equal(d.statLine, true, `{tag}: stats as one line`)
		expect.equal(d.stats.h, 18, `{tag}: 18 px stat line`)
		expect.equal(d.pill.y, 4, `{tag}: pill on the name line`)
		expect.truthy(d.pill.x >= d.title.x + d.title.w, `{tag}: pill right of the name`)
		expect.truthy(d.confirm.y >= d.title.y + d.title.h, `{tag}: confirm under the name line`)
		expect.truthy(d.play.y - (d.stats.y + d.stats.h) >= 26, `{tag}: >= 26 px between the stats and PLAY`)
		expect.truthy(d.play.h >= HudLayout.MENU_TARGET, `{tag}: PLAY >= 46`)
	end
	-- the R309 sizes that fit bars keep them
	for _, s in { { 667, 375 }, { 667, 317 }, { 1920, 1080 }, { 390, 844 } } do
		expect.truthy(HudLayout.picker(s[1], s[2], 15).detail.statLine ~= true, `{s[1]}x{s[2]} keeps the bars`)
	end
end

cases["r309-polish-2: HeroCard.statLine and the picker wiring"] = function()
	local HeroCard = require("../src/shared/Logic/HeroCard")
	local HeroRegistry = require("../src/shared/Data/HeroRegistry")
	for _, card in HeroCard.build(HeroRegistry.order) do
		local line = HeroCard.statLine(card)
		expect.truthy(string.match(line, "^POWER %d · SPEED %d · RANGE %d$") ~= nil, `{card.id}: "{line}"`)
	end
	local src = fs.readFile("src/client/UI/CharacterSelect.luau")
	expect.truthy(string.find(src, "HeroCard.statLine(info)", 1, true) ~= nil, "the line text comes from HeroCard")
	expect.truthy(string.find(src, "d.statLine == true", 1, true) ~= nil, "bars hide when the line shows")
end

return cases
