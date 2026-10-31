-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterGui.HUD.Icon.OpenBrainrot (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

local btn = script.Parent
local player = game:GetService("Players").LocalPlayer
-- v292 (lane A): a fast double-tap toggled this panel open and straight shut again. One toggle per 0.35 s (same guard as OpenShop).
local lastTap = -1
btn.MouseButton1Click:Connect(function()
	local now = os.clock()
	if now - lastTap < 0.35 then return end
	lastTap = now
	local pg = player:WaitForChild("PlayerGui", 5)
	if not pg then return end
	local ui = pg:FindFirstChild("BrainrotUI")
	if ui then ui.Enabled = not ui.Enabled end
end)
