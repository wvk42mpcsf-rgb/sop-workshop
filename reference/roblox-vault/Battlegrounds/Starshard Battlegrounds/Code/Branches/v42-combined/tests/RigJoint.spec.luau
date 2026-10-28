-- v40: Shared/Logic/RigJoint, the one joint lookup the pose code (Vfx/Stance, Controllers/CombatFx) uses. Avatar
-- Joint Upgrade rigs (R451 Studio run6: 0 Motor6D, 15 AnimationConstraint, 14 BallSocketConstraint) carry the same
-- joint names as AnimationConstraints; classic rigs keep their Motor6Ds and must resolve exactly as before.
local fs = require("@lune/fs")
local RigJoint = require("../src/shared/Logic/RigJoint")
local expect = require("./lib/expect")

local cases = {}

local SUPER = {
	Motor6D = "JointInstance",
	JointInstance = "Instance",
	AnimationConstraint = "Constraint",
	BallSocketConstraint = "Constraint",
	Constraint = "Instance",
	Attachment = "Instance",
	Part = "Instance",
	Model = "Instance",
}

-- A tiny fake Instance tree: IsA through SUPER, FindFirstChild(name, true) depth-first in child order.
local function node(className: string, name: string, children: { any }?): any
	local self: any = { ClassName = className, Name = name, children = children or {}, scans = 0 }
	function self.IsA(_, want: string): boolean
		local current: string? = className
		while current do
			if current == want then
				return true
			end
			current = SUPER[current]
		end
		return false
	end
	local function each(item: any, visit: (any) -> boolean): boolean
		for _, child in item.children do
			if visit(child) or each(child, visit) then
				return true
			end
		end
		return false
	end
	function self.FindFirstChild(_, want: string, recursive: boolean?): any
		assert(recursive, "the pose code searches the whole rig")
		local found = nil
		each(self, function(child)
			if child.Name == want then
				found = child
				return true
			end
			return false
		end)
		return found
	end
	function self.GetDescendants(): { any }
		self.scans += 1
		local list = {}
		each(self, function(child)
			table.insert(list, child)
			return false
		end)
		return list
	end
	return self
end

local function classicRig(): (any, any)
	local waist = node("Motor6D", "Waist")
	return node("Model", "Rig", { node("Part", "UpperTorso", { node("Attachment", "WaistRigAttachment"), waist }) }),
		waist
end

local function upgradedRig(socketFirst: boolean): (any, any)
	local joint = node("AnimationConstraint", "Waist")
	local socket = node("BallSocketConstraint", if socketFirst then "Waist" else "WaistBallSocket")
	local children = if socketFirst then { socket, joint } else { joint, socket }
	return node("Model", "Rig", { node("Part", "UpperTorso", children) }), joint
end

cases["classic rig: the Motor6D, as before (no extra scan)"] = function()
	local rig, waist = classicRig()
	expect.equal(RigJoint.find(rig, "Waist"), waist)
	expect.equal(rig.scans, 0, "the classic path is one FindFirstChild, exactly as the old lookup")
end

cases["upgraded rig: the AnimationConstraint of the same name"] = function()
	local rig, joint = upgradedRig(false)
	expect.equal(RigJoint.find(rig, "Waist"), joint)
	expect.equal(rig.scans, 0)
end

cases["upgraded rig: a same-named BallSocketConstraint found first is skipped, not returned"] = function()
	local rig, joint = upgradedRig(true)
	expect.equal(RigJoint.find(rig, "Waist"), joint)
end

cases["no joint: nil for a missing name and for a non-joint of that name"] = function()
	local rig = classicRig()
	expect.equal(RigJoint.find(rig, "Neck"), nil)
	expect.equal(rig.scans, 0, "a missing name is never scanned for")
	local odd = node("Model", "Rig", { node("Part", "Waist"), node("BallSocketConstraint", "Neck") })
	expect.equal(RigJoint.find(odd, "Waist"), nil, "a part named Waist is not a joint")
	expect.equal(RigJoint.find(odd, "Neck"), nil, "a socket alone is not a joint")
end

cases["the pose code resolves every joint through RigJoint and never writes the read-only aliases"] = function()
	local fx = fs.readFile("src/client/Controllers/CombatFx.luau")
	local stance = fs.readFile("src/client/Vfx/Stance.luau")
	for file, code in { CombatFx = fx, Stance = stance } do
		expect.equal(string.find(code, 'IsA("Motor6D")', 1, true), nil, `{file}: no Motor6D-only joint filter`)
		for _, alias in { "C0", "C1", "Part0", "Part1" } do
			expect.equal(
				string.find(code, `motor%.{alias} =`),
				nil,
				`{file}: never writes {alias} (read-only on AnimationConstraint)`
			)
		end
	end
	local _, fxFinds = string.gsub(fx, "RigJoint%.find%(model, name%)", "")
	expect.equal(fxFinds, 2, "CombatFx: findMotors (curves, flinch) and playPose (hit reactions)")
	local _, stanceFinds = string.gsub(stance, "RigJoint%.find%(model, ", "")
	expect.equal(stanceFinds, 2, "Stance: the stance joints and Root")
end

return cases
