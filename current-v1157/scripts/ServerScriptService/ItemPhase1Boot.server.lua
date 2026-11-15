-- ItemPhase1Boot. Creates the three Phase 1 switches (default ON, only if missing) and shelves
-- non-roster Tools into ServerStorage.ShelvedItems_Phase1. Nothing is destroyed.
-- Flip ItemRoster24 off and every Tool this script parked (attribute Phase1Shelved) returns to Items.
-- Flip ItemEconomy off for the old cap-6 / force-equip / uniform drip (ItemPace5s resumes).
-- Flip ItemPhase1Tune off BEFORE a server start to keep the old Shockwave / Whale / Boomerang numbers.
-- Centre loot is not retargeted: it still clones a uniform Tool from ServerStorage.Items at spawn time.
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")

local Phase1 = require(RS:WaitForChild("ItemSystem"):WaitForChild("ItemPhase1"))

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
				phase1 = false,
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
