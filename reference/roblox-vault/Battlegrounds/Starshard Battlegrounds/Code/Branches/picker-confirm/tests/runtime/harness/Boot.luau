-- Boots the REAL server services in a fake world (same start order as src/server/Main.server.luau, minus
-- WorldService's map build and DummyService's pads, which scenarios replace with their own geometry and
-- dummies made the way DummyService makes them).
local roblox = require("@lune/roblox")

local Vector3 = roblox.Vector3
local CFrame = roblox.CFrame

local Boot = {}

local S = "ServerScriptService.Server."
local R = "ReplicatedStorage.Shared."

function Boot.server(world: any, options: { floor: boolean? }?)
	local s: any = {}
	s.world = world
	s.CombatService = world.require(S .. "Services.CombatService")
	s.DataService = world.require(S .. "Services.DataService")
	s.HeroService = world.require(S .. "Services.HeroService")
	s.MonetizationService = world.require(S .. "Services.MonetizationService")
	s.Registry = world.require(S .. "Combat.Registry")
	s.Fighter = world.require(S .. "Combat.Fighter")
	s.Hitboxes = world.require(S .. "Combat.Hitboxes")
	s.Projectiles = world.require(S .. "Combat.Projectiles")
	s.Config = world.require(R .. "Config")
	s.FighterState = world.require(R .. "Logic.FighterState")
	s.HeroRegistry = world.require(R .. "Data.HeroRegistry")
	s.HeroLook = world.require(R .. "Visual.HeroLook")
	s.Monetization = world.require(R .. "Data.Monetization")
	s.MoveLookup = world.require(R .. "Logic.MoveLookup")
	s.DataService.start()
	s.CombatService.start()
	s.HeroService.start()
	s.MonetizationService.start()
	if not options or options.floor ~= false then
		-- A 400 x 400 floor whose top is y = 0.
		world.part(Vector3.new(400, 2, 400), CFrame.new(0, -1, 0), "Floor")
	end
	return s
end

-- A training dummy built exactly like DummyService.spawnDummy does (rig, look, Fighter.new, register).
function Boot.dummy(s: any, heroId: string, position: any, look: any?, mode: string?): any
	local world = s.world
	local hero = s.HeroRegistry.byId[heroId]
	assert(hero, `unknown hero {heroId}`)
	local rig = world.makeRig()
	rig.Name = `Dummy_{heroId}`
	s.HeroLook.apply(rig, hero)
	local facing = look or Vector3.new(0, 0, 1)
	rig:PivotTo(CFrame.lookAt(position, position + facing))
	rig.Parent = world.workspace
	local humanoid = rig:FindFirstChildOfClass("Humanoid")
	local root = rig:FindFirstChild("HumanoidRootPart")
	local fighter = s.Fighter.new(rig, humanoid, root, hero, world.now)
	fighter.dummy = mode or "Standing"
	fighter.state.protectedUntil = 0
	s.CombatService.register(fighter)
	return fighter
end

-- A player who joins for real (PlayerAdded -> DataService session -> HeroService.spawn -> CombatService) and
-- optionally switches hero through the real SelectHero intent. Spawn protection is waited out.
function Boot.player(s: any, name: string, userId: number, heroId: string?, position: any, look: any?, ping: number?)
	local world = s.world
	local player = world.addPlayer(name, userId, ping)
	world.advance(0.1)
	if heroId and heroId ~= s.HeroRegistry.defaultId then
		local data = s.DataService.get(player)
		assert(data, `{name} has no profile`)
		data.Owned[heroId] = true
		world.client("SelectHero", player, { Hero = heroId, RequestId = 1 })
		world.advance(0.1)
	end
	local fighter = s.Registry.fromPlayer(player)
	assert(fighter, `{name} never became a fighter`)
	assert(heroId == nil or fighter.hero.id == heroId, `{name} is {fighter.hero.id}, wanted {heroId}`)
	local facing = look or Vector3.new(0, 0, -1)
	fighter.model:PivotTo(CFrame.lookAt(position, position + facing))
	s.CombatService.resetMovementGuard(fighter)
	world.advance(s.Config.Fighter.SpawnProtection + 0.1)
	return player, fighter
end

-- Client intents, exactly as Blink would deliver them to the server handlers.
function Boot.useMove(s: any, player: any, slot: number, aim: any, jump: boolean?)
	s.world.client("UseMove", player, { Slot = slot, Aim = aim, Jump = jump == true })
end

function Boot.slotOf(s: any, fighter: any, moveId: string): number
	local slot = s.MoveLookup.slotOf(fighter.hero, moveId)
	assert(slot, `{fighter.hero.id} has no move {moveId}`)
	return slot
end

-- HitFx packets that landed on `fighter` (Kind: see CombatService HIT_KIND).
function Boot.hitsOn(s: any, fighter: any, since: number?): { any }
	local list = {}
	for _, packet in s.world.sent do
		if packet.event == "HitFx" and packet.data.Victim == fighter.model and packet.at >= (since or -math.huge) then
			table.insert(list, packet.data)
		end
	end
	return list
end

function Boot.near(a: number, b: number, epsilon: number?): boolean
	return math.abs(a - b) <= (epsilon or 1e-6)
end

function Boot.v(x: number, y: number, z: number): any
	return Vector3.new(x, y, z)
end

return Boot
