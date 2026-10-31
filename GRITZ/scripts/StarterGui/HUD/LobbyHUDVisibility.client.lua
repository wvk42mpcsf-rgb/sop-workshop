-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterGui.HUD.LobbyHUDVisibility (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- LobbyHUDVisibility: hides ALL top-level HUD elements while a round is active,
-- and restores them once the round ends.
-- v308 (lane A, Oct 17 2026): also hidden from the moment you are placed on your pillar until GO even when your kit body
-- is swapped in there (that new character used to bring the lobby HUD + SPECTATE back for the whole 3-2-1).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local hud = script.Parent -- the HUD ScreenGui

-- Snapshot every top-level GUI object so we hide and restore them accurately.
local hudObjects = {}
local originalVisible = {}
for _, child in ipairs(hud:GetChildren()) do
	if child:IsA("GuiObject") then
		table.insert(hudObjects, child)
		originalVisible[child] = child.Visible
	end
end

local POPUPS = {
	"IndexGUI",
	"SettingsGUI", "ShopGUI", "ShopGui", "Shop", "BrainrotUI", "SpectateGUI", -- ShopGui: real name (was never closed at round start)
	"InventoryGUI", "BattlePassUI", "BlessingsGUI",
	"QuestsGUI", "RollUI",
	"PlayerCard", -- v277: the Player Card (opened from Index) stayed open over the arena; PanelHud kept RoundUI/hotbar off
}
-- v15 fix (Tab, Oct 10 2026): this used to remember each popup's Enabled ONCE (at the first round start, when every
-- panel is normally closed) and then re-applied that value on EVERY "Intermission" tick, i.e. after the first round any
-- panel the player opened in the lobby was shut again within a second. Now: only what THIS script switched off at a
-- round start is put back, once, and only for the always-on guis (QuestsGUI); popup panels simply stay closed.
local PERSISTENT = { QuestsGUI = true }
local hiddenByRound = {}

local function setLobbyVisible(visible)
	for _, obj in ipairs(hudObjects) do
		if obj.Parent == hud then
			if visible then
				obj.Visible = originalVisible[obj]
			else
				obj.Visible = false
			end
		end
	end

	local pg = player:FindFirstChildOfClass("PlayerGui")
	if pg then
		for _, guiName in ipairs(POPUPS) do
			local gui = pg:FindFirstChild(guiName)
			if gui and gui:IsA("ScreenGui") then
				if visible then
					if hiddenByRound[gui] ~= nil then
						if hiddenByRound[gui] == true and PERSISTENT[gui.Name] then gui.Enabled = true end
						hiddenByRound[gui] = nil
					end
				else
					if hiddenByRound[gui] == nil then
						hiddenByRound[gui] = gui.Enabled
					end
					gui.Enabled = false
				end
			end
		end
	end
end

local event = ReplicatedStorage:WaitForChild("RoundUIEvent", 10)
if not event then return end

local roundActive = false

event.OnClientEvent:Connect(function(action)
	if action == "RoundStart" then
		roundActive = true
		-- v195 fix (the owner 12:37 PM Oct 12, "loaded in and I didn't see no gui"): RoundStart goes to EVERY client, but the
		-- round's players are picked several seconds earlier (before pillar placement + countdown). Anyone who joined in
		-- that window, or couldn't be placed, stayed in the lobby with the whole HUD hidden until the round ended. Only hide
		-- it for players who are actually in this round (the server sets InRound before it fires RoundStart).
		if not player:GetAttribute("AFKMode") and player:GetAttribute("InRound") == true then
			setLobbyVisible(false)
		end
	elseif action == "ResetToLobby" or action == "Intermission" then
		roundActive = false
		setLobbyVisible(true)
	end
end)

-- v307 (real Roblox app, v306: at round start you are already standing on your pillar, items in hand, while the lobby HUD
-- - SPECTATE in the middle of the screen, Shop, Pass ... - is still up for the ~4 s until RoundStart). The server puts you
-- InRound as it teleports you onto your pillar, so the lobby HUD goes away right then (same as RoundStart does, only
-- earlier). It comes back exactly as before (round over / Intermission / reset, or a new character in the lobby).
local v307Hid = false -- this handler (not RoundStart) hid the HUD
local preRoundGuard -- v308: set below (keeps the HUD down on the pillar until RoundStart)
player:GetAttributeChangedSignal("InRound"):Connect(function()
	if player:GetAttribute("InRound") == true then
		if not player:GetAttribute("AFKMode") and not roundActive then
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if hum == nil or hum.Health > 0 then
				v307Hid = true
				setLobbyVisible(false)
				if preRoundGuard then preRoundGuard() end -- v308
			end
		end
	elseif v307Hid then
		-- taken out of the round before it started (round called off / you left it): the lobby HUD comes straight back
		v307Hid = false
		if not roundActive then setLobbyVisible(true) end
	end
end)

