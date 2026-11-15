-- Roster20Tools. Builds the 20 live Tools.
-- Empty meshId: chunky Parts, one Neon accent, an OrbitRing, idle motes, and a black Highlight
-- (Roblox has no outline shader; the FBX bakes an inverted hull instead, used once meshId is set).
local M = {}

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
	tool:SetAttribute("R20Mesh", spec.meshId or "")

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.2, 0.2, 0.2)
	handle.Transparency = 1
	handle.CastShadow = false
	prepare(handle)
	handle.Parent = tool

	local meshId = spec.meshId or ""
	if meshId ~= "" then
		local mesh = Instance.new("MeshPart")
		mesh.Name = "Mesh"
		mesh.MeshId = meshId
		if spec.textureId and spec.textureId ~= "" then
			mesh.TextureID = spec.textureId
		end
		local s = spec.meshSize or { 2, 2, 2 }
		mesh.Size = Vector3.new(s[1], s[2], s[3])
		mesh.CastShadow = true
		prepare(mesh)
		mesh.CFrame = CFrame.new()
		mesh.Parent = tool
		weld(handle, mesh)
	else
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
			if ps.name == "OrbitRing" then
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
				pe.Color = ColorSequence.new(part.Color)
				pe.Texture = SPARK
				pe.Parent = part
			end
		end
		local hl = Instance.new("Highlight")
		hl.Name = "Outline"
		hl.FillTransparency = 1
		hl.OutlineTransparency = 0.15
		hl.OutlineColor = Color3.new(0, 0, 0)
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Parent = tool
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
			local mesh = spec.meshId or ""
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
