-- R177 picker hint (Shared/Logic/PickerFlow): hint while open, close only on the server's Ok, stay open on a
-- refusal or timeout, and the no-hero attack nudge.
local Flow = require("../src/shared/Logic/PickerFlow")
local expect = require("./lib/expect")

local cases = {}

local function opened()
	local flow = Flow.new()
	Flow.setOpen(flow, true)
	return flow
end

cases["hint: shows while the picker is open, says exactly 'Pick a hero to fight'"] = function()
	local flow = Flow.new()
	expect.truthy(not Flow.hintVisible(flow))
	Flow.setOpen(flow, true)
	expect.truthy(Flow.hintVisible(flow))
	expect.equal(Flow.HINT, "Pick a hero to fight")
end

cases["play: PLAY only marks pending; the picker stays open until the server answers"] = function()
	local flow = opened()
	expect.equal(Flow.requestPlay(flow, "Ember", true, 0), "fire")
	expect.truthy(flow.open)
	expect.equal(flow.pending, "Ember")
	expect.equal(Flow.requestPlay(flow, "Ember", true, 0.2), "pending", "no double send while waiting")
end

cases["play: a locked hero never sends"] = function()
	local flow = opened()
	expect.equal(Flow.requestPlay(flow, "Talonix", false, 0), "locked")
	expect.equal(flow.pending, nil)
end

cases["result: server Ok closes; refusal stays open with PLAY usable again"] = function()
	local flow = opened()
	Flow.requestPlay(flow, "Ember", true, 0)
	expect.equal(Flow.onResult(flow, "Ember", false), "stay")
	expect.equal(flow.pending, nil)
	expect.equal(Flow.requestPlay(flow, "Ember", true, 1), "fire")
	expect.equal(Flow.onResult(flow, "Ember", true), "close")
	expect.equal(flow.confirmed, "Ember")
end

cases["result: an answer for a hero this picker didn't ask for never closes it"] = function()
	local flow = opened()
	Flow.requestPlay(flow, "Ember", true, 0)
	expect.equal(Flow.onResult(flow, "Stone", true), "ignore")
	expect.equal(Flow.onResult(flow, "Stone", false), "ignore")
	expect.equal(flow.pending, "Ember")
end

cases["result: Ok after BACK closed the picker does nothing to the UI but records the hero"] = function()
	local flow = opened()
	Flow.requestPlay(flow, "Ember", true, 0)
	Flow.setOpen(flow, false)
	expect.equal(Flow.onResult(flow, "Ember", true), "ignore")
	expect.equal(flow.confirmed, "Ember")
end

cases["timeout: no answer within PendingTimeout clears pending, picker stays open"] = function()
	local flow = opened()
	Flow.requestPlay(flow, "Ember", true, 10)
	expect.truthy(not Flow.expire(flow, 10 + Flow.PendingTimeout - 0.1))
	expect.truthy(Flow.expire(flow, 10 + Flow.PendingTimeout))
	expect.truthy(flow.open and flow.pending == nil)
	expect.equal(Flow.requestPlay(flow, "Ember", true, 20), "fire")
end

cases["attack: picker open -> hint pulse; no hero -> notice, throttled; with a hero -> nothing"] = function()
	local flow = opened()
	expect.equal(Flow.attackBlocked(flow, false, 0), "picker")
	Flow.setOpen(flow, false)
	expect.equal(Flow.attackBlocked(flow, false, 1), "notice")
	expect.equal(Flow.attackBlocked(flow, false, 1.5), "none", "throttled")
	expect.equal(Flow.attackBlocked(flow, false, 1 + Flow.NudgeCooldown), "notice")
	expect.equal(Flow.attackBlocked(flow, true, 10), "none")
end

return cases
