-- PolicyGate (Nov 4): paid-random-items regional compliance (create.roblox.com/docs/production/monetization/paid-random-items).
-- Tags each player with PaidRandomRestricted from PolicyService; the shop blocks paid random-item purchases for
-- restricted users (rolls, the Robux cash that buys rolls, and paid luck boosts - "probability modifier items").
-- Restricted users keep the free earnable roll path (starter/daily/codes/invites/in-game grants).
-- Failure handling: fail CLOSED (treated as restricted, purchases blocked) but bounded-retry while the player is
-- in game; PaidRandomCheckFailed distinguishes "lookup unavailable" from a real regional restriction so the UI
-- can say "try again" instead of "not available in your region".
local PolicyService = game:GetService("PolicyService")
local Players = game:GetService("Players")

local RETRY_DELAYS = { 10, 30, 60, 120 }

local function tag(player)
	local attempt = 0
	while player.Parent == Players do
		local ok, info = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(player)
		end)
		if ok and type(info) == "table" and info.ArePaidRandomItemsRestricted ~= nil then
			player:SetAttribute("PaidRandomRestricted", info.ArePaidRandomItemsRestricted == true)
			player:SetAttribute("PaidRandomCheckFailed", false)
			return
		end
		player:SetAttribute("PaidRandomRestricted", true)
		player:SetAttribute("PaidRandomCheckFailed", true)
		attempt += 1
		local delay = RETRY_DELAYS[attempt]
		if not delay then return end -- bounded: stay fail-closed after retries
		task.wait(delay)
	end
end

Players.PlayerAdded:Connect(function(player)
	task.spawn(tag, player)
end)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(tag, player)
end
