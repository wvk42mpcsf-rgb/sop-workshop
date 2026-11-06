-- [!] PARKED VISUAL CANDIDATE - NOT LIVE. Held for the owner's preview verdict. The live game runs the stock version of this file; see CHANGELOG.md (v730) and ROSTER.md.
-- AimIndicators (Tab, SOP Test v359; CLEAN rework, overnight Nov 2 2026): draws an item's aim helper from its data
-- (AimCore.indicatorFor). Nguyen (Nov 1, 10:56 PM): "the ones with purple lines or sum as crosshairs of aiming is horrible every
-- crosshair and aiming system should be like the bow system with some exceptions for like example the firework launcher or other
-- shi where u throw it". So there are no coloured / fat bands any more; everything is white (gold at full charge, grey on cooldown):
--   crosshair : straight shots: only a small white dot where the shot will hit (the screen crosshair itself is AimCrosshair)
--   arc       : thrown things: a thin dotted arc along the REAL Ballistics path (the same one the server flies) + a small landing
--               ring at the real effect size (blast / pull / trap / pad / burst radius)
--   wall      : the arc + a thin bar where the Jelly Wall stands (its real width, across the throw)
--   path      : the Boomerang-style loop as dots
--   ring / shortfat / dash / cone : ground helpers for melee / lab items, thin white outlines with an almost clear fill
-- API (unchanged + one helper): Ind.draw(spec, d) ; Ind.hide() ; Ind.drawArc(spec, origin, v0, gravity, life, full, params?)
-- d: { origin, points = {Vector3...} (the path, sampled), hitPos, hitNormal, full, ground (Vector3 at your feet), look (flat unit),
--      dashLen } (old fields c0/c1/cf0/cf1 are accepted and ignored)
local Workspace = game:GetService("Workspace")
local IS = script.Parent
local AimCore = require(IS:WaitForChild("AimCore"))
local Ballistics = require(IS:WaitForChild("Ballistics"))

local Ind = {}
local WHITE = Color3.new(1, 1, 1)
local CFG = AimCore.CONFIG
local MAX_DOTS = 64

