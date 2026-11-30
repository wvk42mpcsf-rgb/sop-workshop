# v1405 source pack 23

Dated Nov 29, 2026 reference, exported Nov 29. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0258-part-1

Path: `ServerScriptService/SprintServer.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `351f96fe8ccb0c6144e19c773c477b7e664cb598149e4275a4e2abb89a3f7443`.

````lua
-- SprintServer (ServerScriptService Script) — Tab, lane C, Oct 14 2026. Server-validated sprint for Survive On Pillars.
-- The client only says "I want sprint on/off" (a boolean). The server owns the stamina, decides when the boost applies,
-- and applies it through the game's ONE speed system (CombatUtil.setMod "sprint"), so freezes, slows and Energy Drink
-- still combine correctly. It never sprints before GO! (RoundFrozen), while frozen/anchored/seated/dead, or with 0 speed.
--
-- Why the careful stop (safeStop): CombatUtil remembers the WalkSpeed it saw when the first modifier started and puts it
-- back when the last one ends. RoundSystem (countdown freeze / GO!) and KitManager.applyKit set WalkSpeed directly. If one
-- of them changed the speed while sprint was the only modifier, ending sprint normally would write the stale speed back
-- (e.g. undo a countdown freeze or a Flash bonus). So: if WalkSpeed is still exactly what sprint produced, end it normally;
-- if someone else has set it since, drop sprint's bookkeeping WITHOUT touching WalkSpeed (their value wins).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")

local Sprint = require(RS:WaitForChild("SOPSprint"))
local CombatUtil = require(SSS:WaitForChild("CombatUtil"))
local AntiCheat = nil
pcall(function() AntiCheat = require(SSS:WaitForChild("AntiCheat", 5)) end)
local C = Sprint.Config

local remote = RS:FindFirstChild(C.RemoteName)
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = C.RemoteName
	remote.Parent = RS
end

local MOD = "sprint"
local states = {} -- [Player] = { st = State, expect = number?, hum = Humanoid? }

local function rec(plr)
	local r = states[plr]
	if not r then
		r = { st = Sprint.newState() }
		states[plr] = r
	end
	return r
end

local function humOf(plr)
	local ch = plr.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if not hum or not root or hum.Health <= 0 then return nil, nil end
	return hum, root
end

-- world rules: can this player's body sprint right now?
local function eligible(plr, hum, root)
	if not hum then return false end
	if plr:GetAttribute("RoundFrozen") then return false end -- nothing before GO!
	local ch = hum.Parent
	if plr:GetAttribute("SprintBlocked") or (ch and ch:GetAttribute("SprintBlocked")) then return false end -- e.g. Shield raised (MeterItem)
	if not C.AllowInLobby and not plr:GetAttribute("InRound") then return false end
	if hum.Sit or hum.PlatformStand then return false end
	if root.Anchored then return false end
	if CombatUtil.hasMod(hum, "freeze") then return false end
	local mine = CombatUtil.hasMod(hum, MOD)
	if hum.WalkSpeed <= 0.5 and not mine then return false end
	if C.NoStackWithBoosts then
		-- another speed boost is running: sprint never stacks on top of it (GUI-SYSTEM 6.13)
		local base = CombatUtil.baseSpeed(hum)
		if not mine and CombatUtil.hasAnyMod(hum) and hum.WalkSpeed > base * 1.05 then return false end
		if mine and (hum:GetAttribute("SOP_SpeedMods") or 1) > 1 and hum.WalkSpeed > base * C.SpeedMult * 1.05 then return false end
	end
	return true
end

local function isMoving(hum, root)
	local md = hum.MoveDirection
	if md and md.Magnitude > 0.1 then return true end
	local v = root.AssemblyLinearVelocity
	return v ~= nil and Vector3.new(v.X, 0, v.Z).Magnitude >= C.MovingSpeed
end

-- end the boost without ever writing a stale speed back (see the header)
local function safeStop(r, hum)
	hum = hum or r.hum
	r.applied = false
	if not hum or not hum.Parent then r.expect = nil return end
	if not CombatUtil.hasMod(hum, MOD) then r.expect = nil return end
	local mods = hum:GetAttribute("SOP_SpeedMods") or 1
	local untouched = r.expect ~= nil and math.abs(hum.WalkSpeed - r.expect) < 0.01
	if mods > 1 or untouched then
		CombatUtil.clearMod(hum, MOD) -- normal path: the speed system restores / recomputes
	else
		CombatUtil.clearAll(hum) -- sprint was the only modifier and someone else set WalkSpeed since: keep theirs
	end
	r.expect = nil
end

local function start(r, hum)
	if CombatUtil.setMod(hum, MOD, { mult = C.SpeedMult }) then
		r.applied = true
		r.hum = hum
		r.expect = hum.WalkSpeed
	end
end

local function publish(plr, r)
	local st = r.st
	local s = math.floor(st.stamina + 0.5)
	if plr:GetAttribute("SprintStamina") ~= s then plr:SetAttribute("SprintStamina", s) end
	if plr:GetAttribute("Sprinting") ~= st.active then plr:SetAttribute("Sprinting", st.active) end
	if plr:GetAttribute("SprintOn") ~= st.on then plr:SetAttribute("SprintOn", st.on) end
	if plr:GetAttribute("SprintWinded") ~= st.winded then plr:SetAttribute("SprintWinded", st.winded) end
end

local function tick(plr, r, dt)
	local hum, root = humOf(plr)
	if r.hum and r.hum ~= hum then -- body changed: the old humanoid's modifier dies with it
		if r.applied and r.hum.Parent then safeStop(r, r.hum) end
		r.applied, r.expect, r.hum = false, nil, nil
	end
	local ok = hum ~= nil and eligible(plr, hum, root)
	local moving = ok and isMoving(hum, root)
	local active = Sprint.step(r.st, dt, moving, ok)
	if active then
		if not r.applied or not CombatUtil.hasMod(hum, MOD) then
			r.applied = false
			start(r, hum)
		end
	elseif r.applied then
		safeStop(r, hum)
	end
	publish(plr, r)
end

remote.OnServerEvent:Connect(function(plr, want)
	if AntiCheat then
		if not AntiCheat:isSane(plr) then return end
		if not AntiCheat:rateLimit(plr, "SOPSprint", 12, 2) then return end
	end
	local v = Sprint.parseRequest(want)
	if v == nil then return end
	local r = rec(plr)
	if r.st.on == v then return end
	r.st.on = v
	local ok, err = pcall(tick, plr, r, 0) -- respond this frame, not at the next tick (v251: guarded like the Heartbeat path)
	if not ok then warn("[SprintServer] " .. tostring(err)) end
end)

local function hookPlayer(plr)
	local r = rec(plr)
	publish(plr, r)
	-- placement into a round / GO! / back to lobby: stop now (before the round code touches speeds), re-evaluate next tick
	for _, a in ipairs({ "RoundFrozen", "InRound" }) do
		plr:GetAttributeChangedSignal(a):Connect(function()
			local rr = states[plr]
			if rr and rr.applied then safeStop(rr) end
		end)
	end
	plr.CharacterAdded:Connect(function()
		local rr = states[plr]
		if not rr then return end
		rr.applied, rr.expect, rr.hum = false, nil, nil
		rr.st.stamina = C.StaminaMax -- a new life starts with a full bar (the "on" choice is kept)
		rr.st.winded = false
		publish(plr, rr)
	end)
end
Players.PlayerAdded:Connect(hookPlayer)
for _, p in ipairs(Players:GetPlayers()) do hookPlayer(p) end
Players.PlayerRemoving:Connect(function(plr) states[plr] = nil end)

-- round reset to the lobby: drop every boost (KitManager.resetStats also clears modifiers; this is belt and braces)
task.spawn(function()
	local ev = SSS:WaitForChild("RoundStateEvent", 30)
	if ev and ev:IsA("BindableEvent") then
		ev.Event:Connect(function(state)
			if state ~= "Intermission" then return end
			for _, r in pairs(states) do if r.applied then safeStop(r) end end
		end)
	end
end)

-- the tick loop: only players who are sprinting or refilling cost anything
local acc = 0
game:GetService("RunService").Heartbeat:Connect(function(dt)
	acc += dt
	local step = 1 / C.TickRate
	if acc < step then return end
	local d = acc
	acc = 0
	for plr, r in pairs(states) do
		if plr.Parent then
			if r.st.on or r.applied or r.st.stamina < C.StaminaMax then
				local ok, err = pcall(tick, plr, r, d)
				if not ok then warn("[SprintServer] " .. tostring(err)) end
			end
		else
			states[plr] = nil
		end
	end
end)
````

## s0259-part-1

Path: `ServerScriptService/StarterPickServer.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `9b396c694e18f0a40b8ebe7d9fb4840d179005d9854da1932a0bc78c1969aecb`.

````lua
local function prelaunchDevToolsOn()
 local f=game:GetService("ReplicatedStorage"):FindFirstChild("PrelaunchDevToolsNov13")
 return f and f:IsA("BoolValue")and f.Value==true
end
-- StarterPickServer (v293, Tab, Oct 15 2026; v655 starter picker v2, Nov 3 2026). the owner: "first players basically get to choose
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
-- v820 (Tab, Nov 8 2026; the owner 8:33 AM: "remove Default blessing and ... whenever a new player joins they should have the choice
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

local OWNER_ID, ALT_ID = <owner user id>, 11820914401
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
	[11820914401] = "real", -- SOP_Tester8, the test alt
	[<owner user id>] = "preview", -- the owner's main account: PREVIEW ONLY, its data is never touched
	-- [<owner's alt UserId>] = "real",
}
local lastNP = setmetatable({}, { __mode = "k" })
local function onNewPlayerCmd(player)
 if not prelaunchDevToolsOn()then return end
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
 if not prelaunchDevToolsOn()then return end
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
````

## s0260-part-1

Path: `ServerScriptService/StarterPickServer/StarterPickCore.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `a77c183abb04509d358777af945989444f87925f8bef1cd2cdedc998b4a2f1ca`.

````lua
-- StarterPickCore (v293, Tab, Oct 15 2026): the pure rules behind the first-join starter blessing pick. No services here,
-- so the test can run it as-is. Used by ServerScriptService.StarterPickServer.
-- the owner's call (Oct 15): a new player picks 1 of 3 blessings (Flash, Kangaroo or Tank) and owns it forever.
local Core = {}

Core.STORE = "SOP_Starter_v1" -- NEW, separate DataStore. The main save (SurviveOnPillars_PlayerData_v1) is never touched here.
Core.ORDER = { "Flash", "Kangaroo", "Tank" }
Core.CHOICES = { Flash = true, Kangaroo = true, Tank = true }

function Core.key(userId)
	return "Player_" .. tostring(userId)
end

-- flashReady = ReplicatedStorage.StarterPickLayout.STARTER_FLASH_READY. While false, Flash can't be picked.
function Core.validPick(name, flashReady)
	if name == "Flash" and flashReady ~= true then return false end
	return type(name) == "string" and Core.CHOICES[name] == true
end

-- An existing player owns a blessing besides Default. They skip the pick (see DESIGN.md).
-- v820 (the owner, Nov 8: "remove Default blessing ... whenever a new player joins they should have the choice between the 3 commons"):
-- rounds played / rolls no longer count. Default is gone from the game's views, so anyone who owns ONLY Default (a brand-new save,
-- or an old player who never rolled) gets the 3-commons pick. Nothing in the save is read differently; only this decision changed.
function Core.isExisting(s)
	for name, v in pairs(s.ownedKits or {}) do
		if v and name ~= "Default" then return true end
	end
	return false
end

-- v820: the blessing to equip for a player whose equipped blessing is Default (or missing) but who owns others:
-- the highest rarity they own (ties: the catalogue order). rarityOf(name) -> rank number. Returns nil if they own none.
function Core.bestOwned(ownedKits, rankOf, order)
	local best, bestRank, bestIdx = nil, -1, math.huge
	for name, v in pairs(ownedKits or {}) do
		if v and name ~= "Default" then
			local r = tonumber(rankOf(name)) or 0
			local idx = (order and order[name]) or 999
			if r > bestRank or (r == bestRank and idx < bestIdx) then best, bestRank, bestIdx = name, r, idx end
		end
	end
	return best
end

-- s = { readOk = bool, record = table|nil, ownedKits = {Name = true}, totalRolls = n, roundsPlayed = n }
-- returns "restore", pick  |  "pick"  |  "skip_existing"  |  "skip_readfail"
function Core.decide(s)
	if not s.readOk then return "skip_readfail" end -- never show the picker on a failed read; try again next join
	local rec = s.record
	if type(rec) == "table" and Core.validPick(rec.pick, true) then return "restore", rec.pick end -- a saved pick is always honoured
	if Core.isExisting(s) then return "skip_existing" end
	return "pick"
end

-- UpdateAsync transform: the FIRST pick wins forever; a second pick (another server, a retry) keeps the first one.
function Core.mergeRecord(old, pick, now)
	if type(old) == "table" and Core.validPick(old.pick, true) then return old, old.pick end
	local rec = type(old) == "table" and old or {}
	rec.pick = pick
	rec.t = now
	rec.v = 1
	return rec, pick
end

return Core
````

## s0261-part-1

Path: `ServerScriptService/StatsTracker.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `81022caacfc9b85c5405e76597f33e18f44a1a618070cb58a108793c560bc2e7`.

````lua
local Players = game:GetService("Players")
local SSS = game:GetService("ServerScriptService")

local elimEvent = SSS:WaitForChild("PlayerEliminated", 30)
if not elimEvent then
	warn("[StatsTracker] PlayerEliminated never appeared - stats will not track")
	return
end

elimEvent.Event:Connect(function(targetPlayer, knockerPlayer)
	if targetPlayer and targetPlayer:IsA("Player") then
		targetPlayer:SetAttribute("Deaths", (targetPlayer:GetAttribute("Deaths") or 0) + 1)
	end
	if knockerPlayer and knockerPlayer:IsA("Player") and knockerPlayer ~= targetPlayer then
		knockerPlayer:SetAttribute("Eliminations", (knockerPlayer:GetAttribute("Eliminations") or 0) + 1)
		-- Batch 62 (native leaderboard): keep the KOs leaderstat in step with
		-- the Eliminations attribute so Roblox's PlayerList shows live KOs.
		-- Same event, same guard — a self-drown or a bot knocker never bumps it.
		local ls = knockerPlayer:FindFirstChild("leaderstats")
		local kos = ls and ls:FindFirstChild("KOs")
		if kos and kos:IsA("IntValue") then kos.Value = kos.Value + 1 end
	end
end)

print("[StatsTracker] Ready.")
````

## s0262-part-1

Path: `ServerScriptService/SuddenDeathPacing.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `a9b4bb734674d3f33499d55dbfd18079726036954bb0d90ca849a372dc8c707b`.

````lua
-- SuddenDeathPacing (Tab, Oct 22 2026, v404 ENDGAME PACING & DRAW FIX; the owner 11:06 AM directive, written with Poke):
--   "When water level reaches 50%, increase the water rise speed by 35%. When water level reaches 70%, trigger Pillar
--    Collapse: randomly sink or crumble remaining outer pillars one by one every 4 seconds, forcing surviving players onto
--    the central 1-2 pillars to fight. Draws must be near 0%. The last player standing wins."
-- The numbers live here so they can be tuned in one place. Used by RoundSystem (speed-up + last-one-standing) and by
-- ServerScriptService.PillarCollapse. Pure functions only (tested in Lune).
-- v407 COLLAPSE RETUNE (Tab, Oct 22 2026; the owner 3:32 PM directive, written with Poke): "Pillar Collapse Phase (Trigger at 52%
--   water, NOT 70%): every 2.5 seconds (down from 4.0s), pick 1 random outer pillar. Telegraph (1.0s): shakes aggressively on the
--   X/Z plane and flashes warning neon orange (#FF6600). Crumble (1.5s): CanCollide = false, sinks rapidly into the water with a
--   splash/rock particle burst. Protected Zone: center pillar and the 2 immediate inner pillars remain intact until 85% water.
--   Keep 'highest player survives' as the final tiebreaker." Water: unchanged (baseline to 50%, +35% from 50%).
--   The arena has no inner ring: all 12 outer pillars stand on one ring 170 studs from the MiddlePillar (to 0.1 stud), so the
--   "2 immediate inner pillars" are 2 NEIGHBOURING outer pillars picked at random each round (pickProtected). From 85% they join
--   the 2.5 s cadence like the rest. The MiddlePillar never goes.
local Pacing = {}

Pacing.SPEEDUP_AT = 0.50      -- water level (0-1, the same % the HUD shows) from which the rise is faster
Pacing.SPEEDUP = 1.35         -- +35% rise speed from then on
Pacing.COLLAPSE_AT = 52       -- water % that starts Pillar Collapse (v407: was 70)
Pacing.COLLAPSE_EVERY = 2.5   -- seconds between one outer pillar and the next (v407: was 4)
Pacing.WARN_TIME = 1.0        -- telegraph: aggressive X/Z shake + neon orange flash before it goes
Pacing.SINK_TIME = 1.5        -- crumble: collision off, it sinks this fast (v407: was 1.6)
Pacing.SINK_DEPTH = 240       -- studs down (well under the sea floor)
Pacing.PROTECT_UNTIL = 85     -- v407: the 2 protected pillars can't go before this water %
Pacing.PROTECTED_COUNT = 2    -- v407: how many outer pillars are protected each round (neighbours, picked at random)
Pacing.WARN_COLOR = Color3 and Color3.fromRGB(255, 102, 0) or nil -- v407: #FF6600
Pacing.LAST_STANDING = true   -- if the water would take every fighter left (2+) in the same instant, one stays: the last one standing
Pacing.KEEP_FOR = 1.0         -- the kept fighter is safe from the water this long (the round ends the moment the others are out)

local function rootOf(p)
	local model = (p.kind == "player" and p.player and p.player.Character) or p.model
	if not model then return nil, nil end
	local root = model:FindFirstChild("HumanoidRootPart")
	local hum = model:FindFirstChildOfClass("Humanoid")
	if root and hum and hum.Health > 0 then return root, hum end
	return nil, nil
end
Pacing._rootOf = rootOf

local kept, keptUntil = nil, 0
-- alive = every fighter still in the round. Returns the one participant the water must NOT take on this check, or nil.
-- Only when ALL of them (2+) are under the water line at once: the one highest above the water (a jump counts) is the
-- last one standing; dead level -> a random one of the highest. Ties broken by `rng` (Random) when given.
function Pacing.pickKeeper(alive, currentY, now, rng)
	now = now or os.clock()
	if kept and now < keptUntil and table.find(alive, kept) then return kept end
	kept = nil
	if not Pacing.LAST_STANDING or #alive < 2 then return nil end
	local best, bestY, tied = nil, -math.huge, {}
	for _, p in ipairs(alive) do
		local root = rootOf(p)
		if not root then return nil end -- a body we can't read: let the normal rules run
		local y = root.Position.Y
		if y >= currentY + 1 then return nil end -- someone is still above the water: no tie
		if y > bestY + 0.25 then best, bestY, tied = p, y, { p }
		elseif math.abs(y - bestY) <= 0.25 then table.insert(tied, p) end
	end
	if #tied > 1 then best = tied[(rng and rng:NextInteger(1, #tied)) or math.random(1, #tied)] end
	kept, keptUntil = best, now + Pacing.KEEP_FOR
	return best
end
function Pacing.resetKeeper() kept, keptUntil = nil, 0 end

-- the outer pillars that are still up (Arena.Outer1..12; the MiddlePillar is never on this list)
function Pacing.isOuter(name) return type(name) == "string" and string.match(name, "^Outer%d+$") ~= nil end
-- v407: pct = the water % now. A pillar marked `protected` is skipped below PROTECT_UNTIL.
function Pacing.pickPillar(list, rng, pct)
	local up = {}
	for _, e in ipairs(list) do
		if not e.down and Pacing.isOuter(e.name) and (not e.protected or (tonumber(pct) or 0) >= Pacing.PROTECT_UNTIL) then table.insert(up, e) end
	end
	if #up == 0 then return nil end
	return up[(rng and rng:NextInteger(1, #up)) or math.random(1, #up)]
end

-- v407: are any pillars still up that are only waiting for PROTECT_UNTIL? (the collapse loop waits for them instead of stopping)
function Pacing.waitingProtected(list, pct)
	if (tonumber(pct) or 0) >= Pacing.PROTECT_UNTIL then return false end
	for _, e in ipairs(list) do if not e.down and e.protected and Pacing.isOuter(e.name) then return true end end
	return false
end
-- v407: the round's protected pair = one random outer pillar + its nearest outer neighbour (by home position, e.pos with X/Z;
-- dead level -> random). Sets e.protected on exactly PROTECTED_COUNT entries (clears it on the rest) and returns them.
function Pacing.pickProtected(list, rng)
	local outer = {}
	for _, e in ipairs(list) do e.protected = nil if Pacing.isOuter(e.name) then table.insert(outer, e) end end
	if #outer == 0 or Pacing.PROTECTED_COUNT <= 0 then return {} end
	local function rnd(n) return (rng and rng:NextInteger(1, n)) or math.random(1, n) end
	local first = outer[rnd(#outer)]
	first.protected = true
	local chosen = { first }
	while #chosen < math.min(Pacing.PROTECTED_COUNT, #outer) do
		local best, bestD = {}, math.huge
		for _, e in ipairs(outer) do
			if not e.protected then
				local d = math.huge
				for _, c in ipairs(chosen) do
					if e.pos and c.pos then
						local dx, dz = e.pos.X - c.pos.X, e.pos.Z - c.pos.Z
						d = math.min(d, math.sqrt(dx * dx + dz * dz))
					end
				end
				if d < bestD - 0.5 then best, bestD = { e }, d elseif math.abs(d - bestD) <= 0.5 then table.insert(best, e) end
			end
		end
		if #best == 0 then break end
		local pick = best[rnd(#best)]
		pick.protected = true
		table.insert(chosen, pick)
	end
	return chosen
end

-- the extra seconds the rise clock skips this step (RoundSystem: riseStart -= this)
function Pacing.riseBonus(prevProgress, dt)
	if (prevProgress or 0) >= Pacing.SPEEDUP_AT and dt > 0 then return dt * (Pacing.SPEEDUP - 1) end
	return 0
end

return Pacing
````

## s0263-part-1

Path: `ServerScriptService/SwimmerDashServer.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `398dc4ea520420662f532b6f8188843736dbdee0bbb01fc82928fc5184ce4e7a`.

````lua
-- SwimmerDashServer (Tab, SOP Test, Oct 23 2026): SWIMMER's blessing "Water Dash".
-- the owner 10:16 AM: "swimmer can't jump or get above the water when it's in there, a good fix would be swimmer having an ability to
-- dash and kinda swirl in the water forward then jump up highly ... make it visually appealing and good".
-- In the water, press the blessing (Q / Y / the BLESSING button): she CORKSCREWS forward through the sea (0.5 s, ~44 studs, spinning
-- on her long axis with a double-helix water trail, bubbles and foam rings), then BURSTS out of the sea in a geyser and rockets up
-- in a spinning spiral high over the pillar tops, front-flips at the top and drops onto the pillar she was facing (the camera's
-- look direction picks it, within 75 degrees; a gentle assist puts her a few studs in from its edge). No pillar ahead: the nearest
-- one within 175 studs any way round; nothing in reach at all (everything collapsed / under water): a big arc back into the sea.
-- On land the button just says "Only in the water!" (no cooldown spent). Cooldown 24 s from the press ("DASH" on the button while
-- she flies). JUMP in the water (Space / the jump button) = a dolphin hop up out of the sea and back in (WaterDeath pins a Swimmer
-- in its swim band under the surface every 0.1 s, so before this she could never get out).
-- Server-driven flight like Berserker's leap / the Tank's Belly Flop: the server owns her body for the flight (AlignPosition +
-- AlignOrientation, rigid), the path is checked against every pillar so it never clips a capital. Hooks: UseKitAbility beside
-- KitAbilityHandler (its kind "waterdash" has no entry there) - KitAbilityUI / SOPActionHUD / WaterDeath / WaterImmune untouched;
-- the water meter drains exactly as before (only while she is in the water). Cooldown messages carry failMsg = true (no generic
-- cast sound); the look (anims, trail, splash, geyser) is from here, the owner's FOV kick from StarterPlayerScripts.SwimmerDashClient.
-- Numbers: ReplicatedStorage.KitAbilities.Swimmer (cooldown) + CFG below.
-- v521 (Tab, Oct 27 2026; the owner 6:56 PM "improve her dash in the water animations and ability ... improve the vfx and effects"):
-- new DashSwim burst anim for the underwater part (pull-out stroke + dolphin kicks, body flat, arms locked forward) replaces the
-- looping Swirl; 1 smooth roll instead of 2 (SWIRL_SPINS 2 -> 1), snappier start (swirl ease 0.35u+0.65u^2 -> 0.55u+0.45u^2);
-- cleaner VFX: a splash + bubble pop where she kicks off, a foam wake on the surface over her path (other players see where she
-- is going), one underwater ring instead of ~7, lighter trails / particle counts at the breach and the landing. Cooldown (14),
-- distance, range, targeting unchanged. Rollback = v520's copy in ServerStorage.SOPv521_Removed.
-- v522 (Tab, Oct 27 2026; the owner 7:27 PM "why does it teleport her back to the pillar bro? It should just launch her up super high,
-- high enough that if she's next to a pillar she can get back on it"): NO pillar targeting any more. After the underwater burst
-- (unchanged) she breaches (0.08 s, straight up to the line + 4.5) and the server lets go of her body: a real velocity straight up
-- (sqrt(2 g h) to an apex 20 studs over the tallest live pillar top, feet level; 186 at the base sea = ~268 studs/s) plus 12 studs/s
-- along her aim; the server simulates the rise (plain physics) and hands her body to her own client once she is above every capital
-- -> normal gravity + normal air control: the PLAYER steers onto a top or drops back in the sea. Only guard: ending the swim under / within 9 studs of a capital's overhang (she would bonk it on the way up) moves the
-- end of the swim out to 9 studs from it (<= 20 studs).
-- The geyser is about half size and quicker (72 -> 34 tall, 7 -> 3.6 wide, ~1.0 -> ~0.6 s). Rollback = v521's copy in
-- ServerStorage.SOPv522_Removed.
-- ROLLBACK: disable this script + SwimmerDashClient and restore KitAbilities / KitRigs.Swimmer.Animate from ServerStorage.SOPv428_Removed.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local SS = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local KIT = "Swimmer"
local KitManager = require(SSS:WaitForChild("KitManager", 10))
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local KitAbilities = require(RS:WaitForChild("KitAbilities", 10))

local DEF = KitAbilities[KIT] or {}
local CFG = {
	COOLDOWN = DEF.cooldown or 24, -- v526 (the owner 8:44 PM Oct 27 "give the ability a 24 second cooldown"): was 14; the real number is KitAbilities.Swimmer.cooldown
	WATER_Y = -1, WATER_MARGIN = 2, BAND_TOP = -3.5, BAND_BOT = -6.5, -- WaterDeath's numbers (in the water below -1 + 2; swim band)
	SWIRL_T = 0.5, SWIRL_DIST = 44, SWIRL_SPINS = 1, SWIRL_Y = -4.4, RISEN_SWIRL = 2.3, -- risen water: skim at line + 2.3 (RoundSystem lifts below line + 1)
	FEET = 3.0,
	-- v522 launch (physics): breach to line + BREACH_UP in BREACH_T, then velocity up to an apex CLEAR studs (feet) over the tallest
	-- live pillar top (at least MIN_UP over the line), CARRY studs/s along the aim; AIR_MAX = give-up time for the airborne watch
	BREACH_UP = 4.5, BREACH_T = 0.08, CLEAR = 20, MIN_UP = 60, CARRY = 12, AIR_MAX = 8,
	HAND_UP = 2, HAND_VY = 40, -- her client takes her over above every capital (tallest top + feet + 2) or once vy <= 40
	SAFE = 9, SHIFT_MAX = 20, -- overhead guard: launch at least SAFE studs outside any capital's box; the swim end moves at most this far
	GEYSER_H = 34, GEYSER_W = 3.6, -- v522: was 72 tall / 7 wide
	HOP_UP = 9, HOP_FWD = 14, HOP_T = 0.62, HOP_GAP = 0.9,
	AIM_FRESH = 1.5,
}
local ANIM = { dash = "rbxassetid://81864897467601", swirl = "rbxassetid://81938794010048", rise = "rbxassetid://139700679521805", flip = "rbxassetid://138891659481862", hop = "rbxassetid://119089965285804" }
local SND = { whoosh = "rbxassetid://9126229490", bubbles = "rbxassetid://9112872239", pop = "rbxassetid://9113263647" }
local TEX = { bubble = "rbxassetid://81434648127336", drop = "rbxassetid://102205518711597", spray = "rbxassetid://74946196921889", sparkle = "rbxasset://textures/particles/sparkles_main.dds", smoke = "rbxasset://textures/particles/smoke_main.dds" }
local AQUA = Color3.fromRGB(60, 190, 255)
local FOAM = Color3.fromRGB(225, 248, 255)
local DEEP = Color3.fromRGB(20, 110, 210)

local abilityRemote = RS:WaitForChild("UseKitAbility", 30)
local dashEvent = RS:FindFirstChild("SwimmerDashEvent")
if not dashEvent then dashEvent = Instance.new("RemoteEvent") dashEvent.Name = "SwimmerDashEvent" dashEvent.Parent = RS end
local function now() return os.clock() end

local active = {} -- [Player] = run
local readyAt, aimOf, hopAt = {}, {}, {}
local Dash = { active = active, readyAt = readyAt, aimOf = aimOf, CFG = CFG }
_G.SOPSwimmerDash = Dash -- harness / live-smoke handle

local function sendCooldown(player, seconds, label)
	if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, seconds, true, label) end) end
