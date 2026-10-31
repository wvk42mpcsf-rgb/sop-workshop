-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: ServerScriptService.StarterPickServer (Script). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- StarterPickServer (v293, Tab, Oct 15 2026). the owner: "first players basically get to choose between 3 kits Flash, Kangaroo
-- and Tank when they first join" ... "they own it forever".
-- Flash is behind ONE flag, ReplicatedStorage.StarterPickLayout.STARTER_FLASH_READY (false until the Flash avatar is made):
-- while false only Kangaroo + Tank are offered and a Flash pick is refused.
-- HOW: blessings are already owned forever today (InventoryManager's owned list, saved by DataManager as ownedKits). This
-- script only ADDS: once DataManager has loaded a brand-new player (DataLoaded), it sets StarterPickNeeded = true; the
-- client's StarterPickClient shows the 3 cards; RS.StarterPick grants the chosen blessing (InventoryManager:addKit), equips
-- it (KitManager:setKit) and asks DataManager for a save (DataSaveNow).
-- The pick is ALSO written to its own DataStore, SOP_Starter_v1 / Player_<UserId> = { pick, t, v } (UpdateAsync, first pick
-- wins). Each join reads it back and re-adds the starter blessing if a main-save rollback ever lost it: the starter is a
-- permanent fallback. Nothing in the main save, DataSaveCore, DataManager, KitHandler, the Shop or the Battle Pass changes.
-- Existing players (played, rolled or own any blessing besides Default) skip the pick.
-- ROLLBACK: delete this script and StarterPlayerScripts.StarterPickClient. Granted blessings stay owned (they're normal kits).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local DSS = game:GetService("DataStoreService")

local Core = require(script:WaitForChild("StarterPickCore", 10))
-- the one Flash flag lives in ReplicatedStorage.StarterPickLayout (STARTER_FLASH_READY), shared with the client's cards
local FLASH_READY = false
pcall(function()
	local m = RS:WaitForChild("StarterPickLayout", 10)
	if m then FLASH_READY = require(m).STARTER_FLASH_READY == true end
end)
local InventoryManager = require(SSS:WaitForChild("InventoryManager", 10))
local KitManager = require(SSS:WaitForChild("KitManager", 10))
local AntiCheat = nil
pcall(function()
	local m = SSS:WaitForChild("AntiCheat", 5)
	if m then AntiCheat = require(m) end
end)

local store = nil
pcall(function() store = DSS:GetDataStore(Core.STORE) end)

local rf = RS:FindFirstChild("StarterPick")
if not rf then
	rf = Instance.new("RemoteFunction")
	rf.Name = "StarterPick"
	rf.Parent = RS
end

local state = {} -- [player] = "loading" | "pick" | "done"
local busy = {}

local function saveNow(player)
	local ev = SSS:FindFirstChild("DataSaveNow")
	if ev then ev:Fire(player) end
end

local function readRecord(player)
	if not store then return false, nil end
	for i = 1, 3 do
		local ok, res = pcall(function() return store:GetAsync(Core.key(player.UserId)) end)
		if ok then return true, res end
		task.wait(i)
	end
	return false, nil
end

local function writeRecord(player, choice)
	if not store then return false, choice end
	local final = choice
	for i = 1, 3 do
		local ok = pcall(function()
			store:UpdateAsync(Core.key(player.UserId), function(old)
				local rec, p = Core.mergeRecord(old, choice, os.time())
				final = p
				return rec
			end)
		end)
		if ok then return true, final end
		task.wait(0.5 * i)
	end
	return false, choice
end

local function setup(player)
	if state[player] then return end
	state[player] = "loading"
	local readOk, rec = readRecord(player)
	if player.Parent ~= Players then state[player] = nil return end
	local d, pick = Core.decide({
		readOk = readOk, record = rec, ownedKits = InventoryManager:getKits(player),
		totalRolls = player:GetAttribute("TotalRolls"), roundsPlayed = player:GetAttribute("RoundsPlayed"),
	})
	player:SetAttribute("StarterPickState", d)
	if d == "restore" then
		player:SetAttribute("StarterBlessing", pick)
		if not InventoryManager:hasKit(player, pick) then
			InventoryManager:addKit(player, pick) -- the main save lost it: the starter is theirs forever
			saveNow(player)
		end
		state[player] = "done"
	elseif d == "pick" then
		state[player] = "pick"
		player:SetAttribute("StarterPickNeeded", true)
	else
		state[player] = "done"
	end
end

local function hook(player)
	if player:GetAttribute("DataLoaded") then
		task.spawn(setup, player)
	else
		local c
		c = player:GetAttributeChangedSignal("DataLoaded"):Connect(function()
			if player:GetAttribute("DataLoaded") then
				c:Disconnect()
				task.spawn(setup, player)
			end
		end)
	end
end
Players.PlayerAdded:Connect(hook)
for _, p in ipairs(Players:GetPlayers()) do hook(p) end
Players.PlayerRemoving:Connect(function(p) state[p] = nil busy[p] = nil end)

rf.OnServerInvoke = function(player, choice)
	if AntiCheat then
		if not AntiCheat:isSane(player) then return { ok = false, why = "busy" } end
		if not AntiCheat:rateLimit(player, "StarterPick", 4, 5) then return { ok = false, why = "busy" } end
	end
	if not Core.validPick(choice, FLASH_READY) then return { ok = false, why = "bad" } end
	if state[player] ~= "pick" then return { ok = false, why = "done", pick = player:GetAttribute("StarterBlessing") } end
	-- same rule as SelectKit (v43): no equips mid-round. The client hides the cards while InRound.
	if player:GetAttribute("InRound") then return { ok = false, why = "round" } end
	if busy[player] then return { ok = false, why = "busy" } end
	busy[player] = true
	local wrote, final = writeRecord(player, choice)
	if player.Parent ~= Players then busy[player] = nil return { ok = false, why = "left" } end
	-- Grant even if the starter store write failed: the main save keeps ownedKits, and owning a non-Default blessing makes
	-- the next join "existing", so nobody can get a second pick.
	if not InventoryManager:hasKit(player, final) then InventoryManager:addKit(player, final) end
	KitManager:setKit(player, final)
	state[player] = "done"
	player:SetAttribute("StarterBlessing", final)
	player:SetAttribute("StarterPickNeeded", false)
	player:SetAttribute("StarterPickState", "picked")
	saveNow(player)
	if not wrote then
		task.delay(20, function()
			if player.Parent == Players then writeRecord(player, final) end
		end)
	end
	busy[player] = nil
	return { ok = true, pick = final }
end

print("[StarterPickServer] Ready")
