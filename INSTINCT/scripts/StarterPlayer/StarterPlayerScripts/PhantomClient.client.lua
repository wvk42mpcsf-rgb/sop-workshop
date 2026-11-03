-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterPlayer.StarterPlayerScripts.PhantomClient (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- PhantomClient (Tab, SOP Test, Oct 23 2026, task 4bf8c332): looks only for PHANTOM's "Phase Walk" (PhantomServer does everything).
-- His own screen: a soft camera kick when the phase starts. Anyone within 40 studs of the BOO: a short shake and a violet flash.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local ev = RS:WaitForChild("PhantomEvent", 60)
if not ev then return end
local gui = Instance.new("ScreenGui") gui.Name = "PhantomFlash" gui.IgnoreGuiInset = true gui.ResetOnSpawn = false gui.DisplayOrder = 5
local fr = Instance.new("Frame") fr.Size = UDim2.fromScale(1, 1) fr.BackgroundColor3 = Color3.fromRGB(150, 90, 255) fr.BackgroundTransparency = 1 fr.BorderSizePixel = 0 fr.Parent = gui
gui.Parent = player:WaitForChild("PlayerGui")
local shakeUntil, shakeAmp = 0, 0
RunService:BindToRenderStep("SOPPhantomShake", Enum.RenderPriority.Camera.Value + 1, function()
	local t = os.clock()
	if t < shakeUntil then
		local k = (shakeUntil - t) * shakeAmp
		local cam = workspace.CurrentCamera
		cam.CFrame = cam.CFrame * CFrame.Angles(math.rad((math.random() - 0.5) * k), math.rad((math.random() - 0.5) * k), 0)
	end
end)
local function shake(amp, dur) shakeAmp = amp / dur shakeUntil = os.clock() + dur end
-- his own body while phased: everyone else sees nothing (the server hides it), he sees a see-through violet ghost so he can steer
local ghostConn, ghostChar = nil, nil
local function ghostOn(char)
	ghostChar = char
	local function apply(d)
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" and d.Transparency >= 0.99 then d.Transparency = 0.6 end
	end
	task.defer(function()
		if ghostChar ~= char then return end
		for _, d in ipairs(char:GetDescendants()) do apply(d) end
		if ghostConn then ghostConn:Disconnect() end
		ghostConn = char.DescendantAdded:Connect(function(d) task.defer(function() if ghostChar == char and char:GetAttribute("PhantomPhase") then apply(d) end end) end)
	end)
end
local function ghostOff()
	ghostChar = nil
	if ghostConn then ghostConn:Disconnect() ghostConn = nil end
end
ev.OnClientEvent:Connect(function(what, who, pos, r)
	if who == player and what == "on" and player.Character then ghostOn(player.Character) end
	if who == player and what == "off" then ghostOff() end
	local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if what == "on" and who == player then
		task.delay(0.12, function() if player.Character and player.Character:GetAttribute("PhantomPhase") then for _, d in ipairs(player.Character:GetDescendants()) do if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" and d.Transparency >= 0.99 then d.Transparency = 0.6 end end end end)
		shake(1.2, 0.25)
	elseif what == "boo" and typeof(pos) == "Vector3" and me then
		local d = (me.Position - pos).Magnitude
		if d < 40 then
			local k = 1 - d / 40
			shake(1 + 3 * k, 0.35)
			fr.BackgroundTransparency = 1 - 0.35 * k
			TweenService:Create(fr, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
		end
	end
end)
