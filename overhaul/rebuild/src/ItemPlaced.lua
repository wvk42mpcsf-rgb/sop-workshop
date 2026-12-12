--!strict
-- ItemPlaced (ModuleScript, ServerScriptService/ItemSystem/ItemPlaced)
-- Verbatim extraction of the placed-item infrastructure from ItemHandler.server.lua
-- (lines 2495-2640 v329/v201): placed folder + table, ground-ahead raycast, model
-- builder, removal, set-down scaling, TNT fuse countdown, Golden Apple buff.
-- The v114 decoy/cannon/trampoline step (lines 4065-4294) plugs into stepExtra here;
-- its full body lands next round with the same dependency pattern.
-- Dependencies injected once via init(); ItemHandler keeps thin shims during the port.

local ItemPlaced = {}
local deps = nil

function ItemPlaced.init(d)
	deps = d -- { fxEvent, CombatUtil, Debris, Workspace, projFolder, WATER_Y, blast }
	deps.placedFolder = deps.Workspace:FindFirstChild("SOPPlaced")
	if not deps.placedFolder then
		deps.placedFolder = Instance.new("Folder")
		deps.placedFolder.Name = "SOPPlaced"
		deps.placedFolder.Parent = deps.Workspace
	end
	return ItemPlaced
end

-- v103 Golden Apple: item hits push you half as far for a few seconds (gold outline + sparkles everyone can see).
-- Verbatim appleUp (lines 2499-2536).
local appleTok
function ItemPlaced.appleUp(char, def)
	local untilT = os.clock() + def.duration
	char:SetAttribute("SOPKnockResist", def.knockResist or 0.5)
	char:SetAttribute("SOPKnockResistUntil", untilT)
	local tok = {}
	appleTok[char] = tok
	local hl = char:FindFirstChild("SOPAppleGlow")
	if hl then hl:Destroy() end
	hl = Instance.new("Highlight")
	hl.Name = "SOPAppleGlow"
	hl.FillColor = Color3.fromRGB(255, 205, 60)
	hl.OutlineColor = Color3.fromRGB(255, 225, 120)
	hl.FillTransparency = 0.82
	hl.OutlineTransparency = 0.15
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Parent = char
	local root = char:FindFirstChild("HumanoidRootPart")
	local pe
	if root then
		pe = Instance.new("ParticleEmitter")
		pe.Name = "SOPAppleSparkle"
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Rate = 14 pe.Lifetime = NumberRange.new(0.5, 0.9) pe.Speed = NumberRange.new(1, 2.5)
		pe.SpreadAngle = Vector2.new(180, 180) pe.LightEmission = 1
		pe.Color = ColorSequence.new(Color3.fromRGB(255, 215, 90))
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
		pe.Parent = root
	end
	deps.fxEvent:FireAllClients("apple", char, def.duration)
	task.delay(def.duration, function()
		if appleTok[char] ~= tok then return end
		appleTok[char] = nil
		if hl.Parent then hl:Destroy() end
		if pe and pe.Parent then pe:Destroy() end
		if char.Parent then char:SetAttribute("SOPKnockResist", nil) char:SetAttribute("SOPKnockResistUntil", nil) end
	end)
end

-- Verbatim placed table + groundAhead + buildPlaced + removePlaced + scalePlaced (lines 2538-2563).
local placed -- list of { kind, model, owner, knocker, ownerId, pos, t0, def }
ItemPlaced.placed = function() return placed end

function ItemPlaced.addPlaced(entry) table.insert(placed, entry) end
function ItemPlaced.removePlaced(entry, delay)
	entry.dead = true
	if delay and delay > 0 then deps.Debris:AddItem(entry.model, delay) elseif entry.model.Parent then entry.model:Destroy() end
end

function ItemPlaced.groundAhead(char, root, look, ahead)
	local ex = { char, deps.projFolder, deps.placedFolder }
	for _, e in ipairs(deps.CombatUtil.getTargets(char)) do table.insert(ex, e.model) end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ex
	params.IgnoreWater = true
	for _, dist in ipairs({ ahead, ahead * 0.5, 0 }) do
		local from = root.Position + look * dist + Vector3.new(0, 1, 0)
		local res = deps.Workspace:Raycast(from, Vector3.new(0, -9, 0), params)
		if res and res.Normal.Y > 0.6 and res.Position.Y > deps.WATER_Y + 0.5 then return res.Position end
	end
	return nil
