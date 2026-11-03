-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v635, 2026-11-02.
-- Instance: ServerScriptService.SpectateFocus (Script). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- SpectateFocus (Tab, lane A, SOP Test v299, Oct 16 2026; v300 Oct 17: Persistent fighters + alive list + keys, see below).
-- Real-client bug: Spectate from the lobby showed the fighter for one frame, then only empty sea. The place streams
-- (Workspace.StreamingEnabled, Opportunistic stream-out) around each player's own body, and a spectator's body is in the
-- lobby ~340 studs above the arena, so the arena and the bots were streamed back out right after every short
-- RequestStreamAroundAsync. While a player spectates, this script points their streaming at the fighter they watch:
-- player.ReplicationFocus = that fighter's HumanoidRootPart. It is cleared (nil = their own body again) when they stop
-- spectating (the client sends nil), when the fighter dies / leaves / its body is removed (round end, lobby reset), when the
-- spectator is put in a round (InRound) or respawns, and when they leave. Only real fighters in Workspace can be watched.
-- Remote: ReplicatedStorage.SpectateFocusEvent (RemoteEvent). Client: StarterGui.SpectateGUI.SpectateController (v299).
-- v300 (real-client retest of v299: Spectate still showed only empty sea, and the side arrows stayed on "1/11"). A client only
-- has the parts streamed to it, and on a busy / low-memory device Roblox drops far-away models whatever ReplicationFocus says;
-- a fighter that is not on your device can't be watched or even sent to the server (an Instance the client doesn't have
-- arrives as nil). So now:
--   1) every fighter body (Workspace.Bots + every player character) is ModelStreamingMode = Persistent: always on every
--      device (12 small bodies; the arena pillars are Persistent in the place file), so the camera always has its target;
--   2) the server publishes who is alive (ReplicatedStorage.SpectateFocusEvent attribute "Alive": one line per fighter,
--      key <TAB> name <TAB> x,y,z, sorted by name): the arrows walk that list even if a body hasn't arrived yet;
--   3) the client may send a fighter KEY ("B" .. bot model name / "P" .. UserId) instead of the body; ReplicationFocus as v299.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = workspace -- (the Workspace service)

local ev = ReplicatedStorage:FindFirstChild("SpectateFocusEvent")
if not ev then
	ev = Instance.new("RemoteEvent")
	ev.Name = "SpectateFocusEvent"
	ev.Parent = ReplicatedStorage
end

local watch = {} -- [player] = { root = BasePart, conns = { RBXScriptConnection } }
local lastAsk = {} -- [player] = os.clock() of the last accepted request (rate limit)
local MIN_GAP = 0.15
local lastModel = {} -- v575 (Instinct): [player] = last accepted target; only repeats of the SAME target are throttled
local MIN_GAP_SWITCH = 0.05 -- a switch to a different fighter is still capped at 20/s

local function clear(player)
	local w = watch[player]
	watch[player] = nil
	if w then
		for _, c in ipairs(w.conns) do pcall(function() c:Disconnect() end) end
	end
	pcall(function()
		if player.Parent and player.ReplicationFocus ~= nil then player.ReplicationFocus = nil end
	end)
end

local function aliveFighter(model)
	if typeof(model) ~= "Instance" or not model:IsA("Model") then return nil end
	if not model:IsDescendantOf(workspace) then return nil end
	local hum = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	if not hum or hum.Health <= 0 or not root or not root:IsA("BasePart") then return nil end
	return hum, root
end

local function setFocus(player, model)
	clear(player)
	if model == nil then return end
	if player:GetAttribute("InRound") == true then return end -- fighters stream around their own body
	if player.Character and model == player.Character then return end
	local hum, root = aliveFighter(model)
	if not hum then return end
	local w = { root = root, conns = {} }
	watch[player] = w
	local function drop() if watch[player] == w then clear(player) end end
	table.insert(w.conns, hum.Died:Connect(drop))
	table.insert(w.conns, model.AncestryChanged:Connect(function() if not model:IsDescendantOf(workspace) then drop() end end))
	table.insert(w.conns, root.AncestryChanged:Connect(function() if not root:IsDescendantOf(workspace) then drop() end end))
	table.insert(w.conns, player:GetAttributeChangedSignal("InRound"):Connect(function()
		if player:GetAttribute("InRound") == true then drop() end
	end))
	table.insert(w.conns, player.CharacterAdded:Connect(drop))
	player.ReplicationFocus = root
end

-- v300: a fighter key -> its body here on the server
local function fromKey(key)
	if type(key) ~= "string" or #key < 2 or #key > 80 then return nil end
	local kind, rest = string.sub(key, 1, 1), string.sub(key, 2)
	if kind == "P" then
		local uid = tonumber(rest)
		local p = uid and Players:GetPlayerByUserId(uid)
		return p and p.Character
	elseif kind == "B" then
		local bots = Workspace:FindFirstChild("Bots")
		local m = bots and bots:FindFirstChild(rest)
		if not m then
			local dummies = Workspace:FindFirstChild("Dummies")
			m = dummies and dummies:FindFirstChild(rest)
		end
		return m
	end
	return nil
end

ev.OnServerEvent:Connect(function(player, model)
	if type(model) == "string" then -- v300: a key (unknown = clear)
		local okK, m = pcall(fromKey, model)
		model = (okK and m) or false
	end
	if model == false then model = nil end
	local now = os.clock()
	if model ~= nil and lastAsk[player] then
		local gap = (lastModel[player] == model) and MIN_GAP or MIN_GAP_SWITCH
		if now - lastAsk[player] < gap then return end
	end
	lastAsk[player] = now
	lastModel[player] = model
	local ok, err = pcall(setFocus, player, model)
	if not ok then
		warn("[SpectateFocus] " .. tostring(err))
		pcall(clear, player)
	end
end)

