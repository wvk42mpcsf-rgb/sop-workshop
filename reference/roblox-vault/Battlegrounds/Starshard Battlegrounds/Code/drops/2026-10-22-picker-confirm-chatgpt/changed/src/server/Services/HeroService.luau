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
local spawning: { [Player]: boolean } = {}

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
function HeroService.spawn(player: Player, at: CFrame?, keepHp: number?): boolean
	if spawning[player] or player.Parent ~= Players then
		return false
	end
	spawning[player] = true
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
	local ok = pcall(function()
		player:LoadCharacterAsync()
	end)
	spawning[player] = false
	if not ok then
		return false
	end
	local character = player.Character
	if not character then
		return false
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 5)
	local root = character:FindFirstChild("HumanoidRootPart") or character:WaitForChild("HumanoidRootPart", 5)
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

local function onSelect(player: Player, heroId: string, requestId: number?)
	local bucket = selectBuckets[player]
	if not bucket or not RateLimiter.take(bucket, os.clock()) then
		return
	end
	-- RequestId is u32 on the wire. Zero is reserved for older in-process harness callers.
	local function reply(accepted: boolean)
		if player.Parent == Players then
			Net.SelectHeroResult.Fire(player, { Hero = heroId, RequestId = requestId or 0, Accepted = accepted })
		end
	end
	local data = DataService.get(player)
	if not data or spawning[player] then
		reply(false)
		Net.Notice.Fire(player, { Text = "Your hero is still loading. Try again shortly.", Kind = 1 })
		return
	end
	local ok, reason = Validate.heroId(heroId, HeroRegistry.byId, data.Owned)
	if not ok then
		reply(false)
		Net.Notice.Fire(player, { Text = `Can't pick that hero ({reason}).`, Kind = 1 })
		return
	end
	local fighter = Registry.fromPlayer(player)
	if fighter and fighter.hero.id == heroId and data.Equipped == heroId then
		-- PLAY on the already equipped default is a successful no-op too.
		reply(true)
		return
	end
	if fighter and not fighter.state.ko and inCombat(fighter) then
		reply(false)
		Net.Notice.Fire(player, { Text = "Finish the fight first! Swap in a few seconds.", Kind = 1 })
		return
	end
	DataService.setEquipped(player, heroId)
	local accepted = true
	if fighter and not fighter.state.ko then
		accepted = HeroService.spawn(player, fighter.root.CFrame, fighter.state.hp)
	elseif not fighter then
		accepted = HeroService.spawn(player)
	else
		sendProfile(player) -- KO'd: the new hero is used on respawn
	end
	reply(accepted)
	if not accepted then
		Net.Notice.Fire(player, { Text = "Hero could not load. Please try Play again.", Kind = 1 })
	end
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