end
local function fail(player, msg)
	if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, 0, msg) end) end
end
local function fx(player, what, a, b)
	pcall(function() dashEvent:FireClient(player, what, a, b) end)
end
local function frozen(char) return char and (type(char:GetAttribute("ChronosStasis")) == "number" or (char:GetAttribute("SOPTimeStopUntil") or 0) > now()) end
local function alive(player, char)
	if not char or not char.Parent or player.Character ~= char then return nil end
	local root = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return nil end
	return root, hum
end

-- ===== the water =====
local kp, kpLook = nil, 0
local function killPlane()
	if (kp == nil or kp.Parent == nil) and now() >= kpLook then
		kpLook = now() + 2
		local arena = Workspace:FindFirstChild("Arena")
		local wc = arena and arena:FindFirstChild("WaterController")
		kp = wc and wc:FindFirstChild("KillPlane")
	end
	return kp and kp.Parent and kp or nil
end
-- the sea's line: -1 (WaterDeath) or, during / after the sudden-death rise, RoundSystem's risen line (its KillPlane = line + 1)
local function waterLine()
	local k = killPlane()
	local y = CFG.WATER_Y
	if k and k.Position.Y > 0 then y = math.max(y, k.Position.Y - 1) end
	return y, y > CFG.WATER_Y + 0.5
end
Dash.waterLine = waterLine
local function inWater(root)
	local y, risen = waterLine()
	if risen then return root.Position.Y < y + 2.6 end
	return root.Position.Y < CFG.WATER_Y + CFG.WATER_MARGIN
end
Dash.inWater = inWater

-- ===== pillars =====
local function pillarTop(m)
	local t = m:FindFirstChild("capital_geom")
	if t and t:IsA("BasePart") then return t end
	local by = -math.huge
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") and d.Position.Y > by then t, by = d, d.Position.Y end
	end
	return t
end
local function pillarFalling(m) return m ~= nil and (m:GetAttribute("SOPCollapsing") == true or m:GetAttribute("SOPCollapsed") == true) end
local function pillars()
	local out = {}
	local arena = Workspace:FindFirstChild("Arena")
	if not arena then return out end
	for _, m in ipairs(arena:GetChildren()) do
		if m:IsA("Model") and m.Name ~= "WaterController" then
			local top = pillarTop(m)
			if top and top.Size.X > 20 and top.Size.Z > 20 then table.insert(out, { model = m, top = top }) end
		end
	end
	return out
end
Dash.pillars, Dash.pillarFalling = pillars, pillarFalling
local function rayParams(char)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local ex = {}
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex, p.Character) end end
	for _, n in ipairs({ "Bots", "AbilityFX", "SwimmerDashFX", "BerserkerRageFX" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	if char then table.insert(ex, char) end
	rp.FilterDescendantsInstances = ex
	pcall(function() rp.RespectCanCollide = true end)
	return rp
end
-- the solid boxes of every pillar part (capital / shaft / base) for the clearance check
local function obstacles()
	local boxes = {}
	local arena = Workspace:FindFirstChild("Arena")
	if not arena then return boxes end
	for _, m in ipairs(arena:GetChildren()) do
		if m:IsA("Model") then
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("BasePart") and d.CanCollide and d.Size.Magnitude > 4 then
					local c, s = d.Position, d.Size * 0.5
					table.insert(boxes, { min = c - s, max = c + s, model = m, part = d })
				end
			end
		end
	end
	return boxes
end
-- does a body at p (root) overlap this box? (body: 1.4 to the side, 2.2 up for the head, 3 down for the feet)
local function hits(b, p)
	return p.X > b.min.X - 1.4 and p.X < b.max.X + 1.4 and p.Z > b.min.Z - 1.4 and p.Z < b.max.Z + 1.4 and p.Y > b.min.Y - 2.2 and p.Y < b.max.Y + 2.7
end

-- ===== paths =====
-- centripetal Catmull-Rom through the waypoints, sampled into an arc-length table
local function crPoint(p0, p1, p2, p3, t)
	local function tj(ti, a, b) return ti + math.max((b - a).Magnitude, 1e-3) ^ 0.5 end
	local t0 = 0
	local t1 = tj(t0, p0, p1) local t2 = tj(t1, p1, p2) local t3 = tj(t2, p2, p3)
	local u = t1 + (t2 - t1) * t
	local a1 = p0 * ((t1 - u) / (t1 - t0)) + p1 * ((u - t0) / (t1 - t0))
	local a2 = p1 * ((t2 - u) / (t2 - t1)) + p2 * ((u - t1) / (t2 - t1))
	local a3 = p2 * ((t3 - u) / (t3 - t2)) + p3 * ((u - t2) / (t3 - t2))
	local b1 = a1 * ((t2 - u) / (t2 - t0)) + a2 * ((u - t0) / (t2 - t0))
	local b2 = a2 * ((t3 - u) / (t3 - t1)) + a3 * ((u - t1) / (t3 - t1))
	return b1 * ((t2 - u) / (t2 - t1)) + b2 * ((u - t1) / (t2 - t1))
end
local function buildPath(wp, perSeg)
	perSeg = perSeg or 16
	local ext = { wp[1] * 2 - wp[2] }
	for _, p in ipairs(wp) do table.insert(ext, p) end
	table.insert(ext, wp[#wp] * 2 - wp[#wp - 1])
	local pts = { wp[1] }
	for i = 2, #ext - 2 do
		for k = 1, perSeg do table.insert(pts, crPoint(ext[i - 1], ext[i], ext[i + 1], ext[i + 2], k / perSeg)) end
	end
	local len = { 0 }
	for i = 2, #pts do len[i] = len[i - 1] + (pts[i] - pts[i - 1]).Magnitude end
	return { pts = pts, len = len, total = len[#len] }
end
local function pathAt(path, s)
	local pts, len = path.pts, path.len
	if s <= 0 then return pts[1] end
	if s >= path.total then return pts[#pts] end
	local lo, hi = 1, #len
	while hi - lo > 1 do local mid = (lo + hi) // 2 if len[mid] <= s then lo = mid else hi = mid end end
	local a = (s - len[lo]) / math.max(len[hi] - len[lo], 1e-6)
	return pts[lo]:Lerp(pts[hi], a)
end
Dash.buildPath, Dash.pathAt = buildPath, pathAt
local function pathClear(path, boxes, land, targetModel)
	for i, p in ipairs(path.pts) do
		if i > 1 then
			for _, b in ipairs(boxes) do
				if hits(b, p) then
					-- the final drop onto the target top: fine once her feet are over that top
					local onTarget = land and b.model == targetModel and p.Y >= land.Y - 0.4 and path.len[i] > path.total * 0.5
					if not onTarget then return false, b, p end
				end
			end
		end
	end
	return true
end
Dash.pathClear = pathClear

local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude < 0.05 then return fb end return f.Unit end

-- a spot beside a capital, outside its box (v522: where the launch goes if she would otherwise hit its overhang from below)
local function riseColumn(top, B, margin, rot)
	local c = top.Position
	local u = unitFlat(B - c, Vector3.new(1, 0, 0))
	if rot and rot ~= 0 then local cs, sn = math.cos(math.rad(rot)), math.sin(math.rad(rot)) u = Vector3.new(u.X * cs - u.Z * sn, 0, u.X * sn + u.Z * cs) end
	local hx, hz = top.Size.X * 0.5 + margin, top.Size.Z * 0.5 + margin
	local need = math.min(math.abs(u.X) > 1e-3 and hx / math.abs(u.X) or math.huge, math.abs(u.Z) > 1e-3 and hz / math.abs(u.Z) or math.huge)
	local d = flat(B - c).Magnitude
	local t = math.max(d, need)
	return Vector3.new(c.X + u.X * t, 0, c.Z + u.Z * t), t > d + 0.5
end
-- v522: the launch numbers
local function gravity() local g = tonumber(Workspace.Gravity) return (g and g > 1) and g or 196.2 end
-- the highest live pillar top (capital), or nil when nothing stands above the sea
local function tallestTop()
	local wl = waterLine()
	local best = nil
	for _, pr in ipairs(pillars()) do
		local top = pr.top
		if not pillarFalling(pr.model) and top.CanCollide then
			local y = top.Position.Y + top.Size.Y * 0.5
			if y > wl + 4 and (best == nil or y > best) then best = y end
		end
	end
	return best
end
Dash.tallestTop = tallestTop
-- the apex (root height) of a launch from the water line wl
local function apexFor(wl)
	local t = tallestTop()
	local y = wl + CFG.BREACH_UP + CFG.MIN_UP
	if t then y = math.max(y, t + CFG.FEET + CFG.CLEAR) end
	return y
end
Dash.apexFor = apexFor
-- is the column straight up from p (her body, 1.6 to each side) clear up to y? returns the part in the way
local function columnBlock(p, y0, y1, rp)
	for _, o in ipairs({ Vector3.new(0, 0, 0), Vector3.new(1.6, 0, 0), Vector3.new(-1.6, 0, 0), Vector3.new(0, 0, 1.6), Vector3.new(0, 0, -1.6) }) do
		local ok, hit = pcall(function() return Workspace:Raycast(Vector3.new(p.X + o.X, y0, p.Z + o.Z), Vector3.new(0, y1 - y0 + 2.5, 0), rp) end)
		if ok and hit and hit.Instance then return hit.Instance end
	end
	return nil
end
Dash.columnBlock = columnBlock
-- the overhead guard: a capital (they overhang their shafts by ~7 studs) right over B or within SAFE studs of it would stop her head on
-- the way up (she drifts a few studs while she rises past it: her carry + the player's own air control) -> the end of the swim moves
-- out to SAFE studs outside that capital (straight out first, then swung round it), reachable underwater from `from`; nil = no change
local function capitalNear(p, wl)
	for _, pr in ipairs(pillars()) do
		local top = pr.top
		if top.CanCollide and top.Position.Y - top.Size.Y * 0.5 > wl then
			local c, hx, hz = top.Position, top.Size.X * 0.5, top.Size.Z * 0.5
			local dx, dz = math.max(math.abs(p.X - c.X) - hx, 0), math.max(math.abs(p.Z - c.Z) - hz, 0)
			if dx * dx + dz * dz < (CFG.SAFE - 0.05) ^ 2 then return pr end
		end
	end
	return nil
end
Dash.capitalNear = capitalNear
local function clearSpot(B, from, sy, wl, apexY, rp)
	local pr = capitalNear(B, wl)
	if not pr then
		local blk = columnBlock(B, wl + CFG.BREACH_UP, apexY, rp)
		return nil, blk
	end
	for _, rot in ipairs({ 0, 35, -35, 70, -70 }) do
		local R = riseColumn(pr.top, B, CFG.SAFE, rot)
		local Bn = Vector3.new(R.X, sy, R.Z)
		if flat(Bn - B).Magnitude <= CFG.SHIFT_MAX and not capitalNear(Bn, wl) and not columnBlock(Bn, wl + CFG.BREACH_UP, apexY, rp) then
			local d = Bn - from
			if d.Magnitude < 0.5 then return Bn, pr.top end
			local okR, hit = pcall(function() return Workspace:Raycast(from, d.Unit * (d.Magnitude + 2), rp) end)
			if not (okR and hit) then return Bn, pr.top end
		end
	end
	return nil, pr.top
end
Dash.clearSpot = clearSpot

-- ===== look =====
local fxFolder = Workspace:FindFirstChild("SwimmerDashFX")
if not fxFolder then fxFolder = Instance.new("Folder") fxFolder.Name = "SwimmerDashFX" fxFolder.Parent = Workspace end
local function soundAt(parent, id, vol, pitch)
	local s = Instance.new("Sound") s.SoundId = id s.Volume = vol or 0.6 s.PlaybackSpeed = pitch or 1
	s.RollOffMaxDistance = 140 s.RollOffMinDistance = 10 s.Parent = parent s:Play()
	Debris:AddItem(s, 4)
	return s
end
local function splashSound(parent, vol, pitch)
	local src = SS:FindFirstChild("WaterSplash")
	if src and src:IsA("Sound") then
		local s = src:Clone() s.Volume = vol or 0.8 s.PlaybackSpeed = pitch or 1 s.RollOffMaxDistance = 160 s.Parent = parent s:Play()
		Debris:AddItem(s, 4)
	else
		soundAt(parent, SND.pop, vol, pitch)
	end
end
local function anchored(name, size, cf, color, material, transp)
	local p = Instance.new("Part") p.Name = name p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false
	p.Size = size p.CFrame = cf p.Color = color p.Material = material or Enum.Material.Neon p.Transparency = transp or 0
	p.Parent = fxFolder
	return p
end
local function emitter(parent, props)
	local pe = Instance.new("ParticleEmitter")
	for k, v in pairs(props) do pe[k] = v end
	pe.Parent = parent
	return pe
end
local NS, NK = NumberSequence.new, NumberSequenceKeypoint.new
-- a flat ring disc racing out (on the sea surface, or upright around her path)
local function ring(cf, d0, d1, t, color, transp)
	local r = anchored("DashRing", Vector3.new(0.25, d0, d0), cf * CFrame.Angles(0, 0, math.rad(90)), color or FOAM, Enum.Material.Neon, transp or 0.35)
	r.Shape = Enum.PartType.Cylinder
	TweenService:Create(r, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.12, d1, d1), Transparency = 1 }):Play()
	Debris:AddItem(r, t + 0.1)
end
local function burst(pos, n, speed, spread, up, life, size)
	local a = anchored("DashBurst", Vector3.new(1, 1, 1), CFrame.new(pos), FOAM, Enum.Material.SmoothPlastic, 1)
	local drops = emitter(a, { Texture = TEX.drop, Color = ColorSequence.new(FOAM, AQUA), LightEmission = 0.35,
		Size = NS({ NK(0, size or 0.9), NK(1, 0.25) }), Transparency = NS({ NK(0, 0.05), NK(0.8, 0.3), NK(1, 1) }),
		Lifetime = NumberRange.new(life or 0.7, (life or 0.7) * 1.5), Speed = NumberRange.new(speed * 0.6, speed), SpreadAngle = Vector2.new(spread, spread),
		Acceleration = Vector3.new(0, -110, 0), Rate = 0, EmissionDirection = up and Enum.NormalId.Top or Enum.NormalId.Front })
	drops:Emit(n)
	local spray = emitter(a, { Texture = TEX.spray, Color = ColorSequence.new(FOAM), LightEmission = 0.25,
		Size = NS({ NK(0, 2.5), NK(1, 6) }), Transparency = NS({ NK(0, 0.25), NK(1, 1) }),
		Lifetime = NumberRange.new(0.45, 0.8), Speed = NumberRange.new(speed * 0.25, speed * 0.45), SpreadAngle = Vector2.new(spread * 0.6, spread * 0.6),
		Acceleration = Vector3.new(0, -30, 0), Rate = 0, Drag = 2, EmissionDirection = Enum.NormalId.Top })
	spray:Emit(math.max(6, n // 4))
	Debris:AddItem(a, 2.5)
end
-- the breach: a geyser column bursting up out of the sea, a splash ring and spray
-- v522: about half the size and quicker (the owner: it filled too much of the screen): column 72 -> 34 tall, 7 -> 3.6 wide,
-- grow 0.25 -> 0.18 s, fade 0.75 -> 0.45 s; core 2.4 -> 1.4 wide; rings 52/30 -> 30/18; drops 100 @ 86 -> 60 @ 60; crown 40 -> 24;
-- rain off its top 50 @ 66 up -> 24 @ 34 up; mists 18 + 10 -> 10 + 6
local function breachFX(pos, wl)
	local base = Vector3.new(pos.X, wl + 0.2, pos.Z)
	local h, w = CFG.GEYSER_H, CFG.GEYSER_W
	ring(CFrame.new(base), 6, 30, 0.6, FOAM, 0.1)
	ring(CFrame.new(base + Vector3.new(0, 0.1, 0)), 4, 18, 0.45, AQUA, 0.2)
	burst(base, 60, 60, 18, true, 0.85, 1.4)
	burst(base + Vector3.new(0, 0.5, 0), 24, 34, 80, true, 0.6, 1.1) -- the splash crown out to the sides
	task.delay(0.15, function()
		local top = anchored("GeyserTop", Vector3.new(1, 1, 1), CFrame.new(base + Vector3.new(0, h, 0)), FOAM, Enum.Material.SmoothPlastic, 1)
		local rain = emitter(top, { Texture = TEX.drop, Color = ColorSequence.new(FOAM, AQUA), LightEmission = 0.35,
			Size = NS({ NK(0, 0.9), NK(1, 0.25) }), Transparency = NS({ NK(0, 0.05), NK(0.85, 0.35), NK(1, 1) }),
			Lifetime = NumberRange.new(0.7, 1.0), Speed = NumberRange.new(8, 18), SpreadAngle = Vector2.new(60, 60),
			Acceleration = Vector3.new(0, -80, 0), Rate = 0, EmissionDirection = Enum.NormalId.Top })
		rain:Emit(24)
		local mist = emitter(top, { Texture = TEX.smoke, Color = ColorSequence.new(FOAM), LightEmission = 0.25, Size = NS({ NK(0, 2.5), NK(1, 6) }),
			Transparency = NS({ NK(0, 0.55), NK(1, 1) }), Lifetime = NumberRange.new(0.5, 0.8), Speed = NumberRange.new(3, 7),
			SpreadAngle = Vector2.new(180, 180), Rate = 0, Drag = 3 })
		mist:Emit(6)
		Debris:AddItem(top, 2)
	end)
	local col = anchored("Geyser", Vector3.new(2, w * 1.2, w * 1.2), CFrame.new(base) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(150, 225, 255), Enum.Material.Glass, 0.35)
	col.Shape = Enum.PartType.Cylinder
	local inner = anchored("GeyserCore", Vector3.new(2, 2.4, 2.4), CFrame.new(base) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(200, 245, 255), Enum.Material.Neon, 0.35)
	inner.Shape = Enum.PartType.Cylinder
	TweenService:Create(inner, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(h * 0.85, 1.4, 1.4), CFrame = CFrame.new(base + Vector3.new(0, h * 0.425, 0)) * CFrame.Angles(0, 0, math.rad(90)) }):Play()
	task.delay(0.18, function() if inner.Parent then TweenService:Create(inner, TweenInfo.new(0.35), { Transparency = 1, Size = Vector3.new(h * 0.5, 0.4, 0.4) }):Play() end end)
	Debris:AddItem(inner, 0.6)
	TweenService:Create(col, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(h, w, w), CFrame = CFrame.new(base + Vector3.new(0, h * 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90)) }):Play()
	task.delay(0.18, function()
		if col.Parent then TweenService:Create(col, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = Vector3.new(h * 0.6, 0.8, 0.8), Transparency = 1, CFrame = CFrame.new(base + Vector3.new(0, h * 0.7, 0)) * CFrame.Angles(0, 0, math.rad(90)) }):Play() end
	end)
	Debris:AddItem(col, 0.7)
	local a = anchored("GeyserMist", Vector3.new(1, 1, 1), CFrame.new(base), FOAM, Enum.Material.SmoothPlastic, 1)
	emitter(a, { Texture = TEX.smoke, Color = ColorSequence.new(FOAM), LightEmission = 0.2, Size = NS({ NK(0, 2.5), NK(1, 6.5) }),
		Transparency = NS({ NK(0, 0.5), NK(1, 1) }), Lifetime = NumberRange.new(0.5, 0.8), Speed = NumberRange.new(6, 12),
		SpreadAngle = Vector2.new(180, 10), Rate = 0, Drag = 3 }):Emit(10)
	Debris:AddItem(a, 2)
	splashSound(a, 1.0, 0.85)
	soundAt(a, SND.whoosh, 0.7, 0.75)
end
local function landFX(pos)
	local g = pos - Vector3.new(0, CFG.FEET - 0.1, 0)
	ring(CFrame.new(g), 3, 22, 0.45, FOAM, 0.2)
	ring(CFrame.new(g + Vector3.new(0, 0.05, 0)), 2, 13, 0.35, AQUA, 0.25) -- (VFX pass) a second, tighter ring
	burst(g + Vector3.new(0, 0.5, 0), 30, 32, 70, true, 0.6, 0.95) -- v521: was 48
	-- a water print that dries off the top
	local print_ = anchored("LandPuddle", Vector3.new(0.08, 7, 7), CFrame.new(g + Vector3.new(0, 0.04, 0)) * CFrame.Angles(0, 0, math.rad(90)), AQUA, Enum.Material.Glass, 0.35)
	print_.Shape = Enum.PartType.Cylinder
	TweenService:Create(print_, TweenInfo.new(1.6, Enum.EasingStyle.Linear), { Transparency = 1, Size = Vector3.new(0.08, 9, 9) }):Play()
	Debris:AddItem(print_, 1.7)
	local a = anchored("LandSnd", Vector3.new(1, 1, 1), CFrame.new(g), FOAM, Enum.Material.SmoothPlastic, 1)
	splashSound(a, 0.55, 1.35)
	Debris:AddItem(a, 2)
end
-- v521: the kick-off - a small splash on the surface over her, a ring and a pop of bubbles where she pushes off
local function startFX(pos, wl, aim)
	local s = Vector3.new(pos.X, wl + 0.15, pos.Z)
	ring(CFrame.new(s), 3, 16, 0.5, FOAM, 0.2)
	burst(s, 26, 26, 35, true, 0.55, 0.8)
	local a = anchored("DashKick", Vector3.new(1, 1, 1), CFrame.new(pos), FOAM, Enum.Material.SmoothPlastic, 1)
	emitter(a, { Texture = TEX.bubble, Color = ColorSequence.new(Color3.fromRGB(235, 250, 255)), LightEmission = 0.25,
		Size = NS({ NK(0, 0.5), NK(0.6, 0.8), NK(1, 0.2) }), Transparency = NS({ NK(0, 0.05), NK(1, 1) }), Lifetime = NumberRange.new(0.5, 0.9),
		Speed = NumberRange.new(6, 14), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 18, 0), Rate = 0, Drag = 3 }):Emit(40)
	Debris:AddItem(a, 1.2)
	splashSound(a, 0.45, 1.25)
end
-- v521: a foam streak on the sea surface over her path (readable from above: everyone sees where she is going)
local function wakeMark(p, wl, aim)
	local s = Vector3.new(p.X, wl + 0.06, p.Z)
	local m = anchored("DashWake", Vector3.new(0.1, 2.4, 2.4), CFrame.new(s) * CFrame.Angles(0, 0, math.rad(90)), FOAM, Enum.Material.SmoothPlastic, 0.3)
	m.Shape = Enum.PartType.Cylinder
	TweenService:Create(m, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.1, 6.5, 6.5), Transparency = 1 }):Play()
	Debris:AddItem(m, 0.75)
end
-- the body FX for the whole dash: a double-helix water trail (two ribbons off her sides spin with her), bubbles, falling drops
local function bodyFX(root)
	local made = {}
	local function att(name, pos) local a = Instance.new("Attachment") a.Name = name a.Position = pos a.Parent = root table.insert(made, a) return a end
	for i, side in ipairs({ 1, -1 }) do
		local a0, a1 = att("DashHelix" .. i .. "a", Vector3.new(2.1 * side, 0.85, 0)), att("DashHelix" .. i .. "b", Vector3.new(2.1 * side, -0.85, 0))
		local tr = Instance.new("Trail") tr.Name = "DashHelix" tr.Attachment0 = a0 tr.Attachment1 = a1
		tr.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, FOAM), ColorSequenceKeypoint.new(0.4, AQUA), ColorSequenceKeypoint.new(1, DEEP) })
		tr.Transparency = NS({ NK(0, 0), NK(0.55, 0.3), NK(1, 1) })
		tr.Lifetime = 0.6 tr.LightEmission = 0.7 tr.FaceCamera = true tr.MinLength = 0.05 tr.WidthScale = NS({ NK(0, 1.0), NK(1, 0.2) }) -- v521: was 0.9 s / 1.7 wide -- (VFX pass: wider, longer)
		tr.Parent = root table.insert(made, tr)
	end
	local c0, c1 = att("DashCore0", Vector3.new(0, 1.3, 0)), att("DashCore1", Vector3.new(0, -1.3, 0))
	local core = Instance.new("Trail") core.Name = "DashCore" core.Attachment0 = c0 core.Attachment1 = c1
	core.Color = ColorSequence.new(Color3.fromRGB(170, 230, 255), AQUA) core.Transparency = NS({ NK(0, 0.35), NK(1, 1) })
	core.Lifetime = 0.45 core.LightEmission = 0.45 core.FaceCamera = true core.Parent = root table.insert(made, core)
	local bub = emitter(root, { Name = "DashBubbles", Texture = TEX.bubble, Color = ColorSequence.new(Color3.fromRGB(230, 250, 255)), LightEmission = 0.2,
		Size = NS({ NK(0, 0.35), NK(0.5, 0.6), NK(1, 0.15) }), Transparency = NS({ NK(0, 0.1), NK(1, 1) }), Lifetime = NumberRange.new(0.5, 0.9),
		Speed = NumberRange.new(2, 6), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 14, 0), Rate = 90, Drag = 2 }) -- v521: was 150
	table.insert(made, bub)
	local drops = emitter(root, { Name = "DashDrops", Texture = TEX.drop, Color = ColorSequence.new(FOAM, AQUA), LightEmission = 0.3,
		Size = NS({ NK(0, 1.0), NK(1, 0.25) }), Transparency = NS({ NK(0, 0.05), NK(1, 1) }), Lifetime = NumberRange.new(0.5, 0.9),
		Speed = NumberRange.new(5, 12), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -90, 0), Rate = 0, Enabled = true })
	table.insert(made, drops)
	-- (VFX pass, task 1bcaddee) a white foam wake that streams off her for the whole dash
	local foam = emitter(root, { Name = "DashFoam", Texture = TEX.spray, Color = ColorSequence.new(FOAM), LightEmission = 0.3,
		Size = NS({ NK(0, 1.6), NK(1, 4.5) }), Transparency = NS({ NK(0, 0.3), NK(1, 1) }), Lifetime = NumberRange.new(0.5, 0.8),
		Speed = NumberRange.new(1, 4), SpreadAngle = Vector2.new(60, 60), Acceleration = Vector3.new(0, 4, 0), Rate = 16, Drag = 2 }) -- v521: was 40
	table.insert(made, foam)
	return made, bub, drops
