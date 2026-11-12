-- LobbySpinWheel v2 (ServerScriptService, assistant, Nov 7 2026, SOP Test). Owner (Nov 7): "the wheel is so deformed rn and
-- ugly you gotta remake it completely ... keep the part where it shows the icons ... remove the spin the wheel interaction,
-- instead have a animations thing like the video ... players can js step on it and the gui pops up and when they get out
-- the gui disappears". Rebuilt from scratch:
--   * the face is real geometry: 7 slices x 8 thin wedge triangles each (a 56-sided disc, perfectly round), gold seams,
--     a raised 72-segment gold rim on a dark-gold lip and a navy back plate, 16 neon bulbs, a navy+gold hub
--   * slice icons / labels / % are a SurfaceGui on a flat transparent face card (no CanvasGroup, nothing stretched)
--   * a gold pin pointer at the top under a DAILY SPIN plaque; navy A-frame stand on a stepped round base
--   * NO ProximityPrompt. A glowing step-on circle (SpinZone) sits on the floor in front; DailySpinClient animates it
--     and opens / closes the Daily Spin panel when the player stands in it (center + radius on workspace attributes,
--     so it works with StreamingEnabled). The OpenDailySpin remote is still created (the client listens for it).
-- No uploads: icons are the same game art ids the wheel already used; the sparkle texture is an engine built-in.
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS:WaitForChild("DailySpinConfig"))

if workspace:FindFirstChild("LobbySpinWheel") then return end

local openRemote = RS:FindFirstChild("OpenDailySpin")
if not openRemote then
	openRemote = Instance.new("RemoteEvent")
	openRemote.Name = "OpenDailySpin"
	openRemote.Parent = RS
end

local FONT = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Bold)
local INK = Color3.fromRGB(21, 19, 31)
local WHITE = Color3.new(1, 1, 1)
local N = #Config.Rewards
local SEG = 360 / N
local function hx(s) return Color3.fromHex(s) end

local TOTALW = 0
for _, r in ipairs(Config.Rewards) do TOTALW += math.max(0, tonumber(r.weight) or 0) end
local function pct(r)
	if TOTALW <= 0 then return "" end
	local p = 100 * math.max(0, tonumber(r.weight) or 0) / TOTALW
	if math.abs(p - math.floor(p + 0.5)) < 0.05 then return string.format("%d%%", math.floor(p + 0.5)) end
	return string.format("%.1f%%", p)
