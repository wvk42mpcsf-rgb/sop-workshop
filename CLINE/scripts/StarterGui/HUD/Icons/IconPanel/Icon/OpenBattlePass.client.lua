-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterGui.HUD.Icons.IconPanel.Icon.OpenBattlePass (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

local player = game:GetService("Players").LocalPlayer
local pg = player:WaitForChild("PlayerGui", 5)
-- v292 (lane A): a fast double-tap toggled this panel open and straight shut again. One toggle per 0.35 s (same guard as OpenShop).
local lastTap = -1
script.Parent.MouseButton1Click:Connect(function()
	local now = os.clock()
	if now - lastTap < 0.35 then return end
	lastTap = now
	local gui = pg:FindFirstChild("BattlePassUI")
	if gui then gui.Enabled = not gui.Enabled end
end)
