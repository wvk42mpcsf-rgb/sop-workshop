--!strict
-- Breakable chunks (client). When the server breaks a "Breakable" part (attribute Broken = true, BreakFrom = the impact
-- point; server Services/Breakables), throw a few chunks of its colour and material away from the impact and play a
-- crash. Cosmetic only: chunks are anchored local parts moved by a tiny ballistic step (gravity, one floor bounce,
-- fade) like FloorDebris, so they never touch fighters or physics. Count follows the graphics tier
-- (Config.Breakables.Chunks); none under Reduced Effects.
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local VfxBudget = require(script.Parent.VfxBudget)

local BreakFx = {}

type Chunk = { part: BasePart, velocity: Vector3, spin: Vector3, floor: number, age: number, base: number }

local GRAVITY = 110
local random = Random.new()
local live: { Chunk } = {}
local folder: Folder? = nil

local function container(): Folder
	if folder and folder.Parent then
		return folder
	end
	local made = Instance.new("Folder")
	made.Name = "LocalBreakChunks"
	made.Parent = workspace
	folder = made
	return made
end

local function floorUnder(position: Vector3, ignore: Instance): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { ignore, container() }
	local hit = workspace:Raycast(position, Vector3.new(0, -60, 0), params)
	return if hit then hit.Position.Y else position.Y - 60
end

local function crash(part: BasePart)
	local attachment = Instance.new("Attachment")
	attachment.WorldPosition = part.Position
	attachment.Parent = workspace.Terrain
	local sound = Instance.new("Sound")
	sound.SoundId = `rbxassetid://{Config.Breakables.Sound}`
	sound.Volume = Config.Breakables.Volume
	sound.PlaybackSpeed = if part.Material == Enum.Material.Glass then 1.25 else 0.95
	sound.RollOffMaxDistance = 120
	sound.Parent = attachment
	sound:Play()
	Debris:AddItem(attachment, 3)
end

local function burst(part: BasePart)
	local from = part:GetAttribute("BreakFrom")
	local origin = if typeof(from) == "Vector3" then from else part.Position
	crash(part)
	if VfxBudget.reducedEffects() then
		return
	end
	local count = (Config.Breakables.Chunks :: any)[VfxBudget.tier()] or 0
	if count <= 0 or not VfxBudget.claim(Config.Breakables.ChunkLife) then
		return
	end
	local size = part.Size
	local piece = math.clamp(math.min(size.X, size.Y, size.Z) * 1.5, 0.4, 2.2)
	local glass = part.Material == Enum.Material.Glass
	for _ = 1, count do
		local chunk = Instance.new("Part")
		chunk.Name = "BreakChunk"
		chunk.Anchored = true
		chunk.CanCollide = false
		chunk.CanQuery = false
		chunk.CanTouch = false
		chunk.CastShadow = false
		chunk.Size = Vector3.new(piece, piece * (if glass then 0.25 else 1), piece) * random:NextNumber(0.5, 1)
		chunk.CFrame = part.CFrame
			* CFrame.new(
				random:NextNumber(-0.5, 0.5) * size.X,
				random:NextNumber(-0.5, 0.5) * size.Y,
				random:NextNumber(-0.5, 0.5) * size.Z
			)
			* CFrame.Angles(random:NextNumber(0, 6.28), random:NextNumber(0, 6.28), 0)
		chunk.Color = part.Color
		chunk.Material = part.Material
		local base = if glass then 0.3 else 0
		chunk.Transparency = base
		chunk.Parent = container()
		local away = chunk.Position - origin
		local push = if away.Magnitude > 1e-3 then away.Unit else Vector3.yAxis
		table.insert(live, {
			part = chunk,
			velocity = push * random:NextNumber(18, 34) + Vector3.new(0, random:NextNumber(8, 20), 0),
			spin = Vector3.new(random:NextNumber(-8, 8), random:NextNumber(-8, 8), random:NextNumber(-8, 8)),
			floor = floorUnder(chunk.Position, part) + chunk.Size.Y / 2,
			age = 0,
			base = base,
		})
	end
end

local function step(dt: number)
	local life = Config.Breakables.ChunkLife
	for index = #live, 1, -1 do
		local c = live[index]
		c.age += dt
		if c.age >= life or c.part.Parent == nil then
			c.part:Destroy()
			table.remove(live, index)
			continue
		end
		c.velocity -= Vector3.new(0, GRAVITY * dt, 0)
		local position = c.part.Position + c.velocity * dt
		if position.Y <= c.floor then
			position = Vector3.new(position.X, c.floor, position.Z)
			c.velocity = Vector3.new(c.velocity.X * 0.4, math.abs(c.velocity.Y) * 0.25, c.velocity.Z * 0.4)
			c.spin *= 0.5
		end
		local rotation = c.part.CFrame.Rotation * CFrame.Angles(c.spin.X * dt, c.spin.Y * dt, c.spin.Z * dt)
		c.part.CFrame = CFrame.new(position) * rotation
		local fade = math.clamp((c.age - (life - 0.4)) / 0.4, 0, 1)
		c.part.Transparency = c.base + (1 - c.base) * fade
	end
end

local function watch(instance: Instance)
	if not instance:IsA("BasePart") then
		return
	end
	local part = instance
	part:GetAttributeChangedSignal("Broken"):Connect(function()
		if part:GetAttribute("Broken") == true then
			burst(part)
		end
	end)
end

function BreakFx.start()
	for _, instance in CollectionService:GetTagged("Breakable") do
		watch(instance)
	end
	CollectionService:GetInstanceAddedSignal("Breakable"):Connect(watch)
	RunService.Heartbeat:Connect(step)
end

return BreakFx
