-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterGui.HUD.DailyRewardsButton.OpenDailyRewards (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

local btn = script.Parent
local player = game:GetService("Players").LocalPlayer

btn.MouseButton1Click:Connect(function()
    local pg = player:WaitForChild("PlayerGui", 5)
    if not pg then return end
    local hud = pg:FindFirstChild("HUD")
    local panel = hud and hud:FindFirstChild("DailyRewards")
    if panel then
        panel.Visible = not panel.Visible
    end
end)