end
local function playAnim(hum, id, fade, speed)
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then return nil end
	local ok, t = pcall(function()
		local a = Instance.new("Animation") a.AnimationId = id
		local tr = animator:LoadAnimation(a)
		tr.Priority = Enum.AnimationPriority.Action
		tr:Play(fade or 0.1, 1, speed or 1)
		return tr
	end)
	return ok and t or nil
end

-- ===== flight =====
local function release(r)
	if r.released then return end
	r.released = true
	for _, k in ipairs({ "ap", "ao", "att" }) do if r[k] then pcall(function() r[k]:Destroy() end) r[k] = nil end end
	for _, f in ipairs(r.fx or {}) do pcall(function() f:Destroy() end) end
	r.fx = {}
	for _, t in ipairs(r.tracks or {}) do pcall(function() t:Stop(0.2) end) end
	r.tracks = {}
	if r.hum and r.hum.Parent and r.savedRotate ~= nil then pcall(function() r.hum.AutoRotate = r.savedRotate end) end
	r.savedRotate = nil
	if r.char and r.char.Parent then pcall(function() r.char:SetAttribute("SwimmerDash", nil) end) end
	if r.owned and r.player.Parent and r.root and r.root.Parent and r.char.Parent then pcall(function() r.root:SetNetworkOwner(r.player) end) end
	r.owned = false
end
local function stop(player, why)
	local r = active[player]
	if not r then return end
	active[player] = nil
	r.stopped = why
	pcall(release, r)
	if player.Parent and why ~= "left" and why ~= "round over" and r.kind == "dash" then
		local left = (readyAt[player] or 0) - now()
		if left > 0.05 then sendCooldown(player, left) end
	end
end
Dash.stop = stop
local function grab(player, char, root, hum, kind)
	local r = { player = player, char = char, root = root, hum = hum, kind = kind, tracks = {}, fx = {}, t0 = now() }
	r.owned = pcall(function() root:SetNetworkOwner(nil) end)
	r.att = Instance.new("Attachment") r.att.Name = "SOPSwimmerDashAtt" r.att.Parent = root
	r.ap = Instance.new("AlignPosition") r.ap.Name = "SOPSwimmerDash" r.ap.Mode = Enum.PositionAlignmentMode.OneAttachment
	r.ap.Attachment0 = r.att r.ap.RigidityEnabled = true r.ap.Position = root.Position r.ap.Parent = root
	r.ao = Instance.new("AlignOrientation") r.ao.Name = "SOPSwimmerDashTurn" r.ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	r.ao.Attachment0 = r.att r.ao.RigidityEnabled = true r.ao.CFrame = root.CFrame - root.Position r.ao.Parent = root
	r.savedRotate = hum.AutoRotate hum.AutoRotate = false
	char:SetAttribute("SwimmerDash", kind)
	active[player] = r
	return r
end
local function still(r)
	if active[r.player] ~= r or r.released then r.why = r.why or "replaced" return false end
	if alive(r.player, r.char) == nil then r.why = r.why or "dead/respawned" return false end
	if frozen(r.char) then r.why = r.why or "frozen" return false end
	if r.player:GetAttribute("InRound") ~= true then r.why = r.why or "not in round" return false end
	if r.player:GetAttribute("RoundFrozen") then r.why = r.why or "round frozen" return false end -- v570 (Gritz): a dash already in the air stops when the round freezes, like Kangaroo/Flash
	return true
end
local function setPose(r, p, cf) r.ap.Position = p r.ao.CFrame = cf end
-- follow a path for T seconds; ease(t) -> 0..1 of its length; orient(u, p, prev) -> rotation; onStep(u, p)
local function fly(r, path, T, ease, orient, onStep)
	local t0 = now()
	local prev = pathAt(path, 0)
	while true do
		local u = math.min(1, (now() - t0) / T)
		local p = pathAt(path, path.total * ease(u))
		setPose(r, p, orient(u, p, prev))
		if onStep and onStep(u, p) == true then return "break" end
		prev = p
		if u >= 1 then return true end
		RunService.Heartbeat:Wait()
		if not still(r) then return false end
	end
end
local function upright(dir) return CFrame.lookAt(Vector3.new(), unitFlat(dir, Vector3.new(0, 0, -1))) end

local function doDash(player, r, aim)
	local char, root, hum = r.char, r.root, r.hum
	local wl, risen = waterLine()
	local start = root.Position
	-- 1) the underwater burst (v521, unchanged): DashSwim forward through the sea
	local meter = tonumber(player:GetAttribute("WaterMeter")) or 0
	local swirlT = risen and CFG.SWIRL_T or math.clamp(meter - 0.2, 0, CFG.SWIRL_T) -- never outlast the meter (WaterDeath drains it below the line)
	local sy = risen and (wl + CFG.RISEN_SWIRL) or CFG.SWIRL_Y
	local d = CFG.SWIRL_DIST * (swirlT / CFG.SWIRL_T)
	local rp = rayParams(char)
	for _, dy in ipairs({ 0, 2.2, -1.6 }) do -- her body, head to knees (the arena walls stop at y -4, inside the swim band)
		local ok, hit = pcall(function() return Workspace:Raycast(Vector3.new(start.X, sy + dy, start.Z), aim * (d + 4), rp) end)
		if ok and hit then d = math.max(0, math.min(d, hit.Distance - 4)) end
	end
	local B = Vector3.new(start.X, sy, start.Z) + aim * d
	-- v522: the launch goes straight up from where the swim ends; a capital right overhead would stop her head, so then the swim ends
	-- just outside that capital instead (no pillar is aimed at; this only keeps the way up open)
	local apexY = apexFor(wl)
	r.apexY = apexY
	local Bn, blk = clearSpot(B, Vector3.new(start.X, sy, start.Z), sy, wl, apexY, rp)
	if Bn then r.shift = flat(Bn - B).Magnitude B = Bn end
	-- ask the place's streaming for the sky she is about to fly through (StreamingEnabled + PauseOutsideLoadedArea)
	local streamAt = Vector3.new(B.X, (wl + apexY) * 0.5, B.Z)
	task.spawn(function() pcall(function() player:RequestStreamAroundAsync(streamAt, 2) end) pcall(function() player:RequestStreamAroundAsync(Vector3.new(B.X, apexY, B.Z), 2) end) end)
	r.blocked = blk and blk:GetFullName() or nil
	r.swirlT = swirlT
	r.fx, r.bub, r.drops = bodyFX(root)
	fx(player, "swirl", swirlT)
	if swirlT > 0.05 then
		-- v521: the DashSwim burst (0.5 s long) is timed to the swirl, whatever the meter allowed
		table.insert(r.tracks, playAnim(hum, ANIM.dash, 0.08, math.clamp(0.5 / swirlT, 1, 2.5)))
		local swirlPath = buildPath({ start, start:Lerp(B, 0.3) + Vector3.new(0, (sy - start.Y) * 0.7, 0), B }, 10)
		soundAt(root, SND.bubbles, 0.7, 1.15)
		soundAt(root, SND.whoosh, 0.5, 1.3)
		pcall(startFX, start, wl, aim)
		local function sEase(u) return 0.55 * u + 0.45 * u * u end -- v521: snappier kick-off (was 0.35u + 0.65u^2)
		local lastWake, midRing = 0, false
		local okF = fly(r, swirlPath, swirlT, sEase, function(u, p)
			return CFrame.lookAt(Vector3.new(), aim) * CFrame.Angles(0, 0, -math.pi * 2 * CFG.SWIRL_SPINS * sEase(u))
		end, function(u, p)
			-- v521: one ring halfway (was a ring every 0.07 s) + a foam wake on the surface above her
			if not midRing and u >= 0.5 then midRing = true ring(CFrame.lookAt(p, p + aim) * CFrame.Angles(-math.pi / 2, 0, 0), 2.5, 9, 0.4, FOAM, 0.4) end
			if now() - lastWake > 0.09 then lastWake = now() pcall(wakeMark, p, wl, aim) end
		end)
		if not okF then return false end
	end
	if player:GetAttribute("Drowning") == true then return false end
	-- 2) BREACH: up out of the sea to just over the line (0.08 s, still server-held so WaterDeath's band pin can't catch her)
	for _, t in ipairs(r.tracks) do pcall(function() t:Stop(0.1) end) end
	r.tracks = {}
	wl = waterLine()
	local up = Vector3.new(B.X, wl + CFG.BREACH_UP, B.Z)
	breachFX(B, wl)
	if r.bub then r.bub.Rate = 0 end
	if r.drops then r.drops.Rate = 110 end
	-- v525 (the owner 8:28 PM Oct 27 "fix the see thru tube"): the underwater dash trails stop drawing at the breach, so they no longer
	-- stretch over the ~180-stud rise into a pale tube under her; the segments already drawn underwater fade out as before.
	for _, f in ipairs(r.fx or {}) do if f:IsA("Trail") then pcall(function() f.Enabled = false end) end end
	local rise = playAnim(hum, ANIM.rise, 0.1, 1)
	table.insert(r.tracks, rise)
	local p0 = root.Position
	local okB = fly(r, buildPath({ p0, up }, 4), CFG.BREACH_T, function(u) return u end, function() return upright(aim) end)
	if not okB then return false end
	-- 3) LAUNCH: the server lets go of the constraints and gives her a real velocity; gravity does the rest (no CFrame, no path)
	apexY = math.max(apexFor(wl), up.Y + 10)
	r.apexY = apexY
	local vy = math.sqrt(2 * gravity() * (apexY - up.Y))
	local v = aim * CFG.CARRY + Vector3.new(0, vy, 0)
	r.v = v
	for _, k in ipairs({ "ap", "ao", "att" }) do if r[k] then pcall(function() r[k]:Destroy() end) r[k] = nil end end
	pcall(function() hum:ChangeState(Enum.HumanoidStateType.Freefall) end) -- out of the sea's Swimming state
	pcall(function() root.AssemblyAngularVelocity = Vector3.new() root.AssemblyLinearVelocity = v end)
	char:SetAttribute("SwimmerDash", "launch") -- stays on while she is airborne (her button stays up; the swim hold steps aside)
	fx(player, "launch")
	local left = (readyAt[player] or 0) - now()
	if left > 0.05 then sendCooldown(player, left) end
	-- v522 real client sd522a: handing her body to her client at the bottom of a 267 studs/s rise left it in the Swimming state and
	-- outran the place's streaming (StreamingIntegrityMode PauseOutsideLoadedArea -> "Gameplay Paused", she hung in the air). So the
	-- RISE is simulated by the server (same physics: velocity + gravity, nothing scripted), and her client takes her over once she is
	-- above every capital (HAND_UP over the tallest live top) or nearly at the top (vy <= HAND_VY): from there it is her own air control
	-- for the rest of the rise and the whole way down (~1 s over an outer top, ~0.9 s over the middle one).
	local tall = tallestTop()
	local handY = tall and (tall + CFG.FEET + CFG.HAND_UP) or (up.Y + 30)
	local function handOff()
		if r.handed then return end
		r.handed = true
		if r.savedRotate ~= nil then pcall(function() hum.AutoRotate = r.savedRotate end) r.savedRotate = nil end
		if r.owned then pcall(function() root:SetNetworkOwner(r.player) end) r.owned = false end
		local vel = root.AssemblyLinearVelocity
		local st = nil
		pcall(function() st = Workspace:GetServerTimeNow() end)
		r.handY = root.Position.Y
		fx(player, "air", vel, st)
	end
	fx(player, "result", string.format("phase launch: up=(%.1f,%.1f,%.1f) vy=%.1f apexY=%.1f handY=%.1f shift=%.1f", up.X, up.Y, up.Z, vy, apexY, handY, r.shift or 0))
	-- 4) AIRBORNE: watch only (nothing moves her): hand-off, flip at the top, then her normal fall; done once she stands on something
	-- or is back in the sea
	local t0 = now()
	local flipped = false
	r.maxY = root.Position.Y
	while true do
		RunService.Heartbeat:Wait()
		if not still(r) then return false end
		local pos = root.Position
		local vel = root.AssemblyLinearVelocity
		if pos.Y > r.maxY then r.maxY = pos.Y end
		local t = now() - t0
		if not r.handed and (pos.Y >= handY or vel.Y <= CFG.HAND_VY or t > 2.5) then handOff() end
		if t >= (r.nextDiag or 0.5) then r.nextDiag = t + 1 fx(player, "result", string.format("phase air (server view): t=%.1f y=%.1f vy=%.1f handed=%s", t, pos.Y, vel.Y, tostring(r.handed == true))) end
		if not flipped and t > 0.25 and vel.Y <= 6 then
			flipped = true
			if rise then pcall(function() rise:Stop(0.08) end) end
			table.insert(r.tracks, playAnim(hum, ANIM.flip, 0.06, 1))
			soundAt(root, SND.whoosh, 0.4, 1.5)
			for _, f in ipairs(r.fx or {}) do pcall(function() f:Destroy() end) end -- the water trails end at the top
			r.fx = {}
		end
		if t > 0.3 and vel.Y <= 2 then
			if inWater(root) then handOff() return true, "water" end
			local okG, g = pcall(function() return Workspace:Raycast(pos, Vector3.new(0, -(CFG.FEET + 1.2), 0), rp) end)
			if okG and g and g.Position.Y > waterLine() + 1 then
				handOff()
				landFX(Vector3.new(pos.X, g.Position.Y + CFG.FEET, pos.Z))
				fx(player, "land")
				return true, "landed"
			end
		end
		if t > CFG.AIR_MAX then handOff() return true, "airtime" end
	end
end
Dash.doDash = doDash

local function aimFor(player, root, hum)
	local a = aimOf[player]
	if a and now() - a.t <= CFG.AIM_FRESH then
		local f = unitFlat(a.v, nil)
		if f then return f end
	end
	local md = hum.MoveDirection
	if flat(md).Magnitude > 0.2 then return flat(md).Unit end
	return unitFlat(root.CFrame.LookVector, Vector3.new(0, 0, -1))
end
Dash.aimFor = aimFor

