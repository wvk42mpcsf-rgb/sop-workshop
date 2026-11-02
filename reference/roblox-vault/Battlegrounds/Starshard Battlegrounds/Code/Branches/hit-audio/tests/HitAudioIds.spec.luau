-- R212 hit-audio branch: the gate that stops a silent merge. Every audio role must either carry a playable
-- asset id or be listed by name in Config.Feel.Audio.PendingIds (a deliberate "a human picks this in Studio"),
-- and the core roles (the three hit layers, the whoosh, the ground thud and the two A/B heroes' tones) may never
-- be pending. So nobody can zero a sound (or add a hero without a tone entry) and merge it unnoticed, and a
-- PendingIds entry that has since been filled must be removed too.
local Config = require("../src/shared/Config")
local HitAudioLogic = require("../src/shared/Logic/HitAudioLogic")
local expect = require("./lib/expect")
local fs = require("@lune/fs")

local audio = Config.Feel.Audio :: HitAudioLogic.AudioConfig
local cases = {}

local CORE = { "Layer.Snap", "Layer.Body", "Layer.Tail", "Whoosh", "GroundThud", "HeroTone.Stone", "HeroTone.Shield" }

local function set(list: { string }): { [string]: boolean }
	local out = {}
	for _, name in list do
		out[name] = true
	end
	return out
end

cases["every zero id is listed in PendingIds, and every PendingIds entry is still zero"] = function()
	local zeros = HitAudioLogic.zeroRoles(audio)
	local pending = table.clone(audio.PendingIds)
	table.sort(pending)
	expect.equal(table.concat(zeros, ","), table.concat(pending, ","), "zero ids must match PendingIds exactly")
end

cases["core roles are never pending (three layers, whoosh, ground thud, Stone and Shield tones)"] = function()
	local zeros = set(HitAudioLogic.zeroRoles(audio))
	for _, role in CORE do
		expect.equal(zeros[role], nil, `{role} needs a verified id before merge`)
	end
end

cases["ids are positive integers in the Roblox asset range, or exactly 0"] = function()
	local function check(role: string, id: number)
		expect.truthy(type(id) == "number" and id == math.floor(id), `{role} id is an integer`)
		expect.truthy(id == 0 or (id >= 1 and id < 2 ^ 53), `{role} id is 0 or a positive asset id`)
	end
	for _, layer in audio.Layers do
		check(layer.name, layer.id)
	end
	check("Whoosh", audio.Cues.Whoosh.id)
	check("GroundThud", audio.Cues.GroundThud.id)
	for hero, id in audio.Cues.HeroTone.ids do
		check(`HeroTone.{hero}`, id)
	end
end

cases["every hero in Data/Heroes has a HeroTone entry and no entry names a missing hero"] = function()
	local heroes: { [string]: boolean } = {}
	for _, name in fs.readDir("src/shared/Data/Heroes") do
		local id = string.match(name, "^(%w+)%.luau$")
		if id and id ~= "Common" then
			heroes[id] = true
		end
	end
	local ids = audio.Cues.HeroTone.ids
	for hero in heroes do
		expect.truthy(ids[hero] ~= nil, `HeroTone.ids.{hero} exists (0 + PendingIds if not picked yet)`)
	end
	for hero in ids do
		expect.truthy(heroes[hero], `HeroTone.ids.{hero} is a real hero id`)
	end
end

cases["every filled id carries a source comment naming its title and creator"] = function()
	local source = fs.readFile("src/shared/Config.luau")
	local ids: { number } = {}
	for _, layer in audio.Layers do
		table.insert(ids, layer.id)
	end
	table.insert(ids, audio.Cues.Whoosh.id)
	table.insert(ids, audio.Cues.GroundThud.id)
	for _, id in audio.Cues.HeroTone.ids do
		table.insert(ids, id)
	end
	for _, id in ids do
		if id > 0 then
			local line = string.match(source, `[^\n]*= {id},[^\n]*`)
			expect.truthy(line and string.find(line, '%-%- "[^"]+", %w+'), `id {id} has a -- "Title", Creator comment`)
		end
	end
end

return cases
