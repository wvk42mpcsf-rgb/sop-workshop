-- SwimmerDashClient (assistant, SOP Test, Oct 23 2026): the Swimmer's own side of her "Water Dash" blessing (SwimmerDashServer).
-- * Sends where her camera looks while she is in the water (the dash goes that way; the server only trusts it as a direction).
-- * JUMP in the water (Space / the phone's jump button / controller A) = the dolphin hop out of the sea (WaterDeath holds a Swimmer
--   in its band under the surface, so a normal jump never got her out).
-- * Her own camera: an FOV kick + a small shake on the breach, a settle on landing, a short whoosh in the swirl.
-- Looks/feel only; KitAbilityUI / SOPActionHUD (the button + cooldown) are untouched.
-- v522 (assistant, Oct 27 2026): the dash ends in a real physics LAUNCH straight up (SwimmerDashServer gives her a velocity, simulates the
-- rise and hands her body back to this client above the capitals: "air"). Here: (1) if the hand-off lost the launch speed (her body still slow when it should be rising), put the
-- launch speed back as gravity would have it by now (once; never adds height beyond the server's number); (2) on the way back
-- down into the sea, cap the dive speed at 70 studs/s so she does not punch deep under the swim band. Steering in the air is the
-- normal Roblox air control (nothing here moves her). (3) While she flies her Swimming state is off (a body left in Swimming hovers
-- in the air); it is switched back on when she lands, is back in the sea or dies.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local ev = RS:WaitForChild("SwimmerDashEvent", 30)
if not ev then return end
local cam = workspace.CurrentCamera
print("[SwimmerDash] client v522 ready")

local WATER_Y, WATER_MARGIN = -1, 2
local kp, kpLook = nil, 0
local function waterLine()
	if (kp == nil or kp.Parent == nil) and os.clock() >= kpLook then
		kpLook = os.clock() + 2
		local arena = workspace:FindFirstChild("Arena")
		local wc = arena and arena:FindFirstChild("WaterController")
		kp = wc and wc:FindFirstChild("KillPlane")
	end
	local y = WATER_Y
	if kp and kp.Parent and kp.Position.Y > 0 then y = math.max(y, kp.Position.Y - 1) end
	return y, y > WATER_Y + 0.5
end
local function mine()
	if player:GetAttribute("CurrentKit") ~= "Swimmer" or player:GetAttribute("InRound") ~= true then return nil end
	if player:GetAttribute("Drowning") == true then return nil end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return nil end
	return char, root, hum
end
local function inWater(root)
	local y, risen = waterLine()
	if risen then return root.Position.Y < y + 2.6 end
	return root.Position.Y < WATER_Y + WATER_MARGIN
end
local function aimVec()
	cam = workspace.CurrentCamera or cam
	local lv = cam and cam.CFrame.LookVector or Vector3.new(0, 0, -1)
	return Vector3.new(lv.X, 0, lv.Z)
end

-- the aim: ~8 times a second while she is in the water (and only when it moved), so the press always has a fresh one
local lastSent, lastAt = nil, 0
task.spawn(function()
	while true do
		task.wait(0.12)
		local char, root = mine()
		if char and inWater(root) then
			local a = aimVec()
			if a.Magnitude > 0.05 then
				a = a.Unit
				if lastSent == nil or a:Dot(lastSent) < 0.995 or os.clock() - lastAt > 0.8 then
					lastSent, lastAt = a, os.clock()
					ev:FireServer("aim", a)
				end
			end
		end
	end
end)

-- jump in the water = the hop. Three doors to the same request (one per 0.35 s): JumpRequest, the jump key / gamepad A itself, and the
-- Humanoid's Jump flag (the phone's jump button sets it) — sd431a real client: Space in the sea fired no hop at all
local lastHop = 0
local function tryHop(src)
	local char, root, hum = mine()
	if not char or char:GetAttribute("SwimmerDash") ~= nil then return end
	if (tonumber(player:GetAttribute("WaterMeter")) or 0) <= 0 then return end
	if not inWater(root) then return end
	if os.clock() - lastHop < 0.35 then return end
	lastHop = os.clock()
	local a = aimVec()
	print("[SwimmerDash] hop asked (" .. src .. ") y=" .. string.format("%.1f", root.Position.Y))
	ev:FireServer("hop", a.Magnitude > 0.05 and a.Unit or nil)
end
UIS.JumpRequest:Connect(function() tryHop("jumprequest") end)
UIS.InputBegan:Connect(function(io, gp)
	if io.KeyCode == Enum.KeyCode.Space or io.KeyCode == Enum.KeyCode.ButtonA then
		if gp and UIS:GetFocusedTextBox() ~= nil then return end
		tryHop("key")
	end
end)
local function watchJump(char)
	local hum = char:WaitForChild("Humanoid", 10)
	if not hum then return end
	hum:GetPropertyChangedSignal("Jump"):Connect(function() if hum.Jump then tryHop("jumpflag") end end)
end
if player.Character then task.spawn(watchJump, player.Character) end
player.CharacterAdded:Connect(watchJump)

-- the camera
local baseFov = nil
local fovTween = nil
local function __sopMotionOff() -- v97x (assistant bug hunt, Nov 10): Settings > Camera Shake off / Reduced Motion = no camera shake or FOV kick here
	local p = game:GetService("Players").LocalPlayer
	return p ~= nil and (p:GetAttribute("ReducedMotion") == true or p:GetAttribute("CameraShake") == false)
