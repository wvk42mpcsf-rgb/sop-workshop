--!strict
-- v26 phone framing, server half. Player.DevCameraOcclusionMode can only be written by the server, so the client's
-- CameraFollow sends SetCameraFraming(true) in phone landscape (Invisicam: walls fade instead of pulling the camera
-- into the hero's head, Lead Dev's v23 shot 08) and false when it leaves. Cosmetic and own-camera only; the place
-- default (StarterPlayer.DevCameraOcclusionMode) is restored on false.
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")
local StarterPlayer = game:GetService("StarterPlayer")

local Net = require(ServerScriptService.Server.Net)

local CameraService = {}

function CameraService.modeFor(invisicam: boolean, default: Enum.DevCameraOcclusionMode): Enum.DevCameraOcclusionMode
	return if invisicam then Enum.DevCameraOcclusionMode.Invisicam else default
end

function CameraService.start()
	Net.SetCameraFraming.On(function(player: Player, invisicam: boolean)
		if typeof(invisicam) ~= "boolean" or player.Parent ~= Players then
			return
		end
		local mode = CameraService.modeFor(invisicam, StarterPlayer.DevCameraOcclusionMode)
		if player.DevCameraOcclusionMode ~= mode then
			player.DevCameraOcclusionMode = mode
		end
	end)
end

return CameraService
