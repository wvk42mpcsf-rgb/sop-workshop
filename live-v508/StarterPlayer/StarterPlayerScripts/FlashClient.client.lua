-- FlashClient (Tab, SOP Test, Oct 23 2026): Flash's own side of "Lightning Dash" (FlashServer).
-- Sends where his camera looks while he is Flash in a round (the dash goes that way), and on his screen: an FOV punch on the dash,
-- a quick white flash + shake on arrival. Anyone a dash lands near feels a small shake. Looks only.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer
local ev = RS:WaitForChild("FlashEvent", 30)
if not ev then return end
local function mine() return player:GetAttribute("CurrentKit") == "Flash" and player:GetAttribute("InRound") == true end
local function sendAim()
	local cam = workspace.CurrentCamera
	if cam then pcall(function() ev:FireServer("aim", cam.CFrame.LookVector) end) end
end
task.spawn(function()
	local last
	while true do
		task.wait(0.12)
		if mine() then
			local cam = workspace.CurrentCamera
			local v = cam and cam.CFrame.LookVector
			if v and (not last or (v - last).Magnitude > 0.02) then last = v sendAim() end
		else last = nil end
	end
end)
UIS.InputBegan:Connect(function(io)
	if not mine() then return end
	if io.KeyCode == Enum.KeyCode.Q or io.KeyCode == Enum.KeyCode.ButtonY or io.UserInputType == Enum.UserInputType.Touch then sendAim() end
end)
local function fov(d, t)
	local cam = workspace.CurrentCamera
	if not cam then return end
	local base = cam.FieldOfView
	TweenService:Create(cam, TweenInfo.new(0.08), { FieldOfView = base + d }):Play()
	task.delay(0.1, function() TweenService:Create(cam, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = base }):Play() end)
end
local function shake(mag, dur)
	local t0 = os.clock()
	local name = "FlashShake" .. tostring(t0)
	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 3, function()
		local u = (os.clock() - t0) / dur
		if u >= 1 then RunService:UnbindFromRenderStep(name) return end
		local m = mag * (1 - u) ^ 2
		local cam = workspace.CurrentCamera
		if cam then cam.CFrame = cam.CFrame * CFrame.Angles(math.rad((math.random() - 0.5) * m), math.rad((math.random() - 0.5) * m), 0) end
	end)
end
local function flashScreen(alpha)
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then return end
	local g = Instance.new("ScreenGui") g.Name = "FlashWhite" g.IgnoreGuiInset = true g.ResetOnSpawn = false g.DisplayOrder = 20
	local f = Instance.new("Frame") f.Size = UDim2.fromScale(1, 1) f.BackgroundColor3 = Color3.fromRGB(220, 240, 255) f.BackgroundTransparency = alpha or 0.72 f.BorderSizePixel = 0 f.Parent = g
	g.Parent = pg
	TweenService:Create(f, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
	game:GetService("Debris"):AddItem(g, 0.4)
end
ev.OnClientEvent:Connect(function(what, who, a, b)
	if what == "cast" and who == player then shake(0.7, 0.2)
	elseif what == "dash" and who == player then fov(20, 0.5)
	elseif what == "arrive" then
		if who == player then flashScreen() shake(1.2, 0.25)
		else
			local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if r and typeof(a) == "Vector3" and (r.Position - a).Magnitude < 45 then shake(0.9, 0.25) flashScreen(0.85) end
		end
	end
end)
