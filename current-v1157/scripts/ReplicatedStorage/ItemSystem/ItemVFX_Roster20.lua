-- ItemVFX_Roster20. Textured effects for the 20-item roster.
-- The live place already has ItemSystem.ItemVFX. This module keeps that name free.
-- Main effects are MeshParts (LoadAsset of the Model, else CreateMeshPartAsync), Beams, flipbook particles, and Decals.
-- Textures are white. Tint them with Color. Flipbook rows are Grid4x4.
-- A missing id falls back to rbxasset://textures/particles/sparkles_main.dds, smoke_main.dds, or fire_main.dds.
-- Held items have no idle ring. A legendary may show a faint PickupGlow sparkle.
-- Poses tween Motor6D.Transform and restore C0 so the default Animate script can take over.
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local parent = script.Parent
local Anims = require(parent:WaitForChild("ItemAnims_Roster20"))
local Assets = require(parent:WaitForChild("VfxAssets"))

local M = {}

local SNAP = TweenInfo.new(0.06, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local SHRINK = TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local MAX_FX = 24

local COL = {
	orange = Color3.fromRGB(214, 122, 48),
	cyan = Color3.fromRGB(72, 220, 255),
	crimson = Color3.fromRGB(214, 48, 56),
	gold = Color3.fromRGB(255, 196, 48),
	red = Color3.fromRGB(220, 48, 52),
	ice = Color3.fromRGB(186, 230, 248),
	green = Color3.fromRGB(64, 200, 72),
	purple = Color3.fromRGB(168, 92, 255),
	pink = Color3.fromRGB(255, 92, 168),
	white = Color3.fromRGB(245, 245, 250),
	teal = Color3.fromRGB(36, 168, 156),
	lava = Color3.fromRGB(255, 120, 32),
	rock = Color3.fromRGB(90, 78, 70),
	yellow = Color3.fromRGB(255, 214, 48),
}

-- MeshPart texture pairings. The mesh name on the left uses the texture on the right.
local TEX_FOR = {
	slash_arc_h = "slash_strip",
	slash_arc_v = "slash_eroded",
	tornado_cone = "swirl_streaks",
	spiral_beam = "beam_spiral",
	beam_tube = "beam_spiral",
	dome_hemisphere = "facet_hex",
	bubble_sphere = "facet_hex",
	spin_ring = "ring_halo",
	shockwave_flat = "shockwave_ring",
	shockwave_torus = "shockwave_ring",
	crystal_shard = "glow_dot",
	spike_shard = "glow_dot",
	rock_chunk = "ground_crack",
}

local STOCK = {
	slash_strip = "rbxasset://textures/particles/sparkles_main.dds",
	slash_eroded = "rbxasset://textures/particles/smoke_main.dds",
	shockwave_ring = "rbxasset://textures/particles/smoke_main.dds",
	ground_crack = "rbxasset://textures/particles/smoke_main.dds",
	rune_a = "rbxasset://textures/particles/sparkles_main.dds",
	rune_b = "rbxasset://textures/particles/sparkles_main.dds",
	rune_c = "rbxasset://textures/particles/sparkles_main.dds",
	flip_spark_burst = "rbxasset://textures/particles/sparkles_main.dds",
	flip_smoke_puff = "rbxasset://textures/particles/smoke_main.dds",
	flip_star_flash = "rbxasset://textures/particles/fire_main.dds",
	flip_lightning = "rbxasset://textures/particles/fire_main.dds",
	wind_streak = "rbxasset://textures/particles/smoke_main.dds",
	impact_burst = "rbxasset://textures/particles/fire_main.dds",
	glow_dot = "rbxasset://textures/particles/sparkles_main.dds",
	beam_spiral = "rbxasset://textures/particles/sparkles_main.dds",
	facet_hex = "rbxasset://textures/particles/sparkles_main.dds",
	ring_halo = "rbxasset://textures/particles/sparkles_main.dds",
	swirl_streaks = "rbxasset://textures/particles/smoke_main.dds",
}

local folderInst
local function folder()
	if folderInst and folderInst.Parent then return folderInst end
	folderInst = Workspace:FindFirstChild("Roster20FX")
	if not folderInst then
		folderInst = Instance.new("Folder")
		folderInst.Name = "Roster20FX"
		folderInst.Parent = Workspace
	end
	return folderInst
end

local fxCount = 0
local function slot()
	if fxCount >= MAX_FX then return false end
	fxCount += 1
	task.delay(1.2, function()
		fxCount = math.max(0, fxCount - 1)
	end)
	return true
end

local function basePart(size, cf, color)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Color = color or COL.white
	p.Size = size
	p.CFrame = cf
	p.Parent = folder()
	return p
end

local function shrink(p, full, life)
	local goal = { Size = full * 0.04, Transparency = 1 }
	task.delay(0.06 + 0.08, function()
		if p.Parent then
			TweenService:Create(p, SHRINK, goal):Play()
			for _, d in ipairs(p:GetChildren()) do
				if d:IsA("Decal") or d:IsA("Texture") then
					TweenService:Create(d, SHRINK, { Transparency = 1 }):Play()
				end
			end
		end
	end)
	Debris:AddItem(p, life or 0.8)
end

local function snapSize(p, full)
	local shown = full or p.Size
	p.Size = shown * 0.05
	TweenService:Create(p, SNAP, { Size = shown }):Play()
	shrink(p, shown, 0.85)
end

local function holdThenShrink(p, full, hold)
	local shown = full or p.Size
	p.Size = shown * 0.05
	TweenService:Create(p, SNAP, { Size = shown }):Play()
	task.delay((hold or 0.45) + 0.06, function()
		if p.Parent then
			TweenService:Create(p, SHRINK, { Size = shown * 0.04, Transparency = 1 }):Play()
		end
	end)
	Debris:AddItem(p, (hold or 0.45) + 0.75)
end

local function idOf(group, name)
	local t = Assets[group]
	local n = t and t[name]
	if type(n) == "number" and n > 0 and n == math.floor(n) then
		return n
	end
	return 0
end

local function uri(id)
	return "rbxassetid://" .. tostring(id)
end

local function tex(name)
	local n = idOf("textures", name)
	local flip = Assets.flipbooks and Assets.flipbooks[name] == true
	if n > 0 then
		return uri(n), flip
	end
	return STOCK[name] or STOCK.flip_spark_burst, false
end

-- meshSizes are Blender units. scale is a multiplier, or a Vector3 of the desired stud size.
-- A zero axis is clamped to 0.05 so the MeshPart still has volume.
local function scaledSize(name, scaleOrSize)
	local native = Assets.meshSizes and Assets.meshSizes[name]
	local x, y, z = 1, 1, 1
	if typeof(native) == "Vector3" then
		x, y, z = native.X, native.Y, native.Z
	end
	local s = 1
	if type(scaleOrSize) == "number" then
		s = scaleOrSize
	elseif typeof(scaleOrSize) == "Vector3" then
		local longest = math.max(x, y, z, 0.05)
		local want = math.max(scaleOrSize.X, scaleOrSize.Y, scaleOrSize.Z, 0.05)
		s = want / longest
	end
	return Vector3.new(math.max(x * s, 0.05), math.max(y * s, 0.05), math.max(z * s, 0.05))
end

local templates = {}

local function sharedTemplates()
	local rs = game:GetService("ReplicatedStorage")
	return rs:FindFirstChild("Roster20VfxTemplates")
end

local function remember(name, part)
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Parent = folder()
	templates[name] = part
	return part
end

local function loadTemplate(name)
	if templates[name] ~= nil then
		if templates[name] == false then return nil end
		return templates[name]
	end
	local shared = sharedTemplates()
	if shared then
		local found = shared:FindFirstChild(name)
		if found and found:IsA("MeshPart") then
			templates[name] = found
			return found
		end
	end
	local InsertService = game:GetService("InsertService")
	local modelId = idOf("models", name)
	if modelId > 0 then
		local ok, loaded = pcall(function()
			return InsertService:LoadAsset(modelId)
		end)
		if ok and typeof(loaded) == "Instance" then
			local mesh = loaded:IsA("MeshPart") and loaded or loaded:FindFirstChildWhichIsA("MeshPart", true)
			if mesh then
				local copy = mesh:Clone()
				loaded:Destroy()
				return remember(name, copy)
			end
			loaded:Destroy()
		end
	end
	local meshId = idOf("meshes", name)
	if meshId > 0 then
		local ok, part = pcall(function()
			local contentUri = uri(meshId)
			if Content and Content.fromUri then
				return InsertService:CreateMeshPartAsync(Content.fromUri(contentUri))
			end
			return InsertService:CreateMeshPartAsync(contentUri)
		end)
		if ok and typeof(part) == "Instance" and part:IsA("MeshPart") then
			return remember(name, part)
		end
	end
	templates[name] = false
	return nil
end

local function presentMesh(part, size, cf, color, image, meshName)
	part.Size = size * 0.05
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Transparency = 0
	part.CFrame = cf
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Parent = folder()
	if part:IsA("MeshPart") then
		part.TextureID = image
		local mid = idOf("meshes", meshName)
		if mid > 0 and part.MeshId == "" then
			pcall(function()
				part.MeshId = uri(mid)
			end)
		end
	end
	TweenService:Create(part, SNAP, { Size = size }):Play()
	shrink(part, size, 0.85)
	return part
end

local function meshFx(meshName, scaleOrSize, cf, color, texName)
	if not slot() then return nil end
	texName = texName or TEX_FOR[meshName] or "glow_dot"
	local size = scaledSize(meshName, scaleOrSize)
	local image = tex(texName)
	local template = templates[meshName]
	if template == nil then
		local shared = sharedTemplates()
		local found = shared and shared:FindFirstChild(meshName)
		if found and found:IsA("MeshPart") then
			template = found
			templates[meshName] = found
		end
	end
	if typeof(template) ~= "Instance" then
		local ok, loaded = pcall(loadTemplate, meshName)
		if ok and typeof(loaded) == "Instance" then
			template = loaded
		end
	end
	if typeof(template) == "Instance" then
		return presentMesh(template:Clone(), size, cf, color, image, meshName)
	end
	local wedge = Instance.new("Part")
	local sm = Instance.new("SpecialMesh")
	sm.Name = meshName
	sm.MeshType = Enum.MeshType.Wedge
	sm.TextureId = image
	sm.Parent = wedge
	local d = Instance.new("Decal")
	d.Texture = image
	d.Face = Enum.NormalId.Front
	d.Color3 = color
	d.Parent = wedge
	return presentMesh(wedge, size, cf, color, image, meshName)
end

task.spawn(function()
	local models = Assets.models
	if type(models) ~= "table" then return end
	for name in pairs(models) do
		pcall(loadTemplate, name)
	end
end)

local function groundAt(pos)
	if typeof(pos) ~= "Vector3" then return nil end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = { folder() }
	local lp = Players.LocalPlayer
	if lp and lp.Character then
		ignore[#ignore + 1] = lp.Character
	end
	params.FilterDescendantsInstances = ignore
	local hit = Workspace:Raycast(pos + Vector3.new(0, 8, 0), Vector3.new(0, -48, 0), params)
	if hit then
		return hit.Position
	end
	return Vector3.new(pos.X, pos.Y - 3, pos.Z)
end

local function decal(pos, texName, color, wide, yaw)
	local g = groundAt(pos) or pos
	if typeof(g) ~= "Vector3" then return nil end
	local full = Vector3.new(wide, 0.05, wide)
	local p = basePart(full * 0.05, CFrame.new(g + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, yaw or 0, 0), color)
	p.Transparency = 1
	local d = Instance.new("Decal")
	d.Name = texName
	d.Face = Enum.NormalId.Top
	d.Texture = tex(texName)
	d.Color3 = color
	d.Transparency = 0
	d.Parent = p
	snapSize(p, full)
	return p
end

local function puff(pos, texName, color, count, speed)
	if typeof(pos) ~= "Vector3" then return end
	local host = basePart(Vector3.new(0.15, 0.15, 0.15), CFrame.new(pos), color)
	host.Transparency = 1
	local pe = Instance.new("ParticleEmitter")
	local image, custom = tex(texName)
	pe.Texture = image
	pe.Rate = 0
	pe.Lifetime = NumberRange.new(0.16, 0.32)
	pe.Speed = NumberRange.new(speed or 12, (speed or 12) + 10)
	pe.SpreadAngle = Vector2.new(32, 32)
	pe.LightEmission = (string.find(texName, "smoke", 1, true) and 0.35) or 1
	pe.RotSpeed = NumberRange.new(-80, 80)
	pe.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.12),
		NumberSequenceKeypoint.new(0.08, 1.5),
		NumberSequenceKeypoint.new(1, 0),
	})
	pe.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.7, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	pe.Color = ColorSequence.new(color)
	if custom then
		pe.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
		pe.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
		pe.FlipbookFramerate = NumberRange.new(24, 32)
	end
	pe.Parent = host
	pe:Emit(count or 12)
	Debris:AddItem(host, 0.55)
