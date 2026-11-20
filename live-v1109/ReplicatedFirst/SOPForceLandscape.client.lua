-- SOPForceLandscape (LocalScript in ReplicatedFirst), added Nov 10 2026.
-- the owner: "whenever a player joins on phone or iPad and is in portrait, AUTOMATICALLY switch them straight away to landscape".
-- Phones/tablets are held in landscape: LandscapeSensor = both landscape sides, never portrait.
-- StarterGui.ScreenOrientation is LandscapeSensor too, so it already applies at join; this script re-applies it on the
-- PlayerGui at once and puts it back if anything changes it later.
-- SWITCH: ReplicatedStorage.ForceLandscape (BoolValue). true = landscape lock. false = the old free rotation (Sensor).
-- PC and console: nothing happens (no touch screen).
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LANDSCAPE = Enum.ScreenOrientation.LandscapeSensor
local FREE = Enum.ScreenOrientation.Sensor

if not UserInputService.TouchEnabled then return end

local player = Players.LocalPlayer
local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 30)
if not playerGui then return end

local switch = ReplicatedStorage:FindFirstChild("ForceLandscape")

local function wanted()
	if switch and switch:IsA("BoolValue") then return switch.Value end
	return true -- the switch has not arrived yet: StarterGui already says landscape
end

local function apply()
	local target = if wanted() then LANDSCAPE else FREE
	pcall(function()
		if playerGui.ScreenOrientation ~= target then playerGui.ScreenOrientation = target end
	end)
end

apply()

pcall(function()
	playerGui:GetPropertyChangedSignal("ScreenOrientation"):Connect(function()
		if wanted() then apply() end
	end)
end)

local function hookSwitch(s)
	switch = s
	s.Changed:Connect(apply)
	apply()
end

if switch then
	hookSwitch(switch)
else
	task.spawn(function()
		local s = ReplicatedStorage:WaitForChild("ForceLandscape", 60)
		if s then hookSwitch(s) end
	end)
end

player.CharacterAdded:Connect(function()
	if wanted() then apply() end
end)
