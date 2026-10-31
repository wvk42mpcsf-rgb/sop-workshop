-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterPlayer.StarterPlayerScripts.WaterSurfaceFX (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- SOP Test v313 (Tab, Oct 18 2026, overnight): CALMER WATER. the owner: "improve the water, it's too much rn". The surface was a
-- bright neon-cyan sheet crawling with two caustic webs and white foam flecks, plus a ring rolling off every pillar every 3 s.
-- Now: softer, deeper teal tint, the caustic light and foam much fainter and drifting slower, rings gentler and less often.
-- Still reads as open sea / rising flood water. Visual only (no gameplay, no rise, no drown change).
-- SOP WaterSurfaceFX (Tab, water lab, Oct 15 2026). VISUAL ONLY, this client only.
-- the owner: "the water is horrible". His TikTok reference: a bright turquoise sea whose surface is alive with
-- light caustics (a cell web of light, two layers drifting opposite ways), soft lighter patches and drifting foam.
-- Roblox terrain water can't draw that, so this script lays a thin, see-through, NON-colliding sheet on the water
-- surface carrying 4 scrolling textures, and rolls soft ripple rings out from every pillar.
-- It only READS where the water is (the server's KillPlane during the rise, like WaterFX). It never touches
-- terrain, RoundSystem, WaterDeath, WaterImmune, the KillPlane, the timer or any gameplay.
-- Everything lives in workspace.SOPWaterSurface: Anchored, CanCollide/CanTouch/CanQuery false, CastShadow false.
-- Settings: LowDetailMode or DisableVisualEffects -> one static caustic layer only, no rings.
--           ReducedMotion -> textures and rings stop moving (static surface).
--           ParticleQuality "Low" -> half the pillar rings.
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local player = Players.LocalPlayer

local TEX_CAUSTIC = "rbxassetid://118842735652439" -- tileable light-caustic web, wobbly like real pool light (white on alpha)
local TEX_FOAM = "rbxassetid://74991856074139"    -- tileable scattered foam flecks (whitecaps)
local TEX_MOTTLE = "rbxassetid://126865455463603" -- tileable large soft blotches
local IMG_RIPPLE = "rbxassetid://108341852418180" -- v228 soft ripple ring (already in the game)

local SEA_Y = 0
local MAX_Y = 195
local HIDE_Y = 160
local CX, CZ = 200, 0
local SHEET_SEA = 2048   -- at sea level the surface reaches far out to sea
local SHEET_RISE = 724   -- while risen it matches the rising water's 724 x 724 footprint
local LIFT = 0.22        -- studs above the water line

local old = workspace:FindFirstChild("SOPWaterSurface")
if old then old:Destroy() end
local folder = Instance.new("Folder")
folder.Name = "SOPWaterSurface"
if not pcall(function() folder.Parent = workspace end) then folder.Parent = workspace.Terrain end

local function vpart(name, size, cf)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Locked = true
	p.Transparency = 1
	p.Material = Enum.Material.SmoothPlastic
	p.Size = size
	p.CFrame = cf
	p.Parent = folder
	return p
end

---------------------------------------------------------------- settings
local function attr(n) return player and player:GetAttribute(n) end
local function lowDetail() return attr("LowDetailMode") == true or attr("DisableVisualEffects") == true end
local function reducedMotion() return attr("ReducedMotion") == true end
local function particlesLow() return attr("ParticleQuality") == "Low" end

---------------------------------------------------------------- where the water is (read only, same rule as WaterFX)
local rising, pct = false, 0
local killPlane, nextLook = nil, 0
local function findKillPlane()
	local arena = workspace:FindFirstChild("Arena")
	local wc = arena and arena:FindFirstChild("WaterController")
	return wc and wc:FindFirstChild("KillPlane")
end
local function rawSurface()
	local now = os.clock()
	if (not killPlane or not killPlane.Parent) and now >= nextLook then killPlane = findKillPlane() nextLook = now + 2 end
	if killPlane and killPlane.Parent and killPlane.CFrame.Position.Y > -40 then
		return math.max(SEA_Y, killPlane.CFrame.Position.Y - 1)
	elseif rising then
		return math.max(SEA_Y, MAX_Y * math.clamp(pct / 100, 0, 1))
	end
	return SEA_Y
end
local function terrainTop() return math.max(SEA_Y, math.floor(rawSurface() / 4) * 4) end
-- (v498, Oct-24 C5: a fallback that looked for ReplicatedStorage.RoundValues / GameValues stood here; neither exists, so it never ran)

---------------------------------------------------------------- the surface sheet
local sheet = vpart("Surface", Vector3.new(SHEET_SEA, 0.2, SHEET_SEA), CFrame.new(CX, SEA_Y + LIFT, CZ))
-- layer spec: image, tint, transparency, studs per tile, drift (studs/s, U and V)
local LAYERS = {
	-- v313 calmer: (v312 values) Mottle 40,214,206 tr .5 | CausticA tr .42 drift 1.6/.9 | CausticB tr .62 | Foam tr .5
	{ name = "Mottle", tex = TEX_MOTTLE, color = Color3.fromRGB(46, 160, 172), tr = 0.74, tile = 260, du = 0.5, dv = 0.28, low = false },
	{ name = "CausticA", tex = TEX_CAUSTIC, color = Color3.fromRGB(214, 244, 242), tr = 0.74, tile = 52, du = 0.8, dv = 0.45, low = true },
	{ name = "CausticB", tex = TEX_CAUSTIC, color = Color3.fromRGB(200, 236, 236), tr = 0.88, tile = 74, du = -0.55, dv = 0.7, low = false },
	{ name = "Foam", tex = TEX_FOAM, color = Color3.fromRGB(240, 250, 250), tr = 0.84, tile = 240, du = 0.3, dv = -0.2, low = false },
}
local layers = {}
for i, L in ipairs(LAYERS) do
	local t = Instance.new("Texture")
	t.Name = L.name
	t.Texture = L.tex
	t.Face = Enum.NormalId.Top
	t.Color3 = L.color
	t.Transparency = L.tr
	t.StudsPerTileU = L.tile
	t.StudsPerTileV = L.tile
	t.ZIndex = i
	t.Parent = sheet
	layers[i] = { tex = t, spec = L, u = math.random() * L.tile, v = math.random() * L.tile }
end

---------------------------------------------------------------- pillar ripple rings (pooled: one ring part per pillar, reused forever)
local pillars = {} -- [shaft] = { x, z, r, ring, decal, phase }
local function addPillar(shaft, idx)
	local pos = shaft.CFrame.Position
	local r = math.max(shaft.Size.X, shaft.Size.Z) / 2
	local ring = vpart("Ripple", Vector3.new(r * 2, 0.05, r * 2), CFrame.new(pos.X, SEA_Y + LIFT + 0.03, pos.Z))
	local d = Instance.new("Decal")
	d.Texture = IMG_RIPPLE
	d.Face = Enum.NormalId.Top
	d.Color3 = Color3.fromRGB(240, 255, 253)
	d.Transparency = 1
	d.Parent = ring
	pillars[shaft] = { x = pos.X, z = pos.Z, r = r, ring = ring, decal = d, phase = (idx * 0.37) % 1, odd = idx % 2 == 1 }
end
local function scanPillars()
	local arena = workspace:FindFirstChild("Arena")
	if arena then
		local i = 0
		for _, m in arena:GetChildren() do
			if m:IsA("Model") then
				i += 1
				local shaft = m:FindFirstChild("shaft_geom", true)
				if shaft and shaft:IsA("BasePart") and not pillars[shaft] then pcall(addPillar, shaft, i) end
			end
		end
	end
	for shaft, p in pairs(pillars) do
		if not shaft.Parent then
			pcall(function() p.ring:Destroy() end)
			pillars[shaft] = nil
		end
	end
end

---------------------------------------------------------------- per frame (30 Hz, all in one pcall)
local RING_PERIOD = 4.6 -- v313 calmer (v312 3.2)
local acc, scanAcc, curY, curSize = 0, 99, SEA_Y, SHEET_SEA
local function frame(dt)
	acc += dt scanAcc += dt
	if scanAcc > 3 then scanAcc = 0 scanPillars() end
	if acc < 1 / 30 then return end
	local step = math.min(acc, 0.25) acc = 0
	local low, still, fewer = lowDetail(), reducedMotion(), particlesLow()
	local target = terrainTop()
	curY = curY + (target - curY) * math.min(1, step * 5)
	if math.abs(target - curY) < 0.01 then curY = target end
	local t = os.clock()
	-- v274 (bug sweep): Low Detail / Visual Effects Off promise ONE STATIC layer (header + water HANDOFF); the kept layer
	-- kept scrolling and the sheet kept bobbing every frame. Low now holds the surface still, like Reduced Motion.
	local swell = (still or low) and 0 or (0.06 * math.sin(t * 0.7) + 0.03 * math.sin(t * 1.5 + 1)) -- v313 gentler (v312 .08/.04)
	local size = (curY > SEA_Y + 1) and SHEET_RISE or SHEET_SEA
	if size ~= curSize then curSize = size sheet.Size = Vector3.new(size, 0.2, size) end
	sheet.CFrame = CFrame.new(CX, curY + LIFT + swell, CZ)
	for _, l in ipairs(layers) do
		local L = l.spec
		local show = (not low) or L.low
		l.tex.Transparency = show and L.tr or 1
		if show and not still and not low then
			l.u = (l.u + L.du * step) % L.tile
			l.v = (l.v + L.dv * step) % L.tile
			l.tex.OffsetStudsU = l.u
			l.tex.OffsetStudsV = l.v
		end
	end
	local hidden = curY > HIDE_Y
	for _, p in pairs(pillars) do
		local on = not (low or still or hidden or (fewer and p.odd))
		if on then
			local k = ((t / RING_PERIOD) + p.phase) % 1 -- 0 -> 1 over one ring life
			local d = p.r * 2 + 4 + k * 18 -- v313: rings spread less far (v312 26) and start fainter (v312 0.45)
			p.ring.Size = Vector3.new(d, 0.05, d)
			p.ring.CFrame = CFrame.new(p.x, curY + LIFT + 0.03 + swell, p.z)
			p.decal.Transparency = 0.72 + 0.28 * k
		else
			p.decal.Transparency = 1
		end
	end
end
local conn = RunService.Heartbeat:Connect(function(dt)
	local ok, err = pcall(frame, dt)
	if not ok and not _G.SOPWaterSurfaceWarned then _G.SOPWaterSurfaceWarned = true warn("[WaterSurfaceFX] " .. tostring(err)) end
end)
script.Destroying:Connect(function() conn:Disconnect() if folder then folder:Destroy() end end)