end
-- slice skins (same table as DailySpinClient's panel wheel): navy / pearl / gold with jewel tones for the rare slices
local SKIN = {
	sky = { hx("A8DCFF"), hx("63B6F5"), hx("3C8AD6") }, ruby = { hx("FF7F91"), hx("E2365A"), hx("A3173D") },
	purple = { hx("B992FF"), hx("8053E6"), hx("5B30B8") }, gold = { hx("FFE27A"), hx("F7BC3C"), hx("DA9114") },
	navy = { hx("4B5494"), hx("2F3772"), hx("1F2550") }, royal = { hx("6E9BF5"), hx("3F69CF"), hx("2949A3") },
	pearl = { hx("FFFFFF"), hx("F2EFE7"), hx("D8D2C2") },
}
local function skinOf(r)
	if r.kind == "potion" then return r.potion == "CelestialPotion" and SKIN.sky or SKIN.purple end
	if r.kind == "blessing" or r.rainbow or r.kind == "mythic" then return SKIN.ruby end
	if r.kind == "coins" then return (tonumber(r.amount) or 0) >= 200 and SKIN.gold or SKIN.navy end
	if r.kind == "rolls" then return (tonumber(r.amount) or 0) >= 2 and SKIN.royal or SKIN.pearl end
	return SKIN.navy
end
local KIND_ICONS = {
	cash1 = "rbxassetid://137231125533467", cash2 = "rbxassetid://79089179045034",
	roll1 = "rbxassetid://80161755444471", roll2 = "rbxassetid://74853785672566",
	potionLeg = "rbxassetid://121257714311068",
}
local function iconFor(r)
	if type(r.icon) == "string" and r.icon ~= "" and r.icon ~= "rbxassetid://0" then return r.icon end
	if r.kind == "potion" then return KIND_ICONS.potionLeg end
	if r.kind == "coins" then return (tonumber(r.amount) or 0) >= 200 and KIND_ICONS.cash2 or KIND_ICONS.cash1 end
	if r.kind == "rolls" then return (tonumber(r.amount) or 0) >= 2 and KIND_ICONS.roll2 or KIND_ICONS.roll1 end
	return nil
end

local NAVY = hx("2F3772")
local NAVY_D = hx("1F2550")
local GOLD = hx("FFC83D")
local GOLD_D = hx("D9961C")
local PEARL = hx("F3F5FA")

-- placement: the +X/+Z corner of the main platform (same spot as before), facing the platform centre
local plat = workspace:FindFirstChild("MainPlatform", true)
local platPos, platSize = Vector3.new(200, 480, 0), Vector3.new(120, 3, 120)
if plat and plat:IsA("BasePart") then platPos, platSize = plat.CFrame.Position, plat.Size end
local basePos = platPos + Vector3.new(platSize.X / 2 - 7.0, platSize.Y / 2, platSize.Z / 2 - 7.0)
local fwd = (Vector3.new(platPos.X, basePos.Y, platPos.Z) - basePos).Unit -- toward the players
local UPV = Vector3.new(0, 1, 0)

local model = Instance.new("Model")
model.Name = "LobbySpinWheel"
pcall(function() model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent end)

local function part(name, shape, size, cf, color, parent, mat)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = true
	p.CastShadow = false
	p.Parent = parent or model
	return p
end
local function wedge(name, size, cf, color, parent)
	local w = Instance.new("WedgePart")
	w.Name = name
	w.Size = size
	w.CFrame = cf
	w.Color = color
	w.Material = Enum.Material.SmoothPlastic
	w.TopSurface = Enum.SurfaceType.Smooth
	w.BottomSurface = Enum.SurfaceType.Smooth
	w.Anchored = true
	w.CastShadow = false
	w.Parent = parent or model
	return w
end
-- a flat triangle a-b-c (world points) of the given thickness, from two wedges
local function tri(a, b, c, thick, color, name, parent)
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then c, a = a, c elseif acd > bcd and acd > abd then a, b = b, a end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab).Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))
	local w1 = wedge(name, Vector3.new(thick, height, math.abs(ab:Dot(back))), CFrame.fromMatrix((a + b) / 2, right, up, back), color, parent)
	local w2 = wedge(name, Vector3.new(thick, height, math.abs(ac:Dot(back))), CFrame.fromMatrix((a + c) / 2, -right, up, -back), color, parent)
	return w1, w2
end
local function strut(a, b, thick, color, name, parent)
	local d = b - a
	return part(name, nil, Vector3.new(thick, thick, d.Magnitude), CFrame.lookAt(a, b) * CFrame.new(0, 0, -d.Magnitude / 2), color, parent)
end

-- ===================== the stand =====================
local stand = Instance.new("Model")
stand.Name = "Stand"
stand.Parent = model
local function vcyl(name, d, h, y, color, zOff) -- vertical cylinder on the base axis
	return part(name, Enum.PartType.Cylinder, Vector3.new(h, d, d),
		CFrame.new(basePos + Vector3.new(0, y, 0) + fwd * (zOff or 0)) * CFrame.Angles(0, 0, math.rad(90)), color, stand)
end
vcyl("Base", 7.6, 0.6, 0.3, NAVY_D)
vcyl("BaseBand", 7.75, 0.14, 0.62, GOLD)
vcyl("Step", 6.0, 0.5, 0.95, NAVY)
vcyl("StepBand", 6.12, 0.12, 1.24, GOLD)
vcyl("Plinth", 3.4, 0.5, 1.5, NAVY_D, -0.9)

