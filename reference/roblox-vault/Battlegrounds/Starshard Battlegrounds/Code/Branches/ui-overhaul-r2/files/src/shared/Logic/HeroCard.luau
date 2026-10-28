--!strict
-- Hero picker card data (codex/ui-polish, TikTok triage "cards"): name, a role pill and segmented stat bars.
-- Display only: the bars are a reading of the existing move data relative to the roster (1-5 segments); they
-- never feed combat and changing them changes nothing in balance.
--
-- No rarity, ever (Christian ethics guide: no manipulative monetization). A card has no rarity, tier, price, odds
-- or "legendary"-style field; Hero.tier is the Shards price tier and stays off the card. The fields are fixed by
-- HeroCard.FIELDS, and the spec checks every card against it.
local Types = require("../Data/Types")

export type Stat = { label: string, value: number } -- value = filled segments, 1..SEGMENTS

export type Card = {
	id: string,
	name: string,
	role: string,
	rolePill: string,
	tagline: string,
	difficulty: number,
	stats: { Stat },
}

local HeroCard = {}

HeroCard.SEGMENTS = 5
HeroCard.STATS = table.freeze({ "POWER", "SPEED", "RANGE" })
HeroCard.FIELDS = table.freeze({ "id", "name", "role", "rolePill", "tagline", "difficulty", "stats" })

local NO_HITS: { Types.Hit } = {}
local NO_SHOTS: { Types.Projectile } = {}

local function hitDamage(hits: { Types.Hit }?): number
	local total = 0
	for _, hit in hits or NO_HITS do
		total += hit.damage
	end
	return total
end

-- Damage one use of every skill can deal (hits, follow-up steps, every projectile in a volley).
local function power(hero: Types.Hero): number
	local total = 0
	for _, move in hero.skills do
		total += hitDamage(move.hits)
		if move.followUp then
			total += hitDamage(move.followUp.hits)
		end
		for _, shot in move.projectiles or NO_SHOTS do
			total += shot.damage * (shot.count or 1)
		end
	end
	return total
end

-- Furthest a skill reaches, in studs: a projectile's range, or a melee box's front edge plus any rush.
local function reach(hero: Types.Hero): number
	local best = 0
	for _, move in hero.skills do
		for _, shot in move.projectiles or NO_SHOTS do
			best = math.max(best, shot.range)
		end
		local box = move.box
		if box then
			best = math.max(best, box.forward + box.z / 2 + (move.rush or 0))
		end
	end
	return best
end

local function segments(value: number, low: number, high: number): number
	if high <= low then
		return 3
	end
	return 1 + math.floor((value - low) / (high - low) * (HeroCard.SEGMENTS - 1) + 0.5)
end

-- Cards for a roster, in its order. Stats are relative to this roster (the strongest reading gets 5 segments).
function HeroCard.build(heroes: { Types.Hero }): { Card }
	local raw: { { number } } = {}
	local low = { math.huge, math.huge, math.huge }
	local high = { -math.huge, -math.huge, -math.huge }
	for index, hero in heroes do
		local values = { power(hero), hero.walkSpeed, reach(hero) }
		raw[index] = values
		for stat = 1, 3 do
			low[stat] = math.min(low[stat], values[stat])
			high[stat] = math.max(high[stat], values[stat])
		end
	end
	local cards: { Card } = {}
	for index, hero in heroes do
		local stats: { Stat } = {}
		for stat, label in HeroCard.STATS do
			table.insert(stats, { label = label, value = segments(raw[index][stat], low[stat], high[stat]) })
		end
		table.insert(cards, {
			id = hero.id,
			name = hero.name,
			role = hero.role :: string,
			rolePill = string.upper(hero.role),
			tagline = hero.tagline,
			difficulty = hero.difficulty,
			stats = stats,
		})
	end
	return cards
end

-- The card / details button: SELECT previews a hero, PLAY asks the server to equip it (the picker flow is
-- unchanged: only the server's HeroSelected Ok equips).
function HeroCard.action(owned: boolean, equipped: boolean, pending: boolean): string
	return if not owned then "LOCKED" elseif pending then "JOINING…" elseif equipped then "PLAYING ✓" else "PLAY"
end

-- codex/ui-overhaul-r1: one plain line per role so a new player knows how a hero plays before reading moves.
-- Display only (not a card field: HeroCard.FIELDS stays fixed).
HeroCard.ROLE_BLURBS = table.freeze({
	Bruiser = "Tough up close. Soaks hits, wins trades.",
	Controller = "Owns space with range and zones.",
	Speedster = "Fast hit-and-run. Never stands still.",
	Striker = "Big burst combos when you get in.",
	Trickster = "Tricky setups that catch foes off guard.",
} :: { [string]: string })

function HeroCard.roleBlurb(role: string): string
	return HeroCard.ROLE_BLURBS[role] or "A Starshard hero."
end

function HeroCard.stars(difficulty: number): string
	local count = math.clamp(math.floor(difficulty), 0, 3)
	return string.rep("★", count) .. string.rep("☆", 3 - count)
end

-- codex/ui-overhaul-r2: the big letters on a portrait picker tile (our own art: the hero's initials on its
-- colour, no images). Up to two initials ("Talonix" -> "T", "Iron Wake" -> "IW"); "?" when there are none.
function HeroCard.monogram(name: string): string
	local letters = {}
	for word in string.gmatch(name, "%a+") do
		table.insert(letters, string.upper(string.sub(word, 1, 1)))
		if #letters == 2 then
			break
		end
	end
	return if #letters == 0 then "?" else table.concat(letters)
end

return table.freeze(HeroCard)