end

local function beamBetween(from, to, texName, color, w0, w1, name)
	if typeof(from) ~= "Vector3" or typeof(to) ~= "Vector3" then return nil end
	local a = basePart(Vector3.new(0.2, 0.2, 0.2), CFrame.new(from), color)
	local b = basePart(Vector3.new(0.2, 0.2, 0.2), CFrame.new(to), color)
	a.Transparency = 1
	b.Transparency = 1
	local att0 = Instance.new("Attachment")
	att0.Parent = a
	local att1 = Instance.new("Attachment")
	att1.Parent = b
	local beam = Instance.new("Beam")
	beam.Name = name or "FxBeam"
	beam.Attachment0 = att0
	beam.Attachment1 = att1
	local image, custom = tex(texName)
	beam.Texture = image
	beam.Width0 = w0 or 0.55
	beam.Width1 = w1 or 0.16
	beam.Color = ColorSequence.new(color)
	beam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.75, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	beam.FaceCamera = true
	beam.LightEmission = 0.65
	beam.Segments = custom and 10 or 6
	beam.TextureSpeed = custom and 1.4 or 0.4
	beam.Parent = a
	Debris:AddItem(a, 0.7)
	Debris:AddItem(b, 0.7)
	return beam
end

local function calm()
	local lp = Players.LocalPlayer
	return lp and lp:GetAttribute("ReducedMotion") == true
