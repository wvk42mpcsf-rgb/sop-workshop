-- R125: the merged MonetizationService (repo service + the best of Lead Dev's Codex drop) through the real path,
-- with ProfileStore's save behavior faked: a save lands `saveDelay` s after it's requested, can fail, and what
-- it saved survives into the next session. PurchaseGranted only after a completed save holds the receipt.
local World = require("./harness/World")
local Boot = require("./harness/Boot")
local Enum = require("@lune/roblox").Enum

local v = Boot.v
local MONETIZATION = "src/shared/Data/Monetization.luau"
local PRODUCT = 990001
local PASS = 424242
local SKIN = "Shield.TestGold"
local Granted, NotYet = Enum.ProductPurchaseDecision.PurchaseGranted, Enum.ProductPurchaseDecision.NotProcessedYet

-- Test-only catalog (the shipped data keeps placeholder ids 0 and an empty product map).
local function catalog(real: any)
	local copy = table.clone(real)
	local passes = table.clone(real.Passes)
	passes.AuraPack = table.clone(real.Passes.AuraPack)
	passes.AuraPack.id = PASS
	copy.Passes = passes
	copy.SkinProducts = { [PRODUCT] = { skinId = SKIN, heroId = "Shield", name = "Test Gold", price = 1 } }
	return copy
end

local function count(map: any): number
	local n = 0
	for _ in map or {} do
		n += 1
	end
	return n
end

local function receipt(id: string, userId: number?)
	return { PurchaseId = id, ProductId = PRODUCT, PlayerId = userId or 1001, CurrencySpent = 1 }
end

local function boot()
	local world = World.new({ patch = { [MONETIZATION] = catalog } })
	local s = Boot.server(world)
	local player = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0))
	world.advance(1)
	return world, s, player
end

local cases = {}

cases["monetization: a duplicate receipt is Granted again but grants once, and only after the save"] = function()
	local world, s, ava = boot()
	local handle = world.startReceipt(receipt("r-1"))
	world.advance(0.05)
	assert(handle.decision == nil, "answered before the profile save landed")
	assert(world.profiles.saved["1001"] == nil, "nothing saved yet")
	world.advance(1)
	assert(handle.decision == Granted, "granted once the save landed")
	assert(world.profiles.saved["1001"].Receipts["r-1"] ~= nil, "the saved profile holds the receipt")
	assert(world.profiles.saved["1001"].Skins[SKIN] == true, "and the skin")
	local saves = world.profiles.saves
	assert(world.processReceipt(receipt("r-1")) == Granted, "duplicate: Granted")
	assert(world.profiles.saves == saves, "a duplicate already in the saved copy needs no new save")
	assert(count(s.DataService.get(ava).Receipts) == 1, "one receipt recorded")
	world.assertClean("duplicate")
end

cases["monetization: an unloaded profile answers NotProcessedYet"] = function()
	local world = World.new({ patch = { [MONETIZATION] = catalog } })
	world.profiles.failKeys["1003"] = true
	local s = Boot.server(world)
	local cal = world.addPlayer("Cal", 1003)
	world.advance(0.5)
	assert(s.DataService.get(cal) == nil, "Cal's profile never loaded")
	assert(world.processReceipt(receipt("r-cal", 1003)) == NotYet, "no profile, no grant")
	assert(world.processReceipt(receipt("r-away", 5555)) == NotYet, "buyer not in this server")
	world.assertClean("unloaded")
end

cases["monetization: a failed save answers NotProcessedYet; the retry grants once"] = function()
	local world, s, ava = boot()
	world.profiles.failSaves["1001"] = true
	assert(world.processReceipt(receipt("r-save")) == NotYet, "never Granted without a completed save")
	local data = s.DataService.get(ava)
	assert(data.Skins[SKIN] == true and data.Receipts["r-save"] ~= nil, "recorded in memory for the retry")
	world.profiles.failSaves["1001"] = nil
	assert(world.processReceipt(receipt("r-save")) == Granted, "the retry is granted once the save lands")
	assert(count(data.Receipts) == 1 and count(data.Skins) == 1, "granted once")
	assert(world.profiles.saved["1001"].Receipts["r-save"] ~= nil, "saved")
	world.assertClean("failed save")
end

