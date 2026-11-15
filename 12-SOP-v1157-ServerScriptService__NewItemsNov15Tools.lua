-- NewItemsNov15Tools (ServerScriptService ModuleScript, Nov 15 2026 overnight): turns the part-manifest table in
-- ReplicatedStorage.ItemSystem.Nov15ItemModels into real welded Tool instances for the 30 new items.
-- Callable OFFLINE (Lune / Studio command bar / the integrator's place patcher) so the Tools are SAVED instances before
-- startup - RoundSystem caches the item pool once at startup, so a runtime-only build would never be granted:
--   local Tools = require(game.ServerScriptService.NewItemsNov15Tools)
--   local built, errs = Tools.buildAll(require(game.ReplicatedStorage.ItemSystem.Nov15ItemModels), game.ServerStorage.Items)
-- The runtime boot Script (NewItemsNov15ToolsBoot) calls buildAll only for tools still missing, so a place saved with
-- prebuilt tools never double-builds. Geometry contract (shared with the art lane, manifest-spec v2.1):
--   transforms are T(pos) * Rx * Ry * Rz (degrees in the manifest); CYLINDERS spec Y-up -> native Size=(sy,sx,sz)
--   with a RIGHT-appended Rz90; BALL uniform only; WEDGE native vertices (full-height back +Z, right angle bottom-back);
--   grip same product. Every visual part: welded to the Handle, no collide/query/touch/shadow.
local M = {}

local SHAPES = { Block = true, Ball = true, Cylinder = true, Wedge = true }
local MATS = { SmoothPlastic = true, Neon = true, Glass = true, Metal = true, Plastic = true, Wood = true }

local function rad(d) return math.rad(d or 0) end
-- T(pos) * Rx * Ry * Rz - the ONE rotation convention, identical in the builder, the fixtures and the art .blend exporter
local function tr(pos, rot)
	local p = pos or {}
	local r = rot or {}
	return CFrame.new(p[1] or 0, p[2] or 0, p[3] or 0)
		* CFrame.Angles(rad(r[1]), 0, 0) * CFrame.Angles(0, rad(r[2]), 0) * CFrame.Angles(0, 0, rad(r[3]))
end
M.tr = tr
-- native size + right-appended fix for a spec shape/size (cylinder: Y-up spec -> X-axis native)
local function nativeSize(shape, size)
	if shape == "Cylinder" then
		return Vector3.new(size[2], size[1], size[3]), CFrame.Angles(0, 0, math.rad(90))
	end
	return Vector3.new(size[1], size[2], size[3]), CFrame.new()
end
M.nativeSize = nativeSize

-- pure validation: returns a list of human-readable errors (empty = good). expectTools: optional array of tool names.
function M.validate(models, expectTools)
	local errs = {}
	local function err(k, s) table.insert(errs, tostring(k) .. ": " .. s) end
	if type(models) ~= "table" then return { "manifests: not a table" } end
	if expectTools then
		for _, n in ipairs(expectTools) do
			if models[n] == nil then err(n, "missing manifest entry") end
		end
	end
	for name, spec in pairs(models) do
		if type(spec) ~= "table" then err(name, "entry is not a table")
		else
			if type(spec.handle) ~= "table" then err(name, "handle missing")
			elseif not SHAPES[spec.handle.shape or "Block"] then err(name, "handle.shape bad") end
			if type(spec.parts) ~= "table" or #spec.parts == 0 then err(name, "needs at least one visual part") end
			local neonColor = nil
			for i, p in ipairs(spec.parts or {}) do
				local tag = name .. ".parts[" .. i .. "]"
				if not SHAPES[p.shape or ""] then err(tag, "unknown shape " .. tostring(p.shape)) end
				local s = p.size
				if type(s) ~= "table" or #s ~= 3 then err(tag, "size must be {x,y,z}")
				else
					for j = 1, 3 do
						if type(s[j]) ~= "number" or s[j] ~= s[j] or s[j] < 0.1 or s[j] > 12 then err(tag, "size[" .. j .. "] out of 0.1..12: " .. tostring(s[j])) end
					end
					if p.shape == "Ball" and (s[1] ~= s[2] or s[2] ~= s[3]) then err(tag, "Ball must be uniform (sx=sy=sz)") end
				end
				local c = p.color
				if type(c) ~= "table" or #c ~= 3 then err(tag, "color must be {r,g,b}")
				else
					for j = 1, 3 do
						if type(c[j]) ~= "number" or c[j] < 0 or c[j] > 255 then err(tag, "color[" .. j .. "] out of 0..255") end
					end
				end
				local m = p.material or "SmoothPlastic"
				if not MATS[m] then err(tag, "unknown material " .. tostring(m)) end
				if m == "Neon" then
					local key = c and table.concat(c, ",") or "?"
					if neonColor == nil then neonColor = key
					elseif neonColor ~= key then err(tag, "second Neon color " .. key .. " (one glow color per item)") end
				end
				if type(p.cframe) ~= "table" or type(p.cframe.pos) ~= "table" then err(tag, "cframe.pos missing") end
			end
			if type(spec.motion) == "table" then
				for i, mo in ipairs(spec.motion) do
					local tag = name .. ".motion[" .. i .. "]"
					if mo.kind ~= "spin" and mo.kind ~= "bob" and mo.kind ~= "wobble" then err(tag, "unknown kind " .. tostring(mo.kind)) end
					if type(mo.part) ~= "string" then err(tag, "part name missing") end
				end
			end
		end
	end
	return errs
end

local function makePart(shape, name)
	local p
	if shape == "Wedge" then
		p = Instance.new("WedgePart")
	else
		p = Instance.new("Part")
		p.Shape = Enum.PartType[shape]
	end
	p.Name = name
	p.Anchored = false
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true -- tool parts never weigh the character down (matches every existing park tool)
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end

-- build one Tool from one manifest entry. rarity: optional string attribute for the weighted give.
function M.buildOne(name, spec, rarity)
	local tool = Instance.new("Tool")
	tool.Name = name
	tool.RequiresHandle = true
	tool.CanBeDropped = false
	tool:SetAttribute("NewItemsNov15", true)
	if rarity then tool:SetAttribute("Rarity", rarity) end
	local hs = spec.handle or { shape = "Block", size = { 0.5, 1, 0.5 } }
	local handle = makePart(hs.shape or "Block", "Handle")
	local hsize, hfix = nativeSize(hs.shape or "Block", hs.size or { 0.5, 1, 0.5 })
	handle.Size = hsize
	local hc = hs.color or { 235, 238, 244 }
	handle.Color = Color3.fromRGB(hc[1], hc[2], hc[3])
	handle.Material = Enum.Material[hs.material or "SmoothPlastic"]
	if spec.handleInvisible ~= false then handle.Transparency = 1 end
	handle.CFrame = CFrame.new(0, 0, 0) * hfix -- Handle local frame: fix applied so visual offsets land as specced
	handle.Parent = tool
	-- visual parts: Handle frame * T(pos)*Rx*Ry*Rz * (cylinder fix)
	-- visual parts live in the ITEM frame: tr * (own cylinder fix). The handle's own fix only turns its geometry
	-- Y-up; composing it into parts would roll every part 90 degrees on cylinder-handled tools.
	for i, ps in ipairs(spec.parts or {}) do
		local part = makePart(ps.shape, ps.name or ("P" .. i))
		local nsize, nfix = nativeSize(ps.shape, ps.size)
		part.Size = nsize
		local pc = ps.color
		part.Color = Color3.fromRGB(pc[1], pc[2], pc[3])
		part.Material = Enum.Material[ps.material or "SmoothPlastic"]
		part.CFrame = tr(ps.cframe.pos, ps.cframe.rot) * nfix
		part.Parent = tool
		local w = Instance.new("WeldConstraint")
		w.Part0 = handle
		w.Part1 = part
		w.Parent = handle
	end
	local g = spec.grip or {}
	-- held frame: Hand * Grip * (handleCF^-1 * partCF) must equal the item-frame part transform. The handle carries
	-- hfix (cylinder roll), so Grip must carry it too, or every cylinder-handled tool rolls 90 degrees in hand.
	tool.Grip = tr(g.pos, g.rot) * hfix
	tool:SetAttribute("N15Parts", #(spec.parts or {}))
	return tool
end

-- build every entry. opts.parent: folder to receive the Tools (nil = return unparented). Skips names already there.
-- Returns (built array, errors). Validation errors mean NOTHING was built.
function M.buildAll(models, parent, rarities)
	local errs = M.validate(models)
	if #errs > 0 then return {}, errs end
	local built = {}
	local names = {}
	for name, spec in pairs(models) do table.insert(names, name) end
	table.sort(names)
	for _, name in ipairs(names) do
		local spec = models[name]
		if parent and parent:FindFirstChild(name) then
			-- already saved: leave the existing Tool exactly as it is
		else
			local r = rarities and rarities[name] or spec.rarity
			local tool = M.buildOne(name, spec, r)
			if parent then tool.Parent = parent end
			table.insert(built, tool)
		end
	end
	return built, {}
end

return M
