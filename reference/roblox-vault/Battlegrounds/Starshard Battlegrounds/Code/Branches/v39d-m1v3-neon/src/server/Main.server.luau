--!strict
-- Server entry point: build the world, then start services in dependency order.
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local CameraService = require(script.Parent.Services.CameraService)
local CombatService = require(script.Parent.Services.CombatService)
local DataService = require(script.Parent.Services.DataService)
local DummyService = require(script.Parent.Services.DummyService)
local HeroService = require(script.Parent.Services.HeroService)
local MonetizationService = require(script.Parent.Services.MonetizationService)
local SettingsSave = require(script.Parent.Services.SettingsSave)
local WorldService = require(script.Parent.Services.WorldService)

-- R133: each service starts in its own protected call, so one failure can't stop the rest (v11's WorldService
-- crash left the game with no data, combat, heroes or dummies). A failure is a loud red error in the Output
-- and is recorded on this script: attributes Started_<Service> (true/false), BootError_<Service>, BootOk.
local bootOk = true
local function start(name: string, service: { start: () -> () })
	local ok, err = xpcall(function(): string?
		service.start()
		return nil
	end, function(problem: any): string
		return debug.traceback(tostring(problem), 2)
	end)
	script:SetAttribute(`Started_{name}`, ok)
	if not ok then
		bootOk = false
		local message = string.sub(tostring(err), 1, 1000)
		script:SetAttribute(`BootError_{name}`, message)
		task.spawn(error, `[Boot] {name}.start() FAILED, the other services keep starting:\n{message}`, 0)
	end
end

start("WorldService", WorldService)
start("DataService", DataService)
start("SettingsSave", SettingsSave) -- roblox-dev/progress-save: settings + tutorial flag (SaveConfig.Enabled)
require(script.Parent.Net).SaveSettings.On(SettingsSave.receiveFlat) -- roblox-dev/progress-save
start("CombatService", CombatService)
start("HeroService", HeroService)
start("MonetizationService", MonetizationService)
start("DummyService", DummyService)
start("CameraService", CameraService)
script:SetAttribute("BootOk", bootOk)

-- v39d (codex/v39d-m1v3-neon): ReplicatedStorage.StudioAnims holds the NOT-uploaded M1 set v3 for a Studio-only
-- side-by-side (the client review toggle); a live server removes it before anyone joins, so it never replicates.
if not RunService:IsStudio() then
	local studioAnims = game:GetService("ReplicatedStorage"):FindFirstChild("StudioAnims")
	if studioAnims then
		studioAnims:Destroy()
	end
end

-- A prompt at the foot of the Starshard Spire plays the Sovereign Null arrival preview (client-only VFX,
-- Client/Vfx/Auras.bossIntro). The raid itself is not in v0.1.
local anchor = Instance.new("Part")
anchor.Name = "RaidPreviewAnchor"
anchor.Anchored = true
anchor.CanCollide = false
anchor.CanQuery = false
anchor.Transparency = 1
anchor.Size = Vector3.new(2, 2, 2)
anchor.Position = Vector3.new(0, 4, 16)
anchor.Parent = workspace
local prompt = Instance.new("ProximityPrompt")
prompt.Name = "RaidPreview"
prompt.ActionText = "Preview the raid boss"
prompt.ObjectText = "Sovereign Null"
prompt.HoldDuration = 0.3
prompt.MaxActivationDistance = 12
prompt.RequiresLineOfSight = false
prompt.Parent = anchor
ProximityPromptService.MaxPromptsVisible = 2

-- R133, Studio only: a server-side BindableFunction for playtest tools. From the Studio command bar in the
-- Server view: game.ServerStorage.StarshardDev.PlaceFighter:Invoke(game.Players.<Name>, CFrame.new(x, y, z))
-- moves that player's fighter AND resets its movement guard. A raw PivotTo looks like a client teleport, so the
-- server keeps attacking from the old spot and puts the character back. Never created in a live server.
if RunService:IsStudio() then
	local Registry = require(script.Parent.Combat.Registry)
	local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
	local folder = Instance.new("Folder")
	folder.Name = "StarshardDev"
	local place = Instance.new("BindableFunction")
	place.Name = "PlaceFighter"
	place.OnInvoke = function(player: Player, cframe: CFrame): boolean
		local fighter = Registry.fromPlayer(player)
		if not fighter or typeof(cframe) ~= "CFrame" then
			return false
		end
		CombatService.placeFighter(fighter, cframe)
		return true
	end
	place.Parent = folder
	-- ui-roster-combined, Studio only (same gate): set a player's Surge meter directly for screenshots and UI checks:
	--   game.ServerStorage.StarshardDev.SetSurge:Invoke(game.Players.<Name>, 100)  -- full meter -> SURGE READY
	-- Clamped to 0..Config.Surge.Max; the player still activates Surge the normal way (key G / tap the bar).
	local setSurge = Instance.new("BindableFunction")
	setSurge.Name = "SetSurge"
	setSurge.OnInvoke = function(player: Player, value: number): boolean
		local fighter = Registry.fromPlayer(player)
		if not fighter or type(value) ~= "number" or value ~= value then
			return false
		end
		fighter.state.surge = math.clamp(value, 0, Config.Surge.Max)
		return true
	end
	setSurge.Parent = folder
	-- graphics-r1, Studio only (same gate): preview a lighting look in-session for A/B shots:
	--   game.ServerStorage.StarshardDev.SetLightingVariant:Invoke("v3_1")  -- or "v3"
	-- Only names in Config.LightingVariants (plus "v3") are accepted. Shipping a look is Config.LightingVariant.
	local setLook = Instance.new("BindableFunction")
	setLook.Name = "SetLightingVariant"
	setLook.OnInvoke = function(name: string): boolean
		if name ~= "v3" and (type(name) ~= "string" or (Config.LightingVariants :: any)[name] == nil) then
			return false
		end
		WorldService.applyLighting(name)
		return true
	end
	setLook.Parent = folder
	folder.Parent = ServerStorage
end
