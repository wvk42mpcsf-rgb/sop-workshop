--!strict
-- Shop rules, pure so Lune can test them (MonetizationService does the Roblox calls):
--   canPrompt       a purchase prompt only for a real (non-zero) id, not already owned, never mid-fight
--   processReceipt  idempotent developer-product grants: one grant per PurchaseId, recorded on the profile,
--                   and "Granted" only once the profile save that holds the receipt is confirmed (R125)
--   cosmeticAllowed which cosmetic choices a player's passes allow (first choice of each slot is free)
local Monetization = require("../Data/Monetization")

local Shop = {}

export type Decision = "Granted" | "NotProcessedYet"
export type Receipt = { PurchaseId: string, ProductId: number, PlayerId: number }
export type ShopData = { Skins: { [string]: boolean }, Receipts: { [string]: number } }

-- R125: the profile keeps only the newest receipts, oldest evicted first, so Receipts never grows toward the
-- 4 MB profile limit. Roblox only re-delivers a receipt until it is acknowledged (PurchaseGranted), and only
-- recent unacknowledged ones, so an id this far back can't come again.
Shop.MAX_RECEIPTS = 50

function Shop.isPassKey(key: string): boolean
	return (Monetization.Passes :: any)[key] ~= nil
end

-- `inFight` comes from the server's own combat lock (HeroService.inCombat), never from the client.
function Shop.canPromptWith(pass: Monetization.Pass?, owned: boolean, inFight: boolean): (boolean, string?)
	if not pass then
		return false, "unknown"
	end
	-- R125 (from the drop's stricter gate): NaN, infinity and fractions are refused too.
	local id = pass.id
	if type(id) ~= "number" or id ~= id or id <= 0 or id >= 2 ^ 53 or id % 1 ~= 0 then
		return false, "placeholder" -- not created on Roblox yet: never prompt
	end
	if owned then
		return false, "owned"
	end
	if inFight then
		return false, "in_fight" -- no purchase prompts during fights
	end
	return true, nil
end

function Shop.canPrompt(key: string, owned: { [string]: boolean }, inFight: boolean): (boolean, string?)
	local pass = (Monetization.Passes :: any)[key] :: Monetization.Pass?
	return Shop.canPromptWith(pass, owned[key] == true, inFight)
end

-- Keeps the newest MAX_RECEIPTS receipts (oldest evicted first). `keep` (the receipt being processed) is never
-- evicted, even on a timestamp tie, so its own save always holds it.
function Shop.trimReceipts(receipts: { [string]: number }, keep: string?)
	local list = {}
	for id, at in receipts do
		if id ~= keep then
			table.insert(list, { id = id, at = at })
		end
	end
	local room = Shop.MAX_RECEIPTS - (if keep and receipts[keep] ~= nil then 1 else 0)
	if #list <= room then
		return
	end
	table.sort(list, function(a, b)
		if a.at ~= b.at then
			return a.at < b.at
		end
		return a.id < b.id
	end)
	for index = 1, #list - room do
		receipts[list[index].id] = nil
	end
end

export type Recorded = "Recorded" | "Duplicate" | "NotProcessedYet"

-- Records a skin product receipt on the profile data (in memory): grants the skin and the PurchaseId once.
-- "Duplicate" for a PurchaseId already recorded (checked before the catalog, so it stays idempotent even if
-- the product is later removed); "NotProcessedYet" for no profile, a bad id or an unknown product.
function Shop.recordReceipt(
	data: ShopData?,
	receipt: Receipt,
	now: number,
	catalog: { [number]: Monetization.SkinProduct }
): Recorded
	if not data or type(receipt.PurchaseId) ~= "string" or receipt.PurchaseId == "" then
		return "NotProcessedYet"
	end
	if data.Receipts[receipt.PurchaseId] ~= nil then
		return "Duplicate"
	end
	local product = catalog[receipt.ProductId]
	if not product then
		return "NotProcessedYet"
	end
	-- Strictly increasing stamps keep "oldest first" exact when several land in one second.
	local stamp = now
	for _, at in data.Receipts do
		if at >= stamp then
			stamp = at + 1e-3
		end
	end
	data.Skins[product.skinId] = true
	data.Receipts[receipt.PurchaseId] = stamp
	Shop.trimReceipts(data.Receipts, receipt.PurchaseId)
	return "Recorded"
end

-- The whole ProcessReceipt decision. `confirmSaved(purchaseId)` forces a profile save and returns true only
-- once a save that contains that PurchaseId has completed. Until then the answer is "NotProcessedYet", so
-- Roblox retries; the retry finds the receipt already recorded ("Duplicate"), grants nothing more, and only
-- needs the save. Unloaded profiles and unknown products are never granted.
function Shop.processReceipt(
	data: ShopData?,
	receipt: Receipt,
	now: number,
	catalog: { [number]: Monetization.SkinProduct },
	confirmSaved: (purchaseId: string) -> boolean
): Decision
	if Shop.recordReceipt(data, receipt, now, catalog) == "NotProcessedYet" then
		return "NotProcessedYet"
	end
	return if confirmSaved(receipt.PurchaseId) then "Granted" else "NotProcessedYet"
end

function Shop.passFor(slot: Monetization.CosmeticSlot): Monetization.PassKey?
	for key, pass in (Monetization.Passes :: any) :: { [string]: Monetization.Pass } do
		if table.find(pass.unlocks, slot) then
			return key :: any
		end
	end
	return nil
end

function Shop.cosmeticAllowed(slot: string, choice: string, owned: { [string]: boolean }): boolean
	local choices = (Monetization.Choices :: any)[slot] :: { string }?
	if not choices then
		return false
	end
	local index = table.find(choices, choice)
	if not index then
		return false
	end
	if index == 1 then
		return true
	end
	local pass = Shop.passFor(slot :: Monetization.CosmeticSlot)
	return pass ~= nil and owned[pass] == true
end

-- The live entry point: the real product catalog from Data/Monetization.
return table.freeze(Shop)
