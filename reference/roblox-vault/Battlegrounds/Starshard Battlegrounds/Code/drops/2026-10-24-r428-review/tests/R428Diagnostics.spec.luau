-- Author: Lead Dev's Codex. Adversarial characterization, NOT fixed-behavior acceptance.
-- Copy into disposable repo tests/ only; uses actual modules, no Roblox client mock.
-- Current baseline is expected to exhibit these bad outcomes. See this drop's README.
local Config = require("../src/shared/Config")
local HeroRegistry = require("../src/shared/Data/HeroRegistry")
local MoveLookup = require("../src/shared/Logic/MoveLookup")
local Predict = require("../src/shared/Logic/PredictLogic")
local expect = require("./lib/expect")

local cfg = Config.Feel.Predict
local hero = assert(HeroRegistry.byId.Stone)
local cases = {}

cases["diagnostic: lost accepted finisher message rolls the local chain back"] = function()
	local lost = Predict.new()
	lost.chainIndex = #hero.m1.chain
	lost.lastM1End = 100
	local move = hero.m1.chain[#hero.m1.chain]
	local observed = Predict.new()
	observed.chainIndex = lost.chainIndex
	observed.lastM1End = lost.lastM1End
	Predict.press(lost, hero, move, 100, 0, cfg)
	Predict.press(observed, hero, move, 100, 0, cfg)
	Predict.serverMove(observed, hero, move, move.id, 100.05, 0, cfg)
	expect.equal(observed.chainIndex, 1, "delivered acknowledgement keeps the reset")
	assert(Predict.expire(lost, 100 + cfg.RejectBase + 0.01))
	expect.equal(lost.chainIndex, #hero.m1.chain, "lost acknowledgement undoes an accepted finisher locally")
end

cases["diagnostic: delayed same-id A consumes newer pending B"] = function()
	local s = Predict.new()
	local move = hero.m1.chain[1]
	local a = Predict.press(s, hero, move, 100, 0, cfg)
	assert(Predict.expire(s, a.deadline + 0.01))
	local b = Predict.press(s, hero, move, a.deadline + 0.02, 0, cfg)
	-- This event belongs to A. The current API cannot carry that identity.
	local verdict, settled = Predict.serverMove(s, hero, move, move.id, b.at + 0.01, 0, cfg)
	expect.equal(verdict, "adopt")
	expect.equal(assert(settled).gen, b.gen, "wrong request was settled")
	expect.equal(s.pending, nil)
end

cases["diagnostic: delayed different-id A replaces newer pending B"] = function()
	local s = Predict.new()
	local oldMove = hero.m1.chain[1]
	local newerMove = hero.skills[1] -- a legal different button after A expires
	expect.truthy(Predict.predictable(newerMove))
	local a = Predict.press(s, hero, oldMove, 100, 0, cfg)
	assert(Predict.expire(s, a.deadline + 0.01))
	local b = Predict.press(s, hero, newerMove, a.deadline + 0.02, 0, cfg)
	local verdict, settled = Predict.serverMove(s, hero, oldMove, oldMove.id, b.at + 0.01, 0, cfg)
	expect.equal(verdict, "replace")
	expect.equal(assert(settled).gen, b.gen, "old event replaced a newer request")
	expect.equal(s.pending, nil)
	expect.equal(s.chainIndex, 2, "old chain step is now the local truth")
end

cases["diagnostic: identical jump intent resolves differently across an air-state edge"] = function()
	local air = assert(MoveLookup.resolve(hero, 0, {
		surge = false, chainIndex = #hero.m1.chain, jumpHeld = true, airborne = true,
	}))
	local ground = assert(MoveLookup.resolve(hero, 0, {
		surge = false, chainIndex = #hero.m1.chain, jumpHeld = true, airborne = false,
	}))
	expect.equal(air.id, hero.m1.slam.id)
	expect.equal(ground.id, hero.m1.launcher.id)
	expect.truthy(air.id ~= ground.id, "shared lookup alone cannot reconcile different samples")
end

return cases
