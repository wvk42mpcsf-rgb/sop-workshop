-- R133: the REAL server entry (src/server/Main.server.luau) boots on the fake Roblox, with the harness's write
-- guard on. v11 crashed in Studio on `workspace.FallenPartsDestroyHeight = ...` (needs PluginOrOpenCloud), which
-- stopped every later service; these cases would have caught it.
local roblox = require("@lune/roblox")

local Inst = require("./harness/Instance")

local Vector3 = roblox.Vector3

local SERVICES =
	{ "WorldService", "DataService", "CombatService", "HeroService", "MonetizationService", "DummyService" }

local cases = {}

local function boot(world: any): any
	world.require("ServerScriptService.Server.Main")
	world.advance(0.5)
	return world.game:GetService("ServerScriptService").Server.Main
end

cases["boot: Main starts every service, builds the map, the dummies and a joining player's fighter"] = function(world)
	local main = boot(world)
	for _, name in SERVICES do
		assert(
			main:GetAttribute(`Started_{name}`) == true,
			`{name} did not start: {main:GetAttribute(`BootError_{name}`)}`
		)
	end
	assert(main:GetAttribute("BootOk") == true, "BootOk not set")
	world.assertClean("boot")
	local workspace = world.workspace
	assert(workspace:FindFirstChild("StarshardCity"), "map not built")
	assert(workspace:FindFirstChild("RaidPreviewAnchor"), "raid preview prompt not built")
	local Registry = world.require("ServerScriptService.Server.Combat.Registry")
	local dummies = 0
	for _, fighter in Registry.all() do
		if fighter.dummy then
			dummies += 1
		end
	end
	assert(dummies == 4, `expected 4 dummies, got {dummies}`)
	-- FallenPartsDestroyHeight comes from the place file (default.project.json), never a runtime write.
	local Config = world.require("ReplicatedStorage.Shared.Config")
	assert(
		workspace.FallenPartsDestroyHeight == Config.Map.KillHeight,
		`FallenPartsDestroyHeight {workspace.FallenPartsDestroyHeight} ~= KillHeight {Config.Map.KillHeight}`
	)
	local player = world.addPlayer("Ava", 1001)
	world.advance(0.5)
	local fighter = Registry.fromPlayer(player)
	assert(fighter and fighter.player == player, "joining player never became a fighter")
	world.assertClean("boot + join")
end

cases["boot: one service failing to start does not stop the others"] = function(world)
	local WorldService = world.require("ServerScriptService.Server.Services.WorldService")
	local real = WorldService.start
	WorldService.start = function()
		error("simulated WorldService failure")
	end
	local main = boot(world)
	WorldService.start = real
	assert(main:GetAttribute("Started_WorldService") == false, "the failing service is reported")
	assert(string.find(main:GetAttribute("BootError_WorldService") or "", "simulated", 1, true), "its error is kept")
	assert(main:GetAttribute("BootOk") == false, "BootOk is false when a service failed")
	for _, name in SERVICES do
		if name ~= "WorldService" then
			assert(main:GetAttribute(`Started_{name}`) == true, `{name} was blocked by WorldService's failure`)
		end
	end
	-- The failure is logged loudly (an error in the output, not just a warn).
	local logged = false
	for _, message in world.errors do
		if string.find(message, "simulated WorldService failure", 1, true) then
			logged = true
		end
	end
	assert(logged, "the start failure was not raised as an error")
	table.clear(world.errors)
	local player = world.addPlayer("Ava", 1001)
	world.advance(0.5)
	local Registry = world.require("ServerScriptService.Server.Combat.Registry")
	assert(Registry.fromPlayer(player), "players still spawn without the map")
	world.assertClean("degraded boot")
end

