-- ItemPickupEffects: the little burst when a round item lands in your bag ("ItemReceived").
-- Nov 8 (assistant, job B; items now come every 5 s): reworked. Was a new lime-green neon ball made per pickup that just grew.
-- Now a POOLED pair (made once, reused, parked out of sight): a soft warm-white glow and a thin gold ring that sweeps up
-- around you, about 0.45 s, so you can tell an item arrived without it covering the game. Nothing is created per pickup.
local player = game.Players.LocalPlayer
if not player then return end
local TweenService = game:GetService("TweenService")
local RS = game:GetService("ReplicatedStorage")

local PARK = CFrame.new(0, -5000, 0)
local function mkPart(name, shape, color)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Shape = shape
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = 1
	p.Size = Vector3.new(1, 1, 1)
	p.CFrame = PARK
	return p
end
-- this script runs again on every respawn (StarterGui): drop the previous run's pool first
for _, where in ipairs({ workspace.CurrentCamera, workspace }) do
	local old = where and where:FindFirstChild("SOPPickupFX")
	if old then old:Destroy() end
end
local folder = Instance.new("Folder")
folder.Name = "SOPPickupFX"
local glow = mkPart("Glow", Enum.PartType.Ball, Color3.fromRGB(255, 244, 214))
glow.Parent = folder
local ring = mkPart("Ring", Enum.PartType.Cylinder, Color3.fromRGB(255, 200, 70))
ring.Parent = folder
folder.Parent = workspace.CurrentCamera or workspace -- local only, never replicated

local tok = 0
local function burst(root)
	tok += 1
	local my = tok
	local pos = root.Position
	-- glow: from 1.5 to 5 studs, fading out
	glow.Size = Vector3.new(1.5, 1.5, 1.5)
	glow.CFrame = CFrame.new(pos)
	glow.Transparency = 0.45
	TweenService:Create(glow, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(5, 5, 5), Transparency = 1,
	}):Play()
	-- ring: a flat gold hoop at the feet that widens and rises to the chest
	local flat = CFrame.Angles(0, 0, math.rad(90))
	ring.Size = Vector3.new(0.15, 2.5, 2.5)
	ring.CFrame = CFrame.new(pos - Vector3.new(0, 2.6, 0)) * flat
	ring.Transparency = 0.2
	TweenService:Create(ring, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.05, 6.5, 6.5), CFrame = CFrame.new(pos + Vector3.new(0, 0.6, 0)) * flat, Transparency = 1,
	}):Play()
	task.delay(0.5, function()
		if tok == my then glow.CFrame = PARK ring.CFrame = PARK end
	end)
end

-- Listen for item received events
local event = RS:WaitForChild("RoundUIEvent", 10) -- v311: was FindFirstChild once (a slow join = no pickup burst all session)
if event then
	event.OnClientEvent:Connect(function(action, text)
		if action == "ItemReceived" then
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if root then pcall(burst, root) end
		end
	end)
end
