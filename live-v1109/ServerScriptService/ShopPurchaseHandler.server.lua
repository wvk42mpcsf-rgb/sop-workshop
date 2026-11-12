local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")

local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local ServerUtil = require(SSS:WaitForChild("ServerUtil", 5))
local ShopCatalog = require(SSS:WaitForChild("ShopCatalog", 5))
local ShopConfig = require(RS:WaitForChild("ShopConfig", 5))

local remote = RS:FindFirstChild("ShopPurchase")
if not remote then return end

remote.OnServerEvent:Connect(function(player, itemId, qtyRaw)
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "ShopPurchase", 3, 2) then return end
	if type(itemId) ~= "string" then return end

	-- Custom rolls (Nov 4 2026): player-chosen quantity. Server-authoritative: the quantity is validated here and
	-- the cost is recomputed from ShopConfig.customRollsCost (never trusted from the client). Same paid-random gate
	-- as catalog rolls (cash is Robux-purchasable). No charge on any decline.
	if itemId == "RollsCustom" then
		if player:GetAttribute("PaidRandomRestricted") == true then
			remote:FireClient(player, player:GetAttribute("PaidRandomCheckFailed") == true and "CheckFailed" or "Restricted")
			return
		end
		local qty = tonumber(qtyRaw)
		if not qty or qty ~= qty or qty == math.huge or qty == -math.huge then return end
		qty = math.floor(qty)
		if qty < 1 or qty > (ShopConfig.CUSTOM_ROLLS_MAX or 10000) then return end
		local cost = ShopConfig.customRollsCost(qty)
		if (ServerUtil:getCoins(player) or 0) < cost then
			remote:FireClient(player, "InsufficientFunds")
			return
		end
		ServerUtil:addCoins(player, -cost)
		ServerUtil:addAttribute(player, "Rolls", qty, 0)
		remote:FireClient(player, "PurchaseSuccess", itemId, tostring(qty) .. " Rolls")
		return
	end

	local item = ShopCatalog:getItem(itemId)
	if not item then return end
	-- v60 (the owner OK'd, Oct 10): the 4 Robux passes (VIP, 2X Coins, Super Luck, Fast Roll) are NEVER sold for coins.
	-- They come only from a real Robux purchase / ownership check (LeaderboardManager + DataManager). No charge, no grant.
	if item.type == "pass" then return end
	-- v58: never charge again for a pass the player already owns
	if item.type == "pass" and player:GetAttribute("Pass_" .. tostring(item.pass)) == true then return end

	-- paid-random-items policy: PolicyGate-tagged restricted players can't buy rolls with cash (cash is
	-- Robux-purchasable, so cash rolls are a paid random item for them). Free earnable rolls stay open.
	-- No charge on this decline.
	if item.type == "rolls" and player:GetAttribute("PaidRandomRestricted") == true then
		remote:FireClient(player, player:GetAttribute("PaidRandomCheckFailed") == true and "CheckFailed" or "Restricted")
		return
	end

	local coins = ServerUtil:getCoins(player)
	if coins < item.price then
		remote:FireClient(player, "InsufficientFunds")
		return
	end

	ServerUtil:addCoins(player, -item.price)

	if item.type == "rolls" then
		ServerUtil:addAttribute(player, "Rolls", item.amount, 0)
	elseif item.type == "coins" then
		ServerUtil:addCoins(player, item.amount)
	elseif item.type == "pass" then
		player:SetAttribute("Pass_" .. item.pass, true)
	end

	remote:FireClient(player, "PurchaseSuccess", itemId, item.name)
end)
