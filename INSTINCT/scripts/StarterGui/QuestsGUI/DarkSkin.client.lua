-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v635, 2026-11-02.
-- Instance: StarterGui.QuestsGUI.DarkSkin (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- ShopSkin (Tab, overnight GUI lane, Nov 2 2026; replaces the Oct 22 DarkSkin in this script slot). Owner, Nov 1 10:56 PM: every
-- main GUI gets the Shop GUI's design + colour scheme. A SEPARATE LocalScript so the menu's own view script stays untouched
-- (RollView is locked): it only runs ReplicatedStorage.ShopStyle.skin on this ScreenGui - look only, no wiring/odds/data change.
-- ROLLBACK: disable this script (the view's own white Shop-kit look stays) or put the old DarkSkin source back
-- (ServerStorage.SOPovnB_Removed_gui).
local RS = game:GetService("ReplicatedStorage")
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
local ok, ShopStyle = pcall(function() return require(RS:WaitForChild("ShopStyle", 10)) end)
if ok and ShopStyle then ShopStyle.skin(gui) end
-- gui2b (Nov 2): the drawer's grey "New quests every day" line sits on a gold Shop ribbon (lane gui2's ShopStyle.ribbon, the same
-- ribbon the other menus' headers use). Look only; skipped if the live ShopStyle has no ribbon helper.
if ok and type(ShopStyle) == "table" and ShopStyle.ribbon then
	local function one(d)
		if d.Name == "Sub" and d:IsA("TextLabel") then task.defer(function() if d.Parent then pcall(ShopStyle.ribbon, d, "gold", { stroke = 3, drop = 3, padX = 12 }) end end) end
	end
	for _, d in ipairs(gui:GetDescendants()) do one(d) end
	gui.DescendantAdded:Connect(one)
end
