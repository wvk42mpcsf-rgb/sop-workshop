-- Roster homage pass (2026-10-23): no in-game string may carry a Marvel name, title or catchphrase. The list
-- lives in tests/lib/ipBlocklist.luau (easy to extend); matching is by whole word/phrase, so approved names that
-- share a common word ("Steel Genius", "Stormanvil", "Shieldwright") never false-flag. names-r1 (2026-10-23)
-- added Claude's Name Screen §4 entries ("Star Soldier", "Storm King", "Super Soldier" and the R280 list).
local fs = require("@lune/fs")
local Blocklist = require("./lib/ipBlocklist")
local HeroNames = require("../src/shared/Data/HeroNames")
local HeroRegistry = require("../src/shared/Data/HeroRegistry")
local expect = require("./lib/expect")

local cases = {}

local function walkStrings(value: any, path: string, out: { { path: string, text: string } }, seen: { [any]: boolean })
	if type(value) == "string" then
		table.insert(out, { path = path, text = value })
	elseif type(value) == "table" and not seen[value] then
		seen[value] = true
		for key, child in value do
			if type(key) == "string" then
				table.insert(out, { path = `{path}<key>`, text = key })
			end
			walkStrings(child, `{path}.{tostring(key)}`, out, seen)
		end
	end
end

cases["matcher: whole names and phrases, folded spaces/hyphens, never a bare common word"] = function()
	for _, bad in
		{
			"Iron Man",
			"ironman",
			"IRON-MAN",
			"Iron_Man suit",
			"Spider-Man",
			"spiderman",
			"Captain America",
			"captainamerica",
			"Thor",
			"Doom",
			"Doctor Doom!",
			"Wolverine",
			"Avengers",
			"Marvel",
			"Stark",
			"Rogers",
			"Parker",
			"Logan",
			"Asgard",
			"The Iron Tyrant",
			"Mystic Master",
			-- graphics-r1 (R271 gaps): look-alikes and the added full names
			"Sp1der-Man",
			"Wolver1ne",
			"Ir0n Man",
			"7HOR",
			"Winter Soldier",
			"Scarlet Witch",
			-- names-r1: Claude's Name Screen §4
			"Star Soldier",
			"STORM-KING",
			"Super Soldier",
			"Last Stand",
			"Overdrive",
			"Armor Overdrive",
			"Undying Animal",
			"Feral Leap",
			"Pentagram",
			"Devious Exchange",
			"Web-Swing",
			"webswing",
		}
	do
		expect.truthy(Blocklist.find(bad) ~= nil, `should flag "{bad}"`)
	end
	for _, ok in
		{
			"iron",
			"Iron grip",
			"Ironclad",
			"environment",
			"Steel Genius",
			"Shieldwright",
			"Stormanvil",
			"Max Output",
			"Rooftop Run",
			"Rooftop Drop",
			"Stormy kingdom",
			"Last standing",
			"Rift Sage",
			"Rune Emperor",
			"Wild Claw",
			"Sky Swinger",
			"Thorn",
			"Thunder Hop",
			"Doomsday clock",
			"Starkly lit",
			"Mystic",
			"Master",
			"Shield",
			"The thing is",
			"100 Shards",
			"Ready in 3",
			"Soldier of winter",
		}
	do
		expect.equal(Blocklist.find(ok), nil, `must not flag "{ok}"`)
	end
end

cases["blocklist entries are lowercase, unique and non-empty (easy to extend)"] = function()
	local seen = {}
	for _, entry in Blocklist.BLOCKED do
		expect.truthy(#entry > 0, "empty entry")
		expect.equal(entry, string.lower(entry), `{entry} lowercase`)
		expect.truthy(seen[entry] == nil, `duplicate {entry}`)
		seen[entry] = true
	end
	expect.truthy(#Blocklist.BLOCKED >= 13, "at least the brief's examples")
	-- A one-off extension list works the same way.
	expect.equal(Blocklist.find("Meet Zorblax", { "zorblax" }), "zorblax")
end

cases["every hero name and every string in hero data is clear of the blocklist"] = function()
	for id, name in HeroNames do
		expect.equal(Blocklist.find(name), nil, `HeroNames.{id} = "{name}"`)
	end
	for _, hero in HeroRegistry.order do
		local strings = {}
		walkStrings(hero, hero.id, strings, {})
		for _, item in strings do
			local hit = Blocklist.find(item.text)
			expect.truthy(hit == nil, `{item.path} "{item.text}" contains blocked "{hit}"`)
		end
	end
end

cases["every string literal in src/ (UI text, notices, data) is clear of the blocklist"] = function()
	local files = {}
	local function walk(dir: string)
		for _, name in fs.readDir(dir) do
			local path = `{dir}/{name}`
			if fs.isDir(path) then
				walk(path)
			elseif string.match(name, "%.luau?$") then
				table.insert(files, path)
			end
		end
	end
	walk("src")
	expect.truthy(#files > 50, "found the source tree")
	local scanned = 0
	for _, path in files do
		for _, literal in Blocklist.stringLiterals(fs.readFile(path)) do
			scanned += 1
			local hit = Blocklist.find(literal)
			expect.truthy(hit == nil, `{path}: "{literal}" contains blocked "{hit}"`)
		end
	end
	expect.truthy(scanned > 1000, `scanned {scanned} literals`)
end

cases["literal scanner skips comments and reads every quote style"] = function()
	local src = "local a = \"Iron Man\" -- Thor\n--[[ Doom ]]\nlocal b = `hi {x}` local c = [[Logan]] local d = 'q\\'s'"
	local found = Blocklist.stringLiterals(src)
	expect.equal(#found, 4)
	expect.equal(found[1], "Iron Man")
	expect.equal(found[3], "Logan")
	expect.equal(Blocklist.find(table.concat(found, " ")), "iron man")
end

cases["graphics-r1 (R271 gaps): escapes, interpolations and .. joins can't hide a blocked name"] = function()
	local function flagged(src: string): boolean
		for _, literal in Blocklist.stringLiterals(src) do
			if Blocklist.find(literal) then
				return true
			end
		end
		return false
	end
	expect.truthy(flagged('local a = "Iron\\32Man"'), "decimal escape")
	expect.truthy(flagged('local a = "\\u{54}hor"'), "unicode escape")
	expect.truthy(flagged('local a = "\\x54hor"'), "hex escape")
	expect.truthy(flagged('local a = "Iron" .. " Man"'), "a .. join")
	expect.truthy(flagged('local a = "Captain " ..\n\t"Amer" .. "ica"'), "a chained join across lines")
	expect.truthy(flagged('local a = `Hi {if x then `Thor` else ""}`'), "a nested backtick literal")
	expect.truthy(flagged('local a = `{names["Logan"]} wins`'), "a literal inside an interpolation")
	-- controls: separate literals that aren't joined, and a plain common phrase
	expect.truthy(not flagged('local a = "Iron" local b = "Man"'), "not joined without ..")
	expect.truthy(not flagged('local a = "The thing is"'), "a plain phrase")
end

return cases
