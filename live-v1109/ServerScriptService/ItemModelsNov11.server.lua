-- ItemModelsNov11 (assistant, Nov 11 2026, SOP Test). Switch for the five Blender item models (Soap Bar, Hover Board, Decoy Duck,
-- Bridge Roll, Rolling Log; approved uploads). The place is saved with the NEW look in place:
--   each Tool in ServerStorage.Items holds Handle + one MeshPart "N11Mesh" (model + baked outline, texture), and
--   ReplicatedStorage.N9Meshes.soap / .board are the new soap (thrown) and board (ridden) meshes.
-- The OLD look (the exact old parts with their welds, and the old N9Meshes entries) is kept in ServerStorage.ItemModelsNov11_Old.
-- ReplicatedStorage.ItemModelsNov11 (BoolValue): true = new look; false = this script puts every old part back and takes the new
-- ones out (into ServerStorage.ItemModelsNov11_New), so the old look comes back exactly. Flipping it live affects items handed
-- out after the flip. The world Decoy Duck reads the same switch in PillarItems11DServer.
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local flag = RS:WaitForChild("ItemModelsNov11", 10)
local OLD = SS:FindFirstChild("ItemModelsNov11_Old")
local Items = SS:FindFirstChild("Items")
if not (flag and OLD and Items) then warn("[ItemModelsNov11] switch, old-look store or Items missing; left as saved") return end
local NEW = SS:FindFirstChild("ItemModelsNov11_New")
if not NEW then NEW = Instance.new("Folder") NEW.Name = "ItemModelsNov11_New" NEW.Parent = SS end
local cur = true -- as saved
local function store(parent, name)
	local f = parent:FindFirstChild(name)
	if not f then f = Instance.new("Folder") f.Name = name f.Parent = parent end
	return f
end
-- N9Meshes keys (soap = the thrown soap, board = the ridden hover board) swap through their own stores
local function applyLib(on)
	local N9 = RS:FindFirstChild("N9Meshes")
	local o = OLD:FindFirstChild("_N9Meshes")
	if not (N9 and o) then return end
	local n = store(NEW, "_N9Meshes")
	for _, key in ipairs({ "soap", "board" }) do
		local want = on and n:FindFirstChild(key) or (not on and o:FindFirstChild(key))
		if want then
			local have = N9:FindFirstChild(key)
			if have then have.Parent = on and o or n end
			want.Parent = N9
		end
	end
end
local function set(on)
	on = on == true
	if on == cur then return end
	-- tools
	for _, rec in ipairs(OLD:GetChildren()) do
		if rec.Name ~= "_N9Meshes" then
			local tool = Items:FindFirstChild(rec.Name)
			local nf = store(NEW, rec.Name)
			if tool then
				if on then
					for _, c in ipairs(tool:GetChildren()) do if c:IsA("BasePart") and c.Name ~= "Handle" then c.Parent = rec end end
					for _, c in ipairs(nf:GetChildren()) do c.Parent = tool end
				else
					for _, c in ipairs(tool:GetChildren()) do if c:IsA("BasePart") and c.Name ~= "Handle" then c.Parent = nf end end
					for _, c in ipairs(rec:GetChildren()) do c.Parent = tool end
				end
			end
		end
	end
	applyLib(on)
	cur = on
	print("[ItemModelsNov11] item models " .. (on and "NEW (Nov 11 Blender)" or "OLD"))
end
set(flag.Value)
flag.Changed:Connect(function() set(flag.Value) end)
