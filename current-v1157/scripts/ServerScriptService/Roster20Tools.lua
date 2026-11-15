-- Roster20Tools. Builds the 20 live Tools.
-- Empty meshId and MeshId: chunky Parts and one Neon accent. No outline hull and no black Highlight.
-- The FBX is Z-up, 1 unit tall, centred on the ground, with -Y forward.
-- Idle motes sit on the first Neon part. A thin orbit ring is client-only, outside the mesh.
local Models = require(game:GetService("ReplicatedStorage"):WaitForChild("ItemSystem"):WaitForChild("ItemModels"))

local M = {}
M._cache = {}

local SPARK = "rbxasset://textures/particles/sparkles_main.dds"

local function rad(d)
	return math.rad(d or 0)
end

local function cf(pos, rot)
	pos = pos or {}
	rot = rot or {}
	return CFrame.new(pos[1] or 0, pos[2] or 0, pos[3] or 0)
		* CFrame.Angles(rad(rot[1]), 0, 0)
		* CFrame.Angles(0, rad(rot[2]), 0)
		* CFrame.Angles(0, 0, rad(rot[3]))
end

local function nativeSize(shape, size)
	if shape == "Cylinder" then
		return Vector3.new(size[2], size[1], size[3]), CFrame.Angles(0, 0, math.rad(90))
	end
	return Vector3.new(size[1], size[2], size[3]), CFrame.new()
end

local function weld(handle, part)
	local w = Instance.new("WeldConstraint")
	w.Part0 = handle
	w.Part1 = part
	w.Parent = handle
end

local function prepare(part)
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
end

local function meshIdOf(spec)
	if type(spec.MeshId) == "string" and spec.MeshId ~= "" then
		return spec.MeshId
	end
	return spec.meshId or ""
end

local function textureIdOf(spec)
	if type(spec.TextureId) == "string" and spec.TextureId ~= "" then
		return spec.TextureId
	end
	return spec.textureId or ""
end

-- Z-up and -Y forward become Y-up and -Z forward.
local MESH_FIX = CFrame.Angles(math.rad(-90), math.rad(180), 0)

function M.preload(assets)
	local InsertService = game:GetService("InsertService")
	local SS = game:GetService("ServerStorage")
	local cacheFolder = SS:FindFirstChild("Roster20MeshCache")
	if not cacheFolder then
		cacheFolder = Instance.new("Folder")
		cacheFolder.Name = "Roster20MeshCache"
		cacheFolder.Parent = SS
	end
	if not (assets and assets.BY_TOOL) then
		return
	end
	for _, spec in pairs(assets.BY_TOOL) do
		local id = spec.ModelAssetId or 0
		if Models.shouldLoad(id) and M._cache[id] == nil then
			local ok, loaded = pcall(function()
				return InsertService:LoadAsset(id)
			end)
			local found = nil
			if ok and typeof(loaded) == "Instance" then
				if loaded:IsA("MeshPart") then
					found = loaded
				else
					found = loaded:FindFirstChildWhichIsA("MeshPart", true)
				end
			end
			if found then
				local template = found:Clone()
				template.Name = "CachedMesh"
				template.Parent = cacheFolder
				M._cache[id] = template
			else
				M._cache[id] = false
				warn("[Roster20] model " .. tostring(id) .. " did not load; using the procedural tool")
			end
			if ok and typeof(loaded) == "Instance" then
				loaded:Destroy()
			end
		end
	end
end

function M.cachedMesh(id)
	local cached = M._cache[id]
	if typeof(cached) == "Instance" then
		return cached
	end
	return nil
end

local function reweld(host, part)
	for _, child in ipairs(part:GetChildren()) do
		if child:IsA("WeldConstraint") and child.Name == "R20Wear" then
			child:Destroy()
		end
	end
	local w = Instance.new("WeldConstraint")
	w.Name = "R20Wear"
	w.Part0 = host
	w.Part1 = part
	w.Parent = part
end

local function bindWear(tool, handle, mesh, grip)
	if not grip or grip.attach == "hand" then
		return
	end
	local home = mesh.CFrame
	tool.Equipped:Connect(function()
		local char = tool.Parent
		if not (char and char:IsA("Model")) then
			return
		end
		if grip.attach == "feet" then
			local left = char:FindFirstChild("LeftFoot") or char:FindFirstChild("Left Leg")
			local right = char:FindFirstChild("RightFoot") or char:FindFirstChild("Right Leg")
			if left and left:IsA("BasePart") then
				mesh.CFrame = left.CFrame * CFrame.new(-0.15, -0.35, -0.15)
				reweld(left, mesh)
			end
			if right and right:IsA("BasePart") and not tool:FindFirstChild("MeshR") then
				local twin = mesh:Clone()
				twin.Name = "MeshR"
				twin.CFrame = right.CFrame * CFrame.new(0.15, -0.35, -0.15)
				twin.Parent = tool
				reweld(right, twin)
			end
		elseif grip.attach == "back" then
			local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
			if torso and torso:IsA("BasePart") then
				mesh.CFrame = torso.CFrame * CFrame.new(0, 0.4, 0.85)
				reweld(torso, mesh)
			end
		end
	end)
	tool.Unequipped:Connect(function()
		local twin = tool:FindFirstChild("MeshR")
		if twin then
			twin:Destroy()
		end
		mesh.CFrame = home
		reweld(handle, mesh)
	end)