local vis = nil
local function part(name, parent, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	if shape then p.Shape = shape end
	p.Parent = parent
	return p
end
-- a flat outline lying on a surface (round = a circle, else a rounded bar): an almost clear fill + a thin bright rim
local function flat(name, parent, round)
	local p = part(name, parent)
	p.Size = Vector3.new(2, 0.05, 2)
	local sg = Instance.new("SurfaceGui")
	sg.Name = "Face"
	sg.Face = Enum.NormalId.Top
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 20
	sg.LightInfluence = 0
	sg.AlwaysOnTop = false
	sg.Adornee = p
	sg.Enabled = false
	sg.Parent = p
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.AnchorPoint = Vector2.new(0.5, 0.5)
	fill.Position = UDim2.fromScale(0.5, 0.5)
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = WHITE
	fill.BackgroundTransparency = 0.9
	fill.BorderSizePixel = 0
	fill.Parent = sg
	local c = Instance.new("UICorner") c.CornerRadius = round and UDim.new(0.5, 0) or UDim.new(0, 10) c.Parent = fill
	local rim = Instance.new("UIStroke")
	rim.Name = "Rim"
	rim.Color = WHITE
	rim.Thickness = 3
	rim.Transparency = 0.1
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rim.Parent = fill
	return { part = p, sg = sg, fill = fill, rim = rim }
end

local function build()
	if vis and vis.folder.Parent ~= nil and vis.dots[1] and vis.dots[1].Parent == vis.folder then return vis end
	if vis and vis.folder then pcall(function() vis.folder:Destroy() end) end
	local folder = Instance.new("Folder")
	folder.Name = "SOPAimIndicator"
	local dots = {}
	for i = 1, MAX_DOTS do
		local p = part("Dot" .. i, folder, Enum.PartType.Block) -- v730: bars, not balls, so segments read as one line
		p.Material = Enum.Material.Neon
		p.Color = WHITE
		p.Size = Vector3.new(CFG.dotSize, CFG.dotSize, CFG.dotSize)
		p.CFrame = CFrame.new(0, -1e4, 0)
		dots[i] = p
	end
	local hit = part("HitDot", folder, Enum.PartType.Ball)
	hit.Material = Enum.Material.Neon
	hit.Color = WHITE
	hit.Size = Vector3.new(CFG.hitDot, CFG.hitDot, CFG.hitDot)
	hit.CFrame = CFrame.new(0, -1e4, 0)
	local edges = {}
	for i = 1, 2 do edges[i] = flat("ConeEdge" .. i, folder, false) end
	vis = { folder = folder, dots = dots, hit = hit, disc = flat("Disc", folder, true), bar = flat("Bar", folder, false), edges = edges, nDots = 0 }
	return vis
end

local function hideFlat(f) f.sg.Enabled = false f.part.CFrame = CFrame.new(0, -1e4, 0) end
local function hideAll(v)
	for i = 1, v.nDots do v.dots[i].Transparency = 1 v.dots[i].CFrame = CFrame.new(0, -1e4, 0) end
	v.nDots = 0
	v.hit.Transparency = 1
	hideFlat(v.disc) hideFlat(v.bar)
	for _, e in ipairs(v.edges) do hideFlat(e) end
end

function Ind.hide()
	if vis and vis.folder.Parent then
		hideAll(vis)
		vis.folder.Parent = nil
	end
end

local function show()
	local v = build()
	local cam = Workspace.CurrentCamera
	if cam and v.folder.Parent ~= cam then v.folder.Parent = cam end
	return v
end

local function colorOf(spec, full) return full and (spec.fullColor or AimCore.GOLD or WHITE) or (spec.color or WHITE) end

-- a flat outline lying on a surface: centre, normal, size (studs: X across, Z along), forward (along)
local function lay(f, pos, normal, sx, sz, fwd, color, fillT)
	local n = (normal and normal.Magnitude > 0.1) and normal.Unit or Vector3.new(0, 1, 0)
	local along = fwd and (fwd - n * fwd:Dot(n)) or Vector3.new(0, 0, -1)
	if along.Magnitude < 1e-3 then along = n:Cross(Vector3.new(1, 0, 0)) end
	if along.Magnitude < 1e-3 then along = Vector3.new(0, 0, -1) end
	along = along.Unit
	local right = along:Cross(n).Unit
	f.part.Size = Vector3.new(math.max(sx, 0.1), 0.05, math.max(sz, 0.1))
	f.part.CFrame = CFrame.fromMatrix(pos + n * 0.08, right, n, -along)
	f.fill.BackgroundColor3 = color
	f.fill.BackgroundTransparency = fillT or 0.9
	f.rim.Color = color
	f.rim.Thickness = 3
	f.sg.Enabled = true
end

-- dots every CFG.dotSpacing studs along a polyline (fading a little toward the end)
-- v730 (staged, owner direction: "not the dots, an actual straight line + account for drop"): the same pooled parts
-- become thin BARS between consecutive path points, so the path reads as one continuous line that curves with the
-- item's real drop (the points already integrate that item's gravity). Same colours and fade as the dots had.
local function dotsAlong(v, pts, col, full)
	local n = 0
	if pts and #pts >= 2 then
		local spacing = CFG.dotSpacing or 1.6
		local thick = (CFG.dotSize or 0.3) * 0.55 * (full and 1.2 or 1)
		local acc = 0
		local total = 0
		for i = 2, #pts do total += (pts[i] - pts[i - 1]).Magnitude end
		local walked = 0
		local prev = pts[1]
		for i = 2, #pts do
			local a, b = pts[i - 1], pts[i]
			local seg = (b - a).Magnitude
			while seg > 1e-4 and acc <= seg and n < MAX_DOTS do
				local p = a + (b - a) * (acc / seg)
				local span = (p - prev).Magnitude
				if span > 1e-3 then
					n += 1
					local bar = v.dots[n]
					local k = total > 0 and (walked + acc) / total or 0
					bar.Color = col
					bar.Size = Vector3.new(thick, thick, span + thick) -- slight overlap: no gaps at joints
					bar.Transparency = 0.15 + 0.4 * k
					bar.CFrame = CFrame.lookAt((prev + p) * 0.5, p)
					prev = p
				end
				acc += spacing
			end
			acc -= seg
			walked += seg
		end
	end
	for i = n + 1, v.nDots do v.dots[i].Transparency = 1 v.dots[i].CFrame = CFrame.new(0, -1e4, 0) end
	v.nDots = n
end

