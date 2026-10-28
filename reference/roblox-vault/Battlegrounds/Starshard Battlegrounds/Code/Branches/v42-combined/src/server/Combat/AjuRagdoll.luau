--!strict
-- Author: Lead Dev's Codex. Additive AJU adapter; call only from authoritative Ragdoll.set.
-- Existing upgraded-rig BallSockets retain anatomical limits. Never change rig attachments.
local AjuRagdoll = {}
type Saved = { kinematic: boolean, force: number, torque: number }
local holds: { [Model]: { [AnimationConstraint]: Saved } } = setmetatable({}, { __mode = "k" }) :: any

function AjuRagdoll.set(model: Model, on: boolean)
	local saved = holds[model]
	if not on then
		if saved then
			for joint, state in saved do
				if joint:IsDescendantOf(model) then
					joint.MaxForce = state.force
					joint.MaxTorque = state.torque
					joint.IsKinematic = state.kinematic
				end
			end
			holds[model] = nil
		end
		return
	end
	if not saved then
		saved = {}
		holds[model] = saved
	end
	for _, item in model:GetDescendants() do
		if item:IsA("AnimationConstraint") and item.Name ~= "Root" and item.Name ~= "RootJoint" then
			-- No free-floating limbs: an enabled socket must connect this exact attachment pair.
			local supported = false
			if item.Attachment0 and item.Attachment1 then
				for _, socket in model:GetDescendants() do
					if socket:IsA("BallSocketConstraint") and socket.Enabled then
						if
							(socket.Attachment0 == item.Attachment0 and socket.Attachment1 == item.Attachment1)
							or (socket.Attachment1 == item.Attachment0 and socket.Attachment0 == item.Attachment1)
						then
							supported = true
							break
						end
					end
				end
			end
			if supported then
				if saved[item] == nil then
					saved[item] = { kinematic = item.IsKinematic, force = item.MaxForce, torque = item.MaxTorque }
				end
				item.IsKinematic = false
				item.MaxForce = 0
				item.MaxTorque = 0
			end
		end
	end
end

return AjuRagdoll
