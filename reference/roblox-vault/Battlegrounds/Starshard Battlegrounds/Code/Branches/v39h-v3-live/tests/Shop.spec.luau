-- Monetization rules (R047): placeholder ids never prompt, receipts grant once, and passes are cosmetic only.
local fs = require("@lune/fs")

local Monetization = require("../src/shared/Data/Monetization")
local Profile = require("../src/shared/Logic/Profile")
local Shop = require("../src/shared/Logic/Shop")
local expect = require("./lib/expect")

local cases = {}

cases["a placeholder (0) id never prompts"] = function()
	for key, pass in Monetization.Passes do
		expect.equal(pass.id, 0, `{key} ships with a placeholder id until the owner creates it`)
		local ok, reason = Shop.canPrompt(key, {}, false)
		expect.equal(ok, false, `{key} must not prompt`)
		expect.equal(reason, "placeholder")
	end
	expect.equal((Shop.canPrompt("NotAPass", {}, false)), false, "unknown keys never prompt")
end

cases["real ids prompt only from a free, non-owned state"] = function()
	local pass: Monetization.Pass = table.clone(Monetization.Passes.AuraPack)
	pass.id = 123456
	expect.equal((Shop.canPromptWith(pass, false, false)), true, "a real id can prompt")
	expect.equal(select(2, Shop.canPromptWith(pass, false, true)), "in_fight", "never mid-fight")
	expect.equal(select(2, Shop.canPromptWith(pass, true, false)), "owned", "never re-sell an owned pass")
	pass.id = 0
	expect.equal(select(2, Shop.canPromptWith(pass, false, false)), "placeholder")
	pass.id = 1.5
	expect.equal(select(2, Shop.canPromptWith(pass, false, false)), "placeholder", "non-integer ids refused")
end

local CATALOG = { [42] = { skinId = "Shield.Sunrise", heroId = "Shield", name = "Sunrise", price = 99 } }

local function count(map: { [any]: any }): number
	local n = 0
	for _ in map do
		n += 1
	end
	return n
end

local function saved(): (string) -> boolean
	return function()
		return true
	end
end

cases["unknown products and unloaded profiles are never granted"] = function()
	local data = Profile.template()
	local function receipt(id: string, product: number)
		return { PurchaseId = id, ProductId = product, PlayerId = 1 }
	end
	expect.equal(Shop.processReceipt(data, receipt("p-1", 999), 10, CATALOG, saved()), "NotProcessedYet")
	expect.equal(Shop.processReceipt(nil, receipt("p-3", 42), 12, CATALOG, saved()), "NotProcessedYet")
	expect.equal(Shop.processReceipt(data, receipt("", 42), 12, CATALOG, saved()), "NotProcessedYet")
	expect.equal(count(data.Receipts), 0, "nothing recorded")
end

cases["a duplicate PurchaseId grants only once"] = function()
	local data = Profile.template()
	local grants = 0
	for _ = 1, 3 do
		local decision =
			Shop.processReceipt(data, { PurchaseId = "dup", ProductId = 42, PlayerId = 1 }, 5, CATALOG, saved())
		if decision == "Granted" then
			grants += 1
		end
	end
	expect.equal(grants, 3, "every replay reports Granted")
	expect.truthy(data.Skins["Shield.Sunrise"], "the skin is owned")
	expect.equal(count(data.Receipts), 1, "one receipt recorded")
	expect.equal(
		Shop.recordReceipt(data, { PurchaseId = "dup", ProductId = 777, PlayerId = 1 }, 6, {}),
		"Duplicate",
		"a recorded id stays a duplicate even if its product is gone from the catalog"
	)
end

cases["a failed save answers NotProcessedYet; the retry grants once (R125)"] = function()
	local data = Profile.template()
	local receipt = { PurchaseId = "p-save", ProductId = 42, PlayerId = 1 }
	local saves = 0
	local decision = Shop.processReceipt(data, receipt, 5, CATALOG, function(id)
		saves += 1
		expect.equal(id, "p-save")
		return false -- the DataStore write failed / timed out
	end)
	expect.equal(decision, "NotProcessedYet", "never Granted before a confirmed save")
	expect.truthy(data.Receipts["p-save"] ~= nil, "recorded in memory, so the retry is a duplicate")
	local skinsBefore = count(data.Skins)
	decision = Shop.processReceipt(data, receipt, 9, CATALOG, function()
		saves += 1
		return true
	end)
	expect.equal(decision, "Granted", "the retry is granted once the save lands")
	expect.equal(saves, 2, "a save was forced each time")
	expect.equal(count(data.Skins), skinsBefore, "the retry granted nothing new")
	expect.equal(count(data.Receipts), 1)
end

