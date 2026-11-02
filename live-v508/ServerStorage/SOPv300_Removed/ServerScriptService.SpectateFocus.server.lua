-- SpectateFocus (Tab, lane A, SOP Test v299, Oct 16 2026). NEW server script, nothing else on the server changed.
-- Real-client bug: Spectate from the lobby showed the fighter for one frame, then only empty sea. The place streams
-- (Workspace.StreamingEnabled, Opportunistic stream-out) around each player's own body, and a spectator's body is in the
-- lobby ~340 studs above the arena, so the arena and the bots were streamed back out right after every short
-- RequestStreamAroundAsync. While a player spectates, this script points their streaming at the fighter they watch:
-- player.ReplicationFocus = that fighter's HumanoidRootPart. It is cleared (nil = their own body again) when they stop
-- spectating (the client sends nil), when the fighter dies / leaves / its body is removed (round end, lobby reset), when the
-- spectator is put in a round (InRound) or respawns, and when they leave. Only real fighters in Workspace can be watched.
-- Remote: ReplicatedStorage.SpectateFocusEvent (RemoteEvent). Client: StarterGui.SpectateGUI.SpectateController (v299).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ev = ReplicatedStorage:FindFirstChild("SpectateFocusEvent")
if not ev then
	ev = Instance.new("RemoteEvent")
	ev.Name = "SpectateFocusEvent"
	ev.Parent = ReplicatedStorage
end

local watch = {} -- [player] = { root = BasePart, conns = { RBXScriptConnection } }
local lastAsk = {} -- [player] = os.clock() of the last accepted request (rate limit)
local MIN_GAP = 0.15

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

ev.OnServerEvent:Connect(function(player, model)
	local now = os.clock()
	if model ~= nil and lastAsk[player] and now - lastAsk[player] < MIN_GAP then return end
	lastAsk[player] = now
	local ok, err = pcall(setFocus, player, model)
	if not ok then
		warn("[SpectateFocus] " .. tostring(err))
		pcall(clear, player)
	end
end)

Players.PlayerRemoving:Connect(function(player)
	clear(player)
	lastAsk[player] = nil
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
