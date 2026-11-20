-- LobbyChampionsCrownFx (assistant, Nov 7 2026, SOP Test v753): the owner asked for the Champions crown to "float slowly up and down
-- and shine". Client-side only (smooth, no network): bobs the crown +-0.35 studs on a 3.2 s sine and turns it once every ~14 s
-- around the "Home" pivot the server's LobbyChampions script stores on it. Visual only; touches nothing else.
-- ROLLBACK: delete this script (the crown then just sits still).
local RunService = game:GetService("RunService")
local crown, home
local function find()
	local m = workspace:FindFirstChild("LobbyChampions")
	local c = m and m:FindFirstChild("Crown")
	if c and c:IsA("Model") then return c end
	return nil
end
RunService.RenderStepped:Connect(function()
	if not crown or not crown.Parent then
		crown = find()
		if not crown then return end
	end
	home = crown:GetAttribute("Home")
	if typeof(home) ~= "CFrame" then return end
	local t = os.clock()
	crown:PivotTo(home * CFrame.new(0, 0.35 * math.sin(t * 2 * math.pi / 3.2), 0) * CFrame.Angles(0, (t * 0.45) % (2 * math.pi), 0))
end)
