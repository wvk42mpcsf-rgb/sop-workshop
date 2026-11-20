-- SOPDamagePercentServer (ServerScriptService, Script) - assistant, Nov 10 2026. the owner 12:42 + 12:47 PM: Smash Bros style damage %.
-- The % itself lives on each fighter model (attribute SOPDamagePct) and is raised by CombatUtil.dmgHit where a knock lands.
-- This script only RESETS it to 0: on spawn, on death (the water is still the only way to die), when InRound changes,
-- at round start and at intermission, and for every bot when it appears or dies. Switch: ReplicatedStorage.DamagePercent.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local CombatUtil = require(SSS:WaitForChild("CombatUtil", 10))
local ATTR = CombatUtil.DMG_ATTR or "SOPDamagePct"

local switch = RS:FindFirstChild("DamagePercent")
if not switch then
	switch = Instance.new("BoolValue")
	switch.Name = "DamagePercent"
	switch.Value = true
	switch.Parent = RS
end

local function setZero(m)
	if typeof(m) == "Instance" and m.Parent then
		if switch.Value then m:SetAttribute(ATTR, 0) else m:SetAttribute(ATTR, nil) end
	end
end

local watched = setmetatable({}, { __mode = "k" })
local function watch(m)
	if typeof(m) ~= "Instance" or not m:IsA("Model") then return end
	setZero(m)
	if watched[m] then return end
	watched[m] = true
	task.spawn(function()
		local hum = m:FindFirstChildOfClass("Humanoid") or m:WaitForChild("Humanoid", 8)
		if hum and hum:IsA("Humanoid") then
			hum.Died:Connect(function() setZero(m) end)
		end
	end)
end

local function hookPlayer(p)
	p.CharacterAdded:Connect(function(c) watch(c) end)
	if p.Character then watch(p.Character) end
	p:GetAttributeChangedSignal("InRound"):Connect(function() if p.Character then setZero(p.Character) end end)
end
for _, p in ipairs(Players:GetPlayers()) do hookPlayer(p) end
Players.PlayerAdded:Connect(hookPlayer)

local function hookBots(folder)
	if not folder or not folder:IsA("Folder") and not folder:IsA("Model") then return end
	for _, b in ipairs(folder:GetChildren()) do watch(b) end
	folder.ChildAdded:Connect(function(b) task.defer(watch, b) end)
end
local botsHooked = false
local function tryBots(c)
	if botsHooked then return end
	c = c or Workspace:FindFirstChild("Bots")
	if c and c.Name == "Bots" then botsHooked = true hookBots(c) end
end
tryBots()
Workspace.ChildAdded:Connect(function(c) if c.Name == "Bots" then tryBots(c) end end)

local function resetAll()
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then setZero(p.Character) end end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then for _, b in ipairs(bots:GetChildren()) do if b:IsA("Model") then setZero(b) end end end
end
_G.SOPDamagePercent = { resetAll = resetAll, reset = setZero }

task.spawn(function()
	local ev = SSS:FindFirstChild("RoundStateEvent") or SSS:WaitForChild("RoundStateEvent", 60)
	if ev and ev:IsA("BindableEvent") then
		ev.Event:Connect(function(state)
			if state == "RoundStart" or state == "Intermission" then resetAll() end
		end)
	end
end)

switch.Changed:Connect(resetAll)