-- samples a Ballistics path to its first hit (or its life): returns points, hitPos, hitNormal, hitInst
function Ind.samplePath(origin, v0, gravity, life, params, proj)
	local pts = { origin }
	local cast = function(a, b)
		local r = Workspace:Raycast(a, b - a, params)
		if r then return r.Position, r.Instance, r.Normal end
		return nil
	end
	local t1, hitPos, hitInst, normal
	if proj and proj.path then
		local T = Ballistics.pathLife(proj, v0)
		local prev = origin
		for i = 1, 30 do
			local p = Ballistics.pathPos(proj, origin, v0, T * i / 30)
			local hp, hi, hn = cast(prev, p)
			if hp then table.insert(pts, hp) return pts, hp, hn, hi end
			table.insert(pts, p)
			prev = p
		end
		return pts, nil, nil, nil
	end
	t1, hitPos, hitInst, normal = Ballistics.trace(origin, v0, gravity, life or 3, 1 / 30, cast)
	local steps = math.clamp(math.ceil(t1 * 30), 2, 120)
	for i = 1, steps do
		table.insert(pts, Ballistics.position(origin, v0, gravity, t1 * i / steps))
	end
	if hitInst then pts[#pts] = hitPos end
	return pts, hitInst and hitPos or nil, normal, hitInst
end

-- one call for another script's thrown item: traces + draws the dotted arc and the landing ring
function Ind.drawArc(spec, origin, v0, gravity, life, full, params)
	if not params then
		params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local ex = {}
		local lp = game:GetService("Players").LocalPlayer
		if lp and lp.Character then table.insert(ex, lp.Character) end
		if Workspace.CurrentCamera then table.insert(ex, Workspace.CurrentCamera) end
		params.FilterDescendantsInstances = ex
		params.IgnoreWater = false
	end
	local pts, hitPos, n = Ind.samplePath(origin, v0, gravity, life, params)
	local flatDir = Vector3.new(v0.X, 0, v0.Z)
	Ind.draw(spec, { origin = origin, points = pts, hitPos = hitPos, hitNormal = n or Vector3.new(0, 1, 0), full = full,
		look = flatDir.Magnitude > 0.05 and flatDir.Unit or nil })
	return hitPos
end

function Ind.draw(spec, d)
	local v = show()
	local col = colorOf(spec, d.full)
	local t = spec.type
	if AimCore.LEGACY and AimCore.LEGACY[t] then t = AimCore.LEGACY[t] end
	hideFlat(v.disc) hideFlat(v.bar)
	for _, e in ipairs(v.edges) do hideFlat(e) end
	v.hit.Transparency = 1
	if t == "crosshair" then
		dotsAlong(v, nil)
		if d.hitPos then
			v.hit.Color = col
			v.hit.Transparency = 0.15
			v.hit.CFrame = CFrame.new(d.hitPos + ((d.hitNormal and d.hitNormal.Magnitude > 0.1) and d.hitNormal.Unit * 0.1 or Vector3.zero))
		end
		return
	end
	if t == "arc" or t == "wall" or t == "path" then
		dotsAlong(v, d.points, col, d.full)
		local endPos = d.hitPos or (d.points and d.points[#d.points])
		if endPos then
			local fwd = d.look or Vector3.new(0, 0, -1)
			if d.origin then
				local f = Vector3.new(endPos.X - d.origin.X, 0, endPos.Z - d.origin.Z)
				if f.Magnitude > 0.1 then fwd = f.Unit end
			end
			local r = spec.radius or 1.6
			-- the landing ring is a footprint: it lies on the floor it lands on (a wall hit = a level ring at the hit point)
			local normal = (d.hitPos and d.hitNormal and d.hitNormal.Y > 0.5) and d.hitNormal or Vector3.new(0, 1, 0)
			lay(v.disc, endPos, normal, r * 2, r * 2, fwd, col, d.hitPos and 0.9 or 0.96)
			if t == "wall" then
				local len = spec.length or 8
				lay(v.bar, endPos, Vector3.new(0, 1, 0), len, 0.6, fwd, col, 0.88)
			end
		end
		return
	end
	dotsAlong(v, nil)
	local g = d.ground
	local look = d.look or Vector3.new(0, 0, -1)
	if not g then return end
	if t == "shortfat" or t == "dash" then
		local len = (t == "dash" and d.dashLen) or spec.length or 12
		lay(v.bar, g + look * (len / 2 + 0.5), Vector3.new(0, 1, 0), spec.width or 2, len, look, col, 0.92)
		if t == "dash" then
			local r = spec.radius or 4
			lay(v.disc, g + look * (len + 0.5), Vector3.new(0, 1, 0), r * 2, r * 2, look, col, 0.9)
		end
	elseif t == "ring" then
		local r = spec.radius or 8
		lay(v.disc, g, Vector3.new(0, 1, 0), r * 2, r * 2, look, col, 0.94)
	elseif t == "cone" then
		local half = math.rad((spec.angle or 30) / 2)
		local len = spec.length or 20
		local yaw = math.atan2(-look.X, -look.Z)
		local apex = g + look * 0.6
		for i, a in ipairs({ -half, half }) do
			local dir = Vector3.new(-math.sin(yaw + a), 0, -math.cos(yaw + a))
			lay(v.edges[i], apex + dir * (len / 2), Vector3.new(0, 1, 0), 0.2, len, dir, col, 0.2)
		end
	end
end

return Ind
