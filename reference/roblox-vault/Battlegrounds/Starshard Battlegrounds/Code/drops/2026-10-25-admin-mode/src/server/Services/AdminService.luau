--!strict
-- Admin mode (Lead Dev 2026-10-25: "i get everything in this game because im creator or like an admin mode only
-- accessible by me and people i choose"). Server only; rules in Shared/Logic/AdminLogic.
--   Who: the place's creator + Config.Admin.Owners (owners), plus the saved admin list (DataStore, edited in game by
--        owners with /admin add|remove <name>). Checked on the server for every command; clients are never trusted.
--   Perks (session only, never written into the save): every hero unlocked, every cosmetic pass choice unlocked.
--   Chat commands (TextChatCommands, hidden from chat; anyone can type them, only admins get a result):
--     /heal            full HP, guard and Evasive
--     /surge           full Surge meter
--     /god             toggle: HP refilled every 0.1 s (you still get stunned and launched)
--     /nocd            toggle: your cooldowns stay at 0
--     /shards <n>      add n Shards to yourself (1..Config.Admin.MaxShardGrant)
--     /tp <name>       go to a player      /bring <name>   bring a player to you
--     /admin add <name> | remove <name> | list      (owners only)
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local TextChatService = game:GetService("TextChatService")

local AdminLogic = require(ReplicatedStorage.Shared.Logic.AdminLogic)
local CombatService = require(script.Parent.CombatService)
local Config = require(ReplicatedStorage.Shared.Config)
local Cooldowns = require(ReplicatedStorage.Shared.Logic.Cooldowns)
local DataService = require(script.Parent.DataService)
local HeroRegistry = require(ReplicatedStorage.Shared.Data.HeroRegistry)
local Net = require(ServerScriptService.Server.Net)
local Registry = require(script.Parent.Parent.Combat.Registry)

local AdminService = {}

local STORE_KEY = "admins"
local lists: AdminLogic.Lists = {
	creatorId = if game.CreatorType == Enum.CreatorType.User then game.CreatorId else 0,
	owners = table.clone(Config.Admin.Owners),
	admins = {},
}
local god: { [Player]: boolean } = {}
local noCooldown: { [Player]: boolean } = {}
local allHeroIds: { string } = {}
for _, hero in HeroRegistry.order do
	table.insert(allHeroIds, hero.id)
end

local function store(): DataStore?
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.Admin.StoreName)
	end)
	return if ok then result else nil
end

local function saveList()
	local ds = store()
	if ds then
		local copy = table.clone(lists.admins)
		local ok, err = pcall(function()
			ds:SetAsync(STORE_KEY, copy)
		end)
		if not ok then
			warn(`[Admin] could not save the admin list: {err}`)
		end
	end
end

local function loadList()
	local ds = store()
	if not ds then
		return
	end
	local ok, saved = pcall(function()
		return ds:GetAsync(STORE_KEY)
	end)
	if ok and type(saved) == "table" then
		for _, id in saved do
			if type(id) == "number" and id > 0 and not table.find(lists.admins, id) then
				table.insert(lists.admins, id)
			end
		end
	end
end

function AdminService.isAdmin(player: Player): boolean
	return AdminLogic.isAdmin(player.UserId, lists)
end

function AdminService.isOwner(player: Player): boolean
	return AdminLogic.isOwner(player.UserId, lists)
end

-- The heroes `player` may pick: every hero for admins, else what their save owns (HeroService uses this).
function AdminService.owned(player: Player, saved: { [string]: boolean }): { [string]: boolean }
	return if AdminService.isAdmin(player) then AdminLogic.allOwned(allHeroIds) else saved
end

local function tell(player: Player, text: string)
	Net.Notice.Fire(player, { Text = text, Kind = 1 })
end

-- Re-sends the profile so the picker shows (or re-locks) every hero after an admin change.
local function refresh(player: Player)
	local data = DataService.get(player)
	if data then
		DataService.changed:Fire(player, data)
	end
end