local function press(player)
	if KitManager:getKitName(player) ~= KIT then return end
	if player:GetAttribute("InRound") ~= true or player:GetAttribute("RoundFrozen") then return end
	local char = player.Character
	local root, hum = alive(player, char)
	if not root then return end
	if frozen(char) or player:GetAttribute("Drowning") == true then return end
	if active[player] then return end
	local left = (readyAt[player] or 0) - now()
	if left > 0.05 then sendCooldown(player, left) return end
	if not inWater(root) then fail(player, "Only in the water!") return end
	local meter = tonumber(player:GetAttribute("WaterMeter")) or 0
	if meter <= 0 then fail(player, "Out of air!") return end
	readyAt[player] = now() + KitManager.effAbilityCooldown(player, KIT, CFG.COOLDOWN)
	local aim = aimFor(player, root, hum)
	local r = grab(player, char, root, hum, "dash")
	sendCooldown(player, 1.0, "DASH") -- v522: the swim + breach (~0.6 s); the real cooldown follows at the launch
	r.meter0 = meter
	r.y0 = root.Position.Y
	task.spawn(function()
		local ok, done, how = pcall(doDash, player, r, aim)
		if not ok then warn("[SwimmerDash] " .. tostring(done)) end
		r.result = ok and how or "aborted"
		local why = r.stopped
		if active[player] == r then stop(player, ok and done and "done" or "aborted") end
		-- one line in her own client's console per dash (what happened, for testing; nothing on screen)
		local wl = waterLine()
		fx(player, "result", string.format("result=%s stop=%s meter=%.2f swirl=%.2f apexY=%.1f maxY=%.1f vy=%.1f shift=%.1f blocked=%s wl=%.1f y0=%.1f yEnd=%.1f T=%.2f err=%s", tostring(r.result), tostring(why or r.stopped) .. "/" .. tostring(r.why),
			r.meter0 or -1, r.swirlT or -1, r.apexY or -1, r.maxY or -1, r.v and r.v.Y or -1, r.shift or 0, tostring(r.blocked),
			wl, r.y0 or -999, (r.root and r.root.Parent and r.root.Position.Y) or -999, now() - r.t0, ok and "-" or tostring(done)))
	end)
	return r
end
Dash.press = press

-- JUMP in the water: a dolphin hop up out of the sea (0.6 s) and back in
local function hop(player, aimV)
	local function no(why) fx(player, "result", "hop refused: " .. why) end
	if KitManager:getKitName(player) ~= KIT then return end
	if player:GetAttribute("InRound") ~= true or player:GetAttribute("RoundFrozen") then return no("not in round / frozen") end
	local char = player.Character
	local root, hum = alive(player, char)
	if not root or active[player] or frozen(char) or player:GetAttribute("Drowning") == true then return no("busy/dead/frozen/drowning") end
	if now() - (hopAt[player] or -99) < CFG.HOP_GAP then return no("gap") end
	if not inWater(root) then return no(string.format("not in water y=%.1f", root.Position.Y)) end
	if (tonumber(player:GetAttribute("WaterMeter")) or 0) <= 0 then return no("no meter") end
	hopAt[player] = now()
	local aim = unitFlat(typeof(aimV) == "Vector3" and aimV or Vector3.new(), nil) or aimFor(player, root, hum)
	local wl = waterLine()
	local p0 = root.Position
	local fwd = CFG.HOP_FWD
	local rp = rayParams(char)
	for _, y in ipairs({ p0.Y, wl + CFG.HOP_UP * 0.6 }) do
		local ok, hit = pcall(function() return Workspace:Raycast(Vector3.new(p0.X, y, p0.Z), aim * (fwd + 5), rp) end)
		if ok and hit then fwd = math.max(0, math.min(fwd, hit.Distance - 5)) end
	end
	local path = buildPath({ p0, p0:Lerp(p0 + aim * fwd, 0.45) + Vector3.new(0, (wl - p0.Y) + CFG.HOP_UP, 0), p0 + aim * fwd + Vector3.new(0, (wl - p0.Y) + CFG.HOP_UP * 0.55, 0) }, 10)
	local clearH, blkH = pathClear(path, obstacles())
	if not clearH then return no("blocked by " .. (blkH and blkH.part:GetFullName() or "?")) end
	local r = grab(player, char, root, hum, "hop")
	task.spawn(function()
		local okH, err = pcall(function()
			table.insert(r.tracks, playAnim(hum, ANIM.hop, 0.06, 0.7 / CFG.HOP_T))
			burst(Vector3.new(p0.X, wl + 0.2, p0.Z), 24, 34, 25, true, 0.6, 0.8)
			ring(CFrame.new(Vector3.new(p0.X, wl + 0.2, p0.Z)), 3, 12, 0.4, FOAM, 0.3)
			splashSound(root, 0.5, 1.25)
			fx(player, "hop")
			fly(r, path, CFG.HOP_T, function(u) return u end, function(u, p, prev)
				local v = p - prev
				local pitch = v.Magnitude > 0.01 and math.atan2(v.Y, flat(v).Magnitude) or 0
				return upright(aim) * CFrame.Angles(math.clamp(pitch, -1.2, 1.2) * 0.5, 0, 0)
			end)
		end)
		if not okH then warn("[SwimmerDash] hop: " .. tostring(err)) end
		fx(player, "result", "hop " .. (okH and "ok" or ("err=" .. tostring(err))) .. " stop=" .. tostring(r.stopped))
		if active[player] == r then
			stop(player, "done")
			pcall(function() root.AssemblyLinearVelocity = aim * 18 + Vector3.new(0, -20, 0) end)
		end
	end)
	return r
end
Dash.hop = hop

if abilityRemote then
	abilityRemote.OnServerEvent:Connect(function(player)
		if not AntiCheat:isSane(player) then return end
		if KitManager:getKitName(player) ~= KIT then return end
		if not AntiCheat:rateLimit(player, "SwimmerDash", 8, 1) then return end
		local ok, err = pcall(press, player)
		if not ok then warn("[SwimmerDash] " .. tostring(err)) end
	end)
end
dashEvent.OnServerEvent:Connect(function(player, what, v)
	if what == "aim" then
		if not AntiCheat:rateLimit(player, "SwimmerAim", 30, 1) then return end
		if typeof(v) == "Vector3" and v.Magnitude > 0.01 and v.Magnitude < 2 then aimOf[player] = { v = v, t = now() } end
	elseif what == "hop" then
		if not AntiCheat:rateLimit(player, "SwimmerHop", 6, 1) then return end
		if typeof(v) == "Vector3" and v.Magnitude > 0.01 and v.Magnitude < 2 then aimOf[player] = { v = v, t = now() } end
		local ok, err = pcall(hop, player, (typeof(v) == "Vector3" and v.Magnitude > 0.01 and v.Magnitude < 2) and v or nil) -- (Tab, Oct 31 sweep) only a sane aim reaches hop (NaN/inf fell through)
		if not ok then warn("[SwimmerDash] hop: " .. tostring(err)) end
	end
end)

-- ===== resets =====
local function hook(player)
	player:GetAttributeChangedSignal("InRound"):Connect(function()
		if player:GetAttribute("InRound") ~= true then
			stop(player, "round over")
			local had = (readyAt[player] or 0) > now()
			readyAt[player] = nil
			if had and KitManager:getKitName(player) == KIT then sendCooldown(player, 0.05) end
		end
	end)
	player:GetAttributeChangedSignal("CurrentKit"):Connect(function() stop(player, "morph") end)
	player:GetAttributeChangedSignal("Drowning"):Connect(function() if player:GetAttribute("Drowning") == true then stop(player, "drowning") end end)
	player.CharacterRemoving:Connect(function() stop(player, "respawn") end)
end
Players.PlayerAdded:Connect(hook)
for _, pl in ipairs(Players:GetPlayers()) do hook(pl) end
Players.PlayerRemoving:Connect(function(player)
	stop(player, "left")
	readyAt[player], aimOf[player], hopAt[player] = nil, nil, nil
end)
-- a dead body or one taken out of the round mid-flight lets go at once (the flight loop checks every frame too)
RunService.Heartbeat:Connect(function()
	if next(active) == nil then return end
	for player, r in pairs(active) do
		if not still(r) then stop(player, "gone:" .. tostring(r.why)) end
	end
end)
print("[SwimmerDashServer] Ready")
````

## s0264-part-1

Path: `ServerScriptService/TemporalStasisServer.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `0b883bda3cabb8ed1b6e599736f00bfdcfaafc3ea469ba6436798b542c23c0a1`.

````lua
-- v407 (Tab, Oct 22; the owner's 3:32 PM "Poke" directive): the relic stays on his spine until his hand reaches it (Config.UNHOLSTER_AT
-- 0.25 s) and leaves with the hand; the 25 s cooldown starts when the stasis ends (7.75 s) - the Q square / BLESSING button shows
-- ACTIVE through the windup + the 7 s freeze, then counts 25 -> 0 (a 32 s cycle between casts).
-- TemporalStasisServer (Tab, SOP Test v391 candidate, Oct 22 2026): CHRONOS's Q blessing "TEMPORAL STASIS" v2, server side.
-- v405 (Tab, Oct 22, hourglass polish): the windup is 0.75 s (Config.CAST_TIME) and the cooldown message is silent (no alarm beeps).
-- v400 SKY HOURGLASS (Tab, Oct 22; the owner 11:05 AM + his "Poke" directive): the windup is now 0.8 s (Config.CAST_TIME): his hourglass
-- relic leaves his spine (hidden here, replicated; every client flies its own giant copy from the server clock), launches 28 studs up
-- while growing to 14 studs (0.0-0.6 s), flips 180 degrees (0.6-0.8 s), and time freezes the moment the flip lands. The relic is back on
-- his spine the instant the freeze ends - and also on a dropped windup, death, leaving, a morph or the round ending (a sweep below
-- makes sure nothing leaves it hidden). Shields never blocked the freeze (getTargets is unfiltered); now a frozen fighter's active
-- shield also doesn't decay while time is stopped (a raised Shield's meter is paused, a timed shield's clock is held).
-- the owner's spec (Oct 21, 11:15 PM) replaces the v390 dial. Server-authoritative: the client only says "begin"; this script runs the
-- windup clock, who is frozen, the freeze itself, its end and the cooldown. Numbers + state machine: ReplicatedStorage.TemporalStasisConfig.
--   * Windup 0.6 s: he can't walk or jump (CombatUtil "chronos_cast"); his own client lifts him 6 studs (AlignPosition) and the
--     Animate plays the finger-snap. Clients get "cast" (muffled ticking, sparks).
--   * The snap: GLOBAL. Every other fighter in the round (players AND bots, Tank included, shields don't block a time stop) is frozen
--     for 4.5 s: HumanoidRootPart anchored and held exactly where it was (re-asserted every frame, so another item's freeze ending
--     can't unanchor them early), WalkSpeed 0 + no jump (CombatUtil "chronos_stasis"), items refused (ItemHandler reads
--     SOPTimeStopUntil, the Clock Bomb's flag), blessings refused (KitAbilityHandler reads ChronosStasis), bots' animations paused
--     here with AnimationTrack:AdjustSpeed(0) (each player's own client pauses theirs - the client owns its Animator).
--   * Rising water: RoundSystem (locked) moves the water by its own clock and has no pause hook, so the water itself keeps rising.
--     What this script guarantees instead: a frozen body is never left under the kill line - if the water reaches it, the
--     anchored body rides on top of it (WATER_CLEARANCE studs above), so nobody drowns while they can't move.
--   * Projectiles: every item projectile in flight that isn't his stops in the air (ItemHandler's own flight table, read through
--     _G.SOPItemHandler: its flight clock is held) and flies on from the same spot when time resumes. His keep flying.
--   * His hits on frozen people are stored, not lost: knockbacks that try to land on a frozen body are caught and land all at
--     once when time resumes (capped), with the kill credit his.
--   * Chronos keeps full movement, items and attacks during the 4.5 s.
--   * At 4.5 s: roots unanchored, the velocity they had is given back (+ stored hits), animations resume, clients get "thaw"
--     (saturation back, glass shatter). Cooldown 25 s from the snap.
--   * Always unfreezes: Chronos dying, leaving, morphing, being reset or the round ending mid-freeze releases everyone at once;
--     a frozen body that dies or leaves is let go; a watchdog ends any stasis that outlives its clock.
-- v395 (Tab, Oct 22 2026; the owner 8:31 AM: "Pause water too yes ALSO whenever the freeze occurs only Chronos can move"):
--   * WATER PAUSED: Workspace.SOPTimeStoppedUntil (server time) is set for the freeze; RoundSystem's round clock (timer, water
--     rise, draw countdown) stands still while it is in the future and carries on from the same spot after (self-expiring).
--   * ONLY CHRONOS MOVES: SOPWorldClock.stop() holds every world timer that uses it (item fuses / effect lifetimes / step loops
--     in ItemHandler, ItemsV2, Lab items, Meter items, AbilityFX, Infinity, KitAbilityHandler); every loose physics part in the
--     arena (props, thrown items, debris, skeletons) is anchored where it is and gets its velocity back at the thaw; scripted
--     effect parts outside the arena are held at their spot. Whatever Chronos starts during his freeze runs normally.
--   * KILL CREDIT: while time is stopped nobody frozen can be recorded as anyone's last hitter (KnockTag:tag from a frozen
--     player / bot / their items is dropped), so a frozen bot never gets "knocked off by" credit. His stored hits still land
--     at the thaw with the credit his. Hits from before the freeze keep the owner's last-hitter rule (Oct 13) as they were.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")

local Config = require(RS:WaitForChild("TemporalStasisConfig", 10))
local KitManager = require(SSS:WaitForChild("KitManager", 10))
local CombatUtil = require(SSS:WaitForChild("CombatUtil", 10))
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local KnockTag = nil
pcall(function() KnockTag = require(SSS:WaitForChild("KnockTag", 5)) end)
local WorldClock = nil -- v395
pcall(function() WorldClock = require(SSS:WaitForChild("SOPWorldClock", 5)) end)

local KIT = Config.KIT
local abilityRemote = RS:WaitForChild("UseKitAbility", 30) -- made by KitAbilityHandler; we only send it cooldown messages
local remote = RS:FindFirstChild("TemporalStasis")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "TemporalStasis"
	remote.Parent = RS
end
local fxRemote = RS:FindFirstChild("TemporalStasisFX")
if not fxRemote then
	fxRemote = Instance.new("RemoteEvent")
	fxRemote.Name = "TemporalStasisFX"
	fxRemote.Parent = RS
end

local data = {} -- [Player] = { st, char, root, hum, conns }
local session = nil -- the running stasis (one at a time): { caster, char, endT, frozen = { [Model] = f }, proj = { [flight] = heldT }, conns }
local function now() return os.clock() end
local function serverNow() return Workspace:GetServerTimeNow() end

-- v400: the hourglass relic off / back on his spine (Transparency, replicated; the weld never moves, so it can't be lost)
local relicHidden = setmetatable({}, { __mode = "k" }) -- [character] = { [part] = its own Transparency }
local function relicParts(char)
	local t = {}
	for _, n in ipairs(Config.RELIC or {}) do
		local p = char and char:FindFirstChild(n, true)
		if p and p:IsA("BasePart") then table.insert(t, p) end
	end
	return t
end
local function holster(char, away)
	if typeof(char) ~= "Instance" then return end
	if away then
		if relicHidden[char] then return end
		local saved = {}
		for _, p in ipairs(relicParts(char)) do saved[p] = p.Transparency p.Transparency = 1 end
		relicHidden[char] = saved
		pcall(function() char:SetAttribute("SkyHourglass", serverNow()) end)
	else
		local saved = relicHidden[char]
		relicHidden[char] = nil
		if saved then for p, tr in pairs(saved) do pcall(function() if p.Parent then p.Transparency = tr end end) end end
		pcall(function() if char.Parent then char:SetAttribute("SkyHourglass", nil) end end)
	end
end
local function get(player)
	local d = data[player]
	if not d then d = { st = Config.newState(), conns = {} } data[player] = d end
	return d
end
local function charParts(player)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	return char, root, hum
end
local function eligible(player)
	if not player:GetAttribute("InRound") or player:GetAttribute("RoundFrozen") then return false end
	if KitManager:getKitName(player) ~= KIT then return false end
	local char, root, hum = charParts(player)
	if not (char and root and hum and hum.Health > 0) then return false end
	if (char:GetAttribute("SOPTimeStopUntil") or 0) > now() then return false end -- frozen in time himself (a Clock Bomb / another Chronos)
	if type(char:GetAttribute("ChronosStasis")) == "number" then return false end
	return true
end
-- msg: a string = a fail toast on the Q square; true = silent (no toast, and SOPKitSoundFeel skips its cast sound)
-- v407: label = a word the Q square / BLESSING button shows instead of the countdown (full overlay), e.g. "ACTIVE" while the cast runs
local function sendCooldown(player, seconds, msg, label)
	if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, seconds, msg, label) end) end
end
local function itemHandler()
	local ih = rawget(_G, "SOPItemHandler")
	if type(ih) == "table" then return ih end
	return nil
end
-- the rising water's kill line (RoundSystem keeps Arena.WaterController.KillPlane at its drown line while it rises)
local kpMin = math.huge
local function killPlaneY()
	local arena = Workspace:FindFirstChild("Arena")
	local wc = arena and arena:FindFirstChild("WaterController")
	local kp = wc and wc:FindFirstChild("KillPlane")
	if kp and kp:IsA("BasePart") then return kp.Position.Y end
	return nil
end
do local y = killPlaneY() if y then kpMin = y end end

-- ===== freeze / release one body =====
local function shaded(model) return (model:GetAttribute("SOPShadeUntil") or 0) > now() end
local function release(model, f, quiet, caster)
	if not f or f.done then return end
	f.done = true
	if session and session.frozen[model] == f then session.frozen[model] = nil end
	for _, c in ipairs(f.conns) do pcall(function() c:Disconnect() end) end
	f.conns = {}
	pcall(function()
		if f.hum and f.hum.Parent then CombatUtil.clearMod(f.hum, "chronos_stasis") end
		if model.Parent then
			if (model:GetAttribute("SOPTimeStopUntil") or 0) <= f.untilT + 0.05 then model:SetAttribute("SOPTimeStopUntil", nil) end
			model:SetAttribute("ChronosStasis", nil)
		end
	end)
	for tr, sp in pairs(f.tracks) do pcall(function() if tr.IsPlaying then tr:AdjustSpeed(sp) end end) end
	f.tracks = {}
	pcall(function()
		local root, hum = f.root, f.hum
		if not (root and root.Parent) then return end
		-- someone else's freeze still running (a Clock Bomb, a Freeze Ray) keeps the root anchored; theirs lets it go
		local ih = itemHandler()
		local held = (model:GetAttribute("SOPTimeStopUntil") or 0) > now()
			or (ih and type(ih.stopped) == "table" and ih.stopped[model] ~= nil)
			or (hum and CombatUtil.hasMod(hum, "freeze"))
		if not held then
			root.Anchored = false
			root.AssemblyLinearVelocity = f.v -- time resumes: they carry on exactly as they were moving
			local x, y, z, m = Config.thawHit(f.hits)
			if m > 1 and not quiet then -- his hits land now
				local bv = Instance.new("BodyVelocity")
				bv.Name = "SOPStasisThawHit"
				bv.Velocity = Vector3.new(x, y, z)
				bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
				bv.P = 3000
				bv.Parent = root
				Debris:AddItem(bv, 0.35)
				if KnockTag and caster then pcall(function() KnockTag:tag(model, caster) end) end
			end
		end
	end)
end

local function freezeOne(s, e)
	local model, root, hum = e.model, e.root, e.hum
	if model == s.char or s.frozen[model] then return false end
	local v = Vector3.zero
	pcall(function() v = root.AssemblyLinearVelocity end)
	local f = { model = model, root = root, hum = hum, isBot = e.isBot, cf = root.CFrame, v = v, untilT = s.endT, hits = {}, tracks = {}, conns = {} }
	s.frozen[model] = f
	root.Anchored = true
	if not shaded(model) then CombatUtil.setMod(hum, "chronos_stasis", { freeze = true, noJump = true }) end -- cleared on release
	model:SetAttribute("SOPTimeStopUntil", math.max(model:GetAttribute("SOPTimeStopUntil") or 0, s.endT))
	model:SetAttribute("ChronosStasis", s.endServer) -- clients: paused animations; KitAbilityHandler: no blessing
	-- a knockback that tries to land on a frozen body is stored and lands when time resumes
	table.insert(f.conns, root.ChildAdded:Connect(function(c)
		if f.done then return end
		if c:IsA("BodyVelocity") or c:IsA("LinearVelocity") then
			task.defer(function()
				if f.done or not c.Parent then return end
				local vel = nil
				pcall(function() vel = c:IsA("BodyVelocity") and c.Velocity or c.VectorVelocity end)
				if typeof(vel) == "Vector3" then table.insert(f.hits, vel) end
				pcall(function() c:Destroy() end)
			end)
		end
	end))
	table.insert(f.conns, hum.Died:Connect(function() release(model, f, true) end))
	table.insert(f.conns, model.AncestryChanged:Connect(function(_, parent) if parent == nil then release(model, f, true) end end))
	return true
end

-- ===== v395: only Chronos moves (the world around the fighters) =====
local SKIP_TOP = { Camera = true, Terrain = true, LobbyHub = true, LeaderboardHub = true, SOPAmbience = true }
local function topOf(inst) -- the child of Workspace this part lives under
	local t = inst
	while t.Parent and t.Parent ~= Workspace do t = t.Parent end
	return t
end
local function inTool(inst)
	local a = inst.Parent
	while a and a ~= Workspace do if a:IsA("Tool") then return true end a = a.Parent end
	return false
end
local function playerBody(inst) -- inside a player's character (any player: the frozen ones are held above, lobby ones are free)
	local m = inst:FindFirstAncestorWhichIsA("Model")
	while m do
		if Players:GetPlayerFromCharacter(m) then return true end
		m = m.Parent and m.Parent:FindFirstAncestorWhichIsA("Model")
	end
	return false
end
local function frozenBody(s, inst)
	for model in pairs(s.frozen) do if inst:IsDescendantOf(model) then return true end end
	return false
end
local function holdWorld(s)
	s.world = {} -- [BasePart] = { cf, anchored = we anchored it, v, w }
	s.worldN, s.worldA = 0, 0
	for _, d in ipairs(Workspace:GetDescendants()) do
		if d:IsA("BasePart") and not d:IsA("Terrain") and not SKIP_TOP[topOf(d).Name] and not d:IsDescendantOf(s.char)
			and not inTool(d) and not playerBody(d) and not frozenBody(s, d) then
			local inArena = d:IsDescendantOf(Workspace:FindFirstChild("Arena") or Workspace.Terrain)
			if not d.Anchored then
				local v, w = Vector3.zero, Vector3.zero
				pcall(function() v, w = d.AssemblyLinearVelocity, d.AssemblyAngularVelocity end)
				s.world[d] = { cf = d.CFrame, anchored = true, v = v, w = w }
				s.worldN += 1 s.worldA += 1
			elseif not inArena then -- the arena itself (pillars, the water) is left to its own scripts; effect parts are held
				s.world[d] = { cf = d.CFrame, anchored = false }
				s.worldN += 1
			end
		end
	end
	for d, h in pairs(s.world) do
		if h.anchored then pcall(function() d.Anchored = true end) end
		-- a script moving it by CFrame is put straight back (same frame)
		h.conn = d:GetPropertyChangedSignal("CFrame"):Connect(function()
			if session == s and d.Parent and (d.CFrame.Position - h.cf.Position).Magnitude > 0.01 then d.CFrame = h.cf end
		end)
	end
end
local function stepWorld(s)
	if not s.world then return end
	for d, h in pairs(s.world) do
		if not d.Parent then
			if h.conn then h.conn:Disconnect() end
			s.world[d] = nil
		else
			if h.anchored and not d.Anchored then d.Anchored = true end
			if (d.CFrame.Position - h.cf.Position).Magnitude > 0.01 then d.CFrame = h.cf end
		end
	end
end
local function releaseWorld(s)
	local w = s.world
	s.world = nil
	if not w then return end
	for d, h in pairs(w) do
		pcall(function()
			if h.conn then h.conn:Disconnect() end
			if d.Parent and h.anchored and d.Anchored then
				d.Anchored = false
				d.AssemblyLinearVelocity = h.v -- carries on exactly as it was moving
				d.AssemblyAngularVelocity = h.w
			end
		end)
	end
end
-- nobody frozen can be anyone's last hitter while time is stopped
local function frozenKnocker(s, knocker)
	if typeof(knocker) ~= "Instance" then return false end
	local m = knocker:IsA("Player") and knocker.Character or knocker
	if not m then return false end
	if s.frozen[m] then return true end
	return m:IsA("Model") and type(m:GetAttribute("ChronosStasis")) == "number"
end
if KnockTag and type(KnockTag.tag) == "function" and not KnockTag.v395Guard then
	local tag0 = KnockTag.tag
	KnockTag.v395Guard = true
	KnockTag.tag = function(self, targetModel, knocker, ...)
		local s = session
		if s and frozenKnocker(s, knocker) then return end
		return tag0(self, targetModel, knocker, ...)
	end
end

-- v400 (Poke directive 5): a frozen fighter's active shield doesn't decay while time is stopped
local shieldEnds = setmetatable({}, { __mode = "k" }) -- [ForceField] = os.clock() its timed shield runs out
if type(CombatUtil.addShield) == "function" and not CombatUtil.v400Hold then
	local add0 = CombatUtil.addShield
	CombatUtil.v400Hold = true
	CombatUtil.addShield = function(model, duration, ...)
		local ff = add0(model, duration, ...)
		if typeof(ff) == "Instance" then shieldEnds[ff] = now() + (tonumber(duration) or 0) end
		return ff
	end
end
local function holdShields(s)
	s.shields = {}
	local api = rawget(_G, "SOPMeterItem")
	for model in pairs(s.frozen) do
		if api and type(api.setPaused) == "function" and model:GetAttribute("SOPShieldUp") == true then
			for _, tool in ipairs(model:GetChildren()) do
				if tool:IsA("Tool") and tool:GetAttribute("ItemId") == "Shield" then
					pcall(api.setPaused, tool, true) -- a raised Shield: its meter holds where it is
					table.insert(s.shields, { tool = tool })
				end
			end
		end
		local ff = model:FindFirstChild(CombatUtil.SHIELD_NAME)
		local tok = CombatUtil._shieldTok
		if ff and type(tok) == "table" and tok[ff] and ff:GetAttribute("SOPShieldTimed") and shieldEnds[ff] then
			local left = shieldEnds[ff] - now()
			if left > 0.05 then
				tok[ff] = {} -- its pending run-out does nothing now; re-armed with the same seconds left when time resumes
				table.insert(s.shields, { ff = ff, model = model, left = left })
			end
		end
	end
end
local function releaseShields(s)
	local api = rawget(_G, "SOPMeterItem")
	for _, h in ipairs(s.shields or {}) do
		pcall(function()
			if h.tool then
				if api and h.tool.Parent then api.setPaused(h.tool, false) end
			elseif h.ff and h.ff.Parent and h.model.Parent then
				CombatUtil.addShield(h.model, h.left)
			end
		end)
	end
	s.shields = nil
end

-- ===== the stasis =====
local function endSession(why)
	local s = session
	if not s then return end
	session = nil
	local list = {}
	for model, f in pairs(s.frozen) do
		table.insert(list, model)
		release(model, f, why ~= "time", s.caster)
	end
	for _, c in ipairs(s.conns) do pcall(function() c:Disconnect() end) end
	pcall(releaseWorld, s) -- v395: loose parts carry on, held effect parts are let go
	pcall(releaseShields, s) -- v400: shields run on from where they were
	pcall(holster, s.char, false) -- v400: the relic is back on his spine (the giant one shatters on every screen)
	pcall(function() if WorldClock then WorldClock.resume() end end) -- v395: world timers run again (from where they were)
	pcall(function() -- v395: the round clock / water carry on
		if Workspace:GetAttribute("SOPTimeStoppedUntil") == s.endServer then Workspace:SetAttribute("SOPTimeStoppedUntil", nil) end
	end)
	s.proj = nil -- held projectiles fly on from where they stopped (their clock was held, not reset)
	if s.char and s.char.Parent then pcall(function() s.char:SetAttribute("StasisActive", nil) end) end
	pcall(function() fxRemote:FireAllClients("thaw", s.char, list, why) end)
	if s.caster then
		local d = data[s.caster]
		if d and d.st.phase == "stasis" then d.st:cancel(now()) end
		-- v407: the 25 s cooldown starts now, when the stasis ends (the glass shatters, the relic is back on his spine)
		if d and d.st.phase ~= "casting" then sendCooldown(s.caster, math.max(0.05, d.st:remaining(now())), true) end
	end
end

local function startSession(player, char, root)
	if session then endSession("replaced") end
	local s = { caster = player, char = char, endT = now() + Config.DURATION, endServer = serverNow() + Config.DURATION,
		frozen = {}, proj = setmetatable({}, { __mode = "k" }), conns = {} }
	session = s
	local caught = {}
	for _, e in ipairs(CombatUtil.getTargets(char)) do
		local ok, did = pcall(freezeOne, s, e)
		if ok and did then table.insert(caught, e.model) elseif not ok then warn("[TemporalStasis] freeze failed: " .. tostring(did)) end
	end
	-- v395: the water and round clock stop, world timers stop, the world around them holds still
	pcall(function() Workspace:SetAttribute("SOPTimeStoppedUntil", s.endServer) end)
	pcall(function() if WorldClock then WorldClock.stop(Config.DURATION) end end)
	do local okW, errW = pcall(holdWorld, s) if not okW then warn("[TemporalStasis] world hold: " .. tostring(errW)) end end
	do local okS, errS = pcall(holdShields, s) if not okS then warn("[TemporalStasis] shield hold: " .. tostring(errS)) end end -- v400
	-- Chronos dies / is removed mid-freeze: everyone is released at once
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then table.insert(s.conns, hum.Died:Connect(function() if session == s then endSession("died") end end)) end
	table.insert(s.conns, char.AncestryChanged:Connect(function(_, parent) if parent == nil and session == s then endSession("removed") end end))
	char:SetAttribute("StasisFire", serverNow()) -- Animate: the snap's follow-through
	char:SetAttribute("StasisActive", s.endServer) -- clients: he keeps his colour + glow while the world is grey
	fxRemote:FireAllClients("stasis", char, root.Position, serverNow(), Config.DURATION, caught)
	-- v405: silent (true): SOPKitSoundFeel's Chronos cue set (a low Beep every 0.5 s for 4 s + Warps) was the "siren/alarm" on the
	-- caster's screen; the sky hourglass now carries every sound of the cast.
	-- v407: the button shows ACTIVE for the 7 s freeze; the 25 s cooldown is sent when the stasis ends (endSession)
	sendCooldown(player, Config.DURATION, true, "ACTIVE")
	return s
end

-- ===== the windup =====
local function clearCast(d)
	for _, c in ipairs(d.conns) do pcall(function() c:Disconnect() end) end
	d.conns = {}
	if d.hum and d.hum.Parent then pcall(CombatUtil.clearMod, d.hum, "chronos_cast") end
	if d.char and d.char.Parent then pcall(function() d.char:SetAttribute("StasisCast", nil) end) end
	d.char, d.root, d.hum = nil, nil, nil
end

local cancel -- forward
local function startCast(player, d)
	local char, root, hum = charParts(player)
	d.char, d.root, d.hum = char, root, hum
	CombatUtil.setMod(hum, "chronos_cast", { freeze = true, noJump = true }) -- cleared on the snap (no duration)
	char:SetAttribute("StasisCast", serverNow()) -- Animate: the snap animation from this clock; his client: the levitation
	-- v407: the relic stays on his spine until his hand reaches it (0.25 s), then leaves with the hand (every client launches its giant
	-- copy from the hand at the same moment); a windup dropped before then never hid it
	local castAt = d.st.castStart
	task.delay(Config.UNHOLSTER_AT or 0, function()
		if d.char == char and d.st.phase == "casting" and d.st.castStart == castAt and char.Parent then pcall(holster, char, true) end
	end)
	table.insert(d.conns, hum.Died:Connect(function() cancel(player, "died") end))
	table.insert(d.conns, char.AncestryChanged:Connect(function(_, parent) if parent == nil then cancel(player, "removed") end end))
	fxRemote:FireAllClients("cast", char, serverNow(), Config.CAST_TIME)
	sendCooldown(player, Config.CAST_TIME + Config.DURATION, true, "ACTIVE") -- v407: ACTIVE through the windup + the freeze
end

-- death / leaving / morph / round end: a windup is dropped (no cooldown), a running stasis ends at once
function cancel(player, why)
	local d = data[player]
	if not d then return end
	local char = d.char
	local was = d.st:cancel(now()) -- v407: a stasis cut short starts its 25 s cooldown now
	clearCast(d)
	if was == "cast" and char then
		pcall(holster, char, false) -- v400: a dropped windup puts the relic straight back
		pcall(function() fxRemote:FireAllClients("cancel", char) end)
		sendCooldown(player, 0.2, true)
	end
	if session and session.caster == player then endSession(why or "cancel") end
end

local function fire(player)
	local d = data[player]
	local char, root = d.char, d.root
	clearCast(d)
	if not (char and char.Parent and root and root.Parent) then
		d.st:cancel() pcall(holster, char, false)
		pcall(sendCooldown, player, 0.2, true) -- v575 (Gritz): body gone at the snap -> clear the ACTIVE bar instead of leaving it stuck
		return
	end
	startSession(player, char, root)
end

-- ===== per frame =====
local function holdFrozen(s, t)
	local kpY = killPlaneY()
	local rising = false
	if kpY then
		if kpY < kpMin then kpMin = kpY end
		rising = kpY > kpMin + 0.5 -- the sudden-death water is up (RoundSystem moved its kill line)
	end
	for model, f in pairs(s.frozen) do
		local root = f.root
		if not (root and root.Parent and model.Parent) or not (f.hum and f.hum.Parent and f.hum.Health > 0) then
			release(model, f, true)
		else
			if rising then
				local y = Config.safeY(f.cf.Y, kpY)
				if y > f.cf.Y then f.cf = f.cf + Vector3.new(0, y - f.cf.Y, 0) end
			end
			if not root.Anchored then root.Anchored = true end
			local cur = root.CFrame
			if (cur.Position - f.cf.Position).Magnitude > 0.01 or cur.LookVector:Dot(f.cf.LookVector) < 0.9999 then root.CFrame = f.cf end
			if f.isBot then -- the server owns a bot's Animator: pause its tracks here (players' own clients pause theirs)
				local an = f.hum:FindFirstChildOfClass("Animator")
				if an then
					for _, tr in ipairs(an:GetPlayingAnimationTracks()) do
						if tr.Speed ~= 0 then
							if f.tracks[tr] == nil then f.tracks[tr] = tr.Speed end
							tr:AdjustSpeed(0)
						end
					end
				end
			end
		end
	end
	-- projectiles in flight that aren't his: hold their flight clock
	local ih = itemHandler()
	local act = ih and (ih._active or ih.active)
	if type(act) == "table" and s.proj then
		for _, pr in pairs(act) do
			if type(pr) == "table" and type(pr.t0) == "number" and pr.shooter ~= s.char then
				local held = s.proj[pr]
				if held == nil then held = t - pr.t0 s.proj[pr] = held end
				pr.t0 = t - held
			end
		end
	end
end

RunService.Heartbeat:Connect(function()
	local t = now()
	for player, d in pairs(data) do
		local ok, err = pcall(function()
			if d.st.phase == "casting" then
				if not eligible(player) or not (d.root and d.root.Parent) then
					cancel(player, "ineligible")
				elseif d.st:tick(t) == "fire" then
					fire(player)
				end
			elseif d.st.phase == "stasis" then
				local char, _, hum = charParts(player)
				if session and session.caster == player and not (player:GetAttribute("InRound") and char == session.char and hum and hum.Health > 0) then
					cancel(player, "gone") -- he died, respawned or left the round: release everyone now
				elseif d.st:tick(t) == "release" and session and session.caster == player then endSession("time") end
			end
		end)
		if not ok then warn("[TemporalStasis] " .. tostring(err)) pcall(cancel, player, "error") end
	end
	-- v400: nothing may leave the relic off his spine: a hidden relic with no windup and no running freeze of his goes back now
	for char in pairs(relicHidden) do
		local busy = session ~= nil and session.char == char
		if not busy then for _, d in pairs(data) do if d.char == char and d.st.phase == "casting" then busy = true break end end end
		if not busy then pcall(holster, char, false) end
	end
	local s = session
	if s then
		if t >= s.endT + 0.25 then -- watchdog: never outlives its clock
			endSession("time")
		else
			local ok, err = pcall(holdFrozen, s, t)
			if not ok then warn("[TemporalStasis] hold: " .. tostring(err)) endSession("error")
			else pcall(stepWorld, s) end -- v395
		end
	end
end)

remote.OnServerEvent:Connect(function(player, action)
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "TemporalStasis", 10, 1) then return end
	if action ~= "begin" then return end
	local d = get(player)
	if not eligible(player) then return end
	local ok, why = d.st:begin(now())
	if not ok then
		if why == "cooldown" then sendCooldown(player, d.st:remaining(now()), true) end
		return
	end
	d.st.cooldown = KitManager.effAbilityCooldown(player, KIT, Config.COOLDOWN) -- batch 170: mastery (-2%/10 levels, cap -10%) + swift (-10%) on the 25 s base; the state machine enforces it in tick()/cancel(), endSession sends its remaining()
	startCast(player, d)
end)

-- ===== resets =====
local function hookPlayer(player)
	player:GetAttributeChangedSignal("InRound"):Connect(function()
		if player:GetAttribute("InRound") ~= true then
			cancel(player, "round over")
			local d = data[player]
			if d then
				local had = d.st.readyAt > 0
				d.st:reset()
				if had and KitManager:getKitName(player) == KIT then sendCooldown(player, 0.05, true) end -- v407: ready for the next round
			end
		end
	end)
	player:GetAttributeChangedSignal("RoundFrozen"):Connect(function()
		if player:GetAttribute("RoundFrozen") then cancel(player, "frozen") end
	end)
	player:GetAttributeChangedSignal("CurrentKit"):Connect(function() cancel(player, "morph") end)
	player.CharacterRemoving:Connect(function() cancel(player, "respawn") end)
end
Players.PlayerAdded:Connect(hookPlayer)
for _, pl in ipairs(Players:GetPlayers()) do hookPlayer(pl) end
Players.PlayerRemoving:Connect(function(player)
	cancel(player, "left")
	data[player] = nil
end)
````

## s0265-part-1

Path: `ServerScriptService/TimeTracker.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `38c35e3435e697ddd2f2172c75fdaf106dc12351d0bee6535fc7d6f6f2136b72`.

