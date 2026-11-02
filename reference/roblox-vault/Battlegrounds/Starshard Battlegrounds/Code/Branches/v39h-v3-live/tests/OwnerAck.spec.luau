-- Author: Lead Dev's Codex. Actual pure modules, not a second protocol implementation.
local Ack = require("../src/shared/Logic/OwnerAck")
local Predict = require("../src/shared/Logic/PredictLogic")
local Lookup = require("../src/shared/Logic/MoveLookup")
local Heroes = require("../src/shared/Data/HeroRegistry")
local Config = require("../src/shared/Config")
local expect = require("./lib/expect")
local hero = assert(Heroes.byId.Stone)
local cfg = Config.Feel.Predict
local cases = {}
local function result(rig, id, seq, move, ok)
	return {
		Rig = rig,
		RequestId = id,
		Sequence = seq,
		Ok = ok ~= false,
		Move = move.id,
		Chain = 1,
		BusyAt = 100.5,
		M1EndAt = 100.5,
	}
end

cases["lost observer finisher still receives one reliable owner decision"] = function()
	local rig, s = {}, Ack.new()
	local id = assert(Ack.issue(s, rig, 100))
	local move = hero.m1.chain[#hero.m1.chain]
	local p = Predict.new()
	p.chainIndex = #hero.m1.chain
	local predicted = Predict.press(p, hero, move, 100, 0, cfg)
	Ack.predicted(s, id, predicted.gen)
	-- Deliberately deliver NO MoveFx. The reliable result alone settles it.
	local r = result(rig, id, 1, move)
	local decision = Ack.receive(s, r)
	expect.equal(decision.kind, "present")
	expect.equal(assert(decision.ticket).gen, predicted.gen)
	local verdict = Predict.serverMove(p, hero, move, move.id, 100.01, 0, cfg)
	expect.equal(verdict, "adopt")
	expect.equal(p.chainIndex, 1)
	expect.equal(p.pending, nil)
	expect.equal(Ack.receive(s, r).kind, "ignore", "duplicate must not restart presentation")
end

local function delayedCase(different)
	local rig, s, p = {}, Ack.new(), Predict.new()
	local oldMove = hero.m1.chain[1]
	local a = assert(Ack.issue(s, rig, 100))
	local pa = Predict.press(p, hero, oldMove, 100, 0, cfg)
	Ack.predicted(s, a, pa.gen)
	local expired = assert(Predict.expire(p, pa.deadline + 0.01))
	Ack.expire(s, expired.gen)
	local b = assert(Ack.issue(s, rig, pa.deadline + 0.02))
	local bMove = if different then hero.skills[1] else oldMove
	local pb = Predict.press(p, hero, bMove, pa.deadline + 0.02, 0, cfg)
	Ack.predicted(s, b, pb.gen)
	local decision = Ack.receive(s, result(rig, a, 1, oldMove))
	expect.equal(decision.kind, "reconcile")
	expect.equal(decision.newer, true)
	expect.equal(assert(decision.ticket).gen, pa.gen)
	expect.equal(assert(p.pending).gen, pb.gen, "ledger never consumes B")
	expect.equal(Predict.reject(p, pa.gen), nil, "old refusal cannot cancel B either")
	expect.equal(assert(p.pending).gen, pb.gen)
	local bDecision = Ack.receive(s, result(rig, b, 2, bMove))
	expect.equal(bDecision.kind, "present")
	expect.equal(assert(bDecision.ticket).gen, pb.gen)
end
cases["delayed same-id A cannot adopt newer B"] = function()
	delayedCase(false)
end
cases["delayed different-id A cannot replace newer B"] = function()
	delayedCase(true)
end

cases["air-state disagreement corrects only its correlated request"] = function()
	local air = assert(
		Lookup.resolve(hero, 0, { surge = false, chainIndex = #hero.m1.chain, jumpHeld = true, airborne = true })
	)
	local ground = assert(
		Lookup.resolve(hero, 0, { surge = false, chainIndex = #hero.m1.chain, jumpHeld = true, airborne = false })
	)
	expect.equal(air.id, hero.m1.slam.id)
	expect.equal(ground.id, hero.m1.launcher.id)
	local rig, s, p = {}, Ack.new(), Predict.new()
	local id = assert(Ack.issue(s, rig, 100))
	local predicted = Predict.press(p, hero, air, 100, 0, cfg)
	Ack.predicted(s, id, predicted.gen)
	local r = result(rig, id, 1, ground)
	expect.equal(Ack.receive(s, r).kind, "present")
	expect.equal(Predict.serverMove(p, hero, ground, ground.id, 100.01, 0, cfg), "replace")
	expect.equal(Ack.receive(s, r).kind, "ignore")
end

cases["late acceptance after visual timeout reconciles without replay"] = function()
	local rig, s = {}, Ack.new()
	local id = assert(Ack.issue(s, rig, 100))
	Ack.predicted(s, id, 7)
	Ack.expire(s, 7)
	expect.equal(Ack.receive(s, result(rig, id, 1, hero.m1.chain[1])).kind, "reconcile")
end
cases["old rig result cannot consume new rig ticket"] = function()
	local old, new, s = {}, {}, Ack.new()
	local a = assert(Ack.issue(s, old, 100))
	local b = assert(Ack.issue(s, new, 101))
	expect.truthy(b > a)
	expect.equal(Ack.receive(s, result(old, a, 1, hero.m1.chain[1])).kind, "ignore")
	expect.equal(Ack.receive(s, result(new, b, 1, hero.m1.chain[1])).kind, "present")
end
cases["server sequence prevents out-of-order authoritative regression"] = function()
	local rig, s = {}, Ack.new()
	local a = assert(Ack.issue(s, rig, 100))
	local b = assert(Ack.issue(s, rig, 101))
	expect.equal(Ack.receive(s, result(rig, b, 2, hero.m1.chain[2])).kind, "present")
	expect.equal(Ack.receive(s, result(rig, a, 1, hero.m1.chain[1])).kind, "ignore")
	expect.equal(s.sequence, 2)
end
cases["refusal settles once without incrementing accepted sequence"] = function()
	local rig, s = {}, Ack.new()
	local id = assert(Ack.issue(s, rig, 100))
	local r = result(rig, id, 0, hero.m1.chain[1], false)
	expect.equal(Ack.receive(s, r).kind, "refuse")
	expect.equal(Ack.receive(s, r).kind, "ignore")
	expect.equal(s.sequence, 0)
end
cases["nonpredicted attacks still have correlated reliable presentation"] = function()
	local rig, s = {}, Ack.new()
	local id = assert(Ack.issue(s, rig, 100))
	local d = Ack.receive(s, result(rig, id, 1, hero.skills[1]))
	expect.equal(d.kind, "present")
	expect.equal(assert(d.ticket).gen, nil)
end
cases["unsolicited server actions are ordered without client ids"] = function()
	local rig, s = {}, Ack.new()
	Ack.bind(s, rig)
	local r = result(rig, 0, 1, hero.m1.chain[1])
	expect.equal(Ack.receive(s, r).kind, "server")
	expect.equal(Ack.receive(s, r).kind, "ignore")
end
cases["tombstones bounded and ids fail closed at exhaustion"] = function()
	local rig, s = {}, Ack.new()
	for n = 1, 100 do
		Ack.issue(s, rig, n)
	end
	expect.equal(#s.order, 32)
	local count = 0
	for _ in s.tickets do
		count += 1
	end
	expect.equal(count, 32)
	s.nextId = 4294967295
	expect.equal(Ack.issue(s, rig, 101), nil)
end
-- v39d MUST-FIX (R430 review): mashing inside one round trip must not cut the player's own accepted swing.
cases["v39d: accepted pending A is presented even after an unpredicted newer press B"] = function()
	local rig, s = {}, Ack.new()
	local move = hero.m1.chain[1]
	local a = assert(Ack.issue(s, rig, 100))
	local p = Predict.new()
	local predicted = Predict.press(p, hero, move, 100, 0, cfg)
	Ack.predicted(s, a, predicted.gen)
	assert(Ack.issue(s, rig, 100.05)) -- B: refused locally by the predictor, so pending is still A
	local decision = Ack.receive(s, result(rig, a, 1, move))
	expect.equal(decision.kind, "reconcile", "the ledger still sees a newer request")
	local matches = decision.ticket ~= nil and p.pending ~= nil and decision.ticket.gen == p.pending.gen
	expect.equal(matches, true, "A is the pending prediction")
	local plan = Ack.plan(decision.kind, matches, true)
	expect.equal(plan.fadePending, false, "the accepted swing is not faded")
	expect.equal(plan.settle, true, "the prediction is settled (adopted)")
	expect.equal(plan.present, true, "and presented once")
end
cases["v39d: plan table (refuse, superseded pending, newer pending, unsolicited)"] = function()
	local refuse = Ack.plan("refuse", true, true)
	expect.equal(refuse.fadePending and not refuse.present, true, "a refusal fades only its own prediction")
	expect.equal(Ack.plan("refuse", false, true).fadePending, false, "a refusal never fades another press")
	local other = Ack.plan("present", false, true)
	expect.equal(other.fadePending and other.present and not other.settle, true, "an older pending yields")
	local newer = Ack.plan("reconcile", false, true)
	expect.equal(newer.fadePending or newer.present or newer.settle, false, "a newer pending B is untouched")
	local server = Ack.plan("server", false, false)
	expect.equal(server.present and not server.fadePending, true, "unsolicited actions present")
end
cases["protocol feature is off by default"] = function()
	expect.equal(Config.OwnerAck.Enabled, false)
end
return cases