local R = 6 -- wheel radius (studs)
local HUB_Y = 10.4 -- wheel centre above the floor
local center = basePos + Vector3.new(0, HUB_Y, 0)
local rightV = (-fwd):Cross(UPV) -- the viewer's right (explicit basis: x right, y up, z toward the viewer)
local function W(x, y, z) return center + rightV * x + UPV * y + fwd * z end -- x right, y up, z toward the viewer
local function at(x, y, z) return CFrame.fromMatrix(W(x, y, z), -rightV, UPV, -fwd) end -- a frame whose Front (-Z) faces the viewer
local function face(x, y, z) return CFrame.fromMatrix(W(x, y, z), fwd, UPV, -rightV) end -- cylinder axis (X) toward the viewer

vcyl("Column", 1.5, HUB_Y - 1.75, 1.75 + (HUB_Y - 1.75) / 2, NAVY, -1.25)
vcyl("ColumnBand", 1.8, 0.22, 2.4, GOLD, -1.25)
for _, s in ipairs({ -1, 1 }) do
	local a = W(s * 2.9, -HUB_Y + 1.25, -1.25)
	local b = W(s * 0.75, -0.8, -1.25)
	strut(a, b, 0.75, NAVY, "Leg", stand)
	part("Foot", Enum.PartType.Ball, Vector3.new(1.05, 1.05, 1.05), CFrame.new(a), GOLD, stand)
end
part("Axle", Enum.PartType.Cylinder, Vector3.new(1.4, 1.1, 1.1), face(0, 0, -0.95), NAVY_D, stand)