end

local fovToken = 0
function M.kick(pos, mag, fovAdd)
	if calm() or typeof(pos) ~= "Vector3" then return end
	local cam = Workspace.CurrentCamera
	local lp = Players.LocalPlayer
	local root = lp and lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	if not cam or not root then return end
	if (root.Position - pos).Magnitude > 55 then return end
	fovToken += 1
	local token = fovToken
	local base = cam.FieldOfView
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		if token ~= fovToken then
			conn:Disconnect()
			return
		end
		local t = os.clock() - t0
		if t > 0.2 then
			conn:Disconnect()
			cam.FieldOfView = base
			return
		end
		local k = 1 - t / 0.2
		local jx = (math.noise(t * 48) - 0.5) * (mag or 0.6) * k
		local jy = (math.noise(t * 48, 3) - 0.5) * (mag or 0.6) * k
		cam.CFrame = cam.CFrame * CFrame.new(jx, jy, 0)
		cam.FieldOfView = base + (fovAdd or 8) * k
	end)
end

function M.flash(pos, color)
	if typeof(pos) ~= "Vector3" then return end
	local host = basePart(Vector3.new(0.3, 0.3, 0.3), CFrame.new(pos), Color3.new(1, 1, 1))
	host.Transparency = 1
	local light = Instance.new("PointLight")
	light.Brightness = 8
	light.Range = 18
	light.Color = color or Color3.new(1, 1, 1)
	light.Parent = host
	local burst = Instance.new("Highlight")
	burst.FillColor = Color3.new(1, 1, 1)
	burst.FillTransparency = 0
	burst.OutlineTransparency = 1
	burst.Parent = host
	puff(pos, "flip_star_flash", color or COL.white, 10, 16)
	Debris:AddItem(host, 0.16)
end

function M.sparks(pos, color, n, texture)
	puff(pos, texture or "flip_spark_burst", color or COL.gold, n or 12, 14)
end

function M.debris(pos, color, n)
	if typeof(pos) ~= "Vector3" then return end
	local count = n or 8
	for i = 1, count do
		local ang = (i / count) * math.pi * 2
		local chunk = Instance.new("Part")
		chunk.Size = Vector3.new(0.45, 0.28, 0.38)
		chunk.Color = color or COL.rock
		chunk.Material = Enum.Material.Slate
		chunk.Transparency = 0
		chunk.Anchored = false
		chunk.CanCollide = false
		chunk.CanQuery = false
		chunk.CanTouch = false
		chunk.CFrame = CFrame.new(pos + Vector3.new(0, 0.4, 0))
		chunk.AssemblyLinearVelocity = Vector3.new(math.cos(ang) * 22, 16 + (i % 3) * 4, math.sin(ang) * 22)
		chunk.AssemblyAngularVelocity = Vector3.new(8, 4, 2)
		chunk.Parent = folder()
		TweenService:Create(chunk, SHRINK, { Size = Vector3.new(0.05, 0.05, 0.05), Transparency = 1 }):Play()
		Debris:AddItem(chunk, 0.7)
	end
end

function M.cast(pos, color)
	if typeof(pos) ~= "Vector3" then return end
	decal(pos, "rune_a", color or COL.gold, 3.4, 0)
end

function M.crackLinger(pos, color, wide)
	if typeof(pos) ~= "Vector3" then return end
	local g = groundAt(pos) or pos
	local size = wide or 12
	local p = basePart(Vector3.new(size, 0.05, size), CFrame.new(g + Vector3.new(0, 0.06, 0)), color or COL.gold)
	p.Transparency = 1
	local d = Instance.new("Decal")
	d.Name = "ground_crack"
	d.Face = Enum.NormalId.Top
	d.Texture = tex("ground_crack")
	d.Color3 = color or COL.gold
	d.Transparency = 0
	d.Parent = p
	TweenService:Create(d, TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 1 }):Play()
	Debris:AddItem(p, 1.5)
end

function M.swingTrail(host, color)
	if typeof(host) ~= "Instance" or not host:IsA("BasePart") then return end
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 1.1, 0)
	a0.Parent = host
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.2, 0)
	a1.Parent = host
	local tr = Instance.new("Trail")
	tr.Name = "SwingTrail"
	tr.Attachment0 = a0
	tr.Attachment1 = a1
	tr.Texture = tex("slash_strip")
	tr.Color = ColorSequence.new(color or COL.white)
	tr.Lifetime = 0.22
	tr.LightEmission = 1
	tr.MinLength = 0.05
	tr.WidthScale = NumberSequence.new(1.4)
	tr.Parent = host
	Debris:AddItem(tr, 0.4)
	Debris:AddItem(a0, 0.45)
	Debris:AddItem(a1, 0.45)
end

-- Four to six layers: flash, dark rim, bright mesh, sparks, smoke, crack, debris, shake.
function M.impact(pos, color)
	if typeof(pos) ~= "Vector3" then return end
	local tint = color or COL.gold
	local dark = Color3.new(tint.R * 0.25, tint.G * 0.25, tint.B * 0.25)
	M.flash(pos, Color3.new(1, 1, 1))
	decal(pos, "impact_burst", Color3.new(1, 1, 1), 8, 0)
	meshFx("shockwave_torus", Vector3.new(11, 0.7, 11), CFrame.new((groundAt(pos) or pos) + Vector3.new(0, 0.15, 0)), dark, "shockwave_ring")
	meshFx("shockwave_torus", Vector3.new(8.5, 0.45, 8.5), CFrame.new((groundAt(pos) or pos) + Vector3.new(0, 0.35, 0)), tint, "shockwave_ring")
	meshFx("slash_arc_h", Vector3.new(7.5, 0.5, 3.6), CFrame.new(pos + Vector3.new(0, 1.6, 0)), tint, "slash_strip")
	puff(pos, "flip_spark_burst", tint, 18, 22)
	puff(pos, "flip_star_flash", COL.white, 12, 16)
	puff(pos, "flip_smoke_puff", dark, 10, 6)
	M.crackLinger(pos, tint, 14)
	M.debris(pos, COL.rock, 8)
	M.kick(pos, 0.9, 10)
	if not calm() then
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "R20Pulse"
		cc.Brightness = 0.18
		cc.Contrast = 0.15
		cc.TintColor = Color3.new(1, 0.94, 0.88)
		cc.Parent = game:GetService("Lighting")
		Debris:AddItem(cc, 0.1)
	end
end

function M.ending(pos, color)
	if typeof(pos) ~= "Vector3" then return end
	decal(pos, "glow_dot", color or COL.white, 1.6, 0.8)
end

function M.rope(from, to, color, hold)
	if typeof(from) ~= "Vector3" or typeof(to) ~= "Vector3" then return end
	local tint = color or COL.teal
	local delta = to - from
	if delta.Magnitude > 0.2 then
		meshFx("beam_tube", Vector3.new(delta.Magnitude, 0.35, 0.35), CFrame.lookAt(from:Lerp(to, 0.5), to), tint, "beam_spiral")
	end
	local beam = beamBetween(from, to, "beam_spiral", tint, 0.28, 0.12, "GrappleRope")
	if beam then
		task.delay(hold or 0.45, function()
			if beam.Parent then
				TweenService:Create(beam, SHRINK, { Width0 = 0.02, Width1 = 0.02 }):Play()
			end
		end)
	end
