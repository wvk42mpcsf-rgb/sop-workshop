-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: ReplicatedStorage.ItemSystem.AimIndicators (ModuleScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- AimIndicators (Tab, SOP Test v359, Oct 20 2026): draws an item's aim indicator from its data (AimCore.indicatorFor) - the look
-- the owner already approved on the Tank's Belly Flop (a see-through white band with a brighter core line, and a soft white circle with a
-- bright rim lying on the ground), now shared by every aimed item, Brawl Stars style:
--   line / thickline : the flight as a band (thin for the Longbow / Hookshot) with a small bright dot where it hits
--   arc              : a thicker band + the hit circle at its real blast size (Fireball)
--   lob              : the lob arc + a big landing circle at the real effect size (Black Hole Bomb pull, Banana trap, Launch Pad)
--   shortfat         : a short wide rounded bar on the ground in front of you (fixed length)
--   cone             : a fan on the ground (full angle + length)
--   ring             : a circle around you (AoE around self)
--   dash             : a bar on the ground to where you'll land + the landing circle
--   star             : (v362 Firework Rocket) the flight line + a 5-arm star where it bursts (its real arm length)
--   bounce           : (v362 Rubber Ball) the flight line + its next 2 bounces off whatever it will hit, a ring at each
-- Gold at full charge. Only on THIS player's screen (everything lives under the local camera, nothing replicates).
local Workspace = game:GetService("Workspace")

local Ind = {}
local WHITE = Color3.new(1, 1, 1)
local vis = nil

local function part(name, parent, class)
	local p = Instance.new(class or "Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.Parent = parent
	return p
end
-- a flat shape on a part's top face: a rounded fill + a bright rim (round = a circle, else a rounded bar)
local function flat(name, parent, round)
	local p = part(name, parent)
	p.Size = Vector3.new(2, 0.05, 2)
	local sg = Instance.new("SurfaceGui")
	sg.Name = "Face"
	sg.Face = Enum.NormalId.Top
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 14
	sg.LightInfluence = 0
	sg.Adornee = p
	sg.Parent = p
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.AnchorPoint = Vector2.new(0.5, 0.5)
	fill.Position = UDim2.fromScale(0.5, 0.5)
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = WHITE
	fill.BackgroundTransparency = 0.62
	fill.BorderSizePixel = 0
	fill.Parent = sg
	local c = Instance.new("UICorner") c.CornerRadius = round and UDim.new(0.5, 0) or UDim.new(0, 14) c.Parent = fill
	local rim = Instance.new("UIStroke")
	rim.Name = "Rim"
	rim.Color = WHITE
	rim.Thickness = 8
	rim.Transparency = 0.05
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rim.Parent = fill
	return { part = p, sg = sg, fill = fill, rim = rim }
end
local function beam(name, parent, a0, a1)
	local b = Instance.new("Beam")
	b.Name = name
	b.Attachment0, b.Attachment1 = a0, a1
	b.Segments = 40
	b.FaceCamera = true
	b.Color = ColorSequence.new(WHITE)
	b.LightEmission = 0.6
	b.LightInfluence = 0
	b.Enabled = false
	b.Parent = parent
	return b
end

local CONE_N = 6
local function build()
	if vis and vis.folder.Parent then return vis end
	local folder = Instance.new("Folder")
	folder.Name = "SOPAimIndicator"
	local anchor = part("Anchor", folder)
	anchor.CFrame = CFrame.new()
	local a0 = Instance.new("Attachment") a0.Name = "A0" a0.Parent = anchor
	local a1 = Instance.new("Attachment") a1.Name = "A1" a1.Parent = anchor
	local band = beam("Band", anchor, a0, a1)
	band.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(0.2, 0.5), NumberSequenceKeypoint.new(1, 0.45) })
	local core = beam("Core", anchor, a0, a1)
	core.LightEmission = 1
	core.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.15, 0.2), NumberSequenceKeypoint.new(1, 0.15) })
	local wedges = {}
	for i = 1, CONE_N * 2 do
		local w = part("ConeWedge" .. i, folder, "WedgePart")
		w.Material = Enum.Material.SmoothPlastic
		w.Color = WHITE
		wedges[i] = w
	end
	local edges = {}
	for i = 1, 2 do
		local e0 = Instance.new("Attachment") e0.Name = "E" .. i .. "a" e0.Parent = anchor
		local e1 = Instance.new("Attachment") e1.Name = "E" .. i .. "b" e1.Parent = anchor
		local b = beam("ConeEdge" .. i, anchor, e0, e1)
		b.Segments = 1
		b.Transparency = NumberSequence.new(0.15)
		edges[i] = { a = e0, b = e1, beam = b }
	end
	local disc = flat("Disc", folder, true)
	local bar = flat("Bar", folder, false)
	-- v362: the star's 5 arms (flat bars) and the ball's 2 next legs (beams) + their bounce rings
	local arms = {}
	for i = 1, 5 do arms[i] = flat("StarArm" .. i, folder, false) end
	local legs, rings = {}, {}
	for i = 1, 2 do
		local s0 = Instance.new("Attachment") s0.Name = "L" .. i .. "a" s0.Parent = anchor
		local s1 = Instance.new("Attachment") s1.Name = "L" .. i .. "b" s1.Parent = anchor
		local b = beam("BounceLeg" .. i, anchor, s0, s1)
		b.Segments = 1
		b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0.75) })
		legs[i] = { a = s0, b = s1, beam = b }
		rings[i] = flat("BounceRing" .. i, folder, true)
	end
	vis = { folder = folder, a0 = a0, a1 = a1, band = band, core = core, wedges = wedges, edges = edges, disc = disc, bar = bar,
		arms = arms, legs = legs, rings = rings }
	return vis