-- ===================== the wheel =====================
local wheelM = Instance.new("Model")
wheelM.Name = "Wheel"
wheelM.Parent = model
part("BackPlate", Enum.PartType.Cylinder, Vector3.new(0.4, 2 * (R + 1.25), 2 * (R + 1.25)), face(0, 0, -0.55), NAVY_D, wheelM)
-- the lip sits BEHIND the slice faces (front at -0.05 vs the slices' 0.15); in v755 it sat in front and hid them
part("RimLip", Enum.PartType.Cylinder, Vector3.new(0.3, 2 * (R + 0.95), 2 * (R + 0.95)), face(0, 0, -0.2), GOLD_D, wheelM)

-- the slices: 8 thin triangles each, so the face is a 56-sided disc
local SUB = 8
local function P(angDeg, r, z) local a = math.rad(angDeg) return W(r * math.sin(a), r * math.cos(a), z) end
local slices = Instance.new("Model")
slices.Name = "Slices"
slices.Parent = wheelM
for i, r in ipairs(Config.Rewards) do
	local sk = skinOf(r)
	local a0 = (i - 1) * SEG
	for k = 0, SUB - 1 do
		local t0, t1 = a0 + SEG * k / SUB, a0 + SEG * (k + 1) / SUB
		-- outer band in the slice's rim colour, inner band in its middle colour, a hub band in its deep colour:
		-- a stepped radial gradient that reads as depth without any gloss
		local function band(r0, r1, col)
			if r0 <= 0 then
				tri(P(t0, 0, 0), P(t0, r1, 0), P(t1, r1, 0), 0.3, col, "Slice" .. i, slices)
			else
				tri(P(t0, r0, 0), P(t0, r1, 0), P(t1, r1, 0), 0.3, col, "Slice" .. i, slices)
				tri(P(t0, r0, 0), P(t1, r1, 0), P(t1, r0, 0), 0.3, col, "Slice" .. i, slices)
			end
		end
		band(0, 2.6, sk[3])
		band(2.6, R - 0.6, sk[2])
		band(R - 0.6, R * 0.995, sk[1]) -- a light edge just inside the rim
	end
end
-- gold seams between slices
for i = 1, N do
	local a = (i - 1) * SEG
	local p0, p1 = P(a, 1.7, 0.2), P(a, R - 0.05, 0.2)
	part("Seam", nil, Vector3.new(0.12, 0.14, (p1 - p0).Magnitude), CFrame.lookAt((p0 + p1) / 2, p1, -fwd), GOLD, wheelM)
end
-- the raised gold rim: 72 tangential segments (smooth to the eye at this size)
local RIM_IN, RIM_OUT = R - 0.08, R + 0.8
local rimM = Instance.new("Model")
rimM.Name = "Rim"
rimM.Parent = wheelM
local RS_N = 72
for k = 0, RS_N - 1 do
	local a = (k + 0.5) * 360 / RS_N
	local mid = (RIM_IN + RIM_OUT) / 2
	local len = 2 * RIM_OUT * math.tan(math.pi / RS_N) + 0.03
	local c = P(a, mid, 0.18)
	local radial = (P(a, 1, 0.18) - P(a, 0, 0.18)).Unit
	local tangent = radial:Cross(fwd).Unit
	part("RimSeg", nil, Vector3.new(len, RIM_OUT - RIM_IN, 0.5), CFrame.fromMatrix(c, tangent, radial, tangent:Cross(radial)), GOLD, rimM)
end
-- 16 bulbs on the rim (offset half a step so none hides behind the pointer); the client chases them
local lights = Instance.new("Model")
lights.Name = "Lights"
lights.Parent = wheelM
for k = 0, 15 do
	local b = part("Bulb", Enum.PartType.Ball, Vector3.new(0.42, 0.42, 0.42), CFrame.new(P(k * 22.5 + 11.25, R + 0.36, 0.5)),
		k % 2 == 0 and hx("FFF3CF") or GOLD, lights, Enum.Material.Neon)
	b.CanCollide = false
	b:SetAttribute("Idx", k + 1)
end
-- hub
part("HubRing", Enum.PartType.Cylinder, Vector3.new(0.5, 3.6, 3.6), face(0, 0, 0.25), GOLD, wheelM)
local hub = part("Hub", Enum.PartType.Cylinder, Vector3.new(0.5, 3.0, 3.0), face(0, 0, 0.42), NAVY, wheelM)

-- labels: one SurfaceGui on a flat transparent card over the slices (crisp, square, never stretched)
local card = part("FaceCard", nil, Vector3.new(2 * R, 2 * R, 0.02), at(0, 0, 0.2), WHITE, wheelM)
card.Transparency = 1
card.CanCollide = false
card.CanQuery = false
card.CanTouch = false
local sg = Instance.new("SurfaceGui")
sg.Name = "WheelFace"
sg.Face = Enum.NormalId.Front
sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
sg.PixelsPerStud = 60
sg.LightInfluence = 0
sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
sg.Parent = card
local function make(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function label(parent, txt, pos, size, color, strokeT, z)
	local t = make("TextLabel", { BackgroundTransparency = 1, FontFace = FONT, Text = txt, TextScaled = true, TextColor3 = color or WHITE,
		AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = size, ZIndex = z or 3 }, parent)
	make("UIStroke", { Thickness = strokeT or 5, Color = INK, LineJoinMode = Enum.LineJoinMode.Round }, t)
	return t
end
for i, r in ipairs(Config.Rewards) do
	local mid = (i - 1) * SEG + SEG / 2
	local flip = mid % 360 > 100 and mid % 360 < 281
	local arm = make("Frame", { Name = "Slice" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Rotation = mid }, sg)
	local rare = (tonumber(r.weight) or 0) <= 4
	local function at2(rad) return UDim2.fromScale(0.5, 0.5 - rad) end
	local rot = flip and 180 or 0
	local pctL = label(arm, pct(r), at2(0.44), UDim2.fromScale(0.19, 0.06), rare and hx("FFE27A") or WHITE, 5, 4)
	pctL.Rotation = rot
	local nameL = label(arm, r.short or r.label, at2(0.372), UDim2.fromScale(0.22, 0.058), WHITE, 5, 4)
	nameL.Rotation = rot
	local img = iconFor(r)
	if img then
		local ic = make("ImageLabel", { Name = "Icon", BackgroundTransparency = 1, Image = img, ScaleType = Enum.ScaleType.Fit,
			AnchorPoint = Vector2.new(0.5, 0.5), Position = at2(0.255), Size = UDim2.fromScale(0.16, 0.16), Rotation = rot, ZIndex = 3 }, arm)
		make("ImageLabel", { Name = "IconShadow", BackgroundTransparency = 1, Image = img, ScaleType = Enum.ScaleType.Fit, ImageColor3 = INK,
			ImageTransparency = 0.55, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 3, 0.5 - 0.255, 5),
			Size = UDim2.fromScale(0.16, 0.16), Rotation = rot, ZIndex = 2 }, arm)
		local _ = ic
	elseif r.emoji then
		local e = label(arm, r.emoji, at2(0.255), UDim2.fromScale(0.13, 0.13), WHITE, 0, 3)
		e.Rotation = rot
	end
end
-- hub text
local hsg = make("SurfaceGui", { Name = "HubText", Face = Enum.NormalId.Right, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
	PixelsPerStud = 80, LightInfluence = 0 }, hub)
label(hsg, "DAILY", UDim2.fromScale(0.5, 0.36), UDim2.fromScale(0.62, 0.2), hx("FFD866"), 4)
label(hsg, "SPIN", UDim2.fromScale(0.5, 0.62), UDim2.fromScale(0.66, 0.28), WHITE, 5)

-- the pointer: a gold pin (navy-outlined tip, gold head with a pearl jewel) dipping into the top of the rim
local ptrM = Instance.new("Model")
ptrM.Name = "Pointer"
ptrM.Parent = model
tri(W(-0.95, R + 1.35, 0.62), W(0.95, R + 1.35, 0.62), W(0, R - 0.95, 0.62), 0.3, NAVY_D, "PointerEdge", ptrM)
tri(W(-0.72, R + 1.3, 0.8), W(0.72, R + 1.3, 0.8), W(0, R - 0.62, 0.8), 0.32, GOLD, "PointerTip", ptrM)
part("PointerHead", Enum.PartType.Ball, Vector3.new(1.55, 1.55, 1.55), CFrame.new(W(0, R + 1.55, 0.7)), GOLD, ptrM)
part("PointerJewel", Enum.PartType.Ball, Vector3.new(0.6, 0.6, 0.6), CFrame.new(W(0, R + 1.6, 1.33)), PEARL, ptrM, Enum.Material.Neon)

-- the DAILY SPIN plaque above the pointer
local plaque = part("Plaque", nil, Vector3.new(7.2, 1.7, 0.45), at(0, R + 3.05, 0.45), NAVY, model)
part("PlaqueFrame", nil, Vector3.new(7.6, 2.1, 0.35), at(0, R + 3.05, 0.3), GOLD, model)
for _, s in ipairs({ -1, 1 }) do
	part("PlaqueKnob", Enum.PartType.Ball, Vector3.new(0.9, 0.9, 0.9), CFrame.new(W(s * 4.05, R + 3.05, 0.35)), GOLD, model)
end
local psg = make("SurfaceGui", { Name = "PlaqueText", Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
	PixelsPerStud = 60, LightInfluence = 0 }, plaque)
label(psg, "DAILY SPIN", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.9, 0.78), hx("FFD866"), 6)

