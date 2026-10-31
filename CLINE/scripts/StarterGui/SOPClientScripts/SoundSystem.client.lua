-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterGui.SOPClientScripts.SoundSystem (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- SoundSystem: music & SFX driven by round state and settings
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundManager = require(ReplicatedStorage:WaitForChild("SoundManager", 5))

local player = Players.LocalPlayer
SoundManager:init(player)
-- v199 (Tab, iPad perf): this script now runs ONCE per session (it used to restart on every respawn). SoundManager puts its
-- SFX + Music folders loose in PlayerGui, which a respawn wipes (the restart used to rebuild them), so they move into a
-- ScreenGui that survives respawns. Same sounds, same volumes.
do
	local audioPg = player:WaitForChild("PlayerGui", 10)
	if audioPg then
		local holder = audioPg:FindFirstChild("SOPAudio")
		if not holder then
			holder = Instance.new("ScreenGui")
			holder.Name = "SOPAudio"
			holder.ResetOnSpawn = false
			holder:SetAttribute("PanelHudKeep", true) -- never toggled by the panel hider (holds sounds only)
			holder.Parent = audioPg
		end
		for _, n in ipairs({ "SFX", "Music" }) do
			local f = audioPg:FindFirstChild(n)
			if f and f:IsA("Folder") then f.Parent = holder end
		end
	end
end

-- === MUSIC BY ROUND STATE ===
-- v288 (Tab): VICTORY MUSIC. The server fires "Winner" and "ResetToLobby" in the same frame (and never a "Victory" event),
-- so the round's end always jumped straight to the lobby track. Now, when the round ends with a real winner
-- ("<name> won the round!"), the music holds for VICTORY_HOLD seconds (the win modal is up ~6 s), and the lobby track comes
-- back after it. ResetToLobby / Intermission / a respawn in the lobby during that hold don't cut it; the next round's
-- banner / start does. Draws and "Round ended early" keep the old behaviour. Client-only: the RoundSystem is not touched.
-- v290 (Tab): only the WINNER hears the Victory track (v288 played it for everyone, so losers heard it over their lose
-- sting). "I won" = the same test as the v287 round stingers (SOPAudio.iWon: InRound == true, or my name in the winner
-- text). Everyone: the battle track fades out under the stinger. Winner: the win sting lands first, then the Victory track
-- fades up underneath it (VIC_DELAY / VIC_FADE). Losers: their lose sting, then quiet. Both: the lobby track returns at
-- VICTORY_HOLD, exactly as before.
local VICTORY_HOLD = 9.5
local VIC_DELAY = 1.2 -- the win sting's hit lands before the Victory track starts
local VIC_FADE = 2.5 -- the Victory track fades up under the sting's tail
local DUCK_FADE = 0.6 -- winner: battle music out quickly so the sting is clean
local LOSE_FADE = 1.2 -- loser: battle music fades out under the lose sting
local SOPA = nil
pcall(function()
	local m = ReplicatedStorage:FindFirstChild("SOPAudio")
	if m then
		local a = require(m)
		if type(a) == "table" and type(a.iWon) == "function" then SOPA = a end
	end
end)
local function iWon(text)
	if SOPA then
		local ok, r = pcall(SOPA.iWon, text)
		if ok then return r == true end
	end
	if player:GetAttribute("InRound") == true then return true end
	text = tostring(text or "")
	local n, dn = player.Name, player.DisplayName
	return (type(n) == "string" and n ~= "" and string.find(text, n, 1, true) ~= nil)
		or (type(dn) == "string" and dn ~= "" and string.find(text, dn, 1, true) ~= nil)
end
local function stopMusic(fade)
	if SoundManager.stopMusic then pcall(function() SoundManager:stopMusic(fade) end) end
end
local victoryUntil = 0
local victoryGen = 0
local function inVictory() return os.clock() < victoryUntil end
local function startVictory(won)
	victoryGen += 1
	local gen = victoryGen
	victoryUntil = os.clock() + VICTORY_HOLD
	stopMusic(won and DUCK_FADE or LOSE_FADE)
	if won then
		task.delay(VIC_DELAY, function()
			if gen ~= victoryGen then return end
			SoundManager:playMusic("Victory", VIC_FADE)
		end)
	end
	task.delay(VICTORY_HOLD, function()
		if gen ~= victoryGen then return end
		victoryUntil = 0
		if player:GetAttribute("InRound") == true then return end -- a new round already owns the music
		SoundManager:playMusic("Lobby", 2)
	end)
end
local function endVictory() victoryGen += 1 victoryUntil = 0 end
local roundEvent = ReplicatedStorage:WaitForChild("RoundUIEvent", 5)
if roundEvent then
	roundEvent.OnClientEvent:Connect(function(eventType, data)
		if eventType == "Winner" then
			if string.find(tostring(data or ""), " won the round", 1, true) then startVictory(iWon(data)) end
		elseif eventType == "Intermission" or eventType == "ResetToLobby" then
			if not inVictory() then SoundManager:playMusic("Lobby", 2) end
		elseif eventType == "RoundBanner" or eventType == "RoundStart" or eventType == "TimerUpdate" or eventType == "SuddenDeath" then
			endVictory()
			SoundManager:playMusic("Battle", 1.5)
		elseif eventType == "Victory" then
			SoundManager:playMusic("Victory", 1)
		end
	end)
end

-- v292 (bug lab): a mid-round joiner, and anyone respawning in the lobby after dying mid-round, got the lobby track until
-- the server's next 1 s TimerUpdate brought the battle music back. A round is on when any player is InRound (that
-- attribute replicates with the player, so it's readable the moment this script starts).
local function roundLive()
	local ok, live = pcall(function()
		for _, p in ipairs(Players:GetPlayers()) do
			if p:GetAttribute("InRound") == true then return true end
		end
		return false
	end)
	return ok and live == true
end
-- Start lobby music (v292: or the battle music straight away when a round is already on)
SoundManager:playMusic(roundLive() and "Battle" or "Lobby", 1)

-- === VOLUME CHANGE HOOKS ===
player:GetAttributeChangedSignal("MusicVolume"):Connect(function()
	local v = player:GetAttribute("MusicVolume") or 1
	SoundManager:setMusicVolume(v)
end)

-- === UI CLICK SOUNDS (light tap) ===
local function attachClickSound(guiObj)
	if guiObj:IsA("GuiButton") then
		guiObj.MouseButton1Click:Connect(function()
			-- v252: obeys the Settings "UI Sounds" switch (and SoundManager drops a 2nd click on the same press)
			if SoundManager.playUI then SoundManager:playUI("Click", 0.4) else SoundManager:playSFX("Click", 0.4) end
		end)
	end
end

local playerGui = player:WaitForChild("PlayerGui", 5)
if playerGui then
	playerGui.DescendantAdded:Connect(attachClickSound)
	for _, d in ipairs(playerGui:GetDescendants()) do
		attachClickSound(d)
	end
end

-- v252: the Roll machine's reel ticks are its own Sounds (RollUI ReelTick); UI Sounds OFF silences them too, through a
-- local SoundGroup (volume 1 = exactly as before, 0 = off). RollView itself is not edited.
do
	local grp = Instance.new("SoundGroup")
	grp.Name = "SOPUISounds"
	grp.Volume = 1
	pcall(function() grp.Parent = game:GetService("SoundService") end)
	-- v278: also follows the v266 "UI Volume" slider like every other menu sound (nil = 100 %, exactly as before)
	local function paintGroup()
		local v = player:GetAttribute("UIVolume")
		v = (type(v) == "number") and math.clamp(v, 0, 1) or 1
		grp.Volume = (player:GetAttribute("UISounds") == false) and 0 or v
	end
	paintGroup()
	player:GetAttributeChangedSignal("UISounds"):Connect(paintGroup)
	player:GetAttributeChangedSignal("UIVolume"):Connect(paintGroup)
	local function watch(d)
		if d:IsA("Sound") and d.Name == "ReelTick" then pcall(function() d.SoundGroup = grp end) end
	end
	if playerGui then
		playerGui.DescendantAdded:Connect(watch)
		for _, d in ipairs(playerGui:GetDescendants()) do watch(d) end
	end
end

-- === PRELOAD SFX ASSETS (click, roll, etc.) ===
-- Use a table of preloaded sounds to avoid lag on first play
local sfxPreload = {}
local function preload(id, name)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = 0
	s.Parent = SoundManager:init(player) and nil -- won't work; just store
	-- Instead store in a folder
	if not sfxPreload[name] then
		s.Parent = playerGui or player
		sfxPreload[name] = s
	end
end

-- Preload common sounds (use roblox asset IDs later, placeholder)
-- preload("rbxassetid://", "Click")

-- v199: as before (the restarted copy began with the lobby track), a respawn switches the music to the lobby track
-- v278: ...but not while you're in a round: a kit morph swaps your body at round start, and that used to cut the lobby track
-- into the countdown / fight until the next round message brought Battle back
player.CharacterAdded:Connect(function()
	if player:GetAttribute("InRound") == true then return end
	if roundLive() then return end -- v292: died mid-round: the round's battle music keeps going (no 1 s lobby blip)
	if inVictory() then return end -- v288/v290: the respawn back to the lobby doesn't cut the post-round hold (it hands over itself)
	task.spawn(function() pcall(function() SoundManager:playMusic("Lobby", 0.3) end) end)
end)
