-- SOPArenaLookNov10 (assistant, Nov 10 2026). the owner 8:23 PM Nov 10 (round arena): "the water is way too turquoise + the outer layers
-- don't fit at all like the decorations do not fit with the water and look too forcibly there, put better fog at the ends".
-- LOOKS ONLY, behind ReplicatedStorage.ArenaLookNov10 (BoolValue). false (or missing) = this script does nothing = v1006 look.
--  1) WATER: deeper, less turquoise ocean blue. WaterTerrain (locked, not edited) sets Terrain.WaterColor once at server start;
--     this sets the Terrain water look right AFTER it (it waits for WaterTerrain's SOPSeaHalf attribute). Everything that copies
--     the water colour (the rise sheet, the flood skirt, RoundSystem's ring parts) reads Terrain.WaterColor, so it follows.
--     The rise, its timing, the kill plane and drowning are NOT touched. StarterPlayerScripts.SOPArenaLookNov10Client sets the same
--     values on each screen too (no flash of the place file's turquoise on join).
--  2) EDGE DECOR (Workspace.SOPWaterDecor): the 8 pieces that only make sense under water (clownfish, anchor, chest, coral reef,
--     pearl shell, submarine, octopus, shark) are taken out of the scene (moved to ServerStorage.SOPArenaLookNov10_Removed, not
--     deleted). The 4 that belong on the surface (2 whales, 2 turtles) are smaller, further out and sunk so they read as
--     swimming in the sea, not toys standing on it; they ride the flood up like before (lifted here, see below).
--  3) EDGE FOG (Lighting.SOPEdgeFog, an Atmosphere): colour matched to the new water + sky, a little LESS density on the arena
--     and MORE offset so the far sea and the horizon melt into the sky. No blur, no graphics-quality changes.
-- Old values are kept as attributes on this script (Old_*) and in files/game/ARENA_LOOK_NOV10.md.
-- ROLLBACK: ReplicatedStorage.ArenaLookNov10.Value = false (next server).
-- v2 (assistant, Nov 10 2026 9:30 PM, behind ReplicatedStorage.ArenaLookNov10b, needs ArenaLookNov10 on too). the owner 9:28 PM Nov 10:
-- "water is too damn blue it needs to be a nice colorful blue but not too turquoise ... the decorations are trash cuz legit js can't
-- at all see them too far away and foggy YET I can still see the end portions of the water esp in the opening cutscene".
--  a) WATER: bright, colourful ocean blue 30,124,200 (T .3, R .3), between the old turquoise and v1 navy 16,72,122.
--  b) DECOR: all 12 sea toys (incl. the 2 whales + 2 turtles) go to ServerStorage.SOPArenaLookNov10_Removed (not deleted).
--  c) SEA STACKS: 12 tall rock sea stacks + 1 sea arch made of plain Terrain (Limestone / Sandstone bands, Rock at the waterline) rise
--     out of the sea all around the arena, 440+ studs outside the barriers, tops 100-340 high. They are terrain, so they simply stand
--     there and the flood rises around them (the 4 small ones go under at the very end of a flood; the big ones always show).
--     Built once at server start, right after WaterTerrain + SOPSeaRing have made the sea. No parts, no meshes, no uploads.
--  d) FOG: softer haze (density .30) so the stacks read clearly; colour matched to the sky. The far end of the sea is now hidden by
--     StarterPlayerScripts.SOPArenaHorizonNov10b (a flat water ring from the sea edge out to the horizon), not by thick fog.
-- ROLLBACK v2 only: ReplicatedStorage.ArenaLookNov10b.Value = false (v1011 look). Everything: ArenaLookNov10 = false (v1006 look).
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local ServerStorage = game:GetService("ServerStorage")
local Terrain = Workspace.Terrain

local sw = RS:FindFirstChild("ArenaLookNov10")
if not (sw and sw:IsA("BoolValue") and sw.Value) then
	Workspace:SetAttribute("SOPArenaLookReady", true)
	return
end

