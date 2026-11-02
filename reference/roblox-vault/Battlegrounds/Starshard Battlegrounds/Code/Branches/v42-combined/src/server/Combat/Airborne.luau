--!strict
-- Author: Lead Dev's Codex. R439 server-observed support, independent of FloorMaterial.
local Airborne = {}

export type Config = { Enabled: boolean, SupportSlack: number, FootprintScale: number }

-- Current Starshard characters are R15; R6 has an additional leg-height term.
-- Return nil for unsupported/incomplete rigs so the caller keeps its old behavior.
function Airborne.sample(
	world: WorldRoot,
	model: Model,
	humanoid: Humanoid,
	root: BasePart,
	origin: Vector3,
	excluded: { Instance },
	config: Config
): boolean?
	if humanoid.RigType ~= Enum.HumanoidRigType.R15 or root.Parent == nil or model.Parent == nil then
		return nil
	end
	local height = root.Size.Y * 0.5 + humanoid.HipHeight
	if height ~= height or height <= 0 or height > 12 then
		return nil
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = excluded
	params.IgnoreWater = true
	params.RespectCanCollide = true
	params.CollisionGroup = root.CollisionGroup
	local reach = height + config.SupportSlack
	local x = root.Size.X * config.FootprintScale
	local z = root.Size.Z * config.FootprintScale
	local offsets =
		{ Vector3.zero, Vector3.new(x, 0, 0), Vector3.new(-x, 0, 0), Vector3.new(0, 0, z), Vector3.new(0, 0, -z) }
	local minimumUp = math.cos(math.rad(math.clamp(humanoid.MaxSlopeAngle, 0, 89)))
	for _, offset in offsets do
		local hit = world:Raycast(origin + offset, Vector3.new(0, -reach, 0), params)
		if hit and hit.Normal.Y >= minimumUp then
			return false
		end
	end
	return true
end

return table.freeze(Airborne)