cases["v0.14 look: golden storm lighting from Config.Lighting, no Neon in the world, warm ground"] = function(world)
	boot(world)
	local Config = world.require("ReplicatedStorage.Shared.Config")
	-- graphics-r1: the shipped look is Config.Lighting with Config.LightingVariant layered on (LightingLook.resolve).
	local LightingLook = world.require("ReplicatedStorage.Shared.Visual.LightingLook")
	local look = LightingLook.resolve(Config.Lighting, Config.LightingVariants, Config.LightingVariant)
	local lighting = world.game:GetService("Lighting")
	assert(lighting.ClockTime == look.ClockTime, `ClockTime {lighting.ClockTime}`)
	assert(lighting.Brightness == look.Brightness, "Brightness")
	assert(lighting.ExposureCompensation == look.ExposureCompensation, "ExposureCompensation")
	local bloom = lighting:FindFirstChild("NexusBloom")
	assert(bloom and bloom.Threshold == look.Bloom.Threshold, "Bloom (name kept for Controllers/Quality)")
	local air = lighting:FindFirstChild("NexusAtmosphere")
	assert(air and air.Haze == look.Atmosphere.Haze and air.Density == look.Atmosphere.Density, "Atmosphere")
	assert(lighting:FindFirstChild("NexusGrade"), "ColorCorrection")
	assert(lighting:FindFirstChild("NexusRays"), "SunRays")
	local sky = lighting:FindFirstChild("StarshardSky")
	assert(sky and sky.StarCount == 0 and sky.SunAngularSize == look.Sky.SunAngularSize, "Sky")
	local terrain = world.workspace:FindFirstChild("Terrain")
	local clouds = terrain and terrain:FindFirstChild("StarshardClouds")
	assert(clouds and clouds.Cover == look.Clouds.Cover, "Clouds on Terrain")
	local map = world.workspace:FindFirstChild("StarshardCity")
	local parts = 0
	for _, item in map:GetDescendants() do
		if item:IsA("BasePart") then
			parts += 1
			assert(item.Material.Name ~= "Neon", `{item:GetFullName()} is Neon`)
			local c = item.Color
			-- Nothing in the world is near-black any more (the v13 ground was 29, 31, 43).
			assert(c.R + c.G + c.B > 0.6, `{item:GetFullName()} is near-black`)
		end
	end
	assert(parts > 100, `map has {parts} parts`)
	world.assertClean("v0.14 look")
end

cases["harness: writes Studio refuses at runtime raise like Studio"] = function(world)
	local workspace = world.workspace
	local refused = {
		{ workspace, "FallenPartsDestroyHeight", -60 },
		{ workspace, "StreamingEnabled", false },
		{ workspace, "StreamingTargetRadius", 256 },
		{ workspace, "FallHeightEnabled", false },
		{ world.game:GetService("Lighting"), "Technology", "Future" },
		{ world.game:GetService("Lighting"), "LightingStyle", "Realistic" },
		{ world.game:GetService("SoundService"), "DefaultListenerLocation", "Camera" },
		{ world.game:GetService("StarterGui"), "ProcessUserInput", true },
		{ Inst.new("MeshPart"), "MeshId", "rbxassetid://1" },
		{ Inst.new("MeshPart"), "RenderFidelity", "Precise" },
		{ Inst.new("Humanoid"), "FloorMaterial", "Air" },
		{ Inst.new("Part"), "AssemblyMass", 1 },
		{ Inst.new("Script"), "Source", "" },
	}
	for _, case in refused do
		local ok = pcall(function()
			case[1][case[2]] = case[3]
		end)
		assert(not ok, `{case[1].ClassName}.{case[2]} write should be refused`)
	end
	-- And the ones game scripts may change stay writable.
	workspace.Gravity = 150
	workspace.GlobalWind = Vector3.new(1, 0, 0)
	world.game:GetService("Players").CharacterAutoLoads = false
	world.game:GetService("Players").RespawnTime = 3
	world.game:GetService("Lighting").ClockTime = 14
	world.game:GetService("StarterPlayer").CharacterUseJumpPower = true
	world.game:GetService("ProximityPromptService").MaxPromptsVisible = 2
	local humanoid = Inst.new("Humanoid")
	humanoid.UseJumpPower = true
	humanoid.HipHeight = 2
	assert(workspace.Gravity == 150, "Gravity write kept")
	-- Attributes follow Studio's rules too.
	local part = Inst.new("Part")
	part:SetAttribute("Style", "gold")
	part:SetAttribute("Count", 3)
	part:SetAttribute("Gone", nil)
	assert(not pcall(function()
		part:SetAttribute("Bad", {})
	end), "a table attribute should be refused")
	assert(not pcall(function()
		part:SetAttribute("Bad", part)
	end), "an Instance attribute should be refused")
	assert(not pcall(function()
		part:SetAttribute("has space", 1)
	end), "an attribute name with a space should be refused")
end

return cases
