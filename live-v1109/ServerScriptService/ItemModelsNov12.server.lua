-- ItemModelsNov12 (assistant, Nov 12 2026, overnight). Switch for the Nov 12 Blender item models (helpers ART-A / ART-B, approved uploads).
-- The place is saved with the NEW look: each remade Tool holds Handle + one MeshPart "N12Mesh"; its old visual parts (with their welds)
-- are kept in ServerStorage.ItemModelsNov12_Old/<tool name>.
-- ReplicatedStorage.ItemModelsNov12 (BoolValue): true = new look; false = the old parts go back and N12Mesh goes to
-- ServerStorage.ItemModelsNov12_New, so the old look comes back exactly. Looks only (Handle, grip and attributes never change).
-- Covers the Tools in ServerStorage.Items AND ServerStorage.ShelvedItems_Nov12 (so a shelved item flips too).
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local flag = RS:WaitForChild("ItemModelsNov12", 10)
local OLD = SS:FindFirstChild("ItemModelsNov12_Old")
if not (flag and OLD) then return end
local NEW = SS:FindFirstChild("ItemModelsNov12_New")
if not NEW then NEW = Instance.new("Folder") NEW.Name = "ItemModelsNov12_New" NEW.Parent = SS end
local function toolNamed(n)
	for _, fname in ipairs({ "Items", "ShelvedItems_Nov12", "ShelvedItems_Nov9" }) do
		local f = SS:FindFirstChild(fname)
		local t = f and f:FindFirstChild(n)
		if t and t:IsA("Tool") then return t end
	end
	return nil
end
local function store(parent, name)
	local f = parent:FindFirstChild(name)
	if not f then f = Instance.new("Folder") f.Name = name f.Parent = parent end
	return f
end
-- the REAL Handle (Leaf Blower also has a visual part named "Handle"): the one the ModelWelds use as Part0 / the invisible one
local function realHandle(tool)
	local hs = {}
	for _, c in ipairs(tool:GetChildren()) do if c.Name == "Handle" and c:IsA("BasePart") then table.insert(hs, c) end end
	if #hs <= 1 then return hs[1] end
	for _, h in ipairs(hs) do if h.Transparency >= 1 then return h end end
	return tool:FindFirstChild("Handle")
end
local cur = true
local function set(on)
	on = on == true
	if on == cur then return end
	for _, rec in ipairs(OLD:GetChildren()) do
		local tool = toolNamed(rec.Name)
		local nf = store(NEW, rec.Name)
		if tool then
			local real = realHandle(tool)
			if on then
				for _, c in ipairs(tool:GetChildren()) do if c:IsA("BasePart") and c ~= real then c.Parent = rec end end
				for _, c in ipairs(nf:GetChildren()) do c.Parent = tool end
			else
				for _, c in ipairs(tool:GetChildren()) do if c:IsA("BasePart") and c ~= real then c.Parent = nf end end
				for _, c in ipairs(rec:GetChildren()) do c.Parent = tool end
			end
		end
	end
	cur = on
	print("[ItemModelsNov12] item models " .. (on and "NEW (Nov 12 Blender)" or "OLD"))
end
set(flag.Value)
flag.Changed:Connect(function() set(flag.Value) end)
