--!strict
-- Player saves with ProfileStore (session locking prevents duplicate sessions). The profile shape and its
-- repair rules live in Shared/Logic/Profile (unit-tested). In Studio without API access ProfileStore uses
-- its mock store; with API access on, Studio opens "<StoreName>_studio" (save-shutdown-fix, SaveCore.storeName),
-- so playtests never touch real data.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local Profile = require(ReplicatedStorage.Shared.Logic.Profile)
local SaveConfig = require(ReplicatedStorage.Shared.SaveConfig)
local SaveCore = require(ReplicatedStorage.Shared.Logic.SaveCore)
local ProfileStore = require(ServerScriptService.ServerVendor.ProfileStore)
local Signal = require(ReplicatedStorage.Packages.Signal)

local store = ProfileStore.New(
	SaveCore.storeName(Config.Data.StoreName, RunService:IsStudio(), SaveConfig.StudioStoreSuffix),
	Profile.template()
)
local profiles: { [Player]: any } = {}

local DataService = {}

DataService.loaded = Signal.new() -- (player, data)
DataService.changed = Signal.new() -- (player, data)

function DataService.get(player: Player): Profile.Data?
	local profile = profiles[player]
	return if profile then profile.Data :: Profile.Data else nil
end

function DataService.addShards(player: Player, amount: number)
	local data = DataService.get(player)
	if data and amount > 0 and amount == amount then
		data.Shards = math.min(data.Shards + math.floor(amount), 10_000_000)
		DataService.changed:Fire(player, data)
	end
end

-- graphics-r1 (10:36 steer, UI Study P2): KOs and Best Streak on Roblox's default player list via leaderstats.
-- Session only (this server visit); nothing new is saved. A player's streak resets when they are KO'd.
local streaks: { [Player]: number } = {}

local function leaderstats(player: Player): (IntValue?, IntValue?)
	local folder: Instance? = player:FindFirstChild("leaderstats")
	if folder == nil then
		local made = Instance.new("Folder")
		made.Name = "leaderstats"
		for _, name in { "KOs", "Best Streak" } do
			local value = Instance.new("IntValue")
			value.Name = name
			value.Value = 0
			value.Parent = made
		end
		made.Parent = player
		folder = made
	end
	local f = folder :: Instance
	return f:FindFirstChild("KOs") :: IntValue?, f:FindFirstChild("Best Streak") :: IntValue?
end

local function trackBoard(player: Player, key: string, amount: number)
	if key == "Kos" then
		local kos, best = leaderstats(player)
		local streak = (streaks[player] or 0) + math.floor(amount)
		streaks[player] = streak
		if kos then
			kos.Value += math.floor(amount)
		end
		if best and streak > best.Value then
			best.Value = streak
		end
	elseif key == "Bonked" then
		streaks[player] = 0
	end
end

function DataService.bumpStat(player: Player, key: "Kos" | "Bonked" | "DamageDealt" | "SurgesUsed", amount: number)
	if amount == amount and amount > 0 then
		trackBoard(player, key, amount)
	end
	local data = DataService.get(player)
	if data and amount == amount and amount > 0 then
		data.Stats[key] = math.floor(data.Stats[key] + amount)
		if key ~= "DamageDealt" then
			DataService.changed:Fire(player, data)
		end
	end
end

function DataService.setEquipped(player: Player, heroId: string)
	local data = DataService.get(player)
	if data and data.Owned[heroId] then
		data.Equipped = heroId
		DataService.changed:Fire(player, data)
	end
end

-- R125: forces a save of the player's profile and waits until a COMPLETED save contains what `check` looks for
-- (e.g. a receipt). False if the profile isn't loaded or active, or no such save lands within `timeout`
-- seconds (DataStore outage, the player left). Yields; call from its own thread (ProcessReceipt is one).
function DataService.confirmSaved(player: Player, check: (saved: any) -> boolean, timeout: number): boolean
	local profile = profiles[player]
	if profile == nil or not profile:IsActive() then
		return false
	end
	local function holds(saved: any): boolean
		return type(saved) == "table" and check(saved)
	end
	if holds(profile.LastSavedData) then
		return true -- already in the saved copy (a retry after an earlier save went through)
	end
	local confirmed = false
	local connection = profile.OnAfterSave:Connect(function(saved: any)
		if holds(saved) then
			confirmed = true
		end
	end)
	profile:Save()
	local waited = 0
	while not confirmed and waited < timeout and profile:IsActive() do
		task.wait(0.1)
		waited += 0.1
	end
	connection:Disconnect()
	return confirmed
end

local function onPlayerAdded(player: Player)
	leaderstats(player)
	local profile = store:StartSessionAsync(`{player.UserId}`, {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})
	if profile == nil then
		player:Kick("Could not load your data. Please rejoin.")
		return
	end
	profile:AddUserId(player.UserId)
	profile:Reconcile()
	Profile.sanitize(profile.Data)
	profile.OnSessionEnd:Connect(function()
		profiles[player] = nil
		player:Kick("Your data was loaded on another server. Please rejoin.")
	end)
	if player.Parent == Players then
		profiles[player] = profile
		DataService.loaded:Fire(player, profile.Data)
	else
		profile:EndSession()
	end
end

function DataService.start()
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player: Player)
		streaks[player] = nil
		local profile = profiles[player]
		if profile then
			profile:EndSession()
		end
	end)
end

return DataService
