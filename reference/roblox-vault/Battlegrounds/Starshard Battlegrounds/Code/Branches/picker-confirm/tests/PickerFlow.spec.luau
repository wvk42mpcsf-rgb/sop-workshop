-- R177 picker hint (Shared/Logic/PickerFlow): hint while open, close only on the server's Ok, stay open on a
-- refusal or timeout, and the no-hero attack nudge.
-- R178 picker-confirm: RequestId correlation, onboarding that survives respawns, 8 s timeout. The cases marked
-- [patch] are the ChatGPT/Codex patch's 10 pure selection-state tests (tests/Picker.spec.luau there), adapted to
-- PickerFlow and its single Net.HeroSelected answer.
local Flow = require("../src/shared/Logic/PickerFlow")
local expect = require("./lib/expect")

local cases = {}

local function opened()
	local flow = Flow.new()
	Flow.setOpen(flow, true)
	return flow
end

-- PLAY at `now`; returns the RequestId it sent (asserts it was sent).
local function play(flow, hero: string, now: number?): number
	local result, id = Flow.requestPlay(flow, hero, true, now or 0)
	expect.equal(result, "fire")
	assert(id ~= nil, "a RequestId")
	return id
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
	play(flow, "Ember", 0)
	expect.truthy(flow.open)
	expect.equal(flow.pending, "Ember")
	expect.equal(Flow.requestPlay(flow, "Ember", true, 0.2), "pending", "no double send while waiting")
end

cases["play: a locked hero never sends"] = function()
	local flow = opened()
	local result, id = Flow.requestPlay(flow, "Talonix", false, 0)
	expect.equal(result, "locked")
	expect.equal(id, nil)
	expect.equal(flow.pending, nil)
end

cases["result: server Ok closes; refusal stays open with PLAY usable again"] = function()
	local flow = opened()
	local first = play(flow, "Ember", 0)
	expect.equal(Flow.onResult(flow, first, "Ember", false), "stay")
	expect.equal(flow.pending, nil)
	local second = play(flow, "Ember", 1)
	expect.equal(Flow.onResult(flow, second, "Ember", true), "close")
	expect.equal(flow.confirmed, "Ember")
end

cases["result: an answer for a hero this picker didn't ask for never closes it"] = function()
	local flow = opened()
	local id = play(flow, "Ember", 0)
	expect.equal(Flow.onResult(flow, id, "Stone", true), "ignore")
	expect.equal(Flow.onResult(flow, id, "Stone", false), "ignore")
	expect.equal(flow.pending, "Ember")
end

cases["result: Ok after BACK closed the picker does nothing to the UI but records the hero"] = function()
	local flow = opened()
	local id = play(flow, "Ember", 0)
	Flow.setOpen(flow, false)
	expect.equal(Flow.onResult(flow, id, "Ember", true), "ignore")
	expect.equal(flow.confirmed, "Ember")
end

cases["timeout: no answer within PendingTimeout clears pending, picker stays open"] = function()
	local flow = opened()
	local id = play(flow, "Ember", 10)
	expect.truthy(not Flow.expire(flow, id, 10 + Flow.PendingTimeout - 0.1))
	expect.truthy(Flow.expire(flow, id, 10 + Flow.PendingTimeout))
	expect.truthy(flow.open and flow.pending == nil)
	play(flow, "Ember", 20)
end

cases["timeout: 8 s, longer than one 5 s rig wait in HeroService.spawn"] = function()
	expect.equal(Flow.PendingTimeout, 8)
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

-- ── R178 [patch] cases ──

cases["[patch] fresh join remains unconfirmed until the matching success"] = function()
	local flow = opened()
	expect.equal(flow.confirmed, nil)
	local id = play(flow, "Shield")
	expect.truthy(flow.confirmed == nil and flow.pendingId == id)
	expect.equal(Flow.onResult(flow, id, "Shield", true), "close")
	expect.truthy(flow.confirmed == "Shield" and flow.pending == nil)
end

cases["[patch] locked or combat-rejected picks remain unconfirmed and can retry"] = function()
	local flow = opened()
	local id = play(flow, "Talonix")
	expect.equal(Flow.onResult(flow, id, "Talonix", false), "stay")
	expect.truthy(flow.confirmed == nil and flow.pending == nil)
	play(flow, "Shield")
end

cases["[patch] double taps cannot create concurrent requests"] = function()
	local flow = opened()
	local id = play(flow, "Shield", 0)
	local result, second = Flow.requestPlay(flow, "Ember", true, 0.05)
	expect.equal(result, "pending")
	expect.equal(second, nil)
	expect.truthy(flow.pending == "Shield" and flow.pendingId == id)
end

cases["[patch] mismatched request ids and heroes cannot dismiss the picker"] = function()
	local flow = opened()
	local id = play(flow, "Ember")
	expect.equal(Flow.onResult(flow, id + 1, "Ember", true), "ignore")
	expect.equal(Flow.onResult(flow, id, "Shield", true), "ignore")
	expect.truthy(flow.pendingId == id and flow.confirmed == nil and flow.open)
end

cases["[patch] timeout permits retry without pretending the choice succeeded"] = function()
	local flow = opened()
	local id = play(flow, "Ember", 0)
	expect.truthy(Flow.expire(flow, id, Flow.PendingTimeout))
	expect.truthy(flow.confirmed == nil and flow.pending == nil)
	play(flow, "Ember", Flow.PendingTimeout + 1)
end