````lua
local Players = game:GetService("Players")

local function startTracking(player)
	task.spawn(function()
		while player and player.Parent do
			local cur = player:GetAttribute("GameTime") or 0
			player:SetAttribute("GameTime", cur + 1)
			task.wait(1)
		end
	end)
end

for _, player in ipairs(Players:GetPlayers()) do
	startTracking(player)
end
Players.PlayerAdded:Connect(function(player)
	startTracking(player)
end)
````

## s0266-part-1

Path: `ServerScriptService/VisualPolish.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `4f0c6fed25bc6bcba2d2ea35e8fb7b2970bf61ffe5334ca075a5b1124f0d1abd`.

````lua
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local script = script
local enabled = true

-- Save original sky state so we can restore it if the polish is turned off.
local saved = {
	ClockTime = Lighting.ClockTime,
}

local function restore()
	pcall(function()
		Lighting.ClockTime = saved.ClockTime
	end)
end

-- Toggle off (set script.Enabled = false) or call restore via command to undo all dynamic visuals.
local function buildClouds()
	local cloudFolder = Workspace:FindFirstChild("PolishClouds")
	if cloudFolder then cloudFolder:Destroy() end
	cloudFolder = Instance.new("Folder")
	cloudFolder.Name = "PolishClouds"
	cloudFolder.Parent = Workspace

	local cloudData = {
		{pos = Vector3.new(-150, 650, -200), scale = 24},
		{pos = Vector3.new(200, 620, -350), scale = 30},
		{pos = Vector3.new(400, 680, 100), scale = 26},
		{pos = Vector3.new(-400, 600, 300), scale = 32},
		{pos = Vector3.new(100, 710, 500), scale = 28},
		{pos = Vector3.new(-300, 660, -450), scale = 25},
		{pos = Vector3.new(500, 630, -200), scale = 22},
		{pos = Vector3.new(-500, 700, 150), scale = 35},
	}

	for _, data in ipairs(cloudData) do
		local cloud = Instance.new("Model")
		cloud.Name = "Cloud"
		cloud.Parent = cloudFolder
		cloud:PivotTo(CFrame.new(data.pos))

		for i = 1, math.random(4, 6) do
			local part = Instance.new("Part")
			part.Name = "Puff"
			part.Shape = Enum.PartType.Ball
			part.Size = Vector3.new(data.scale, data.scale * 0.45, data.scale) * (0.55 + math.random() * 0.6)
			part.Color = Color3.fromRGB(255, 255, 255)
			part.Material = Enum.Material.SmoothPlastic
			part.Transparency = 0.25
			part.Anchored = true
			part.CanCollide = false
			part.CastShadow = false
			part.CFrame = CFrame.new(data.pos + Vector3.new((i - 3) * data.scale * 0.45, math.sin(i) * 7, (i % 2 == 0 and 1 or -1) * data.scale * 0.3))
			part.Parent = cloud
		end
	end
end

local function animateSky()
	-- REMOVED: used to tween Lighting.ClockTime (auto-changed the game's lighting look).
	-- ClockTime is now fixed at 14 for the clean Bedwars-style look.
end

buildClouds()

local drifting = {}
local cloudFolder = Workspace:FindFirstChild("PolishClouds")
if cloudFolder then
	for _, cloud in ipairs(cloudFolder:GetChildren()) do
		if cloud:IsA("Model") then
			drifting[cloud] = {
				start = cloud:GetPivot().Position,
				speed = Vector3.new((math.random() - 0.5) * 5, 0, (math.random() - 0.5) * 5),
				baseY = cloud:GetPivot().Position.Y,
			}
		end
	end
end

RunService.Heartbeat:Connect(function(dt)
	if not enabled then return end
	for cloud, data in pairs(drifting) do
		if cloud and cloud.Parent then
			local cf = cloud:GetPivot()
			local pos = cf.Position + data.speed * dt
			pos = Vector3.new(pos.X, data.baseY + math.sin(os.clock() * 0.4 + pos.X) * 10, pos.Z)
			cloud:PivotTo(CFrame.new(pos))
		end
	end
end)

animateSky()

script:GetPropertyChangedSignal("Enabled"):Connect(function()
	if not script.Enabled then
		restore()
	end
end)
````

## s0267-part-1

Path: `ServerScriptService/WaterDeath.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `bf161395b9f55eea8ce25b9ddd8f85c06a806b5b428d9e0d39d4e1c2b6fca8ff`.

````lua
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")
local WATER_Y = -1

-- Players only ever die by falling/drowning here, so don't leave them staring
-- at a 3-second ragdoll - send them back to the lobby fast.
Players.RespawnTime = 0.6
local DROWN_TIME = 3 -- flail in the water this long before dying, so the player can process it

local WaterImmune = require(SSS:WaitForChild("WaterImmune", 5))
local CombatUtil = require(SSS:WaitForChild("CombatUtil", 5)) -- v44: one speed system (swim boost + drown hold are modifiers)

-- v45: Phoenix revive (PassiveKits) gets first call on a water kill
local function tryPhoenix(plr)
	local pk = SSS:FindFirstChild("PassiveKits")
	local bf = pk and pk:FindFirstChild("PhoenixRevive")
	if not bf then return false end
	local ok, r = pcall(function() return bf:Invoke(plr) end)
	return ok and r == true
end

-- Set respawn location to lobby for all players
local function setRespawn(player)
	local lobbySpawn = Workspace:FindFirstChild("LobbyHub") and Workspace.LobbyHub:FindFirstChild("LobbySpawn")
	if lobbySpawn then
		player.RespawnLocation = lobbySpawn
	end
end

