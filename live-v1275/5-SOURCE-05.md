# v1275 source pack 05

Dated Nov 19, 2026 reference, exported Nov 20. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0066-part-1

Path: `ReplicatedStorage/ItemSystem/ItemVFX_Roster20.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `5e5f73eda1857d67198493ffe4e05436efad690111b5d88219645dc77cd00da0`.

````lua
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
local Combat = require(parent:WaitForChild("ItemCombat"))
-- This candidate only changes heavy windup; other pose styles remain byte-for-byte in the source module.
Anims = table.clone(Anims)
Anims.STYLES = table.clone(Anims.STYLES)
Anims.STYLES.heavy = table.clone(Anims.STYLES.heavy)
Anims.STYLES.heavy.windup = table.clone(Anims.STYLES.heavy.windup)
Anims.STYLES.heavy.windup.RightShoulder = { 110, 18, 12 }
Anims.STYLES.heavy.windup.RightElbow = { 60, 0, 0 }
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
	-- POLISH: a template is a pattern to Clone, never something drawn. It used to be parented into the world folder and
	-- sat there at full size and full opacity.
	part.Transparency = 1
	part.Parent = nil
	templates[name] = part
	return part
end

-- POLISH (clip analysis): the old loader cached a MISS forever (the table entry was set to the value false). The client
-- starts before the server has finished loading the VFX models into ReplicatedStorage.Roster20VfxTemplates, so the first
-- miss poisoned the whole session and every effect fell back to the plain neon wedge ("just neon Roblox parts"). Now:
--   * InsertService:LoadAsset is server-only, so the client never calls it. It clones from the replicated folder,
--     and only falls back to CreateMeshPartAsync on the mesh id;
--   * a miss is remembered for 4 s only, then the next effect tries again.
local missUntil = {}
local function loadTemplate(name)
	local have = templates[name]
	if typeof(have) == "Instance" then
		return have
	end
	local shared = sharedTemplates()
	if shared then
		local found = shared:FindFirstChild(name)
		if found and found:IsA("MeshPart") then
			templates[name] = found
			return found
		end
	end
	if missUntil[name] and os.clock() < missUntil[name] then
		return nil
	end
	local InsertService = game:GetService("InsertService")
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
	missUntil[name] = os.clock() + 4
	return nil
end

local function presentMesh(part, size, cf, color, image, meshName, persistent)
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
	if not persistent then shrink(part, size, 0.85) end
	return part
end

local function meshFx(meshName, scaleOrSize, cf, color, texName, persistent)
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
		return presentMesh(template:Clone(), size, cf, color, image, meshName, persistent)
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
	return presentMesh(wedge, size, cf, color, image, meshName, persistent)
end

task.spawn(function()
	local models = Assets.models
	if type(models) ~= "table" then return end
	-- wait (up to 30 s) for the server to finish loading the VFX models, then pick them all up and warm the textures
	local rs = game:GetService("ReplicatedStorage")
	local shared = rs:WaitForChild("Roster20VfxTemplates", 30)
	if shared then
		local t0 = os.clock()
		while os.clock() - t0 < 30 do
			local total, done = shared:GetAttribute("Total"), shared:GetAttribute("Done")
			if type(total) == "number" and type(done) == "number" and done >= total then break end
			task.wait(0.5)
		end
	end
	local assets = {}
	for name in pairs(models) do
		local ok, got = pcall(loadTemplate, name)
		if ok and typeof(got) == "Instance" then assets[#assets + 1] = got end
	end
	-- warm every VFX texture + mesh once so the first Bounce Pad / Thunder Staff use does not hitch the frame
	local ok, CP = pcall(function() return game:GetService("ContentProvider") end)
	if ok and CP then
		local temp = {}
		if type(Assets.textures) == "table" then
			for _, id in pairs(Assets.textures) do
				if type(id) == "number" and id > 0 then
					local img = Instance.new("Decal")
					img.Texture = uri(id)
					temp[#temp + 1] = img
					assets[#assets + 1] = img
				end
			end
		end
		pcall(function() CP:PreloadAsync(assets) end)
		for _, a in ipairs(temp) do a:Destroy() end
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

-- Shared additive FOV mixer (the same block lives in SOPPolishClient). State is in _G.SOPFov so every contributor adds its own
-- offset on top of the lens instead of saving/restoring an absolute value (which drifted when hits overlapped). If another script
-- tweened the lens in between (Sprint, KnockoffFX ...) our old offset is already gone, so it is not subtracted a second time.
local FovMix = _G.SOPFov
if not FovMix then FovMix = { parts = {}, applied = 0, last = nil }; _G.SOPFov = FovMix end
local function fovSet(key, value)
	local cam = Workspace.CurrentCamera
	if not cam then return end
	FovMix.parts[key] = (value ~= 0) and value or nil
	local total = 0
	for _, v in FovMix.parts do total += v end
	local cur = cam.FieldOfView
	local base = cur
	if FovMix.last and math.abs(cur - FovMix.last) < 1e-3 then base = cur - FovMix.applied end
	cam.FieldOfView = math.clamp(base + total, 20, 120)
	FovMix.last = cam.FieldOfView
	FovMix.applied = total
end
local fovToken = 0
function M.kick(pos, mag, fovAdd)
	if calm() or (Players.LocalPlayer and Players.LocalPlayer:GetAttribute("CameraShake") == false) or typeof(pos) ~= "Vector3" then return end
	local cam = Workspace.CurrentCamera
	local lp = Players.LocalPlayer
	local root = lp and lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	if not cam or not root then return end
	if (root.Position - pos).Magnitude > 55 then return end
	fovToken += 1
	local token = fovToken
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		if token ~= fovToken or calm() or (Players.LocalPlayer and Players.LocalPlayer:GetAttribute("CameraShake") == false) then
			conn:Disconnect()
			fovSet("kick" .. token, 0)
			return
		end
		local t = os.clock() - t0
		if t > 0.2 then
			conn:Disconnect()
			fovSet("kick" .. token, 0)
			return
		end
		local k = 1 - t / 0.2
		local jx = (math.noise(t * 48) - 0.5) * (mag or 0.6) * k
		local jy = (math.noise(t * 48, 3) - 0.5) * (mag or 0.6) * k
		cam.CFrame = cam.CFrame * CFrame.new(jx, jy, 0)
		fovSet("kick" .. token, (fovAdd or 8) * k)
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
	local delta = to - from
	local len = delta.Magnitude
	if len < 0.5 then return end
	local dir = delta.Unit
	local side = dir:Cross(Vector3.yAxis)
	if side.Magnitude < 0.1 then side = Vector3.xAxis end
	side = side.Unit
	local lift = side:Cross(dir)
	-- POLISH: the staff bolt was one thin 0.2 s line. Now: a thick zig-zag with a white core, then two quick re-strikes
	-- that thin out, plus a lit flash at the middle of the bolt.
	local function fade(beam, hold)
		if not beam then return end
		task.delay(hold, function()
			if beam.Parent then
				TweenService:Create(beam, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Width0 = 0.02, Width1 = 0.02 }):Play()
			end
		end)
	end
	local function strike(width, jag)
		local pts = { from }
		local n = 6
		for i = 1, n - 1 do
			local f = i / n
			local amp = math.min(2.6, len * 0.08) * (jag and 1 or 0.4) * (1 - math.abs(f - 0.5) * 0.5)
			pts[#pts + 1] = from:Lerp(to, f) + side * ((math.random() - 0.5) * 2 * amp) + lift * ((math.random() - 0.5) * 2 * amp)
		end
		pts[#pts + 1] = to
		for i = 1, #pts - 1 do
			fade(beamBetween(pts[i], pts[i + 1], "flip_lightning", tint, width, width * 0.85, "Lightning"), 0.28)
			if jag then
				fade(beamBetween(pts[i], pts[i + 1], "flip_lightning", COL.white, width * 0.42, width * 0.36, "LightningCore"), 0.2)
			end
		end
	end
	strike(2.1, true)
	task.delay(0.07, function() strike(1.5, false) end)
	task.delay(0.15, function() strike(1.0, false) end)
	M.flash(from:Lerp(to, 0.5), tint)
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
	-- The replicated fuse carrier shows the actual radius. Keep the small item-specific spark.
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

-- Stormbreak: the fixed outline is the ground footprint. The inner disc is time, never a growing hitbox.
-- Tags keep trap/boom warnings attached to their actual replicated carrier, including late streams and moving pillars.
local dangerService = game:GetService("CollectionService")
local DANGER_TAG = "SOPDangerRing"
local dangerGuis = {}
local function dangerSurface(host, tint)
	local plate = Instance.new("SurfaceGui")
	plate.Name = "StormbreakWarning"
	plate.Face = Enum.NormalId.Top
	plate.Adornee = host
	plate.AlwaysOnTop = false
	plate.LightInfluence = 0
	plate.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	plate.CanvasSize = Vector2.new(160, 160)
	plate.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local function disc(name, size, color, alpha, z)
		local f = Instance.new("Frame")
		f.Name = name f.AnchorPoint = Vector2.new(.5,.5) f.Position = UDim2.fromScale(.5,.5)
		f.Size = UDim2.fromScale(size,size) f.BorderSizePixel = 0
		f.BackgroundColor3 = color f.BackgroundTransparency = alpha f.ZIndex = z
		local c = Instance.new("UICorner") c.CornerRadius = UDim.new(.5,0) c.Parent = f
		f.Parent = plate
		return f
	end
	local edge = disc("Boundary", .951, tint, 1, 4)
	local outline = Instance.new("UIStroke") outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	outline.Thickness = 6 outline.Color = Color3.fromRGB(25, 33, 47) outline.Parent = edge
	local lip = disc("BrightEdge", .95, tint, 1, 5)
	local line = Instance.new("UIStroke") line.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	line.Thickness = 3 line.Color = tint:Lerp(COL.white,.33) line.Parent = lip
	local fill = disc("TimeFill", .001, tint, .48, 2) fill.Visible = false
	local center = Instance.new("TextLabel") center.Name = "ArmedMark" center.AnchorPoint = Vector2.new(.5,.5)
	center.Position = UDim2.fromScale(.5,.5) center.Size = UDim2.fromScale(.31,.31)
	center.Text = "!" center.TextScaled = true center.Font = Enum.Font.FredokaOne
	center.BackgroundTransparency = 1 center.TextColor3 = COL.white center.TextStrokeColor3 = outline.Color
	center.TextStrokeTransparency = .1 center.ZIndex = 6 center.Visible = false center.Parent = plate
	plate.Parent = host
	return plate, fill, center
end
local function setDangerFill(fill, center, step, trap)
	local amount = math.clamp(step,0,1)
	local armed = trap and amount == 1
	fill.Visible = not armed and amount > 0
	if fill.Visible then fill.Size = UDim2.fromScale(.89*amount,.89*amount) end
	center.Visible = armed
end
local function unmountDanger(host)
	local data = dangerGuis[host]
	if not data then return end
	dangerGuis[host] = nil
	data.connection:Disconnect()
	data.gui:Destroy()
end
local function mountDanger(host)
	if not host:IsA("BasePart") or dangerGuis[host] then return end
	local _, fill, center = dangerSurface(host, host.Color)
	local gui = fill.Parent
	local function refresh()
		setDangerFill(fill, center, host:GetAttribute("SOPDangerFill") or 0, host:GetAttribute("SOPDangerTrap") == true)
	end
	dangerGuis[host] = { gui = gui, connection = host:GetAttributeChangedSignal("SOPDangerFill"):Connect(refresh) }
	refresh()
end
dangerService:GetInstanceAddedSignal(DANGER_TAG):Connect(mountDanger)
dangerService:GetInstanceRemovedSignal(DANGER_TAG):Connect(unmountDanger)
for _, host in ipairs(dangerService:GetTagged(DANGER_TAG)) do mountDanger(host) end

function M.thunderTell(pos, duration, radius, sentAt)
	if typeof(pos) ~= "Vector3" then return end
	local life = type(duration) == "number" and duration or Combat.THUNDER_WARN
	local r = type(radius) == "number" and radius or Combat.THUNDER_RADIUS
	if life <= 0 or r <= 0 then return end
	local age = type(sentAt) == "number" and math.max(0,Workspace:GetServerTimeNow()-sentAt) or 0
	if age >= life then return end
	local host = basePart(Vector3.new(r*2,.025,r*2), CFrame.new(pos+Vector3.new(0,.075,0)), COL.cyan)
	host.Name = "ThunderWarningRing" host.Transparency = 1
	local _, fill, center = dangerSurface(host, COL.cyan)
	-- Keep Thunder’s own faint rune beneath the shared readable edge and fill.
	local rune = Instance.new("Decal")
	rune.Name = "ThunderInsignia" rune.Face = Enum.NormalId.Top rune.Texture = tex("rune_b")
	rune.Color3 = COL.cyan rune.Transparency = .72 rune.Parent = host
	setDangerFill(fill, center, math.max(.08, age/life), false)
	local tween = TweenService:Create(fill, TweenInfo.new(life-age, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(.89,.89) })
	tween:Play()
	Debris:AddItem(host, life-age) -- server strike uses the same ordinary clock, not the trap freeze clock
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
		M.kick(b, 1.5, 12)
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
	-- POLISH v1162: the jetpack is worn on the back, so the dash fires from it. Light the nozzle flames and puff from the back.
	local flames = {}
	for _, d in ipairs(char:GetDescendants()) do
		if d.Name == "R20Flame" and d:IsA("ParticleEmitter") then
			d.Enabled = true
			flames[#flames + 1] = d
		end
	end
	task.delay(0.55, function()
		for _, d in ipairs(flames) do
			if d.Parent then d.Enabled = false end
		end
	end)
	puff(r.Position - dir * 1.2, "flip_smoke_puff", COL.lava, 10, 8)
	M.flash(r.Position - dir * 1.2, COL.gold)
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

-- POLISH: Speed Soda widens the field of view while it lasts (own character only). The offset is applied on top of whatever
-- the camera already has, so it composes with the hit kick and with other scripts instead of fighting them.
local function speedFov(char, dur)
	local lp = Players.LocalPlayer
	if calm() or not (lp and char == lp.Character) then return end
	local cam = Workspace.CurrentCamera
	if not cam then return end
	local total = dur or 5
	local t0 = os.clock()
	local key = "speed" .. tostring(t0)
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local want = 0
		if t < total + 0.45 then
			local rise = math.clamp(t / 0.25, 0, 1)
			local fall = math.clamp((total + 0.45 - t) / 0.45, 0, 1)
			want = 16 * math.min(rise, fall)
		end
		fovSet(key, want)
		if t >= total + 0.45 then conn:Disconnect() end
	end)
end

function M.speed(char, dur)
	local r = rootOf(char)
	if not r then return end
	speedFov(char, dur)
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

-- Reuse at most four existing-art cones (12 panels), one shared 30 Hz updater.
-- The exact server volume owns motion and lifetime, including stopped-time holds.
local activeFanCones = {}
local fanVisualSequence = 0
local fanVisualElapsed = 0
local function endFanCone(volume)
 local state = activeFanCones[volume]
 if not state then return end
 activeFanCones[volume] = nil
 for _, panel in ipairs(state.panels) do
  if panel.Parent then
   TweenService:Create(panel, SHRINK, { Size = panel.Size * 0.04, Transparency = 1 }):Play()
   Debris:AddItem(panel, 0.6)
  end
 end
 if state.beam and state.beam.Parent then
  local a = state.beam.Attachment0
  local b = state.beam.Attachment1
  if a and a.Parent then a.Parent:Destroy() end
  if b and b.Parent then b.Parent:Destroy() end
 end
end
local function fanFrame(volume)
 if not volume.Parent then return nil end
 local look = volume.CFrame.LookVector
 local face = Vector3.new(look.X, 0, look.Z)
 if face.Magnitude < 0.05 then return nil end
 face = face.Unit
 local length = volume.Size.Z
 local origin = volume.Position - face * (length * 0.5) - Vector3.new(0, 1.2, 0)
 return origin, face, length
end
local function stepFanCones(dt)
 fanVisualElapsed += dt
 if fanVisualElapsed < 1/30 then return end
 fanVisualElapsed = 0
 for volume, state in pairs(activeFanCones) do
  local origin, face, length = fanFrame(volume)
  if not origin then endFanCone(volume)
  else
   local mid = origin + face * (length * 0.45) + Vector3.new(0, 1.2, 0)
   for i, panel in ipairs(state.panels) do
    if panel.Parent then panel.CFrame = CFrame.lookAt(mid, mid + face) * CFrame.new(state.sides[i], 0, 0) end
   end
   local beam = state.beam
   if beam and beam.Parent then
    if beam.Attachment0 and beam.Attachment0.Parent then beam.Attachment0.Parent.CFrame = CFrame.new(origin) end
    if beam.Attachment1 and beam.Attachment1.Parent then beam.Attachment1.Parent.CFrame = CFrame.new(origin + face * length) end
   end
  end
 end
end
RunService.RenderStepped:Connect(stepFanCones)
function M.fan(origin, look, length, dur, volume)
 if typeof(volume) ~= "Instance" or not volume:IsA("BasePart") or not volume.Parent then return end
 if activeFanCones[volume] then return end
 local actualOrigin, dir, len = fanFrame(volume)
 if not actualOrigin then return end
 local count, oldest, oldestSequence = 0, nil, math.huge
 for key, state in pairs(activeFanCones) do
  count += 1
  if state.sequence < oldestSequence then oldest, oldestSequence = key, state.sequence end
 end
 if count >= 4 then endFanCone(oldest) end
 fanVisualSequence += 1
 local state = { panels = {}, sides = {}, sequence = fanVisualSequence }
 activeFanCones[volume] = state
 local mid = actualOrigin + dir * (len * 0.45) + Vector3.new(0, 1.2, 0)
 for i = 1, 3 do
  local side = (i - 2) * 1.6
  local panel = meshFx("tornado_cone", Vector3.new(1.2, 3.2, len * 0.45), CFrame.lookAt(mid, mid + dir) * CFrame.new(side, 0, 0), COL.green, "swirl_streaks", true)
  -- Asset loading can yield. A deleted/replaced cast must not leave a late panel.
  if activeFanCones[volume] ~= state or not volume.Parent then
   if panel then panel:Destroy() end
   endFanCone(volume)
   return
  end
  if panel then
   panel.Name = "WindVolume"
   table.insert(state.panels, panel)
   table.insert(state.sides, side)
  end
 end
 if #state.panels == 0 then endFanCone(volume) return end
 state.beam = beamBetween(actualOrigin, actualOrigin + dir * len, "wind_streak", COL.green, 1.4, 2.4, "WindCone")
 decal(actualOrigin, "rune_a", COL.green, 6, 0)
 puff(actualOrigin, "flip_smoke_puff", COL.green, 10, 8)
 M.flash(actualOrigin, COL.white)
 M.kick(actualOrigin, 0.55, 6)
end

function M.selfHop(up)
	local lp = Players.LocalPlayer
	local r = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	if not r then return end
	local v = r.AssemblyLinearVelocity
	r.AssemblyLinearVelocity = Vector3.new(v.X, up or 60, v.Z)
end

local zipConnection
function M.selfZip(dest, dur)
	if zipConnection then zipConnection:Disconnect(); zipConnection = nil end
	local lp = Players.LocalPlayer
	local char = lp.Character
	local r = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not r or not hum or hum.Health <= 0 or typeof(dest) ~= "Vector3" then return end
	local roundState = lp:GetAttribute("InRound")
	local from = r.Position
	local t0 = os.clock()
	local previousTick = t0
	local T = math.max(dur or 0.35, 0.01)
	local conn
	local function stop()
		conn:Disconnect()
		if zipConnection == conn then zipConnection = nil end
	end
	conn = RunService.Heartbeat:Connect(function()
		if lp.Character ~= char or not r.Parent or hum.Health <= 0 or lp:GetAttribute("InRound") ~= roundState then
			stop()
			return
		end
        local tickNow = os.clock()
        local dt = math.max(0, tickNow - previousTick)
        previousTick = tickNow
        -- Frozen bodies keep the remaining pull duration, not an end-of-freeze snap.
        if type(char:GetAttribute("ChronosStasis")) == "number" then
            t0 += dt
            return
        end
		local t = (tickNow - t0) / T
		if t >= 1 then
			stop()
			r.CFrame = CFrame.new(dest, dest + r.CFrame.LookVector)
			r.AssemblyLinearVelocity = Vector3.new()
			return
		end
		local s = 1 - (1 - t) * (1 - t)
		r.CFrame = CFrame.new(from:Lerp(dest, s), dest)
	end)
	zipConnection = conn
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
	-- POLISH v1162: R6 has one shoulder joint (rotation about Z, positive lifts the arm forward) and no elbow, wrist or waist,
	-- so the R15 shoulder + half the elbow drive the R6 shoulder. Other R6 joints stay at rest.
	local hum = char:FindFirstChildOfClass("Humanoid")
	local r6 = hum ~= nil and hum.RigType == Enum.HumanoidRigType.R6
	for _, name in ipairs(Anims.JOINTS) do
		local ang = angles[name]
		local motor = findMotor(char, name)
		if motor and ang then
			if not savedC0[motor] then
				savedC0[motor] = motor.C0
			end
			motor.C0 = savedC0[motor]
			if r6 then
				if name == "RightShoulder" then
					local elbow = angles.RightElbow
					local a = ang[1] + 0.5 * (elbow and elbow[1] or 0)
					motor.Transform = CFrame.Angles(0, 0, math.rad(a))
				else
					motor.Transform = CFrame.new()
				end
			else
				motor.Transform = CFrame.Angles(math.rad(ang[1]), math.rad(ang[2]), math.rad(ang[3]))
			end
		end
	end
end

local function resolveStyle(style)
	if type(style) ~= "string" then return nil end
	if Anims.STYLES[style] then return style end
	return Anims.styleForAction(style) or Anims.SLUG_STYLE[style]
end

local function restoreTrackMesh(tr)
 local mesh = tr and tr.mesh
 if mesh and mesh.Parent and mesh:GetAttribute("R20BaseX") then
  mesh.Size = Vector3.new(mesh:GetAttribute("R20BaseX"), mesh:GetAttribute("R20BaseY"), mesh:GetAttribute("R20BaseZ"))
 end
end

function M.playPose(char, style, sequence)
	if typeof(char) ~= "Instance" then return end
	style = resolveStyle(style)
	if not style then return end
	local now = os.clock()
	local prev = recent[char]
	if not sequence and prev and prev.style == style and now - prev.t < 0.4 then return end
	recent[char] = { style = style, t = now }
 restoreTrackMesh(tracks[char])
 local tool = char:FindFirstChildOfClass("Tool")
 local mesh = tool and tool:FindFirstChild("Mesh")
 tracks[char] = { style = style, index = 1, t0 = now, sequence = sequence, tool = tool, mesh = mesh and mesh:IsA("BasePart") and mesh or nil }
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
	-- A replaced body is no longer reached by the current-player loop below.
	-- Release its held pose and dedup record when it leaves the world.
	for char in pairs(held) do if not char.Parent then restoreChar(char) end end
	for char in pairs(recent) do if not char.Parent then recent[char] = nil end end
	local busy = {}
	for char, tr in pairs(tracks) do
  if not char.Parent or (tr.tool and char:FindFirstChildOfClass("Tool") ~= tr.tool) then
   restoreTrackMesh(tr)
			restoreChar(char)
			tracks[char] = nil
		else
			busy[char] = true
			local seq = tr.sequence or Anims.SEQUENCE
			local step = seq[tr.index]
			local prevPhase = tr.index == 1 and "equip" or seq[tr.index - 1].phase
			local alpha = Anims.ease(step.ease, math.clamp((now - tr.t0) / step.dur, 0, 1))
			local fromA = Anims.angles(tr.style, prevPhase)
			local toA = Anims.angles(tr.style, step.phase)
			if tr.sequence and tr.style == "heavy" then
				if prevPhase == "windup" then fromA = Anims.STYLES.heavy.windup end
				if step.phase == "windup" then toA = Anims.STYLES.heavy.windup end
			end
			local blended = {}
			for _, joint in ipairs(Anims.JOINTS) do
				blended[joint] = Anims.blend(fromA[joint], toA[joint], alpha)
			end
			applyAngles(char, blended)
   local mesh = tr.mesh
			if mesh and mesh.Parent and mesh:IsA("BasePart") then
				if mesh:GetAttribute("R20BaseX") == nil then
					mesh:SetAttribute("R20BaseX", mesh.Size.X)
					mesh:SetAttribute("R20BaseY", mesh.Size.Y)
					mesh:SetAttribute("R20BaseZ", mesh.Size.Z)
				end
				-- POLISH v1162: a uniform pulse. The old stretch along Y squashed the AI models out of shape.
				local pulse = 1
				if step.phase == "windup" then
					pulse = 0.94
				elseif step.phase == "snap" or step.phase == "hold" then
					pulse = 1.1
				end
				mesh.Size = Vector3.new(mesh:GetAttribute("R20BaseX") * pulse, mesh:GetAttribute("R20BaseY") * pulse, mesh:GetAttribute("R20BaseZ") * pulse)
			end
			if now - tr.t0 >= step.dur then
				tr.index += 1
				tr.t0 = now
				if tr.index > #seq then
     restoreTrackMesh(tr)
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
			if worn and tool:GetAttribute("R20Attach") == "hand" then -- v1162: worn items (jetpack on the back, boots) leave the arms alone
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

-- Identified server bombs keep their original mesh/trail, following actual server snapshots.
-- Other effects and legacy unkeyed throws keep their previous lifetime and behavior.
local trackedBombs = {}
local function removeBomb(id)
 local state = trackedBombs[id]
 if not state then return end
 trackedBombs[id] = nil
 if state.part then state.part:Destroy() end
end
local function trackBomb(id, pos)
 if type(id) ~= "number" or typeof(pos) ~= "Vector3" then return end
 local state = trackedBombs[id]
 if not state then state = {} trackedBombs[id] = state end
 state.target, state.seen = pos, os.clock()
 if state.part and state.part.Parent then return end
 if state.loading then return end
 state.loading = true
 task.spawn(function()
 local part = meshFx("bubble_sphere", Vector3.new(2.8,2.8,2.8), CFrame.new(pos), COL.crimson, "facet_hex", true)
 state.loading = nil
 if trackedBombs[id] ~= state then if part then part:Destroy() end return end
 state.part = part
 if part then M.swingTrail(part, COL.gold) end
 end)
end
RunService.RenderStepped:Connect(function(dt)
 local now = os.clock()
 for id, state in pairs(trackedBombs) do
  if now - state.seen > 0.75 then removeBomb(id)
  elseif state.part and state.part.Parent then
   state.part.CFrame = state.part.CFrame:Lerp(CFrame.new(state.target), math.min(1,dt*30))
  end
 end
end)

-- Traveling fist/spring follows keyed authoritative outbound segments; retraction is cosmetic only.
local trackedGloves = {}
local function clearGlove(id,retract,pos)
 local state=trackedGloves[id]
 if not state then return end
 trackedGloves[id]=nil
 if state.part then
  if pos then state.part.CFrame=CFrame.new(pos) end
  if retract and state.part.Parent then
   TweenService:Create(state.part,TweenInfo.new(.14,Enum.EasingStyle.Quad,Enum.EasingDirection.In),{CFrame=CFrame.new(state.origin),Size=Vector3.new(.2,.2,.2)}):Play()
   Debris:AddItem(state.part,.15)
  else state.part:Destroy() end
 end
 if state.anchor then Debris:AddItem(state.anchor,retract and .15 or 0) end
end
local function trackGlove(id,pos,origin)
 if type(id)~="number" or typeof(pos)~="Vector3" or typeof(origin)~="Vector3" then return end
 local state=trackedGloves[id]
 if not state then state={origin=origin} trackedGloves[id]=state end
 state.target,state.seen=pos,os.clock()
 if state.part and state.part.Parent or state.loading then return end
 state.loading=true
 task.spawn(function()
  local part=meshFx("bubble_sphere",Vector3.new(2.8,2.8,2.8),CFrame.new(pos),COL.red,"facet_hex",true)
  state.loading=nil
  if trackedGloves[id]~=state then if part then part:Destroy() end return end
  state.part=part
  if not part then return end
  M.swingTrail(part,COL.gold)
  local anchor=basePart(Vector3.new(.05,.05,.05),CFrame.new(origin),COL.gold)
  anchor.Transparency=1 state.anchor=anchor
  local a0=Instance.new("Attachment") a0.Parent=anchor
  local a1=Instance.new("Attachment") a1.Parent=part
  local beam=Instance.new("Beam") beam.Name="GloveSpring" beam.Attachment0=a0 beam.Attachment1=a1
  beam.Texture=tex("slash_strip") beam.Width0=.5 beam.Width1=.5 beam.FaceCamera=true beam.Color=ColorSequence.new(COL.gold) beam.Parent=anchor
 end)
end
RunService.RenderStepped:Connect(function(dt)
 for id,state in pairs(trackedGloves)do
  if os.clock()-state.seen>.75 then clearGlove(id,false)
  elseif state.part and state.part.Parent then state.part.CFrame=state.part.CFrame:Lerp(CFrame.new(state.target),math.min(1,dt*40)) end
 end
end)

function M.play(action, a, b, c, d, e)
 if action=="gloveStart" then trackGlove(a,b,b) return end
 if action=="gloveState" then
  local present={}
  for _,state in ipairs(type(a)=="table" and a or {})do present[state.id]=true trackGlove(state.id,state.pos,state.origin)end
  for id in pairs(trackedGloves)do if not present[id]then clearGlove(id,false)end end
  return
 end
 if action=="gloveEnd" then
  clearGlove(a,true,b)
  if c==true then M.impact(b,COL.gold) end
  return
 end
 if action == "boomState" then
  local present = {}
  for _, state in ipairs(type(a)=="table" and a or {}) do
   present[state.id] = true
   trackBomb(state.id, state.pos)
  end
  for id in pairs(trackedBombs) do if not present[id] then removeBomb(id) end end
  return
 end
 if action == "boomBlast" and type(c)=="number" then removeBomb(c) end
	if action == "bonkTell" then
		local char = characterOf(a) or a
		local root = typeof(char) == "Instance" and char:FindFirstChild("HumanoidRootPart")
		if not root then return end
		local motionPlayer = Players.LocalPlayer
		if not motionPlayer or motionPlayer:GetAttribute("ReducedMotion") ~= true then M.playPose(char, "heavy", {
			{ phase = "windup", dur = 0.23, ease = "QuintIn" },
			{ phase = "snap", dur = 0.05, ease = "BackOut" },
			{ phase = "hold", dur = 0.06, ease = "Linear" },
			{ phase = "follow", dur = 0.26, ease = "BackOut" },
		}) end

		-- The heavy pose itself is the tell. Do not paint a narrow ground wedge that could imply a false hitbox.

		return
	end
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
		M.fan(a, b, c, d, e)
		M.cast(here, COL.green)
		M.impact(here, COL.white)
	elseif action == "fanEnd" then
		M.ending(here, COL.green)
	end
	if action == "boomThrow" then
		if typeof(a) == "Vector3" then
			M.sparks(a, COL.gold, 6)
            if type(c)=="number" then trackBomb(c,a) end
            local bomb = type(c)~="number" and meshFx("bubble_sphere", Vector3.new(2.8, 2.8, 2.8), CFrame.new(a), COL.crimson, "facet_hex") or nil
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
		M.thunderTell(a,b,c,d)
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
		-- Dedicated replicated carriers own trap warnings; never stack a second ring.
		return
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
	local hasRegister, register = pcall(function() return provider.RegisterKeyframeSequence end)
	if not hasRegister or type(register) ~= "function" then return end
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
````

## s0067-part-1

Path: `ReplicatedStorage/ItemSystem/KnockFeelCore.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `66a3a408a96c58f462bdbbe28151c9b731397b692f0765a6511713b1a4e27c45`.

