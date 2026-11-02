--!strict
-- Ragdolls built from BallSocketConstraints next to each Motor6D (created once per rig, disabled until
-- needed). The server toggles the joints; the owning client switches its Humanoid to Physics because the
-- client owns its character's physics (dummies are server-owned, so the server does it for them).
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local AjuRagdoll = require(script.Parent.AjuRagdoll)
local Ragdoll = {}

local function prepare(model: Model)
	if model:GetAttribute("RagdollReady") then
		return
	end
	for _, motor in model:GetDescendants() do
		if motor:IsA("Motor6D") and motor.Name ~= "Root" and motor.Part0 and motor.Part1 then
			local part0 = motor.Part0 :: BasePart
			local part1 = motor.Part1 :: BasePart
			local a0 = Instance.new("Attachment")
			a0.Name = "RagdollA0"
			a0.CFrame = motor.C0
			a0.Parent = part0
			local a1 = Instance.new("Attachment")
			a1.Name = "RagdollA1"
			a1.CFrame = motor.C1
			a1.Parent = part1
			local socket = Instance.new("BallSocketConstraint")
			socket.Name = "RagdollSocket"
			socket.Attachment0 = a0
			socket.Attachment1 = a1
			socket.LimitsEnabled = true
			socket.TwistLimitsEnabled = true
			socket.UpperAngle = 60
			socket.TwistLowerAngle = -45
			socket.TwistUpperAngle = 45
			socket.Enabled = false
			socket.Parent = part1
		end
	end
	model:SetAttribute("RagdollReady", true)
end

function Ragdoll.prepare(model: Model)
	prepare(model)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.BreakJointsOnDeath = false
		humanoid.RequiresNeck = false
	end
end

function Ragdoll.set(model: Model, on: boolean, serverOwned: boolean)
	prepare(model)
	for _, item in model:GetDescendants() do
		if item:IsA("Motor6D") and item.Name ~= "Root" then
			item.Enabled = not on
		elseif item:IsA("BallSocketConstraint") and item.Name == "RagdollSocket" then
			item.Enabled = on
		elseif item:IsA("BasePart") and item.Parent == model and item.Name ~= "HumanoidRootPart" then
			-- Limbs collide while ragdolled so the body flops instead of sinking into the floor.
			item.CanCollide = on
		end
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.AutoRotate = not on
		if serverOwned and humanoid.Health > 0 then
			humanoid:ChangeState(if on then Enum.HumanoidStateType.Physics else Enum.HumanoidStateType.GettingUp)
		end
	end
	-- Always release an owned hold even if the feature is flipped OFF mid-ragdoll.
	if not on or Config.AjuRagdoll.Enabled then
		AjuRagdoll.set(model, on)
	end
	model:SetAttribute("Ragdolled", on)
end

return Ragdoll
