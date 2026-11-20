-- Options123Nov12Switch (Nov 12): RS.Options123Nov12 false = Banana Peel, Bubble Wand and Trampoline go back to
-- ServerStorage.ShelvedItems_Nov9 (exactly the v1108 pool). True = they stay in ServerStorage.Items and roll like the others.
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local function apply()
	local v = RS:FindFirstChild("Options123Nov12")
	local on = v ~= nil and v.Value == true
	local items = SS:FindFirstChild("Items")
	local shelf = SS:FindFirstChild("ShelvedItems_Nov9")
	if not (items and shelf) then return end
	if not on then
		for _, t in ipairs(items:GetChildren()) do
			if t:GetAttribute("Opt123Nov12") then t.Parent = shelf end
		end
	else
		for _, t in ipairs(shelf:GetChildren()) do
			if t:GetAttribute("Opt123Nov12") then t.Parent = items end
		end
	end
end
apply()
local v = RS:FindFirstChild("Options123Nov12")
if v then v.Changed:Connect(apply) end
