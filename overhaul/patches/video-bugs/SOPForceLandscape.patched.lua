-- SOPForceLandscape (LocalScript in ReplicatedFirst), added Nov 10 2026.
-- the owner: "whenever a player joins on phone or iPad and is in portrait, AUTOMATICALLY switch them straight away to landscape".
-- PATCHED Dec 12 2026 (owner, same day: "I want it to rotate for real"): the lock is now OFF unless the
-- ForceLandscape switch explicitly says true. Default is Sensor, so the game rotates with the phone like any
-- other app: upright when held upright, landscape when turned sideways. The old landscape lock is one switch
-- flip away (ReplicatedStorage.ForceLandscape = true). Patch scope: wanted() default only; nothing else moved.
-- SWITCH: ReplicatedStorage.ForceLandscape (BoolValue). true = landscape lock. false/absent = free rotation (Sensor).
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
	return false -- PATCHED Dec 12: no switch = rotate for real (Sensor), not a landscape lock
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
