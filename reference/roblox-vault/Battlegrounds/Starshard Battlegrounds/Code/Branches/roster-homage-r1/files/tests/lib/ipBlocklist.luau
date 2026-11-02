--!strict
-- IP blocklist for in-game text (roster homage pass, 2026-10-23). Test-only: this list never ships in the place.
-- To extend it, add a lowercase name or phrase to BLOCKED. Matching is by WHOLE words/phrases, so:
--   "iron man" catches "Iron Man", "IRON-MAN", "Iron_Man" and "ironman" (spaces, hyphens and underscores fold)
--   but never the bare word "iron", "Ironclad", "Steel Genius", "Star Soldier" or "Storm King".
--   "thor" catches "Thor" but not "Thorn" or "Thunder"; "doom" catches "Doom" but not "Doomsday".
-- Common words are deliberately NOT here (iron, steel, star, storm, shield, mystic, rune, claw, thing, falcon...):
-- a common word is not an IP problem by itself, only the names and phrases below are.
local Blocklist = {}

Blocklist.BLOCKED = table.freeze({
	-- Brand, team and title
	"marvel",
	"avengers",
	"avenger",
	"avengers assemble",
	"avengers doomsday",
	"mcu",
	"x men",
	"fantastic four",
	"thunderbolts",
	-- Shield-throwing super soldier
	"captain america",
	"steve rogers",
	"rogers",
	"vibranium",
	-- Thunder god
	"thor",
	"odinson",
	"mjolnir",
	"stormbreaker",
	"asgard",
	"asgardian",
	"god of thunder",
	-- Armored tech genius
	"iron man",
	"tony stark",
	"stark",
	"arc reactor",
	"unibeam",
	"repulsor",
	"i am iron man",
	"iron patriot",
	"war machine",
	-- Web-slinger
	"spider man",
	"spidey",
	"peter parker",
	"parker",
	"web slinger",
	"spider sense",
	"friendly neighborhood",
	"with great power",
	-- Armored sorcerer-king villain (Iron Tyrant is an existing nickname/title for him: swapped out)
	"doom",
	"doctor doom",
	"dr doom",
	"victor von doom",
	"von doom",
	"latveria",
	"iron tyrant",
	-- Sorcerer (Mystic Master / Mystic Masters are existing licensed titles: swapped out)
	"doctor strange",
	"dr strange",
	"stephen strange",
	"sorcerer supreme",
	"master of the mystic arts",
	"mystic master",
	"mystic masters",
	"kamar taj",
	"eye of agamotto",
	-- Clawed mutant
	"wolverine",
	"logan",
	"adamantium",
	"snikt",
	"berserker rage",
	-- Other confirmed Doomsday cast and close variants
	"hulk",
	"hulk smash",
	"loki",
	"thanos",
	"deadpool",
	"magneto",
	"gambit",
	"nightcrawler",
	"shang chi",
	"black panther",
	"wakanda",
	"shuri",
	"black widow",
	"yelena",
	"hawkeye",
	"ant man",
	"human torch",
	"mister fantastic",
	"mr fantastic",
	"invisible woman",
	"professor x",
	"cyclops",
	"mystique",
	"namor",
	"namora",
	"bucky",
	"red guardian",
	"us agent",
	"sentry",
	"m baku",
	"infinity stone",
	"infinity stones",
	"infinity gauntlet",
	"excelsior",
})

-- Lowercase, every run of non-alphanumerics folded to one space, padded with spaces at both ends.
function Blocklist.normalize(text: string): string
	local lowered = string.lower(text)
	local spaced = string.gsub(lowered, "[^%w]+", " ")
	local trimmed = string.match(spaced, "^%s*(.-)%s*$") or ""
	return ` {trimmed} `
end

-- Both forms of a blocked entry: spaced ("iron man") and squashed ("ironman").
local function forms(entry: string): { string }
	local spaced = string.match(Blocklist.normalize(entry), "^ (.-) $") or entry
	local squashed = string.gsub(spaced, " ", "")
	if squashed == spaced then
		return { spaced }
	end
	return { spaced, squashed }
end

-- The first blocked entry `text` contains as a whole word or phrase, or nil when clean.
function Blocklist.find(text: string, list: { string }?): string?
	local hay = Blocklist.normalize(text)
	for _, entry in list or Blocklist.BLOCKED do
		for _, form in forms(entry) do
			if string.find(hay, ` {form} `, 1, true) then
				return entry
			end
		end
	end
	return nil
end

-- Every string literal in a Luau source ("...", '...', `...` and [[...]] / [=[...]=]), comments skipped.
function Blocklist.stringLiterals(source: string): { string }
	local out: { string } = {}
	local i, n = 1, #source
	while i <= n do
		local c = string.sub(source, i, i)
		if c == "-" and string.sub(source, i, i + 1) == "--" then
			local eq = string.match(source, "^%-%-%[(=*)%[", i)
			if eq then
				local close = string.find(source, `]{eq}]`, i, true)
				i = if close then close + #eq + 2 else n + 1
			else
				local nl = string.find(source, "\n", i, true)
				i = if nl then nl + 1 else n + 1
			end
		elseif c == '"' or c == "'" or c == "`" then
			local j = i + 1
			local buf = {}
			while j <= n do
				local d = string.sub(source, j, j)
				if d == "\\" then
					table.insert(buf, string.sub(source, j, j + 1))
					j += 2
				elseif d == c or (d == "\n" and c ~= "`") then
					break
				else
					table.insert(buf, d)
					j += 1
				end
			end
			table.insert(out, table.concat(buf))
			i = j + 1
		elseif c == "[" and string.match(source, "^%[=*%[", i) then
			local eq = string.match(source, "^%[(=*)%[", i) :: string
			local close = string.find(source, `]{eq}]`, i, true)
			local stop = if close then close - 1 else n
			table.insert(out, string.sub(source, i + #eq + 2, stop))
			i = if close then close + #eq + 2 else n + 1
		else
			i += 1
		end
	end
	return out
end

return Blocklist
