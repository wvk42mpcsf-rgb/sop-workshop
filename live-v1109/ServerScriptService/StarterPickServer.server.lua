-- StarterPickServer (v293, assistant, Oct 15 2026; v655 starter picker v2, Nov 3 2026). the owner: "first players basically get to choose
-- between 3 kits Flash, Kangaroo and Tank when they first join" ... "they own it forever".
-- v655 (the owner, Nov 3 5:26 PM: "instead of default they will have a choice ... they shouldn't be in the round or even opening other
-- gui or placed in a round ... if they choose one blessing they can't have any other blessing until they roll"):
--  * the 3 starter rigs (ServerStorage.KitRigs Kangaroo / Flash / Tank, scripts stripped) are copied to ReplicatedStorage.StarterPickRigs
--    so the client's picker shows the real 3D avatars. The ServerStorage originals are untouched.
--  * ROUND HOLD: RoundSystem only puts players without AFKMode on a pillar (getActiveRealPlayers). While a player joins (until the
--    pick decision, at most HOLD_LOADING_MAX s) and for as long as the picker is up, this script holds AFKMode = true on them and
--    puts it back if anything clears it. When the hold ends, AFKMode goes back to what the player's own Settings toggle last asked
--    for (false if they never touched it). So a picking player is never placed in a round and never holds a round up for anyone.
--  * "instead of Default": the pick REPLACES Default. The player owns exactly the starter (Default is removed from their owned list),
--    so they have no other blessing until they roll. Players who already own more than Default never see the picker (unchanged).
--  * KitHandler's PerformRoll refuses a roll while StarterPickNeeded is true (pick first, then roll).
-- Blessing ownership: InventoryManager's owned list, saved by DataManager as ownedKits (DataManager itself is not changed).
-- The pick is ALSO written to its own DataStore, SOP_Starter_v1 / Player_<UserId> = { pick, t, v } (UpdateAsync, first pick
-- wins). Each join reads it back and re-adds the starter blessing if a main-save rollback ever lost it: the starter is a
-- permanent fallback. Nothing in the main save, DataSaveCore, DataManager, the Shop or the Battle Pass changes.
-- Existing players (played, rolled or own any blessing besides Default) skip the pick.
-- ROLLBACK: delete this script and StarterPlayerScripts.StarterPickClient. Granted blessings stay owned (they're normal kits).
-- v820 (assistant, Nov 8 2026; the owner 8:33 AM: "remove Default blessing and ... whenever a new player joins they should have the choice
-- between the 3 commons"):
--  * NEW = owns no blessing besides Default (StarterPickCore.isExisting). Rounds played / rolls no longer make someone "existing",
--    so an old player who only ever had Default gets the pick too. A saved starter pick (SOP_Starter_v1) is still honoured first.
--  * EQUIPPED DEFAULT FALLBACK (code-side only, no save edit): a player who owns other blessings but has Default (or nothing / a
--    blessing they don't own) equipped is equipped with their best owned blessing on join, through KitManager:setKit like any equip.
--    Never for the owner's account (OWNER_ID).
--  * PICK TIMEOUT: if the 3-choice isn't answered within PICK_TIMEOUT s of it being offered, a random common is granted exactly like a
--    pick (StarterPickState = "auto"); the client shows it as theirs and closes. While the picker is up the round hold keeps them out.
--  * TEST ONLY (remove before release): "/newplayer" = act as a brand-new player for this session (see NEWPLAYER_TEST below).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local SS = game:GetService("ServerStorage")
local DSS = game:GetService("DataStoreService")

local Core = require(script:WaitForChild("StarterPickCore", 10))
-- the one Flash flag lives in ReplicatedStorage.StarterPickLayout (STARTER_FLASH_READY), shared with the client's cards
local FLASH_READY = false
pcall(function()
	local m = RS:WaitForChild("StarterPickLayout", 10)
	if m then FLASH_READY = require(m).STARTER_FLASH_READY == true end
end)
local InventoryManager = require(SSS:WaitForChild("InventoryManager", 10))
-- v820: rarity ranks + catalogue order for the equipped-Default fallback (display data only)
local RANK, ORDER_IDX = {}, {}
pcall(function()
	local cat = require(RS:WaitForChild("BlessingCatalog", 10))
	for i, b in ipairs(cat.List or {}) do RANK[b.name] = (cat.RarityRank or {})[b.rarity] or 0 ORDER_IDX[b.name] = i end
end)
local PICK_TIMEOUT = 120 -- s after the pick is offered; then a random common is granted (v820)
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

-- ===== v655: the real starter avatars where the client can see them (display copies, no scripts) =====
task.spawn(function()
	local rigs = SS:WaitForChild("KitRigs", 30)
	if not rigs then return end
	local folder = RS:FindFirstChild("StarterPickRigs") or Instance.new("Folder")
	folder.Name = "StarterPickRigs"
	for _, name in ipairs(Core.ORDER) do
		local src = rigs:FindFirstChild(name)
		if src and not folder:FindFirstChild(name) then
			local ok, c = pcall(function() return src:Clone() end)
			if ok and c then
				for _, d in ipairs(c:GetDescendants()) do
					if d:IsA("LuaSourceContainer") or d:IsA("BindableFunction") or d:IsA("BindableEvent") then d:Destroy() end
				end
				c.Parent = folder
			end
		end
	end
	folder.Parent = RS
end)

local OWNER_ID, ALT_ID = 0 --[[ID]], 0 --[[ID]]
local state = {} -- [player] = "loading" | "pick" | "done" | "preview"
local pickToken = {} -- [player] = number, bumps each time a pick is offered (v820 timeout)
local busy = {}

-- ===== v655: the round hold (AFKMode) =====
-- Note: the Settings screen mirrors AFKMode (its toggle repaints and re-sends SettingsUpdate on every change), so a set here echoes
-- back through RoundSystem's SettingsUpdate handler. While held, any clear is put back; for RELEASE_GUARD s after the hold ends, a
-- late echo of the held "true" is put back to false. (Nov 10: superseded - the release restores AFKWanted, see releaseHold.)
local HOLD_LOADING_MAX = 30 -- s: a join whose data never loads is released after this (it can't pick without data anyway)
local RELEASE_GUARD = 6
local held = {} -- [player] = true while this script holds AFKMode on them
local holdConn = {}
local releasedAt = {}

local function releaseHold(player, force)
	if not held[player] then return end
	-- v(Nov 10 Settings remake): AFK is the player's own Settings wish now (AFKWanted, saved by SOPSettingsServer). The hold ends
	-- with AFKMode = that wish (it used to be forced to false, and a "true" in the next 6 s was put back to false, so an AFK
	-- switched on right after joining was undone and the next round took the player). Waits up to 8 s for their saved settings.
	if not force and player.Parent == Players and player:GetAttribute("SOPSettingsLoaded") ~= true and releasedAt[player] ~= -1 then
		releasedAt[player] = -1
		task.spawn(function()
			local t0 = os.clock()
			while player.Parent == Players and player:GetAttribute("SOPSettingsLoaded") ~= true and os.clock() - t0 < 8 do task.wait(0.25) end
			if releasedAt[player] == -1 then releasedAt[player] = nil end
			if held[player] then releaseHold(player, true) end
		end)
		return
	end
	if not force and releasedAt[player] == -1 then return end -- a release is already waiting for the saved settings
	held[player] = nil
	if holdConn[player] then holdConn[player]:Disconnect() holdConn[player] = nil end
	if player.Parent ~= Players then return end
	releasedAt[player] = os.clock()
	player:SetAttribute("StarterPickHold", nil)
	player:SetAttribute("AFKMode", player:GetAttribute("AFKWanted") == true)
end

local function startHold(player)
	if held[player] or player.Parent ~= Players then return end
	held[player] = true
	releasedAt[player] = nil
	player:SetAttribute("StarterPickHold", true)
	player:SetAttribute("AFKMode", true)
	holdConn[player] = player:GetAttributeChangedSignal("AFKMode"):Connect(function()
		if held[player] and player:GetAttribute("AFKMode") ~= true then player:SetAttribute("AFKMode", true) end
	end)
end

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

-- v820: the one grant used by a real pick, the timeout and /newplayer. Same calls as v655's pick: owned list = everything they own
-- besides Default + the starter, equipped with KitManager:setKit, saved through DataSaveNow, starter record written (first wins).
local function grant(player, choice, how)
	busy[player] = true
	local wrote, final = writeRecord(player, choice)
	if player.Parent ~= Players or state[player] ~= "pick" then busy[player] = nil return nil, "left" end
	local list = {}
	for name, v in pairs(InventoryManager:getKits(player)) do
		if v and name ~= "Default" and name ~= final then table.insert(list, name) end
	end
	table.insert(list, final)
	InventoryManager:setKits(player, list)
	KitManager:setKit(player, final)
	state[player] = "done"
	player:SetAttribute("StarterBlessing", final)
	player:SetAttribute("StarterPickState", how or "picked")
	player:SetAttribute("StarterPickNeeded", false)
	saveNow(player)
	if not wrote then
		task.delay(20, function()
			if player.Parent == Players then writeRecord(player, final) end
		end)
	end
	busy[player] = nil
	-- the hold ends a moment later (the client is playing its "yours!" beat); a round can take them from the next start on
	task.delay(2.5, function() if state[player] == "done" then releaseHold(player) end end)
	return final
end

local function offerPick(player)
	state[player] = "pick"
	startHold(player)
	player:SetAttribute("StarterPickState", "pick")
	player:SetAttribute("StarterPickNeeded", true)
	local tok = (pickToken[player] or 0) + 1
	pickToken[player] = tok
	task.delay(PICK_TIMEOUT, function()
		if pickToken[player] ~= tok or player.Parent ~= Players or state[player] ~= "pick" then return end
		while busy[player] and player.Parent == Players do task.wait(0.5) end
		while player.Parent == Players and player:GetAttribute("InRound") do task.wait(1) end -- never an equip mid-round
		if state[player] ~= "pick" or pickToken[player] ~= tok or player.Parent ~= Players then return end
		local pool = {}
		for _, n in ipairs(Core.ORDER) do if Core.validPick(n, FLASH_READY) then table.insert(pool, n) end end
		if #pool == 0 then return end
		local pick = pool[math.random(1, #pool)]
		local final = grant(player, pick, "auto")
		print("[StarterPickServer] no answer in " .. PICK_TIMEOUT .. " s: auto-assigned", final or "-", "to", player.UserId)
	end)
end

-- v820: equipped Default (or nothing / not owned) while owning other blessings -> equip the best owned one. Never the owner.
local function fallbackEquip(player)
	if player.UserId == OWNER_ID or player.Parent ~= Players then return end
	local owned = InventoryManager:getKits(player)
	local cur = player:GetAttribute("CurrentKit")
	if type(cur) == "string" and cur ~= "Default" and owned[cur] then return end
	if player:GetAttribute("InRound") then return end -- same rule as SelectKit: no equips mid-round (the next join catches it)
	local best = Core.bestOwned(owned, function(n) return RANK[n] end, ORDER_IDX)
	if best and KitManager:setKit(player, best) then
		print("[StarterPickServer] equipped Default -> " .. best .. " for", player.UserId)
	end
end

local function setup(player)
	if state[player] then return end
	state[player] = "loading"
	-- an existing player (played, rolled or owns a blessing besides Default) is released at once, before the starter-store read
	if Core.isExisting({ ownedKits = InventoryManager:getKits(player), totalRolls = player:GetAttribute("TotalRolls"),
		roundsPlayed = player:GetAttribute("RoundsPlayed") }) then
		releaseHold(player)
	end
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
		releaseHold(player)
		fallbackEquip(player)
	elseif d == "pick" then
		offerPick(player) -- (held since the join; this keeps it if the loading cap released it) + the v820 timeout
		player:SetAttribute("StarterPickState", "pick")
	else
		state[player] = "done"
		releaseHold(player)
		fallbackEquip(player)
	end
end

local function hook(player)
	-- hold from the very first moment: a round that starts while their data loads must not take a brand-new player
	startHold(player)
	task.delay(HOLD_LOADING_MAX, function()
		if player.Parent == Players and state[player] ~= "pick" then releaseHold(player) end
	end)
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
Players.PlayerRemoving:Connect(function(p)
	state[p] = nil busy[p] = nil held[p] = nil releasedAt[p] = nil pickToken[p] = nil
	if holdConn[p] then holdConn[p]:Disconnect() holdConn[p] = nil end
end)

rf.OnServerInvoke = function(player, choice)
	if AntiCheat then
		if not AntiCheat:isSane(player) then return { ok = false, why = "busy" } end
		if not AntiCheat:rateLimit(player, "StarterPick", 4, 5) then return { ok = false, why = "busy" } end
	end
	if not Core.validPick(choice, FLASH_READY) then return { ok = false, why = "bad" } end
	if state[player] == "preview" then -- tester preview: the whole screen, nothing granted or saved
		state[player] = "done"
		player:SetAttribute("StarterPickNeeded", false)
		task.delay(2.5, function() if state[player] == "done" then releaseHold(player) end end)
		return { ok = true, pick = choice, preview = true }
	end
	if state[player] ~= "pick" then return { ok = false, why = "done", pick = player:GetAttribute("StarterBlessing") } end
	-- same rule as SelectKit (v43): no equips mid-round. (A held picker is never put in a round; this covers a join mid-round.)
	if player:GetAttribute("InRound") then return { ok = false, why = "round" } end
	if busy[player] then return { ok = false, why = "busy" } end
	local final, why = grant(player, choice, "picked")
	if not final then return { ok = false, why = why or "left" } end
	return { ok = true, pick = final }
end

-- ===== TEST ONLY, REMOVE BEFORE RELEASE: /newplayer (v820) =====
-- "/newplayer" makes a whitelisted account act as a brand-new player for this session: the 3-commons pick shows (round hold, timeout
-- and all). "real": the starter record (SOP_Starter_v1, this script's own store) is cleared first so a fresh pick counts, and the pick
-- is granted like a new player's (owned + equipped; Default dropped from the owned list; every other blessing they own is KEPT, nothing
-- in DataSaveCore/DataManager is wiped). "preview": the same screen, nothing granted or saved. Edit this table to add an account.
local NEWPLAYER_TEST = {
	[0 --[[ID]]] = "real", -- test-alt, the test alt
	[0 --[[ID]]] = "preview", -- the owner's main account: PREVIEW ONLY, its data is never touched
	-- [<owner's alt UserId>] = "real",
}
local lastNP = setmetatable({}, { __mode = "k" })
local function onNewPlayerCmd(player)
	local mode = player and NEWPLAYER_TEST[player.UserId]
	if not mode then return end
	local now = os.clock()
	if lastNP[player] and now - lastNP[player] < 1.5 then return end
	lastNP[player] = now
	if state[player] == "pick" or state[player] == "preview" or state[player] == "loading" or busy[player] then return end
	if player:GetAttribute("InRound") then return end
	if mode == "real" and player.UserId ~= OWNER_ID then
		if store then pcall(function() store:RemoveAsync(Core.key(player.UserId)) end) end
		player:SetAttribute("StarterBlessing", nil)
		offerPick(player)
	else
		state[player] = "preview"
		startHold(player)
		player:SetAttribute("StarterPickNeeded", true)
	end
	print("[StarterPickServer] /newplayer", mode, player.UserId)
end
pcall(function()
	local TCS = game:GetService("TextChatService")
	if TCS:FindFirstChild("SOPNewPlayerCommand") then return end
	local cmd = Instance.new("TextChatCommand")
	cmd.Name = "SOPNewPlayerCommand"
	cmd.PrimaryAlias = "/newplayer"
	pcall(function() cmd.AutocompleteVisible = false end)
	cmd.Triggered:Connect(function(source)
		onNewPlayerCmd(source and Players:GetPlayerByUserId(source.UserId))
	end)
	cmd.Parent = TCS
end)
local function hookNP(p)
	if not NEWPLAYER_TEST[p.UserId] then return end
	p.Chatted:Connect(function(msg)
		if string.sub(string.lower(tostring(msg)), 1, 10) == "/newplayer" then onNewPlayerCmd(p) end
	end)
end
for _, p in ipairs(Players:GetPlayers()) do hookNP(p) end
Players.PlayerAdded:Connect(hookNP)

-- ===== tester-only: /starterpick (v655) =====
-- "/starterpick"       the owner or the test alt: PREVIEW the picker (same screen, same round hold, same reminder; nothing is granted
--                      or saved). "/starterpick real" (test alt only): the real first-join flow, grant + save included.
-- "/starterpick undo"  (test alt only): puts the alt back (Default owned again, Sloth equipped, its starter record removed).
local lastCmd = setmetatable({}, { __mode = "k" })
local function onStarterCmd(player, text)
	if not player or (player.UserId ~= OWNER_ID and player.UserId ~= ALT_ID) then return end
	local now = os.clock()
	if lastCmd[player] and now - lastCmd[player] < 1.5 then return end
	lastCmd[player] = now
	local arg = string.lower(tostring(text or ""))
	local isAlt = player.UserId == ALT_ID
	if string.find(arg, "undo", 1, true) then
		if not isAlt or state[player] == "pick" or busy[player] then return end
		InventoryManager:addKit(player, "Default")
		if InventoryManager:hasKit(player, "Sloth") then KitManager:setKit(player, "Sloth") end
		player:SetAttribute("StarterBlessing", nil)
		player:SetAttribute("StarterPickState", "skip_existing")
		if store then pcall(function() store:RemoveAsync(Core.key(player.UserId)) end) end
		saveNow(player)
		return
	end
	if state[player] == "pick" or state[player] == "preview" or busy[player] then return end
	if player:GetAttribute("InRound") then return end
	local real = isAlt and string.find(arg, "real", 1, true) ~= nil
	state[player] = real and "pick" or "preview"
	startHold(player)
	player:SetAttribute("StarterPickNeeded", true)
end
pcall(function()
	local TCS = game:GetService("TextChatService")
	if TCS:FindFirstChild("SOPStarterPickCommand") then return end
	local cmd = Instance.new("TextChatCommand")
	cmd.Name = "SOPStarterPickCommand"
	cmd.PrimaryAlias = "/starterpick"
	pcall(function() cmd.AutocompleteVisible = false end)
	cmd.Triggered:Connect(function(source, text)
		onStarterCmd(source and Players:GetPlayerByUserId(source.UserId), text)
	end)
	cmd.Parent = TCS
end)
local function hookChat(p)
	if p.UserId ~= OWNER_ID and p.UserId ~= ALT_ID then return end
	p.Chatted:Connect(function(msg)
		local m = string.lower(tostring(msg))
		if string.sub(m, 1, 12) == "/starterpick" then onStarterCmd(p, m) end
	end)
end
for _, p in ipairs(Players:GetPlayers()) do hookChat(p) end
Players.PlayerAdded:Connect(hookChat)

print("[StarterPickServer] Ready")