local CX, CZ = 200, 0 -- arena centre (same as WaterTerrain)
local sw2 = RS:FindFirstChild("ArenaLookNov10b")
local V2 = (sw2 and sw2:IsA("BoolValue") and sw2.Value) == true
-- LookFixNov10d (assistant, Nov 10 2026 11:30 PM; the owner 11:29 PM: "the decoration barely fit in at all and overall look ugly"): with
-- ReplicatedStorage.LookFixNov10d = true the terrain sea stacks + arch (section 4) are NOT built: a clean open ocean. Their code
-- and numbers stay below (stored, not deleted). The haze goes back to v1011's 2.0 (from 1.6) to soften the far horizon now that
-- no stacks need to read. LookFixNov10d = false -> v1014 exactly.
local sw3 = RS:FindFirstChild("LookFixNov10d")
local LOOKD = (sw3 and sw3:IsA("BoolValue") and sw3.Value) == true

-- 1) water ------------------------------------------------------------------------------------------------------------
local WATER = {
	WaterColor = Color3.fromRGB(16, 72, 122),  -- was 12,120,140 (WaterTerrain) / 10,126,150 (place file): turquoise
	WaterTransparency = 0.2,                   -- was 0.35 (place file 0.27)
	WaterReflectance = 0.25,                   -- was 0.35 (place file 0.4); less pale sky mirrored = deeper blue
}
if V2 then -- v2: bright colourful ocean blue (v1 16,72,122 read as too dark / "too damn blue")
	WATER = { WaterColor = Color3.fromRGB(30, 124, 200), WaterTransparency = 0.3, WaterReflectance = 0.3 }
end
local t0 = os.clock()
while Workspace:GetAttribute("SOPSeaHalf") == nil and os.clock() - t0 < 60 do task.wait(0.1) end
for k, v in pairs(WATER) do
	pcall(function()
		script:SetAttribute("Old_" .. k, Terrain[k])
		Terrain[k] = v
	end)
end

-- 3) fog ----------------------------------------------------------------------------------------------------------------
local FOG = {
	Density = 0.36,                            -- was 0.42 (arena a bit clearer)
	Offset = 0.32,                             -- was 0.10 (far sea + horizon blend into the sky)
	Haze = 2.0,                                -- was 1.8
	Color = Color3.fromRGB(196, 216, 238),     -- was 205,220,232 (a touch bluer, matches the sky)
	Decay = Color3.fromRGB(118, 156, 198),     -- was 150,180,200 (blue, matches the deeper water)
	Glare = 0,                                 -- was 0
}
if V2 then -- v2: the horizon ring hides the sea's end now, so the haze can be lighter and the sea stacks read clearly
	FOG = {
		Density = 0.30,                        -- v1 0.36 (v1006 0.42)
		Offset = 0.28,                         -- v1 0.32 (v1006 0.10)
		Haze = 1.6,                            -- v1 2.0 (v1006 1.8)
		Color = Color3.fromRGB(198, 222, 244), -- v1 196,216,238: the sky's horizon blue
		Decay = Color3.fromRGB(126, 170, 214), -- v1 118,156,198: follows the brighter water
		Glare = 0,
	}
	if LOOKD then FOG.Haze = 2.0 end -- LookFixNov10d: v2 1.6 -> 2.0 (softer far horizon; the arena is near, so it stays crisp)
end
local atmos = Lighting:FindFirstChild("SOPEdgeFog")
if atmos and atmos:IsA("Atmosphere") then
	for k, v in pairs(FOG) do
		pcall(function()
			script:SetAttribute("OldFog_" .. k, atmos[k])
			atmos[k] = v
		end)
	end
end

-- 2) edge decor ---------------------------------------------------------------------------------------------------------
-- SOPWaterDecorRise is a protected Water script and is NOT edited. So the pieces we keep are COPIES in a new folder
-- (Workspace.SOPWaterDecorNov10) that this script lifts with the flood the same way SOPWaterDecorRise does, and ALL 12 originals
-- go to ServerStorage.SOPArenaLookNov10_Removed (SOPWaterDecorRise then only moves pieces nobody can see).
local REMOVE = { PoissonClown = true, Ancre = true, CoffreTresor = true, RecifCorail = true, CoquillagePerle = true,
	SousMarin = true, Pieuvre = true, Requin = true }