end

function M.ring(pos, color, diameter)
	decal(pos, "shockwave_ring", color or COL.gold, diameter or 8, 0)
	local g = groundAt(pos) or pos
	meshFx("shockwave_torus", Vector3.new(diameter or 8, 0.4, diameter or 8), CFrame.new(g + Vector3.new(0, 0.2, 0)), color or COL.gold, "shockwave_ring")
	meshFx("spin_ring", Vector3.new(diameter or 8, 0.35, diameter or 8), CFrame.new(g + Vector3.new(0, 0.45, 0)), color or COL.gold, "ring_halo")
end

function M.rune(pos, color, diameter, fill)
	local p = decal(pos, "rune_b", color or COL.gold, 0.4, 0)
	if p then
		TweenService:Create(p, TweenInfo.new(fill or 0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
			Size = Vector3.new(diameter or 6, 0.05, diameter or 6),
		}):Play()
	end
end

function M.cracks(pos, color, radius)
	for i = 1, 4 do
		decal(pos, "ground_crack", color or COL.gold, (radius or 6) * (0.55 + i * 0.1), i * 0.7)
	end
end

function M.bolt(from, to, color)
	if typeof(from) ~= "Vector3" or typeof(to) ~= "Vector3" then return end
	local tint = color or COL.cyan
	beamBetween(from, to, "flip_lightning", tint, 0.7, 0.2, "Lightning")
	local mid = from:Lerp(to, 0.5) + Vector3.new(0.6, 0.4, 0)
	beamBetween(from, mid, "flip_lightning", tint, 0.35, 0.2, "LightningJag")
	beamBetween(mid, to, "flip_lightning", COL.white, 0.22, 0.1, "LightningCore")
end

function M.debrisHighlight(model, color, dur)
	if typeof(model) ~= "Instance" then return end
	local h = Instance.new("Highlight")
	h.FillColor = color or Color3.new(1, 1, 1)
	h.FillTransparency = 0
	h.OutlineColor = Color3.new(1, 1, 1)
	h.OutlineTransparency = 1
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Parent = model
	Debris:AddItem(h, dur or 0.12)
end

local function rootOf(char)
	if typeof(char) ~= "Instance" then return nil end
	if char:IsA("Model") then
		return char:FindFirstChild("HumanoidRootPart")
	end
	return nil
end

function M.crescent(pos, color)
	if typeof(pos) ~= "Vector3" then return end
	local g = groundAt(pos) or pos
	meshFx("slash_arc_h", Vector3.new(8.4, 0.55, 4.2), CFrame.new(g + Vector3.new(0, 1.8, 0)) * CFrame.Angles(0, 0.4, math.rad(70)), color or COL.gold, "slash_strip")
	meshFx("slash_arc_v", Vector3.new(0.55, 6.2, 3.2), CFrame.new(g + Vector3.new(0.8, 2.2, 0)) * CFrame.Angles(0.2, -0.6, 0.4), color or COL.white, "slash_eroded")
end

function M.spiral(from, to, color)
	if typeof(from) ~= "Vector3" or typeof(to) ~= "Vector3" then return end
	local tint = color or COL.cyan
	beamBetween(from, to, "wind_streak", tint, 0.4, 0.15, "SpiralBeam")
	for i = 1, 4 do
		local at = from:Lerp(to, i / 4)
		meshFx("spiral_beam", Vector3.new(0.8, 0.8, 0.8), CFrame.new(at) * CFrame.Angles(i, 0.6, 0), tint, "beam_spiral")
	end
end

function M.spikes(pos, color)
	if typeof(pos) ~= "Vector3" then return end
	local g = groundAt(pos) or pos
	for i = 1, 6 do
		local ang = (i / 6) * math.pi * 2
		local at = g + Vector3.new(math.cos(ang) * 2.2, 1.1, math.sin(ang) * 2.2)
		meshFx("spike_shard", Vector3.new(0.45, 2.4, 0.45), CFrame.new(at) * CFrame.Angles(0.2, ang, 0), color or COL.ice, "glow_dot")
	end
end

function M.brickBurst(pos, color)
	M.debris(pos, color or COL.ice, 8)
	puff(pos, "flip_smoke_puff", color or COL.ice, 8, 8)
end

function M.ascend(pos, color)
	if typeof(pos) ~= "Vector3" then return end
	for i = 1, 3 do
		meshFx("spin_ring", Vector3.new(1.2 + i, 0.2, 1.2 + i), CFrame.new(pos + Vector3.new(0, i * 1.1, 0)) * CFrame.Angles(0, i, math.rad(90)), color or COL.gold, "ring_halo")
	end
end

function M.bubbleDome(char, dur)
	local root = rootOf(char)
	if not root then return end
	local life = dur or 8
	local facets = {}
	for i = 1, 8 do
		local ang = (i / 8) * math.pi * 2
		local elev = (i % 2 == 0) and 1.2 or 2.3
		local at = root.Position + Vector3.new(math.cos(ang) * 3.1, elev, math.sin(ang) * 3.1)
		local facet = meshFx("bubble_sphere", Vector3.new(1.5, 1.5, 0.4), CFrame.lookAt(at, root.Position), COL.cyan, "facet_hex")
		if facet then
			holdThenShrink(facet, facet.Size, life)
			facets[#facets + 1] = { part = facet, ang = ang, elev = elev }
		end
	end
	local t0 = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		if os.clock() - t0 > life or not root.Parent then
			conn:Disconnect()
			return
		end
		for _, f in ipairs(facets) do
			if f.part.Parent then
				local at = root.Position + Vector3.new(math.cos(f.ang) * 3.1, f.elev, math.sin(f.ang) * 3.1)
				f.part.CFrame = CFrame.lookAt(at, root.Position)
			end
		end
	end)
end

function M.bonk(char)
	local r = rootOf(char)
	local pos = r and r.Position or char
	if typeof(pos) ~= "Vector3" then return end
	M.crescent(pos, COL.gold)
	M.cracks(pos, COL.cyan, 7)
	M.debris(pos, COL.rock, 8)
	puff(pos, "flip_star_flash", COL.cyan, 14, 18)
	M.flash(pos, COL.cyan)
	M.kick(pos, 0.7, 7)
	M.debrisHighlight(char, COL.orange, 0.1)
end

function M.boomBlast(pos, radius)
	if typeof(pos) ~= "Vector3" then return end
	local g = groundAt(pos) or pos
	meshFx("bubble_sphere", Vector3.new(radius or 8, radius or 8, radius or 8), CFrame.new(g + Vector3.new(0, 1.2, 0)), COL.crimson, "facet_hex")
	decal(pos, "shockwave_ring", COL.gold, (radius or 8) * 1.4, 0.2)
	M.cracks(pos, COL.gold, radius or 8)
	M.debris(pos, COL.rock, 10)
	puff(pos, "flip_smoke_puff", COL.gold, 16, 10)
	M.flash(pos, COL.gold)
	M.kick(pos, 1.1, 12)
