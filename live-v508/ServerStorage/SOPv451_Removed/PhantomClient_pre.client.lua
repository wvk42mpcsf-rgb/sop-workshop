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
ev.OnClientEvent:Connect(function(what, who, pos, r)
	local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if what == "on" and who == player then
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
