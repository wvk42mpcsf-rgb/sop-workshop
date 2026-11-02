--!strict
-- IP blocklist for in-game text (roster homage pass, 2026-10-23). Test-only: this list never ships in the place.
-- To extend it, add a lowercase name or phrase to BLOCKED. Matching is by WHOLE words/phrases, so:
--   "iron man" catches "Iron Man", "IRON-MAN", "Iron_Man" and "ironman" (spaces, hyphens and underscores fold)
--   but never the bare word "iron", "Ironclad", "Steel Genius", "Stormanvil" or "Shieldwright".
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
	-- graphics-r1 (R271 gaps): more full names. Never "the thing" / "thing" ("The thing is" must stay clear).
	"winter soldier",
	"scarlet witch",
	-- names-r1 (2026-10-23): Claude's Name Screen §4 (two former working names, a title, and the R280 move list).
	"star soldier",
	"storm king",
	"super soldier",
	"last stand",
	"overdrive",
	"armor overdrive",
	"undying animal",
	"feral leap",
	"pentagram",
	"devious exchange",
	"web swing",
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

-- graphics-r1 (R271 gap a): look-alike digits and symbols fold to letters ("Sp1der-Man", "Ir0n Man", "Wolver1ne").
local LEET: { [string]: string } = {
	["0"] = "o",
	["1"] = "i",
	["3"] = "e",
	["4"] = "a",
	["5"] = "s",
	["7"] = "t",
	["@"] = "a",
	["$"] = "s",
}

function Blocklist.fold(text: string): string
	return (string.gsub(string.lower(text), "[013457@%$]", LEET))
end

local function findIn(hay: string, list: { string }): string?
	for _, entry in list do
		for _, form in forms(entry) do
			if string.find(hay, ` {form} `, 1, true) then
				return entry
			end
		end
	end
	return nil
end

-- The first blocked entry `text` contains as a whole word or phrase, or nil when clean. Checks the text as written
-- and with look-alike characters folded.
function Blocklist.find(text: string, list: { string }?): string?
	local entries = list or Blocklist.BLOCKED
	return findIn(Blocklist.normalize(text), entries) or findIn(Blocklist.normalize(Blocklist.fold(text)), entries)
end

-- graphics-r1 (R271 gap b): a backslash escape decoded to the text it puts in the string. Returns the decoded text
-- and the index just past the escape. `i` points at the backslash.
local SIMPLE: { [string]: string } = {
	n = "\n",
	t = "\t",
	r = "\r",
	a = " ",
	b = " ",
	f = " ",
	v = " ",
	["\\"] = "\\",
	['"'] = '"',
	["'"] = "'",
	["`"] = "`",
	["{"] = "{",
	["}"] = "}",
	["\n"] = "\n",
}

local function escape(source: string, i: number): (string, number)
	local e = string.sub(source, i + 1, i + 1)
	if SIMPLE[e] then
		return SIMPLE[e], i + 2
	end
	local digits = string.match(source, "^%d%d?%d?", i + 1)
	if digits then
		local code = tonumber(digits) :: number
		return if code < 256 then string.char(code) else " ", i + 1 + #digits
	end
	local hex = string.match(source, "^x(%x%x)", i + 1)
	if hex then
		return string.char(tonumber(hex, 16) :: number), i + 4
	end
	local uni = string.match(source, "^u{(%x+)}", i + 1)
	if uni then
		local code = tonumber(uni, 16) :: number
		local ok, char = pcall(utf8.char, code)
		return if ok then char else " ", i + 3 + #uni + 1
	end
	if e == "z" then
		local stop = string.find(source, "[^%s]", i + 2) or #source + 1
		return "", stop
	end
	return e, i + 2
end

local skipString: (source: string, i: number, quote: string, out: { string }?) -> (string, number)

-- R271 gap c: the expression inside a backtick string's `{...}`, up to its matching brace (nested braces and
-- strings, including nested backtick strings, skipped). `i` points just past the "{". Returns the index of "}".
local function skipExpression(source: string, i: number, out: { string }): number
	local depth = 1
	local start = i
	local n = #source
	while i <= n do
		local c = string.sub(source, i, i)
		if c == '"' or c == "'" or c == "`" then
			local _, after = skipString(source, i, c, nil)
			i = after
		elseif c == "{" then
			depth += 1
			i += 1
		elseif c == "}" then
			depth -= 1
			if depth == 0 then
				break
			end
			i += 1
		else
			i += 1
		end
	end
	for _, nested in Blocklist.stringLiterals(string.sub(source, start, i - 1)) do
		table.insert(out, nested)
	end
	return i
end

-- Reads one quoted literal starting at `i` (the opening quote). Returns the decoded text and the index just past
-- the closing quote. Literals nested in backtick interpolations go to `out` (the outer text gets a space there).
skipString = function(source: string, i: number, quote: string, out: { string }?): (string, number)
	local j = i + 1
	local n = #source
	local buf = {}
	while j <= n do
		local d = string.sub(source, j, j)
		if d == "\\" then
			local text, after = escape(source, j)
			table.insert(buf, text)
			j = after
		elseif d == quote or (d == "\n" and quote ~= "`") then
			break
		elseif d == "{" and quote == "`" then
			j = skipExpression(source, j + 1, out or {}) + 1
			table.insert(buf, " ")
		else
			table.insert(buf, d)
			j += 1
		end
	end
	return table.concat(buf), j + 1
end

-- Every string literal in a Luau source ("...", '...', `...` and [[...]] / [=[...]=]), comments skipped, escapes
-- decoded. graphics-r1 (R271 gaps): literals inside backtick `{...}` interpolations are read too, and literals
-- joined only by `..` (e.g. "Iron" .. " Man") are also emitted joined.
function Blocklist.stringLiterals(source: string): { string }
	local out: { string } = {}
	local i, n = 1, #source
	local lastEnd: number? = nil -- index just past the previous literal
	local joined: string? = nil
	local function emit(text: string, start: number, stop: number)
		table.insert(out, text)
		local between = if lastEnd then string.sub(source, lastEnd, start - 1) else nil
		if joined and between and string.match(between, "^%s*%.%.%s*$") then
			joined ..= text
			table.insert(out, joined)
		else
			joined = text
		end
		lastEnd = stop
	end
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
			local nested: { string } = {}
			local text, after = skipString(source, i, c, nested)
			emit(text, i, after)
			for _, inner in nested do
				table.insert(out, inner)
			end
			i = after
		elseif c == "[" and string.match(source, "^%[=*%[", i) then
			local eq = string.match(source, "^%[(=*)%[", i) :: string
			local close = string.find(source, `]{eq}]`, i, true)
			local stop = if close then close - 1 else n
			local after = if close then close + #eq + 2 else n + 1
			emit(string.sub(source, i + #eq + 2, stop), i, after)
			i = after
		else
			i += 1
		end
	end
	return out
end

return Blocklist
