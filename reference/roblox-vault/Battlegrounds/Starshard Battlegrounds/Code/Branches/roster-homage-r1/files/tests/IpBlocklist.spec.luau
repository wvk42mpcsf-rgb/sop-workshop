-- Roster homage pass (2026-10-23): no in-game string may carry a Marvel name, title or catchphrase. The list
-- lives in tests/lib/ipBlocklist.luau (easy to extend); matching is by whole word/phrase, so approved names that
-- share a common word ("Steel Genius", "Star Soldier", "Storm King") never false-flag.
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
			"Star Soldier",
			"Storm King",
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

return cases
