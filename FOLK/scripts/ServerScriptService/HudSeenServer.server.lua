-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: ServerScriptService.HudSeenServer (Script). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- HudSeenServer (Tab, v250, Oct 14 2026): remembers what a player has LOOKED AT, so the lobby HUD's "!" on Blessings / Items
-- survives a rejoin. The client only says WHICH panel it opened ("blessings" | "items"); the server writes the snapshot from its
-- OWN data (InventoryManager kits / Potion_<id> attributes), never from anything the client sends. The snapshot lives in two
-- string attributes, HudSeenKits / HudSeenPotions, saved by DataManager as the optional keys hudSeenKits / hudSeenPotions.
-- Rollback: delete this script (the HUD falls back to its v249 per-session snapshot; the saved keys are simply ignored).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 10))
local InventoryManager = require(SSS:WaitForChild("InventoryManager", 10))

local remote = RS:FindFirstChild("HudSeen")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "HudSeen"
	remote.Parent = RS
end

local function kitsString(player)
	local names = {}
	local ok, kits = pcall(function() return InventoryManager:getKits(player) end)
	if ok and type(kits) == "table" then
		for k, v in pairs(kits) do
			local name = type(k) == "string" and k or (type(v) == "string" and v) or nil
			if name and not string.find(name, ",", 1, true) then table.insert(names, name) end
		end
	end
	table.sort(names)
	return string.sub(table.concat(names, ","), 1, 4000)
end

local function potionsString(player)
	local parts = {}
	for name, v in pairs(player:GetAttributes()) do
		if string.sub(name, 1, 7) == "Potion_" and type(v) == "number" then
			table.insert(parts, string.sub(name, 8) .. "=" .. tostring(math.max(0, math.floor(v))))
		end
	end
	table.sort(parts)
	return string.sub(table.concat(parts, ","), 1, 1000)
end

remote.OnServerEvent:Connect(function(player, which)
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "HudSeen", 8, 10) then return end
	if which == "blessings" then
		local s = kitsString(player)
		if player:GetAttribute("HudSeenKits") ~= s then player:SetAttribute("HudSeenKits", s) end
	elseif which == "items" then
		local s = potionsString(player)
		if player:GetAttribute("HudSeenPotions") ~= s then player:SetAttribute("HudSeenPotions", s) end
	end
end)
