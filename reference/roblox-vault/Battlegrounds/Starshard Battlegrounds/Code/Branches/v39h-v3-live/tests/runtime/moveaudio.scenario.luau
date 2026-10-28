-- Gap 10 (Claude's Starshard Movement Audio Spec 2026-10-23; branch codex/move-audio). Movement audio is client-only
-- (Vfx/MoveAudio over Shared/Logic/MoveAudioLogic, specced in tests/MoveAudio.spec); what the REAL server must send
-- it is pinned here: every dash direction reaches the client as a MoveFx "Dash.<n>" the logic maps to its zip, and
-- a real Surge activation sends SurgeCinematic with the hero (music start) and ends inside Surge.Duration (the
-- spectators' music timer). Nothing here changes a dash, a cooldown or Surge.
local Boot = require("./harness/Boot")

local v = Boot.v
local FORWARD = v(0, 0, -1)

local cases = {}

local function sentFor(world, event: string, model): { any }
	local out = {}
	for _, entry in world.sent do
		if entry.event == event and entry.data and entry.data.Fighter == model then
			table.insert(out, entry.data)
		end
	end
	return out
end

cases["gap 10: real dashes in all four directions reach MoveFx as Dash.<n> with the right zip"] = function(world)
	local s = Boot.server(world)
	local MoveAudioLogic = world.require("ReplicatedStorage.Shared.Logic.MoveAudioLogic")
	local expected = { [0] = "Forward", [1] = "Back", [2] = "Side", [3] = "Side" }
	for direction = 0, 3 do
		local player, fighter = Boot.player(s, `D{direction}`, 3000 + direction, nil, v(direction * 12, 3, 0), FORWARD)
		world.client("Dash", player, { Direction = direction, Aim = FORWARD })
		world.advance(0.05)
		local fx = sentFor(world, "MoveFx", fighter.model)
		assert(#fx >= 1, `direction {direction}: no MoveFx`)
		local kind = MoveAudioLogic.dashKind(fx[1].Move)
		assert(kind == expected[direction], `direction {direction}: {fx[1].Move} -> {kind}`)
	end
	world.assertClean("dash audio")
end

cases["gap 10: Surge activation sends SurgeCinematic with the hero, and ends when the spectator music timer does"] = function(
	world
)
	local s = Boot.server(world)
	local MoveAudioLogic = world.require("ReplicatedStorage.Shared.Logic.MoveAudioLogic")
	local ava, attacker = Boot.player(s, "Ava", 1001, "Ember", v(0, 3, 0), FORWARD)
	attacker.state.surge = s.Config.Surge.Max
	world.client("ActivateSurge", ava, nil)
	assert(attacker.state.surgeActive, "Surge activated")
	local cine = sentFor(world, "SurgeCinematic", attacker.model)
	assert(#cine == 1, `one SurgeCinematic, got {#cine}`)
	assert(cine[1].Hero == "Ember", `the hero rides along ({cine[1].Hero}): music picks its track`)
	-- Spectators' music ends on a Duration timer (no replicated SurgeActive); the server must not run longer.
	-- The client starts that music CinematicTime after the cinematic and stops it Duration later: the same instant
	-- the server ends Surge (FighterState: surgeEndsAt = now + CinematicTime + Duration).
	local musicEnd = s.Config.Surge.CinematicTime + s.Config.Surge.Duration
	world.advance(musicEnd - 0.5)
	assert(attacker.state.surgeActive, "still in Surge just before the spectator timer ends")
	world.advance(1)
	assert(not attacker.state.surgeActive, "Surge over by the time the spectator music timer ends")
	-- The owner's fade-out lands inside the spec's 1 s.
	local gain = MoveAudioLogic.musicGain(10.9, 0, 10, false, s.Config.Feel.Audio.Music)
	assert(gain < 1e-6, `owner music gone within 1 s ({gain})`)
	world.assertClean("surge music")
end

return cases
