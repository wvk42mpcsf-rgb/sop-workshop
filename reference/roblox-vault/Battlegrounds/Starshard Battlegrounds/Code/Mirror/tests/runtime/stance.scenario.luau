-- S15 · gap 5 (Claude, Starshard Feel Gap Review 2026-10-23; branch codex/guard-feedback): per-hero idle stances.
-- The stance itself is client-only (Vfx/Stance over Shared/Logic/StanceLogic, specced in tests/Stance.spec); what
-- the REAL server must give it is pinned here: every spawned hero's rig carries its HeroId and every joint its
-- stance names, so Vfx/Stance can find them (a missing joint would silently drop part of the stance).
local Boot = require("./harness/Boot")
local StanceLogic = require("../../src/shared/Logic/StanceLogic")

local v = Boot.v
local FORWARD = v(0, 0, -1)

local cases = {}

cases["S15 gap 5: every hero spawns with its HeroId and every joint its stance drives"] = function(world)
	local s = Boot.server(world)
	for index, hero in s.HeroRegistry.order do
		local _player, fighter = Boot.player(s, `P{index}`, 2000 + index, hero.id, v(index * 8, 3, 0), FORWARD)
		local model = fighter.model
		assert(model:GetAttribute("HeroId") == hero.id, `{hero.id}: HeroId is {model:GetAttribute("HeroId")}`)
		local stance = StanceLogic.forHero(model:GetAttribute("HeroId"))
		assert(stance.id == `Stance.{hero.id}`, `{hero.id} reads its own stance`)
		for name in StanceLogic.joints(stance) do
			local motor = model:FindFirstChild(name, true)
			assert(motor and motor:IsA("Motor6D"), `{hero.id}: no Motor6D {name}`)
		end
		for name in StanceLogic.GUARD do
			assert(model:FindFirstChild(name, true), `{hero.id}: no guard joint {name}`)
		end
		assert(model:FindFirstChild("Root", true), `{hero.id}: no Root joint for breathing`)
	end
end

cases["S15 gap 5: a hero swap gives a new HeroId (the client stance restarts from identity)"] = function(world)
	local s = Boot.server(world)
	local player, fighter = Boot.player(s, "Ava", 1001, "Stone", v(0, 3, 0), FORWARD)
	assert(fighter.model:GetAttribute("HeroId") == "Stone", "Rubblefist first")
	local data = s.DataService.get(player)
	data.Owned.Hopscotch = true
	world.client("SelectHero", player, { Hero = "Hopscotch", RequestId = 2 })
	world.advance(1)
	local now = s.Registry.fromPlayer(player)
	assert(now and now.model:GetAttribute("HeroId") == "Hopscotch", "Skipstep after the swap")
	local hop = StanceLogic.forHero(now.model:GetAttribute("HeroId"))
	assert(#hop.keys == 4 and hop.keys[2].Root.lift == 0.05, "and it skips (K1, K2, K1', K2 with 0.05 airtime)")
end

return cases
