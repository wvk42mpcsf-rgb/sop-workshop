--!strict
-- Game passes and developer products (Monetization Plan, R047). Fair and kid-safe by construction:
--   * Passes are checked with UserOwnsGamePassAsync (wrapped in pcall; a failed check means "not owned for
--     now" and is retried on the next join or purchase). Placeholder ids (0) are skipped entirely.
--   * Purchase prompts happen ONLY from the player's own Shop click (Net.ShopBuy), validated and rate-limited,
--     never mid-fight and never automatically. See Shared/Logic/Shop.canPrompt.
--   * ProcessReceipt is idempotent: each PurchaseId grants once and is recorded on the profile (Receipts), with
--     skins saved to profile Skins. An unloaded profile returns NotProcessedYet so Roblox retries.
--   * R125: PurchaseGranted only after a COMPLETED profile save holds the receipt (DataService.confirmSaved);
--     a failed or slow save answers NotProcessedYet and the retry grants nothing twice. Receipts keeps the
--     newest 50 (Shop.MAX_RECEIPTS).
--   * R125 (from Lead Dev's Codex drop): a server-side PromptGamePassPurchaseFinished marks the pass owned at once
--     (UserOwnsGamePassAsync can answer from a stale cache right after a purchase); ownership found in a
--     session is never downgraded by a later failed or stale check.
--   * Passes only unlock cosmetic choices (Aura style, KO effect). They are applied as character attributes
--     the clients read for VFX; combat code never reads passes (tests/Shop.spec.luau enforces it).
-- Nothing here creates passes or products on Roblox; real ids go in Shared/Data/Monetization.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local DataService = require(script.Parent.DataService)
local HeroService = require(script.Parent.HeroService)
local Monetization = require(ReplicatedStorage.Shared.Data.Monetization)
local Net = require(ServerScriptService.Server.Net)
local RateLimiter = require(ReplicatedStorage.Shared.Logic.RateLimiter)
local Registry = require(script.Parent.Parent.Combat.Registry)
local Shop = require(ReplicatedStorage.Shared.Logic.Shop)

local MonetizationService = {}

local owned: { [Player]: { [string]: boolean } } = {}
local buckets: { [Player]: RateLimiter.Bucket } = {}

function MonetizationService.owns(player: Player, key: Monetization.PassKey): boolean
	local set = owned[player]
	return set ~= nil and set[key] == true
end

local function ownedSet(player: Player): { [string]: boolean }
	return owned[player] or {}
end

-- The chosen cosmetic if the player may use it, else the free default.
local function effective(player: Player, slot: Monetization.CosmeticSlot): string
	local data = DataService.get(player)
	local choice = if data then data.Cosmetics[slot] else nil
	if choice and Shop.cosmeticAllowed(slot, choice, ownedSet(player)) then
		return choice
	end
	return ((Monetization.Choices :: any)[slot] :: { string })[1]
end

local function applyCosmetics(player: Player)
	local character = player.Character
	if character then
		character:SetAttribute("AuraStyle", effective(player, "Aura"))
		character:SetAttribute("KoEffect", effective(player, "KoEffect"))
	end
end

local function sendShop(player: Player)
	local passes = {}
	for key, has in ownedSet(player) do
		if has then
			table.insert(passes, key)
		end
	end
	table.sort(passes)
	local skins = {}
	local data = DataService.get(player)
	if data then
		for id in data.Skins do
			if #skins < 64 then
				table.insert(skins, string.sub(id, 1, 32))
			end
		end
	end
	table.sort(skins)
	Net.Shop.Fire(player, {
		Passes = passes,
		Skins = skins,
		Aura = effective(player, "Aura"),
		KoEffect = effective(player, "KoEffect"),
	})
end

local function checkPasses(player: Player)
	local result: { [string]: boolean } = {}
	for key, pass in Monetization.Passes do
		if pass.id > 0 then
			local ok, has = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.id)
			end)
			result[key] = ok and has == true
		end
	end
	if player.Parent == Players then
		-- Never downgrade within a session (an outage or Roblox's ownership cache must not take a pass away).
		for key, has in ownedSet(player) do
			if has then
				result[key] = true
			end
		end
		owned[player] = result
		player:SetAttribute("Supporter", result.Supporter == true) -- lobby title only
		applyCosmetics(player)
		sendShop(player)
	end
end

local function onShopBuy(player: Player, kind: number, key: string)
	local bucket = buckets[player]
	if not bucket or not RateLimiter.take(bucket, os.clock()) then
		return
	end
	if kind ~= 0 or type(key) ~= "string" or not Shop.isPassKey(key) then
		return -- only game passes are sold from the Shop for now (skins arrive with plan item 5)
	end
	local fighter = Registry.fromPlayer(player)
	local inFight = fighter ~= nil and not fighter.state.ko and HeroService.inCombat(fighter)
	local ok, reason = Shop.canPrompt(key, ownedSet(player), inFight)
	if not ok then
		local text = if reason == "placeholder"
			then "That item isn't on sale yet."
			elseif reason == "owned" then "You already own that!"
			elseif reason == "in_fight" then "Finish the fight first, then visit the Shop."
			else "Can't buy that."
		Net.Notice.Fire(player, { Text = text, Kind = 1 })
		return
	end
	local pass = (Monetization.Passes :: any)[key] :: Monetization.Pass
	pcall(function()
		MarketplaceService:PromptGamePassPurchase(player, pass.id)
	end)
end

local function onSetCosmetic(player: Player, slot: string, choice: string)
	local bucket = buckets[player]
	if not bucket or not RateLimiter.take(bucket, os.clock()) then
		return
	end
	local data = DataService.get(player)
	if not data or (slot ~= "Aura" and slot ~= "KoEffect") then
		return
	end
	if not Shop.cosmeticAllowed(slot, choice, ownedSet(player)) then
		Net.Notice.Fire(player, { Text = "That style needs its pass from the Shop.", Kind = 1 })
		return
	end
	if slot == "Aura" then
		data.Cosmetics.Aura = choice
	else
		data.Cosmetics.KoEffect = choice
	end
	applyCosmetics(player)
	sendShop(player)
end

local function processReceipt(receipt: any): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local data = if player then DataService.get(player) else nil
	local purchaseId = tostring(receipt.PurchaseId)
	local decision = Shop.processReceipt(
		data,
		{
			PurchaseId = purchaseId,
			ProductId = tonumber(receipt.ProductId) or 0,
			PlayerId = tonumber(receipt.PlayerId) or 0,
		},
		os.time(),
		Monetization.SkinProducts,
		function(id: string): boolean
			if not player then
				return false
			end
			if player.Parent == Players then
				sendShop(player) -- show the skin now; Roblox only hears "granted" once it is saved
			end
			return DataService.confirmSaved(player, function(saved: any): boolean
				return type(saved.Receipts) == "table" and saved.Receipts[id] ~= nil
			end, Config.Data.ReceiptSaveTimeout)
		end
	)
	if decision == "Granted" then
		if player then
			sendShop(player)
		end
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

function MonetizationService.start()
	MarketplaceService.ProcessReceipt = processReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, passId: number, bought: boolean)
		if not bought or type(passId) ~= "number" or passId <= 0 then
			return
		end
		-- This event fires on the server from Roblox, so it is trusted for a configured pass id. Only for a
		-- loaded player still in the game (no table re-created for someone who left).
		local set = owned[player]
		if set == nil or player.Parent ~= Players then
			return
		end
		for key, pass in Monetization.Passes do
			if pass.id > 0 and pass.id == passId then
				set[key] = true
			end
		end
		player:SetAttribute("Supporter", set.Supporter == true)
		applyCosmetics(player)
		sendShop(player)
		task.spawn(checkPasses, player) -- refresh the rest of the cache (never downgrades)
	end)
	DataService.loaded:Connect(function(player: Player)
		buckets[player] = RateLimiter.new(Config.Rate.ShopBurst, Config.Rate.ShopPerSecond, os.clock())
		task.spawn(checkPasses, player)
		player.CharacterAdded:Connect(function()
			task.defer(applyCosmetics, player)
		end)
	end)
	Net.ShopBuy.On(function(player, data)
		onShopBuy(player, data.Kind, data.Key)
	end)
	Net.SetCosmetic.On(function(player, data)
		onSetCosmetic(player, data.Slot, data.Choice)
	end)
	Players.PlayerRemoving:Connect(function(player)
		owned[player] = nil
		buckets[player] = nil
	end)
end

return MonetizationService
