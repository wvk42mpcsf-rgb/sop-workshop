-- Every hero's data is complete and sane, so a code drop with a typo fails here instead of in Studio.
local Config = require("../src/shared/Config")
local HeroRegistry = require("../src/shared/Data/HeroRegistry")
local MoveLookup = require("../src/shared/Logic/MoveLookup")
local expect = require("./lib/expect")

local cases = {}

cases["four starters, unique ids, all owned by default"] = function()
	expect.equal(#HeroRegistry.starterIds, 4)
	expect.truthy(#HeroRegistry.order >= 4, "registry has the starters")
	for _, id in HeroRegistry.starterIds do
		expect.truthy(HeroRegistry.byId[id], `missing starter {id}`)
	end
	expect.truthy(HeroRegistry.byId[HeroRegistry.defaultId], "default hero exists")
end

cases["every hero has 4 M1s, 4 skills, 4 surge skills and a weight class"] = function()
	for _, hero in HeroRegistry.order do
		expect.equal(#hero.m1.chain, 4, `{hero.id} chain`)
		expect.equal(#hero.skills, 4, `{hero.id} skills`)
		expect.equal(#hero.surge.skills, 4, `{hero.id} surge skills`)
		expect.truthy(HeroRegistry.knockbackTaken[hero.weight], `{hero.id} weight`)
		expect.truthy(hero.walkSpeed >= 12 and hero.walkSpeed <= 22, `{hero.id} walk speed`)
	end
end

cases["move ids are unique and namespaced by hero"] = function()
	local seen = {}
	for _, hero in HeroRegistry.order do
		for _, move in MoveLookup.all(hero) do
			expect.truthy(seen[move.id] == nil, `duplicate move id {move.id}`)
			seen[move.id] = true
			expect.equal(string.sub(move.id, 1, #hero.id + 1), hero.id .. ".", `{move.id} prefix`)
		end
	end
end

cases["moves are well formed: hits inside the move, sane numbers, something to do"] = function()
	for _, hero in HeroRegistry.order do
		for _, move in MoveLookup.all(hero) do
			local label = `{hero.id}/{move.id}`
			expect.truthy(move.duration > 0 and move.duration <= 2, `{label} duration`)
			expect.truthy(move.cooldown >= 0 and move.cooldown <= 30, `{label} cooldown`)
			expect.truthy(#move.name > 0 and #move.hint > 0, `{label} name/hint`)
			local acts = move.hits ~= nil or move.projectiles ~= nil or move.selfStatus ~= nil or move.effect ~= nil
			expect.truthy(acts, `{label} does nothing`)
			for _, hit in move.hits or {} do
				expect.truthy(hit.at >= 0 and hit.at <= move.duration, `{label} hit timing`)
				expect.truthy(hit.damage >= 0 and hit.damage <= 25, `{label} damage`)
				expect.truthy(hit.stun >= 0 and hit.stun <= 1.6, `{label} stun`)
				expect.truthy((hit.ragdoll or 0) <= 1.5, `{label} ragdoll`)
				expect.truthy(hit.box ~= nil or move.box ~= nil, `{label} needs a hitbox`)
			end
			for _, projectile in move.projectiles or {} do
				expect.truthy(projectile.speed > 0 and projectile.range > 0, `{label} projectile motion`)
				expect.truthy(projectile.range / projectile.speed <= Config.Projectile.MaxLifetime, `{label} lifetime`)
				expect.truthy((projectile.count or 1) <= 8, `{label} count`)
			end
		end
	end
end

cases["display names come from HeroNames and avoid cleared-out names"] = function()
	local HeroNames = require("../src/shared/Data/HeroNames")
	-- Names dropped in the 2026-10-22 clearance pass (clash with existing comics/film characters).
	local retired = {
		"bulwark",
		"veil",
		"lodestone",
		"onyx",
		"kestrel",
		"pip",
		"tinkerbit",
		"fuse",
		"lucid",
		"pocket titan",
		"vibrafang",
	}
	-- Move names retired in Claude's move-name check (R025).
	local retiredMoves = {
		"last stand",
		"ant hop",
		"pocket rush",
		"night shift",
		"stinger tap",
		"ten halos",
		"psy wave",
		"mirror veil",
		"grand fuse",
		"lodestar crush",
		"kinetic nova",
		"hopscotch", -- clashes with a kids' coding platform; the hero is Skipstep (id Hopscotch)
	}
	for _, hero in HeroRegistry.order do
		expect.equal(hero.name, HeroNames[hero.id], `{hero.id} display name`)
		for _, word in retired do
			expect.truthy(string.lower(hero.name) ~= word, `{hero.id} uses retired name {word}`)
		end
		local names = { string.lower(hero.surge.name) }
		for _, move in MoveLookup.all(hero) do
			table.insert(names, string.lower(move.name))
		end
		for _, name in names do
			for _, retiredName in retiredMoves do
				expect.truthy(name ~= retiredName, `{hero.id} uses retired move name {retiredName}`)
			end
		end
	end
end

-- names-r1 (2026-10-23): Steel and Swing had reused Talonix's "Overclock" and "Skyline Drop". A move or Surge
-- name now belongs to one hero only. The shared Launcher and Downslam (Common, every hero) are the one exception,
-- M1 chain hits may repeat inside a kit ("Spark Jab, Spark Jab"), and a Surge may share its own finisher's name.
cases["names-r1: no move or Surge name is shared between heroes or repeated inside a kit"] = function()
	local SHARED = { ["M1.Launcher"] = "Launcher", ["M1.Slam"] = "Downslam" }
	local owner: { [string]: string } = {}
	local heroNames: { [string]: string } = {}
	local function claim(name: string, heroId: string, what: string)
		local key = string.lower(name)
		local prev = owner[key]
		expect.truthy(prev == nil or prev == heroId, `{what} "{name}" is used by both {prev} and {heroId}`)
		owner[key] = heroId
	end
	for _, hero in HeroRegistry.order do
		local key = string.lower(hero.name)
		expect.truthy(heroNames[key] == nil, `hero name "{hero.name}" is used twice`)
		heroNames[key] = hero.id
		local seenInKit: { [string]: string } = {}
		local shared = 0
		for _, move in MoveLookup.all(hero) do
			local suffix = string.sub(move.id, #hero.id + 2)
			if SHARED[suffix] then
				expect.equal(move.name, SHARED[suffix], `{move.id} keeps the shared name`)
				shared += 1
			else
				claim(move.name, hero.id, `move {move.id}`)
				if not string.match(suffix, "^M1%.%d+$") then
					local lower = string.lower(move.name)
					expect.truthy(
						seenInKit[lower] == nil,
						`{hero.id}: "{move.name}" on {seenInKit[lower]} and {move.id}`
					)
					seenInKit[lower] = move.id
				end
			end
		end
		expect.equal(shared, 2, `{hero.id} has the shared Launcher and Downslam`)
		claim(hero.surge.name, hero.id, `{hero.id} Surge`)
	end
	for key, heroId in heroNames do
		local moveOwner = owner[key]
		expect.truthy(moveOwner == nil or moveOwner == heroId, `hero name of {heroId} is a move name of {moveOwner}`)
	end
	-- The names-r1 renames themselves.
	local byId = {}
	for _, hero in HeroRegistry.order do
		byId[hero.id] = hero
	end
	expect.equal(byId.Steel.surge.name, "Max Output")
	expect.equal(byId.Swing.surge.name, "Rooftop Run")
	expect.equal(byId.Talonix.surge.name, "Overclock")
	local function moveName(hero, id: string): string?
		for _, move in MoveLookup.all(hero) do
			if move.id == id then
				return move.name
			end
		end
		return nil
	end
	expect.equal(moveName(byId.Swing, "Swing.SkylineDrop"), "Rooftop Drop")
	expect.equal(moveName(byId.Talonix, "Talonix.SurgeFinisher"), "Skyline Drop")
	expect.equal(byId.Shield.name, "Shieldwright")
	expect.equal(byId.Storm.name, "Stormanvil")
end

cases["every move passes the server move limits (Validate.move)"] = function()
	local Validate = require("../src/shared/Logic/Validate")
	for _, hero in HeroRegistry.order do
		for _, move in MoveLookup.all(hero) do
			local ok, reason = Validate.move(move)
			expect.truthy(ok, `{move.id} fails server limits: {reason}`)
		end
	end
	local bad: any = { duration = 0.5, cooldown = 1, box = { x = 500, y = 6, z = 6, forward = 3 }, hits = {} }
	expect.equal(select(2, Validate.move(bad)), "box")
	bad = {
		duration = 0.5,
		cooldown = 1,
		box = { x = 5, y = 6, z = 6, forward = 3 },
		hits = { { at = 0.1, damage = 5, stun = 9 } },
	}
	expect.equal(select(2, Validate.move(bad)), "hit stun")
end

cases["surge M1 multiplier matches config"] = function()
	for _, hero in HeroRegistry.order do
		expect.equal(hero.surge.m1Multiplier, Config.Surge.M1Multiplier, hero.id)
	end
end

cases["names are original (no borrowed franchise words)"] = function()
	local banned = { "iron", "captain", "thor", "hulk", "avenger", "marvel", "stark", "vibra", "mjolnir", "shield of" }
	for _, hero in HeroRegistry.order do
		local text = string.lower(hero.name .. " " .. hero.tagline)
		for _, move in MoveLookup.all(hero) do
			text ..= " " .. string.lower(move.name .. " " .. move.hint)
		end
		for _, word in banned do
			expect.truthy(string.find(text, word, 1, true) == nil, `{hero.id} uses "{word}"`)
		end
	end
end

cases["Jadewind (id Tenfold) follows the R034 design: spear, teal/white, spirals, Spiral Gale"] = function()
	local hero = HeroRegistry.byId.Tenfold
	expect.truthy(hero, "Tenfold is registered")
	expect.equal(hero.name, "Jadewind")
	expect.equal(hero.motif, "Cyclone")
	expect.equal(hero.surge.name, "Spiral Gale")
	expect.equal(hero.tier > 0, true) -- not a free starter
	local names = {}
	for _, move in MoveLookup.all(hero) do
		table.insert(names, string.lower(move.name .. " " .. move.hint))
		if move.id == "Tenfold.OrbitDance" then
			expect.truthy(move.box and move.box.forward == 0, "Orbit Dance is an all-around sweep")
		end
	end
	local text = table.concat(names, " ")
	for _, banned in { "staff", "bo", "fan", "fans", "ring", "rings", "halo", "halos", "ten", "tenfold" } do
		expect.truthy(not string.find(text, `%f[%a]{banned}%f[%A]`), `Jadewind kit mentions "{banned}"`)
	end
	-- Teal/white/silver: no green-dominant main colors.
	for _, key in { "primary", "glow", "aura" } do
		local rgb = (hero.palette :: any)[key]
		expect.truthy(not (rgb[2] > rgb[1] + 60 and rgb[2] > rgb[3] + 60), `{key} reads green-jade`)
	end
end

cases["R353 Option B: the Downslam hint matches the one-slam-per-knockdown rule"] = function()
	for _, hero in HeroRegistry.order do
		local slam = (hero.m1 :: any).slam
		if slam then
			expect.truthy(
				not string.find(slam.hint, "standing targets"),
				`{hero.id} slam hint still says standing only`
			)
			expect.truthy(
				string.find(slam.hint, "One slam per knockdown", 1, true),
				`{hero.id} slam hint names the rule`
			)
			expect.equal(slam.name, "Downslam") -- the move keeps its name
		end
	end
end

return cases
