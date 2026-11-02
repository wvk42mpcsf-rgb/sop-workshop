-- Lead Dev's Codex, 2026-10-23. Review-only R279 acceptance, copy into disposable tests/.
local B = require("./lib/ipBlocklist")
local R = require("../src/shared/Data/HeroRegistry")
local issues = {}
local function check(ok, label)
	if not ok then
		table.insert(issues, label)
		print("SHOULD FIX", label)
	end
end
-- This is a finite adversarial contract, not a legal or arbitrary dynamic-string proof.
for _, text in { "Sp1der-Man", "Wolver1ne", "Ir0n Man", "Scarlet Witch", "Winter Soldier" } do
	check(B.find(text) ~= nil, "matcher " .. text)
end
for _, text in
	{
		"Thorn",
		"Thorax",
		"Starkly lit",
		"Doomsday clock",
		"Ironclad",
		"Steel Genius",
		"Star Soldier",
		"Storm King",
		"The thing is",
	}
do
	check(B.find(text) == nil, "false positive " .. text)
end
for _, source in
	{
		[=[local name = "Iron\32Man"]=],
		[=[local name = "\u{54}hor"]=],
		[=[local name = "Iron" .. " Man"]=],
		[==[local name = `hello {`Thor`}`]==],
	}
do
	local hit = false
	for _, text in B.stringLiterals(source) do
		hit = hit or B.find(text) ~= nil
	end
	check(hit, "source-literal gap " .. source)
end
for _, source in { '-- "Thor"', '--[=[ "Iron Man" ]=]\nlocal name = "Thorn"', 'local name = "Ironclad"' } do
	for _, text in B.stringLiterals(source) do
		check(B.find(text) == nil, "comment/clean literal false positive")
	end
end
-- Keep all existing blocklist entries working; original case/separator coverage remains.
for _, entry in B.BLOCKED do
	for _, variant in
		{
			entry,
			string.upper(entry),
			(string.gsub(entry, " ", "-")),
			(string.gsub(entry, " ", "_")),
			(string.gsub(entry, " ", "")),
		}
	do
		check(B.find(variant) ~= nil, "existing entry " .. variant)
	end
end
local surgeNames, moveNames = {}, {}
for _, hero in R.order do
	local function unique(map, name, label)
		local key = string.lower(name)
		check(
			map[key] == nil or map[key] == hero.id,
			"duplicate " .. label .. " " .. name .. " / " .. (map[key] or "") .. " / " .. hero.id
		)
		map[key] = hero.id
	end
	unique(surgeNames, hero.surge.name, "Surge")
	for _, move in hero.skills do
		unique(moveNames, move.name, "move")
	end
	for _, move in hero.surge.skills do
		unique(moveNames, move.name, "move")
	end
end
check(#R.order == 15, "15 heroes retained")
print("R279 scanner/name issues", #issues)
assert(#issues == 0, "R271 SHOULD FIX acceptance remains open; see individual failures")
