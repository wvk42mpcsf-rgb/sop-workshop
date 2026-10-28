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

-- Feel v40 (Claude drop 2026-10-24): Light 0.05 + damage x 0.004, Ender / Max 0.15.
cases["review: M1 hits stay light (~50-70 ms), big hits are heavy (90 ms), guard breaks are enders (150 ms)"] = function()
	for _, damage in { 3, 4 } do
		local stop = FeelLogic.hitStopForDamage(damage, 0, false, tune)
		expect.truthy(stop >= 0.05 and stop < 0.07 and stop < tune.HitStopHeavy, `M1 damage {damage} gave {stop}`)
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
	expect.truthy(tune.ShakeEnder <= 3.5) -- Feel v40 raised Ender 3 -> 3.5 (still x Camera Motion, 0 under Reduced Motion)
	expect.truthy(tune.ImpactFrameContrastMax <= 0.25 and tune.ImpactFrameBrightnessMax <= 0.15)
	expect.truthy(tune.DebrisCount.Low == 0)
end

-- R135: the drop's 4th case ("Rubblefist M1 chain uses 40, 90, and 140 ms hit-stop tiers"), adapted to §7:
-- M1 1-3 light (40 ms), the chain's last M1 heavy (90 ms), ender hits 140 ms. The drop had M1 3 at 90 and M1 4
-- at 140, which is one tier heavier than Claude's spec on both.
cases["drop (adapted): Rubblefist M1 chain uses the 50 / 90 / 150 ms tiers (Feel v40; was 40 / 90 / 140)"] = function()
	local stone = HeroRegistry.get("Stone")
	assert(stone, "Rubblefist (Stone) is registered")
	local length = #stone.m1.chain
	expect.equal(length, 4)
	for index = 1, length do
		local weight = FeelLogic.moveWeight(index, length, nil)
		local stop = FeelLogic.hitStopForWeight(weight, 0, tune)
		expect.equal(stop, if index < length then 0.05 else 0.09)
	end
	expect.equal(FeelLogic.hitStopForWeight(FeelLogic.moveWeight(nil, length, nil), 0, tune), 0.09) -- launcher/slam
	expect.equal(FeelLogic.hitStopForWeight(FeelLogic.moveWeight(nil, length, true), 0, tune), 0.15) -- ender hit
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
	-- gap 4 (codex/block-vfx-fix): a perfect block pauses for the Heavy slot, a plain block for the 30 ms tick
	expect.equal(FeelLogic.hitStopForWeight("Ender", 2, tune), tune.HitStopParry)
	expect.equal(FeelLogic.hitStopForWeight("Ender", 1, tune), tune.HitStopBlock)
	expect.equal(FeelLogic.hitStopForWeight("Ender", 5, tune), tune.HitStopLight)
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
	-- R142: the colour is Cinderstreak's own palette glow (ember orange), not the drop's off-palette literal.
	expect.equal(FeelLogic.heroWindup(ember, dive, nil), ember.palette.glow)
	-- Presentation only: no crack, and its hit stays on the shared server tier (Heavy 90 ms), no extra freeze.
	expect.equal(FeelLogic.heroCrack(ember, dive, nil, 0), nil)
	expect.equal(FeelLogic.serverWeight(ember, dive, (dive.hits :: { any })[1]), "Heavy")
	expect.equal(FeelLogic.hitStopForWeight("Heavy", 0, tune), tune.HitStopHeavy)
	-- Blocked and parried hits stay at the light 40 ms tick.
	expect.equal(FeelLogic.hitStopForWeight(FeelLogic.hitWeight(12, 1, true, "Heavy", tune), 1, tune), 0.03) -- gap 4
	expect.equal(FeelLogic.hitStopForWeight(FeelLogic.hitWeight(12, 2, true, "Heavy", tune), 2, tune), 0.09) -- gap 4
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
	-- R142: Ferrovane and Hexcharge now have entries of their own, but never Rubblefist's heavy-M1 cue or crack.
	for _, hero in { ferro, hex } do
		local own = FeelLogic.HeroFeel[hero.id]
		assert(own, `{hero.id} has its own entry`)
		for _, move in MoveLookup.all(hero) do
			local chainIndex = FeelLogic.chainIndexOf(hero, move)
			local want = if (own.moves :: any)[move.id] then FeelLogic.feelRgb(hero, own.windup) else nil
			expect.equal(FeelLogic.heroWindup(hero, move, chainIndex), want, move.id)
			expect.equal(FeelLogic.heroCrack(hero, move, chainIndex, 0), nil, move.id)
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
			expect.equal(type(color), "string", `{id}: colours are palette keys, never literals`)
			expect.truthy((hero.palette :: any)[color], `{id}: unknown palette key {color}`)
		end
	end
