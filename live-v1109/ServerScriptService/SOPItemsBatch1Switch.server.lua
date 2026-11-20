-- SOPItemsBatch1Switch (assistant, Nov 10 2026, ITEMS BATCH 1). The switch for the 12 batch-1 items (ExtraDefs_Nov10B).
-- SWITCH: ReplicatedStorage.ItemsBatch1Nov10 (BoolValue). true = the 12 are in the round pool (ServerStorage.Items) next to the 13 old ones.
-- false = the v1012 item pool exactly: the 12 Tools go to ServerStorage.ItemsBatch1Nov10_Off (so the Index, the legendary orb and every
-- live reader drop them), and because RoundSystem / ItemPace5s read the pool once at server start, any batch-1 Tool they still hand out
-- is swapped on the spot for a random one of the other items (an even pick over the old 13 = the v1012 odds). Nothing else is touched.
-- true again: the Tools go back into ServerStorage.Items (RoundSystem's own pick includes them again from the next server).
-- The 12 Tool names are on the switch's "Tools" attribute (written by the build).
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local sw = RS:WaitForChild("ItemsBatch1Nov10", 30)
if not (sw and sw:IsA("BoolValue")) then return end
local NAMES = {}
for _, n in ipairs(string.split(tostring(sw:GetAttribute("Tools") or ""), "|")) do if n ~= "" then NAMES[n] = true end end
local function isBatch(t) return t:IsA("Tool") and (t:GetAttribute("Batch1") == true or NAMES[t.Name] == true) end
local function off()
	local f = SS:FindFirstChild("ItemsBatch1Nov10_Off")
	if not f then f = Instance.new("Folder") f.Name = "ItemsBatch1Nov10_Off" f.Parent = SS end
	return f
end
local function apply()
	local items = SS:FindFirstChild("Items")
	if not items then return end
	if sw.Value then
		local f = SS:FindFirstChild("ItemsBatch1Nov10_Off")
		if f then for _, t in ipairs(f:GetChildren()) do if t:IsA("Tool") then t.Parent = items end end end
	else
		for _, t in ipairs(items:GetChildren()) do if isBatch(t) then t.Parent = off() end end
	end
end
apply()
sw:GetPropertyChangedSignal("Value"):Connect(apply)

-- switch off: a batch-1 Tool handed out from a pool read before the switch was off becomes a random other item
local function replace(t)
	if sw.Value or not t.Parent or not isBatch(t) then return end
	local items = SS:FindFirstChild("Items")
	if not items or t:IsDescendantOf(items) or t:IsDescendantOf(off()) then return end
	local pool = {}
	for _, x in ipairs(items:GetChildren()) do if x:IsA("Tool") and not isBatch(x) then table.insert(pool, x) end end
	local parent = t.Parent
	local equipped = parent:IsA("Model") and parent:FindFirstChildOfClass("Humanoid")
	t:Destroy()
	if #pool == 0 then return end
	local c = pool[math.random(1, #pool)]:Clone()
	c.Parent = parent
	if equipped then pcall(function() equipped:EquipTool(c) end) end
end
local function watch(container)
	container.DescendantAdded:Connect(function(d)
		if not sw.Value and d:IsA("Tool") then task.defer(replace, d) end
	end)
end
watch(Workspace) -- (a player's item lands in their character; a bot's in ServerStorage.BotBackpacks)
local bb = SS:FindFirstChild("BotBackpacks") or SS:WaitForChild("BotBackpacks", 1e6)
if bb then watch(bb) end
