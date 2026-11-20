-- SOPTutorialServer (assistant, Nov 10 2026, overnight). The server half of the NEW-PLAYER TUTORIAL (SOPTutorialClient draws it).
-- the owner, Nov 9: the game is "too complicated esp for kids". The tutorial is 4 short cards, each up for ~3 s, shown once per account.
-- The flag: key TutorialDone in the player's existing settings record (DataStore SOPSettings_v1, key "u_<UserId>", the same record
-- SOPSettingsServer keeps). Written ATOMICALLY with UpdateAsync that only adds TutorialDone = true and keeps every other field;
-- SOPSettingsServer's own UpdateAsync also starts from the stored record and only writes its own keys, so neither drops the other's.
-- No other store, no main save (DataManager / DataSaveCore not used), nothing about coins, rolls, blessings or odds.
-- Player attribute SOPTutorialDone: nil while loading, false = show the tutorial, true = done (a failed read = true, so a store
-- outage never shows it to a veteran).
-- Remote ReplicatedStorage.SOPTutorial (RemoteEvent): the client says "done" (finished or SKIP); once per player per server.
-- Test helper (game creator / test-alt only): chat "/tutorial" = show it again this session (the save is not changed).
-- SWITCH: ReplicatedStorage.NewPlayerTutorial (BoolValue, default true). false = nobody sees it (and the old How to Play auto-open
-- comes back). ROLLBACK: NewPlayerTutorial = false, or delete this script + StarterPlayerScripts.SOPTutorialClient.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local DSS = game:GetService("DataStoreService")

local STORE_NAME = "SOPSettings_v1"
local CREATOR_ID = 0 --[[ID]]
local ALLOW_NAMES = { test-alt = true }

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
