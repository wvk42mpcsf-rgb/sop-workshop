-- BlessingPreviewSetup (assistant, Nov 8 2026, SOP Test v792): display-only copies of the blessing rigs for the Blessings panel showcase.
-- ServerStorage is invisible to clients, so this makes display copies of the ServerStorage.KitRigs models (scripts stripped,
-- anchored, no collisions, no name/health bar; same recipe as BPPreviewSetup does for the Battle Pass Seraph). Only
-- StarterGui.BlessingsGUI.BlessingsView reads them; without one the panel shows the blessing's icon instead of the 3D rig.
-- Nothing in ServerStorage.KitRigs is changed.
-- LAG PASS (Nov 10 2026, the owner: "SUPER laggy ... make it look the same yet take up less lag"): the copies used to sit in
-- ReplicatedStorage.BlessingPreview, so EVERY player was sent all 17 rigs when they joined (3.8 MB of rig data, 784 objects,
-- 1.1 M triangles of avatar meshes behind them), even if they never opened the Blessings panel. Now a rig is sent only to the
-- player whose panel asks for it (the one shown + its neighbours), into their own PlayerGui.SOPBlessingPreview (a hidden
-- ScreenGui that survives respawns), so it is sent once per player per rig. The panel looks the same: the rig appears as soon
-- as it lands, the icon shows for that moment, exactly as it did while the old folder was still arriving.
-- SWITCH: ReplicatedStorage.SOPPreviewOnDemand (BoolValue, default true). false at server start = the old behaviour (all 17
-- copies in ReplicatedStorage.BlessingPreview for everyone). ROLLBACK: set it false, or restore this script from the version
-- before the lag pass.
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local Players = game:GetService("Players")

local function displayCopy(src)
	local m = src:Clone()
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BaseScript") or d:IsA("ModuleScript") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
		end
	end
	local hum = m:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	end
	m.Name = src.Name
	return m
end

local flag = RS:FindFirstChild("SOPPreviewOnDemand")
if not flag then
	flag = Instance.new("BoolValue")
	flag.Name = "SOPPreviewOnDemand"
	flag.Value = true
	flag.Parent = RS
end

if flag.Value ~= true then
	-- old behaviour: every rig for everyone, in ReplicatedStorage.BlessingPreview
	local ok, err = pcall(function()
		local rigs = SS:WaitForChild("KitRigs", 30)
		if not rigs then return end
		local folder = RS:FindFirstChild("BlessingPreview")
		if not folder then folder = Instance.new("Folder") folder.Name = "BlessingPreview" end
		for _, src in ipairs(rigs:GetChildren()) do
			if src:IsA("Model") and not folder:FindFirstChild(src.Name) then
				displayCopy(src).Parent = folder
			end
		end
		folder.Parent = RS
	end)
	if not ok then warn("[BlessingPreviewSetup] " .. tostring(err)) end
	return
end

-- on demand: the client asks for one rig by name; it is cloned into that player's own hidden store
local remote = RS:FindFirstChild("BlessingPreviewRequest")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "BlessingPreviewRequest"
	remote.Parent = RS
end
local templates = {} -- [rig name] = stripped display copy (server only, never parented)
local sent = {}      -- [player] = { [rig name] = true }
local function storeFor(player)
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then return nil end
	local store = pg:FindFirstChild("SOPBlessingPreview")
	if not store then
		store = Instance.new("ScreenGui")
		store.Name = "SOPBlessingPreview"
		store.ResetOnSpawn = false
		store.Enabled = false
		store.Parent = pg
	end
	return store
end
remote.OnServerEvent:Connect(function(player, name)
	if type(name) ~= "string" or #name > 40 then return end
	local s = sent[player]
	if not s then s = {} sent[player] = s end
	if s[name] then return end
	local rigs = SS:FindFirstChild("KitRigs")
	local src = rigs and rigs:FindFirstChild(name)
	if not (src and src:IsA("Model")) then return end
	local ok, err = pcall(function()
		local store = storeFor(player)
		if not store then return end
		s[name] = true
		if store:FindFirstChild(name) then return end
		local t = templates[name]
		if not t then t = displayCopy(src) templates[name] = t end
		t:Clone().Parent = store
	end)
	if not ok then s[name] = nil warn("[BlessingPreviewSetup] " .. tostring(err)) end
end)
Players.PlayerRemoving:Connect(function(p) sent[p] = nil end)
