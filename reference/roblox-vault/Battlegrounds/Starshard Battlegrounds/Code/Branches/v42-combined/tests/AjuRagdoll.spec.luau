-- R472 AJU adapter service-double controls (ported from Lead Dev's Codex drop). Not engine physics proof.
local Adapter = require("../src/server/Combat/AjuRagdoll")
local cases = {}

local function object(class: string, name: string): any
	return {
		Name = name,
		IsA = function(_, wanted)
			return wanted == class
		end,
		IsDescendantOf = function()
			return true
		end,
	}
end

local function rig()
	local descendants: { any } = {}
	local model: any = {
		GetDescendants = function()
			return descendants
		end,
	}
	local a, b = {}, {}
	local joint = object("AnimationConstraint", "Waist")
	joint.Attachment0 = a
	joint.Attachment1 = b
	joint.IsKinematic = true
	joint.MaxForce = 123
	joint.MaxTorque = 456
	local socket = object("BallSocketConstraint", "Waist")
	socket.Attachment0 = a
	socket.Attachment1 = b
	socket.Enabled = true
	local root = object("AnimationConstraint", "Root")
	root.IsKinematic = true
	root.MaxForce = 111
	root.MaxTorque = 222
	table.insert(descendants, joint)
	table.insert(descendants, socket)
	table.insert(descendants, root)
	return model, joint, socket, root, descendants
end

cases["R472 AJU ON releases supported drive"] = function()
	local model, joint = rig()
	Adapter.set(model, true)
	assert(not joint.IsKinematic and joint.MaxForce == 0 and joint.MaxTorque == 0, "release physical drive")
	Adapter.set(model, false)
end

cases["R472 AJU repeat ON then OFF restores originals"] = function()
	local model, joint = rig()
	Adapter.set(model, true)
	Adapter.set(model, true)
	Adapter.set(model, false)
	assert(joint.IsKinematic and joint.MaxForce == 123 and joint.MaxTorque == 456, "repeat ON preserves original")
end

cases["R472 AJU root stays driven"] = function()
	local model, _, _, root = rig()
	Adapter.set(model, true)
	assert(root.IsKinematic and root.MaxForce == 111 and root.MaxTorque == 222, "root retained")
	Adapter.set(model, false)
end

cases["R472 AJU repeat OFF idempotent"] = function()
	local model, joint = rig()
	Adapter.set(model, true)
	Adapter.set(model, false)
	Adapter.set(model, false)
	assert(joint.MaxForce == 123 and joint.IsKinematic, "repeat OFF idempotent")
end

cases["R472 AJU disabled socket leaves joint intact"] = function()
	local model, joint, socket = rig()
	socket.Enabled = false
	Adapter.set(model, true)
	assert(joint.IsKinematic and joint.MaxForce == 123, "no enabled anatomical support")
	Adapter.set(model, false)
end

cases["R472 AJU wrong socket pair rejected"] = function()
	local model, joint, socket = rig()
	socket.Attachment1 = {}
	Adapter.set(model, true)
	assert(joint.IsKinematic, "wrong socket attachment pair rejected")
	Adapter.set(model, false)
end

cases["R472 AJU classic Motor6D rig untouched"] = function()
	local motor = object("Motor6D", "Waist")
	motor.Enabled = true
	local model: any = {
		GetDescendants = function()
			return { motor }
		end,
	}
	Adapter.set(model, true)
	Adapter.set(model, false)
	assert(motor.Enabled == true, "classic rig untouched")
end

return cases