````lua
-- Pure, bounded item combat tuning. Damage gain, item base numbers and blessing APIs stay unchanged.
local K={}
function K.mult(pct,scale)
 pct=math.clamp(tonumber(pct) or 0,0,999)
 return math.min(8, .75*(1+pct/100)^1.5*scale)
end
function K.hold(power,pct)
 local p=math.abs(power)
 if p>=60 then return math.clamp(8+math.floor(pct/100),8,12)/60 end
 return math.clamp(3+math.floor(p/15),3,7)/60
end
function K.lift(power,pct)
 if pct<50 then return 0 end
 return math.clamp((pct-50)/150,0,1)*.08+(math.abs(power)>=55 and .08 or 0)
end
return K
````

## s0068-part-1

Path: `ReplicatedStorage/ItemSystem/LabFX.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `7155a2d18b6d0b8d4345e7834b66fe69263ad365258571df8cd992f49d2814f8`.

````lua
-- LabFX (ReplicatedStorage.ItemSystem ModuleScript) — Tab items lab (lane B), Oct 15 2026. Client-side juice for the lab
-- weapons, built from what the owner's two "how to make it juicy" references do on the impact frame (REFERENCE-NOTES.md):
-- white FLASH on the victim, the hit SOUND on the contact frame, a PARTICLE cone out the far side, KNOCKBACK (server),
-- tiny SCREEN SHAKE + HITSTOP; spells add a CHARGE (energy pulled in), a glowing CORE, a TRAIL, a BURST, an AFTERMATH.
-- Everything is made locally, parented to Workspace.LabFX and removed by Debris (nothing lingers, nothing replicates).
-- Respects the Settings toggles: CameraShake = false -> no shake; DisableVisualEffects / LowDetailMode -> fewer particles.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")

local FX = {}
local player = Players.LocalPlayer
local IS = RS:WaitForChild("ItemSystem")
local Assets = IS:WaitForChild("LabAssets", 10)

FX.TEX = {
	glow = "rbxassetid://115262059642167", star = "rbxassetid://124784219008813", streak = "rbxassetid://97065097549905",
	snow = "rbxassetid://74317651776869", smoke = "rbxassetid://96133699881625",
}
local WHITE = Color3.new(1, 1, 1)
FX.COL = {
	ThunderBat = { main = Color3.fromRGB(255, 220, 60), hot = Color3.fromRGB(255, 255, 210), edge = Color3.fromRGB(90, 200, 255) },
	FrostAxe = { main = Color3.fromRGB(140, 215, 255), hot = Color3.fromRGB(235, 250, 255), edge = Color3.fromRGB(60, 150, 255) },
	ShadowKnife = { main = Color3.fromRGB(160, 64, 255), hot = Color3.fromRGB(240, 210, 255), edge = Color3.fromRGB(70, 20, 120) }, -- v284: = the rev3 knife's neon (A040FF)
	MagmaWrench = { main = Color3.fromRGB(255, 110, 30), hot = Color3.fromRGB(255, 230, 120), edge = Color3.fromRGB(200, 40, 20) },
	WindSword = { main = Color3.fromRGB(58, 168, 255), hot = Color3.fromRGB(235, 248, 255), edge = Color3.fromRGB(154, 216, 255) }, -- v284: rev3 sky-blue steel (was mint)
	CycloneMachete = { main = Color3.fromRGB(255, 90, 170), hot = Color3.fromRGB(255, 225, 242), edge = Color3.fromRGB(200, 40, 120) },
}
-- v284 (rev3 look): only the neon rares (Thunder Bat, Shadow Knife) and the lava Magma Wrench light up while held; every other
-- lab weapon is a real material now (ice, steel, brass ...), so its LabGlow stays off and only its LabAura specks show.
FX.GLOW = { ThunderBat = true, ShadowKnife = true, MagmaWrench = true }

local function lowFx()
	return player and (player:GetAttribute("DisableVisualEffects") == true or player:GetAttribute("LowDetailMode") == true)
end
FX.lowFx = lowFx
local folder
function FX.folder()
	if folder and folder.Parent then return folder end
	folder = Workspace:FindFirstChild("LabFX")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "LabFX"
		folder.Parent = Workspace
	end
	return folder
end
local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end
FX.tween = tween
local function part(props)
	local p = Instance.new("Part")
	p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do p[k] = v end
	p.Parent = props.Parent or FX.folder()
	return p
end
FX.part = part
-- a clone of one of the lab's uploaded meshes (Crescent, Ring, IceCluster, FlameColumn, or a weapon), scaled
local function mesh(name, size, cf, color, transp)
	local tpl = Assets and Assets:FindFirstChild(name)
	local m
	if tpl then
		m = tpl:Clone()
		m.Anchored = true m.CanCollide = false m.CanQuery = false m.CanTouch = false m.CastShadow = false
	else
		m = Instance.new("Part") -- (no template: a plain block stands in, so nothing errors)
		m.Anchored = true m.CanCollide = false m.CanQuery = false m.CanTouch = false m.CastShadow = false
	end
	if size then m.Size = size end
	if cf then m.CFrame = cf end
	if color then m.Color = color m.Material = Enum.Material.Neon end
	m.Transparency = transp or 0
	m.Parent = FX.folder()
	return m
end
FX.mesh = mesh

-- ===== sound =====
local Defs = require(IS:WaitForChild("ItemDefs"))
local SOPA = nil -- v287: ReplicatedStorage.SOPAudio (loaded on first sound)
local Feel = nil -- v287: ItemSystem.ItemFeel (pooled hit flash)
function FX.sound(name, at, volMul, pitch, maxLen)
	local s = Defs.Sounds and Defs.Sounds[name]
	if not s then return nil end
	local snd = Instance.new("Sound")
	snd.SoundId = s.id
	snd.Volume = (s.vol or 0.5) * (volMul or 1)
	snd.PlaybackSpeed = pitch or (0.95 + math.random() * 0.1)
	snd.RollOffMinDistance = 12
	snd.RollOffMaxDistance = 180
	if SOPA == nil then SOPA = false pcall(function() local m = RS:FindFirstChild("SOPAudio") if m then SOPA = require(m) end end) end
	if SOPA then pcall(SOPA.dress, snd, name) end -- v287: SOP_SFX group + pitch jitter (set before parenting)
	local holder
	if typeof(at) == "Vector3" then
		holder = Instance.new("Attachment")
		holder.WorldPosition = at
		holder.Parent = Workspace.Terrain
		snd.Parent = holder
	elseif typeof(at) == "Instance" then
		snd.Parent = at
	else
		snd.Parent = Workspace.CurrentCamera
	end
	snd:Play()
	Debris:AddItem(holder or snd, maxLen or 3)
	return snd
end

-- ===== the impact layers =====
-- FLASH: the victim goes white for a few frames (the punch video's first layer)
function FX.flash(model, color, dur)
	if not model or not model.Parent then return end
	-- v287: one pooled Highlight per target (ItemFeel) instead of a new one per hit (Roblox shows at most 31 at once)
	if Feel == nil then Feel = false pcall(function() local m = IS:FindFirstChild("ItemFeel") if m then Feel = require(m) end end) end
	if Feel then
		if player and player:GetAttribute("DisableVisualEffects") == true then return nil end
		return Feel.flash(model, color or WHITE, dur or 0.18)
	end
	local h = Instance.new("Highlight")
	h.FillColor = color or WHITE
	h.OutlineColor = color or WHITE
	h.FillTransparency = 0
	h.OutlineTransparency = 0.2
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Parent = model
	tween(h, dur or 0.18, { FillTransparency = 1, OutlineTransparency = 1 })
	Debris:AddItem(h, (dur or 0.18) + 0.1)
	return h
end
-- PARTICLES: a one-shot burst (an anchored invisible part with an emitter, Emit(n), then gone)
function FX.burst(pos, o)
	o = o or {}
	local n = o.n or 14
	if lowFx() then n = math.ceil(n * 0.4) end
	local holder = part({ Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = o.cf or CFrame.new(pos) })
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = FX.TEX[o.tex or "star"] or o.tex
	pe.Color = ColorSequence.new(o.color or WHITE, o.color2 or o.color or WHITE)
	pe.LightEmission = o.light or 1
	pe.LightInfluence = 0
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, o.size or 0.8), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0.2), NumberSequenceKeypoint.new(1, 1) })
	pe.Lifetime = NumberRange.new((o.life or 0.35) * 0.6, o.life or 0.35)
	pe.Speed = NumberRange.new((o.speed or 30) * 0.5, o.speed or 30)
	pe.SpreadAngle = Vector2.new(o.spread or 180, o.spread or 180)
	pe.Drag = o.drag or 6
	pe.Acceleration = o.accel or Vector3.zero
	pe.Rotation = NumberRange.new(0, 360)
	pe.RotSpeed = NumberRange.new(-200, 200)
	pe.EmissionDirection = o.emitDir or Enum.NormalId.Front
	pe.Orientation = o.orient or Enum.ParticleOrientation.FacingCamera
	pe.Enabled = false
	pe.Parent = holder
	pe:Emit(n)
	Debris:AddItem(holder, (o.life or 0.35) + 0.5)
	return holder
end
-- a quick expanding ring (the Ring mesh), flat on the ground unless a cf is given
function FX.ring(pos, color, r0, r1, dur, cf, thick)
	local base = cf or CFrame.new(pos)
	local m = mesh("Ring", Vector3.new(r0 * 2, thick or 0.4, r0 * 2), base, color, 0.05)
	tween(m, dur or 0.35, { Size = Vector3.new(r1 * 2, (thick or 0.4) * 0.4, r1 * 2), Transparency = 1 })
	Debris:AddItem(m, (dur or 0.35) + 0.1)
	return m
end
-- a flash of light at a point
function FX.light(pos, color, bright, range, dur)
	local holder = part({ Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.new(pos) })
	local l = Instance.new("PointLight")
	l.Color = color or WHITE
	l.Brightness = bright or 6
	l.Range = range or 14
	l.Shadows = false
	l.Parent = holder
	tween(l, dur or 0.25, { Brightness = 0 })
	Debris:AddItem(holder, (dur or 0.25) + 0.1)
	return holder
end
-- a hot white sphere that pops and fades (the "impact frame" star)
function FX.pop(pos, color, size, dur)
	local p = part({ Shape = Enum.PartType.Ball, Size = Vector3.new(size * 0.4, size * 0.4, size * 0.4), CFrame = CFrame.new(pos), Color = color or WHITE, Transparency = 0 })
	tween(p, dur or 0.16, { Size = Vector3.new(size, size, size), Transparency = 1 })
	Debris:AddItem(p, (dur or 0.16) + 0.1)
	return p
end
-- a jagged lightning bolt between two points (neon segments), flickers and fades
function FX.bolt(a, b, color, width, segs)
	segs = segs or 9
	local model = Instance.new("Model")
	model.Name = "Bolt"
	model.Parent = FX.folder()
	local pts = { a }
	local dir = b - a
	local len = dir.Magnitude
	local side = dir:Cross(Vector3.new(0, 1, 0))
	if side.Magnitude < 0.1 then side = dir:Cross(Vector3.new(1, 0, 0)) end
	side = side.Unit
	local up = side:Cross(dir).Unit
	for i = 1, segs - 1 do
		local t = i / segs
		local jit = len * 0.08 * math.sin(t * math.pi)
		table.insert(pts, a + dir * t + side * (math.random() * 2 - 1) * jit + up * (math.random() * 2 - 1) * jit)
	end
	table.insert(pts, b)
	for i = 1, #pts - 1 do
		local p0, p1 = pts[i], pts[i + 1]
		local d = (p1 - p0).Magnitude
		local w = (width or 0.35) * (1 - 0.5 * i / #pts)
		local core = part({ Size = Vector3.new(w, w, d), CFrame = CFrame.lookAt((p0 + p1) / 2, p1), Color = WHITE, Parent = model })
		local glow = part({ Size = Vector3.new(w * 2.6, w * 2.6, d), CFrame = core.CFrame, Color = color or WHITE, Transparency = 0.45, Parent = model })
		glow.Material = Enum.Material.Neon
	end
	task.spawn(function()
		for k = 1, 3 do
			task.wait(0.04)
			for _, p in ipairs(model:GetChildren()) do p.Transparency = math.clamp((p.Transparency or 0) + (k % 2 == 1 and 0.5 or -0.4), 0, 1) end
		end
		for _, p in ipairs(model:GetChildren()) do tween(p, 0.18, { Transparency = 1 }) end
	end)
	Debris:AddItem(model, 0.5)
	return model
end
-- a crescent smear (the slash arc), oriented by cf (crescent faces cf.LookVector, flat in cf's XZ plane)
function FX.crescent(cf, color, width, dur, grow)
	local m = mesh("Crescent", Vector3.new(width, width * 0.06, width * 0.38), cf, color, 0.1)
	m.Material = Enum.Material.Neon
	local g = grow or 1.25
	tween(m, dur or 0.2, { Transparency = 1, Size = Vector3.new(width * g, width * 0.02, width * 0.38 * g) })
	Debris:AddItem(m, (dur or 0.2) + 0.1)
	return m
end
-- a punchy word over the hit (the spell video's "numbers" layer): ZAP!, FROZEN!, ...
FX.hitWords = false -- v329 (the owner: "I don't like the text whenever you hit someone with an item"): floating hit words are off; the hit, its sounds and its non-text effects stay
function FX.word(adornee, text, color, big)
	if not FX.hitWords then return end -- v329
	if not adornee then return end
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(big and 220 or 160, big and 70 or 50)
	bb.StudsOffsetWorldSpace = Vector3.new(math.random() * 1.2 - 0.6, 3.6, 0)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.MaxDistance = 140
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.FredokaOne
	t.Text = text
	t.TextScaled = true
	t.TextColor3 = color or WHITE
	t.Rotation = math.random(-8, 8)
	local st = Instance.new("UIStroke")
	st.Thickness = big and 4 or 3
	st.Color = Color3.fromRGB(20, 20, 24)
	st.Parent = t
	local sc = Instance.new("UIScale")
	sc.Scale = 0.2
	sc.Parent = t
	t.Parent = bb
	if typeof(adornee) == "Vector3" then
		local a = Instance.new("Attachment")
		a.WorldPosition = adornee
		a.Parent = Workspace.Terrain
		bb.Adornee = a
		bb.Parent = a
		Debris:AddItem(a, 1)
	else
		bb.Adornee = adornee
		bb.Parent = FX.folder()
		Debris:AddItem(bb, 1)
	end
	tween(sc, 0.12, { Scale = big and 1.25 or 1.1 }, Enum.EasingStyle.Back)
	task.delay(0.12, function() if sc.Parent then tween(sc, 0.1, { Scale = 1 }) end end)
	task.delay(0.55, function()
		if t.Parent then
			tween(t, 0.3, { TextTransparency = 1 })
			tween(st, 0.3, { Transparency = 1 })
			tween(bb, 0.3, { StudsOffsetWorldSpace = bb.StudsOffsetWorldSpace + Vector3.new(0, 1.2, 0) })
		end
	end)
	return bb
end

-- ===== camera: shake + hitstop (the local player only) =====
-- One brief environment tremor shares the existing camera owner. No collision/aim state changes.
local waterTremorStart = nil
function FX.cancelWaterRiseTremor()
 waterTremorStart = nil
end
function FX.waterRiseTremor()
 if not player or player:GetAttribute("InRound") ~= true or player:GetAttribute("CameraShake") == false or player:GetAttribute("ReducedMotion") == true or _G.SOPKillCamActive then return end
 local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
 if not hum or hum.Health <= 0 then return end
 waterTremorStart = os.clock()
end
local function waterTremor(now)
 if not waterTremorStart then return 0, 0 end
 local t = now - waterTremorStart
 local hum = player and player.Character and player.Character:FindFirstChildOfClass("Humanoid")
 local cam = Workspace.CurrentCamera
 if t >= 0.9 or t < 0 or not player or player:GetAttribute("InRound") ~= true or player:GetAttribute("CameraShake") == false or player:GetAttribute("ReducedMotion") == true or _G.SOPKillCamActive or not hum or hum.Health <= 0 or not cam or cam.CameraType ~= Enum.CameraType.Custom then
  waterTremorStart = nil
  return 0, 0
 end
 local envelope = math.sin(math.pi * t / 0.9) ^ 2
 return math.rad(0.08) * envelope * math.sin(t * math.pi * 2 * 4.5), math.rad(0.06) * envelope * math.sin(t * math.pi * 2 * 6)
end
local shakeUntil, shakeMag = 0, 0
function FX.shake(mag, dur)
	if player and (player:GetAttribute("CameraShake") == false or player:GetAttribute("ReducedMotion") == true) then return end -- v287: + Reduced Motion
	shakeMag = math.max(shakeMag, mag)
	shakeUntil = math.max(shakeUntil, os.clock() + dur)
end
if RunService:IsClient() then
	RunService:BindToRenderStep("LabItemsShake", Enum.RenderPriority.Camera.Value + 2, function()
		local t = os.clock()
  local pitch, yaw = waterTremor(t)
  if t < shakeUntil then pitch, yaw = 0, 0 end -- impact feedback takes priority over this subtle environment cue
  if pitch ~= 0 or yaw ~= 0 then
   local camera = Workspace.CurrentCamera
   if camera then camera.CFrame = camera.CFrame * CFrame.Angles(pitch, yaw, 0) end
  end
		if t < shakeUntil then
			local k = math.min(1, (shakeUntil - t) * 6) * shakeMag
			local cam = Workspace.CurrentCamera
			if cam then cam.CFrame = cam.CFrame * CFrame.Angles(math.rad((math.random() - 0.5) * k), math.rad((math.random() - 0.5) * k), 0) end
		else
			shakeMag = 0
		end
	end)
end
-- HITSTOP: freeze the attacker's own animation for a few frames on contact, then let it go (the punch video's layer 5)
function FX.hitstop(hum, dur)
	if not hum then return end
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then return end
	local tracks = {}
	for _, tr in ipairs(animator:GetPlayingAnimationTracks()) do
		if tr.Priority == Enum.AnimationPriority.Action3 or tr.Priority == Enum.AnimationPriority.Action4 or tr.Priority == Enum.AnimationPriority.Action2 then
			table.insert(tracks, { tr, tr.Speed })
			tr:AdjustSpeed(0)
		end
	end
	task.delay(dur or 0.07, function()
		for _, e in ipairs(tracks) do pcall(function() e[1]:AdjustSpeed(e[2] ~= 0 and e[2] or 1) end) end
	end)
end

-- ===== a weapon's own glow (trail + aura) on the held tool =====
function FX.trail(tool, on)
	if not tool then return end
	local tr = tool:FindFirstChild("LabTrail", true)
	if tr and tr:IsA("Trail") then tr.Enabled = on and not lowFx() end -- (Low Detail / Visual Effects Off: no swing trail; lane A bug sweep v274)
end
function FX.aura(tool, on, rate)
	if not tool then return end
	for _, pe in ipairs(tool:GetDescendants()) do
		if pe:IsA("ParticleEmitter") and pe.Name == "LabAura" then
			pe.Enabled = on and not lowFx()
			if rate then -- v295: the full rate; Particles Low / low mode cuts it in SOPPerfGuard (the one owner of emitter rates)
				pe.Rate = rate
			end
		elseif pe:IsA("PointLight") and pe.Name == "LabGlow" then
			pe.Enabled = on and FX.GLOW[tool:GetAttribute("ItemId")] == true
			if rate then pe.Brightness = math.clamp(rate / 10, 0.5, 4) end
		end
	end
end

-- ===== screen tint for the local victim (frozen / zapped), very short =====
function FX.tint(color, dur)
	local cc = Instance.new("ColorCorrectionEffect")
	cc.TintColor = color
	cc.Saturation = -0.2
	cc.Parent = game:GetService("Lighting")
	tween(cc, dur or 0.4, { TintColor = WHITE, Saturation = 0 })
	Debris:AddItem(cc, (dur or 0.4) + 0.1)
end

return FX
````

## s0069-part-1

Path: `ReplicatedStorage/ItemSystem/MovementCore.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `47d6f3a5c879d9a41b94f46211c36e7dde0c788ce15575803d44bb6b1d23a000`.

