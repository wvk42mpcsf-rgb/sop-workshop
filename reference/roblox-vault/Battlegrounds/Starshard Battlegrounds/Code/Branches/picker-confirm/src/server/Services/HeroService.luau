--!strict
-- Spawning and hero choice. Characters don't auto-load: the server loads each one, dresses it with the
-- equipped hero's look, places it, and registers it with CombatService. Hero swaps are free between the 4
-- starters but blocked for a few seconds after combat so nobody swaps to escape a fight.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CombatService = require(script.Parent.CombatService)
local Config = require(ReplicatedStorage.Shared.Config)
local DataService = require(script.Parent.DataService)
local Fighter = require(script.Parent.Parent.Combat.Fighter)
local FighterState = require(ReplicatedStorage.Shared.Logic.FighterState)
local HeroLook = require(ReplicatedStorage.Shared.Visual.HeroLook)
local HeroRegistry = require(ReplicatedStorage.Shared.Data.HeroRegistry)
local Map = require(ReplicatedStorage.Shared.Data.Map)
local Net = require(ServerScriptService.Server.Net)
local RateLimiter = require(ReplicatedStorage.Shared.Logic.RateLimiter)
local Registry = require(script.Parent.Parent.Combat.Registry)
local Validate = require(ReplicatedStorage.Shared.Logic.Validate)

type Fighter = Fighter.Fighter

local HeroService = {}

local selectBuckets: { [Player]: RateLimiter.Bucket } = {}
local firstSpawnDone: { [Player]: boolean } = {}
-- R178 review fix: the generation of the load in progress (nil = none). Held through EVERY yield of a spawn
-- (stream, LoadCharacterAsync, the rig waits) until the fighter is registered or the spawn gave up, and released
-- exactly once, only by the spawn that owns it.
local spawning: { [Player]: number } = {}
local spawnGeneration = 0

local function sendProfile(player: Player)
	local data = DataService.get(player)
	if not data then
		return
	end
	local owned = {}
	for id in data.Owned do
		table.insert(owned, id)
	end
	table.sort(owned)
	Net.Profile.Fire(player, {
		Shards = data.Shards,
		Equipped = data.Equipped,
		Owned = owned,
		Kos = data.Stats.Kos,
		Bonked = data.Stats.Bonked,
	})
end

