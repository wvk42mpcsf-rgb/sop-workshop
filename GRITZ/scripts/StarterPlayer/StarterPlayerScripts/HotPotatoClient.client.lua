-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterPlayer.StarterPlayerScripts.HotPotatoClient (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- HotPotatoClient (Tab, SOP Test, Oct 23 2026): the "you have the bomb" banner for Hot Potato's Bomb Pass blessing.
-- Shows while YOUR character holds a lit bomb (attribute HPBombUntil = server time it blows, set by HotPotatoServer): the seconds
-- left and what to do (a Hot Potato throws it with the blessing button; anyone else passes it by running into someone).
-- Read-only: no remotes, no gameplay. ROLLBACK: Disabled = true.
-- v427: during a Chronos freeze the fuse waits, so the banner shows the paused seconds (HPBombLeft, set by HotPotatoServer).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "HotPotatoHint" gui.ResetOnSpawn = false gui.IgnoreGuiInset = true gui.DisplayOrder = 6
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local box = Instance.new("Frame")
box.Name = "Box" box.AnchorPoint = Vector2.new(0.5, 0.5) box.Position = UDim2.new(0.5, 0, 0.27, 0)
box.Size = UDim2.new(0, 330, 0, 78) box.BackgroundColor3 = Color3.fromRGB(43, 45, 66) box.BackgroundTransparency = 0.08 box.Visible = false
box.Parent = gui
local corner = Instance.new("UICorner") corner.CornerRadius = UDim.new(0, 16) corner.Parent = box
local stroke = Instance.new("UIStroke") stroke.Color = Color3.fromRGB(217, 4, 41) stroke.Thickness = 3 stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border stroke.Parent = box
local scale = Instance.new("UIScale") scale.Parent = box
local num = Instance.new("TextLabel")
num.Name = "Num" num.BackgroundTransparency = 1 num.Size = UDim2.new(0, 70, 1, -12) num.Position = UDim2.new(0, 8, 0, 6)
num.Font = Enum.Font.FredokaOne num.TextScaled = true num.TextColor3 = Color3.fromRGB(255, 209, 102) num.Text = "8" num.Parent = box
local title = Instance.new("TextLabel")
title.Name = "Title" title.BackgroundTransparency = 1 title.Size = UDim2.new(1, -92, 0, 34) title.Position = UDim2.new(0, 84, 0, 8)
title.Font = Enum.Font.FredokaOne title.TextScaled = true title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = Color3.fromRGB(255, 255, 255) title.Text = "YOU HAVE THE BOMB!" title.Parent = box
local sub = Instance.new("TextLabel")
sub.Name = "Sub" sub.BackgroundTransparency = 1 sub.Size = UDim2.new(1, -92, 0, 24) sub.Position = UDim2.new(0, 84, 0, 44)
sub.Font = Enum.Font.FredokaOne sub.TextScaled = true sub.TextXAlignment = Enum.TextXAlignment.Left
sub.TextColor3 = Color3.fromRGB(255, 209, 102) sub.Text = "" sub.Parent = box
gui.Parent = pg

local function hintText(own)
	if player:GetAttribute("CurrentKit") == "Hot Potato" then
		if UIS.TouchEnabled and not UIS.KeyboardEnabled then return "Tap BLESSING to throw it!" end
		if UIS.GamepadEnabled and not UIS.KeyboardEnabled then return "Use your blessing to throw it!" end
		return "Press Q to throw it!"
	end
	return "Run into someone to pass it!"
end
local shownN = -1
RunService.RenderStepped:Connect(function()
	local char = player.Character
	local untilT = char and char:GetAttribute("HPBombUntil")
	if type(untilT) ~= "number" or player:GetAttribute("InRound") ~= true then
		if box.Visible then box.Visible = false end
		shownN = -1
		return
	end
	local paused = char:GetAttribute("HPBombLeft") -- v427
	local left = type(paused) == "number" and paused or (untilT - workspace:GetServerTimeNow())
	local n = math.max(0, math.ceil(left))
	if not box.Visible then
		box.Visible = true
		scale.Scale = 0.6
		TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	if n ~= shownN then
		shownN = n
		num.Text = tostring(n)
		num.TextColor3 = n > 5 and Color3.fromRGB(255, 209, 102) or (n > 2 and Color3.fromRGB(255, 140, 40) or Color3.fromRGB(255, 80, 80))
		sub.Text = hintText(char:GetAttribute("HPBombOwn"))
		if n <= 3 then
			scale.Scale = 1.12
			TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
	end
	stroke.Color = (n <= 3 and (os.clock() * 4) % 1 < 0.5) and Color3.fromRGB(255, 209, 102) or Color3.fromRGB(217, 4, 41)
end)
