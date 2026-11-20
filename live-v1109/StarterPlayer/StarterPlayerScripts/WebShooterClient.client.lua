-- WebShooterClient (assistant, SOP Test v528, Oct 28 2026, task 4e2c3599): Web Shooter's own side of "Web Swing" (WebShooterServer).
-- Sends where his camera looks while he is Web Shooter in a round (the web goes toward the pillar there). His client owns his physics,
-- so the catch (the leap off / the push) and the let-go fling the server computes are applied here. Space while swinging = let go.
-- On his screen: the WEB strain meter over his head while he swings (white -> red; it SNAPS at full), "WEB SNAPPED!", an FOV kick on
-- the catch and the fling, a small shake on the snap. The webs themselves are server Beams everyone sees.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer
local ev = RS:WaitForChild("WebShooterEvent", 30)
if not ev then return end
local function mine() return player:GetAttribute("CurrentKit") == "Web Shooter" and player:GetAttribute("InRound") == true end
local function sendAim()
	local cam = workspace.CurrentCamera
	if cam then pcall(function() ev:FireServer("aim", cam.CFrame.LookVector) end) end
end
local lastSent = 0
task.spawn(function()
	local last
	while true do
		task.wait(0.1)
		if mine() then
			local cam = workspace.CurrentCamera
			local v = cam and cam.CFrame.LookVector
			-- v530: re-sent every 0.3 s even when the camera is still, so the server's aim is never stale when the button is pressed
			if v and (not last or (v - last).Magnitude > 0.02 or os.clock() - (lastSent or 0) > 0.3) then last = v lastSent = os.clock() sendAim() end
		else last = nil end
	end
end)
local swinging = false
UIS.InputBegan:Connect(function(io, gp)
	if not mine() then return end
	if io.KeyCode == Enum.KeyCode.Q or io.KeyCode == Enum.KeyCode.ButtonY or io.UserInputType == Enum.UserInputType.Touch then sendAim() end
	if swinging and not gp and (io.KeyCode == Enum.KeyCode.Space or io.KeyCode == Enum.KeyCode.ButtonA) then pcall(function() ev:FireServer("let") end) end
end)
UIS.JumpRequest:Connect(function() if swinging and mine() then pcall(function() ev:FireServer("let") end) end end) -- v571 (Gritz): phone jump button lets go of the web too
local fovBase, fovUntil = nil, 0 -- v571 (Gritz): remember the real zoom so quick catch/let-go kicks cannot leave the camera stuck wide
local function __sopMotionOff() -- v97x (assistant bug hunt, Nov 10): Settings > Camera Shake off / Reduced Motion = no camera shake or FOV kick here
	local p = game:GetService("Players").LocalPlayer
	return p ~= nil and (p:GetAttribute("ReducedMotion") == true or p:GetAttribute("CameraShake") == false)
end
local function fov(d, t)
	if __sopMotionOff() then return end
	local cam = workspace.CurrentCamera
	if not cam then return end
	if not fovBase or os.clock() > fovUntil then fovBase = cam.FieldOfView end
	fovUntil = os.clock() + 0.1 + t
	local base = fovBase
	TweenService:Create(cam, TweenInfo.new(0.08), { FieldOfView = base + d }):Play()
	task.delay(0.1, function() TweenService:Create(cam, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = base }):Play() end)
end
local function shake(mag, dur)
	if __sopMotionOff() then return end
	local t0 = os.clock()
	local name = "WebShake" .. tostring(t0)
	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 3, function()
		local u = (os.clock() - t0) / dur
		if u >= 1 then RunService:UnbindFromRenderStep(name) return end
		local m = mag * (1 - u) ^ 2
		local cam = workspace.CurrentCamera
		if cam then cam.CFrame = cam.CFrame * CFrame.Angles(math.rad((math.random() - 0.5) * m), math.rad((math.random() - 0.5) * m), 0) end
	end)