````lua
-- MovementCore (overnight Nov 2 2026, job B lane itemsM): the shared maths of the movement items, used by BOTH
-- MovementItemsServer (the authority) and MovementItemsClient (the aim marker), so what you see is exactly where you go.
-- Pure functions over a raycast function, so they run the same on the server, the client and in tests.
-- GROUND = the top of a solid non-terrain part (a pillar, a cloud, a bridge): never terrain, never water, never the kill plane.
local Core = { VERSION = 1 }

local function flat(v) return Vector3.new(v.X, 0, v.Z) end
Core.flat = flat
function Core.finite(v)
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z
		and math.abs(v.X) < 1e6 and math.abs(v.Y) < 1e6 and math.abs(v.Z) < 1e6
end
function Core.unitFlat(v, fallback)
	local f = flat(v)
	if f.Magnitude > 0.05 then return f.Unit end
	return fallback or Vector3.new(0, 0, -1)
end

-- the shared raycast exclusion list: every character, the bots, item FX folders, the arena's invisible barrier
function Core.params(Workspace, Players, extra)
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	p.IgnoreWater = false
	local ex = {}
	for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(ex, pl.Character) end end
	for _, n in ipairs({ "Bots", "LabFX", "SOPItemVFX", "LabR4Aim", "MvAim" }) do
		local f = Workspace:FindFirstChild(n)
		if f then table.insert(ex, f) end
	end
	local arena = Workspace:FindFirstChild("Arena")
	local bar = arena and arena:FindFirstChild("ArenaBarrier")
	if bar then table.insert(ex, bar) end
	if extra then for _, e in ipairs(extra) do table.insert(ex, e) end end
	p.FilterDescendantsInstances = ex
	return p
end

function Core.isGround(r)
	if not r or not r.Instance then return false end
	local inst = r.Instance
	if inst:IsA("Terrain") or not inst:IsA("BasePart") then return false end
	if r.Material == Enum.Material.Water then return false end
	if inst.Name == "KillPlane" then return false end
	return r.Normal.Y > 0.6
end

-- cast(origin, dir) -> RaycastResult-like { Instance, Position, Normal, Material } or nil
-- ground under a column: from topY straight down `depth` studs
function Core.groundAt(cast, p, topY, depth)
	local r = cast(Vector3.new(p.X, topY, p.Z), Vector3.new(0, -depth, 0))
	if Core.isGround(r) then return r.Position, r end
	return nil
end

-- BLINK: land on the ground under the crosshair (or the nearest ground short of it, walking back toward you), at most
-- T.range studs (flat) from you. origin/dir = the aim ray (camera through the crosshair).
function Core.blinkSpot(cast, rootPos, origin, dir, T)
	local feetY = rootPos.Y - 3
	local toRoot = (rootPos - origin).Magnitude
	local len = math.min(toRoot + T.range + 8, 400)
	local hit = cast(origin, dir * len)
	local cand = hit and hit.Position or (origin + dir * len)
	if not hit and cand.Y > feetY + T.upTol then return nil end -- the sky: nothing to land on
	local off = flat(cand - rootPos)
	if off.Magnitude < T.minDist then return nil end
	local look = off.Unit
	if hit and Core.isGround(hit) and off.Magnitude <= T.range and cand.Y <= feetY + T.upTol and cand.Y >= feetY - T.downTol then
		return cand, off.Magnitude
	end
	-- the water, a wall or too far: the nearest ground short of it, walking back toward you
	local d = math.min(off.Magnitude, T.range)
	local topY = feetY + T.upTol
	while d >= T.minDist do
		local g = Core.groundAt(cast, rootPos + look * d, topY, T.upTol + T.downTol)
		if g then return g, d end
		d -= T.step
	end
	return nil
end

-- CANNON: the ground under the crosshair if it is in reach, else the farthest ground along where you face
function Core.cannonSpot(cast, rootPos, origin, dir, T)
	local feetY = rootPos.Y - 3
	local toRoot = (rootPos - origin).Magnitude
	local len = math.min(toRoot + T.maxDist + 10, 500)
	local hit = cast(origin, dir * len)
	if hit and Core.isGround(hit) then
		local off = flat(hit.Position - rootPos)
		if off.Magnitude >= T.minDist and off.Magnitude <= T.maxDist and hit.Position.Y <= feetY + T.upTol and hit.Position.Y >= feetY - T.downTol then
			return hit.Position, off.Magnitude
		end
	end
	local look = Core.unitFlat(dir)
	local d = T.maxDist
	while d >= T.minDist do
		local g = Core.groundAt(cast, rootPos + look * d, feetY + T.upTol, T.upTol + T.downTol)
		if g then return g, d end
		d -= T.step
	end
	return nil
end

-- the cannon's flight: horizontal steady, a parabola of apex h on top of the straight line from -> to (as the Comet's leap)
function Core.arcTime(T, dist) return math.min(T.maxFlight, T.flight + T.flightPerStud * dist) end
function Core.arcApex(T, dist) return T.apex + T.apexPerStud * dist end
function Core.arcVel(from, to, dur, h, s)
	local horiz = (to - from) / dur
	return Vector3.new(horiz.X, horiz.Y + 4 * h * (1 - 2 * s) / dur, horiz.Z)
end
function Core.arcPos(from, to, h, s)
	return from:Lerp(to, s) + Vector3.new(0, 4 * h * s * (1 - s), 0)
end

-- CLOUD: the cloud's TOP centre. Where the crosshair points (clamped to T.range flat and between T.below under and
-- T.above over your feet). Aiming close under yourself (inside T.underMe) puts it right under your feet: a save.
function Core.cloudSpot(cast, rootPos, origin, dir, T)
	local feetY = rootPos.Y - 3
	local toRoot = (rootPos - origin).Magnitude
	local len = math.min(toRoot + T.range + 8, 400)
	local hit = cast(origin, dir * len)
	local cand
	if hit and hit.Normal.Y < 0.6 and Core.flat(hit.Normal).Magnitude > 0.1 then
		-- a pillar's side: the cloud sits beside it, not inside it
		cand = hit.Position + Core.flat(hit.Normal).Unit * (T.size / 2 + 0.3)
	elseif hit then
		cand = hit.Position + hit.Normal * 0.2
	else
		-- nothing under the crosshair: the point on the aim ray nearest to "T.range in front of you"
		local along = math.clamp((rootPos - origin):Dot(dir) + T.range * 0.6, 0, len)
		cand = origin + dir * along
	end
	local off = flat(cand - rootPos)
	if off.Magnitude > T.range then cand = Vector3.new(rootPos.X, cand.Y, rootPos.Z) + off.Unit * T.range off = flat(cand - rootPos) end
	local y = math.clamp(cand.Y, feetY - T.below, feetY + T.above)
	local under = false
	if off.Magnitude < T.underMe then
		-- aiming close around yourself: it goes right under your feet (the save when you're falling)
		y = feetY - 0.6
		cand = Vector3.new(rootPos.X, y, rootPos.Z)
		under = true
	end
	return Vector3.new(cand.X, y, cand.Z), under
end

-- BRIDGE: across the gap in front of you. Walks out along where you face: first to the edge of the ground you stand on
-- (at most T.edgeMax studs away), then on to the next ground within T.maxDist of that edge. The deck runs from just
-- before your edge to just onto the far ground; with no ground across, a plank T.freeLen long sticks out over the water.
function Core.bridgeSpan(cast, rootPos, look, T)
	local feetY = rootPos.Y - 3
	look = Core.unitFlat(look)
	local base = Vector3.new(rootPos.X, 0, rootPos.Z)
	local function ground(d) return Core.groundAt(cast, base + look * d, feetY + T.upTol, T.upTol + T.downTol) end
	if not ground(0) then return nil, "air" end -- you must be standing on something
	local d, edge, far = 0, nil, nil
	local edgeMax = T.edgeMax or 60
	while d <= edgeMax do
		if not ground(d) then edge = d break end
		d += 1
	end
	if not edge then return nil, "no edge" end -- solid ground the whole way: no gap in front of you
	d = edge + T.step
	while d <= edge + T.maxDist do
		local g = ground(d)
		if g then far = g break end
		d += T.step
	end
	local startD = math.max(0.5, edge - 2)
	local start = Vector3.new(base.X, feetY, base.Z) + look * startD
	local to, reached
	if far then
		to = Vector3.new(far.X, math.min(far.Y, feetY + T.upTol), far.Z) + look * 2.5
		reached = true
	else
		to = start + look * T.freeLen
		reached = false
	end
	-- anything solid across the deck's path (a taller pillar's side): stop just short of it
	local a = start + Vector3.new(0, 0.6, 0) + look * 2
	local b = to + Vector3.new(0, 0.6, 0)
	if (b - a).Magnitude > 0.5 then
		local block = cast(a, b - a)
		if block and not Core.isGround(block) then
			local stop = flat(block.Position - start).Magnitude - 0.6
			if stop < 4 then return nil, "blocked" end
			to = start + (to - start).Unit * stop
			reached = false
		end
	end
	return { from = start, to = to, reached = reached, edge = edge }
end

-- the user's launch / thrust directions (the server clamps; the client uses the same numbers)
function Core.dashDir(dir, maxY)
	local f = flat(dir)
	if f.Magnitude < 0.05 then return nil end
	local y = math.clamp(dir.Unit.Y, -maxY, maxY)
	return (f.Unit * math.sqrt(1 - y * y) + Vector3.new(0, y, 0)).Unit
end
function Core.jetDir(dir, minY, maxY)
	local f = flat(dir)
	if f.Magnitude < 0.05 then return Vector3.new(0, 1, 0) end
	local y = math.clamp(dir.Unit.Y, minY, maxY)
	return (f.Unit * math.sqrt(1 - y * y) + Vector3.new(0, y, 0)).Unit
end

