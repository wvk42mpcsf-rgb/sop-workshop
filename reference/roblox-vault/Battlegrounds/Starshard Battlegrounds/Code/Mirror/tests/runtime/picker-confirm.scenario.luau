-- R178 picker-confirm: the server half of the ChatGPT/Codex patch's 12 SelectionService tests
-- (tests/picker/SelectionService.spec.luau there), ported onto the REAL HeroService in the fake world. Every
-- answer is Net.HeroSelected { Hero, RequestId, Ok } (one message, not a parallel SelectHeroResult), and the
-- RequestId is only echoed back, never trusted.
local Boot = require("./harness/Boot")

local v = Boot.v
local FORWARD = v(0, 0, -1)
local BACK = v(0, 0, 1)

local cases = {}

local function answers(world, player): { any }
	return world.sentOf("HeroSelected", player)
end

local function noticesSince(world, player, before: number): { string }
	local out = {}
	local list = world.sentOf("Notice", player)
	for i = before + 1, #list do
		table.insert(out, list[i].Text)
	end
	return out
end

-- Count every LoadCharacterAsync (a respawn) and let a case swap in its own behaviour.
local function instrument(player): any
	local props = rawget(player, "__").props
	local real = props.LoadCharacterAsync
	local probe: any = { loads = 0, impl = nil }
	props.LoadCharacterAsync = function(self)
		probe.loads += 1
		if probe.impl then
			return probe.impl(self, real)
		end
		return real(self)
	end
	return probe
end