end

function M.boomFuse(pos, dur)
	if typeof(pos) ~= "Vector3" then return end
	M.rune(pos, COL.gold, 5, dur or 0.5)
	puff(pos, "flip_spark_burst", COL.gold, 6, 4)
end

function M.glove(from, to, victim)
	if typeof(from) ~= "Vector3" or typeof(to) ~= "Vector3" then return end
	local fist = meshFx("bubble_sphere", Vector3.new(2.8, 2.8, 2.8), CFrame.new(from), COL.red, "facet_hex")
	if fist then
		M.swingTrail(fist, COL.gold)
		TweenService:Create(fist, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = CFrame.new(to) }):Play()
	end
	meshFx("slash_arc_v", Vector3.new(3.2, 3.2, 1.1), CFrame.lookAt(to, to + (to - from)), COL.red, "impact_burst")
	M.impact(to, COL.gold)
	M.debrisHighlight(victim, COL.red, 0.1)
	beamBetween(from, to, "slash_strip", COL.gold, 0.7, 0.2, "GloveSpring")
end

function M.thunderTell(pos)
	if typeof(pos) ~= "Vector3" then return end
	M.rune(pos, COL.cyan, 5, 0.24)
end

function M.thunderHit(from, to)
	local a = typeof(from) == "Vector3" and from or (rootOf(from) and rootOf(from).Position)
	local b = typeof(to) == "Vector3" and to or a
	if a and b then
		M.bolt(a, b, COL.cyan)
	end
	if typeof(b) == "Vector3" then
		decal(b, "ground_crack", COL.cyan, 6, 0.5)
		M.debris(b, COL.ice, 7)
		puff(b, "flip_lightning", COL.cyan, 14, 18)
		M.flash(b, Color3.new(1, 1, 1))
		M.kick(b, 0.7, 8)
	end
end

function M.stomp(pos, radius)
	if typeof(pos) ~= "Vector3" then return end
	M.spikes(pos, COL.lava)
	M.cracks(pos, COL.lava, radius or 12)
	decal(pos, "shockwave_ring", COL.yellow, (radius or 12) * 1.3, 0)
	M.debris(pos, COL.rock, 10)
	puff(pos, "flip_star_flash", COL.yellow, 12, 14)
	M.flash(pos, COL.gold)
	M.kick(pos, 1.2, 11)
end

function M.rocket(char, look, dist)
	local r = rootOf(char)
	if not r or typeof(look) ~= "Vector3" then return end
	local dir = Vector3.new(look.X, 0, look.Z)
	if dir.Magnitude < 0.05 then return end
	dir = dir.Unit
	local length = dist or 24
	for i = 1, 5 do
		local at = r.Position + dir * (length * i / 5)
		beamBetween(at, at + dir * 2.2, "impact_burst", COL.lava, 0.8, 0.15, "RocketFlame")
		decal(at, "ground_crack", COL.rock, 1.8, i)
	end
	puff(r.Position, "flip_smoke_puff", COL.lava, 10, 8)
	M.flash(r.Position, COL.gold)
	M.kick(r.Position, 0.45, 6)
end

function M.grapple(from, to, dest, mode)
	local latch = typeof(to) == "Vector3" and to or dest
	M.rope(from, typeof(dest) == "Vector3" and dest or latch, COL.teal, 0.45)
	if typeof(from) == "Vector3" and typeof(latch) == "Vector3" then
		M.bolt(from, latch, COL.teal)
	end
	if typeof(latch) == "Vector3" then
		decal(latch, "rune_c", COL.gold, 3.5, 0.6)
		M.debris(latch, COL.rock, 5)
		M.flash(latch, COL.gold)
		M.kick(latch, mode == "yank" and 0.7 or 0.45, 6)
	end
end

function M.blink(from, to)
	for _, pos in ipairs({ from, to }) do
		if typeof(pos) == "Vector3" then
			M.spikes(pos, COL.purple)
			decal(pos, "rune_b", COL.gold, 4, 0.4)
			puff(pos, "flip_spark_burst", COL.gold, 10, 12)
			M.flash(pos, COL.purple)
		end
	end
	if typeof(from) == "Vector3" and typeof(to) == "Vector3" then
		beamBetween(from, to, "glow_dot", COL.purple, 0.4, 0.1, "BlinkLine")
		M.kick(from, 0.4, 10)
	end
end

function M.pad(pos)
	decal(pos, "rune_a", COL.pink, 5, 0)
end

function M.padPop(pos)
	if typeof(pos) ~= "Vector3" then return end
	meshFx("spiral_beam", Vector3.new(1.4, 3.2, 1.4), CFrame.new((groundAt(pos) or pos) + Vector3.new(0, 1.4, 0)), COL.gold, "beam_spiral")
	decal(pos, "shockwave_ring", COL.pink, 7, 0.2)
	M.debris(pos, COL.pink, 6)
	M.flash(pos, COL.gold)
	M.kick(pos, 0.5, 6)
end

function M.banana(pos)
	decal(pos, "rune_c", COL.yellow, 3.2, 0.8)
end

function M.bananaSlip(pos, model)
	if typeof(pos) == "Vector3" then
		for i = 1, 3 do
			meshFx("slash_arc_h", Vector3.new(0.4, 0.4, 2.2), CFrame.new(pos + Vector3.new(0, 1, 0)) * CFrame.Angles(0, i, 0.6), COL.yellow, "slash_eroded")
		end
		puff(pos, "flip_spark_burst", COL.yellow, 8, 10)
		M.flash(pos, COL.yellow)
	end
	M.debrisHighlight(model, COL.yellow, 0.2)
end

function M.snap(pos, model)
	if typeof(pos) == "Vector3" then
		meshFx("slash_arc_h", Vector3.new(2.2, 0.3, 1.2), CFrame.new((groundAt(pos) or pos) + Vector3.new(0, 0.5, 0)), Color3.fromRGB(180, 184, 190), "slash_strip")
		decal(pos, "ground_crack", Color3.fromRGB(220, 48, 48), 4, 0.3)
		M.debris(pos, Color3.fromRGB(140, 144, 150), 5)
		M.flash(pos, Color3.fromRGB(220, 48, 48))
		M.kick(pos, 0.4, 4)
	end
	M.debrisHighlight(model, Color3.fromRGB(220, 48, 48), 0.15)
end

function M.springPop(pos)
	if typeof(pos) ~= "Vector3" then return end
	meshFx("spiral_beam", Vector3.new(1.2, 5, 1.2), CFrame.new((groundAt(pos) or pos) + Vector3.new(0, 2.2, 0)), COL.gold, "beam_spiral")
	decal(pos, "shockwave_ring", Color3.fromRGB(150, 72, 220), 6, 0)
	M.debris(pos, Color3.fromRGB(150, 72, 220), 8)
	M.flash(pos, COL.gold)
	M.kick(pos, 0.8, 8)
end

