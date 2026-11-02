--!strict
-- Author: Lead Dev's Codex. Plain service-double unit controls; not engine physics acceptance.
local Adapter = require("../src/server/Combat/AjuRagdoll")
local descendants: {any} = {}
local model: any = { GetDescendants = function() return descendants end }
local function object(class: string, name: string): any
	return { Name = name, IsA = function(_, wanted) return wanted == class end,
		IsDescendantOf = function() return true end }
end
local a, b = {}, {}
local joint = object("AnimationConstraint", "Waist")
joint.Attachment0 = a; joint.Attachment1 = b
joint.IsKinematic = true; joint.MaxForce = 123; joint.MaxTorque = 456
local socket = object("BallSocketConstraint", "Waist")
socket.Attachment0 = a; socket.Attachment1 = b; socket.Enabled = true
local root = object("AnimationConstraint", "Root")
root.IsKinematic = true; root.MaxForce = 111; root.MaxTorque = 222
descendants = { joint, socket, root }
Adapter.set(model, true)
assert(not joint.IsKinematic and joint.MaxForce == 0 and joint.MaxTorque == 0, "release physical drive")
Adapter.set(model, true)
Adapter.set(model, false)
assert(joint.IsKinematic and joint.MaxForce == 123 and joint.MaxTorque == 456, "repeat ON preserves original")
assert(root.IsKinematic and root.MaxForce == 111, "root retained")
Adapter.set(model, false)
assert(joint.MaxForce == 123, "repeat OFF idempotent")
socket.Enabled = false
Adapter.set(model, true)
assert(joint.IsKinematic, "no enabled anatomical support leaves joint intact")
Adapter.set(model, false)
socket.Enabled = true; socket.Attachment1 = {}
Adapter.set(model, true)
assert(joint.IsKinematic, "wrong socket attachment pair rejected")
Adapter.set(model, false)
descendants = { object("Motor6D", "Waist") }
Adapter.set(model, true); Adapter.set(model, false)
print("R472 AJU service-double controls: 7 PASS")