-- Track each swimmer's underwater speed boost so we can restore it on surfacing
-- (declared BEFORE hookPlayer, which references it)
local underwater = {} -- [player] = originalWalkSpeed
local drowning = {} -- [player] = true while their drowning animation plays
-- v59: forget per-player swim state when a player leaves
game:GetService("Players").PlayerRemoving:Connect(function(p) underwater[p] = nil drowning[p] = nil end)
local BOOST_MULT = 3
-- Swimmers float in a shallow band just under the surface. They can't rise above
-- it (so they can't sit on top of the water to dodge the meter) and can't sink far.
local FLOAT_BAND = 5.5 -- how deep the swim band goes (a bit deeper so they visibly submerge)
local WATER_MARGIN = 2 -- count as "in water" up to this many studs above the line (fixes surface escape)
local DRAIN_TICK = 0.1 -- drain this often (smaller = smoother bar)

-- Only this fighter's frozen time is excluded. Chronos himself keeps normal water rules.
local function timeFrozen(model)
	return type(model:GetAttribute("ChronosStasis")) == "number"
		or (tonumber(model:GetAttribute("SOPTimeStopUntil")) or 0) > os.clock()
end

local function hookPlayer(player)
	setRespawn(player)
	player.CharacterAdded:Connect(function()
		setRespawn(player)
		underwater[player] = nil
		drowning[player] = nil
		player:SetAttribute("Drowning", nil)
	end)
end

-- players already in-game when this script loads
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(hookPlayer, player)
end
Players.PlayerAdded:Connect(hookPlayer)

-- Kill players and bots who touch the water
local lastWarn = -1e9
while true do
	task.wait(DRAIN_TICK)

	local models = {}
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then table.insert(models, player.Character) end
	end
	local botsFolder = Workspace:FindFirstChild("Bots")
	if botsFolder then
		for _, bot in ipairs(botsFolder:GetChildren()) do
			if bot:IsA("Model") then table.insert(models, bot) end
		end
	end

	for _, model in ipairs(models) do
		local okM, errM = pcall(function() -- v68: one body's error can't stop water deaths for everyone (it used to end this loop for good)
		if model and model.Parent then
			local root = model:FindFirstChild("HumanoidRootPart")
			local hum = model:FindFirstChildOfClass("Humanoid")
			if root and hum and hum.Health > 0 then
				local plr = Players:GetPlayerFromCharacter(model)
				-- A held body must not spend its water supply or start a new drown.
				if timeFrozen(model) then return end
				local inWater = root.Position.Y < (WATER_Y + WATER_MARGIN)
				local spared = false

				-- v95: a player who is NOT in the active round (lobby / between rounds) never drowns and never shows
				-- "X drowned!" to everyone: they are quietly put back on the lobby spawn (no death, so no stats / round
				-- change). Round players (InRound) drown exactly as before. Elimination only happens on death or leaving,
				-- so a living player in the water without InRound is never part of the running round.
				if inWater and plr and plr:GetAttribute("InRound") ~= true and not drowning[plr] then
					local lobby = Workspace:FindFirstChild("LobbyHub")
					local spawnPart = lobby and lobby:FindFirstChild("LobbySpawn")
					if spawnPart then
						if underwater[plr] ~= nil then CombatUtil.clearMod(hum, "swim") underwater[plr] = nil end
						root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
						root.CFrame = CFrame.new(spawnPart.CFrame.Position + Vector3.new(0, 3, 0))
						return
					end
				end

				if inWater and plr and WaterImmune:trySurvive(plr, DRAIN_TICK) then
					-- Swimmer with meter: stay alive, swim faster, and stay pinned in a
					-- shallow band so the meter ALWAYS drains and they never sink deep.
					spared = true
					if underwater[plr] == nil then underwater[plr] = true CombatUtil.setMod(hum, "swim", { mult = BOOST_MULT }, nil) end
					local topY = WATER_Y - 2.5
					local botY = WATER_Y - FLOAT_BAND
					local y = root.Position.Y
					if y > topY then
						root.CFrame = CFrame.new(root.Position.X, topY, root.Position.Z)
					elseif y < botY then
						root.CFrame = CFrame.new(root.Position.X, botY, root.Position.Z)
					end
				end

				if inWater and not spared and plr and not drowning[plr] and tryPhoenix(plr) then
					spared = true
				end

				if inWater and not spared then
					if plr then
						-- Drown with a short flailing animation, then respawn quickly.
						if not drowning[plr] then
							local drownState = {active = true}
							drowning[plr] = drownState
							plr:SetAttribute("Drowning", true)
							local roundEvent = RS:FindFirstChild("RoundUIEvent")
							if roundEvent then roundEvent:FireAllClients("WaterDeath", plr.Name .. " drowned!") end
							CombatUtil.setMod(hum, "drown", { freeze = true, noJump = true }, nil)
							pcall(function() -- v68: a failed animation load must not skip the drown timer below (player stuck alive in the water)
							local animator = hum:FindFirstChildOfClass("Animator")
							if animator then
								local isR6 = model:FindFirstChild("Torso") and not model:FindFirstChild("UpperTorso")
								local animId = isR6 and "rbxassetid://180436148" or "rbxassetid://507767968"
								local anim = Instance.new("Animation")
								anim.AnimationId = animId
								local track = animator:LoadAnimation(anim)
								track.Priority = Enum.AnimationPriority.Action
								track.Looped = true
								track:Play(0.1)
								track:AdjustSpeed(0.5)
								drownState.track = track
							end
							end)
							-- One same-body job owns the bob and the remaining drown time. A real rescue
							-- above the surface ends the hold BEFORE it can rewrite the rescued position.
							task.spawn(function()
								local elapsed, lastAt = 0, os.clock()
								local baseY = root.Position.Y
								local wasFrozen = timeFrozen(model)
								local function rescued()
									drownState.active = false
									drowning[plr] = nil
									plr:SetAttribute("Drowning", nil)
									CombatUtil.clearMod(hum, "drown")
									if drownState.track then pcall(function() drownState.track:Stop() end) end
								end
								while drowning[plr] == drownState and drownState.active and plr.Character == model
									and model.Parent and root.Parent and hum.Health > 0 do
									-- The bob is at most 0.5 stud. This clearance cannot be its own bob,
									-- but catches a Warp Pearl (or other valid recovery) onto a pillar.
									if root.Position.Y >= WATER_Y + WATER_MARGIN + 2 then rescued() return end
									local at = os.clock()
									local held = timeFrozen(model)
									if not held and not wasFrozen then elapsed += math.max(0, at - lastAt) end
									lastAt, wasFrozen = at, held
									if not held then
										if elapsed >= DROWN_TIME then
											drownState.active = false
											plr:SetAttribute("Drowning", nil)
											if root.Position.Y < WATER_Y + WATER_MARGIN then hum.Health = 0 else rescued() end
											return
										end
										local bob = math.sin(elapsed * 5) * 0.5
										local tilt = -0.5 + math.sin(elapsed * 4) * 0.25
										root.CFrame = CFrame.new(root.Position.X, baseY + bob, root.Position.Z) * CFrame.Angles(tilt, 0, 0)
									end
									task.wait(0.03)
								end
							end)
						end
					else
						hum.Health = 0  -- bots drown instantly
					end
				end

				if not inWater and plr and underwater[plr] ~= nil then
					CombatUtil.clearMod(hum, "swim")
					underwater[plr] = nil
				end
			end
		end
		end)
		if not okM and os.clock() - lastWarn > 30 then
			lastWarn = os.clock()
			warn("[WaterDeath] v68: tick error (loop keeps running): " .. tostring(errM))
		end
	end
end
````

## s0268-part-1

Path: `ServerScriptService/WaterImmune.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `af02608bc5cbefe602ca7a24c359215ce5caaa6ac64d41928fcf0a2687b51852`.

````lua
-- WaterImmune — shared water-survival meter used by kits like Swimmer.
-- The meter is a per-round pool of SECONDS. While it lasts, the player survives
-- water (both the base water plane and the rising sudden-death water).
-- It does NOT refill mid-round — leaving the water keeps whatever is left.
-- It resets to full only at the start of a new round.

local WaterImmune = {}

WaterImmune.METER_MAX = 5 -- v67 (the owner 3:27 PM Oct 10: 5 s, was 4): seconds of water survival per round
WaterImmune.KITS = { Swimmer = true } -- kits that get the water meter

-- Drain the meter by `dt` seconds. Returns true if the player is spared
-- (they still had meter), false if they've run out and should die.
function WaterImmune:trySurvive(player, dt)
	if not player then return false end
	local remaining = player:GetAttribute("WaterMeter")
	if type(remaining) ~= "number" or remaining <= 0 then
		return false
	end
	player:SetAttribute("WaterMeter", math.max(0, remaining - (dt or 0.3)))
	return true
end

-- Reset the meter for the round based on the player's kit.
function WaterImmune:resetForRound(player, kitName)
	if not player then return end
	if WaterImmune.KITS[kitName] then
		player:SetAttribute("WaterMeter", WaterImmune.METER_MAX)
	else
		player:SetAttribute("WaterMeter", 0)
	end
end

return WaterImmune
````

## s0269-part-1

Path: `ServerScriptService/WaterTerrain.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `575bae4365295bbd6c855418d1269b24a2522a571a613364e3dc0505f08858db`.

````lua
-- WaterTerrain (Tab, SOP Test, Nov 3 2026). the owner 8:59 PM: "the water needs to get fixed bro, it's super ugly and the
-- edges of it is blocky while the other part is water, instead I think we should js use default Roblox water since it's
-- less laggy yk? ALSO the end of the barriers, I think we should have add fog or sum to make it so there's as less water
-- as possible so it's less laggy".
-- LOOKS + PERF ONLY. Nothing here decides who drowns: WaterDeath (sea line) and RoundSystem's drown check (KillPlane /
-- water height) read heights, not terrain, and are untouched. RoundSystem (locked) is not edited.
--  1) The sea: the old terrain ocean was ~4,200 x 4,000 studs and hundreds of studs deep (~29.8 M voxels). At server
--     start it is replaced by plain Roblox terrain water only around the arena: 880 x 880 studs (barriers are 710 x 710),
--     80 studs deep, surface at the same y 0. Clear + refill run in the same frame (no yield), so no script can read the
--     terrain in between. Lighting.Atmosphere fades the far edge into the sky.
--  2) The rise: RoundSystem fills real terrain water in the middle 480 x 480 and used 4 flat water-coloured parts
--     (RisingWaterRing) for the rest, which is the blocky edge. Those parts are made invisible here (they stay, so
--     RoundSystem keeps working exactly as before), and this script fills real terrain water in that band out to 720 x 720
--     (just past the barriers) in the SAME 4-stud steps at the SAME moment, read from the ring parts' height. Cleared to
--     sea level when RoundSystem removes them at round end.
local Workspace = game:GetService("Workspace")
local Terrain = Workspace.Terrain

local CX, CZ = 200, 0
local SEA_Y = 0          -- terrain sea surface (RoundSystem / WaterDeath / WaterFX all assume 0)
local SEA_HALF = 440     -- static sea: 880 x 880 around the arena centre (grid aligned)
local SEA_DEPTH = 80     -- studs of water under the surface (the old pre-rise kill plane sits at -58)
local CORE_HALF = 240    -- RoundSystem's RISE_CORE / 2 (it fills this itself)
local OUT_HALF = 360     -- rise band out to here (barrier walls are 355 from the centre)

-- terrain water look (plain Roblox water, matched to the map's teal sea)
pcall(function()
	Terrain.WaterColor = Color3.fromRGB(12, 120, 140)
	Terrain.WaterTransparency = 0.35
	Terrain.WaterReflectance = 0.06
	Terrain.WaterWaveSize = 0.15
	Terrain.WaterWaveSpeed = 10
end)

do -- 1) the sea, once, atomically
	local ok, err = pcall(function()
		Terrain:Clear()
		Terrain:FillBlock(CFrame.new(CX, SEA_Y - SEA_DEPTH / 2, CZ), Vector3.new(SEA_HALF * 2, SEA_DEPTH, SEA_HALF * 2), Enum.Material.Water)
	end)
	if not ok then warn("[WaterTerrain] sea: " .. tostring(err)) end
	Workspace:SetAttribute("SOPSeaHalf", SEA_HALF)
end

-- 2) the rise band
local band = (OUT_HALF - CORE_HALF)          -- 120
local bandMid = CORE_HALF + band / 2          -- 300
local filledTop = SEA_Y
local function fillSlab(y, mat)
	local cf = function(x, z) return CFrame.new(CX + x, y + 2, CZ + z) end
	Terrain:FillBlock(cf(0, bandMid), Vector3.new(OUT_HALF * 2, 4, band), mat)
	Terrain:FillBlock(cf(0, -bandMid), Vector3.new(OUT_HALF * 2, 4, band), mat)
	Terrain:FillBlock(cf(bandMid, 0), Vector3.new(band, 4, CORE_HALF * 2), mat)
	Terrain:FillBlock(cf(-bandMid, 0), Vector3.new(band, 4, CORE_HALF * 2), mat)
end
local function setBandTop(top)
	top = math.max(SEA_Y, math.floor(top / 4 + 0.5) * 4)
	if top > filledTop then
		local y = filledTop
		while y < top do fillSlab(y, Enum.Material.Water) y += 4 end
		filledTop = top
	elseif top < filledTop then
		local h = filledTop - SEA_Y
		local mid = SEA_Y + h / 2
		Terrain:FillBlock(CFrame.new(CX, mid, CZ + bandMid), Vector3.new(OUT_HALF * 2, h, band), Enum.Material.Air)
		Terrain:FillBlock(CFrame.new(CX, mid, CZ - bandMid), Vector3.new(OUT_HALF * 2, h, band), Enum.Material.Air)
		Terrain:FillBlock(CFrame.new(CX + bandMid, mid, CZ), Vector3.new(band, h, CORE_HALF * 2), Enum.Material.Air)
		Terrain:FillBlock(CFrame.new(CX - bandMid, mid, CZ), Vector3.new(band, h, CORE_HALF * 2), Enum.Material.Air)
		filledTop = SEA_Y
		if top > SEA_Y then setBandTop(top) end
	end
end

local rings = {} -- [part] = true
local pending = false
local function refresh()
	pending = false
	local top = nil
	for p in pairs(rings) do
		if p.Parent then
			local t = p.Position.Y + p.Size.Y / 2
			if not top or t > top then top = t end
		else
			rings[p] = nil
		end
	end
	local ok, err = pcall(setBandTop, top or SEA_Y)
	if not ok then warn("[WaterTerrain] rise: " .. tostring(err)) end
end
local function queue() if not pending then pending = true task.defer(refresh) end end
local function hookRing(p)
	if rings[p] or not p:IsA("BasePart") or p.Name ~= "RisingWaterRing" then return end
	rings[p] = true
	p.Transparency = 1 -- the flat part edge is gone; the real terrain water in the band replaces it
	p.Reflectance = 0
	p:GetPropertyChangedSignal("Transparency"):Connect(function() if p.Transparency ~= 1 then p.Transparency = 1 end end)
	p:GetPropertyChangedSignal("CFrame"):Connect(queue)
	p:GetPropertyChangedSignal("Size"):Connect(queue)
	p.AncestryChanged:Connect(queue)
	queue()
end
local function watch(holder)
	for _, c in ipairs(holder:GetChildren()) do hookRing(c) end
	holder.ChildAdded:Connect(hookRing)
end
watch(Workspace)
local arena = Workspace:FindFirstChild("Arena") or Workspace:WaitForChild("Arena", 30)
if arena then watch(arena) end
````

## s0270-part-1

