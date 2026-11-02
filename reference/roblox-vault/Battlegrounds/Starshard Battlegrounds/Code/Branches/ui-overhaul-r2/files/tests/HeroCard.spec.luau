-- codex/ui-polish: picker cards carry a role pill and stat bars and never any rarity.
local HeroCard = require("../src/shared/Logic/HeroCard")
local HeroRegistry = require("../src/shared/Data/HeroRegistry")
local expect = require("./lib/expect")

local cases = {}

local BANNED = { "RARE", "EPIC", "LEGEND", "MYTHIC", "COMMON", "UNCOMMON", "RARITY", "GACHA", "ODDS", "LIMITED" }

cases["one card per hero, in picker order"] = function()
	local cards = HeroCard.build(HeroRegistry.order)
	expect.equal(#cards, #HeroRegistry.order)
	for i, card in cards do
		expect.equal(card.id, HeroRegistry.order[i].id)
		expect.equal(card.rolePill, string.upper(HeroRegistry.order[i].role))
	end
end

cases["cards have only whitelisted fields: no rarity, tier or price"] = function()
	local allowed = {}
	for _, key in HeroCard.FIELDS do
		allowed[key] = true
	end
	for _, card in HeroCard.build(HeroRegistry.order) do
		for key in card :: any do
			expect.truthy(allowed[key], `{card.id} unexpected field {key}`)
		end
		expect.equal((card :: any).rarity, nil)
		expect.equal((card :: any).tier, nil)
		expect.equal((card :: any).price, nil)
	end
end

cases["no rarity or gacha words anywhere on a card"] = function()
	for _, card in HeroCard.build(HeroRegistry.order) do
		local words = { card.name, card.role, card.rolePill, card.tagline }
		for _, stat in card.stats do
			table.insert(words, stat.label)
		end
		for _, text in words do
			for _, banned in BANNED do
				expect.equal(string.find(string.upper(text), banned, 1, true), nil, `{card.id}: "{text}"`)
			end
		end
	end
end

cases["stat bars are 1..5 segments and use the full range across the roster"] = function()
	local cards = HeroCard.build(HeroRegistry.order)
	for stat = 1, #HeroCard.STATS do
		local sawLow, sawHigh = false, false
		for _, card in cards do
			local value = card.stats[stat].value
			expect.truthy(value >= 1 and value <= HeroCard.SEGMENTS, `{card.id} {card.stats[stat].label} {value}`)
			expect.equal(value, math.floor(value))
			sawLow = sawLow or value == 1
			sawHigh = sawHigh or value == HeroCard.SEGMENTS
		end
		expect.truthy(sawLow and sawHigh, `{HeroCard.STATS[stat]} spans 1..5`)
	end
end

cases["a one-hero roster shows middle bars"] = function()
	local cards = HeroCard.build({ HeroRegistry.order[1] })
	for _, stat in cards[1].stats do
		expect.equal(stat.value, 3)
	end
end

cases["button text never upsells"] = function()
	expect.equal(HeroCard.action(false, false, false), "LOCKED")
	expect.equal(HeroCard.action(true, false, false), "PLAY")
	expect.equal(HeroCard.action(true, false, true), "JOINING…")
	expect.equal(HeroCard.action(true, true, false), "PLAYING ✓")
	expect.equal(HeroCard.stars(2), "★★☆")
end

cases["codex/ui-overhaul-r1: every roster role has a short plain blurb for the picker card"] = function()
	for _, hero in HeroRegistry.order do
		local blurb = HeroCard.roleBlurb(hero.role)
		expect.truthy(HeroCard.ROLE_BLURBS[hero.role] ~= nil, `{hero.id}: {hero.role} has a blurb`)
		expect.truthy(#blurb <= 44, `{hero.role}: fits two card lines ({#blurb})`)
		for _, word in { "rare", "legendary", "epic", "odds", "buy", "robux" } do
			expect.truthy(string.find(string.lower(blurb), word, 1, true) == nil, `{hero.role}: no "{word}"`)
		end
	end
	expect.equal(HeroCard.roleBlurb("Nope"), "A Starshard hero.")
end

cases["r2: portrait tiles show the hero's initials (one or two letters), never empty"] = function()
	expect.equal(HeroCard.monogram("Talonix"), "T")
	expect.equal(HeroCard.monogram("iron wake"), "IW")
	expect.equal(HeroCard.monogram("Sun Tide Rider"), "ST")
	expect.equal(HeroCard.monogram(""), "?")
	for _, hero in HeroRegistry.order do
		local mono = HeroCard.monogram(hero.name)
		expect.truthy(#mono >= 1 and #mono <= 2, hero.name)
	end
end

return cases