function M.fakeBoom(pos, radius)
	M.boomBlast(pos, radius or 8)
	if typeof(pos) == "Vector3" then
		meshFx("bubble_sphere", Vector3.new(2.2, 2.2, 2.2), CFrame.new(pos + Vector3.new(0, 1, 0)), COL.pink, "facet_hex")
	end
end

function M.giant(char, dur)
	local r = rootOf(char)
	if r then
		decal(r.Position, "rune_a", COL.green, 7, 0)
		puff(r.Position, "flip_smoke_puff", COL.green, 12, 6)
		M.flash(r.Position, COL.green)
	end
	M.debrisHighlight(char, COL.green, math.min(dur or 8, 8))
end

function M.bubblePop(model, pos)
	local at = typeof(pos) == "Vector3" and pos or (rootOf(model) and rootOf(model).Position)
	if not at then return end
	meshFx("bubble_sphere", Vector3.new(6, 6, 6), CFrame.new(at), COL.cyan, "facet_hex")
	decal(at, "shockwave_ring", COL.white, 7, 0.5)
	M.debris(at, COL.ice, 8)
	puff(at, "flip_spark_burst", COL.cyan, 12, 14)
	M.flash(at, Color3.new(1, 1, 1))
	M.kick(at, 0.6, 7)
end

function M.speed(char, dur)
	local r = rootOf(char)
	if not r then return end
	M.flash(r.Position, COL.cyan)
	local t0 = os.clock()
	local nextLine = t0
	local conn
	conn = RunService.Heartbeat:Connect(function()
		if os.clock() - t0 > (dur or 5) or not r.Parent then
			conn:Disconnect()
			return
		end
		local now = os.clock()
		if now < nextLine then return end
		nextLine = now + 0.14
		local back = r.Position + r.CFrame.LookVector * -1.4
		beamBetween(r.Position, back, "wind_streak", COL.cyan, 0.35, 0.05, "SpeedStreak")
	end)
end

function M.wings(char)
	M.debrisHighlight(char, COL.gold, 0.4)
	local r = rootOf(char)
	if r then
		M.ascend(r.Position, COL.gold)
		puff(r.Position + Vector3.new(0, 2, 0), "flip_spark_burst", COL.gold, 8, 6)
	end
end

function M.wingsSave(char, pos)
	local at = typeof(pos) == "Vector3" and pos or (rootOf(char) and rootOf(char).Position)
	if not at then return end
	M.ascend(at, COL.gold)
	puff(at, "flip_star_flash", COL.white, 12, 10)
	M.flash(at, COL.gold)
	M.kick(at, 0.5, 8)
	M.debrisHighlight(char, COL.gold, 0.4)
end

function M.wall(pos, look)
	if typeof(pos) ~= "Vector3" then return end
	decal(pos, "rune_c", COL.ice, 8, 0.2)
	M.spikes(pos, COL.ice)
	M.flash(pos, COL.ice)
	M.brickBurst(pos, COL.ice)
end

function M.meteorTell(pos, radius, delay)
	if typeof(pos) ~= "Vector3" then return end
	M.rune(pos, COL.lava, (radius or 11) * 2, delay or 1.2)
end

function M.meteorHit(pos, radius)
	if typeof(pos) ~= "Vector3" then return end
	local rock = meshFx("rock_chunk", Vector3.new(3.2, 3.2, 3.2), CFrame.new(pos + Vector3.new(0, 18, 0)), Color3.fromRGB(48, 36, 40), "ground_crack")
	if rock then
		TweenService:Create(rock, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			CFrame = CFrame.new(pos + Vector3.new(0, 1.2, 0)),
		}):Play()
	end
	task.delay(0.12, function()
		M.cracks(pos, COL.lava, radius or 10)
		decal(pos, "shockwave_ring", COL.gold, (radius or 11) * 2, 0.4)
		M.debris(pos, COL.rock, 12)
		puff(pos, "flip_star_flash", COL.lava, 16, 12)
		M.flash(pos, COL.gold)
		M.kick(pos, 1.4, 14)
		if rock then rock:Destroy() end
	end)
end

function M.fan(origin, look, length, dur)
	if typeof(origin) ~= "Vector3" or typeof(look) ~= "Vector3" then return end
	local dir = Vector3.new(look.X, 0, look.Z)
	if dir.Magnitude < 0.05 then return end
	dir = dir.Unit
	local len = length or 24
	local mid = origin + dir * (len * 0.45) + Vector3.new(0, 1.2, 0)
	for i = 1, 3 do
		local side = (i - 2) * 1.6
		local panel = meshFx("tornado_cone", Vector3.new(1.2, 3.2, len * 0.45), CFrame.lookAt(mid, mid + dir) * CFrame.new(side, 0, 0), COL.green, "swirl_streaks")
		if panel then
			panel.Name = "WindVolume"
			holdThenShrink(panel, panel.Size, dur or 1.6)
		end
	end
	beamBetween(origin, origin + dir * len, "wind_streak", COL.green, 1.4, 2.4, "WindCone")
	decal(origin, "rune_a", COL.green, 6, 0)
	puff(origin, "flip_smoke_puff", COL.green, 10, 8)
	M.flash(origin, COL.white)
	M.kick(origin, 0.55, 6)
end

function M.selfHop(up)
	local lp = Players.LocalPlayer
	local r = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	if not r then return end
	local v = r.AssemblyLinearVelocity
	r.AssemblyLinearVelocity = Vector3.new(v.X, up or 60, v.Z)
end

function M.selfZip(dest, dur)
	local lp = Players.LocalPlayer
	local r = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	if not r or typeof(dest) ~= "Vector3" then return end
	local from = r.Position
	local t0 = os.clock()
	local T = dur or 0.35
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local t = (os.clock() - t0) / T
		if t >= 1 or not r.Parent then
			conn:Disconnect()
			if r.Parent then
				r.CFrame = CFrame.new(dest, dest + r.CFrame.LookVector)
				r.AssemblyLinearVelocity = Vector3.new()
			end
			return
		end
		local s = 1 - (1 - t) * (1 - t)
		r.CFrame = CFrame.new(from:Lerp(dest, s), dest)
	end)
end

function M.flourish(action, a, b, c)
	local function at(v)
		if typeof(v) == "Vector3" then return v end
		local r = rootOf(v)
		if r then return r.Position end
		if typeof(v) == "Instance" and v:IsA("BasePart") then return v.Position end
		return nil
	end
	local here = at(a)
	if action == "bonk" or action == "glove" then
		M.crescent(here, COL.gold)
		if here then decal(here, "ground_crack", COL.gold, 6, 0.2) end
	elseif action == "boomThrow" then
		M.spiral(here, at(b) or (here and here + Vector3.new(0, 0, -8)), COL.crimson)
	elseif action == "thunderTell" or action == "thunderHit" then
		local there = at(b)
		if here and there then M.spiral(here, there, COL.cyan) end
		if here and there then M.bolt(here, there, COL.cyan) end
	elseif action == "wall" then
		M.spikes(here, COL.ice)
	elseif action == "wallBreak" then
		M.brickBurst(here, COL.ice)
	elseif action == "wings" or action == "wingsSave" then
		M.ascend(here or at(b), COL.gold)
	elseif action == "bubble" then
		M.bubbleDome(a, b)
	elseif action == "meteorTell" or action == "stompHop" or action == "spring" or action == "pad" then
		if here then decal(here, "rune_a", COL.gold, 7, 0.35) end
	elseif action == "meteorHit" or action == "stompSlam" then
		M.debris(here, COL.rock, 8)
	end
