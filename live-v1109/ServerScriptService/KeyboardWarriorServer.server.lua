-- KeyboardWarriorServer (assistant, SOP Test). v(Nov 9 2026, task b298affa) - the owner 8:02 AM: "for keyboard warrior remove the whole caps
-- lock ability, her only ability should be whenever she walks in the air the key caps appear to save her ... players can click it if
-- they are in the air with the key caps and they wanna get rid of it, when they aren't using that the ability should be locked."
-- CAPS LOCK (the giant key shot) is DELETED. Her blessing is the key caps (ServerScriptService.AirWalk, passive). Her button is
-- "DROP KEYS": it works only while she is in the air standing on key caps (AirWalking) and lets them fall away (AirWalk:drop).
-- Any other time the button shows LOCKED: the blessing buttons (KitAbilityUI / SOPActionHUD, untouched) draw a full wipe with a
-- word when UseKitAbility sends (kit, seconds, failMsg, label); LOCKED = a long labelled wipe, open = 0 s. failMsg = true (not a
-- string) means no toast and no cast sound (SOPKitSoundFeel skips any failMsg). A locked press never leaves the button.
-- ROLLBACK: SOP Test v881.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")

local KIT = "Keyboard Warrior"
local LOCK_SECONDS = 1e4
local LOCK_LABEL = "LOCKED"
local KitManager = require(SSS:WaitForChild("KitManager", 10))
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local AirWalk = require(SSS:WaitForChild("AirWalk", 10))
local abilityRemote = RS:WaitForChild("UseKitAbility", 30)

local sent = {} -- player -> "locked" | "open" (what her buttons were last told)
local function kitOf(player) local ok, k = pcall(function() return KitManager:getKitName(player) end) return ok and k or nil end
local function want(player)
	if kitOf(player) ~= KIT or player:GetAttribute("InRound") ~= true then return nil end
	if player:GetAttribute("AirWalking") == true and AirWalk:isActive(player) then return "open" end
	return "locked"
end
local function tell(player, state)
	if not abilityRemote then return end
	if state == "locked" then
		pcall(function() abilityRemote:FireClient(player, KIT, LOCK_SECONDS, true, LOCK_LABEL) end)
	else
		pcall(function() abilityRemote:FireClient(player, KIT, 0, true) end) -- open / cleared (0 s = no wipe)
	end
end
local function sync(player, force)
	if not player.Parent then return end
	local w = want(player)
	if w == nil then
		-- not her (or not in a round): clear a lock we left on the buttons, once
		if sent[player] == "locked" then tell(player, "clear") end
		sent[player] = nil
		return
	end
	if force or sent[player] ~= w then
		sent[player] = w
		tell(player, w)
	end
end

if abilityRemote then
	abilityRemote.OnServerEvent:Connect(function(player)
		if kitOf(player) ~= KIT then return end
		if not AntiCheat:isSane(player) then return end
		if not player:GetAttribute("InRound") or player:GetAttribute("RoundFrozen") then return end
		if AirWalk:isActive(player) then AirWalk:drop(player) end -- only in the air on key caps; otherwise nothing
		task.defer(sync, player)
	end)
end

local function hook(player)
	for _, a in ipairs({ "AirWalking", "InRound", "CurrentKit" }) do
		player:GetAttributeChangedSignal(a):Connect(function() task.defer(sync, player) end)
	end
	player.CharacterAdded:Connect(function() task.delay(0.5, sync, player, true) end)
	task.delay(1, sync, player, true)
end
Players.PlayerAdded:Connect(hook)
for _, p in ipairs(Players:GetPlayers()) do hook(p) end
Players.PlayerRemoving:Connect(function(player) sent[player] = nil end)
-- a light re-send every 3 s for a Keyboard Warrior in a round (a button that loaded late still gets the right state)
task.spawn(function()
	while true do
		task.wait(3)
		for _, p in ipairs(Players:GetPlayers()) do
			if sent[p] ~= nil or want(p) ~= nil then pcall(sync, p, want(p) ~= nil) end
		end
	end
end)
print("[KeyboardWarriorServer] Ready (key caps + DROP KEYS button)")