-- ===================== the step-on circle =====================
local ZR = 5 -- radius players stand in
local zc = basePos + fwd * 10.5
local zone = Instance.new("Model")
zone.Name = "SpinZone"
zone.Parent = model
local FY = basePos.Y
local function flat(name, d, h, y, color, mat, tr)
	local p = part(name, Enum.PartType.Cylinder, Vector3.new(h, d, d), CFrame.new(Vector3.new(zc.X, FY + y, zc.Z)) * CFrame.Angles(0, 0, math.rad(90)), color, zone, mat)
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = tr or 0
	return p
end
flat("Glow", 2 * ZR + 0.5, 0.04, 0.03, GOLD, Enum.Material.Neon)
flat("Disc", 2 * ZR - 0.1, 0.08, 0.05, NAVY_D, nil, 0.08)
flat("InnerDisc", 2 * 3.0, 0.04, 0.1, NAVY, nil, 0.1)
local pulse = flat("Pulse", 2, 0.02, 0.105, GOLD, Enum.Material.Neon, 0.4)
local function ringSegs(groupName, r, count, arcDeg, gapsEvery, w, color, y)
	local g = Instance.new("Model")
	g.Name = groupName
	g.Parent = zone
	for k = 0, count - 1 do
		local a = math.rad(k * 360 / count)
		if not gapsEvery or (k % gapsEvery) < gapsEvery - 2 then
			local len = 2 * r * math.tan(math.rad(arcDeg) / 2) + 0.02
			local pos = Vector3.new(zc.X + r * math.cos(a), FY + y, zc.Z + r * math.sin(a))
			local tangent = Vector3.new(-math.sin(a), 0, math.cos(a))
			local p = part("Seg", nil, Vector3.new(w, 0.05, len), CFrame.lookAt(pos, pos + tangent), color, g, Enum.Material.Neon)
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
		end
	end
	return g
