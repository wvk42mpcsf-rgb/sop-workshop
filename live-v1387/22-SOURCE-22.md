# v1387 source pack 22

Dated Nov 28, 2026 reference, exported Nov 28. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0230-part-1

Path: `ServerScriptService/SOPAnalytics.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `06b89c87edb67acf55939fd4a59f8bea221b1bf198590639a53fa671634c6863`.

````lua
-- SOPAnalytics (Tab, Nov 8 2026; owner OK 1:09 PM "Bet do #1"). Roblox AnalyticsService ONLY: a one-time onboarding funnel for new
-- players + a few low-volume custom events. READ-ONLY: it only LISTENS to signals the game already has (player attributes, existing
-- BindableEvents, characters). It never edits data, DataStores, odds, rewards, prices or UI, never yields another script, and every
-- AnalyticsService call is inside pcall. Events only arrive from published servers (not Studio). Dashboard charts take up to 24 h.
-- Signal map: see the worker NOTES (RoundStateEvent, RoundWon, PlayerEliminated, RollSpent, SOPBlessingRolled, StarterPickState,
-- InRound, DailySpinNext/DailySpinBonus, InviteRollsLastClaim, DailyRewardLastClaimDate). How to Play is client-only, so the small
-- StarterPlayerScripts.SOPAnalyticsClient tells this script when that panel closes (once, accepted only for a tracked new player).
-- DEBUG: OFF by default. script attribute Debug = true prints every event in the server log; testers can type /sopadebug to see their
-- own events echoed to their client output ("[SOPAnalytics] ..."). ROLLBACK: delete this script + StarterPlayerScripts.SOPAnalyticsClient.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local AnalyticsService = game:GetService("AnalyticsService")

local DEBUG_DEFAULT = false
local TESTERS = { [<owner user id>] = true, [11820914401] = true } -- owner main + SOP_Tester8: may toggle /sopadebug (echo only)
local F1, F2, F3 = Enum.AnalyticsCustomFieldKeys.CustomField01.Name, Enum.AnalyticsCustomFieldKeys.CustomField02.Name, Enum.AnalyticsCustomFieldKeys.CustomField03.Name
local FLUSH_EVERY = 30 -- s: rolls and knock-offs are summed per player and sent as one event each (value = how many)

local echo = setmetatable({}, { __mode = "k" }) -- [player] = true when that tester asked for /sopadebug
local remote -- RS.SOPAnalyticsRemote (made below)
local errCount = 0

local function debugOn() return DEBUG_DEFAULT or script:GetAttribute("Debug") == true end
local function say(player, msg)
	if debugOn() then print("[SOPAnalytics] " .. msg) end
	if player and echo[player] and remote then pcall(function() remote:FireClient(player, "dbg", msg) end) end
end
local function oops(where, err)
	errCount += 1
	if errCount <= 20 then warn("[SOPAnalytics] " .. where .. ": " .. tostring(err)) end
	for p in pairs(echo) do if p.Parent == Players then pcall(function() remote:FireClient(p, "dbg", "ERROR " .. where .. ": " .. tostring(err)) end) end end
end
local function guard(where, fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok then oops(where, err) end
end

-- ===== rate guard: well under Roblox's 120 + 20*CCU requests per minute per server =====
local budget, windowStart, dropped = 0, os.clock(), 0
local function allow()
	local now = os.clock()
	if now - windowStart >= 60 then windowStart = now budget = 0 end
	local cap = 90 + 15 * #Players:GetPlayers()
	if budget >= cap then dropped += 1 return false end
	budget += 1
	return true
end

local function fields(a, b, c)
	local t = {}
	if a then t[F1] = a end
	if b then t[F2] = b end
	if c then t[F3] = c end
	return t
end

local function custom(player, name, value, cf)
	if not (player and player.Parent == Players) then return end
	if not allow() then say(player, "dropped " .. name .. " (rate guard)") return end
	local ok, err = pcall(function() AnalyticsService:LogCustomEvent(player, name, value or 1, cf) end)
	if ok then
		local s = name .. " value=" .. tostring(value or 1)
		if cf then for k, v in pairs(cf) do s ..= " " .. k .. "=" .. tostring(v) end end
		say(player, s)
	else oops("LogCustomEvent " .. name, err) end
end

-- ===== onboarding funnel (one time per new player) =====
local STEPS = { "Joined", "Starter Pick Done", "How To Play Done", "First Round Started", "Survived 30s First Round", "Back In Lobby After First Round" }
local ob = setmetatable({}, { __mode = "k" }) -- [player] = { step = n, round = id, outAt = clock, spawnedSinceOut = bool }
local function step(player, n, cf)
	local s = ob[player]
	if not s or n ~= s.step + 1 then return end
	s.step = n
	if not (player.Parent == Players) then return end
	if not allow() then say(player, "dropped funnel step " .. n .. " (rate guard)") return end
	local ok, err = pcall(function() AnalyticsService:LogOnboardingFunnelStepEvent(player, n, STEPS[n], cf) end)
	if ok then
		local extra = ""
		if cf then for k, v in pairs(cf) do extra ..= " " .. k .. "=" .. tostring(v) end end
		say(player, "funnel step " .. n .. " " .. STEPS[n] .. extra)
	else oops("LogOnboardingFunnelStepEvent " .. n, err) end
end

-- ===== round tracking (every player) =====
local roundId, roundStart, roundOver = 0, 0, true
local inRound = setmetatable({}, { __mode = "k" }) -- [player] = { id = roundId, players = n, done = bool, won = bool }

local function bucketSecs(s)
	if s < 15 then return "0-15s" elseif s < 30 then return "15-30s" elseif s < 60 then return "30-60s"
	elseif s < 120 then return "60-120s" else return "120s+" end
end
local function bucketPlayers(n)
	if n <= 1 then return "1 player" elseif n == 2 then return "2 players" elseif n <= 4 then return "3-4 players"
	elseif n <= 8 then return "5-8 players" else return "9+ players" end
end
local function placeWord(n)
	if n <= 2 then return "out 2nd" elseif n == 3 then return "out 3rd" else return "out 4th+" end
end
-- bots still standing (BotManager keeps them in Workspace.Bots with IsBot; a knocked-off bot dies and is cleared). Approximate: a bot
-- that is falling but not dead yet still counts.
local function botsAlive()
	local n = 0
	pcall(function()
		local f = workspace:FindFirstChild("Bots")
		if not f then return end
		for _, m in ipairs(f:GetChildren()) do
			if m:IsA("Model") and m:GetAttribute("IsBot") == true then
				local h = m:FindFirstChildOfClass("Humanoid")
				if h and h.Health > 0 then n += 1 end
			end
		end
	end)
	return n
end

local function stillIn(exceptPlayer, id)
	local c = 0
	for p, r in pairs(inRound) do
		if p ~= exceptPlayer and r.id == id and not r.done and p.Parent == Players and p:GetAttribute("InRound") == true then c += 1 end
	end
	return c
end

local function endRound(player, how, placeNow)
	local r = inRound[player]
	if not r or r.done or r.id ~= roundId then return end
	r.done = true
	local secs = math.clamp(math.floor(os.clock() - roundStart), 0, 900)
	local place
	if r.won then place = "won"
	elseif how == "left" then place = "left"
	elseif how == "timeup" then place = "survived to the end"
	else place = placeWord(placeNow or (stillIn(player, r.id) + botsAlive() + 1)) end
	custom(player, "RoundEnded", secs, fields(place, bucketSecs(secs), bucketPlayers(r.players)))
end

-- ===== batched counters (rolls, knock-offs) =====
local bag = setmetatable({}, { __mode = "k" }) -- [player] = { [key] = { name, count, cf } }
local function add(player, key, name, cf)
	local b = bag[player]
	if not b then b = {} bag[player] = b end
	local e = b[key]
	if not e then e = { name = name, count = 0, cf = cf } b[key] = e end
	e.count += 1
end
local function flush(player)
	local b = bag[player]
	if not b then return end
	bag[player] = nil
	for _, e in pairs(b) do custom(player, e.name, e.count, e.cf) end
end
task.spawn(function()
	while true do
		task.wait(FLUSH_EVERY)
		for _, p in ipairs(Players:GetPlayers()) do guard("flush", flush, p) end
	end
end)

-- ===== rarity lookup (read-only) =====
local Catalog
pcall(function() Catalog = require(RS:WaitForChild("BlessingCatalog", 30)) end)
local function rarityOf(name)
	local r
	pcall(function() local e = Catalog and Catalog.get(name) r = e and e.rarity end)
	if type(r) ~= "string" then return "Unknown" end
	return string.upper(string.sub(r, 1, 1)) .. string.lower(string.sub(r, 2))
end

local lobbyCheck

-- step 6: back in the lobby after the first round. Logged only after step 5: Roblox auto-completes skipped funnel steps, so logging 6
-- for a player knocked out before 30 s would wrongly mark them as "survived 30 s" (they show as a drop at step 5 instead).
lobbyCheck = function(player)
	local s = ob[player]
	if not (s and s.outAt and s.step == 5) then return end
	if player.Parent ~= Players or player:GetAttribute("InRound") == true then return end
	local char = player.Character
	local h = char and char:FindFirstChildOfClass("Humanoid")
	if h and h.Health > 0 then step(player, 6, nil) end
end

-- ===== per player =====
local function hookPlayer(player)
	-- funnel: new player = StarterPickServer's own verdict "pick"
	local function onPickState()
		local v = player:GetAttribute("StarterPickState")
		local s = ob[player]
		if v == "pick" then
			if not s then
				ob[player] = { step = 0 }
				step(player, 1, nil)
			end
		elseif (v == "picked" or v == "auto") and s and s.step == 1 then
			step(player, 2, fields(v == "auto" and "auto-assigned" or "picked", nil, nil))
		end
	end
	player:GetAttributeChangedSignal("StarterPickState"):Connect(function() guard("pickState", onPickState) end)
	guard("pickState0", onPickState)

	player:GetAttributeChangedSignal("InRound"):Connect(function()
		guard("InRound", function()
			if player:GetAttribute("InRound") == true then return end
			local r = inRound[player]
			if r and not r.done and r.id == roundId then
				local placeNow = stillIn(player, r.id) + botsAlive() + 1 -- place (real players + bots still standing) when they went out
				-- a moment later: when the round itself just ended (RoundStateEvent "Intermission"), they survived to the end
				task.delay(0.5, function() guard("endRound", endRound, player, roundOver and "timeup" or "out", placeNow) end)
			end
			local s = ob[player]
			if s and s.step >= 4 and not s.outAt then s.outAt = os.clock() s.spawnedSinceOut = false end
		end)
	end)

	player.CharacterAdded:Connect(function()
		guard("CharacterAdded", function()
			local s = ob[player]
			if s and s.outAt then task.delay(2, function() guard("lobbyCheck", lobbyCheck, player) end) end
		end)
	end)

	-- daily systems (only after the profile loaded; the load itself sets these attributes)
	local function loaded() return player:GetAttribute("DataLoaded") == true end
	local lastSpinNext = player:GetAttribute("DailySpinNext")
	local lastBonus = player:GetAttribute("DailySpinBonus")
	player:GetAttributeChangedSignal("DailySpinNext"):Connect(function()
		guard("DailySpinNext", function()
			local v, old = tonumber(player:GetAttribute("DailySpinNext")), tonumber(lastSpinNext)
			lastSpinNext = v
			if not (v and old and loaded() and v > old) then return end
			local cd = 86400
			pcall(function() cd = tonumber(require(RS:FindFirstChild("DailySpinConfig")).CooldownSeconds) or 86400 end)
			if math.abs(v - (os.time() + cd)) <= 120 then custom(player, "DailySpinUsed", 1, fields("free spin", nil, nil)) end
		end)
	end)
	player:GetAttributeChangedSignal("DailySpinBonus"):Connect(function()
		guard("DailySpinBonus", function()
			local v, old = tonumber(player:GetAttribute("DailySpinBonus")), tonumber(lastBonus)
			lastBonus = v
			if v and old and loaded() and v < old then custom(player, "DailySpinUsed", 1, fields("bonus spin", nil, nil)) end
		end)
	end)
	player:GetAttributeChangedSignal("InviteRollsLastClaim"):Connect(function()
		guard("InviteRollsLastClaim", function()
			local v = tonumber(player:GetAttribute("InviteRollsLastClaim"))
			if v and loaded() and math.abs(v - os.time()) <= 60 then custom(player, "FreeRollsClaimed", 1, nil) end
		end)
	end)
	player:GetAttributeChangedSignal("DailyRewardLastClaimDate"):Connect(function()
		guard("DailyRewardLastClaimDate", function()
			local today = os.date("%Y-%m-%d")
			if player:GetAttribute("DailyRewardLastClaimDate") ~= today or not loaded() then return end
			task.delay(3, function() -- a failed grant rolls the date back; only a claim that stuck counts
				guard("dailyReward", function()
					if player.Parent ~= Players or player:GetAttribute("DailyRewardLastClaimDate") ~= today then return end
					local streak = tonumber(player:GetAttribute("DailyRewardStreak")) or 1
					custom(player, "DailyRewardClaimed", 1, fields("Day " .. tostring(((math.max(streak, 1) - 1) % 7) + 1), nil, nil))
				end)
			end)
		end)
	end)
end

-- ===== round state (existing BindableEvent from RoundSystem) =====
local function onRoundState(state)
	if state == "RoundStart" then
		roundId += 1
		roundStart = os.clock()
		roundOver = false
		local id = roundId
		local list = {}
		for _, p in ipairs(Players:GetPlayers()) do if p:GetAttribute("InRound") == true then table.insert(list, p) end end
		for _, p in ipairs(list) do
			inRound[p] = { id = id, players = #list, done = false, won = false }
			local s = ob[p]
			if s and (s.step == 2 or s.step == 3) then
				if s.step == 2 then step(p, 3, fields("skipped", nil, nil)) end
				step(p, 4, fields(bucketPlayers(#list), nil, nil))
				s.round = id
				task.delay(30, function()
					guard("survive30", function()
						if s.round == id and roundId == id and not roundOver and p.Parent == Players and p:GetAttribute("InRound") == true then
							step(p, 5, nil)
						end
					end)
				end)
			end
		end
	elseif state == "Intermission" then
		local was = roundOver
		roundOver = true
		if not was then
			for p, r in pairs(inRound) do
				if r.id == roundId and not r.done then guard("endRoundTimeup", endRound, p, "timeup") end
			end
		end
		for p, s in pairs(ob) do
			if s.step == 5 then
				if not s.outAt then s.outAt = os.clock() end
				task.delay(3, function() guard("lobbyCheckInter", lobbyCheck, p) end)
			end
		end
	end
end

task.spawn(function()
	local ev = SSS:WaitForChild("RoundStateEvent", 60)
	if ev and ev:IsA("BindableEvent") then
		ev.Event:Connect(function(state) guard("RoundState", onRoundState, state) end)
	else warn("[SOPAnalytics] RoundStateEvent not found: round events off") end
end)

task.spawn(function()
	local ev = SSS:WaitForChild("RoundWon", 60)
	if ev and ev:IsA("BindableEvent") then
		ev.Event:Connect(function(plr)
			guard("RoundWon", function()
				local r = typeof(plr) == "Instance" and inRound[plr]
				if r and r.id == roundId then r.won = true end
			end)
		end)
	end
end)

-- ===== knock-offs (existing BindableEvent PlayerEliminated; knocker is a Player only when a real player pushed) =====
task.spawn(function()
	local ev = SSS:WaitForChild("PlayerEliminated", 60)
	if ev and ev:IsA("BindableEvent") then
		ev.Event:Connect(function(target, knocker)
			guard("PlayerEliminated", function()
				if typeof(knocker) == "Instance" and knocker:IsA("Player") and knocker.Parent == Players then
					add(knocker, "ko", "KnockedOff", nil)
					say(knocker, "knock-off counted (sent in the next batch)")
				end
			end)
		end)
	else warn("[SOPAnalytics] PlayerEliminated not found: KnockedOff off") end
end)

-- ===== rolls: RollSpent (every server roll) + SOPBlessingRolled (which blessing) =====
local pendingRoll = setmetatable({}, { __mode = "k" }) -- [player] = { clock, ... }
task.spawn(function()
	local spent = SSS:WaitForChild("RollSpent", 60)
	if spent and spent:IsA("BindableEvent") then
		spent.Event:Connect(function(player)
			guard("RollSpent", function()
				if typeof(player) ~= "Instance" or not player:IsA("Player") then return end
				local q = pendingRoll[player]
				if not q then q = {} pendingRoll[player] = q end
				local t = os.clock()
				table.insert(q, t)
				task.delay(3, function()
					guard("rollFallback", function()
						local qq = pendingRoll[player]
						local i = qq and table.find(qq, t)
						if i then table.remove(qq, i) add(player, "roll:Unknown:?", "BlessingRolled", fields("Unknown", "unknown", nil)) end
					end)
				end)
			end)
		end)
	else warn("[SOPAnalytics] RollSpent not found: BlessingRolled off") end
end)
task.spawn(function()
	local rolled = SSS:WaitForChild("SOPBlessingRolled", 60)
	if rolled and rolled:IsA("BindableEvent") then
		rolled.Event:Connect(function(player, name, isNew)
			guard("SOPBlessingRolled", function()
				if typeof(player) ~= "Instance" or not player:IsA("Player") then return end
				local q = pendingRoll[player]
				if not (q and #q > 0) then return end -- only real rolls (a RollSpent in the last 3 s), never a test trigger
				table.remove(q, 1)
				local rar = rarityOf(name)
				local nw = isNew == true and "new" or "duplicate"
				add(player, "roll:" .. rar .. ":" .. nw, "BlessingRolled", fields(rar, nw, nil))
				say(player, "roll counted: " .. rar .. " " .. nw .. " (sent in the next batch)")
			end)
		end)
	else warn("[SOPAnalytics] SOPBlessingRolled not found: rolls logged as Unknown rarity") end
end)

-- ===== client note: How to Play closed (the only client signal; accepted once, only for a tracked new player at step 2) =====
remote = RS:FindFirstChild("SOPAnalyticsRemote")
if not (remote and remote:IsA("RemoteEvent")) then
	remote = Instance.new("RemoteEvent")
	remote.Name = "SOPAnalyticsRemote"
	remote.Parent = RS
end
local htpSeen = setmetatable({}, { __mode = "k" })
remote.OnServerEvent:Connect(function(player, what)
	guard("remote", function()
		if what ~= "htp_closed" or htpSeen[player] then return end
		htpSeen[player] = true
		local s = ob[player]
		if s and s.step == 2 and player:GetAttribute("InRound") ~= true then step(player, 3, fields("closed", nil, nil)) end
	end)
end)

-- ===== tester debug echo: /sopadebug (OFF by default; only echoes this player's own events to their client output) =====
local function toggleEcho(player)
	if not (player and TESTERS[player.UserId]) then return end
	echo[player] = not echo[player] or nil
	pcall(function() remote:FireClient(player, "dbg", "debug echo " .. (echo[player] and "ON" or "OFF")
		.. " | funnel step " .. tostring(ob[player] and ob[player].step or "-") .. " | dropped " .. dropped .. " | errors " .. errCount) end)
end
pcall(function()
	local TCS = game:GetService("TextChatService")
	if TCS:FindFirstChild("SOPAnalyticsDebugCommand") then return end
	local cmd = Instance.new("TextChatCommand")
	cmd.Name = "SOPAnalyticsDebugCommand"
	cmd.PrimaryAlias = "/sopadebug"
	pcall(function() cmd.AutocompleteVisible = false end)
	cmd.Triggered:Connect(function(source)
		guard("debugCmd", toggleEcho, source and Players:GetPlayerByUserId(source.UserId))
	end)
	cmd.Parent = TCS
end)

-- ===== players =====
Players.PlayerRemoving:Connect(function(player)
	guard("leave", function()
		local r = inRound[player]
		if r and not r.done and r.id == roundId and not roundOver then endRound(player, "left") end
		flush(player)
	end)
end)
for _, p in ipairs(Players:GetPlayers()) do guard("hook", hookPlayer, p) end
Players.PlayerAdded:Connect(function(p) guard("hook", hookPlayer, p) end)
````

## s0231-part-1

Path: `ServerScriptService/SOPArenaLookNov10.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `658c4a5da136f783a9405164c6ae83953b4093b8ab24992614228497933bb381`.

````lua
-- SOPArenaLookNov10 (Tab, Nov 10 2026). the owner 8:23 PM Nov 10 (round arena): "the water is way too turquoise + the outer layers
-- don't fit at all like the decorations do not fit with the water and look too forcibly there, put better fog at the ends".
-- LOOKS ONLY, behind ReplicatedStorage.ArenaLookNov10 (BoolValue). false (or missing) = this script does nothing = v1006 look.
--  1) WATER: deeper, less turquoise ocean blue. WaterTerrain (locked, not edited) sets Terrain.WaterColor once at server start;
--     this sets the Terrain water look right AFTER it (it waits for WaterTerrain's SOPSeaHalf attribute). Everything that copies
--     the water colour (the rise sheet, the flood skirt, RoundSystem's ring parts) reads Terrain.WaterColor, so it follows.
--     The rise, its timing, the kill plane and drowning are NOT touched. StarterPlayerScripts.SOPArenaLookNov10Client sets the same
--     values on each screen too (no flash of the place file's turquoise on join).
--  2) EDGE DECOR (Workspace.SOPWaterDecor): the 8 pieces that only make sense under water (clownfish, anchor, chest, coral reef,
--     pearl shell, submarine, octopus, shark) are taken out of the scene (moved to ServerStorage.SOPArenaLookNov10_Removed, not
--     deleted). The 4 that belong on the surface (2 whales, 2 turtles) are smaller, further out and sunk so they read as
--     swimming in the sea, not toys standing on it; they ride the flood up like before (lifted here, see below).
--  3) EDGE FOG (Lighting.SOPEdgeFog, an Atmosphere): colour matched to the new water + sky, a little LESS density on the arena
--     and MORE offset so the far sea and the horizon melt into the sky. No blur, no graphics-quality changes.
-- Old values are kept as attributes on this script (Old_*) and in files/game/ARENA_LOOK_NOV10.md.
-- ROLLBACK: ReplicatedStorage.ArenaLookNov10.Value = false (next server).
-- v2 (Tab, Nov 10 2026 9:30 PM, behind ReplicatedStorage.ArenaLookNov10b, needs ArenaLookNov10 on too). the owner 9:28 PM Nov 10:
-- "water is too damn blue it needs to be a nice colorful blue but not too turquoise ... the decorations are trash cuz legit js can't
-- at all see them too far away and foggy YET I can still see the end portions of the water esp in the opening cutscene".
--  a) WATER: bright, colourful ocean blue 30,124,200 (T .3, R .3), between the old turquoise and v1 navy 16,72,122.
--  b) DECOR: all 12 sea toys (incl. the 2 whales + 2 turtles) go to ServerStorage.SOPArenaLookNov10_Removed (not deleted).
--  c) SEA STACKS: 12 tall rock sea stacks + 1 sea arch made of plain Terrain (Limestone / Sandstone bands, Rock at the waterline) rise
--     out of the sea all around the arena, 440+ studs outside the barriers, tops 100-340 high. They are terrain, so they simply stand
--     there and the flood rises around them (the 4 small ones go under at the very end of a flood; the big ones always show).
--     Built once at server start, right after WaterTerrain + SOPSeaRing have made the sea. No parts, no meshes, no uploads.
--  d) FOG: softer haze (density .30) so the stacks read clearly; colour matched to the sky. The far end of the sea is now hidden by
--     StarterPlayerScripts.SOPArenaHorizonNov10b (a flat water ring from the sea edge out to the horizon), not by thick fog.
-- ROLLBACK v2 only: ReplicatedStorage.ArenaLookNov10b.Value = false (v1011 look). Everything: ArenaLookNov10 = false (v1006 look).
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local ServerStorage = game:GetService("ServerStorage")
local Terrain = Workspace.Terrain

local sw = RS:FindFirstChild("ArenaLookNov10")
if not (sw and sw:IsA("BoolValue") and sw.Value) then
	Workspace:SetAttribute("SOPArenaLookReady", true)
	return
end

local CX, CZ = 200, 0 -- arena centre (same as WaterTerrain)
local sw2 = RS:FindFirstChild("ArenaLookNov10b")
local V2 = (sw2 and sw2:IsA("BoolValue") and sw2.Value) == true
-- LookFixNov10d (Tab, Nov 10 2026 11:30 PM; the owner 11:29 PM: "the decoration barely fit in at all and overall look ugly"): with
-- ReplicatedStorage.LookFixNov10d = true the terrain sea stacks + arch (section 4) are NOT built: a clean open ocean. Their code
-- and numbers stay below (stored, not deleted). The haze goes back to v1011's 2.0 (from 1.6) to soften the far horizon now that
-- no stacks need to read. LookFixNov10d = false -> v1014 exactly.
local sw3 = RS:FindFirstChild("LookFixNov10d")
local LOOKD = (sw3 and sw3:IsA("BoolValue") and sw3.Value) == true

-- 1) water ------------------------------------------------------------------------------------------------------------
local WATER = {
	WaterColor = Color3.fromRGB(16, 72, 122),  -- was 12,120,140 (WaterTerrain) / 10,126,150 (place file): turquoise
	WaterTransparency = 0.2,                   -- was 0.35 (place file 0.27)
	WaterReflectance = 0.06,                   -- was 0.35 (place file 0.4); less pale sky mirrored = deeper blue
}
if V2 then -- v2: bright colourful ocean blue (v1 16,72,122 read as too dark / "too damn blue")
	WATER = { WaterColor = Color3.fromRGB(30, 124, 200), WaterTransparency = 0.3, WaterReflectance = 0.06 }
end
local t0 = os.clock()
while Workspace:GetAttribute("SOPSeaHalf") == nil and os.clock() - t0 < 60 do task.wait(0.1) end
for k, v in pairs(WATER) do
	pcall(function()
		script:SetAttribute("Old_" .. k, Terrain[k])
		Terrain[k] = v
	end)
end