end

-- ───────── R142: Lead Dev's Codex HeroFeel roster, bound to the real registry ─────────

-- Expected bindings: hero id -> (palette key, namespaced move ids). Kept here so a data rename fails loudly.
local ROSTER: { [string]: { windup: string, moves: { string } } } = {
	Shield = { windup = "glow", moves = { "Shield.ShieldCharge", "Shield.DaybreakDrop" } },
	Prism = { windup = "glow", moves = { "Prism.PrismBurst" } },
	Tenfold = { windup = "glow", moves = { "Tenfold.RisingCyclone", "Tenfold.SpiralGale" } },
	Talonix = { windup = "trim", moves = { "Talonix.DroneSwarmCage" } },
	Ferrovane = { windup = "glow", moves = { "Ferrovane.SurfPlate", "Ferrovane.ScrapStorm" } },
	Hexcharge = { windup = "trim", moves = { "Hexcharge.SurgeDetonate" } },
	Hopscotch = { windup = "trim", moves = { "Hopscotch.ConstellationCrash" } },
	Storm = { windup = "glow", moves = { "Storm.Skybolt", "Storm.SkySplitter" } },
	Steel = { windup = "glow", moves = { "Steel.FocusBeam", "Steel.SkyfallStrike" } },
	Rift = { windup = "glow", moves = { "Rift.RiftPull", "Rift.RiftCollapse" } },
	Rune = { windup = "glow", moves = { "Rune.EdictWave", "Rune.FinalEdict" } },
	Claw = { windup = "glow", moves = { "Claw.FangDive" } },
	Swing = { windup = "glow", moves = { "Swing.SkylineDrop" } },
}

local function moveOf(hero: any, id: string): any
	for _, move in MoveLookup.all(hero) do
		if move.id == id then
			return move
		end
	end
	return nil
end

