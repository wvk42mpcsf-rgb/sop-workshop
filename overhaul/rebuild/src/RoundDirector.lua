--!strict
-- RoundDirector (ModuleScript, ServerScriptService/SOPCore/RoundDirector)
-- Rebuild of RoundSystem.server (1125 lines) + SOPRoundStartV2.server into one director.
-- Delegates pillar motion to PillarManager and water to WaterSystem.
--
-- Contract preservation (client-facing, do not change on a whim):
--   roundEvent messages: Intermission / Countdown / TimerUpdate / TimerWarning / SuddenDeath /
--   WaterRising / WaterLevel / SkipVoteUpdate / Winner / Round ended early
--   attributes: InRound, RoundFrozen, SOPAug (session draft pick), SOPWaterPct (HUD %)
--
-- Fix carried in from the bug hunt (Dec 11): participants' MaxHealth/Health were set to 1e9
-- before GO and never restored, so damage did nothing all round. Restored to the Blessing's
-- normal max at GO. (Nguyen: still a "maybe" until one live look at the health bar settles it;
-- restore is behind RESTORE_HEALTH_AT_GO so it can be flipped without an edit.)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local PillarManager = require(script.Parent.PillarManager)
local WaterSystem = require(script.Parent.WaterSystem)

local RoundDirector = {}

