--!strict
-- graphics-r1 (10:25 steer): floor chunks kicked up by a heavy hit near the ground, client-only.
-- Rules (tier counts, Reduced Motion / Reduced Effects, the pool cap, the burst gap) live in
-- Shared/Logic/FloorDebrisLogic; values in Config.Feel.FloorDebris + Config.Feel.DebrisCount. A fixed pool of
-- plain anchored Parts (built once, never destroyed per hit, no physics, no asset ids): each chunk takes the floor's
-- own colour and material, flies a short arc on one shared Heartbeat, rests, fades and goes back to the pool.
-- One releasable VfxBudget slot per nonempty burst (the concurrent-effect cap; R287); cosmetic shadows follow VfxBudget.shadowsEnabled.
--
--   FloorDebris.start()                         settings hooks (idempotent; Feel.start calls it)
--   FloorDebris.onHit(weight, kind, position)   HitFx.Weight / Kind exactly as the server sent them
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Logic = require(ReplicatedStorage.Shared.Logic.FloorDebrisLogic)
local VfxBudget = require(script.Parent.VfxBudget)

local FloorDebris = {}

local tune = (Config.Feel :: any).FloorDebris
local config: Logic.Config = {
	PoolMax = tune.PoolMax,
	MinGap = tune.MinGap,
	Life = tune.Life,
	FloorReach = tune.FloorReach,
	Counts = Config.Feel.DebrisCount :: any,
}
local GRAVITY = 60
local FADE = 0.35

type Chunk = {
	part: Part,
	from: CFrame,
	velocity: Vector3,
	spin: Vector3,
	floorY: number,
	born: number,
	active: boolean,
}

local pool = Logic.newPool()
local chunks: { Chunk } = {}
local random = Random.new()
local folder: Folder? = nil
local stepping: RBXScriptConnection? = nil
local started = false
local bursts: { [number]: boolean } = {} -- R287: the releasable VfxBudget slot token of each live burst

local function holder(): Folder
	if folder and folder.Parent then
		return folder
	end
	local made = Instance.new("Folder")
	made.Name = "LocalFloorDebris"
	made.Parent = workspace
	folder = made
	return made
end

local function build(index: number): Chunk
	local part = Instance.new("Part")
	part.Name = `FloorChunk{index}`
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Transparency = 1
	part.Parent = holder()
	local chunk: Chunk = {
		part = part,
		from = CFrame.identity,
		velocity = Vector3.zero,
		spin = Vector3.zero,
		floorY = 0,
		born = 0,
		active = false,
	}
	chunks[index] = chunk
	return chunk
end

local function park(chunk: Chunk)
	chunk.active = false
	chunk.part.Transparency = 1
	chunk.part.CFrame = CFrame.new(0, -500, 0)
end

local function step()
	local now = os.clock()
	local any = false
	for _, chunk in chunks do
		if chunk.active then
			local t = now - chunk.born
			if t >= config.Life then
				park(chunk)
			else
				any = true
				local v = chunk.velocity
				local p = chunk.from.Position + Vector3.new(v.X * t, v.Y * t - 0.5 * GRAVITY * t * t, v.Z * t)
				local resting = p.Y <= chunk.floorY
				if resting then
					p = Vector3.new(p.X, chunk.floorY, p.Z)
					chunk.velocity = Vector3.new(0, 0, 0)
					chunk.from = CFrame.new(p) * chunk.part.CFrame.Rotation
					chunk.born = now - t -- keep the life clock
				end
				local spin = if resting
					then CFrame.identity
					else CFrame.Angles(chunk.spin.X * t, chunk.spin.Y * t, chunk.spin.Z * t)
				chunk.part.CFrame = CFrame.new(p) * chunk.from.Rotation * spin
				local left = config.Life - t
				chunk.part.Transparency = if left < FADE then 1 - left / FADE else 0
			end
		end
	end
	if not any and stepping then
		stepping:Disconnect()
		stepping = nil
	end
end

local function releaseBurst(token: number)
	if bursts[token] then
		bursts[token] = nil
		VfxBudget.releaseSlot(token)
	end
end

function FloorDebris.clear()
	for token in bursts do
		releaseBurst(token)
	end
	Logic.clear(pool)
	for _, chunk in chunks do
		park(chunk)
	end
end

local function floorAt(position: Vector3): RaycastResult?
	local map = workspace:FindFirstChild("StarshardCity")
	if not map then
		return nil
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { map }
	return workspace:Raycast(position + Vector3.new(0, 1, 0), Vector3.new(0, -(config.FloorReach + 1), 0), params)
end

function FloorDebris.onHit(weight: string?, kind: number, position: Vector3)
	local now = os.clock()
	local want = Logic.count({
		weight = weight,
		kind = kind,
		tier = VfxBudget.tier(),
		reducedMotion = VfxBudget.reducedMotion(),
		reducedEffects = VfxBudget.reducedEffects(),
		now = now,
	}, config)
	if want == 0 then
		return
	end
	local floor = floorAt(position)
	if not floor or not floor.Instance:IsA("BasePart") then
		return -- mid-air hits break nothing
	end
	-- R287: a releasable slot, held only by a NONEMPTY accepted burst. A full concurrent-effect budget skips the burst
	-- before the pool or the MinGap clock is touched; an empty take (MinGap / pool full) hands the slot straight back;
	-- clear() (RM / RE / cancel) releases every live burst's slot at once instead of waiting for its timer.
	local token = VfxBudget.claimSlot()
	if not token then
		return
	end
	local taken = Logic.take(pool, want, now, config)
	if #taken == 0 then
		VfxBudget.releaseSlot(token)
		return
	end
	bursts[token] = true
	task.delay(config.Life, releaseBurst, token)
	local floorPart = floor.Instance :: BasePart
	local shadows = VfxBudget.shadowsEnabled()
	for _, index in taken do
		local chunk = chunks[index] or build(index)
		local part = chunk.part
		part.Size = Vector3.new(random:NextNumber(0.5, 1.3), random:NextNumber(0.25, 0.5), random:NextNumber(0.5, 1.2))
		part.Color = floorPart.Color
		part.Material = floorPart.Material
		part.CastShadow = shadows
		part.Transparency = 0
		local angle = random:NextNumber(0, 2 * math.pi)
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local start = floor.Position + out * random:NextNumber(0.4, 1.6) + Vector3.new(0, part.Size.Y / 2, 0)
		chunk.from = CFrame.new(start) * CFrame.Angles(0, angle, random:NextNumber(-0.3, 0.3))
		chunk.velocity = out * random:NextNumber(4, 10) + Vector3.new(0, random:NextNumber(10, 18), 0)
		chunk.spin = Vector3.new(random:NextNumber(-8, 8), random:NextNumber(-4, 4), random:NextNumber(-8, 8))
		chunk.floorY = floor.Position.Y + part.Size.Y / 2
		chunk.born = now
		chunk.active = true
		part.CFrame = chunk.from
	end
	if not stepping then
		stepping = RunService.Heartbeat:Connect(step)
	end
end

function FloorDebris.start()
	if started then
		return
	end
	started = true
	VfxBudget.onChanged(function(reducedEffects)
		if reducedEffects then
			FloorDebris.clear()
		end
	end)
	VfxBudget.onMotionChanged(function()
		if VfxBudget.reducedMotion() then
			FloorDebris.clear()
		end
	end)
end

return FloorDebris
