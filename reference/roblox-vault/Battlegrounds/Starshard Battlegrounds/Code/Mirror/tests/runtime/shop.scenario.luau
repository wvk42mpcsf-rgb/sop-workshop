-- MonetizationService through the real path: Net.ShopBuy -> Shop.canPrompt -> MarketplaceService, and
-- MarketplaceService.ProcessReceipt (as Roblox calls it) -> Shop.processReceipt -> the player's profile (saved before Granted).
-- Nothing here talks to Roblox: the MarketplaceService is the harness fake.
local World = require("./harness/World")
local Boot = require("./harness/Boot")
local Enum = require("@lune/roblox").Enum

local v = Boot.v
local MONETIZATION = "src/shared/Data/Monetization.luau"
local TEST_PRODUCT = 990001

-- Test-only catalog variants (the real data keeps its placeholder ids).
local function withPassId(id: number)
	return function(real: any)
		local copy = table.clone(real)
		local passes = table.clone(real.Passes)
		passes.AuraPack = table.clone(real.Passes.AuraPack)
		passes.AuraPack.id = id
		copy.Passes = passes
		return copy
	end
end

local function withProduct(real: any)
	local copy = table.clone(real)
	copy.SkinProducts = {
		[TEST_PRODUCT] = { skinId = "Shield.TestGold", heroId = "Shield", name = "Test Gold", price = 1 },
	}
	return copy
end

local cases = {}

cases["shop: a placeholder pass id is never prompted (and never ownership-checked)"] = function(world)
	local s = Boot.server(world)
	local player = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0))
	world.advance(1)
	assert(s.Monetization.Passes.AuraPack.id == 0, "the shipped AuraPack id is still a placeholder")
	world.client("ShopBuy", player, { Kind = 0, Key = "AuraPack" })
	assert(#world.market.prompts == 0, "prompted a placeholder pass")
	assert(world.market.checks == 0, "UserOwnsGamePassAsync was called for placeholder ids")
	local notices = world.sentOf("Notice", player)
	assert(#notices == 1 and string.find(notices[1].Text, "isn't on sale", 1, true), "told it isn't on sale")
	assert(#world.sentOf("Shop", player) >= 1, "the Shop state was still sent")
end

cases["shop: a real pass id IS prompted from a Shop click (control), bad keys are ignored"] = function()
	local world = World.new({ patch = { [MONETIZATION] = withPassId(424242) } })
	local s = Boot.server(world)
	local player = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0))
	world.advance(1)
	world.client("ShopBuy", player, { Kind = 0, Key = "AuraPack" })
	world.client("ShopBuy", player, { Kind = 0, Key = "NotAPass" })
	world.client("ShopBuy", player, { Kind = 1, Key = "AuraPack" })
	assert(#world.market.prompts == 1, `one prompt, got {#world.market.prompts}`)
	assert(world.market.prompts[1].id == 424242 and world.market.prompts[1].player == player, "the right pass")
	world.assertClean("shop control")
end

cases["shop: ownership check outage counts as not owned and never errors"] = function()
	local world = World.new({ patch = { [MONETIZATION] = withPassId(424242) } })
	world.market.failChecks = true
	local s = Boot.server(world)
	local player = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0))
	world.advance(1)
	assert(world.market.checks >= 1, "checked")
	assert(not s.MonetizationService.owns(player, "AuraPack"), "outage = not owned")
	world.client("SetCosmetic", player, { Slot = "Aura", Choice = "Prism" })
	assert(s.DataService.get(player).Cosmetics.Aura ~= "Prism", "a pass-only style was not granted")
	world.assertClean("outage")
end

cases["ProcessReceipt: duplicate PurchaseIds grant once; no profile -> NotProcessedYet"] = function()
	local world = World.new({ patch = { [MONETIZATION] = withProduct } })
	world.profiles.failKeys["1003"] = true
	local s = Boot.server(world)
	local ava = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0))
	world.advance(1)
	local data = s.DataService.get(ava)
	local Granted, NotYet = Enum.ProductPurchaseDecision.PurchaseGranted, Enum.ProductPurchaseDecision.NotProcessedYet
	local receipt = { PurchaseId = "receipt-1", ProductId = TEST_PRODUCT, PlayerId = 1001, CurrencySpent = 1 }

	assert(world.processReceipt(receipt) == Granted, "first delivery granted")
	assert(data.Skins["Shield.TestGold"] == true, "skin granted")
	assert(world.processReceipt(receipt) == Granted, "duplicate delivery still answers Granted")
	assert(world.processReceipt(table.clone(receipt)) == Granted, "third delivery too")
	local count = 0
	for _ in data.Receipts do
		count += 1
	end
	assert(count == 1, `one receipt recorded, got {count}`)

	-- A second, different purchase of the same product is its own receipt.
	assert(world.processReceipt({ PurchaseId = "receipt-2", ProductId = TEST_PRODUCT, PlayerId = 1001 }) == Granted)
	count = 0
	for _ in data.Receipts do
		count += 1
	end
	assert(count == 2, "second purchase recorded")

	-- No profile: the buyer isn't in this server...
	assert(world.processReceipt({ PurchaseId = "r-away", ProductId = TEST_PRODUCT, PlayerId = 5555 }) == NotYet)
	-- ...or is here but their profile never loaded (session lock / outage)...
	local cal = world.addPlayer("Cal", 1003)
	world.advance(0.5)
	assert(s.DataService.get(cal) == nil, "Cal has no profile")
	assert(world.processReceipt({ PurchaseId = "r-cal", ProductId = TEST_PRODUCT, PlayerId = 1003 }) == NotYet)
	-- ...or left (profile released) before Roblox delivered it.
	world.removePlayer(ava)
	assert(world.processReceipt({ PurchaseId = "r-late", ProductId = TEST_PRODUCT, PlayerId = 1001 }) == NotYet)
	-- An unknown product is never granted.
	local ben = Boot.player(s, "Ben", 1002, nil, v(10, 3, 0))
	assert(world.processReceipt({ PurchaseId = "r-x", ProductId = 1, PlayerId = 1002 }) == NotYet)
	assert(next(s.DataService.get(ben).Skins) == nil, "nothing granted for an unknown product")
	world.assertClean("receipts")
end

cases["ProcessReceipt: the shipped (empty) catalog grants nothing"] = function(world)
	local s = Boot.server(world)
	Boot.player(s, "Ava", 1001, nil, v(0, 3, 0))
	world.advance(0.5)
	local decision = world.processReceipt({ PurchaseId = "r-1", ProductId = TEST_PRODUCT, PlayerId = 1001 })
	assert(decision == Enum.ProductPurchaseDecision.NotProcessedYet, "granted an unknown product")
end

return cases