cases["monetization: a player leaving mid-purchase is granted once (final save) or retried after rejoin"] = function()
	-- (a) The release save goes through: Granted, and the next session has the skin.
	local world, s, ava = boot()
	world.profiles.saveDelay = 2
	local handle = world.startReceipt(receipt("r-leave"))
	world.advance(0.3)
	world.removePlayer(ava)
	world.advance(1)
	assert(handle.decision ~= nil, "answered after the player left")
	if handle.decision == Granted then
		assert(world.profiles.saved["1001"].Receipts["r-leave"] ~= nil, "Granted only with the receipt saved")
	end
	local again = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0))
	world.advance(0.5)
	assert(s.DataService.get(again).Skins[SKIN] == true, "the skin survived the rejoin")
	assert(world.processReceipt(receipt("r-leave")) == Granted, "a late retry: Granted")
	assert(count(s.DataService.get(again).Receipts) == 1, "granted once")

	-- (b) The release save fails: NotProcessedYet, then Roblox retries after the rejoin and grants once.
	local world2 = World.new({ patch = { [MONETIZATION] = catalog } })
	local s2 = Boot.server(world2)
	local ben = Boot.player(s2, "Ben", 1002, nil, v(0, 3, 0))
	world2.advance(1)
	world2.profiles.failSaves["1002"] = true
	local pending = world2.startReceipt(receipt("r-ben", 1002))
	world2.advance(0.3)
	world2.removePlayer(ben)
	world2.advance(1)
	assert(pending.decision == NotYet, "no completed save, no grant")
	world2.profiles.failSaves["1002"] = nil
	local back = Boot.player(s2, "Ben", 1002, nil, v(0, 3, 0))
	world2.advance(0.5)
	assert(s2.DataService.get(back).Skins[SKIN] == nil, "the unsaved grant was not kept")
	assert(world2.processReceipt(receipt("r-ben", 1002)) == Granted, "the retry is granted")
	assert(count(s2.DataService.get(back).Skins) == 1, "once")
	world.assertClean("leave a")
	world2.assertClean("leave b")
end

cases["monetization: receipts are capped at 50 (oldest evicted) in memory and in the save"] = function()
	local world, s, ava = boot()
	for i = 1, 55 do
		assert(world.processReceipt(receipt(`r{i}`)) == Granted, `r{i}`)
	end
	local data = s.DataService.get(ava)
	assert(count(data.Receipts) == 50, `kept {count(data.Receipts)}`)
	assert(data.Receipts["r5"] == nil and data.Receipts["r6"] ~= nil, "the oldest 5 were evicted")
	assert(count(world.profiles.saved["1001"].Receipts) == 50, "the saved copy is capped too")
	world.assertClean("cap")
end

cases["monetization: pass owned / not owned is checked on the server, cached, and refreshed on purchase"] = function()
	local world = World.new({ patch = { [MONETIZATION] = catalog } })
	world.market.owned[`1001:{PASS}`] = true
	local s = Boot.server(world)
	local ava = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0))
	local ben = Boot.player(s, "Ben", 1002, nil, v(10, 3, 0))
	world.advance(1)
	assert(s.MonetizationService.owns(ava, "AuraPack"), "Ava owns the pass")
	assert(not s.MonetizationService.owns(ben, "AuraPack"), "Ben doesn't")
	local checks = world.market.checks
	world.advance(5)
	assert(world.market.checks == checks, "cached: no per-frame ownership calls")
	assert(#world.market.prompts == 0, "nothing is ever prompted without a Shop click")
	world.client("ShopBuy", ava, { Kind = 0, Key = "AuraPack" })
	assert(#world.market.prompts == 0, "an owned pass is never prompted again")
	world.client("ShopBuy", ben, { Kind = 0, Key = "AuraPack" })
	assert(#world.market.prompts == 1 and world.market.prompts[1].player == ben, "Ben's Shop click prompts")
	-- Ben buys it. Roblox's ownership cache may still say no; the server-side event is trusted at once.
	local market = world.game:GetService("MarketplaceService")
	market.PromptGamePassPurchaseFinished:Fire(ben, PASS, true)
	world.advance(0.5)
	assert(s.MonetizationService.owns(ben, "AuraPack"), "owned right after the purchase event")
	world.client("SetCosmetic", ben, { Slot = "Aura", Choice = "Prism" })
	assert(s.DataService.get(ben).Cosmetics.Aura == "Prism", "the cosmetic unlocked")
	-- A wrong pass id or a cancelled purchase grants nothing.
	local cal = Boot.player(s, "Cal", 1003, nil, v(20, 3, 0))
	world.advance(1)
	market.PromptGamePassPurchaseFinished:Fire(cal, 1, true)
	market.PromptGamePassPurchaseFinished:Fire(cal, PASS, false)
	world.advance(0.5)
	assert(not s.MonetizationService.owns(cal, "AuraPack"), "no pass from a bad id or a cancel")
	world.assertClean("passes")
end

return cases