-- ============================================================================================================
-- round 2 (lane itemsM2)
-- ============================================================================================================
-- a solid wall for Climbing Claws: a steep face of a non-terrain, collidable part (a pillar's side)
function Core.isWall(r, maxNY)
	if not r or not r.Instance then return false end
	local inst = r.Instance
	if inst:IsA("Terrain") or not inst:IsA("BasePart") then return false end
	if r.Material == Enum.Material.Water or inst.Name == "KillPlane" then return false end
	if inst.CanCollide == false then return false end
	return math.abs(r.Normal.Y) < (maxNY or 0.35)
end

-- SKY STAIRS: a staircase climbing along `look` from just in front of your feet. Steps are look-only slabs; one invisible
-- ramp under them (through the middle of every step's top) is what you walk on, then a landing at the top.
-- Returns { base, look, n, rise, run, top } (n = the steps that fit before something solid is in the way) or nil, why.
function Core.stairsPlan(cast, rootPos, look, T)
	local feetY = rootPos.Y - 3
	look = Core.unitFlat(look)
	if not Core.groundAt(cast, rootPos, feetY + 1.5, 4.5) then return nil, "air" end
	local base = Vector3.new(rootPos.X, feetY, rootPos.Z) + look * T.start
	local up = Vector3.new(0, 1, 0)
	local n, top = T.steps, T.top
	-- something solid in the way (a taller pillar's side, a wall): the stairs stop before it
	local prev = Vector3.new(rootPos.X, feetY + 2.6, rootPos.Z)
	for i = 1, T.steps do
		local p = base + look * (T.run * i) + up * (T.rise * i + 2.6)
		local r = cast(prev, p - prev)
		if r then n = i - 1 top = 0 break end
		prev = p
	end
	if n == T.steps then
		local p = base + look * (T.run * n + T.top) + up * (T.rise * n + 2.6)
		local r = cast(prev, p - prev)
		if r then top = math.max(0, (Core.flat(r.Position - prev)).Magnitude - 1.2) end
	end
	if n < (T.minSteps or 3) then return nil, "blocked" end
	return { base = base, look = look, n = n, rise = T.rise, run = T.run, top = top }
end
-- the parts of a staircase: { name, size, cf, collide, glow } (the server builds them; the client's marker draws the ramp)
function Core.stairsParts(plan, T)
	local out = {}
	local look, base, up = plan.look, plan.base, Vector3.new(0, 1, 0)
	local function frame(c) return CFrame.lookAt(c, c + look) end
	for i = 1, plan.n do
		local c = base + look * (plan.run * (i - 0.5)) + up * (plan.rise * i - T.thick / 2)
		table.insert(out, { name = "Step", size = Vector3.new(T.width, T.thick, plan.run), cf = frame(c), collide = false })
		local e = base + look * (plan.run * (i - 1) + 0.15) + up * (plan.rise * i - 0.05)
		table.insert(out, { name = "Edge", size = Vector3.new(T.width + 0.1, 0.14, 0.3), cf = frame(e), collide = false, glow = true })
	end
	-- the ramp you actually walk on: from half a step back at your feet to the top step's middle
	local A = base - look * (plan.run / 2)
	local B = base + look * (plan.run * (plan.n - 0.5)) + up * (plan.rise * plan.n)
	local mid = (A + B) / 2
	local rf = CFrame.lookAt(mid, B)
	table.insert(out, { name = "Ramp", size = Vector3.new(T.width - 0.4, 0.6, (B - A).Magnitude), cf = rf * CFrame.new(0, -0.3, 0), collide = true, ramp = true })
	-- the landing at the top (flush with the ramp's end)
	local len = plan.top + plan.run / 2
	local lc = base + look * (plan.run * (plan.n - 0.5) + len / 2) + up * (plan.rise * plan.n - T.thick / 2)
	table.insert(out, { name = "Landing", size = Vector3.new(T.width, T.thick, len), cf = frame(lc), collide = true })
	return out, A, B
end

-- POGO: the bounce speed of bounce number n (1, 2, ...)
function Core.pogoVy(n, T) return math.min(T.base + T.step * (n - 1), T.max) end

-- the nearest point of segment a-b to p: distance, s (0..1 along a->b), the point
function Core.segDist(p, a, b)
	local ab = b - a
	local L2 = ab:Dot(ab)
	local s = L2 > 1e-6 and math.clamp((p - a):Dot(ab) / L2, 0, 1) or 0
	local q = a + ab * s
	return (p - q).Magnitude, s, q
end

-- ZIPLINE: from a post on the ground you stand on to a post on the ground under the crosshair (or the farthest ground
-- along where you face), up to T.maxDist. The rope runs T.postH over each end's ground; riders hang T.hang under it.
-- Refused when the rope or a rider's body would run through something solid.
function Core.zipPlan(cast, rootPos, origin, dir, T)
	local gA = Core.groundAt(cast, rootPos, rootPos.Y - 1.5, 4.5)
	if not gA then return nil, "air" end
	local spot = Core.cannonSpot(cast, rootPos, origin, dir, T)
	if not spot then return nil, "noground" end
	local up = Vector3.new(0, 1, 0)
	local b = spot + up * T.postH
	if spot.Y > gA.Y + T.upTol then return nil, "uphill" end
	local bR = b - up * T.hang -- where a rider's root arrives
	if Core.flat(bR - rootPos).Magnitude < T.minDist then return nil, "noground" end
	-- the rope from a post at your spot (taller when the rope or a rider's body would scrape your own pillar) to the far
	-- post; the rope and a rider's body (root and knees, hanging under it) must have a clear run
	for _, extra in ipairs({ 0, 3, 6, 9 }) do
		local a = gA + up * (T.postH + extra)
		local aR = a - up * T.hang
		local clear = true
		for _, line in ipairs({ { a, b, 0 }, { aR, bR, 0 }, { aR, bR, 1.6 } }) do
			local s0, e0 = line[1] - up * line[3], line[2] - up * line[3]
			local u = (e0 - s0).Unit
			local s, e = s0 + u * 1, e0 - u * 2.5
			if cast(s, e - s) then clear = false break end
		end
		if clear then
			return { a = a, b = b, aR = aR, bR = bR, groundA = gA, groundB = spot, len = (aR - rootPos).Magnitude + (bR - aR).Magnitude }
		end
	end
	return nil, "blocked"
end

-- ROPE LADDER: the edge of your pillar in front of you (within T.edgeMax) and the pillar's side wall under it; the ladder
-- hangs down that wall from just above the edge.
function Core.ladderPlan(cast, rootPos, look, T)
	local feetY = rootPos.Y - 3
	look = Core.unitFlat(look)
	local base = Vector3.new(rootPos.X, 0, rootPos.Z)
	local function ground(d) return Core.groundAt(cast, base + look * d, feetY + 2, 5) end
	if not ground(0) then return nil, "air" end
	local edge
	for d = 1, T.edgeMax do
		if not ground(d) then edge = d break end
	end
	if not edge then return nil, "noedge" end
	local g0
	for d = edge - 1, 0, -1 do g0 = ground(d) if g0 then break end end
	if not g0 then return nil, "air" end
	local topY = g0.Y
	local o = Vector3.new(base.X, topY - 1.5, base.Z) + look * (edge + 3)
	local hit = cast(o, -look * 6)
	if not hit or math.abs(hit.Normal.Y) > 0.5 then return nil, "noedge" end
	local n = Core.unitFlat(hit.Normal, -look)
	local wallP = hit.Position
	local center = Vector3.new(wallP.X, topY + 1.5 - T.length / 2, wallP.Z) + n * 1.05
	-- the space the ladder hangs in must be clear (another pillar right there, a bridge, ...)
	local s = Vector3.new(wallP.X, topY + 1, wallP.Z) + n * 2.3
	if cast(s, Vector3.new(0, -(T.length - 2), 0)) then return nil, "blocked" end
	return { center = center, n = n, topY = topY, edgeP = Vector3.new(wallP.X, topY, wallP.Z), len = T.length }
end

-- SWING HOOK: a hook bites the sky over the gap in front of you and you swing across on its rope to the next pillar.
-- Walks out along where you face to your edge (within T.edgeMax), then on to the next ground (within T.maxGap of the
-- edge, at most T.upTol higher / T.downTol lower). S = where you take off (just past your edge), E = where you let go
-- (just before the far edge); the pivot hangs over the middle of the gap, T.lift above the higher end.
function Core.swingPlan(cast, rootPos, look, T)
	local feetY = rootPos.Y - 3
	look = Core.unitFlat(look)
	local base = Vector3.new(rootPos.X, 0, rootPos.Z)
	local function ground(d, top, depth) return Core.groundAt(cast, base + look * d, top, depth) end
	if not ground(0, feetY + 2, 5) then return nil, "air" end
	local edge
	for d = 1, T.edgeMax do
		if not ground(d, feetY + 2, 5) then edge = d break end
	end
	if not edge then return nil, "noedge" end
	local gA
	for d = edge - 1, 0, -1 do gA = ground(d, feetY + 2, 5) if gA then break end end
	if not gA then return nil, "air" end
	local far, farD
	for d = edge + 2, edge + T.maxGap, 1 do
		local g = ground(d, gA.Y + T.upTol, T.upTol + T.downTol)
		if g then far, farD = g, d break end
	end
	if not far then return nil, "noground" end
	local up = Vector3.new(0, 1, 0)
	local S = Vector3.new(base.X, gA.Y + 3, base.Z) + look * (edge + 0.5)
	local E = Vector3.new(base.X, far.Y + 3, base.Z) + look * (farD - 1.5)
	local P = (S + E) / 2
	local gap = Core.flat(E - S).Magnitude
	P = Vector3.new(P.X, math.max(S.Y, E.Y) + math.clamp(gap * T.liftPer, T.liftMin, T.liftMax), P.Z)
	local plan = { S = S, E = E, P = P, u = look, landing = far + look * 2.5, rS = (S - P).Magnitude, rE = (E - P).Magnitude }
	plan.thS = math.atan2((S - P):Dot(look), -(S - P).Y)
	plan.thE = math.atan2((E - P):Dot(look), -(E - P).Y)
	plan.time = math.pi * math.sqrt(((plan.rS + plan.rE) / 2) / T.g)
	-- the swing's path (root and feet) must be clear
	local prev
	for i = 0, 16 do
		local q = Core.swingPos(plan, i / 16)
		if prev then
			for _, off in ipairs({ 0, 2.4 }) do
				local a, b = prev - up * off, q - up * off
				if (b - a).Magnitude > 0.05 and cast(a, b - a) then return nil, "blocked" end
			end
		end
		prev = q
	end
	-- and the rope (pivot to the middle of the swing)
	local mid = Core.swingPos(plan, 0.5)
	if cast(P, (mid - P) * 0.95) then return nil, "blocked" end
	return plan
end
-- where the swinger is at s = 0..1 of the swing (pendulum timing: slow at both ends, fastest at the bottom)
function Core.swingPos(plan, s)
	s = math.clamp(s, 0, 1)
	local k = (1 - math.cos(math.pi * s)) / 2
	local th = plan.thS + (plan.thE - plan.thS) * k
	local r = plan.rS + (plan.rE - plan.rS) * k
	return plan.P + plan.u * (math.sin(th) * r) - Vector3.new(0, math.cos(th) * r, 0)
end

-- OFFLINE ROUTE REWORK: persistent item routes bind to support-local points, not stale world coordinates.
function Core.bindSupport(cast, pos)
	local ground, result = Core.groundAt(cast, pos, pos.Y + 2, 6)
	if not ground or not result or not result.Instance then return nil end
	local part = result.Instance
	return { part=part, localPos=part.CFrame:PointToObjectSpace(ground), initialY=ground.Y }
end
function Core.resolveSupport(binding, world)
	if not binding or not binding.part or not binding.part.Parent or not binding.part:IsDescendantOf(world) then return nil end
	local part=binding.part
	if not part:IsA("BasePart") or not part.CanCollide or part.CFrame.UpVector.Y < 0.6 then return nil end
	local pos=part.CFrame:PointToWorldSpace(binding.localPos)
	if binding.initialY and pos.Y<binding.initialY-3 then return nil end
	return Core.finite(pos) and pos or nil
end
function Core.routeFrame(a,b,maxLen,maxRise)
	if not Core.finite(a) or not Core.finite(b) then return nil end
	local delta=b-a local len=delta.Magnitude
	if len<2 or len>maxLen or math.abs(delta.Y)>maxRise then return nil end
	return CFrame.lookAt((a+b)/2,b),len
end

return Core

````

## s0070-part-1

Path: `ReplicatedStorage/ItemSystem/N15Shared.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `d9a0660745d92190a5b129c6e80854dbc2a3c956f7afaf4a4122a58035c5124c`.

````lua
-- N15Shared (ReplicatedStorage.ItemSystem ModuleScript, Nov 15 2026 overnight): the PURE math the Nov 15 items share
-- between the server (LabItemsNov15Server), the client aim helpers (LabItemsNov15Client) and the offline fixtures.
-- No game services, no instances, no I/O: Vector3 arithmetic only, so the fixture runner executes these exact code paths.
local M = {}

function M.clamp(x, a, b)
	if x ~= x then return a end
	if x < a then return a end
	if x > b then return b end
	return x
end

function M.flat(v) return Vector3.new(v.X, 0, v.Z) end

function M.unitFlat(v, fb)
	local f = M.flat(v)
	if f.Magnitude > 0.05 then return f.Unit end
	return fb or Vector3.new(0, 0, -1)
end

function M.finite(v)
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z
		and math.abs(v.X) < 1e6 and math.abs(v.Y) < 1e6 and math.abs(v.Z) < 1e6
end

-- launch velocity for a thrown/shot projectile: flat-biased toward the aim, never straight down into your own feet
function M.solveV0(origin, dir, speed)
	local d = (M.finite(dir) and dir.Magnitude > 0.3) and dir.Unit or Vector3.new(0, 0, -1)
	return origin + d * 0.9 + Vector3.new(0, 0.6, 0), d * speed
end

-- parabola samples for the client's aim arc (same family as ItemSystem.Ballistics: g = (0,-grav,0))
function M.arcPoints(origin, v0, grav, tMax, n)
	local pts = {}
	for i = 0, n do
		local t = tMax * i / n
		pts[i + 1] = origin + v0 * t + Vector3.new(0, -0.5 * grav * t * t, 0)
	end
	return pts
end

-- flight time until the parabola first drops to y (up to tMax); nil if never
function M.dropTime(origin, v0, grav, y, tMax, steps)
	for i = 1, (steps or 40) do
		local t = tMax * i / (steps or 40)
		if origin.Y + v0.Y * t - 0.5 * grav * t * t <= y then return t end
	end
	return nil
end

-- the best target in a flat aim cone. targets: array of tables with .pos (Vector3) and optional .dy extra height slack.
-- Returns (best, dist). Owner filtering happens before the call.
function M.conePick(origin, dirFlat, targets, range, minDot, dy)
	local look = M.unitFlat(dirFlat)
	local best, bestD = nil, nil
	for _, t in ipairs(targets) do
		if M.finite(t.pos) then
			local to = t.pos - origin
			local f = M.flat(to)
			local d = f.Magnitude
			if d <= range and d >= 0.01 and math.abs(to.Y) < (dy or 7) + (t.dy or 0) then
				local dot = d < 1.5 and 1 or f.Unit:Dot(look)
				if dot >= minDot and (bestD == nil or d < bestD) then best, bestD = t, d end
			end
		end
	end
	return best, bestD
end

-- outward flat knock direction for a blast centered at c, hitting at p (never NaN, a dead-center hit goes up-ish)
function M.blastDir(c, p)
	local f = M.flat(p - c)
	if f.Magnitude < 0.15 then return Vector3.new(0, 0.2, -1).Unit end
	return f.Unit
end

-- snowball: radius grows from r0 to r1 over growDist travelled studs
function M.snowballSize(dist, r0, r1, growDist)
	return r0 + (r1 - r0) * M.clamp(dist / math.max(growDist, 1), 0, 1)
end

-- tether: velocities (studs/s, flat) to pull a and b back inside maxDist this step; capped at `cap` each. Zero when inside.
function M.tetherPull(aPos, bPos, maxDist, cap)
	local ab = bPos - aPos
	local f = M.flat(ab)
	local d = f.Magnitude
	if d <= maxDist or d < 0.05 then return Vector3.new(), Vector3.new() end
	local over = math.min(d - maxDist, cap)
	local u = f.Unit
	return u * (over * 0.5) + Vector3.new(0, ab.Y > 0 and math.min(ab.Y, 10) * 0.25 or 0, 0),
		-u * (over * 0.5) + Vector3.new(0, ab.Y < 0 and math.max(ab.Y, -10) * 0.25 or 0, 0)
end

-- homing bee: steer vel toward target with a bounded turn rate (rad/s) at fixed speed
function M.beeSteer(pos, vel, targetPos, speed, turn, dt)
	local want = targetPos - pos
	if want.Magnitude < 0.05 then return vel end
	want = want.Unit * speed
	local cur = M.finite(vel) and vel or Vector3.new(0, 0, -1)
	local a = math.clamp(turn * dt, 0, 1)
	local v = cur:Lerp(want, a)
	if v.Magnitude < 0.05 then return want end
	return v.Unit * speed
end

-- ground roller step (snowball): the next position following the fall line; the caller raycasts for real ground
function M.rollStep(pos, dirFlat, speed, dt)
	return pos + M.unitFlat(dirFlat) * speed * dt
end

-- echo recall validity: the mark must still be within maxDist and not wildly above/below the fighter
function M.echoOk(mark, pos, maxDist)
	if not (M.finite(mark) and M.finite(pos)) then return false end
	local d = (mark - pos).Magnitude
	return d <= maxDist and math.abs(mark.Y - pos.Y) < 120
end

-- dash lane hits: is `p` within `width` of the segment a -> a+dirFlat*dist (flat)?
function M.inLane(a, dirFlat, dist, p, width, dy)
	local u = M.unitFlat(dirFlat)
	local rel = M.flat(p - a)
	local along = rel:Dot(u)
	if along < -1 or along > dist + 1 then return false end
	if math.abs(p.Y - a.Y) > (dy or 6) then return false end
	local side = (rel - u * along).Magnitude
	return side <= width, along
end

return M
````

## s0071-part-1

Path: `ReplicatedStorage/ItemSystem/Nov15ItemModels.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `b75fc2cc7cdc679cf2dcf7653eeeb7f0e306c43516fd3a20337201aeb9f56aeb`.

````lua
-- Nov15ItemModels (Instinct art lane, Nov 15 2026): original Blender-authored geometry for the
-- Nov 15 roster. Design sheets were rendered from THIS data, so built Tools match the sheets.
-- v2 contract: primitives only; rot degrees, matrix product Rx*Ry*Rz; cylinders Y-up {diamX,height,diamZ};
-- wedge full-height face at +Z; balls uniform. No uploads.
return {
	["Anchor Line"] = {
		grip = { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } },
		handle = { shape = "Cylinder", size = { 0.35, 0.9, 0.35 }, color = { 26, 38, 78 } },
		parts = {
			{ shape = "Cylinder", size = { 2, 0.5, 2 }, cframe = { pos = { 0, 0.45, 0 } }, color = { 214, 183, 130 }, name = "Coil1" },
			{ shape = "Cylinder", size = { 1.6, 0.4, 1.6 }, cframe = { pos = { 0, 0.85, 0 } }, color = { 176, 145, 96 }, name = "Coil2" },
			{ shape = "Cylinder", size = { 0.35, 2.2, 0.35 }, cframe = { pos = { 0, 2.1, 0 } }, color = { 38, 56, 110 }, name = "Shaft" },
			{ shape = "Cylinder", size = { 0.3, 1.8, 0.3 }, cframe = { pos = { 0, 3.1, 0 }, rot = { 0, 0, 90 } }, color = { 38, 56, 110 }, name = "Crossbar" },
			{ shape = "Ball", size = { 0.5, 0.5, 0.5 }, cframe = { pos = { -0.95, 3.1, 0 } }, color = { 150, 160, 185 }, material = "Metal", name = "BarL" },
			{ shape = "Ball", size = { 0.5, 0.5, 0.5 }, cframe = { pos = { 0.95, 3.1, 0 } }, color = { 150, 160, 185 }, material = "Metal", name = "BarR" },
			{ shape = "Wedge", size = { 0.7, 0.9, 0.5 }, cframe = { pos = { -0.45, 1.35, 0 }, rot = { 0, 0, 40 } }, color = { 26, 38, 78 }, name = "FlukeL" },
			{ shape = "Wedge", size = { 0.7, 0.9, 0.5 }, cframe = { pos = { 0.45, 1.35, 0 }, rot = { 0, 180, -40 } }, color = { 26, 38, 78 }, name = "FlukeR" },
			{ shape = "Block", size = { 0.6, 0.14, 0.14 }, cframe = { pos = { 0, 3.5, 0 }, rot = { 0, 0, 45 } }, color = { 150, 160, 185 }, material = "Metal", name = "RingA" },
			{ shape = "Block", size = { 0.6, 0.14, 0.14 }, cframe = { pos = { 0, 3.5, 0 }, rot = { 0, 0, -45 } }, color = { 150, 160, 185 }, material = "Metal", name = "RingB" },
		},
		motion = { { part = "RingA", kind = "spin", axis = "y", speed = 1 }, { part = "RingB", kind = "spin", axis = "y", speed = 1 } },
	},
	["Balloon Buddy"] = {
		grip = { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } },
		handle = { shape = "Cylinder", size = { 0.4, 0.9, 0.4 }, color = { 30, 42, 68 } },
		parts = {
			{ shape = "Cylinder", size = { 1.1, 2, 1.1 }, cframe = { pos = { 0, 1.2, 0 } }, color = { 150, 160, 185 }, material = "Metal", name = "Tank" },
			{ shape = "Cylinder", size = { 1.15, 0.25, 1.15 }, cframe = { pos = { 0, 0.45, 0 } }, color = { 255, 59, 92 }, name = "TankBandL" },
			{ shape = "Cylinder", size = { 1.15, 0.25, 1.15 }, cframe = { pos = { 0, 1.95, 0 } }, color = { 255, 59, 92 }, name = "TankBandT" },
			{ shape = "Cylinder", size = { 0.3, 0.4, 0.3 }, cframe = { pos = { 0, 2.4, 0 } }, color = { 30, 42, 68 }, name = "Valve" },
			{ shape = "Cylinder", size = { 0.12, 1.3, 0.12 }, cframe = { pos = { 0.1, 3.2, 0 }, rot = { 0, 0, -6 } }, color = { 248, 250, 255 }, name = "String" },
			{ shape = "Ball", size = { 2, 2, 2 }, cframe = { pos = { 0.25, 4.8, 0 } }, color = { 255, 59, 92 }, name = "Balloon" },
			{ shape = "Ball", size = { 0.5, 0.5, 0.5 }, cframe = { pos = { -0.35, 5.35, 0.75 } }, color = { 248, 250, 255 }, name = "Shine" },
			{ shape = "Wedge", size = { 0.35, 0.4, 0.35 }, cframe = { pos = { 0.22, 3.85, 0 }, rot = { 180, 0, 0 } }, color = { 190, 35, 60 }, name = "Knot" },
		},
		motion = { { part = "Balloon", kind = "bob", amp = 0.15, hz = 1 }, { part = "String", kind = "wobble", amp = 0.06, hz = 1.4 } },
	},
	["Boombox"] = {
		grip = { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } },
		handle = { shape = "Cylinder", size = { 0.3, 0.9, 0.3 }, color = { 24, 26, 34 } },
		parts = {
			{ shape = "Block", size = { 2.6, 1.5, 1.1 }, cframe = { pos = { 0, 1.5, 0 } }, color = { 24, 26, 34 }, name = "Body" },
			{ shape = "Cylinder", size = { 1, 0.18, 1 }, cframe = { pos = { -0.72, 1.45, 0.58 }, rot = { 90, 0, 0 } }, color = { 46, 48, 58 }, name = "SpeakerL" },
			{ shape = "Cylinder", size = { 1, 0.18, 1 }, cframe = { pos = { 0.72, 1.45, 0.58 }, rot = { 90, 0, 0 } }, color = { 46, 48, 58 }, name = "SpeakerR" },
			{ shape = "Cylinder", size = { 0.5, 0.14, 0.5 }, cframe = { pos = { -0.72, 1.45, 0.66 }, rot = { 90, 0, 0 } }, color = { 255, 60, 200 }, material = "Neon", name = "ConeL" },
			{ shape = "Cylinder", size = { 0.5, 0.14, 0.5 }, cframe = { pos = { 0.72, 1.45, 0.66 }, rot = { 90, 0, 0 } }, color = { 255, 60, 200 }, material = "Neon", name = "ConeR" },
			{ shape = "Block", size = { 0.85, 0.55, 0.1 }, cframe = { pos = { 0, 1.45, 0.56 } }, color = { 232, 238, 250 }, material = "Glass", name = "DeckWindow" },
			{ shape = "Block", size = { 0.5, 0.14, 0.1 }, cframe = { pos = { 0, 1.45, 0.62 } }, color = { 255, 60, 200 }, material = "Neon", name = "DeckLine" },
			{ shape = "Block", size = { 2.2, 0.16, 0.85 }, cframe = { pos = { 0, 2.32, 0 } }, color = { 150, 160, 185 }, material = "Metal", name = "TopDeck" },
			{ shape = "Block", size = { 0.24, 0.14, 0.24 }, cframe = { pos = { -0.6, 2.46, 0.15 } }, color = { 24, 26, 34 }, name = "Btn1" },
			{ shape = "Block", size = { 0.24, 0.14, 0.24 }, cframe = { pos = { -0.2, 2.46, 0.15 } }, color = { 24, 26, 34 }, name = "Btn2" },
			{ shape = "Block", size = { 0.24, 0.14, 0.24 }, cframe = { pos = { 0.2, 2.46, 0.15 } }, color = { 24, 26, 34 }, name = "Btn3" },
			{ shape = "Block", size = { 0.24, 0.14, 0.24 }, cframe = { pos = { 0.6, 2.46, 0.15 } }, color = { 255, 60, 200 }, material = "Neon", name = "BtnPlay" },
			{ shape = "Block", size = { 0.16, 0.42, 0.16 }, cframe = { pos = { -0.85, 2.55, 0 } }, color = { 24, 26, 34 }, name = "CarryPostL" },
			{ shape = "Block", size = { 0.16, 0.42, 0.16 }, cframe = { pos = { 0.85, 2.55, 0 } }, color = { 24, 26, 34 }, name = "CarryPostR" },
			{ shape = "Block", size = { 1.86, 0.2, 0.2 }, cframe = { pos = { 0, 2.85, 0 } }, color = { 24, 26, 34 }, name = "CarryBar" },
			{ shape = "Cylinder", size = { 0.1, 1.3, 0.1 }, cframe = { pos = { 1.15, 2.9, -0.35 }, rot = { 0, 0, -28 } }, color = { 150, 160, 185 }, material = "Metal", name = "Antenna" },
			{ shape = "Ball", size = { 0.16, 0.16, 0.16 }, cframe = { pos = { 1.47, 3.5, -0.35 } }, color = { 255, 60, 200 }, material = "Neon", name = "AntennaTip" },
		},
		motion = { { part = "ConeL", kind = "wobble", amp = 0.12, hz = 6 }, { part = "AntennaTip", kind = "bob", amp = 0.08, hz = 2 } },
	},
	["Cherry Bomb"] = {
		grip = { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } },
		handle = { shape = "Cylinder", size = { 0.35, 0.9, 0.35 }, color = { 60, 42, 30 } },
		parts = {
			{ shape = "Ball", size = { 2.3, 2.3, 2.3 }, cframe = { pos = { 0, 1.5, 0 } }, color = { 220, 40, 50 }, name = "Body" },
			{ shape = "Ball", size = { 0.7, 0.7, 0.7 }, cframe = { pos = { -0.7, 2.35, 0.75 } }, color = { 150, 24, 32 }, name = "Cheek" },
			{ shape = "Cylinder", size = { 0.35, 1, 0.35 }, cframe = { pos = { 0.15, 2.9, 0 }, rot = { 0, 0, -14 } }, color = { 60, 42, 30 }, name = "Stem" },
			{ shape = "Block", size = { 0.5, 0.3, 0.5 }, cframe = { pos = { 0, 2.55, 0 } }, color = { 150, 24, 32 }, name = "StemBase" },
			{ shape = "Cylinder", size = { 0.14, 0.6, 0.14 }, cframe = { pos = { 0.38, 3.5, 0 }, rot = { 0, 0, -30 } }, color = { 44, 38, 34 }, name = "Fuse" },
			{ shape = "Ball", size = { 0.34, 0.34, 0.34 }, cframe = { pos = { 0.58, 3.85, 0 } }, color = { 255, 200, 60 }, material = "Neon", name = "Spark" },
		},
		motion = { { part = "Spark", kind = "wobble", amp = 0.15, hz = 6 } },
	},
	["Coco Cannon"] = {
		grip = { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } },
		handle = { shape = "Cylinder", size = { 0.4, 1, 0.4 }, color = { 60, 40, 26 } },
		parts = {
			{ shape = "Cylinder", size = { 1.5, 3.4, 1.5 }, cframe = { pos = { 0, 2, 0 } }, color = { 214, 175, 105 }, name = "Tube" },
			{ shape = "Cylinder", size = { 1.62, 0.3, 1.62 }, cframe = { pos = { 0, 0.75, 0 } }, color = { 176, 138, 78 }, name = "RingL" },
			{ shape = "Cylinder", size = { 1.62, 0.3, 1.62 }, cframe = { pos = { 0, 2, 0 } }, color = { 72, 160, 84 }, name = "RingM" },
			{ shape = "Cylinder", size = { 1.62, 0.3, 1.62 }, cframe = { pos = { 0, 3.25, 0 } }, color = { 176, 138, 78 }, name = "RingT" },
			{ shape = "Cylinder", size = { 1.35, 0.5, 1.35 }, cframe = { pos = { 0, 3.65, 0 } }, color = { 60, 40, 26 }, name = "Muzzle" },
			{ shape = "Ball", size = { 1.15, 1.15, 1.15 }, cframe = { pos = { 0, 3.95, 0 } }, color = { 96, 66, 42 }, name = "Coconut" },
			{ shape = "Ball", size = { 0.14, 0.14, 0.14 }, cframe = { pos = { -0.2, 4.35, 0.42 } }, color = { 60, 40, 26 }, name = "CocoEye1" },
			{ shape = "Ball", size = { 0.14, 0.14, 0.14 }, cframe = { pos = { 0.2, 4.35, 0.42 } }, color = { 60, 40, 26 }, name = "CocoEye2" },
			{ shape = "Ball", size = { 0.14, 0.14, 0.14 }, cframe = { pos = { 0, 4.18, 0.48 } }, color = { 60, 40, 26 }, name = "CocoMouth" },
			{ shape = "Wedge", size = { 0.7, 0.5, 0.9 }, cframe = { pos = { 0, 0.5, -0.95 }, rot = { 0, 180, 0 } }, color = { 72, 160, 84 }, name = "Stock" },
		},
		motion = { { part = "Coconut", kind = "bob", amp = 0.08, hz = 2 } },
	},
	["Comet Caller"] = {
		grip = { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } },
		handle = { shape = "Cylinder", size = { 0.4, 1, 0.4 }, color = { 38, 56, 110 } },
		parts = {
			{ shape = "Cylinder", size = { 0.9, 2.2, 0.9 }, cframe = { pos = { 0, 1.5, 0 } }, color = { 176, 130, 70 }, material = "Metal", name = "TubeLow" },
			{ shape = "Cylinder", size = { 1.05, 0.25, 1.05 }, cframe = { pos = { 0, 0.7, 0 } }, color = { 130, 94, 48 }, material = "Metal", name = "Ring1" },
			{ shape = "Cylinder", size = { 0.7, 1.4, 0.7 }, cframe = { pos = { 0, 2.9, 0 } }, color = { 176, 130, 70 }, material = "Metal", name = "TubeMid" },
			{ shape = "Cylinder", size = { 0.85, 0.25, 0.85 }, cframe = { pos = { 0, 2.35, 0 } }, color = { 130, 94, 48 }, material = "Metal", name = "Ring2" },
			{ shape = "Cylinder", size = { 0.55, 0.5, 0.55 }, cframe = { pos = { 0, 3.8, 0 } }, color = { 255, 210, 60 }, material = "Neon", name = "Lens" },
			{ shape = "Cylinder", size = { 1.3, 0.16, 1.3 }, cframe = { pos = { 0, 1.6, 0.6 }, rot = { 90, 0, 0 } }, color = { 38, 56, 110 }, name = "Dial" },
			{ shape = "Block", size = { 0.7, 0.14, 0.1 }, cframe = { pos = { 0, 1.6, 0.72 }, rot = { 0, 0, 45 } }, color = { 255, 210, 60 }, material = "Neon", name = "DialStar1" },
			{ shape = "Block", size = { 0.7, 0.14, 0.1 }, cframe = { pos = { 0, 1.6, 0.72 }, rot = { 0, 0, -45 } }, color = { 255, 210, 60 }, material = "Neon", name = "DialStar2" },
			{ shape = "Ball", size = { 0.35, 0.35, 0.35 }, cframe = { pos = { 0, 0.25, 0 } }, color = { 38, 56, 110 }, name = "Butt" },
		},
		motion = { { part = "DialStar1", kind = "spin", axis = "z", speed = 1.5 } },
	},
	["Dash Sneakers"] = {
		grip = { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } },
		handle = { shape = "Cylinder", size = { 0.35, 0.8, 0.35 }, color = { 30, 42, 68 } },
		parts = {
			{ shape = "Block", size = { 1.3, 0.45, 2.8 }, cframe = { pos = { 0, 1, 0.2 } }, color = { 30, 42, 68 }, name = "Sole" },
			{ shape = "Block", size = { 1.2, 0.9, 2.2 }, cframe = { pos = { 0, 1.6, -0.15 } }, color = { 248, 250, 255 }, name = "Upper" },
			{ shape = "Ball", size = { 1.2, 1.2, 1.2 }, cframe = { pos = { 0, 1.5, 1.15 } }, color = { 248, 250, 255 }, name = "Toe" },
			{ shape = "Block", size = { 1.3, 0.5, 1 }, cframe = { pos = { 0, 1.9, -0.9 } }, color = { 255, 59, 92 }, name = "Heel" },
			{ shape = "Block", size = { 0.9, 0.18, 0.9 }, cframe = { pos = { 0, 2.1, 0.15 }, rot = { 12, 0, 0 } }, color = { 255, 59, 92 }, name = "LaceBand" },
			{ shape = "Wedge", size = { 0.5, 0.14, 1.2 }, cframe = { pos = { -0.75, 1.65, -0.8 }, rot = { 0, 0, -15 } }, color = { 255, 59, 92 }, name = "WingL" },
			{ shape = "Wedge", size = { 0.5, 0.14, 1.2 }, cframe = { pos = { 0.75, 1.65, -0.8 }, rot = { 0, 0, 15 } }, color = { 255, 59, 92 }, name = "WingR" },
			{ shape = "Block", size = { 0.5, 0.2, 0.7 }, cframe = { pos = { 0, 2.45, -0.75 } }, color = { 190, 35, 60 }, name = "PullTab" },
		},
		motion = { { part = "WingL", kind = "wobble", amp = 0.18, hz = 4 } },
	},
	["Echo Bell"] = {
		grip = { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } },
		handle = { shape = "Cylinder", size = { 0.35, 1.1, 0.35 }, color = { 185, 140, 60 }, material = "Metal" },
		parts = {
			{ shape = "Ball", size = { 0.5, 0.5, 0.5 }, cframe = { pos = { 0, -0.45, 0 } }, color = { 230, 185, 90 }, material = "Metal", name = "KnobEnd" },
			{ shape = "Cylinder", size = { 1.1, 0.5, 1.1 }, cframe = { pos = { 0, 1.9, 0 } }, color = { 230, 185, 90 }, material = "Metal", name = "BellTop" },
			{ shape = "Cylinder", size = { 1.6, 0.7, 1.6 }, cframe = { pos = { 0, 1.35, 0 } }, color = { 230, 185, 90 }, material = "Metal", name = "BellMid" },
			{ shape = "Cylinder", size = { 2.1, 0.6, 2.1 }, cframe = { pos = { 0, 0.85, 0 } }, color = { 230, 185, 90 }, material = "Metal", name = "BellRim" },
			{ shape = "Ball", size = { 0.55, 0.55, 0.55 }, cframe = { pos = { 0, 0.5, 0 } }, color = { 185, 140, 60 }, material = "Metal", name = "Clapper" },
			{ shape = "Cylinder", size = { 1, 0.14, 1 }, cframe = { pos = { 0, 1.45, 0.85 }, rot = { 90, 0, 0 } }, color = { 248, 250, 255 }, name = "ClockFace" },
			{ shape = "Block", size = { 0.1, 0.4, 0.1 }, cframe = { pos = { 0, 1.55, 0.95 } }, color = { 30, 42, 68 }, name = "ClockHandM" },
			{ shape = "Block", size = { 0.3, 0.1, 0.1 }, cframe = { pos = { 0.1, 1.45, 0.95 } }, color = { 30, 42, 68 }, name = "ClockHandH" },
			{ shape = "Ball", size = { 0.25, 0.25, 0.25 }, cframe = { pos = { 0, 2.35, 0 } }, color = { 130, 215, 255 }, material = "Neon", name = "EchoGem" },
		},
		motion = { { part = "EchoGem", kind = "bob", amp = 0.06, hz = 2.4 }, { part = "BellMid", kind = "wobble", amp = 0.05, hz = 3 } },
	},
	["Firework Jar"] = {
		grip = { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } },
		handle = { shape = "Cylinder", size = { 0.35, 0.8, 0.35 }, color = { 160, 125, 80 } },
		parts = {
			{ shape = "Cylinder", size = { 1.7, 1.9, 1.7 }, cframe = { pos = { 0, 1.25, 0 } }, color = { 210, 230, 240 }, material = "Glass", name = "Jar" },
			{ shape = "Cylinder", size = { 1.8, 0.3, 1.8 }, cframe = { pos = { 0, 2.3, 0 } }, color = { 196, 160, 110 }, name = "Lid" },
			{ shape = "Cylinder", size = { 0.22, 2.2, 0.22 }, cframe = { pos = { -0.4, 2.3, 0 }, rot = { 0, 0, 8 } }, color = { 255, 59, 92 }, name = "Rocket1" },
			{ shape = "Cylinder", size = { 0.22, 2.5, 0.22 }, cframe = { pos = { 0.15, 2.4, 0.15 }, rot = { 0, 0, -6 } }, color = { 55, 170, 255 }, name = "Rocket2" },
			{ shape = "Cylinder", size = { 0.22, 2, 0.22 }, cframe = { pos = { 0.45, 2.2, -0.2 }, rot = { 0, 0, 14 } }, color = { 255, 210, 60 }, name = "Rocket3" },
			{ shape = "Ball", size = { 0.3, 0.3, 0.3 }, cframe = { pos = { -0.55, 3.45, 0 } }, color = { 30, 42, 68 }, name = "Tip1" },
			{ shape = "Ball", size = { 0.3, 0.3, 0.3 }, cframe = { pos = { 0.05, 3.7, 0.15 } }, color = { 30, 42, 68 }, name = "Tip2" },
			{ shape = "Ball", size = { 0.3, 0.3, 0.3 }, cframe = { pos = { 0.7, 3.25, -0.2 } }, color = { 30, 42, 68 }, name = "Tip3" },
			{ shape = "Ball", size = { 0.25, 0.25, 0.25 }, cframe = { pos = { 0.05, 3.95, 0.15 } }, color = { 255, 210, 60 }, material = "Neon", name = "Spark" },
		},
		motion = { { part = "Spark", kind = "wobble", amp = 0.18, hz = 5 } },
	},
	["Foam Bat"] = {
		grip = { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } },
		handle = { shape = "Cylinder", size = { 0.45, 1.2, 0.45 }, color = { 30, 42, 68 } },
		parts = {
			{ shape = "Ball", size = { 0.72, 0.72, 0.72 }, cframe = { pos = { 0, -0.25, 0 } }, color = { 30, 42, 68 }, name = "Knob" },
			{ shape = "Cylinder", size = { 0.5, 1.7, 0.5 }, cframe = { pos = { 0, 0.8, 0 } }, color = { 30, 42, 68 }, name = "Grip" },
			{ shape = "Cylinder", size = { 0.64, 0.28, 0.64 }, cframe = { pos = { 0, 1.66, 0 } }, color = { 248, 250, 255 }, name = "TapeRing" },
			{ shape = "Cylinder", size = { 1.05, 1.3, 1.05 }, cframe = { pos = { 0, 2.4, 0 } }, color = { 55, 170, 255 }, name = "BarrelLow" },
			{ shape = "Cylinder", size = { 1.42, 1.6, 1.42 }, cframe = { pos = { 0, 3.7, 0 } }, color = { 55, 170, 255 }, name = "Barrel" },
			{ shape = "Ball", size = { 1.42, 1.42, 1.42 }, cframe = { pos = { 0, 4.6, 0 } }, color = { 248, 250, 255 }, name = "Tip" },
		},
		motion = { { part = "Barrel", kind = "wobble", amp = 0.05, hz = 2.5 } },
	},
	["Frost Shard"] = {
		grip = { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } },
		handle = { shape = "Cylinder", size = { 0.35, 1, 0.35 }, color = { 70, 90, 130 } },
		parts = {
			{ shape = "Cylinder", size = { 0.5, 0.35, 0.5 }, cframe = { pos = { 0, 0.6, 0 } }, color = { 70, 90, 130 }, name = "Wrap1" },
			{ shape = "Cylinder", size = { 0.5, 0.35, 0.5 }, cframe = { pos = { 0, 0.95, 0 } }, color = { 70, 90, 130 }, name = "Wrap2" },
			{ shape = "Block", size = { 0.9, 1.4, 0.9 }, cframe = { pos = { 0, 1.9, 0 }, rot = { 0, 45, 0 } }, color = { 170, 220, 250 }, material = "Glass", name = "CrystalLow" },
			{ shape = "Block", size = { 0.55, 1.4, 0.55 }, cframe = { pos = { 0, 3.1, 0 }, rot = { 0, 45, 0 } }, color = { 170, 220, 250 }, material = "Glass", name = "CrystalMid" },
			{ shape = "Wedge", size = { 0.55, 1.4, 0.55 }, cframe = { pos = { 0, 4.4, 0 }, rot = { 0, 45, 0 } }, color = { 225, 245, 255 }, material = "Neon", name = "CrystalTip" },
			{ shape = "Block", size = { 0.3, 1.4, 0.3 }, cframe = { pos = { 0.6, 2.4, 0.3 }, rot = { 15, 45, 35 } }, color = { 120, 185, 235 }, material = "Glass", name = "ShardL" },
			{ shape = "Block", size = { 0.28, 1.1, 0.28 }, cframe = { pos = { -0.55, 2.6, -0.25 }, rot = { -12, 45, -38 } }, color = { 120, 185, 235 }, material = "Glass", name = "ShardR" },
			{ shape = "Block", size = { 0.24, 0.9, 0.24 }, cframe = { pos = { 0.1, 2.5, -0.55 }, rot = { -35, 10, 8 } }, color = { 120, 185, 235 }, material = "Glass", name = "ShardB" },
		},
		motion = { { part = "CrystalTip", kind = "wobble", amp = 0.08, hz = 1.6 } },
	},
	["Geyser Whistle"] = {
		grip = { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } },
		handle = { shape = "Cylinder", size = { 0.35, 0.9, 0.35 }, color = { 215, 95, 80 } },
		parts = {
			{ shape = "Ball", size = { 1.6, 1.6, 1.6 }, cframe = { pos = { 0, 1.2, 0 } }, color = { 255, 130, 110 }, name = "Shell1" },
			{ shape = "Ball", size = { 1.15, 1.15, 1.15 }, cframe = { pos = { 0.55, 1.85, -0.2 } }, color = { 255, 130, 110 }, name = "Shell2" },
			{ shape = "Ball", size = { 0.75, 0.75, 0.75 }, cframe = { pos = { 0.85, 2.35, -0.3 } }, color = { 215, 95, 80 }, name = "Shell3" },
			{ shape = "Wedge", size = { 0.5, 0.6, 0.5 }, cframe = { pos = { 1, 2.75, -0.35 }, rot = { 0, 0, -35 } }, color = { 215, 95, 80 }, name = "ShellTip" },
			{ shape = "Cylinder", size = { 0.4, 1, 0.4 }, cframe = { pos = { -0.85, 1.6, 0.15 }, rot = { 0, 0, 55 } }, color = { 170, 240, 220 }, name = "Mouthpiece" },
			{ shape = "Ball", size = { 0.45, 0.45, 0.45 }, cframe = { pos = { -1.25, 1.85, 0.2 } }, color = { 170, 240, 220 }, name = "MouthTip" },
			{ shape = "Ball", size = { 0.35, 0.35, 0.35 }, cframe = { pos = { 0.25, 1.9, 0.65 } }, color = { 170, 240, 220 }, material = "Neon", name = "Drop" },
		},
		motion = { { part = "Drop", kind = "bob", amp = 0.1, hz = 1.8 } },
	},
	["Gum Wad"] = {
		grip = { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } },
		handle = { shape = "Cylinder", size = { 0.4, 1, 0.4 }, color = { 176, 138, 90 } },
		parts = {
			{ shape = "Cylinder", size = { 0.35, 1.4, 0.35 }, cframe = { pos = { -0.5, 1.6, 0 }, rot = { 0, 0, 18 } }, color = { 176, 138, 90 }, name = "ForkL" },
			{ shape = "Cylinder", size = { 0.35, 1.4, 0.35 }, cframe = { pos = { 0.5, 1.6, 0 }, rot = { 0, 0, -18 } }, color = { 176, 138, 90 }, name = "ForkR" },
			{ shape = "Ball", size = { 0.45, 0.45, 0.45 }, cframe = { pos = { -0.72, 2.3, 0 } }, color = { 225, 95, 150 }, name = "TipL" },
			{ shape = "Ball", size = { 0.45, 0.45, 0.45 }, cframe = { pos = { 0.72, 2.3, 0 } }, color = { 225, 95, 150 }, name = "TipR" },
			{ shape = "Block", size = { 1.5, 0.16, 0.3 }, cframe = { pos = { 0, 2.25, 0 } }, color = { 225, 95, 150 }, name = "Band" },
			{ shape = "Ball", size = { 1.3, 1.3, 1.3 }, cframe = { pos = { 0, 2.5, 0.35 } }, color = { 255, 140, 190 }, name = "Gum" },
			{ shape = "Block", size = { 1, 0.7, 0.1 }, cframe = { pos = { -0.85, 2.5, 0.35 }, rot = { 0, 0, 25 } }, color = { 248, 250, 255 }, name = "WrapperL" },
			{ shape = "Block", size = { 1, 0.7, 0.1 }, cframe = { pos = { 0.85, 2.5, 0.35 }, rot = { 0, 0, -25 } }, color = { 248, 250, 255 }, name = "WrapperR" },
			{ shape = "Ball", size = { 0.35, 0.35, 0.35 }, cframe = { pos = { -0.25, 2.85, 0.9 } }, color = { 248, 250, 255 }, name = "Shine" },
		},
		motion = { { part = "Gum", kind = "bob", amp = 0.06, hz = 2.2 } },
	},
	["Ice Wall"] = {
		grip = { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } },
		handle = { shape = "Cylinder", size = { 0.35, 0.8, 0.35 }, color = { 70, 100, 150 } },
		parts = {
			{ shape = "Cylinder", size = { 1.9, 0.6, 1.9 }, cframe = { pos = { 0, 0.5, 0 } }, color = { 70, 100, 150 }, name = "Base" },
			{ shape = "Cylinder", size = { 2, 0.18, 2 }, cframe = { pos = { 0, 0.85, 0 } }, color = { 248, 250, 255 }, name = "BaseTrim" },
			{ shape = "Ball", size = { 1.9, 1.9, 1.9 }, cframe = { pos = { 0, 1.9, 0 } }, color = { 200, 230, 245 }, material = "Glass", name = "Globe" },
			{ shape = "Block", size = { 1.1, 0.55, 0.3 }, cframe = { pos = { 0, 1.5, 0 } }, color = { 170, 215, 250 }, name = "WallMid" },
			{ shape = "Block", size = { 0.45, 0.35, 0.3 }, cframe = { pos = { -0.35, 1.95, 0 } }, color = { 170, 215, 250 }, name = "WallL" },
			{ shape = "Block", size = { 0.45, 0.35, 0.3 }, cframe = { pos = { 0.35, 1.95, 0 } }, color = { 170, 215, 250 }, name = "WallR" },
			{ shape = "Ball", size = { 0.2, 0.2, 0.2 }, cframe = { pos = { -0.55, 2.3, 0.5 } }, color = { 248, 250, 255 }, name = "Flake1" },
			{ shape = "Ball", size = { 0.15, 0.15, 0.15 }, cframe = { pos = { 0.4, 2.5, 0.4 } }, color = { 248, 250, 255 }, name = "Flake2" },
			{ shape = "Ball", size = { 0.25, 0.25, 0.25 }, cframe = { pos = { 0, 3, 0 } }, color = { 248, 250, 255 }, material = "Neon", name = "SnowTop" },
		},
		motion = { { part = "Flake1", kind = "bob", amp = 0.15, hz = 0.8 } },
	},
	["Jack Box"] = {
		grip = { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } },
		handle = { shape = "Cylinder", size = { 0.35, 0.9, 0.35 }, color = { 96, 48, 170 } },
		parts = {
			{ shape = "Block", size = { 2.2, 1.9, 2.2 }, cframe = { pos = { 0, 1.4, 0 } }, color = { 150, 80, 245 }, name = "Box" },
			{ shape = "Block", size = { 2.35, 0.35, 2.35 }, cframe = { pos = { 0, 2.45, 0 } }, color = { 96, 48, 170 }, name = "Lid" },
			{ shape = "Block", size = { 2.35, 0.3, 2.35 }, cframe = { pos = { 0, 0.5, 0 } }, color = { 96, 48, 170 }, name = "Base" },
			{ shape = "Ball", size = { 0.5, 0.5, 0.5 }, cframe = { pos = { 0, 1.45, 1.15 } }, color = { 255, 210, 60 }, material = "Neon", name = "Eye" },
			{ shape = "Cylinder", size = { 0.18, 0.7, 0.18 }, cframe = { pos = { 1.35, 1.4, 0 }, rot = { 0, 0, 90 } }, color = { 150, 160, 185 }, material = "Metal", name = "CrankArm" },
			{ shape = "Block", size = { 0.9, 0.28, 0.28 }, cframe = { pos = { 1.7, 1.4, 0 } }, color = { 255, 210, 60 }, name = "CrankBar1" },
			{ shape = "Block", size = { 0.28, 0.9, 0.28 }, cframe = { pos = { 1.7, 1.4, 0 } }, color = { 255, 210, 60 }, name = "CrankBar2" },
			{ shape = "Ball", size = { 0.4, 0.4, 0.4 }, cframe = { pos = { 1.7, 1.4, 0 } }, color = { 255, 210, 60 }, name = "CrankHub" },
			{ shape = "Block", size = { 0.5, 0.5, 0.1 }, cframe = { pos = { 0, 1, 1.12 }, rot = { 0, 0, 45 } }, color = { 255, 210, 60 }, name = "StarV" },
			{ shape = "Block", size = { 0.5, 0.5, 0.1 }, cframe = { pos = { 0, 1.85, 1.12 } }, color = { 255, 210, 60 }, name = "StarDot" },
		},
		motion = { { part = "CrankHub", kind = "spin", axis = "x", speed = 3 } },
	},
	["Magnet Mitt"] = {
		grip = { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } },
		handle = { shape = "Cylinder", size = { 0.4, 1, 0.4 }, color = { 30, 42, 68 } },
		parts = {
			{ shape = "Cylinder", size = { 0.7, 0.5, 0.7 }, cframe = { pos = { -0.5, 1.15, 0 } }, color = { 200, 208, 220 }, material = "Metal", name = "TipL" },
			{ shape = "Cylinder", size = { 0.7, 0.5, 0.7 }, cframe = { pos = { 0.5, 1.15, 0 } }, color = { 200, 208, 220 }, material = "Metal", name = "TipR" },
			{ shape = "Cylinder", size = { 0.55, 1.6, 0.55 }, cframe = { pos = { -0.5, 2.2, 0 } }, color = { 220, 40, 50 }, name = "PoleL" },
			{ shape = "Cylinder", size = { 0.55, 1.6, 0.55 }, cframe = { pos = { 0.5, 2.2, 0 } }, color = { 220, 40, 50 }, name = "PoleR" },
			{ shape = "Cylinder", size = { 1.55, 0.7, 1.55 }, cframe = { pos = { 0, 3, 0 }, rot = { 90, 0, 0 } }, color = { 220, 40, 50 }, name = "HorseCurve" },
			{ shape = "Block", size = { 0.34, 0.34, 0.34 }, cframe = { pos = { 0, 3, 0.85 }, rot = { 0, 0, 45 } }, color = { 255, 235, 130 }, material = "Neon", name = "Spark" },
		},
		motion = { { part = "Spark", kind = "wobble", amp = 0.2, hz = 5 } },
	},
	["Meteor Mitt"] = {
		grip = { pos = { 0, 0.2, 0 }, rot = { 0, 0, 0 } },
		handle = { shape = "Block", size = { 0.5, 0.5, 0.5 }, color = { 140, 32, 26 } },
		parts = {
			{ shape = "Ball", size = { 2.3, 2.3, 2.3 }, cframe = { pos = { 0, 1.3, 0.5 } }, color = { 196, 48, 36 }, name = "Mitt" },
			{ shape = "Ball", size = { 0.9, 0.9, 0.9 }, cframe = { pos = { 0.95, 0.75, 0.55 } }, color = { 196, 48, 36 }, name = "Thumb" },
			{ shape = "Block", size = { 2, 0.9, 1.6 }, cframe = { pos = { 0, -0.15, 0.25 } }, color = { 140, 32, 26 }, name = "Cuff" },
			{ shape = "Block", size = { 2.1, 0.25, 1.7 }, cframe = { pos = { 0, 0.25, 0.25 } }, color = { 150, 160, 185 }, material = "Metal", name = "CuffBand" },
			{ shape = "Block", size = { 0.28, 1.3, 0.14 }, cframe = { pos = { 0.45, 1.5, 1.62 }, rot = { 0, 0, 22 } }, color = { 255, 140, 40 }, material = "Neon", name = "Crack1" },
			{ shape = "Block", size = { 0.22, 0.95, 0.14 }, cframe = { pos = { -0.4, 1.3, 1.64 }, rot = { 0, 0, -18 } }, color = { 255, 140, 40 }, material = "Neon", name = "Crack2" },
			{ shape = "Block", size = { 0.18, 0.6, 0.14 }, cframe = { pos = { 0.05, 0.8, 1.6 }, rot = { 0, 0, 8 } }, color = { 255, 140, 40 }, material = "Neon", name = "Crack3" },
		},
		motion = { { part = "Crack1", kind = "wobble", amp = 0.08, hz = 3 } },
	},
	["Party Popper"] = {
		grip = { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } },
		handle = { shape = "Cylinder", size = { 0.35, 0.8, 0.35 }, color = { 248, 250, 255 } },
		parts = {
			{ shape = "Cylinder", size = { 1.1, 0.6, 1.1 }, cframe = { pos = { 0, 0.6, 0 } }, color = { 255, 59, 92 }, name = "ConeS1" },
			{ shape = "Cylinder", size = { 0.95, 0.55, 0.95 }, cframe = { pos = { 0, 1.15, 0 } }, color = { 248, 250, 255 }, name = "ConeS2" },
			{ shape = "Cylinder", size = { 0.8, 0.5, 0.8 }, cframe = { pos = { 0, 1.65, 0 } }, color = { 255, 59, 92 }, name = "ConeS3" },
			{ shape = "Cylinder", size = { 0.65, 0.45, 0.65 }, cframe = { pos = { 0, 2.1, 0 } }, color = { 248, 250, 255 }, name = "ConeS4" },
			{ shape = "Cylinder", size = { 0.5, 0.4, 0.5 }, cframe = { pos = { 0, 2.5, 0 } }, color = { 255, 59, 92 }, name = "ConeS5" },
			{ shape = "Ball", size = { 0.28, 0.28, 0.28 }, cframe = { pos = { 0, 2.95, 0 } }, color = { 255, 210, 60 }, name = "Confetti1" },
			{ shape = "Ball", size = { 0.22, 0.22, 0.22 }, cframe = { pos = { 0.35, 2.8, 0.1 } }, color = { 55, 170, 255 }, name = "Confetti2" },
			{ shape = "Ball", size = { 0.24, 0.24, 0.24 }, cframe = { pos = { -0.3, 2.85, -0.1 } }, color = { 28, 200, 92 }, name = "Confetti3" },
			{ shape = "Ball", size = { 0.2, 0.2, 0.2 }, cframe = { pos = { 0.1, 3.1, -0.25 } }, color = { 150, 80, 245 }, name = "Confetti4" },
			{ shape = "Block", size = { 0.35, 0.1, 0.18 }, cframe = { pos = { -0.15, 3.05, 0.2 }, rot = { 20, 30, 45 } }, color = { 255, 59, 92 }, name = "Streamer1" },
			{ shape = "Block", size = { 0.35, 0.1, 0.18 }, cframe = { pos = { 0.25, 2.9, -0.15 }, rot = { -15, 60, -30 } }, color = { 255, 210, 60 }, name = "Streamer2" },
		},
		motion = { { part = "Confetti1", kind = "bob", amp = 0.1, hz = 2.5 } },
	},
	["Pogo Stick"] = {
		grip = { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } },
		handle = { shape = "Cylinder", size = { 0.35, 0.9, 0.35 }, color = { 30, 42, 68 } },
		parts = {
			{ shape = "Cylinder", size = { 0.3, 3.4, 0.3 }, cframe = { pos = { 0, 2.2, 0 } }, color = { 130, 220, 70 }, name = "Shaft" },
			{ shape = "Cylinder", size = { 0.34, 0.9, 0.34 }, cframe = { pos = { -0.75, 3.9, 0 } }, color = { 30, 42, 68 }, name = "GripL" },
			{ shape = "Cylinder", size = { 0.34, 0.9, 0.34 }, cframe = { pos = { 0.75, 3.9, 0 } }, color = { 30, 42, 68 }, name = "GripR" },
			{ shape = "Cylinder", size = { 0.28, 1.6, 0.28 }, cframe = { pos = { 0, 3.9, 0 }, rot = { 0, 0, 90 } }, color = { 90, 170, 45 }, name = "Handlebar" },
			{ shape = "Cylinder", size = { 0.75, 0.25, 0.75 }, cframe = { pos = { 0, 2, 0 }, rot = { 0, 0, 90 } }, color = { 200, 208, 220 }, material = "Metal", name = "Peg" },
			{ shape = "Cylinder", size = { 0.7, 0.22, 0.7 }, cframe = { pos = { 0, 1.35, 0 } }, color = { 200, 208, 220 }, material = "Metal", name = "Spring1" },
			{ shape = "Cylinder", size = { 0.55, 0.22, 0.55 }, cframe = { pos = { 0, 1.05, 0 } }, color = { 130, 220, 70 }, name = "Spring2" },
			{ shape = "Cylinder", size = { 0.7, 0.22, 0.7 }, cframe = { pos = { 0, 0.75, 0 } }, color = { 200, 208, 220 }, material = "Metal", name = "Spring3" },
			{ shape = "Cylinder", size = { 0.55, 0.22, 0.55 }, cframe = { pos = { 0, 0.45, 0 } }, color = { 130, 220, 70 }, name = "Spring4" },
			{ shape = "Ball", size = { 0.55, 0.55, 0.55 }, cframe = { pos = { 0, 0.1, 0 } }, color = { 30, 42, 68 }, name = "Tip" },
		},
		motion = { { part = "Spring2", kind = "bob", amp = 0.08, hz = 3 } },
	},
	["Slime Puddle"] = {
		grip = { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } },
		handle = { shape = "Cylinder", size = { 0.35, 0.8, 0.35 }, color = { 196, 150, 90 } },
		parts = {
			{ shape = "Cylinder", size = { 1.5, 1.9, 1.5 }, cframe = { pos = { 0, 1.3, 0 } }, color = { 200, 225, 240 }, material = "Glass", name = "Jar" },
			{ shape = "Cylinder", size = { 1.25, 1.2, 1.25 }, cframe = { pos = { 0, 0.95, 0 } }, color = { 90, 220, 90 }, name = "Slime" },
			{ shape = "Ball", size = { 0.5, 0.5, 0.5 }, cframe = { pos = { 0.35, 1.6, 0.25 } }, color = { 90, 220, 90 }, name = "Bubble1" },
			{ shape = "Ball", size = { 0.3, 0.3, 0.3 }, cframe = { pos = { -0.3, 1.45, 0.35 } }, color = { 46, 150, 60 }, name = "Bubble2" },
			{ shape = "Cylinder", size = { 1.6, 0.3, 1.6 }, cframe = { pos = { 0, 2.3, 0 } }, color = { 196, 150, 90 }, name = "Lid" },
			{ shape = "Ball", size = { 0.45, 0.45, 0.45 }, cframe = { pos = { 0, 2.55, 0 } }, color = { 196, 150, 90 }, name = "Knob" },
			{ shape = "Ball", size = { 0.4, 0.4, 0.4 }, cframe = { pos = { 0.62, 2.1, 0.45 } }, color = { 90, 220, 90 }, name = "Drip1" },
			{ shape = "Ball", size = { 0.28, 0.28, 0.28 }, cframe = { pos = { 0.68, 1.75, 0.5 } }, color = { 90, 220, 90 }, name = "Drip2" },
		},
		motion = { { part = "Bubble1", kind = "bob", amp = 0.08, hz = 1.2 } },
	},
	["Smoke Puff"] = {
		grip = { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } },
		handle = { shape = "Cylinder", size = { 0.35, 0.8, 0.35 }, color = { 140, 115, 165 } },
		parts = {
			{ shape = "Ball", size = { 1.9, 1.9, 1.9 }, cframe = { pos = { 0, 1.1, 0 } }, color = { 195, 170, 215 }, name = "Pouch" },
			{ shape = "Ball", size = { 1.4, 1.4, 1.4 }, cframe = { pos = { 0, 0.65, 0 } }, color = { 140, 115, 165 }, name = "PouchBottom" },
			{ shape = "Cylinder", size = { 0.6, 0.5, 0.6 }, cframe = { pos = { 0, 2.15, 0 } }, color = { 195, 170, 215 }, name = "Neck" },
			{ shape = "Cylinder", size = { 0.7, 0.22, 0.7 }, cframe = { pos = { 0, 1.95, 0 } }, color = { 30, 42, 68 }, name = "Tie" },
			{ shape = "Ball", size = { 0.55, 0.55, 0.55 }, cframe = { pos = { 0, 2.5, 0 } }, color = { 195, 170, 215 }, name = "Knot" },
			{ shape = "Block", size = { 0.5, 0.35, 0.1 }, cframe = { pos = { 0.35, 2.42, 0 }, rot = { 0, 0, -30 } }, color = { 140, 115, 165 }, name = "KnotTailL" },
			{ shape = "Block", size = { 0.5, 0.35, 0.1 }, cframe = { pos = { -0.35, 2.42, 0 }, rot = { 0, 0, 30 } }, color = { 140, 115, 165 }, name = "KnotTailR" },
			{ shape = "Ball", size = { 0.35, 0.35, 0.35 }, cframe = { pos = { 0.6, 1.5, 0.7 } }, color = { 248, 250, 255 }, name = "Patch" },
		},
		motion = { { part = "Pouch", kind = "wobble", amp = 0.04, hz = 2 } },
	},
	["Snap Trap"] = {
		grip = { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } },
		handle = { shape = "Cylinder", size = { 0.35, 0.8, 0.35 }, color = { 30, 42, 68 } },
		parts = {
			{ shape = "Cylinder", size = { 2.4, 0.35, 2.4 }, cframe = { pos = { 0, 0.45, 0 } }, color = { 220, 40, 50 }, name = "Base" },
			{ shape = "Cylinder", size = { 1.2, 0.2, 1.2 }, cframe = { pos = { 0, 0.68, 0 } }, color = { 110, 118, 132 }, material = "Metal", name = "Pan" },
			{ shape = "Cylinder", size = { 0.3, 2.3, 0.3 }, cframe = { pos = { 0, 0.85, 0 }, rot = { 90, 0, 0 } }, color = { 170, 178, 190 }, material = "Metal", name = "Axle" },
			{ shape = "Block", size = { 0.28, 1.5, 0.28 }, cframe = { pos = { -0.75, 1.35, 0.55 }, rot = { 20, 0, 28 } }, color = { 170, 178, 190 }, material = "Metal", name = "JawL1" },
			{ shape = "Block", size = { 0.28, 1.5, 0.28 }, cframe = { pos = { -0.95, 1.35, -0.2 }, rot = { -8, 0, 34 } }, color = { 170, 178, 190 }, material = "Metal", name = "JawL2" },
			{ shape = "Block", size = { 0.28, 1.5, 0.28 }, cframe = { pos = { 0.75, 1.35, 0.55 }, rot = { 20, 0, -28 } }, color = { 170, 178, 190 }, material = "Metal", name = "JawR1" },
			{ shape = "Block", size = { 0.28, 1.5, 0.28 }, cframe = { pos = { 0.95, 1.35, -0.2 }, rot = { -8, 0, -34 } }, color = { 170, 178, 190 }, material = "Metal", name = "JawR2" },
			{ shape = "Ball", size = { 0.35, 0.35, 0.35 }, cframe = { pos = { -1.2, 2, -0.35 } }, color = { 110, 118, 132 }, material = "Metal", name = "ToothL" },
			{ shape = "Ball", size = { 0.35, 0.35, 0.35 }, cframe = { pos = { 1.2, 2, -0.35 } }, color = { 110, 118, 132 }, material = "Metal", name = "ToothR" },
			{ shape = "Ball", size = { 0.3, 0.3, 0.3 }, cframe = { pos = { 0, 0.75, 0 } }, color = { 220, 40, 50 }, material = "Neon", name = "TriggerGlow" },
		},
		motion = { { part = "TriggerGlow", kind = "wobble", amp = 0.15, hz = 4 } },
	},
	["Snowball Roll"] = {
		grip = { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } },
		handle = { shape = "Cylinder", size = { 0.35, 0.9, 0.35 }, color = { 90, 160, 225 } },
		parts = {
			{ shape = "Ball", size = { 1.5, 1.5, 1.5 }, cframe = { pos = { 0, 1.1, 0 } }, color = { 130, 200, 255 }, name = "Mitten" },
			{ shape = "Ball", size = { 0.6, 0.6, 0.6 }, cframe = { pos = { 0.75, 1.05, 0.35 } }, color = { 130, 200, 255 }, name = "Thumb" },
			{ shape = "Cylinder", size = { 1.1, 0.5, 1.1 }, cframe = { pos = { 0, 0.35, 0 } }, color = { 90, 160, 225 }, name = "Cuff" },
			{ shape = "Cylinder", size = { 1.15, 0.18, 1.15 }, cframe = { pos = { 0, 0.55, 0 } }, color = { 248, 250, 255 }, name = "CuffStripe" },
			{ shape = "Ball", size = { 1.7, 1.7, 1.7 }, cframe = { pos = { 0, 2.7, 0 } }, color = { 225, 240, 252 }, name = "Snowball" },
			{ shape = "Ball", size = { 0.4, 0.4, 0.4 }, cframe = { pos = { 0.55, 3.15, 0.6 } }, color = { 248, 250, 255 }, name = "Sparkle1" },
			{ shape = "Ball", size = { 0.25, 0.25, 0.25 }, cframe = { pos = { -0.5, 2.5, 0.7 } }, color = { 248, 250, 255 }, name = "Sparkle2" },
		},
		motion = { { part = "Snowball", kind = "wobble", amp = 0.05, hz = 2 } },
	},
	["Spring Boots"] = {
		grip = { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } },
		handle = { shape = "Cylinder", size = { 0.35, 0.8, 0.35 }, color = { 30, 42, 68 } },
		parts = {
			{ shape = "Block", size = { 1.9, 0.35, 0.6 }, cframe = { pos = { 0, 3.9, -0.1 } }, color = { 205, 110, 25 }, name = "CarryBar" },
			{ shape = "Block", size = { 1, 0.5, 1.9 }, cframe = { pos = { -0.6, 2.2, 0.2 } }, color = { 255, 150, 40 }, name = "SoleL" },
			{ shape = "Block", size = { 1, 1.1, 1.3 }, cframe = { pos = { -0.6, 3, -0.1 } }, color = { 255, 150, 40 }, name = "UpperL" },
			{ shape = "Ball", size = { 1, 1, 1 }, cframe = { pos = { -0.6, 2.75, 0.75 } }, color = { 205, 110, 25 }, name = "ToeL" },
			{ shape = "Block", size = { 1.04, 0.3, 1.34 }, cframe = { pos = { -0.6, 3.5, -0.1 } }, color = { 30, 42, 68 }, name = "CuffL" },
			{ shape = "Block", size = { 0.5, 0.16, 0.5 }, cframe = { pos = { -0.6, 1.9, 0.2 }, rot = { 0, -10, 0 } }, color = { 190, 200, 215 }, material = "Metal", name = "CoilL0" },
			{ shape = "Block", size = { 0.5, 0.16, 0.5 }, cframe = { pos = { -0.6, 1.55, 0.2 }, rot = { 0, 10, 0 } }, color = { 190, 200, 215 }, material = "Metal", name = "CoilL1" },
			{ shape = "Block", size = { 0.5, 0.16, 0.5 }, cframe = { pos = { -0.6, 1.2, 0.2 }, rot = { 0, -10, 0 } }, color = { 190, 200, 215 }, material = "Metal", name = "CoilL2" },
			{ shape = "Block", size = { 0.5, 0.16, 0.5 }, cframe = { pos = { -0.6, 0.85, 0.2 }, rot = { 0, 10, 0 } }, color = { 190, 200, 215 }, material = "Metal", name = "CoilL3" },
			{ shape = "Block", size = { 0.9, 0.25, 1.6 }, cframe = { pos = { -0.6, 0.45, 0.2 } }, color = { 30, 42, 68 }, name = "PadL" },
			{ shape = "Block", size = { 1, 0.5, 1.9 }, cframe = { pos = { 0.6, 2.2, 0.2 } }, color = { 255, 150, 40 }, name = "SoleR" },
			{ shape = "Block", size = { 1, 1.1, 1.3 }, cframe = { pos = { 0.6, 3, -0.1 } }, color = { 255, 150, 40 }, name = "UpperR" },
			{ shape = "Ball", size = { 1, 1, 1 }, cframe = { pos = { 0.6, 2.75, 0.75 } }, color = { 205, 110, 25 }, name = "ToeR" },
			{ shape = "Block", size = { 1.04, 0.3, 1.34 }, cframe = { pos = { 0.6, 3.5, -0.1 } }, color = { 30, 42, 68 }, name = "CuffR" },
			{ shape = "Block", size = { 0.5, 0.16, 0.5 }, cframe = { pos = { 0.6, 1.9, 0.2 }, rot = { 0, -10, 0 } }, color = { 190, 200, 215 }, material = "Metal", name = "CoilR0" },
			{ shape = "Block", size = { 0.5, 0.16, 0.5 }, cframe = { pos = { 0.6, 1.55, 0.2 }, rot = { 0, 10, 0 } }, color = { 190, 200, 215 }, material = "Metal", name = "CoilR1" },
			{ shape = "Block", size = { 0.5, 0.16, 0.5 }, cframe = { pos = { 0.6, 1.2, 0.2 }, rot = { 0, -10, 0 } }, color = { 190, 200, 215 }, material = "Metal", name = "CoilR2" },
			{ shape = "Block", size = { 0.5, 0.16, 0.5 }, cframe = { pos = { 0.6, 0.85, 0.2 }, rot = { 0, 10, 0 } }, color = { 190, 200, 215 }, material = "Metal", name = "CoilR3" },
			{ shape = "Block", size = { 0.9, 0.25, 1.6 }, cframe = { pos = { 0.6, 0.45, 0.2 } }, color = { 30, 42, 68 }, name = "PadR" },
		},
		motion = { { part = "CoilL0", kind = "bob", amp = 0.06, hz = 3 } },
	},
	["Storm Rod"] = {
		grip = { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } },
		handle = { shape = "Cylinder", size = { 0.35, 1, 0.35 }, color = { 54, 60, 76 } },
		parts = {
			{ shape = "Cylinder", size = { 0.5, 1.8, 0.5 }, cframe = { pos = { 0, 1.1, 0 } }, color = { 84, 92, 110 }, name = "Rod" },
			{ shape = "Cylinder", size = { 0.58, 0.3, 0.58 }, cframe = { pos = { 0, 0.55, 0 } }, color = { 255, 210, 60 }, material = "Metal", name = "Band1" },
			{ shape = "Cylinder", size = { 0.58, 0.3, 0.58 }, cframe = { pos = { 0, 1.6, 0 } }, color = { 255, 210, 60 }, material = "Metal", name = "Band2" },
			{ shape = "Ball", size = { 0.6, 0.6, 0.6 }, cframe = { pos = { 0, 2.15, 0 } }, color = { 255, 240, 90 }, material = "Neon", name = "Core" },
			{ shape = "Cylinder", size = { 0.22, 1.1, 0.22 }, cframe = { pos = { -0.35, 2.8, 0 }, rot = { 0, 0, 18 } }, color = { 255, 210, 60 }, material = "Metal", name = "ForkL" },
			{ shape = "Cylinder", size = { 0.22, 1.1, 0.22 }, cframe = { pos = { 0.35, 2.8, 0 }, rot = { 0, 0, -18 } }, color = { 255, 210, 60 }, material = "Metal", name = "ForkR" },
			{ shape = "Ball", size = { 0.3, 0.3, 0.3 }, cframe = { pos = { -0.52, 3.35, 0 } }, color = { 255, 240, 90 }, material = "Neon", name = "ForkTipL" },
			{ shape = "Ball", size = { 0.3, 0.3, 0.3 }, cframe = { pos = { 0.52, 3.35, 0 } }, color = { 255, 240, 90 }, material = "Neon", name = "ForkTipR" },
		},
		motion = { { part = "Core", kind = "bob", amp = 0.08, hz = 2 } },
	},
	["Tether Ball"] = {
		grip = { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } },
		handle = { shape = "Cylinder", size = { 0.4, 0.9, 0.4 }, color = { 176, 145, 96 } },
		parts = {
			{ shape = "Cylinder", size = { 1.4, 0.9, 1.4 }, cframe = { pos = { 0, 0.7, 0 } }, color = { 176, 145, 96 }, name = "Spool" },
			{ shape = "Cylinder", size = { 1.6, 0.22, 1.6 }, cframe = { pos = { 0, 0.25, 0 } }, color = { 214, 183, 130 }, name = "SpoolLipB" },
			{ shape = "Cylinder", size = { 1.6, 0.22, 1.6 }, cframe = { pos = { 0, 1.15, 0 } }, color = { 214, 183, 130 }, name = "SpoolLipT" },
			{ shape = "Cylinder", size = { 0.12, 1.2, 0.12 }, cframe = { pos = { 0.1, 1.8, 0 }, rot = { 0, 0, -8 } }, color = { 248, 250, 255 }, name = "Rope" },
			{ shape = "Ball", size = { 1.8, 1.8, 1.8 }, cframe = { pos = { 0.25, 3.2, 0 } }, color = { 255, 150, 40 }, name = "Ball" },
			{ shape = "Cylinder", size = { 1.85, 0.35, 1.85 }, cframe = { pos = { 0.25, 3.2, 0 } }, color = { 248, 250, 255 }, name = "Stripe" },
			{ shape = "Ball", size = { 0.4, 0.4, 0.4 }, cframe = { pos = { -0.35, 3.7, 0.65 } }, color = { 248, 250, 255 }, name = "Shine" },
		},
		motion = { { part = "Ball", kind = "bob", amp = 0.12, hz = 1.1 }, { part = "Rope", kind = "wobble", amp = 0.08, hz = 1.6 } },
	},
	["Tide Trident"] = {
		grip = { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } },
		handle = { shape = "Cylinder", size = { 0.35, 1.2, 0.35 }, color = { 30, 42, 68 } },
		parts = {
			{ shape = "Ball", size = { 0.5, 0.5, 0.5 }, cframe = { pos = { 0, -0.5, 0 } }, color = { 230, 190, 110 }, name = "Pommel" },
			{ shape = "Cylinder", size = { 0.4, 2.6, 0.4 }, cframe = { pos = { 0, 1.5, 0 } }, color = { 26, 148, 150 }, name = "Shaft" },
			{ shape = "Cylinder", size = { 0.55, 0.35, 0.55 }, cframe = { pos = { 0, 2.6, 0 } }, color = { 230, 190, 110 }, name = "Collar" },
			{ shape = "Block", size = { 1.7, 0.4, 0.45 }, cframe = { pos = { 0, 2.95, 0 } }, color = { 16, 96, 104 }, name = "Crossbar" },
			{ shape = "Cylinder", size = { 0.34, 1.3, 0.34 }, cframe = { pos = { 0, 3.6, 0 } }, color = { 230, 190, 110 }, name = "ProngM" },
			{ shape = "Cylinder", size = { 0.3, 1, 0.3 }, cframe = { pos = { -0.68, 3.45, 0 } }, color = { 230, 190, 110 }, name = "ProngL" },
			{ shape = "Cylinder", size = { 0.3, 1, 0.3 }, cframe = { pos = { 0.68, 3.45, 0 } }, color = { 230, 190, 110 }, name = "ProngR" },
			{ shape = "Ball", size = { 0.42, 0.42, 0.42 }, cframe = { pos = { 0, 4.35, 0 } }, color = { 26, 148, 150 }, name = "TipM" },
			{ shape = "Ball", size = { 0.36, 0.36, 0.36 }, cframe = { pos = { -0.68, 4.05, 0 } }, color = { 26, 148, 150 }, name = "TipL" },
			{ shape = "Ball", size = { 0.36, 0.36, 0.36 }, cframe = { pos = { 0.68, 4.05, 0 } }, color = { 26, 148, 150 }, name = "TipR" },
		},
		motion = { { part = "TipM", kind = "bob", amp = 0.06, hz = 2.2 } },
	},
	["Tornado Totem"] = {
		grip = { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } },
		handle = { shape = "Cylinder", size = { 0.3, 0.8, 0.3 }, color = { 120, 84, 58 } },
		parts = {
			{ shape = "Block", size = { 1.7, 0.45, 1.7 }, cframe = { pos = { 0, 0.55, 0 } }, color = { 120, 84, 58 }, name = "Base" },
			{ shape = "Block", size = { 1.35, 0.75, 1.35 }, cframe = { pos = { 0, 1.15, 0 } }, color = { 206, 150, 108 }, name = "Tier1" },
			{ shape = "Block", size = { 0.2, 0.2, 0.12 }, cframe = { pos = { -0.3, 1.2, 0.68 } }, color = { 30, 42, 68 }, name = "Eye1L" },
			{ shape = "Block", size = { 0.2, 0.2, 0.12 }, cframe = { pos = { 0.3, 1.2, 0.68 } }, color = { 30, 42, 68 }, name = "Eye1R" },
			{ shape = "Block", size = { 1.05, 0.7, 1.05 }, cframe = { pos = { 0, 1.88, 0 } }, color = { 226, 204, 170 }, name = "Tier2" },
			{ shape = "Block", size = { 0.17, 0.17, 0.1 }, cframe = { pos = { -0.24, 1.93, 0.53 } }, color = { 30, 42, 68 }, name = "Eye2L" },
			{ shape = "Block", size = { 0.17, 0.17, 0.1 }, cframe = { pos = { 0.24, 1.93, 0.53 } }, color = { 30, 42, 68 }, name = "Eye2R" },
			{ shape = "Block", size = { 0.8, 0.55, 0.8 }, cframe = { pos = { 0, 2.5, 0 } }, color = { 206, 150, 108 }, name = "Tier3" },
			{ shape = "Block", size = { 0.95, 0.26, 0.95 }, cframe = { pos = { 0, 2.9, 0.13 }, rot = { 0, 0, 0 } }, color = { 72, 235, 235 }, material = "Neon", name = "Swirl1" },
			{ shape = "Block", size = { 0.85, 0.26, 0.85 }, cframe = { pos = { -0.075, 3.16, 0.106 }, rot = { 0, 35, 0 } }, color = { 72, 235, 235 }, material = "Neon", name = "Swirl2" },
			{ shape = "Block", size = { 0.75, 0.26, 0.75 }, cframe = { pos = { -0.122, 3.42, 0.044 }, rot = { 0, 70, 0 } }, color = { 72, 235, 235 }, material = "Neon", name = "Swirl3" },
			{ shape = "Block", size = { 0.65, 0.26, 0.65 }, cframe = { pos = { -0.126, 3.68, -0.034 }, rot = { 0, 105, 0 } }, color = { 72, 235, 235 }, material = "Neon", name = "Swirl4" },
			{ shape = "Block", size = { 0.55, 0.26, 0.55 }, cframe = { pos = { -0.084, 3.94, -0.1 }, rot = { 0, 140, 0 } }, color = { 72, 235, 235 }, material = "Neon", name = "Swirl5" },
			{ shape = "Block", size = { 0.45, 0.26, 0.45 }, cframe = { pos = { -0.011, 4.2, -0.13 }, rot = { 0, 175, 0 } }, color = { 72, 235, 235 }, material = "Neon", name = "Swirl6" },
			{ shape = "Block", size = { 0.35, 0.26, 0.35 }, cframe = { pos = { 0.065, 4.46, -0.113 }, rot = { 0, 210, 0 } }, color = { 72, 235, 235 }, material = "Neon", name = "Swirl7" },
			{ shape = "Ball", size = { 0.4, 0.4, 0.4 }, cframe = { pos = { 0, 4.85, 0 } }, color = { 72, 235, 235 }, material = "Neon", name = "SwirlTip" },
		},
		motion = { { part = "Swirl3", kind = "spin", axis = "y", speed = 2.2 } },
	},
	["Web Shot"] = {
		grip = { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } },
		handle = { shape = "Cylinder", size = { 0.4, 0.9, 0.4 }, color = { 96, 104, 126 } },
		parts = {
			{ shape = "Cylinder", size = { 1.3, 0.6, 1.3 }, cframe = { pos = { 0, 0.8, 0 } }, color = { 96, 104, 126 }, name = "Strap" },
			{ shape = "Block", size = { 1.1, 0.9, 1.4 }, cframe = { pos = { 0, 1.6, 0 } }, color = { 150, 160, 185 }, name = "Body" },
			{ shape = "Cylinder", size = { 0.45, 0.7, 0.45 }, cframe = { pos = { 0, 1.55, 1 }, rot = { 90, 0, 0 } }, color = { 30, 42, 68 }, name = "Nozzle" },
			{ shape = "Cylinder", size = { 0.3, 0.3, 0.3 }, cframe = { pos = { 0, 1.55, 1.35 }, rot = { 90, 0, 0 } }, color = { 248, 250, 255 }, name = "NozzleTip" },
			{ shape = "Block", size = { 0.7, 0.7, 0.5 }, cframe = { pos = { 0, 2.35, -0.25 } }, color = { 248, 250, 255 }, name = "Cartridge" },
			{ shape = "Block", size = { 0.74, 0.2, 0.54 }, cframe = { pos = { 0, 2.35, -0.25 } }, color = { 255, 59, 92 }, name = "CartridgeBand" },
			{ shape = "Ball", size = { 0.28, 0.28, 0.28 }, cframe = { pos = { 0.45, 1.95, 0.5 } }, color = { 255, 59, 92 }, material = "Neon", name = "Button" },
		},
		motion = { { part = "Button", kind = "wobble", amp = 0.12, hz = 3 } },
	},
	["Zippy Bee"] = {
		grip = { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } },
		handle = { shape = "Cylinder", size = { 0.4, 1, 0.4 }, color = { 150, 80, 50 } },
		parts = {
			{ shape = "Cylinder", size = { 1.3, 0.9, 1.3 }, cframe = { pos = { 0, 0.7, 0 } }, color = { 196, 110, 70 }, name = "Pot" },
			{ shape = "Cylinder", size = { 1.5, 0.3, 1.5 }, cframe = { pos = { 0, 1.15, 0 } }, color = { 150, 80, 50 }, name = "PotRim" },
			{ shape = "Cylinder", size = { 0.14, 0.7, 0.14 }, cframe = { pos = { 0, 1.6, 0 } }, color = { 72, 160, 84 }, name = "Stem" },
			{ shape = "Ball", size = { 1.3, 1.3, 1.3 }, cframe = { pos = { 0, 2.6, 0 } }, color = { 255, 210, 60 }, name = "Bee" },
			{ shape = "Cylinder", size = { 1.34, 0.22, 1.34 }, cframe = { pos = { 0, 2.35, 0 } }, color = { 30, 42, 68 }, name = "Stripe1" },
			{ shape = "Cylinder", size = { 1.34, 0.22, 1.34 }, cframe = { pos = { 0, 2.85, 0 } }, color = { 30, 42, 68 }, name = "Stripe2" },
			{ shape = "Ball", size = { 0.2, 0.2, 0.2 }, cframe = { pos = { -0.28, 2.75, 0.62 } }, color = { 30, 42, 68 }, name = "EyeL" },
			{ shape = "Ball", size = { 0.2, 0.2, 0.2 }, cframe = { pos = { 0.28, 2.75, 0.62 } }, color = { 30, 42, 68 }, name = "EyeR" },
			{ shape = "Block", size = { 0.85, 0.12, 0.5 }, cframe = { pos = { -0.75, 3.15, -0.15 }, rot = { 0, 15, 25 } }, color = { 248, 250, 255 }, name = "WingL" },
			{ shape = "Block", size = { 0.85, 0.12, 0.5 }, cframe = { pos = { 0.75, 3.15, -0.15 }, rot = { 0, -15, -25 } }, color = { 248, 250, 255 }, name = "WingR" },
			{ shape = "Wedge", size = { 0.4, 0.4, 0.5 }, cframe = { pos = { 0, 2.5, -0.8 }, rot = { 180, 0, 0 } }, color = { 30, 42, 68 }, name = "Stinger" },
		},
		motion = { { part = "WingL", kind = "wobble", amp = 0.25, hz = 8 }, { part = "Bee", kind = "bob", amp = 0.1, hz = 2 } },
	},
}
````

