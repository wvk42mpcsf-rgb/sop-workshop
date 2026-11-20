-- SOPArenaHorizonNov10b (assistant, Nov 10 2026, v2). the owner 9:28 PM Nov 10: "I can still see the end portions of the water esp in the
-- opening cutscene of the game". CLIENT ONLY, LOOKS ONLY.
-- The real (terrain) sea stops 640 studs from the arena centre (SOPSeaRing). From high cameras (the round-start swoop starts ~300 up,
-- the lobby is ~480 up) you could see where it stopped. This lays a flat sea from that edge out to 6,784 studs, far into the haze,
-- so there is no end of the water from any camera: a see-through glassy surface (the same recipe as the flood sheet WaterRiseSurface
-- and SOPFloodSkirt use) over an opaque deep-water floor 6 studs under it. Colours are read from Terrain.WaterColor.
-- During the sudden-death flood the surface rides up with SOPFloodSkirt (same height and look), so the flood reaches the horizon too.
-- 96 anchored parts in workspace.SOPArenaHorizonNov10b on this screen only (2 layers x 4 slabs x 12 tiles; ~1,150 triangles):
-- no collision / touch / query / shadow, no terrain, no remotes, nothing replicates. Moved only while the flood height changes.
-- Off unless ReplicatedStorage.ArenaLookNov10 AND ArenaLookNov10b are true. ROLLBACK: ArenaLookNov10b = false.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local sw = RS:WaitForChild("ArenaLookNov10", 15)
if not (sw and sw:IsA("BoolValue") and sw.Value) then return end
local sw2 = RS:WaitForChild("ArenaLookNov10b", 15)
if not (sw2 and sw2:IsA("BoolValue") and sw2.Value) then return end

-- LookFixNov10d (assistant, Nov 10 2026 11:30 PM; the owner 11:29 PM: "you see where it fucking gaps off"): this flat part sea did not
-- look like the terrain water next to it (flatter, a different blue), and it started only 640 studs out, so from a pillar you could
-- see the line where the real sea stopped and this one began. With ReplicatedStorage.LookFixNov10d = true the REAL terrain water
-- goes on to 2,048 studs from the centre (SOPLookFixNov10d), and at normal sea level this part sea only starts THERE (2,048 ->
-- 6,784), 1,900+ studs from any player, deep in the haze, so it only fills the very far horizon (no bare sky under the horizon).
-- The 640 -> 2,048 ring of it is hidden at sea level and only shows during the sudden-death flood, riding up with SOPFloodSkirt
-- in the flood's own look (so the risen water still reaches the horizon), exactly like before. false -> v1014 exactly.
local lfd = RS:FindFirstChild("LookFixNov10d")
local LOOKD = lfd ~= nil and lfd:IsA("BoolValue") and lfd.Value == true
local NEAR_FAR = 2048 -- LookFixNov10d: where the terrain sea ends now
local CX, CZ = 200, 0
local IN, OUT = 640, 640 + 2048 * 3 -- inner = the terrain sea's edge (SOPSeaRing); outer = deep in the haze
local TILE = 2048
local SURF_Y, DEEP_Y = -0.05, -6
local SURF_T, SURF_R = 0.3, 0.25
local SLABS = { -- x0, x1, z0, z1 (offsets from the centre): a pinwheel around the terrain sea
	{ -IN, OUT, IN, OUT },
	{ IN, OUT, -OUT, IN },
	{ -OUT, IN, -OUT, -IN },
	{ -OUT, -IN, -IN, OUT },
}
local old = workspace:FindFirstChild("SOPArenaHorizonNov10b")
if old then old:Destroy() end
local folder = Instance.new("Folder")
folder.Name = "SOPArenaHorizonNov10b"
local surf, deep, surfXZ = {}, {}, {}
local nearRing = {} -- [part] = true: LookFixNov10d inner ring (640 -> 2,048), shown only during the flood
local function mk(name, sx, sz, x, y, z)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Massless = true
	p.Locked = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = Vector3.new(sx, 0.2, sz)
	p.CFrame = CFrame.new(x, y, z)
	p.Parent = folder
	return p
end
local function slabsFor(I, O)
	return { { -I, O, I, O }, { I, O, -O, I }, { -O, I, -O, -I }, { -O, -I, -I, O } }
end
local SETS = { { SLABS, false } }
if LOOKD then SETS = { { slabsFor(IN, NEAR_FAR), true }, { slabsFor(NEAR_FAR, OUT), false } } end
for _, set in ipairs(SETS) do
local isNear = set[2]
for _, s in ipairs(set[1]) do
	local w, d = s[2] - s[1], s[4] - s[3]
	local nx, nz = math.ceil(w / TILE), math.ceil(d / TILE)
	local tw, td = w / nx, d / nz
	for i = 0, nx - 1 do
		for j = 0, nz - 1 do
			local x = CX + s[1] + tw * (i + 0.5)
			local z = CZ + s[3] + td * (j + 0.5)
			local a = mk("Surface", tw, td, x, SURF_Y, z)
			a.Material = Enum.Material.Glass
			a.Transparency = SURF_T
			a.Reflectance = SURF_R
			table.insert(surf, a)
			table.insert(surfXZ, Vector2.new(x, z))
			local b = mk("Deep", tw, td, x, DEEP_Y, z)
			b.Material = Enum.Material.SmoothPlastic
			b.Reflectance = 0
			table.insert(deep, b)
			if isNear then nearRing[a] = true nearRing[b] = true end
		end
	end
end
end
local function seaLook()
	local c = workspace.Terrain.WaterColor
	for _, p in ipairs(surf) do
		p.Material = Enum.Material.Glass
		p.Color = c:Lerp(Color3.new(1, 1, 1), 0.06) -- same tint the flood sheet uses
		p.Transparency = nearRing[p] and 1 or SURF_T -- LookFixNov10d: the inner ring hides at sea level (terrain sea there)
		p.Reflectance = LOOKD and 0.3 or SURF_R -- LookFixNov10d: the terrain sea's own reflectance (.3)
	end
	for _, p in ipairs(deep) do p.Color = c p.Transparency = nearRing[p] and 1 or 0 end
end
seaLook()
folder.Parent = workspace
workspace.Terrain:GetPropertyChangedSignal("WaterColor"):Connect(seaLook)

-- ride the flood: copy SOPFloodSkirt's height and look while it shows
local skirt, nextLook, curY, flooded = nil, 0, SURF_Y, false
local cfs = table.create(#surf)
local function moveTo(y)
	if y == curY then return end
	curY = y
	for i, v in ipairs(surfXZ) do cfs[i] = CFrame.new(v.X, y, v.Y) end
	pcall(function() workspace:BulkMoveTo(surf, cfs, Enum.BulkMoveMode.FireCFrameChanged) end)
end
RunService.RenderStepped:Connect(function()
	local now = os.clock()
	if (not skirt or not skirt.Parent) and now >= nextLook then
		local f = workspace:FindFirstChild("SOPFloodSkirt")
		skirt = f and f:FindFirstChild("Skirt1")
		nextLook = now + 1
	end
	local on = skirt ~= nil and skirt.Parent ~= nil and skirt.Transparency < 1
	if on then
		if not flooded then
			flooded = true
			for _, p in ipairs(surf) do
				p.Material = skirt.Material
				p.Color = skirt.Color
				p.Transparency = skirt.Transparency
				p.Reflectance = skirt.Reflectance
			end
		end
		moveTo(skirt.Position.Y)
	elseif flooded then
		flooded = false
		seaLook()
		moveTo(SURF_Y)
	end
end)
