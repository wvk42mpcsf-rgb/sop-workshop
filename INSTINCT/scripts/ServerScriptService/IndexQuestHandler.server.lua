-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v635, 2026-11-02.
-- Instance: ServerScriptService.IndexQuestHandler (Script). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- IndexQuestHandler v1 (Instinct, Oct 31 2026): server side of the Index quest tracks (ReplicatedStorage.IndexQuests).
-- Client fires ClaimIndexQuest(trackId). The server checks the track, the next tier, and the player's real stat, marks the tier
-- FIRST (so a double fire cannot double grant), then pays Cash (coins) or Rolls. Claimed tiers are the IndexMilestone_Q_<id>
-- attributes, which DataManager already saves. No DataStore code here. Old IndexMilestoneHandler is untouched.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Catalog = require(ReplicatedStorage:WaitForChild("BlessingCatalog", 10))
local Q = require(ReplicatedStorage:WaitForChild("IndexQuests", 10))
local InventoryManager = require(ServerScriptService:WaitForChild("InventoryManager", 10))
local ServerUtil = require(ServerScriptService:WaitForChild("ServerUtil", 10))
local AntiCheat = require(ServerScriptService:WaitForChild("AntiCheat", 10))

local remote = ReplicatedStorage:FindFirstChild("ClaimIndexQuest")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "ClaimIndexQuest"
	remote.Parent = ReplicatedStorage
end

local function ownedCount(player)
	local ok, kits = pcall(function() return InventoryManager:getKits(player) end)
	if not ok or type(kits) ~= "table" then return 0 end
	local n = 0
	for _, b in ipairs(Catalog.List) do
		if kits[b.name] then n += 1 end
	end
	return n
end

local busy = {}
remote.OnServerEvent:Connect(function(player, id)
	if type(id) ~= "string" or #id > 20 then return end
	local t = Q.ById[id]
	if not t then return end
	if player:GetAttribute("DataLoaded") ~= true then return end
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "ClaimIndexQuest", 6, 2) then return end
	if busy[player] then return end
	busy[player] = true
	local ok, err = pcall(function()
		local tier = Q.tier(player, id)
		if tier >= #t.goals then return end
		local goal = t.goals[tier + 1]
		local have = Q.statValue(player, t, t.stat == "blessings" and ownedCount(player) or nil)
		if have < goal then return end
		local rw = t.rewards[tier + 1]
		player:SetAttribute(Q.attr(id), tier + 1) -- mark FIRST
		if rw.kind == "cash" then
			ServerUtil:addCoins(player, rw.amount)
		elseif rw.kind == "rolls" then
			ServerUtil:addAttribute(player, "Rolls", rw.amount, 0)
		end
		remote:FireClient(player, "Granted", id, tier + 1, Q.rewardText(rw))
	end)
	busy[player] = nil
	if not ok then warn("[IndexQuestHandler] " .. tostring(err)) end
end)

Players.PlayerRemoving:Connect(function(p) busy[p] = nil end)
print("[IndexQuestHandler] Ready")
