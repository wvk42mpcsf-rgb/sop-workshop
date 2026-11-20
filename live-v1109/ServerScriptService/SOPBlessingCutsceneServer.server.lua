-- SOPBlessingCutsceneServer (assistant, Oct 24 2026, SOP Test v470+): the server half of the LEGENDARY / MYTHICAL / CELESTIAL blessing
-- draw cutscenes (the owner 12:27 AM: "for every legendary kit and above, make a cutscene for them like you did with Infinity").
-- Infinity keeps its own cutscene (StarterPlayerScripts.SOPRollCutscene + ServerScriptService.SOPRollCutsceneServer), untouched.
-- How a roll is seen: SOPRollCutsceneServer already watches every roll (its read-only InventoryManager.hasKit observer + RollSpent).
-- For any blessing that is NOT its own (Infinity), it now fires ServerScriptService.SOPBlessingRolled(player, name, isNew) - one
-- added line; its Infinity path is unchanged. This script owns that BindableEvent, keeps only the blessings that have a scene here,
-- and fires ReplicatedStorage.SOPBlessingCutscene to that player; StarterPlayerScripts.SOPBlessingCutscenes plays it.
-- Every roll of a cutscene blessing plays its cutscene; the NEW! stamp shows only the first time (not owned before the roll).
-- OWNER TEST: type /cutscene <name> in chat (only the owner 0 --[[ID]] and the test alt test-alt), e.g. /cutscene judas,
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
local TESTERS = { [0 --[[ID]]] = true, [0 --[[ID]]] = true } -- the owner (owner) + alt test-alt
local TESTER_NAMES = { test-alt = true }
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

-- LAG PASS 2 (assistant, Nov 10 2026, the owner: "SUPER SUPER laggy ... minimize unnecessary stuff ... looks the same visually yet takes up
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
