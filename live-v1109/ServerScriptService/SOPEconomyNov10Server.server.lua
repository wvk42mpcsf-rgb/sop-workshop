-- SOPEconomyNov10Server (Script, assistant, Nov 10 2026, task c50d45ee): the NEW round cash, paid from OUTSIDE RoundSystem (locked).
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
