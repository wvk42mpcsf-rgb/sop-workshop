--!strict
-- R295 fix 3, contrast (Owner, after the R294 Studio receipts) MUST FIX closures on codex/graphics-r1:
--   1. Shop and Settings hide the whole HUD (chip row + fight HUD) and block combat input like the picker; their
--      panels (so their headers) are opaque.
--   2. On phones the combo counter ("N HITS") leaves the screen centre for the top-left, under the chip row.
--   3. Deterministic contrast: every audited control's text / icon against its own fill AND the surface around it,
--      from the same UiTheme tokens UI/Theme paints, >= 4.5:1 in every state; the +/- steppers are 4 px bars.
-- Sizes: the Acceptance spec sizes 360x640, 640x360, 812x375 and the R294 simulator sizes 666x374, 801x413.
local Palette = require("../src/shared/Visual/Palette")
local UiTheme = require("../src/shared/Visual/UiTheme")
local expect = require("./lib/expect")
local fs = require("@lune/fs")

local cases = {}

local function code(path: string): string
	return (string.gsub(fs.readFile(path), "%-%-[^\n]*", ""))
end

local function pairsFor(entry: UiTheme.AuditEntry, state: UiTheme.ButtonState): { { label: string, ratio: number } }
	local out = {}
	for index, backdrop in entry.backdrops do
		local drawn = UiTheme.drawn(entry, state, backdrop)
		table.insert(out, { label = `fg/fill#{index}`, ratio = Palette.contrast(drawn.fg, drawn.fill) })
		table.insert(out, { label = `fg/backdrop#{index}`, ratio = Palette.contrast(drawn.fg, backdrop) })
	end
	return out
end

cases["contrast audit: 8 controls x 4 states, text/icon vs own fill AND vs surrounding surface >= 4.5:1"] = function()
	local audit = UiTheme.contrastAudit()
	expect.equal(#audit, 8)
	for _, entry in audit do
		for _, state in UiTheme.BUTTON_STATES do
			local list = pairsFor(entry, state)
			expect.truthy(#list >= 2, entry.id)
			for _, p in list do
				expect.truthy(p.ratio >= 4.5, `{entry.id} {state} {p.label} = {string.format("%.2f", p.ratio)}`)
			end
		end
	end
end

cases["bright fills (ON toggle, selected choice, BUY, PLAY) carry slate text >= 4.5 and an outline >= 3 vs the panel"] = function()
	for _, style in { "gold", "primary", "coral" } :: { UiTheme.ButtonStyle } do
		local colors = UiTheme.buttonColors(style)
		expect.truthy(Palette.contrast(colors.text, colors.fill) >= 4.5, style)
		expect.truthy(Palette.contrast(colors.fill, UiTheme.colors.panel) >= 3, `{style} fill vs panel`)
	end
	-- pressed keeps the colours, disabled / locked are ghost
	expect.equal(UiTheme.stateStyle("gold", "pressed"), "gold")
	expect.equal(UiTheme.stateStyle("gold", "disabled"), "ghost")
	expect.equal(UiTheme.stateStyle("gold", "locked"), "ghost")
end

cases["Theme.buttonStyle paints UiTheme.buttonColors (the audited tokens), HUD chips use UiTheme.hudChip"] = function()
	local theme = code("src/client/UI/Theme.luau")
	expect.truthy(string.find(theme, "local drawn = UiTheme.buttonColors(style)", 1, true) ~= nil)
	expect.truthy(string.find(theme, "button.TextColor3 = rgb(drawn.text)", 1, true) ~= nil)
	local hud = code("src/client/UI/Hud.luau")
	expect.truthy(string.find(hud, "button.BackgroundTransparency = CHIP.alpha", 1, true) ~= nil)
	expect.equal(UiTheme.hudChip.fill, UiTheme.colors.panel)
end

cases["+/- steppers are solid bars at least 3 px thick, no thin glyphs"] = function()
	expect.truthy(UiTheme.stepIcon.thickness >= 3)
	expect.truthy(UiTheme.stepIcon.length >= 14)
	local settings = code("src/client/UI/Settings.luau")
	expect.truthy(string.find(settings, 'Text = "–"', 1, true) == nil, "no en-dash glyph")
	expect.truthy(string.find(settings, 'Text = "+"', 1, true) == nil, "no plus glyph")
	expect.truthy(string.find(settings, "stepBars(minus, false)", 1, true) ~= nil)
	expect.truthy(string.find(settings, "stepBars(plus, true)", 1, true) ~= nil)
end

return cases
