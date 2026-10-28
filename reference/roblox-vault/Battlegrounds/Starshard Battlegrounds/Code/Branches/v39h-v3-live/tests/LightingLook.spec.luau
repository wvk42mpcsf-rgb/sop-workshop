--!strict
-- graphics-r1: Config.LightingVariants layers over Config.Lighting (v3) without touching anything it doesn't list.
local expect = require("./lib/expect")
local Config = require("../src/shared/Config")
local LightingLook = require("../src/shared/Visual/LightingLook")

local cases = {}
local base = Config.Lighting :: any

cases["10:25 steer: the shipped variant is the clean arena look; v3 and v3_1 stay one flag flip away"] = function()
	expect.equal(Config.LightingVariant, "arena")
	expect.truthy(Config.LightingVariants.v3_1 ~= nil)
	local look = LightingLook.resolve(base, Config.LightingVariants, "arena") :: any
	expect.truthy(look.ShadowSoftness >= 0.25 and look.ShadowSoftness <= 0.5, "soft realistic shadows")
	expect.truthy(look.ColorCorrection.Saturation < 0, "muted colour")
	expect.equal(look.Atmosphere.Glare, 0)
	expect.truthy(look.ClockTime >= 10 and look.ClockTime <= 16, "daylight")
	expect.equal(look.Sky.StarCount, base.Sky.StarCount, "untouched keys stay v3")
end

cases["v3 and unknown names resolve to the base look unchanged"] = function()
	for _, name in { "v3", "nope", nil :: any } do
		local look = LightingLook.resolve(base, Config.LightingVariants, name) :: any
		expect.equal(look.ExposureCompensation, base.ExposureCompensation)
		expect.equal(look.ColorCorrection.Contrast, base.ColorCorrection.Contrast)
		expect.equal(look.Ambient[1], base.Ambient[1])
	end
end

cases["v3_1 sets the research values and keeps everything else v3"] = function()
	local look = LightingLook.resolve(base, Config.LightingVariants, "v3_1") :: any
	expect.equal(look.Ambient[1], 64)
	expect.equal(look.Ambient[3], 70)
	expect.equal(look.OutdoorAmbient[2], 104)
	expect.equal(look.ExposureCompensation, 0.15)
	expect.equal(look.ShadowSoftness, 0.12)
	expect.equal(look.ColorCorrection.Saturation, -0.02)
	expect.equal(look.ColorCorrection.Contrast, 0.22)
	expect.equal(look.ColorCorrection.Brightness, 0)
	expect.equal(look.ColorCorrection.TintColor[2], 228)
	-- untouched keys
	expect.equal(look.ClockTime, base.ClockTime)
	expect.equal(look.Brightness, base.Brightness)
	expect.equal(look.Atmosphere.Density, base.Atmosphere.Density)
	expect.equal(look.Bloom.Threshold, base.Bloom.Threshold)
	expect.equal(look.ColorShiftTop[1], base.ColorShiftTop[1])
end

cases["resolve never mutates the config tables"] = function()
	local look = LightingLook.resolve(base, Config.LightingVariants, "v3_1") :: any
	look.ColorCorrection.Contrast = 99
	look.Ambient[1] = 1
	expect.equal(base.ColorCorrection.Contrast, 0.18)
	expect.equal(base.Ambient[1], 82)
	expect.equal(Config.LightingVariants.v3_1.ColorCorrection.Contrast, 0.22)
end

cases["names lists v3 first, then every variant"] = function()
	local names = LightingLook.names(Config.LightingVariants)
	expect.equal(names[1], "v3")
	expect.equal(names[2], "arena")
	expect.equal(names[3], "v3_1")
end

cases["the world palette is concrete / rust / steel / dust only: no saturated hue in world paint"] = function()
	for key, rgb in Config.WorldPalette :: any do
		if key ~= "Trim" then
			local hi, lo = math.max(rgb[1], rgb[2], rgb[3]), math.min(rgb[1], rgb[2], rgb[3])
			-- warm (red >= green >= blue, within a dust tolerance) or near-neutral steel
			local neutral = hi - lo <= 20
			local warm = rgb[1] >= rgb[2] and rgb[2] + 12 >= rgb[3]
			expect.truthy(neutral or warm, `WorldPalette.{key} is not concrete/rust/steel/dust`)
		end
	end
	for district, key in Config.WorldPalette.Trim :: any do
		expect.truthy((Config.WorldPalette :: any)[key] ~= nil, `Trim.{district} names a palette key`)
	end
end

return cases
