-- WaterTerrain (assistant, SOP Test, Nov 3 2026). the owner 8:59 PM: "the water needs to get fixed bro, it's super ugly and the
-- edges of it is blocky while the other part is water, instead I think we should js use default Roblox water since it's
-- less laggy yk? ALSO the end of the barriers, I think we should have add fog or sum to make it so there's as less water
-- as possible so it's less laggy".
-- LOOKS + PERF ONLY. Nothing here decides who drowns: WaterDeath (sea line) and RoundSystem's drown check (KillPlane /
-- water height) read heights, not terrain, and are untouched. RoundSystem (locked) is not edited.
--  1) The sea: the old terrain ocean was ~4,200 x 4,000 studs and hundreds of studs deep (~29.8 M voxels). At server
--     start it is replaced by plain Roblox terrain water only around the arena: 880 x 880 studs (barriers are 710 x 710),
--     80 studs deep, surface at the same y 0. Clear + refill run in the same frame (no yield), so no script can read the
--     terrain in between. Lighting.Atmosphere fades the far edge into the sky.
--  2) The rise: RoundSystem fills real terrain water in the middle 480 x 480 and used 4 flat water-coloured parts
--     (RisingWaterRing) for the rest, which is the blocky edge. Those parts are made invisible here (they stay, so
--     RoundSystem keeps working exactly as before), and this script fills real terrain water in that band out to 720 x 720
--     (just past the barriers) in the SAME 4-stud steps at the SAME moment, read from the ring parts' height. Cleared to
--     sea level when RoundSystem removes them at round end.
local Workspace = game:GetService("Workspace")
local Terrain = Workspace.Terrain

local CX, CZ = 200, 0
local SEA_Y = 0          -- terrain sea surface (RoundSystem / WaterDeath / WaterFX all assume 0)
local SEA_HALF = 440     -- static sea: 880 x 880 around the arena centre (grid aligned)
local SEA_DEPTH = 80     -- studs of water under the surface (the old pre-rise kill plane sits at -58)
local CORE_HALF = 240    -- RoundSystem's RISE_CORE / 2 (it fills this itself)
local OUT_HALF = 360     -- rise band out to here (barrier walls are 355 from the centre)

-- terrain water look (plain Roblox water, matched to the map's teal sea)
pcall(function()
	Terrain.WaterColor = Color3.fromRGB(12, 120, 140)
	Terrain.WaterTransparency = 0.35
	Terrain.WaterReflectance = 0.35
	Terrain.WaterWaveSize = 0.15
	Terrain.WaterWaveSpeed = 10
end)

do -- 1) the sea, once, atomically
	local ok, err = pcall(function()
		Terrain:Clear()
		Terrain:FillBlock(CFrame.new(CX, SEA_Y - SEA_DEPTH / 2, CZ), Vector3.new(SEA_HALF * 2, SEA_DEPTH, SEA_HALF * 2), Enum.Material.Water)
	end)
	if not ok then warn("[WaterTerrain] sea: " .. tostring(err)) end
	Workspace:SetAttribute("SOPSeaHalf", SEA_HALF)
end

-- 2) the rise band
local band = (OUT_HALF - CORE_HALF)          -- 120
local bandMid = CORE_HALF + band / 2          -- 300
local filledTop = SEA_Y
local function fillSlab(y, mat)
	local cf = function(x, z) return CFrame.new(CX + x, y + 2, CZ + z) end
	Terrain:FillBlock(cf(0, bandMid), Vector3.new(OUT_HALF * 2, 4, band), mat)
	Terrain:FillBlock(cf(0, -bandMid), Vector3.new(OUT_HALF * 2, 4, band), mat)
	Terrain:FillBlock(cf(bandMid, 0), Vector3.new(band, 4, CORE_HALF * 2), mat)
	Terrain:FillBlock(cf(-bandMid, 0), Vector3.new(band, 4, CORE_HALF * 2), mat)
end
local function setBandTop(top)
	top = math.max(SEA_Y, math.floor(top / 4 + 0.5) * 4)
	if top > filledTop then
		local y = filledTop
		while y < top do fillSlab(y, Enum.Material.Water) y += 4 end
		filledTop = top
	elseif top < filledTop then
		local h = filledTop - SEA_Y
		local mid = SEA_Y + h / 2
		Terrain:FillBlock(CFrame.new(CX, mid, CZ + bandMid), Vector3.new(OUT_HALF * 2, h, band), Enum.Material.Air)
		Terrain:FillBlock(CFrame.new(CX, mid, CZ - bandMid), Vector3.new(OUT_HALF * 2, h, band), Enum.Material.Air)
		Terrain:FillBlock(CFrame.new(CX + bandMid, mid, CZ), Vector3.new(band, h, CORE_HALF * 2), Enum.Material.Air)
		Terrain:FillBlock(CFrame.new(CX - bandMid, mid, CZ), Vector3.new(band, h, CORE_HALF * 2), Enum.Material.Air)
		filledTop = SEA_Y
		if top > SEA_Y then setBandTop(top) end
	end
end

local rings = {} -- [part] = true
local pending = false
local function refresh()
	pending = false
	local top = nil
	for p in pairs(rings) do
		if p.Parent then
			local t = p.Position.Y + p.Size.Y / 2
			if not top or t > top then top = t end
		else
			rings[p] = nil
		end
	end
	local ok, err = pcall(setBandTop, top or SEA_Y)
	if not ok then warn("[WaterTerrain] rise: " .. tostring(err)) end
end
local function queue() if not pending then pending = true task.defer(refresh) end end
local function hookRing(p)
	if rings[p] or not p:IsA("BasePart") or p.Name ~= "RisingWaterRing" then return end
	rings[p] = true
	p.Transparency = 1 -- the flat part edge is gone; the real terrain water in the band replaces it
	p.Reflectance = 0
	p:GetPropertyChangedSignal("Transparency"):Connect(function() if p.Transparency ~= 1 then p.Transparency = 1 end end)
	p:GetPropertyChangedSignal("CFrame"):Connect(queue)
	p:GetPropertyChangedSignal("Size"):Connect(queue)
	p.AncestryChanged:Connect(queue)
	queue()
end
local function watch(holder)
	for _, c in ipairs(holder:GetChildren()) do hookRing(c) end
	holder.ChildAdded:Connect(hookRing)
end
watch(Workspace)
local arena = Workspace:FindFirstChild("Arena") or Workspace:WaitForChild("Arena", 30)
if arena then watch(arena) end