Path: `ServerScriptService/WebShooterServer.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `28da2d35eba5bc5a5fe6f593d4cfb0ec0b8cba73db977aa463678a8b1038df0a`.

````lua
-- WebShooterServer (Tab, SOP Test v528, Oct 28 2026, task 4e2c3599): WEB SHOOTER's blessing "Web Swing" (replaces v478 "Web Zip").
-- the owner, Oct 27 10:38 PM: "he should swing around with his white webs BUT his webs can snap if he swings too much so set that system
-- and whole stuff up remove the current web slinging system but use some of it too help u set up and revamp a new system, make him look
-- good and be good".
-- Press (Q / Y / the BLESSING button) = THWIP: a white web shoots from his right hand and sticks high above the gap toward the pillar he
-- is aiming at (a 40 degree cone, 26-150 studs); it catches him and he SWINGS for real (a RopeConstraint, simulated on his own client,
-- gravity halved while he hangs on). Press again (or Space) = let go: he is flung toward the pillar he aimed at (the fling is aimed to land
-- him 9 studs inside its top). Past the bottom of the swing it lets go on its own. No pillar in his aim = a free swing straight ahead.
-- Falling below a top = the web goes to the nearest pillar and REELS him up over its edge (the lifesaver).
-- SNAP: every web has a strain meter (shown over his head on his screen): it fills with time on the web (3.2 s), faster when he swings
-- fast, and each extra web before he lands starts 30% fuller (plus whatever the last one had left). At full strain the web SNAPS (the two
-- ends whip back, a puff of torn web, "WEB SNAPPED!") and he drops with the momentum he had; the web needs SNAP_CD s to regrow. Landing
-- resets the chain. Between webs: 0.3 s.
-- Everyone sees the white web (a Beam from his hand to the anchor + a web splat in the air), the swing pose and the snap.
-- Death, round end, a morph, Chronos's freeze, leaving or a respawn drop the web at once. Hooks: UseKitAbility beside KitAbilityHandler
-- (kind "webswing" has no entry there). ROLLBACK: ServerStorage.SOPv528_Removed.WebShooterServer_v527 (the v478 Web Zip).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local KIT = "Web Shooter"
local KitManager = require(SSS:WaitForChild("KitManager", 10))
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local KitAbilities = require(RS:WaitForChild("KitAbilities", 10))
local CombatUtil, KnockTag = nil, nil
pcall(function() CombatUtil = require(SSS:WaitForChild("CombatUtil", 10)) end)
pcall(function() KnockTag = require(SSS:WaitForChild("KnockTag", 5)) end)

local DEF = KitAbilities[KIT] or {}
local CFG = {
	-- v528 WEB SWING (the owner Oct 27: "he should swing around with his white webs BUT his webs can snap if he swings too much")
	SNAP_CD = DEF.cooldown or 6, GAP = 0.3, AIM_FRESH = 1.5, WATER_Y = -1, FEET = 3.0, LAND_INSET = 9,
	CONE = 40, WIDE_CONE = 75, RANGE = 185, MIN_D = 26, -- a target pillar: in a 40 (else 75) degree cone of his aim, 26-185 studs away (v533: 150 -> 185 so the middle pillar reaches the outer ring, 170 away)
	SWING_H = 60, D_FRAC = 0.3, D_MIN = 20, D_MAX = 45, -- the web's anchor: 60 studs up, 30% of the way to the target (20-45 studs ahead)
	FREE_D = 32, FREE_H = 55,                           -- no pillar in his aim: the web sticks 32 ahead / 55 up anyway (a free swing)
	KICK_F = 50, KICK_UP = 40, AIR_KICK = 18,           -- the tug when the web catches (from standing: he leaps off; mid-air: a push)
	ANTI = 0.5,                                         -- while he hangs on the web gravity is halved (the floaty superhero swing)
	FLING_MIN = 45, FLING_MAX = 95, FLY_T = 0.45, FLY_TMAX = 1.2, HANG_MAX = 2.6, VY_MIN = 22, VY_MAX = 140, FREE_FLING_UP = 45,
	STRAIN_BASE = 1 / 4.5, -- v533: one web holds ~4.5 s (was 3.2: a single swing from the middle snapped and dropped him in the sea)
	 STRAIN_SPEED = 1 / 520, CHAIN_STRAIN = 0.3, CARRY_DECAY = 0.25, -- the web gives way at strain 1
	MAX_CHAIN = 6, RESCUE_DROP = 8, RESCUE_R = 175, RESCUE_UP = 26, RESCUE_OUT = 3, WINCH_SPEED = 80, RESCUE_STRAIN = 0.5, AIR_RESCUE_ABOVE = 12,
	SWING_CARRY_T = 1.0, CARRY_SPEED = 95, CARRY_TMIN = 0.55, CARRY_TMAX = 1.4, -- v542: the server finishes every swing/lifesaver along a checked arc (real client: his own physics left him dangling) -- v540: a lifesaver web starts at most half strained
}
local ANIM = { shoot = "rbxassetid://140193165010252", zip = "rbxassetid://133908098274502" } -- v532: the oct28 Web Shooter avatar: shoot = WEB SHOT signature (right THWIP at 0.18 s), zip = his new looping WEB SWING pose (right hand up on the line, body pendulum)
local N11A = (function() local f = game:GetService("ReplicatedStorage"):FindFirstChild("AnimsNov11") return f ~= nil and f:IsA("BoolValue") and f.Value == true end)() -- Nov 11 (Tab, the owner "improve the animations ... everything"): the Blender-keyed blessing animation behind RS.AnimsNov11 (read at server start); false = the old clip, speed and start point exactly
if N11A then ANIM.shoot = "rbxassetid://72406028050243" ANIM.zip = "rbxassetid://88916443414980" end -- shot at x1, swing loop
local SND = { thwip = "rbxassetid://9126229490", splat = "rbxassetid://9113263647", boing = "rbxassetid://2772396665" }
local TEX = { puff = "rbxasset://textures/particles/smoke_main.dds", spark = "rbxasset://textures/particles/sparkles_main.dds" }
local WEB = Color3.fromRGB(250, 250, 255)
local RED = Color3.fromRGB(225, 35, 45)
local BLUE = Color3.fromRGB(40, 90, 230)

local abilityRemote = RS:WaitForChild("UseKitAbility", 30)
local wEvent = RS:FindFirstChild("WebShooterEvent")
if not wEvent then wEvent = Instance.new("RemoteEvent") wEvent.Name = "WebShooterEvent" wEvent.Parent = RS end
local function now() return os.clock() end
local active, readyAt, aimOf = {}, {}, {}
local Web = { active = active, readyAt = readyAt, aimOf = aimOf, CFG = CFG }
_G.SOPWebShooter = Web

local function sendCooldown(player, s, label) if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, s, true, label) end) end end
local function fail(player, msg) if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, 0, msg) end) end end
local function frozen(char) return char and (type(char:GetAttribute("ChronosStasis")) == "number" or (char:GetAttribute("SOPTimeStopUntil") or 0) > now()) end
local function alive(player, char)
	if not char or not char.Parent or player.Character ~= char then return nil end
	local root = char:FindFirstChild("HumanoidRootPart") local hum = char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return nil end
	return root, hum
end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude < 0.05 then return fb end return f.Unit end
local fxFolder = Workspace:FindFirstChild("WebShooterFX")
if not fxFolder then fxFolder = Instance.new("Folder") fxFolder.Name = "WebShooterFX" fxFolder.Parent = Workspace end
local function rayParams(char)
	local ex = { fxFolder }
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex, p.Character) end end
	for _, n in ipairs({ "Bots", "CenterLoot", "AbilityFX", "PhoenixFX", "JudasFX", "NecromancerFX", "SwimmerDashFX", "BerserkerRageFX", "FlashFX" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	for _, m in ipairs(Workspace:GetChildren()) do if m.Name == "Skeleton" then table.insert(ex, m) end end
	if char then table.insert(ex, char) end
	local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Exclude rp.FilterDescendantsInstances = ex rp.IgnoreWater = true
	pcall(function() rp.RespectCanCollide = true end)
	return rp
end
local function pillarOf(inst)
	local arena = Workspace:FindFirstChild("Arena")
	while inst and arena and inst.Parent ~= arena do inst = inst.Parent end
	return (inst and arena and inst.Parent == arena) and inst or nil
end
local function falling(m) return m and (m:GetAttribute("SOPCollapsing") == true or m:GetAttribute("SOPCollapsed") == true) end
-- ===== the water line (WaterDeath -1; RoundSystem's risen line = its KillPlane - 1) =====
local kp, kpLook = nil, 0
local function waterLine()
	if (kp == nil or kp.Parent == nil) and now() >= kpLook then
		kpLook = now() + 2
		local arena = Workspace:FindFirstChild("Arena")
		local wc = arena and arena:FindFirstChild("WaterController")
		kp = wc and wc:FindFirstChild("KillPlane")
	end
	local y = CFG.WATER_Y
	if kp and kp.Parent and kp.Position.Y > 0 then y = math.max(y, kp.Position.Y - 1) end
	return y
end

-- ===== pillars =====
local function pillarTop(m)
	local t = m:FindFirstChild("capital_geom")
	if t and t:IsA("BasePart") then return t end
	local by = -math.huge
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") and d.Position.Y > by then t, by = d, d.Position.Y end
	end
	return t
end
local function pillarFalling(m) return m ~= nil and (m:GetAttribute("SOPCollapsing") == true or m:GetAttribute("SOPCollapsed") == true) end
local function pillars()
	local out = {}
	local arena = Workspace:FindFirstChild("Arena")
	if not arena then return out end
	for _, m in ipairs(arena:GetChildren()) do
		if m:IsA("Model") and m.Name ~= "WaterController" then
			local top = pillarTop(m)
			if top and top.Size.X > 20 and top.Size.Z > 20 then table.insert(out, { model = m, top = top }) end
		end
	end
	return out
end
-- ===== look =====
local function anchored(name, size, cf, color, transp, shape, mat)
	local p = Instance.new("Part") p.Name = name p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false
	p.Size = size p.CFrame = cf p.Color = color p.Material = mat or Enum.Material.SmoothPlastic p.Transparency = transp or 0
	if shape then p.Shape = shape end
	p.Parent = fxFolder
	return p
end
local function soundAt(parent, id, vol, pitch)
	local s = Instance.new("Sound") s.SoundId = id s.Volume = vol or 0.6 s.PlaybackSpeed = pitch or 1 s.RollOffMaxDistance = 120 s.RollOffMinDistance = 10
	s.Parent = parent s:Play() Debris:AddItem(s, 4)
end
local function puff(pos, n, speed, color)
	local a = anchored("WebPuff", Vector3.new(1, 1, 1), CFrame.new(pos), WEB, 1)
	local e = Instance.new("ParticleEmitter") e.Texture = TEX.puff e.Color = ColorSequence.new(color or WEB) e.LightEmission = 0.2
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 3.2) })
	e.Transparency = NumberSequence.new(0.1, 1) e.Lifetime = NumberRange.new(0.35, 0.6) e.Speed = NumberRange.new(speed * 0.4, speed)
	e.SpreadAngle = Vector2.new(180, 180) e.Rate = 0 e.Drag = 4 e.Parent = a e:Emit(n)
	Debris:AddItem(a, 0.8)
end
-- the strand: a thick white cord with a thin bright core, from a to b
local function setStrand(st, a, b)
	local len = (b - a).Magnitude
	if len < 0.05 then return end
	local cf = CFrame.lookAt(a, b) * CFrame.new(0, 0, -len / 2)
	st.cord.Size = Vector3.new(0.32, 0.32, len) st.cord.CFrame = cf
	st.glow.Size = Vector3.new(0.75, 0.75, len) st.glow.CFrame = cf
end
local function newStrand()
	local st = {}
	st.cord = anchored("WebStrand", Vector3.new(0.32, 0.32, 1), CFrame.new(), WEB, 0, nil, Enum.Material.Neon)
	st.glow = anchored("WebStrandGlow", Vector3.new(0.75, 0.75, 1), CFrame.new(), WEB, 0.7, nil, Enum.Material.SmoothPlastic)
	return st
end
local function dropStrand(st)
	if not st then return end
	for _, p in ipairs({ st.cord, st.glow }) do
		if p and p.Parent then
			TweenService:Create(p, TweenInfo.new(0.25), { Transparency = 1 }):Play()
			Debris:AddItem(p, 0.3)
		end
	end
end
-- a cartoon web splat: a white disc, 8 spokes and two rings of thread, stuck flat on the top; fades after a couple of seconds
local function splat(pos, normal)
	local up = normal or Vector3.new(0, 1, 0)
	local base = CFrame.lookAt(pos, pos + up) * CFrame.Angles(math.rad(90), 0, 0) -- Y axis along the normal
	local parts = {}
	local disc = anchored("WebSplat", Vector3.new(0.12, 2.4, 2.4), base * CFrame.Angles(0, 0, math.rad(90)), WEB, 0.05, Enum.PartType.Cylinder)
	table.insert(parts, disc)
	for k = 0, 7 do
		local a = k * math.pi / 4 + math.random() * 0.2
		local len = 4.6 + math.random() * 1.6
		local cf = base * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.04, -len / 2)
		table.insert(parts, anchored("WebSpoke", Vector3.new(0.16, 0.08, len), cf, WEB, 0.05))
	end
	for _, r in ipairs({ 1.9, 3.4 }) do
		for k = 0, 7 do
			local a0 = k * math.pi / 4
			local seg = 2 * r * math.sin(math.pi / 8)
			local cf = base * CFrame.Angles(0, a0 + math.pi / 8, 0) * CFrame.new(0, 0.05, -r * math.cos(math.pi / 8))
			table.insert(parts, anchored("WebRing", Vector3.new(seg, 0.07, 0.12), cf, WEB, 0.1))
		end
	end
	for _, p in ipairs(parts) do
		local s = p.Size
		p.Size = s * 0.2
		TweenService:Create(p, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = s }):Play()
		task.delay(2.2, function() if p.Parent then TweenService:Create(p, TweenInfo.new(0.6), { Transparency = 1 }):Play() end end)
		Debris:AddItem(p, 3)
	end
	puff(pos, 10, 10)
end
local function ring(pos, d0, d1, t, color)
	local p = anchored("WebRingFX", Vector3.new(0.25, d0, d0), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), color, 0.15, Enum.PartType.Cylinder, Enum.Material.Neon)
	TweenService:Create(p, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.08, d1, d1), Transparency = 1 }):Play()
	Debris:AddItem(p, t + 0.1)
end
local function bodyFX(root)
	local made = {}
	local a0 = Instance.new("Attachment") a0.Name = "WebTrailA" a0.Position = Vector3.new(0, 1.4, 0) a0.Parent = root
	local a1 = Instance.new("Attachment") a1.Name = "WebTrailB" a1.Position = Vector3.new(0, -1.6, 0) a1.Parent = root
	local tr = Instance.new("Trail") tr.Name = "WebTrail" tr.Attachment0 = a0 tr.Attachment1 = a1 tr.Lifetime = 0.45 tr.LightEmission = 0.4
	tr.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, WEB), ColorSequenceKeypoint.new(0.5, RED), ColorSequenceKeypoint.new(1, BLUE) })
	tr.Transparency = NumberSequence.new(0.2, 1) tr.WidthScale = NumberSequence.new(1, 0.2) tr.Parent = root
	local e = Instance.new("ParticleEmitter") e.Name = "WebSpeedLines" e.Texture = TEX.spark e.Color = ColorSequence.new(WEB) e.LightEmission = 0.6
	e.Size = NumberSequence.new(0.4, 0) e.Lifetime = NumberRange.new(0.15, 0.3) e.Rate = 50 e.Speed = NumberRange.new(2, 5) e.SpreadAngle = Vector2.new(180, 180) e.Parent = root
	for _, x in ipairs({ a0, a1, tr, e }) do table.insert(made, x) end
	return made
end
local function playAnim(hum, id, fade, speed, looped)
	if not id or id == "rbxassetid://0" then return nil end
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then return nil end
	local ok, t = pcall(function()
		local a = Instance.new("Animation") a.AnimationId = id
		local tr = animator:LoadAnimation(a) tr.Priority = Enum.AnimationPriority.Action if looped ~= nil then tr.Looped = looped end tr:Play(fade or 0.05, 1, speed or 1)
		return tr
	end)
	return ok and t or nil
end
local function push(root, dir, power, lift, knocker)
	local ih = rawget(_G, "SOPItemHandler")
	if type(ih) == "table" and type(ih.push) == "function" then
		local ok, res = pcall(ih.push, root, dir, power, lift, knocker)
		if ok then return res end
	end
	local model = root.Parent
	if CombatUtil and CombatUtil.isProtected(model) then return false end
	if knocker and KnockTag and CombatUtil and not CombatUtil.isSelfKnock(model, knocker) then pcall(function() KnockTag:tag(model, knocker) end) end
	local f = unitFlat(dir, Vector3.new(1, 0, 0))
	local s = CombatUtil and CombatUtil.knockbackScale(model) or 1
	local bv = Instance.new("BodyVelocity") bv.Velocity = (f * power + Vector3.new(0, power * lift, 0)) * s
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5) bv.P = 3000 bv.Parent = root
	Debris:AddItem(bv, 0.4)
	return true
end
local function fighters(char)
	local out = {}
	for _, p in ipairs(Players:GetPlayers()) do if p.Character and p.Character ~= char and p:GetAttribute("InRound") and not p:GetAttribute("RoundFrozen") then table.insert(out, p.Character) end end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then for _, b in ipairs(bots:GetChildren()) do if b:IsA("Model") then table.insert(out, b) end end end
	return out
end
local function handPos(char, root)
	local arm = char:FindFirstChild("Right Arm")
	if arm and arm:IsA("BasePart") then return (arm.CFrame * CFrame.new(0, -arm.Size.Y * 0.5, 0)).Position end
	return root.Position + Vector3.new(0, 1.5, 0)
end


-- ===== the swing =====
local function grounded(char, root)
	local ok, hit = pcall(function() return Workspace:Raycast(root.Position, Vector3.new(0, -3.9, 0), rayParams(char)) end)
	return ok and hit ~= nil
end
local function topOf(t) return t.Position.Y + t.Size.Y * 0.5 end
-- studs from pos to the edge of top t along the flat direction dir (0 when already off it)
local function edgeDist(t, pos, dir)
	local lp = t.CFrame:PointToObjectSpace(pos)
	local ld = t.CFrame:VectorToObjectSpace(dir)
	local best = math.huge
	for _, ax in ipairs({ "X", "Z" }) do
		local h, p, d = t.Size[ax] * 0.5, lp[ax], ld[ax]
		if math.abs(p) > h then return 0 end
		if math.abs(d) > 1e-6 then best = math.min(best, ((d > 0 and h or -h) - p) / d) end
	end
	return best == math.huge and 0 or best
end
local function onTop(t, pos, pad)
	local lp = t.CFrame:PointToObjectSpace(pos)
	return math.abs(lp.X) <= t.Size.X * 0.5 + (pad or 0) and math.abs(lp.Z) <= t.Size.Z * 0.5 + (pad or 0)
end
-- where the web goes. mode "swing" (a target pillar), "free" (none in his aim) or "rescue" (he is below the tops)
local function choose(char, pos, aim, force)
	local list = pillars()
	local own, nearest, nd = nil, nil, math.huge
	for _, P in ipairs(list) do
		if onTop(P.top, pos, 1) and pos.Y >= topOf(P.top) - 1 then own = P end
		local d = flat(P.top.Position - pos).Magnitude
		if not pillarFalling(P.model) and d < nd then nearest, nd = P, d end
	end
	-- the lifesaver: falling past a top (not standing on one) -> the nearest standing pillar, reel him up
	-- (v535: force = a web left hanging - any height below the top +1, a wider reach)
	if not own and nearest and nd <= CFG.RESCUE_R * (force and 1.6 or 1) and pos.Y < topOf(nearest.top) - (force and -1 or CFG.RESCUE_DROP) and not grounded(char, char.HumanoidRootPart) then
		local t = nearest.top
		local c = t.Position
		local u = unitFlat(pos - c, Vector3.new(1, 0, 0))
		local half = math.min(t.Size.X, t.Size.Z) * 0.5
		local anchor = Vector3.new(c.X, topOf(t), c.Z) + u * (half + CFG.RESCUE_OUT) + Vector3.new(0, CFG.RESCUE_UP, 0)
		return { mode = "rescue", anchor = anchor, target = nearest, dir = -u }
	end
	local best, bs = nil, math.huge
	for _, P in ipairs(list) do
		if P ~= own and not pillarFalling(P.model) then
			local v = flat(P.top.Position - pos)
			local d = v.Magnitude
			if d >= CFG.MIN_D and d <= CFG.RANGE then
				local ang = math.deg(math.acos(math.clamp(v.Unit:Dot(aim), -1, 1)))
				if ang <= CFG.CONE then
					local sc = ang * 1.5 + d * 0.1
					if sc < bs then best, bs = P, sc end
				end
			end
		end
	end
	if not best then -- v530: nothing in the 40 degree cone: a wider look (75 degrees) before a free swing
		for _, P in ipairs(list) do
			if P ~= own and not pillarFalling(P.model) then
				local v = flat(P.top.Position - pos)
				local d = v.Magnitude
				if d >= CFG.MIN_D and d <= CFG.RANGE then
					local ang = math.deg(math.acos(math.clamp(v.Unit:Dot(aim), -1, 1)))
					if ang <= CFG.WIDE_CONE then
						local sc = ang * 1.5 + d * 0.1
						if sc < bs then best, bs = P, sc end
					end
				end
			end
		end
	end
	if not best and own and not force then -- v540 (real client ws537a on v539: standing on the pink pillar with no pillar in his aim, a
		-- free web went straight up, the leap carried him off his own top and he drowned): standing on a top = the web always goes to
		-- the nearest standing pillar in reach, whatever way he faces; a free swing only happens in the air
		for _, P in ipairs(list) do
			if P ~= own and not pillarFalling(P.model) then
				local d = flat(P.top.Position - pos).Magnitude
				if d >= CFG.MIN_D and d <= CFG.RANGE then
					if d < bs then best, bs = P, d end
				end
			end
		end
	end
	if not best and not own and not force and nearest and nd <= CFG.RESCUE_R * 1.6 and pos.Y < topOf(nearest.top) + CFG.AIR_RESCUE_ABOVE then
		-- v541 (real client ws537a, read frame by frame: he went off the pink top's edge, both tops beside him were closer than MIN_D or
		-- outside his aim, so the press gave a free web into the sky and he hung there until it snapped): in the air near a top's height
		-- with nothing in his aim = the lifesaver reels him onto the nearest standing top instead of a free web
		local t = nearest.top
		local c = t.Position
		local u = unitFlat(pos - c, Vector3.new(1, 0, 0))
		local half = math.min(t.Size.X, t.Size.Z) * 0.5
		local anchor = Vector3.new(c.X, topOf(t), c.Z) + u * (half + CFG.RESCUE_OUT) + Vector3.new(0, CFG.RESCUE_UP, 0)
		return { mode = "rescue", anchor = anchor, target = nearest, dir = -u }
	end
	if best then
		local v = flat(best.top.Position - pos)
		local dir = v.Unit
		local ahead = math.clamp(v.Magnitude * CFG.D_FRAC, CFG.D_MIN, CFG.D_MAX)
		return { mode = "swing", anchor = pos + dir * ahead + Vector3.new(0, CFG.SWING_H, 0), target = best, dir = dir, own = own }
	end
	return { mode = "free", anchor = pos + aim * CFG.FREE_D + Vector3.new(0, CFG.FREE_H, 0), dir = aim, own = own }
end
Web.choose = choose
-- the let-go velocity: aimed to land him LAND_INSET studs inside the target's top (a short ballistic arc), else a plain upward fling
local function flingVel(r, pos, vel)
	local g = Workspace.Gravity
	local P = r.plan.target
	if P and P.top and P.top.Parent then
		local t = P.top
		local c = t.Position
		local half = math.min(t.Size.X, t.Size.Z) * 0.5
		local u = unitFlat(pos - c, -r.plan.dir)
		local T = Vector3.new(c.X, topOf(t) + CFG.FEET + 0.5, c.Z) + u * math.max(0, half - CFG.LAND_INSET)
		local h = flat(T - pos)
		local dh = h.Magnitude
		if dh > 2 then
			local vh = math.clamp(flat(vel).Magnitude * 1.05, CFG.FLING_MIN, CFG.FLING_MAX)
			vh = math.min(vh, dh / CFG.FLY_T)
			vh = math.max(vh, math.min(CFG.FLING_MAX, dh / CFG.FLY_TMAX)) -- v533: long gaps (the middle <-> the ring) get the speed to arrive in ~1.2 s
			local tt = dh / math.max(vh, 1)
			local vy = math.clamp((T.Y - pos.Y + 0.5 * g * tt * tt) / tt, CFG.VY_MIN, CFG.VY_MAX)
			return h.Unit * vh + Vector3.new(0, vy, 0), T
		end
		return Vector3.new(0, CFG.VY_MIN, 0), T
	end
	return Vector3.new(vel.X * 1.1, math.max(vel.Y, 0) + CFG.FREE_FLING_UP, vel.Z * 1.1), nil
end
Web.flingVel = flingVel
local carry, chainOf = {}, {}
Web.carry, Web.chainOf = carry, chainOf
local function clearWeb(r)
	if r.cleared then return end
	r.cleared = true
	for _, k in ipairs({ "rope", "force", "beam", "a0", "a1", "anchorPart" }) do if r[k] then pcall(function() r[k]:Destroy() end) r[k] = nil end end
	for _, x in ipairs(r.fx or {}) do pcall(function() x:Destroy() end) end
	r.fx = {}
	for _, k in ipairs({ "anim", "anim2" }) do if r[k] then pcall(function() r[k]:Stop(0.15) end) r[k] = nil end end
	if r.player and r.player.Parent then r.player:SetAttribute("WebStrain", nil) end
	if r.char and r.char.Parent then r.char:SetAttribute("WebSwing", nil) end
end
local function stop(player, why, vel, aimAt)
	local r = active[player]
	if not r then return end
	active[player] = nil
	r.stopped = why
	carry[player] = { v = r.strain or 0, t = now() }
	clearWeb(r)
	if why == "release" or why == "auto" or why == "reeled" then
		pcall(function() wEvent:FireClient(player, "release", player, vel, aimAt) end)
		if vel and r.root and r.root.Parent then pcall(function() r.root.AssemblyLinearVelocity = vel end) end
	end
end
Web.stop = stop
-- the snap: both ends whip back, a puff of torn web, a crack
local function snapFX(hand, anchor)
	local mid = hand:Lerp(anchor, 0.55)
	for _, pair in ipairs({ { anchor, mid }, { hand, mid } }) do
		local a, b = pair[1], pair[2]
		local len = (b - a).Magnitude
		if len > 0.1 then
			local p = anchored("WebSnapEnd", Vector3.new(0.28, 0.28, len), CFrame.lookAt(a, b) * CFrame.new(0, 0, -len / 2), WEB, 0, nil, Enum.Material.Neon)
			local cf2 = CFrame.lookAt(a, b) * CFrame.Angles(math.rad(math.random(-40, 40)), math.rad(math.random(-40, 40)), 0) * CFrame.new(0, 0, -len * 0.08)
			TweenService:Create(p, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.1, 0.1, len * 0.16), CFrame = cf2, Transparency = 1 }):Play()
			Debris:AddItem(p, 0.35)
		end
	end
	puff(mid, 18, 16)
	local snd = anchored("WebSnapSound", Vector3.new(1, 1, 1), CFrame.new(mid), WEB, 1)
	soundAt(snd, SND.thwip, 0.9, 0.55)
	soundAt(snd, SND.splat, 0.7, 1.7)
	Debris:AddItem(snd, 2)
end
local function snap(player, r)
	local hand = (r.char and r.char.Parent and r.root and r.root.Parent) and handPos(r.char, r.root) or r.plan.anchor
	pcall(snapFX, hand, r.plan.anchor)
	stop(player, "snap")
	carry[player] = { v = 1, t = now() }
	local effCd = KitManager.effAbilityCooldown(player, KIT, CFG.SNAP_CD)
	readyAt[player] = now() + effCd
	sendCooldown(player, effCd)
	pcall(function() wEvent:FireClient(player, "snap", player) end)
end
Web.snap = snap
local function still(r)
	return active[r.player] == r and not r.cleared and alive(r.player, r.char) ~= nil and not frozen(r.char)
		and r.player:GetAttribute("InRound") == true and not r.player:GetAttribute("RoundFrozen") and KitManager:getKitName(r.player) == KIT
end
-- v542 WEB CARRY (real client ws541a on a fresh v541 server: twice a web that should have swung him to the next top left him
-- dangling under it - his own client runs his physics, so the rope/kick/fling from the server did not move him - until it snapped and
-- he drowned). Now the server takes his body for the end of every swing and every lifesaver and carries him along an arc onto the
-- target top (the same way the Phoenix rise and the Kangaroo zip move him), with the white web still drawn to it. Free webs (nothing
-- in reach) and the snap from chaining too many webs are unchanged.
local carrying = {}
Web.carrying = carrying
local function landPoint(top, from)
	local c = top.Position
	local u = unitFlat(from - c, Vector3.new(1, 0, 0))
	local half = math.min(top.Size.X, top.Size.Z) * 0.5
	return Vector3.new(c.X, topOf(top) + CFG.FEET + 0.5, c.Z) + u * math.max(0, half - CFG.LAND_INSET)
end
Web.landPoint = landPoint
local function webCarry(player, char, root, hum, P, why)
	if carrying[player] or not (P and P.top and P.top.Parent) or pillarFalling(P.model) then return false end
	local B = root.Position
	local Lp = landPoint(P.top, B)
	local d = (Lp - B).Magnitude
	local T = math.clamp(d / CFG.CARRY_SPEED, CFG.CARRY_TMIN, CFG.CARRY_TMAX)
	local peak = math.max(B.Y, Lp.Y) + math.clamp(d * 0.18, 5, 22)
	local mid = B:Lerp(Lp, 0.5)
	local ctrl = Vector3.new(mid.X, 2 * peak - 0.5 * (B.Y + Lp.Y), mid.Z)
	local c = { player = player, char = char, root = root, hum = hum, t0 = now(), T = T, B = B, L = Lp, ctrl = ctrl, target = P, why = why, nextOwn = 0, fx = {} }
	local anchorPos = Lp + unitFlat(Lp - B, Vector3.new(0, 0, 1)) * 4 + Vector3.new(0, 34, 0)
	local ok = pcall(function()
		local ap = anchored("WebAnchor", Vector3.new(0.4, 0.4, 0.4), CFrame.new(anchorPos), WEB, 1)
		c.ap = ap
		local a1 = Instance.new("Attachment") a1.Name = "WebAnchorAtt" a1.Parent = ap
		local arm = char:FindFirstChild("Right Arm")
		local hA = arm and (arm:FindFirstChild("RightGripAttachment") or arm:FindFirstChild("WebHandAtt"))
		if not hA and arm then hA = Instance.new("Attachment") hA.Name = "WebHandAtt" hA.Position = Vector3.new(0, -arm.Size.Y * 0.5, 0) hA.Parent = arm end
		if hA then
			local beam = Instance.new("Beam") beam.Name = "WebBeam" beam.Attachment0 = hA beam.Attachment1 = a1 beam.Width0 = 0.34 beam.Width1 = 0.28
			beam.Color = ColorSequence.new(WEB) beam.LightEmission = 0.35 beam.LightInfluence = 0.4 beam.FaceCamera = true beam.Segments = 1 beam.Parent = ap
		end
		pcall(splat, anchorPos, unitFlat(B - anchorPos, Vector3.new(0, 0, 1)))
		for _, x in ipairs(bodyFX(root)) do table.insert(c.fx, x) end
		c.anim = playAnim(hum, ANIM.zip, 0.15, 1, true)
	end)
	pcall(function() root:SetNetworkOwner(nil) end)
	pcall(function() char:SetAttribute("WebSwing", "carry") end)
	carrying[player] = c
	Web.lastCarry = c
	return true
end
Web.webCarry = webCarry
local function endCarry(player, c, landed)
	if carrying[player] ~= c then return end
	carrying[player] = nil
	if c.ap then pcall(function() c.ap:Destroy() end) end
	for _, x in ipairs(c.fx or {}) do pcall(function() x:Destroy() end) end
	if c.anim then pcall(function() c.anim:Stop(0.15) end) end
	pcall(function() c.char:SetAttribute("WebSwing", nil) end)
	if c.root and c.root.Parent then
		pcall(function() c.root.AssemblyLinearVelocity = Vector3.new(0, -4, 0) end)
		pcall(function() c.root:SetNetworkOwner(c.player) end)
	end
	if landed then chainOf[player] = 0 carry[player] = nil end
	c.done = landed and "landed" or "cut"
end
local function carryStep(player, c)
	local root = c.root
	if not (root and root.Parent) or not alive(player, c.char) or frozen(c.char) or player:GetAttribute("InRound") ~= true or player:GetAttribute("RoundFrozen") or KitManager:getKitName(player) ~= KIT then endCarry(player, c, false) return end
	if not c.target.top.Parent or pillarFalling(c.target.model) then endCarry(player, c, false) return end
	local u = math.clamp((now() - c.t0) / c.T, 0, 1)
	local e = u * u * (3 - 2 * u) * 0.35 + u * 0.65
	local p = c.B * ((1 - e) * (1 - e)) + c.ctrl * (2 * (1 - e) * e) + c.L * (e * e)
	if now() >= c.nextOwn then c.nextOwn = now() + 0.25 pcall(function() root:SetNetworkOwner(nil) end) end
	local f = unitFlat(c.L - c.B, Vector3.new(0, 0, -1))
	root.CFrame = CFrame.lookAt(p, p + f)
	root.AssemblyLinearVelocity = Vector3.new()
	if u >= 1 then endCarry(player, c, true) end
end
Web.carryStep = carryStep
local attach -- v533: forward (step can hand a stalled swing to the lifesaver)
-- one step of an active web (Heartbeat): strain, the auto let-go, landing, the snap
local function step(player, r, dt)
	if not still(r) then stop(player, "gone") return end
	local root = r.root
	local pos, vel = root.Position, root.AssemblyLinearVelocity
	local age = now() - r.t0
	r.strain = r.strain + dt * (CFG.STRAIN_BASE + vel.Magnitude * CFG.STRAIN_SPEED)
	player:SetAttribute("WebStrain", math.floor(math.clamp(r.strain, 0, 1) * 100 + 0.5) / 100)
	if r.beam then
		local s = math.clamp(r.strain, 0, 1)
		local w = 0.34 - 0.2 * s
		if s > 0.72 then w = w * (0.6 + 0.4 * math.abs(math.sin(age * 38))) end -- fraying: it flickers thin
		r.beam.Width0, r.beam.Width1 = w, w * 0.8
		r.beam.Color = ColorSequence.new(WEB:Lerp(Color3.fromRGB(255, 170, 170), math.max(0, s - 0.6) * 1.6))
	end
	if r.strain >= 1 then snap(player, r) return end
	if r.plan.mode == "rescue" then
		local t = r.plan.target.top
		if pos.Y >= topOf(t) + 3.5 then
			local c = t.Position
			local v = unitFlat(c - pos, r.plan.dir) * 30 + Vector3.new(0, 34, 0)
			if flat(c - pos).Magnitude > math.min(t.Size.X, t.Size.Z) * 0.5 + 4 then -- v535: still well out from the top's edge: a real arc onto it
				v = flingVel(r, pos, vel)
			end
			stop(player, "reeled", v)
		end
		return
	end
	if age > 0.45 and grounded(r.char, root) then stop(player, "landed") chainOf[player] = 0 return end
	-- v530 (real client ws528a: a free swing reached the next top and the rope dragged him back off it): standing on / just above
	-- any top that isn't the one he left = he got there, let go
	if age > 0.3 then
		for _, P in ipairs(pillars()) do
			if (not r.plan.own or P.model ~= r.plan.own.model) and onTop(P.top, pos, 0) and pos.Y >= topOf(P.top) + 1 and pos.Y <= topOf(P.top) + 9 then
				stop(player, "landed", nil) chainOf[player] = 0 return
			end
		end
	end
	-- v533 (real client ws530a) + v535 (real client ws533a: a web off the edge of the middle pillar with no standing pillar ahead left
	-- him dangling just under the edge until it snapped and he drowned - the v533 rescue only woke when he was 6+ studs below a top):
	-- a web still hanging after HANG_MAX s, or stalled (slow) after 1.2 s, and he is not over a top -> the lifesaver reels him up
	-- onto the nearest standing top (any height below it). Not a new web in the chain.
	local function toLifesaver()
		for _, P in ipairs(pillars()) do if onTop(P.top, pos, 0) and pos.Y >= topOf(P.top) - 1 then return false end end
		local plan = choose(r.char, pos, r.plan.dir, true)
		if plan.mode ~= "rescue" then return false end
		local hum, char = r.hum, r.char
		local chain, strain = r.chain, r.strain
		local chainNow = chainOf[player]
		stop(player, "stall")
		chainOf[player] = chainNow
		return webCarry(player, char, root, hum, plan.target, "lifesaver") -- v542: the lifesaver carries him (was a winch rope his client ignored)
	end
	if r.plan.mode ~= "rescue" and not grounded(r.char, root) and (age > CFG.HANG_MAX or (age > 1.2 and flat(vel).Magnitude < 8)) then
		if toLifesaver() then return end
	end
	-- past the bottom of the swing and rising: let go toward the target
	local along = flat(pos - r.plan.anchor):Dot(r.plan.dir)
	local pastAt = r.plan.mode == "swing" and 0 or r.len * 0.3 -- v530: free swings let go sooner (0.55 -> 0.3 of the rope)
	if age > 0.3 and along > pastAt and vel.Y > -5 then
		if r.plan.mode == "free" then -- v535: a free swing flings him on only toward a standing top he can reach; over open sea it reels him back
			local fwd = unitFlat(vel, r.plan.dir)
			local any = false
			for _, P in ipairs(pillars()) do
				if (not r.plan.own or P.model ~= r.plan.own.model) and not pillarFalling(P.model) then
					local v2 = flat(P.top.Position - pos)
					if v2.Magnitude <= CFG.RANGE and v2.Magnitude > 1 and v2.Unit:Dot(fwd) > math.cos(math.rad(CFG.WIDE_CONE)) then any = true break end
				end
			end
			if not any then -- (v536: nothing to fling toward: the lifesaver, or - still over a top - just let go, no fling off it)
				if toLifesaver() then return end
				stop(player, "release", Vector3.new(vel.X * 0.15, math.max(vel.Y, 0) * 0.5 + 6, vel.Z * 0.15))
				return
			end
		end
		if r.plan.mode == "swing" and r.plan.target then -- v542: the server finishes the swing onto the target (no physics fling)
			local char, hum, P = r.char, r.hum, r.plan.target
			stop(player, "carry")
			if webCarry(player, char, root, hum, P, "swing") then return end
		end
		local v, T = flingVel(r, pos, vel)
		if active[player] == r then
			stop(player, "auto", v, T)
		else -- v570 (Gritz): already stopped for a carry that failed (target pillar gone): still give the fling
			pcall(function() wEvent:FireClient(player, "release", player, v, T) end)
			if root.Parent then pcall(function() root.AssemblyLinearVelocity = v end) end
		end
		return
	end
	-- v542: a swing that has not let go after SWING_CARRY_T s (dangling under the web on the real client) -> carried onto its target
	if r.plan.mode == "swing" and r.plan.target and age > CFG.SWING_CARRY_T then
		local char, hum, P = r.char, r.hum, r.plan.target
		stop(player, "carry")
		if not webCarry(player, char, root, hum, P, "swing-late") then toLifesaver() end
	end
end
Web.step = step
function attach(player, char, root, hum, aim, forcedPlan) -- (v533: the local is declared above step; forcedPlan = the stall rescue)
	local pos = root.Position
	local plan = forcedPlan or choose(char, pos, aim)
	if plan.mode == "rescue" then -- v542: the lifesaver is a server carry onto the nearest standing top
		readyAt[player] = now() + CFG.GAP
		webCarry(player, char, root, hum, plan.target, "lifesaver")
		return nil
	end
	if plan.mode == "free" and not forcedPlan then -- v536 (real client ws535a: on the middle pillar late in the round with every other
		-- pillar gone, a press gave a free swing that carried him off the edge, the web snapped and he drowned): no standing pillar
		-- in reach anywhere = no web (the press is not spent)
		local any = false
		for _, P in ipairs(pillars()) do
			if (not plan.own or P.model ~= plan.own.model) and not pillarFalling(P.model) and flat(P.top.Position - pos).Magnitude <= CFG.RANGE then any = true break end
		end
		if not any then fail(player, "No pillar in reach!") return end
	end
	local onGround = grounded(char, root)
	if onGround then chainOf[player] = 0 end
	local chain = (chainOf[player] or 0) + 1
	if chain > CFG.MAX_CHAIN then fail(player, "Land to rest your webs!") return end
	chainOf[player] = chain
	local c = carry[player]
	local left = c and math.max(0, c.v - (now() - c.t) * CFG.CARRY_DECAY) or 0
	if onGround then left = 0 end
	local r = { player = player, char = char, root = root, hum = hum, plan = plan, fx = {}, t0 = now(), chain = chain }
	r.strain = math.min(0.9, math.max(left * 0.6, CFG.CHAIN_STRAIN * (chain - 1)))
	if plan.mode == "rescue" then r.strain = math.min(r.strain, CFG.RESCUE_STRAIN) end -- v540
	readyAt[player] = now() + CFG.GAP
	-- the anchor: an invisible anchored part high above the gap, a web splat stuck there
	local ap = anchored("WebAnchor", Vector3.new(0.4, 0.4, 0.4), CFrame.new(plan.anchor), WEB, 1)
	r.anchorPart = ap
	local a1 = Instance.new("Attachment") a1.Name = "WebAnchorAtt" a1.Parent = ap
	local a0 = Instance.new("Attachment") a0.Name = "WebSwingAtt" a0.Position = Vector3.new(0, 0.6, 0) a0.Parent = root
	r.a0, r.a1 = a0, a1
	local L = (plan.anchor - (pos + Vector3.new(0, 0.6, 0))).Magnitude
	r.len = L
	local rope = Instance.new("RopeConstraint") rope.Name = "WebRope" rope.Attachment0 = a0 rope.Attachment1 = a1 rope.Length = L rope.Visible = false rope.Restitution = 0
	if plan.mode == "rescue" then
		rope.WinchEnabled = true rope.WinchTarget = 2 rope.WinchSpeed = CFG.WINCH_SPEED rope.WinchForce = 4e6 rope.WinchResponsiveness = 60
	end
	rope.Parent = root
	r.rope = rope
	local okm, mass = pcall(function() return root.AssemblyMass end)
	if not okm or type(mass) ~= "number" then mass = 10 end
	local vf = Instance.new("VectorForce") vf.Name = "WebLift" vf.Attachment0 = a0 vf.RelativeTo = Enum.ActuatorRelativeTo.World vf.ApplyAtCenterOfMass = true
	vf.Force = Vector3.new(0, mass * Workspace.Gravity * CFG.ANTI, 0) vf.Parent = root
	r.force = vf
	-- the white web everyone sees: hand -> anchor
	local arm = char:FindFirstChild("Right Arm")
	local hA = arm and (arm:FindFirstChild("RightGripAttachment") or arm:FindFirstChild("WebHandAtt"))
	if not hA and arm then hA = Instance.new("Attachment") hA.Name = "WebHandAtt" hA.Position = Vector3.new(0, -arm.Size.Y * 0.5, 0) hA.Parent = arm end
	local beam = Instance.new("Beam") beam.Name = "WebBeam" beam.Attachment0 = hA or a0 beam.Attachment1 = a1 beam.Width0 = 0.34 beam.Width1 = 0.28
	beam.Color = ColorSequence.new(WEB) beam.LightEmission = 0.35 beam.LightInfluence = 0.4 beam.FaceCamera = true beam.Segments = 1 beam.Transparency = NumberSequence.new(0)
	beam.Parent = ap
	r.beam = beam
	pcall(splat, plan.anchor, unitFlat(pos - plan.anchor, Vector3.new(0, 0, 1)))
	soundAt(root, SND.thwip, 0.8, 1 + math.random() * 0.15)
	for _, x in ipairs(bodyFX(root)) do table.insert(r.fx, x) end
	r.anim = playAnim(hum, ANIM.shoot, 0.05, N11A and 1 or 1.3)
	r.anim2 = playAnim(hum, ANIM.zip, 0.2, 1, true)
	char:SetAttribute("WebSwing", plan.mode)
	player:SetAttribute("WebStrain", r.strain)
	-- the catch: from standing he leaps off; mid-air a push along the swing (his own client applies it: it owns his physics)
	local kick
	if plan.mode == "rescue" then kick = Vector3.new(0, 12, 0)
	elseif onGround then
		-- the leap must carry him off his own top before he comes down (lift halves gravity: airtime = 2 * KICK_UP / (g / 2))
		local fwd = CFG.KICK_F
		if plan.own then
			local air = 2 * CFG.KICK_UP / (Workspace.Gravity * (1 - CFG.ANTI))
			fwd = math.clamp((edgeDist(plan.own.top, pos, plan.dir) + 7) / air, CFG.KICK_F, 85)
		end
		kick = plan.dir * fwd + Vector3.new(0, CFG.KICK_UP, 0)
	else kick = plan.dir * CFG.AIR_KICK end
	active[player] = r
	Web.last = r
	pcall(function() wEvent:FireClient(player, "attach", player, plan.anchor, kick, onGround) end)
	return r
end
Web.attach = attach
local function press(player)
	if not player:GetAttribute("InRound") or player:GetAttribute("RoundFrozen") then return end
	if KitManager:getKitName(player) ~= KIT then return end
	local char = player.Character
	local root, hum = alive(player, char)
	if not root or frozen(char) then return end
	if carrying[player] then return end -- v542
	local r = active[player]
	if r then -- press again = let go
		if r.plan.mode == "rescue" then return end
		local v, T = flingVel(r, root.Position, root.AssemblyLinearVelocity)
		stop(player, "release", v, T)
		return
	end
	if (readyAt[player] or 0) > now() then return end
	local a = aimOf[player]
	local aim = (a and now() - a.t <= CFG.AIM_FRESH) and a.v or unitFlat(root.CFrame.LookVector, Vector3.new(0, 0, -1))
	attach(player, char, root, hum, aim)
end
Web.press = press
game:GetService("RunService").Heartbeat:Connect(function(dt)
	for player, c in pairs(carrying) do
		local ok, err = pcall(carryStep, player, c)
		if not ok then warn("[WebShooterServer] carry: " .. tostring(err)) endCarry(player, c, false) end
	end
	for player, r in pairs(active) do
		local ok, err = pcall(step, player, r, dt)
		if not ok then warn("[WebShooterServer] step: " .. tostring(err)) stop(player, "error") end
	end
end)

if abilityRemote then
	abilityRemote.OnServerEvent:Connect(function(player)
		if KitManager:getKitName(player) ~= KIT then return end
		if not AntiCheat:isSane(player) then return end
		if not AntiCheat:rateLimit(player, "WebShooterPress", 8, 1) then return end -- (Tab, Nov 10 code health) same limit as Flash / Kangaroo / Swimmer
		task.spawn(press, player)
	end)
end
wEvent.OnServerEvent:Connect(function(player, what, v)
	if what == "aim" and typeof(v) == "Vector3" and v.X == v.X and v.Z == v.Z and math.abs(v.X) <= 2 and math.abs(v.Z) <= 2 then -- (Tab, Oct 31 sweep) inf/huge aim rejected
		local f = flat(v)
		if f.Magnitude > 0.05 then aimOf[player] = { v = f.Unit, t = now() } end
	elseif what == "let" then -- Space while swinging = let go
		local r = active[player]
		if r and r.plan.mode ~= "rescue" and r.root and r.root.Parent and now() - r.t0 > 0.15 then
			local v, T = flingVel(r, r.root.Position, r.root.AssemblyLinearVelocity)
			stop(player, "release", v, T)
		end
	end
end)
local function hook(player)
	player:GetAttributeChangedSignal("InRound"):Connect(function() if player:GetAttribute("InRound") ~= true then stop(player, "round") readyAt[player] = nil chainOf[player] = nil carry[player] = nil end end)
	player:GetAttributeChangedSignal("RoundFrozen"):Connect(function() if player:GetAttribute("RoundFrozen") then stop(player, "frozen") end end)
	player:GetAttributeChangedSignal("CurrentKit"):Connect(function() stop(player, "morph") end)
	player.CharacterRemoving:Connect(function() stop(player, "respawn") end)
	player.CharacterAdded:Connect(function(c) local h = c:WaitForChild("Humanoid", 10) if h then h.Died:Connect(function() stop(player, "died") end) end end)
end
Players.PlayerAdded:Connect(hook)
for _, p in ipairs(Players:GetPlayers()) do hook(p) end
Players.PlayerRemoving:Connect(function(player) stop(player, "left") readyAt[player] = nil aimOf[player] = nil chainOf[player] = nil carry[player] = nil end)
print("[WebShooterServer] Ready (v542 Web Swing + carry)")
````

## s0271-part-1

Path: `ServerScriptService/WinnerCrown.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `6cde18c769fd0dc13c6ccfb4cd81b7b05b4c624e3037de4f3a8472075242b639`.

