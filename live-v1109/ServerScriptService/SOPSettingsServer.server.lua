-- SOPSettingsServer (assistant, Nov 10 2026, Settings remake). the owner, Nov 9 7:57 PM: "most settings don't work especially the afk mode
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
	ScreenFlash = "boolean", ShowKillFeed = "boolean", ShowKillCam = "boolean", ShowBotChat = "boolean" }
local DEFAULTS = { AFKWanted = false, BubbleChat = true, HideOthersFX = false, AmbienceMuted = false,
	UISize = "Normal", ConfirmBuy = true, AutoClaimDaily = false, AutoStopOn = "",
	ScreenFlash = true, ShowKillFeed = true, ShowKillCam = true, ShowBotChat = true }
local ALLOWED = { UISize = { Small = true, Normal = true, Large = true } } -- string settings take only these words
-- v948: settings checked by a rule instead of a word list
local BLESSING_NAMES = { Kangaroo = true, Flash = true, Tank = true, Swimmer = true, ["Hot Potato"] = true, Sloth = true, Phantom = true,
	["Web Shooter"] = true, Builderman = true, ["Keyboard Warrior"] = true, Phoenix = true, Judas = true, Berserker = true, Infinity = true,
	Necromancer = true, Seraph = true, Chronos = true }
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
	p.CharacterAdded:Connect(function() task.wait(0.4) if p.Parent == Players then tagFor(p) end end)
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
