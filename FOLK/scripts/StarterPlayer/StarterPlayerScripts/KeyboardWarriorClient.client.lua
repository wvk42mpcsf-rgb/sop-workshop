-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterPlayer.StarterPlayerScripts.KeyboardWarriorClient (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- WebShooterClient (Tab, SOP Test, Oct 23 2026, task 1bcaddee): Keyboard Warrior's own side of "CAPS LOCK" (KeyboardWarriorServer).
-- Sends where his camera looks while he is Keyboard Warrior in a round (the CAPS LOCK key flies that way); on his screen: a camera
-- kick on the slam and a small FOV punch when the key fires. Looks only.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer
local ev = RS:WaitForChild("KeyboardWarriorEvent", 30)
if not ev then return end
local function mine() return player:GetAttribute("CurrentKit") == "Keyboard Warrior" and player:GetAttribute("InRound") == true end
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
ev.OnClientEvent:Connect(function(what, who, a, b)
	if who ~= player then return end
	if what == "slam" then shake(1.1, 0.18)
	elseif what == "fire" then fov(8, 0.35) end
end)