````lua
local Players = game:GetService("Players")
local SSS = game:GetService("ServerScriptService")
local Debris = game:GetService("Debris")

local RoundWon = SSS:FindFirstChild("RoundWon")
if not RoundWon then return end

-- v75/v76 (Tab night shift): the winner's crown is a real little crown (gold band + rim, 5 upright points made of
-- wedge pairs, leaning slightly out, a gem on each tip, a front gem) instead of a plain gold ball. Same rules as before: on the winner's head for 8 s, re-applied on a new body.
local CROWN_PARTS = { -- name, shape, size, offset from the crown centre (band centre), colour, material
	{ "Band", "Cylinder", Vector3.new(0.380, 1.360, 1.360), CFrame.new(0.000, 0.000, 0.000, 0.00000, -1.00000, 0.00000, 1.00000, 0.00000, 0.00000, 0.00000, 0.00000, 1.00000), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Rim", "Cylinder", Vector3.new(0.080, 1.440, 1.440), CFrame.new(0.000, -0.170, 0.000, 0.00000, -1.00000, 0.00000, 1.00000, 0.00000, 0.00000, 0.00000, 0.00000, 1.00000), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Point1a", "Wedge", Vector3.new(0.140, 0.560, 0.220), CFrame.new(-0.110, 0.410, -0.600, 0.00000, 0.00000, 1.00000, -0.17365, 0.98481, 0.00000, -0.98481, -0.17365, 0.00000), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Point1b", "Wedge", Vector3.new(0.140, 0.560, 0.220), CFrame.new(0.110, 0.410, -0.600, -0.00000, 0.00000, -1.00000, 0.17365, 0.98481, -0.00000, 0.98481, -0.17365, -0.00000), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Gem1", "Ball", Vector3.new(0.180, 0.180, 0.180), CFrame.new(0.000, 0.735, -0.657, 1.00000, 0.00000, 0.00000, 0.00000, 1.00000, 0.00000, 0.00000, 0.00000, 1.00000), Color3.fromRGB(255, 70, 90), Enum.Material.Neon },
	{ "Point2a", "Wedge", Vector3.new(0.140, 0.560, 0.220), CFrame.new(0.537, 0.410, -0.290, 0.93661, 0.16515, 0.30902, -0.17365, 0.98481, 0.00000, -0.30432, -0.05366, 0.95106), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Point2b", "Wedge", Vector3.new(0.140, 0.560, 0.220), CFrame.new(0.605, 0.410, -0.081, -0.93661, 0.16515, -0.30902, 0.17365, 0.98481, -0.00000, 0.30432, -0.05366, -0.95106), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Gem2", "Ball", Vector3.new(0.180, 0.180, 0.180), CFrame.new(0.625, 0.735, -0.203, 1.00000, 0.00000, 0.00000, 0.00000, 1.00000, 0.00000, 0.00000, 0.00000, 1.00000), Color3.fromRGB(70, 160, 255), Enum.Material.Neon },
	{ "Point3a", "Wedge", Vector3.new(0.140, 0.560, 0.220), CFrame.new(0.442, 0.410, 0.421, 0.57886, 0.10207, -0.80902, -0.17365, 0.98481, 0.00000, 0.79673, 0.14048, 0.58779), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Point3b", "Wedge", Vector3.new(0.140, 0.560, 0.220), CFrame.new(0.264, 0.410, 0.550, -0.57886, 0.10207, 0.80902, 0.17365, 0.98481, -0.00000, -0.79673, 0.14048, -0.58779), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Gem3", "Ball", Vector3.new(0.180, 0.180, 0.180), CFrame.new(0.386, 0.735, 0.532, 1.00000, 0.00000, 0.00000, 0.00000, 1.00000, 0.00000, 0.00000, 0.00000, 1.00000), Color3.fromRGB(255, 70, 90), Enum.Material.Neon },
	{ "Point4a", "Wedge", Vector3.new(0.140, 0.560, 0.220), CFrame.new(-0.264, 0.410, 0.550, -0.57886, -0.10207, -0.80902, -0.17365, 0.98481, 0.00000, 0.79673, 0.14048, -0.58779), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Point4b", "Wedge", Vector3.new(0.140, 0.560, 0.220), CFrame.new(-0.442, 0.410, 0.421, 0.57886, -0.10207, 0.80902, 0.17365, 0.98481, -0.00000, -0.79673, 0.14048, 0.58779), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Gem4", "Ball", Vector3.new(0.180, 0.180, 0.180), CFrame.new(-0.386, 0.735, 0.532, 1.00000, 0.00000, 0.00000, 0.00000, 1.00000, 0.00000, 0.00000, 0.00000, 1.00000), Color3.fromRGB(70, 160, 255), Enum.Material.Neon },
	{ "Point5a", "Wedge", Vector3.new(0.140, 0.560, 0.220), CFrame.new(-0.605, 0.410, -0.081, -0.93661, -0.16515, 0.30902, -0.17365, 0.98481, 0.00000, -0.30432, -0.05366, -0.95106), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Point5b", "Wedge", Vector3.new(0.140, 0.560, 0.220), CFrame.new(-0.537, 0.410, -0.290, 0.93661, -0.16515, -0.30902, 0.17365, 0.98481, -0.00000, 0.30432, -0.05366, 0.95106), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Gem5", "Ball", Vector3.new(0.180, 0.180, 0.180), CFrame.new(-0.625, 0.735, -0.203, 1.00000, 0.00000, 0.00000, 0.00000, 1.00000, 0.00000, 0.00000, 0.00000, 1.00000), Color3.fromRGB(255, 70, 90), Enum.Material.Neon },
	{ "FrontGem", "Ball", Vector3.new(0.220, 0.220, 0.220), CFrame.new(0.000, 0.000, -0.700, 1.00000, 0.00000, 0.00000, 0.00000, 1.00000, 0.00000, 0.00000, 0.00000, 1.00000), Color3.fromRGB(255, 70, 90), Enum.Material.Neon },
}

local function spawnCrown(player, life)
	local char = player and player.Character
	local head = char and char:FindFirstChild("Head")
	if not head then return end

	local existing = head:FindFirstChild("Crown")
	if existing then existing:Destroy() end

	local crown = Instance.new("Model")
	crown.Name = "Crown"
	local center
	for _, d in ipairs(CROWN_PARTS) do
		local p = Instance.new("Part")
		p.Name = d[1]
		p.Shape = Enum.PartType[d[2]]
		p.Size = d[3]
		p.Color = d[5]
		p.Material = d[6]
		p.Reflectance = (d[6] == Enum.Material.SmoothPlastic) and 0.12 or 0
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Anchored = false
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.CastShadow = false
		p.CFrame = head.CFrame * CFrame.new(0, head.Size.Y / 2 + 0.22, 0) * d[4]
		if not center then
			center = p
		else
			local wc = Instance.new("WeldConstraint")
			wc.Part0 = center
			wc.Part1 = p
			wc.Parent = p
		end
		p.Parent = crown
	end
	crown.PrimaryPart = center

	local weld = Instance.new("Weld")
	weld.Part0 = head
	weld.Part1 = center
	weld.C0 = CFrame.new(0, head.Size.Y / 2 + 0.22, 0) * CROWN_PARTS[1][4]
	weld.Parent = center

	local sparkle = Instance.new("ParticleEmitter")
	sparkle.Name = "Shine"
	sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparkle.Color = ColorSequence.new(Color3.fromRGB(255, 230, 120))
	sparkle.LightEmission = 0.6
	sparkle.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0) })
	sparkle.Lifetime = NumberRange.new(0.5, 0.9)
	sparkle.Rate = 8
	sparkle.Speed = NumberRange.new(0.5, 1.2)
	sparkle.SpreadAngle = Vector2.new(180, 180)
	sparkle.Parent = center

	crown.Parent = head

	Debris:AddItem(crown, life or 8)
end

-- v45: the round ends right after RoundWon, and Kangaroo/Tank winners get a NEW body (un-morph), which destroyed the crown.
-- Re-apply it on any new body during the crown's 8 s.
local CROWN_TIME = 8
RoundWon.Event:Connect(function(player)
	if player and player:IsA("Player") then
		local t0 = os.clock()
		spawnCrown(player, CROWN_TIME)
		local conn
		conn = player.CharacterAdded:Connect(function(char)
			local left = CROWN_TIME - (os.clock() - t0)
			if left <= 0.5 then return end
			char:WaitForChild("Head", 5)
			left = CROWN_TIME - (os.clock() - t0)
			if left > 0.5 and player.Character == char then spawnCrown(player, left) end
		end)
		task.delay(CROWN_TIME, function() if conn then conn:Disconnect() end end)
	end
end)
````