end

function Ind.hide()
	if vis and vis.folder.Parent then vis.folder.Parent = nil end
end

local function show()
	local v = build()
	local cam = Workspace.CurrentCamera
	if cam and v.folder.Parent ~= cam then v.folder.Parent = cam end
	return v
end

local function colorOf(spec, full) return full and (spec.fullColor or WHITE) or (spec.color or WHITE) end

-- a flat shape lying on a surface: centre, normal, size (studs: X across, Z along), forward (along)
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
	f.fill.BackgroundTransparency = fillT or 0.62
	f.rim.Color = color
	f.rim.Thickness = math.clamp(math.min(sx, sz) * 1.6, 4, 12)
	f.sg.Enabled = true
end
local function hideFlat(f) f.sg.Enabled = false f.part.CFrame = CFrame.new(0, -1e4, 0) end

-- classic two-wedge triangle (a, b, c in world space)
local function tri(w1, w2, a, b, c)
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then c, a = a, c
	elseif acd > bcd and acd > abd then a, b = b, a end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab)
	if right.Magnitude < 1e-4 or bc.Magnitude < 1e-4 then w1.Transparency, w2.Transparency = 1, 1 return end
	right = right.Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))
	w1.Size = Vector3.new(0.05, math.max(height, 0.05), math.max(math.abs(ab:Dot(back)), 0.05))
	w1.CFrame = CFrame.fromMatrix((a + b) / 2, right, up, back)
	w2.Size = Vector3.new(0.05, math.max(height, 0.05), math.max(math.abs(ac:Dot(back)), 0.05))
	w2.CFrame = CFrame.fromMatrix((a + c) / 2, -right, up, -back)
end

