-- Toggle the imported SettingsGUI when the SettingsIcon is clicked
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui", 10)
if not playerGui then return end

local button = script.Parent
if not button:IsA("GuiButton") then return end

-- v292 (lane A): a fast double-tap toggled this panel open and straight shut again. One toggle per 0.35 s (same guard as OpenShop).
local lastTap = -1
button.MouseButton1Click:Connect(function()
	local now = os.clock()
	if now - lastTap < 0.35 then return end
	lastTap = now
	local gui = playerGui:FindFirstChild("SettingsGUI")
	if not gui then
		gui = playerGui:WaitForChild("SettingsGUI", 5)
	end
	if gui then
		gui.Enabled = not gui.Enabled
	end
end)
