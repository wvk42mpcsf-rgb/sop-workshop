-- Move variants (playtest 2026-10-25): air / close versions resolve by context, share the slot's cooldown key and are
-- listed by MoveLookup.all (so ComboSim / HeroData checks cover them).
local HeroRegistry = require("../src/shared/Data/HeroRegistry")
local MoveLookup = require("../src/shared/Logic/MoveLookup")
local expect = require("./lib/expect")

local function context(airborne: boolean, close: boolean)
	return { surge = false, chainIndex = 1, jumpHeld = false, airborne = airborne, close = close }
end

local cases = {}

for _, hero in HeroRegistry.order do
	for slot, move in hero.skills do
		if move.air then
			cases[`{hero.id} slot {slot}: airborne picks {move.air.id}`] = function()
				expect.equal((MoveLookup.resolve(hero, slot, context(true, true))).id, move.air.id)
				expect.equal((MoveLookup.resolve(hero, slot, context(false, false))).id, move.id)
				expect.equal((MoveLookup.slotOf(hero, move.air.id)), slot)
			end
		end
		if move.close then
			cases[`{hero.id} slot {slot}: close picks {move.close.id}`] = function()
				expect.equal((MoveLookup.resolve(hero, slot, context(false, true))).id, move.close.id)
				expect.equal((MoveLookup.slotOf(hero, move.close.id)), slot)
			end
		end
	end
	cases[`{hero.id}: every move id is unique, variants included`] = function()
		local seen = {}
		for _, move in MoveLookup.all(hero) do
			expect.truthy(not seen[move.id], `duplicate {move.id}`)
			seen[move.id] = true
		end
	end
end

cases["the four starters each have at least one variant"] = function()
	for _, id in { "Shield", "Ember", "Stone", "Prism" } do
		local hero = HeroRegistry.byId[id]
		local count = 0
		for _, move in hero.skills do
			count += (if move.air then 1 else 0) + (if move.close then 1 else 0)
		end
		expect.truthy(count >= 1, `{id} has no variant`)
	end
end

return cases
