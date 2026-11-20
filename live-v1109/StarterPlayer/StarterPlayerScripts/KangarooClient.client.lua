-- KangarooClient (assistant, SOP Test, Oct 23 2026, task 1bcaddee): Kangaroo's own side of his blessing (KangarooServer): Super Jump since Nov 10.
-- Sends where his camera looks while he is Web Shooter in a round (the web goes to the pillar there); on his screen: an FOV kick
-- when the web yanks him and a small shake when he lands. The webs themselves are server parts everyone sees. Looks only.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer
local ev = RS:WaitForChild("KangarooEvent", 30)
if not ev then return end
-- Nov 10 2026 (task 97204762): with the plain Super Jump on (ReplicatedStorage.KangarooSuperJump) the server needs no aim, so the
-- camera direction is no longer sent (it was up to 8 messages a second while he played). Shake/FOV below are unchanged.
local function superJumpOn() local v = RS:FindFirstChild("KangarooSuperJump") return not (v and v:IsA("BoolValue") and v.Value == false) end
local function mine() return player:GetAttribute("CurrentKit") == "Kangaroo" and player:GetAttribute("InRound") == true and not superJumpOn() end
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
local function __sopMotionOff() -- v97x (assistant bug hunt, Nov 10): Settings > Camera Shake off / Reduced Motion = no camera shake or FOV kick here
	local p = game:GetService("Players").LocalPlayer
	return p ~= nil and (p:GetAttribute("ReducedMotion") == true or p:GetAttribute("CameraShake") == false)
end
local function fov(d, t)
	if __sopMotionOff() then return end
	local cam = workspace.CurrentCamera
	if not cam then return end
	local base = cam.FieldOfView
	TweenService:Create(cam, TweenInfo.new(0.08), { FieldOfView = base + d }):Play()
	task.delay(0.1, function() TweenService:Create(cam, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = base }):Play() end)
end
local function shake(mag, dur)
	if __sopMotionOff() then return end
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
	if what == "superjump" then
		-- Nov 10 (task 97204762, real client R1): his own client owns his body, so the lift is made HERE (0.4 s straight up at a
		-- studs/s; his rig's Animate sees this BodyVelocity and plays the Super Jump flip) and the server is told, so it doesn't push too.
		local c = player.Character
		local root = c and c:FindFirstChild("HumanoidRootPart")
		local vy, t = tonumber(a), tonumber(b)
		if root and vy and t and vy > 0 and vy < 400 and t > 0 and t <= 1 then
			local old = root:FindFirstChild("RooJumpBV") if old then old:Destroy() end
			local bv = Instance.new("BodyVelocity") bv.Name = "RooJumpBV" bv.MaxForce = Vector3.new(0, 1e6, 0) bv.P = 1e4 bv.Velocity = Vector3.new(0, vy, 0)
			bv.Parent = root
			pcall(function() local h = c:FindFirstChildOfClass("Humanoid") if h then h:ChangeState(Enum.HumanoidStateType.Freefall) end end)
			pcall(function() ev:FireServer("jumped") end)
			-- the lift ends early if the jump is cut (death, round end, a Chronos freeze, blessing change, the server says stop)
			local t0 = os.clock()
			local hb
			hb = RunService.Heartbeat:Connect(function()
				local h = c:FindFirstChildOfClass("Humanoid")
				if os.clock() - t0 >= t or not bv.Parent or not c.Parent or (h and h.Health <= 0) or c:GetAttribute("ChronosStasis")
					or player:GetAttribute("InRound") ~= true or player:GetAttribute("RoundFrozen") or player:GetAttribute("CurrentKit") ~= "Kangaroo" then
					hb:Disconnect()
					if bv.Parent then bv:Destroy() end
				end
			end)
		end
		return
	elseif what == "superjumpstop" then
		local c = player.Character
		local root = c and c:FindFirstChild("HumanoidRootPart")
		local bv = root and root:FindFirstChild("RooJumpBV")
		if bv then bv:Destroy() end
		return
	end
	if what == "crouch" then shake(0.4, 0.1) fov(12, 0.8)
	elseif what == "land" then shake(2.2, 0.3) end
end)
