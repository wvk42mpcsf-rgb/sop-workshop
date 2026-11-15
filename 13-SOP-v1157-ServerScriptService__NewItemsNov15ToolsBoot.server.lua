-- NewItemsNov15ToolsBoot (ServerScriptService Script, Nov 15 2026 overnight): runtime wiring for the 30 new item Tools.
-- Normally the integrator saves the Tools into ServerStorage.Items BEFORE startup (RoundSystem caches the pool once);
-- this script then only wires the switch. If a Tool is missing (a fresh place, a manifest added later) it builds just
-- the missing ones, so the two paths never double-build.
-- SWITCH: ReplicatedStorage.NewItemsNov15 (BoolValue, created default true when missing). false = the new Tools move to
-- ServerStorage.NewItemsNov15_Off (out of the pool; SOPLiveItemsIndex updates the Index on its own); true = back in.
-- No existing script edited; nothing here grants items, touches odds, or builds anything but these 30 Tools.
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")

local sw = RS:FindFirstChild("NewItemsNov15")
if not sw then
	sw = Instance.new("BoolValue")
	sw.Name = "NewItemsNov15"
	sw.Value = true
	sw.Parent = RS
end

local Models = nil
local Builder = nil
local okM, m1 = pcall(function() return require(RS:WaitForChild("ItemSystem"):WaitForChild("Nov15ItemModels", 15)) end)
local okB, m2 = pcall(function() return require(SSS:WaitForChild("NewItemsNov15Tools", 15)) end)
if okM and type(m1) == "table" then Models = m1 end
if okB and type(m2) == "table" then Builder = m2 end
if not (Models and Builder) then warn("[N15Tools] manifests or builder missing; Nov 15 items stay out") return end

-- rarity for the weighted give comes from ItemDefs when available (the builder also stamps it on the Tool)
local rarities = {}
pcall(function()
	local Defs = require(RS:WaitForChild("ItemSystem"):WaitForChild("ItemDefs", 15))
	for _, id in ipairs(Defs.Nov15Order or {}) do
		local d = Defs.Items[id]
		if d and d.tool then rarities[d.tool] = (d.ui and d.ui.rarity) or "Rare" end
	end
end)

local function offFolder()
	local f = SS:FindFirstChild("NewItemsNov15_Off")
	if not f then f = Instance.new("Folder") f.Name = "NewItemsNov15_Off" f.Parent = SS end
	return f
end

local function ensureBuilt()
	local items = SS:FindFirstChild("Items")
	if not items then return end
	local missing = {}
	for name in pairs(Models) do
		local here = items:FindFirstChild(name) or offFolder():FindFirstChild(name)
		if not here then table.insert(missing, name) end
	end
	if #missing > 0 then
		local sub = {}
		for _, n in ipairs(missing) do sub[n] = Models[n] end
		local built, errs = Builder.buildAll(sub, items, rarities)
		if #errs > 0 then warn("[N15Tools] manifest errors, nothing built: " .. table.concat(errs, " | ")) return end
		print("[N15Tools] built " .. #built .. " missing Nov 15 Tools into ServerStorage.Items")
	end
end

local function applySwitch()
	local items = SS:FindFirstChild("Items")
	if not items then return end
	if sw.Value then
		ensureBuilt()
		for _, t in ipairs(offFolder():GetChildren()) do if t:IsA("Tool") then t.Parent = items end end
	else
		for _, t in ipairs(items:GetChildren()) do if t:IsA("Tool") and t:GetAttribute("NewItemsNov15") == true then t.Parent = offFolder() end end
	end
end
pcall(applySwitch)
sw:GetPropertyChangedSignal("Value"):Connect(function() pcall(applySwitch) end)
