-- Lead Dev's Codex MonetizationService drop (R125), its two unit specs ported to this repo's runner (the drop's
-- TestEZ-style describe/it/expect().to.equal does not run here) and pointed at the merged Shop rules.
local Monetization = require("../src/shared/Data/Monetization")
local Profile = require("../src/shared/Logic/Profile")
local Shop = require("../src/shared/Logic/Shop")
local expect = require("./lib/expect")

local cases = {}

cases["drop: never prompts for a placeholder, NaN, negative or fractional id"] = function()
	for _, id in { 0, 0 / 0, -5, 1.5, math.huge } do
		local pass: Monetization.Pass = table.clone(Monetization.Passes.Supporter)
		pass.id = id
		local ok = Shop.canPromptWith(pass, false, false)
		expect.equal(ok, false, `id {id} must never prompt`)
	end
end

cases["drop: grants a PurchaseId only once"] = function()
	local data = Profile.template()
	local catalog = { [5] = { skinId = "Shield.Sunrise", heroId = "Shield", name = "Sunrise", price = 99 } }
	local receipt = { PurchaseId = "purchase-1", ProductId = 5, PlayerId = 1 }
	expect.equal(Shop.recordReceipt(data, receipt, 1, catalog), "Recorded")
	expect.equal(data.Skins["Shield.Sunrise"], true)
	expect.truthy(data.Receipts["purchase-1"] ~= nil)
	expect.equal(Shop.recordReceipt(data, receipt, 2, catalog), "Duplicate")
end

return cases
