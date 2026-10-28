--!strict
local MonetizationLogic = require("../src/shared/Logic/MonetizationLogic")

return function()
	describe("MonetizationLogic", function()
		it("never prompts for a placeholder ID", function()
			local promptCount = 0
			local prompted = MonetizationLogic.promptIfAvailable(0, false, function(_id)
				promptCount += 1
			end)
			expect(prompted).to.equal(false)
			expect(promptCount).to.equal(0)
		end)

		it("grants a PurchaseId only once", function()
			local data = { Skins = {}, Receipts = {} }
			expect(MonetizationLogic.grantSkinReceipt(data, "purchase-1", "Shield.Sunrise")).to.equal(true)
			expect(data.Skins["Shield.Sunrise"]).to.equal(true)
			expect(data.Receipts["purchase-1"]).to.equal(true)
			expect(MonetizationLogic.grantSkinReceipt(data, "purchase-1", "Shield.Sunrise")).to.equal(false)
		end)
	end)
end

