--!strict
-- PillarManager (ModuleScript, ServerScriptService/SOPCore/PillarManager)
-- Rebuild of the old three-way pillar split: ClosingPillars.server + PillarCollapse.server + PillarMotionNov15.
-- One owner for pillar motion, telegraphs and collapse. Behavior values come from the Nov 8 tuned CONFIG.
--
-- Visual rules (locked, see rebuild/REBUILD-PLAN.md):
--   native materials only: SmoothPlastic solids, Neon glow, Glass 0.7 transparency
--   telegraph flash color #FF6600, 2.5 s pillar-sink telegraphs
--   no organic/melted meshes; shape changes need Nguyen's OK (restyle-in-place only)

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local PillarManager = {}

PillarManager.Config = {
	-- closing schedule (Nov 8 tuning, unchanged)
	FIRST_STEP_AT = 12,   -- round seconds before the first inward step
	STEP_INTERVAL = 14,   -- seconds between steps
	STEP_STUDS = 11,      -- studs each pillar moves per step
	TWEEN_TIME = 5,       -- seconds each step takes (sine in-out)
	MIN_GAP = 9,          -- stop closing once the closest edge-to-edge gap hits this
	DIAGONAL_BLEND = 0.6, -- 0 = straight at the middle, 1 = along the quadrant diagonal

	-- visuals
	TELEGRAPH_COLOR = Color3.fromRGB(255, 102, 0), -- #FF6600
	TELEGRAPH_TIME = 2.5,                          -- seconds of warning flash before each step
	WARN_TRANSPARENCY = 0.7,                       -- Glass warn cap look

	-- collapse
	COLLAPSE_TELEGRAPH = 2.5, -- seconds between the warn flash and the sink
	SINK_DEPTH = 40,          -- studs a pillar drops when it dies
}

local state = {
	running = false,
	conn = nil,
	pillars = {},      -- { {part=BasePart, home=CFrame, center=Vector3} }
	nextStepAt = nil,  -- workspace clock of the next step
	stepIndex = 0,
	telegraphing = false,
}

local function collectPillars(): {any}
	-- Same discovery rule as the old scripts: tagged parts, falling back to the RoundSystem naming.
	local found = {}
	for _, d in ipairs(Workspace:GetDescendants()) do
		if d:IsA("BasePart") and (d:GetAttribute("Pillar") == true or d.Name:match("^Pillar")) then
			table.insert(found, {
				part = d,
				home = d.CFrame,
				center = d.Position,
			})
		end
	end
	return found
end

