--!strict
-- Small server-authored mobility primitives; clients request only the move slot.
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local MobilityService = {}
local activeUntil: { [Model]: number } = {}

local MOVES = {
	BlazeDash = { Kind = "Dash", Speed = 62, Duration = 0.28 },
	FlareHover = { Kind = "Hover", Speed = 18, Duration = 2.4 },
	PrismFade = { Kind = "Fade", Duration = 2.0, Invulnerability = 0.35 },
}

function MobilityService.Activate(character: Model, key: string): boolean
	local spec = MOVES[key]
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not spec or not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then
		return false
	end
	local now = Workspace:GetServerTimeNow()
	if (activeUntil[character] or 0) > now then
		return false
	end
	activeUntil[character] = now + spec.Duration
	if spec.Kind == "Dash" then
		local velocity = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = root.CFrame.LookVector * spec.Speed + Vector3.new(0, velocity.Y, 0)
	elseif spec.Kind == "Hover" then
		local attachment = Instance.new("Attachment")
		attachment.Name = "CombatMobilityAttachment"
		attachment.Parent = root
		local force = Instance.new("VectorForce")
		force.Name = "CombatHoverForce"
		force.Attachment0 = attachment
		force.RelativeTo = Enum.ActuatorRelativeTo.World
		force.ApplyAtCenterOfMass = true
		force.Force = Vector3.new(0, root.AssemblyMass * (Workspace.Gravity + spec.Speed), 0)
		force.Parent = root
		Debris:AddItem(force, spec.Duration)
		Debris:AddItem(attachment, spec.Duration)
	elseif spec.Kind == "Fade" then
		character:SetAttribute("MobilityInvulnerableUntil", now + spec.Invulnerability)
	end
	character:SetAttribute("MobilityActiveUntil", now + spec.Duration)
	task.delay(spec.Duration, function()
		if activeUntil[character] == now + spec.Duration then
			activeUntil[character] = nil
			if character.Parent then
				character:SetAttribute("MobilityActiveUntil", 0)
				character:SetAttribute("MobilityInvulnerableUntil", 0)
			end
		end
	end)
	return true
end

function MobilityService.Clear(character: Model)
	activeUntil[character] = nil
	character:SetAttribute("MobilityActiveUntil", 0)
	character:SetAttribute("MobilityInvulnerableUntil", 0)
end

return MobilityService
