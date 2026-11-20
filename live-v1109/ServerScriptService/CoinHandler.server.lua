-- ===== COIN SYSTEM =====
-- Gives coins to players for eliminations and round wins

local Players = game:GetService("Players")
local SSS = game:GetService("ServerScriptService")
local PlayerEliminated = SSS:WaitForChild("PlayerEliminated", 30)
local ServerUtil = require(SSS:WaitForChild("ServerUtil", 5))

-- Create leaderstats for each player
Players.PlayerAdded:Connect(function(player)
	local leaderstats = player:FindFirstChild("leaderstats")
	if not leaderstats then
		leaderstats = Instance.new("Folder")
		leaderstats.Name = "leaderstats"
		leaderstats.Parent = player
	end
	if not leaderstats:FindFirstChild("Coins") then
		local coins = Instance.new("IntValue")
		coins.Name = "Coins"
		coins.Value = 0
		coins.Parent = leaderstats
	end
end)

-- Nov 10 economy (task c50d45ee, the owner 3:29 PM: "50 for a player KO, 50 for a bot too"): with ReplicatedStorage.EconomyNov10 on,
-- the KO cash (still 50, players and bots alike, same pass math) is paid only if the knocker's hit landed in the last
-- EconomyNov10.KO_WINDOW (15) seconds before the victim went out, and it shows on the results card's breakdown.
-- Off = exactly the old code below. The kill credit itself (kill feed, Eliminations, quest, BP XP) is not changed.
local KnockTag = nil
pcall(function() KnockTag = require(SSS:WaitForChild("KnockTag", 10)) end)
local Econ = nil
pcall(function() Econ = require(SSS:WaitForChild("EconomyNov10", 10)) end)

-- Listen for eliminations and reward knocker
if PlayerEliminated then
	PlayerEliminated.Event:Connect(function(targetPlayer, knockerPlayer, botModel)
		if knockerPlayer and knockerPlayer ~= targetPlayer and Econ and Econ.on() then
			local victim = targetPlayer or botModel
			local age = KnockTag and KnockTag.lastKnockAge and KnockTag:lastKnockAge(victim)
			if age ~= nil and age > Econ.KO_WINDOW then return end -- an old hit: no KO cash (unknown age = paid, as before)
			local reward = Econ.KO
			if knockerPlayer:GetAttribute("Pass_DoubleCoins") then reward *= 2 end
			if knockerPlayer:GetAttribute("Pass_VIPPass") then reward = math.floor(reward * 1.5) end
			if ServerUtil:addCoins(knockerPlayer, reward) then Econ.addPart(knockerPlayer, "KO", reward) end
			return
		end
		if knockerPlayer and knockerPlayer ~= targetPlayer then
			local reward = 50
			if knockerPlayer:GetAttribute("Pass_DoubleCoins") then reward *= 2 end
			if knockerPlayer:GetAttribute("Pass_VIPPass") then reward = math.floor(reward * 1.5) end
			ServerUtil:addCoins(knockerPlayer, reward)
		end
	end)
end