end

function ItemPlaced.buildPlaced(tool, cf, name)
	local m = Instance.new("Model")
	m.Name = name
	local h = tool:FindFirstChild("Handle")
	for _, p in ipairs(tool:GetChildren()) do
		if p:IsA("BasePart") and p ~= h then
			local c = p:Clone()
			for _, ch in ipairs(c:GetChildren()) do if not ch:IsA("DataModelMesh") then ch:Destroy() end end
			c.Anchored = true c.CanCollide = false c.CanQuery = false c.CanTouch = false c.Massless = true
			c.CFrame = cf * (h and h.CFrame:ToObjectSpace(p.CFrame) or CFrame.new())
			c.Parent = m
		end
	end
	m.Parent = deps.placedFolder
	return m
end

-- v329: a set-down Banana Peel / Launch Pad is scaled up about its ground spot (x/z by place.scale,
-- y by place.scaleY or place.scale): 1.5x the v328 placed size, and the trigger radius in ItemDefs
-- is scaled the same. Parts only turn about y. Verbatim scalePlaced.
function ItemPlaced.scalePlaced(m, cf, sx, sy)
	sy = sy or sx
	for _, p in ipairs(m:GetChildren()) do
		if p:IsA("BasePart") then
			local rel = cf:ToObjectSpace(p.CFrame)
			p.Size = Vector3.new(p.Size.X * sx, p.Size.Y * sy, p.Size.Z * sx)
			p.CFrame = cf * CFrame.new(rel.X * sx, rel.Y * sy, rel.Z * sx) * (rel - rel.Position)
		end
	end
end

-- v201 TNT countdown: a server-made BillboardGui (so every player sees the same number) with whole
-- seconds left. stepPlaced sets the number each second; the last 3 go red (ItemClient adds a local
-- pop + beep). Gone with the TNT. Verbatim tntCountdownSet + tntCountdown (lines 2585-2632).
local TNT_WHITE, TNT_RED = Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 52, 52)

function ItemPlaced.tntCountdownSet(bb, n)
	local lbl = bb and bb:FindFirstChild("Num")
	if not lbl then return end
	lbl.Text = tostring(n)
	lbl.TextColor3 = n <= 3 and TNT_RED or TNT_WHITE
	bb:SetAttribute("Left", n)
end

function ItemPlaced.tntCountdown(m, spot, fuse)
	local host = Instance.new("Part") -- its own invisible anchor above the bundle (works whatever parts the TNT model has)
	host.Name = "SOPFuseCountdownHost"
	host.Size = Vector3.new(0.2, 0.2, 0.2)
	host.Transparency = 1
	host.Anchored = true host.CanCollide = false host.CanQuery = false host.CanTouch = false host.CastShadow = false host.Massless = true
	host.CFrame = CFrame.new(spot + Vector3.new(0, 4.6, 0))
	host.Parent = m
	local bb = Instance.new("BillboardGui")
	bb.Name = "SOPFuseCountdown"
	bb.Adornee = host
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.ResetOnSpawn = false
	bb.MaxDistance = 160
	bb.Size = UDim2.new(3.2, 46, 3.2, 46) -- grows up close, never smaller than ~46 px far away (phone-readable at 60+ studs)
	bb.ClipsDescendants = false
	local lbl = Instance.new("TextLabel")
	lbl.Name = "Num"
	lbl.BackgroundTransparency = 1
	lbl.AnchorPoint = Vector2.new(0.5, 0.5)
	lbl.Position = UDim2.fromScale(0.5, 0.5)
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.Font = Enum.Font.FredokaOne
	lbl.TextScaled = true
	lbl.TextStrokeTransparency = 1
	lbl.Parent = bb
	local st = Instance.new("UIStroke")
	st.Color = Color3.fromRGB(28, 16, 12)
	st.Thickness = 4
	st.LineJoinMode = Enum.LineJoinMode.Round
	st.Parent = lbl
	local sc = Instance.new("UIScale") -- ItemClient pops this locally on each new number
	sc.Name = "Pop"
	sc.Parent = lbl
	ItemPlaced.tntCountdownSet(bb, math.max(1, math.ceil(fuse - 1e-6)))
	bb.Parent = host
	return bb
end

function ItemPlaced.start()
	placed = {}
	appleTok = setmetatable({}, { __mode = "k" })
	return ItemPlaced
end

return ItemPlaced
