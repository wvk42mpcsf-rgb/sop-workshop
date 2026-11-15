-- ItemPhase1Boot. Creates the three switches (default ON, only if missing), builds the 20 roster
-- tools (procedural, until mesh ids are pasted), and shelves everything else into
-- ServerStorage.ShelvedItems_Phase1. Old tools are moved, not destroyed, except Snap Trap and
-- Ice Wall: those names are rebuilt so the live tool is the new model.
-- Flip ItemRoster24 off and the previous pool returns; the 20 park on the shelf (attribute Roster20).
-- Flip ItemEconomy off for the old cap-6 / force-equip / uniform drip (ItemPace5s resumes).
-- Flip ItemPhase1Tune off BEFORE a server start to keep the old Shockwave / Whale / Boomerang numbers.
-- Centre loot is not retargeted: it still clones a uniform Tool from ServerStorage.Items (the 20).
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")

local Phase1 = require(RS:WaitForChild("ItemSystem"):WaitForChild("ItemPhase1"))
local Assets = require(RS:WaitForChild("ItemSystem"):WaitForChild("ItemAssets"))
local Tools = require(script.Parent:WaitForChild("Roster20Tools"))

local function ensureSwitch(name)
	local sw = RS:FindFirstChild(name)
	if sw and sw:IsA("BoolValue") then return sw end
	if sw then return sw end
	sw = Instance.new("BoolValue")
	sw.Name = name
	sw.Value = true
	sw.Parent = RS
	return sw
end

local rosterSw = ensureSwitch("ItemRoster24")
local economySw = ensureSwitch("ItemEconomy")
ensureSwitch("ItemPhase1Tune")

local function folder(name)
	local f = SS:FindFirstChild(name)
	if not f then
		f = Instance.new("Folder")
		f.Name = name
		f.Parent = SS
	end
	return f
end

local function snapshot()
	local items = folder("Items")
	local shelf = folder("ShelvedItems_Phase1")
	local tools = {}
	for _, t in ipairs(items:GetChildren()) do
		if t:IsA("Tool") then
			tools[#tools + 1] = {
				name = t.Name,
				starter = t:GetAttribute("SOPStarter") == true,
				shelved = false,
				phase1 = t:GetAttribute("Phase1Shelved") == true,
				roster20 = t:GetAttribute("Roster20") == true,
				inst = t,
			}
		end
	end
	for _, t in ipairs(shelf:GetChildren()) do
		if t:IsA("Tool") then
			tools[#tools + 1] = {
				name = t.Name,
				starter = t:GetAttribute("SOPStarter") == true,
				shelved = true,
				phase1 = t:GetAttribute("Phase1Shelved") == true,
				roster20 = t:GetAttribute("Roster20") == true,
				inst = t,
			}
		end
	end
	return items, shelf, tools
end

local function applyShelf()
	local items, shelf, tools = snapshot()
	local moves = Phase1.planShelfMoves(tools, rosterSw.Value == true)
	local byName = {}
	for _, t in ipairs(tools) do
		byName[t.name] = t
	end
	for _, move in ipairs(moves) do
		local t = byName[move.name]
		if t and t.inst and t.inst.Parent then
			if move.to == "shelf" then
				t.inst:SetAttribute("Phase1Shelved", true)
				t.inst.Parent = shelf
			elseif move.to == "items" then
				t.inst.Parent = items
			end
		end
	end
	local live = 0
	for _, t in ipairs(items:GetChildren()) do
		if t:IsA("Tool") then live += 1 end
	end
	print("[ItemPhase1] roster " .. tostring(rosterSw.Value) .. ", economy " .. tostring(economySw.Value) .. ", " .. live .. " tools in Items")
end

local function buildRoster()
	local items = folder("Items")
	pcall(function()
		Tools.preload(Assets)
	end)
	local built, errs = Tools.ensure(Phase1.Roster20, Assets, items)
	if errs and #errs > 0 then
		warn("[ItemPhase1] tool build: " .. table.concat(errs, "; "))
	end
	print("[ItemPhase1] roster tools ready (" .. tostring(built and #built or 0) .. " rebuilt)")
end

buildRoster()
applyShelf()
rosterSw.Changed:Connect(applyShelf)

local itemsFolder = folder("Items")
itemsFolder.ChildAdded:Connect(function(child)
	if rosterSw.Value ~= true then return end
	if not child:IsA("Tool") then return end
	if child:GetAttribute("SOPStarter") == true then return end
	if Phase1.inRoster(child.Name) then return end
	task.defer(function()
		if child.Parent ~= itemsFolder then return end
		child:SetAttribute("Phase1Shelved", true)
		child.Parent = folder("ShelvedItems_Phase1")
	end)
end)
