--!strict
-- R307 contrast MUST FIX (R303 desk picker receipts): three small picker labels measured below AA as drawn
-- (the tagline 4.20, NOW PLAYING 4.23, HEXCHARGE 4.44) although their tokens were 8.3-9.0:1, because the thin glyph
-- cores only reach ~62 % of their colour. These checks are deterministic: the R303 measured backgrounds and glyph
-- colours are pinned below, and every small picker label is checked as drawn at UiTheme.GLYPH_COVERAGE.
local HeroRegistry = require("../src/shared/Data/HeroRegistry")
local Palette = require("../src/shared/Visual/Palette")
local UiTheme = require("../src/shared/Visual/UiTheme")
local expect = require("./lib/expect")
local fs = require("@lune/fs")

local cases = {}

-- contrast_r303.csv rows (desk-picker, 1916x2245): declared fg, measured bg, measured glyph colour, measured ratio.
local R303 = {
	{ id = "HEXCHARGE", fg = { 255, 195, 174 }, bg = { 47, 51, 56 }, text = { 181, 144, 132 }, ratio = 4.44 },
	{ id = "tagline", fg = { 187, 196, 208 }, bg = { 32, 41, 50 }, text = { 129, 137, 148 }, ratio = 4.20 },
	{ id = "NOW PLAYING", fg = { 237, 188, 114 }, bg = { 27, 36, 45 }, text = { 157, 128, 83 }, ratio = 4.23 },
}

local function glows(): { [string]: { number } }
	local out = {}
	for _, hero in HeroRegistry.order do
		out[hero.id] = (hero.palette :: any).glow
	end
	return out
end

local function fmt(x: number): string
	return string.format("%.2f", x)
end

cases["R303 receipts: the pinned rows reproduce the measured ratios and every glyph covered >= GLYPH_COVERAGE"] = function()
	for _, row in R303 do
		-- the CSV ratio was taken from unrounded mean colours; the rounded triples land within 0.05
		local ratio = Palette.contrast(row.text, row.bg)
		expect.truthy(math.abs(ratio - row.ratio) < 0.05, `{row.id} {fmt(ratio)}`)
		-- green carries ~72 % of WCAG luminance: the model coverage must not exceed what R303 measured there
		local green = (row.text[2] - row.bg[2]) / (row.fg[2] - row.bg[2])
		expect.truthy(green < 1, row.id)
		expect.truthy(UiTheme.GLYPH_COVERAGE <= green, `{row.id} green coverage {fmt(green)}`)
	end
end

cases["model check: the OLD colours fail as drawn (so the test catches the R303 defect)"] = function()
	for _, row in R303 do
		local drawn = UiTheme.rendered(row.fg, row.bg)
		expect.truthy(Palette.contrast(drawn, row.bg) < 4.5, `{row.id} old = {fmt(Palette.contrast(drawn, row.bg))}`)
	end
end

cases["every small picker label (tagline, PickerConfirm owned/locked, all 15 card names) >= 4.5 as drawn"] = function()
	local audit = UiTheme.pickerTextAudit(glows())
	expect.equal(#audit, 3 + #HeroRegistry.order)
	expect.equal(#HeroRegistry.order, 15)
	local worst = math.huge
	for _, entry in audit do
		local drawn = UiTheme.rendered(entry.fg, entry.bg)
		local ratio = Palette.contrast(drawn, entry.bg)
		worst = math.min(worst, ratio)
		expect.truthy(ratio >= 4.5, `{entry.id} = {fmt(ratio)}`)
		-- and the declared colour itself against the slate panel tokens
		expect.truthy(Palette.contrast(entry.fg, UiTheme.colors.panel) >= 7, `{entry.id} vs panel`)
		expect.truthy(Palette.contrast(entry.fg, UiTheme.colors.raised) >= 4.5, `{entry.id} vs raised`)
	end
	expect.truthy(worst >= 4.5)
end

cases["CharacterSelect paints the audited tokens (tagline text, goldText confirm, cardNameLift names)"] = function()
	local src = fs.readFile("src/client/UI/CharacterSelect.luau")
	expect.truthy(string.find(src, "TextColor3 = Theme.colors.text, -- R307", 1, true) ~= nil)
	expect.truthy(string.find(src, "TextColor3 = Theme.colors.goldText,", 1, true) ~= nil)
	expect.truthy(
		string.find(src, "confirm.TextColor3 = if owned then Theme.colors.goldText else Theme.colors.text", 1, true)
			~= nil
	)
	expect.truthy(
		string.find(src, "name.TextColor3 = glow:Lerp(Color3.new(1, 1, 1), UiTheme.cardNameLift)", 1, true) ~= nil
	)
	expect.truthy(string.find(src, "Lerp(Color3.new(1, 1, 1), 0.55)", 1, true) == nil)
	local theme = fs.readFile("src/client/UI/Theme.luau")
	expect.truthy(string.find(theme, "goldText = rgb(c.goldText)", 1, true) ~= nil)
end

return cases
