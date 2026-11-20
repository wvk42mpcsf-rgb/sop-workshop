-- Nov 10 2026 (GUI part 2): the Index now draws itself in the white SOPWhiteKit look (IndexView + SOPWhiteSkin), so the
-- Shop-ribbon repaint this slot used to run is switched off here. ROLLBACK: put the lines below back (remove the leading "--").
--[[
-- ShopSkin (assistant, overnight GUI lane, Nov 2 2026; replaces the Oct 22 DarkSkin in this script slot). Owner, Nov 1 10:56 PM: every
-- main GUI gets the Shop GUI's design + colour scheme. A SEPARATE LocalScript so the menu's own view script stays untouched
-- (RollView is locked): it only runs ReplicatedStorage.ShopStyle.skin on this ScreenGui - look only, no wiring/odds/data change.
-- ROLLBACK: disable this script (the view's own white Shop-kit look stays) or put the old DarkSkin source back
-- (ServerStorage.SOPovnB_Removed_gui).
local RS = game:GetService("ReplicatedStorage")
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
local ok, ShopStyle = pcall(function() return require(RS:WaitForChild("ShopStyle", 10)) end)
if ok and ShopStyle then ShopStyle.skin(gui) end

]]