end

local function applyLoadedMesh(tool, handle, spec)
	local template = M.cachedMesh(spec.ModelAssetId)
	if not template then
		return false
	end
	local mesh = template:Clone()
	mesh.Name = "Mesh"
	local sx, sy, sz = Models.scaleOf(spec.meshSize)
	mesh.Size = Vector3.new(sx, sy, sz)
	local hold = (spec.modelGrip and spec.modelGrip.hold) or { 0, 0.3, 0 }
	mesh.CFrame = CFrame.new(hold[1] or 0, hold[2] or 0, hold[3] or 0) * MESH_FIX
	mesh.CastShadow = true
	prepare(mesh)
	mesh.Parent = tool
	weld(handle, mesh)
	local grip = spec.modelGrip or {}
	tool.Grip = cf({ 0, 0, 0 }, grip.rot)
	tool:SetAttribute("R20Attach", grip.attach or "hand")
	bindWear(tool, handle, mesh, grip)
	return true
end

function M.buildTool(item, spec)
	local tool = Instance.new("Tool")
	tool.Name = item.tool
	tool.RequiresHandle = true
	tool.CanBeDropped = false
	tool.ToolTip = item.verb or item.tool
	tool:SetAttribute("Roster20", true)
	tool:SetAttribute("Rarity", item.tier)
	tool:SetAttribute("R20Id", item.id)
	tool:SetAttribute("R20Category", item.category)
	tool:SetAttribute("R20Mesh", tostring(spec.ModelAssetId or 0) .. ":" .. meshIdOf(spec))
	local accent = spec.accent or { 255, 220, 120 }
	tool:SetAttribute("R20Accent", Color3.fromRGB(accent[1], accent[2], accent[3]))

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.2, 0.2, 0.2)
	handle.Transparency = 1
	handle.CastShadow = false
	prepare(handle)
	handle.Parent = tool

	local meshId = meshIdOf(spec)
	local plan = Models.visualPlan(spec.ModelAssetId or 0, M.cachedMesh(spec.ModelAssetId) ~= nil, meshId)
	if plan == "model" and applyLoadedMesh(tool, handle, spec) then
		return tool
	end
	if plan == "mesh" and meshId ~= "" then
		local mesh = Instance.new("MeshPart")
		mesh.Name = "Mesh"
		mesh.MeshId = meshId
		local textureId = textureIdOf(spec)
		if textureId ~= "" then
			mesh.TextureID = textureId
		end
		local s = spec.meshSize or { 2, 2, 2 }
		mesh.Size = Vector3.new(s[1], s[2], s[3])
		mesh.CastShadow = true
		prepare(mesh)
		mesh.CFrame = MESH_FIX
		mesh.Parent = tool
		weld(handle, mesh)
	else
		local motesHost = nil
		for _, ps in ipairs(spec.parts or {}) do
			local part
			if ps.shape == "Wedge" then
				part = Instance.new("WedgePart")
			else
				part = Instance.new("Part")
				part.Shape = Enum.PartType[ps.shape or "Block"]
			end
			part.Name = ps.name or "Part"
			local nsize, nfix = nativeSize(ps.shape or "Block", ps.size)
			part.Size = nsize
			part.Color = Color3.fromRGB(ps.color[1], ps.color[2], ps.color[3])
			part.Material = Enum.Material[ps.material or "SmoothPlastic"]
			part.CastShadow = ps.material ~= "Neon"
			prepare(part)
			part.CFrame = cf(ps.pos, ps.rot) * nfix
			part.Parent = tool
			weld(handle, part)
			if ps.material == "Neon" and not motesHost then
				motesHost = part
			end
		end
		if motesHost then
			local pe = Instance.new("ParticleEmitter")
			pe.Name = "IdleMotes"
			pe.Rate = 4
			pe.Lifetime = NumberRange.new(0.45, 0.8)
			pe.Speed = NumberRange.new(0.3, 1)
			pe.Acceleration = Vector3.new(0, 1.4, 0)
			pe.Size = NumberSequence.new(0.12)
			pe.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(0.7, 0),
				NumberSequenceKeypoint.new(1, 1),
			})
			pe.LightEmission = 1
			pe.Color = ColorSequence.new(motesHost.Color)
			pe.Texture = SPARK
			pe.Parent = motesHost
		end
	end

	local g = spec.grip or {}
	tool.Grip = cf(g.pos, g.rot)
	return tool
end

-- Rebuild a roster tool when it is missing, still the old model, or the mesh id changed.
function M.ensure(roster, assets, parent)
	local built, errs = {}, {}
	if not (roster and roster.ITEMS and assets and parent) then
		return built, { "missing roster, assets, or folder" }
	end
	for _, item in ipairs(roster.ITEMS) do
		local spec = assets.get(item.tool)
		if not spec then
			errs[#errs + 1] = item.tool .. " has no asset"
		else
			local existing = parent:FindFirstChild(item.tool)
			local mesh = tostring(spec.ModelAssetId or 0) .. ":" .. meshIdOf(spec)
			local current = existing and existing:GetAttribute("Roster20") == true and existing:GetAttribute("R20Mesh") == mesh
			if not current then
				if existing then existing:Destroy() end
				local tool = M.buildTool(item, spec)
				tool.Parent = parent
				built[#built + 1] = tool
			end
		end
	end
	return built, errs
end

return M
