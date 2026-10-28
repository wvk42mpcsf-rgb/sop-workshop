-- R177 picker hint: the real HeroService answers every SelectHero with Net.HeroSelected, and the client's
-- PickerFlow (Shared/Logic/PickerFlow) closes the picker only on that server Ok. Refusals keep it open.
local Boot = require("./harness/Boot")

local v = Boot.v
local FORWARD = v(0, 0, -1)
local BACK = v(0, 0, 1)

local cases = {}

local function answers(world, player): { any }
	return world.sentOf("HeroSelected", player)
end

local function last(list: { any }): any
	return list[#list]
end

-- The client half: PLAY -> SelectHero -> the server's answer -> PickerFlow.onResult.
local function pick(s, flow, player, hero: string, owned: boolean): (string, any?)
	local Flow = s.world.require("ReplicatedStorage.Shared.Logic.PickerFlow")
	local before = #answers(s.world, player)
	local result, requestId = Flow.requestPlay(flow, hero, owned, s.world.now)
	if result ~= "fire" then
		return result, nil
	end
	s.world.client("SelectHero", player, { Hero = hero, RequestId = requestId })
	s.world.advance(0.1)
	local list = answers(s.world, player)
	if #list == before then
		return "no answer", nil
	end
	local packet = last(list)
	return Flow.onResult(flow, packet.RequestId, packet.Hero, packet.Ok), packet
end

local function newFlow(s)
	local Flow = s.world.require("ReplicatedStorage.Shared.Logic.PickerFlow")
	local flow = Flow.new()
	Flow.setOpen(flow, true)
	return Flow, flow
end

cases["picker: an owned hero is confirmed by the server and only then closes the picker"] = function(world)
	local s = Boot.server(world)
	local player, fighter = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local Flow, flow = newFlow(s)
	assert(Flow.hintVisible(flow), "the hint shows while the picker is open")
	-- SelectHero alone never closes it: with no answer yet the picker is open and the request pending.
	local result, requestId = Flow.requestPlay(flow, "Ember", true, world.now)
	assert(result == "fire")
	world.client("SelectHero", player, { Hero = "Ember", RequestId = requestId })
	assert(flow.open and flow.pending == "Ember", "pending, still open")
	world.advance(0.1)
	local packet = last(answers(world, player))
	local action = Flow.onResult(flow, packet.RequestId, packet.Hero, packet.Ok)
	assert(packet and packet.Ok == true and packet.Hero == "Ember", "server answered Ok for Ember")
	assert(packet.RequestId == requestId, "the server echoed the RequestId")
	assert(action == "close", `picker closes on the server Ok, got {action}`)
	local now = s.Registry.fromPlayer(player)
	assert(now and now.hero.id == "Ember", "the server really switched")
	assert(fighter ~= nil)
	world.assertClean("picker ok")
end

cases["picker: a locked hero is refused by the server and the picker stays open"] = function(world)
	local s = Boot.server(world)
	local player = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local locked: string? = nil
	for _, hero in s.HeroRegistry.order do
		if not table.find(s.HeroRegistry.starterIds, hero.id) then
			locked = hero.id
			break
		end
	end
	assert(locked, "a non-starter hero exists")
	-- A modified client that skips its own ownership check still gets refused.
	local Flow, flow = newFlow(s)
	local action, packet = pick(s, flow, player, locked :: string, true)
	assert(packet and packet.Ok == false, "server refused the locked hero")
	assert(action == "stay", `picker stays open, got {action}`)
	assert(flow.open and flow.pending == nil, "open, and PLAY works again")
	assert(Flow.hintVisible(flow), "the hint is still up")
	local fighter = s.Registry.fromPlayer(player)
	assert(fighter and fighter.hero.id == s.HeroRegistry.defaultId, "still the default hero")
	local notices = world.sentOf("Notice", player)
	assert(#notices > 0, "the refusal keeps its Notice")
	world.assertClean("picker locked")
end

cases["picker: an unknown hero id is refused, never closes the picker"] = function(world)
	local s = Boot.server(world)
	local player = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local _, flow = newFlow(s)
	local action, packet = pick(s, flow, player, "NotAHero", true)
	assert(packet and packet.Ok == false, "refused")
	assert(action == "stay" and flow.open, "still open")
end

cases["picker: swapping mid-fight is refused (combat lock) and the picker stays open"] = function(world)
	local s = Boot.server(world)
	local player, ava = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local ben = Boot.player(s, "Ben", 1002, nil, v(0, 3, -4), BACK)
	Boot.useMove(s, ben, 0, BACK)
	world.advance(0.4)
	assert(#Boot.hitsOn(s, ava) > 0, "Ben's M1 landed on Ava (she is in combat now)")
	local _, flow = newFlow(s)
	local action, packet = pick(s, flow, player, "Ember", true)
	assert(packet and packet.Ok == false, "refused while in combat")
	assert(action == "stay" and flow.open, "still open")
	local fighter = s.Registry.fromPlayer(player)
	assert(fighter and fighter.hero.id == s.HeroRegistry.defaultId, "no swap")
end

cases["picker: re-picking the current hero is confirmed Ok (the picker can close)"] = function(world)
	local s = Boot.server(world)
	local player = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local _, flow = newFlow(s)
	local action, packet = pick(s, flow, player, s.HeroRegistry.defaultId, true)
	assert(packet and packet.Ok == true, "Ok")
	assert(action == "close", `closes, got {action}`)
end

cases["picker: a rate-limited flood gets no answers past the limit; the client times out, picker open"] = function(
	world
)
	local s = Boot.server(world)
	local player = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local before = #answers(world, player)
	for _ = 1, 40 do
		world.client("SelectHero", player, { Hero = "NotAHero", RequestId = 7 })
	end
	world.advance(0.1)
	local got = #answers(world, player) - before
	assert(got < 40, `the limiter drops some requests without an answer ({got} answers)`)
	local Flow, flow = newFlow(s)
	local _, requestId = Flow.requestPlay(flow, "Ember", true, world.now)
	assert(not Flow.expire(flow, requestId, world.now + 1), "still pending at 1 s")
	assert(Flow.expire(flow, requestId, world.now + Flow.PendingTimeout), "times out")
	assert(flow.open and flow.pending == nil, "open, PLAY works again")
end

return cases
