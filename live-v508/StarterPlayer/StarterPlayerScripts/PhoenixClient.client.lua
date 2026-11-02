-- PhoenixClient (Tab, SOP Test, Oct 23 2026): the Phoenix's own side of "Phoenix Dive" (PhoenixServer).
-- * Sends where his camera looks while he is the Phoenix in a round (the dive goes to the pillar he's looking at; the server only
--   trusts it as a direction).
-- * Camera feel: an FOV kick on take-off and on the dive, a shake on every fire blast near you (anyone's, scaled by distance), and a
--   warm flash when you rise from the ashes. Looks only; KitAbilityUI / SOPActionHUD (the button + cooldown) are untouched.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local ev = RS:WaitForChild("PhoenixEvent", 30)
if not ev then return end
local cam = workspace.CurrentCamera

local function mine()
	return player:GetAttribute("CurrentKit") == "Phoenix" and player:GetAttribute("InRound") == true
end
task.spawn(function()
	local last
	while true do
		task.wait(0.12)
		if mine() then
			cam = workspace.CurrentCamera
			local v = cam and cam.CFrame.LookVector
			if v and (not last or (v - last).Magnitude > 0.02) then
				last = v
				pcall(function() ev:FireServer("aim", v) end)
			end
		else
			last = nil
		end
	end
end)

local baseFov
local fovTween
local function kick(to, back, t)
	cam = workspace.CurrentCamera
	if not cam then return end
	baseFov = baseFov or cam.FieldOfView
	if fovTween then fovTween:Cancel() end
	cam.FieldOfView = baseFov
	fovTween = TweenService:Create(cam, TweenInfo.new(t or 0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = baseFov + to })
	fovTween:Play()
	task.delay((t or 0.18) + (back or 0.25), function()
		if not cam then return end
		fovTween = TweenService:Create(cam, TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { FieldOfView = baseFov })
		fovTween:Play()
		task.delay(0.5, function() baseFov = nil end)
	end)
end
local shaking = 0
local function shake(mag, dur)
	shaking += 1
	local id = shaking
	local t0 = os.clock()
	local name = "PhoenixShake" .. id
	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 3, function()
		local u = (os.clock() - t0) / dur
		if u >= 1 or id ~= shaking then RunService:UnbindFromRenderStep(name) return end
		local m = mag * (1 - u) ^ 2
		cam = workspace.CurrentCamera
		if cam then cam.CFrame = cam.CFrame * CFrame.Angles(math.rad((math.random() - 0.5) * m), math.rad((math.random() - 0.5) * m), 0) end
	end)
end
local function glow()
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then return end
	local g = Instance.new("ScreenGui") g.Name = "PhoenixRebirthFlash" g.IgnoreGuiInset = true g.ResetOnSpawn = false g.DisplayOrder = 20
	local f = Instance.new("Frame") f.Size = UDim2.fromScale(1, 1) f.BackgroundColor3 = Color3.fromRGB(255, 150, 50) f.BackgroundTransparency = 0.35 f.BorderSizePixel = 0 f.Parent = g
	local t = Instance.new("TextLabel") t.BackgroundTransparency = 1 t.Size = UDim2.fromScale(1, 0.2) t.Position = UDim2.fromScale(0, 0.3) t.Font = Enum.Font.FredokaOne
	t.Text = "REBORN!" t.TextScaled = true t.TextColor3 = Color3.fromRGB(255, 240, 200) t.Parent = g
	local s = Instance.new("UIStroke") s.Thickness = 3 s.Color = Color3.fromRGB(150, 40, 10) s.Parent = t
	g.Parent = pg
	TweenService:Create(f, TweenInfo.new(0.7, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 }):Play()
	TweenService:Create(t, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1 }):Play()
	TweenService:Create(s, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
	game:GetService("Debris"):AddItem(g, 1.4)
end
ev.OnClientEvent:Connect(function(what, a, b)
	if what == "cast" and a == player then kick(10, 0.15, 0.2) shake(0.6, 0.25)
	elseif what == "dive" and a == player then kick(16, 0.35, 0.25)
	elseif what == "rebirth" and a == player then glow() kick(12, 0.3, 0.2) shake(1.2, 0.5)
	elseif what == "blast" and typeof(a) == "Vector3" then
		local char = player.Character
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			local d = (r.Position - a).Magnitude
			if d < 70 then shake(2.2 * (1 - d / 70) + 0.3, 0.45) end
		end
	end
end)