local function select(world, player, hero: string, id: number): any?
	local before = #answers(world, player)
	world.client("SelectHero", player, { Hero = hero, RequestId = id })
	world.advance(0.1)
	local list = answers(world, player)
	assert(#list <= before + 1, "one request, at most one answer")
	return list[before + 1]
end

local function lockedHero(s): string
	for _, hero in s.HeroRegistry.order do
		if not table.find(s.HeroRegistry.starterIds, hero.id) then
			return hero.id
		end
	end
	error("no non-starter hero")
end

cases["[patch] same-hero PLAY is a correlated success without a respawn"] = function(world)
	local s = Boot.server(world)
	local player, fighter = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local probe = instrument(player)
	local packet = select(world, player, s.HeroRegistry.defaultId, 41)
	assert(packet and packet.Ok == true and packet.RequestId == 41, "Ok, id echoed")
	assert(probe.loads == 0 and s.Registry.fromPlayer(player) == fighter, "no respawn")
	world.assertClean("same hero")
end

cases["[patch] an owned swap is acknowledged only after the spawn finished"] = function(world)
	local s = Boot.server(world)
	local player = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local probe = instrument(player)
	local profiles = #world.sentOf("Profile", player)
	local packet = select(world, player, "Ember", 42)
	assert(packet and packet.Ok == true and packet.Hero == "Ember" and packet.RequestId == 42, "Ok for Ember #42")
	assert(probe.loads == 1, "one load")
	assert(#world.sentOf("Profile", player) > profiles, "spawn's Profile went out")
	-- ordering: the ack goes out after the spawn's Profile (HeroService.spawn returned before answering)
	local profileAt, ackAt = 0, 0
	for index, p in world.sent do
		if p.to == player and p.event == "Profile" then
			profileAt = index
		elseif p.to == player and p.event == "HeroSelected" and p.data.RequestId == 42 then
			ackAt = index
		end
	end
	assert(profileAt > 0 and ackAt > profileAt, "ack after the spawn")
	local fighter = s.Registry.fromPlayer(player)
	assert(fighter and fighter.hero.id == "Ember", "really Ember")
	world.assertClean("swap")
end

cases["[patch] an unowned hero is refused and changes nothing"] = function(world)
	local s = Boot.server(world)
	local player = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local probe = instrument(player)
	local packet = select(world, player, lockedHero(s), 43)
	assert(packet and packet.Ok == false and packet.RequestId == 43, "refused #43")
	local data = s.DataService.get(player)
	assert(data and data.Equipped == s.HeroRegistry.defaultId, "Equipped unchanged")
	assert(probe.loads == 0, "no respawn")
end

cases["[patch] an invalid hero id is refused and changes nothing"] = function(world)
	local s = Boot.server(world)
	local player = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local packet = select(world, player, "NotAHero", 44)
	assert(packet and packet.Ok == false and packet.RequestId == 44, "refused #44")
	local data = s.DataService.get(player)
	assert(data and data.Equipped == s.HeroRegistry.defaultId, "Equipped unchanged")
end

cases["[patch] the combat lock answers a negative ack and keeps the hero"] = function(world)
	local s = Boot.server(world)
	local player, ava = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local ben = Boot.player(s, "Ben", 1002, nil, v(0, 3, -4), BACK)
	Boot.useMove(s, ben, 0, BACK)
	world.advance(0.4)
	assert(#Boot.hitsOn(s, ava) > 0, "Ava is in combat")
	local packet = select(world, player, "Ember", 45)
	assert(packet and packet.Ok == false and packet.RequestId == 45, "refused #45")
	local data = s.DataService.get(player)
	assert(data and data.Equipped == s.HeroRegistry.defaultId, "Equipped unchanged")
end

cases["[patch] the same equipped hero during combat is an Ok no-op"] = function(world)
	local s = Boot.server(world)
	local player, ava = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local ben = Boot.player(s, "Ben", 1002, nil, v(0, 3, -4), BACK)
	Boot.useMove(s, ben, 0, BACK)
	world.advance(0.4)
	assert(#Boot.hitsOn(s, ava) > 0, "Ava is in combat")
	local probe = instrument(player)
	local packet = select(world, player, s.HeroRegistry.defaultId, 46)
	assert(packet and packet.Ok == true and packet.RequestId == 46, "Ok #46")
	assert(probe.loads == 0 and s.Registry.fromPlayer(player) == ava, "no respawn mid-fight")
end

cases["[patch] a KO'd pick is confirmed for the next life without a respawn"] = function(world)
	local s = Boot.server(world)
	local player, ava = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	ava.state.ko = true
	local probe = instrument(player)
	local packet = select(world, player, "Ember", 47)
	assert(packet and packet.Ok == true and packet.RequestId == 47, "Ok #47")
	assert(probe.loads == 0 and s.Registry.fromPlayer(player) == ava, "KO is not bypassed")
	local data = s.DataService.get(player)
	assert(data and data.Equipped == "Ember", "Ember next life")
end

cases["R178: a KO'd player who picked another hero can re-pick their current one"] = function(world)
	local s = Boot.server(world)
	local player, ava = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	ava.state.ko = true
	select(world, player, "Ember", 1)
	local packet = select(world, player, s.HeroRegistry.defaultId, 2)
	assert(packet and packet.Ok == true and packet.RequestId == 2, "Ok #2")
	local data = s.DataService.get(player)
	assert(data and data.Equipped == s.HeroRegistry.defaultId, "the current hero is equipped again")
end

cases["[patch] a failed load answers Ok false with a notice, and a retry still works"] = function(world)
	local s = Boot.server(world)
	local player = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local probe = instrument(player)
	probe.impl = function()
		error("LoadCharacterAsync failed")
	end
	local notices = #world.sentOf("Notice", player)
	local packet = select(world, player, "Ember", 48)
	assert(packet and packet.Ok == false and packet.RequestId == 48, "Ok false #48, never a false success")
	local texts = noticesSince(world, player, notices)
	assert(texts[#texts] == "Your hero couldn't load. Tap PLAY to try again.", `notice: {texts[#texts]}`)
	-- the spawning gate was released: the retry loads (not 'still loading')
	probe.impl = nil
	local retry = select(world, player, "Ember", 49)
	assert(retry and retry.Ok == true and retry.RequestId == 49, "retry Ok #49")
	local fighter = s.Registry.fromPlayer(player)
	assert(fighter and fighter.hero.id == "Ember", "Ember after the retry")
end

cases["[patch] rate-limited requests never amplify replies"] = function(world)
	local s = Boot.server(world)
	local player = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local before = #answers(world, player)
	for i = 1, 20 do
		world.client("SelectHero", player, { Hero = "NotAHero", RequestId = i })
	end
	world.advance(0.1)
	local got = #answers(world, player) - before
	assert(got == s.Config.Rate.SelectBurst, `{got} answers for 20 requests (burst {s.Config.Rate.SelectBurst})`)
end

cases["[patch] a missing profile is refused"] = function(world)
	local s = Boot.server(world)
	local player = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local realGet = s.DataService.get
	s.DataService.get = function()
		return nil
	end
	local ok, packet = pcall(select, world, player, "Ember", 50)
	s.DataService.get = realGet
	assert(ok, tostring(packet))
	assert(packet and packet.Ok == false and packet.RequestId == 50, "refused #50")
end

cases["[patch] a player who leaves during the load gets no late ack"] = function(world)
	local s = Boot.server(world)
	local player = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local probe = instrument(player)
	probe.impl = function(self, real)
		world.task.wait(1)
		return real(self)
	end
	local before = #answers(world, player)
	world.client("SelectHero", player, { Hero = "Ember", RequestId = 51 })
	world.advance(0.2)
	world.removePlayer(player)
	world.advance(2)
	assert(#answers(world, player) == before, "no ack to a departed player")
end

cases["R178: a pick while the hero is still loading is refused, not a false Ok"] = function(world)
	local s = Boot.server(world)
	local player = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local probe = instrument(player)
	probe.impl = function(self, real)
		world.task.wait(1)
		return real(self)
	end
	local before = #answers(world, player)
	world.client("SelectHero", player, { Hero = "Ember", RequestId = 52 })
	world.advance(0.2)
	local notices = #world.sentOf("Notice", player)
	world.client("SelectHero", player, { Hero = "Stone", RequestId = 53 })
	world.advance(0.1)
	local list = answers(world, player)
	assert(#list == before + 1 and list[#list].RequestId == 53 and list[#list].Ok == false, "#53 refused")
	local texts = noticesSince(world, player, notices)
	assert(texts[#texts] == "Your hero is still loading. Try again in a moment.", `notice: {texts[#texts]}`)
	world.advance(1.5)
	list = answers(world, player)
	assert(list[#list].RequestId == 52 and list[#list].Ok == true, "#52 answered Ok after its load")
	local fighter = s.Registry.fromPlayer(player)
	assert(fighter and fighter.hero.id == "Ember", "the first pick won")
end

-- R178 review fix (Picker Confirm Review must-fix): LoadCharacterAsync returns a rig whose Humanoid has not
-- arrived yet, so HeroService's WaitForChild yields. The gate must be held through that wait (and the root
-- wait) until the fighter is registered. `gates` collects the parked waits so a case can release them in any
-- order.
local function lateHumanoid(world, probe, gates: { () -> () })
	probe.impl = function(self, real)
		real(self)
		local character = self.Character
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		humanoid.Parent = nil
		local props = rawget(character, "__").props
		props.WaitForChild = function(this, name)
			if name ~= "Humanoid" then
				return this:FindFirstChild(name)
			end
			local thread = coroutine.running()
			table.insert(gates, function()
				if character.Parent ~= nil then
					humanoid.Parent = character
				end
				world.task.spawn(thread, if character.Parent ~= nil then humanoid else nil)
			end)
			return coroutine.yield()
		end
	end
end

cases["R178 review: a second pick during the rig waits is refused and only the current character registers"] = function(
	world
)
	local s = Boot.server(world)
	local player = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local probe = instrument(player)
	local gates = {}
	lateHumanoid(world, probe, gates)
	local before = #answers(world, player)
	world.client("SelectHero", player, { Hero = "Ember", RequestId = 60 })
	world.advance(0.1)
	assert(#gates == 1, "the first load parked in WaitForChild")
	local loadsAfterFirst = probe.loads
	world.client("SelectHero", player, { Hero = "Stone", RequestId = 61 })
	world.advance(0.1)
	assert(probe.loads == loadsAfterFirst, "the second pick started no load while the first still waits")
	-- release the parked waits in inverse order
	for i = #gates, 1, -1 do
		gates[i]()
	end
	world.advance(0.2)
	local list = answers(world, player)
	assert(#list == before + 2, `two answers, got {#list - before}`)
	local byId = {}
	for i = before + 1, #list do
		byId[list[i].RequestId] = list[i].Ok
	end
	assert(byId[61] == false, "#61 refused while loading")
	assert(byId[60] == true, "#60 Ok after the rig finished")
	local registered = 0
	for _, fighter in s.Registry.all() do
		if fighter.player == player then
			registered += 1
			assert(fighter.model == player.Character, "the registered fighter is the current character")
		end
	end
	assert(registered == 1, `one fighter for the player, got {registered}`)
	local fighter = s.Registry.fromPlayer(player)
	local profile = world.sentOf("Profile", player)
	assert(fighter.hero.id == "Ember" and s.DataService.get(player).Equipped == "Ember", "the equipped hero plays")
	assert(profile[#profile].Equipped == "Ember", "the last profile matches the equipped hero")
end

cases["R178 review: a player who leaves during the rig wait registers nothing and frees the gate"] = function(world)
	local s = Boot.server(world)
	local player = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local probe = instrument(player)
	local gates = {}
	lateHumanoid(world, probe, gates)
	local before = #answers(world, player)
	world.client("SelectHero", player, { Hero = "Ember", RequestId = 62 })
	world.advance(0.1)
	assert(#gates == 1, "parked in WaitForChild")
	world.removePlayer(player)
	gates[1]()
	world.advance(0.5)
	assert(#answers(world, player) == before, "no ack to a departed player")
	for _, fighter in s.Registry.all() do
		assert(fighter.player ~= player, "no fighter registered for the departed player")
	end
end

return cases