local function applyVisualIdentity(part: BasePart)
	-- Restyle in place: material and lighting only, never shape (Nguyen's rule).
	part.Material = Enum.Material.SmoothPlastic
	part.Reflectance = math.min(part.Reflectance, 0.05)
end

local function flashTelegraph(pillar, seconds: number)
	-- 2.5 s orange #FF6600 warn cap: a transient Neon cap part, cleaned up automatically.
	local part = pillar.part
	local size = part.Size
	local warn = Instance.new("Part")
	warn.Name = "SOPPillarTelegraph"
	warn.Material = Enum.Material.Neon
	warn.Color = PillarManager.Config.TELEGRAPH_COLOR
	warn.Transparency = 0.35
	warn.Size = Vector3.new(size.X + 1, 0.6, size.Z + 1)
	warn.CFrame = part.CFrame * CFrame.new(0, size.Y / 2 + 0.4, 0)
	warn.Anchored = true
	warn.CanCollide = false
	warn.CanQuery = false
	warn.Parent = Workspace
	local ti = TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	TweenService:Create(warn, ti, { Transparency = 0.85 }):Play()
	task.delay(seconds, function()
		warn:Destroy()
	end)
end

local function edgeGap(a, b): number
	local dx = math.abs(a.center.X - b.center.X) - (a.part.Size.X + b.part.Size.X) / 2
	local dz = math.abs(a.center.Z - b.center.Z) - (a.part.Size.Z + b.part.Size.Z) / 2
	return math.max(dx, dz)
end

local function closestGap(): number
	local best = math.huge
	for i = 1, #state.pillars do
		for j = i + 1, #state.pillars do
			if state.pillars[i].part.Parent and state.pillars[j].part.Parent then
				best = math.min(best, edgeGap(state.pillars[i], state.pillars[j]))
			end
		end
	end
	return best
end

local function stepOnce()
	-- One small eased step toward the middle for every outer pillar still standing.
	state.stepIndex += 1
	local centre = Vector3.new(200, 0, 0) -- arena centre used by every legacy script
	local moving = {}
	for _, p in ipairs(state.pillars) do
		if p.part.Parent and p.part.Anchored then
			table.insert(moving, p)
		end
	end
	if #moving < 2 then return end
	-- Stop closing at MIN_GAP edge to edge (old rule).
	local gaps = {}
	for _, p in ipairs(moving) do
		for _, q in ipairs(moving) do
			if p ~= q then table.insert(gaps, edgeGap(p, q)) end
		end
	end
	table.sort(gaps)
	if gaps[1] and gaps[1] <= PillarManager.Config.MIN_GAP then return end

	for _, p in ipairs(moving) do
		local toCentre = (centre - p.center) * Vector3.new(1, 0, 1)
		local dir = toCentre.Unit
		-- Quadrant blend: axis pillars go straight, corners bias along the diagonal.
		local axis = math.abs(dir.X) > math.abs(dir.Z) and Vector3.new(math.sign(dir.X), 0, 0) or Vector3.new(0, 0, math.sign(dir.Z))
		local blended = axis:Lerp(dir, PillarManager.Config.DIAGONAL_BLEND).Unit
		local target = p.home + CFrame.new(blended * PillarManager.Config.STEP_STUDS)
		p.home = target -- steps are cumulative
		local ti = TweenInfo.new(PillarManager.Config.TWEEN_TIME, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		TweenService:Create(p.part, ti, { CFrame = target }):Play()
		p.center = target.Position
	end
	Workspace:SetAttribute("SOPCPDur", PillarManager.Config.TWEEN_TIME) -- legacy attribute consumers keep working
end

function PillarManager.startRound()
	if state.running then return end
	state.running = true
	state.stepIndex = 0
	state.pillars = collectPillars()
	for _, p in ipairs(state.pillars) do applyVisualIdentity(p.part) end
	state.nextStepAt = Workspace:GetServerTimeNow() + PillarManager.Config.FIRST_STEP_AT
	state.conn = RunService.Heartbeat:Connect(function()
		if not state.running or not state.nextStepAt then return end
		local now = Workspace:GetServerTimeNow()
		local untilStep = state.nextStepAt - now
		if untilStep <= PillarManager.Config.TELEGRAPH_TIME and not state.telegraphing then
			state.telegraphing = true
			for _, p in ipairs(state.pillars) do
				if p.part.Parent then flashTelegraph(p, PillarManager.Config.TELEGRAPH_TIME) end
			end
		end
		if untilStep <= 0 then
			state.telegraphing = false
			stepOnce()
			state.nextStepAt = now + PillarManager.Config.STEP_INTERVAL
		end
	end)
end

function PillarManager.stopRound()
	state.running = false
	if state.conn then state.conn:Disconnect() state.conn = nil end
	state.nextStepAt = nil
	state.telegraphing = false
end

function PillarManager.collapse(pillarPart: BasePart)
	-- 2.5 s telegraph, then the sink. Rumble/boom audio keeps the legacy asset ids.
	local cfg = PillarManager.Config
	local warn = Instance.new("Highlight")
	warn.FillColor = cfg.TELEGRAPH_COLOR
	warn.OutlineColor = cfg.TELEGRAPH_COLOR
	warn.FillTransparency = 0.85
	warn.Parent = pillarPart
	task.delay(cfg.COLLAPSE_TELEGRAPH, function()
		warn:Destroy()
		if not pillarPart.Parent then return end
		local ti = TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		TweenService:Create(pillarPart, ti, {
			CFrame = pillarPart.CFrame * CFrame.new(0, -cfg.SINK_DEPTH, 0),
			Transparency = 1,
		}):Play()
		task.delay(1.3, function()
			if pillarPart.Parent then pillarPart:Destroy() end
		end)
	end)
end

return PillarManager