local KEEP_SCALE = 0.8       -- of the current size
local KEEP_AXIS = 560        -- distance from the arena centre along the piece's side (was ~505-512); the sea ends at 640
local ABOVE = 0.4            -- share of the (scaled) height that stays above the water line (was all of it)
local SEA_Y = 0
local folder = Workspace:FindFirstChild("SOPWaterDecor")
local pieces = {} -- [copy] = base CFrame at sea level
if folder then
	local bin = ServerStorage:FindFirstChild("SOPArenaLookNov10_Removed")
	if not bin then bin = Instance.new("Folder") bin.Name = "SOPArenaLookNov10_Removed" bin.Parent = ServerStorage end
	local keep = Instance.new("Folder")
	keep.Name = "SOPWaterDecorNov10"
	for _, p in ipairs(folder:GetChildren()) do
		local kind = string.match(p.Name, "^(%a+)")
		if p:IsA("BasePart") and not V2 and not (kind and REMOVE[kind]) then
			pcall(function()
				local c = p:Clone()
				local cf, sz = p.CFrame, p.Size
				local nsz = sz * KEEP_SCALE
				local pos = cf.Position
				local dx, dz = pos.X - CX, pos.Z - CZ
				if math.abs(dx) >= math.abs(dz) then
					dx = (dx >= 0 and 1 or -1) * KEEP_AXIS
				else
					dz = (dz >= 0 and 1 or -1) * KEEP_AXIS
				end
				local y = SEA_Y + nsz.Y * ABOVE - nsz.Y / 2   -- centre height so ABOVE of it shows above the water line
				c.Anchored = true
				c.CanCollide = false
				c.CanTouch = false
				c.CanQuery = false
				c.CastShadow = false
				c.Size = nsz
				c.CFrame = CFrame.new(CX + dx, y, CZ + dz) * (cf - cf.Position)
				c.Parent = keep
				pieces[c] = c.CFrame
			end)
		end
		p.Parent = bin
	end
	keep.Parent = Workspace
end

Workspace:SetAttribute("SOPArenaLookReady", true)

-- 4) v2 sea stacks (terrain) -------------------------------------------------------------------------------------------
-- { x, z, base radius, top height, lean x, lean z, seed }. Every one is 440+ studs outside the barrier walls (355 from the centre).
local STACKS = {
	{ 723, 18, 53, 300, 10.9, 5.1, 11 },
	{ 701, 391, 46, 250, -10.1, -3.7, 12 },
	{ 375, 540, 60, 320, -7.8, 13.5, 13 },
	{ 13, 514, 44, 230, 4.8, -8.3, 14 },
	{ -315, 322, 55, 290, 6.6, 11.4, 15 },
	{ -349, 0, 64, 340, 14.2, 2.5, 16 },
	{ -296, -310, 41, 220, -7.9, 2.9, 17 },
	{ 716, -403, 51, 270, 0.0, 12.0, 18 },
	{ 728, 84, 20, 120, 0, 0, 21 },
	{ 439, 536, 22, 130, 0, 0, 22 },
	{ -351, -77, 24, 110, 0, 0, 23 },
	{ 711, -511, 18, 100, 0, 0, 24 }
}
local ARCH = { -- the sea arch: two legs, then a bridge of rock between their tops
	{ -66, -529, 28, 175, 0, 0, 31 },
	{ -159, -471, 28, 165, 0, 0, 32 }
}
local function H(s, i) local v = math.sin(s * 12.9898 + i * 78.233) * 43758.5453 return v - math.floor(v) end
local function buildStack(st, T, M)
	local x, z, r0, h, lx, lz, seed = st[1], st[2], st[3], st[4], st[5], st[6], st[7]
	local i, y = 0, -20
	local lastr, lastox, lastoz = r0, 0, 0
	while y < h - 6 do
		local t = math.max(y, 0) / h
		i += 1
		local r = r0 * (1 - 0.32 * t) * (0.86 + 0.28 * H(seed, i))
		local ox = lx * t * t + (H(seed, i + 100) - 0.5) * r0 * 0.16
		local oz = lz * t * t + (H(seed, i + 200) - 0.5) * r0 * 0.16
		local band = math.floor((y + 20) / 24)
		local mat = (y < 6) and M.Rock or ((t < 0.8 and H(seed, band + 800) < 0.3) and M.Sandstone or M.Limestone)
		T:FillCylinder(CFrame.new(x + ox, y + 5, z + oz), 12, r, mat)
		if y > 10 and H(seed, i + 300) < 0.3 then
			local an = 2 * math.pi * H(seed, i + 400)
			T:FillBall(Vector3.new(x + ox + math.cos(an) * r * 0.75, y + 4, z + oz + math.sin(an) * r * 0.75), r * 0.42, mat)
		end
		lastr, lastox, lastoz = r, ox, oz
		y += 10
	end
	T:FillBall(Vector3.new(x + lastox, h - 8, z + lastoz), lastr * 0.85, M.Limestone)
	for k = 1, 4 do -- a few boulders at the waterline
		local an = 2 * math.pi * H(seed, k + 500)
		local dd = r0 * (1.0 + 0.3 * H(seed, k + 600))
		T:FillBall(Vector3.new(x + math.cos(an) * dd, 1, z + math.sin(an) * dd), r0 * (0.18 + 0.14 * H(seed, k + 700)), M.Rock)
	end