cases["R142: every registered hero has exactly one HeroFeel entry, keyed by its hero id"] = function()
	local count = 0
	for id in FeelLogic.HeroFeel do
		count += 1
		assert(HeroRegistry.get(id), `{id} is a registered hero id (not a motif or display name)`)
	end
	expect.equal(count, #HeroRegistry.order)
	for _, hero in HeroRegistry.order do
		expect.truthy(FeelLogic.HeroFeel[hero.id], `{hero.id} has an entry`)
	end
	for id, want in ROSTER do
		local entry = FeelLogic.HeroFeel[id]
		assert(entry, `{id} bound`)
		expect.equal(entry.windup, want.windup, id)
		expect.equal(entry.heavyM1, nil, `{id}: only Rubblefist cues heavy M1s`)
		expect.equal(entry.crack, nil, `{id}: only Rubblefist cracks the ground`)
		local bound = 0
		for _ in entry.moves or {} do
			bound += 1
		end
		expect.equal(bound, #want.moves, id)
		for _, moveId in want.moves do
			expect.truthy((entry.moves :: any)[moveId], `{id}: {moveId}`)
		end
	end
end

cases["R142: every bound move is the hero's own, namespaced, and timed only by MoveLookup.firstImpact"] = function()
	for id, entry in FeelLogic.HeroFeel do
		local hero = HeroRegistry.get(id)
		assert(hero, id)
		for moveId in entry.moves or {} do
			expect.equal(string.sub(moveId, 1, #id + 1), `{id}.`, `{moveId} is namespaced by {id}`)
			local move = moveOf(hero, moveId)
			assert(move, `{moveId} exists in {id}'s move data`)
			local impact = MoveLookup.firstImpact(move)
			assert(impact, `{moveId} has a first impact (a move with no hit cannot be cued)`)
			expect.truthy(impact >= FeelLogic.SLOW_STARTUP, `{moveId} starts at {impact} s, too fast to read`)
			local chainIndex = FeelLogic.chainIndexOf(hero, move)
			expect.equal(FeelLogic.windupSource(hero, move, chainIndex, impact, FeelLogic.SLOW_STARTUP), "hero", moveId)
			expect.equal(FeelLogic.heroWindup(hero, move, chainIndex), (hero.palette :: any)[entry.windup], moveId)
		end
		-- No entry carries a time, a freeze or a tier of its own: only these presentation fields exist.
		for key in entry :: any do
			expect.truthy(key == "heavyM1" or key == "moves" or key == "windup" or key == "crack", `{id}: field {key}`)
		end
	end
end

cases["R142: one wind-up per move start: an entry replaces the generic cue and unbound moves keep the generic rule"] = function()
	for _, hero in HeroRegistry.order do
		local entry = FeelLogic.HeroFeel[hero.id]
		for _, move in MoveLookup.all(hero) do
			local chainIndex = FeelLogic.chainIndexOf(hero, move)
			local impact = MoveLookup.firstImpact(move)
			local source = FeelLogic.windupSource(hero, move, chainIndex, impact, FeelLogic.SLOW_STARTUP)
			local own = FeelLogic.heroWindup(hero, move, chainIndex)
			if own then
				expect.equal(source, "hero", move.id) -- never "generic" as well: windupSource returns one source
			elseif impact and impact > 0 and impact >= FeelLogic.SLOW_STARTUP and move.kind ~= "Projectile" then
				expect.equal(source, "generic", move.id)
			else
				expect.equal(source, nil, move.id)
			end
			if entry and entry.moves and entry.moves[move.id] then
				expect.truthy(own, `{move.id} is bound`)
			end
		end
	end
end

cases["R142: motif-sharing heroes never borrow each other's cue (keyed by hero id, move ids namespaced)"] = function()
	local byMotif: { [string]: { any } } = {}
	for _, hero in HeroRegistry.order do
		local list = byMotif[hero.motif] or {}
		table.insert(list, hero)
		byMotif[hero.motif] = list
	end
	local shared = 0
	for _, heroes in byMotif do
		if #heroes > 1 then
			shared += 1
		end
		for _, owner in heroes do
			local entry = FeelLogic.HeroFeel[owner.id]
			for _, other in heroes do
				if other ~= owner then
					-- None of the owner's bound ids is a move of the other hero, and the other hero's moves
					-- only ever get the other hero's own palette colour.
					for moveId in (entry and entry.moves) or {} do
						expect.equal(moveOf(other, moveId), nil, `{moveId} leaks into {other.id}`)
					end
					for _, move in MoveLookup.all(other) do
						local chainIndex = FeelLogic.chainIndexOf(other, move)
						local rgb = FeelLogic.heroWindup(other, move, chainIndex)
						if rgb then
							local otherEntry = FeelLogic.HeroFeel[other.id]
							assert(otherEntry, other.id)
							expect.equal(rgb, (other.palette :: any)[otherEntry.windup], move.id)
						end
						local debris = FeelLogic.heroCrack(other, move, chainIndex, 0)
						if debris then
							expect.equal(other.id, "Stone", `{move.id}: only Rubblefist cracks`)
						end
					end
				end
			end
		end
	end
	expect.truthy(shared >= 3, "Stone, Ember and Prism motifs are each shared today")
end

return cases
