-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterGui.HUD.Icons.IconPanel.Icon.OpenShop (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

local btn = script.Parent
local player = game:GetService("Players").LocalPlayer

-- v292 (bug lab): a fast double-tap/double-click toggled the Shop open and straight shut again (no close animation).
-- One toggle per 0.35 s.
local lastTap = -1
btn.MouseButton1Click:Connect(function()
	local now = os.clock()
	if now - lastTap < 0.35 then return end
	lastTap = now
	local pg = player:WaitForChild("PlayerGui", 5)
	if not pg then return end
	local shop = pg:FindFirstChild("ShopGui")
	if shop then
		shop.Enabled = not shop.Enabled
	end
end)
