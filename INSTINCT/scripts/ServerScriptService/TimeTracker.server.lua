-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: ServerScriptService.TimeTracker (Script). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

local Players = game:GetService("Players")

local function startTracking(player)
	task.spawn(function()
		while player and player.Parent do
			local cur = player:GetAttribute("GameTime") or 0
			player:SetAttribute("GameTime", cur + 1)
			task.wait(1)
		end
	end)
end

for _, player in ipairs(Players:GetPlayers()) do
	startTracking(player)
end
Players.PlayerAdded:Connect(function(player)
	startTracking(player)
end)