player:GetAttributeChangedSignal("AFKMode"):Connect(function()
	if roundActive then
		if player:GetAttribute("AFKMode") or player:GetAttribute("InRound") ~= true then -- v195: lobby players keep the HUD
			setLobbyVisible(true)
		else
			setLobbyVisible(false)
		end
	end
end)

-- When a player dies mid-round and respawns in the lobby, restore the lobby GUIs
-- immediately instead of waiting for the whole round to end.
-- v308 (real Roblox app, v307: the lobby HUD + SPECTATE stayed up on the pillar through the whole 3-2-1, 3/3 sessions):
-- a player with a kit gets a NEW character right on the pillar (KitMorph swaps the body in, player.Character = newChar,
-- as RoundSystem applies the kit after the teleport), and this "new character = back in the lobby" rule then put the
-- whole lobby HUD straight back up until GO. A new body that is standing in the arena (below the lobby, Y < 300, the
-- same line RoundSystem / BarrierAlert use) while you are InRound and alive keeps the HUD hidden; a body in the lobby
-- (death respawn, round over) brings it back exactly as before.
local LOBBY_Y = 300
local function inArena(char)
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return nil end
	return root.CFrame.Position.Y < LOBBY_Y
end
local function aliveIn(char)
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	return hum == nil or hum.Health > 0
end
local function playingOnPillar(char)
	if player:GetAttribute("InRound") ~= true or player:GetAttribute("AFKMode") then return false end
	char = char or player.Character
	if not aliveIn(char) then return false end
	return inArena(char) ~= false -- no body yet: the server's InRound is the word
end
-- while you wait on the pillar (before RoundStart) nothing else may put the lobby HUD back: re-checked 4x a second
local guardOn = false
preRoundGuard = function()
	if guardOn then return end
	guardOn = true
	task.spawn(function()
		local n = 0
		while v307Hid and not roundActive and n < 120 do -- at most ~30 s (the countdown is ~4 s)
			n += 1
			if playingOnPillar() then
				for _, obj in ipairs(hudObjects) do
					if obj.Parent == hud and obj.Visible then setLobbyVisible(false) break end
				end
			end
			task.wait(0.25)
		end
		guardOn = false
	end)
end
local function hideOnPillar()
	if roundActive then return end
	if playingOnPillar() then
		v307Hid = true
		setLobbyVisible(false)
		preRoundGuard()
	end
end
player.CharacterAdded:Connect(function(char)
	local here = inArena(char)
	if here == nil and char and char.WaitForChild then
		local ok = pcall(function() char:WaitForChild("HumanoidRootPart", 2) end)
		if ok then here = inArena(char) end
	end
	if here == true and player.Character == char and playingOnPillar(char) then
		-- your kit body was swapped in on the pillar (or mid-round in the arena): stay in round mode
		if not roundActive then v307Hid = true preRoundGuard() end
		setLobbyVisible(false)
		return
	end
	setLobbyVisible(true)
end)
-- the countdown on your pillar (FIGHT! banner, 3-2-1) is a second signal for the same moment
event.OnClientEvent:Connect(function(action, msg)
	if action == "RoundBanner" or (action == "Countdown" and (msg == "3" or msg == "2" or msg == "1")) then
		hideOnPillar()
	end
end)

-- Restore lobby GUIs when the AFK spectate view is manually closed.
local pg = player:FindFirstChildOfClass("PlayerGui")
if pg then
	local spectateGui = pg:FindFirstChild("SpectateGUI")
	if spectateGui and spectateGui:IsA("ScreenGui") then
		spectateGui:GetPropertyChangedSignal("Enabled"):Connect(function()
			if not spectateGui.Enabled and not player:GetAttribute("InRound") then
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if not root or root.Position.Y > 300 then
					setLobbyVisible(true)
				end
			end
		end)
	end
end