-- d: { origin, c0, c1, cf0, cf1 (Ballistics.beamCurve), hitPos, hitNormal, full, ground (Vector3 at your feet), look (flat unit) }
function Ind.draw(spec, d)
	local v = show()
	local col = colorOf(spec, d.full)
	local t = spec.type
	local curve = t == "line" or t == "thickline" or t == "arc" or t == "lob" or t == "star" or t == "bounce" or t == "wall" or t == "decoy"
	v.band.Enabled, v.core.Enabled = false, false
	for _, w in ipairs(v.wedges) do w.Transparency = 1 end
	for _, e in ipairs(v.edges) do e.beam.Enabled = false end
	hideFlat(v.disc) hideFlat(v.bar)
	for _, f in ipairs(v.arms) do hideFlat(f) end
	for i, l in ipairs(v.legs) do l.beam.Enabled = false hideFlat(v.rings[i]) end
	if curve and d.cf0 then
		v.a0.CFrame, v.a1.CFrame = d.cf0, d.cf1
		v.band.CurveSize0, v.band.CurveSize1 = d.c0, d.c1
		v.core.CurveSize0, v.core.CurveSize1 = d.c0, d.c1
		v.band.Width0, v.band.Width1 = spec.width * 0.7, spec.width * (d.full and 1.1 or 1)
		v.core.Width0, v.core.Width1 = spec.core * 0.8, spec.core * (d.full and 1.25 or 1)
		v.band.Color, v.core.Color = ColorSequence.new(col), ColorSequence.new(col)
		v.band.Enabled, v.core.Enabled = true, true
		if d.hitPos then
			local r = spec.radius or 0.8
			local small = t == "line" or t == "thickline" or t == "bounce"
			lay(v.disc, d.hitPos, d.hitNormal, r * 2, r * 2, d.look, col, small and 0.3 or (t == "arc" and 0.72 or 0.62))
		end
		if (t == "wall" or t == "decoy") and d.hitPos then
			-- [v363] where it lands: the jelly wall standing across your throw / the way the mirror copy will run
			local fwd = d.look or Vector3.new(0, 0, -1)
			if d.origin then
				local f = Vector3.new(d.hitPos.X - d.origin.X, 0, d.hitPos.Z - d.origin.Z)
				if f.Magnitude > 0.1 then fwd = f.Unit end
			end
			local len = spec.length or (t == "wall" and 8 or 14)
			if t == "wall" then
				lay(v.bar, d.hitPos, Vector3.new(0, 1, 0), len, 1.4, fwd, col, 0.45)
			else
				lay(v.bar, d.hitPos + fwd * (len / 2), Vector3.new(0, 1, 0), 1.6, len, fwd, col, 0.55)
			end
		end
		if t == "star" then
			-- the burst point: where it hits, else the end of its flight
			local e = d.hitPos or (d.cf1 and d.cf1.Position)
			if e then
				local fwd = d.look or Vector3.new(0, 0, -1)
				if d.origin then
					local f = Vector3.new(e.X - d.origin.X, 0, e.Z - d.origin.Z)
					if f.Magnitude > 0.1 then fwd = f.Unit end
				end
				local len = spec.length or 8
				for i, f in ipairs(v.arms) do
					local dir = CFrame.fromAxisAngle(Vector3.new(0, 1, 0), ((i - 1) / #v.arms) * math.pi * 2):VectorToWorldSpace(fwd)
					lay(f, e + dir * (len / 2), Vector3.new(0, 1, 0), 0.9, len, dir, col, 0.5)
				end
			end
		elseif t == "bounce" and d.hitPos and d.origin then
			-- the next 2 legs: mirror off what it hits, like the server's ricochet (a floor hop stays low)
			local params = RaycastParams.new()
			local ignore = { v.folder }
			local lp = game:GetService("Players").LocalPlayer
			if lp and lp.Character then table.insert(ignore, lp.Character) end
			params.FilterDescendantsInstances = ignore
			params.FilterType = Enum.RaycastFilterType.Exclude
			local pos, dir = d.hitPos, (d.hitPos - d.origin)
			local n = (d.hitNormal and d.hitNormal.Magnitude > 0.1) and d.hitNormal.Unit or Vector3.new(0, 1, 0)
			local legLen = spec.leg or 40
			if dir.Magnitude > 0.01 then
				dir = dir.Unit
				for i, l in ipairs(v.legs) do
					local r = dir - 2 * dir:Dot(n) * n
					if r.Magnitude < 1e-3 then break end
					r = r.Unit
					if n.Y > 0.6 then r = Vector3.new(r.X, math.clamp(r.Y, 0.03, 0.35), r.Z).Unit end
					local from = pos + n * 0.6
					local hit = Workspace:Raycast(from, r * legLen, params)
					local to = hit and hit.Position or (from + r * legLen)
					l.a.CFrame, l.b.CFrame = CFrame.new(from), CFrame.new(to)
					l.beam.Width0, l.beam.Width1 = spec.width * 0.8, spec.width * 0.6
					l.beam.Color = ColorSequence.new(col)
					l.beam.Enabled = true
					if not hit then break end
					lay(v.rings[i], hit.Position, hit.Normal, 1.4, 1.4, r, col, 0.4)
					pos, dir, n = hit.Position, r, hit.Normal.Magnitude > 0.1 and hit.Normal.Unit or Vector3.new(0, 1, 0)
					legLen *= 0.8
				end
			end
		end
		return
	end
	local g = d.ground
	local look = d.look or Vector3.new(0, 0, -1)
	if not g then return end
	if t == "shortfat" or t == "dash" then
		local len = (t == "dash" and d.dashLen) or spec.length or 12
		lay(v.bar, g + look * (len / 2 + 0.5), Vector3.new(0, 1, 0), spec.width, len, look, col, 0.6)
		if t == "dash" then
			local r = spec.radius or 4
			lay(v.disc, g + look * (len + 0.5), Vector3.new(0, 1, 0), r * 2, r * 2, look, col, 0.62)
		end
	elseif t == "ring" then
		local r = spec.radius or 8
		lay(v.disc, g, Vector3.new(0, 1, 0), r * 2, r * 2, look, col, 0.7)
	elseif t == "cone" then
		local half = math.rad((spec.angle or 30) / 2)
		local len = spec.length or 20
		local yaw = math.atan2(-look.X, -look.Z)
		local function at(a) return g + Vector3.new(-math.sin(yaw + a), 0, -math.cos(yaw + a)) * len end
		local apex = g + look * 0.6
		for i = 1, CONE_N do
			local a0 = -half + (i - 1) * (2 * half / CONE_N)
			local a1 = -half + i * (2 * half / CONE_N)
			local w1, w2 = v.wedges[i * 2 - 1], v.wedges[i * 2]
			w1.Color, w2.Color = col, col
			w1.Transparency, w2.Transparency = 0.62, 0.62
			tri(w1, w2, apex, at(a0), at(a1))
		end
		for i, a in ipairs({ -half, half }) do
			local e = v.edges[i]
			e.a.CFrame, e.b.CFrame = CFrame.new(apex), CFrame.new(at(a))
			e.beam.Width0, e.beam.Width1 = 0.12, 0.2
			e.beam.Color = ColorSequence.new(col)
			e.beam.Enabled = true
		end
	end
end

return Ind
