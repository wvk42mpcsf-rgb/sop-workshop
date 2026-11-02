--!strict
-- Pure helpers are kept separate so placeholder and receipt behavior can be tested without Roblox services.
local MonetizationLogic = {}

export type SkinData = {
	Skins: { [string]: boolean },
	Receipts: { [string]: boolean },
}

function MonetizationLogic.promptIfAvailable(id: number, alreadyOwned: boolean, prompt: (number) -> ()) : boolean
	if type(id) ~= "number" or id ~= id or id <= 0 or id % 1 ~= 0 or alreadyOwned then
		return false
	end
	prompt(id)
	return true
end

function MonetizationLogic.grantSkinReceipt(data: SkinData, purchaseId: string, skinId: string): boolean
	if purchaseId == "" or skinId == "" then
		return false
	end
	if data.Receipts[purchaseId] then
		return false
	end
	-- Mutations are synchronous and happen before the caller acknowledges the receipt.
	data.Skins[skinId] = true
	data.Receipts[purchaseId] = true
	return true
end

return table.freeze(MonetizationLogic)