cases["receipts are capped at 50, oldest evicted first (R125)"] = function()
	expect.equal(Shop.MAX_RECEIPTS, 50)
	local data = Profile.template()
	for i = 1, Shop.MAX_RECEIPTS + 20 do
		Shop.processReceipt(data, { PurchaseId = `r{i}`, ProductId = 42, PlayerId = 1 }, i, CATALOG, saved())
	end
	expect.equal(count(data.Receipts), Shop.MAX_RECEIPTS)
	expect.truthy(data.Receipts[`r{Shop.MAX_RECEIPTS + 20}`] ~= nil, "the newest is kept")
	expect.equal(data.Receipts["r20"], nil, "the oldest are dropped")
	expect.truthy(data.Receipts["r21"] ~= nil, "exactly the oldest 20")
	-- Many receipts in the same second: the one being processed is never the one evicted.
	local burst = Profile.template()
	for i = 1, Shop.MAX_RECEIPTS + 5 do
		local id = `b{i}`
		Shop.processReceipt(burst, { PurchaseId = id, ProductId = 42, PlayerId = 1 }, 1000, CATALOG, saved())
		expect.truthy(burst.Receipts[id] ~= nil, `{id} kept right after it was recorded`)
	end
	expect.equal(count(burst.Receipts), Shop.MAX_RECEIPTS)
	expect.equal(burst.Receipts["b1"], nil, "same-second receipts still evict oldest first")
	-- Older saves with up to 100 receipts are trimmed on load.
	local old = Profile.template() :: any
	for i = 1, 100 do
		old.Receipts[`o{i}`] = i
	end
	Profile.sanitize(old)
	expect.equal(count(old.Receipts), Shop.MAX_RECEIPTS)
	expect.truthy(old.Receipts["o100"] ~= nil and old.Receipts["o50"] == nil, "newest 50 kept on load")
end

cases["cosmetic choices: first is free, the rest need their pass"] = function()
	expect.truthy(Shop.cosmeticAllowed("Aura", "Hero", {}))
	expect.equal(Shop.cosmeticAllowed("Aura", "Cyclone", {}), false)
	expect.truthy(Shop.cosmeticAllowed("Aura", "Cyclone", { AuraPack = true }))
	expect.truthy(Shop.cosmeticAllowed("KoEffect", "Poof", {}))
	expect.equal(Shop.cosmeticAllowed("KoEffect", "Confetti", { AuraPack = true }), false, "wrong pass")
	expect.truthy(Shop.cosmeticAllowed("KoEffect", "Confetti", { KoEffects = true }))
	expect.equal(Shop.cosmeticAllowed("KoEffect", "Nonsense", { KoEffects = true }), false)
	expect.equal(Shop.cosmeticAllowed("Damage", "Hero", { AuraPack = true }), false, "no other slots")
end

cases["passes never change combat stats"] = function()
	-- 1. Passes only unlock cosmetic slots.
	for key, pass in Monetization.Passes do
		for _, slot in pass.unlocks do
			expect.truthy(slot == "Aura" or slot == "KoEffect", `{key} unlocks a non-cosmetic slot {slot}`)
		end
	end
	-- 2. No combat code reads monetization or pass ownership.
	local combatFiles = {
		"src/server/Services/CombatService.luau",
		"src/server/Combat",
		"src/server/Heroes",
		"src/shared/Logic/CombatRules.luau",
		"src/shared/Logic/Resolve.luau",
		"src/shared/Logic/FighterState.luau",
		"src/shared/Logic/ComboSim.luau",
		"src/shared/Logic/StunTracker.luau",
		"src/shared/Logic/Meters.luau",
		"src/shared/Data/Heroes",
	}
	local function scan(path: string)
		if fs.isDir(path) then
			for _, name in fs.readDir(path) do
				scan(`{path}/{name}`)
			end
			return
		end
		local source = fs.readFile(path)
		for _, word in { "Monetization", "MarketplaceService", "UserOwnsGamePass", "Passes", "Shop" } do
			expect.equal(string.find(source, word, 1, true), nil, `{path} mentions {word}`)
		end
	end
	for _, path in combatFiles do
		scan(path)
	end
	-- 3. Cosmetic attributes are read only for VFX: CombatService only forwards the KO effect name to Poof.
	local combat = fs.readFile("src/server/Services/CombatService.luau")
	local _, uses = string.gsub(combat, 'GetAttribute%("KoEffect"%)', "")
	expect.equal(uses, 1, "the KO effect is only forwarded to the Poof VFX")
	expect.equal(string.find(combat, "AuraStyle", 1, true), nil)
end

cases["profile sanitize repairs shop data"] = function()
	local data = Profile.template() :: any
	data.Skins = { Good = true, [5] = true, Bad = "yes" }
	data.Receipts = "oops"
	data.Cosmetics = { Aura = "Laser", KoEffect = "Confetti" }
	Profile.sanitize(data)
	expect.equal(data.Skins.Good, true)
	expect.equal(data.Skins.Bad, nil)
	expect.equal(type(data.Receipts), "table")
	expect.equal(data.Cosmetics.Aura, "Hero", "unknown style reset to the free default")
	expect.equal(data.Cosmetics.KoEffect, "Confetti", "a known choice is kept (ownership is checked live)")
end

return cases
