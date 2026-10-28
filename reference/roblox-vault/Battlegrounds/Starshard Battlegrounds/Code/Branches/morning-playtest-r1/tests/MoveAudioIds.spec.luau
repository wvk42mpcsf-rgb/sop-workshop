-- Gap 10 (codex/move-audio): the HitAudioIds gate for movement, ambience and Surge music. Every role is either a
-- playable id or listed in Config.Feel.Audio.MovePendingIds; every candidate is an UNAUDITIONED catalog id with a
-- `-- "Title", Creator` comment; nothing pending ever builds a Sound unless it has a Roblox builtin.
local fs = require("@lune/fs")
local Config = require("../src/shared/Config")
local MoveAudioLogic = require("../src/shared/Logic/MoveAudioLogic")
local expect = require("./lib/expect")

local audio = Config.Feel.Audio :: MoveAudioLogic.AudioConfig
local cases = {}

local function allCues(): { [string]: any }
	local m = audio.Move
	return {
		["Move.Dash.Side"] = m.Dash.Side,
		["Move.Dash.Back"] = m.Dash.Back,
		["Move.Dash.Forward"] = m.Dash.Forward,
		["Move.Jump"] = m.Jump,
		["Move.Land.Light"] = m.Land.Light,
		["Move.Land.Heavy"] = m.Land.Heavy,
		["Move.Steps.Hard"] = m.Steps.Hard,
		["Move.Steps.Rubble"] = m.Steps.Rubble,
		["Move.Steps.Metal"] = m.Steps.Metal,
		["Ambience.Wind"] = audio.Ambience.Wind,
		["Ambience.Thunder"] = audio.Ambience.Thunder,
		["Ambience.Debris"] = audio.Ambience.Debris,
		["Music.Surge"] = audio.Music.Surge,
	}
end

cases["every zero move / ambience / music id is listed in MovePendingIds, and every entry is still zero"] = function()
	local pending = table.clone(audio.MovePendingIds)
	table.sort(pending)
	expect.equal(table.concat(MoveAudioLogic.zeroRoles(audio), ","), table.concat(pending, ","))
	expect.equal(#pending, 13, "nothing picked yet: Lead Dev's Studio listen chooses")
end

cases["ids are 0 or positive integers; candidates are unauditioned integers with a title + creator comment"] = function()
	local source = fs.readFile("src/shared/Config.luau")
	for role, cue in allCues() do
		expect.truthy(type(cue.id) == "number" and cue.id == math.floor(cue.id) and cue.id >= 0, `{role} id`)
		for _, id in cue.candidates or {} do
			expect.truthy(type(id) == "number" and id >= 1 and id == math.floor(id), `{role} candidate {id}`)
			local line = string.match(source, `[^\n]*{id},[^\n]*`)
			expect.truthy(line ~= nil and string.find(line, '%-%- "[^"]+", %w+') ~= nil, `{role} {id} comment`)
		end
	end
end

cases["pending roles are silent unless they carry a Roblox builtin (steps / jump / land never go quiet)"] = function()
	for role, cue in allCues() do
		local sound = MoveAudioLogic.sound(cue)
		if cue.builtin then
			expect.equal(sound, cue.builtin, `{role} plays its builtin while pending`)
			expect.truthy(string.sub(cue.builtin, 1, 11) == "rbxasset://", `{role} builtin is a client file`)
		else
			expect.equal(sound, nil, `{role} is silent while pending`)
		end
	end
	expect.equal(MoveAudioLogic.musicTrack("Stone", audio.Music), nil, "no music while pending")
	expect.equal(MoveAudioLogic.sound({ id = 123, builtin = nil }), "rbxassetid://123")
	expect.equal(MoveAudioLogic.sound({ id = 0, builtin = "http://x" }), nil, "only rbxasset:// builtins")
end

cases["RbxCharacterSounds is overridden by an empty StarterPlayerScripts LocalScript (steps never play twice)"] = function()
	local serde = require("@lune/serde")
	local project = serde.decode("json", fs.readFile("default.project.json"))
	local entry = project.tree.StarterPlayer.StarterPlayerScripts.RbxCharacterSounds
	expect.truthy(entry ~= nil, "StarterPlayerScripts.RbxCharacterSounds exists")
	local path = entry["$path"]
	expect.truthy(string.match(path, "RbxCharacterSounds%.client%.luau$") ~= nil, "a LocalScript named exactly so")
	local body = string.gsub(fs.readFile(path), "%-%-[^\n]*", "")
	expect.truthy(string.match(body, "^%s*$") ~= nil, "empty: no code, so Roblox's default sounds never start")
end

return cases