end
if V2 and not LOOKD then
	task.spawn(function()
		-- after SOPSeaRing has widened the sea (it sets SOPSeaOuterHalf), so nothing ever fills water over the rock
		local t1 = os.clock()
		while Workspace:GetAttribute("SOPSeaOuterHalf") == nil and os.clock() - t1 < 30 do task.wait(0.1) end
		local M = Enum.Material
		local ok, err = pcall(function()
			-- warm sunny cliff colours (terrain had only water before this, so nothing else changes colour)
			Terrain:SetMaterialColor(M.Limestone, Color3.fromRGB(226, 204, 170))
			Terrain:SetMaterialColor(M.Sandstone, Color3.fromRGB(206, 150, 108))
			Terrain:SetMaterialColor(M.Rock, Color3.fromRGB(132, 120, 110))
			for _, st in ipairs(STACKS) do buildStack(st, Terrain, M) end
			for _, st in ipairs(ARCH) do buildStack(st, Terrain, M) end
			local l1, l2 = ARCH[1], ARCH[2]
			for k = 0, 12 do
				local f = k / 12
				local bx = l1[1] + (l2[1] - l1[1]) * f
				local bz = l1[2] + (l2[2] - l1[2]) * f
				local by = (l1[4] + (l2[4] - l1[4]) * f) - 14 + math.sin(math.pi * f) * 32
				Terrain:FillBall(Vector3.new(bx, by, bz), 21 - 3 * math.sin(math.pi * f), (k % 4 == 0) and M.Sandstone or M.Limestone)
			end
		end)
		if not ok then warn("[SOPArenaLookNov10] sea stacks: " .. tostring(err)) end
		Workspace:SetAttribute("SOPSeaStacksNov10b", ok)
	end)
end

-- lift the kept pieces with the sudden-death flood (reads RoundSystem's RisingWaterRing parts, like SOPWaterDecorRise / WaterTerrain)
if next(pieces) then
	local TweenService = game:GetService("TweenService")
	local rings, pending, lastLift = {}, false, 0
	local function apply()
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
		local lift = 0
		if top then lift = math.max(0, math.floor(top / 4 + 0.5) * 4 - SEA_Y) end
		if lift == lastLift then return end
		local dur = (lift > lastLift) and 0.9 or 1.5
		lastLift = lift
		for p, base in pairs(pieces) do
			if p.Parent then
				pcall(function()
					TweenService:Create(p, TweenInfo.new(dur, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { CFrame = base + Vector3.new(0, lift, 0) }):Play()
				end)
			end
		end
	end
	local function queue() if not pending then pending = true task.defer(apply) end end
	local function hookRing(p)
		if rings[p] or not p:IsA("BasePart") or p.Name ~= "RisingWaterRing" then return end
		rings[p] = true
		p:GetPropertyChangedSignal("CFrame"):Connect(queue)
		p:GetPropertyChangedSignal("Size"):Connect(queue)
		p.AncestryChanged:Connect(queue)
		queue()
	end
	local function watch(holder)
		for _, c in ipairs(holder:GetChildren()) do hookRing(c) end
		holder.ChildAdded:Connect(hookRing)
	end
	pcall(watch, Workspace)
	local arena = Workspace:FindFirstChild("Arena") or Workspace:WaitForChild("Arena", 30)
	if arena then pcall(watch, arena) end
	-- safety net, same as SOPWaterDecorRise: re-read every 2 s (4 parts)
	task.spawn(function()
		while true do
			task.wait(2)
			queue()
		end
	end)
end