end

local function beatPos(v)
	if typeof(v) == "Vector3" then return v end
	local r = rootOf(v)
	if r then return r.Position end
	return nil
end

-- Motor poses. Transform carries the motion. C0 is put back when the tool is gone.
local savedC0 = setmetatable({}, { __mode = "k" })
local tracks = {}
local held = {}
local recent = {}

local function findMotor(char, name)
	local names = (Anims.ALIASES and Anims.ALIASES[name]) or { name }
	for _, alias in ipairs(names) do
		local motor = char:FindFirstChild(alias, true)
		if motor and motor:IsA("Motor6D") then
			return motor
		end
	end
	return nil
end

local function restoreChar(char)
	if typeof(char) ~= "Instance" then return end
	for _, name in ipairs(Anims.JOINTS) do
		local motor = findMotor(char, name)
		if motor then
			motor.Transform = CFrame.new()
			if savedC0[motor] then
				motor.C0 = savedC0[motor]
				savedC0[motor] = nil
			end
		end
	end
	held[char] = nil
end

local function applyAngles(char, angles)
	for _, name in ipairs(Anims.JOINTS) do
		local ang = angles[name]
		local motor = findMotor(char, name)
		if motor and ang then
			if not savedC0[motor] then
				savedC0[motor] = motor.C0
			end
			motor.C0 = savedC0[motor]
			motor.Transform = CFrame.Angles(math.rad(ang[1]), math.rad(ang[2]), math.rad(ang[3]))
		end
	end
end

local function resolveStyle(style)
	if type(style) ~= "string" then return nil end
	if Anims.STYLES[style] then return style end
	return Anims.styleForAction(style) or Anims.SLUG_STYLE[style]
end

function M.playPose(char, style)
	if typeof(char) ~= "Instance" then return end
	style = resolveStyle(style)
	if not style then return end
	local now = os.clock()
	local prev = recent[char]
	if prev and prev.style == style and now - prev.t < 0.4 then return end
	recent[char] = { style = style, t = now }
	tracks[char] = { style = style, index = 1, t0 = now }
	local tool = char:FindFirstChildOfClass("Tool")
	local mesh = tool and tool:FindFirstChild("Mesh")
	if mesh and mesh:IsA("BasePart") then
		M.swingTrail(mesh, COL.gold)
	end
	local lp = Players.LocalPlayer
	if lp and char == lp.Character then
		local ev = game:GetService("ReplicatedStorage"):FindFirstChild("Roster20Anim")
		if ev then
			ev:FireServer(style)
		end
	end
end

local function zeroAngles()
	local z = {}
	for _, name in ipairs(Anims.JOINTS) do
		z[name] = { 0, 0, 0 }
	end
	return z
end

local function stepMotors()
	local now = os.clock()
	local busy = {}
	for char, tr in pairs(tracks) do
		if not char.Parent then
			restoreChar(char)
			tracks[char] = nil
		else
			busy[char] = true
			local seq = Anims.SEQUENCE
			local step = seq[tr.index]
			local prevPhase = tr.index == 1 and "equip" or seq[tr.index - 1].phase
			local alpha = Anims.ease(step.ease, math.clamp((now - tr.t0) / step.dur, 0, 1))
			local fromA = Anims.angles(tr.style, prevPhase)
			local toA = Anims.angles(tr.style, step.phase)
			local blended = {}
			for _, joint in ipairs(Anims.JOINTS) do
				blended[joint] = Anims.blend(fromA[joint], toA[joint], alpha)
			end
			applyAngles(char, blended)
			local tool = char:FindFirstChildOfClass("Tool")
			local mesh = tool and tool:FindFirstChild("Mesh")
			if mesh and mesh:IsA("BasePart") then
				if mesh:GetAttribute("R20BaseX") == nil then
					mesh:SetAttribute("R20BaseX", mesh.Size.X)
					mesh:SetAttribute("R20BaseY", mesh.Size.Y)
					mesh:SetAttribute("R20BaseZ", mesh.Size.Z)
				end
				local stretch, squash = 1, 1
				if step.phase == "windup" then
					stretch, squash = 0.82, 1.12
				elseif step.phase == "snap" or step.phase == "hold" then
					stretch, squash = 1.28, 0.82
				end
				mesh.Size = Vector3.new(mesh:GetAttribute("R20BaseX") * squash, mesh:GetAttribute("R20BaseY") * stretch, mesh:GetAttribute("R20BaseZ") * squash)
			end
			if now - tr.t0 >= step.dur then
				tr.index += 1
				tr.t0 = now
				if tr.index > #seq then
					if mesh and mesh:IsA("BasePart") and mesh:GetAttribute("R20BaseX") then
						mesh.Size = Vector3.new(mesh:GetAttribute("R20BaseX"), mesh:GetAttribute("R20BaseY"), mesh:GetAttribute("R20BaseZ"))
					end
					tracks[char] = nil
				end
			end
		end
	end
	for _, pl in ipairs(Players:GetPlayers()) do
		local char = pl.Character
		if char and not busy[char] then
			local tool = char:FindFirstChildOfClass("Tool")
			local worn = tool and tool:GetAttribute("Roster20") == true
			if worn and tool:GetAttribute("R20Attach") ~= "feet" then
				local style = resolveStyle(tool:GetAttribute("R20Pose")) or "melee"
				local state = held[char]
				if not state or state.style ~= style then
					state = { style = style, t0 = now }
					held[char] = state
				end
				local u = math.clamp((now - state.t0) / 0.16, 0, 1)
				local alpha = Anims.ease("QuintOut", u)
				local equip = Anims.angles(style, "equip")
				local sway = Anims.sway(style, now)
				local blended = {}
				local start = zeroAngles()
				for _, joint in ipairs(Anims.JOINTS) do
					local posed = Anims.blend(equip[joint], sway[joint], math.clamp(u, 0, 1))
					blended[joint] = Anims.blend(start[joint], posed, alpha)
				end
				applyAngles(char, blended)
			elseif held[char] then
				restoreChar(char)
			end
		end
	end
end

RunService.RenderStepped:Connect(function()
	stepMotors()
end)

local function characterOf(v)
	if typeof(v) ~= "Instance" then return nil end
	if v:IsA("Player") then return v.Character end
	if v:IsA("Model") and v:FindFirstChildOfClass("Humanoid") then return v end
	return nil
end

