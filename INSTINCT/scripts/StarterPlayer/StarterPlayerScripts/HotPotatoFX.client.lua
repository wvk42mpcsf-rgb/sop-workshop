-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterPlayer.StarterPlayerScripts.HotPotatoFX (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- HotPotatoFX (task 1bcaddee, Oct 23 2026, VFX pass): the Hot Potato blast's screen shake + orange flash for players close by.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local ev = RS:WaitForChild("HotPotatoFX", 30)
if not ev then return end
local function shake(mag, dur)
	local t0 = os.clock()
	local name = "HPBoomShake" .. tostring(t0)
	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 2, function()
		local u = (os.clock() - t0) / dur
		if u >= 1 then RunService:UnbindFromRenderStep(name) return end
		local m = mag * (1 - u) ^ 2
		local cam = workspace.CurrentCamera
		if cam then cam.CFrame = cam.CFrame * CFrame.Angles(math.rad((math.random() - 0.5) * m), math.rad((math.random() - 0.5) * m), math.rad((math.random() - 0.5) * m * 0.5)) end
	end)
end
ev.OnClientEvent:Connect(function(what, pos)
	if what ~= "boom" or typeof(pos) ~= "Vector3" then return end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local cam = workspace.CurrentCamera
	local d = root and (root.Position - pos).Magnitude or (cam and (cam.CFrame.Position - pos).Magnitude) or 999
	if d > 70 then return end
	local k = math.clamp(1 - d / 70, 0.15, 1)
	shake(3.2 * k, 0.45)
	if d < 30 then
		local cc = Instance.new("ColorCorrectionEffect") cc.Name = "HPBoomFlash" cc.TintColor = Color3.fromRGB(255, 200, 150) cc.Brightness = 0.25 * k cc.Parent = Lighting
		TweenService:Create(cc, TweenInfo.new(0.35), { Brightness = 0, TintColor = Color3.new(1, 1, 1) }):Play()
		task.delay(0.4, function() cc:Destroy() end)
	end
end)