end
ringSegs("Arcs", ZR - 0.75, 36, 10, 12, 0.42, GOLD, 0.12) -- 3 long gold arcs (10 segments each, 2-gap breaks)
ringSegs("Dash", 3.45, 16, 12, nil, 0.18, PEARL, 0.12) -- 16 pearl dashes, counter-rotating
-- the floor label (reads upright for someone walking toward the wheel)
local tag = part("ZoneText", nil, Vector3.new(0.02, 4.4, 5.6), CFrame.fromMatrix(Vector3.new(zc.X, FY + 0.13, zc.Z), UPV, -fwd, UPV:Cross(-fwd)), WHITE, zone)
tag.Transparency = 1
tag.CanCollide = false
tag.CanQuery = false
tag.CanTouch = false
local zsg = make("SurfaceGui", { Name = "ZoneText", Face = Enum.NormalId.Right, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
	PixelsPerStud = 50, LightInfluence = 0 }, tag)
label(zsg, "DAILY SPIN", UDim2.fromScale(0.5, 0.4), UDim2.fromScale(0.94, 0.26), hx("FFD866"), 5)
label(zsg, "STEP IN", UDim2.fromScale(0.5, 0.64), UDim2.fromScale(0.6, 0.16), PEARL, 4)
-- soft rising sparkles (engine built-in texture, no upload)
local em = part("Sparkles", nil, Vector3.new(2 * ZR - 1.5, 0.1, 2 * ZR - 1.5), CFrame.new(Vector3.new(zc.X, FY + 0.15, zc.Z)), WHITE, zone)
em.Transparency = 1
em.CanCollide = false
em.CanQuery = false
em.CanTouch = false
local pe = Instance.new("ParticleEmitter")
pe.Name = "Rise"
pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
pe.Color = ColorSequence.new(hx("FFE7A0"), GOLD)
pe.LightEmission = 1
pe.Rate = 7
pe.Lifetime = NumberRange.new(1.4, 2.4)
pe.Speed = NumberRange.new(1.5, 3)
pe.EmissionDirection = Enum.NormalId.Top
pe.SpreadAngle = Vector2.new(8, 8)
pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
pe.Parent = em

-- the client reads these (works under StreamingEnabled even before the parts stream in)
workspace:SetAttribute("DailySpinZone", Vector3.new(zc.X, FY, zc.Z))
workspace:SetAttribute("DailySpinZoneR", ZR)

for _, d in ipairs(model:GetDescendants()) do
	if d:IsA("BasePart") and d.Parent ~= zone and d.Parent and d.Parent.Parent ~= zone and d.Name ~= "Bulb" and d.Name ~= "FaceCard" then
		d.CanCollide = true
	end
end
model.Parent = workspace
