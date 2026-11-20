-- SOPAnalytics (assistant, Nov 8 2026; owner OK 1:09 PM "Bet do #1"). Roblox AnalyticsService ONLY: a one-time onboarding funnel for new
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
local TESTERS = { [0 --[[ID]]] = true, [0 --[[ID]]] = true } -- owner main + test-alt: may toggle /sopadebug (echo only)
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