end
local function myRoot()
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid")
end
-- ===== the strain meter (over his head, his screen only) =====
local meter, fill, lbl
local function buildMeter()
	local root = myRoot()
	if not root then return end
	if meter and meter.Parent then meter.Adornee = root return end
	meter = Instance.new("BillboardGui") meter.Name = "WebStrainMeter" meter.Size = UDim2.fromOffset(92, 22) meter.StudsOffsetWorldSpace = Vector3.new(0, 4.2, 0)
	meter.AlwaysOnTop = true meter.LightInfluence = 0 meter.ResetOnSpawn = false meter.Enabled = false meter.Adornee = root
	local bg = Instance.new("Frame") bg.Size = UDim2.new(1, 0, 0, 10) bg.Position = UDim2.new(0, 0, 1, -10) bg.BackgroundColor3 = Color3.fromRGB(25, 20, 45) bg.BorderSizePixel = 0 bg.Parent = meter
	local c1 = Instance.new("UICorner") c1.CornerRadius = UDim.new(1, 0) c1.Parent = bg
	local st = Instance.new("UIStroke") st.Color = Color3.fromRGB(255, 255, 255) st.Thickness = 1.5 st.Parent = bg
	fill = Instance.new("Frame") fill.Size = UDim2.new(0, 0, 1, 0) fill.BackgroundColor3 = Color3.fromRGB(255, 255, 255) fill.BorderSizePixel = 0 fill.Parent = bg
	local c2 = Instance.new("UICorner") c2.CornerRadius = UDim.new(1, 0) c2.Parent = fill
	lbl = Instance.new("TextLabel") lbl.Size = UDim2.new(1, 0, 0, 12) lbl.BackgroundTransparency = 1 lbl.Font = Enum.Font.FredokaOne lbl.TextScaled = true
	lbl.Text = "WEB" lbl.TextColor3 = Color3.fromRGB(255, 255, 255) lbl.TextStrokeTransparency = 0.2 lbl.Parent = meter
	meter.Parent = player:WaitForChild("PlayerGui")
end
local function showStrain()
	local v = player:GetAttribute("WebStrain")
	if type(v) ~= "number" then if meter then meter.Enabled = false end return end
	buildMeter()
	if not meter then return end
	meter.Enabled = true
	fill.Size = UDim2.new(math.clamp(v, 0, 1), 0, 1, 0)
	fill.BackgroundColor3 = Color3.fromRGB(255, 255, 255):Lerp(Color3.fromRGB(235, 40, 50), math.clamp((v - 0.45) / 0.55, 0, 1))
	lbl.Text = v >= 0.75 and "WEB STRAINING!" or "WEB"
end
player:GetAttributeChangedSignal("WebStrain"):Connect(showStrain)
player.CharacterAdded:Connect(function() if meter then meter:Destroy() meter = nil end swinging = false end)
local function popup(text, color)
	local pg = player:FindFirstChild("PlayerGui")
	if not pg then return end
	local g = Instance.new("ScreenGui") g.Name = "WebPopup" g.ResetOnSpawn = false g.IgnoreGuiInset = true g.DisplayOrder = 20
	local t = Instance.new("TextLabel") t.AnchorPoint = Vector2.new(0.5, 0.5) t.Position = UDim2.fromScale(0.5, 0.3) t.Size = UDim2.fromScale(0.5, 0.08)
	t.BackgroundTransparency = 1 t.Font = Enum.Font.FredokaOne t.TextScaled = true t.Text = text t.TextColor3 = color t.TextStrokeColor3 = Color3.fromRGB(20, 10, 30) t.TextStrokeTransparency = 0 t.Parent = g
	local sc = Instance.new("UIScale") sc.Scale = 0.4 sc.Parent = t
	g.Parent = pg
	TweenService:Create(sc, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(0.9, function() TweenService:Create(t, TweenInfo.new(0.35), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play() end)
	game:GetService("Debris"):AddItem(g, 1.4)
end
ev.OnClientEvent:Connect(function(what, who, a, b, c)
	if who ~= player then return end
	local root, hum = myRoot()
	if what == "attach" then
		swinging = true
		if root and typeof(b) == "Vector3" then
			if c and hum then pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end) end
			root.AssemblyLinearVelocity = root.AssemblyLinearVelocity + b
		end
		shake(0.4, 0.1) fov(8, 0.5)
	elseif what == "release" then
		swinging = false
		if root and typeof(a) == "Vector3" then
			local v = a
			if typeof(b) == "Vector3" then -- re-aim the arc from where he really is now (the server saw him a moment ago)
				local h = Vector3.new(b.X - root.Position.X, 0, b.Z - root.Position.Z)
				local vh = Vector3.new(a.X, 0, a.Z).Magnitude
				if h.Magnitude > 2 and vh > 1 then
					local tt = h.Magnitude / vh
					local g = workspace.Gravity
					local vy = math.clamp((b.Y - root.Position.Y + 0.5 * g * tt * tt) / tt, 22, 140)
					v = h.Unit * vh + Vector3.new(0, vy, 0)
				end
			end
			root.AssemblyLinearVelocity = v
		end
		if hum then pcall(function() hum:ChangeState(Enum.HumanoidStateType.Freefall) end) end
		fov(12, 0.6)
	elseif what == "snap" then
		swinging = false
		shake(1.4, 0.25)
		popup("WEB SNAPPED!", Color3.fromRGB(255, 90, 90))
	end
end)
