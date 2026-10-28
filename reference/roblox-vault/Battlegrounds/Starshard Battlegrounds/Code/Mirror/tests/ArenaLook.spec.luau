-- graphics-r1 (10:25 steer, the TSB fight reference): the arena floor, edge trees and the picker stage. Source scans
-- (WorldService / Auras need Roblox instances) plus the pure Config numbers.
local Config = require("../src/shared/Config")
local Map = require("../src/shared/Data/Map")
local HeroLook = require("../src/shared/Visual/HeroLook")
local HeroRegistry = require("../src/shared/Data/HeroRegistry")
local expect = require("./lib/expect")
local fs = require("@lune/fs")

local cases = {}

local function source(path: string): string
	return (string.gsub(fs.readFile(path), "%-%-[^\n]*", ""))
end

local function grey(rgb: { number }, spread: number): boolean
	return math.max(rgb[1], rgb[2], rgb[3]) - math.min(rgb[1], rgb[2], rgb[3]) <= spread
end

cases["the floor is light grey tiles with darker crisp grout, and the grout count stays small"] = function()
	local tile, grout = Config.WorldPalette.floorTile, Config.WorldPalette.grout
	expect.truthy(grey(tile, 6) and tile[1] >= 150, "light grey tile")
	expect.truthy(grey(grout, 6) and grout[1] <= tile[1] - 50, "grout reads as a line")
	local floor = Config.ArenaFloor
	expect.truthy(floor.GroutWidth > 0 and floor.GroutWidth <= 0.5, "thin grout")
	expect.truthy(floor.GroutHeight < 0.075, "grout sits under the street plates (top 0.15)")
	local parts = 2 * (math.floor(Map.size / floor.Tile) + 1)
	expect.truthy(parts <= 100, `grout parts {parts} <= 100`)
end

cases["WorldService builds the tiled floor and the dark edge trees as decor"] = function()
	local world = source("src/server/Services/WorldService.luau")
	expect.truthy(string.find(world, "tileFloor(root)", 1, true) ~= nil)
	expect.truthy(string.find(world, "edgeTrees(root)", 1, true) ~= nil)
	expect.truthy(string.find(world, 'name = "Grout"', 1, true) ~= nil)
	expect.truthy(string.find(world, 'paint("canopy")', 1, true) ~= nil)
	expect.truthy(string.find(world, "Enum.Material.Concrete", 1, true) ~= nil)
	local canopy = Config.WorldPalette.canopy
	expect.truthy(canopy[1] < 80 and canopy[2] < 80 and canopy[3] < 80, "dark muted canopy")
end

cases["picker stage: dark concrete, gradient backdrop, key + rim light, and motion follows MotionPolicy.pedestal"] = function()
	local auras = source("src/client/Vfx/Auras.luau")
	for _, needle in { "StageFloor", "StageBackdrop", "UIGradient", "KeyLight", "RimLight", "StageAura" } do
		expect.truthy(string.find(auras, needle, 1, true) ~= nil, needle)
	end
	expect.truthy(string.find(auras, "Enum.Material.Concrete", 1, true) ~= nil, "concrete stage")
	expect.truthy(string.find(auras, "moving.spin", 1, true) ~= nil, "turntable gated")
	expect.truthy(string.find(auras, "moving.bob", 1, true) ~= nil, "bob gated")
	expect.truthy(string.find(auras, "moving.particles", 1, true) ~= nil, "aura gated (Low / Reduced Effects)")
end

-- Built-in Enum.Material names (no MaterialVariants, no uploads).
local BUILT_IN = {
	SmoothPlastic = true,
	Plastic = true,
	Concrete = true,
	Asphalt = true,
	Slate = true,
	Metal = true,
	CorrodedMetal = true,
	DiamondPlate = true,
	Fabric = true,
	Leather = true,
	Brick = true,
	Pavement = true,
	Wood = true,
	Ground = true,
	Glass = true,
}

cases["materials pass: every configured material is a built-in (no uploads), never Neon in the world"] = function()
	for group, map in { World = Config.Materials.World, Body = Config.Materials.Body, Gear = Config.Materials.Gear } do
		for key, name in map :: any do
			expect.truthy(BUILT_IN[name], `{group}.{key} = {name} is a built-in material`)
		end
	end
	local world = source("src/server/Services/WorldService.luau")
	expect.truthy(string.find(world, "Enum.Material.Neon", 1, true) == nil, "no Neon in the world")
	expect.truthy(string.find(world, "props.material or BLOCK", 1, true) ~= nil, "blocks default to Concrete")
end

cases["Neon budget: thin lines only, at most 10% of a hero's parts, for all 15 heroes"] = function()
	for _, hero in HeroRegistry.order do
		local plan = HeroLook.neonPlan(hero)
		local lit = 0
		for index in plan do
			lit += 1
			local g = hero.gear[index]
			expect.truthy(g.neon == true, `{hero.name}: only declared neon gear glows`)
			expect.truthy(math.min(g.size[1], g.size[2], g.size[3]) <= Config.Materials.NeonThin, `{hero.name} thin`)
		end
		local parts = Config.Materials.BodyParts + #hero.gear
		expect.truthy(lit <= math.max(1, math.floor(Config.Materials.NeonShare * parts)), `{hero.name}: {lit} neon`)
		for index, gear in hero.gear do
			local name = HeroLook.gearMaterial(gear, plan[index] == true)
			expect.truthy(name == "Neon" or BUILT_IN[name], `{hero.name} gear {index}: {name}`)
		end
	end
	expect.equal(HeroLook.bodyMaterial("primary"), "Fabric")
	expect.equal(HeroLook.bodyMaterial("skin"), "SmoothPlastic")
end

return cases
