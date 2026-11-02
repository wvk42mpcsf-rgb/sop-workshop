-- codex/title-full-name: player-facing text names the game "Starshard Battlegrounds" in full, never "Starshard" alone
-- (Claude - Title Screen Starshard 2026-10-23: keeps clear of "Starshard Brigands"). Place names like the
-- "Starshard Spire" district and the plaza landmark part are not the game title and stay as they are.
local fs = require("@lune/fs")
local HeroCard = require("../src/shared/Logic/HeroCard")
local Logic = require("../src/shared/Logic/OnboardingLogic")
local expect = require("./lib/expect")

local cases = {}

local TITLE = "Starshard Battlegrounds"
-- "Starshard" as a word, followed by something other than " Battlegrounds" (or by nothing at all).
local ALLOWED_AFTER = { " Battlegrounds", " Spire" }

local function aloneUses(text: string): { string }
	local found = {}
	local start = 1
	while true do
		local i, j = string.find(text, "%f[%w]Starshard%f[%W]", start)
		if not i then
			break
		end
		local rest = string.sub(text, j + 1)
		local ok = false
		for _, after in ALLOWED_AFTER do
			if string.sub(rest, 1, #after) == after then
				ok = true
			end
		end
		if not ok then
			table.insert(found, string.sub(text, math.max(1, i - 12), j + 14))
		end
		start = j + 1
	end
	return found
end

cases["the scanner itself: flags 'Starshard' alone, passes the full title"] = function()
	expect.equal(#aloneUses("Welcome to Starshard!"), 1)
	expect.equal(#aloneUses("A Starshard hero."), 1)
	expect.equal(#aloneUses("Starshard"), 1)
	expect.equal(#aloneUses(`Welcome to {TITLE}!`), 0)
	expect.equal(#aloneUses("StarshardHud and Starshards"), 0, "identifiers and plurals are not the title")
	expect.equal(#aloneUses("Starshard Spire"), 0, "the district name is a place, not the game")
end

cases["tutorial intro and done cards use the full game name"] = function()
	expect.equal(Logic.INTRO.title, TITLE)
	expect.truthy(
		#Logic.INTRO.title <= 28 and #Logic.INTRO.detail <= Logic.DETAIL_MAX.Touch,
		"intro still fits a phone"
	)
	local texts = { Logic.INTRO.title, Logic.INTRO.detail, Logic.DONE.title, Logic.DONE.detail }
	for _, device in { "Keyboard", "Gamepad", "Touch" } do
		for _, step in Logic.STEPS do
			local p = Logic.prompt(device, step)
			table.insert(texts, p.title)
			table.insert(texts, p.detail)
		end
	end
	for _, text in texts do
		expect.equal(#aloneUses(text), 0, `"{text}" says Starshard alone`)
	end
end

cases["hero card blurbs (and the unknown-role fallback) use the full game name"] = function()
	for role, blurb in HeroCard.ROLE_BLURBS do
		expect.equal(#aloneUses(blurb), 0, `{role}: "{blurb}"`)
	end
	local fallback = HeroCard.roleBlurb("NoSuchRole")
	expect.equal(#aloneUses(fallback), 0, `fallback "{fallback}"`)
	expect.truthy(string.find(fallback, TITLE, 1, true) ~= nil, "fallback names the game in full")
end

-- Every quoted string literal in the client UI and shared logic/data: none says "Starshard" alone.
-- Instance names ("Starshard" part, "Starshard/CrystalMesh" kit hook) live in server world-building code and
-- are not shown to players, so the scan covers the player-facing folders only.
cases["no player-facing string literal says 'Starshard' alone"] = function()
	local roots = { "src/client", "src/shared/Logic", "src/shared/Data" }
	local bad = {}
	local function scan(dir: string)
		for _, name in fs.readDir(dir) do
			local path = `{dir}/{name}`
			if fs.isDir(path) then
				scan(path)
			elseif string.sub(name, -5) == ".luau" and name ~= "Net.luau" then
				for line in string.gmatch(fs.readFile(path), "[^\n]+") do
					if not string.match(line, "^%s*%-%-") then
						for literal in string.gmatch(line, '"([^"\n]*)"') do
							for _, hit in aloneUses(literal) do
								table.insert(bad, `{path}: {hit}`)
							end
						end
						for literal in string.gmatch(line, "`([^`\n]*)`") do
							for _, hit in aloneUses(literal) do
								table.insert(bad, `{path}: {hit}`)
							end
						end
					end
				end
			end
		end
	end
	for _, root in roots do
		scan(root)
	end
	expect.equal(#bad, 0, table.concat(bad, " | "))
end

return cases
