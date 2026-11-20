-- ItemShelfNov12 (assistant, Nov 12 2026, overnight lead). the owner 10:04 PM Nov 11: "delete or scrape all the items that aren't the ones we did";
-- his keep list (8:40 AM Nov 11): soap bar, swap, decoy duck, shockwave orb, leaf blower, all of the big moments, rolling log, bridge roll,
-- grapple plunger, boomerang (+ Hover Board, remade that morning, and the OG Shield back from the Nov 9 shelf).
-- The place is SAVED with the small pool: every other Tool sits in ServerStorage.ShelvedItems_Nov12 (marked Nov12Shelved), nothing deleted.
-- SWITCH ReplicatedStorage.ItemShelfNov12 (BoolValue): true = keep list only (as saved). false = every shelved Tool goes back into
-- ServerStorage.Items and the Shield back onto ServerStorage.ShelvedItems_Nov9 (the v1077 pool). Gives already in hands stay;
-- the next weighted give (SOPItemRehaulSwitch) draws from the new pool. The Index follows on its own (SOPLiveItemsIndex).
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local sw = RS:WaitForChild("ItemShelfNov12", 30)
local Items = SS:FindFirstChild("Items")
local shelf = SS:FindFirstChild("ShelvedItems_Nov12")
local n9 = SS:FindFirstChild("ShelvedItems_Nov9")
if not (sw and sw:IsA("BoolValue") and Items and shelf and n9) then warn("[ItemShelfNov12] switch or folders missing; left as saved") return end
local cur = true
local function set(on)
	on = on == true
	if on == cur then return end
	if on then
		for _, t in ipairs(Items:GetChildren()) do if t:IsA("Tool") and t:GetAttribute("Nov12Shelved") then t.Parent = shelf end end
		local sh = n9:FindFirstChild("Shield")
		if sh and sh:GetAttribute("Nov12FromShelf9") then sh.Parent = Items end
	else
		for _, t in ipairs(shelf:GetChildren()) do if t:IsA("Tool") then t.Parent = Items end end
		for _, t in ipairs(Items:GetChildren()) do if t:IsA("Tool") and t:GetAttribute("Nov12FromShelf9") then t.Parent = n9 end end
	end
	cur = on
	local n = 0 for _, t in ipairs(Items:GetChildren()) do if t:IsA("Tool") then n += 1 end end
	print("[ItemShelfNov12] " .. (on and "keep list" or "full v1077 pool") .. ", " .. n .. " items")
end
set(sw.Value)
sw.Changed:Connect(function() set(sw.Value) end)