local function findPlayer(name: string?): Player?
	if not name then
		return nil
	end
	local lower = string.lower(name)
	for _, other in Players:GetPlayers() do
		if string.lower(other.Name) == lower or string.lower(other.DisplayName) == lower then
			return other
		end
	end
	for _, other in Players:GetPlayers() do -- else the first name starting with it ("jab" -> [removed])
		if string.sub(string.lower(other.Name), 1, #lower) == lower then
			return other
		end
	end
	return nil
end

local function userIdFor(name: string): number?
	local online = findPlayer(name)
	if online then
		return online.UserId
	end
	local ok, id = pcall(function()
		return Players:GetUserIdFromNameAsync(name)
	end)
	return if ok and type(id) == "number" then id else nil
end

local function fighterOf(player: Player)
	return Registry.fromPlayer(player)
end

local commands: { [string]: (Player, { string }) -> () } = {
	heal = function(player)
		local fighter = fighterOf(player)
		if fighter then
			fighter.state.hp = Config.Fighter.MaxHealth
			fighter.state.guard = Config.Block.GuardMax
			fighter.state.evasive = Config.Evasive.Max
			fighter.dirty = true
			tell(player, "Healed.")
		end
	end,
	surge = function(player)
		local fighter = fighterOf(player)
		if fighter then
			fighter.state.surge = Config.Surge.Max
			fighter.dirty = true
			tell(player, "Surge meter full.")
		end
	end,
	god = function(player)
		god[player] = if god[player] then nil else true -- nil when off, so the Heartbeat loop skips it
		tell(player, if god[player] then "God mode ON." else "God mode OFF.")
	end,
	nocd = function(player)
		noCooldown[player] = if noCooldown[player] then nil else true
		tell(player, if noCooldown[player] then "No cooldowns ON." else "No cooldowns OFF.")
	end,
	shards = function(player, args)
		local amount = AdminLogic.shardAmount(args[1], Config.Admin.MaxShardGrant)
		if not amount then
			tell(player, `Use /shards <1-{Config.Admin.MaxShardGrant}>.`)
			return
		end
		DataService.addShards(player, amount)
		tell(player, `+{amount} Shards.`)
	end,
	tp = function(player, args)
		local target, me = findPlayer(args[1]), fighterOf(player)
		local there = target and fighterOf(target)
		if me and there then
			CombatService.placeFighter(me, there.root.CFrame * CFrame.new(0, 0, 4))
		else
			tell(player, "Player not found.")
		end
	end,
	bring = function(player, args)
		local target, me = findPlayer(args[1]), fighterOf(player)
		local them = target and fighterOf(target)
		if me and them then
			CombatService.placeFighter(them, me.root.CFrame * CFrame.new(0, 0, -4))
		else
			tell(player, "Player not found.")
		end
	end,
	admin = function(player, args)
		if not AdminService.isOwner(player) then
			tell(player, "Only owners can change admins.")
			return
		end
		local action, name = args[1] and string.lower(args[1]), args[2]
		if action == "list" then
			local names = {}
			for _, id in lists.admins do
				local ok, n = pcall(function()
					return Players:GetNameFromUserIdAsync(id)
				end)
				table.insert(names, if ok then n else tostring(id))
			end
			tell(player, if #names > 0 then `Admins: {table.concat(names, ", ")}` else "No extra admins yet.")
			return
		end
		local id = if name then userIdFor(name) else nil
		if not id then
			tell(player, "Use /admin add <name>, /admin remove <name> or /admin list.")
			return
		end
		if action == "add" and not table.find(lists.admins, id) then
			table.insert(lists.admins, id)
		elseif action == "remove" then
			local index = table.find(lists.admins, id)
			if index then
				table.remove(lists.admins, index)
			end
		else
			tell(player, "Nothing changed.")
			return
		end
		saveList()
		local online = Players:GetPlayerByUserId(id)
		if online then
			refresh(online)
			tell(online, if action == "add" then "You are now an admin." else "You are no longer an admin.")
		end
		tell(player, `{name} {if action == "add" then "added as" else "removed from"} admin.`)
	end,
}

local function onCommand(source: TextSource, message: string)
	local player = Players:GetPlayerByUserId(source.UserId)
	if not player or not AdminService.isAdmin(player) then
		return -- not an admin: say nothing (the command just does nothing)
	end
	local name, args = AdminLogic.parse(message)
	local run = name and commands[name]
	if run then
		run(player, args)
	end
end

function AdminService.start()
	task.spawn(function()
		loadList()
		for _, player in Players:GetPlayers() do
			if AdminService.isAdmin(player) then
				refresh(player)
			end
		end
	end)
	local folder = Instance.new("Folder")
	folder.Name = "AdminCommands"
	folder.Parent = TextChatService
	for name in commands do
		local command = Instance.new("TextChatCommand")
		command.Name = `Admin_{name}`
		command.PrimaryAlias = `/{name}`
		command.Parent = folder
		command.Triggered:Connect(onCommand)
	end
	DataService.loaded:Connect(function(player: Player)
		if AdminService.isAdmin(player) then
			refresh(player) -- the picker shows every hero unlocked
			tell(player, "Admin mode: every hero unlocked. Commands: /heal /surge /god /nocd /shards /tp /bring")
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		god[player] = nil
		noCooldown[player] = nil
	end)
	local accumulator = 0
	RunService.Heartbeat:Connect(function(dt)
		accumulator += dt
		if accumulator < 0.1 then
			return
		end
		accumulator = 0
		for player in god do
			local fighter = fighterOf(player)
			if fighter and not fighter.state.ko and fighter.state.hp < Config.Fighter.MaxHealth then
				fighter.state.hp = Config.Fighter.MaxHealth
				fighter.dirty = true
			end
		end
		for player in noCooldown do
			local fighter = fighterOf(player)
			if fighter then
				fighter.state.cooldowns = Cooldowns.new()
				fighter.dirty = true
			end
		end
	end)
end

return AdminService
