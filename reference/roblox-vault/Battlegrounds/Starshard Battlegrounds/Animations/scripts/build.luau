--!strict
-- Builds the Roblox Dev R15 KeyframeSequences from poses.luau into out/*.rbxmx.
-- Run from the repo root: lune run animations/roblox-dev/build.luau
-- Then check them: lune run animations/roblox-dev/validate.luau
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Clips = require("./poses")
local Spec = require("./spec")

local Instance, CFrame, Enum = roblox.Instance, roblox.CFrame, roblox.Enum
local OUT = "animations/roblox-dev/out"

-- R15 pose tree: joint -> parent pose.
local PARENT: { [string]: string } = {
	LowerTorso = "HumanoidRootPart",
	UpperTorso = "LowerTorso",
	Head = "UpperTorso",
	LeftUpperArm = "UpperTorso",
	LeftLowerArm = "LeftUpperArm",
	LeftHand = "LeftLowerArm",
	RightUpperArm = "UpperTorso",
	RightLowerArm = "RightUpperArm",
	RightHand = "RightLowerArm",
	LeftUpperLeg = "LowerTorso",
	LeftLowerLeg = "LeftUpperLeg",
	LeftFoot = "LeftLowerLeg",
	RightUpperLeg = "LowerTorso",
	RightLowerLeg = "RightUpperLeg",
	RightFoot = "RightLowerLeg",
}
local ORDER = {
	"LowerTorso",
	"UpperTorso",
	"Head",
	"LeftUpperArm",
	"LeftLowerArm",
	"LeftHand",
	"RightUpperArm",
	"RightLowerArm",
	"RightHand",
	"LeftUpperLeg",
	"LeftLowerLeg",
	"LeftFoot",
	"RightUpperLeg",
	"RightLowerLeg",
	"RightFoot",
}

local function round(t: number): number
	return math.floor(t * 10000 + 0.5) / 10000
end

-- Piecewise-linear remap: design hit -> data hit, design end -> data end.
local function remapper(designHit: number?, designEnd: number, hit: number?, length: number): (number) -> number
	if designHit and hit then
		return function(t)
			if t <= designHit then
				return t * hit / designHit
			end
			return hit + (t - designHit) * (length - hit) / (designEnd - designHit)
		end
	end
	return function(t)
		return t * length / designEnd
	end
end

if not fs.isDir(OUT) then
	fs.writeDir(OUT)
end

for _, clip in Clips do
	local spec = Spec[clip.kind]
	assert(spec, `no spec for {clip.kind}`)
	local designEnd = clip.keys[#clip.keys].t
	local designHit: number? = nil
	for _, key in clip.keys do
		for _, m in key.markers or {} do
			if m[1] == "Hit" then
				designHit = key.t
			end
		end
	end
	local remap = remapper(designHit, designEnd, spec.hit, spec.length)

	local seq = Instance.new("KeyframeSequence")
	seq.Name = clip.name
	seq.Loop = false
	seq.Priority = (Enum.AnimationPriority :: any)[clip.priority]

	for _, key in clip.keys do
		local frame = Instance.new("Keyframe")
		frame.Time = round(remap(key.t))
		frame.Name = if key.markers and #key.markers > 0 then key.markers[1][1] else "Keyframe"
		for _, m in key.markers or {} do
			local marker = Instance.new("KeyframeMarker")
			marker.Name = m[1]
			marker.Value = m[2] or ""
			marker.Parent = frame
		end
		local overrides = key.pose
		if overrides == nil and key.t == 0 then
			overrides = {}
		end
		if overrides then
			local root = Instance.new("Pose")
			root.Name = "HumanoidRootPart"
			root.Weight = 1
			root.Parent = frame
			local made: { [string]: any } = { HumanoidRootPart = root }
			for _, joint in ORDER do
				local j = overrides[joint] or clip.stance[joint]
				local r = j.r
				local p = j.p or { 0, 0, 0 }
				local pose = Instance.new("Pose")
				pose.Name = joint
				pose.Weight = 1
				pose.CFrame = CFrame.new(p[1], p[2], p[3])
					* CFrame.Angles(math.rad(r[1]), math.rad(r[2]), math.rad(r[3]))
				pose.EasingStyle = (Enum.PoseEasingStyle :: any)[key.ease or "CubicV2"]
				pose.EasingDirection = (Enum.PoseEasingDirection :: any)[key.dir or "Out"]
				pose.Parent = made[PARENT[joint]]
				made[joint] = pose
			end
		end
		frame.Parent = seq
	end

	local path = `{OUT}/{clip.name}.rbxmx`
	fs.writeFile(path, roblox.serializeModel({ seq }, true))
	print(`built {path}  ({clip.priority}, {spec.length} s)`)
end
