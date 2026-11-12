-- ShopSkin (assistant, overnight GUI lane, Nov 2 2026; replaces the Oct 22 DarkSkin in this script slot). Owner, Nov 1 10:56 PM: every
-- main GUI gets the Shop GUI's design + colour scheme. A SEPARATE LocalScript so the menu's own view script stays untouched
-- (RollView is locked): it only runs ReplicatedStorage.ShopStyle.skin on this ScreenGui - look only, no wiring/odds/data change.
-- Nov 11 (the owner 9:53 PM): back on, for the v730-v949 look. the owner 9:55 PM: "for the new quests every single day though ion want
-- that yellow back" - so the gold ribbon behind "New quests every day" (gui2b) is NOT re-added; that line stays plain text.
-- ROLLBACK: v1076 (this slot was commented out there).
local RS = game:GetService("ReplicatedStorage")
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
local ok, ShopStyle = pcall(function() return require(RS:WaitForChild("ShopStyle", 10)) end)
if ok and ShopStyle then ShopStyle.skin(gui) end
