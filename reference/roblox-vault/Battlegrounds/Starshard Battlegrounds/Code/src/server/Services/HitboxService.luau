--!strict
-- Server-only hit query. The client never supplies a target or hit position.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local HitboxService = {}

export type BoxSpec = {
    Size: Vector3,
    Offset: CFrame,
    MaxTargets: number?,
    MaxRange: number?,
}

local function findHumanoidModel(part: BasePart): Model?
    local node: Instance? = part
    while node and node ~= Workspace do
        if node:IsA("Model") and node:FindFirstChildOfClass("Humanoid") then
            return node
        end
        node = node.Parent
    end
    return nil
end

local function hasLineOfSight(attacker: Model, target: Model, fromPosition: Vector3, toPosition: Vector3): boolean
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { attacker }
    params.IgnoreWater = true
    local result = Workspace:Raycast(fromPosition, toPosition - fromPosition, params)
    return result == nil or result.Instance:IsDescendantOf(target)
end

function HitboxService.Query(attacker: Model, spec: BoxSpec): { Model }
    local attackerRoot = attacker:FindFirstChild("HumanoidRootPart")
    if not attackerRoot or not attackerRoot:IsA("BasePart") then
        return {}
    end

    local params = OverlapParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { attacker }
    params.MaxParts = 128

    local boxCFrame = attackerRoot.CFrame * spec.Offset
    local parts = Workspace:GetPartBoundsInBox(boxCFrame, spec.Size, params)
    local seen: { [Model]: boolean } = {}
    local candidates: { { model: Model, distance: number } } = {}
    local maxRange = spec.MaxRange or 18

    for _, part in parts do
        local model = findHumanoidModel(part)
        if model and model ~= attacker and not seen[model] then
            seen[model] = true
            local humanoid = model:FindFirstChildOfClass("Humanoid")
            local targetRoot = model:FindFirstChild("HumanoidRootPart")
            if humanoid and humanoid.Health > 0 and targetRoot and targetRoot:IsA("BasePart") then
                local distance = (targetRoot.Position - attackerRoot.Position).Magnitude
                if distance <= maxRange and hasLineOfSight(attacker, model, attackerRoot.Position, targetRoot.Position) then
                    table.insert(candidates, { model = model, distance = distance })
                end
            end
        end
    end

    table.sort(candidates, function(a, b)
        return a.distance < b.distance
    end)
    local limit = math.clamp(spec.MaxTargets or 1, 1, 16)
    local result = {}
    for index = 1, math.min(#candidates, limit) do
        table.insert(result, candidates[index].model)
    end
    return result
end

return HitboxService
