-- Gap 1 (Claude's Starshard Feel Gap Review 2026-10-23, codex/predicted-pose): the client-predicted own attack pose
-- (Shared/Logic/PredictLogic, wired in Controllers/CombatFx from Input's State.attackIntent). Presentation only:
-- the press still goes to the server unchanged and the server's MoveFx decides. Fake clock from 100.
local fs = require("@lune/fs")
local Config = require("../src/shared/Config")
local FighterState = require("../src/shared/Logic/FighterState")
local HeroRegistry = require("../src/shared/Data/HeroRegistry")
local MoveLookup = require("../src/shared/Logic/MoveLookup")
local Predict = require("../src/shared/Logic/PredictLogic")
local expect = require("./lib/expect")

local cfg = Config.Feel.Predict :: Predict.PredictConfig
local RESET = Config.M1.ChainResetTime
local cases = {}

local function hero(id: string)
	local h = HeroRegistry.byId[id]
	assert(h, `missing hero {id}`)
	return h
end

local function gate(over: { [string]: any }?): Predict.Gate
	local g: Predict.Gate = { hero = true, pickerOpen = false, phase = 0, cooling = false, limp = false }
	for k, v in over or {} do
		(g :: any)[k] = v
	end
	return g
end

cases["config: the review's numbers (adopt 0.4 s, reject min(ping, 0.3) + 0.15, blend-out 0.08 s), on"] = function()
	expect.equal(cfg.Enabled, true)
	expect.equal(cfg.AdoptWindow, 0.4)
	expect.equal(cfg.RejectBase, 0.15)
	expect.equal(cfg.RejectPingCap, 0.3)
	expect.equal(cfg.BlendOut, 0.08)
	expect.equal(Predict.rejectTimeout(0.15, cfg), 0.3)
	expect.equal(Predict.rejectTimeout(0, cfg), 0.15)
	expect.truthy(math.abs(Predict.rejectTimeout(2, cfg) - 0.45) < 1e-9, "ping is capped at 0.3")
	expect.equal(Predict.rejectTimeout(-1, cfg), 0.15, "a negative ping counts as 0")
	expect.equal(Predict.rejectTimeout(0 / 0, cfg), 0.15, "NaN counts as 0")
	expect.equal(Predict.rejectTimeout(math.huge, cfg), 0.15, "a non-finite ping counts as 0")
end

cases["gates: hero, picker, cooldown, limp, stun / ragdoll / cinematic / KO / blocking, busy, one at a time"] = function()
	local s = Predict.new()
	local t = 100
	expect.equal(Predict.allowed(s, gate(), t), true)
	expect.equal(Predict.allowed(s, gate({ phase = 2 }), t), true, "a stale Attacking packet alone does not gate")
	expect.equal(Predict.allowed(s, gate({ phase = nil }), t), true)
	expect.equal(Predict.allowed(s, gate({ hero = false }), t), false, "no hero")
	expect.equal(Predict.allowed(s, gate({ pickerOpen = true }), t), false, "picker open")
	expect.equal(Predict.allowed(s, gate({ cooling = true }), t), false, "cooling")
	expect.equal(Predict.allowed(s, gate({ limp = true }), t), false, "limp")
	for _, phase in { 1, 3, 4, 5, 6 } do
		expect.equal(Predict.allowed(s, gate({ phase = phase }), t), false, `phase {phase}`)
	end
	local h = hero("Stone")
	local m1 = h.m1.chain[1]
	Predict.press(s, h, m1, t, 0.15, cfg)
	expect.equal(Predict.allowed(s, gate(), t + 0.01), false, "a press is still pending")
	Predict.serverMove(s, h, m1, m1.id, t + 0.15, 0.15, cfg)
	expect.equal(Predict.allowed(s, gate(), t + m1.duration - 0.01), false, "still busy with our last move")
	expect.equal(Predict.allowed(s, gate(), t + m1.duration), true, "free again when the server would be")
end

cases["predictable: plain attacks only; Self, effects (Blink), follow-ups and self-status moves wait"] = function()
	expect.equal(Predict.predictable(nil), false)
	local counts = { yes = 0, no = 0 }
	for _, id in { "Stone", "Ember", "Shield", "Prism", "Tenfold", "Talonix", "Ferrovane", "Hexcharge", "Hopscotch" } do
		local h = HeroRegistry.byId[id]
		if not h then
			continue
		end
		for _, move in MoveLookup.all(h) do
			local want = move.kind ~= "Self" and move.effect == nil and move.followUp == nil and move.selfStatus == nil
			expect.equal(Predict.predictable(move), want, move.id)
			counts[if want then "yes" else "no"] += 1
		end
		for _, move in h.m1.chain do
			expect.equal(Predict.predictable(move), true, `every M1 is predicted ({move.id})`)
		end
	end
	expect.truthy(counts.yes > 0 and counts.no > 0, "both kinds exist in the roster")
end

cases["resolve mirrors FighterState.tryMove's M1 chain (1-2-3-4, the reset, launcher, slam)"] = function()
	local h = hero("Stone")
	local server = FighterState.new("Stone", 100)
	server.protectedUntil = 0
	local s = Predict.new()
	local t = 100
	local function both(jump: boolean, air: boolean): (string, string)
		local predicted = Predict.resolve(s, h, 0, t, false, jump, air, RESET)
		local move = FighterState.tryMove(server, h, 0, t, jump, air)
		assert(predicted and move, "both resolve")
		Predict.press(s, h, predicted, t, 0, cfg)
		Predict.serverMove(s, h, move, move.id, t, 0, cfg)
		return predicted.id, move.id
	end
	for _ = 1, 4 do
		local a, b = both(false, false)
		expect.equal(a, b, "chain step")
		t += 0.5
	end
	t += RESET + 0.5
	local a, b = both(false, false)
	expect.equal(a, b, "after the idle reset")
	expect.equal(a, h.m1.chain[1].id)
	for _ = 1, 2 do
		t += 0.5
		both(false, false)
	end
	t += 0.5
	a, b = both(true, false)
	expect.equal(a, b)
	expect.equal(a, h.m1.launcher.id, "jump held on the 4th = launcher")
	t += 1
	for _ = 1, 3 do
		both(false, false)
		t += 0.5
	end
	a, b = both(false, true)
	expect.equal(a, h.m1.slam.id, "airborne 4th = slam")
	expect.equal(a, b)
end

cases["adopt: the server's same move inside 0.4 s keeps the predicted pose (no restart, no second swing)"] = function()
	local h = hero("Stone")
	local s = Predict.new()
	local m1 = h.m1.chain[1]
	local p = Predict.press(s, h, m1, 100, 0.15, cfg)
	expect.equal(p.gen, 1)
	expect.equal(p.deadline, 100.3, "150 ms ping: refused after 0.3 s")
	local verdict, settled = Predict.serverMove(s, h, m1, m1.id, 100.15, 0.15, cfg)
	expect.equal(verdict, "adopt")
	expect.equal(settled and settled.gen, 1)
	expect.equal(s.pending, nil)
	expect.equal(Predict.expire(s, 101), nil, "an adopted press never expires")
	expect.equal(s.chainIndex, 2, "the chain moved on once")
end

cases["replace: a different move (or one past the adopt window) wins and the chain follows the server"] = function()
	local h = hero("Stone")
	local s = Predict.new()
	local m1 = h.m1.chain[1]
	Predict.press(s, h, m1, 100, 0.15, cfg)
	local m3 = h.m1.chain[3]
	local verdict = Predict.serverMove(s, h, m3, m3.id, 100.15, 0.15, cfg)
	expect.equal(verdict, "replace")
	expect.equal(s.chainIndex, 4, "the server's M1 3 sets the chain, not our guess")
	local late = Predict.new()
	Predict.press(late, h, m1, 100, 0.15, cfg)
	expect.equal(Predict.serverMove(late, h, m1, m1.id, 100.41, 0.15, cfg), "replace", "past AdoptWindow")
	local none = Predict.new()
	expect.equal(Predict.serverMove(none, h, m1, m1.id, 100, 0.15, cfg), "none", "nothing predicted")
	expect.equal(none.chainIndex, 2, "an unpredicted MoveFx still advances the mirrored chain")
	local dash = Predict.new()
	Predict.press(dash, h, m1, 100, 0.15, cfg)
	expect.equal(Predict.serverMove(dash, h, nil, "Dash.2", 100.15, 0.15, cfg), "replace")
	expect.equal(dash.chainIndex, 1, "a dash instead of our M1 undoes the optimistic chain step")
end

cases["reject: no MoveFx by the deadline restores the chain; the pose blends out over 0.08 s"] = function()
	local h = hero("Stone")
	local s = Predict.new()
	local m1 = h.m1.chain[1]
	Predict.press(s, h, m1, 100, 0.15, cfg)
	expect.equal(s.chainIndex, 2)
	expect.equal(Predict.expire(s, 100.29), nil, "not yet")
	local refused = Predict.expire(s, 100.3)
	expect.truthy(refused and refused.gen == 1, "refused once")
	expect.equal(Predict.expire(s, 100.31), nil, "only once")
	expect.equal(s.chainIndex, 1, "chain restored")
	expect.equal(Predict.allowed(s, gate(), 100.31), true, "busy restored too")
	expect.equal(Predict.fadeAlpha(0, cfg), 1)
	expect.truthy(math.abs(Predict.fadeAlpha(0.04, cfg) - 0.5) < 1e-9)
	expect.equal(Predict.fadeAlpha(0.08, cfg), 0)
	expect.equal(Predict.fadeAlpha(1, cfg), 0)
	expect.equal(Predict.fadeAlpha(0 / 0, cfg), 0, "NaN never leaves a pose stuck")
	-- A MoveFx arriving after the refusal is just a normal server move (not adopted).
	expect.equal(Predict.serverMove(s, h, m1, m1.id, 100.5, 0.15, cfg), "none")
end

cases["cancel: respawn / swap forgets the pending press and the mirrored chain"] = function()
	local h = hero("Stone")
	local s = Predict.new()
	Predict.press(s, h, h.m1.chain[1], 100, 0.15, cfg)
	Predict.serverMove(s, h, h.m1.chain[1], h.m1.chain[1].id, 100.1, 0.15, cfg)
	Predict.press(s, h, h.m1.chain[2], 101, 0.15, cfg)
	local p = Predict.cancel(s)
	expect.truthy(p and p.gen == 2)
	expect.equal(s.pending, nil)
	expect.equal(s.chainIndex, 1)
	expect.equal(Predict.allowed(s, gate(), 101), true)
	expect.equal(Predict.expire(s, 200), nil)
end

cases["wiring: Input fires attackIntent before UseMove; CombatFx adopts only our own MoveFx, never others'"] = function()
	local input = fs.readFile("src/client/Controllers/Input.luau")
	local intent = string.find(input, "State.attackIntent:fire", 1, true)
	local send = string.find(input, "Net.UseMove.Fire", 1, true)
	expect.truthy(intent and send and intent < send, "the prediction starts before the press is sent")
	local fx = string.gsub(fs.readFile("src/client/Controllers/CombatFx.luau"), "%-%-[^\n]*", "")
	expect.truthy(string.find(fx, "State.attackIntent:connect(predictPress)", 1, true))
	local own = string.find(fx, "if model == player.Character then\n\t\t\tverdict =", 1, true)
	expect.truthy(own, "only our own character's MoveFx is settled against the prediction")
	expect.truthy(string.find(fx, "PredictLogic.cancel(predictState)", 1, true), "respawn cancels")
	-- HitFx effects never come from the prediction: nothing in predictPress touches HitFx-only paths.
	local s = string.find(fx, "local function predictPress(", 1, true)
	local e = string.find(fx, "\nend\n", s, true)
	local body = string.sub(fx, s :: number, e :: number)
	for _, banned in { "HitVfx.onHit", "Feel.onHit", "HitAudio.play", "SurgeCamera.punch", "Net." } do
		expect.equal(string.find(body, banned, 1, true), nil, `predictPress must not call {banned}`)
	end
end

return cases
