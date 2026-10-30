-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterGui.HUD.Icons.SpectateIconPanel.OpenSpectate (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

local Players = game:GetService("Players")
local player = Players.LocalPlayer
local panel = script.Parent

-- v292 (lane A): a fast double-tap toggled this panel open and straight shut again. One toggle per 0.35 s (same guard as OpenShop).
local lastTap = -1
local function toggleSpectate()
	local now = os.clock()
	if now - lastTap < 0.35 then return end
	lastTap = now
	local pg = player:WaitForChild("PlayerGui", 5)
	if not pg then return end
	local ui = pg:FindFirstChild("SpectateGUI")
	if not ui then return end
	ui.Enabled = not ui.Enabled
end

local fullBtn = panel:WaitForChild("FullClickButton", 5)
if fullBtn and fullBtn:IsA("GuiButton") then
	fullBtn.MouseButton1Click:Connect(toggleSpectate)
end

local icon = panel:FindFirstChild("Icon")
if icon and icon:IsA("GuiButton") then
	icon.MouseButton1Click:Connect(toggleSpectate)
end
