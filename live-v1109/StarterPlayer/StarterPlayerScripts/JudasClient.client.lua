-- JudasClient (assistant, SOP Test, Oct 23 2026): Judas's own side of "Betrayal" (JudasServer).
-- * While he is Judas in a round, sends his aim ray: the mouse on PC, the screen centre on a phone / console (the same rule the old
--   aimed teleport used), so the server can pick the player he's pointing at. The server only uses it to choose among targets.
-- * Feel: a quick dark vignette + FOV punch when he steps through the shadows, a jolt for the victim. Looks only; the button and
--   cooldown stay KitAbilityUI / SOPActionHUD's.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local ev = RS:WaitForChild("JudasEvent", 30)
if not ev then return end

local function padLast()
	local ok, t = pcall(function() return UIS:GetLastInputType() end)
	if ok and t then
		local n = t.Name
		if string.sub(n, 1, 7) == "Gamepad" then return true end
		if n ~= "None" then return false end
	end
	return UIS.GamepadEnabled and not UIS.KeyboardEnabled and not UIS.TouchEnabled
end
local function aimRay()
	local cam = workspace.CurrentCamera
	if not cam then return nil end
	local vs = cam.ViewportSize
	local x, y = vs.X / 2, vs.Y * 0.42
	if UIS.MouseEnabled and not UIS.TouchEnabled and not padLast() then
		local mp = UIS:GetMouseLocation()
		x, y = mp.X, mp.Y
	end
	return cam:ViewportPointToRay(x, y)
end
task.spawn(function()
	local lastD
	while true do
		task.wait(0.1)
		if player:GetAttribute("CurrentKit") == "Judas" and player:GetAttribute("InRound") == true then
			local ok, ray = pcall(aimRay)
			if ok and ray and (not lastD or (ray.Direction.Unit - lastD).Magnitude > 0.01) then
				lastD = ray.Direction.Unit
				pcall(function() ev:FireServer("aim", ray.Origin, ray.Direction.Unit) end)
			end
		else
			lastD = nil
		end
	end
end)
-- the aim is also sent the instant Q / Y / the button is pressed, so a quick flick-and-press still picks the right one
UIS.InputBegan:Connect(function(io, gp)
	if player:GetAttribute("CurrentKit") ~= "Judas" then return end
	if io.KeyCode == Enum.KeyCode.Q or io.KeyCode == Enum.KeyCode.ButtonY or io.UserInputType == Enum.UserInputType.Touch then
		local ok, ray = pcall(aimRay)
		if ok and ray then pcall(function() ev:FireServer("aim", ray.Origin, ray.Direction.Unit) end) end
	end
end)

local function vignette(color, a0, t)
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then return end
	local g = Instance.new("ScreenGui") g.Name = "JudasShade" g.IgnoreGuiInset = true g.ResetOnSpawn = false g.DisplayOrder = 20
	local f = Instance.new("Frame") f.Size = UDim2.fromScale(1, 1) f.BackgroundColor3 = color f.BackgroundTransparency = a0 f.BorderSizePixel = 0 f.Parent = g
	g.Parent = pg
	TweenService:Create(f, TweenInfo.new(t, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 }):Play()
	game:GetService("Debris"):AddItem(g, t + 0.1)
end
local function __sopMotionOff() -- v97x (assistant bug hunt, Nov 10): Settings > Camera Shake off / Reduced Motion = no camera shake or FOV kick here
	local p = game:GetService("Players").LocalPlayer
	return p ~= nil and (p:GetAttribute("ReducedMotion") == true or p:GetAttribute("CameraShake") == false)
end
local function fovPunch(d, t)
	if __sopMotionOff() then return end
	local cam = workspace.CurrentCamera
	if not cam then return end
	local base = cam.FieldOfView
	cam.FieldOfView = base + d
	TweenService:Create(cam, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = base }):Play()
end
local function jolt(mag, dur)
	if __sopMotionOff() then return end
	local t0 = os.clock()
	local name = "JudasJolt" .. tostring(t0)
	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 3, function()
		local u = (os.clock() - t0) / dur
		if u >= 1 then RunService:UnbindFromRenderStep(name) return end
		local m = mag * (1 - u) ^ 2
		local cam = workspace.CurrentCamera
		if cam then cam.CFrame = cam.CFrame * CFrame.Angles(math.rad((math.random() - 0.5) * m), math.rad((math.random() - 0.5) * m), 0) end
	end)
end
ev.OnClientEvent:Connect(function(what, who, pos, target)
	if what == "arrive" and who == player then vignette(Color3.fromRGB(30, 8, 40), 0.25, 0.35) fovPunch(-12, 0.35)
	elseif what == "stab" then
		if who == player then jolt(1.2, 0.2)
		elseif target == player.Character then vignette(Color3.fromRGB(170, 10, 30), 0.45, 0.5) jolt(2.5, 0.35) end
	end
end)