local function spawnPoint(player: Player): Vector3
	if not firstSpawnDone[player] then
		firstSpawnDone[player] = true
		local p = Map.firstSpawn
		return Vector3.new(p.x, p.y, p.z)
	end
	local points = Map.spawnPoints
	local p = points[math.random(1, #points)]
	return Vector3.new(p.x, p.y, p.z)
end

-- Loads (or reloads) the player's character as `heroId`. `at` keeps the position for hero swaps.
-- R178: true only when the new fighter is registered (the picker's answer depends on it).
local function load(player: Player, generation: number, at: CFrame?, keepHp: number?): boolean
	-- Still this spawn's turn after a yield: the player is here and no newer spawn / departure took the gate.
	local function current(): boolean
		return spawning[player] == generation and player.Parent == Players
	end
	local data = DataService.get(player)
	local hero = HeroRegistry.get(if data then data.Equipped else HeroRegistry.defaultId)
		or HeroRegistry.byId[HeroRegistry.defaultId]
	local old = Registry.fromPlayer(player)
	if old then
		CombatService.unregister(old)
	end
	local target = at or CFrame.new(spawnPoint(player))
	-- R133: StreamingEnabled is on (default.project.json), so make sure the client has the floor around the
	-- spawn before the character is put there (a live server may not have streamed it yet). Best effort.
	pcall(function()
		player:RequestStreamAroundAsync(target.Position, 2)
	end)
	if not current() then
		return false
	end
	local ok = pcall(function()
		player:LoadCharacterAsync()
	end)
	if not ok or not current() then
		return false
	end
	local character = player.Character
	if not character then
		return false
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 5)
	if not current() or player.Character ~= character then
		return false -- left, or the character was replaced while we waited: never register an abandoned rig
	end
	local root = character:FindFirstChild("HumanoidRootPart") or character:WaitForChild("HumanoidRootPart", 5)
	if not current() or player.Character ~= character or character.Parent == nil then
		return false
	end
	if not (humanoid and humanoid:IsA("Humanoid") and root and root:IsA("BasePart")) then
		return false
	end
	HeroLook.apply(character, hero)
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	character:PivotTo(target)
	local fighter = Fighter.new(character, humanoid, root, hero, os.clock())
	fighter.player = player
	fighter.name = player.DisplayName
	if keepHp then
		fighter.state.hp = math.clamp(keepHp, 1, Config.Fighter.MaxHealth)
		fighter.state.protectedUntil = 0
	end
	CombatService.register(fighter)
	CombatService.resetMovementGuard(fighter)
	sendProfile(player)
	return true
end

function HeroService.spawn(player: Player, at: CFrame?, keepHp: number?): boolean
	if spawning[player] ~= nil or player.Parent ~= Players then
		return false
	end
	spawnGeneration += 1
	local generation = spawnGeneration
	spawning[player] = generation
	local ok, loaded = pcall(load, player, generation, at, keepHp)
	if spawning[player] == generation then
		spawning[player] = nil -- released once, on every exit (an error included), and only by its owner
	end
	if not ok then
		warn(`[HeroService] spawn failed for {player.Name}: {loaded}`)
		return false
	end
	return loaded == true
end

local function inCombat(fighter: Fighter): boolean
	local t = os.clock()
	for _, entry in fighter.crowd do
		if t - entry.last < Config.Fighter.HeroSwapCombatLock then
			return true
		end
	end
	for _, entry in fighter.contributions do
		if t - entry.at < Config.Fighter.HeroSwapCombatLock then
			return true
		end
	end
	return FighterState.phase(fighter.state, t) ~= "Free"
end

-- Shared with MonetizationService: no purchase prompts mid-fight.
function HeroService.inCombat(fighter: Fighter): boolean
	return inCombat(fighter)
end

-- R177: every answered request ends in Net.HeroSelected (the picker closes only on Ok). Rate-limited spam gets
-- no answer. `heroId` is echoed back cut to the event's 24 characters. R178: `requestId` (the client's own
-- counter) is echoed too, and a player who left while the swap loaded gets nothing.
local function answer(player: Player, heroId: string, requestId: number, ok: boolean)
	if player.Parent ~= Players then
		return
	end
	Net.HeroSelected.Fire(player, { Hero = string.sub(heroId, 1, 24), RequestId = requestId, Ok = ok })
end

local function onSelect(player: Player, heroId: string, requestId: number)
	local bucket = selectBuckets[player]
	if not bucket or not RateLimiter.take(bucket, os.clock()) then
		return
	end
	local data = DataService.get(player)
	if not data then
		answer(player, heroId, requestId, false)
		return
	end
	-- R178: a load already running would ignore this pick (HeroService.spawn refuses to overlap), so say so
	-- instead of answering Ok for a swap that never happens.
	if spawning[player] ~= nil then
		Net.Notice.Fire(player, { Text = "Your hero is still loading. Try again in a moment.", Kind = 1 })
		answer(player, heroId, requestId, false)
		return
	end
	local ok, reason = Validate.heroId(heroId, HeroRegistry.byId, data.Owned)
	if not ok then
		Net.Notice.Fire(player, { Text = `Can't pick that hero ({reason}).`, Kind = 1 })
		answer(player, heroId, requestId, false)
		return
	end
	local fighter = Registry.fromPlayer(player)
	-- Already playing this hero AND it is still the equipped one: a successful no-op (no respawn). R178: if a KO'd
	-- player picked another hero for the next life, picking the current one again must re-equip it, so it falls
	-- through to the KO branch below.
	if fighter and fighter.hero.id == heroId and data.Equipped == heroId then
		answer(player, heroId, requestId, true)
		return
	end
	if fighter and not fighter.state.ko and inCombat(fighter) then
		Net.Notice.Fire(player, { Text = "Finish the fight first! Swap in a few seconds.", Kind = 1 })
		answer(player, heroId, requestId, false)
		return
	end
	DataService.setEquipped(player, heroId)
	local loaded = true
	if fighter and not fighter.state.ko then
		loaded = HeroService.spawn(player, fighter.root.CFrame, fighter.state.hp)
	elseif not fighter then
		loaded = HeroService.spawn(player)
	else
		sendProfile(player) -- KO'd: the new hero is used on respawn
	end
	if not loaded and player.Parent == Players then
		-- Equipped stays the new pick (as before R178), so the next respawn or a retry still loads it.
		Net.Notice.Fire(player, { Text = "Your hero couldn't load. Tap PLAY to try again.", Kind = 1 })
	end
	answer(player, heroId, requestId, loaded)
end

function HeroService.start()
	-- A plain rig for the client's character-select ViewportFrame previews.
	task.spawn(function()
		local ok, rig = pcall(function()
			return Players:CreateHumanoidModelFromDescription(
				Instance.new("HumanoidDescription"),
				Enum.HumanoidRigType.R15
			)
		end)
		if ok and rig then
			rig.Name = "HeroPreviewRig"
			for _, item in rig:GetDescendants() do
				if item:IsA("Script") or item:IsA("LocalScript") then
					item:Destroy()
				end
			end
			rig.Parent = ReplicatedStorage
		end
	end)

	DataService.loaded:Connect(function(player: Player)
		selectBuckets[player] = RateLimiter.new(Config.Rate.SelectBurst, Config.Rate.SelectPerSecond, os.clock())
		HeroService.spawn(player)
	end)
	DataService.changed:Connect(function(player: Player)
		sendProfile(player)
	end)
	Net.SelectHero.On(function(player, data)
		onSelect(player, data.Hero, data.RequestId)
	end)
	CombatService.knockedOut:Connect(function(fighter: Fighter)
		local player = fighter.player
		if not player then
			return
		end
		task.delay(math.max(0, Config.Fighter.RespawnDelay - Config.Fighter.KoRagdollTime), function()
			if player.Parent == Players then
				HeroService.spawn(player)
			end
		end)
	end)
	Players.PlayerRemoving:Connect(function(player)
		selectBuckets[player] = nil
		firstSpawnDone[player] = nil
		spawning[player] = nil
	end)
end

return HeroService
