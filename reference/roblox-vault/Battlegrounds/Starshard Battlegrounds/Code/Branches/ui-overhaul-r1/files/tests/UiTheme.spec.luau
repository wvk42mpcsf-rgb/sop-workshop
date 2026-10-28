-- codex/ui-overhaul-r1: the shared UI theme tokens: readable text, phone-safe sizes, one consistent scale.
local Palette = require("../src/shared/Visual/Palette")
local UiTheme = require("../src/shared/Visual/UiTheme")
local expect = require("./lib/expect")

local cases = {}
local c = UiTheme.colors

cases["body text reads on every panel shade (WCAG AA 4.5:1)"] = function()
	for _, bg in { c.panel, c.raised, c.selected } do
		expect.truthy(UiTheme.readable(c.text, bg), `text on {Palette.hex(bg)}`)
		expect.truthy(UiTheme.readable(c.textDim, bg), `dim text on {Palette.hex(bg)}`)
	end
	expect.truthy(UiTheme.readable(c.surgeText, c.panel), "Surge wording on slate")
	expect.truthy(UiTheme.readable(c.gold, c.panel), "gold accent text on slate")
end

cases["dark labels read on the bright fills (buttons, chips)"] = function()
	for name, fill in { gold = c.gold, cyan = c.cyan, health = c.health, good = c.good, healthMid = c.healthMid } do
		expect.truthy(UiTheme.readable(c.textOnLight, fill), `slate text on {name}`)
	end
end

cases["bars stand out from their track (3:1 non-text contrast)"] = function()
	for name, fill in
		{
			health = c.health,
			mid = c.healthMid,
			low = c.healthLow,
			guard = c.guard,
			evasive = c.evasive,
			surge = c.surge,
			trail = c.trail,
		}
	do
		expect.truthy(Palette.contrast(fill, c.ink) >= 3, `{name} vs track`)
	end
	expect.truthy(Palette.contrast(c.trail, c.health) > 1.2, "damage trail differs from the health fill")
end

cases["text sizes never go below the phone floor"] = function()
	for role in UiTheme.text do
		expect.truthy(UiTheme.textSize(role :: any, 0.5) >= UiTheme.MIN_TEXT, `{role} at 0.5`)
		expect.truthy(UiTheme.textSize(role :: any, 1) >= UiTheme.MIN_TEXT, `{role} at 1`)
	end
	expect.equal(UiTheme.textSize("body", 1), 16)
	expect.equal(UiTheme.textSize("caption", 0.7), UiTheme.MIN_TEXT)
	expect.truthy(UiTheme.minScale("body") < 0.75, "body text survives the HUD's smallest desktop scale")
end

cases["one spacing, radius and stroke scale"] = function()
	local s = UiTheme.space
	expect.truthy(s.xs < s.sm and s.sm < s.md and s.md < s.lg and s.lg < s.xl, "spacing ascends")
	local r = UiTheme.radius
	expect.truthy(r.sm < r.md and r.md < r.lg and r.lg < r.xl, "radius ascends")
	expect.truthy(UiTheme.stroke.hair < UiTheme.stroke.bold and UiTheme.stroke.bold < UiTheme.stroke.focus, "strokes")
	local t = UiTheme.text
	expect.truthy(t.caption < t.small and t.small < t.body and t.body < t.label and t.label < t.heading, "type")
	expect.truthy(t.heading < t.title and t.title < t.display, "type (big)")
end

cases["fonts are built-in Roblox families only"] = function()
	local builtIn = {
		GothamBlack = true,
		GothamBold = true,
		GothamMedium = true,
		BuilderSans = true,
		BuilderSansBold = true,
		BuilderSansExtraBold = true,
		BuilderSansMedium = true,
	}
	for role, name in UiTheme.fonts do
		expect.truthy(builtIn[name], `{role} = {name}`)
	end
end

cases["no neon-galaxy purple panels remain"] = function()
	-- the old picker base was (40, 26, 70): panels must be neutral slate now (blue >= red, low saturation)
	for _, bg in { c.panel, c.raised, c.selected } do
		local maxc, minc = math.max(bg[1], bg[2], bg[3]), math.min(bg[1], bg[2], bg[3])
		expect.truthy(maxc - minc <= 0x30, `{Palette.hex(bg)} is a neutral slate`)
		expect.truthy(bg[3] >= bg[1], `{Palette.hex(bg)} leans cool, not purple`)
	end
end

return cases