cases["[patch] late success for a timed-out request cannot accept the retry"] = function()
	local flow = opened()
	local old = play(flow, "Ember", 0)
	Flow.expire(flow, old, Flow.PendingTimeout)
	local current = play(flow, "Ember", Flow.PendingTimeout + 1)
	expect.truthy(old ~= current)
	expect.equal(Flow.onResult(flow, old, "Ember", true), "ignore")
	expect.truthy(flow.pendingId == current and flow.confirmed == nil and flow.open)
	expect.equal(Flow.onResult(flow, current, "Ember", true), "close")
end

cases["[patch] old timeout does not cancel a new request"] = function()
	local flow = opened()
	local old = play(flow, "Shield", 0)
	Flow.onResult(flow, old, "Shield", true)
	local current = play(flow, "Ember", 1)
	expect.truthy(not Flow.expire(flow, old, 100))
	expect.equal(flow.pendingId, current)
end

cases["[patch] failed later swaps preserve the already completed onboarding"] = function()
	local flow = opened()
	local first = play(flow, "Shield")
	Flow.onResult(flow, first, "Shield", true)
	Flow.setOpen(flow, true)
	local nextPick = play(flow, "Ember", 1)
	expect.equal(Flow.onResult(flow, nextPick, "Ember", false), "stay")
	expect.equal(flow.confirmed, "Shield")
end

cases["[patch] duplicate replies and unsolicited replies have no effect"] = function()
	local flow = opened()
	expect.equal(Flow.onResult(flow, 1, "Shield", true), "ignore")
	expect.equal(flow.confirmed, nil, "an unsolicited Ok never confirms")
	local id = play(flow, "Shield")
	expect.equal(Flow.onResult(flow, id, "Shield", true), "close")
	expect.equal(Flow.onResult(flow, id, "Shield", false), "ignore")
	expect.equal(flow.confirmed, "Shield")
end

cases["[patch] request counter stays inside nonzero u32"] = function()
	local flow = opened()
	flow.serial = Flow.MaxRequestId
	expect.equal(play(flow, "Shield"), 1)
	expect.equal(Flow.MaxRequestId, 4294967295)
end

-- ── R178 additions ──

cases["onboarding: the picker hint hides after the first confirmed pick, and stays hidden on reopen"] = function()
	local flow = opened()
	local id = play(flow, "Shield")
	Flow.onResult(flow, id, "Shield", true)
	Flow.setOpen(flow, false)
	Flow.setOpen(flow, true)
	expect.truthy(not Flow.hintVisible(flow))
end

cases["onboarding: HUD reminder only while unconfirmed and the picker is closed"] = function()
	expect.truthy(Flow.reminderVisible(false, false))
	expect.truthy(not Flow.reminderVisible(false, true), "the picker shows its own hint")
	expect.truthy(not Flow.reminderVisible(true, false))
	expect.equal(Flow.REMINDER, "Pick a hero to fight · HEROES")
end

cases["late Ok for the latest timed-out request (no retry yet) completes onboarding without closing"] = function()
	local flow = opened()
	local id = play(flow, "Ember", 0)
	Flow.expire(flow, id, Flow.PendingTimeout)
	expect.equal(Flow.onResult(flow, id, "Ember", true), "ignore")
	expect.truthy(flow.confirmed == "Ember" and flow.open)
	-- a late refusal never confirms
	local flow2 = opened()
	local id2 = play(flow2, "Ember", 0)
	Flow.expire(flow2, id2, Flow.PendingTimeout)
	expect.equal(Flow.onResult(flow2, id2, "Ember", false), "ignore")
	expect.equal(flow2.confirmed, nil)
end

cases["R178 review: BACK then reopen, a late Ok for the old request never closes the reopened picker"] = function()
	local flow = opened()
	local id = play(flow, "Ember", 0)
	Flow.setOpen(flow, false)
	Flow.setOpen(flow, true)
	expect.equal(flow.pending, nil, "the reopened picker has nothing in flight")
	expect.equal(Flow.onResult(flow, id, "Ember", true), "ignore")
	expect.truthy(flow.open and flow.confirmed == "Ember", "stays open, onboarding done")
end

cases["R178 review: BACK then reopen, browsing and PLAY again work at once"] = function()
	local flow = opened()
	local old = play(flow, "Ember", 0)
	Flow.setOpen(flow, false)
	Flow.setOpen(flow, true)
	local current = play(flow, "Ember", 0.5) -- same hero, no 'pending' block
	expect.truthy(current ~= old)
	expect.equal(Flow.onResult(flow, old, "Ember", false), "ignore", "the old refusal is not this request's")
	expect.equal(flow.pendingId, current)
	expect.equal(Flow.onResult(flow, current, "Ember", true), "close")
end

cases["R178 review: a late Ok for the closed request after a retry marks onboarding, the retry still decides"] = function()
	local flow = opened()
	local old = play(flow, "Ember", 0)
	Flow.setOpen(flow, false)
	Flow.setOpen(flow, true)
	local current = play(flow, "Stone", 1)
	expect.equal(Flow.onResult(flow, old, "Ember", true), "ignore")
	expect.truthy(flow.confirmed == "Ember" and flow.pendingId == current and flow.open)
	expect.equal(Flow.onResult(flow, current, "Stone", false), "stay")
end

cases["R178 review: a late refusal for the closed request confirms nothing"] = function()
	local flow = opened()
	local id = play(flow, "Ember", 0)
	Flow.setOpen(flow, false)
	expect.equal(Flow.onResult(flow, id, "Ember", false), "ignore")
	expect.equal(flow.confirmed, nil)
	expect.equal(Flow.onResult(flow, id, "Ember", true), "ignore", "a duplicate after the refusal does nothing")
	expect.equal(flow.confirmed, nil)
end

return cases