## s0072-part-1

Path: `ReplicatedStorage/ItemSystem/ProjectileFX.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `d530eb427588f5372d0a92a78562a8c5e4ef02bd45e035e62e677581587107a3`.

````lua
-- ProjectileFX (Tab, v96): draws projectiles on every client along the shared Ballistics path. The server decides hits;
-- this only shows them. The shooter's own shot appears instantly (local nonce) and is linked to the server's copy.
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local Ballistics = require(script.Parent:WaitForChild("Ballistics"))
local Defs = require(script.Parent:WaitForChild("ItemDefs"))

local ProjectileFX = {}
-- v284 (items FX match the rev3 look): the thrown Black Hole Bomb's trail + glow were the old purple; the rev3 bomb is gunmetal
-- with CYAN neon. Look only: ItemDefs (and every hit number in it) is untouched; ItemClient's boom flash reads this too.
ProjectileFX.REV3 = {
	BlackHoleBomb = { trail = Color3.fromRGB(120, 245, 255), glow = Color3.fromRGB(43, 240, 255) },
	Hookshot = { trail = Color3.fromRGB(255, 214, 120) }, -- v285: brass claw (was a grey trail)
	-- v389c: the Swap Blaster and Freeze Ray bolts are plain balls (no model); they now glow in their own colour with a trail
	SwapBlaster = { trail = Color3.fromRGB(205, 120, 255), glow = Color3.fromRGB(190, 110, 255), neon = true },
	FreezeRay = { trail = Color3.fromRGB(170, 240, 255), glow = Color3.fromRGB(120, 220, 255), neon = true },
}
-- v285 Hookshot rework: the claw's look + feel live in HookshotFX (found lazily, so this module still loads without it)
local hookFX = nil
local function HF()
	if hookFX == nil then
		local ok, m = pcall(function() local s = script.Parent:FindFirstChild("HookshotFX") return s and require(s) end)
		hookFX = (ok and m) or false
	end
	return hookFX or nil
end
ProjectileFX.hookFX = HF
function ProjectileFX.trailColor(itemId)
	local r = ProjectileFX.REV3[itemId]
	local d = Defs.Items[itemId]
	return (r and r.trail) or (d and d.proj and d.proj.trail)
end
function ProjectileFX.glowColor(itemId)
	local r = ProjectileFX.REV3[itemId]
	local d = Defs.Items[itemId]
	return (r and r.glow) or (d and d.proj and d.proj.glow)
end
local live = {}        -- [key] = { model, origin, v0, g, t0, life, ended }
ProjectileFX._live = live -- SOP v391: Chronos's Temporal Stasis holds projectiles in the air on every screen (StarterPlayerScripts.TemporalStasis holds their t0)
local byServer = {}    -- server id -> key
local byNonce = {}     -- local nonce -> key
local fxFolder

local function folder()
	if fxFolder and fxFolder.Parent then return fxFolder end
	fxFolder = Workspace:FindFirstChild("SOPItemFX")
	if not fxFolder then
		fxFolder = Instance.new("Folder")
		fxFolder.Name = "SOPItemFX"
		fxFolder.Parent = Workspace
	end
	return fxFolder
end
ProjectileFX.folder = folder

local function prep(m)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then d.Anchored = true d.CanCollide = false d.CanQuery = false d.CanTouch = false d.CastShadow = false end
	end
	if m:IsA("BasePart") then m.Anchored = true m.CanCollide = false m.CanQuery = false m.CanTouch = false end
end

local function fallback(itemId)
	local d = Defs.Items[itemId]
	local p = Instance.new("Part")
	if d and d.proj and d.proj.ball then -- pebbles etc.
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.new(d.proj.ball, d.proj.ball, d.proj.ball)
		p.Material = Enum.Material.SmoothPlastic
		p.Color = d.proj.ballColor or d.color
		return p
	end
	p.Size = Vector3.new(0.18, 0.18, 2.4)
	p.Material = Enum.Material.SmoothPlastic
	p.Color = d and d.color or Color3.new(1, 1, 1)
	return p
end

local function makeVisual(itemId)
	local d = Defs.Items[itemId]
	local assets = script.Parent:FindFirstChild("Assets")
	local tpl = d and d.proj and d.proj.visual and assets and assets:FindFirstChild(d.proj.visual) -- v389c: Swap Blaster / Freeze Ray shots have no visual name (ball only) -> nil lookup threw here
	local m = tpl and tpl:Clone() or fallback(itemId)
	local r3 = ProjectileFX.REV3[itemId]
	if not tpl and r3 and r3.neon and m:IsA("BasePart") then m.Material = Enum.Material.Neon end -- v389c
	prep(m)
	-- a faint white trail behind every projectile
	local main = m:IsA("BasePart") and m or m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart", true)
	if main then
		local ta = Instance.new("Attachment") ta.Position = Vector3.new(0, 0.07, 0.6) ta.Parent = main
		local tb = Instance.new("Attachment") tb.Position = Vector3.new(0, -0.07, 0.6) tb.Parent = main
		local tr = Instance.new("Trail")
		tr.Attachment0 = ta tr.Attachment1 = tb
		tr.Lifetime = 0.18
		tr.LightEmission = 1
		tr.FaceCamera = true
		tr.Color = ColorSequence.new(ProjectileFX.trailColor(itemId) or Color3.new(1, 1, 1))
		tr.Transparency = NumberSequence.new(0.55, 1)
		tr.WidthScale = NumberSequence.new(1, 0)
		tr.Parent = main
	end
	local glowC = ProjectileFX.glowColor(itemId)
	if main and glowC then
		local l = Instance.new("PointLight")
		l.Color = glowC l.Range = 10 l.Brightness = 2.5 l.Shadows = false
		l.Parent = main
		local fa = Instance.new("Attachment") fa.Parent = main
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Rate = 40 pe.Lifetime = NumberRange.new(0.2, 0.35) pe.Speed = NumberRange.new(0.5, 1.5)
		pe.LightEmission = 1 pe.Color = ColorSequence.new(glowC)
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0) })
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
		pe.Parent = fa
	end
	m.Parent = folder()
	return m
end

local function place(m, cf, rotDeg)
	if rotDeg then cf = cf * CFrame.Angles(math.rad(rotDeg), 0, 0) end
	if m:IsA("BasePart") then m.CFrame = cf else m:PivotTo(cf) end
end
local function rotOf(itemId) local d = Defs.Items[itemId] return d and d.proj and d.proj.visualRot end

-- v107: a boomerang flies flat and spins about the vertical (its flat side faces up), centred on its balance point
local function boomerangCF(pos, t, proj)
	return CFrame.new(pos) * CFrame.Angles(0, -math.rad(proj.spinY or 1080) * t, 0) * CFrame.Angles(math.rad(-90), 0, 0)
end
-- v107 Fishing Rod: the line runs from the rod tip of whoever cast it to the bobber
local function attachLine(m, shooter, proj)
	local tool = shooter and shooter:FindFirstChildOfClass("Tool")
	local tip = tool and tool:FindFirstChild("RodTip", true)
	local main = m:IsA("BasePart") and m or m.PrimaryPart
	if not (tip and tip:IsA("Attachment") and main) then return end
	local eye = Instance.new("Attachment")
	eye.Name = "LineEye"
	local pivot = m:IsA("Model") and m:GetPivot() or main.CFrame
	eye.Position = main.CFrame:PointToObjectSpace(pivot:PointToWorldSpace((proj and proj.lineEye) or Vector3.new(0, 0.47, 0))) -- v111: + lineEye (grapple claw's rope loop)
	eye.Parent = main
	local b = Instance.new("Beam")
	b.Name = "FishingLine"
	b.Attachment0 = tip
	b.Attachment1 = eye
	b.Width0 = 0.05 b.Width1 = 0.05
	b.FaceCamera = true
	b.Segments = 2
	b.LightEmission = 0.3
	b.Color = ColorSequence.new((proj and proj.lineColor) or Color3.fromRGB(245, 245, 245))
	if proj and proj.lineWidth then b.Width0 = proj.lineWidth b.Width1 = proj.lineWidth end
	b.Transparency = NumberSequence.new(0.1)
	b.Parent = main
end

local seq = 0
function ProjectileFX.spawn(itemId, origin, v0, gravity, life, shooter)
	seq += 1
	local key = seq
	local m = makeVisual(itemId)
	local d = Defs.Items[itemId]
	local proj = (d and d.proj) or { gravity = gravity }
	if proj.path then life = Ballistics.pathLife(proj, v0) end
	live[key] = { model = m, origin = origin, v0 = v0, g = gravity, t0 = os.clock(), life = life or 3, itemId = itemId, proj = proj }
	if proj.path == "boomerang" then place(m, boomerangCF(origin, 0, proj)) else place(m, CFrame.lookAt(origin, origin + v0), rotOf(itemId)) end
	if proj.line then pcall(attachLine, m, shooter, proj) end
	live[key].shooter = shooter
	local hf = HF()
	if hf and itemId == hf.ID then pcall(hf.onSpawn, m, shooter, proj) end
	return key
end

-- v731: snap a flying visual onto the server's authoritative path. Origin/v0/gravity change only when they really
-- differ (the server clamped a quick draw's charge or snapped the muzzle to the head); the clock always shifts by the
-- trip time so the visual's t matches the server's t and hits land exactly when they appear to.
function ProjectileFX.reseed(key, origin, v0, gravity, elapsed)
	local p = live[key]
	if not p or p.ended then return end
	if typeof(origin) == "Vector3" and typeof(v0) == "Vector3" then
		if (p.v0 - v0).Magnitude > 0.05 or (p.origin - origin).Magnitude > 0.05 then
			p.origin, p.v0 = origin, v0
			if type(gravity) == "number" then p.g = gravity end
			if p.proj and p.proj.path then p.life = Ballistics.pathLife(p.proj, v0) end
		end
	end
	if type(elapsed) == "number" and elapsed == elapsed and elapsed > 0 then p.t0 = os.clock() - math.min(elapsed, 2) end
end
function ProjectileFX.linkServer(serverId, key) byServer[serverId] = key end
function ProjectileFX.linkNonce(nonce, key) byNonce[nonce] = key end
function ProjectileFX.keyForNonce(nonce) return byNonce[nonce] end
function ProjectileFX.keyForServer(id) return byServer[id] end
function ProjectileFX.itemOf(key) local p = live[key] return p and p.itemId end

-- stop a projectile at pos; arrows stick in what they hit for a moment
function ProjectileFX.finish(key, pos, how, what)
	local p = live[key]
	if not p or p.ended then return end
	p.ended = true
	live[key] = nil
	for k2, v in pairs(byServer) do if v == key then byServer[k2] = nil end end
	for k2, v in pairs(byNonce) do if v == key then byNonce[k2] = nil end end
	local hf = HF()
	if hf and p.itemId == hf.ID then -- v285: the claw bites / rides / reels home instead of vanishing
		local ok, took = pcall(hf.onFinish, p.model, pos, how, p.shooter, what)
		if ok and took then return end
	end
	local d = Defs.Items[p.itemId]
	local stick = d and d.proj and d.proj.stick and (how == "world")
	if stick and pos then
		local t = math.min(os.clock() - p.t0, p.life)
		local vel = p.proj and Ballistics.pathVel(p.proj, p.origin, p.v0, t) or Ballistics.velocity(p.v0, p.g, t)
		place(p.model, CFrame.lookAt(pos, pos + vel) * CFrame.new(0, 0, 0.5))
		Debris:AddItem(p.model, 2.5)
	else
		p.model:Destroy()
	end
end

RunService.RenderStepped:Connect(function()
	local now = os.clock()
	for key, p in pairs(live) do
		local t = now - p.t0
		if t > p.life + 0.5 then
			p.model:Destroy()
			live[key] = nil
			for k2, v in pairs(byServer) do if v == key then byServer[k2] = nil end end
			for k2, v in pairs(byNonce) do if v == key then byNonce[k2] = nil end end
		elseif p.proj and p.proj.path == "boomerang" then
			place(p.model, boomerangCF(Ballistics.pathPos(p.proj, p.origin, p.v0, math.min(t, p.life)), t, p.proj))
		else
			local pos = Ballistics.position(p.origin, p.v0, p.g, t)
			local vel = Ballistics.velocity(p.v0, p.g, t)
			if vel.Magnitude > 0.01 then
				local d = Defs.Items[p.itemId]
				local spin = d and d.proj and d.proj.spin -- v103: tumbling throwables (Throwing Axe)
				place(p.model, CFrame.lookAt(pos, pos + vel), spin and ((rotOf(p.itemId) or 0) - spin * t) or rotOf(p.itemId))
			end
		end
	end
end)

return ProjectileFX
````

## s0073-part-1

Path: `ReplicatedStorage/ItemSystem/VfxAssets.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `86bd5e2bd302ff96818823e252f0858e18bbbf28a2572ed1ccde316d4877a68c`.

