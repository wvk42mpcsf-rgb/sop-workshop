--!strict
-- Server-simulated projectiles; clients should render the one spawn event only.
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ProjectileService = {}
local nextId = 0

export type ProjectileSpec = {
	Speed: number,
	Radius: number,
	Lifetime: number,
	MaxTargets: number?,
	Pierce: boolean?,
	VisualKey: string?,
}

local function modelFromPart(part: Instance): Model?
	local node: Instance? = part
	while node and node ~= Workspace do
		if node:IsA("Model") and node:FindFirstChildOfClass("Humanoid") then
			return node
		end
		node = node.Parent
	end
	return nil
end

function ProjectileService.Launch(owner: Model, spec: ProjectileSpec, onHit: (Model) -> (), onSpawn: ((any) -> ())?, onEnd: ((any) -> ())?)
	local root = owner:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	local speed = math.clamp(spec.Speed, 20, 180)
	local radius = math.clamp(spec.Radius, 0.5, 6)
	local lifetime = math.clamp(spec.Lifetime, 0.1, 3)
	local maxTargets = math.clamp(spec.MaxTargets or 1, 1, 8)
	local direction = root.CFrame.LookVector.Unit
	local position = root.Position + direction * 3 + Vector3.new(0, 1.2, 0)
	local startAt = Workspace:GetServerTimeNow()
	nextId += 1
	local projectileId = tostring(nextId)
	if onSpawn then
		onSpawn({
			kind = "ProjectileSpawn",
			id = projectileId,
			origin = position,
			direction = direction,
			speed = speed,
			radius = radius,
			lifetime = lifetime,
			visualKey = spec.VisualKey or "Default",
			serverTime = startAt,
		})
	end
	local hit: { [Model]: boolean } = {}
	local hitCount = 0
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = { owner }
	rayParams.IgnoreWater = true
	task.spawn(function()
		local endReason = "Lifetime"
		while owner.Parent and owner:FindFirstChildOfClass("Humanoid") and (owner:FindFirstChildOfClass("Humanoid") :: Humanoid).Health > 0 and Workspace:GetServerTimeNow() - startAt < lifetime and hitCount < maxTargets do
			local dt = RunService.Heartbeat:Wait()
			local displacement = direction * speed * math.min(dt, 0.1)
			local result = Workspace:Spherecast(position, radius, displacement, rayParams)
			if result then
				local target = modelFromPart(result.Instance)
				if target and target ~= owner and not hit[target] then
					local humanoid = target:FindFirstChildOfClass("Humanoid")
					if humanoid and humanoid.Health > 0 then
						hit[target] = true
						hitCount += 1
						onHit(target)
					end
				end
				if not spec.Pierce or not target or hitCount >= maxTargets then
					endReason = target and "Hit" or "World"
					if onEnd then onEnd({ kind = "ProjectileEnd", id = projectileId, position = result.Position, reason = endReason, serverTime = Workspace:GetServerTimeNow() }) end
					return
				end
				position = result.Position + direction * (radius + 0.05)
				rayParams.FilterDescendantsInstances = { owner, target :: Model }
			else
				position += displacement
			end
		end
		if onEnd then
			onEnd({ kind = "ProjectileEnd", id = projectileId, position = position, reason = endReason, serverTime = Workspace:GetServerTimeNow() })
		end
	end)
end

return ProjectileService
