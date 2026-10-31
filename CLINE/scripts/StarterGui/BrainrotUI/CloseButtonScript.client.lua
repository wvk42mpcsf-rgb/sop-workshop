-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterGui.BrainrotUI.CloseButtonScript (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

local gui = script.Parent
local close = gui:WaitForChild("LikeFrame", 10)
if close then close = close:WaitForChild("Top", 10) end
if close then close = close:WaitForChild("Main", 10) end
if close then close = close:WaitForChild("Close", 10) end

if close then
	close.MouseButton1Click:Connect(function()
		gui.Enabled = false
	end)
end
