--!strict
-- R295 fix 1, menus (Owner, after the R294 Studio receipts) MUST FIX closures on codex/graphics-r1:
--   1. Shop and Settings hide the whole HUD (chip row + fight HUD) and block combat input like the picker; their
--      panels (so their headers) are opaque.
--   2. On phones the combo counter ("N HITS") leaves the screen centre for the top-left, under the chip row.
--   3. Deterministic contrast: every audited control's text / icon against its own fill AND the surface around it,
--      from the same UiTheme tokens UI/Theme paints, >= 4.5:1 in every state; the +/- steppers are 4 px bars.
-- Sizes: the Acceptance spec sizes 360x640, 640x360, 812x375 and the R294 simulator sizes 666x374, 801x413.
local HudLayout = require("../src/shared/Logic/HudLayout")
local PickerFlow = require("../src/shared/Logic/PickerFlow")
local SettingsModel = require("../src/shared/Logic/SettingsModel")
local UiTheme = require("../src/shared/Visual/UiTheme")
local expect = require("./lib/expect")
local fs = require("@lune/fs")

local cases = {}

local SIZES = { { 360, 640 }, { 640, 360 }, { 812, 375 }, { 666, 374 }, { 801, 413 } }

local function code(path: string): string
	return (string.gsub(fs.readFile(path), "%-%-[^\n]*", ""))
end

cases["menuOpen: picker, Shop or Settings each hide the HUD; nothing open shows it"] = function()
	expect.equal(PickerFlow.menuOpen(false, false, false), false)
	expect.equal(PickerFlow.menuOpen(true, false, false), true)
	expect.equal(PickerFlow.menuOpen(false, true, false), true)
	expect.equal(PickerFlow.menuOpen(false, false, true), true)
	expect.equal(PickerFlow.menuOpen(nil, nil, nil), false)
end

cases["menuInput: attacks, skills, Surge and Dash are dropped; Select passes; a held Block is released"] = function()
	for _, action in { "M1", "Skill1", "Skill2", "Skill3", "Skill4", "Surge", "Dash", "BreakFree" } do
		expect.equal(PickerFlow.menuInput(action, true, false), "drop", action)
	end
	expect.equal(PickerFlow.menuInput("Block", true, false), "drop", "no new guard under a menu")
	expect.equal(PickerFlow.menuInput("Block", false, true), "release", "a held guard is let go")
	expect.equal(PickerFlow.menuInput("Block", false, false), "drop")
	expect.equal(PickerFlow.menuInput("Select", true, false), "pass")
end

cases["Hud and Input use the one menuOpen rule for picker, Shop and Settings"] = function()
	local hud = code("src/client/UI/Hud.luau")
	expect.truthy(string.find(hud, "gui.Enabled =%s*not PickerFlow.menuOpen%(") ~= nil, "Hud gui.Enabled")
	for _, signal in { "selectOpen", "shopOpen", "settingsOpen" } do
		expect.truthy(string.find(hud, `State.{signal}:observe(refreshHudEnabled)`, 1, true) ~= nil, signal)
	end
	local input = code("src/client/Controllers/Input.luau")
	expect.truthy(
		string.find(
			input,
			"PickerFlow.menuOpen(State.selectOpen:get(), State.shopOpen:get(), State.settingsOpen:get())",
			1,
			true
		) ~= nil
	)
	expect.truthy(
		string.find(input, 'PickerFlow.menuInput(name, down, PickerFlow.isHeld(heldInput, "Block"))', 1, true) ~= nil
	)
end

cases["at every R295 size the open Shop / Settings panel covers chip-row or fight-HUD space (so isolation matters) and fits the safe area"] = function()
	local rows = #SettingsModel.ROWS
	for _, size in SIZES do
		local w, h = size[1], size[2]
		local label = `{w}x{h}`
		local hud = HudLayout.hud(w, h, true, 44)
		for name, panel in
			{ shop = HudLayout.shopPanel(w, h).panel, settings = HudLayout.settingsPanel(w, h, rows).panel }
		do
			expect.truthy(HudLayout.inside(panel, w, h), `{label}: {name} panel inside`)
			local covers = false
			for _, r in { hud.topRow, hud.bars, hud.cluster, hud.feed, hud.hp, hud.combo } do
				covers = covers or HudLayout.overlaps(panel, r)
			end
			expect.truthy(covers, `{label}: {name} panel overlaps HUD space`)
		end
	end
end

cases["Shop and Settings panels are opaque (menuPanel = 0)"] = function()
	expect.equal(UiTheme.alpha.menuPanel, 0)
	for _, path in { "src/client/UI/Shop.luau", "src/client/UI/Settings.luau" } do
		expect.truthy(
			string.find(code(path), "panel.BackgroundTransparency = Theme.alpha.menuPanel", 1, true) ~= nil,
			path
		)
	end
end

return cases