function M.play(action, a, b, c, d)
	if action == "anim" then
		M.playPose(characterOf(a) or a, b)
		return
	end
	local actor = characterOf(a) or characterOf(b)
	local style = Anims.styleForAction(action)
	if actor and style then
		M.playPose(actor, style)
	end
	M.flourish(action, a, b, c)
	local here = beatPos(a) or beatPos(b)
	local there = beatPos(b) or here
	if action == "giant" or action == "speed" then
		M.cast(here, COL.green)
		M.impact(here, COL.gold)
		M.ending(here, COL.green)
	elseif action == "boomThrow" or action == "stompHop" or action == "pad" or action == "banana" or action == "spring" or action == "fake" or action == "bubble" or action == "thunderTell" or action == "wings" then
		M.cast(here, COL.gold)
	elseif action == "blink" or action == "grapple" then
		M.cast(here, COL.teal)
		M.impact(there, COL.gold)
		M.ending(there, COL.teal)
	elseif action == "boomBlast" or action == "thunderHit" or action == "stompSlam" or action == "padPop" or action == "bananaSlip" or action == "springPop" or action == "fakeBoom" or action == "bubblePop" or action == "glove" or action == "wall" or action == "wingsSave" then
		M.impact(here, COL.white)
		M.ending(here, COL.gold)
	elseif action == "fan" then
		M.cast(here, COL.green)
		M.impact(here, COL.white)
	elseif action == "fanEnd" then
		M.ending(here, COL.green)
	end
	if action == "boomThrow" then
		if typeof(a) == "Vector3" then
			M.sparks(a, COL.gold, 6)
			local bomb = meshFx("bubble_sphere", Vector3.new(2.8, 2.8, 2.8), CFrame.new(a), COL.crimson, "facet_hex")
			if bomb then
				M.swingTrail(bomb, COL.gold)
				local vel = (typeof(b) == "Vector3") and b or Vector3.new(0, 24, -30)
				TweenService:Create(bomb, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					CFrame = CFrame.new(a + vel * 0.28),
				}):Play()
			end
		end
	elseif action == "boomBounce" then
		if typeof(a) == "Vector3" then M.ring(a, COL.gold, 3) end
	elseif action == "boomFuse" then
		M.boomFuse(a, b)
	elseif action == "boomBlast" then
		M.boomBlast(a, b)
	elseif action == "glove" then
		M.glove(a, b, c)
	elseif action == "thunderTell" then
		M.thunderTell(a)
	elseif action == "thunderHit" then
		M.thunderHit(a, b)
	elseif action == "stompHop" then
		M.debrisHighlight(a, COL.yellow, 0.3)
	elseif action == "stompSlam" then
		M.stomp(a, b)
	elseif action == "grapple" then
		M.grapple(a, b, c, d)
	elseif action == "pad" then
		M.pad(a)
	elseif action == "padPop" then
		M.padPop(a)
	elseif action == "blink" then
		M.blink(a, b)
	elseif action == "banana" then
		M.banana(a)
	elseif action == "bananaSlip" then
		M.bananaSlip(a, b)
	elseif action == "spring" or action == "springTell" or action == "snapTell" then
		local diameter = (type(b) == "number" and b * 2) or 9
		local tint = (action == "snapTell") and Color3.fromRGB(220, 48, 48) or Color3.fromRGB(150, 72, 220)
		if typeof(a) == "Vector3" then M.ring(a, tint, diameter) end
	elseif action == "springPop" then
		M.springPop(a)
	elseif action == "fake" then
		if typeof(a) == "Vector3" then M.ring(a, COL.pink, 4) end
	elseif action == "fakeBoom" then
		M.fakeBoom(a, b)
	elseif action == "giant" then
		M.giant(a, b)
	elseif action == "bubble" then
		M.debrisHighlight(a, COL.cyan, 0.3)
	elseif action == "bubblePop" then
		M.bubblePop(a, b)
	elseif action == "speed" then
		M.speed(a, b)
	elseif action == "wings" then
		M.wings(a)
	elseif action == "wingsSave" then
		M.wingsSave(a, b)
	elseif action == "wall" then
		M.wall(a, b)
	elseif action == "wallBreak" then
		-- brick burst already ran in flourish
	elseif action == "selfHop" then
		M.selfHop(a)
	elseif action == "selfZip" then
		M.selfZip(a, b)
	end
end

function M.fromLegacy(action, ...)
	local args = { ... }
	if action == "melee" and args[1] == "R20_BonkHammer" then
		M.bonk(args[2])
		M.flourish("bonk", args[2])
		M.playPose(characterOf(args[2]), "heavy")
		M.cast(args[2], COL.orange)
		M.impact(args[2], COL.cyan)
		M.ending(args[2], COL.orange)
	elseif action == "dash" and args[4] == "R20_RocketDash" then
		M.rocket(args[1], args[2], args[3])
		M.playPose(characterOf(args[1]), "pistol")
		M.cast(args[1], COL.lava)
		M.impact(args[2], COL.gold)
		M.ending(args[2], COL.lava)
	elseif action == "cometMark" and args[1] == "R20_MeteorStrike" then
		M.meteorTell(args[2], args[3], args[4])
		M.flourish("meteorTell", args[2])
		M.cast(args[2], COL.lava)
	elseif action == "cometHit" and args[1] == "R20_MeteorStrike" then
		M.meteorHit(args[2], args[3])
		M.flourish("meteorHit", args[2])
		M.impact(args[2], COL.lava)
		M.ending(args[2], COL.gold)
	elseif action == "snap" and args[1] == "R20_SnapTrap" then
		M.snap(args[2], args[3])
		M.impact(args[2], Color3.fromRGB(220, 48, 48))
		M.ending(args[2], COL.gold)
	elseif action == "place" and args[1] == "R20_SnapTrap" then
		M.ring(args[2], Color3.fromRGB(220, 48, 48), 4)
		M.cast(args[2], Color3.fromRGB(220, 48, 48))
	end
end

-- No idle ring. Legendary tools get a small sparkle and nothing else.
function M.stepIdle(_dt)
	for _, pl in ipairs(Players:GetPlayers()) do
		local char = pl.Character
		if char then
			for _, child in ipairs(char:GetChildren()) do
				if child:IsA("Tool") and child:GetAttribute("Roster20") == true then
					local handle = child:FindFirstChild("Handle")
					local glow = handle and handle:FindFirstChild("PickupGlow")
					if child:GetAttribute("Rarity") == "Legendary" then
						if handle and not glow then
							local pe = Instance.new("ParticleEmitter")
							pe.Name = "PickupGlow"
							pe.Texture = tex("flip_spark_burst")
							pe.Rate = 2
							pe.Lifetime = NumberRange.new(0.35, 0.6)
							pe.Speed = NumberRange.new(0.15, 0.45)
							pe.Size = NumberSequence.new(0.08)
							pe.Transparency = NumberSequence.new(0.4)
							pe.LightEmission = 0.2
							pe.Parent = handle
						end
					elseif glow then
						glow:Destroy()
					end
				end
			end
		end
	end
end

-- Prefer a real KeyframeSequence when the live game allows registering one.
-- If RegisterKeyframeSequence is missing or rejects the clip, the Motor6D poses above still play.
task.spawn(function()
	local ok, provider = pcall(function()
		return game:GetService("AnimationClipProvider")
	end)
	if not ok or typeof(provider) ~= "Instance" then return end
	if type(provider.RegisterKeyframeSequence) ~= "function" then return end
	for style in pairs(Anims.STYLES) do
		local built, ks = pcall(Anims.spawnSequence, style)
		if built and typeof(ks) == "Instance" then
			pcall(function()
				provider:RegisterKeyframeSequence(ks)
			end)
		end
	end
end)

return M