````lua
-- SOP VFX asset manifest. ids are numbers; use "rbxassetid://"..id
return {
	textures = {
		beam_spiral = 96990909768893,
		facet_hex = 90725357350729,
		flip_lightning = 124320809586458,
		flip_smoke_puff = 77012001892344,
		flip_spark_burst = 94895492377970,
		flip_star_flash = 119860509531870,
		glow_dot = 85711339377155,
		ground_crack = 117755910981099,
		impact_burst = 75833989907925,
		ring_halo = 83710523515380,
		rune_a = 113072565868067,
		rune_b = 71806827119925,
		rune_c = 109879719804437,
		shockwave_ring = 116412073988279,
		slash_eroded = 111414950159275,
		slash_strip = 78706882295643,
		swirl_streaks = 85434424111075,
		wind_streak = 105436664427445,
	},
	meshes = {
		beam_tube = 138483495386841,
		bubble_sphere = 111095025001579,
		crystal_shard = 82114533217250,
		dome_hemisphere = 82470883011126,
		rock_chunk = 107481545625768,
		shockwave_flat = 137385970293686,
		shockwave_torus = 85779128871145,
		slash_arc_h = 84962781526872,
		slash_arc_v = 104787729600370,
		spike_shard = 138989906744093,
		spin_ring = 86935157348416,
		spiral_beam = 137108853357024,
		tornado_cone = 106991115343375,
	},
	models = {
		beam_tube = 81272295766458,
		bubble_sphere = 130256309988991,
		crystal_shard = 76168577774170,
		dome_hemisphere = 81490667050974,
		rock_chunk = 125348505597449,
		shockwave_flat = 139356085811547,
		shockwave_torus = 92030809370996,
		slash_arc_h = 134884663206437,
		slash_arc_v = 118828612165876,
		spike_shard = 125363111223186,
		spin_ring = 75035948819051,
		spiral_beam = 121914541947192,
		tornado_cone = 80030596667583,
	},
	icons = {
		stomp_boots = 108103584046997,
		bonk_hammer = 129478990223079,
		boom_blaster = 113986602912634,
		punch_glove_gun = 98117912391248,
		thunder_staff = 103631811966912,
		rocket_dash = 121877037827425,
		grapple_hook = 81349943459708,
		bounce_pad = 134776103687204,
		blink_crystal = 129460539773704,
		banana_peel = 122029422898716,
		snap_trap = 75671061837386,
		spring_mine = 98531254735725,
		fake_item_box = 73411806891798,
		giant_potion = 122245412871943,
		tornado_fan = 79015979663696,
		bubble_shield = 128658399211587,
		speed_soda = 132567764233504,
		angel_wings = 124653562434472,
		ice_wall = 118740279181051,
		meteor_strike = 95195287232648,
	},
	meshSizes = {
		beam_tube = Vector3.new(1.0, 0.975, 1.0),
		bubble_sphere = Vector3.new(2, 2, 2),
		crystal_shard = Vector3.new(0.6, 1.4, 0.52),
		dome_hemisphere = Vector3.new(2, 1, 2),
		rock_chunk = Vector3.new(0.789, 0.552, 0.792),
		shockwave_flat = Vector3.new(2, 0, 2),
		shockwave_torus = Vector3.new(2, 0.24, 2),
		slash_arc_h = Vector3.new(1.992, 0.1, 0.913),
		slash_arc_v = Vector3.new(0, 1.992, 0.913),
		spike_shard = Vector3.new(0.707, 2, 0.707),
		spin_ring = Vector3.new(2, 0.35, 2),
		spiral_beam = Vector3.new(1, 1, 1.035),
		tornado_cone = Vector3.new(1.988, 2, 1.988),
	},
	flipbooks = {
		flip_spark_burst = true,
		flip_smoke_puff = true,
		flip_star_flash = true,
		flip_lightning = true,
	},
}
````

