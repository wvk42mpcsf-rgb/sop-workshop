-- WaterRiseSurface (assistant, SOP Test, Nov 3 2026). the owner 9:01 PM: "Also make the rising water smooth and working".
-- VISUAL ONLY, this client only. Terrain water can only exist in 4-stud voxel layers, so the rising terrain body jumps
-- 4 studs every couple of seconds. This script lays ONE thin water surface over the arena (720 x 720, the same footprint
-- as the terrain rise band, ending at the barriers) that glides smoothly on the server's continuous water line (the
-- KillPlane RoundSystem moves every 0.1 s), so the rising water moves smoothly instead of in steps. The terrain body is
-- always at or just under it (RoundSystem rounds the terrain DOWN to the 4-stud grid).
-- Shown only while the water is above the normal sea; hidden the moment the round clears the water.
-- One anchored part, no collision / touch / query / shadow, moved once per frame: no terrain writes, nothing replicates.
-- Nothing here decides drowning: RoundSystem's drown check, WaterDeath, the KillPlane and the timing are untouched.
local RunService = game:GetService("RunService")

local CX, CZ = 200, 0
local SEA_Y = 0
local SIZE = 720 -- = WaterTerrain's rise band (OUT_HALF 360 x 2); barrier walls are 355 from the centre

local old = workspace:FindFirstChild("SOPRiseSurface")
if old then old:Destroy() end
local sheet = Instance.new("Part")
sheet.Name = "SOPRiseSurface"
sheet.Anchored = true
sheet.CanCollide = false
sheet.CanTouch = false
sheet.CanQuery = false
sheet.CastShadow = false
sheet.Massless = true
sheet.Locked = true
sheet.Material = Enum.Material.Glass
sheet.Reflectance = 0.2
sheet.Transparency = 1
sheet.TopSurface = Enum.SurfaceType.Smooth
sheet.BottomSurface = Enum.SurfaceType.Smooth
sheet.Size = Vector3.new(SIZE, 0.2, SIZE)
sheet.CFrame = CFrame.new(CX, SEA_Y - 20, CZ)
if not pcall(function() sheet.Parent = workspace end) then sheet.Parent = workspace.Terrain end

local SHOW_T = 0.22 -- see-through enough to read as water over the terrain body
local killPlane, nextLook = nil, 0
local smoothY = SEA_Y
local shown = false
local function findKP()
	local arena = workspace:FindFirstChild("Arena")
	local wc = arena and arena:FindFirstChild("WaterController")
	return wc and wc:FindFirstChild("KillPlane")
end
RunService.RenderStepped:Connect(function(dt)
	local now = os.clock()
	if (not killPlane or not killPlane.Parent) and now >= nextLook then killPlane = findKP() nextLook = now + 1 end
	local target = nil
	if killPlane and killPlane.Parent then
		local y = killPlane.Position.Y - 1 -- the server's continuous water line (RoundSystem: KillPlane = surface + 1)
		if y > SEA_Y + 0.5 then target = y end
	end
	if not target then
		if shown then shown = false sheet.Transparency = 1 sheet.CFrame = CFrame.new(CX, SEA_Y - 20, CZ) end
		smoothY = SEA_Y
		return
	end
	if not shown then
		shown = true
		smoothY = math.max(SEA_Y, math.min(smoothY, target))
		pcall(function() sheet.Color = workspace.Terrain.WaterColor:Lerp(Color3.new(1, 1, 1), 0.06) end)
		sheet.Transparency = SHOW_T
	end
	-- glide toward the line the server sets every 0.1 s (no stepping, no overshoot)
	local k = math.min(1, dt * 6)
	smoothY += (target - smoothY) * k
	if math.abs(target - smoothY) < 0.005 then smoothY = target end
	sheet.CFrame = CFrame.new(CX, smoothY - 0.1, CZ)
end)
