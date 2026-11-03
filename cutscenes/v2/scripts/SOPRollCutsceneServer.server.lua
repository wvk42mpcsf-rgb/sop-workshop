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
-- OWNER TEST: type /infinitycutscene in chat (only the owner OWNER_USER_ID and the test alt TEST_ALT). Add " old" to preview it
-- without the NEW stamp. Nothing is saved, no roll is spent.
-- To add Legendary+ cutscenes later: add the blessing to TRIGGERS here and give it a scene in the client script.
-- ROLLBACK: disable this Script (and StarterPlayerScripts.SOPRollCutscene). Nothing else depends on it.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")

local TRIGGERS = {} -- v2 (Nov 3): Infinity now plays through SOPBlessingCutsceneServer like the other Legendary+ blessings (was { Infinity = true }) -- blessings that get a draw cutscene (RIGHT NOW ONLY INFINITY)
local TESTERS = { [OWNER_USER_ID] = true, [TEST_ALT_USER_ID] = true } -- the owner (the owner) + alt TEST_ALT
local TESTER_NAMES = { TEST_ALT = true }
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
