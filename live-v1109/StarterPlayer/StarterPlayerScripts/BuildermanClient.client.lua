-- BuildermanClient (assistant, SOP Test, Oct 23 2026): Builderman's own side of "Bridge Builder" (BuildermanServer): sends where his camera
-- looks while he is Builderman in a round (the bridge goes to the pillar he's looking at). Looks only.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local ev = RS:WaitForChild("BuildermanEvent", 30)
if not ev then return end
local function mine() return player:GetAttribute("CurrentKit") == "Builderman" and player:GetAttribute("InRound") == true end
local function sendAim() local cam = workspace.CurrentCamera if cam then pcall(function() ev:FireServer("aim", cam.CFrame.LookVector) end) end end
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

-- task 1bcaddee: a small camera kick on his own hammer blows
local function __sopMotionOff() -- v97x (assistant bug hunt, Nov 10): Settings > Camera Shake off / Reduced Motion = no camera shake or FOV kick here
	local p = game:GetService("Players").LocalPlayer
	return p ~= nil and (p:GetAttribute("ReducedMotion") == true or p:GetAttribute("CameraShake") == false)
end
local function shake(mag, dur)
	if __sopMotionOff() then return end
	local t0 = os.clock()
	local name = "BuildShake" .. tostring(t0)
	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 3, function()
		local u = (os.clock() - t0) / dur
		if u >= 1 then RunService:UnbindFromRenderStep(name) return end
		local m = mag * (1 - u) ^ 2
		local cam = workspace.CurrentCamera
		if cam then cam.CFrame = cam.CFrame * CFrame.Angles(math.rad((math.random() - 0.5) * m), math.rad((math.random() - 0.5) * m), 0) end
	end)
end
ev.OnClientEvent:Connect(function(what, who)
	if what == "build" and who == player then
		shake(0.9, 0.15)
		task.delay(0.24, function() shake(0.9, 0.15) end)
	end
end)
