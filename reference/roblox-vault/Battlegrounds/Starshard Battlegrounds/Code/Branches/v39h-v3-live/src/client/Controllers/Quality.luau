--!strict
-- Picks this device's graphics tier (Shared/Logic/GraphicsTier) and lets VFX ask for their budget.
-- Re-evaluates when the player changes their graphics level or the screen size changes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local LightingLook = require(ReplicatedStorage.Shared.Visual.LightingLook)
local GraphicsTier = require(ReplicatedStorage.Shared.Logic.GraphicsTier)

local Quality = {}

local current: GraphicsTier.Tier = "High"
local listeners: { () -> () } = {}

local function recompute()
	local camera = workspace.CurrentCamera
	local saved: number? = nil
	local ok, level = pcall(function()
		local settings = UserSettings():GetService("UserGameSettings")
		return settings.SavedQualityLevel
	end)
	if ok and level ~= Enum.SavedQualitySetting.Automatic then
		saved = level.Value
	end
	local nextTier: GraphicsTier.Tier =
		GraphicsTier.pick(saved, UserInputService.TouchEnabled, if camera then camera.ViewportSize.Y else 720)
	local changed = nextTier ~= current
	if changed then
		current = nextTier
		for _, fn in listeners do
			task.spawn(fn)
		end
	end
end

function Quality.tier(): GraphicsTier.Tier
	return current
end

function Quality.budget(): GraphicsTier.Budget
	return GraphicsTier.budget[current]
end

function Quality.onChanged(fn: () -> ())
	table.insert(listeners, fn)
end

function Quality.start()
	recompute()
	pcall(function()
		local settings = UserSettings():GetService("UserGameSettings")
		settings:GetPropertyChangedSignal("SavedQualityLevel"):Connect(recompute)
	end)
	local camera = workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(recompute)
	end
	-- The Bloom from WorldService (Config.Lighting.Bloom, v0.14 golden storm) is softened on low tiers so hits and
	-- the sun glow stay readable on small screens.
	-- graphics-r1: the base intensity follows the look the server applied (Lighting attribute "LookVariant").
	local lighting = game:GetService("Lighting")
	local function baseBloom(): number
		local variant = lighting:GetAttribute("LookVariant")
		local name = if type(variant) == "string" then variant else Config.LightingVariant
		local look = LightingLook.resolve(Config.Lighting, Config.LightingVariants, name) :: any
		return look.Bloom.Intensity
	end
	local function soften()
		local bloom = lighting:FindFirstChild("NexusBloom")
		if bloom and bloom:IsA("BloomEffect") then
			bloom.Intensity = baseBloom() * Quality.budget().bloomScale
		end
	end
	Quality.onChanged(soften)
	lighting:GetAttributeChangedSignal("LookVariant"):Connect(soften)
	task.defer(function()
		lighting:WaitForChild("NexusBloom", 10)
		soften()
	end)
end

return Quality
