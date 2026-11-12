-- SOPFloodSkirt (assistant, Nov 9 2026). the owner 7:31 PM Nov 8: "the items location, I can see a split in the water surface bro it
-- looks so fucking ugly". VISUAL ONLY, this client only.
-- While the sudden-death water rises, the flood (terrain water + the smooth SOPRiseSurface sheet) only reaches 360 studs from the
-- centre (just past the barriers); past that the sea stays at y 0, so from the pillars the bright flood surface ended in a hard,
-- straight edge against the darker sea behind it, right behind the centre item pillar: that was the split.
-- This lays ONE thin ring of the SAME surface (same material, colour, transparency and height as SOPRiseSurface, read every
-- frame) from 360 out to 640 studs, so the flood reads as one continuous surface out into the fog. It is hidden whenever the rise
-- sheet is hidden (normal sea level). 4 anchored parts, no collision / touch / query / shadow, moved once per frame.
-- Nothing here touches terrain, RoundSystem, the KillPlane, drowning, the rise timing or any Water* script; it only READS the
-- rise sheet that WaterRiseSurface draws. ROLLBACK: delete this LocalScript.
local RunService = game:GetService("RunService")

local CX, CZ = 200, 0
local IN_HALF, OUT_HALF = 360, 640 -- inner = WaterRiseSurface's 720 x 720 sheet edge; outer = the widened sea (SOPSeaRing)
local W = OUT_HALF - IN_HALF
local MID = IN_HALF + W / 2
local SPECS = { -- offset x, offset z, size x, size z
	{ 0, MID, OUT_HALF * 2, W },
	{ 0, -MID, OUT_HALF * 2, W },
	{ MID, 0, W, IN_HALF * 2 },
	{ -MID, 0, W, IN_HALF * 2 },
}

local old = workspace:FindFirstChild("SOPFloodSkirt")
if old then old:Destroy() end
local folder = Instance.new("Folder")
folder.Name = "SOPFloodSkirt"
folder.Parent = workspace
local parts = {}
for i, s in ipairs(SPECS) do
	local p = Instance.new("Part")
	p.Name = "Skirt" .. i
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Massless = true
	p.Locked = true
	p.Material = Enum.Material.Glass
	p.Reflectance = 0.2
	p.Transparency = 1
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = Vector3.new(s[3], 0.2, s[4])
	p.CFrame = CFrame.new(CX + s[1], -20, CZ + s[2])
	p.Parent = folder
	parts[i] = p
end

local sheet, nextLook, shown = nil, 0, false
RunService.RenderStepped:Connect(function()
	local now = os.clock()
	if (not sheet or not sheet.Parent) and now >= nextLook then
		sheet = workspace:FindFirstChild("SOPRiseSurface") or workspace.Terrain:FindFirstChild("SOPRiseSurface")
		nextLook = now + 1
	end
	local on = sheet ~= nil and sheet.Parent ~= nil and sheet.Transparency < 1
	if not on then
		if shown then
			shown = false
			for _, p in ipairs(parts) do p.Transparency = 1 p.CFrame = CFrame.new(p.Position.X, -20, p.Position.Z) end
		end
		return
	end
	local y = sheet.Position.Y
	for i, p in ipairs(parts) do
		if not shown then
			p.Material = sheet.Material
			p.Color = sheet.Color
			p.Reflectance = sheet.Reflectance
			p.Transparency = sheet.Transparency
		end
		local s = SPECS[i]
		p.CFrame = CFrame.new(CX + s[1], y, CZ + s[2])
	end
	shown = true
end)
