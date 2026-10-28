--!strict
-- R307 (long price): the Shop price chip fits "R$ 1,000,000" (widens to PRICE_CHIP.maxW, then the text steps down,
-- never under minSize) and every pass row still lays out clear of the BUY button at every R285 size.
local HudLayout = require("../src/shared/Logic/HudLayout")
local Monetization = require("../src/shared/Data/Monetization")
local expect = require("./lib/expect")
local fs = require("@lune/fs")

local cases = {}

local SIZES = { { 320, 568 }, { 360, 640 }, { 640, 360 }, { 812, 375 }, { 568, 320 }, { 844, 390 }, { 1280, 720 } }

local function rowWidth(w: number, h: number): number
	return HudLayout.shopPanel(w, h).scroll.w - 18
end

local function inside(r: HudLayout.Rect, w: number, h: number): boolean
	return r.x >= 0 and r.y >= 0 and r.x + r.w <= w + 1e-6 and r.y + r.h <= h + 1e-6
end

local function assertFits(text: string)
	local spec = HudLayout.PRICE_CHIP
	local chip = HudLayout.priceChip(text)
	expect.truthy(chip.fits, text)
	expect.truthy(chip.w >= spec.w and chip.w <= spec.maxW, `{text} width {chip.w}`)
	expect.truthy(chip.textSize >= spec.minSize and chip.textSize <= spec.size, `{text} size {chip.textSize}`)
	expect.truthy(HudLayout.textEm(text) * chip.textSize <= chip.w - 2 * spec.pad, `{text} text inside the padding`)
	expect.equal(chip.h, spec.h)
	return chip
end

cases["robuxText groups thousands and keeps the exact price"] = function()
	expect.equal(HudLayout.robuxText(1000000), "R$ 1,000,000")
	expect.equal(HudLayout.robuxText(199), "R$ 199")
	expect.equal(HudLayout.robuxText(1000), "R$ 1,000")
	expect.equal(HudLayout.robuxText(99999), "R$ 99,999")
	expect.equal(HudLayout.robuxText(0), "R$ 0")
end

cases["R$ 1,000,000 fits the chip without spilling (and the old 84 px / 18 px chip did not)"] = function()
	local text = "R$ 1,000,000"
	expect.truthy(HudLayout.textEm(text) * 18 > 84 - 2 * HudLayout.PRICE_CHIP.pad, "the old chip spilled")
	local chip = assertFits(text)
	expect.equal(chip.w, HudLayout.PRICE_CHIP.maxW)
	expect.truthy(chip.textSize >= 14, `still readable: {chip.textSize}`)
	-- every length up to 8 digits fits
	for digits = 1, 8 do
		assertFits(HudLayout.robuxText(10 ^ digits - 1))
	end
end

cases["today's passes keep the 84 px chip at 18 px"] = function()
	for _, pass in Monetization.Passes :: any do
		local chip = assertFits(HudLayout.robuxText(pass.price))
		expect.equal(chip.w, HudLayout.PRICE_CHIP.w)
		expect.equal(chip.textSize, HudLayout.PRICE_CHIP.size)
	end
end

cases["the widest chip still lays out at every R285 size: button >= 44, inside the row, clear of the price"] = function()
	for _, chipW in { HudLayout.PRICE_CHIP.w, HudLayout.PRICE_CHIP.maxW } do
		for _, s in SIZES do
			local w = rowWidth(s[1], s[2])
			local plan = HudLayout.shopPassRow(w, chipW)
			local tag = `{s[1]}x{s[2]} chip {chipW}`
			expect.equal(plan.price.w, chipW, tag)
			expect.truthy(plan.button.w >= HudLayout.MIN_TOUCH and plan.button.h >= HudLayout.MIN_TOUCH, tag)
			expect.truthy(inside(plan.price, w, plan.h) and inside(plan.button, w, plan.h), tag .. " inside")
			expect.equal(HudLayout.overlaps(plan.button, plan.price), false, tag .. " button clear of the price")
			expect.equal(HudLayout.overlaps(plan.price, plan.name), false, tag .. " price clear of the name")
			expect.equal(HudLayout.overlaps(plan.price, plan.blurb), false, tag .. " price clear of the blurb")
		end
	end
	expect.equal(HudLayout.shopPassRow(400).price.w, HudLayout.PRICE_CHIP.w, "default chip width unchanged")
end

cases["Shop builds the chip from robuxText / priceChip, scales its text, and passes the widest chip to the layout"] = function()
	local src = string.gsub(fs.readFile("src/client/UI/Shop.luau"), "%-%-[^\n]*", "")
	expect.truthy(string.find(src, "HudLayout.robuxText(pass.price)", 1, true) ~= nil)
	expect.truthy(string.find(src, "HudLayout.priceChip(priceText)", 1, true) ~= nil)
	expect.truthy(string.find(src, "TextScaled = true", 1, true) ~= nil)
	expect.truthy(string.find(src, "priceFit.MinTextSize = HudLayout.PRICE_CHIP.minSize", 1, true) ~= nil)
	-- r309-polish: one plan per row (the row's blurb), still with the widest chip
	expect.truthy(string.find(src, "HudLayout.shopPassRow(rowWidth, chipW, parts.text)", 1, true) ~= nil)
	expect.equal(string.find(src, "UDim2.fromOffset(84, 34)", 1, true), nil)
end

return cases
