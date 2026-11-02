--!strict
-- v40: the one place the pose code finds a joint by name.
--
-- Avatar Joint Upgrade (StarterPlayer.AvatarJointUpgrade, Roblox default-on from H2 2026) spawns R15 characters
-- with AnimationConstraint joints (same names: Waist, Neck, RightShoulder, Root, ...) instead of Motor6D. Both
-- classes expose Transform with the same meaning: the Animator writes it every frame and a script layers on it
-- in Stepped / PreSimulation. So the pose code keeps writing Transform and only the lookup needs to accept both.
-- Never write C0 / C1 / Part0 / Part1 (read-only aliases on AnimationConstraint) or the RigAttachment CFrames.
-- https://create.roblox.com/docs/reference/engine/classes/AnimationConstraint
local RigJoint = {}

-- A Motor6D or an AnimationConstraint, typed as what the pose code uses: an Instance with a writable Transform.
-- (Luau cannot write a property through the Motor6D | AnimationConstraint union, so the one cast lives here.)
export type Joint = Instance & { Transform: CFrame }

local function joint(item: Instance?): Joint?
	if item and (item:IsA("Motor6D") or item:IsA("AnimationConstraint")) then
		return (item :: any) :: Joint
	end
	return nil
end

-- The joint called `name` anywhere under `model` (a Motor6D or an AnimationConstraint), or nil.
function RigJoint.find(model: Instance, name: string): Joint?
	local first = model:FindFirstChild(name, true)
	local found = joint(first)
	if found or not first then
		return found
	end
	-- Something else shares the name (e.g. an upgraded rig's BallSocketConstraint): look past it.
	for _, item in model:GetDescendants() do
		if item.Name == name then
			found = joint(item)
			if found then
				return found
			end
		end
	end
	return nil
end

return RigJoint