## s0074-part-1

Path: `ReplicatedStorage/ItemSystem/WorldAimPlans.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `3067857e725c4970c35925f69fb8c48c5f0270184f5fc57b85200af8c82b3f46`.

````lua
-- Read-only presentation mirrors of existing planners. No input, damage, remote or movement writes.
local Players=game:GetService("Players")
local Workspace=game:GetService("Workspace")
local RS=game:GetService("ReplicatedStorage")
local Defs=require(RS:WaitForChild("KitAbilities"))
local M={}
local function now() return os.clock() end
local function Builderman()
local DEF=Defs['Builderman'] or {}
local CFG = { COOLDOWN = DEF.cooldown or 16, RANGE = 110, CONE = 30, WIDE_CONE = 60, WIDTH = 6, PLANK = 2, GAP = 0.25, THICK = 0.6, BUILD_DT = 0.028,
	LIFE = 7, WARN = 1.5, SHORT_LIFE = 5, LEDGE = 22, PAD = 12, INSET = 4, AIM_FRESH = 1.5, WATER_Y = -1 }
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude < 0.05 then return fb end return f.Unit end
local function pillarTop(m)
	local t = m:FindFirstChild("capital_geom", true)
	if t and t:IsA("BasePart") then return t end
	local by = -math.huge
	for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") and d.Position.Y > by then t, by = d, d.Position.Y end end
	return t
end
local function falling(m) return m and (m:GetAttribute("SOPCollapsing") == true or m:GetAttribute("SOPCollapsed") == true) end
local function pillarOf(inst)
	local arena = Workspace:FindFirstChild("Arena")
	while inst and arena and inst.Parent ~= arena do inst = inst.Parent end
	return (inst and arena and inst.Parent == arena) and inst or nil
end
local function rayParams(char)
	local ex = {} local folder=Workspace:FindFirstChild("BuilderBridges") if folder then table.insert(ex,folder) end
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex, p.Character) end end
	for _, n in ipairs({ "Bots", "CenterLoot", "AbilityFX", "PhoenixFX", "JudasFX", "NecromancerFX", "FlashFX" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	if char then table.insert(ex, char) end
	local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Exclude rp.FilterDescendantsInstances = ex rp.IgnoreWater = true
	return rp
end
-- the plan: the target pillar (aim cone), the bridge start (his own edge along the line) and end (INSET inside the far edge)
local function plan(char, pos, aim)
	local rp = rayParams(char)
	local g = Workspace:Raycast(pos, Vector3.new(0, -8, 0), rp)
	local own = g and pillarOf(g.Instance) or nil
	local feetY = g and g.Position.Y or (pos.Y - 3)
	local arena = Workspace:FindFirstChild("Arena")
	if not arena then return nil end
	local best, bestS
	-- the aimed pillar inside the cone; nothing there -> the pillar nearest his look inside a wider cone (so a bridge, not a
	-- ledge out to sea, whenever he faces roughly toward any pillar)
	for _, cone in ipairs({ CFG.CONE, CFG.WIDE_CONE }) do
		for _, m in ipairs(arena:GetChildren()) do
			if m:IsA("Model") and m.Name ~= "WaterController" and m ~= own and not falling(m) then
				local t = pillarTop(m)
				if t and t.Size.X > 20 then
					local d = flat(t.Position - pos)
					local ang = math.deg(math.acos(math.clamp(d.Unit:Dot(aim), -1, 1)))
					local topY = t.Position.Y + t.Size.Y / 2
					if ang <= cone and d.Magnitude <= CFG.RANGE + math.min(t.Size.X, t.Size.Z) / 2 and topY > CFG.WATER_Y + 4 then
						local s = ang + d.Magnitude * 0.1
						if not bestS or s < bestS then best, bestS = { m = m, t = t, topY = topY }, s end
					end
				end
			end
		end
		if best then break end
	end
	if not best then return nil, own, g end
	local dir = unitFlat(best.t.Position - pos, aim)
	-- walk from him toward the target: the last ground point on his side, the first ground point on the far side
	local startP, endP
	local lastOwn
	for d = 0, CFG.RANGE + 30, 1 do
		local p = pos + dir * d
		local hit = Workspace:Raycast(Vector3.new(p.X, math.max(feetY, best.topY) + 6, p.Z), Vector3.new(0, -30, 0), rp)
		local m = hit and pillarOf(hit.Instance)
		if not startP then
			if m ~= nil and m ~= best.m and math.abs(hit.Position.Y - feetY) < 3 then lastOwn = hit.Position
			elseif lastOwn then startP = lastOwn end
		elseif m == best.m and hit and hit.Position.Y > best.topY - 1.2 then
			-- on the flat top now (not the capital's flared lip): end INSET studs further in, at the top's real height there
			local e = hit.Position + dir * CFG.INSET
			local h2 = Workspace:Raycast(Vector3.new(e.X, best.topY + 8, e.Z), Vector3.new(0, -20, 0), rp)
			endP = (h2 and pillarOf(h2.Instance) == best.m) and h2.Position or e
			break
		end
	end
	if not startP then startP = Vector3.new(pos.X, feetY, pos.Z) end
	if not endP then return nil, own, g end
	local span = flat(endP - startP).Magnitude
	if span < 6 or span > CFG.RANGE + 10 then return nil, own, g end
	return { start = startP - dir * 1.5, finish = endP, dir = dir, target = best.m, span = span }
end
-- the fallbacks: in the air -> a pad under his feet; on a pillar with nothing in the cone -> a ledge out from his edge
local function fallbackPlan(char, pos, aim, own, g, vel)
	local rp = rayParams(char)
	if not g then
		-- he is falling and his own client moves him: put the pad where he will be when it reaches his screen (~0.3 s), not where he was
		local vy = math.min(0, vel and vel.Y or 0)
		local lead = vel and Vector3.new(vel.X, 0, vel.Z) * 0.2 or Vector3.new()
		local feet = pos + lead + Vector3.new(0, math.max(vy * 0.3, -30) - 3.4, 0)
		if feet.Y < CFG.WATER_Y + 2 then return nil end
		return { pad = true, center = feet, dir = aim, life = CFG.SHORT_LIFE }
	end
	local feetY = g.Position.Y
	local edge
	for d = 0, 60, 1 do
		local p = pos + aim * d
		local hit = Workspace:Raycast(Vector3.new(p.X, feetY + 5, p.Z), Vector3.new(0, -12, 0), rp)
		if hit and math.abs(hit.Position.Y - feetY) < 3 then edge = Vector3.new(p.X, hit.Position.Y, p.Z) elseif edge then break end
	end
	if not edge then return nil end
	return { start = edge - aim * 1.5, finish = edge + aim * CFG.LEDGE, dir = aim, span = CFG.LEDGE, ledge = true, life = CFG.SHORT_LIFE }
end
local function bridgePlan(char, pos, aim, vel)
	local p, own, g = plan(char, pos, aim)
	if p then p.life = CFG.LIFE return p end
	return fallbackPlan(char, pos, aim, own, g, vel)
end



return {plan=bridgePlan}
end
local function Phoenix()
local DEF=Defs['Phoenix'] or {}
local CFG = { DEBUG_LABEL = false, -- v535 diagnosis label; off since v537 (real client px536a verified the rise/glide/landing)
	
	COOLDOWN = DEF.cooldown or 16,
	CAST = 0.36, AIM_CONE = 60, RANGE = 195, BACK_RANGE = 200, -- v539: the middle pillar <-> the ring is 170 centre to centre (was out of reach both ways)
	 LAND_INSET = 7, FEET = 3.0, APEX = 22, MARGIN = 3.5,
	T0 = 0.6, TPER = 1 / 115, DIVE_AT = 0.66, -- flight time 0.6 s + 1 s per 115 studs of path; the last third is the dive
	SELF_UP = 16, SELF_T = 0.75, -- nothing ahead: leap up on the spot and slam back down
	LAND_R = 14, BOT_R = 15, POWER = 54, LIFT = 0.55, -- Nov 9 2026 balance pass (task 98ea3ba3, the owner 1:21 PM "rework cooldowns + balancing"): dive blast 64 -> 54 (it out-shoved the mythicals on top of a free revive)
	REBIRTH_R = 12, REBIRTH_POWER = 58, REBIRTH_SHIELD = 1.5,
	WATER_Y = -1, WATER_MARGIN = 2, AIM_FRESH = 1.5,
}
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude < 0.05 then return fb end return f.Unit end

-- ===== the water line (WaterDeath -1; RoundSystem's risen line = its KillPlane - 1) =====
local kp, kpLook = nil, 0
local function waterLine()
	if (kp == nil or kp.Parent == nil) and now() >= kpLook then
		kpLook = now() + 2
		local arena = Workspace:FindFirstChild("Arena")
		local wc = arena and arena:FindFirstChild("WaterController")
		kp = wc and wc:FindFirstChild("KillPlane")
	end
	local y = CFG.WATER_Y
	if kp and kp.Parent and kp.Position.Y > 0 then y = math.max(y, kp.Position.Y - 1) end
	return y
end

-- ===== pillars =====
local function pillarTop(m)
	local t = m:FindFirstChild("capital_geom")
	if t and t:IsA("BasePart") then return t end
	local by = -math.huge
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") and d.Position.Y > by then t, by = d, d.Position.Y end
	end
	return t
end
local function pillarFalling(m) return m ~= nil and (m:GetAttribute("SOPCollapsing") == true or m:GetAttribute("SOPCollapsed") == true) end
local function pillars()
	local out = {}
	local arena = Workspace:FindFirstChild("Arena")
	if not arena then return out end
	for _, m in ipairs(arena:GetChildren()) do
		if m:IsA("Model") and m.Name ~= "WaterController" then
			local top = pillarTop(m)
			if top and top.Size.X > 20 and top.Size.Z > 20 then table.insert(out, { model = m, top = top }) end
		end
	end
	return out
end
local function pillarOf(inst)
	local arena = Workspace:FindFirstChild("Arena")
	while inst and arena and inst.Parent ~= arena do inst = inst.Parent end
	return (inst and arena and inst.Parent == arena and inst:IsA("Model")) and inst or nil
end
local fxFolder = Workspace:FindFirstChild("PhoenixFX")

local function rayParams(char)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { fxFolder }
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex, p.Character) end end
	for _, n in ipairs({ "Bots", "AbilityFX", "SwimmerDashFX", "BerserkerRageFX" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	if char then table.insert(ex, char) end
	rp.FilterDescendantsInstances = ex
	pcall(function() rp.RespectCanCollide = true end)
	return rp
end
local function obstacles()
	local boxes = {}
	local arena = Workspace:FindFirstChild("Arena")
	if not arena then return boxes end
	for _, m in ipairs(arena:GetChildren()) do
		if m:IsA("Model") then
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("BasePart") and d.CanCollide and d.Size.Magnitude > 4 then
					local c, s = d.Position, d.Size * 0.5
					table.insert(boxes, { min = c - s, max = c + s, model = m, part = d })
				end
			end
		end
	end
	return boxes
end
local function hits(b, p)
	return p.X > b.min.X - 1.4 and p.X < b.max.X + 1.4 and p.Z > b.min.Z - 1.4 and p.Z < b.max.Z + 1.4 and p.Y > b.min.Y - 2.2 and p.Y < b.max.Y + 2.7
end
-- ===== paths (centripetal Catmull-Rom, arc-length sampled) =====
local function crPoint(p0, p1, p2, p3, t)
	local function tj(ti, a, b) return ti + math.max((b - a).Magnitude, 1e-3) ^ 0.5 end
	local t0 = 0
	local t1 = tj(t0, p0, p1) local t2 = tj(t1, p1, p2) local t3 = tj(t2, p2, p3)
	local u = t1 + (t2 - t1) * t
	local a1 = p0 * ((t1 - u) / (t1 - t0)) + p1 * ((u - t0) / (t1 - t0))
	local a2 = p1 * ((t2 - u) / (t2 - t1)) + p2 * ((u - t1) / (t2 - t1))
	local a3 = p2 * ((t3 - u) / (t3 - t2)) + p3 * ((u - t2) / (t3 - t2))
	local b1 = a1 * ((t2 - u) / (t2 - t0)) + a2 * ((u - t0) / (t2 - t0))
	local b2 = a2 * ((t3 - u) / (t3 - t1)) + a3 * ((u - t1) / (t3 - t1))
	return b1 * ((t2 - u) / (t2 - t1)) + b2 * ((u - t1) / (t2 - t1))
end
local function buildPath(wp, perSeg)
	perSeg = perSeg or 16
	local ext = { wp[1] * 2 - wp[2] }
	for _, p in ipairs(wp) do table.insert(ext, p) end
	table.insert(ext, wp[#wp] * 2 - wp[#wp - 1])
	local pts = { wp[1] }
	for i = 2, #ext - 2 do
		for k = 1, perSeg do table.insert(pts, crPoint(ext[i - 1], ext[i], ext[i + 1], ext[i + 2], k / perSeg)) end
	end
	local len = { 0 }
	for i = 2, #pts do len[i] = len[i - 1] + (pts[i] - pts[i - 1]).Magnitude end
	return { pts = pts, len = len, total = len[#len] }
end
local function pathAt(path, s)
	local pts, len = path.pts, path.len
	if s <= 0 then return pts[1] end
	if s >= path.total then return pts[#pts] end
	local lo, hi = 1, #len
	while hi - lo > 1 do local mid = (lo + hi) // 2 if len[mid] <= s then lo = mid else hi = mid end end
	local a = (s - len[lo]) / math.max(len[hi] - len[lo], 1e-6)
	return pts[lo]:Lerp(pts[hi], a)
end
local function pathClear(path, boxes, land, targetModel, ownModel)
	for i, p in ipairs(path.pts) do
		if i > 1 then
			for _, b in ipairs(boxes) do
				if hits(b, p) then
					local onTarget = land and b.model == targetModel and p.Y >= land.Y - 0.4 and path.len[i] > path.total * 0.5
					local leaving = ownModel and b.model == ownModel and path.len[i] < path.total * 0.35 and p.Y >= b.max.Y - 0.5
					if not onTarget and not leaving then return false, b, p end
				end
			end
		end
	end
	return true
end
-- the landing spot on a pillar top: in from the edge nearest him, LAND_INSET studs inside the top's narrower half-width
local function landingOn(top, from, rp)
	local c = top.Position
	local u = unitFlat(from - c, Vector3.new(1, 0, 0))
	local half = math.min(top.Size.X, top.Size.Z) * 0.5
	local r = math.max(0, half - CFG.LAND_INSET)
	local m = top:FindFirstAncestorOfClass("Model")
	for _, rr in ipairs({ r, r * 0.5, 0 }) do
		local x, z = c.X + u.X * rr, c.Z + u.Z * rr
		local ok, hit = pcall(function() return Workspace:Raycast(Vector3.new(x, c.Y + top.Size.Y * 0.5 + 30, z), Vector3.new(0, -60, 0), rp) end)
		if ok and hit and hit.Instance and m and hit.Instance:IsDescendantOf(m) then
			return Vector3.new(x, hit.Position.Y + CFG.FEET, z), hit.Position.Y
		end
	end
	return nil
end
-- an enemy standing on that top: land right beside them (4 studs short, clamped LAND_INSET inside the edge) so the blast reaches
local function enemyOn(top, char)
	local c, h = top.Position, top.Size * 0.5
	local best, bd
	local function consider(m)
		if m == char then return end
		local r = m:FindFirstChild("HumanoidRootPart")
		local hm = m:FindFirstChildOfClass("Humanoid")
		if not r or not hm or hm.Health <= 0 then return end
		local q = r.Position
		if math.abs(q.X - c.X) <= h.X and math.abs(q.Z - c.Z) <= h.Z and q.Y > c.Y + h.Y - 1 and q.Y < c.Y + h.Y + 12 then
			local d = (flat(q - c)).Magnitude
			if not bd or d < bd then best, bd = q, d end
		end
	end
	for _, p in ipairs(Players:GetPlayers()) do if p.Character and p:GetAttribute("InRound") and not p:GetAttribute("RoundFrozen") then consider(p.Character) end end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then for _, b in ipairs(bots:GetChildren()) do if b:IsA("Model") then consider(b) end end end
	return best
end
local function landingNear(top, q, from, rp)
	local c, h = top.Position, top.Size * 0.5
	local u = unitFlat(q - from, Vector3.new(1, 0, 0))
	local x = math.clamp(q.X - u.X * 4, c.X - h.X + CFG.LAND_INSET, c.X + h.X - CFG.LAND_INSET)
	local z = math.clamp(q.Z - u.Z * 4, c.Z - h.Z + CFG.LAND_INSET, c.Z + h.Z - CFG.LAND_INSET)
	local m = top:FindFirstAncestorOfClass("Model")
	local ok, hit = pcall(function() return Workspace:Raycast(Vector3.new(x, c.Y + h.Y + 30, z), Vector3.new(0, -60, 0), rp) end)
	if ok and hit and hit.Instance and m and hit.Instance:IsDescendantOf(m) then return Vector3.new(x, hit.Position.Y + CFG.FEET, z), hit.Position.Y end
	return nil
end
local function groundUnder(char, pos, rp, depth)
	local ok, hit = pcall(function() return Workspace:Raycast(pos, Vector3.new(0, -(depth or 12), 0), rp or rayParams(char)) end)
	if ok and hit then return hit end
	return nil
end
local function flightPath(B, land, topY, apexUp)
	local apexY = math.max(B.Y, topY) + apexUp
	local d = flat(land - B)
	local mid = B + d * 0.45
	local pre = land - unitFlat(d, Vector3.new(0, 0, -1)) * math.min(10, d.Magnitude * 0.18)
	local wp = { B, B + d * 0.08 + Vector3.new(0, math.max(8, (apexY - B.Y) * 0.45), 0), Vector3.new(mid.X, apexY, mid.Z),
		Vector3.new(pre.X, topY + 16, pre.Z), land }
	return buildPath(wp, 18)
end
-- the plan: which pillar, the landing spot and a clear path
local function plan(char, B, aim, ownModel)
	local rp = rayParams(char)
	local boxes = obstacles()
	local wl = waterLine()
	local cands = {}
	for _, pr in ipairs(pillars()) do
		local m, top = pr.model, pr.top
		if m ~= ownModel and not pillarFalling(m) and top.CanCollide then
			local topY = top.Position.Y + top.Size.Y * 0.5
			local d = flat(top.Position - B)
			local dist = d.Magnitude
			if topY > wl + 4 and dist <= CFG.RANGE and dist > 6 then
				local ang = math.deg(math.acos(math.clamp(d.Unit:Dot(aim), -1, 1)))
				if ang <= CFG.AIM_CONE then table.insert(cands, { m = m, top = top, score = ang + dist * 0.12, dist = dist }) end
			end
		end
	end
	table.sort(cands, function(a, b) return a.score < b.score end)
	if #cands == 0 and not ownModel then -- in the air over nothing: the nearest pillar any way round
		for _, pr in ipairs(pillars()) do
			local m, top = pr.model, pr.top
			local topY = top.Position.Y + top.Size.Y * 0.5
			local dist = flat(top.Position - B).Magnitude
			if not pillarFalling(m) and top.CanCollide and topY > wl + 4 and dist <= CFG.BACK_RANGE then
				table.insert(cands, { m = m, top = top, score = dist, dist = dist, back = true })
			end
		end
		table.sort(cands, function(a, b) return a.score < b.score end)
	end
	for _, c in ipairs(cands) do
		local land, gy
		local foe = enemyOn(c.top, char)
		if foe then land, gy = landingNear(c.top, foe, B, rp) end
		if not land then land, gy = landingOn(c.top, B, rp) end
		if land then
			for _, up in ipairs({ CFG.APEX, CFG.APEX + 10, CFG.APEX + 22 }) do
				local path = flightPath(B, land, math.max(gy, c.top.Position.Y + c.top.Size.Y * 0.5), up)
				if pathClear(path, boxes, land, c.m, ownModel) then
					return { target = c.m, land = land, path = path, dist = c.dist }
				end
			end
		end
	end
	-- nothing reachable ahead but ground under him: leap up on the spot and slam back down
	local g = groundUnder(char, B, rp, 10)
	if g then
		local land = Vector3.new(B.X, g.Position.Y + CFG.FEET, B.Z)
		local path = buildPath({ B, B + Vector3.new(0, CFG.SELF_UP * 0.7, 0), B + Vector3.new(0, CFG.SELF_UP, 0), land + Vector3.new(0, CFG.SELF_UP * 0.4, 0), land }, 10)
		return { target = pillarOf(g.Instance), land = land, path = path, self = true, dist = 0 }
	end
	return nil
end


local function preview(char,root,aim) local g=groundUnder(char,root.Position,rayParams(char),8) return plan(char,root.Position,aim,g and pillarOf(g.Instance) or nil) end

return {plan=preview,flightPath=flightPath,buildPath=buildPath}
end
local function WebShooter()
local DEF=Defs['Web Shooter'] or {}
local CFG = {
	-- v528 WEB SWING (the owner Oct 27: "he should swing around with his white webs BUT his webs can snap if he swings too much")
	SNAP_CD = DEF.cooldown or 6, GAP = 0.3, AIM_FRESH = 1.5, WATER_Y = -1, FEET = 3.0, LAND_INSET = 9,
	CONE = 40, WIDE_CONE = 75, RANGE = 185, MIN_D = 26, -- a target pillar: in a 40 (else 75) degree cone of his aim, 26-185 studs away (v533: 150 -> 185 so the middle pillar reaches the outer ring, 170 away)
	SWING_H = 60, D_FRAC = 0.3, D_MIN = 20, D_MAX = 45, -- the web's anchor: 60 studs up, 30% of the way to the target (20-45 studs ahead)
	FREE_D = 32, FREE_H = 55,                           -- no pillar in his aim: the web sticks 32 ahead / 55 up anyway (a free swing)
	KICK_F = 50, KICK_UP = 40, AIR_KICK = 18,           -- the tug when the web catches (from standing: he leaps off; mid-air: a push)
	ANTI = 0.5,                                         -- while he hangs on the web gravity is halved (the floaty superhero swing)
	FLING_MIN = 45, FLING_MAX = 95, FLY_T = 0.45, FLY_TMAX = 1.2, HANG_MAX = 2.6, VY_MIN = 22, VY_MAX = 140, FREE_FLING_UP = 45,
	STRAIN_BASE = 1 / 4.5, -- v533: one web holds ~4.5 s (was 3.2: a single swing from the middle snapped and dropped him in the sea)
	 STRAIN_SPEED = 1 / 520, CHAIN_STRAIN = 0.3, CARRY_DECAY = 0.25, -- the web gives way at strain 1
	MAX_CHAIN = 6, RESCUE_DROP = 8, RESCUE_R = 175, RESCUE_UP = 26, RESCUE_OUT = 3, WINCH_SPEED = 80, RESCUE_STRAIN = 0.5, AIR_RESCUE_ABOVE = 12,
	SWING_CARRY_T = 1.0, CARRY_SPEED = 95, CARRY_TMIN = 0.55, CARRY_TMAX = 1.4, -- v542: the server finishes every swing/lifesaver along a checked arc (real client: his own physics left him dangling) -- v540: a lifesaver web starts at most half strained
}
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude < 0.05 then return fb end return f.Unit end
local fxFolder = Workspace:FindFirstChild("WebShooterFX")

local function rayParams(char)
	local ex = { fxFolder }
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex, p.Character) end end
	for _, n in ipairs({ "Bots", "CenterLoot", "AbilityFX", "PhoenixFX", "JudasFX", "NecromancerFX", "SwimmerDashFX", "BerserkerRageFX", "FlashFX" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	for _, m in ipairs(Workspace:GetChildren()) do if m.Name == "Skeleton" then table.insert(ex, m) end end
	if char then table.insert(ex, char) end
	local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Exclude rp.FilterDescendantsInstances = ex rp.IgnoreWater = true
	pcall(function() rp.RespectCanCollide = true end)
	return rp
end
local function pillarOf(inst)
	local arena = Workspace:FindFirstChild("Arena")
	while inst and arena and inst.Parent ~= arena do inst = inst.Parent end
	return (inst and arena and inst.Parent == arena) and inst or nil
end
local function falling(m) return m and (m:GetAttribute("SOPCollapsing") == true or m:GetAttribute("SOPCollapsed") == true) end
-- ===== the water line (WaterDeath -1; RoundSystem's risen line = its KillPlane - 1) =====
local kp, kpLook = nil, 0
local function waterLine()
	if (kp == nil or kp.Parent == nil) and now() >= kpLook then
		kpLook = now() + 2
		local arena = Workspace:FindFirstChild("Arena")
		local wc = arena and arena:FindFirstChild("WaterController")
		kp = wc and wc:FindFirstChild("KillPlane")
	end
	local y = CFG.WATER_Y
	if kp and kp.Parent and kp.Position.Y > 0 then y = math.max(y, kp.Position.Y - 1) end
	return y
end

-- ===== pillars =====
local function pillarTop(m)
	local t = m:FindFirstChild("capital_geom")
	if t and t:IsA("BasePart") then return t end
	local by = -math.huge
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") and d.Position.Y > by then t, by = d, d.Position.Y end
	end
	return t
end
local function pillarFalling(m) return m ~= nil and (m:GetAttribute("SOPCollapsing") == true or m:GetAttribute("SOPCollapsed") == true) end
local function pillars()
	local out = {}
	local arena = Workspace:FindFirstChild("Arena")
	if not arena then return out end
	for _, m in ipairs(arena:GetChildren()) do
		if m:IsA("Model") and m.Name ~= "WaterController" then
			local top = pillarTop(m)
			if top and top.Size.X > 20 and top.Size.Z > 20 then table.insert(out, { model = m, top = top }) end
		end
	end
	return out
end
local function grounded(char, root)
	local ok, hit = pcall(function() return Workspace:Raycast(root.Position, Vector3.new(0, -3.9, 0), rayParams(char)) end)
	return ok and hit ~= nil
end
local function topOf(t) return t.Position.Y + t.Size.Y * 0.5 end
-- studs from pos to the edge of top t along the flat direction dir (0 when already off it)
local function edgeDist(t, pos, dir)
	local lp = t.CFrame:PointToObjectSpace(pos)
	local ld = t.CFrame:VectorToObjectSpace(dir)
	local best = math.huge
	for _, ax in ipairs({ "X", "Z" }) do
		local h, p, d = t.Size[ax] * 0.5, lp[ax], ld[ax]
		if math.abs(p) > h then return 0 end
		if math.abs(d) > 1e-6 then best = math.min(best, ((d > 0 and h or -h) - p) / d) end
	end
	return best == math.huge and 0 or best
end
local function onTop(t, pos, pad)
	local lp = t.CFrame:PointToObjectSpace(pos)
	return math.abs(lp.X) <= t.Size.X * 0.5 + (pad or 0) and math.abs(lp.Z) <= t.Size.Z * 0.5 + (pad or 0)
end
-- where the web goes. mode "swing" (a target pillar), "free" (none in his aim) or "rescue" (he is below the tops)
local function choose(char, pos, aim, force)
	local list = pillars()
	local own, nearest, nd = nil, nil, math.huge
	for _, P in ipairs(list) do
		if onTop(P.top, pos, 1) and pos.Y >= topOf(P.top) - 1 then own = P end
		local d = flat(P.top.Position - pos).Magnitude
		if not pillarFalling(P.model) and d < nd then nearest, nd = P, d end
	end
	-- the lifesaver: falling past a top (not standing on one) -> the nearest standing pillar, reel him up
	-- (v535: force = a web left hanging - any height below the top +1, a wider reach)
	if not own and nearest and nd <= CFG.RESCUE_R * (force and 1.6 or 1) and pos.Y < topOf(nearest.top) - (force and -1 or CFG.RESCUE_DROP) and not grounded(char, char.HumanoidRootPart) then
		local t = nearest.top
		local c = t.Position
		local u = unitFlat(pos - c, Vector3.new(1, 0, 0))
		local half = math.min(t.Size.X, t.Size.Z) * 0.5
		local anchor = Vector3.new(c.X, topOf(t), c.Z) + u * (half + CFG.RESCUE_OUT) + Vector3.new(0, CFG.RESCUE_UP, 0)
		return { mode = "rescue", anchor = anchor, target = nearest, dir = -u }
	end
	local best, bs = nil, math.huge
	for _, P in ipairs(list) do
		if P ~= own and not pillarFalling(P.model) then
			local v = flat(P.top.Position - pos)
			local d = v.Magnitude
			if d >= CFG.MIN_D and d <= CFG.RANGE then
				local ang = math.deg(math.acos(math.clamp(v.Unit:Dot(aim), -1, 1)))
				if ang <= CFG.CONE then
					local sc = ang * 1.5 + d * 0.1
					if sc < bs then best, bs = P, sc end
				end
			end
		end
	end
	if not best then -- v530: nothing in the 40 degree cone: a wider look (75 degrees) before a free swing
		for _, P in ipairs(list) do
			if P ~= own and not pillarFalling(P.model) then
				local v = flat(P.top.Position - pos)
				local d = v.Magnitude
				if d >= CFG.MIN_D and d <= CFG.RANGE then
					local ang = math.deg(math.acos(math.clamp(v.Unit:Dot(aim), -1, 1)))
					if ang <= CFG.WIDE_CONE then
						local sc = ang * 1.5 + d * 0.1
						if sc < bs then best, bs = P, sc end
					end
				end
			end
		end
	end
	if not best and own and not force then -- v540 (real client ws537a on v539: standing on the pink pillar with no pillar in his aim, a
		-- free web went straight up, the leap carried him off his own top and he drowned): standing on a top = the web always goes to
		-- the nearest standing pillar in reach, whatever way he faces; a free swing only happens in the air
		for _, P in ipairs(list) do
			if P ~= own and not pillarFalling(P.model) then
				local d = flat(P.top.Position - pos).Magnitude
				if d >= CFG.MIN_D and d <= CFG.RANGE then
					if d < bs then best, bs = P, d end
				end
			end
		end
	end
	if not best and not own and not force and nearest and nd <= CFG.RESCUE_R * 1.6 and pos.Y < topOf(nearest.top) + CFG.AIR_RESCUE_ABOVE then
		-- v541 (real client ws537a, read frame by frame: he went off the pink top's edge, both tops beside him were closer than MIN_D or
		-- outside his aim, so the press gave a free web into the sky and he hung there until it snapped): in the air near a top's height
		-- with nothing in his aim = the lifesaver reels him onto the nearest standing top instead of a free web
		local t = nearest.top
		local c = t.Position
		local u = unitFlat(pos - c, Vector3.new(1, 0, 0))
		local half = math.min(t.Size.X, t.Size.Z) * 0.5
		local anchor = Vector3.new(c.X, topOf(t), c.Z) + u * (half + CFG.RESCUE_OUT) + Vector3.new(0, CFG.RESCUE_UP, 0)
		return { mode = "rescue", anchor = anchor, target = nearest, dir = -u }
	end
	if best then
		local v = flat(best.top.Position - pos)
		local dir = v.Unit
		local ahead = math.clamp(v.Magnitude * CFG.D_FRAC, CFG.D_MIN, CFG.D_MAX)
		return { mode = "swing", anchor = pos + dir * ahead + Vector3.new(0, CFG.SWING_H, 0), target = best, dir = dir, own = own }
	end
	return { mode = "free", anchor = pos + aim * CFG.FREE_D + Vector3.new(0, CFG.FREE_H, 0), dir = aim, own = own }
end


return {plan=choose}
end
local function Judas()
local DEF=Defs['Judas'] or {}
local CFG = {
	COOLDOWN = DEF.cooldown or 14, RANGE = DEF.radius or 115, AIM_CONE = 14, AIM_FRESH = 1.5,
	WINDUP = 0.5, COIN_SPEED = 130, COIN_TMIN = 0.28, COIN_ARC = 0.1, COIN_ARC_MAX = 9, COIN_D = 1.7,
	STAB_DELAY = 0.14, POWER = 58, LIFT = 0.38, PILE = 9, PILE_LIFE = 3,
	STAB_PCT = 0, -- Nov 10 2026 balance (BalanceNov10Config): % the backstab adds to whoever it hits, with NO push (0 = v999)
	DISTS = { 3.5, 3, 2.5, 2, 1.5 }, BEHIND = { 0, 30, -30, 60, -60 }, SIDE = { 90, -90, 120, -120, 150, -150, 180 },
}
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude < 0.05 then return fb end return f.Unit end
local function protected(m) if not m then return false end
 if m:FindFirstChild("SOPShield") or m:GetAttribute("SlothImmune") or m:GetAttribute("BellyFlopAir") or m:GetAttribute("PhantomPhase") then return true end
 local pl=Players:GetPlayerFromCharacter(m) return pl and pl:GetAttribute("SlothImmune") or false end

-- every fighter but him: players in the round (not frozen before GO) and bots
local function targets(char)
	local out = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local c = p.Character
		if c and c ~= char and p:GetAttribute("InRound") and not p:GetAttribute("RoundFrozen") then
			local r = c:FindFirstChild("HumanoidRootPart") local h = c:FindFirstChildOfClass("Humanoid")
			if r and h and h.Health > 0 and not protected(c) and c:GetAttribute("Phased") ~= true then table.insert(out, { model = c, root = r, player = p }) end
		end
	end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then
		for _, b in ipairs(bots:GetChildren()) do
			local r = b:FindFirstChild("HumanoidRootPart") local h = b:FindFirstChildOfClass("Humanoid")
			if b:IsA("Model") and r and h and h.Health > 0 and not protected(b) then table.insert(out, { model = b, root = r }) end
		end
	end
	return out
end
local function params(char, tmodel)
	local ex = {}
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex, p.Character) end end
	for _, n in ipairs({ "Bots", "CenterLoot", "Skeletons", "AbilityFX", "JudasFX", "PhoenixFX", "BerserkerRageFX", "SwimmerDashFX" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	if tmodel then table.insert(ex, tmodel) end
	if char then table.insert(ex, char) end
	local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Exclude rp.FilterDescendantsInstances = ex rp.IgnoreWater = true
	return rp
end
local function rotY(v, deg)
	local a = math.rad(deg) local c, s = math.cos(a), math.sin(a)
	return Vector3.new(v.X * c + v.Z * s, 0, -v.X * s + v.Z * c)
end
local function spotBehind(char, troot)
	local rp = params(char, troot.Parent)
	local tpos = troot.Position
	local under = Workspace:Raycast(tpos, Vector3.new(0, -40, 0), rp)
	local refY = under and under.Position.Y or (tpos.Y - 3)
	local lv = troot.CFrame.LookVector
	local back = Vector3.new(-lv.X, 0, -lv.Z)
	if back.Magnitude < 0.05 then back = Vector3.new(0, 0, 1) else back = back.Unit end
	local function try(deg, d)
		local dir = rotY(back, deg)
		if Workspace:Raycast(tpos, dir * d, rp) then return nil end
		local spot = tpos + dir * d
		local hit = Workspace:Raycast(Vector3.new(spot.X, tpos.Y + 2, spot.Z), Vector3.new(0, -14, 0), rp)
		if not hit or hit.Normal.Y < 0.6 or math.abs(hit.Position.Y - refY) > 3 then return nil end
		local o2 = spot + dir * 0.5
		local hit2 = Workspace:Raycast(Vector3.new(o2.X, tpos.Y + 2, o2.Z), Vector3.new(0, -14, 0), rp)
		if not hit2 or math.abs(hit2.Position.Y - hit.Position.Y) > 1 then return nil end
		local p = Vector3.new(spot.X, hit.Position.Y + 3.05, spot.Z)
		return CFrame.lookAt(p, Vector3.new(tpos.X, p.Y, tpos.Z))
	end
	for _, deg in ipairs(CFG.BEHIND) do for _, d in ipairs(CFG.DISTS) do local cf = try(deg, d) if cf then return cf end end end
	for _, deg in ipairs(CFG.SIDE) do for _, d in ipairs({ 2.5, 2, 1.5 }) do local cf = try(deg, d) if cf then return cf end end end
	return nil
end


local function pickAll(char, root, aim)
	local list = targets(char)
	local cands = {}
	for _, t in ipairs(list) do
		local dist = (t.root.Position - root.Position).Magnitude
		if dist <= CFG.RANGE and dist > 1 then
			local score = dist
			if aim and aim.o and aim.d then
				local to = t.root.Position - aim.o
				if to.Magnitude > 1 then
					local a = math.deg(math.acos(math.clamp(to.Unit:Dot(aim.d), -1, 1)))
					if a <= CFG.AIM_CONE then score = a - 1000 end -- anything under the aim comes first
				end
			end
			table.insert(cands, { t = t, score = score })
		end
	end
	table.sort(cands, function(a, b) return a.score < b.score end)
	return cands
end
local function pick(char, root, aim)
	local cands = pickAll(char, root, aim)
	if #cands == 0 then return nil, "No target in range!" end
	for _, c in ipairs(cands) do
		if spotBehind(char, c.t.root) then return c.t end
	end
	return nil, "No safe spot behind them!"
end

return {plan=pick,spotBehind=spotBehind}
end
M.Builderman=Builderman()
M.Phoenix=Phoenix()
M.WebShooter=WebShooter()
M.Judas=Judas()
return M
````

