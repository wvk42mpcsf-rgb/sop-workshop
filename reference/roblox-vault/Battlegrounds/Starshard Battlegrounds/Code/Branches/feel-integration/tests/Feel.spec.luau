-- Combat feel math (Lead Dev's Codex combat-feel drop, R134): its three specs ported to this runner and pointed at
-- the integrated FeelLogic + Config.Feel, plus review cases (weight classes, NaN distance, soft kinds).
local Config = require("../src/shared/Config")
local FeelLogic = require("../src/shared/Logic/FeelLogic")
local HeroRegistry = require("../src/shared/Data/HeroRegistry")
local MoveLookup = require("../src/shared/Logic/MoveLookup")
local expect = require("./lib/expect")

local tune = Config.Feel :: FeelLogic.FeelConfig
local cases = {}

cases["drop: shake falloff is full near and zero far"] = function()
	expect.equal(FeelLogic.shakeFalloff(20, 20, 120), 1)
	expect.equal(FeelLogic.shakeFalloff(120, 20, 120), 0)
	expect.equal(FeelLogic.shakeFalloff(70, 20, 120), 0.5)
end

cases["drop: hit stop scales with damage and caps at ender"] = function()
	local light = FeelLogic.hitStopForDamage(1, 0, false, tune)
	local heavy = FeelLogic.hitStopForDamage(9, 0, true, tune)
	local ender = FeelLogic.hitStopForDamage(100, 0, true, tune)
	expect.truthy(heavy > light)
	expect.equal(ender, tune.HitStopEnder)
end

cases["drop: debris budget follows quality tier"] = function()
	expect.equal(FeelLogic.debrisBudget("Low", tune), 0)
	expect.equal(FeelLogic.debrisBudget("Medium", tune), 6)
	expect.equal(FeelLogic.debrisBudget("High", tune), 12)
	expect.equal(FeelLogic.debrisBudget("Bogus", tune), 0)
end

cases["review: M1 hits stay light (~40-55 ms), big hits are heavy (90 ms), guard breaks are enders (140 ms)"] = function()
	for _, damage in { 3, 4 } do
		local stop = FeelLogic.hitStopForDamage(damage, 0, false, tune)
		expect.truthy(stop >= 0.04 and stop < 0.06, `M1 damage {damage} gave {stop}`)
	end
	expect.equal(FeelLogic.hitStopForDamage(9, 0, true, tune), tune.HitStopHeavy)
	expect.equal(FeelLogic.hitStopForDamage(5, 3, true, tune), tune.HitStopEnder)
	expect.equal(FeelLogic.weight(20, 0, true, tune), "Ender")
end

cases["review: blocked, parried and immune hits only get a light half shake"] = function()
	for _, kind in { 1, 2, 5 } do
		expect.equal(FeelLogic.hitStopForDamage(10, kind, true, tune), FeelLogic.hitStopForDamage(0, 0, false, tune))
		expect.equal(FeelLogic.shakeForDamage(10, kind, true, tune), tune.ShakeLight * 0.5)
	end
end

cases["review: a NaN distance never produces a NaN shake"] = function()
	expect.equal(FeelLogic.shakeFalloff(0 / 0, 20, 120), 1)
end

cases["review: every Feel tunable stays inside the kid-safe caps"] = function()
	expect.truthy(tune.HitStopMax <= 0.15)
	expect.truthy(tune.ShakeEnder <= 3)
	expect.truthy(tune.ImpactFrameContrastMax <= 0.25 and tune.ImpactFrameBrightnessMax <= 0.15)
	expect.truthy(tune.DebrisCount.Low == 0)
end

-- R135: the drop's 4th case ("Rubblefist M1 chain uses 40, 90, and 140 ms hit-stop tiers"), adapted to §7:
-- M1 1-3 light (40 ms), the chain's last M1 heavy (90 ms), ender hits 140 ms. The drop had M1 3 at 90 and M1 4
-- at 140, which is one tier heavier than Claude's spec on both.
cases["drop (adapted): Rubblefist M1 chain uses the 40 / 90 / 140 ms tiers from §7"] = function()
	local stone = HeroRegistry.get("Stone")
	assert(stone, "Rubblefist (Stone) is registered")
	local length = #stone.m1.chain
	expect.equal(length, 4)
	for index = 1, length do
		local weight = FeelLogic.moveWeight(index, length, nil)
		local stop = FeelLogic.hitStopForWeight(weight, 0, tune)
		expect.equal(stop, if index < length then 0.04 else 0.09)
	end
	expect.equal(FeelLogic.hitStopForWeight(FeelLogic.moveWeight(nil, length, nil), 0, tune), 0.09) -- launcher/slam
	expect.equal(FeelLogic.hitStopForWeight(FeelLogic.moveWeight(nil, length, true), 0, tune), 0.14) -- ender hit
end

cases["R136: the client presents the server's Weight as sent; soft kinds stay light, guard breaks are enders"] = function()
	expect.equal(FeelLogic.hitWeight(4, 0, false, "Heavy", tune), "Heavy")
	expect.equal(FeelLogic.hitWeight(20, 0, true, "Light", tune), "Light") -- no damage override any more
	expect.equal(FeelLogic.hitWeight(3, 0, false, "Ender", tune), "Ender")
	expect.equal(FeelLogic.hitWeight(5, 1, false, "Ender", tune), "Light")
	expect.equal(FeelLogic.hitWeight(5, 2, true, "Ender", tune), "Light") -- a parry keeps its flat light tick
	expect.equal(FeelLogic.hitWeight(5, 5, false, "Heavy", tune), "Light")
	expect.equal(FeelLogic.hitWeight(5, 3, false, "Light", tune), "Ender")
	expect.equal(FeelLogic.hitWeight(4, 0, false, nil, tune), FeelLogic.weight(4, 0, false, tune))
	expect.equal(FeelLogic.hitStopForWeight("Ender", 2, tune), tune.HitStopLight)
	expect.equal(FeelLogic.shakeForWeight("Heavy", 0, tune), tune.ShakeHeavy)
end

cases["R136: serverWeight maps every hero's move data to the §7 tiers"] = function()
	for _, hero in HeroRegistry.order do
		local chain = hero.m1.chain
		for index, move in chain do
			local hit = (move.hits :: { any })[1]
			expect.equal(FeelLogic.chainIndexOf(hero, move), index)
			local want = if hit.ender then "Ender" elseif index < #chain then "Light" else "Heavy"
			expect.equal(FeelLogic.serverWeight(hero, move, hit), want, `{hero.id} M1 {index}`)
		end
		for _, move in { hero.m1.launcher, hero.m1.slam } do
			for _, hit in move.hits or {} do
				expect.equal(FeelLogic.serverWeight(hero, move, hit), if hit.ender then "Ender" else "Heavy", move.id)
			end
		end
		local skills = table.clone(hero.skills)
		table.move(hero.surge.skills, 1, #hero.surge.skills, #skills + 1, skills)
		for _, move in skills do
			expect.equal(FeelLogic.chainIndexOf(hero, move), nil)
			for _, hit in move.hits or {} do
				expect.equal(FeelLogic.serverWeight(hero, move, hit), if hit.ender then "Ender" else "Heavy", move.id)
			end
		end
	end
end

cases["review: Rubblefist's M1 impacts come from move data (0.138 / 0.184 s), not hard-coded wind-ups"] = function()
	local stone = HeroRegistry.get("Stone")
	assert(stone, "Rubblefist (Stone) is registered")
	local jab = MoveLookup.firstImpact(stone.m1.chain[1])
	local finisher = MoveLookup.firstImpact(stone.m1.chain[4])
	assert(jab and finisher, "M1 moves have hits")
	expect.truthy(math.abs(jab - 0.138) < 1e-6 and math.abs(finisher - 0.184) < 1e-6)
end

cases["R138: Cinderstreak's Comet Dive wind-up is timed from its move data and replaces the generic cue"] = function()
	local ember = HeroRegistry.get("Ember")
	assert(ember, "Cinderstreak (Ember) is registered")
	local dive: any = nil
	for _, move in ember.skills do
		if move.id == "Ember.CometDive" then
			dive = move
		end
	end
	assert(dive, 'Comet Dive exists with the namespaced id the drop\'s "CometDive" check missed')
	local impact = MoveLookup.firstImpact(dive)
	assert(impact, "Comet Dive has a hit")
	expect.equal(impact, (dive.hits :: { any })[1].at) -- 0.45 s today; follows the data if it changes
	expect.equal(FeelLogic.windupSource(ember, dive, nil, impact, 0.25), "hero") -- one cue, not generic + hero
	local rgb = FeelLogic.heroWindup(ember, dive, nil)
	assert(rgb, "ember wind-up colour")
	expect.equal(rgb[1], 255)
	expect.equal(rgb[2], 153)
	expect.equal(rgb[3], 54)
	-- Presentation only: no crack, and its hit stays on the shared server tier (Heavy 90 ms), no extra freeze.
	expect.equal(FeelLogic.heroCrack(ember, dive, nil, 0), nil)
	expect.equal(FeelLogic.serverWeight(ember, dive, (dive.hits :: { any })[1]), "Heavy")
	expect.equal(FeelLogic.hitStopForWeight("Heavy", 0, tune), tune.HitStopHeavy)
	-- Blocked and parried hits stay at the light 40 ms tick.
	expect.equal(FeelLogic.hitStopForWeight(FeelLogic.hitWeight(12, 1, true, "Heavy", tune), 1, tune), 0.04)
	expect.equal(FeelLogic.hitStopForWeight(FeelLogic.hitWeight(12, 2, true, "Heavy", tune), 2, tune), 0.04)
end

cases["R138: other Cinderstreak moves keep the generic rule (slow non-projectile startups only)"] = function()
	local ember = HeroRegistry.get("Ember")
	assert(ember, "Cinderstreak (Ember) is registered")
	for _, move in MoveLookup.all(ember) do
		local chainIndex = FeelLogic.chainIndexOf(ember, move)
		local impact = MoveLookup.firstImpact(move)
		local source = FeelLogic.windupSource(ember, move, chainIndex, impact, 0.25)
		if move.id == "Ember.CometDive" then
			expect.equal(source, "hero")
		elseif impact and impact >= 0.25 and move.kind ~= "Projectile" then
			expect.equal(source, "generic", move.id)
		else
			expect.equal(source, nil, move.id)
		end
		expect.equal(FeelLogic.heroCrack(ember, move, chainIndex, 0), nil, move.id)
	end
end

cases["R138: per-hero entries are keyed by hero id, so motif-sharing heroes get no borrowed feel"] = function()
	local stone, ferro, hex = HeroRegistry.get("Stone"), HeroRegistry.get("Ferrovane"), HeroRegistry.get("Hexcharge")
	assert(stone and ferro and hex, "heroes registered")
	expect.equal(ferro.motif, stone.motif)
	local finisher = stone.m1.chain[#stone.m1.chain]
	local debris, ring = FeelLogic.heroCrack(stone, finisher, #stone.m1.chain, 0)
	assert(debris and ring, "Rubblefist's finisher cracks the ground")
	expect.equal(debris, stone.palette.trim)
	expect.equal(ring, stone.palette.glow)
	expect.equal(FeelLogic.heroWindup(stone, finisher, #stone.m1.chain), stone.palette.glow)
	expect.equal(FeelLogic.heroWindup(stone, stone.m1.chain[1], 1), nil) -- light M1s: no cue
	expect.equal(FeelLogic.heroCrack(stone, finisher, #stone.m1.chain, 1), nil) -- blocked: no crack
	expect.equal(FeelLogic.heroCrack(stone, finisher, #stone.m1.chain, 3), stone.palette.trim) -- guard break
	for _, hero in { ferro, hex } do
		for _, move in MoveLookup.all(hero) do
			expect.equal(FeelLogic.heroWindup(hero, move, FeelLogic.chainIndexOf(hero, move)), nil, move.id)
		end
	end
end

cases["R138: every HeroFeel entry names a real hero, real moves and real palette keys"] = function()
	for id, entry in FeelLogic.HeroFeel do
		local hero = HeroRegistry.get(id)
		assert(hero, `HeroFeel entry {id} is a registered hero`)
		local ids = {}
		for _, move in MoveLookup.all(hero) do
			ids[move.id] = true
		end
		for moveId in entry.moves or {} do
			expect.truthy(ids[moveId], `{id}: unknown move {moveId}`)
		end
		local colors = { entry.windup }
		if entry.crack then
			table.insert(colors, entry.crack.debris)
			table.insert(colors, entry.crack.ring)
		end
		for _, color in colors do
			if type(color) == "string" then
				expect.truthy((hero.palette :: any)[color], `{id}: unknown palette key {color}`)
			else
				expect.equal(#color, 3)
			end
		end
	end
end

return cases
