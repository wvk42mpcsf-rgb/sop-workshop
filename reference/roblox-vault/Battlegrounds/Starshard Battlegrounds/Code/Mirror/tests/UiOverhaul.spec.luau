-- codex/ui-overhaul-r1: wiring guards for the rebuilt HUD / picker / Settings / Shop (source reads, comments stripped).
local fs = require("@lune/fs")
local HudLayout = require("../src/shared/Logic/HudLayout")
local SettingsModel = require("../src/shared/Logic/SettingsModel")
local expect = require("./lib/expect")

local cases = {}

local function source(path: string): string
	return (string.gsub(fs.readFile(path), "%-%-[^\n]*", ""))
end

local UI = { "Hud", "CharacterSelect", "Settings", "Shop", "Theme", "Polish", "Icons" }

-- (CharacterSelect's existing picker zoom holds the camera and restores Config.Camera.BaseFov; CameraFollow.spec
-- covers it. Every other UI file must never write FOV.)
cases["UI files never touch the camera FOV (SurgeCamera owns it)"] = function()
	for _, name in { "Hud", "Settings", "Shop", "Theme", "Polish" } do
		local code = source(`src/client/UI/{name}.luau`)
		expect.equal(string.find(code, "FieldOfView", 1, true), nil, name)
	end
end

cases["UI uses built-in fonts only: no uploaded asset ids or image decals"] = function()
	for _, name in UI do
		local code = source(`src/client/UI/{name}.luau`)
		expect.equal(string.find(code, "rbxassetid://", 1, true), nil, name)
		expect.equal(string.find(code, "ImageLabel", 1, true), nil, name)
	end
end

cases["HUD: KO feed goes through HudMeters.koLine (escaped names, kid-safe words)"] = function()
	local code = source("src/client/UI/Hud.luau")
	expect.truthy(string.find(code, "HudMeters.koLine(", 1, true) ~= nil)
	expect.equal(string.find(code, "bonked", 1, true), nil, "old feed wording gone")
	expect.truthy(string.find(code, "HudMeters.FEED_MAX", 1, true) ~= nil, "row cap")
end

cases["HUD (graphics-r1): hotbar uses the top-anchored cooldown fill + seconds; HP has the damage trail"] = function()
	local code = source("src/client/UI/Hud.luau")
	expect.truthy(string.find(code, "HudMeters.cooldownFraction(", 1, true) ~= nil)
	expect.truthy(string.find(code, 'put(slot.drain, "Size", UDim2.fromScale(1, remaining))', 1, true) ~= nil)
	expect.truthy(string.find(code, "HudMeters.readyStroke(", 1, true) ~= nil, "Surge ready breathes, never blinks")
	expect.truthy(string.find(code, "HudMeters.hpVisible(", 1, true) ~= nil, "HP hides at full out of combat")
	expect.truthy(string.find(code, "HudMeters.cooldownText(", 1, true) ~= nil)
	expect.truthy(string.find(code, "HudMeters.stepTrail(", 1, true) ~= nil)
	expect.truthy(string.find(code, "trail = true", 1, true) ~= nil)
	expect.truthy(string.find(code, "HudLayout.barsBlock(", 1, true) ~= nil)
end

cases["HUD: the feed fade and the trail drain respect Reduced Motion / Camera Motion"] = function()
	local code = source("src/client/UI/Hud.luau")
	expect.truthy(string.find(code, "MotionPolicy.still(VfxBudget.motionPrefs())", 1, true) ~= nil)
	expect.truthy(string.find(code, "stepTrail(trail, fraction, dt, VfxBudget.reducedMotion())", 1, true) ~= nil)
end

cases["Settings: every row is wired, targets are 46 px, Flashing Lights defaults OFF"] = function()
	local code = source("src/client/UI/Settings.luau")
	expect.truthy(string.find(code, "local TARGET = 46", 1, true) ~= nil)
	expect.truthy(string.find(code, "SettingsModel.ROWS", 1, true) ~= nil)
	expect.truthy(string.find(code, "Polish.menu(panel)", 1, true) ~= nil)
	expect.truthy(HudLayout.MENU_TARGET >= 46)
	local flashing = nil
	for _, row in SettingsModel.ROWS do
		if row.attribute == "FlashingLights" then
			flashing = row
		end
	end
	expect.truthy(flashing ~= nil)
	expect.equal(SettingsModel.read(flashing, nil), false)
	local main = source("src/client/Main.client.luau")
	expect.truthy(string.find(main, 'start("Settings", Settings)', 1, true) ~= nil)
	expect.truthy(string.find(source("src/client/UI/Hud.luau"), "Settings.toggle()", 1, true) ~= nil)
end

cases["Shop: honest wording only (no timers, rarity, odds or 'deal' language)"] = function()
	local code = string.lower(source("src/client/UI/Shop.luau"))
	for _, word in { "limited", "hurry", "rare", "legendary", "odds", "deal", "only today", "spin" } do
		expect.equal(string.find(code, word, 1, true), nil, word)
	end
end

return cases
