-- R285 MUST FIX (Codex review of a1a060d): Shop pass rows reflow so the BUY / OWNED / NOT ON SALE YET button is a
-- real tap target at every phone size. Row width = the Shop scroll width minus the list's 6 + 12 px side padding.
local HudLayout = require("../src/shared/Logic/HudLayout")
local expect = require("./lib/expect")
local fs = require("@lune/fs")

local cases = {}

local SIZES = {
	{ 320, 568 },
	{ 360, 640 },
	{ 640, 360 },
	{ 812, 375 },
	{ 568, 320 },
	{ 844, 390 },
	{ 1280, 720 },
}

local function rowWidth(w: number, h: number): number
	return HudLayout.shopPanel(w, h).scroll.w - 18
end

local function inside(r: HudLayout.Rect, w: number, h: number): boolean
	return r.x >= 0 and r.y >= 0 and r.x + r.w <= w + 1e-6 and r.y + r.h <= h + 1e-6
end

cases["R285: the pass button is >= 44 x 44 at 320, 360, 640x360, 812x375 (and more), inside the row, clear of the price"] = function()
	for _, s in SIZES do
		local w = rowWidth(s[1], s[2])
		local plan = HudLayout.shopPassRow(w)
		local tag = `{s[1]}x{s[2]} (row {w})`
		expect.truthy(plan.button.w >= HudLayout.MIN_TOUCH, tag .. " button width " .. plan.button.w)
		expect.truthy(plan.button.h >= HudLayout.MIN_TOUCH, tag .. " button height")
		expect.truthy(inside(plan.button, w, plan.h), tag .. " button inside the row")
		expect.truthy(inside(plan.price, w, plan.h), tag .. " price inside the row")
		expect.truthy(inside(plan.name, w, plan.h) and inside(plan.blurb, w, plan.h), tag .. " text inside the row")
		expect.equal(HudLayout.overlaps(plan.button, plan.price), false, tag .. " button clear of the price")
		expect.equal(HudLayout.overlaps(plan.button, plan.name), false, tag .. " button clear of the name")
		expect.equal(HudLayout.overlaps(plan.button, plan.blurb), false, tag .. " button clear of the blurb")
		expect.truthy(plan.name.w >= 100, tag .. " name has room")
	end
end

cases["R285: portrait rows stack (the old 0.36 * w - 100 gave 5.84 px at 360 and went negative at 320)"] = function()
	expect.equal(rowWidth(360, 640), 294)
	local narrow = HudLayout.shopPassRow(294)
	expect.equal(narrow.stacked, true)
	expect.truthy(narrow.button.w >= 120, "room for NOT ON SALE YET at 360")
	local tiny = HudLayout.shopPassRow(rowWidth(320, 568))
	expect.equal(tiny.stacked, true)
	expect.truthy(tiny.button.w >= 120, "room for NOT ON SALE YET at 320")
	expect.equal(HudLayout.shopPassRow(rowWidth(640, 360)).stacked, false)
	expect.truthy(HudLayout.shopPassRow(0).button.w >= HudLayout.MIN_TOUCH, "never under 44 even at 0")
end

cases["R285: Shop applies shopPassRow on every layout pass and no longer authors 0.36, -100"] = function()
	local src = string.gsub(fs.readFile("src/client/UI/Shop.luau"), "%-%-[^\n]*", "")
	expect.equal(string.find(src, "0.36, -100", 1, true), nil)
	expect.truthy(string.find(src, "HudLayout.shopPassRow(", 1, true) ~= nil)
	expect.truthy(string.find(src, "UITextSizeConstraint", 1, true) ~= nil, "long statuses shrink to fit, never clip")
end

return cases
