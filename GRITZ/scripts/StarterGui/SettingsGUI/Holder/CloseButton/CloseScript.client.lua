-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterGui.SettingsGUI.Holder.CloseButton.CloseScript (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

local player = game:GetService("Players").LocalPlayer
local pg = player:WaitForChild("PlayerGui", 5)
if not pg then return end
local gui = pg:WaitForChild("SettingsGUI", 5)
if not gui then return end
script.Parent.MouseButton1Click:Connect(function()
	gui.Enabled = false
end)