end
local function kick(add, tIn, tOut)
	if __sopMotionOff() then return end
	cam = workspace.CurrentCamera or cam
	if not cam then return end
	baseFov = baseFov or cam.FieldOfView
	if fovTween then fovTween:Cancel() end
	fovTween = TweenService:Create(cam, TweenInfo.new(tIn, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = math.clamp(baseFov + add, 40, 110) })
	fovTween:Play()
	local my = fovTween
	task.delay(tIn, function()
		if fovTween ~= my then return end
		fovTween = TweenService:Create(cam, TweenInfo.new(tOut, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { FieldOfView = baseFov })
		fovTween:Play()
		local back = fovTween
		task.delay(tOut + 0.05, function() if fovTween == back then baseFov = nil fovTween = nil end end)
	end)
end
local function shake(amp, dur)
	if __sopMotionOff() then return end
	local t0 = os.clock()
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local e = os.clock() - t0
		if e >= dur or not hum.Parent then hum.CameraOffset = Vector3.new() conn:Disconnect() return end
		local k = amp * (1 - e / dur)
		hum.CameraOffset = Vector3.new((math.random() - 0.5) * k, (math.random() - 0.5) * k, 0)
	end)
end
-- v522: the launch watch (see the header)
local PLUNGE = 70
local function watchLaunch(v, st)
	local char, root, hum = mine()
	if not char then return end
	local g = workspace.Gravity > 1 and workspace.Gravity or 196.2
	local t0 = os.clock()
	local function since()
		if st then local ok, n = pcall(function() return workspace:GetServerTimeNow() end) if ok and n then return math.max(0, n - st) end end
		return os.clock() - t0
	end
	local fixed = false
	local maxY, y0 = root.Position.Y, root.Position.Y
	-- the hand-off can leave her client body in the Swimming state from before the dash; Swimming in the air = hovering (seen in
	-- real client sd522a). While she flies: Swimming off + Freefall now; back on when she lands / is back in the sea / dies.
	local s0 = hum:GetState()
	pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Swimming, false) end)
	pcall(function() hum:ChangeState(Enum.HumanoidStateType.Freefall) end)
	print(string.format("[SwimmerDash] launch got: vy=%.0f state was %s, y=%.1f vel.Y=%.1f", v.Y, tostring(s0), root.Position.Y, root.AssemblyLinearVelocity.Y))
	local nextLog = os.clock() + 0.3
	while char.Parent and hum.Health > 0 and char:GetAttribute("SwimmerDash") == "launch" and os.clock() - t0 < 9 do
		local vel = root.AssemblyLinearVelocity
		local e = since()
		local want = v.Y - g * e
		if not fixed and e < 0.6 and want > 25 and vel.Y < want * 0.5 then
			fixed = true
			pcall(function()
				local s = hum:GetState()
				if s == Enum.HumanoidStateType.Swimming or s == Enum.HumanoidStateType.Running or s == Enum.HumanoidStateType.Landed then hum:ChangeState(Enum.HumanoidStateType.Freefall) end
				root.AssemblyLinearVelocity = Vector3.new(vel.X, want, vel.Z)
			end)
			print(string.format("[SwimmerDash] launch speed restored on hand-off: vy %.0f -> %.0f (t=%.2f)", vel.Y, want, e))
		end
		if vel.Y < -PLUNGE and root.Position.Y < waterLine() + 6 then
			root.AssemblyLinearVelocity = Vector3.new(vel.X, -PLUNGE, vel.Z)
		end
		if root.Position.Y > maxY then maxY = root.Position.Y end
		if os.clock() >= nextLog then
			nextLog = os.clock() + 0.5
			print(string.format("[SwimmerDash] air t=%.2f y=%.1f vy=%.1f state=%s", os.clock() - t0, root.Position.Y, vel.Y, tostring(hum:GetState())))
		end
		if root.Position.Y < waterLine() + 2.6 and os.clock() - t0 > 0.4 then break end -- back in the sea
		RunService.Heartbeat:Wait()
	end
	pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Swimming, true) end)
	print(string.format("[SwimmerDash] launch vy=%.0f from y=%.1f apex y=%.1f end y=%.1f t=%.2f", v.Y, y0, maxY, root.Position.Y, os.clock() - t0))
end
ev.OnClientEvent:Connect(function(what, a, b)
	if what ~= "result" then print("[SwimmerDash] fx " .. tostring(what)) end
	if what == "swirl" then
		kick(7, 0.12, math.max(0.2, (tonumber(a) or 0.5)))
	elseif what == "launch" then
		kick(18, 0.15, 1.1)
		shake(0.6, 0.35)
	elseif what == "air" then -- the server hands her body over (above the capitals): her own air control from here
		if typeof(a) == "Vector3" then task.spawn(watchLaunch, a, tonumber(b)) end
	elseif what == "land" then
		kick(-4, 0.08, 0.35)
		shake(0.35, 0.2)
	elseif what == "hop" then
		kick(5, 0.1, 0.4)
	elseif what == "result" then
		print("[SwimmerDash] " .. tostring(a)) -- test log line (dev console only)
	end
end)
player.CharacterAdded:Connect(function()
	if fovTween then fovTween:Cancel() fovTween = nil end
	if baseFov and cam then cam.FieldOfView = baseFov end
	baseFov = nil
end)
