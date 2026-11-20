-- Roster20Loot. The locked centre spawner still rolls a uniform tool and wires its touch.
-- This script rewrites that tool in place so the claim keeps working and the roll is weighted.
-- It does not replace CenterLootSpawner.
local ServerStorage = game:GetService("ServerStorage")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Roster = require(RS:WaitForChild("ItemSystem"):WaitForChild("ItemRoster20"))
local Combat = require(RS:WaitForChild("ItemSystem"):WaitForChild("ItemCombat"))

local function rosterOn()
	local sw = RS:FindFirstChild("ItemRoster24")
	return sw and sw:IsA("BoolValue") and sw.Value == true
end

local function entries()
	local folder = ServerStorage:FindFirstChild("Items")
	if not folder then
		return {}
	end
	local out = {}
	for _, item in ipairs(Roster.ITEMS) do
		local tool = folder:FindFirstChild(item.tool)
		if tool and tool:IsA("Tool") then
			out[#out + 1] = { name = item.tool, tier = item.tier }
		end
	end
	return out
end

local function retarget(tool, template, orb)
	local handle = tool:FindFirstChild("Handle")
	if not (handle and handle:IsA("BasePart")) then
		return false
	end
	for _, child in ipairs(tool:GetChildren()) do
		if child ~= handle then
			child:Destroy()
		end
	end
	local srcHandle = template:FindFirstChild("Handle")
	for _, child in ipairs(template:GetChildren()) do
		if child:IsA("BasePart") and child ~= srcHandle and srcHandle and srcHandle:IsA("BasePart") then
			local clone = child:Clone()
			for _, joint in ipairs(clone:GetDescendants()) do
				if joint:IsA("WeldConstraint") or joint:IsA("Weld") or joint:IsA("Motor6D") then
					joint:Destroy()
				end
			end
			clone.CFrame = handle.CFrame * srcHandle.CFrame:ToObjectSpace(child.CFrame)
			clone.Parent = tool
			local w = Instance.new("WeldConstraint")
			w.Part0 = handle
			w.Part1 = clone
			w.Parent = handle
		elseif not child:IsA("BasePart") then
			child:Clone().Parent = tool
		end
	end
	if srcHandle and srcHandle:IsA("BasePart") then
		handle.Size = srcHandle.Size
		handle.Transparency = srcHandle.Transparency
		handle.Color = srcHandle.Color
	end
	handle.CFrame = orb.CFrame
	handle.Anchored = true
	tool.Name = template.Name
	tool.ToolTip = template.ToolTip
	tool.Grip = template.Grip
	tool.CanBeDropped = template.CanBeDropped
	for attr, val in pairs(template:GetAttributes()) do
		tool:SetAttribute(attr, val)
	end
	return true
end

local function reroll(orb)
	if orb:GetAttribute("R20Loot") == true or not rosterOn() then
		return
	end
	local list = entries()
	local name = Combat.weightedPick(list, math.random)
	if not name then
		return
	end
	local folder = ServerStorage:FindFirstChild("Items")
	local template = folder and folder:FindFirstChild(name)
	if not (template and template:IsA("Tool")) then
		return
	end
	local tool = nil
	for _, child in ipairs(orb:GetChildren()) do
		if child:IsA("Tool") then
			tool = child
			break
		end
	end
	if not tool then
		return
	end
	if retarget(tool, template, orb) then
		orb:SetAttribute("R20Loot", true)
		orb:SetAttribute("R20LootTool", name)
	end
end

local function watch(child)
	if child.Name ~= "CenterLoot" then
		return
	end
	task.defer(function()
		if child.Parent then
			reroll(child)
		end
	end)
end

Workspace.ChildAdded:Connect(watch)
for _, child in ipairs(Workspace:GetChildren()) do
	watch(child)
end
