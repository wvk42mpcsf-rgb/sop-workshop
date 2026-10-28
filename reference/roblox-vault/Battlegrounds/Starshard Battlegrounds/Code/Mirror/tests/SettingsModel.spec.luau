-- codex/ui-overhaul-r1: the Settings panel model.
local Config = require("../src/shared/Config")
local SettingsModel = require("../src/shared/Logic/SettingsModel")
local expect = require("./lib/expect")

local cases = {}

local function row(id: string): SettingsModel.Row
	for _, r in SettingsModel.ROWS do
		if r.id == id then
			return r
		end
	end
	error(id)
end

cases["flashing lights default OFF and camera motion default full"] = function()
	expect.equal(row("FlashingLights").default, false)
	expect.equal(row("FlashingLights").default, Config.ImpactFrame.FlashingLightsDefault)
	expect.equal(SettingsModel.read(row("FlashingLights"), nil), false)
	expect.equal(SettingsModel.read(row("FlashingLights"), "yes"), false)
	expect.equal(SettingsModel.read(row("FlashingLights"), true), true)
	expect.equal(row("CameraMotion").attribute, Config.Ui.CameraMotionAttribute)
	expect.equal(SettingsModel.read(row("CameraMotion"), nil), 1)
end

cases["sliders clamp, step on a grid and format as percent"] = function()
	local cam = row("CameraMotion")
	expect.equal(SettingsModel.read(cam, 3), 1)
	expect.equal(SettingsModel.read(cam, -2), 0)
	expect.equal(SettingsModel.read(cam, 0 / 0), 1)
	expect.equal(SettingsModel.step(cam, 1, 1), 1)
	expect.equal(SettingsModel.step(cam, 0, -1), 0)
	local v = 1
	for _ = 1, 7 do
		v = SettingsModel.step(cam, v, -1)
	end
	expect.equal(v, 0.3)
	expect.equal(SettingsModel.format(cam, 0.3), "30%")
	expect.equal(SettingsModel.format(row("FlashingLights"), true), "ON")
	expect.equal(SettingsModel.format(row("FlashingLights"), false), "OFF")
end

cases["every row writes a known client attribute"] = function()
	local known = {
		FlashingLights = true,
		[Config.Ui.CameraMotionAttribute] = true,
		Set_SfxVolume = true,
		Set_MusicVolume = true,
		Set_ShowHpNumbers = true, -- graphics-r1: read by UI/Hud
		Set_ButtonLabels = true, -- graphics-r1: read by UI/Hud
	}
	for _, r in SettingsModel.ROWS do
		expect.truthy(known[r.attribute], r.attribute)
		expect.truthy(#r.label > 0 and #r.hint > 0, r.id)
	end
end

return cases
