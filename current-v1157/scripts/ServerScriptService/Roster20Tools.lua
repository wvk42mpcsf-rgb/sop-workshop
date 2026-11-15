-- Roster20Tools. Builds the 20 live Tools.
-- Empty meshId and MeshId: chunky Parts and one Neon accent. No outline hull and no black Highlight.
-- The FBX is Z-up, 1 unit tall, centred on the ground, with -Y forward.
-- No idle ring and no halo on the held tool. Legendary items may carry a faint sparkle.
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
	local root = part:FindFirstAncestorOfClass("Tool") or part.Parent
	if root then
		for _, d in ipairs(root:GetDescendants()) do
			if (d:IsA("WeldConstraint") or d:IsA("Weld")) and (d.Part0 == part or d.Part1 == part) then
				d:Destroy()
			end
		end
	end
	local w = Instance.new("WeldConstraint")
	w.Name = "R20Wear"
	w.Part0 = host
	w.Part1 = part
	w.Parent = part
end

local function visualParts(tool)
	local list = {}
	for _, child in ipairs(tool:GetChildren()) do
		if child:IsA("BasePart") and child.Name ~= "Handle" then
			list[#list + 1] = child
		end
	end
	return list
end

-- Boots weld one copy to each foot and leave the handle invisible.
-- Wings weld to the upper back. The hand grip is not used while they are worn.
local function bindWear(tool, handle, grip)
	if not grip or grip.attach == "hand" or grip.attach == nil then
		return
	end
	local parts = visualParts(tool)
	local rel = {}
	for _, p in ipairs(parts) do
		rel[p] = handle.CFrame:ToObjectSpace(p.CFrame)
	end
	local function place(host, cluster, mirror)
		if not (host and host:IsA("BasePart")) then
			return
		end
		local basis
		if grip.attach == "feet" then
			local foot = math.max(host.Size.X, host.Size.Y, host.Size.Z, 0.4)
			local want = foot * 1.6
			local longest = 0.05
			for _, p in ipairs(cluster) do
				if p:IsA("BasePart") then
					longest = math.max(longest, p.Size.X, p.Size.Y, p.Size.Z)
				end
			end
			local s = want / longest
			for _, p in ipairs(cluster) do
				if p:IsA("BasePart") then
					p.Size = Vector3.new(math.max(p.Size.X * s, 0.05), math.max(p.Size.Y * s, 0.05), math.max(p.Size.Z * s, 0.05))
				end
			end
			basis = host.CFrame * CFrame.new(0, -host.Size.Y * 0.55, -0.04) * CFrame.Angles(0, math.rad(mirror and 180 or 0), 0)
		else
			basis = host.CFrame * CFrame.new(0, 0.25, host.Size.Z * 0.55 + 0.25) * CFrame.Angles(0, math.rad(180), 0)
		end
		for _, p in ipairs(cluster) do
			local localCf = rel[p] or CFrame.new()
			p.CFrame = basis * localCf
			reweld(host, p)
		end
	end
	tool.Equipped:Connect(function()
		local char = tool.Parent
		if not (char and char:IsA("Model")) then
			return
		end
		handle.Transparency = 1
		if grip.attach == "feet" then
			local left = char:FindFirstChild("LeftFoot") or char:FindFirstChild("Left Leg")
			local right = char:FindFirstChild("RightFoot") or char:FindFirstChild("Right Leg")
			place(left, parts, false)
			if right and right:IsA("BasePart") and not tool:FindFirstChild("MeshR") then
				local folder = Instance.new("Folder")
				folder.Name = "MeshR"
				folder.Parent = tool
				local twins = {}
				for _, p in ipairs(parts) do
					local twin = p:Clone()
					twin.Parent = folder
					twins[#twins + 1] = twin
					rel[twin] = rel[p] or CFrame.new()
				end
				place(right, twins, true)
			end
		elseif grip.attach == "back" then
			local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
			place(torso, parts, false)
		end
	end)
	tool.Unequipped:Connect(function()
		local twin = tool:FindFirstChild("MeshR")
		if twin then
			twin:Destroy()
		end
		for _, p in ipairs(parts) do
			if p.Parent then
				p.CFrame = handle.CFrame * (rel[p] or CFrame.new())
				reweld(handle, p)
			end
		end
	end)
end

local function applyGrip(tool, spec)
	local g = spec.modelGrip or {}
	local pos = g.pos or (spec.grip and spec.grip.pos) or { 0, 0, 0 }
	local rot = g.rot or (spec.grip and spec.grip.rot) or { 0, 0, 0 }
	tool.Grip = cf(pos, rot)
	tool:SetAttribute("R20Attach", g.attach or "hand")
	tool:SetAttribute("R20Pose", g.pose or "melee")
	tool:SetAttribute("R20Slug", spec.slug or "")
end

local function applyLoadedMesh(tool, handle, spec)
	local template = M.cachedMesh(spec.ModelAssetId)
	if not template then
		return false
	end
	local mesh = template:Clone()
	mesh.Name = "Mesh"
	local native = mesh.Size
	local sx, sy, sz = Models.fitSize(native, spec.targetLength or 4)
	mesh.Size = Vector3.new(sx, sy, sz)
	local ox, oy, oz = Models.scaleOf(spec.meshSize)
	local oldLong = math.max(ox, oy, oz, 0.05)
	local rel = (spec.targetLength or 4) / oldLong
	local hold = (spec.modelGrip and spec.modelGrip.hold) or Models.boundsHold(spec.meshSize)
	hold = { (hold[1] or 0) * rel, (hold[2] or 0) * rel, (hold[3] or 0) * rel }
	mesh.CFrame = CFrame.new(hold[1] or 0, hold[2] or 0, hold[3] or 0) * MESH_FIX
	mesh.CastShadow = true
	prepare(mesh)
	mesh.Parent = tool
	weld(handle, mesh)
	return true
end

function M.buildTool(item, spec)
	local tool = Instance.new("Tool")
	tool.Name = item.tool
	tool.RequiresHandle = true
	tool.CanBeDropped = false
	local shout = item.shout or item.verb or item.tool
	tool.ToolTip = item.tool .. " — " .. shout
	tool:SetAttribute("Roster20", true)
	tool:SetAttribute("Rarity", item.tier)
	tool:SetAttribute("ItemId", item.id)
	tool:SetAttribute("R20Id", item.id)
	tool:SetAttribute("R20Shout", shout)
	tool:SetAttribute("R20Cooldown", item.cooldown or 0.8)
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
		applyGrip(tool, spec)
		bindWear(tool, handle, spec.modelGrip)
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
		if motesHost and item.tier == "Legendary" then
			local pe = Instance.new("ParticleEmitter")
			pe.Name = "PickupGlow"
			pe.Rate = 2
			pe.Lifetime = NumberRange.new(0.4, 0.7)
			pe.Speed = NumberRange.new(0.2, 0.6)
			pe.Size = NumberSequence.new(0.08)
			pe.Transparency = NumberSequence.new(0.35)
			pe.LightEmission = 0.25
			pe.Color = ColorSequence.new(motesHost.Color)
			pe.Texture = SPARK
			pe.Parent = motesHost
		end
	end

	applyGrip(tool, spec)
	bindWear(tool, handle, spec.modelGrip)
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
