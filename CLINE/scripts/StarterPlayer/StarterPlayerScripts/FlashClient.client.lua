-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterPlayer.StarterPlayerScripts.FlashClient (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- FlashClient (Tab, SOP Test): Flash's own side of her blessing (FlashServer).
-- v527 "Lightning Cloak": no aim any more (the old Lightning Dash went where the camera looked). On her screen while cloaked: a
-- yellow electric edge, "INVISIBLE" with the seconds left, an FOV punch + shake as the bolt hits. Anyone near the strike gets a
-- white flash + a small shake. Looks only.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local ev = RS:WaitForChild("FlashEvent", 30)
if not ev then return end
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
local function flashScreen(alpha)
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then return end
	local g = Instance.new("ScreenGui") g.Name = "FlashWhite" g.IgnoreGuiInset = true g.ResetOnSpawn = false g.DisplayOrder = 20
	local f = Instance.new("Frame") f.Size = UDim2.fromScale(1, 1) f.BackgroundColor3 = Color3.fromRGB(220, 240, 255) f.BackgroundTransparency = alpha or 0.72 f.BorderSizePixel = 0 f.Parent = g
	g.Parent = pg
	TweenService:Create(f, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
	game:GetService("Debris"):AddItem(g, 0.4)
end
local cloakGui
local function cloakOff()
	if cloakGui then cloakGui:Destroy() cloakGui = nil end
end
local function cloakOn(dur)
	cloakOff()
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then return end
	local g = Instance.new("ScreenGui") g.Name = "FlashCloakView" g.IgnoreGuiInset = true g.ResetOnSpawn = true g.DisplayOrder = 19
	local edge = Instance.new("Frame") edge.Size = UDim2.fromScale(1, 1) edge.BackgroundTransparency = 1 edge.Parent = g
	local st = Instance.new("UIStroke") st.Thickness = 16 st.Color = Color3.fromRGB(255, 220, 0) st.Transparency = 0.5 st.Parent = edge
	local lab = Instance.new("TextLabel") lab.AnchorPoint = Vector2.new(0.5, 0) lab.Position = UDim2.new(0.5, 0, 0, 70) lab.Size = UDim2.fromOffset(240, 34)
	lab.BackgroundTransparency = 1 lab.Font = Enum.Font.FredokaOne lab.TextSize = 26 lab.TextColor3 = Color3.fromRGB(255, 230, 40)
	lab.TextStrokeColor3 = Color3.fromRGB(10, 10, 14) lab.TextStrokeTransparency = 0 lab.Text = "INVISIBLE" lab.Parent = g
	g.Parent = pg
	cloakGui = g
	local t0 = os.clock()
	task.spawn(function()
		while cloakGui == g do
			local left = dur - (os.clock() - t0)
			if left <= 0 then break end
			lab.Text = string.format("INVISIBLE  %d", math.ceil(left))
			st.Transparency = 0.45 + 0.25 * math.abs(math.sin(os.clock() * 7))
			task.wait(0.05)
		end
		if cloakGui == g then cloakOff() end
	end)
end
player.CharacterRemoving:Connect(cloakOff)
ev.OnClientEvent:Connect(function(what, who, a, b)
	if what == "cloak" then
		if who == player then
			fov(14, 0.45) shake(1.1, 0.3) flashScreen(0.7)
			cloakOn(typeof(b) == "number" and b or 5)
		else
			local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if r and typeof(a) == "Vector3" and (r.Position - a).Magnitude < 45 then shake(0.8, 0.25) flashScreen(0.85) end
		end
	elseif what == "uncloak" and who == player then
		cloakOff()
	end
end)
