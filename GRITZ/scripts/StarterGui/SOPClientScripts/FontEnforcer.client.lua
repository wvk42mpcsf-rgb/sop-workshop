-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterGui.SOPClientScripts.FontEnforcer (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

local Players = game:GetService("Players")
local player = Players.LocalPlayer
if not player then return end

local targetFont = Enum.Font.FredokaOne

local function enforceText(inst)
	if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
		inst.Font = targetFont
	end
end

local function watchContainer(container)
	for _, desc in ipairs(container:GetDescendants()) do
		enforceText(desc)
	end
	container.DescendantAdded:Connect(enforceText)
end

local pg = player:WaitForChild("PlayerGui", 10)
if pg then
	watchContainer(pg)
end