Players.PlayerRemoving:Connect(function(player)
	clear(player)
	lastAsk[player] = nil
	lastModel[player] = nil
end)

-- safety net: a focus whose fighter is gone or dead is cleared (e.g. a body swapped without the events above firing)
task.spawn(function()
	while true do
		task.wait(2)
		for player, w in pairs(watch) do
			local model = w.root and w.root.Parent
			if not player.Parent or not model or not aliveFighter(model) then pcall(clear, player) end
		end
	end
end)

-- ===== v300 (1): fighter bodies never stream out =====
local function keepLoaded(model)
	if typeof(model) ~= "Instance" or not model:IsA("Model") then return end
	pcall(function()
		if model.ModelStreamingMode ~= Enum.ModelStreamingMode.Persistent then
			model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
		end
	end)
end
local function hookFolder(f)
	for _, c in ipairs(f:GetChildren()) do keepLoaded(c) end
	f.ChildAdded:Connect(keepLoaded)
end
local function hookPlayer(p)
	if p.Character then keepLoaded(p.Character) end
	p.CharacterAdded:Connect(keepLoaded)
end
local okHook, errHook = pcall(function()
	for _, fname in ipairs({ "Bots", "Dummies" }) do
		local f = Workspace:FindFirstChild(fname)
		if f then hookFolder(f) end
	end
	Workspace.ChildAdded:Connect(function(c)
		if (c.Name == "Bots" or c.Name == "Dummies") and c:IsA("Folder") then hookFolder(c) end
	end)
	Players.PlayerAdded:Connect(hookPlayer)
	for _, p in ipairs(Players:GetPlayers()) do hookPlayer(p) end
end)
if not okHook then warn("[SpectateFocus] persistent fighters: " .. tostring(errHook)) end

-- ===== v300 (2): who is alive, for every spectator's arrows =====
-- Same rule the panel always used: a living body (Humanoid, Health > 0, root part) in the arena (root Y between -10 and 300;
-- the lobby is at Y 400). Bots: IsBot, "Dummy_*" or "*dummy*" models in Workspace.Bots / Workspace.Dummies.
local ARENA_MAX_Y = 300
local function rootOf(m)
	return m:FindFirstChild("HumanoidRootPart") or m:FindFirstChild("Torso") or m:FindFirstChild("UpperTorso") or m.PrimaryPart
end
local function arenaAlive(m)
	if typeof(m) ~= "Instance" or not m:IsA("Model") or not m:IsDescendantOf(Workspace) then return nil end
	local hum = m:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return nil end
	local r = rootOf(m)
	if not r or not r:IsA("BasePart") then return nil end
	local y = r.Position.Y
	if y > ARENA_MAX_Y or y < -10 then return nil end
	return r
end
local function clean(s) return (string.gsub(tostring(s), "[\t\n]", " ")) end
local function buildAlive()
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local r = p.Character and arenaAlive(p.Character)
		if r then table.insert(list, { k = "P" .. p.UserId, n = p.DisplayName or p.Name, r = r }) end
	end
	for _, fname in ipairs({ "Dummies", "Bots" }) do
		local f = Workspace:FindFirstChild(fname)
		if f then
			for _, m in ipairs(f:GetChildren()) do
				if m:IsA("Model") and not Players:GetPlayerFromCharacter(m)
					and (m:GetAttribute("IsBot") or string.match(m.Name, "^Dummy_") or string.find(string.lower(m.Name), "dummy", 1, true)) then
					local r = arenaAlive(m)
					if r then
						local nm = m:GetAttribute("IsBot") and (m:GetAttribute("BotDisplayName") or m:GetAttribute("BotName") or m.Name)
							or (string.gsub(m.Name, "^Dummy_", "Dummy "))
						table.insert(list, { k = "B" .. m.Name, n = tostring(nm), r = r })
					end
				end
			end
		end
	end
	table.sort(list, function(a, b) if a.n ~= b.n then return a.n < b.n end return a.k < b.k end)
	return list
end
local lastKeys, lastFull, lastPosAt = nil, nil, -1e9
local function publish()
	local list = buildAlive()
	local keys, lines = {}, {}
	for _, e in ipairs(list) do
		table.insert(keys, e.k)
		local p = e.r.Position
		table.insert(lines, clean(e.k) .. "\t" .. clean(e.n) .. "\t" .. string.format("%d,%d,%d", math.floor(p.X + 0.5), math.floor(p.Y + 0.5), math.floor(p.Z + 0.5)))
	end
	local keyStr = table.concat(keys, "\n")
	local now = os.clock()
	-- membership changes go out at once; positions (only used to aim at a body that hasn't arrived yet) every 2 s
	if keyStr ~= lastKeys or now - lastPosAt >= 2 then
		local full = table.concat(lines, "\n")
		lastKeys, lastPosAt = keyStr, now
		if full ~= lastFull then
			lastFull = full
			ev:SetAttribute("Alive", full)
		end
	end
end
task.spawn(function()
	while true do
		local ok, err = pcall(publish)
		if not ok then warn("[SpectateFocus] alive list: " .. tostring(err)) end
		task.wait(0.5)
	end
end)