-- 3) fog ----------------------------------------------------------------------------------------------------------------
local FOG = {
	Density = 0.36,                            -- was 0.42 (arena a bit clearer)
	Offset = 0.32,                             -- was 0.10 (far sea + horizon blend into the sky)
	Haze = 2.0,                                -- was 1.8
	Color = Color3.fromRGB(196, 216, 238),     -- was 205,220,232 (a touch bluer, matches the sky)
	Decay = Color3.fromRGB(118, 156, 198),     -- was 150,180,200 (blue, matches the deeper water)
	Glare = 0,                                 -- was 0
}
if V2 then -- v2: the horizon ring hides the sea's end now, so the haze can be lighter and the sea stacks read clearly
	FOG = {
		Density = 0.36,                        -- v1 0.36 (v1006 0.42)
		Offset = 0.32,                         -- v1 0.32 (v1006 0.10)
		Haze = 1.6,                            -- v1 2.0 (v1006 1.8)
		Color = Color3.fromRGB(198, 222, 244), -- v1 196,216,238: the sky's horizon blue
		Decay = Color3.fromRGB(126, 170, 214), -- v1 118,156,198: follows the brighter water
		Glare = 0,
	}
	if LOOKD then FOG.Haze = 2.0 end -- LookFixNov10d: v2 1.6 -> 2.0 (softer far horizon; the arena is near, so it stays crisp)
end
local atmos = Lighting:FindFirstChild("SOPEdgeFog")
if atmos and atmos:IsA("Atmosphere") then
	for k, v in pairs(FOG) do
		pcall(function()
			script:SetAttribute("OldFog_" .. k, atmos[k])
			atmos[k] = v
		end)
	end
end

-- 2) edge decor ---------------------------------------------------------------------------------------------------------
-- SOPWaterDecorRise is a protected Water script and is NOT edited. So the pieces we keep are COPIES in a new folder
-- (Workspace.SOPWaterDecorNov10) that this script lifts with the flood the same way SOPWaterDecorRise does, and ALL 12 originals
-- go to ServerStorage.SOPArenaLookNov10_Removed (SOPWaterDecorRise then only moves pieces nobody can see).
local REMOVE = { PoissonClown = true, Ancre = true, CoffreTresor = true, RecifCorail = true, CoquillagePerle = true,
	SousMarin = true, Pieuvre = true, Requin = true }
local KEEP_SCALE = 0.8       -- of the current size
local KEEP_AXIS = 560        -- distance from the arena centre along the piece's side (was ~505-512); the sea ends at 640
local ABOVE = 0.4            -- share of the (scaled) height that stays above the water line (was all of it)
local SEA_Y = 0
local folder = Workspace:FindFirstChild("SOPWaterDecor")
local pieces = {} -- [copy] = base CFrame at sea level
if folder then
	local bin = ServerStorage:FindFirstChild("SOPArenaLookNov10_Removed")
	if not bin then bin = Instance.new("Folder") bin.Name = "SOPArenaLookNov10_Removed" bin.Parent = ServerStorage end
	local keep = Instance.new("Folder")
	keep.Name = "SOPWaterDecorNov10"
	for _, p in ipairs(folder:GetChildren()) do
		local kind = string.match(p.Name, "^(%a+)")
		if p:IsA("BasePart") and not V2 and not (kind and REMOVE[kind]) then
			pcall(function()
				local c = p:Clone()
				local cf, sz = p.CFrame, p.Size
				local nsz = sz * KEEP_SCALE
				local pos = cf.Position
				local dx, dz = pos.X - CX, pos.Z - CZ
				if math.abs(dx) >= math.abs(dz) then
					dx = (dx >= 0 and 1 or -1) * KEEP_AXIS
				else
					dz = (dz >= 0 and 1 or -1) * KEEP_AXIS
				end
				local y = SEA_Y + nsz.Y * ABOVE - nsz.Y / 2   -- centre height so ABOVE of it shows above the water line
				c.Anchored = true
				c.CanCollide = false
				c.CanTouch = false
				c.CanQuery = false
				c.CastShadow = false
				c.Size = nsz
				c.CFrame = CFrame.new(CX + dx, y, CZ + dz) * (cf - cf.Position)
				c.Parent = keep
				pieces[c] = c.CFrame
			end)
		end
		p.Parent = bin
	end
	keep.Parent = Workspace
end

Workspace:SetAttribute("SOPArenaLookReady", true)

-- 4) v2 sea stacks (terrain) -------------------------------------------------------------------------------------------
-- { x, z, base radius, top height, lean x, lean z, seed }. Every one is 440+ studs outside the barrier walls (355 from the centre).
local STACKS = {
	{ 723, 18, 53, 300, 10.9, 5.1, 11 },
	{ 701, 391, 46, 250, -10.1, -3.7, 12 },
	{ 375, 540, 60, 320, -7.8, 13.5, 13 },
	{ 13, 514, 44, 230, 4.8, -8.3, 14 },
	{ -315, 322, 55, 290, 6.6, 11.4, 15 },
	{ -349, 0, 64, 340, 14.2, 2.5, 16 },
	{ -296, -310, 41, 220, -7.9, 2.9, 17 },
	{ 716, -403, 51, 270, 0.0, 12.0, 18 },
	{ 728, 84, 20, 120, 0, 0, 21 },
	{ 439, 536, 22, 130, 0, 0, 22 },
	{ -351, -77, 24, 110, 0, 0, 23 },
	{ 711, -511, 18, 100, 0, 0, 24 }
}
local ARCH = { -- the sea arch: two legs, then a bridge of rock between their tops
	{ -66, -529, 28, 175, 0, 0, 31 },
	{ -159, -471, 28, 165, 0, 0, 32 }
}
local function H(s, i) local v = math.sin(s * 12.9898 + i * 78.233) * 43758.5453 return v - math.floor(v) end
local function buildStack(st, T, M)
	local x, z, r0, h, lx, lz, seed = st[1], st[2], st[3], st[4], st[5], st[6], st[7]
	local i, y = 0, -20
	local lastr, lastox, lastoz = r0, 0, 0
	while y < h - 6 do
		local t = math.max(y, 0) / h
		i += 1
		local r = r0 * (1 - 0.32 * t) * (0.86 + 0.28 * H(seed, i))
		local ox = lx * t * t + (H(seed, i + 100) - 0.5) * r0 * 0.16
		local oz = lz * t * t + (H(seed, i + 200) - 0.5) * r0 * 0.16
		local band = math.floor((y + 20) / 24)
		local mat = (y < 6) and M.Rock or ((t < 0.8 and H(seed, band + 800) < 0.3) and M.Sandstone or M.Limestone)
		T:FillCylinder(CFrame.new(x + ox, y + 5, z + oz), 12, r, mat)
		if y > 10 and H(seed, i + 300) < 0.3 then
			local an = 2 * math.pi * H(seed, i + 400)
			T:FillBall(Vector3.new(x + ox + math.cos(an) * r * 0.75, y + 4, z + oz + math.sin(an) * r * 0.75), r * 0.42, mat)
		end
		lastr, lastox, lastoz = r, ox, oz
		y += 10
	end
	T:FillBall(Vector3.new(x + lastox, h - 8, z + lastoz), lastr * 0.85, M.Limestone)
	for k = 1, 4 do -- a few boulders at the waterline
		local an = 2 * math.pi * H(seed, k + 500)
		local dd = r0 * (1.0 + 0.3 * H(seed, k + 600))
		T:FillBall(Vector3.new(x + math.cos(an) * dd, 1, z + math.sin(an) * dd), r0 * (0.18 + 0.14 * H(seed, k + 700)), M.Rock)
	end
end
if V2 and not LOOKD then
	task.spawn(function()
		-- after SOPSeaRing has widened the sea (it sets SOPSeaOuterHalf), so nothing ever fills water over the rock
		local t1 = os.clock()
		while Workspace:GetAttribute("SOPSeaOuterHalf") == nil and os.clock() - t1 < 30 do task.wait(0.1) end
		local M = Enum.Material
		local ok, err = pcall(function()
			-- warm sunny cliff colours (terrain had only water before this, so nothing else changes colour)
			Terrain:SetMaterialColor(M.Limestone, Color3.fromRGB(226, 204, 170))
			Terrain:SetMaterialColor(M.Sandstone, Color3.fromRGB(206, 150, 108))
			Terrain:SetMaterialColor(M.Rock, Color3.fromRGB(132, 120, 110))
			for _, st in ipairs(STACKS) do buildStack(st, Terrain, M) end
			for _, st in ipairs(ARCH) do buildStack(st, Terrain, M) end
			local l1, l2 = ARCH[1], ARCH[2]
			for k = 0, 12 do
				local f = k / 12
				local bx = l1[1] + (l2[1] - l1[1]) * f
				local bz = l1[2] + (l2[2] - l1[2]) * f
				local by = (l1[4] + (l2[4] - l1[4]) * f) - 14 + math.sin(math.pi * f) * 32
				Terrain:FillBall(Vector3.new(bx, by, bz), 21 - 3 * math.sin(math.pi * f), (k % 4 == 0) and M.Sandstone or M.Limestone)
			end
		end)
		if not ok then warn("[SOPArenaLookNov10] sea stacks: " .. tostring(err)) end
		Workspace:SetAttribute("SOPSeaStacksNov10b", ok)
	end)
end

