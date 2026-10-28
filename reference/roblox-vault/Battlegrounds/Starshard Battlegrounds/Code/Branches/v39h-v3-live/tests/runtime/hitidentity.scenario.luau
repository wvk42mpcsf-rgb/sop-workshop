-- R232 MUST FIX (Codex R-review 2026-10-23, audio/poses): HitFx names the landed contact (Move + 1-based Hit index)
-- from the server's own move data, so clients never infer it from arrival time. Presentation only.
local Boot = require("./harness/Boot")

local v = Boot.v
local FORWARD = v(0, 0, -1)
local BACK = v(0, 0, 1)

local cases = {}

cases["HitFx identity: a two-contact skill names contact 1 then the ragdolling contact 2"] = function(world)
	local s = Boot.server(world)
	local player, attacker = Boot.player(s, "Ava", 1001, "Tenfold", v(0, 3, 0), FORWARD)
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -4), BACK)
	local slot = Boot.slotOf(s, attacker, "Tenfold.OrbitDance")
	Boot.useMove(s, player, slot, FORWARD)
	world.advance(1)
	local fx = Boot.hitsOn(s, dummy)
	assert(#fx == 2, `two contacts, got {#fx}`)
	for index, packet in fx do
		assert(packet.Move == "Tenfold.OrbitDance", `contact {index}: Move {packet.Move}`)
		assert(packet.Hit == index, `contact {index}: Hit {packet.Hit}`)
	end
	local HitAudioLogic = world.require("ReplicatedStorage.Shared.Logic.HitAudioLogic")
	local move
	for _, candidate in s.MoveLookup.all(attacker.hero) do
		if candidate.id == "Tenfold.OrbitDance" then
			move = candidate
		end
	end
	assert(move, "OrbitDance data")
	-- Deliver them in reverse (late/batched): each still classifies by its own identity.
	local second = HitAudioLogic.landedHit(move, fx[2].Move, fx[2].Hit)
	local first = HitAudioLogic.landedHit(move, fx[1].Move, fx[1].Hit)
	assert(HitAudioLogic.thudsHit(move, second) == true, "the ragdoll contact thuds")
	assert(HitAudioLogic.thudsHit(move, first) == false, "control: the ordinary contact stays quiet")
end

cases["HitFx identity: every M1 names its own chain move and contact 1"] = function(world)
	local s = Boot.server(world)
	local player, attacker = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -4), BACK)
	for _ = 1, 4 do
		Boot.useMove(s, player, 0, FORWARD)
		world.advance(0.36)
	end
	local fx = Boot.hitsOn(s, dummy)
	assert(#fx == 4, `one HitFx per M1, got {#fx}`)
	for index, packet in fx do
		assert(packet.Move == attacker.hero.m1.chain[index].id, `M1 {index}: Move {packet.Move}`)
		assert(packet.Hit == 1, `M1 {index}: Hit {packet.Hit}`)
	end
end

return cases
