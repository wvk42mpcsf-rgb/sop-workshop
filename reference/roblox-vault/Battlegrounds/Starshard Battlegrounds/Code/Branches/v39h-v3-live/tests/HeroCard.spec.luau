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
	expect.equal(HeroCard.roleBlurb("Nope"), "A Starshard Battlegrounds hero.")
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

cases["R274: every picker tile has a distinct monogram (no duplicate SS) of at most 3 characters"] = function()
	local names = {}
	for _, card in HeroCard.build(HeroRegistry.order) do
		table.insert(names, card.name)
	end
	local marks = HeroCard.monograms(names)
	local seen = {}
	for _, name in names do
		local mark = marks[name]
		expect.truthy(mark ~= nil and #mark >= 1 and #mark <= 3, name)
		expect.truthy(not seen[mark], `{name}: monogram {mark} is unique`)
		seen[mark] = true
	end
	local pair = HeroCard.monograms({ "Sun Spinner", "Sky Swinger" })
	expect.equal(pair["Sun Spinner"], "SS")
	expect.equal(pair["Sky Swinger"], "SW")
end

cases["R274: move glyphs outside ASCII / Latin-1 fall back to the move's initials (no empty squares)"] = function()
	expect.equal(HeroCard.safeGlyph("»", "Dash Strike"), "»")
	expect.equal(HeroCard.safeGlyph("M1", "Jab"), "M1")
	expect.equal(HeroCard.safeGlyph("✹", "Star Burst"), "SB")
	expect.equal(HeroCard.safeGlyph(nil, "Vent"), "V")
	for _, hero in HeroRegistry.order do
		for _, list in { hero.skills, hero.surge.skills } do
			for _, move in list do
				local shown = HeroCard.safeGlyph(move.glyph, move.name)
				for _, code in utf8.codes(shown) do
					expect.truthy(code <= 0xFF, `{hero.name} {move.name}: {shown}`)
				end
			end
		end
	end
end

cases["R274: ghost buttons are flat and the cooldown dim leaves the move name bright (source scan)"] = function()
	local fs = require("@lune/fs")
	local theme = string.gsub(fs.readFile("src/client/UI/Theme.luau"), "%-%-[^\n]*", "")
	expect.truthy(string.find(theme, "gradient.Enabled = not ghost", 1, true) ~= nil, "flat ghost")
	local hud = string.gsub(fs.readFile("src/client/UI/Hud.luau"), "%-%-[^\n]*", "")
	-- graphics-r1 (UI Study 4.1): the hotbar dropped the glyph (name only, so no tofu can show); the cooldown is a
	-- top-anchored fill under the name (ZIndex 2 < 4), so the move name stays bright while cooling.
	expect.equal(string.find(hud, "glyph.Text", 1, true), nil, "no glyph on the hotbar")
	expect.truthy(string.find(hud, 'Name = "Cooldown",', 1, true) ~= nil, "top-anchored cooldown fill")
	expect.truthy(
		string.find(hud, 'put(slot.drain, "Size", UDim2.fromScale(1, remaining))', 1, true) ~= nil,
		"fill height"
	)
end

return cases
