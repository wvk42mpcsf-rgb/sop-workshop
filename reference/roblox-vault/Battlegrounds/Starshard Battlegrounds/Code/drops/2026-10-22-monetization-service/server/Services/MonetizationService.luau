--!strict
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Monetization = require(ReplicatedStorage.Shared.Data.Monetization)
local MonetizationLogic = require(ReplicatedStorage.Shared.Logic.MonetizationLogic)
local DataService = require(script.Parent.DataService)

local MonetizationService = {}
local ownedPasses: { [Player]: { [Monetization.PassKey]: boolean } } = {}
local started = false

local function publishPassAttribute(player: Player)
	local owned = ownedPasses[player] or {}
	local keys = {}
	for key, isOwned in owned do
		if isOwned then
			table.insert(keys, key)
		end
	end
	table.sort(keys)
	player:SetAttribute("Passes", table.concat(keys, ","))
end

local function refreshPasses(player: Player)
	local result: { [Monetization.PassKey]: boolean } = {}
	for key, pass in Monetization.Passes do
		if pass.id > 0 then
			local ok, hasPass = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.id)
			end)
			result[key] = ok and hasPass == true
		end
	end
	ownedPasses[player] = result
	if player.Parent == Players then
		publishPassAttribute(player)
	end
end

function MonetizationService.owns(player: Player, key: Monetization.PassKey): boolean
	return ownedPasses[player] ~= nil and ownedPasses[player][key] == true
end

-- Call only from a server-validated, explicit Shop action. Zero IDs can never prompt.
function MonetizationService.promptPass(player: Player, key: Monetization.PassKey): boolean
	local pass = Monetization.Passes[key]
	if pass == nil then
		return false
	end
	return MonetizationLogic.promptIfAvailable(pass.id, MonetizationService.owns(player, key), function(id)
		MarketplaceService:PromptGamePassPurchase(player, id)
	end)
end

-- Skin product prompts are opt-in and only available for configured, positive IDs.
function MonetizationService.promptSkin(player: Player, productId: number): boolean
	local product = Monetization.SkinProducts[productId]
	if product == nil or productId <= 0 then
		return false
	end
	local data = DataService.get(player)
	if data == nil or data.Skins[product.skinId] then
		return false
	end
	return MonetizationLogic.promptIfAvailable(productId, false, function(id)
		MarketplaceService:PromptProductPurchase(player, id)
	end)
end

local function processReceipt(receiptInfo)
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	local product = Monetization.SkinProducts[receiptInfo.ProductId]
	if player == nil or product == nil then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local data = DataService.get(player)
	if data == nil then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if data.Receipts[receiptInfo.PurchaseId] then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	if not MonetizationLogic.grantSkinReceipt(data, receiptInfo.PurchaseId, product.skinId) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	DataService.changed:Fire(player, data)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function MonetizationService.start()
	assert(not started, "MonetizationService.start called more than once")
	started = true
	MarketplaceService.ProcessReceipt = processReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if not purchased then
			return
		end
		for key, pass in Monetization.Passes do
			if pass.id > 0 and pass.id == passId then
				ownedPasses[player] = ownedPasses[player] or {}
				ownedPasses[player][key] = true
			end
		end
		publishPassAttribute(player)
	end)
	Players.PlayerAdded:Connect(function(player)
		task.spawn(refreshPasses, player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		ownedPasses[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(refreshPasses, player)
	end
end

return MonetizationService