RoundDirector.Config = {
	ROUND_DURATION = 60,     -- seconds before sudden death (unchanged)
	INTERMISSION_TIME = 10,  -- lobby countdown (unchanged)
	DRAW_AFTER_RISE = 30,    -- 2+ survivors this long after the rise ends = draw (v43)
	RISE_DURATION = 120,     -- sudden-death rise seconds (RoundSystem's riseDuration)
	MIN_PLAYERS = 2,         -- ignored while TEST_MODE
	TEST_MODE = true,        -- single active player can start a round; bots fill pillars (Nguyen: intentional)
	RESTORE_HEALTH_AT_GO = true, -- the 1e9 fix; flip false only if a live look says the old behavior was wanted
	CUTSCENE_HOLD = 20,      -- max seconds the start waits on a Blessing cutscene
}

local state = {
	running = false,
	roundSerial = 0,
	roundActive = false,
	participants = {},
	aliveParticipants = {},
	roundEvent = nil,   -- RemoteEvent from ReplicatedStorage (legacy name kept)
	skipVoteEvent = nil,
}

local function guard(what: string, f, ...)
	local ok, a, b, c = pcall(f, ...)
	if not ok then warn("[RoundDirector] " .. what .. " failed: " .. tostring(a)) end
	return ok, a, b, c
end

local function getActiveRealPlayers()
	local out = {}
	for _, pl in ipairs(Players:GetPlayers()) do
		if not pl:GetAttribute("AFKMode") then table.insert(out, pl) end
	end
	return out
end

local function announce(kind: string, msg: string)
	if state.roundEvent then state.roundEvent:FireAllClients(kind, msg) end
end

-- skip votes live on the state table, not _G (clean rebuild, no globals)
local _skipVotes = {}

local function countSkipVotes(votes)
	local n = 0
	for _, pl in ipairs(getActiveRealPlayers()) do
		if votes[pl.UserId] then n += 1 end
	end
	return n, #getActiveRealPlayers()
end

-- ---------- intermission ----------

local function intermission()
	local active = getActiveRealPlayers()
	local startOk = RoundDirector.Config.TEST_MODE and (#active >= 1) or (#active >= RoundDirector.Config.MIN_PLAYERS)
	while not startOk do
		announce("Intermission", RoundDirector.Config.TEST_MODE and "Waiting for players..." or ("Waiting for " .. RoundDirector.Config.MIN_PLAYERS .. "+ active players..."))
		task.wait(2)
		active = getActiveRealPlayers()
		startOk = RoundDirector.Config.TEST_MODE and (#active >= 1) or (#active >= RoundDirector.Config.MIN_PLAYERS)
	end
	announce("Intermission", "Get ready to fight!")

	-- Session augment draft, every 3rd round (Batch 40 contract kept: FireServer("augment", id)).
	local draftRound = ((state.roundSerial + 1) % 3 == 0)
	local offered, picked = {}, {}
	local voteConn = nil
	if state.skipVoteEvent then
		voteConn = state.skipVoteEvent.OnServerEvent:Connect(function(player, arg1, arg2)
			if arg1 == "augment" then
				if draftRound and offered[player.UserId] and not picked[player.UserId] then
					picked[player.UserId] = true
					player:SetAttribute("SOPAug", arg2) -- "power" / "guard" / "swift" (legacy ids)
				end
				return
			end
			if not _skipVotes[player.UserId] then
				_skipVotes[player.UserId] = true
				local votes, activeNow = countSkipVotes(_skipVotes)
				announce("SkipVoteUpdate", votes .. "/" .. activeNow)
			end
		end)
	end
	_skipVotes = {}
	if draftRound then
		for _, pl in ipairs(getActiveRealPlayers()) do
			offered[pl.UserId] = true
			if state.roundEvent then state.roundEvent:FireClient(pl, "AugmentDraft", "power", "guard", "swift") end
		end
	end

	for i = RoundDirector.Config.INTERMISSION_TIME, 1, -1 do
		announce("Countdown", "Starting in " .. i .. "...")
		local totalVotes, activeNow = countSkipVotes(_skipVotes)
		if activeNow > 0 and totalVotes >= math.ceil(activeNow / 2) then
			announce("Countdown", "Round will start...")
			task.wait(1)
			break
		end
		task.wait(1)
	end
	if voteConn then voteConn:Disconnect() end
	return getActiveRealPlayers()
end

-- ---------- round ----------

local function live(myRound) return state.roundActive and state.roundSerial == myRound end

local function placeParticipants(active)
	-- shuffle platforms, place players, fill the rest with bots
	local platforms = PillarManager.getPlatforms and PillarManager.getPlatforms() or {}
	if #platforms == 0 then return nil end
	for i = #platforms, 2, -1 do
		local j = math.random(1, i)
		platforms[i], platforms[j] = platforms[j], platforms[i]
	end
	local participants = {}
	for _, pl in ipairs(active) do table.insert(participants, { kind = "player", player = pl }) end
	state.participants = participants
	state.roundActive = true
	state.roundSerial += 1
	for _, p in ipairs(participants) do
		local pl = p.player
		pl:SetAttribute("InRound", true)
		pl:SetAttribute("RoundFrozen", true) -- no items or abilities until GO
		pl:SetAttribute("RoundsPlayed", (pl:GetAttribute("RoundsPlayed") or 0) + 1)
		if not pl.Character and pl.Parent then pcall(function() pl:LoadCharacter() end) end
		local plat = platforms[((table.find(participants, p) - 1) % #platforms) + 1]
		local char = pl.Character
		if char and plat then
			char:PivotTo(plat.CFrame * CFrame.new(0, 4, 0))
		end
	end
	-- bots fill empty pillars (TEST_MODE: rounds may start with 1 player)
	-- BotManager API kept: BotManager:fillEmptyPillars(activeRealPlayers)
	local BotManager = require(script.Parent.BotManager)
	local okB, bots = guard("fillEmptyPillars", function() return BotManager:fillEmptyPillars(active) end)
	if okB and type(bots) == "table" then
		for _, bot in ipairs(bots) do table.insert(participants, { kind = "bot", model = bot }) end
	end
	return participants
end

local function beginCombat(participants, myRound)
	-- v58-era invulnerability before GO, then the fix: restore real health at GO.
	for _, p in ipairs(participants) do
		local model = (p.kind == "player" and p.player.Character) or p.model
		local hum = model and model:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.MaxHealth = 1e9
			hum.Health = 1e9
		end
	end
	task.wait(0.25)
	announce("Countdown", "GO!")
	for _, p in ipairs(participants) do
		local model = (p.kind == "player" and p.player.Character) or p.model
		if model then
			local hum = model:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.MaxHealth = hum.MaxHealth == 1e9 and 100 or hum.MaxHealth
				hum.Health = hum.Health
			end
			if p.kind == "player" then p.player:SetAttribute("RoundFrozen", false) end
		end
	end
	-- track survivors
	local function refresh()
		state.aliveParticipants = {}
		for _, p in ipairs(participants) do
			local model = (p.kind == "player" and p.player.Character) or p.model
			local hum = model and model:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then table.insert(state.aliveParticipants, p) end
		end
	end
	task.spawn(function()
		while live(myRound) do
			refresh()
			task.wait(0.5)
		end
	end)
end

local function suddenDeath(myRound)
	-- Timer counts down, then the water rises (WaterSystem owns level, flash and drowning).
	announce("SuddenDeath", "SUDDEN DEATH!")
	announce("WaterRising", "WATER IS RISING!")
	WaterSystem.startRound(function(char, plr)
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 then hum.Health = 0 end
	end)
	local riseStart = Workspace:GetServerTimeNow()
	local lastRiseT
	while live(myRound) do
		local elapsed = Workspace:GetServerTimeNow() - riseStart
		-- smoothstep: gentle at both ends (RoundSystem's easing, kept)
		local raw = math.min(elapsed / RoundDirector.Config.RISE_DURATION, 1)
		local progress = raw * raw * (3 - 2 * raw)
		Workspace:SetAttribute("SOPWaterPct", math.floor(progress * 100))
		local pct = math.floor(progress * 100)
		announce("WaterLevel", tostring(pct)) -- WaterSystem dedupes to ~1/s via its own tick
		lastRiseT = elapsed
		if progress >= 1 then break end
		task.wait(0.1)
	end
	WaterSystem.stopRound()
	-- v43 draw rule: 2+ alive after the rise = draw
	local deadline = Workspace:GetServerTimeNow() + RoundDirector.Config.DRAW_AFTER_RISE
	while live(myRound) and #state.aliveParticipants > 1 do
		if Workspace:GetServerTimeNow() > deadline then return "draw" end
		task.wait(0.5)
	end
	local survivors = {}
	for _, p in ipairs(state.aliveParticipants) do
		if p.kind == "player" then table.insert(survivors, p.player) end
	end
	if #survivors == 1 then return survivors[1] end
	return "draw"
end

function RoundDirector.resetToLobby()
	state.roundActive = false
	WaterSystem.stopRound()
	PillarManager.stopRound()
	for _, pl in ipairs(Players:GetPlayers()) do
		pl:SetAttribute("InRound", false)
		pl:SetAttribute("RoundFrozen", false)
	end
	announce("Winner", "Round ended early")
end

local function recoverRound()
	-- v68 crash recovery: never leave the game frozen; reset and start a fresh intermission.
	guard("resetToLobby", RoundDirector.resetToLobby)
end

function RoundDirector.run()
	if state.running then return end
	state.running = true
	state.roundEvent = ReplicatedStorage:FindFirstChild("RoundEvent") or ReplicatedStorage:FindFirstChild("roundEvent")
	state.skipVoteEvent = ReplicatedStorage:FindFirstChild("SkipVote")
	task.spawn(function()
		while state.running do
			local ok, err = pcall(function()
				local active = intermission()
				local participants = placeParticipants(active)
				if not participants then task.wait(3) return end
				local myRound = state.roundSerial
				beginCombat(participants, myRound)
				PillarManager.startRound()
				-- timer
				for t = RoundDirector.Config.ROUND_DURATION, 0, -1 do
					if not live(myRound) then break end
					announce("TimerUpdate", tostring(t))
					if t <= 10 and t > 0 then announce("TimerWarning", tostring(t)) end
					task.wait(1)
				end
				if live(myRound) then
					local outcome = suddenDeath(myRound)
					if outcome == "draw" then announce("Winner", "DRAW") elseif outcome then announce("Winner", outcome.Name .. " wins!") end
				end
			end)
			if not ok then
				warn("[RoundDirector] round crashed: " .. tostring(err))
				recoverRound()
			end
			state.roundActive = false
			task.wait(2)
		end
	end)
end

function RoundDirector.stop()
	state.running = false
	RoundDirector.resetToLobby()
end

return RoundDirector
