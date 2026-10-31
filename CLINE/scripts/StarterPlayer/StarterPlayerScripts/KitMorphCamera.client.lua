-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterPlayer.StarterPlayerScripts.KitMorphCamera (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- KitMorphCamera — re-points the camera when the server swaps our character into a kit morph.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local cam = workspace.CurrentCamera
local event = ReplicatedStorage:WaitForChild("KitMorphCamera", 10)
if not event then return end

event.OnClientEvent:Connect(function(newChar)
	if not newChar then return end
	local hum = newChar:WaitForChild("Humanoid", 5)
	if hum then
		cam.CameraSubject = hum
	end
end)