-- lift the kept pieces with the sudden-death flood (reads RoundSystem's RisingWaterRing parts, like SOPWaterDecorRise / WaterTerrain)
if next(pieces) then
	local TweenService = game:GetService("TweenService")
	local rings, pending, lastLift = {}, false, 0
	local function apply()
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
		local lift = 0
		if top then lift = math.max(0, math.floor(top / 4 + 0.5) * 4 - SEA_Y) end
		if lift == lastLift then return end
		local dur = (lift > lastLift) and 0.9 or 1.5
		lastLift = lift
		for p, base in pairs(pieces) do
			if p.Parent then
				pcall(function()
					TweenService:Create(p, TweenInfo.new(dur, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { CFrame = base + Vector3.new(0, lift, 0) }):Play()
				end)
			end
		end
	end
	local function queue() if not pending then pending = true task.defer(apply) end end
	local function hookRing(p)
		if rings[p] or not p:IsA("BasePart") or p.Name ~= "RisingWaterRing" then return end
		rings[p] = true
		p:GetPropertyChangedSignal("CFrame"):Connect(queue)
		p:GetPropertyChangedSignal("Size"):Connect(queue)
		p.AncestryChanged:Connect(queue)
		queue()
	end
	local function watch(holder)
		for _, c in ipairs(holder:GetChildren()) do hookRing(c) end
		holder.ChildAdded:Connect(hookRing)
	end
	pcall(watch, Workspace)
	local arena = Workspace:FindFirstChild("Arena") or Workspace:WaitForChild("Arena", 30)
	if arena then pcall(watch, arena) end
	-- safety net, same as SOPWaterDecorRise: re-read every 2 s (4 parts)
	task.spawn(function()
		while true do
			task.wait(2)
			queue()
		end
	end)
end

````

## s0232-part-1

Path: `ServerScriptService/SOPBalanceNov10Server.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `6ea2cdabf53a374f218084304c2039a6c49934aea8ad73b24122a488a1e9174f`.

````lua
-- SOPBalanceNov10Server (ServerScriptService, Script) - Tab, Nov 10 2026. the owner 2:28 PM: balance all 17 blessings for the damage %
-- game, "the higher rarity the better but they should all still be good", only stats + cooldowns. The numbers live in ONE table,
-- ReplicatedStorage.BalanceNov10Config (old v999 value + new value for each). This script writes them into the live server tables
-- the blessing scripts already read every time they act (KitAbilities, each blessing server's CFG, Necromancer's V2, Infinity's and
-- Seraph's shared configs, CombatUtil). It changes no behaviour, visuals or controls.
-- SWITCH: ReplicatedStorage.BalanceNov10 (BoolValue, made true if missing). false = every value goes back to what it was before this
-- script touched it (= the v999 numbers), instantly; true again = the new numbers. Harness handle: _G.SOPBalanceNov10 (read only).
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")

local Cfg = require(RS:WaitForChild("BalanceNov10Config", 30))
local switch = RS:FindFirstChild(Cfg.SWITCH)
if not switch then
	switch = Instance.new("BoolValue")
	switch.Name = Cfg.SWITCH
	switch.Value = true
	switch.Parent = RS
end

local roots = {}
local function root(t)
	if roots[t] ~= nil then return roots[t] end
	local r
	if t == "KA" then local m = RS:FindFirstChild("KitAbilities") if m then local ok, v = pcall(require, m) if ok then r = v end end
	elseif t == "INF" then local m = RS:FindFirstChild("InfinitySingularityConfig") if m then local ok, v = pcall(require, m) if ok then r = v end end
	elseif t == "SER" then local m = RS:FindFirstChild("SeraphFlightCore") if m then local ok, v = pcall(require, m) if ok then r = v end end
	elseif t == "CU" then local m = SSS:FindFirstChild("CombatUtil") if m then local ok, v = pcall(require, m) if ok then r = v end end
	elseif t:sub(1, 2) == "G:" then local v = rawget(_G, t:sub(3)) if type(v) == "table" then r = v end end
	if type(r) == "table" then roots[t] = r return r end
	return nil
end
local function holder(e)
	local r = root(e.t)
	if not r then return nil end
	for i = 1, #e.path - 1 do r = r[e.path[i]] if type(r) ~= "table" then return nil end end
	return r, e.path[#e.path]
end

local state = { applied = 0, missing = {}, on = nil, snap = {} }
local function apply(on)
	local n, missing = 0, {}
	for i, e in ipairs(Cfg.entries) do
		local tag = e.t:sub(1, 2) == "G:" and "G" or e.t
		if Cfg.SERVER[tag] then
			local h, k = holder(e)
			if h then
				if state.snap[i] == nil then
					local cur = h[k]
					state.snap[i] = { v = cur }
					if cur ~= e.old and not (cur == nil and e.old == 0) then
						warn(string.format("[BalanceNov10] %s %s: live value %s, expected %s (kept as the rollback value)", e.b, e.what, tostring(cur), tostring(e.old)))
					end
				end
				if on then h[k] = e.new else h[k] = state.snap[i].v end
				n += 1
			else
				table.insert(missing, e.b .. " / " .. e.what)
			end
		end
	end
	state.applied, state.missing, state.on = n, missing, on
	return n, missing
end

-- the blessing servers publish their handles as they boot; wait for them (max ~60 s), then apply, then keep the switch live
-- (applied at once for what is there, then re-applied every 0.5 s for the first 60 s: a handle that boots late gets its numbers, and a
-- script that writes its own default at load after us is corrected - e.g. BerserkerRageServer sets CombatUtil.BERSERKER_KNOCKBACK)
switch:GetPropertyChangedSignal("Value"):Connect(function() apply(switch.Value) end)
_G.SOPBalanceNov10 = { state = state, apply = apply, Cfg = Cfg }
local n, missing = apply(switch.Value)
local t0 = os.clock()
while os.clock() - t0 < 60 do
	task.wait(0.5)
	n, missing = apply(switch.Value)
	if #missing == 0 and os.clock() - t0 > 10 then break end
end
if #missing > 0 then warn("[BalanceNov10] not found: " .. table.concat(missing, ", ")) end
print(string.format("[BalanceNov10] %s: %d numbers set (%d not found)", switch.Value and "ON" or "OFF", n, #missing))
````

## s0233-part-1

Path: `ServerScriptService/SOPBlessingCutsceneServer.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `ce22c52bcd655e8c7df9ef42d5ccb60d1831347902ee013507ae9efc82eef9d1`.

````lua
-- SOPBlessingCutsceneServer (Tab, Oct 24 2026, SOP Test v470+): the server half of the LEGENDARY / MYTHICAL / CELESTIAL blessing
-- draw cutscenes (the owner 12:27 AM: "for every legendary kit and above, make a cutscene for them like you did with Infinity").
-- Infinity keeps its own cutscene (StarterPlayerScripts.SOPRollCutscene + ServerScriptService.SOPRollCutsceneServer), untouched.
-- How a roll is seen: SOPRollCutsceneServer already watches every roll (its read-only InventoryManager.hasKit observer + RollSpent).
-- For any blessing that is NOT its own (Infinity), it now fires ServerScriptService.SOPBlessingRolled(player, name, isNew) - one
-- added line; its Infinity path is unchanged. This script owns that BindableEvent, keeps only the blessings that have a scene here,
-- and fires ReplicatedStorage.SOPBlessingCutscene to that player; StarterPlayerScripts.SOPBlessingCutscenes plays it.
-- Every roll of a cutscene blessing plays its cutscene; the NEW! stamp shows only the first time (not owned before the roll).
-- OWNER TEST: type /cutscene <name> in chat (only the owner <owner user id> and the test alt SOP_Tester8), e.g. /cutscene judas,
-- /cutscene keyboard, /cutscene phoenix ... Add " old" to see it without the NEW stamp. "/cutscene infinity" plays Infinity's own.
-- Nothing is saved, no roll is spent.
-- v485: "/chronoscutscene" plays the NEW Chronos part-1 cutscene (same testers, same rules as /cutscene chronos).
-- AVATARS: every scene uses a plain default R6 placeholder built on the client. When a blessing gets its real 3D avatar, put its name
-- in AVATAR_RIGS below (the model is copied as-is from ServerStorage.KitRigs into ReplicatedStorage.SOPBlessingCutsceneRigs) and set
-- that scene's `avatar` field (one line in its ModuleScript) to the same name.
-- ROLLBACK: disable this Script and StarterPlayerScripts.SOPBlessingCutscenes. Nothing else depends on them.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")

-- blessing -> its scene name on the client (the ModuleScript under SOPBlessingCutscenes)
local SCENES = {
	Judas = "Judas",
	["Keyboard Warrior"] = "KeyboardWarrior",
	Phoenix = "Phoenix",
	Berserker = "Berserker",
	Necromancer = "Necromancer",
	Seraph = "Seraph",
	Chronos = "Chronos",
	Infinity = "Infinity", -- v2 (Nov 3): Infinity's draw cutscene is now a 2D scene here too (its old 3D one is in ServerStorage.SOPCutscene_Old)
}
-- what an owner can type after /cutscene
local ALIASES = {
	judas = "Judas", keyboard = "Keyboard Warrior", keyboardwarrior = "Keyboard Warrior", kw = "Keyboard Warrior",
	phoenix = "Phoenix", berserker = "Berserker", berkserker = "Berserker", necromancer = "Necromancer", necro = "Necromancer",
	seraph = "Seraph", chronos = "Chronos", infinity = "Infinity", inf = "Infinity",
}
local AVATAR_RIGS = { "Keyboard Warrior", "Phoenix", "Judas", "Berserker", "Infinity", "Necromancer", "Seraph", "Chronos" } -- v2 (Nov 3): the reveal screen shows each real rig (idle)
local TESTERS = { [<owner user id>] = true, [11820914401] = true } -- the owner (KryptonationYT) + alt SOP_Tester8
local TESTER_NAMES = { SOP_Tester8 = true }
local TEST_ALIAS = "/cutscene"
local CHRONOS_ALIAS = "/chronoscutscene"

local remote = RS:FindFirstChild("SOPBlessingCutscene")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "SOPBlessingCutscene"
	remote.Parent = RS
end
local rolled = SSS:FindFirstChild("SOPBlessingRolled")
if not rolled then
	rolled = Instance.new("BindableEvent")
	rolled.Name = "SOPBlessingRolled"
	rolled.Parent = SSS
end

local Catalog = nil
pcall(function() Catalog = require(RS:WaitForChild("BlessingCatalog", 10)) end)
local function rarityOf(name)
	local b = Catalog and Catalog.get and Catalog.get(name)
	return b and b.rarity or nil
end
local HIGH = { LEGENDARY = true, MYTHICAL = true, CELESTIAL = true }

-- LAG PASS 2 (Tab, Nov 10 2026, the owner: "SUPER SUPER laggy ... minimize unnecessary stuff ... looks the same visually yet takes up
-- less lag"): the 8 cutscene avatars below used to be copied into ReplicatedStorage.SOPBlessingCutsceneRigs at server start, so
-- EVERY player was sent all of them when they joined (~1.7 MB of rig data), even though a player only ever sees the one they roll.
-- Now a rig is sent only to the player whose cutscene is about to play, into their own PlayerGui.SOPCutsceneRigStore (a hidden
-- ScreenGui that survives respawns), right BEFORE the cutscene is fired, so it is in their hands by the time the scene builds
-- (on a roll the scene first waits for the reel to stop). StarterPlayerScripts.SOPBlessingCutscenes copies it from there into
-- its own (local) ReplicatedStorage.SOPBlessingCutsceneRigs, where the scenes read it exactly as before. If it is somehow not there,
-- the client asks again ("rig"), and as a last resort asks for the old path (that one rig into the shared folder, as before).
-- SWITCH: ReplicatedStorage.SOPCutsceneRigsOnDemand (BoolValue, default true). false at server start = the old behaviour.
local RIGS_ON_DEMAND = true
do
	local flag = RS:FindFirstChild("SOPCutsceneRigsOnDemand")
	if not flag then
		flag = Instance.new("BoolValue")
		flag.Name = "SOPCutsceneRigsOnDemand"
		flag.Value = true
		flag.Parent = RS
	end
	RIGS_ON_DEMAND = flag.Value == true
end

-- real avatars (none yet): copied as-is, scripts stripped, where the client can see them
task.spawn(function()
	if #AVATAR_RIGS == 0 then return end
	if RIGS_ON_DEMAND then return end -- LAG PASS 2: sent per player instead (sendRig below)
	local folder = RS:FindFirstChild("SOPBlessingCutsceneRigs") or Instance.new("Folder")
	folder.Name = "SOPBlessingCutsceneRigs"
	local rigs = SS:WaitForChild("KitRigs", 30)
	for _, name in ipairs(AVATAR_RIGS) do
		local src = rigs and rigs:FindFirstChild(name)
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

-- v498 (the owner 9:57 AM Oct 25 "Fix all of the bugs", bug 1): while a cutscene is on a player's screen they carry attribute
-- SOPCutsceneUntil (server time); RoundSystem waits for it / lets them sit the round out instead of yanking them onto a pillar.
-- Set here when a scene is sent (and when the client says Infinity's own scene is up), kept alive by the client every few
-- seconds while it plays or waits on Tap to continue, cleared when the client says it closed. Never longer than CS_MAX_HOLD
-- from its start (an idle player on a reveal holds a round for at most that), and it lapses CS_ALIVE s after the client's last word.
local CS_ATTR, CS_ALIVE, CS_MAX_HOLD = "SOPCutsceneUntil", 25, 180
local csSince = setmetatable({}, { __mode = "k" })
local function csMark(player, fresh)
	if not (player and player.Parent == Players) then return end
	local now = workspace:GetServerTimeNow()
	if fresh or not csSince[player] then csSince[player] = now end -- (a hold that ran out keeps its start until the client says closed)
	player:SetAttribute(CS_ATTR, math.min(now + CS_ALIVE, csSince[player] + CS_MAX_HOLD))
end
local function csClear(player)
	csSince[player] = nil
	if player and player.Parent == Players then player:SetAttribute(CS_ATTR, nil) end
end
local csLast = setmetatable({}, { __mode = "k" })
-- v509 (bug sweep Oct 26): the client's "cs on" could START a hold with no cutscene at all, so a hacked client could make every
-- round start wait 20 s for it and sit rounds out at will. A NEW hold now needs a scene this server just sent (csSince is set
-- by fire / the Infinity test) or a roll this player just spent (Infinity's own roll scene comes from SOPRollCutsceneServer,
-- right after RollSpent). Keep-alives for a hold that is already running work exactly as before.
local CS_START_WINDOW = 60
local csRollAt = setmetatable({}, { __mode = "k" })
task.spawn(function()
	local spent = SSS:WaitForChild("RollSpent", 30)
	if spent and spent:IsA("BindableEvent") then
		spent.Event:Connect(function(p) if typeof(p) == "Instance" then csRollAt[p] = os.clock() end end)
	end
end)
remote.OnServerEvent:Connect(function(player, what, on)
	if what ~= "cs" then return end
	local t = os.clock()
	if on == true then
		if csLast[player] and t - csLast[player] < 1 then return end -- the client speaks every ~5 s; ignore floods
		if not csSince[player] and not (csRollAt[player] and t - csRollAt[player] < CS_START_WINDOW) then return end -- v509
		csLast[player] = t
		csMark(player, false)
	elseif on == false then
		csClear(player)
	end
end)

-- LAG PASS 2: the per-player rig store (same copy recipe as the old shared folder: cloned as-is, scripts stripped)
local isAvatar = {}
for _, n in ipairs(AVATAR_RIGS) do isAvatar[n] = true end
local rigTemplates = {} -- [name] = stripped copy (server only, never parented)
local function rigTemplate(name)
	local t = rigTemplates[name]
	if t then return t end
	local rigs = SS:FindFirstChild("KitRigs") or SS:WaitForChild("KitRigs", 10)
	local src = rigs and rigs:FindFirstChild(name)
	if not src then return nil end
	local ok, c = pcall(function() return src:Clone() end)
	if not (ok and c) then return nil end
	for _, d in ipairs(c:GetDescendants()) do
		if d:IsA("LuaSourceContainer") or d:IsA("BindableFunction") or d:IsA("BindableEvent") then d:Destroy() end
	end
	rigTemplates[name] = c
	return c
end
local function shareRig(name) -- the old path, for one rig: into the shared ReplicatedStorage folder
	if not isAvatar[name] then return false end
	local folder = RS:FindFirstChild("SOPBlessingCutsceneRigs")
	if folder and folder:FindFirstChild(name) then return true end
	local t = rigTemplate(name)
	if not t then return false end
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "SOPBlessingCutsceneRigs"
		folder.Parent = RS
	end
	t:Clone().Parent = folder
	return true
end
local function sendRig(player, name)
	if not (isAvatar[name] and player and player.Parent == Players) then return false end
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then return false end
	local store = pg:FindFirstChild("SOPCutsceneRigStore")
	if not store then
		store = Instance.new("ScreenGui")
		store.Name = "SOPCutsceneRigStore"
		store.ResetOnSpawn = false
		store.Enabled = false
		store.Parent = pg
	end
	if store:FindFirstChild(name) then return true end
	local t = rigTemplate(name)
	if not t then return false end
	t:Clone().Parent = store
	return true
end
local function giveRig(player, name)
	local ok, sent = pcall(sendRig, player, name)
	if not (ok and sent) then pcall(shareRig, name) end
end
if RIGS_ON_DEMAND then
	-- the client's fallback ask: ("rig", name, legacy) - a rig it should already have but cannot see
	local rigAsk = setmetatable({}, { __mode = "k" })
	remote.OnServerEvent:Connect(function(player, what, name, legacy)
		if what ~= "rig" or type(name) ~= "string" or not isAvatar[name] then return end
		local t = os.clock()
		local r = rigAsk[player]
		if not r or t - r.t > 10 then r = { t = t, n = 0 } rigAsk[player] = r end
		r.n += 1
		if r.n > 12 then return end
		if legacy == true then pcall(shareRig, name) else giveRig(player, name) end
	end)
end

local function fire(player, blessing, isNew, source)
	if not (player and player.Parent == Players) then return end
	local scene = SCENES[blessing]
	if not scene then return end
	pcall(csMark, player, true)
	if RIGS_ON_DEMAND then giveRig(player, blessing) end -- LAG PASS 2: the rig lands before the scene is fired
	pcall(function()
		remote:FireClient(player, { blessing = blessing, scene = scene, isNew = isNew == true, source = source, rarity = rarityOf(blessing) })
	end)
end

-- v2 (Nov 3): SOPRollCutsceneServer's own test command (/infinitycutscene) forwards here
do
	local fwd = SSS:FindFirstChild("SOPBlessingCutsceneFire") or Instance.new("BindableEvent")
	fwd.Name = "SOPBlessingCutsceneFire"
	fwd.Parent = SSS
	fwd.Event:Connect(function(player, name, isNew, source)
		if typeof(player) == "Instance" and type(name) == "string" then fire(player, name, isNew == true, source or "test") end
	end)
end

-- a real roll (SOPRollCutsceneServer saw KitHandler give this blessing; isNew = the player did not own it before the roll)
rolled.Event:Connect(function(player, name, isNew)
	if typeof(player) ~= "Instance" or type(name) ~= "string" then return end
	if not SCENES[name] then return end
	local r = rarityOf(name)
	if not HIGH[r] then return end
	-- the same extra guard Infinity uses: a Mythical/Celestial roll always leaves MythicPityCounter at 0 (KitHandler)
	if (r == "MYTHICAL" or r == "CELESTIAL") and (tonumber(player:GetAttribute("MythicPityCounter")) or 0) ~= 0 then return end
	fire(player, name, isNew == true, "roll")
end)

-- ===== owner-only test trigger: /cutscene <name> [old] =====
local lastCmd = setmetatable({}, { __mode = "k" })
local function isTester(p)
	return p and (TESTERS[p.UserId] == true or TESTER_NAMES[p.Name] == true)
end
local function onCommand(player, text)
	if not isTester(player) then return end
	local now = os.clock()
	if lastCmd[player] and now - lastCmd[player] < 1.5 then return end
	lastCmd[player] = now
	local arg = string.lower(tostring(text or ""))
	arg = string.gsub(arg, "^%s*/cutscene", "")
	local isNew = not (string.find(arg, "old", 1, true) or string.find(arg, "owned", 1, true))
	local words = {}
	for w in string.gmatch(arg, "%a+") do if w ~= "old" and w ~= "owned" then table.insert(words, w) end end
	local key = table.concat(words, "")
	-- v2 (Nov 3): "/cutscene infinity" plays Infinity's new 2D scene like every other blessing (via ALIASES)
	local name = ALIASES[key] or ALIASES[words[1] or ""]
	if name then fire(player, name, isNew, "test") end
end
pcall(function()
	local TCS = game:GetService("TextChatService")
	if TCS:FindFirstChild("SOPBlessingCutsceneCommand") then return end
	local cmd = Instance.new("TextChatCommand")
	cmd.Name = "SOPBlessingCutsceneCommand"
	cmd.PrimaryAlias = TEST_ALIAS
	pcall(function() cmd.AutocompleteVisible = false end) -- v509: owner-only test command; keep it out of every player's "/" list
	cmd.Triggered:Connect(function(source, text)
		local p = source and Players:GetPlayerByUserId(source.UserId)
		onCommand(p, text)
	end)
	cmd.Parent = TCS
end)
local function onChronos(player)
	if not isTester(player) then return end
	local now = os.clock()
	if lastCmd[player] and now - lastCmd[player] < 1.5 then return end
	lastCmd[player] = now
	fire(player, "Chronos", true, "test")
end
pcall(function()
	local TCS = game:GetService("TextChatService")
	if TCS:FindFirstChild("SOPChronosCutsceneCommand") then return end
	local cmd = Instance.new("TextChatCommand")
	cmd.Name = "SOPChronosCutsceneCommand"
	cmd.PrimaryAlias = CHRONOS_ALIAS
	pcall(function() cmd.AutocompleteVisible = false end) -- v509: owner-only test command; keep it out of every player's "/" list
	cmd.Triggered:Connect(function(source, text)
		local p = source and Players:GetPlayerByUserId(source.UserId)
		onChronos(p)
	end)
	cmd.Parent = TCS
end)
local function hookChat(p)
	p.Chatted:Connect(function(msg)
		local m = string.lower(tostring(msg))
		if string.sub(m, 1, #CHRONOS_ALIAS) == CHRONOS_ALIAS and (#m == #CHRONOS_ALIAS or string.sub(m, #CHRONOS_ALIAS + 1, #CHRONOS_ALIAS + 1) == " ") then
			onChronos(p)
			return
		end
		if string.sub(m, 1, #TEST_ALIAS) == TEST_ALIAS and (#m == #TEST_ALIAS or string.sub(m, #TEST_ALIAS + 1, #TEST_ALIAS + 1) == " ") then
			onCommand(p, msg)
		end
	end)
end
for _, p in ipairs(Players:GetPlayers()) do hookChat(p) end
Players.PlayerAdded:Connect(hookChat)
````

## s0234-part-1

Path: `ServerScriptService/SOPBlessingFXRelay.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `229b949e84718ac7c491d54cd41c4ca9cf7f65387ddb1c27c5bf3aa7d46791b3`.

````lua
-- SOPBlessingFXRelay (Tab, SOP Test, Nov 10 2026, overnight blessing-FX helper #9). LOOKS ONLY.
-- Seraph's Glide (and the other KitAbilityHandler blessings) send no signal the other players' screens can hear: the only
-- "it worked" moment is the server-side BindableEvent ServerScriptService.AbilityFX.Cast. This script listens to that event
-- (read-only, beside AbilityFX) and passes (who, blessing, kind, position, duration) to every client on a NEW RemoteEvent
-- ReplicatedStorage.SOPBlessingFXCast, which StarterPlayerScripts.SOPBlessingFXPlus draws from. It never changes damage,
-- knockback, cooldowns, durations or what any ability does, and it never listens to anything a client sends.
-- ROLLBACK: ServerScriptService.SOPBlessingFXRelay.Disabled = true (SOPBlessingFXPlus then simply never hears a glide).
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")

local remote = RS:FindFirstChild("SOPBlessingFXCast")
if not (remote and remote:IsA("RemoteEvent")) then
	remote = Instance.new("RemoteEvent")
	remote.Name = "SOPBlessingFXCast"
	remote.Parent = RS
end

local PASS = { glide = true, sloth_yawn = true, raise = true, bellyflop_impact = true, phoenix = true }
local lastAt = {}

local function relay(who, kitName, def, prePos)
	local kind = type(def) == "table" and def.kind or nil
	if type(kind) ~= "string" or not PASS[kind] then return end
	if typeof(who) ~= "Instance" then return end
	local now = os.clock()
	local key = tostring(who) .. kind
	if lastAt[key] and now - lastAt[key] < 0.25 then return end
	lastAt[key] = now
	local char = who:IsA("Player") and who.Character or who
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local pos = (typeof(prePos) == "Vector3" and prePos) or (root and root.Position) or nil
	local dur = type(def.duration) == "number" and def.duration or nil
	remote:FireAllClients(who, tostring(kitName or ""), kind, pos, dur)
end

task.spawn(function()
	local fx = SSS:WaitForChild("AbilityFX", 30)
	local ev = fx and fx:WaitForChild("Cast", 30)
	if not (ev and ev:IsA("BindableEvent")) then
		warn("[SOPBlessingFXRelay] AbilityFX.Cast not found; nothing to relay")
		return
	end
	ev.Event:Connect(function(...)
		local ok, err = pcall(relay, ...)
		if not ok then warn("[SOPBlessingFXRelay] " .. tostring(err)) end
	end)
end)

-- forget the throttle keys now and then (players come and go)
task.spawn(function()
	while true do
		task.wait(120)
		table.clear(lastAt)
	end
end)
````

## s0235-part-1

Path: `ServerScriptService/SOPCosmeticToggles.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `5ff17c2a76d0dd28c714e9146711c9b29967392a3e32c84e15eecfe1d662466a`.

````lua
-- SOPCosmeticToggles (Tab, SOP Test v317, Oct 18 2026, overnight). SERVER, LOOKS ONLY. One switch per cosmetic added on
-- the night of Oct 17-18, so any of them can be turned off without touching code or republishing an old backup:
--   ReplicatedStorage attribute  SOP_CalmWater  (v313 calmer water)      false = the v312 water (stronger foam/splash/waves,
--                                                                        full-screen rise blur + red flash) comes back
--   ReplicatedStorage attribute  SOP_SeaLife    (v314 seagulls + fish)    false = no gulls, no leaping fish
--   ReplicatedStorage attribute  SOP_AfterFlood (v315 rainbow)            false = no rainbow after a flooded round
-- All three are true in the place. In Studio: click ReplicatedStorage, untick the attribute in Properties, publish.
-- How: when the server starts (before anyone joins) SeaLife / AfterFlood just get Disabled, and CalmWater=false puts the
-- v312 copies kept in ServerStorage.SOPv313_Removed back in place of the v313 water scripts (the v313 ones are moved to
-- ServerStorage.SOPToggledOff, never deleted). Players get their copies of these scripts when they join, so a switch
-- flipped in a running server applies from the next server. Nothing here touches gameplay, data, rise or drowning.
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")

local function on(attr) return RS:GetAttribute(attr) ~= false end -- missing = on (as shipped)

local parked = nil
local function park(inst)
	if not parked then
		parked = SS:FindFirstChild("SOPToggledOff")
		if not parked then parked = Instance.new("Folder") parked.Name = "SOPToggledOff" parked.Parent = SS end
	end
	inst.Parent = parked
end

local function resolve(full) -- "StarterPlayer.StarterPlayerScripts.WaterFX" -> parent instance, short name
	local parts = string.split(full, ".")
	local ok, cur = pcall(function() return game:GetService(parts[1]) end)
	if not ok or not cur then return nil end
	for i = 2, #parts - 1 do
		cur = cur:FindFirstChild(parts[i])
		if not cur then return nil end
	end
	return cur, parts[#parts]
end

local report = {}
for _, n in ipairs({ "SOPSeaLife", "SOPAfterFlood" }) do
	if not on("SOP_" .. string.sub(n, 4)) then
		local s = game:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild(n)
		if s and s:IsA("LocalScript") then s.Disabled = true table.insert(report, n .. " off") end
	end
end

if not on("SOP_CalmWater") then
	local kept = SS:FindFirstChild("SOPv313_Removed")
	if kept then
		for _, old in ipairs(kept:GetChildren()) do
			if old:IsA("LuaSourceContainer") then
				local parent, short = resolve(old.Name)
				local cur = parent and parent:FindFirstChild(short)
				if cur and cur.ClassName == old.ClassName then
					local back = old:Clone()
					back.Name = short
					if back:IsA("LocalScript") or back:IsA("Script") then back.Disabled = cur.Disabled end
					for _, ch in ipairs(cur:GetChildren()) do ch:Clone().Parent = back end -- (sounds / values the script carried)
					park(cur)
					back.Parent = parent
					table.insert(report, short .. " -> v312")
				end
			end
		end
	end
end

RS:SetAttribute("SOP_TogglesApplied", #report > 0 and table.concat(report, ", ") or "all on")
if #report > 0 then print("[SOP] cosmetic switches: " .. table.concat(report, ", ")) end
````

## s0236-part-1

Path: `ServerScriptService/SOPDamagePercentServer.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `a4c4019a535477d318f34a0951467262d8ca6bd143216848ca8a650a840ebb9b`.

````lua
-- SOPDamagePercentServer (ServerScriptService, Script) - Tab, Nov 10 2026. the owner 12:42 + 12:47 PM: Smash Bros style damage %.
-- The % itself lives on each fighter model (attribute SOPDamagePct) and is raised by CombatUtil.dmgHit where a knock lands.
-- This script only RESETS it to 0: on spawn, on death (the water is still the only way to die), when InRound changes,
-- at round start and at intermission, and for every bot when it appears or dies. Switch: ReplicatedStorage.DamagePercent.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local CombatUtil = require(SSS:WaitForChild("CombatUtil", 10))
local ATTR = CombatUtil.DMG_ATTR or "SOPDamagePct"

local switch = RS:FindFirstChild("DamagePercent")
if not switch then
	switch = Instance.new("BoolValue")
	switch.Name = "DamagePercent"
	switch.Value = true
	switch.Parent = RS
end

local function setZero(m)
	if typeof(m) == "Instance" and m.Parent then
		if switch.Value then m:SetAttribute(ATTR, 0) else m:SetAttribute(ATTR, nil) end
	end
end

local watched = setmetatable({}, { __mode = "k" })
local function watch(m)
	if typeof(m) ~= "Instance" or not m:IsA("Model") then return end
	setZero(m)
	if watched[m] then return end
	watched[m] = true
	task.spawn(function()
		local hum = m:FindFirstChildOfClass("Humanoid") or m:WaitForChild("Humanoid", 8)
		if hum and hum:IsA("Humanoid") then
			hum.Died:Connect(function() setZero(m) end)
		end
	end)
end

local function hookPlayer(p)
	p.CharacterAdded:Connect(function(c) watch(c) end)
	if p.Character then watch(p.Character) end
	p:GetAttributeChangedSignal("InRound"):Connect(function() if p.Character then setZero(p.Character) end end)
end
for _, p in ipairs(Players:GetPlayers()) do hookPlayer(p) end
Players.PlayerAdded:Connect(hookPlayer)

local function hookBots(folder)
	if not folder or not folder:IsA("Folder") and not folder:IsA("Model") then return end
	for _, b in ipairs(folder:GetChildren()) do watch(b) end
	folder.ChildAdded:Connect(function(b) task.defer(watch, b) end)
end
local botsHooked = false
local function tryBots(c)
	if botsHooked then return end
	c = c or Workspace:FindFirstChild("Bots")
	if c and c.Name == "Bots" then botsHooked = true hookBots(c) end
end
tryBots()
Workspace.ChildAdded:Connect(function(c) if c.Name == "Bots" then tryBots(c) end end)

local function resetAll()
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then setZero(p.Character) end end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then for _, b in ipairs(bots:GetChildren()) do if b:IsA("Model") then setZero(b) end end end
end
_G.SOPDamagePercent = { resetAll = resetAll, reset = setZero }

task.spawn(function()
	local ev = SSS:FindFirstChild("RoundStateEvent") or SSS:WaitForChild("RoundStateEvent", 60)
	if ev and ev:IsA("BindableEvent") then
		ev.Event:Connect(function(state)
			if state == "RoundStart" or state == "Intermission" then resetAll() end
		end)
	end
end)

switch.Changed:Connect(resetAll)
````

## s0237-part-1

Path: `ServerScriptService/SOPEconomyNov10Server.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `6dcdf5edb1ee84d9aee1d4f7c20f0dbf641a8673deba719efcc2e2972ad61fc9`.

````lua
-- SOPEconomyNov10Server (Script, Tab, Nov 10 2026, task c50d45ee): the NEW round cash, paid from OUTSIDE RoundSystem (locked).
-- the owner 3:29-3:30 PM Nov 10: "+ 100 cash for 1st place etc, add onto it, make it all better" / "numbers ... look pretty".
-- Numbers live in ServerScriptService.EconomyNov10. Switch: ReplicatedStorage.EconomyNov10 (false = nothing here pays).
-- It only LISTENS to signals RoundSystem already gives (RoundStateEvent RoundStart / Intermission, the Losses attribute it bumps
-- when it takes a player out, Necromancer.BotEliminated it fires once per bot out, PlayerRemoving, RoundWon) and pays through
-- ServerUtil:addCoins (leaderstats.Coins, saved by DataManager like every other reward). RoundSystem still pays 1st place 100.
--   2nd place  +50   the last fighter (player or bot) knocked out before the winner; a real player only
--   3rd place  +25   the one out before that
--   draw       +50   every real player still standing when 2+ survive the water (the round ran 90 s+); nobody gets the 100
--   play       +10   everyone who was in the round at GO!, not AFK, and moved 10+ studs / got hit / knocked someone off
--   (if the last two go out together, both get 2nd)
-- A round that started with fewer than 2 fighters pays nothing new (same rule as RoundSystem's v93 "no opponents" round).
-- Each player is paid at most once per round per reward (state per round, flags per player).
local Players = game:GetService("Players")
local SSS = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local E = require(SSS:WaitForChild("EconomyNov10", 10))
local ServerUtil = require(SSS:WaitForChild("ServerUtil", 10))
local KnockTag = nil
pcall(function() KnockTag = require(SSS:WaitForChild("KnockTag", 10)) end)

local round = nil
local api = { paid = {} } -- test hook: every payment {player name, key, amount}
_G.SOPEconomyNov10 = api

local function rootPos(plr)
	local ch = plr.Character
	local r = ch and ch:FindFirstChild("HumanoidRootPart")
	return r and r.Position or nil
end

local function pay(plr, key, base)
	if not E.on() or typeof(plr) ~= "Instance" or plr.Parent ~= Players then return 0 end
	local n = E.passCash(plr, base)
	if n <= 0 then return 0 end
	if ServerUtil:addCoins(plr, n) then
		E.addPart(plr, key, n)
		table.insert(api.paid, { plr.Name, key, n })
		if #api.paid > 200 then table.remove(api.paid, 1) end
		return n
	end
	return 0
end

local function sample(st, plr)
	local p = rootPos(plr)
	if p and st.last then
		local d = (p - st.last).Magnitude
		if d < 60 then st.dist += d end -- a teleport / respawn jump is not moving (same rule as BattlePassXP)
	end
	st.last = p or st.last
end

local function wasHit(r, plr)
	if not KnockTag or not KnockTag.lastKnockAge then return false end
	local age = KnockTag:lastKnockAge(plr)
	return age ~= nil and age <= os.clock() - r.t0 + 0.05
end

local function payPlay(r, plr, st)
	if st.playPaid then return end
	st.playPaid = true
	if plr:GetAttribute("AFKMode") == true then return end
	sample(st, plr)
	if st.dist >= E.PLAY_MIN_MOVE or st.knocks > 0 or wasHit(r, plr) then pay(plr, "PLAY", E.PLAY) end
end

local function startRound()
	local r = { t0 = os.clock(), players = {}, bots = {}, total = 0, alive = 0, done = false }
	for _, plr in ipairs(Players:GetPlayers()) do
		E.resetParts(plr)
		if plr:GetAttribute("InRound") == true then
			local p = rootPos(plr)
			r.players[plr] = { last = p, dist = 0, knocks = 0, out = false, playPaid = false }
			r.total += 1
		end
	end
	local bf = Workspace:FindFirstChild("Bots")
	if bf then
		for _, b in ipairs(bf:GetChildren()) do
			if b:IsA("Model") and b:GetAttribute("IsBot") then
				local h = b:FindFirstChildOfClass("Humanoid")
				if h and h.Health > 0 then r.bots[b] = { out = false } r.total += 1 end
			end
		end
	end
	r.alive = r.total
	round = E.on() and r or nil
end

local function goneOut(target, isPlayer, left)
	local r = round
	if not r or r.done then return end
	local st = isPlayer and r.players[target] or r.bots[target]
	if not st or st.out then return end
	st.out = true
	local place = r.alive -- fighters still in before this one went out
	r.alive -= 1
	-- Bug sweep Nov 10 (task f38ca646): Roblox fires PlayerRemoving while the leaving Player is still parented to Players, so pay()'s
	-- Parent check did not stop a player who QUIT from being paid 2nd / 3rd / play cash on the way out. A leaver still counts as
	-- out (the place order stays right) and is simply not paid, as designed.
	if left then st.playPaid = true return end
	if not isPlayer or r.total < 2 then return end
	if place == 2 or place == 1 then pay(target, "2ND", E.SECOND) -- place 1 = the last two went out together
	elseif place == 3 then pay(target, "3RD", E.THIRD) end
	payPlay(r, target, st)
end

local function endRound()
	local r = round
	round = nil
	if not r or r.done then return end
	r.done = true
	if r.total < 2 then return end
	local draw = r.alive > 1 and (os.clock() - r.t0) >= E.DRAW_MIN_SECONDS
	for plr, st in pairs(r.players) do
		if not st.out and plr.Parent == Players then
			if draw then pay(plr, "DRAW", E.DRAW) end
			payPlay(r, plr, st)
		end
	end
end

-- round start / end
task.spawn(function()
	local ev = SSS:WaitForChild("RoundStateEvent", 60)
	if not (ev and ev:IsA("BindableEvent")) then warn("[EconomyNov10] no RoundStateEvent: new round cash off") return end
	ev.Event:Connect(function(state)
		if state == "RoundStart" then startRound()
		elseif state == "Intermission" then endRound() end
	end)
end)

-- players out: RoundSystem bumps Losses exactly when it takes a player out of the round (removeParticipant)
local function hook(plr)
	plr:GetAttributeChangedSignal("Losses"):Connect(function()
		if round and plr:GetAttribute("InRound") ~= true then goneOut(plr, true) end
	end)
end
Players.PlayerAdded:Connect(hook)
for _, p in ipairs(Players:GetPlayers()) do hook(p) end
Players.PlayerRemoving:Connect(function(plr) goneOut(plr, true, true) end)

-- bots out: RoundSystem fires Necromancer.BotEliminated once per bot it takes out (v67). Fallback: the bot's death.
task.spawn(function()
	local necro = SSS:WaitForChild("Necromancer", 30)
	local ev = necro and necro:WaitForChild("BotEliminated", 30)
	if ev and ev:IsA("BindableEvent") then
		ev.Event:Connect(function(model) goneOut(model, false) end)
	else
		warn("[EconomyNov10] no Necromancer.BotEliminated: bots counted by their death")
		local bf = Workspace:WaitForChild("Bots", 60)
		if not bf then return end
		local function watch(b)
			local h = b:IsA("Model") and b:WaitForChild("Humanoid", 5)
			if h then h.Died:Connect(function() goneOut(b, false) end) end
		end
		bf.ChildAdded:Connect(watch)
		for _, b in ipairs(bf:GetChildren()) do task.spawn(watch, b) end
	end
end)

-- knock-offs this round (counts toward "played")
task.spawn(function()
	local ev = SSS:WaitForChild("PlayerEliminated", 30)
	if not ev then return end
	ev.Event:Connect(function(victim, knocker)
		local r = round
		if r and typeof(knocker) == "Instance" and knocker:IsA("Player") and knocker ~= victim then
			local st = r.players[knocker]
			if st then st.knocks += 1 end
		end
	end)
end)

-- the winner's 100 (RoundSystem pays it): shown on the breakdown line only
task.spawn(function()
	local ev = SSS:WaitForChild("RoundWon", 30)
	if not ev then return end
	ev.Event:Connect(function(plr)
		if E.on() and typeof(plr) == "Instance" and plr:IsA("Player") then E.addPart(plr, "WIN", E.winCash(plr)) end
	end)
end)

-- movement sampler (once a second, only players in a running round)
task.spawn(function()
	while true do
		task.wait(1)
		local r = round
		if r then
			for plr, st in pairs(r.players) do
				if not st.out and plr.Parent == Players then sample(st, plr) end
			end
		end
	end
end)
````

## s0238-part-1

Path: `ServerScriptService/SOPItemRehaulSwitch.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `7d90ca8e33a6e75b19013a1533587fb45139ad7c77088b7bc8f2d0467e5f4391`.

````lua
-- SOPItemRehaulSwitch (Tab, Nov 11 2026, ITEM REHAUL). the owner 12:03 AM Nov 11: "FULL ITEM REHAUL FIRST ... add 40+ ADDITIONAL items".
-- SWITCH: ReplicatedStorage.ItemRehaulNov11 (BoolValue).
--   true  = the rehaul pool: the new items (Tools with attribute Rehaul11) are in ServerStorage.Items, items cut by the rehaul
--           (attribute Rehaul11Cut, kept in ServerStorage.ItemRehaulNov11_Cut) are out, and item spawns are weighted by RARITY.
--   false = v1014's pool exactly: new Tools go to ServerStorage.ItemRehaulNov11_Off, cut ones come back, even odds again.
-- RoundSystem / ItemPace5s read the pool once at server start, so a Tool handed out from an older read is swapped on the spot:
-- a new item while the switch is off becomes a random old one; a cut item while it is on becomes a weighted pick.
-- RARITY WEIGHTS (attributes on the switch, live): W_Common 10, W_Rare 7, W_Epic 4.5, W_Legendary 2.5 (per item). Before tonight every
-- item was an even pick and "rarity" was only a colour. Implementation: the first time a round give lands in a fighter's hands it is
-- re-drawn from the weighted pool (one for one, so the hold cap 6 is unchanged). The centre legendary orb, Mystery Box and Grab Bag
-- gifts and the owner's test givers are never re-drawn (they are marked R11Rolled first). Locked scripts (RoundSystem, CenterLootSpawner) are untouched.
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local sw = RS:WaitForChild("ItemRehaulNov11", 30)
if not (sw and sw:IsA("BoolValue")) then return end
local Defs = nil
pcall(function() Defs = require(RS:WaitForChild("ItemSystem"):WaitForChild("ItemDefs", 20)) end)
local RW = { Common = 10, Rare = 7, Epic = 4.5, Legendary = 2.5, Mythical = 1.5 }
local stats = { rerolls = 0, swappedOff = 0, swappedCut = 0, picks = {} }
_G.SOPItemRehaul = { stats = stats }
local function folder(n)
	local f = SS:FindFirstChild(n)
	if not f then f = Instance.new("Folder") f.Name = n f.Parent = SS end
	return f
end
local function isNew(t) return t:IsA("Tool") and t:GetAttribute("Rehaul11") == true end
local function isCut(t) return t:IsA("Tool") and t:GetAttribute("Rehaul11Cut") == true end
local function rarityOf(name, tool)
	local ta = tool and tool:GetAttribute("Rarity")
	if type(ta) == "string" and RW[ta] then return ta end
	if not Defs then return "Rare" end
	local id = Defs.ByTool and Defs.ByTool[name]
	local d = id and Defs.Items and Defs.Items[id]
	if not d and Defs.Items then for _, x in pairs(Defs.Items) do if type(x) == "table" and x.tool == name then d = x break end end end
	local r = d and ((d.ui and d.ui.rarity) or d.rarity)
	return (type(r) == "string" and RW[r]) and r or "Rare"
end
local shelf12 = RS:FindFirstChild("ItemShelfNov12")
local function weightOf(name, tool)
	-- Nov 12 shelf (ReplicatedStorage.ItemShelfNov12): the 5 big-moment items spawn at their own weight (1.0, Tool attribute
	-- SpawnWeightNov12), so with the smaller keep-list pool a big moment doesn't land every few seconds.
	local w12 = tool and tool:GetAttribute("SpawnWeightNov12")
	if shelf12 and shelf12.Value and type(w12) == "number" and w12 >= 0 then return w12 end
	local r = rarityOf(name, tool)
	local w = sw:GetAttribute("W_" .. r)
	return (type(w) == "number" and w >= 0) and w or RW[r]
end
local function apply()
	local items = SS:FindFirstChild("Items")
	if not items then return end
	if sw.Value then
		for _, t in ipairs(folder("ItemRehaulNov11_Off"):GetChildren()) do if t:IsA("Tool") then t.Parent = items end end
		for _, t in ipairs(items:GetChildren()) do if isCut(t) then t.Parent = folder("ItemRehaulNov11_Cut") end end
	else
		for _, t in ipairs(items:GetChildren()) do if isNew(t) then t.Parent = folder("ItemRehaulNov11_Off") end end
		for _, t in ipairs(folder("ItemRehaulNov11_Cut"):GetChildren()) do if t:IsA("Tool") then t.Parent = items end end
	end
end
apply()
sw:GetPropertyChangedSignal("Value"):Connect(apply)
local function pick(weighted)
	local items = SS:FindFirstChild("Items")
	if not items then return nil end
	local pool, tot = {}, 0
	for _, x in ipairs(items:GetChildren()) do
		if x:IsA("Tool") then
			local w = weighted and weightOf(x.Name, x) or 1
			if w > 0 then tot += w table.insert(pool, { t = x, w = w }) end
		end
	end
	if tot <= 0 then return nil end
	local r = math.random() * tot
	for _, e in ipairs(pool) do r -= e.w if r <= 0 then return e.t end end
	return pool[#pool].t
end
_G.SOPItemRehaul.pick = pick
-- helper C's Mystery Box asks for this: fn(list of live Tools) -> one Tool, weighted by rarity when weighting is on
_G.SOPItemPick = function(list)
	if type(list) ~= "table" or #list == 0 then return nil end
	local useW = sw.Value and sw:GetAttribute("Weighted") ~= false
	local tot, ws = 0, {}
	for i, t in ipairs(list) do local w = useW and weightOf(t.Name, t) or 1 ws[i] = w tot += w end
	if tot <= 0 then return list[math.random(1, #list)] end
	local r = math.random() * tot
	for i, t in ipairs(list) do r -= ws[i] if r <= 0 then return t end end
	return list[#list]
end
_G.SOPItemRehaul.weightOf = weightOf
_G.SOPItemRehaul.rarityOf = rarityOf
local function swapFor(t, template, why)
	local parent = t.Parent
	if not parent then return end
	local hum = parent:IsA("Model") and parent:FindFirstChildOfClass("Humanoid")
	local wasEquipped = hum ~= nil
	t:Destroy()
	if not template then return end
	local c = template:Clone()
	c:SetAttribute("R11Rolled", true)
	c.Parent = parent
	if wasEquipped then pcall(function() hum:EquipTool(c) end) end
	stats.picks[c.Name] = (stats.picks[c.Name] or 0) + 1
	return c
end
local function handle(t)
	if not (t.Parent and t:IsA("Tool")) then return end
	local items = SS:FindFirstChild("Items")
	if items and (t:IsDescendantOf(items) or t:IsDescendantOf(folder("ItemRehaulNov11_Off")) or t:IsDescendantOf(folder("ItemRehaulNov11_Cut"))) then return end
	if not sw.Value then
		if isNew(t) then
			stats.swappedOff += 1
			local pool = {}
			if items then for _, x in ipairs(items:GetChildren()) do if x:IsA("Tool") and not isNew(x) then table.insert(pool, x) end end end
			swapFor(t, #pool > 0 and pool[math.random(1, #pool)] or nil, "off")
		end
		return
	end
	if isCut(t) then stats.swappedCut += 1 swapFor(t, pick(true), "cut") return end
	if t:GetAttribute("R11Rolled") then return end
	local parent = t.Parent
	-- only a give that lands straight in a fighter (RoundSystem / ItemPace5s: into the character; bots: their BotBackpack folder)
	local inFighter = parent:IsA("Model") and parent:FindFirstChildOfClass("Humanoid") ~= nil
	local bb = SS:FindFirstChild("BotBackpacks")
	local inBotPack = bb ~= nil and parent.Parent == bb
	local inPack = parent:IsA("Backpack")
	t:SetAttribute("R11Rolled", true)
	if not (inFighter or inBotPack or inPack) then return end -- e.g. the centre orb's item: never re-drawn
	if sw:GetAttribute("Weighted") == false then return end
	stats.rerolls += 1
	local tpl = pick(true)
	if tpl and tpl.Name ~= t.Name then swapFor(t, tpl, "weight") else stats.picks[t.Name] = (stats.picks[t.Name] or 0) + 1 end
end
local function watch(container)
	container.DescendantAdded:Connect(function(d)
		if d:IsA("Tool") then task.defer(handle, d) end
	end)
end
watch(Workspace)
local Players = game:GetService("Players")
local function watchPlayer(p)
	p.ChildAdded:Connect(function(c) if c:IsA("Backpack") then watch(c) end end)
	local b = p:FindFirstChildOfClass("Backpack")
	if b then watch(b) end
end
Players.PlayerAdded:Connect(watchPlayer)
for _, p in ipairs(Players:GetPlayers()) do watchPlayer(p) end
task.spawn(function()
	local bb = SS:FindFirstChild("BotBackpacks") or SS:WaitForChild("BotBackpacks", 1e6)
	if bb then watch(bb) end
end)
print("[ItemRehaul] switch " .. tostring(sw.Value) .. ", pool " .. tostring(SS:FindFirstChild("Items") and #SS.Items:GetChildren()))
````

## s0239-part-1

Path: `ServerScriptService/SOPItemsBatch1Switch.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `9c6f9bef6ada7a77ad8d626ce1f350ce5939c7bb35d038d73fae9d58feae6b5d`.

````lua
-- SOPItemsBatch1Switch (Tab, Nov 10 2026, ITEMS BATCH 1). The switch for the 12 batch-1 items (ExtraDefs_Nov10B).
-- SWITCH: ReplicatedStorage.ItemsBatch1Nov10 (BoolValue). true = the 12 are in the round pool (ServerStorage.Items) next to the 13 old ones.
-- false = the v1012 item pool exactly: the 12 Tools go to ServerStorage.ItemsBatch1Nov10_Off (so the Index, the legendary orb and every
-- live reader drop them), and because RoundSystem / ItemPace5s read the pool once at server start, any batch-1 Tool they still hand out
-- is swapped on the spot for a random one of the other items (an even pick over the old 13 = the v1012 odds). Nothing else is touched.
-- true again: the Tools go back into ServerStorage.Items (RoundSystem's own pick includes them again from the next server).
-- The 12 Tool names are on the switch's "Tools" attribute (written by the build).
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local sw = RS:WaitForChild("ItemsBatch1Nov10", 30)
if not (sw and sw:IsA("BoolValue")) then return end
local NAMES = {}
for _, n in ipairs(string.split(tostring(sw:GetAttribute("Tools") or ""), "|")) do if n ~= "" then NAMES[n] = true end end
local function isBatch(t) return t:IsA("Tool") and (t:GetAttribute("Batch1") == true or NAMES[t.Name] == true) end
local function off()
	local f = SS:FindFirstChild("ItemsBatch1Nov10_Off")
	if not f then f = Instance.new("Folder") f.Name = "ItemsBatch1Nov10_Off" f.Parent = SS end
	return f
end
local function apply()
	local items = SS:FindFirstChild("Items")
	if not items then return end
	if sw.Value then
		local f = SS:FindFirstChild("ItemsBatch1Nov10_Off")
		if f then for _, t in ipairs(f:GetChildren()) do if t:IsA("Tool") then t.Parent = items end end end
	else
		for _, t in ipairs(items:GetChildren()) do if isBatch(t) then t.Parent = off() end end
	end
end
apply()
sw:GetPropertyChangedSignal("Value"):Connect(apply)

-- switch off: a batch-1 Tool handed out from a pool read before the switch was off becomes a random other item
local function replace(t)
	if sw.Value or not t.Parent or not isBatch(t) then return end
	local items = SS:FindFirstChild("Items")
	if not items or t:IsDescendantOf(items) or t:IsDescendantOf(off()) then return end
	local pool = {}
	for _, x in ipairs(items:GetChildren()) do if x:IsA("Tool") and not isBatch(x) then table.insert(pool, x) end end
	local parent = t.Parent
	local equipped = parent:IsA("Model") and parent:FindFirstChildOfClass("Humanoid")
	t:Destroy()
	if #pool == 0 then return end
	local c = pool[math.random(1, #pool)]:Clone()
	c.Parent = parent
	if equipped then pcall(function() equipped:EquipTool(c) end) end
end
local function watch(container)
	container.DescendantAdded:Connect(function(d)
		if not sw.Value and d:IsA("Tool") then task.defer(replace, d) end
	end)
end
watch(Workspace) -- (a player's item lands in their character; a bot's in ServerStorage.BotBackpacks)
local bb = SS:FindFirstChild("BotBackpacks") or SS:WaitForChild("BotBackpacks", 1e6)
if bb then watch(bb) end
````

## s0240-part-1

Path: `ServerScriptService/SOPLiveItemsIndex.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `83c65dfb1768c207f5305b1fe24dcd1d5f56dc853c6f6f50c0a4fd62153e80c0`.

````lua
-- SOPLiveItemsIndex (Tab, Nov 10 2026, the owner "Bet do all 3"): the Index Items tab lists only the items you can actually get.
-- The round item pool is the Tools in ServerStorage.Items (the clients can't see ServerStorage), so this script publishes their names
-- on ReplicatedStorage.IndexLiveItemsOnly as the attribute "Tools" ("Bridge Roll|Bounce Pad|..."), and keeps it current if a Tool
-- is moved in or out (un-shelving items from ServerStorage.ShelvedItems_Nov9 makes them show up again, no list to edit).
-- Look only: no data, no remote, nothing a client sends is read.
-- SWITCH: ReplicatedStorage.IndexLiveItemsOnly (BoolValue). true = Index shows only live items; false = every defined item (before Nov 10).
-- ROLLBACK: switch false to opt back into the developer catalog; missing live pool data stays in the loading state.
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")

local sw = RS:WaitForChild("IndexLiveItemsOnly", 30)
if not (sw and sw:IsA("BoolValue")) then return end

local Gate = require(script.Parent:WaitForChild("ItemGate"))
local queued = false
local function publish()
	queued = false
	local f = SS:FindFirstChild("Items")
	if not f then sw:SetAttribute("Tools", "") return end
	local names = {}
	for name, tool in pairs(Gate.livePool()) do
		if not tool:GetAttribute("SOPStarter") then table.insert(names, name) end
	end
	table.sort(names)
	local s = table.concat(names, "|")
	if sw:GetAttribute("Tools") ~= s then sw:SetAttribute("Tools", s) end
end
local function soon() if not queued then queued = true task.defer(publish) end end

local hooked = false
local conns = {}
local function hook()
	local f = SS:FindFirstChild("Items")
	if f == hooked then return end
	for _, c in ipairs(conns) do c:Disconnect() end
	table.clear(conns)
	hooked = f
	if f then
		table.insert(conns, f.ChildAdded:Connect(soon))
		table.insert(conns, f.ChildRemoved:Connect(soon))
	end
	soon()
end
SS.ChildAdded:Connect(function(c) if c.Name == "Items" then hook() end end)
SS.ChildRemoved:Connect(function(c) if c == hooked then hook() end end)
hook()
````

## s0241-part-1

Path: `ServerScriptService/SOPLobbyPaths.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `682912a3e067531695d4c2c5bad41508e035d3301a755f99e625cf9c99fde85d`.

````lua
-- Stormbreak deck wayfinding. Visuals only. Keep the existing five station destinations.
local ws = workspace
if ws:FindFirstChild("SOPLobbyPaths") then return end
local hub = ws:FindFirstChild("LobbyHub")
local plat = hub and hub:FindFirstChild("MainPlatform")
local spawnPart = hub and hub:FindFirstChild("LobbySpawn")
if not plat or not plat:IsA("BasePart") or not spawnPart or not spawnPart:IsA("BasePart") then return end
-- These station builders use axis-aligned offsets from the existing deck. Unknown layout: leave it alone.
local C, D = plat.CFrame.Position, plat.Size
if D.X < 108 or D.Z < 108 or math.abs(plat.CFrame.LookVector.Z+1) > .002 or plat.CFrame.UpVector.Y < .998 then return end
local Y = C.Y + D.Y * .5
local S = Vector3.new(spawnPart.CFrame.Position.X,Y,spawnPart.CFrame.Position.Z)
if math.abs(S.X-C.X) > 2 or math.abs(S.Z-C.Z) > 2 then return end
local root=Instance.new("Model")
root.Name="SOPLobbyPaths"
local up=Vector3.new(0,1,0)
local function hx(s) return Color3.fromHex(s) end
local steel,deep,rim,brass=hx("23454C"),hx("142B33"),hx("48696D"),hx("D5AA64")
local function make(parent,name,size,cf,color,alpha,shape)
 local o=Instance.new("Part")
 o.Name=name; o.Size=size; o.CFrame=cf; o.Color=color; o.Transparency=alpha or 0
 o.Shape=shape or Enum.PartType.Block; o.Material=Enum.Material.SmoothPlastic
 o.Anchored=true; o.CanCollide=false; o.CanTouch=false; o.CanQuery=false; o.CastShadow=false
 o.TopSurface=Enum.SurfaceType.Smooth; o.BottomSurface=Enum.SurfaceType.Smooth
 o.Parent=parent
 return o
end
local function group(n)
 local m=Instance.new("Model");m.Name=n;m.Parent=root;return m
end
local function slab(parent,name,pos,u,w,len,h,color,alpha,thick)
 return make(parent,name,Vector3.new(w,thick or .028,len),CFrame.fromMatrix(pos+up*h,u:Cross(up),up,-u),color,alpha)
end
local function line(parent,name,a,b,w,h,color,alpha)
 local d=b-a
 return slab(parent,name,(a+b)*.5,d.Unit,w,d.Magnitude,h,color,alpha)
end
local med=group("SpawnMedallion")
local function disc(name,d,y,color,alpha)
 return make(med,name,Vector3.new(.036,d,d),CFrame.new(S+up*y)*CFrame.Angles(0,0,math.pi/2),color,alpha,Enum.PartType.Cylinder)
end
disc("DeckSeal",12.25,.024,steel,.18);disc("SealFace",11.66,.048,deep,.15);disc("SealCore",8.95,.071,steel,.21)
-- Broken inner arc plus an original two-strand wave mark; no light or animated particles.
for k=0,19 do
 local angle=(k+.5)*math.pi/10
 local n=Vector3.new(math.cos(angle),0,math.sin(angle))
 local tangent=Vector3.new(-n.Z,0,n.X)
 local bright=k==2 or k==7 or k==12 or k==17
 slab(med,"SealNotch",S+n*5.40,tangent,bright and .24 or .11,1.43,.075,bright and brass or rim,.10)
end
local wave={Vector3.new(-3.45,0,.65),Vector3.new(-2.15,0,-.38),Vector3.new(-.78,0,-.82),Vector3.new(.35,0,-.57),Vector3.new(1.44,0,.23),Vector3.new(2.81,0,.48),Vector3.new(3.45,0,.19)}
for k=1,#wave-1 do
 line(med,"AquaCrest",S+wave[k],S+wave[k+1],.32,.100,hx("82CFC4"),.04)
 if k>=2 and k<=5 then line(med,"GoldWake",S+wave[k]+Vector3.new(0,0,1.16),S+wave[k+1]+Vector3.new(0,0,1.16),.12,.095,brass,.06) end
end
local function route(id,target,accent)
 local g=group(id); local d=target-S; local u=d.Unit; local right=u:Cross(up)
 local from=S+u*6.80
 line(g,"Inlay",from,target,1.52,.037,deep,.20)
 line(g,"TideThread",from+right*.55,target+right*.55,.25,.061,accent,.10)
 for _,at in ipairs({.40,.64,.84}) do
  local here=from+(target-from)*at
  slab(g,"CourseTick",here,u,1.33,.18,.067,accent,.22)
 end
 local at=target-u*.75
 for _,s in ipairs({-1,1}) do
  line(g,"ArrivalTick",at-u*.90+right*(s*.70),at+u*.20,.18,.081,accent,.05)
 end
end
local HX,HZ=D.X*.5,D.Z*.5
route("PathArena",Vector3.new(C.X-HX+14,Y,S.Z),hx("81D7CE"))
route("PathExplore",Vector3.new(C.X+HX-14,Y,S.Z),hx("BED3F7"))
route("PathLeaderboards",Vector3.new(S.X,Y,C.Z-HZ+13),hx("E2C38D"))
route("PathChampions",Vector3.new(S.X,Y,C.Z+HZ-19),hx("B7B4E3"))
local zone=Vector3.new(C.X+HX-7,Y,C.Z+HZ-7)
local zc=zone+(Vector3.new(C.X,Y,C.Z)-zone).Unit*10.5
local spinEnd=zc+(S-zc).Unit*7.2
route("PathDailySpin",spinEnd,hx("8CBEED"))
root.Parent=ws
````

## s0242-part-1

Path: `ServerScriptService/SOPLookFixNov10d.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `e373bc79fcbf63d69cbf245812615b0de6aaeacee48bd7cf018c2126cb6c7618`.

````lua
-- SOPLookFixNov10d (Tab, Nov 10 2026 11:30 PM). the owner 11:29 PM Nov 10, on v1014: "THE DECORATIONS AND WATER DEADASS LOOK SO
-- UGLY ... you see where it fucking gaps off". LOOKS ONLY, behind ReplicatedStorage.LookFixNov10d (BoolValue); false = nothing.
-- The line he saw: the real (terrain) sea stopped 640 studs from the centre (WaterTerrain 440 + SOPSeaRing 640) and a flat PART sea
-- (SOPArenaHorizonNov10b) carried on from there in a different, flatter blue, so the sea visibly stepped in the middle distance.
-- Fix: the SAME terrain water simply goes on, from 640 out to 2,048 studs from the centre (surface y 0, the same grid, 40 deep:
-- WaterTransparency .3 water is opaque well before 40 studs, so it reads exactly like the 80-deep sea next to it), and the part
-- sea is hidden at sea level (it only shows during the flood). One material all the way = no seam; the far end is ~1,900+ studs
-- from any player, deep in the haze. Workspace.StreamingTargetRadius is 3,072 in the place file (was 1,024) so a player's screen
-- receives the whole sea from the arena and the lobby (nothing else in the place sits 1,024-3,072 studs from the arena).
-- Past 2,048 the client's flat horizon sea (SOPArenaHorizonNov10b) carries on to the horizon, 1,900+ studs away in the haze.
-- Filled once at server start, right after SOPSeaRing, in 512-stud tiles with a yield between them (no hitch). Only the ring
-- OUTSIDE 640 is touched: the arena, the rise band (out to 360), RoundSystem, the kill plane, drowning and every Water* script are
-- untouched. ROLLBACK: ReplicatedStorage.LookFixNov10d = false (next server).
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Terrain = Workspace.Terrain

local sw = RS:FindFirstChild("LookFixNov10d")
if not (sw and sw:IsA("BoolValue") and sw.Value) then return end

local CX, CZ = 200, 0
local SEA_Y = 0
local DEPTH = 40
local FAR = 2048
local TILE = 512

-- wait for SOPSeaRing (it sets SOPSeaOuterHalf after widening WaterTerrain's sea to 640)
local t0 = os.clock()
while Workspace:GetAttribute("SOPSeaOuterHalf") == nil and os.clock() - t0 < 60 do task.wait(0.1) end
local inner = tonumber(Workspace:GetAttribute("SOPSeaOuterHalf")) or 640
if inner >= FAR then return end

-- the ring between inner and FAR as 4 slabs (x0, x1, z0, z1 offsets from the centre), each cut into <= TILE tiles
local SLABS = {
	{ -FAR, FAR, inner, FAR },
	{ -FAR, FAR, -FAR, -inner },
	{ inner, FAR, -inner, inner },
	{ -FAR, -inner, -inner, inner },
}
local n = 0
local ok, err = pcall(function()
	for _, s in ipairs(SLABS) do
		local w, d = s[2] - s[1], s[4] - s[3]
		local nx, nz = math.ceil(w / TILE), math.ceil(d / TILE)
		local tw, td = w / nx, d / nz
		for i = 0, nx - 1 do
			for j = 0, nz - 1 do
				local x = CX + s[1] + tw * (i + 0.5)
				local z = CZ + s[3] + td * (j + 0.5)
				Terrain:FillBlock(CFrame.new(x, SEA_Y - DEPTH / 2, z), Vector3.new(tw, DEPTH, td), Enum.Material.Water)
				n += 1
				if n % 4 == 0 then task.wait() end
			end
		end
	end
end)
if not ok then warn("[SOPLookFixNov10d] " .. tostring(err)) end
Workspace:SetAttribute("SOPSeaFarHalf", ok and FAR or inner)
````

## s0243-part-1

Path: `ServerScriptService/SOPLuckObby.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `50a037a929e39ec3344660f5173030a6bbfcf9cfc853e2addbe94f835918d742`.

````lua
-- SOPLuckObby (ServerScriptService Script) - Tab, Nov 9 2026, SOP Test. Owner (the owner, 4:14 PM Nov 9): "find an opening and make a
-- small obby that expands upwards and doesn't reach across or change the size of the og glass platform or cross it ... fairly easy
-- and medium length ... at the end, there will be a green bright glowing orb ... hold down Roblox built in thing and it should say
-- "2x Luck" and this gives them 2x luck on their next spin ... 5 minute cooldown ... they can't server hop to reset that cooldown ...
-- if they fall in the obby or die or sum nun should happen where they fall into void".
--
-- WHERE: the lobby is boxed in by LobbyHub.LobbyWalls (invisible, 253 tall; LobbyHub is locked, so no opening is cut). The obby
-- stands OUTSIDE those walls, off the lobby's north-east corner, and only goes UP: a gentle spiral of 17 platforms (16 jumps) around a
-- point 104 studs east and 104 north of the lobby centre (304, -104), from glass level (481.5) up to the summit at +72. It never sits over, under or across the glass.
-- ENTRY: a glowing step-on circle (read from positions every 0.2 s) in the glass's NE corner (on top of the glass; the glass itself is not touched) hops you over the
-- invisible wall onto the first platform. EXIT: a plain yellow circle on the start pillar and on the summit hops you back to the corner.
-- EASY: round pillar tops 9 wide or bigger, every gap a plain jump (about 3.5 studs across, +4.5 up); one slow
-- spinning disc; a rest checkpoint halfway; no kill bricks.
-- FALLING: nobody dies and nobody reaches the void. An invisible, non-solid catch zone under the whole obby (and a server check
-- every 0.2 s) puts anyone who drops below the glass level back on their last checkpoint (start or halfway), velocity zeroed.
-- Only players NOT in a round are ever moved; the zone sits at Y 455-469, 300 studs above the arena (pillar tops ~143).
-- LUCK ORB: ProximityPrompt (hold 1.5 s) -> ONE 2x Luck charge (player attribute LuckOrbCharge = true), used by KitHandler on the
-- next blessing roll. 5 minute cooldown from the moment you take it, saved in its OWN DataStore "SOPLuckOrb_v1" (key "p_<UserId>",
-- { last = os.time() of the last take, charge = unused charge }), so a server hop or rejoin keeps both the cooldown and the charge.
-- DataManager / DataSaveCore and their saved data are not touched. A charge never stacks.
-- Parts only, no uploads. ROLLBACK: delete this script (+ StarterPlayerScripts.SOPLuckOrbClient and the KitHandler v934 lines).
-- v941 POLISH (the owner, 5:49 PM Nov 9: "pure white ... no gold ... remove the black platforms + gold decorations ... the obby to be pure
-- white pillars that are shaped just like the Middle pillar ... remove the text that says back and also the text that says luck orb ...
-- js pure yellow platform thing + the pure green orb ... you can keep the black X on the moving platforms"):
-- every step is now a small pure-white copy of the arena's MiddlePillar (its own abacus / shaft / capital meshes, cloned at server
-- start and scaled; no uploads), standing tops 9 to 16 wide with a flat invisible footing; no gold, no navy, no under-slabs; no text
-- anywhere (no signs, prompt ObjectText ""); exit pads plain pure-yellow, entry pad plain pure-green (yellow would read like the gold
-- Daily Spin circle); the spinning disc keeps its X. Same spiral, same positions, same falls / catch zone / orb / cooldown / store.
-- The clones live only in workspace.SOPLuckObby, carry no tags or attributes and none of the names the round code looks for
-- (Arena, Outer<n>, MiddlePillar, capital_geom, PlatformCover).
-- v942 (the owner, 6:12 PM Nov 9: "the green platform is way too damn off entered ... turn it into a square or sum to better align it
-- ... for the moving X part, take away the small piece connecting it to the pillar and make it the same size as the pillar top so it
-- legit looks connected"): the entry pad is a plain green 10x10 SQUARE, edges parallel to the glass, 5 studs in from both the north
-- and the east glass edge (the glass itself untouched); the spinning step has no neck/hub piece any more: its own mini pillar has a
-- 12-wide top (the spinning disc's size, the same standing size and height as before) and the disc sits flush on it, so it reads as
-- the pillar's own top turning. Same slow speed, same X, same jump.
if workspace:FindFirstChild("SOPLuckObby") then return end

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")

local COOLDOWN = 300
local STORE_NAME = "SOPLuckOrb_v1"

local plat = workspace:FindFirstChild("LobbyHub") and workspace.LobbyHub:FindFirstChild("MainPlatform")
local platPos, platSize = Vector3.new(200, 480, 0), Vector3.new(120, 3, 120)
if plat and plat:IsA("BasePart") then platPos, platSize = plat.CFrame.Position, plat.Size end
local FY = platPos.Y + platSize.Y / 2 -- glass top (481.5)
local HX, HZ = platSize.X / 2, platSize.Z / 2

local function hex(s) return Color3.fromHex(s) end
local PEARL, PEARL2, NAVY2 = hex("FFFFFF"), hex("FFFFFF"), hex("2B3A63") -- pure white everywhere; NAVY2 = the spinning disc's X only
local YELLOW = Color3.fromRGB(255, 226, 0) -- the plain exit pads
local GREEN, GREENL, GREEND = hex("21E05E"), hex("9DFFB8"), hex("12B850")

local model = Instance.new("Model")
model.Name = "SOPLuckObby"

local function part(name, size, cf, color, mat, parent, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = true
	p.CanTouch = false
	p.CanQuery = true
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then p.Shape = shape end
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Parent = parent or model
	return p
end
local function deco(p) p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Massless = true return p end
-- a flat disc (cylinder lying down); h = thickness, d = diameter, top at topY
local function disc(name, d, h, x, topY, z, color, mat, parent)
	return part(name, Vector3.new(h, d, d), CFrame.new(x, topY - h / 2, z) * CFrame.Angles(0, 0, math.rad(90)), color, mat, parent, Enum.PartType.Cylinder)
end

-- ===== layout: spiral around C, start angle points at the lobby, clockwise (seen from above), 33 degrees and +4.5 per jump =====
local C = Vector3.new(platPos.X + HX + 44, FY, platPos.Z - HZ - 44) -- (304, 481.5, -104): outside the NE corner
local R = 22
local toLobby = Vector3.new(platPos.X - C.X, 0, platPos.Z - C.Z).Unit
local A0 = math.atan2(toLobby.Z, toLobby.X)
local STEP_A, STEP_Y = math.rad(33), 4.5
local N = 16 -- jumps from the start platform to the summit
local function at(i) -- platform i centre on the spiral (top surface height)
	local a = A0 - i * STEP_A
	return Vector3.new(C.X + math.cos(a) * R, FY + i * STEP_Y, C.Z + math.sin(a) * R), a
end
local CHECK_I = 8 -- the rest platform halfway
local SPIN_I = 5  -- the slow spinning disc
local STONES = { [3] = true, [11] = true, [14] = true } -- round stepping stones (7 across)

local spots = {} -- [0] start, [CHECK_I] checkpoint: where a fall returns you
local SUMMIT_W0 = 16 -- v942's summit width (its jump from step 15 is kept exactly: same 2.4-stud edge gap)
local SUMMIT_W = 20 -- v943: a bit wider, so the exit pad sits well apart from the orb
local function summitAt()
	-- v942 sat 1.2 steps round from step 15 with a 16-wide top; the wider top moves round just enough that the edge-to-edge gap
	-- from step 15 (9 wide) stays what it was, so the last jump feels the same
	local gap = 2 * R * math.sin(STEP_A * 1.2 / 2) - 9 / 2 - SUMMIT_W0 / 2
	local off = 2 * math.asin((gap + 9 / 2 + SUMMIT_W / 2) / (2 * R))
	local a = A0 - (N - 1) * STEP_A - off -- a little further round, so the wide summit never hangs over step 15
	return Vector3.new(C.X + math.cos(a) * R, FY + N * STEP_Y, C.Z + math.sin(a) * R), a
end
-- ===== the game's own pillar, small: the arena MiddlePillar's abacus / shaft / capital meshes, cloned once at server start =====
local NATIVE = { abacus = Vector3.new(38, 19, 38), shaft = Vector3.new(34, 144, 34), capital = Vector3.new(49, 31, 49) }
local MESH = {}
do
	local arena = workspace:FindFirstChild("Arena")
	local mp = arena and arena:FindFirstChild("MiddlePillar")
	for kind in pairs(NATIVE) do
		local m = mp and mp:FindFirstChild(kind)
		local g = m and m:FindFirstChild(kind .. "_geom")
		if g and g:IsA("MeshPart") then
			local c = g:Clone() -- a private template, never parented to the workspace
			for _, ch in ipairs(c:GetChildren()) do ch:Destroy() end
			for _, tg in ipairs(c:GetTags()) do c:RemoveTag(tg) end
			for k in pairs(c:GetAttributes()) do c:SetAttribute(k, nil) end
			MESH[kind] = c
		end
	end
end
-- one piece: the mesh clone when it was found, else a plain white cylinder of the same size (never default grey)
local function piece(kind, name, size, pos, parent, solid)
	local src = MESH[kind]
	local p
	if src then
		p = src:Clone()
		p.Name = name
		p.Size = size
		p.CFrame = CFrame.new(pos)
		p.Anchored = true
	else
		p = part(name, Vector3.new(size.Y, size.X, size.Z), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), PEARL, Enum.Material.SmoothPlastic, parent, Enum.PartType.Cylinder)
	end
	p.Color = PEARL
	p.Material = Enum.Material.SmoothPlastic
	p.Transparency = 0
	p.CanCollide = solid
	p.CanTouch = false
	p.CanQuery = solid
	p.CastShadow = true
	p.Parent = parent
	return p
end
-- a mini white pillar whose standing top (diameter w) is at topY; the capital itself is look-only and a flat invisible footing is
-- what you stand on (a flat, predictable top with no snag on the capital's flare); shaft + base stay solid so nobody falls through them
local function pillar(g, pos, w, shaftH)
	local K = w / NATIVE.capital.X
	local cap = NATIVE.capital * K
	local ab = NATIVE.abacus * K
	local sh = Vector3.new(NATIVE.shaft.X * K, shaftH, NATIVE.shaft.Z * K)
	local top = pos.Y
	piece("capital", "Cap", cap, Vector3.new(pos.X, top - cap.Y / 2, pos.Z), g, false)
	piece("shaft", "Shaft", sh + Vector3.new(0, 0.4, 0), Vector3.new(pos.X, top - cap.Y - sh.Y / 2 + 0.1, pos.Z), g, true)
	piece("abacus", "Foot", ab, Vector3.new(pos.X, top - cap.Y - sh.Y - ab.Y / 2 + 0.2, pos.Z), g, true)
	local f = disc("Top", w, 1.2, pos.X, top, pos.Z, PEARL, Enum.Material.SmoothPlastic, g)
	f.Transparency = 1 -- the capital mesh is what you see; this is the floor
	return f, top - cap.Y - sh.Y - ab.Y
end
local STEP_W, REST_W = 9, 12 -- (SUMMIT_W is set above summitAt)
local SPIN_W, SPIN_T = 12, 1.2 -- the spinning top: 12 across (as before), 1.2 thick, standing surface at the step height
local function platform(i)
	local pos, a = at(i)
	if i == N then pos, a = summitAt() end
	local g = Instance.new("Model") g.Name = string.format("Step%02d", i) g.Parent = model
	if i == 0 or i == CHECK_I or i == N then
		-- wider rest pillars (start 12, halfway checkpoint 12, summit 16)
		pillar(g, pos, (i == N) and SUMMIT_W or REST_W, (i == N) and 6 or 5)
		if i ~= N then
			local nxt = at(i + 1)
			local dir = Vector3.new(nxt.X - pos.X, 0, nxt.Z - pos.Z).Unit
			spots[i] = { pos = (i == 0) and (pos + dir * 2.5) or pos, look = nxt }
		end
		return g, pos
	end
	if i == SPIN_I then
		-- slow spinning disc (12 across, white, the X kept): an unanchored disc on a motor hinge, so it carries whoever stands on it,
		-- above a white mini pillar (anchored, a hair under the disc so it never rubs)
		-- v942: no neck piece; the pillar's own top is the disc's size and the disc lies flush on it (0.05 air so it never rubs)
		local base = pillar(g, pos - Vector3.new(0, SPIN_T + 0.05, 0), SPIN_W, 3)
		base.Name = "SpinBase"
		base.CanCollide = false -- the spinning disc is the floor here; this footing only holds the motor's anchor
		base.CanQuery = false
		local d = disc("SpinDisc", SPIN_W, SPIN_T, pos.X, pos.Y, pos.Z, PEARL, Enum.Material.SmoothPlastic, g)
		d.Anchored = false
		d.CastShadow = true
		local stripe = part("SpinStripe", Vector3.new(10.8, 0.06, 1.1), CFrame.new(pos + Vector3.new(0, 0.03, 0)), NAVY2, Enum.Material.SmoothPlastic, g)
		stripe.Anchored = false deco(stripe)
		local stripe2 = part("SpinStripe2", Vector3.new(1.1, 0.06, 10.8), CFrame.new(pos + Vector3.new(0, 0.03, 0)), NAVY2, Enum.Material.SmoothPlastic, g)
		stripe2.Anchored = false deco(stripe2)
		for _, q in ipairs({ stripe, stripe2 }) do local w = Instance.new("WeldConstraint") w.Part0 = d w.Part1 = q w.Parent = d end
		local axis = CFrame.new(pos - Vector3.new(0, SPIN_T + 0.05, 0)) * CFrame.Angles(0, 0, math.rad(90)) -- attachment X axis = world up
		local a0 = Instance.new("Attachment") a0.Parent = base a0.WorldCFrame = axis
		local a1 = Instance.new("Attachment") a1.Parent = d a1.WorldCFrame = axis
		local h = Instance.new("HingeConstraint")
		h.Attachment0 = a0 h.Attachment1 = a1
		h.ActuatorType = Enum.ActuatorType.Motor
		h.AngularVelocity = 0.45
		h.MotorMaxTorque = 1e9
		h.MotorMaxAcceleration = 2
		h.Parent = d
		return g, pos, d
	end
	pillar(g, pos, STEP_W, 4)
	return g, pos
end

local spinDisc
for i = 0, N do
	local _, _, d = platform(i)
	if d then spinDisc = d end
end

-- ===== the summit: a wide white pillar, the Luck Orb (a plain green glowing ball), a plain yellow exit pad =====
local summitPos = summitAt()
-- v943 (the owner: "make the yellow back platform ... a lil further spaced out from the orb"): the orb sits on the inner side of the
-- summit (toward the spiral's middle, facing the lobby) and the yellow exit pad on the outer side, across the top from it, both off
-- the line you land on from step 15. Pad edge to the orb's glow edge: 4.2 + 7.4 - 2.5 - 2.1 = 7.0 studs; the pad is outside
-- the prompt's 12-stud reach (12.3), so holding the prompt never puts you on the pad.
local summitIn = Vector3.new(C.X - summitPos.X, 0, C.Z - summitPos.Z).Unit
local ORB_OFF, EXIT_OFF = 4.2, 7.4
local orbPos = summitPos + summitIn * ORB_OFF + Vector3.new(0, 4.2, 0)
local orbModel = Instance.new("Model") orbModel.Name = "LuckOrb" orbModel.Parent = model
local pedestal = disc("Pedestal", 5, 1.4, orbPos.X, summitPos.Y + 1.4, orbPos.Z, PEARL2, Enum.Material.SmoothPlastic, orbModel)
local orb = part("Orb", Vector3.new(3.4, 3.4, 3.4), CFrame.new(orbPos), GREEN, Enum.Material.Neon, orbModel, Enum.PartType.Ball)
orb.CanCollide = false
local halo = deco(part("Halo", Vector3.new(5, 5, 5), CFrame.new(orbPos), GREEN, Enum.Material.Neon, orbModel, Enum.PartType.Ball))
halo.Transparency = 0.78
local light = Instance.new("PointLight") light.Color = GREEN light.Range = 18 light.Brightness = 2.2 light.Shadows = false light.Parent = orb
local att = Instance.new("Attachment") att.Name = "FX" att.Parent = orb
local em = Instance.new("ParticleEmitter")
em.Name = "Sparkles"
em.Texture = "rbxasset://textures/particles/sparkles_main.dds"
em.Color = ColorSequence.new(GREENL, GREEN)
em.LightEmission = 1
em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0) })
em.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
em.Lifetime = NumberRange.new(1.2, 2)
em.Rate = 10
em.Speed = NumberRange.new(0.8, 1.8)
em.SpreadAngle = Vector2.new(180, 180)
em.Parent = att
local pa = Instance.new("Attachment") pa.Name = "PromptAttachment" pa.Parent = orb
local prompt = Instance.new("ProximityPrompt")
prompt.Name = "LuckPrompt"
prompt.ActionText = "2x Luck"
prompt.ObjectText = "" -- only "2x Luck" shows
prompt.HoldDuration = 1.5
prompt.MaxActivationDistance = 12
prompt.RequiresLineOfSight = false
prompt.Parent = pa

-- ===== step-on circles: ENTRY in the glass's NE corner, EXIT on the start platform and on the summit =====
local PAD, PAD_IN = 10, 5 -- v942: a 10x10 square pad, 5 studs in from the north and the east glass edge
local entryXZ = Vector3.new(platPos.X + HX - PAD_IN - PAD / 2, FY, platPos.Z - HZ + PAD_IN + PAD / 2) -- (250, -50): the empty NE corner of the glass
local entry = Instance.new("Model") entry.Name = "Entry" entry.Parent = model
-- a plain flat pad: one disc, one colour, no trim, no text (stepping on it is read from positions every 0.2 s)
local function padRing(name, x, y, z, d, col, parent)
	local glow = disc(name, d, 0.22, x, y + 0.22, z, col, Enum.Material.Neon, parent)
	deco(glow)
	glow.CanTouch = true
	return glow
end
-- pure green (yellow would read like the gold Daily Spin circle); a flat square, edges parallel to the glass (no rotation)
local entryPad = deco(part("EntryPad", Vector3.new(PAD, 0.22, PAD), CFrame.new(entryXZ.X, FY + 0.11, entryXZ.Z), GREEN, Enum.Material.Neon, entry))
entryPad.CanTouch = true

local startPos = at(0)
local toStartLobbySide = Vector3.new(platPos.X - startPos.X, 0, platPos.Z - startPos.Z).Unit
local exitStart = padRing("ExitPad", startPos.X + toStartLobbySide.X * 3.6, startPos.Y, startPos.Z + toStartLobbySide.Z * 3.6, 4.2, YELLOW, model)
exitStart.Name = "ExitPadStart"
local summitExitPos = summitPos - summitIn * EXIT_OFF -- v943: across the summit from the orb (was 5 studs from the centre, beside it)
local exitTop = padRing("ExitPad", summitExitPos.X, summitPos.Y, summitExitPos.Z, 4.2, YELLOW, model)
exitTop.Name = "ExitPadTop"

-- ===== the catch zone: invisible, not solid, under the whole obby, below the glass level =====
-- two pieces in an L, so no part of it sits under the glass: east of the east wall line, and north of the north wall line
local catchA = part("CatchZone", Vector3.new(120, 14, 160), CFrame.new(platPos.X + HX + 4 + 60, FY - 19.5, C.Z), PEARL, Enum.Material.SmoothPlastic, model)
local catchB = part("CatchZoneN", Vector3.new(40, 14, 120), CFrame.new(platPos.X + HX + 4 - 20, FY - 19.5, platPos.Z - HZ - 4 - 60), PEARL, Enum.Material.SmoothPlastic, model)
for _, c in ipairs({ catchA, catchB }) do c.Transparency = 1 c.CanCollide = false c.CanQuery = false c.CanTouch = true end

model.Parent = workspace
if spinDisc then pcall(function() spinDisc:SetNetworkOwner(nil) end) end

-- ===== moving players (server, Humanoid-safe: pivot + zero velocity, never a kill) =====
local onObby = {}  -- [player] = checkpoint index (0 or CHECK_I) while they are out on the obby
local lastMove = {}
local function root(p) local ch = p.Character return ch and ch:FindFirstChild("HumanoidRootPart"), ch and ch:FindFirstChildOfClass("Humanoid") end
local function inRound(p) return p:GetAttribute("InRound") == true end
local function place(p, pos, look)
	local hrp, hum = root(p)
	if not hrp or not hum or hum.Health <= 0 then return false end
	local now = os.clock()
	if lastMove[p] and now - lastMove[p] < 0.6 then return false end
	lastMove[p] = now
	local target = pos + Vector3.new(0, 3.2, 0)
	local cf = look and CFrame.lookAt(target, Vector3.new(look.X, target.Y, look.Z)) or CFrame.new(target)
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero
	p.Character:PivotTo(cf)
	hrp.AssemblyLinearVelocity = Vector3.zero
	return true
end
local function toLobby(p)
	local back = entryXZ + Vector3.new(-9, 0, 9) -- just off the square pad's inner corner
	-- v952: only counts as off the obby once the hop back really happened (place() skips a move within 0.6 s of the last one;
	-- that used to forget the player was on the obby while they still stood on the exit pad, so the pad stopped working)
	if place(p, back, Vector3.new(platPos.X, FY, platPos.Z)) then
		onObby[p] = nil
		p:SetAttribute("LuckObbyOn", nil)
	end
end
local function toCheckpoint(p)
	local cp = onObby[p] or 0
	local s = spots[cp] or spots[0]
	if place(p, s.pos, s.look) then p:SetAttribute("LuckObbyFalls", (p:GetAttribute("LuckObbyFalls") or 0) + 1) end
end
local function playerFrom(hit)
	local ch = hit and hit:FindFirstAncestorOfClass("Model")
	local p = ch and Players:GetPlayerFromCharacter(ch)
	if p and not inRound(p) then return p end
	return nil
end
-- catch zones (the 0.2 s check below does the same job; this one is just quicker)
local function caught(hit)
	local p = playerFrom(hit)
	if not p then return end
	if not onObby[p] then onObby[p] = 0 p:SetAttribute("LuckObbyOn", true) end
	toCheckpoint(p)
end
catchA.Touched:Connect(caught)
catchB.Touched:Connect(caught)
-- step-on circles and the checkpoint are read from positions (cheap, and works for every body / morph)
local exitPads = { exitStart, exitTop }
local checkPos = spots[CHECK_I].pos
local function flat(a, b) return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude end
local function standingOn(q, center, radius)
	local dy = q.Y - center.Y
	return flat(q, center) < radius and dy > -0.5 and dy < 7
end
local function stepChecks(p, q)
	if not onObby[p] then
		if math.abs(q.X - entryXZ.X) < PAD / 2 and math.abs(q.Z - entryXZ.Z) < PAD / 2 and q.Y - FY > -0.5 and q.Y - FY < 7 then -- on the square
			if place(p, spots[0].pos, spots[0].look) then onObby[p] = 0 p:SetAttribute("LuckObbyOn", true) p:SetAttribute("LuckObbyCP", 0) end
		end
		return
	end
	for _, ex in ipairs(exitPads) do
		if standingOn(q, ex.Position, 2.4) then toLobby(p) return end
	end
	if onObby[p] < CHECK_I and standingOn(q, checkPos, 6) then onObby[p] = CHECK_I p:SetAttribute("LuckObbyCP", CHECK_I) end
end
-- the safety net: every 0.2 s, anyone outside a round who is below the glass level near the obby goes back up
local zoneMin = Vector3.new(C.X - 200, 300, C.Z - 200)
local zoneMax = Vector3.new(C.X + 200, FY - 7, C.Z + 200)
task.spawn(function()
	while true do
		task.wait(0.2)
		for _, p in ipairs(Players:GetPlayers()) do
			if inRound(p) then
				if onObby[p] then onObby[p] = nil p:SetAttribute("LuckObbyOn", nil) end
			else
				local hrp = root(p)
				if hrp then
					local q = hrp.Position
					stepChecks(p, q)
					local outsideWalls = math.abs(q.X - platPos.X) > HX + 4 or math.abs(q.Z - platPos.Z) > HZ + 4
					if q.Y < zoneMax.Y and q.Y > zoneMin.Y and q.X > zoneMin.X and q.X < zoneMax.X and q.Z > zoneMin.Z and q.Z < zoneMax.Z
						and (onObby[p] or outsideWalls) then
						if not onObby[p] then onObby[p] = 0 p:SetAttribute("LuckObbyOn", true) end
						toCheckpoint(p)
					end
				end
			end
		end
	end
end)

-- ===== the Luck Orb: charge + cooldown, saved in its own DataStore =====
local ev = RS:FindFirstChild("SOPLuckOrbEvent")
if not ev then ev = Instance.new("RemoteEvent") ev.Name = "SOPLuckOrbEvent" ev.Parent = RS end
local store = nil
pcall(function() store = DataStoreService:GetDataStore(STORE_NAME) end)
local state = {} -- [player] = { loaded, last, charge, busy }
local function key(p) return "p_" .. p.UserId end
local function publish(p, st)
	p:SetAttribute("LuckOrbReadyAt", (st.last or 0) + COOLDOWN)
	p:SetAttribute("LuckOrbCharge", st.charge == true)
end
local function load(p)
	local st = state[p]
	if not st then return end
	for attempt = 1, 4 do
		local ok, v = pcall(function() return store and store:GetAsync(key(p)) end)
		if ok and store then
			v = type(v) == "table" and v or {}
			st.last = tonumber(v.last) or 0
			st.charge = v.charge == true
			st.loaded = true
			if p.Parent then publish(p, st) end
			return
		end
		task.wait(2 * attempt)
		if not p.Parent then return end
	end
	warn("[SOPLuckObby] could not read " .. STORE_NAME .. " for " .. p.Name .. "; the orb stays closed for them this session")
end
local function onPlayer(p)
	state[p] = { loaded = false, last = 0, charge = false }
	p:SetAttribute("LuckOrbCharge", false)
	task.spawn(load, p)
	-- a charge used by a roll (KitHandler sets LuckOrbCharge = false): remember it in the store
	p:GetAttributeChangedSignal("LuckOrbCharge"):Connect(function()
		local st = state[p]
		if not st or not st.loaded then return end
		if st.charge and p:GetAttribute("LuckOrbCharge") ~= true then
			st.charge = false
			ev:FireClient(p, "used")
			-- bug hunt 2 (Nov 10): retried. One DataStore hiccup here used to leave charge = true in the store, so the next join
			-- handed the same 2x Luck back (a second lucky roll). The server keeps trying after the player leaves, too.
			local lastUsed = st.last or 0
			task.spawn(function()
				for attempt = 1, 5 do
					local ok = pcall(function()
						store:UpdateAsync(key(p), function(old)
							old = type(old) == "table" and old or {}
							return { last = math.max(tonumber(old.last) or 0, lastUsed), charge = false }
						end)
					end)
					if ok then return end
					task.wait(2 * attempt)
				end
				warn("[SOPLuckObby] could not save a used 2x Luck charge for " .. p.Name)
			end)
		end
	end)
end
-- v952: a reset / death on the obby respawns you in the lobby: you are off the obby (the green entry square used to stay dead
-- for you after that, because the server still thought you were up there)
local function hookRespawn(p)
	p.CharacterAdded:Connect(function()
		onObby[p] = nil
		lastMove[p] = nil
		p:SetAttribute("LuckObbyOn", nil)
	end)
end
for _, p in ipairs(Players:GetPlayers()) do onPlayer(p) hookRespawn(p) end
Players.PlayerAdded:Connect(function(p) onPlayer(p) hookRespawn(p) end)
Players.PlayerRemoving:Connect(function(p) state[p] = nil onObby[p] = nil lastMove[p] = nil end)

prompt.Triggered:Connect(function(p)
	local st = state[p]
	if inRound(p) then return end
	if not st or not st.loaded or not store then ev:FireClient(p, "wait") return end
	if st.busy then return end
	if st.charge then ev:FireClient(p, "stacked") return end
	local now = os.time()
	if now - (st.last or 0) < COOLDOWN then ev:FireClient(p, "cooldown", (st.last or 0) + COOLDOWN - now) return end
	st.busy = true
	local denied, deniedLast, deniedCharge = false, nil, nil
	local ok, err = pcall(function()
		store:UpdateAsync(key(p), function(old)
			old = type(old) == "table" and old or {}
			local l = tonumber(old.last) or 0
			if old.charge == true or now - l < COOLDOWN then -- another server already gave one: the store wins
				denied, deniedLast, deniedCharge = true, l, old.charge == true
				return nil
			end
			denied = false
			return { last = now, charge = true }
		end)
	end)
	st.busy = false
	if not p.Parent then return end
	if not ok then warn("[SOPLuckObby] save failed: " .. tostring(err)) ev:FireClient(p, "wait") return end
	if denied then
		st.last, st.charge = deniedLast or st.last, deniedCharge
		publish(p, st)
		if st.charge then ev:FireClient(p, "stacked") else ev:FireClient(p, "cooldown", st.last + COOLDOWN - os.time()) end
		return
	end
	st.last, st.charge = now, true
	publish(p, st)
	ev:FireClient(p, "granted")
end)
````

## s0244-part-1

Path: `ServerScriptService/SOPPerfProbeSrv.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `868ec59ecb0cb0bb2e726ef50cae91a68ee34dc3514345a9e3182cb568bcd9fd`.

````lua
-- SOPPerfProbeSrv (Tab, Nov 11 2026, lag pass LAG_NOV11): TEST-ONLY server numbers for SOPPerfLog. Runs only while
-- ReplicatedStorage.PerfProbeLog is true AND the game's creator or the test alt is in the server; every 5 s it writes the
-- server's frame time, memory and counts into ReplicatedStorage attribute SOPPerfSrv (a short string). Reads only.
-- ROLLBACK: PerfProbeLog = false, or delete this script + SOPPerfLog.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local S = game:GetService("Stats")
local sw = RS:WaitForChild("PerfProbeLog", 20)
if not (sw and sw:IsA("BoolValue") and sw.Value) then return end
local ALLOW = { SOP_Tester8 = true }
local function isTester(p)
	if ALLOW[p.Name] then return true end
	local ok, yes = pcall(function() return game.CreatorType == Enum.CreatorType.User and p.UserId == game.CreatorId end)
	return ok and yes
end
local function testerHere() for _, p in ipairs(Players:GetPlayers()) do if isTester(p) then return true end end return false end
local dts, n = table.create(512), 0
local conn
local function g(f) local ok, v = pcall(f) return ok and tonumber(v) or -1 end
while true do
	task.wait(5)
	if testerHere() then
		if not conn then conn = RunService.Heartbeat:Connect(function(dt) n += 1 dts[n] = dt end) end
		local k = n local arr = table.move(dts, 1, k, 1, table.create(k)) n = 0
		table.sort(arr)
		local sum = 0 for i = 1, k do sum += arr[i] end
		local parts, emit, lights, snd, hum, scripts = 0, 0, 0, 0, 0, 0
		for _, d in ipairs(Workspace:GetDescendants()) do
			if d:IsA("BasePart") then parts += 1 elseif d:IsA("ParticleEmitter") then if d.Enabled then emit += 1 end
			elseif d:IsA("Light") then lights += 1 elseif d:IsA("Sound") then snd += 1 elseif d:IsA("Humanoid") then hum += 1 end
		end
		RS:SetAttribute("SOPPerfSrv", string.format("hz=%.1f p95=%.1f max=%.1f hb=%.2f phys=%.2f mem=%.0f inst=%d prim=%d moving=%d contacts=%d tx=%.1f ptx=%.1f lua=%.1f wsparts=%d emit=%d lights=%d snd=%d hum=%d",
			k > 0 and k / sum or 0, k > 0 and arr[math.clamp(math.ceil(k * 0.95), 1, k)] * 1000 or 0, k > 0 and arr[k] * 1000 or 0,
			g(function() return S.HeartbeatTimeMs end), g(function() return S.PhysicsStepTimeMs end), g(function() return S:GetTotalMemoryUsageMb() end),
			g(function() return S.InstanceCount end), g(function() return S.PrimitivesCount end), g(function() return S.MovingPrimitivesCount end),
			g(function() return S.ContactsCount end), g(function() return S.DataSendKbps end), g(function() return S.PhysicsSendKbps end),
			g(function() return S:GetMemoryUsageMbForTag(Enum.DeveloperMemoryTag.LuaHeap) end), parts, emit, lights, snd, hum))
	elseif conn then conn:Disconnect() conn = nil n = 0 end
end
````

## s0245-part-1

Path: `ServerScriptService/SOPRollCutsceneServer.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `c638158b5f927076fec5d1803d9370ba676cb59bfa78bd0b6f5bb7c81cd91be1`.

````lua
-- SOPRollCutsceneServer (Tab, Oct 23 2026, SOP Test v465): the server half of the blessing DRAW CUTSCENE (the owner 5:45 PM:
-- "when a player gets a good blessing ... a Cookie Run Kingdom vibe ... we going for Infinite first").
-- A NEW script: RollView, KitHandler, InventoryManager, DataManager / DataSaveCore and the roll odds are NOT edited.
-- How it knows what was rolled (read-only):
--   * KitHandler's PerformRoll asks InventoryManager:hasKit(player, <rolled kit>) right before it unlocks the kit, then fires the
--     existing BindableEvent ServerScriptService.RollSpent(player). This script wraps InventoryManager.hasKit with a pass-through
--     (same arguments, same return value, nothing else changes) that only REMEMBERS the last kit KitHandler asked about and whether
--     the player already owned it. When RollSpent fires for that player a moment later, that kit is what the roll gave and
--     "owned before" decides the NEW stamp (first time = they did not own it before this roll). No save data is read or written.
--   * Extra guard: a Mythical/Celestial roll always leaves MythicPityCounter at 0 (KitHandler), so a Mythical trigger needs that too.
-- Then it fires ReplicatedStorage.SOPRollCutscene to that player only; StarterPlayerScripts.SOPRollCutscene plays it on their screen.
-- It also copies each trigger blessing's real avatar (ServerStorage.KitRigs.<name>, as-is, scripts stripped) into
-- ReplicatedStorage.SOPCutsceneRigs so the client can pose it in the cutscene. The ServerStorage original is untouched.
-- OWNER TEST: type /infinitycutscene in chat (only the owner <owner user id> and the test alt SOP_Tester8). Add " old" to preview it
-- without the NEW stamp. Nothing is saved, no roll is spent.
-- To add Legendary+ cutscenes later: add the blessing to TRIGGERS here and give it a scene in the client script.
-- ROLLBACK: disable this Script (and StarterPlayerScripts.SOPRollCutscene). Nothing else depends on it.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")

local TRIGGERS = {} -- v2 (Nov 3): Infinity now plays through SOPBlessingCutsceneServer like the other Legendary+ blessings (was { Infinity = true }) -- blessings that get a draw cutscene (RIGHT NOW ONLY INFINITY)
local TESTERS = { [<owner user id>] = true, [11820914401] = true } -- the owner (KryptonationYT) + alt SOP_Tester8
local TESTER_NAMES = { SOP_Tester8 = true }
local TEST_ALIAS = "/infinitycutscene"
local TEST_BLESSING = "Infinity"

local remote = RS:FindFirstChild("SOPRollCutscene")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "SOPRollCutscene"
	remote.Parent = RS
end

local Catalog = nil
pcall(function() Catalog = require(RS:WaitForChild("BlessingCatalog", 10)) end)
local function rarityOf(name)
	local b = Catalog and Catalog.get and Catalog.get(name)
	return b and b.rarity or nil
end

-- the real avatars, as-is, where the client can see them
task.spawn(function()
	local folder = RS:FindFirstChild("SOPCutsceneRigs")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "SOPCutsceneRigs"
	end
	local rigs = SS:WaitForChild("KitRigs", 30)
	for name in pairs(TRIGGERS) do
		local src = rigs and rigs:WaitForChild(name, 10)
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

local function fire(player, blessing, isNew, source)
	if not (player and player.Parent == Players) then return end
	do -- v2 (Nov 3): hand it to SOPBlessingCutsceneServer (Infinity's new 2D scene + reveal)
		local fwd = SSS:FindFirstChild("SOPBlessingCutsceneFire")
		if fwd and fwd:IsA("BindableEvent") then fwd:Fire(player, blessing, isNew, source) return end
	end
	pcall(function()
		remote:FireClient(player, { blessing = blessing, isNew = isNew == true, source = source, rarity = rarityOf(blessing) })
	end)
end

-- ===== roll hook (read-only observer) =====
local lastAsk = setmetatable({}, { __mode = "k" }) -- player -> { name, owned, t }
local okIM, InventoryManager = pcall(function() return require(SSS:WaitForChild("InventoryManager", 30)) end)
if okIM and type(InventoryManager) == "table" and type(InventoryManager.hasKit) == "function" and not InventoryManager.__sopCutsceneWrapped then
	local original = InventoryManager.hasKit
	InventoryManager.__sopCutsceneWrapped = true
	InventoryManager.hasKit = function(self, player, kitName, ...)
		local result = original(self, player, kitName, ...)
		local src = debug.info(2, "s") -- the caller of hasKit (level 1 is this wrapper)
		pcall(function()
			if typeof(player) ~= "Instance" or type(kitName) ~= "string" then return end
			if src == nil or string.find(src, "KitHandler", 1, true) then
				lastAsk[player] = { name = kitName, owned = result == true, t = os.clock() }
			end
		end)
		return result
	end
else
	warn("[SOPRollCutscene] InventoryManager.hasKit not found - roll cutscenes off (test command still works)")
end

task.spawn(function()
	local rollSpent = SSS:WaitForChild("RollSpent", 30)
	if not (rollSpent and rollSpent:IsA("BindableEvent")) then
		warn("[SOPRollCutscene] RollSpent not found - roll cutscenes off")
		return
	end
	rollSpent.Event:Connect(function(player)
		local a = player and lastAsk[player]
		if player then lastAsk[player] = nil end
		if not a or os.clock() - a.t > 2 then return end
		if not TRIGGERS[a.name] then -- v470: any other blessing goes to SOPBlessingCutsceneServer (Legendary+ cutscenes); Infinity's path below is unchanged
			pcall(function() local b = SSS:FindFirstChild("SOPBlessingRolled") if b and b:IsA("BindableEvent") then b:Fire(player, a.name, not a.owned) end end)
			return
		end
		local r = rarityOf(a.name)
		if (r == "MYTHICAL" or r == "CELESTIAL") and (tonumber(player:GetAttribute("MythicPityCounter")) or 0) ~= 0 then return end
		fire(player, a.name, not a.owned, "roll")
	end)
end)

-- ===== owner-only test trigger =====
local lastCmd = setmetatable({}, { __mode = "k" })
local function isTester(p)
	return p and (TESTERS[p.UserId] == true or TESTER_NAMES[p.Name] == true)
end
local function onCommand(player, text)
	if not isTester(player) then return end
	local now = os.clock()
	if lastCmd[player] and now - lastCmd[player] < 1.5 then return end
	lastCmd[player] = now
	local arg = string.lower(tostring(text or ""))
	local isNew = not (string.find(arg, "old", 1, true) or string.find(arg, "owned", 1, true))
	fire(player, TEST_BLESSING, isNew, "test")
end
pcall(function()
	local TCS = game:GetService("TextChatService")
	if TCS:FindFirstChild("SOPInfinityCutsceneCommand") then return end
	local cmd = Instance.new("TextChatCommand")
	cmd.Name = "SOPInfinityCutsceneCommand"
	cmd.PrimaryAlias = TEST_ALIAS
	pcall(function() cmd.AutocompleteVisible = false end) -- v511: owner-only test command; keep it out of every player's "/" list
	cmd.Triggered:Connect(function(source, text)
		local p = source and Players:GetPlayerByUserId(source.UserId)
		onCommand(p, text)
	end)
	cmd.Parent = TCS
end)
local function hookChat(p)
	p.Chatted:Connect(function(msg)
		if string.sub(string.lower(tostring(msg)), 1, #TEST_ALIAS) == TEST_ALIAS then onCommand(p, msg) end
	end)
end
for _, p in ipairs(Players:GetPlayers()) do hookChat(p) end
Players.PlayerAdded:Connect(hookChat)
````

## s0246-part-1

Path: `ServerScriptService/SOPRoundStartV2.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `b1526c854c0609fd2d8ca55e04c9f53c9749fe23db8861612c635d7d063f7fa6`.

````lua
-- SOPRoundStartV2 (Tab, Nov 10 2026, overnight "round start remake"). the owner, Nov 9 10:32 PM: "the core gameplay is def bad rn",
-- the round start is the worst part; "I need a good appealing core loop that just clicks for everyone"; "too complicated esp for kids".
-- TODAY (v949, read from RoundSystem): after GO! most players stand on a pillar 38 studs from anyone (a jump clears ~9) holding one
-- random item, and only the ones whose item crosses or reaches can do anything until the next item 5 s later.
-- THIS (server half): the moment GO! hits, every fighter in the round (players AND bots) gets ONE guaranteed START ITEM, handed and
-- equipped the same way RoundSystem / ItemPace5s hand items (clone of the Tool in ServerStorage.Items, the same 6-item cap, the same
-- "You got an item!" event, bots through BotBackpack). Default: the Hover Board, so everyone can surf straight at someone at GO!.
-- Nothing else: no odds, no item stats, no blessings, no economy, no RoundSystem change (it is locked and untouched). GO! is read from
-- what RoundSystem already does: it clears each player's RoundFrozen attribute at GO! (player half) and fires RoundStateEvent
-- "RoundStart" 1 s later (fallback). The client half (SOPRoundStartV2Client) does the pillar intro and the callouts.
-- SWITCHES (ReplicatedStorage.RoundStartV2, BoolValue, default true = on):
--   Value false            -> the whole round start V2 is off (no start item here, no intro / callouts on the client).
--   attribute StartItem    -> the Tool name in ServerStorage.Items to hand at GO! ("Hover Board"); "" = no start item.
--   attribute CameraIntro  -> false = no camera swoop (client).   attribute GoHint -> false = no "CLICK TO RIDE" line (client).
--   attribute Callouts     -> true = "N LEFT" / FIRST KNOCKOFF chips (client). OFF by default (the owner: less text on screen).
-- ROLLBACK: set RoundStartV2.Value = false, or delete this script + StarterPlayerScripts.SOPRoundStartV2Client.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local DEFAULT_ITEM = "Hover Board"
local flag = RS:FindFirstChild("RoundStartV2")
if not (flag and flag:IsA("BoolValue")) then
	flag = Instance.new("BoolValue")
	flag.Name = "RoundStartV2"
	flag.Value = true
	flag.Parent = RS
end
if flag:GetAttribute("StartItem") == nil then flag:SetAttribute("StartItem", DEFAULT_ITEM) end
if flag:GetAttribute("CameraIntro") == nil then flag:SetAttribute("CameraIntro", true) end
if flag:GetAttribute("Callouts") == nil then flag:SetAttribute("Callouts", false) end
if flag:GetAttribute("GoHint") == nil then flag:SetAttribute("GoHint", true) end

local roundEvent = RS:FindFirstChild("RoundUIEvent") or RS:WaitForChild("RoundUIEvent", 10)
local ItemCap = nil
pcall(function() ItemCap = require(SSS:WaitForChild("ItemCap", 5)) end)
local BB = nil
pcall(function() BB = require(SSS:WaitForChild("BotBackpack", 5)) end)
local ItemsFolder = SS:FindFirstChild("Items") or SS:WaitForChild("Items", 10)
local arena = Workspace:FindFirstChild("Arena") or Workspace:WaitForChild("Arena", 30)

local function on() return flag.Value == true end
local function template()
	local nm = flag:GetAttribute("StartItem")
	if type(nm) ~= "string" or nm == "" or not ItemsFolder then return nil end
	local t = ItemsFolder:FindFirstChild(nm)
	return (t and t:IsA("Tool")) and t or nil
end
local function aliveBody(model)
	local root = model and model:FindFirstChild("HumanoidRootPart")
	local hum = model and model:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return false end
	local wc = arena and arena:FindFirstChild("WaterController")
	local kp = wc and wc:FindFirstChild("KillPlane")
	if kp and kp:IsA("BasePart") and root.Position.Y < kp.Position.Y then return false end
	return true
end
local function timeStopped()
	return (tonumber(Workspace:GetAttribute("SOPTimeStoppedUntil")) or 0) > Workspace:GetServerTimeNow()
end

-- one give per fighter per round: [model] = round number it got its start item in
local gotIn = setmetatable({}, { __mode = "k" })
local roundNo = 0
local botsDoneFor = 0
local stats = { players = 0, bots = 0, skippedFull = 0 }
_G.SOPRoundStartV2 = { stats = stats }

local function givePlayer(p)
	if not on() then return end
	local tpl = template()
	local char = p.Character
	if not tpl or not char or gotIn[char] == roundNo then return end
	if p:GetAttribute("InRound") ~= true or not aliveBody(char) then return end
	gotIn[char] = roundNo
	if ItemCap and ItemCap.isFull and ItemCap.isFull(p) then stats.skippedFull += 1 return end
	local clone = tpl:Clone()
	clone:SetAttribute("SOPStartItem", true)
	clone.Parent = char
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then pcall(function() hum:EquipTool(clone) end) end
	stats.players += 1
	if roundEvent then pcall(function() roundEvent:FireClient(p, "ItemReceived", "You got an item!") end) end
end
local function giveBots()
	if not on() or botsDoneFor == roundNo then return end
	botsDoneFor = roundNo
	local tpl = template()
	local bots = Workspace:FindFirstChild("Bots")
	if not tpl or not bots or not BB then return end
	for _, b in ipairs(bots:GetChildren()) do
		if b:IsA("Model") and b:GetAttribute("IsBot") and gotIn[b] ~= roundNo and aliveBody(b) then
			gotIn[b] = roundNo
			if not (ItemCap and ItemCap.isModelFull and ItemCap.isModelFull(b)) then
				local bp = BB.get(b, true)
				if bp then
					local clone = tpl:Clone()
					clone:SetAttribute("SOPStartItem", true)
					clone.Parent = bp
					stats.bots += 1
				end
			end
		end
	end
end

-- a round "arms" when RoundSystem freezes a player for the 3-2-1 (RoundFrozen = true while InRound); GO! = RoundFrozen cleared
local armed = false
local function onFrozenChanged(p)
	local fr = p:GetAttribute("RoundFrozen")
	if fr == true then
		if not armed then armed = true roundNo += 1 end
		return
	end
	if fr == nil and armed and p:GetAttribute("InRound") == true then
		-- GO!: RoundSystem clears every player's RoundFrozen in one loop, then restores walk speeds; give right after that frame
		task.defer(function()
			if timeStopped() then return end
			pcall(givePlayer, p)
			pcall(giveBots)
		end)
	end
end
local function hook(p)
	p:GetAttributeChangedSignal("RoundFrozen"):Connect(function() onFrozenChanged(p) end)
end
Players.PlayerAdded:Connect(hook)
for _, p in ipairs(Players:GetPlayers()) do hook(p) end

-- fallback + reset: RoundStart (1 s after GO!) catches anyone the GO! signal missed; Intermission closes the round
local rse = SSS:FindFirstChild("RoundStateEvent") or SSS:WaitForChild("RoundStateEvent", 10)
if rse and rse:IsA("BindableEvent") then
	rse.Event:Connect(function(state)
		if state == "RoundStart" then
			if not armed then armed = true roundNo += 1 end
			task.defer(function()
				for _, p in ipairs(Players:GetPlayers()) do
					if p:GetAttribute("InRound") == true and p:GetAttribute("RoundFrozen") == nil then pcall(givePlayer, p) end
				end
				pcall(giveBots)
			end)
		elseif state == "Intermission" then
			armed = false
		end
	end)
end
print("[SOPRoundStartV2] ready, start item:", flag:GetAttribute("StartItem"), "on:", flag.Value)
````

## s0247-part-1

Path: `ServerScriptService/SOPSeaRing.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `eaa70d3703110ae6a44aa67b631d0100926d8889734807934590c2108689f2c8`.

````lua
-- SOPSeaRing (Tab, Nov 9 2026). the owner 7:31 PM Nov 8: "the decorations in the ocean are too damn close + there's like no fog
-- and the items location, I can see a split in the water surface".
-- LOOKS ONLY. The static sea WaterTerrain makes at server start is 880 x 880 (it ends 440 studs from the centre), and the ocean
-- decor hung past that edge, so you could see the water surface stop under the decor: that was the split. The decor now sits
-- farther out, so this script widens the SAME static sea (plain terrain water, surface y 0, 80 deep, the same grid) out to
-- 1280 x 1280 (640 from the centre), once, right after WaterTerrain has made its sea. The fog (Lighting.SOPEdgeFog) hides the
-- new far edge. It only fills the ring between 440 and 640: the arena, the rise band (out to 360), RoundSystem's core, the
-- kill plane, drowning, the rise timing and every Water* script are untouched.
-- ROLLBACK: delete this script (the sea is 880 x 880 again; then move the decor back inside 440).
local Workspace = game:GetService("Workspace")
local Terrain = Workspace.Terrain

local CX, CZ = 200, 0 -- arena centre (same as WaterTerrain)
local SEA_Y = 0
local DEPTH = 80      -- same depth as WaterTerrain's sea, so the water reads the same colour right across the old edge
local OUT_HALF = 640

-- wait for WaterTerrain's Terrain:Clear() + sea fill (it sets SOPSeaHalf right after), so our ring is never cleared
local t0 = os.clock()
while Workspace:GetAttribute("SOPSeaHalf") == nil and os.clock() - t0 < 60 do task.wait(0.1) end
local inner = tonumber(Workspace:GetAttribute("SOPSeaHalf")) or 440
if inner >= OUT_HALF then return end

local w = OUT_HALF - inner
local mid = inner + w / 2
local y = SEA_Y - DEPTH / 2
local ok, err = pcall(function()
	Terrain:FillBlock(CFrame.new(CX, y, CZ + mid), Vector3.new(OUT_HALF * 2, DEPTH, w), Enum.Material.Water)
	Terrain:FillBlock(CFrame.new(CX, y, CZ - mid), Vector3.new(OUT_HALF * 2, DEPTH, w), Enum.Material.Water)
	Terrain:FillBlock(CFrame.new(CX + mid, y, CZ), Vector3.new(w, DEPTH, inner * 2), Enum.Material.Water)
	Terrain:FillBlock(CFrame.new(CX - mid, y, CZ), Vector3.new(w, DEPTH, inner * 2), Enum.Material.Water)
end)
if not ok then warn("[SOPSeaRing] " .. tostring(err)) end
Workspace:SetAttribute("SOPSeaOuterHalf", OUT_HALF)
````

## s0248-part-1

Path: `ServerScriptService/SOPSettingsServer.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `ccd18c452427abf6397618abef92b7721f5abbba85248d01dfaa611d968bc899`.

````lua
-- SOPSettingsServer (Tab, Nov 10 2026, Settings remake). the owner, Nov 9 7:57 PM: "most settings don't work especially the afk mode
-- bro whenever I join the game and click afk mode i still fucking teleport".
-- WHY AFK FAILED (v945): the Settings switch set AFKMode on the client only and sent it through RoundSystem's SettingsUpdate, which
--  (1) drops every message until the save has loaded (AntiCheat:isSane needs DataLoaded) - a toggle right after joining was lost,
--  (2) shares a 10-per-5-s limit with every other setting, and (3) StarterPickServer's join hold then forced AFKMode = false and put
--  any "true" back to false for 6 s. The switch kept showing ON (client copy) while the server had it off, so the round took them.
-- NOW: the player's wish is AFKWanted, owned HERE (own remote, no DataLoaded gate, own limit), saved in DataStore SOPSettings_v1
--  (UpdateAsync, one key per player, only the keys below). AFKMode (what RoundSystem reads when it picks players) is kept equal to
--  AFKWanted OR the starter-pick join hold, and put back at once if anything else changes it. StarterPickServer's release restores
--  AFKWanted (it used to write false). Off = AFKMode false = the next round takes them as normal.
-- Also saved here (new Nov 10 settings, client-side effects only): BubbleChat, HideOthersFX, AmbienceMuted.
-- v947: UISize ("Small" | "Normal" | "Large"), ConfirmBuy (default on), AutoClaimDaily (default off). Client-side only too: the
--  confirm popup and the auto-claim are new client scripts (SOPConfirmBuy, SOPAutoDaily); no shop or reward code changed.
-- v948: AutoStopOn (string: the blessings Auto Roll stops on, names joined by ","; only real blessing names, each once).
--  Written by the Roll screen's "Stop on" picker. Read by the Roll screen only; the roll itself (KitHandler) never reads it.
-- v96x (GUI helper): ScreenFlash, ShowKillFeed, ShowKillCam, ShowBotChat (all default on).
-- Nothing here touches odds, rewards, coins, rolls, blessings or the main save (DataManager / DataSaveCore are not used).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local DSS = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local STORE_NAME = "SOPSettings_v1"
local KEYS = { AFKWanted = "boolean", BubbleChat = "boolean", HideOthersFX = "boolean", AmbienceMuted = "boolean",
	UISize = "string", ConfirmBuy = "boolean", AutoClaimDaily = "boolean", -- v947: UI Size, Confirm Before Buying, Auto-Claim Daily
	AutoStopOn = "string", -- v948: Auto Roll "Stop on" picks
	-- v96x (GUI helper, Nov 10): Screen Flash, Kill Feed, Kill Cam, Bot Chat (client-side looks only; read by SOPFeelCore / KnockoffFX,
	-- RoundUILocalScript, KillCam and BotChatClient). Same save, same record, same atomic UpdateAsync as every key above.
	ScreenFlash = "boolean", ShowKillFeed = "boolean", ShowKillCam = "boolean", ShowBotChat = "boolean",
	EquippedTitle = "string" } -- Batch 42: the shown title ("" = none; CoinHandler auto-equips on earn)
local DEFAULTS = { AFKWanted = false, BubbleChat = true, HideOthersFX = false, AmbienceMuted = false,
	UISize = "Normal", ConfirmBuy = true, AutoClaimDaily = false, AutoStopOn = "",
	ScreenFlash = true, ShowKillFeed = true, ShowKillCam = true, ShowBotChat = true,
	EquippedTitle = "" }
local ALLOWED = { UISize = { Small = true, Normal = true, Large = true } } -- string settings take only these words
-- v948: settings checked by a rule instead of a word list
local BLESSING_NAMES = { Kangaroo = true, Flash = true, Tank = true, Swimmer = true, ["Hot Potato"] = true, Sloth = true, Phantom = true,
	["Web Shooter"] = true, Builderman = true, ["Keyboard Warrior"] = true, Phoenix = true, Judas = true, Berserker = true, Infinity = true,
	Necromancer = true, Seraph = true, Chronos = true }
-- Batch 42 (earnable titles, BedWars / Anime Vanguards pattern): the four
-- titles, their shown text and their colour. CoinHandler awards Title_<id>;
-- this script owns EquippedTitle (which one shows) and the overhead tag.
local TITLES42 = {
	PillarKing = { text = "PILLAR KING", color = Color3.fromHex("F5B73B") }, -- 100 wins
	Untouchable = { text = "UNTOUCHABLE", color = Color3.fromHex("A95CF5") }, -- 10 wins in a row
	FirstBlood = { text = "FIRST BLOOD", color = Color3.fromHex("FF3B3B") }, -- 50 first KOs of a round
	ComebackKid = { text = "COMEBACK KID", color = Color3.fromHex("2ECC71") }, -- win a round with 0 KOs
}
local VALID = {
	AutoStopOn = function(v)
		if #v > 400 then return false end
		local seen = {}
		for nm in string.gmatch(v, "[^,]+") do
			if not BLESSING_NAMES[nm] or seen[nm] then return false end
			seen[nm] = true
		end
		return true
	end,
	EquippedTitle = function(v)
		return v == "" or TITLES42[v] ~= nil
	end,
}

local store = nil
pcall(function() store = DSS:GetDataStore(STORE_NAME) end)

local remote = RS:FindFirstChild("SOPSettingsSet")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "SOPSettingsSet"
	remote.Parent = RS
end

local data = {} -- [player] = { key = value }
local dirty = {} -- [player] = true when a change waits to be written
local loaded = {} -- [player] = true once the read finished (or gave up)
local lastWrite = {}
local changedKeys = {} -- v952: [player] = { key = true } changed by the player this session (before the save loaded too)
local function key(p) return "u_" .. tostring(p.UserId) end

-- ===== AFK: AFKMode follows AFKWanted (or the starter-pick join hold) =====
local function wantAFK(p)
	if p:GetAttribute("StarterPickHold") == true then return true end
	return p:GetAttribute("AFKWanted") == true
end
local fixing = {}
local function enforce(p)
	if p.Parent ~= Players or fixing[p] then return end
	local want = wantAFK(p)
	if (p:GetAttribute("AFKMode") == true) ~= want then
		fixing[p] = true
		p:SetAttribute("AFKMode", want)
		fixing[p] = nil
	end
end

-- the "AFK" tag over the head: made on the server so EVERYONE sees it (the old one was made on the AFK player's own screen only)
local INK, NAVY, GOLD = Color3.fromRGB(4, 13, 41), Color3.fromRGB(30, 42, 74), Color3.fromRGB(245, 183, 59)
local function tagFor(p)
	local ch = p.Character
	local head = ch and ch:FindFirstChild("Head")
	local old = head and head:FindFirstChild("SOPAFKTag")
	local on = p:GetAttribute("AFKWanted") == true
	if not on then
		if old then old:Destroy() end
		return
	end
	if not head or old then return end
	local bb = Instance.new("BillboardGui")
	bb.Name = "SOPAFKTag"
	bb.Size = UDim2.fromOffset(96, 34)
	bb.StudsOffset = Vector3.new(0, 2.6, 0)
	bb.AlwaysOnTop = false
	bb.LightInfluence = 0
	bb.MaxDistance = 90
	bb.ResetOnSpawn = false
	local pill = Instance.new("Frame")
	pill.Name = "Pill"
	pill.Size = UDim2.fromScale(1, 1)
	pill.BackgroundColor3 = Color3.new(1, 1, 1)
	pill.Parent = bb
	local c = Instance.new("UICorner") c.CornerRadius = UDim.new(1, 0) c.Parent = pill
	local s = Instance.new("UIStroke") s.Thickness = 2.5 s.Color = GOLD s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border s.Parent = pill
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.Font = Enum.Font.FredokaOne
	l.Text = "AFK"
	l.TextSize = 20
	l.TextColor3 = NAVY
	l.Parent = pill
	bb.Parent = head
	bb.Adornee = head
end

-- Batch 42 (earnable titles): the shown title over the head, server-made so
-- EVERYONE sees it — the same pattern as the AFK tag above (tagFor). White
-- pill, title-coloured text + border; sits at 3.4 studs, above the AFK tag
-- (2.6) and the client % tag (2.6-2.7), so the three never overlap. Rebuilt
-- on CharacterAdded and whenever EquippedTitle changes; updating in place
-- when the tag already exists (a re-equip never duplicates it).
local function titleTagFor(p)
	local ch = p.Character
	local head = ch and ch:FindFirstChild("Head")
	local old = head and head:FindFirstChild("SOPTitleTag")
	local id = p:GetAttribute("EquippedTitle")
	local def = type(id) == "string" and id ~= "" and TITLES42[id] or nil
	if not def then
		if old then old:Destroy() end
		return
	end
	if not head then return end
	if old then
		local pill = old:FindFirstChild("Pill")
		local l = pill and pill:FindFirstChild("Label")
		local s = pill and pill:FindFirstChild("UIStroke")
		if l then l.Text = def.text l.TextColor3 = def.color end
		if s then s.Color = def.color end
		return
	end
	local bb = Instance.new("BillboardGui")
	bb.Name = "SOPTitleTag"
	bb.Size = UDim2.fromOffset(170, 32)
	bb.StudsOffset = Vector3.new(0, 3.4, 0)
	bb.AlwaysOnTop = false
	bb.LightInfluence = 0
	bb.MaxDistance = 120
	bb.ResetOnSpawn = false
	local pill = Instance.new("Frame")
	pill.Name = "Pill"
	pill.Size = UDim2.fromScale(1, 1)
	pill.BackgroundColor3 = Color3.new(1, 1, 1)
	pill.Parent = bb
	local c = Instance.new("UICorner") c.CornerRadius = UDim.new(1, 0) c.Parent = pill
	local s = Instance.new("UIStroke") s.Thickness = 2.5 s.Color = def.color s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border s.Parent = pill
	local l = Instance.new("TextLabel")
	l.Name = "Label"
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.Font = Enum.Font.FredokaOne
	l.Text = def.text
	l.TextScaled = true
	l.TextColor3 = def.color
	l.Parent = pill
	bb.Parent = head
	bb.Adornee = head
end

local function save(p, final)
	if not store or not data[p] then return end
	if not final and lastWrite[p] and os.clock() - lastWrite[p] < 6 then return end -- the debounce below writes it a moment later
	lastWrite[p] = os.clock()
	dirty[p] = nil
	local snapshot = {}
	for k in pairs(KEYS) do snapshot[k] = data[p][k] end
	local uid = p.UserId
	task.spawn(function()
		for i = 1, 3 do
			local ok = pcall(function()
				store:UpdateAsync("u_" .. tostring(uid), function(old)
					local rec = type(old) == "table" and old or {}
					for k, typ in pairs(KEYS) do
						if type(snapshot[k]) == typ then rec[k] = snapshot[k] end
					end
					rec.v = 1
					rec.t = os.time()
					return rec
				end)
			end)
			if ok then return end
			task.wait(1.5 * i)
		end
	end)
end

local function set(p, k, v, fromSave)
	if KEYS[k] == nil or type(v) ~= KEYS[k] then return end
	if ALLOWED[k] and not ALLOWED[k][v] then return end
	if VALID[k] and not VALID[k](v) then return end
	data[p] = data[p] or {}
	data[p][k] = v
	p:SetAttribute(k, v)
	if k == "AFKWanted" then enforce(p) tagFor(p) end
	if not fromSave then
		dirty[p] = true
		changedKeys[p] = changedKeys[p] or {}
		changedKeys[p][k] = true
	end
end

local function hook(p)
	data[p] = data[p] or {}
	-- start from the defaults straight away (the round hold already keeps a brand-new player out while this loads)
	for k, v in pairs(DEFAULTS) do if p:GetAttribute(k) == nil then p:SetAttribute(k, v) end end
	p:GetAttributeChangedSignal("AFKMode"):Connect(function() enforce(p) end)
	p:GetAttributeChangedSignal("StarterPickHold"):Connect(function() task.defer(enforce, p) end)
	p.CharacterAdded:Connect(function() task.wait(0.4) if p.Parent == Players then tagFor(p) titleTagFor(p) end end)
	-- Batch 42: the shown title follows EquippedTitle, and a CoinHandler
	-- auto-equip (which sets the attribute directly — it cannot call set())
	-- is written into this server's saved copy so the title survives a
	-- rejoin. No loop: this only writes data[p], never set().
	p:GetAttributeChangedSignal("EquippedTitle"):Connect(function()
		titleTagFor(p)
		local v = p:GetAttribute("EquippedTitle")
		if type(v) ~= "string" then return end
		data[p] = data[p] or {}
		if data[p].EquippedTitle ~= v then data[p].EquippedTitle = v dirty[p] = true end
	end)
	task.spawn(function()
		local rec, okRead = nil, false
		if store then
			for i = 1, 3 do
				local ok, r = pcall(function() return store:GetAsync(key(p)) end)
				if ok then rec, okRead = r, true break end
				task.wait(i)
			end
		end
		if p.Parent ~= Players then return end
		if type(rec) == "table" then
			for k, typ in pairs(KEYS) do
				-- a change the player already made while this was loading wins over the old save - for THAT key only
				-- (v952: was "any change at all", so one quick toggle right after joining threw away every other saved setting)
				local mine = changedKeys[p] and changedKeys[p][k]
				if type(rec[k]) == typ and not mine then set(p, k, rec[k], true) end -- set() drops a word not in ALLOWED
			end
		end
		loaded[p] = true
		p:SetAttribute("SOPSettingsLoaded", true)
		p:SetAttribute("SOPSettingsReadOk", okRead)
		enforce(p)
		tagFor(p)
	end)
end
Players.PlayerAdded:Connect(hook)
for _, p in ipairs(Players:GetPlayers()) do task.spawn(hook, p) end

-- client -> server: one setting at a time, own limit (20 per 10 s), never waits for the main save
local hits = {}
remote.OnServerEvent:Connect(function(p, k, v)
	if type(k) ~= "string" or KEYS[k] == nil or type(v) ~= KEYS[k] then return end
	if ALLOWED[k] and not ALLOWED[k][v] then return end
	if VALID[k] and not VALID[k](v) then return end
	local now = os.clock()
	local h = hits[p]
	if not h or now - h.t0 > 10 then h = { t0 = now, n = 0 } hits[p] = h end
	h.n += 1
	if h.n > 20 then
		-- v952: a dropped change is answered with the server's value, so the switch never shows ON while the server has it OFF
		-- (the Settings panel already showed the tap locally; SOPSettingsClient puts this value back on the screen)
		pcall(function() remote:FireClient(p, k, p:GetAttribute(k)) end)
		return
	end
	if k == "EquippedTitle" and v ~= "" and p:GetAttribute("Title_" .. v) ~= true then
		-- Batch 42: a title can only be equipped once earned (CoinHandler awards
		-- Title_<id>); a forged pick is answered with the server's value, the
		-- same v952 pattern as a rate-limited tap.
		pcall(function() remote:FireClient(p, k, p:GetAttribute(k)) end)
		return
	end
	set(p, k, v)
end)

-- debounced writes (a change is written within ~6 s; leaving / shutdown writes at once)
task.spawn(function()
	while true do
		task.wait(3)
		for p in pairs(dirty) do
			if p.Parent == Players then save(p, false) else dirty[p] = nil end
		end
	end
end)
Players.PlayerRemoving:Connect(function(p)
	if dirty[p] then save(p, true) end
	data[p] = nil dirty[p] = nil loaded[p] = nil lastWrite[p] = nil hits[p] = nil fixing[p] = nil changedKeys[p] = nil
end)
game:BindToClose(function()
	if RunService:IsStudio() then return end
	for _, p in ipairs(Players:GetPlayers()) do if dirty[p] then save(p, true) end end
	task.wait(2)
end)

-- a player who turns AFK on DURING a round is still in that round (RoundSystem took them at the start); RoundSystem's reset skips
-- AFK players when it sends everyone back to the lobby, so such a player was left standing in the arena. They are respawned in
-- the lobby instead (the same respawn a knocked-out player gets). Watches the round's own end signal; RoundSystem is not edited.
local RoundStateEvent = SSS:WaitForChild("RoundStateEvent", 30)
if RoundStateEvent and RoundStateEvent:IsA("BindableEvent") then
	RoundStateEvent.Event:Connect(function(state)
		if state ~= "Intermission" then return end
		local list = {}
		for _, p in ipairs(Players:GetPlayers()) do
			if p:GetAttribute("InRound") == true and p:GetAttribute("AFKWanted") == true then table.insert(list, p) end
		end
		if #list == 0 then return end
		task.delay(0.6, function()
			for _, p in ipairs(list) do
				if p.Parent == Players and p:GetAttribute("AFKWanted") == true and p:GetAttribute("InRound") ~= true then
					pcall(function() p:LoadCharacter() end)
				end
			end
		end)
	end)
end

print("[SOPSettingsServer] ready")
````

## s0249-part-1

Path: `ServerScriptService/SOPTutorialServer.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `233cf2ebbb08bb8e38ffabf33f9577d74799e0b4b56d0567d84539b7a76ec328`.

````lua
-- SOPTutorialServer (Tab, Nov 10 2026, overnight). The server half of the NEW-PLAYER TUTORIAL (SOPTutorialClient draws it).
-- the owner, Nov 9: the game is "too complicated esp for kids". The tutorial is 4 short cards, each up for ~3 s, shown once per account.
-- The flag: key TutorialDone in the player's existing settings record (DataStore SOPSettings_v1, key "u_<UserId>", the same record
-- SOPSettingsServer keeps). Written ATOMICALLY with UpdateAsync that only adds TutorialDone = true and keeps every other field;
-- SOPSettingsServer's own UpdateAsync also starts from the stored record and only writes its own keys, so neither drops the other's.
-- No other store, no main save (DataManager / DataSaveCore not used), nothing about coins, rolls, blessings or odds.
-- Player attribute SOPTutorialDone: nil while loading, false = show the tutorial, true = done (a failed read = true, so a store
-- outage never shows it to a veteran).
-- Remote ReplicatedStorage.SOPTutorial (RemoteEvent): the client says "done" (finished or SKIP); once per player per server.
-- Test helper (game creator / SOP_Tester8 only): chat "/tutorial" = show it again this session (the save is not changed).
-- SWITCH: ReplicatedStorage.NewPlayerTutorial (BoolValue, default true). false = nobody sees it (and the old How to Play auto-open
-- comes back). ROLLBACK: NewPlayerTutorial = false, or delete this script + StarterPlayerScripts.SOPTutorialClient.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local DSS = game:GetService("DataStoreService")

local STORE_NAME = "SOPSettings_v1"
local CREATOR_ID = <owner user id>
local ALLOW_NAMES = { SOP_Tester8 = true }

local flag = RS:FindFirstChild("NewPlayerTutorial")
if not (flag and flag:IsA("BoolValue")) then
	flag = Instance.new("BoolValue")
	flag.Name = "NewPlayerTutorial"
	flag.Value = true
	flag.Parent = RS
end
local remote = RS:FindFirstChild("SOPTutorial")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "SOPTutorial"
	remote.Parent = RS
end

local store = nil
pcall(function() store = DSS:GetDataStore(STORE_NAME) end)
local function key(uid) return "u_" .. tostring(uid) end
local saved = {} -- [player] = true once TutorialDone is written this session
local stats = { shown = 0, done = 0, writeFails = 0 }
_G.SOPTutorial = { stats = stats }

local function load(p)
	local done, okRead = nil, false
	if store then
		for i = 1, 3 do
			local ok, rec = pcall(function() return store:GetAsync(key(p.UserId)) end)
			if ok then
				okRead = true
				done = type(rec) == "table" and rec.TutorialDone == true
				break
			end
			task.wait(i)
		end
	end
	if p.Parent ~= Players then return end
	if not okRead then done = true end -- unknown = don't show (never nag a veteran when the store is down)
	if done == false then stats.shown += 1 end
	p:SetAttribute("SOPTutorialDone", done)
end
Players.PlayerAdded:Connect(function(p) task.spawn(load, p) end)
for _, p in ipairs(Players:GetPlayers()) do task.spawn(load, p) end

local function markDone(p)
	if saved[p] then return end
	saved[p] = true
	p:SetAttribute("SOPTutorialDone", true)
	stats.done += 1
	if not store then return end
	local uid = p.UserId
	task.spawn(function()
		for i = 1, 3 do
			local ok = pcall(function()
				store:UpdateAsync(key(uid), function(old)
					local rec = type(old) == "table" and old or {}
					if rec.TutorialDone == true then return nil end -- already saved: no write
					rec.TutorialDone = true
					rec.v = rec.v or 1
					return rec
				end)
			end)
			if ok then return end
			task.wait(1.5 * i)
		end
		stats.writeFails += 1
	end)
end
remote.OnServerEvent:Connect(function(p, what)
	if what == "done" then markDone(p) end
end)

local function canTest(p) return p.UserId == CREATOR_ID or ALLOW_NAMES[p.Name] == true or game.CreatorId == p.UserId end
local function hookChat(p)
	p.Chatted:Connect(function(msg)
		if type(msg) == "string" and string.lower(msg) == "/tutorial" and canTest(p) then
			saved[p] = nil
			p:SetAttribute("SOPTutorialDone", false)
		end
	end)
end
Players.PlayerAdded:Connect(hookChat)
for _, p in ipairs(Players:GetPlayers()) do hookChat(p) end
Players.PlayerRemoving:Connect(function(p) saved[p] = nil end)
print("[SOPTutorialServer] ready, on:", flag.Value)
````

## s0250-part-1

Path: `ServerScriptService/SOPWaterDecorRise.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `a47b1255ddcc6396b6660f867c3e9df4427e84e87046a73806b3faa65b5eb1f4`.

````lua
-- SOPWaterDecorRise (Tab, Nov 8 2026). the owner 10:12 AM: "Closer + bigger plus reduce the fog so it's behind the decorations".
-- LOOKS ONLY. The ocean decor (Workspace.SOPWaterDecor) sits on the sea just outside the rise band (the band is terrain water out
-- to 360 studs from the centre; the decor starts at 362.5). When the sudden-death water rises, the band becomes a tall block of
-- water and the decor would end up behind / under it. This script lifts every decor piece with the band's top, so they keep
-- floating on the water line, and lowers them back when RoundSystem removes the rise at round end.
-- It only READS the 4 RisingWaterRing parts that RoundSystem makes (same way WaterTerrain does) and only MOVES the decor parts
-- (anchored, no collision / touch / query). Nothing here touches the water, the drown check, the kill plane or any player.
-- ROLLBACK: delete this script (the decor then stays at sea level).
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")

local SEA_Y = 0
local folder = Workspace:WaitForChild("SOPWaterDecor", 60)
if not folder then return end

local pieces = {} -- [part] = base CFrame (at sea level)
for _, p in ipairs(folder:GetChildren()) do
	if p:IsA("BasePart") then pieces[p] = p.CFrame end
end

local rings = {}
local pending = false
local lastLift = 0
local function apply()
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
	-- same 4-stud steps the band's terrain water fills in (WaterTerrain rounds the ring top the same way)
	local lift = 0
	if top then lift = math.max(0, math.floor(top / 4 + 0.5) * 4 - SEA_Y) end
	if lift == lastLift then return end
	local dur = (lift > lastLift) and 0.9 or 1.5
	lastLift = lift
	for p, base in pairs(pieces) do
		if p.Parent then
			pcall(function()
				TweenService:Create(p, TweenInfo.new(dur, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { CFrame = base + Vector3.new(0, lift, 0) }):Play()
			end)
		end
	end
end
local function queue() if not pending then pending = true task.defer(apply) end end
local function hookRing(p)
	if rings[p] or not p:IsA("BasePart") or p.Name ~= "RisingWaterRing" then return end
	rings[p] = true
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
-- safety net: if a ring update was ever missed, re-read every 2 s (cheap: 4 parts)
task.spawn(function()
	while true do
		task.wait(2)
		queue()
	end
end)
````

## s0251-part-1

Path: `ServerScriptService/SOPWorldClock.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `d1c6c3901b85923dfc747f199d2bf89130bdc02d438f93d04d57466ed17e6a24`.

````lua
-- SOPWorldClock (Tab, SOP Test v395, Oct 22 2026; the owner 8:31 AM: "whenever the freeze occurs only Chronos can move").
-- Server-side "world time" for Chronos's Temporal Stasis. TemporalStasisServer calls stop() at the snap and resume() when time
-- comes back. Scripts that time things in the world (item fuses, effect lifetimes, step loops) use W.task in place of the
-- built-in task library: task.delay / task.wait then do not count the seconds time was stopped, so a fuse that had 1.2 s left
-- still has 1.2 s left after the freeze. Rule: a timer only waits out a stop that BEGAN after the timer was started, so
-- whatever Chronos starts during his own freeze runs normally. task.spawn / task.defer / task.cancel are the built-in ones.
-- Self-healing: a stop that is never resumed ends by itself at its own end time (+0.5 s).
local W = {}
local stops = {} -- { a = os.clock() at the snap, b = os.clock() when time came back (nil while stopped), untilT = latest end }
local current = nil

local function prune(now)
	local i = 1
	while i <= #stops do
		local s = stops[i]
		if s.b and now - s.b > 600 then table.remove(stops, i) else i += 1 end
	end
end
local function settle(now)
	if current and now >= current.untilT then current.b = current.untilT current = nil end
end

-- the snap: world time stands still until resume() (or until `seconds` + 0.5 s at the latest)
function W.stop(seconds)
	local now = os.clock()
	settle(now)
	local untilT = now + math.max(0, tonumber(seconds) or 4.5) + 0.5
	if current then
		current.untilT = math.max(current.untilT, untilT)
	else
		current = { a = now, b = nil, untilT = untilT }
		table.insert(stops, current)
	end
	prune(now)
	return current
end
function W.resume()
	local now = os.clock()
	settle(now)
	if current then current.b = now current = nil end
end
function W.stopped()
	settle(os.clock())
	return current ~= nil
end
-- seconds of stopped time since t0, counting only stops that began at or after t0
function W.heldSince(t0)
	local now = os.clock()
	settle(now)
	local s = 0
	for _, st in ipairs(stops) do
		if st.a >= t0 then
			local b = st.b or now
			if b > st.a then s += b - st.a end
		end
	end
	return s
end
local function blockedSince(t0) -- is time stopped right now by a stop that began after t0? (seconds left in it)
	settle(os.clock())
	if current and current.a >= t0 then return math.max(0.03, current.untilT - os.clock()) end
	return nil
end

-- Read-only query with the same start-during-stop exception as W.delay / W.wait.
function W.isHeld(t0)
 return blockedSince(t0) ~= nil
end

function W.delay(d, fn, ...)
	local args = table.pack(...)
	local t0 = os.clock()
	d = tonumber(d) or 0
	local function tick()
		local left = blockedSince(t0)
		if left then task.delay(math.min(left, 0.25), tick) return end
		local due = t0 + d + W.heldSince(t0) -- the plain due time, pushed back by every stop since it was set
		local now = os.clock()
		if due - now > 0.005 then task.delay(due - now, tick) return end
		task.spawn(fn, table.unpack(args, 1, args.n))
	end
	return task.delay(d, tick)
end
function W.wait(d)
	local t0 = os.clock()
	local r = task.wait(d)
	local base = os.clock() - t0 -- what the plain wait took
	while true do
		local left = blockedSince(t0)
		if left then
			task.wait(math.min(left, 0.25))
		else
			local due = t0 + base + W.heldSince(t0)
			local now = os.clock()
			if due - now <= 0.005 then break end
			task.wait(due - now)
		end
	end
	return r -- what the plain wait would have said (a step loop's dt doesn't jump after a freeze)
end
-- Debris:AddItem that waits out a freeze the same way (an effect that had 0.3 s left still has 0.3 s left)
function W.debris(real)
	local proxy = {}
	function proxy:AddItem(inst, life)
		W.delay(tonumber(life) or 10, function() if inst then pcall(function() inst:Destroy() end) end end)
	end
	return setmetatable(proxy, { __index = function(_, k) local v = real[k] if type(v) == "function" then return function(_, ...) return v(real, ...) end end return v end })
end
W.task = setmetatable({ delay = W.delay, wait = W.wait }, { __index = task })
_G.SOPWorldClock = W
return W
````

## s0252-part-1

Path: `ServerScriptService/SeraphFlightServer.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `1d2c909d8d94331a2e1c56f6ad35390675598e59c2e20c73b26b227a759f138e`.

````lua
-- SeraphFlightServer (Nov 10 2026, Tab task deafae32): the server side of Seraph's flight v2 (switch RS.SeraphV2, default true).
-- Owns her flight METER (6 s full, drains 1/s while flying, refills 0.75/s starting 1 s after she stops; full again at every
-- round start / respawn), says yes or no to every take-off, ends a flight when the meter is empty / the round ends / she is
-- frozen, and mirrors the state on her character (attributes Flying, SeraphGlide) so every client draws her flight + glide.
-- The body itself is moved by her own client (StarterPlayerScripts.SeraphFlightV2): a server velocity on a player-owned
-- character is dropped by that client (Nov 10 real-client lesson). The arena's Ceiling + walls (CanCollide) stay the hard limit.
-- Switch off (RS.SeraphV2 = false): this script turns the old StarterCharacterScripts.Flight back on for the next spawn and
-- KitAbilityHandler goes back to the old 5 s button glide. Nothing else changes.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")

local Core = require(RS:WaitForChild("SeraphFlightCore"))

local switch = RS:FindFirstChild("SeraphV2")
if not switch then
	switch = Instance.new("BoolValue")
	switch.Name = "SeraphV2"
	switch.Value = true
	switch.Parent = RS
end
local function on() return switch.Value == true end

local remote = RS:FindFirstChild("SeraphFlightV2")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "SeraphFlightV2"
	remote.Parent = RS
end

-- the old flight system: off while v2 is on (kept in place, untouched, as the rollback)
local function applyOldFlight()
	local scs = StarterPlayer:FindFirstChild("StarterCharacterScripts")
	local old = scs and scs:FindFirstChild("Flight")
	if not old then return end
	pcall(function() old.Enabled = not on() end)
	local srv = old:FindFirstChild("Scripts") and old.Scripts:FindFirstChild("Server")
	if srv then pcall(function() srv.Enabled = not on() end) end
end
applyOldFlight()

local S = {} -- [player] = { meter, flying, stopAt, startAt, lastMsg, msgN, msgT }
local function st(p)
	local s = S[p]
	if not s then
		s = { meter = Core.METER_MAX, flying = false, stopAt = -math.huge, startAt = 0, msgN = 0, msgT = 0, sent = -1 }
		S[p] = s
	end
	return s
end
local function isSeraph(p) return p:GetAttribute("CurrentKit") == "Seraph" end
local function charOf(p) return p.Character end
local function alive(c)
	local h = c and c:FindFirstChildOfClass("Humanoid")
	return h ~= nil and h.Health > 0
end

local function why(p)
	if not on() then return "off" end
	if not isSeraph(p) then return "kit" end
	if p:GetAttribute("InRound") ~= true then return "lobby" end
	if p:GetAttribute("RoundFrozen") then return "frozen" end
	local c = charOf(p)
	if not alive(c) then return "dead" end
	if type(c:GetAttribute("ChronosStasis")) == "number" then return "time" end
	if (tonumber(c:GetAttribute("SOPTimeStopUntil")) or 0) > os.clock() then return "time" end
	if (tonumber(c:GetAttribute("SOPFrozenUntil")) or 0) > 0 then return "ice" end
	return nil
end

local function writeMeter(p, s)
	local v = math.floor(s.meter * 10 + 0.5) / 10
	if v ~= s.sent then
		s.sent = v
		p:SetAttribute("SeraphMeter", v)
	end
end

local function setFlying(p, s, f, reason)
	s.flying = f
	if f then s.startAt = os.clock() else s.stopAt = os.clock() end
	local c = charOf(p)
	if c then
		c:SetAttribute("Flying", f)
		if not f and reason then c:SetAttribute("SeraphStopReason", reason) end
	end
end

local function stop(p, reason, tell)
	local s = S[p]
	if not s or not s.flying then return end
	setFlying(p, s, false, reason)
	if tell then remote:FireClient(p, reason == "empty" and "empty" or "stop", reason) end
end

local function rate(s)
	local now = os.clock()
	if now - s.msgT > 1 then s.msgT, s.msgN = now, 0 end
	s.msgN += 1
	return s.msgN <= 12
end

remote.OnServerEvent:Connect(function(p, what, a)
	local s = st(p)
	if not rate(s) then return end
	if what == "start" then
		if s.flying then return end
		local w = why(p)
		if not w and s.meter < Core.START_MIN - 0.15 then w = "meter" end
		if w then
			remote:FireClient(p, "deny", w == "meter" and "Wings need a moment!" or "")
			return
		end
		setFlying(p, s, true)
	elseif what == "stop" then
		if s.flying then setFlying(p, s, false, type(a) == "string" and a:sub(1, 12) or "button") end
	elseif what == "glide" then
		local c = charOf(p)
		if c and isSeraph(p) and on() then c:SetAttribute("SeraphGlide", (a == true and p:GetAttribute("InRound") == true) or nil) end
	end
end)

-- the meter clock (10 Hz)
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.1 then return end
	local step = math.min(acc, 0.5)
	acc = 0
	for p, s in pairs(S) do
		if p.Parent ~= Players then S[p] = nil continue end
		if s.flying then
			local w = why(p)
			if w then stop(p, w, true)
			else
				s.meter = Core.meter(s.meter, step, true, 0)
				if s.meter <= 0 then s.meter = 0 stop(p, "empty", true) end
				-- a flight can never outlast a full meter (+ a little lag slack)
				if s.flying and os.clock() - s.startAt > Core.METER_MAX + 1.5 then stop(p, "empty", true) end
			end
		else
			local gc = charOf(p) -- TuneNov10b: no refill while she glides in the air (the client mirrors the glide on her character)
			s.meter = Core.meter(s.meter, step, false, os.clock() - s.stopAt, gc ~= nil and gc:GetAttribute("SeraphGlide") == true)
		end
		if isSeraph(p) then writeMeter(p, s) end
	end
end)

local function reset(p)
	local s = st(p)
	if s.flying then setFlying(p, s, false, "reset") end
	s.meter = Core.METER_MAX
	s.stopAt = -math.huge
	writeMeter(p, s)
end

local function hook(p)
	st(p)
	p.CharacterAdded:Connect(function(c)
		reset(p)
		local h = c:WaitForChild("Humanoid", 10)
		if h then h.Died:Connect(function() stop(p, "dead", true) local cc = charOf(p) if cc then cc:SetAttribute("SeraphGlide", nil) end end) end
	end)
	p:GetAttributeChangedSignal("InRound"):Connect(function()
		if p:GetAttribute("InRound") == true then reset(p)
		else
			stop(p, "round", true)
			local c = charOf(p) if c then c:SetAttribute("SeraphGlide", nil) end
		end
	end)
	p:GetAttributeChangedSignal("CurrentKit"):Connect(function()
		if not isSeraph(p) then
			stop(p, "kit", true)
			local c = charOf(p) if c then c:SetAttribute("SeraphGlide", nil) end
		end
		reset(p)
	end)
end
for _, p in ipairs(Players:GetPlayers()) do hook(p) end
Players.PlayerAdded:Connect(hook)
Players.PlayerRemoving:Connect(function(p) S[p] = nil end)

switch.Changed:Connect(function()
	applyOldFlight()
	if not on() then for p in pairs(S) do stop(p, "off", true) end end
end)

-- KitAbilityHandler hands the Seraph's UseKitAbility (the PC ability square) here: her client toggles, the meter decides
_G.SOPSeraphFlight = {
	on = on,
	toggle = function(p) remote:FireClient(p, "toggle") end,
	isFlying = function(p) local s = S[p] return s ~= nil and s.flying end,
	meter = function(p) local s = S[p] return s and s.meter or Core.METER_MAX end,
}
print("[SeraphFlightServer] Ready (v2 " .. (on() and "ON" or "OFF") .. ")")
````

## s0253-part-1

Path: `ServerScriptService/ServerUtil.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `ebe47e930e871336c2bf334ee6474176e9aa2ab854cbaedc79ceaf1668ae6b50`.

````lua
-- ServerUtil: shared server-side helpers to reduce duplication and centralize economy/stat access.
-- Use this everywhere instead of repeating leaderstats/attribute boilerplate.

local Players = game:GetService("Players")

local ServerUtil = {}

-- Leaderstats helpers
function ServerUtil:getLeaderstats(player)
	if not player or not player:IsA("Player") then return nil end
	return player:FindFirstChild("leaderstats")
end

function ServerUtil:getStat(player, statName)
	local ls = ServerUtil:getLeaderstats(player)
	return ls and ls:FindFirstChild(statName) or nil
end

function ServerUtil:getCoins(player)
	local stat = ServerUtil:getStat(player, "Coins")
	return stat and stat.Value or 0
end

function ServerUtil:addCoins(player, amount)
	local stat = ServerUtil:getStat(player, "Coins")
	if stat and stat:IsA("IntValue") then
		stat.Value = math.max(0, stat.Value + math.floor(amount or 0))
		return true
	end
	return false
end

function ServerUtil:getWins(player)
	local stat = ServerUtil:getStat(player, "Wins")
	return stat and stat.Value or 0
end

function ServerUtil:addWins(player, amount)
	local stat = ServerUtil:getStat(player, "Wins")
	if stat and stat:IsA("IntValue") then
		stat.Value = math.max(0, stat.Value + math.floor(amount or 0))
		return true
	end
	return false
end

-- Attribute helpers
function ServerUtil:getAttribute(player, name, default)
	return player:GetAttribute(name) or default
end

function ServerUtil:setAttribute(player, name, value)
	player:SetAttribute(name, value)
end

function ServerUtil:addAttribute(player, name, amount, default)
	local current = player:GetAttribute(name) or default or 0
	player:SetAttribute(name, current + amount)
	return current + amount
end

-- Combat helpers
function ServerUtil:getAliveCharacter(player)
	if not player or not player:IsA("Player") then return nil end
	local char = player.Character
	if not char then return nil end
	local root = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return nil end
	return char, root, hum
end

return ServerUtil
````

## s0254-part-1

Path: `ServerScriptService/ShopCatalog.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `bc227f0af905886613d2be893c96a9abbc41dc6f5c50a557f6c30f37e4a8f23e`.

````lua
local ShopCatalog = {}

-- All prices are in Coins (in-game currency).
-- type: "pass" = permanent upgrade, "rolls" = instant roll grant, "coins" = instant coin grant
ShopCatalog.Items = {
	VIPPass = {name="VIP Pass", price=1000, type="pass", pass="VIPPass", description="Permanent +50% Coins from round wins and eliminations.", emoji="👑"},
	DoubleCoins = {name="2X Coins", price=800, type="pass", pass="DoubleCoins", description="Permanently double all coin earnings.", emoji="💰"},
	SuperLuck = {name="Super Luck", price=1200, type="pass", pass="SuperLuck", description="Permanent +50% Mythic & Celestial roll chance.", emoji="🍀"},
	FastRoll = {name="Fast Roll", price=900, type="pass", pass="FastRoll", description="Unlock FAST ROLL and AUTO ROLL on the rolling screen.", emoji="⚡"},
	-- Nov 4 2026 repricing (matches the shop UI): 25 = 500, 100 = 1,500, 250 = 3,000; custom amounts via RollsCustom.
	Rolls25 = {name="25 Rolls", price=500, type="rolls", amount=25, description="Instantly adds 25 rolls.", emoji="🎲"},
	Rolls100 = {name="100 Rolls", price=1500, type="rolls", amount=100, description="Instantly adds 100 rolls.", emoji="✨"},
	Rolls250 = {name="250 Rolls", price=3000, type="rolls", amount=250, description="Instantly adds 250 rolls.", emoji="🌟"},
	-- NOTE: cash packs are ROBUX-ONLY (see ReplicatedStorage.ShopProducts -> cash packs use PromptProductPurchase).
	-- Do NOT add "coins" type items here, or players could buy coins with coins (infinite money).
}

function ShopCatalog:getItem(id)
	return self.Items[id]
end

return ShopCatalog
````

## s0255-part-1

Path: `ServerScriptService/ShopPurchaseHandler.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `7747747f103a938a3c667cad576772d1a5f6c55cc41aeb70e6470e33637d5917`.

````lua
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")

local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local ServerUtil = require(SSS:WaitForChild("ServerUtil", 5))
local ShopCatalog = require(SSS:WaitForChild("ShopCatalog", 5))
local ShopConfig = require(RS:WaitForChild("ShopConfig", 5))

local remote = RS:FindFirstChild("ShopPurchase")
if not remote then return end

-- Cash roll requests wait for the initial policy lookup, then fail closed if it is still unknown.
local function policyAllowsRollPurchase(player)
	local started = os.clock()
	while player.Parent == Players and player:GetAttribute("PaidRandomRestricted") == nil and os.clock() - started < 15 do
		task.wait(0.1)
	end
	if player.Parent ~= Players or not AntiCheat:isSane(player) then return false end
	local restricted = player:GetAttribute("PaidRandomRestricted")
	if restricted ~= false then
		local checkFailed = restricted ~= true or player:GetAttribute("PaidRandomCheckFailed") == true
		remote:FireClient(player, checkFailed and "CheckFailed" or "Restricted")
		return false
	end
	return true
end

remote.OnServerEvent:Connect(function(player, itemId, qtyRaw)
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "ShopPurchase", 3, 2) then return end
	if type(itemId) ~= "string" then return end

	-- Custom rolls (Nov 4 2026): player-chosen quantity. Server-authoritative: the quantity is validated here and
	-- the cost is recomputed from ShopConfig.customRollsCost (never trusted from the client). Same paid-random gate
	-- as catalog rolls (cash is Robux-purchasable). No charge on any decline.
	if itemId == "RollsCustom" then
		if not policyAllowsRollPurchase(player) then return end
		local qty = tonumber(qtyRaw)
		if not qty or qty ~= qty or qty == math.huge or qty == -math.huge then return end
		qty = math.floor(qty)
		if qty < 1 or qty > (ShopConfig.CUSTOM_ROLLS_MAX or 10000) then return end
		local cost = ShopConfig.customRollsCost(qty)
		if (ServerUtil:getCoins(player) or 0) < cost then
			remote:FireClient(player, "InsufficientFunds")
			return
		end
		ServerUtil:addCoins(player, -cost)
		ServerUtil:addAttribute(player, "Rolls", qty, 0)
		remote:FireClient(player, "PurchaseSuccess", itemId, tostring(qty) .. " Rolls")
		return
	end

	local item = ShopCatalog:getItem(itemId)
	if not item then return end
	-- v60 (the owner OK'd, Oct 10): the 4 Robux passes (VIP, 2X Coins, Super Luck, Fast Roll) are NEVER sold for coins.
	-- They come only from a real Robux purchase / ownership check (LeaderboardManager + DataManager). No charge, no grant.
	if item.type == "pass" then return end
	-- v58: never charge again for a pass the player already owns
	if item.type == "pass" and player:GetAttribute("Pass_" .. tostring(item.pass)) == true then return end

	-- paid-random-items policy: PolicyGate-tagged restricted players can't buy rolls with cash (cash is
	-- Robux-purchasable, so cash rolls are a paid random item for them). Free earnable rolls stay open.
	-- No charge on this decline.
	if item.type == "rolls" and not policyAllowsRollPurchase(player) then return end

	local coins = ServerUtil:getCoins(player)
	if coins < item.price then
		remote:FireClient(player, "InsufficientFunds")
		return
	end

	ServerUtil:addCoins(player, -item.price)

	if item.type == "rolls" then
		ServerUtil:addAttribute(player, "Rolls", item.amount, 0)
	elseif item.type == "coins" then
		ServerUtil:addCoins(player, item.amount)
	elseif item.type == "pass" then
		player:SetAttribute("Pass_" .. item.pass, true)
	end

	remote:FireClient(player, "PurchaseSuccess", itemId, item.name)
end)
````

## s0256-part-1

Path: `ServerScriptService/SpectateFocus.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `c3f2de9d5c9fa6d2edc2feea61ed20c14b02ce8ec9affa7d036c7020293bab8c`.

````lua
-- SpectateFocus (Tab, lane A, SOP Test v299, Oct 16 2026; v300 Oct 17: Persistent fighters + alive list + keys, see below).
-- Real-client bug: Spectate from the lobby showed the fighter for one frame, then only empty sea. The place streams
-- (Workspace.StreamingEnabled, Opportunistic stream-out) around each player's own body, and a spectator's body is in the
-- lobby ~340 studs above the arena, so the arena and the bots were streamed back out right after every short
-- RequestStreamAroundAsync. While a player spectates, this script points their streaming at the fighter they watch:
-- player.ReplicationFocus = that fighter's HumanoidRootPart. It is cleared (nil = their own body again) when they stop
-- spectating (the client sends nil), when the fighter dies / leaves / its body is removed (round end, lobby reset), when the
-- spectator is put in a round (InRound) or respawns, and when they leave. Only real fighters in Workspace can be watched.
-- Remote: ReplicatedStorage.SpectateFocusEvent (RemoteEvent). Client: StarterGui.SpectateGUI.SpectateController (v299).
-- v300 (real-client retest of v299: Spectate still showed only empty sea, and the side arrows stayed on "1/11"). A client only
-- has the parts streamed to it, and on a busy / low-memory device Roblox drops far-away models whatever ReplicationFocus says;
-- a fighter that is not on your device can't be watched or even sent to the server (an Instance the client doesn't have
-- arrives as nil). So now:
--   1) every fighter body (Workspace.Bots + every player character) is ModelStreamingMode = Persistent: always on every
--      device (12 small bodies; the arena pillars are Persistent in the place file), so the camera always has its target;
--   2) the server publishes who is alive (ReplicatedStorage.SpectateFocusEvent attribute "Alive": one line per fighter,
--      key <TAB> name <TAB> x,y,z, sorted by name): the arrows walk that list even if a body hasn't arrived yet;
--   3) the client may send a fighter KEY ("B" .. bot model name / "P" .. UserId) instead of the body; ReplicationFocus as v299.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = workspace -- (the Workspace service)

local ev = ReplicatedStorage:FindFirstChild("SpectateFocusEvent")
if not ev then
	ev = Instance.new("RemoteEvent")
	ev.Name = "SpectateFocusEvent"
	ev.Parent = ReplicatedStorage
end

-- Batch 29 (3e, Anime Vanguards spectate): KO leader for spectators. Counts PlayerEliminated
-- fires per knocker — KnockTag:getLast returns a Player or nil, so the knocker is always a real
-- player (bots earn nothing) and the key is always "P"..UserId. Reset on RoundStart / Intermission
-- via RoundStateEvent (same pattern as ItemPace5s). Published as the "Leader" attribute on this
-- same RemoteEvent: "<key>\t<KOs>", or nil when nobody has a KO yet. Fail-safe: if either
-- BindableEvent is missing, koCounts29 stays empty and no leader is ever published.
local SSS29 = game:GetService("ServerScriptService")
local koCounts29 = {}
pcall(function()
	local rse = SSS29:FindFirstChild("RoundStateEvent") or SSS29:WaitForChild("RoundStateEvent", 5)
	if rse then
		rse.Event:Connect(function(state)
			if state == "RoundStart" or state == "Intermission" then koCounts29 = {} end
		end)
	end
end)
pcall(function()
	local pe = SSS29:FindFirstChild("PlayerEliminated") or SSS29:WaitForChild("PlayerEliminated", 5)
	if pe then
		pe.Event:Connect(function(targetPlayer, knockerPlayer, botModel)
			if typeof(knockerPlayer) == "Instance" and knockerPlayer:IsA("Player") and knockerPlayer ~= targetPlayer then
				local k = "P" .. tostring(knockerPlayer.UserId)
				koCounts29[k] = (koCounts29[k] or 0) + 1
			end
		end)
	end
end)

local watch = {} -- [player] = { root = BasePart, conns = { RBXScriptConnection } }
local lastAsk = {} -- [player] = os.clock() of the last accepted request (rate limit)
local MIN_GAP = 0.15
local lastModel = {} -- v575 (Gritz): [player] = last accepted target; only repeats of the SAME target are throttled
local MIN_GAP_SWITCH = 0.05 -- a switch to a different fighter is still capped at 20/s

local function clear(player)
	local w = watch[player]
	watch[player] = nil
	if w then
		for _, c in ipairs(w.conns) do pcall(function() c:Disconnect() end) end
	end
	pcall(function()
		if player.Parent and player.ReplicationFocus ~= nil then player.ReplicationFocus = nil end
	end)
end

local function aliveFighter(model)
	if typeof(model) ~= "Instance" or not model:IsA("Model") then return nil end
	if not model:IsDescendantOf(workspace) then return nil end
	local hum = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	if not hum or hum.Health <= 0 or not root or not root:IsA("BasePart") then return nil end
	return hum, root
end

local function setFocus(player, model)
	clear(player)
	if model == nil then return end
	if player:GetAttribute("InRound") == true then return end -- fighters stream around their own body
	if player.Character and model == player.Character then return end
	local hum, root = aliveFighter(model)
	if not hum then return end
	local w = { root = root, conns = {} }
	watch[player] = w
	local function drop() if watch[player] == w then clear(player) end end
	table.insert(w.conns, hum.Died:Connect(drop))
	table.insert(w.conns, model.AncestryChanged:Connect(function() if not model:IsDescendantOf(workspace) then drop() end end))
	table.insert(w.conns, root.AncestryChanged:Connect(function() if not root:IsDescendantOf(workspace) then drop() end end))
	table.insert(w.conns, player:GetAttributeChangedSignal("InRound"):Connect(function()
		if player:GetAttribute("InRound") == true then drop() end
	end))
	table.insert(w.conns, player.CharacterAdded:Connect(drop))
	player.ReplicationFocus = root
end

-- v300: a fighter key -> its body here on the server
local function fromKey(key)
	if type(key) ~= "string" or #key < 2 or #key > 80 then return nil end
	local kind, rest = string.sub(key, 1, 1), string.sub(key, 2)
	if kind == "P" then
		local uid = tonumber(rest)
		local p = uid and Players:GetPlayerByUserId(uid)
		return p and p.Character
	elseif kind == "B" then
		local bots = Workspace:FindFirstChild("Bots")
		local m = bots and bots:FindFirstChild(rest)
		if not m then
			local dummies = Workspace:FindFirstChild("Dummies")
			m = dummies and dummies:FindFirstChild(rest)
		end
		return m
	end
	return nil
end

ev.OnServerEvent:Connect(function(player, model)
	if type(model) == "string" then -- v300: a key (unknown = clear)
		local okK, m = pcall(fromKey, model)
		model = (okK and m) or false
	end
	if model == false then model = nil end
	local now = os.clock()
	if model ~= nil and lastAsk[player] then
		local gap = (lastModel[player] == model) and MIN_GAP or MIN_GAP_SWITCH
		if now - lastAsk[player] < gap then return end
	end
	lastAsk[player] = now
	lastModel[player] = model
	local ok, err = pcall(setFocus, player, model)
	if not ok then
		warn("[SpectateFocus] " .. tostring(err))
		pcall(clear, player)
	end
end)

Players.PlayerRemoving:Connect(function(player)
	clear(player)
	lastAsk[player] = nil
	lastModel[player] = nil
end)

-- safety net: a focus whose fighter is gone or dead is cleared (e.g. a body swapped without the events above firing)
task.spawn(function()
	while true do
		task.wait(2)
		for player, w in pairs(watch) do
			local model = w.root and w.root.Parent
			if not player.Parent or not model or not aliveFighter(model) then pcall(clear, player) end
		end
	end
end)

-- ===== v300 (1): fighter bodies never stream out =====
local function keepLoaded(model)
	if typeof(model) ~= "Instance" or not model:IsA("Model") then return end
	pcall(function()
		if model.ModelStreamingMode ~= Enum.ModelStreamingMode.Persistent then
			model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
		end
	end)
end
local function hookFolder(f)
	for _, c in ipairs(f:GetChildren()) do keepLoaded(c) end
	f.ChildAdded:Connect(keepLoaded)
end
local function hookPlayer(p)
	if p.Character then keepLoaded(p.Character) end
	p.CharacterAdded:Connect(keepLoaded)
end
local okHook, errHook = pcall(function()
	for _, fname in ipairs({ "Bots", "Dummies" }) do
		local f = Workspace:FindFirstChild(fname)
		if f then hookFolder(f) end
	end
	Workspace.ChildAdded:Connect(function(c)
		if (c.Name == "Bots" or c.Name == "Dummies") and c:IsA("Folder") then hookFolder(c) end
	end)
	Players.PlayerAdded:Connect(hookPlayer)
	for _, p in ipairs(Players:GetPlayers()) do hookPlayer(p) end
end)
if not okHook then warn("[SpectateFocus] persistent fighters: " .. tostring(errHook)) end

-- ===== v300 (2): who is alive, for every spectator's arrows =====
-- Same rule the panel always used: a living body (Humanoid, Health > 0, root part) in the arena (root Y between -10 and 300;
-- the lobby is at Y 400). Bots: IsBot, "Dummy_*" or "*dummy*" models in Workspace.Bots / Workspace.Dummies.
local ARENA_MAX_Y = 300
local function rootOf(m)
	return m:FindFirstChild("HumanoidRootPart") or m:FindFirstChild("Torso") or m:FindFirstChild("UpperTorso") or m.PrimaryPart
end
local function arenaAlive(m)
	if typeof(m) ~= "Instance" or not m:IsA("Model") or not m:IsDescendantOf(Workspace) then return nil end
	local hum = m:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return nil end
	local r = rootOf(m)
	if not r or not r:IsA("BasePart") then return nil end
	local y = r.Position.Y
	if y > ARENA_MAX_Y or y < -10 then return nil end
	return r
end
local function clean(s) return (string.gsub(tostring(s), "[\t\n]", " ")) end
local function buildAlive()
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local r = p.Character and arenaAlive(p.Character)
		if r then table.insert(list, { k = "P" .. p.UserId, n = p.DisplayName or p.Name, r = r }) end
	end
	for _, fname in ipairs({ "Dummies", "Bots" }) do
		local f = Workspace:FindFirstChild(fname)
		if f then
			for _, m in ipairs(f:GetChildren()) do
				if m:IsA("Model") and not Players:GetPlayerFromCharacter(m)
					and (m:GetAttribute("IsBot") or string.match(m.Name, "^Dummy_") or string.find(string.lower(m.Name), "dummy", 1, true)) then
					local r = arenaAlive(m)
					if r then
						local nm = m:GetAttribute("IsBot") and (m:GetAttribute("BotDisplayName") or m:GetAttribute("BotName") or m.Name)
							or (string.gsub(m.Name, "^Dummy_", "Dummy "))
						table.insert(list, { k = "B" .. m.Name, n = tostring(nm), r = r })
					end
				end
			end
		end
	end
	table.sort(list, function(a, b) if a.n ~= b.n then return a.n < b.n end return a.k < b.k end)
	return list
end
local lastKeys, lastFull, lastPosAt = nil, nil, -1e9
local lastLeader29 = nil
local function publish()
	local list = buildAlive()
	local keys, lines = {}, {}
	for _, e in ipairs(list) do
		table.insert(keys, e.k)
		local p = e.r.Position
		table.insert(lines, clean(e.k) .. "\t" .. clean(e.n) .. "\t" .. string.format("%d,%d,%d", math.floor(p.X + 0.5), math.floor(p.Y + 0.5), math.floor(p.Z + 0.5)))
	end
	local keyStr = table.concat(keys, "\n")
	local now = os.clock()
	-- membership changes go out at once; positions (only used to aim at a body that hasn't arrived yet) every 2 s
	if keyStr ~= lastKeys or now - lastPosAt >= 2 then
		local full = table.concat(lines, "\n")
		lastKeys, lastPosAt = keyStr, now
		if full ~= lastFull then
			lastFull = full
			ev:SetAttribute("Alive", full)
		end
	end
	-- Batch 29: the alive fighter with the most KOs this round (nil until someone scores).
	-- Recomputed every publish so a leader who goes out stops being the leader at once.
	local leaderKey, leaderKOs = nil, 0
	for _, e in ipairs(list) do
		local n = koCounts29[e.k] or 0
		if n > leaderKOs then leaderKey, leaderKOs = e.k, n end
	end
	local leaderStr = leaderKey and (leaderKey .. "\t" .. tostring(leaderKOs)) or nil
	if leaderStr ~= lastLeader29 then
		lastLeader29 = leaderStr
		ev:SetAttribute("Leader", leaderStr)
	end
end
task.spawn(function()
	while true do
		local ok, err = pcall(publish)
		if not ok then warn("[SpectateFocus] alive list: " .. tostring(err)) end
		task.wait(0.5)
	end
end)
````

## s0257-part-1

Path: `ServerScriptService/SpectatorHandler.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `518a4fc302d82bd232f015d3141d19c2db5930d8faf9c78c5c9319e35ab79bd9`.

````lua
-- ===== SPECTATOR SERVER HANDLER (FIXED) =====
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local spectateEvent = RS:FindFirstChild("SpectateEvent")
local RoundStateEvent = SSS:FindFirstChild("RoundStateEvent")
local PlayerEliminated = SSS:WaitForChild("PlayerEliminated", 30)

if not spectateEvent then return end

local spectators = {}
local alivePlayers = {}
local roundRunning = false

-- Track alive players
local function updateAliveList()
	alivePlayers = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		local char = plr.Character
		if char then
			local hum = char:FindFirstChildWhichIsA("Humanoid")
			if hum and hum.Health > 0 then
				table.insert(alivePlayers, plr.Name)
			else
				-- Dead, add to spectators if not already
				if not (function() for _,v in ipairs(spectators) do if v==plr then return true end end return false end)() then
					table.insert(spectators, plr)
					spectateEvent:FireClient(plr, "StartSpectate", #alivePlayers > 0 and alivePlayers[1] or nil)
				end
			end
		else
			if not (function() for _,v in ipairs(spectators) do if v==plr then return true end end return false end)() then
				table.insert(spectators, plr)
				spectateEvent:FireClient(plr, "StartSpectate", nil)
			end
		end
	end
	
	-- Send update to all spectators
	for _, spec in ipairs(spectators) do
		spectateEvent:FireClient(spec, "UpdateTargets", alivePlayers)
	end
end

-- Listen for round state changes
if RoundStateEvent then
	RoundStateEvent.Event:Connect(function(state)
		if state == "RoundStart" then
			spectators = {}
			alivePlayers = {}
			roundRunning = true
			-- Start a loop to update spectators during round
			task.spawn(function()
				while roundRunning do
					task.wait(2)
					if not roundRunning then break end
					updateAliveList()
				end
			end)
		elseif state == "Intermission" then
			roundRunning = false
			-- Stop spectating, clear list
			for _, spec in ipairs(spectators) do
				spectateEvent:FireClient(spec, "StopSpectate", nil)
			end
			spectators = {}
		end
	end)
end

-- Also update when a player is eliminated (immediate feedback)
if PlayerEliminated then
	PlayerEliminated.Event:Connect(function(targetPlayer, knockerPlayer)
		if typeof(targetPlayer) ~= "Instance" or not targetPlayer:IsA("Player") then updateAliveList() return end -- v60: bot KOs have no Player
		-- Add target to spectators immediately
		if not (function() for _,v in ipairs(spectators) do if v==targetPlayer then return true end end return false end)() then
			table.insert(spectators, targetPlayer)
			spectateEvent:FireClient(targetPlayer, "StartSpectate", #alivePlayers > 0 and alivePlayers[1] or nil)
		end
		updateAliveList()
	end)
end
````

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
